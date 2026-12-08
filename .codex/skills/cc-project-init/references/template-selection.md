# Template Selection

優先規則：

1. 先生成或更新倉庫根目錄 `AGENTS.md`
2. 預設補齊項目級 `.codex` 骨架（`tasks/`、`tasks/archived/`、`templates/`）
3. 只有用戶明確需要額外腳手架時，才從 `assets/` 選模板
4. 已有同名文件時，先 diff，再決定補丁式更新還是保留現狀

## 模板映射

| 資源 | 適用場景 |
|------|---------|
| `assets/AGENTS.project.md` | 需要項目級 Codex 指導文件，併為後續 `project-scan` 預留 `AUTO:*` 自動區塊 |
| `assets/codex-skeleton/` | 需要讓項目原生支持 `new-feature` 任務持久化 |
| `assets/gitignore-go.tmpl` | Go 後端倉庫缺少 `.gitignore` |
| `assets/dockerignore.tmpl` | 需要新增 `Dockerfile` 或容器構建 |
| `assets/Dockerfile-go.tmpl` | 純 Go 後端服務 |
| `assets/Dockerfile-go-frontend.tmpl` | Go 後端 + `web/` 前端構建 |
| `assets/docker-compose-sqlite.yml.tmpl` | 單服務 + SQLite 掛載資料目錄 |
| `assets/docker-compose-mysql.yml.tmpl` | 服務依賴 MySQL |
| `assets/docker-compose-redis.yml.tmpl` | 服務依賴 Redis |
| `assets/restart-go.sh.tmpl` | Go 服務需要統一重啟腳本 |
| `assets/restart-java.sh.tmpl` | Java 服務需要統一重啟腳本 |

`README.md` 不屬於 `project-init` 的預設模板；生成或刷新 README 時使用 `project-scan` 的 README 更新規則。

## 選擇細則

- `docker-compose` 模板是單用途基礎版，不要把多份模板直接拼接後原樣落盤。
- `.codex` 骨架只補目錄與佔位文件，避免覆蓋項目已有任務文件或模板文件。
- 同時需要 MySQL 和 Redis 時，以其中一份為骨架，按當前項目配置手工合併。
- `restart-*.sh` 只適合單服務項目；已有 systemd、supervisor、容器編排時通常不該新增。
- `AGENTS.project.md` 應替換佔位符，並刪除不適用章節，不要把模板原樣提交；保留 `AUTO:*` 區塊結構，便於後續增量刷新。
- `.claudeignore.tmpl` 和軟著相關文件不屬於 Codex 項目初始化範圍，故未遷入本技能。
- 如果用戶明確要求 README、技術棧摘要、目錄結構或快速開始說明，先轉入 `project-scan`，不要在 `project-init` 中維護第二套 README 生成邏輯。
