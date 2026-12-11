function Invoke-NGScan {
    [CmdletBinding()]
    param([string]$CsvPath,[string]$JsonPath)
    $machine = Get-NGHost
    Write-Warning '2012/R2 ESU ended 2026-10-13. Migrate to a supported OS and patch .NET. No patch or compromise verdict.'
    Add-Type -Path "$env:windir\System32\inetsrv\Microsoft.Web.Administration.dll"
    $manager = New-Object Microsoft.Web.Administration.ServerManager
    try {
        $rows = @(foreach ($site in $manager.Sites) {
            foreach ($app in $site.Applications) {
                Get-NGApplication $manager $site $app $machine
            }
        })
        $pools = @($manager.ApplicationPools | ForEach-Object { $_.Name })
        Write-Verbose ("All application pools: " + ($pools -join ', '))
    } finally { $manager.Dispose() }
    if ($CsvPath) { $rows | Export-Csv -LiteralPath $CsvPath -Encoding UTF8 -NoTypeInformation -NoClobber }
    if ($JsonPath) {
        $report = [ordered]@{Machine=$machine; Pools=$pools; Applications=$rows}
        $report | ConvertTo-Json -Depth 5 | Out-File -LiteralPath $JsonPath -Encoding utf8 -NoClobber
    }
    $rows
}
