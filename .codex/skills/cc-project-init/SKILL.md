---
name: project-init
description: 結構化新項目初始化工作流，適用於顯式 project-init、倉庫開荒、生成項目級 AGENTS.md 或按技術棧落基礎腳手架文件的場景；不負責替用戶無差別覆蓋現有配置。
---

# Project Init

當用戶明確要求 `project-init`、`cc-project-init`、初始化新倉庫、生成項目級 `AGENTS.md`，或按技術棧補基礎腳手架時，使用本技能。

不要用於：

- 已成熟項目上的大規模重寫
- 代替 feature 開發或 bug 修復
- 無確認地覆蓋已有 `AGENTS.md`、`Dockerfile` 或腳本
- 為 Claude/Gemini 生成專屬配置文件
- 預設生成 `README.md` 這類掃描型項目文件；需要生成或刷新 README 時使用 `project-scan`

## 核心方式

1. 先讀取倉庫現狀，判斷是不是空倉庫、樣板倉庫，還是已有部分腳手架。
2. 優先從現有文件推斷技術棧，再只問缺失的關鍵信息：項目描述、啟動方式、資料庫遷移、額外約定、是否需要腳手架文件。
3. 需要項目級說明時，以 `assets/AGENTS.project.md` 為起點生成倉庫根目錄 `AGENTS.md`，內容聚焦項目特定約定，不重複用戶級全域規則；模板中的 `AUTO:*` 區塊可供後續 `project-scan` 增量刷新。若項目包含 Java 程式碼，需遵守項目署名約定。
4. 預設同時初始化項目級 `.codex/` 最小骨架：`.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/`，保證後續 `new-feature` 可直接持久化任務；若這些目錄已存在，則只補缺失項，不整目錄覆蓋。若項目根目錄本身沒有寫權限，必須先觸發平台原生審批流程；只有審批後仍失敗，才說明當前會話無法在該項目內初始化骨架。
5. 只有用戶明確要創建或補齊額外腳手架時，才從 `assets/` 選擇對應模板；不要預設把所有模板都寫進倉庫。
6. 如果目標文件已存在，先比較差異並說明保留/合併策略，避免整文件覆蓋。
7. 若用戶預期生成 `README.md`、技術棧摘要、目錄結構或快速開始說明，明確說明這是 `project-scan` 的職責，並建議繼續執行 `$project-scan`。
8. 完成後說明創建了哪些文件、哪些模板沒有使用，以及後續建議。

## 資源選擇

- 項目級說明模板：`assets/AGENTS.project.md`
- 項目級 `.codex` 骨架：`assets/codex-skeleton/`
- Go/Docker/compose/重啟腳本模板：按需從 `assets/` 選擇
- 具體選擇規則：`references/template-selection.md`

## 輸出要求

- 先說明識別到的項目形態和技術棧假設
- 只為用戶確認過的文件落盤
- 新建文件預設可直接用，但保留最少必要佔位符
- 明確指出哪些內容仍需用戶補充或替換
- 若用戶已執行 `tools/sync-config.sh`，必須明確說明項目級 `.codex` 骨架仍需在目標項目根目錄內由 `project-init` 或 `new-feature` 實際落盤，不要把用戶級 `~/.codex/project-template/.codex/` 當成已完成的項目初始化
