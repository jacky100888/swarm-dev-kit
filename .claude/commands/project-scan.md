---
description: 掃描項目生成配置（CLAUDE.md/restart.sh/ignore/Docker）
---

掃描當前項目，自動識別技術棧並生成全套配置文件。

## ⚠️ 必須生成以下所有文件

| 序號 | 文件 | 用途 | 模板位置 |
|------|------|------|---------|
| 1 | `.claude/CLAUDE.md` | 項目配置 | 直接生成 |
| 2 | `restart.sh` | 前後端打包+啟動腳本 | 直接生成 |
| 3 | `.claudeignore` | Claude Code 忽略 | 直接生成 |
| 4 | `.geminiignore` | Gemini CLI 忽略 | **必須生成**，內容複製自 `.claudeignore` |
| 5 | `.gitignore` | Git 忽略 | 直接生成 |
| 6 | `.dockerignore` | Docker 忽略 | 直接生成 |
| 7 | `Dockerfile` | 容器構建 | 直接生成 |
| 8 | `docker-compose.yml` | 容器編排 | 直接生成 |
| 9 | `README.md` | 項目說明 | 直接生成（如不存在或用戶選擇覆蓋） |

---

## 忽略文件內容規範

### .claudeignore / .geminiignore（必須包含）

```
# 依賴目錄
node_modules/
vendor/

# 構建產物
dist/
build/
*.exe

# IDE 和編輯器
.idea/
.vscode/
*.swp

# 系統文件
.DS_Store
Thumbs.db

# 日誌和臨時文件
*.log
tmp/

# MCP 外掛快取
.playwright-mcp/

# 資料庫文件（按需）
*.db
*.sqlite
```

### .gitignore（在上述基礎上增加）

```
# 環境配置
.env
.env.local

# 敏感文件
*.pem
*.key
```

### .dockerignore（在上述基礎上增加）

```
# Git
.git/
.gitignore

# 文件
*.md
LICENSE

# 測試
*_test.go
__tests__/
```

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

檢測資料庫依賴（在 go.mod 或程式碼中搜索）：

| 關鍵詞 | 依賴 |
|--------|------|
| `sqlite` | SQLite |
| `mysql` | MySQL |
| `postgres` | PostgreSQL |
| `redis`, `go-redis` | Redis |

### 步驟 2：顯示掃描結果並確認

```
## 項目掃描結果

**項目類型**: [檢測結果]
**資料庫**: [檢測結果]
**前後端分離**: [是/否]

即將生成 9 個文件，是否繼續？[Y/n]
```

### 步驟 3：逐個生成文件

對於每個文件：

1. **檢查是否存在**
2. **如已存在** → 詢問用戶：
   ```
   文件 [filename] 已存在，請選擇：
   1. 覆蓋
   2. 跳過
   ```
3. **如不存在** → 讀取對應模板，根據項目類型調整後生成

**模板選擇規則**：

| 項目類型 | restart.sh | Dockerfile | docker-compose.yml |
|---------|------------|------------|-------------------|
| Go | `restart-go.sh.tmpl` | `Dockerfile-go.tmpl` | 根據資料庫選擇 |
| Go + 前端 | `restart-go.sh.tmpl` | `Dockerfile-go-frontend.tmpl` | 根據資料庫選擇 |
| Java | `restart-java.sh.tmpl` | 自行生成 | 根據資料庫選擇 |

| 資料庫 | docker-compose 模板 |
|--------|-------------------|
| SQLite | `docker-compose-sqlite.yml.tmpl` |
| MySQL | `docker-compose-mysql.yml.tmpl` |
| Redis | `docker-compose-redis.yml.tmpl` |
| MySQL + Redis | 合併兩個模板 |

### 步驟 4：設置執行權限

```bash
chmod +x restart.sh
```

### 步驟 5：輸出摘要

```
## 生成完成

已生成文件：
✅ .claude/CLAUDE.md
✅ restart.sh
✅ .claudeignore
✅ .geminiignore
✅ .gitignore
✅ .dockerignore
✅ Dockerfile
✅ docker-compose.yml
✅ README.md

跳過文件：
⏭️ [用戶選擇跳過的文件]

下一步：
1. 檢查生成的文件是否符合項目實際情況
2. 修改 docker-compose.yml 中的預設密碼
3. 測試 ./restart.sh 是否正常工作
```

---

## restart.sh 使用說明

```bash
# 預設管理員賬密
./restart.sh

# 自定義管理員賬密
ADMIN_USER=myuser ADMIN_PASS=mypass ./restart.sh
```

---

## 注意事項

- 生成後務必檢查文件內容是否符合項目實際
- `docker-compose.yml` 中的密碼應在生產環境修改
- 如項目結構特殊，可能需要手動調整模板

---

## README.md 生成規範

### ⚠️ 增量更新原則（重要）

**如果 README.md 已存在**，必須遵循以下規則：

1. **讀取現有內容**，識別 `<!-- AUTO:xxx -->` 標記的區塊
2. **只更新標記區塊**內的內容，保留區塊外的手寫內容
3. **無標記區塊時**，詢問用戶：
   ```
   README.md 已存在且無自動更新標記。請選擇：
   1. 全量覆蓋（推薦首次使用）
   2. 追加標記區塊到文件末尾
   3. 跳過 README.md
   ```

### 可用的標記區塊

| 標記 | 內容 | 說明 |
|------|------|------|
| `<!-- AUTO:tech-stack -->` | 技術棧表格 | 自動檢測語言、框架、資料庫版本 |
| `<!-- AUTO:directory -->` | 項目結構 | 掃描目錄生成樹形結構 |
| `<!-- AUTO:quick-start -->` | 快速開始 | 環境要求、啟動命令 |
| `<!-- AUTO:docker -->` | Docker 部署 | docker-compose 命令 |

### 標記區塊格式

```markdown
<!-- AUTO:tech-stack -->
## 技術棧
| 層級 | 技術 | 版本 |
|------|------|------|
| 框架 | Gin | 1.9 |
...
<!-- /AUTO:tech-stack -->
```

### 更新邏輯

```
1. 讀取現有 README.md
2. 用正則匹配 <!-- AUTO:xxx --> ... <!-- /AUTO:xxx -->
3. 替換匹配區塊內的內容
4. 保留區塊外的所有手寫內容
5. 寫回文件
```

### 首次生成的章節模板

```markdown
# [項目名稱]

## 項目概述

<!-- 手寫區域：根據程式碼分析生成項目描述 -->

### 核心功能

- **功能1**: 描述
- **功能2**: 描述
...

<!-- AUTO:tech-stack -->
## 技術棧

### 後端

| 層級 | 技術 | 版本 |
|------|------|------|
| 框架 | [檢測到的框架] | [版本] |
| 語言 | [Go/Java/...] | [版本] |
| ORM | [檢測到的ORM] | [版本] |
| 資料庫 | [檢測到的資料庫] | [版本] |
| 快取 | [如有] | [版本] |
| 構建 | [Maven/Go/...] | - |

### 前端（如有）

| 層級 | 技術 | 版本 |
|------|------|------|
| 框架 | [Vue/React/...] | [版本] |
| 語言 | TypeScript | [版本] |
| UI 組件庫 | [Element Plus/Ant Design/...] | [版本] |
| 構建 | Vite | [版本] |
<!-- /AUTO:tech-stack -->

<!-- AUTO:directory -->
## 項目結構

```
[項目名]/
├── [目錄1]/                # 說明
├── [目錄2]/                # 說明
└── ...
```
<!-- /AUTO:directory -->

<!-- AUTO:quick-start -->
## 快速開始

### 環境要求

- [語言] [版本]+
- [資料庫] [版本]+
- Node.js 18+ (前端開發，如有)

### 後端啟動

```bash
# 克隆項目
git clone <repository-url>
cd [項目名]

# [根據項目類型生成啟動命令]
```

### 前端啟動（如有）

```bash
cd [前端目錄]
npm install
npm run dev
```

### 訪問地址

| 服務 | 地址 |
|------|------|
| 前端 | http://localhost:[端口] |
| 後端 API | http://localhost:[端口]/api |
<!-- /AUTO:quick-start -->

<!-- AUTO:docker -->
## Docker 部署

```bash
# 啟動
docker-compose up -d
```
<!-- /AUTO:docker -->

## 許可證

[LICENSE](./LICENSE)
```

### 生成原則

1. **版本號**：從 `go.mod`、`pom.xml`、`package.json` 中提取
2. **項目結構**：掃描實際目錄生成，只列出主要目錄
3. **端口號**：從配置文件中提取，或使用預設值
4. **功能描述**：根據程式碼結構和命名推斷
