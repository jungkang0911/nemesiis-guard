# NemesIIS Guard · v0.1 experimental

[繁體中文](README.zh-TW.md)

**Prioritize migration to a supported Windows Server.** Windows Server 2012 and 2012 R2 extended support ended on 2023-10-10. ESU ended on 2026-10-13, before the December .NET security update. Restrict exposure while migrating. Apply applicable Windows and .NET Framework security updates on the destination, restart and verify. Investigate possible prior compromise separately.

This offline PowerShell tool inventories IIS applications and helps review signs of possible NemesIIS exposure (CVE-2026-142748). **It cannot patch the vulnerability, certify a host as safe or rule out compromise.** No exploit, active probe or memory patch. Use only on authorized systems.

## Read-only trial

Copy the repository to a lab host. Use elevated 64-bit Windows PowerShell 5.1 with IIS Management Scripts and Tools installed. Server 2012 shipped with PowerShell 3.0 and R2 with 4.0. Provision WMF 5.1 separately if needed. No Gallery modules required at runtime. Inventory and changes require 2012/R2. File analysis also works offline on a separate Windows workstation.

Replace example paths and names. Use new report filenames each time. Keep reports private.

~~~powershell
Import-Module .\src\NemesIISGuard.psd1
Invoke-NGScan -CsvPath .\inventory.csv -JsonPath .\inventory.json |
    Format-Table Site,Application,Priority,Stack,TargetFramework,BindingScope
Invoke-NGDetect -LogPath 'C:\logs\example.log' -Verbose
Invoke-NGDetect -Events -Since (Get-Date).AddDays(-2)
Invoke-NGMitigate -Site 'Demo' -Application '/'
Invoke-NGMitigate -Site 'Demo' -Application '/' -Apply -WhatIf
~~~

Each application gets a row. JSON also lists unused pools. Handler registrations indicate capabilities and may be inherited. Mixed and custom stacks require manual review. NonLoopback does not establish Internet reachability. Loopback can be proxied. Unknown requires investigation. Patch status is always unverified. A target of 4.6.2 or higher never clears a finding.

## Optional change and rollback

Test on a clone first. Changing httpRuntime can affect compatibility, restart the application and lose in-memory sessions. Schedule downtime, take an independent backup and test login, uploads and critical routes. Run the last two commands only to roll back.

~~~powershell
$change = Invoke-NGMitigate -Site 'Demo' -Application '/' -Apply
$change.Id
Restore-NGConfig -BackupId $change.Id
Restore-NGConfig -BackupId $change.Id -Apply
~~~

Only explicit -Apply with confirmation writes. Use exact site names (an array is accepted) and one application path. Only eligible CLR v4 System.Web applications with installed .NET 4.6.2+ and a lower or unset target are considered. Review skipped cases in the FAQ. This compatibility setting may reduce exposure to some paths. It does not install a fix. No automatic Request Filtering or WAF changes.

See [detection limits and WAF example](detections/iis-log-queries.md) and [experimental Sigma rule](detections/nemesiis.sigma.yml). No hits can also mean missing telemetry. Tested with local fixtures only. Live IIS validation pending. Provided as-is without warranty.

[Microsoft Lifecycle](https://techcommunity.microsoft.com/blog/azurearcblog/end-of-lifecycle-for-windows-server-2012-and-2012-r2/4564611) · [MSRC CVE-2026-142748](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748) · [Akamai](https://www.akamai.com/blog/security-research/cve-2026-142748-unauthenticated-rce-nemesiis) · [FAQ](docs/FAQ.md) · [MIT](LICENSE)
