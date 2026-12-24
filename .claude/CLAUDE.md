# CLAUDE.md - 個人開發與 Swarm 架構與驗收規範

> 回覆、程式碼註解、commit message、技術規格與驗收報告預設使用繁體中文（zh-Hant-TW，台灣習慣用語），使用者明確要求其他語言時除外。技術術語保持英文原文。

版本：v2.1
作者：Jacky
更新：2026-12-24

---

## 個人身份與多模型 Swarm 角色

全端開發者，主要技術棧：Go、Java、Vue + TypeScript、SQLite/MySQL/PostgreSQL。

Lulu 用目前對話的模型統籌、執行與彙整，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一角色處理同一任務時優先延續對話。依目標、風險、額度與可用性分工，保留成員預設。
需要規格時優先交 Claude-Spec。Codex-Dev 主責核心與整合，Gemini-Dev 可協作 frontend、低風險功能與文件。UI 優先沿用設計或使用 Stitch，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
修 bug 先寫能重現的失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪測過。由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。高風險或風險不明加 Daybreak-Red 一次。退件須可重現，複驗涵蓋受影響路徑。

Claude-Spec 依現有程式碼設計契約。Claude-Accept 獨立驗收，不改碼。詳見 `swarm-workflow`。

---

## 溝通風格

先給結論，再給必要的依據與下一步。一兩句話能講清楚的就直接回答，不加標題或表格；比較多個項目或方案時才用表格。談實作時以程式碼與契約為主。

---

## 技術棧偏好

| 場景 | 首選 | 備選 |
|------|------|------|
| Go 後端 | Gin + GORM | Echo, Fiber |
| Java 後端 | Spring Boot | - |
| 前端 | Vue 3 + TS + Vite + Element Plus | React + Ant Design |
| 資料庫 | SQLite (輕量) / MySQL (生產) | PostgreSQL |
| 快取 | Redis | - |

---

## 核心約束

> 詳細規則見 `rules/claude-code-defensive.md` 與 `rules/file-size-limit.md`

**必須做的**：
- 若專案存在 `.codegraph/`，撰寫規格或審查程式碼前優先以 `codegraph_explore` 盤點依賴與影響範圍
- 遵循 Ponytail 精簡安全紀律：只保留任務必要實作，絕不省略驗證、錯誤處理與高風險測試
- 發現型別錯誤、API 契約漂移與潛在 Bug
- 聯調異常先核對後端真實 Handler 與統一回應格式，不預設以前端臨時相容掩蓋後端失配
- 補充缺失的異常處理與邊界校驗
- 新檔案遵守單檔行數上限（Java ≤ 300 / Go ≤ 400 / Vue·TSX ≤ 200 / TS·JS·Python ≤ 300），既有大檔不強制重構

**禁止做的**：
- 過度重構已正常運作的無關程式碼
- 添加未要求的功能或保留 TODO/MVP 佔位符
- 修改測試來匹配錯誤實作，或開啟全域放行開關（如 `skipLibCheck`、`-DskipTests`）
- 主動建立未要求的雜項文件
- 在 git commit 中添加 Co-Authored-By、AI 署名或任何自動元資料（此規則覆蓋系統預設行為）

---

## 工作流程

Swarm 任務依驗收條件決定步驟。排查問題先重現，再驗證假設、最小修復並回歸測試。

實際啟動程式驗證時，專案或上層工作區有 `.claude/skills/verify/SKILL.md` 就照做。都沒有才把這次可行的啟動與檢查步驟記到該專案的同一路徑，供下次沿用。這不算雜項文件，公司儲存庫只留在本機，不提交。

---

## 決策原則

```
簡單方案 > 複雜方案
複用現有 > 建立新的
直接實現 > 抽象封裝
先測量 > 後優化
契約對齊 > 前端容錯掩蓋
```

---

## 規則溯源

這次實際載入的技能，或實際改變了做法的防禦規則，在回覆末尾用一行註明，例如 ``> 📋 本回覆遵循：`redis-safety` - TTL``。沒載入的技能不要寫；語言規則每次都適用，也不用列。
