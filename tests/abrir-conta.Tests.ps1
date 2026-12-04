. (Join-Path $PSScriptRoot '_contas-falsas.ps1')
$perfilReal = $env:USERPROFILE
$raiz = Join-Path ([IO.Path]::GetTempPath()) ("mc-abrir-" + [guid]::NewGuid())
. New-AmbienteFalso $raiz @{ principal = 'a'; contas = @{ a = @{ email = 'a@x' }; b = @{ email = 'b@x' } } }
$env:USERPROFILE = $perfilReal
$abrir = Join-Path $ScriptsDir 'abrir-conta.ps1'

Describe 'Split-ArgsAbrirConta' {
    It 'le a conta e usa a pasta atual quando ela falta' {
        $r = Split-ArgsAbrirConta @('b') 'C:\atual'
        $r.Conta | Should Be 'b'
        $r.Pasta | Should Be 'C:\atual'
        @($r.ArgsCc).Count | Should Be 0
    }

    It 'le conta, pasta e -Rc / -NoRc em qualquer ordem antes de --' {
        $r = Split-ArgsAbrirConta @('-NoRc', 'b', 'C:\x y') 'C:\atual'
        $r.Conta | Should Be 'b'
        $r.Pasta | Should Be 'C:\x y'
        ($r.ArgsCc -join '|') | Should Be '--no-rc'
        ((Split-ArgsAbrirConta @('b', '-Rc') 'C:\atual').ArgsCc -join '|') | Should Be '--rc'
    }

    It 'aceita -Conta e -Pasta nomeados' {
        $r = Split-ArgsAbrirConta @('-Pasta', 'C:\p', '-Conta', 'b') 'C:\atual'
        $r.Conta | Should Be 'b'
        $r.Pasta | Should Be 'C:\p'
    }

    It 'repassa tudo depois de -- ao claude, sem interpretar' {
        $r = Split-ArgsAbrirConta @('b', 'C:\p', '-Rc', '--', '--permission-mode', 'auto', '-n', 'proj (b)', '-Rc', '--') 'C:\atual'
        ($r.ArgsCc -join '|') | Should Be '--rc|--permission-mode|auto|-n|proj (b)|-Rc|--'
    }

    It 'recusa opcao desconhecida antes de -- (um -n solto viraria outra coisa)' {
        { Split-ArgsAbrirConta @('b', 'C:\p', '-n', 'x') 'C:\atual' } | Should Throw "-n"
    }

    It 'recusa sem conta, e argumento posicional a mais' {
        { Split-ArgsAbrirConta @() 'C:\atual' } | Should Throw 'conta'
        { Split-ArgsAbrirConta @('b', 'C:\p', 'sobra') 'C:\atual' } | Should Throw 'sobra'
    }
}

Describe 'ConvertTo-ArgLinha' {
    It 'deixa como esta o que nao tem espaco nem aspas' { ConvertTo-ArgLinha '--permission-mode' | Should Be '--permission-mode' }
    It 'poe aspas em volta do que tem espaco' { ConvertTo-ArgLinha 'proj (b)' | Should Be '"proj (b)"' }
    It 'escapa aspas internas e barras antes delas' {
        ConvertTo-ArgLinha 'a "b"' | Should Be '"a \"b\""'
        ConvertTo-ArgLinha 'C:\x y\' | Should Be '"C:\x y\\"'
    }
    It 'representa o vazio' { ConvertTo-ArgLinha '' | Should Be '""' }
}

Describe 'abrir-conta.ps1 com -File: erros saem com codigo 1' {
    BeforeAll { $env:USERPROFILE = $raiz }
    AfterAll { $env:USERPROFILE = $perfilReal }

    It 'conta inexistente' {
        $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $abrir 'nao-existe' $raiz 2>&1
        $LASTEXITCODE | Should Be 1
    }
    It 'pasta inexistente' {
        $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $abrir 'b' (Join-Path $raiz 'nao-existe') 2>&1
        $LASTEXITCODE | Should Be 1
    }
    It 'opcao desconhecida antes de --' {
        $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $abrir 'b' $raiz '-n' 'x' 2>&1
        $LASTEXITCODE | Should Be 1
    }
}

Remove-Item -LiteralPath $raiz -Recurse -Force -ErrorAction SilentlyContinue
