# 併發與資料庫模式

> 解決 Race Condition、N+1 查詢、原子更新等常見問題的標準模式。

---

## 1. 解決 Get-Or-Create 併發競爭

**場景**：高併發下檢查記錄是否存在，不存在則創建。
**反模式**：`check-then-act`（先 `findBy` 後 `save`），併發時會產生重複資料或異常。

### ✅ 推薦方案：唯一索引兜底 + 異常捕獲

利用資料庫唯一索引作為最後防線，程式碼層面捕獲衝突異常。

```java
public Account getOrCreateAccount(Long userId) {
    // 1. 嘗試直接查詢
    return accountRepo.findByUserId(userId)
        .orElseGet(() -> {
            try {
                // 2. 併發關鍵點：可能多個執行緒同時進入此處
                Account newAccount = new Account(userId);
                return accountRepo.save(newAccount);
            } catch (DataIntegrityViolationException e) {
                // 3. 捕獲唯一索引衝突，說明已被其他執行緒創建
                // 4. 重新查詢（此時一定存在）
                return accountRepo.findByUserId(userId)
                    .orElseThrow(() -> new IllegalStateException("Account creation conflict handling failed", e));
            }
        });
}
```

---

## 2. N+1 查詢防範

**場景**：在循環中調用 Repository 查詢方法（如 `findById`, `countBy`）。
**反模式**：`items.forEach(item -> repo.findById(item.getId()))`。

### ✅ 推薦方案：循環外批量查詢 + 記憶體匹配

將 N 次資料庫互動合併為 1 次。

```java
public List<OrderDTO> calculatePoints(List<Order> orders) {
    // 1. 提取所有需要的 ID
    List<Long> userIds = orders.stream().map(Order::getUserId).distinct().collect(Collectors.toList());

    // 2. 批量查詢（一次 DB 互動）
    Map<Long, Integer> userLevels = userRepo.findAllById(userIds).stream()
        .collect(Collectors.toMap(User::getId, User::getLevel));

    // 3. 記憶體匹配計算
    return orders.stream().map(order -> {
        Integer level = userLevels.getOrDefault(order.getUserId(), 1);
        return new OrderDTO(order, calculate(order, level));
    }).collect(Collectors.toList());
}
```

---

## 3. 原子更新（餘額/庫存扣減）

**場景**：扣減餘額、庫存等數值。
**反模式**：`read-modify-write`（先 `get`，記憶體計算，再 `set`），併發會導致丟失更新。

### ✅ 推薦方案：CAS 思想 SQL 更新

讓資料庫保證原子性，通過影響行數判斷成功。

**Repository:**

```java
@Modifying
@Query("UPDATE Account a SET a.balance = a.balance - :amount WHERE a.id = :id AND a.balance >= :amount")
int deductBalance(@Param("id") Long id, @Param("amount") BigDecimal amount);
```

**Service:**

```java
@Transactional
public void pay(Long accountId, BigDecimal amount) {
    int updatedRows = accountRepo.deductBalance(accountId, amount);
    if (updatedRows == 0) {
        throw new BusinessException("餘額不足或賬戶不存在");
    }
}
```

---

## 4. SQL 聚合優化（多重 Count）

**場景**：需要統計多個不同條件的總數（如：總訂單數、逾期訂單數）。
**反模式**：執行多條 SQL (`countByStatus`, `countByOverdue`)。

### ✅ 推薦方案：CASE WHEN 聚合

一條 SQL 計算所有指標。

**Repository:**

```java
@Query("SELECT new com.example.dto.StatsDTO(" +
       "  COUNT(o), " +
       "  SUM(CASE WHEN o.status = 'PAID' THEN 1 ELSE 0 END), " +
       "  SUM(CASE WHEN o.dueDate < CURRENT_DATE AND o.status != 'PAID' THEN 1 ELSE 0 END) " +
       ") FROM Order o WHERE o.tenantId = :tenantId")
StatsDTO getStats(@Param("tenantId") Long tenantId);
```

---

## 5. Redis + DB 多資料源一致性

**場景**：庫存、餘額等熱資料用 Redis 做原子扣減，DB 做持久化記錄。
**核心問題**：Redis 操作不參與 `@Transactional` 回滾，兩者之間存在一致性風險。

### 5.1 單一資料源原則（禁止 TOCTOU 跨資料源）

校驗和扣減必須在同一資料源完成，禁止用 DB 校驗 + Redis 扣減。

```java
// ❌ TOCTOU 競態：DB 校驗與 Redis 扣減資料源不一致
@Transactional
public void createOrder(OrderRequest request) {
    Product product = productRepo.findById(request.getProductId());
    if (product.getStock() < request.getQuantity()) {  // DB 校驗
        throw new BusinessException("庫存不足");
    }
    // 高併發下 DB stock 可能大於 Redis stock，校驗通過但扣減失敗
    redisTemplate.opsForValue().decrement("stock:" + request.getProductId(), request.getQuantity());  // Redis 扣減
}

// ✅ 完全依賴 Redis 原子扣減結果，不做 DB 前置校驗
@Transactional
public void createOrder(OrderRequest request) {
    Long remaining = redisTemplate.opsForValue()
        .decrement("stock:" + request.getProductId(), request.getQuantity());
    if (remaining == null || remaining < 0) {  // null: key 不存在; < 0: 庫存不足
        // 扣減失敗，回補 Redis
        redisTemplate.opsForValue()
            .increment("stock:" + request.getProductId(), request.getQuantity());
        throw new BusinessException("庫存不足");
    }
    // Redis 扣減成功，繼續 DB 操作...
    orderRepo.save(buildOrder(request));
}
```

### 5.2 操作順序：先 DB 後 Redis，或 Redis 先扣 + 失敗補償

Redis 操作不受 `@Transactional` 管理，DB 回滾時 Redis 不會自動恢復。

| 方案 | 操作順序 | 適用場景 |
|------|---------|---------|
| **A. 先 DB 後 Redis** | DB 寫入 -> Redis 更新 | DB 為主、Redis 為快取 |
| **B. Redis 先扣 + 補償** | Redis 扣減 -> DB 寫入 -> 失敗時回補 Redis | Redis 為主、高併發扣減 |

```java
// ❌ Redis 先扣，DB 後寫，無補償 —— DB 回滾後 Redis 庫存永久丟失
@Transactional
public void lockStock(Long productId, int quantity) {
    redisTemplate.opsForValue().decrement("stock:" + productId, quantity);  // Redis 先扣
    stockLockRepo.save(new StockLock(productId, quantity));  // DB 後寫
    // 如果 save 拋異常，DB 回滾，但 Redis 已扣減，庫存"漏"掉
}

// ✅ 方案 B：Redis 先扣 + try-catch 補償
@Transactional
public void lockStock(Long productId, int quantity) {
    // 1. Redis 原子扣減
    Long remaining = redisTemplate.opsForValue()
        .decrement("stock:" + productId, quantity);
    if (remaining == null || remaining < 0) {
        redisTemplate.opsForValue().increment("stock:" + productId, quantity);
        throw new BusinessException("庫存不足");
    }
    try {
        // 2. DB 持久化
        stockLockRepo.save(new StockLock(productId, quantity));
        orderRepo.save(buildOrder(productId, quantity));
    } catch (Exception e) {
        // 3. DB 失敗，回補 Redis
        redisTemplate.opsForValue().increment("stock:" + productId, quantity);
        throw e;
    }
}
```

### 5.3 決策速查

```
Redis + DB 一起用？
├─ Redis 僅做快取（讀多寫少）→ 方案 A：先寫 DB，再更新 Redis
├─ Redis 做原子扣減（高併發）→ 方案 B：Redis 先扣，失敗補償
└─ 校驗邏輯 → 只信任原子操作結果，不做跨資料源前置校驗
```
