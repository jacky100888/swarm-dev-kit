# Java 日期計算最佳實踐

## 核心原則

"N 個月" = `plusMonths(N)`，保持日不變。僅當需求明確要求"月末"時才用 `YearMonth.atEndOfMonth()`。

---

## 日期加減

```java
// ✅ 正確：保持日不變
LocalDate base = LocalDate.of(2025, 9, 27);
LocalDate due = base.plusMonths(3);
// 結果: 2025-12-27

// ❌ 錯誤：月末對齊（除非需求明確要求）
YearMonth ym = YearMonth.from(base).plusMonths(3);
LocalDate wrong = ym.atEndOfMonth();
// 結果: 2025-12-31
```

## 前 N 月 / 後 N 月

```java
// 前 1 個月
LocalDate lastMonth = LocalDate.now().minusMonths(1);

// 後 3 個月
LocalDate threeMonthsLater = LocalDate.now().plusMonths(3);
```

## 賬期/逾期日期計算

```java
// 賬期 N 個月：開票日 + N 月
public LocalDate calculateDueDateByMonths(LocalDate invoiceDate, int termMonths) {
    return invoiceDate.plusMonths(termMonths);
}

// 賬期 N 天：開票日 + N 天
public LocalDate calculateDueDateByDays(LocalDate invoiceDate, int termDays) {
    return invoiceDate.plusDays(termDays);
}
```

## 禁止的做法

- ❌ `YearMonth.atEndOfMonth()` 用於普通"N 個月"計算
- ❌ 手動計算月份天數（`switch(month) { case 2: ... }`）
- ❌ 用 `Calendar` 替代 `java.time` API
