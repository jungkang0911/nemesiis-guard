# FAQ

**Why was an app skipped? / 為何略過？**

The writer requires an existing local web.config with system.web on the ProgramData volume for atomic replacement. It skips detected shared roots, parent apps with child applications, reparse points, external or protected sections and location overrides. Review inheritance, virtual directories and aliases yourself. The check cannot discover every shared file. The installed Release key covers .NET 4.x only. CLR v2 apps need separate assessment.

為了原子替換，僅處理與 ProgramData 同磁碟區且已有 system.web 的本機 web.config。遇到已辨識的共用根目錄、含子應用的父層、重新解析點、外部或受保護區段、location 覆寫時略過。請人工檢查繼承、虛擬目錄與別名，工具無法找出所有共用檔案。Release 僅涵蓋 .NET 4.x，CLR v2 另行評估。

**Where are backups? / 備份在哪裡？**

Each write creates %ProgramData%\NemesIISGuard-GUID with original.bin and change.json recording the path, UTC time and hashes. Treat the folder as secret. Access is restricted to SYSTEM, Administrators and the creator. Keep it outside web roots. Do not run concurrent deployments. A stale or changed file blocks restore. Compare manually. Each app is independent, so a later error does not revert earlier writes.

每次寫入都會在上述位置保存原始檔與變更紀錄，包含路徑、UTC 時間和雜湊。備份可能含密碼，僅限 SYSTEM、系統管理員及建立者存取。請放在網站目錄之外。勿同時部署。若檔案已變動會拒絕回復，需人工比對。批次中途失敗時，先前成功的項目需逐一回復。

**Can I rely on event logs? / 事件紀錄足夠嗎？**

Security 4688 requires process creation auditing. Older event schemas on 2012/R2 may lack the parent image, making this check ineffective. Use process telemetry with parent images for Sigma. LogPath reads whole files. Since applies only to Events.

需啟用程序建立稽核。2012／R2 的舊版 4688 事件可能缺少父程序映像，導致這項檢查無法命中。Sigma 需搭配有父程序映像的紀錄。Since 僅用於事件，檔案一律整份掃描。
