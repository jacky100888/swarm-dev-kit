# Go 開發規範

作者：Jacky
版本：v1.0
日期：2025-12-17
狀態：草稿

> **部署位置**: `~/.claude/rules/go-style.md`
> **作用範圍**: 所有 Go 項目
> **參考來源**: Effective Go、Go Code Review Comments、uber-go/guide

---
paths:
  - "**/*.go"
  - "**/go.mod"
  - "**/go.sum"
---

## 工具鏈

<!-- [註釋] 可根據項目調整，如使用 golangci-lint 替代單獨工具 -->

- 格式化: `gofmt` 或 `goimports`（推薦，自動管理 import）
- 靜態檢查: `go vet`、`staticcheck`
- 綜合檢查: `golangci-lint`（集成多種 linter）
- 測試: `go test -v -race ./...`

```bash
# 常用命令
goimports -w .                    # 格式化並整理 import
go vet ./...                      # 靜態分析
golangci-lint run                 # 綜合檢查
go test -v -race -cover ./...     # 測試（含競態檢測和覆蓋率）
```

## 命名約定

<!-- [註釋] 遵循 Effective Go，可按團隊習慣微調 -->

### 包命名
- 小寫單詞，不用下劃線或駝峰: `strconv`、`httputil`
- 簡短、清晰、有意義
- 避免 `common`、`util`、`base` 等無意義名稱

```go
// ✅ 好
package user
package orderservice

// ❌ 差
package common
package utils
package myPackage
```

### 變量和函數命名
- 使用駝峰命名: `userID`、`parseRequest`
- 縮寫詞保持一致大小寫: `userID`（非 `userId`）、`HTTPServer`（非 `HttpServer`）
- 短變量名用於小作用域: `i`、`n`、`err`
- 長變量名用於大作用域或導出標識符

```go
// ✅ 好
var userID int64
var httpClient *http.Client
func parseJSON(data []byte) error

// ❌ 差
var UserId int64        // 應為 userID 或 UserID
var HttpClient          // 應為 HTTPClient
```

### 常量命名
- 導出常量用駝峰: `MaxRetryCount`
- 私有常量可用駝峰或全大寫: `maxRetryCount` 或 `maxRetryCount`

<!-- [註釋] Go 社區不強制要求常量全大寫，與 Java 不同 -->

```go
// ✅ 兩種都可接受
const MaxRetryCount = 3
const maxRetryCount = 3

// ❌ 不推薦（Go 風格）
const MAX_RETRY_COUNT = 3
```

### 接口命名
- 單方法接口用方法名 + `er`: `Reader`、`Writer`、`Formatter`
- 多方法接口描述行為: `ReadWriter`、`FileSystem`

```go
// ✅ 好
type Reader interface {
    Read(p []byte) (n int, err error)
}

type UserRepository interface {
    FindByID(id int64) (*User, error)
    Save(user *User) error
}
```

## 程式碼組織

<!-- [註釋] 可根據項目規模調整 -->

### 文件組織
- 每個包一個目錄
- 測試文件與源文件同目錄: `user.go` + `user_test.go`
- 相關類型放同一文件，文件不宜過大（建議 < 500 行）

### import 順序
- 標準庫 → 第三方庫 → 項目內部包
- 各組之間空行分隔

```go
import (
    "context"
    "fmt"
    "net/http"

    "github.com/gin-gonic/gin"
    "gorm.io/gorm"

    "qiandao/internal/model"
    "qiandao/internal/service"
)
```

### 項目結構（參考）

<!-- [註釋] 這是常見佈局，可根據項目實際情況調整 -->

```
project/
├── cmd/                    # 可執行文件入口
│   └── server/
│       └── main.go
├── internal/               # 私有程式碼（不可被外部導入）
│   ├── handler/           # HTTP 處理器
│   ├── service/           # 業務邏輯
│   ├── repository/        # 資料訪問
│   └── model/             # 資料模型
├── pkg/                    # 可被外部導入的公共程式碼
├── api/                    # API 定義（OpenAPI/protobuf）
├── configs/                # 配置文件
├── scripts/                # 腳本
├── go.mod
└── go.sum
```

## 錯誤處理

<!-- [註釋] Go 錯誤處理的核心原則，必須遵循 -->

### 基本原則
- **必須處理錯誤**，不能忽略
- 錯誤應該只處理一次（要麼返回，要麼記錄日誌）
- 添加上下文信息便於排查

```go
// ✅ 好：添加上下文
if err != nil {
    return fmt.Errorf("failed to query user %d: %w", userID, err)
}

// ✅ 好：記錄日誌後返回
if err != nil {
    log.Printf("failed to send email to %s: %v", email, err)
    return err
}

// ❌ 差：忽略錯誤
result, _ := doSomething()

// ❌ 差：重複處理（既記錄又包裝）
if err != nil {
    log.Printf("error: %v", err)
    return fmt.Errorf("failed: %w", err)  // 日誌和返回都有，上層可能再次記錄
}
```

### 錯誤包裝
- 使用 `%w` 包裝錯誤，保留錯誤鏈
- 使用 `errors.Is()` 和 `errors.As()` 檢查錯誤

```go
// 包裝錯誤
if err != nil {
    return fmt.Errorf("parse config: %w", err)
}

// 檢查錯誤類型
if errors.Is(err, os.ErrNotExist) {
    // 文件不存在的處理
}

var pathErr *os.PathError
if errors.As(err, &pathErr) {
    // 處理路徑錯誤
}
```

### 自定義錯誤
- 簡單場景用 `errors.New()` 或 `fmt.Errorf()`
- 需要攜帶信息時定義錯誤類型

```go
// 簡單錯誤
var ErrUserNotFound = errors.New("user not found")

// 攜帶信息的錯誤
type ValidationError struct {
    Field   string
    Message string
}

func (e *ValidationError) Error() string {
    return fmt.Sprintf("validation failed on %s: %s", e.Field, e.Message)
}
```

## 併發編程

<!-- [註釋] Go 併發是強項也是易錯點，需謹慎 -->

### 基本原則
- 優先使用 channel 通信，而非共享記憶體
- 啟動 goroutine 前考慮：誰來等待它？怎麼停止它？
- 使用 `context.Context` 控制生命週期

```go
// ✅ 好：使用 context 控制 goroutine
func process(ctx context.Context) error {
    done := make(chan error, 1)

    go func() {
        done <- doWork()
    }()

    select {
    case err := <-done:
        return err
    case <-ctx.Done():
        return ctx.Err()
    }
}

// ❌ 差：無法停止的 goroutine
go func() {
    for {
        doWork()  // 永遠無法停止
    }
}()
```

### 資料競爭
- 使用 `go test -race` 檢測競態
- 保護共享資料：channel、sync.Mutex、sync/atomic

```go
// ✅ 使用 mutex 保護
type Counter struct {
    mu    sync.Mutex
    count int
}

func (c *Counter) Inc() {
    c.mu.Lock()
    defer c.mu.Unlock()
    c.count++
}

// ✅ 使用 atomic
var count int64
atomic.AddInt64(&count, 1)
```

## 註釋規範

<!-- [註釋] 導出標識符必須有註釋，私有程式碼按需 -->

### 導出標識符
- 所有導出的類型、函數、常量、變量必須有註釋
- 註釋以標識符名稱開頭

```go
// User represents a registered user in the system.
type User struct {
    ID    int64
    Name  string
    Email string
}

// FindByID retrieves a user by their unique identifier.
// Returns ErrUserNotFound if the user does not exist.
func FindByID(id int64) (*User, error) {
    // ...
}
```

### 包註釋
- 每個包應有包註釋，放在任意一個源文件的 package 聲明前
- 簡短描述包的用途

```go
// Package user provides user management functionality including
// registration, authentication, and profile management.
package user
```

## 測試規範

<!-- [註釋] 測試是質量保證的關鍵 -->

### 測試函數命名
- 測試函數: `TestXxx`
- 基準測試: `BenchmarkXxx`
- 示例函數: `ExampleXxx`

```go
func TestFindByID(t *testing.T) {
    // ...
}

func TestFindByID_NotFound(t *testing.T) {
    // ...
}

func BenchmarkFindByID(b *testing.B) {
    for i := 0; i < b.N; i++ {
        FindByID(1)
    }
}
```

### 表驅動測試

<!-- [註釋] Go 推薦的測試模式 -->

```go
func TestAdd(t *testing.T) {
    tests := []struct {
        name     string
        a, b     int
        expected int
    }{
        {"positive", 1, 2, 3},
        {"negative", -1, -2, -3},
        {"zero", 0, 0, 0},
    }

    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            got := Add(tt.a, tt.b)
            if got != tt.expected {
                t.Errorf("Add(%d, %d) = %d, want %d", tt.a, tt.b, got, tt.expected)
            }
        })
    }
}
```

### 測試輔助
- 使用 `t.Helper()` 標記輔助函數
- 使用 `t.Cleanup()` 註冊清理函數

```go
func setupTestDB(t *testing.T) *gorm.DB {
    t.Helper()
    db := createTestDB()
    t.Cleanup(func() {
        closeDB(db)
    })
    return db
}
```

## 性能考慮

<!-- [註釋] 先寫正確的程式碼，再優化性能 -->

### 核心原則

| 原則 | 說明 |
|------|------|
| **先正確後優化** | 先確保功能正確，再考慮性能 |
| **先測量後優化** | 用 pprof 定位瓶頸，不要猜 |
| **80/20 原則** | 優化 20% 的熱點程式碼，獲得 80% 的收益 |

### 資料庫查詢優化

```go
// ❌ N+1 查詢問題
for _, user := range users {
    orders := db.Where("user_id = ?", user.ID).Find(&orders)
}

// ✅ 批量查詢 + 預加載
db.Preload("Orders").Find(&users)

// ✅ 或手動批量查詢
userIDs := extractIDs(users)
var orders []Order
db.Where("user_id IN ?", userIDs).Find(&orders)
orderMap := groupByUserID(orders)
```

### 記憶體優化

```go
// ✅ 預分配 slice 容量
users := make([]User, 0, len(ids))
for _, id := range ids {
    users = append(users, findUser(id))
}

// ✅ 使用 strings.Builder
var b strings.Builder
b.Grow(estimatedSize)
for _, s := range strs {
    b.WriteString(s)
}
result := b.String()

// ❌ 差：循環拼接字串
var result string
for _, s := range strs {
    result += s  // 每次都分配新記憶體
}

// ✅ 使用 sync.Pool 複用對象（高頻場景）
var bufPool = sync.Pool{
    New: func() interface{} {
        return new(bytes.Buffer)
    },
}

func process() {
    buf := bufPool.Get().(*bytes.Buffer)
    defer func() {
        buf.Reset()
        bufPool.Put(buf)
    }()
    // 使用 buf
}
```

### 併發控制

```go
// ✅ 使用 semaphore 限制併發數
sem := make(chan struct{}, maxConcurrency)
var wg sync.WaitGroup

for _, item := range items {
    wg.Add(1)
    sem <- struct{}{}
    go func(item Item) {
        defer func() {
            <-sem
            wg.Done()
        }()
        process(item)
    }(item)
}
wg.Wait()

// ✅ 使用 errgroup 處理併發錯誤
g, ctx := errgroup.WithContext(ctx)
g.SetLimit(maxConcurrency)

for _, item := range items {
    item := item
    g.Go(func() error {
        return process(ctx, item)
    })
}
if err := g.Wait(); err != nil {
    return err
}
```

### 避免常見陷阱

| 陷阱 | 解決方案 |
|------|---------|
| 循環中拼接字串 | 使用 `strings.Builder` |
| 未預分配 slice | `make([]T, 0, cap)` |
| defer 在熱路徑 | 熱路徑避免 defer，或提取到單獨函數 |
| 頻繁創建臨時對象 | 使用 `sync.Pool` |
| 鎖粒度過大 | 縮小臨界區，考慮讀寫鎖 |
| 無限制併發 | 使用 semaphore 或 worker pool |

### 性能分析工具

```bash
# CPU 分析
go test -cpuprofile=cpu.prof -bench=.
go tool pprof cpu.prof

# 記憶體分析
go test -memprofile=mem.prof -bench=.
go tool pprof mem.prof

# 實時分析（需要導入 net/http/pprof）
go tool pprof http://localhost:6060/debug/pprof/profile
```

## 規則溯源要求

當回覆明確受到本規則約束時，在回覆末尾聲明：

```
> 📋 本回復遵循規則：`go-style.md` - [具體章節]
```

---

## 參考資料

- [Effective Go](https://go.dev/doc/effective_go)
- [Go Code Review Comments](https://github.com/golang/go/wiki/CodeReviewComments)
- [Uber Go Style Guide](https://github.com/uber-go/guide/blob/master/style.md)
- [Standard Go Project Layout](https://github.com/golang-standards/project-layout)
