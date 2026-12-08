# swarm-dev-kit skill 使用盤點（2026-12-08）

依據：
1. `tools/sync-skill.sh`／`sync-config.sh` 是否同步安裝到各平台
2. Jacky.local `~/projectworkspace` 專案技術棧
3. skill 觸發方式與現況工作流（Swarm、Stitch 出 UI）

判定：**常用**／**偶用**／**很少用**／**疑似未用**

## 總表

| skill | 判定 | 主要依據 |
|---|---|---|
| swarm-workflow | 常用 | OpenMausBot Swarm 日常流程 |
| java-dev | 常用 | hope／zjdz／Lawbroker／ezza／phonesoon／payment-starter 等 Java 專案 |
| frontend-dev | 常用 | hope／zjdz Vue 前後台 |
| ops-safety | 常用 | 同步為各平台 rules／hooks 底線 |
| bash-style | 常用 | rules／hooks 常駐 |
| size-check | 常用 | 單檔行數硬限制常駐 |
| code-quality-principles | 常用 | 防禦性底線，跨專案 |
| refactor-safety | 偶用 | 大型重構才深度用到 |
| field-mapping-safety | 偶用 | 多貨幣／後管欄位對齊 |
| time-zone-safety | 偶用 | 排程、UTC／台灣時間 |
| query-performance-safety | 偶用 | 列表／報表優化 |
| redis-safety | 偶用 | 有快取／鎖時 |
| async-task-pattern | 偶用 | 背景／非同步任務 |
| api-design-safety | 偶用 | 新 API／契約 |
| external-system-debugging | 偶用 | 外部系統聯調 |
| payment-callback-safety | 偶用 | 有金流 starter，非每日 |
| python-dev | 偶用 | trade-signal／腳本；主業偏 Java／Vue |
| multi-tenant-safety | 很少用 | 有多商戶場景，未必每次觸發 |
| storage-url-safety | 很少用 | 少見獨立對象儲存 URL 主題 |
| streaming-export-safety | 很少用 | 匯出／串流不常見 |
| api-proxy-safety | 很少用 | 代理／閘道需求少 |
| ui-ux-pro-max | 很少用 | UI 現況走 Stitch；日常已有 frontend-dev |
| go-dev | 疑似未用 | projectworkspace 未見 Go 專案 |
| rust-dev | 疑似未用 | projectworkspace 未見 Rust／Cargo 專案 |

## 建議

1. 可改 optional／降載預設同步：`go-dev`、`rust-dev`、`ui-ux-pro-max`、`streaming-export-safety`、`api-proxy-safety`、`storage-url-safety`。
2. 維持預設：`swarm-workflow`、`java-dev`、`frontend-dev`、`ops-safety`、`bash-style`、`size-check`、`code-quality-principles`。
3. 本表依本機專案棧與工作流推估，非實際 skill 觸發遙測。
