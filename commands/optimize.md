---
description: 系統優化掃描（full/ux/perf/code 四種模式）
allowed-tools: Bash(git ls-files:*), Bash(git diff:*), Bash(git status:*), Bash(git log:*), Bash(git stash:*), Bash(git checkout:*), Bash(go build:*), Bash(go test:*), Bash(go vet:*), Bash(npm run build:*), Bash(npm test:*), Bash(npx vue-tsc:*), Bash(mvn compile:*), Bash(mvn test:*), Bash(wc:*), Bash(python -m pytest:*), Read, Glob, Grep, Edit, Write, Agent, WebSearch
argument-hint: "[ux|perf|code] 預設 full 全量掃描"
---

根據參數選擇掃描模式：

- `/optimize` 或 `/optimize full` → 六維全量評估
- `/optimize ux` → 僅 UX 與操作費力度
- `/optimize perf` → 僅性能與中間件評估
- `/optimize code` → 僅程式碼質量、語法糖與冗餘

參數值：「$ARGUMENTS」

---

## 第 0 步：範圍選擇

使用 AskUserQuestion 詢問掃描範圍：

```
請選擇掃描範圍：

1. 全量掃描（前端 + 後端）
   掃描所有程式碼，token 消耗較大（項目越大消耗越多），
   適合里程碑節點或季度優化。

2. 僅後端
   只掃描 Go/Java/Python 等後端程式碼。

3. 僅前端
   只掃描 Vue/React/TS 等前端程式碼。

4. 指定目錄
   用戶輸入目錄路徑，只掃描指定模組。
```

用戶選擇「全量掃描」時，先統計規模並提示：

```bash
# 統計文件數和行數
git ls-files --exclude-standard | head -500
git ls-files --exclude-standard | xargs wc -l 2>/dev/null | tail -1
```

輸出提示：
```
⚠️ 全量掃描預估：
  - 文件數：XX 個
  - 總行數：約 XXXX 行
  - 預計消耗 tokens 較多，確認繼續？(Y/N)
```

用戶確認後進入第 1 步。

---

## 第 1 步：項目畫像

掃描項目基本信息，輸出概覽表：

### 掃描內容

1. **技術棧識別**：讀取 `go.mod`（Go 版本）、`package.json`（Vue/React/Node 版本）、`pom.xml`（Java 版本）、`requirements.txt`/`pyproject.toml`（Python 版本）
2. **框架識別**：Gin/Echo/Fiber、Spring Boot、Vue/React、Element Plus/Ant Design
3. **資料庫**：搜索 SQLite/MySQL/PostgreSQL 連接配置
4. **已用中間件**：搜索 Redis/MQ/MinIO/ES 的 import 和配置
5. **文件規模統計**：按語言分類統計文件數和行數
6. **大文件檢測**：按語言閾值（Go 400行 / Vue 200行 / Java 300行 / TS/JS 300行 / Python 300行）

### 輸出格式

```markdown
## 項目概覽

| 項 | 值 |
|---|---|
| 技術棧 | Go 1.22 + Gin / Vue 3.4 + Element Plus 2.7 |
| 資料庫 | SQLite / MySQL |
| 已用中間件 | Redis |
| 後端文件 | XX 個，約 XXXX 行 |
| 前端文件 | XX 個，約 XXXX 行 |
| 大文件(>閾值) | X 個 |
```

---

## 第 2 步：六維評估

根據模式參數決定執行哪些維度：

| 模式 | 執行維度 |
|------|---------|
| `full` | UX + PERF + CODE + SUGAR + SEC + BEST |
| `ux` | UX |
| `perf` | PERF + BEST（中間件相關） |
| `code` | CODE + SUGAR |

---

### 維度 1：[UX] 用戶體驗與操作費力度

#### 前端掃描

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| 表單防重複提交 | 搜索 `<el-form>` / `<form>` 的提交處理 | 提交函數無 loading 狀態控制 → 問題 |
| 列表空狀態 | 搜索 `<el-table>` / `v-for` 列表 | 無 `<el-empty>` 或 empty slot → 問題 |
| 加載狀態 | 搜索 API 調用處 | 無 loading / skeleton 反饋 → 問題 |
| 錯誤提示 | 搜索 `catch` 塊 | `console.log` 吞錯誤，無用戶提示 → 問題 |
| 表單校驗 | 搜索 `<el-form>` | 無 `:rules` 或規則為空 → 問題 |
| 批量操作 | 搜索列表頁 | 僅逐條操作，無批量選擇能力 → 建議 |
| 響應式佈局 | 搜索 `@media` / `:span` / `:xs` | 無任何響應式處理 → 建議 |

#### 後端掃描

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| 接口響應格式 | 搜索 handler 返回結構 | 不統一（有的 `{code,data}` 有的裸返回）→ 問題 |
| 分頁支持 | 搜索列表查詢接口 | 返回全量資料無分頁 → 問題 |
| 參數校驗 | 搜索 handler 入參 | 無 `binding:"required"` 或手動校驗 → 建議 |

---

### 維度 2：[PERF] 性能與中間件評估

#### 資料庫性能

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| N+1 查詢 | 搜索循環內的 DB 調用 | `for` 循環內有 `db.Find` / `db.First` → Critical |
| 全表查詢 | 搜索無 Where 的 Find/Select | `db.Find(&all)` 無條件無分頁 → Critical |
| 缺失索引 | 讀取 model struct tag | 外鍵和常用查詢字段無 `index` tag → Important |
| 慢查詢日誌 | 搜索 GORM 配置 | 未配置 `SlowThreshold` → 建議 |
| 連接池 | 搜索 DB 配置 | 未設置 `MaxOpenConns` / `MaxIdleConns` → 建議 |

#### 前端性能

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| 路由懶加載 | 搜索 router 配置 | 使用 `import Xxx from` 而非 `() => import()` → 問題 |
| 大依賴 | 讀取 package.json | 檢查 moment.js / lodash 全量引入 → 建議替代 |
| 圖片優化 | 搜索靜態資源 | 大圖片（>500KB）未壓縮 → 建議 |

#### 中間件評估矩陣

對以下中間件逐一評估，輸出決策表：

**Redis 決策：**
- 掃描：搜索配置表/字典表的讀取頻率、session 管理方式、是否有熱點查詢
- 必要 → 高頻讀低頻寫的資料每次查庫，且 QPS > 100
- 推薦 → 有配置/字典類資料每次查庫，或 session 存資料庫
- 不需要 → 資料變更頻繁，或訪問量很小

**MinIO（對象存儲）決策：**
- 掃描：搜索 `os.WriteFile` / `ioutil.WriteFile` / `multipart` / `<el-upload>` / 本地 `uploads/` 目錄
- 必要 → 文件上傳 + 多實例/容器化部署
- 推薦 → 文件上傳 + 單機但文件量大(>1GB) 或有 CDN 需求
- 不需要 → 無文件上傳，或僅頭像等小圖且量極小

**Elasticsearch 決策：**
- 掃描：搜索 `LIKE '%keyword%'` / `.Where("name LIKE ?")` / 前端搜索框對應的後端實現
- 必要 → 模糊搜索 + 資料量 >10w + 多字段聯合搜索
- 推薦 → 模糊搜索 + 資料量 >1w，或需要搜索建議/高亮/聚合
- 不需要 → 精確查詢為主，或資料量 <1w 的簡單 LIKE

**MQ（消息隊列）決策：**
- 掃描：搜索耗時操作（發郵件 `smtp`/`gomail`、文件處理、外部 HTTP 調用）是否在請求鏈路中同步執行
- 必要 → 請求鏈路中有 >3s 的同步阻塞操作
- 推薦 → 有非同步通知、日誌收集、多服務解耦需求
- 不需要 → 無明顯非同步場景

**輸出格式：**

```markdown
## 中間件評估

| 中間件 | 當前狀態 | 建議 | 理由 |
|--------|---------|------|------|
| Redis | 未使用 | 推薦引入 | GetSysConfig() 每次查庫，變更頻率低 |
| MinIO | 未使用 | 推薦引入 | 文件存本地 ./uploads/，容器化有風險 |
| Elasticsearch | 未使用 | 暫不需要 | 搜索場景簡單，資料量 <1w |
| MQ | 未使用 | 暫不需要 | 無明顯非同步阻塞場景 |
```

---

### 維度 3：[CODE] 程式碼質量與組件抽取

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| **前端重複組件** | 搜索相似的模板結構（相同 el- 組件組合出現 ≥2 次） | 多頁面有相同佈局 → 應抽取公共組件 |
| **前端重複邏輯** | 搜索相同的 API 調用 + 分頁 + 搜索模式 | ≥2 處相同 CRUD 模式 → 應抽取 composable |
| **後端重複程式碼** | 搜索 service 層相同的 查詢+校驗+更新 模式 | ≥3 個 service 相同模式 → 建議泛型封裝 |
| **前後端重複定義** | 對比後端 struct/DTO 和前端 interface/type | 同一實體兩端各定義，字段不一致 → 問題 |
| **上帝文件** | 按語言閾值檢測超大文件 | 超過閾值 → 給出拆分建議 |
| **死程式碼** | 搜索未被 import 的 exported 函數、未使用的組件文件 | 存在 → 建議刪除 |
| **硬編碼** | 搜索魔法數字、硬編碼 URL、寫死的配置值 | 存在 → 建議提取常量或配置 |

**組件抽取建議輸出格式：**

```markdown
## 組件抽取建議

| 當前位置 | 建議抽取為 | 複用次數 | 預計減少行數 |
|---------|-----------|---------|------------|
| views/user/Detail, views/order/Detail | components/DetailCard.vue | 3 | ~100 行 |
| api/user.ts, api/order.ts 的錯誤處理 | utils/request.ts | 8 | ~60 行 |
| service/user.go, service/order.go CRUD | pkg/base/service.go (泛型) | 4 | ~200 行 |
```

---

### 維度 4：[SUGAR] 語法糖與現代化寫法

讀取項目的語言版本後，按以下檢查表掃描：

#### Go（讀 go.mod 的 `go 1.xx`）

| 版本要求 | 檢查項 | 舊寫法特徵 | 新寫法 |
|---------|--------|-----------|--------|
| 1.21+ | slices 包 | 手寫 Contains/Filter/Map 工具函數 | `slices.Contains()` 等標準庫 |
| 1.21+ | slog 結構化日誌 | `log.Println` / `fmt.Println` | `slog.Info()` |
| 1.21+ | min/max 內置函數 | 手寫 `if a > b { return a }` | `max(a, b)` |
| 1.22+ | range 整數 | `for i := 0; i < n; i++` | `for i := range n` |
| 1.22+ | http 路由增強 | 簡單 mux + 手動路徑匹配 | `http.HandleFunc("GET /api/{id}")` |
| 1.23+ | iter 迭代器 | 手寫迭代邏輯 | `iter.Seq` / `iter.Seq2` |

#### Java（讀 pom.xml 的 `<java.version>`）

| 版本要求 | 檢查項 | 舊寫法特徵 | 新寫法 |
|---------|--------|-----------|--------|
| 17+ | record | 純資料 class（只有 getter/setter） | `record UserDTO(String name, int age)` |
| 17+ | sealed class | 大量 instanceof 判斷 | sealed + pattern matching |
| 17+ | switch 表達式 | 多層 if-else 或 switch-case + break | `switch` 表達式 + `->` |
| 17+ | text block | 多行字串拼接 | `"""` 文本塊 |
| 21+ | virtual threads | `new Thread()` / 自建執行緒池處理簡單任務 | `Thread.ofVirtual()` |

#### Vue / TypeScript（讀 package.json 版本）

| 版本要求 | 檢查項 | 舊寫法特徵 | 新寫法 |
|---------|--------|-----------|--------|
| Vue 3.3+ | defineOptions | 單獨的 `<script>` 塊定義 name | `defineOptions({ name: 'Xxx' })` |
| Vue 3.4+ | defineModel | `props` + `emit('update:modelValue')` | `const model = defineModel<T>()` |
| Vue 3.5+ | useTemplateRef | `ref<HTMLElement>()` + `ref="xxx"` | `useTemplateRef('xxx')` |
| TS 5.0+ | satisfies | `as const` + 類型斷言 | `satisfies` 操作符 |
| ES2023+ | 陣列新方法 | `arr[arr.length - 1]` | `arr.at(-1)` / `findLast()` / `toSorted()` |
| ES2024+ | Object.groupBy | 手寫 reduce 分組 | `Object.groupBy()` |

#### Python（讀 pyproject.toml / runtime 版本）

| 版本要求 | 檢查項 | 舊寫法特徵 | 新寫法 |
|---------|--------|-----------|--------|
| 3.10+ | match-case | 長鏈 if-elif | `match` 語句 |
| 3.10+ | 聯合類型語法 | `Union[int, str]` | `int \| str` |
| 3.12+ | f-string 增強 | 複雜表達式需要臨時變量 | f-string 內嵌任意表達式 |

---

### 維度 5：[SEC] 安全漏洞修正

#### 靜態掃描（始終執行）

| 漏洞類型 | 掃描模式 | 修正方式 |
|---------|---------|---------|
| SQL 注入 | `fmt.Sprintf("SELECT.*%s")` / 字串拼接 SQL / MyBatis `${}` | 改用參數化查詢 |
| 命令注入 | `exec.Command` 參數含用戶輸入且未校驗 | 白名單校驗 + 參數轉義 |
| 路徑穿越 | `filepath.Join(userInput)` 無 `filepath.Clean` + 前綴校驗 | 添加路徑規範化和前綴校驗 |
| XSS | `v-html` / `innerHTML` 使用未轉義的用戶資料 | 使用 DOMPurify 或移除 v-html |
| 硬編碼密鑰 | `password` / `secret` / `token` / `apikey` 的字串字面量賦值 | 移至環境變量或配置文件 |
| CORS 寬鬆 | `AllowAllOrigins: true` / `Access-Control-Allow-Origin: *` | 明確指定允許的 origin |
| 不安全加密 | `md5` / `sha1` 用於密碼存儲 / `math/rand` 用於安全場景 | bcrypt/argon2 + crypto/rand |
| 不安全反序列化 | `json.Unmarshal` 到 `interface{}` 後無類型斷言 / `yaml.Unmarshal` 未限制 | 明確目標類型 |

#### 可選聯網（WebSearch 可用時）

檢查 `go.mod` / `package.json` / `pom.xml` 中的依賴版本，用 WebSearch 查詢是否存在已知 CVE：

```
搜索格式："{依賴名} {版本} CVE vulnerability"
僅報告 CVSS >= 7.0 的高危漏洞
給出升級建議版本
```

---

### 維度 6：[BEST] 業界實踐參考

| 檢查項 | 掃描方法 | 判定標準 |
|--------|---------|---------|
| 依賴版本 | 讀 go.mod / package.json / pom.xml | 主要依賴落後 2+ 個大版本 → 建議升級 |
| 框架最佳實踐 | 檢查中間件配置 | Gin 缺 Recovery/Logger、GORM 缺慢查詢日誌 → 問題 |
| 項目結構 | 對比目錄結構 | Go: 是否符合 Standard Layout；Vue: 是否按功能拆分 |
| API 設計 | 檢查路由定義 | RESTful 不規範（動詞路由、狀態碼不對）→ 建議 |
| 錯誤處理 | 搜索 error 處理方式 | Go: 未包裝 error 丟失上下文；前端: 無全域攔截器 → 問題 |
| 日誌規範 | 搜索日誌調用 | 無結構化日誌、無請求 tracing → 建議 |
| 配置管理 | 搜索配置加載方式 | 硬編碼配置、無環境區分 → 問題 |

---

## 第 3 步：輸出報告

### 優先級排序

```
[Critical]  — SEC 安全漏洞、PERF N+1/全表掃描、功能缺陷
[Important] — UX 體驗問題、CODE 重複程式碼、PERF 中間件建議
[Nice]      — SUGAR 語法優化、BEST 實踐建議
```

### 報告模板

```markdown
# 系統優化報告

## 項目概覽
（第 1 步輸出）

## 評估結果

### [Critical] 必須優化
1. **[維度]** `文件:行號` — 問題描述
   → 當前寫法：...
   → 建議修正：...

### [Important] 建議優化
（同上格式）

### [Nice] 錦上添花
（同上格式）

## 組件抽取建議
| 當前位置 | 建議抽取為 | 複用次數 | 預計減少行數 |
|---------|-----------|---------|------------|

## 中間件評估
| 中間件 | 當前狀態 | 建議 | 理由 |
|--------|---------|------|------|

## 語法糖升級
| 文件:行號 | 當前寫法 | 建議寫法 | 收益 |
|----------|---------|---------|------|

## 安全漏洞
| 文件:行號 | 漏洞類型 | 風險等級 | 修正方式 |
|----------|---------|---------|---------|

## 變更風險評估
| 優化項 | 風險等級 | 前置條件 |
|--------|---------|---------|

## 建議執行順序
1. [低風險] ...
2. [中風險] ...
3. [高風險] ...
```

---

## 第 4 步：用戶選擇修復範圍

報告輸出後，使用 AskUserQuestion：

```
請選擇修復方式：

1. 修復全部 Critical（推薦）
   僅修復安全漏洞和嚴重性能問題。範圍最小，風險最低。

2. 修復 Critical + Important
   包含體驗優化和程式碼重構。改動較大，
   部分項可能影響現有行為。

3. 我來選擇要修的項
   逐項確認是否修復。

4. 僅保留報告
   不做任何修改，僅保留報告供參考。
```

用戶選擇 4 則結束。選擇 1/2/3 進入第 5 步。

---

## 第 5 步：逐項修復 + 逐項驗證

### 改前準備

```bash
# 記錄當前狀態
git stash list  # 確認 stash 乾淨
git status      # 確認工作區狀態

# 運行現有測試作為基線
# Go:
go test ./... 2>&1 | tail -20
# 前端:
npm test 2>&1 | tail -20  # 如果有
npm run build 2>&1 | tail -5
```

記錄基線結果（通過數、失敗數、build 狀態）。

### 逐項修復流程

對每一個待修復項，按以下流程執行：

```
1. 暫存當前狀態
   git stash push -m "optimize-backup-{序號}"

2. 執行修復
   Edit 相關文件

3. 驗證
   ├── 有測試 → 運行相關測試，對比基線
   │   ├── 通過 → git stash drop（丟棄備份），繼續下一項
   │   └── 失敗 → 回滾：
   │       git checkout -- {修改的文件}
   │       git stash pop
   │       標記該項為「需人工處理」，說明失敗原因
   │
   └── 無測試 → 編譯/構建驗證
       ├── Go: go build ./...
       ├── 前端: npx vue-tsc --noEmit（類型檢查）
       ├── 通過 → 繼續，但標記為「無測試覆蓋，需手動驗證」
       │   並給出手動驗證步驟：
       │   "請手動驗證：打開 XX 頁面 → 執行 XX 操作 → 預期 XX"
       └── 失敗 → 回滾同上
```

### 注意事項

- 一項一改，一項一驗證，不批量修改
- SEC 類修復優先級最高，先改安全問題
- SUGAR 類修復風險最低，最後改
- 每完成一項，報告進度

---

## 第 6 步：最終驗證 + 變更彙總

### 全量驗證

```bash
# 後端
go build ./...
go vet ./...
go test ./...

# 前端
npm run build
npx vue-tsc --noEmit  # 類型檢查

# Java（如有）
mvn compile
mvn test

# Python（如有）
python -m pytest
```

### 輸出對比表

```markdown
## 驗證結果

| 檢查項 | 改前 | 改後 | 狀態 |
|--------|------|------|------|
| 後端編譯 | ✅ | ✅ | 通過 |
| 後端測試 | 15/15 | 15/15 | 通過 |
| 前端構建 | ✅ | ✅ | 通過 |
| 類型檢查 | ✅ | ✅ | 通過 |

## 變更彙總

### 已修復
| 序號 | 維度 | 文件 | 修改內容 |
|------|------|------|---------|

### 需人工處理
| 序號 | 維度 | 文件 | 原因 |
|------|------|------|------|

### 無測試覆蓋（請手動驗證）
| 序號 | 文件 | 驗證步驟 |
|------|------|---------|
```
