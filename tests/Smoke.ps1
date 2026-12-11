$ErrorActionPreference = 'Stop'
$module = Import-Module "$PSScriptRoot/../src/NemesIISGuard.psd1" -Force -PassThru
$dir = [IO.Directory]::CreateDirectory((Join-Path $env:TEMP ([guid]::NewGuid().ToString()))).FullName
$previous = $env:ProgramData
try {
    $env:ProgramData = $dir
    $log = Join-Path $dir 'test.log'
    @('#Fields: date cs-uri-stem','2026-12-11 /index.html','2026-12-11 /news') | Set-Content $log
    if (@(Invoke-NGDetect -LogPath $log).Count) { throw 'False positive' }
    $marker = ('audit' + '..' + '/' + [char]0x2019)
    @('#Fields: cs-uri-stem date',"$marker 2026-12-11") | Set-Content $log -Encoding UTF8
    if (@(Invoke-NGDetect -LogPath $log).Count -ne 1) { throw 'Marker missed' }
    Set-Content $log 'invalid'
    $rejected = $false
    try { Invoke-NGDetect -LogPath $log } catch { $rejected = $true }
    if (-not $rejected) { throw 'Invalid log accepted' }
    & $module {
        param($dir)
        function Get-NGHost { 'fixture' }
        $row = [pscustomobject]@{Site='Demo';Application='/';PhysicalPath=$dir;Stack='System.Web';CLR='v4.0';Release=528040;TargetCheck='Unset';TargetFramework='Unset'}
        function Invoke-NGScan { $row }
        $path = Join-Path $dir 'web.config'
        [IO.File]::WriteAllText($path,'<configuration><system.web><httpRuntime maxRequestLength="1000"/></system.web></configuration>')
        $before = Get-NGFileHash $path
        $null = Invoke-NGMitigate -Site Demo -Application /
        $null = Invoke-NGMitigate -Site Demo -Application / -Apply -WhatIf
        if ((Get-NGFileHash $path) -ne $before -or (Get-ChildItem $dir -Directory)) { throw 'Preview modified files' }
        $record = Invoke-NGMitigate -Site Demo -Application / -Apply -Confirm:$false
        $node = ([xml][IO.File]::ReadAllText($path)).configuration.'system.web'.httpRuntime
        if ($node.targetFramework -ne '4.6.2' -or $node.maxRequestLength -ne '1000') { throw 'Edit failed' }
        if (Get-NGChange $row @($row)) { throw 'Repeated write' }
        $null = Restore-NGConfig -BackupId $record.Id -Apply -Confirm:$false
        if ((Get-NGFileHash $path) -ne $before) { throw 'Restore mismatch' }
        $blocked = $false
        try { Restore-NGConfig -BackupId $record.Id } catch { $blocked = $true }
        if (-not $blocked) { throw 'Stale restore accepted' }
        $row.TargetCheck='AtLeast462'
        if (Get-NGChange $row @($row)) { throw 'Downgrade' }
    } $dir
    'Smoke tests passed'
} finally {
    $env:ProgramData = $previous
    if ([IO.Path]::GetDirectoryName($dir) -eq $env:TEMP.TrimEnd('\') -and [IO.Path]::GetFileName($dir) -match '^[a-f0-9-]{36}$') {
        Remove-Item -LiteralPath $dir -Recurse -Force
    }
}
