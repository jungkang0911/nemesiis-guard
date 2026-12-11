function Get-NGFileHash($Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function Get-NGBackupPath([guid]$Id) {
    Join-Path $env:ProgramData "NemesIISGuard-$($Id.ToString('D'))"
}

function New-NGBackup($Path,$Hash,$Operation) {
    $id = [guid]::NewGuid()
    $folder = Get-NGBackupPath $id
    $acl = New-Object System.Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true,$false)
    foreach ($sid in 'S-1-5-18','S-1-5-32-544',[Security.Principal.WindowsIdentity]::GetCurrent().User.Value) {
        $principal = New-Object System.Security.Principal.SecurityIdentifier($sid)
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            $principal,'FullControl','ContainerInherit,ObjectInherit','None','Allow'))
    }
    if (Test-Path -LiteralPath $folder) { throw 'Backup collision.' }
    [void][IO.Directory]::CreateDirectory($folder,$acl)
    $copy = Join-Path $folder 'original.bin'
    [IO.File]::WriteAllBytes($copy,[IO.File]::ReadAllBytes($Path))
    if ((Get-NGFileHash $copy) -ne $Hash) { throw 'Backup verification failed.' }
    [pscustomobject]@{Id=$id.ToString(); Path=$Path; Before=$Hash; Operation=$Operation; UTC=[datetime]::UtcNow.ToString('o')}
}

function Set-NGConfigFile($Path,$Hash,$Bytes,$Operation) {
    $record = New-NGBackup $Path $Hash $Operation
    $folder = Get-NGBackupPath $record.Id
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $after = [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-','') }
    finally { $sha.Dispose() }
    $record | Add-Member NoteProperty After $after
    $record | ConvertTo-Json | Out-File -LiteralPath (Join-Path $folder 'change.json') -Encoding utf8 -NoClobber
    Write-Verbose "Backup ID $($record.Id)"
    $temp = Join-Path $folder 'pending.bin'
    [IO.File]::WriteAllBytes($temp,$Bytes)
    if ((Get-NGFileHash $Path) -ne $Hash) { throw 'Configuration changed during preparation.' }
    [IO.File]::Replace($temp,$Path,($temp + '.old'))
    if ((Get-NGFileHash $Path) -ne $after) { throw "Check backup $($record.Id)." }
    $record
}

function Get-NGChange($Row,$Rows) {
    if ($Row.Stack -ne 'System.Web' -or $Row.CLR -ne 'v4.0' -or
        [int]$Row.Release -lt 394802 -or $Row.TargetCheck -notin 'Below462','Unset') { return }
    $root = $Row.PhysicalPath.TrimEnd('\')
    if ($root -notmatch '^[A-Za-z]:\\' -or $root.Substring(0,2) -ne $env:ProgramData.Substring(0,2)) { return }
    foreach ($other in $Rows) {
        if ($other -eq $Row) { continue }
        if ($other.PhysicalPath.TrimEnd('\') -eq $root -or
            ($other.Site -eq $Row.Site -and $other.Application.StartsWith(
                $Row.Application.TrimEnd('/')+'/',[StringComparison]::OrdinalIgnoreCase))) { return }
    }
    $path = Join-Path $root 'web.config'
    if (-not [IO.File]::Exists($path)) { return }
    $item = Get-Item -LiteralPath $path -Force
    while ($item) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
        if ($item -is [IO.FileInfo]) { $item = $item.Directory } else { $item = $item.Parent }
    }
    $hash = Get-NGFileHash $path
    $doc = New-Object Xml.XmlDocument
    $doc.PreserveWhitespace = $true
    $doc.XmlResolver = $null
    $doc.Load($path)
    if ($doc.DocumentType -or $doc.SelectSingleNode('//location|//*[@configSource or @configProtectionProvider]')) { return }
    $section = $doc.SelectSingleNode('/configuration/system.web')
    if (-not $section) { return }
    $node = $section.SelectSingleNode('httpRuntime')
    if (-not $node) { $node = $section.AppendChild($doc.CreateElement('httpRuntime')) }
    $local = $node.GetAttribute('targetFramework')
    if ($local -and ($local -ne $Row.TargetFramework -or [version]$local -ge [version]'4.6.2')) { return }
    $node.SetAttribute('targetFramework','4.6.2')
    $stream = New-Object IO.MemoryStream
    try {
        $doc.Save($stream)
        [pscustomobject]@{Path=$path; Hash=$hash; Bytes=$stream.ToArray()}
    } finally { $stream.Dispose() }
}
