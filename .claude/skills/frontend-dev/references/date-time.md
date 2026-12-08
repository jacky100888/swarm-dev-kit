# JS/TS 日期計算最佳實踐

## 核心原則

"N 個月" = `dayjs().add(N, 'month')` 或 `addMonths(date, N)`，保持日不變。僅當需求明確要求"月末"時才用 `endOf('month')`。

---

## dayjs（推薦）

```typescript
import dayjs from 'dayjs'

// ✅ 正確：保持日不變
const base = dayjs('2025-09-27')
const due = base.add(3, 'month')
// 結果: 2025-12-27

// ❌ 錯誤：月末對齊（除非需求明確要求）
const wrong = base.add(3, 'month').endOf('month')
// 結果: 2025-12-31
```

## date-fns（備選）

```typescript
import { addMonths, subMonths } from 'date-fns'

// 加 3 個月
const due = addMonths(new Date('2025-09-27'), 3)
// 結果: 2025-12-27

// 減 1 個月
const prev = subMonths(new Date('2026-03-15'), 1)
// 結果: 2026-02-15
```

## 賬期/逾期日期計算

```typescript
function calculateDueDate(invoiceDate: string, termMonths: number): string {
  return dayjs(invoiceDate).add(termMonths, 'month').format('YYYY-MM-DD')
}

function calculateDueDateByDays(invoiceDate: string, termDays: number): string {
  return dayjs(invoiceDate).add(termDays, 'day').format('YYYY-MM-DD')
}
```

## 禁止的做法

- ❌ `endOf('month')` 用於普通"N 個月"計算
- ❌ 手動操作 `Date` 對象的 `setMonth()`（邊界處理不可靠）
- ❌ 手動計算月份天數
