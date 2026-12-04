# abrir-conta.ps1 <conta> [pasta] [-Rc | -NoRc] [-- <argumentos do claude...>]
# Abre uma aba nova do Windows Terminal (ou, sem ele, uma janela) com "cc <conta>" na pasta
# indicada (padrao: pasta atual). Usado por uma sessao de uma conta para abrir uma sessao de outra
# conta (ex.: a que pode publicar artefatos) e depois falar com ela por SendMessage. O usuario ve
# e aprova na janela. -Rc / -NoRc viram --rc / --no-rc do cc. O que vier depois de "--" vai ao claude
# como esta (ex.: -- --permission-mode auto -n "meu projeto").
# Interface publica: outros plugins (ex.: o hub do foreman) chamam este script com essa forma, e
# leem os nomes das contas em contas.json. Mudar isso quebra quem chama; ver o README.
# Sai com codigo 1 se a conta ou a pasta nao existem, ou se os argumentos estao errados.
. (Join-Path $PSScriptRoot 'comum.ps1')

try {
    $pedido = Split-ArgsAbrirConta @($args) (Get-Location).Path
    if (-not ((Get-Contas).Contas.Nome -contains $pedido.Conta)) { throw "Conta '$($pedido.Conta)' nao existe em contas.json" }
    if (-not (Test-Path -LiteralPath $pedido.Pasta -PathType Container)) { throw "Pasta nao existe: $($pedido.Pasta)" }
} catch {
    [Console]::Error.WriteLine("abrir-conta: $($_.Exception.Message)")
    exit 1
}
$Conta = $pedido.Conta
$Pasta = (Resolve-Path -LiteralPath $pedido.Pasta).ProviderPath
$argsCc = @($Conta) + $pedido.ArgsCc

# A sessao que chama passa CLAUDECODE, CLAUDE_CODE_CHILD_SESSION e o socket de mensagens dela;
# herdados, a sessao nova se comporta como filha (sem historico) e fala pelo canal errado.
$null = Clear-AmbienteSessaoPai

# Start-Process abre o cc.cmd num console classico (conhost), sem cores; o Windows Terminal nao.
# Os argumentos vao ja com aspas: o wt e o Start-Process juntam a linha de comando sem escapar.
$cc = Join-Path $Base 'bin\cc.cmd'
$linha = @($argsCc | ForEach-Object { ConvertTo-ArgLinha $_ })
$wt = Get-Command wt.exe -ErrorAction SilentlyContinue
if ($wt) {
    Start-Process -FilePath $wt.Source -ArgumentList (@('-w', 'new', '-d', (ConvertTo-ArgLinha $Pasta), (ConvertTo-ArgLinha $cc)) + $linha)
} else {
    Start-Process -FilePath $cc -ArgumentList $linha -WorkingDirectory $Pasta
}
Write-Host "Janela aberta: cc $($linha -join ' ') em $Pasta. Use ListAgents para achar a sessao '$(Split-Path -Leaf $Pasta) ($Conta)'."
