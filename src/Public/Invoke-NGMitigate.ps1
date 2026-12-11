function Invoke-NGMitigate {
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
    param([Parameter(Mandatory)][string[]]$Site,[Parameter(Mandatory)][string]$Application,[switch]$Apply)
    $rows = @(Invoke-NGScan)
    foreach ($name in $Site | Select-Object -Unique) {
        $row = @($rows | Where-Object { $_.Site -eq $name -and $_.Application -eq $Application })
        if ($row.Count -ne 1) { Write-Warning "No unique application for $name $Application"; continue }
        $plan = Get-NGChange $row[0] $rows
        if (-not $plan) { Write-Warning "Skipped $name $Application. Check eligibility in README."; continue }
        if ($Apply -and $PSCmdlet.ShouldProcess($plan.Path,'Back up and set httpRuntime targetFramework to 4.6.2')) {
            Set-NGConfigFile $plan.Path $plan.Hash $plan.Bytes 'Harden'
        } else {
            [pscustomobject]@{Preview=$true; Path=$plan.Path; From=$row[0].TargetFramework; To='4.6.2'}
        }
    }
}
