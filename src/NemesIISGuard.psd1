@{
    RootModule = 'NemesIISGuard.psm1'
    ModuleVersion = '0.1.0'
    GUID = '1ca8d688-5795-4cad-9d59-0f93209aba69'
    Author = 'nemesiis-guard contributors'
    Description = 'Offline IIS inventory, optional configuration hardening and log review for Windows Server 2012/R2.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Invoke-NGScan','Invoke-NGMitigate','Restore-NGConfig','Invoke-NGDetect')
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
}
