# [項目名稱] AGENTS

作者：Jacky
版本：v1.0
日期：[當前日期]

<!--
使用說明：
1. 複製此文件到倉庫根目錄的 AGENTS.md
2. 替換 [方括號] 中的內容
3. 將可重複掃描刷新的內容放入 AUTO 區塊
4. 刪除不需要的章節和註釋
5. 只保留項目特定約定，不重複用戶級全域規則
-->

---

## 項目概述

[項目名稱] 是一個 [項目描述]。

---

## 技術棧

<!-- AUTO:tech-stack -->
| 層級 | 技術 | 版本 |
|------|------|------|
| 後端 | Go / Java / Node.js / Python | x.x+ |
| Web 框架 | Gin / Spring Boot / Express / FastAPI | x.x+ |
| ORM | GORM / JPA / Prisma / SQLAlchemy | x.x+ |
| 資料庫 | SQLite / MySQL / PostgreSQL / MongoDB | x.x+ |
| 前端框架 | Vue / React | x.x+ |
| 前端語言 | TypeScript / JavaScript | x.x+ |
| UI 組件庫 | Element Plus / Ant Design / 無 | x.x+ |
| 構建工具 | Vite / Webpack / 無 | x.x+ |
<!-- /AUTO:tech-stack -->

---

## 目錄結構

<!-- AUTO:directory -->
```text
項目名/
├── cmd/ / src/main/java / app/  # 入口與啟動
├── internal/ / src/             # 業務程式碼
│   ├── handler/ / controller/   # HTTP 處理器
│   ├── service/                 # 業務邏輯
│   ├── repository/ / dao/       # 資料訪問
│   └── model/ / entity/         # 資料模型
├── web/ / frontend/             # 前端程式碼（如有）
│   ├── src/
│   └── package.json
├── deploy/ / scripts/           # 部署與腳本（如有）
└── go.mod / pom.xml / package.json / pyproject.toml
```
<!-- /AUTO:directory -->

---

## 項目定製

### 開發約定

| 約定 | 說明 |
|------|------|
| 啟動方式 | 使用 `./restart.sh` / `docker compose up` / `npm run dev` / `go run` |
| 資料庫遷移 | GORM AutoMigrate / Flyway / Alembic / 手動 SQL |
| 註釋風格 | 不使用行尾註釋，註釋單獨成行 |
| 作者署名 | 所有文件和程式碼署名使用 Jacky |

### API 規範

<!-- AUTO:api-contract -->
```go
type Response struct {
    Code    int         `json:"code"`
    Message string      `json:"message"`
    Data    interface{} `json:"data,omitempty"`
}
```

```java
public class Result<T> {
    private int code;
    private String message;
    private T data;
}
```

錯誤碼建議：

- `0`: 成功
- `1xxx`: 參數錯誤
- `2xxx`: 業務錯誤
- `5xxx`: 系統錯誤
<!-- /AUTO:api-contract -->

### 前端規範

| 約定 | 說明 |
|------|------|
| UI 風格 | [Element Plus / Ant Design / 自定義設計系統] |
| 設計原則 | 降低用戶操作費力度，信息密度適中 |
| 避免 | 花哨裝飾、複雜動效、無證據的大改版 |

---

## 常用操作

<!-- AUTO:commands -->
```bash
# 開發模式
./restart.sh

# 後端編譯
go build ./... / mvn package / uv run pytest / npm run build

# 前端開發
cd web && npm run dev
```
<!-- /AUTO:commands -->

---

## 高風險區域

<!-- AUTO:risk-areas -->
- 待補充：部署腳本、資料庫遷移、CI/CD、網關與環境配置等高風險區域
<!-- /AUTO:risk-areas -->

---

## 與 Codex 協作

### 期望你主動做的

- 發現類型錯誤、明顯 bug 和回歸風險
- 在真實輸入、IO、外部依賴和明確失敗路徑上補齊必要處理、邊界校驗和最小必要驗證
- 對前端局部同步邏輯，不機械添加 `try/catch`、`fallback` 或額外工具層封裝
- 在現有模式內做最小改動，避免無證據重構

### 不希望你做的

- 不要添加未要求的功能
- 不要為了“更優雅”而大改已穩定程式碼
- 不要覆蓋現有部署腳本或環境配置，除非明確要求

### 禁止事項

- 不要直接操作生產資料庫
- 不要在程式碼中硬編碼敏感信息
- 不要跳過現有項目約定自行引入新框架


---

## 多模型 Swarm 協作約定 (Grok → Claude → Claude+Gemini → Codex)

本專案採用 Antigravity Swarm 四階段開發工作流：
1. **Stage 1（Grok 指揮）**：拆解任務、判斷風險等級、列出檔案分工。
2. **Stage 2（Claude 技術文件）**：複雜功能或架構變更先產出 `docs/specs/<feature>.spec.md`（DB Schema、API 契約、檔案分工與行數預算、驗收標準）。
3. **Stage 3（開發）**：Claude 做核心與高風險部分，Gemini 做 frontend、低風險後端、測試與文件；不改同一檔案，合併後測試並輸出 `docs/specs/<feature>.impl.md`。
4. **Stage 4（Codex 驗收）**：單一關審查契約與邊界反例，僅權限、金流、migration、併發加紅隊；輸出 `docs/specs/<feature>.verify.md`，退件只複驗未通過項目。
