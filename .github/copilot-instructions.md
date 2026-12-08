# GitHub Copilot 倉庫級指令 (Swarm Edition)

本倉庫提供一套面向多 AI 編碼助手（Gemini / Claude / Codex / Grok / Cursor / Copilot）的可維護配置與 Swarm 協作體系。你在本倉庫或目標專案內工作時，必須優先遵守以下約定：

## 多模型 Swarm 協作流程

1. **指揮協調 (Grok)**：拆解需求、判斷風險等級、檔案分工。
2. **技術文件與規格 (Claude)**：產出 `docs/specs/<feature>.spec.md`，鎖定 API 契約、DB Schema 與驗收標準。
3. **開發 (Claude + Gemini)**：Claude 做核心與高風險部分，Gemini 做 frontend、低風險後端、測試與文件，輸出 `docs/specs/<feature>.impl.md`。
4. **驗收 (Codex)**：單一關審查契約與邊界反例，僅高風險加紅隊；通過後方可交付。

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
