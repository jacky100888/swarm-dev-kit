---
description: 依據需求與契約實作、測試並交付驗收證據
argument-hint: "[功能描述 或 docs/specs/<feature>.spec.md 路徑]"
---

> 依 `swarm-workflow` 分工。核心與整合優先交 Codex-Dev，Gemini-Dev 可協作，只改分配給自己的檔案。新 UI 優先用 Stitch，Lulu 或負責的開發者可補位，保留設計依據並用瀏覽器驗證。

功能需求或規格路徑：「$ARGUMENTS」

---

## 執行流程

### 第 1 步：讀取技術規格與既有程式碼
1. 先讀既有需求與規格，核對 API、DB schema、分工和驗收條件。
2. 有契約缺口時先釐清，必要時交 Claude-Spec。改共用檔先列呼叫端及受影響的畫面、API 或帳本。
3. 讀取受影響的既有程式碼，確認統一回應格式、錯誤處理與命名風格。

### 第 2 步：防禦性實作（嚴格遵守約束）
- **不留佔位符**：提供完整可執行的程式碼，**嚴禁留下 `TODO`、`MVP` 或未實現的空函式**。
- **行數硬限制**：Java ≤ 300、Go ≤ 400、Vue/TSX ≤ 200、TS/JS/Python ≤ 300（排除空行與純註解）。超限前先拆分子模組。
- **禁止掩蓋錯誤**：嚴禁修改既有測試來適配錯誤程式碼；嚴禁開啟全域放行開關（如 `skipLibCheck`、`-DskipTests`、`@ts-nocheck`）。
- **作者署名**：新增檔案頭註解統一使用 `Jacky`（如 `@author Jacky`）；git commit 嚴禁添加 `Co-Authored-By` 或 AI 署名。

### 第 3 步：測試並交付獨立驗收
合併後同輪測過共用檔各呼叫端，再交 Claude-Accept 或備援獨立驗收。
1. 在終端機實際執行編譯、Linter 與單元測試（如 `go test ./...`、`mvn test`、`npm run build`），若失敗則自癒修復至綠燈。
2. 輸出（或寫入 `docs/specs/<feature>.impl.md`）以下結構化交接清單：
   - **【變更檔案與行數檢查表】**
   - **【Acceptance Criteria 逐項完成對照】**
   - **【測試執行指令與真實終端機輸出證據】**
   - **【請驗收者重點審查區塊與高風險 diff 範圍】**
