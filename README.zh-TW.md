# NemesIIS Guard · v0.1 實驗版

[English](README.md)

**還在用 Windows Server 2012／2012 R2，最優先的處置是升級或遷移到仍受支援的 Windows Server。** 這兩版已於 2023 年 10 月 10 日結束延伸支援，ESU 也在 2026 年 10 月 13 日結束，早於 12 月的 .NET 安全更新。遷移前先限制不必要的外部存取。新主機應安裝適用的 Windows 和 .NET Framework 安全更新、重新啟動並驗證。若懷疑先前已遭入侵，另行調查，升級無法清除既有入侵。

本工具協助離線盤點 IIS、評估 NemesIIS（CVE-2026-142748）相關風險與查閱可疑紀錄。**無法修補漏洞、證明主機安全或排除入侵。** 僅供授權環境使用，不含攻擊範例、主動探測或記憶體修補。

## 先唯讀試跑

將專案複製到測試機，在專案根目錄以系統管理員開啟 64 位元 Windows PowerShell 5.1。需安裝 IIS 管理指令碼及工具。2012 原附 PowerShell 3.0，R2 原附 4.0，必要時先另行安裝 WMF 5.1。執行時不需從網路安裝模組。盤點與變更只接受 2012／R2，日誌可複製到其他 Windows 電腦離線分析。

請替換站名及日誌路徑。報告包含內部路徑與繫結，請妥善保管，每次使用新檔名。

~~~powershell
Import-Module .\src\NemesIISGuard.psd1
Invoke-NGScan -CsvPath .\inventory.csv -JsonPath .\inventory.json |
    Format-Table Site,Application,Priority,Stack,TargetFramework,BindingScope
Invoke-NGDetect -LogPath 'C:\logs\example.log' -Verbose
Invoke-NGDetect -Events -Since (Get-Date).AddDays(-2)
Invoke-NGMitigate -Site 'Demo' -Application '/'
Invoke-NGMitigate -Site 'Demo' -Application '/' -Apply -WhatIf
~~~

每個應用程式一列，JSON 另列全部集區。處理常式可能繼承自上層，只能推估應用類型。混合站台、自訂處理常式及 Unknown 都需人工確認。NonLoopback 不代表公網可達，Loopback 也可能經反向代理對外。修補狀態一律顯示未驗證。即使目標版本達 4.6.2，仍須評估風險。

## 選用調整與回復

先在複製環境驗證。修改 httpRuntime 可能影響相容性、觸發應用程式重新啟動，造成記憶體中的工作階段遺失。請另做完整備份、安排維護時間，變更後測試登入、上傳及主要功能。記下備份 ID，最後兩行僅在需要回復時執行。

~~~powershell
$change = Invoke-NGMitigate -Site 'Demo' -Application '/' -Apply
$change.Id
Restore-NGConfig -BackupId $change.Id
Restore-NGConfig -BackupId $change.Id -Apply
~~~

預設只預覽，需明確加上 -Apply 並通過確認才寫入。可指定多個完整站名與一個應用路徑。僅處理判定為 System.Web、使用 CLR v4、已安裝 .NET 4.6.2 以上，且目標版本偏低或未設定的應用。這項相容性設定只能降低部分風險，無法取代安全更新。工具不會自動修改 Request Filtering 或 WAF。

詳見[偵測限制與 WAF 示意](detections/iis-log-queries.md)及 [Sigma 規則](detections/nemesiis.sigma.yml)。查無命中也可能是紀錄不足。目前只做過本機模擬測試，尚未完成 IIS 實機驗證。依 MIT 授權按現況提供，不附保證。

[Microsoft Lifecycle](https://techcommunity.microsoft.com/blog/azurearcblog/end-of-lifecycle-for-windows-server-2012-and-2012-r2/4564611) · [MSRC CVE-2026-142748](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748) · [Akamai](https://www.akamai.com/blog/security-research/cve-2026-142748-unauthenticated-rce-nemesiis) · [FAQ](docs/FAQ.md) · [MIT](LICENSE)
