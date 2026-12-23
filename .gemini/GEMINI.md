@./rules/file-size-limit.md
@./rules/frontend-style.md
@./rules/defensive.md
@./rules/ops-safety.md
@./rules/doc-sync.md
@./rules/chinese-language.md

# GEMINI.md - Gemini Swarm 協同開發與智能工作規則

版本：v2.0
作者：Jacky
更新：2026-12-16

---

## 溝通語言 (Communication)

> CRITICAL: You MUST respond in Traditional Chinese (zh-Hant-TW) at ALL times unless explicitly requested otherwise.
> 詳細規範見 `rules/chinese-language.md`。預設使用繁體中文（台灣習慣用語），技術術語保持英文原文。

---

## Swarm 協同開發

Lulu 用目前對話的模型統籌、執行與彙整，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一角色處理同一任務時優先延續對話。依目標、風險、額度與可用性分工，保留成員預設。
需要規格時優先交 Claude-Spec。Codex-Dev 主責核心與整合，Gemini-Dev 可協作 frontend、低風險功能與文件。UI 優先沿用設計或使用 Stitch，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
修 bug 先寫能重現的失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪測過。由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。高風險或風險不明加 Daybreak-Red 一次。退件須可重現，複驗涵蓋受影響路徑。

Gemini-Dev 只修改分配的檔案，交接變更與實測結果。遇到契約問題回報 Lulu。詳見 `swarm-workflow`。

---

## UI 風格與審美約束 (UI Style)

- **核心風格**：預設使用 **Element Plus** 主題，保持簡潔、專業、剋制的企業後臺風格。
- **嚴格禁止**：嚴禁生成帶有「AI 風格」的炫酷 UI。禁止使用藍紫色霓虹漸層、發光描邊、玻璃擬態（glassmorphism）、賽博風或暗黑科技風。
- **視覺降噪**：禁止在大面積背景使用漸層或裝飾性幾何圖形。

---

## 技術棧預設偏好 (Tech Stack)

- **後端框架**：Go (`Gin` + `GORM`)、Java (`Spring Boot`)、資料庫 (`SQLite` / `MySQL` / `PostgreSQL`)、快取 (`Redis`)。
- **前端框架**：優先使用 **Vue 3 (Composition API)** + **TypeScript** + **Pinia** + 原生 Scoped CSS（除非專案已有 Tailwind 規範）。

---

## 核心原則與防禦策略

> 詳細規範見 `rules/defensive.md` 和 `rules/file-size-limit.md`

- **品質底線**：嚴禁竄改測試、嚴禁幽靈程式碼、嚴禁在 git commit 添加 Co-Authored-By 或 AI 元資料。提供完整實現，**嚴禁使用 MVP、佔位符或 TODO**。
- **行數約束（全域生效）**：`rules/file-size-limit.md` 已透過 `@import` 自動載入。Java ≤ 300 / Go ≤ 400 / Vue·TSX ≤ 200 / TS·JS·Python ≤ 300 為預設閾值，新建檔案預估超限必須先拆分骨架，禁止「先寫完再拆」。
- **流式匯出安全**：當收到包含資料匯出、Excel/CSV 下載、PDF 報表生成的需求時，必須主動載入 `streaming-export-safety` 規範。

---

## 工具鏈與自癒能力 (Self-Healing & Fail-Fast)

### 1. 工具選擇優先級
- **程式碼影響分析**：若專案存在 `.codegraph/`，優先使用 `codegraph_explore` 盤點呼叫鏈與受影響模組（無則跳過）。
- **寫碼與審查紀律**：貫徹 Ponytail 精簡安全原則（最小必要改動，絕不省略驗證、錯誤處理與安全測試）。
- **文件查詢**：首選 `context7`（精準溯源）。
- **任務規劃**：複雜重構優先使用 `sequentialthinking` 或原生推理。
- **頁面審計**：前端佈局問題首選 `chrome-devtools`。

### 2. 網路異常與防掛起機制 (Anti-Hang) ⚠️
當呼叫外部工具遇到**逾時、網路斷開或無回應**時：
- **立即中止**：嚴禁死迴圈重試或靜默等待。
- **自動降級 (Fallback)**：向使用者說明逾時原因後，主動改用本地 `read_file` / ` ripgrep` 檢索與標準推理繼續推進任務。

---

## 工程執行邏輯

- **資料對齊**：修改 API 前必須先讀取後端 Handler 確認真實 JSON 結構與統一回應格式。
- **寫入安全**：多行程式碼寫入強制使用檔案寫入工具，確認落盤成功。
- **LSP 導航**：大型專案查找引用優先使用 `gopls` 等 LSP 工具。

---

> 📋 本回覆遵循：`defensive` - [章節]

---

## Agent Skills 命名空間隔離 (Skill Namespace Isolation) ⚠️

- **`~/.agents/skills/cc-*` 是 Codex 專用 skill**，不是 Gemini 的 workflow 入口。
- **Gemini 的路徑約定**：
  - 任務與規格檔案 → `docs/specs/` 或 `.gemini/tasks/`（不得寫入 `.codex/tasks/`）
  - 命令實現 → `.gemini/commands/*.toml`（權威 workflow）
- **領域知識類 skill 可正常共用**：`go-dev`、`java-dev`、`python-dev`、`frontend-dev`、`bash-style`、`ops-safety`、`api-design-safety`、`swarm-workflow` 等無 `cc-` 前綴的領域 skill 為各平台共用，可按需載入。
