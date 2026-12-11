function Restore-NGConfig {
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
    param([Parameter(Mandatory)][guid]$BackupId,[switch]$Apply)
    $null = Get-NGHost
    $folder = Get-NGBackupPath $BackupId
    $owner = (Get-Acl -LiteralPath $folder).GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($owner -notin 'S-1-5-32-544','S-1-5-18',[Security.Principal.WindowsIdentity]::GetCurrent().User.Value) {
        throw 'Untrusted backup owner.'
    }
    $record = Get-Content -LiteralPath (Join-Path $folder 'change.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $copy = Join-Path $folder 'original.bin'
    if ($record.Id -ne $BackupId.ToString() -or [IO.Path]::GetFileName($record.Path) -ne 'web.config' -or
        (Get-NGFileHash $copy) -ne $record.Before -or (Get-NGFileHash $record.Path) -ne $record.After) {
        throw 'Backup or current configuration differs. Review manually.'
    }
    if ($Apply -and $PSCmdlet.ShouldProcess($record.Path,'Back up current config and restore original bytes')) {
        Set-NGConfigFile $record.Path $record.After ([IO.File]::ReadAllBytes($copy)) 'Restore'
    } else { [pscustomobject]@{Preview=$true; Path=$record.Path; BackupId=$BackupId} }
}
