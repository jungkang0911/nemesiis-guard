function Invoke-NGDetect {
    [CmdletBinding()]
    param([string[]]$LogPath,[switch]$Events,[datetime]$Since=(Get-Date).AddDays(-1))
    if (-not $LogPath -and -not $Events) { throw 'Specify -LogPath or -Events.' }
    foreach ($path in $LogPath) {
        $fields = @()
        $lineNo = 0
        $checked = 0
        $reader = [IO.File]::OpenText((Resolve-Path -LiteralPath $path).ProviderPath)
        try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $lineNo++
            if ($line -match '^#Fields:\s*(.+)') { $fields = $Matches[1] -split '\s+'; continue }
            if ($line -match '^#|^\s*$') { continue }
            $index = [array]::IndexOf($fields,'cs-uri-stem')
            if ($index -lt 0) { throw "Missing W3C cs-uri-stem at line $lineNo." }
            $parts = $line -split '\s+'
            if ($parts.Count -ne $fields.Count) { Write-Warning "Skipped malformed line $lineNo"; continue }
            $checked++
            $uri = $parts[$index]
            for ($i=0; $i -lt 2; $i++) { $uri = [uri]::UnescapeDataString($uri) }
            if ($uri -match '\.{2,}[/\\]' -and $uri -match '[\u2018-\u201f\uFF02\uFF07]') {
                [pscustomobject]@{Source=$path; Record=$lineNo; Signal='Path and Unicode punctuation'; Verdict='Review'}
            }
        }
        } finally { $reader.Dispose() }
        if (-not $checked) { Write-Warning "No usable records in $path" }
        Write-Verbose "$path checked $checked records"
    }
    if ($Events) {
        try {
            Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4688; StartTime=$Since} -ErrorAction Stop |
                ForEach-Object {
                    $data = @{}
                    foreach ($field in ([xml]$_.ToXml()).Event.EventData.Data) { $data[$field.Name] = $field.'#text' }
                    if ($data.ParentProcessName -match '\\w3wp\.exe$' -and
                        $data.NewProcessName -match '\\(cmd|powershell|pwsh|cscript|wscript)\.exe$') {
                        [pscustomobject]@{Source='Security'; Record=$_.RecordId; Signal='Worker launched shell'; Verdict='Review'}
                    }
                }
        } catch {
            if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw }
            Write-Warning 'No process creation events available in this time range.'
        }
        Write-Warning 'Older 4688 events often lack parent image names. Missing fields cannot be evaluated.'
    }
}
