# Scan Checks

優先掃描：

1. 倉庫根目錄 `AGENTS.md`
2. `README.md`
3. `.claude/CLAUDE.md`
4. `go.mod`
5. `pom.xml`
6. `build.gradle`
7. `package.json`
8. `pyproject.toml`
9. `Makefile`
10. `docker-compose.yml`
11. `Dockerfile`
12. `restart.sh`
13. `cmd/`、`internal/`、`pkg/`、`src/`、`app/`
14. `web/`、`frontend/`、`ui/`
15. `scripts/`、`deploy/`、`.github/`
16. 資料庫遷移目錄，如 `migrations/`、`sql/`

識別內容：

- 項目名稱：優先取目錄名，再結合 `README.md` 標題或構建文件補充
- 技術棧：語言、框架、ORM、資料庫、中間件、前端框架、構建工具
- 常用命令：開發、構建、測試、部署、本地運行
- 目錄職責：只總結核心目錄，不輸出超長樹
- 高風險區域：部署腳本、遷移目錄、CI/CD、環境配置、網關或代理配置
- API 契約線索：統一響應包裝、分頁結構、篩選項結構、錯誤碼約定

判斷原則：

- 能從文件直接確定的，記為“掃描識別”
- 只能從目錄或命名習慣推斷的，記為“推斷，待確認”
- 無法可靠判斷的，納入提問，不要在 `AGENTS.md` 中偽造結論

推薦提問：

1. 用一句話描述項目目標或核心業務
2. 哪些目錄、腳本或配置改動前必須先確認
3. API 返回、分頁、篩選是否有統一契約
4. 是否存在 Codex 不應主動改動的模式、腳手架或歷史約定
5. 若現有 `AGENTS.md` 無自動區塊，是否接受首次全量重建
