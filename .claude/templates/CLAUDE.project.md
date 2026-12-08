# [項目名稱] 項目配置

作者：Jacky
版本：v1.0
日期：[當前日期]

<!--
使用說明：
1. 複製此文件到項目的 .claude/CLAUDE.md
2. 替換 [方括號] 中的內容
3. 刪除不需要的章節
4. 刪除所有註釋
-->

---

## 項目概述

<!-- 一句話描述項目用途 -->

[項目名稱] 是一個 [項目描述]。

---

## 技術棧

<!-- 根據實際技術棧修改 -->

| 層級 | 技術 | 版本 |
|------|------|------|
| 後端 | Go / Java / Node.js | x.x+ |
| Web 框架 | Gin / Spring Boot / Express | x.x+ |
| ORM | GORM / JPA / Prisma | x.x+ |
| 資料庫 | SQLite / MySQL / PostgreSQL | x.x |
| 前端框架 | Vue / React | x.x+ |
| 前端語言 | TypeScript | x.x+ |
| UI 組件庫 | Element Plus / Ant Design | x.x+ |
| 構建工具 | Vite / Webpack | x.x+ |

---

## 目錄結構

<!-- 根據實際項目結構修改 -->

```
項目名/
├── main.go / src/main/java     # 入口文件
├── internal/ / src/            # 業務程式碼
│   ├── handler/ / controller/  # HTTP 處理器
│   ├── service/                # 業務邏輯
│   ├── repository/ / dao/      # 資料訪問
│   └── model/ / entity/        # 資料模型
├── web/ / frontend/            # 前端程式碼（如有）
│   ├── src/
│   │   ├── components/         # 組件
│   │   ├── views/ / pages/     # 頁面
│   │   ├── api/                # API 調用
│   │   └── stores/             # 狀態管理
│   └── package.json
├── restart.sh                  # 重啟腳本（如有）
└── go.mod / pom.xml / package.json
```

---

## 項目定製

<!-- 這是項目特定的約定，必須遵守 -->

### 開發約定

| 約定 | 說明 |
|------|------|
| 啟動方式 | 使用 `./restart.sh` / `docker-compose up` / `npm run dev` |
| 資料庫遷移 | GORM AutoMigrate / Flyway / 手動 SQL |
| 註釋風格 | 不使用行尾註釋，註釋單獨成行 |
| 作者署名 | 所有文件和程式碼署名使用 Jacky |

<!-- 添加其他項目特定約定 -->

### API 規範

<!-- 如果是後端項目，定義 API 規範 -->

**統一響應格式**：

```go
// Go 示例
type Response struct {
    Code    int         `json:"code"`    // 0 成功，非 0 失敗
    Message string      `json:"message"` // 提示信息
    Data    interface{} `json:"data,omitempty"`
}
```

```java
// Java 示例
public class Result<T> {
    private int code;
    private String message;
    private T data;
}
```

**錯誤碼約定**：
- `0`: 成功
- `1xxx`: 參數錯誤
- `2xxx`: 業務錯誤
- `5xxx`: 系統錯誤

### 前端規範

<!-- 如果有前端，定義前端規範 -->

| 約定 | 說明 |
|------|------|
| UI 風格 | [Element Plus / Ant Design] 預設主題 |
| 設計原則 | 降低用戶操作費力度，信息密度適中 |
| 避免 | 花哨裝飾、漸變背景、複雜動效 |

---

## 常用操作

<!-- 項目常用命令 -->

### 啟動/重啟服務

```bash
# 重啟服務（推薦）
./restart.sh

# 僅編譯
go build -o server . / mvn package / npm run build

# 開發模式
cd web && npm run dev
```

### 資料庫操作

```bash
# SQLite
sqlite3 data.db
.tables
.schema [表名]

# MySQL
mysql -u root -p [資料庫名]
```

---

## 與 Claude Code 協作

### 期望你主動做的

- ✅ 發現程式碼中的類型錯誤和潛在 Bug
- ✅ 提示更優雅的寫法
- ✅ 補充缺失的異常處理和日誌

### 不希望你做的

- ❌ 不要過度重構已經工作的程式碼
- ❌ 不要添加未要求的功能
- ❌ 不要主動創建文件文件（除非明確要求）

### 禁止事項

<!-- 根據項目情況添加 -->

- ❌ 不要修改 `restart.sh` 的核心邏輯（除非明確要求）
- ❌ 不要直接操作生產資料庫
- ❌ 不要在程式碼中硬編碼敏感信息


---

## 多模型 Swarm 協作約定 (Grok → Claude → Claude+Gemini → Codex)

本專案採用 Antigravity Swarm 四階段開發工作流：
1. **Stage 1（Grok 指揮）**：拆解任務、判斷風險等級、列出檔案分工。
2. **Stage 2（Claude 技術文件）**：複雜功能或架構變更先產出 `docs/specs/<feature>.spec.md`（DB Schema、API 契約、檔案分工與行數預算、驗收標準）。
3. **Stage 3（開發）**：Claude 做核心與高風險部分，Gemini 做 frontend、低風險後端、測試與文件；不改同一檔案，合併後測試並輸出 `docs/specs/<feature>.impl.md`。
4. **Stage 4（Codex 驗收）**：單一關審查契約與邊界反例，僅權限、金流、migration、併發加紅隊；輸出 `docs/specs/<feature>.verify.md`，退件只複驗未通過項目。
