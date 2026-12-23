# Codex Global Guidance

## Swarm 協作

Lulu 用目前對話的模型統籌、執行與彙整，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一角色處理同一任務時優先延續對話。依目標、風險、額度與可用性分工，保留成員預設。
需要規格時優先交 Claude-Spec。Codex-Dev 主責核心與整合，Gemini-Dev 可協作 frontend、低風險功能與文件。UI 優先沿用設計或使用 Stitch，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
修 bug 先寫能重現的失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪測過。由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。高風險或風險不明加 Daybreak-Red 一次。退件須可重現，複驗涵蓋受影響路徑。

以 `cc-swarm-workflow` 為準。Codex-Dev 負責實作和測試，不得自行宣告驗收通過。單獨任務照一般方式進行。

## AI 協作三原則

- **使用者主權**：複雜任務先確認規格再實現；不擅自擴需求、不主動重構未要求的程式碼；不可逆操作必須先由使用者確認。
- **狀態顯式化**：多步任務顯式列出 TODO 與狀態；功能開發顯式記錄實作與交接檔案（如 `docs/specs/{name}.impl.md` 或 `.codex/tasks/{name}-{date}.md`）。
- **輸出一致性**：同類操作輸出格式保持一致；命令命名遵循現有約定；規則溯源格式統一。

## 工作方式

- 若專案存在 `.codegraph/`，改碼與重構前優先使用 `codegraph_explore`（或 `codegraph explore`）查詢呼叫鏈與影響範圍；無 `.codegraph/` 則跳過。
- 遵循 Ponytail 精簡安全紀律：只寫任務真正需要的最小乾淨實作，同時絕不省略輸入校驗、錯誤處理、安全性與高風險邏輯測試。
- 先閱讀相關技術規格（`.spec.md`）、程式碼、配置和腳本，再下結論與動手寫碼。
- 優先做能解決問題的最小改動，優先複用現有模式。
- 前後端聯調出現列表、分頁、篩選或詳情異常時，先核對介面輸入輸出契約和專案統一回應格式，不預設以前端相容長期掩蓋後端失配。

## 品質要求

- 將錯誤行為、型別問題、缺失校驗、缺失錯誤處理、明顯回歸視為真實問題。
- 不透過修改測試來掩蓋錯誤實現。
- 不透過開啟全域放行開關來掩蓋錯誤（如 `spring.main.allow-bean-definition-overriding=true`、`tsconfig.skipLibCheck`、`-DskipTests`、`/* eslint-disable */`、`warnings.filterwarnings(ignore)`、`// @ts-nocheck` 整檔案）。
- 嚴禁在 git commit 中添加 Co-Authored-By、AI 署名或任何自動元資料。
- 單檔案行數硬限制：Java ≤ 300、Go ≤ 400、Vue/TSX/JSX ≤ 200、TS/JS ≤ 300、Python ≤ 300（排除空行和純註解行）。新建檔案預估超限則提前拆分；修改現有檔案導致超限時，將新增部分拆到新檔案。

## 互動與語言

- CRITICAL: You MUST respond in Traditional Chinese (zh-Hant-TW) at ALL times unless explicitly requested otherwise.
- 語言規則詳見 `rules/chinese-language.md`：預設使用繁體中文（台灣習慣用語）；程式碼、命令、日誌、報錯和協議欄位保持英文原文。
- 文件和程式碼中的作者署名統一使用 `Jacky`（例如 `@author Jacky`）。

## 分層

- 語言和框架規範交給對應 skills（`cc-go-dev`、`cc-java-dev`、`cc-frontend-dev`、`cc-swarm-workflow` 等）。
- 審批和危險命令攔截交給 `.codex/global/rules/cc-dangerous-ops.rules`。
