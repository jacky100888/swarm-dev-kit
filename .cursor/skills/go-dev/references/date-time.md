# Go 日期計算最佳實踐

## 核心原則

"N 個月" = `AddDate(0, N, 0)`，保持日不變。僅當需求明確要求"月末"時才手動調整。

---

## 日期加減

```go
// ✅ 正確：保持日不變
base := time.Date(2025, 9, 27, 0, 0, 0, 0, time.Local)
due := base.AddDate(0, 3, 0)
// 結果: 2025-12-27

// ❌ 錯誤：手動算月末
due := time.Date(2025, 12+1, 0, 0, 0, 0, 0, time.Local)
// 結果: 2025-12-31
```

## 前 N 月 / 後 N 月

```go
// 前 1 個月
lastMonth := time.Now().AddDate(0, -1, 0)

// 後 3 個月
threeMonthsLater := time.Now().AddDate(0, 3, 0)
```

## 賬期/逾期日期計算

```go
// 賬期 N 個月
func CalculateDueDateByMonths(invoiceDate time.Time, termMonths int) time.Time {
    return invoiceDate.AddDate(0, termMonths, 0)
}

// 賬期 N 天
func CalculateDueDateByDays(invoiceDate time.Time, termDays int) time.Time {
    return invoiceDate.AddDate(0, 0, termDays)
}
```

## Go 的月末溢出行為

Go 的 `AddDate` 會自動規範化溢出日期：
- `time.Date(2025, 1, 31, ...).AddDate(0, 1, 0)` → `2025-03-03`（非 2 月 28 日）

如果需要"鉗位"到月末，需手動處理：

```go
func AddMonthsClamped(t time.Time, months int) time.Time {
    result := t.AddDate(0, months, 0)
    // 如果日期溢出到下個月，回退到上月最後一天
    if result.Day() < t.Day() {
        return result.AddDate(0, 0, -result.Day())
    }
    return result
}
```

## 禁止的做法

- ❌ 手動計算月份天數（`switch month { case 2: ... }`）
- ❌ 用字串拼接構造日期
