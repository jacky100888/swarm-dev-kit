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

## Swarm 協作約定

Lulu 用目前對話的模型統籌、執行與彙整，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一角色處理同一任務時優先延續對話。依目標、風險、額度與可用性分工，保留成員預設。
需要規格時優先交 Claude-Spec。Codex-Dev 主責核心與整合，Gemini-Dev 可協作 frontend、低風險功能與文件。UI 優先沿用設計或使用 Stitch，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
修 bug 先寫能重現的失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪測過。由 Claude-Accept 獨立驗收，主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。高風險或風險不明加 Daybreak-Red 一次。退件須可重現，複驗涵蓋受影響路徑。
