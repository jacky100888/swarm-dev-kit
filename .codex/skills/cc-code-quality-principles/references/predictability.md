# 可預測性詳細案例

> 配合 [SKILL.md](../SKILL.md) 使用。本文件提供原則 6（功能可預測）的詳細案例與反例。

可預測性 = 給定相同的輸入和環境，函數總是返回相同的輸出，並且副作用可控。

---

## 冪等性

### 定義

對**寫操作**：同一請求執行 N 次，結果與執行 1 次完全等價（不重複扣款、不重複發貨、不重複發通知）。

### ❌ 反例：HTTP 重試導致重複扣款

```typescript
async function chargeOrder(orderId: string) {
    const order = await db.order.findUnique({ where: { id: orderId } })
    if (order.status !== 'PENDING') {
        throw new Error('order not in pending status')
    }

    await paymentGateway.charge(order.amount)
    await db.order.update({
        where: { id: orderId },
        data: { status: 'PAID' }
    })
}
```

**問題**：
- 客戶端超時重試 → 同時兩個請求進入
- 兩個請求都看到 `status=PENDING`，都調用 `paymentGateway.charge()`
- 扣兩次款，但最終狀態仍是 `PAID`，難以察覺

### ✅ 正例：冪等鍵 + 資料庫唯一約束

```typescript
async function chargeOrder(orderId: string, idempotencyKey: string) {
    // 1. 冪等鍵先行寫入（資料庫唯一約束）
    try {
        await db.paymentLog.create({
            data: { orderId, idempotencyKey, status: 'PROCESSING' }
        })
    } catch (e) {
        if (isUniqueViolation(e)) {
            // 重複請求，返回已有結果
            return await db.paymentLog.findUnique({ where: { idempotencyKey } })
        }
        throw e
    }

    // 2. 實際扣款（帶網關側冪等鍵）
    const result = await paymentGateway.charge({
        amount: order.amount,
        idempotencyKey  // 網關也用同一個 key 去重
    })

    // 3. 更新日誌
    await db.paymentLog.update({
        where: { idempotencyKey },
        data: { status: 'SUCCESS', txId: result.txId }
    })

    return result
}
```

### 冪等鍵策略

| 策略 | 適用場景 | 示例 |
|------|---------|------|
| 客戶端生成 UUID | API 調用 | `idempotency_key: uuid-v4` |
| 業務唯一標識 | 訂單創建 | `out_trade_no` |
| 內容 hash | 消息去重 | `sha256(payload)` |
| 時間窗口 + 業務 key | 高頻操作 | `userId + minute_bucket` |

### 資料庫層

寫操作的冪等性必須有**資料庫層兜底**：
- 唯一索引（避免應用層判斷失效）
- `INSERT ... ON CONFLICT DO NOTHING`（PostgreSQL）
- `INSERT IGNORE`（MySQL）

---

## 副作用控制

### 定義

副作用 = 函數除返回值外，對外界產生的任何變化（IO、DB、網路、全域變量、文件、隨機數、時間）。

### 原則

1. **核心業務純函數化**：能不依賴 IO 就不依賴
2. **副作用集中邊界**：所有 IO 集中在 handler / repository / adapter
3. **顯式注入**：不要在函數內部 `new SomeClient()`，通過參數注入

### ❌ 反例：業務函數內藏 IO

```python
def calculate_discount(order):
    # 業務計算
    base_discount = order.amount * 0.1

    # 副作用 1：訪問 DB
    user = db.query(User).filter_by(id=order.user_id).first()
    if user.is_vip:
        base_discount *= 1.5

    # 副作用 2：訪問 Redis
    promo_active = redis.get('promo:active')
    if promo_active == '1':
        base_discount += 10

    # 副作用 3：調用外部 API
    coupon_info = http.get(f'/coupons/{order.coupon_id}').json()
    if coupon_info['valid']:
        base_discount += coupon_info['value']

    return base_discount
```

**問題**：
- 單元測試需要 mock 3 個外部依賴
- 難以復現 bug（依賴 DB/Redis/HTTP 狀態）
- 性能問題：每次計算都觸發 IO

### ✅ 正例：純函數 + 邊界注入

```python
# 純函數（核心計算）
def calculate_discount(
    base_amount: Decimal,
    is_vip: bool,
    promo_active: bool,
    coupon_value: Decimal,
) -> Decimal:
    discount = base_amount * Decimal('0.1')
    if is_vip:
        discount *= Decimal('1.5')
    if promo_active:
        discount += Decimal('10')
    discount += coupon_value
    return discount

# 邊界層（聚合 IO）
def get_order_discount(order_id: int) -> Decimal:
    order = order_repo.find(order_id)
    user = user_repo.find(order.user_id)
    promo_active = promo_cache.is_active()
    coupon = coupon_api.fetch(order.coupon_id)

    return calculate_discount(
        base_amount=order.amount,
        is_vip=user.is_vip,
        promo_active=promo_active,
        coupon_value=coupon.value if coupon.valid else Decimal('0'),
    )
```

**改善**：核心計算純函數化，可獨立測試；IO 集中在 `get_order_discount`。

---

## 時間與隱式依賴

### ❌ 反例：業務依賴系統時區

```go
func IsBusinessHours() bool {
    now := time.Now()
    hour := now.Hour()
    return hour >= 9 && hour < 18
}
```

**問題**：
- 部署到不同時區機器，行為不一致
- 單元測試無法穩定（依賴 `time.Now()`）
- 跨夜定時任務可能跑兩次或跑零次

### ✅ 正例：時間作為參數 + UTC 內部表達

```go
func IsBusinessHours(now time.Time, tz *time.Location) bool {
    local := now.In(tz)
    hour := local.Hour()
    return hour >= 9 && hour < 18
}

// 調用方注入
tz, _ := time.LoadLocation("Asia/Shanghai")
ok := IsBusinessHours(time.Now(), tz)
```

**改善**：可測試（注入 fixed time），時區明確（注入 location）。

> 詳見 `cc-time-zone-safety` skill。

### 其他隱式依賴

| 隱式依賴 | 注入方式 |
|---------|---------|
| 當前時間 | 函數參數 `now time.Time` |
| 隨機數 | 注入 `rng *rand.Rand` |
| UUID | 注入 ID 生成器接口 |
| 配置 | 顯式 config 對象，不讀全域 |
| 當前用戶 | 顯式 context.Context |

---

## 可測試性

### 檢查清單

- [ ] 核心業務能不能在**不啟動整個應用**的情況下跑通測試？
- [ ] 是否依賴了**外部不可控的狀態**（真實 DB/Redis/HTTP）？
- [ ] 給定**固定輸入**，是否能得到**確定輸出**？
- [ ] 測試是否能在 **CI 跑 100 次都通過**（無 flaky）？

### ❌ 反例：測試需要真實 Redis

```java
@Test
void testRateLimit() {
    // 必須有真實 Redis
    rateLimiter.acquire("user-1");
    rateLimiter.acquire("user-1");
    rateLimiter.acquire("user-1");
    assertThrows(RateLimitExceededException.class, () -> {
        rateLimiter.acquire("user-1");
    });
}
```

**問題**：CI 環境必須裝 Redis；併發跑測試會汙染狀態。

### ✅ 正例：限流邏輯純函數化

```java
// 純計算
public class TokenBucket {
    public Result tryAcquire(BucketState state, long now, int tokens) {
        // 純函數：根據當前狀態和時間，計算是否放行
        BucketState newState = refill(state, now);
        if (newState.tokens >= tokens) {
            return Result.ok(newState.consume(tokens));
        }
        return Result.denied(newState);
    }
}

// 測試無需任何外部依賴
@Test
void testRateLimit() {
    BucketState state = BucketState.of(capacity=3, refillRate=1);
    long now = 0;

    state = bucket.tryAcquire(state, now, 1).getNewState();
    state = bucket.tryAcquire(state, now, 1).getNewState();
    state = bucket.tryAcquire(state, now, 1).getNewState();

    Result fourth = bucket.tryAcquire(state, now, 1);
    assertFalse(fourth.isAllowed());
}
```

---

## 速查總結

| 維度 | 紅線 | 改造方向 |
|------|------|---------|
| 冪等性 | 寫操作無冪等鍵 | 冪等鍵 + DB 唯一約束 |
| 副作用 | 核心業務函數內含 IO | 純函數 + 邊界注入 |
| 時間 | 業務直接調 time.Now() | 時間作為參數 |
| 測試 | 單測依賴真實外部服務 | 抽離純函數核心 |

---

## 相關 skill

- `cc-time-zone-safety`：時間處理具體規範
- `cc-redis-safety`：Redis 冪等鍵的具體寫法
- `cc-query-performance-safety`：N+1 等性能陷阱
- `cc-payment-callback-safety`：支付回調冪等性的專項
