Describe 'NemesIIS Guard' {
    It 'checks log handling, preview, apply, stale backups and byte-exact rollback' {
        & "$PSScriptRoot/Smoke.ps1" | Should -Contain 'Smoke tests passed'
    }
    It 'prioritizes a non-loopback binding even if loopback appears first' {
        $module = Import-Module "$PSScriptRoot/../src/NemesIISGuard.psd1" -PassThru -Force
        & $module {
            $bindings = foreach ($ip in '127.0.0.1','0.0.0.0') {
                [pscustomobject]@{Protocol='http';EndPoint=@{Address=[ipaddress]$ip}}
            }
            Get-NGBindingScope $bindings
        } | Should -Be 'NonLoopback'
    }
}
