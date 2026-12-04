. (Join-Path $PSScriptRoot '_contas-falsas.ps1')
$perfilReal = $env:USERPROFILE
$raiz = Join-Path ([IO.Path]::GetTempPath()) ("mc-foreman " + [guid]::NewGuid())
. New-AmbienteFalso $raiz @{ principal = 'a'; contas = [ordered]@{ a = @{ email = 'a@x' }; b = @{ email = 'b@x' } } }
$env:USERPROFILE = $perfilReal
$arquivo = Join-Path $Mestre 'foreman-abrir.json'

Describe 'ConvertTo-ArgSh' {
    It 'poe aspas simples e escapa aspas simples internas' {
        ConvertTo-ArgSh "C:/a b/x.ps1" | Should Be "'C:/a b/x.ps1'"
        ConvertTo-ArgSh "it's" | Should Be "'it'\''s'"
    }
}

Describe 'Write-ForemanAbrir' {
    It 'grava o comando de abrir e os nomes das contas em ~/.claude/foreman-abrir.json' {
        $msg = Write-ForemanAbrir (Get-Contas)
        $msg | Should Match 'foreman-abrir.json'
        $j = Get-Content -LiteralPath $arquivo -Raw | ConvertFrom-Json
        (@($j.contas) -join ',') | Should Be 'a,b'
        $abrir = ($Base -replace '\\', '/') + '/abrir-conta.ps1'
        $j.abrir | Should Be ("powershell -NoProfile -ExecutionPolicy Bypass -File '$abrir' {conta} {pasta} -- --permission-mode auto -n {nome}")
    }

    It 'atualiza quando muda a lista de contas' {
        [IO.File]::WriteAllText((Join-Path $Base 'contas.json'), '{"principal":"a","contas":{"a":{"email":"a@x"},"c":{"email":"c@x"}}}')
        $null = Write-ForemanAbrir (Get-Contas)
        (@((Get-Content -LiteralPath $arquivo -Raw | ConvertFrom-Json).contas) -join ',') | Should Be 'a,c'
    }

    It 'Remove-ForemanAbrir apaga o arquivo, e nao reclama se ele nao existe' {
        Remove-ForemanAbrir | Should Match 'removido'
        (Test-Path -LiteralPath $arquivo) | Should Be $false
        { Remove-ForemanAbrir } | Should Not Throw
    }
}

Remove-Item -LiteralPath $raiz -Recurse -Force -ErrorAction SilentlyContinue
