---
name: /project-scan
id: project-scan
category: 初始化
description: 掃描項目生成全套配置（Cursor rules / restart.sh / ignore / Docker）
---

掃描當前項目，自動識別技術棧並生成全套配置文件。

## 必須生成以下所有文件

| 序號 | 文件 | 用途 |
|------|------|------|
| 1 | `.cursor/rules/project.mdc` | 項目級 Cursor 規則 |
| 2 | `restart.sh` | 前後端打包+啟動腳本 |
| 3 | `.gitignore` | Git 忽略 |
| 4 | `.dockerignore` | Docker 忽略 |
| 5 | `Dockerfile` | 容器構建 |
| 6 | `docker-compose.yml` | 容器編排 |
| 7 | `README.md` | 項目說明（如不存在或用戶選擇覆蓋） |

---

## 執行步驟

### 步驟 1：掃描項目類型

檢測文件確定技術棧：

| 檢測文件 | 項目類型 |
|---------|---------|
| `go.mod` | Go |
| `pom.xml` | Java + Maven |
| `build.gradle` | Java + Gradle |
| `package.json` | Node.js / 前端 |
| `web/` 或 `frontend/` 目錄 | 前後端分離 |

檢測資料庫依賴（在配置文件或程式碼中搜索 sqlite/mysql/postgres/redis）。

### 步驟 2：顯示掃描結果並確認

```
## 項目掃描結果

**項目類型**: [檢測結果]
**資料庫**: [檢測結果]
**前後端分離**: [是/否]

即將生成 7 個文件，是否繼續？[Y/n]
```

### 步驟 3：逐個生成文件

對於每個文件：
1. 檢查是否存在
2. 如已存在 → 詢問用戶：覆蓋 / 跳過
3. 如不存在 → 根據項目類型生成

### 步驟 4：設置執行權限

```bash
chmod +x restart.sh
```

### 步驟 5：輸出摘要

```
## 生成完成

已生成文件：
✅ .cursor/rules/project.mdc
✅ restart.sh
✅ .gitignore
✅ .dockerignore
✅ Dockerfile
✅ docker-compose.yml
✅ README.md

下一步：
1. 檢查生成的文件是否符合項目實際情況
2. 修改 docker-compose.yml 中的預設密碼
3. 測試 ./restart.sh 是否正常工作
```

---

## README.md 生成規範

### 增量更新原則

**如果 README.md 已存在**：
1. 讀取現有內容，識別 `<!-- AUTO:xxx -->` 標記的區塊
2. 只更新標記區塊內的內容，保留區塊外的手寫內容
3. 無標記區塊時，詢問用戶選擇：全量覆蓋 / 追加標記區塊 / 跳過

### 可用的標記區塊

| 標記 | 內容 |
|------|------|
| `<!-- AUTO:tech-stack -->` | 技術棧表格 |
| `<!-- AUTO:directory -->` | 項目結構 |
| `<!-- AUTO:quick-start -->` | 快速開始 |
| `<!-- AUTO:docker -->` | Docker 部署 |
