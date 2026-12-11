# Review signals / 調查線索

Use W3C logs with a #Fields header and cs-uri-stem. The reader checks the whole file, including header changes. Review the original line locally by record number. Correlate UTC time, client, response and host telemetry. A hit can be benign. Query strings and request bodies are outside coverage.

使用含 #Fields 與 cs-uri-stem 的 W3C 紀錄。依行號回查原始資料，交叉比對 UTC 時間、來源、回應及主機事件。掃描涵蓋整份檔案，未包含查詢字串與本文。命中仍可能是正常請求。

## WAF example / WAF 示意

Vendor-neutral pseudocode for evaluation only. Start in log mode, replay normal traffic and review false positives before enforcement. IIS Request Filtering has different matching semantics. Do not paste this into web.config.

以下為概念示例。先以記錄模式評估正常流量與誤判。IIS Request Filtering 的比對方式不同，請勿直接貼入 web.config。

```text
WHEN normalized_path contains parent-directory segments
 AND normalized_path contains Unicode quotation marks
THEN log for review
```

[Microsoft Azure WAF guidance](https://techcommunity.microsoft.com/blog/azurenetworksecurityblog/addressing-nemesiis-cve-2026-142748-upgrade-guidance-and-azure-waf-mitigations/4580359)
