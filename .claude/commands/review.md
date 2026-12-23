---
description: Swarm 獨立驗收（架構契約、邊界反例與高風險加驗）
allowed-tools: Bash(git diff:*), Bash(git status:*), Bash(git log:*), Bash(git show:*), Bash(git rev-parse:*), Read, Glob, Grep
argument-hint: "[full|quick|security|backup] [commit-hash] 預設 full"
---

> 依 `swarm-workflow` 由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。對照需求、契約、實際 diff 和測試輸出，不改碼。確認修 bug 有先失敗再轉綠的證據，共用檔的呼叫端已合併同輪測過。

參數值：「$ARGUMENTS」

---

## 審查模式

- `/review` 或 `/review full` → **全量驗收**（架構契約 + 邊界反例）
- `/review quick` → 快速檢視，不取代必要驗收
- `/review security` → 權限、金流、schema migration、併發或風險不明時，加 Daybreak-Red 一次，只提供相關 diff
- `/review backup` → Claude-QA（Claude 訂閱 Sonnet 5.6 High）備援。額外複核限 Jacky 點名。

---

## 驗收檢查清單

### A. 架構與契約 (Architecture & API Contract)
1. **規格與契約對齊**：是否符合已確認的需求與契約（如 `docs/specs/<feature>.spec.md`）中的 API 路徑、Request/Response 結構、統一回應包裝與分頁格式？有無用前端臨時相容掩蓋後端格式失配？
2. **防禦性規範與行數限制**：
   - 單檔有效行數是否控制在硬限制內（Java ≤ 300 / Go ≤ 400 / Vue·TSX ≤ 200 / TS·JS·Python ≤ 300）？
   - 是否存在 `TODO` / `MVP` 佔位符、被竄改的測試、或全域放行開關（`skipLibCheck`、`-DskipTests`）？
3. **安全與資源管理**：多租戶 `tenant_id` 隔離、權限校驗、SQL 注入防護、DB Connection / Stream / Context 釋放是否完整？

### B. 邊界與反例 (Edge Cases)
1. **極端輸入與型別邊界**：`nil`/`null`/`undefined`、空陣列 `[]`、超長字串、負數與 `0`、跨時區日期切點、浮點數金額精度損失。
2. **併發與競態條件 (Race Condition)**：使用者連點重複提交（冪等性缺失）、併發扣減庫存/餘額、Goroutine/Thread 共享狀態未加鎖、分佈式鎖過期或死鎖。
3. **效能與資源耗盡**：迴圈內查 DB / 呼叫 RPC (N+1 問題)、未分頁全表載入導致 OOM、大檔案匯出未走流式處理。
4. **半途失敗與髒資料**：外部第三方 API 超時或失敗時，本地 DB Transaction 與 Redis 快取是否不一致？

---

## 輸出格式（可同步寫入 `docs/specs/<feature>.verify.md`）

```markdown
# 驗收報告

- **總體結論**：`APPROVED` 或 `REJECTED`（退回原開發者）

## 1. 架構與契約結論 (`PASS` / `FAIL`)
- [列出通過項與違規項，違規項必須附帶 `檔案路徑:行號` 與修復要求]

## 2. 邊界與反例結論 (`PASS` / `FAIL`)
- [列出構造的反例觸發路徑、`檔案路徑:行號`、風險等級 (P0/P1/P2) 與最小修復程式碼建議]

## 3. 可重現的退件與回歸（附測試或操作、預期與實際結果，無法重現則列建議。原開發者修正後，複驗失敗項目與直接影響的路徑，依風險擴大回歸）
1. `[P0] path/to/file:L123` — 問題描述與具體修正指令
```
