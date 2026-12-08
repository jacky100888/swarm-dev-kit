---
name: project-scan
description: 掃描當前倉庫並生成或更新項目級 AGENTS.md / README.md / 全套腳手架文件（restart.sh、ignore、Dockerfile、docker-compose），適用於顯式 project-scan、項目認知初始化或刷新項目級 Codex 上下文的場景。
---

# Project Scan

當用戶明確要求 `project-scan`、掃描項目、生成項目級 `AGENTS.md`、生成或刷新 `README.md`，或刷新項目級 Codex 上下文時，使用本技能。

不要用於：

- feature 開發或 bug 修復
- 無確認地覆蓋已有 `AGENTS.md`、`README.md`、`Dockerfile` 或腳本

## 必須生成的文件清單

掃描結束後，預設按以下清單一次性補齊項目腳手架（已存在的逐個詢問"覆蓋 / 跳過 / 增量更新"）：

| 序號 | 文件 | 用途 |
|------|------|------|
| 1 | `AGENTS.md` | 項目級 Codex 上下文 |
| 2 | `README.md` | 項目說明 |
| 3 | `restart.sh` | 前後端打包 + 啟動腳本 |
| 4 | `.claudeignore` | Claude Code 忽略 |
| 5 | `.geminiignore` | Gemini CLI 忽略（內容複製自 `.claudeignore`） |
| 6 | `.gitignore` | Git 忽略 |
| 7 | `.dockerignore` | Docker 忽略 |
| 8 | `Dockerfile` | 容器構建 |
| 9 | `docker-compose.yml` | 容器編排 |

清單不可縮減；與 Claude `/project-scan`、Cursor 同名命令的產出對齊。

## 核心方式

1. 先掃描倉庫中的關鍵信號文件和目錄，區分"明確識別"的事實與"基於結構的推斷"。
2. 預設確保項目級 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/` 存在；若項目根目錄寫入觸發權限邊界，先走平台審批，不靜默跳過。
3. 讀取根目錄現有 `AGENTS.md`、`README.md`、`.claude/CLAUDE.md`，並複用 `cc-project-init/assets/AGENTS.project.md` 作為 `AGENTS.md` 模板來源。
4. 先輸出掃描摘要（含技術棧識別表 + 文件存在情況表），再追問 3-5 個關鍵問題：項目一句話描述、是否生成全套腳手架、已存在文件的處理策略（覆蓋 / 增量 / 跳過）、Docker 暴露端口、API 契約確認。
5. **AGENTS.md / README.md 寫入策略**：
   - 不存在 → 基於模板生成
   - 已存在且包含 `<!-- AUTO:* -->` 區塊 → 優先增量更新自動區塊，保留手寫內容
   - 已存在但無自動區塊 → 必須先讓用戶選擇"首次全量重建 / 追加自動區塊 / 跳過"
6. **腳手架文件寫入策略**（restart.sh / ignore / Dockerfile / docker-compose）：
   - 不存在 → 從 `cc-project-init/assets/` 選模板按技術棧渲染後落盤
   - 已存在 → 詢問"覆蓋 / 跳過"，不靜默覆蓋
   - `.geminiignore` 內容必須與 `.claudeignore` 保持一致
7. `restart.sh` 落盤後必須 `chmod +x`。
8. 模板選擇規則參見 `cc-project-init/references/template-selection.md`；忽略文件內容規範參見 `references/scaffold-files.md`。
9. 完成後輸出摘要：已生成文件、已跳過文件、已補齊的 `.codex` 骨架，以及仍需用戶補充的項目事實。

## 協作約束

- 項目級 `AGENTS.md` 模板資產複用 `cc-project-init/assets/AGENTS.project.md`
- 腳手架模板複用 `cc-project-init/assets/`（`restart-go.sh.tmpl`、`Dockerfile-go.tmpl`、`docker-compose-*.yml.tmpl`、`gitignore-go.tmpl`、`dockerignore.tmpl` 等）
- `README.md` 生成和更新遵循 `references/readme-update.md`
- 後續 feature 任務持久化依賴 `new-feature`
- 若涉及接口契約總結或列表/分頁/篩選結構判斷，遵循 `cc-api-contract-safety` 的方式，不臆測響應結構

## 輸出要求

- 明確區分"掃描識別"與"待確認項"
- 明確說明每個文件採用"新建 / 增量更新 / 首次全量重建 / 追加自動區塊 / 覆蓋 / 跳過"中的哪一種
- 若補齊了 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/`，必須明確說明
- 若已有文件用戶選擇跳過，要說明後續風險
- 若接口契約無法從程式碼或文件確定，在 `AGENTS.md` 中標註"待用戶確認"，不要偽造規範
- 若無法可靠確認啟動方式、端口、部署方式或許可證，`README.md` 中必須標註"待確認"，不要編造命令
- 若倉庫無 `Cargo.toml`、`go.mod`、`pom.xml`、`package.json` 之一可推斷技術棧，必須先和用戶確認目標技術棧，再選模板，避免按錯棧生成腳手架

## 按需展開

- 掃描項：`references/scan-checks.md`
- 自動區塊：`references/agents-blocks.md`
- 重建策略：`references/rebuild-strategy.md`
- README 更新：`references/readme-update.md`
- 腳手架文件清單與忽略文件規範：`references/scaffold-files.md`
- 模板選擇：`cc-project-init/references/template-selection.md`
