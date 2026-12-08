# Scaffold Files

`project-scan` 預設補齊的腳手架文件清單與內容規範。所有腳手架文件落盤前都要按"已存在 → 詢問；不存在 → 直接生成"的原則處理，不靜默覆蓋。

## 必生成清單（9 項）

| 序號 | 文件 | 模板 / 內容來源 |
|------|------|----------------|
| 1 | `AGENTS.md` | `cc-project-init/assets/AGENTS.project.md` |
| 2 | `README.md` | `references/readme-update.md` 最小結構 |
| 3 | `restart.sh` | `cc-project-init/assets/restart-go.sh.tmpl` / `restart-java.sh.tmpl`，按技術棧適配 Rust / Python / Node |
| 4 | `.claudeignore` | 見下方"忽略文件內容規範" |
| 5 | `.geminiignore` | 內容必須與 `.claudeignore` 完全一致 |
| 6 | `.gitignore` | 見下方"忽略文件內容規範"，按技術棧追加 |
| 7 | `.dockerignore` | `cc-project-init/assets/dockerignore.tmpl` + 下方追加項 |
| 8 | `Dockerfile` | `cc-project-init/assets/Dockerfile-go.tmpl` / `Dockerfile-go-frontend.tmpl`；Rust / Java / Node 按真實技術棧生成多階段構建 |
| 9 | `docker-compose.yml` | `cc-project-init/assets/docker-compose-{sqlite,mysql,redis}.yml.tmpl`，按資料庫選擇，必要時合併 |

清單不可縮減；缺項必須在最終摘要中顯式說明原因。

## 模板選擇

| 技術棧 | restart | Dockerfile | docker-compose |
|--------|---------|------------|----------------|
| Go | `restart-go.sh.tmpl` | `Dockerfile-go.tmpl` | 按資料庫選 |
| Go + 前端 | `restart-go.sh.tmpl` | `Dockerfile-go-frontend.tmpl` | 按資料庫選 |
| Java | `restart-java.sh.tmpl` | 自行生成（Maven / Gradle 多階段） | 按資料庫選 |
| Rust + 前端 | 按 Go 腳本風格改寫為 `cargo build --release` + `npm run build` | 自行生成（node 構建前端 + rust 構建後端 + slim 運行） | 按資料庫選 |
| Python | 自行生成（`uvicorn` / `gunicorn`） | 自行生成（python:slim 多階段） | 按資料庫選 |
| Node | 自行生成（`pnpm` / `npm`） | 自行生成（node:slim 多階段） | 按資料庫選 |

資料庫識別：

| 關鍵詞 | 選用 compose 模板 |
|--------|------------------|
| `sqlite` / `*.db` | `docker-compose-sqlite.yml.tmpl` |
| `mysql` | `docker-compose-mysql.yml.tmpl` |
| `postgres` | 自行生成（參考 mysql 模板） |
| `redis` | `docker-compose-redis.yml.tmpl` |
| 多個 | 合併模板 |

## 忽略文件內容規範

### `.claudeignore` / `.geminiignore`（基礎內容）

~~~text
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
logs/

# MCP 外掛快取
.playwright-mcp/

# 資料庫文件
*.db
*.sqlite
*.sqlite-journal
*.sqlite-wal
*.sqlite-shm
~~~

按技術棧追加：

- Go：`bin/`
- Rust：`target/`、`**/*.rs.bk`
- Java：`target/`、`*.class`
- Python：`__pycache__/`、`*.pyc`、`.venv/`

### `.gitignore`（在 `.claudeignore` 基礎上追加）

~~~text
# 環境配置
.env
.env.local

# 敏感文件
*.pem
*.key

# 進程文件
*.pid
~~~

### `.dockerignore`（在 `.claudeignore` 基礎上追加）

~~~text
# Git
.git/
.gitignore

# 文件
*.md
LICENSE

# 測試
*_test.go
__tests__/

# 項目配置
.claude/
.codex/
.cursor/
.gemini/
.idea/
.vscode/
~~~

## 落盤後處理

- `restart.sh` 必須 `chmod +x`
- 生成完畢後執行 `bash -n restart.sh` 做語法校驗
- `docker-compose.yml` 中預設密碼、暴露端口需在摘要中提醒用戶修改

## 已存在文件的處理

- 預設詢問"覆蓋 / 跳過"，不靜默覆蓋
- `AGENTS.md` / `README.md` 走自動區塊增量邏輯（見 `agents-blocks.md`、`readme-update.md`）
- `docker-compose.yml` 已存在時建議"跳過"而非覆蓋，避免沖掉用戶已調好的端口、卷、密碼
