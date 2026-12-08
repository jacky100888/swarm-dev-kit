---
name: go-dev
description: Go 開發規範，包含命名約定、錯誤處理、併發編程、測試規範等
version: v3.0
paths:
  - "**/*.go"
  - "**/go.mod"
  - "**/go.sum"
---

# Go 開發規範

> 參考來源: Effective Go、Go Code Review Comments、uber-go/guide

---

## 工具鏈

```bash
goimports -w .                    # 格式化並整理 import
go vet ./...                      # 靜態分析
golangci-lint run                 # 綜合檢查
go test -v -race -cover ./...     # 測試（含競態檢測和覆蓋率）
```

---

## 命名約定

| 類型 | 規則 | 示例 |
|------|------|------|
| 包名 | 小寫單詞，不用下劃線 | `user`, `orderservice` |
| 變量/函數 | 駝峰命名，縮寫詞一致大小寫 | `userID`, `HTTPServer` |
| 常量 | 導出用駝峰，私有可駝峰或全大寫 | `MaxRetryCount` |
| 接口 | 單方法用方法名+er | `Reader`, `Writer` |

**禁止**: `common`, `util`, `base` 等無意義包名

---

## import 順序

```go
import (
    "context"           // 標準庫
    "fmt"

    "github.com/gin-gonic/gin"  // 第三方庫

    "project/internal/model"     // 項目內部
)
```

---

## 錯誤處理

**必須處理錯誤**，不能忽略：

```go
// ✅ 好：添加上下文
if err != nil {
    return fmt.Errorf("failed to query user %d: %w", userID, err)
}

// ❌ 差：忽略錯誤
result, _ := doSomething()
```

**錯誤包裝**: 使用 `%w` 保留錯誤鏈，用 `errors.Is()` / `errors.As()` 檢查

---

## 併發編程

**基本原則**:
- 優先使用 channel 通信
- 啟動 goroutine 前考慮：誰來等待它？怎麼停止它？
- 使用 `context.Context` 控制生命週期

```go
// ✅ 好：使用 context 控制
func process(ctx context.Context) error {
    done := make(chan error, 1)
    go func() { done <- doWork() }()

    select {
    case err := <-done:
        return err
    case <-ctx.Done():
        return ctx.Err()
    }
}
```

**資料競爭**: 使用 `go test -race` 檢測

---

## 測試規範

```go
// 表驅動測試
func TestAdd(t *testing.T) {
    tests := []struct {
        name     string
        a, b     int
        expected int
    }{
        {"positive", 1, 2, 3},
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

---

## 性能優化

| 陷阱 | 解決方案 |
|------|---------|
| 循環中拼接字串 | 使用 `strings.Builder` |
| 未預分配 slice | `make([]T, 0, cap)` |
| N+1 查詢 | 批量查詢 + 預加載 |
| 無限制併發 | 使用 semaphore 或 worker pool |
| Raw SQL 別名用了保留字 | 避免 `year_month`/`order`/`status`/`rank` 等 MySQL 保留字做別名 |

```bash
# 性能分析
go test -cpuprofile=cpu.prof -bench=.
go tool pprof cpu.prof
```

---

## 項目結構

```
project/
├── cmd/                    # 可執行文件入口
├── internal/               # 私有程式碼
│   ├── handler/
│   ├── service/
│   ├── repository/
│   └── model/
├── pkg/                    # 公共程式碼
├── go.mod
└── go.sum
```

---

## 詳細參考

| 文件 | 內容 |
|------|------|
| `references/go-style.md` | 命名約定、錯誤處理、併發、測試、性能 |
| `references/date-time.md` | 日期加減、賬期計算、AddDate 溢出處理 |

---

> 📋 本回復遵循：`go-dev` - [具體章節]
