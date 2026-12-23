# GitHub Copilot 倉庫級指令 (Swarm Edition)

本倉庫提供一套面向多 AI 編碼助手（Gemini / Claude / Codex / Cursor / Copilot）的可維護配置與 Swarm 協作體系。你在本倉庫或目標專案內工作時，必須優先遵守以下約定：

## Swarm 協作

Lulu 用目前對話的模型統籌、執行與彙整，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一角色處理同一任務時優先延續對話。依目標、風險、額度與可用性分工，保留成員預設。
需要規格時優先交 Claude-Spec。Codex-Dev 主責核心與整合，Gemini-Dev 可協作 frontend、低風險功能與文件。UI 優先沿用設計或使用 Stitch，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
修 bug 先寫能重現的失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪測過。由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。高風險或風險不明加 Daybreak-Red 一次。退件須可重現，複驗涵蓋受影響路徑。

詳細流程見 `swarm-workflow.instructions.md`。

## 工作方式與品質底線

- 若專案存在 `.codegraph/`，改碼前優先以 CodeGraph 查詢依賴與影響範圍；實作貫徹 Ponytail 精簡安全紀律（最小必要改動，絕不省略校驗、錯誤處理與安全測試）。
- 先閱讀相關程式碼、規格和腳本，再做最小改動；優先複用既有模式，不擅自擴充需求。
- 前後端聯調異常時，先核對 API 契約與統一回應格式，不以前端容錯長期掩蓋後端失配。
- 嚴禁透過修改測試或開啟全域放行開關（如 `skipLibCheck`、`-DskipTests`、`@ts-nocheck`）掩蓋錯誤。
- 嚴禁保留 TODO/MVP 佔位符；嚴禁在 git commit 添加 Co-Authored-By 或 AI 署名。
- 單檔案行數硬限制：Java ≤ 300、Go ≤ 400、Vue/TSX/JSX ≤ 200、TS/JS/Python ≤ 300。

## 協作與輸出

- CRITICAL: 預設一律使用 **繁體中文（台灣習慣用語，zh-Hant-TW）** 回覆、撰寫註解與 commit message；技術術語、程式碼識別符、日誌與協議欄位保持英文原文。
- 文件和程式碼中的作者署名統一使用 `Jacky`（Java 檔案頭註解統一使用 `@author Jacky`）。
