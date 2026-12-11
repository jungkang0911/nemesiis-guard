function Get-NGHost {
    $os = Get-CimInstance Win32_OperatingSystem
    if ($os.ProductType -eq 1 -or $os.BuildNumber -notin '9200','9600') {
        throw 'Only Windows Server 2012 and 2012 R2 are supported.'
    }
    if (-not [Environment]::Is64BitProcess -or $PSVersionTable.PSEdition -ne 'Desktop') {
        throw 'Use 64-bit Windows PowerShell 5.1.'
    }
    $release = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release -ErrorAction SilentlyContinue).Release
    $framework = 'Unknown'
    foreach ($entry in @('533320:4.8.1','528040:4.8','461808:4.7.2','461308:4.7.1','460798:4.7','394802:4.6.2','394254:4.6.1','393295:4.6','379893:4.5.2','378675:4.5.1','378389:4.5')) {
        $threshold,$label = $entry.Split(':')
        if ([int]$release -ge [int]$threshold) { $framework = $label; break }
    }
    [pscustomobject]@{ OS=$os.Caption; Release=$release; Framework=$framework }
}

function Get-NGBindingScope($Bindings) {
    $scope = 'Unknown'
    foreach ($binding in $Bindings) {
        if ($binding.Protocol -notin 'http','https') { continue }
        $ip = $binding.EndPoint.Address
        if (-not $ip) { return 'Unknown' }
        if (-not [Net.IPAddress]::IsLoopback($ip)) { return 'NonLoopback' }
        $scope = 'Loopback'
    }
    $scope
}

function Get-NGApplication($Manager,$Site,$App,$Machine) {
    $pool = $Manager.ApplicationPools[$App.ApplicationPoolName]
    $kind = 'Unknown'
    $target = 'Unknown'
    $systemWeb = 'Unknown'
    $scope = 'Unknown'
    try { $scope = Get-NGBindingScope $Site.Bindings } catch { Write-Warning 'Cannot resolve binding address.' }
    try {
        $config = $Manager.GetWebConfiguration($Site.Name,$App.Path)
        $handlers = $config.GetSection('system.webServer/handlers').GetCollection()
        $modules = @($handlers | ForEach-Object { $_['modules'] })
        $web = @($handlers | Where-Object {
            $_['type'] -match '^System\.Web\.' -or $_['scriptProcessor'] -match 'aspnet_isapi\.dll'
        }).Count -gt 0
        $core = $modules -match 'AspNetCoreModule'
        $asp = @($handlers | Where-Object { $_['path'] -eq '*.asp' }).Count -gt 0
        $systemWeb = if ($web) { 'Possible' } else { 'NotObserved' }
        $kind = if ($core -and $web) { 'Mixed' } elseif ($core) { 'ASP.NET Core' }
            elseif ($web) { 'System.Web' } elseif ($asp) { 'Classic ASP' }
            elseif ($modules -match 'StaticFileModule') { 'Static' } else { 'Unknown' }
        if ($web) {
            $value = $config.GetSection('system.web/httpRuntime')['targetFramework']
            $target = if ($value) { [string]$value } else { 'Unset' }
        }
    } catch { Write-Warning 'Incomplete effective IIS configuration. Review manually.' }
    $review = if ($systemWeb -eq 'Possible') {
        if ($scope -eq 'NonLoopback') { 'Urgent' } else { 'High' }
    } elseif ($kind -eq 'Unknown') { 'Unknown' } else { 'Review' }
    $legacy = if ($target -eq 'Unset') { 'Unset' }
        elseif ($target -notmatch '^\d+\.\d+(\.\d+)?$') { 'Unknown' }
        elseif ([version]$target -lt [version]'4.6.2') { 'Below462' } else { 'AtLeast462' }
    [pscustomobject]@{
        Site=$Site.Name; Application=$App.Path; Priority=$review; Stack=$kind
        SystemWeb=$systemWeb; TargetFramework=$target; TargetCheck=$legacy
        BindingScope=$scope; Bindings=($Site.Bindings.BindingInformation -join '; ')
        Pool=$App.ApplicationPoolName; CLR=$pool.ManagedRuntimeVersion
        OS=$Machine.OS; Framework=$Machine.Framework; Release=$Machine.Release
        ESUEnd='2026-10-13'; PatchState='Unverified'; Action='Migrate OS and patch .NET'
        PhysicalPath=[Environment]::ExpandEnvironmentVariables([string]$App.VirtualDirectories['/'].PhysicalPath)
    }
}
