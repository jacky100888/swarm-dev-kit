# 模組化原則詳細案例

> 配合 [SKILL.md](../SKILL.md) 使用。本文件提供原則 2、3、4 的詳細案例與反例。

---

## 調用深度

### 衡量

調用棧深度 = 從入口到達最底層調用所需的函數跳轉次數。

| 深度 | 評估 |
|------|------|
| 1-3 層 | ✅ 健康 |
| 4-5 層 | ⚠️ 可接受，需關注 |
| 6+ 層 | ❌ 壞味道，定位困難 |

### ❌ 反例：六層調用鏈

```go
// HTTP handler
func CreateOrder(c *gin.Context) {
    orderService.Create(...)
}

// Service A
func (s *OrderService) Create(...) {
    s.validator.Validate(...)
}

// Validator
func (v *OrderValidator) Validate(...) {
    v.userChecker.Check(...)
}

// User checker
func (c *UserChecker) Check(...) {
    c.permissionResolver.Resolve(...)
}

// Permission resolver
func (r *PermissionResolver) Resolve(...) {
    r.policyEngine.Evaluate(...)
}

// Policy engine
func (e *PolicyEngine) Evaluate(...) { ... }
```

**問題**：6 層棧，定位"權限不通過"需要進棧 6 次；任何中間層加日誌都影響所有調用方。

### ✅ 正例：扁平化 + 邊界統一

```go
// HTTP handler（邊界層，統一異常包裝）
func CreateOrder(c *gin.Context) {
    req := parseRequest(c)
    if err := req.Validate(); err != nil {  // 早期 return
        c.JSON(400, ErrorResp(err))
        return
    }

    order, err := orderService.Create(c.Request.Context(), req)
    if err != nil {
        c.JSON(500, ErrorResp(err))
        return
    }
    c.JSON(200, SuccessResp(order))
}

// Service（業務核心，2 層就到 DAO）
func (s *OrderService) Create(ctx context.Context, req CreateReq) (*Order, error) {
    if !s.userRepo.HasPermission(ctx, req.UserID, "order:create") {
        return nil, ErrPermissionDenied
    }
    return s.orderRepo.Insert(ctx, req.ToEntity())
}
```

**改善**：3 層調用，權限檢查直接落到 Repo，無中間編排層。

### 改造手段

1. **提前 return**：用 guard clause 代替深嵌套，減少層次感
2. **合併適配器**：去掉只做轉調用的"中間層" Service
3. **事件解耦**：跨模組協作走事件總線，不直接調用
4. **依賴反轉**：通過接口注入打破長鏈

---

## 扇入扇出

### 衡量

- **扇出**（Fan-Out）：本方法直接調用的其他方法/模組數
- **扇入**（Fan-In）：本方法被多少處調用

| 指標 | 健康範圍 |
|------|---------|
| 扇出 | ≤ 5 |
| 扇入 | 越高越好（說明覆用價值大） |

### ❌ 反例：上帝服務（扇出 8）

```java
@Service
public class OrderService {
    @Autowired private UserService userService;
    @Autowired private CouponService couponService;
    @Autowired private PaymentService paymentService;
    @Autowired private StockService stockService;
    @Autowired private NotifyService notifyService;
    @Autowired private AuditService auditService;
    @Autowired private CacheService cacheService;
    @Autowired private MetricsService metricsService;

    public Order create(CreateOrderDTO dto) {
        // 在一個方法裡串聯 8 個 service
    }
}
```

**問題**：
- 任何一個 service 改動都可能炸這裡
- 單元測試需要 mock 8 個依賴
- 難以拆分，難以複用

### ✅ 正例：拆分為編排 + 核心 + 適配器

```java
// 1. 核心業務（僅依賴 Repo 和領域服務，扇出 2）
@Service
public class OrderCoreService {
    @Autowired private OrderRepository orderRepo;
    @Autowired private StockChecker stockChecker;

    public Order create(OrderCreateCmd cmd) {
        stockChecker.assertAvailable(cmd.items());
        return orderRepo.save(Order.from(cmd));
    }
}

// 2. 編排器（明確表達"創建訂單"的完整流程，扇出 4，但僅做編排）
@Service
public class OrderOrchestrator {
    @Autowired private OrderCoreService coreService;
    @Autowired private CouponService couponService;
    @Autowired private PaymentService paymentService;
    @Autowired private OrderEventPublisher publisher;

    @Transactional
    public Order placeOrder(CreateOrderDTO dto) {
        couponService.consume(dto.couponId(), dto.userId());
        Order order = coreService.create(dto.toCmd());
        paymentService.charge(order);
        publisher.published(order);  // 通知/審計/快取通過事件解耦
        return order;
    }
}

// 3. 監聽器（通過事件訂閱，與核心解耦，扇出 1）
@Component
public class OrderEventListener {
    @EventListener
    public void onOrderPlaced(OrderPlacedEvent event) {
        notifyService.send(event);
        auditService.record(event);
        metricsService.count(event);
    }
}
```

**改善**：核心扇出 2，編排扇出 4（含事件發佈），通知/審計/指標走事件訂閱，扇出可控。

### 改造手段

1. **抽取核心**：把純業務核心抽出，只依賴最少模組
2. **事件化副作用**：通知、審計、快取、指標通過事件訂閱
3. **門面模式**：把多個相關 service 合併為一個 facade，調用方扇出降為 1

---

## 邊界清晰（接口契約統一）

### 衡量

| 維度 | 檢查項 |
|------|--------|
| 入參 | 類型/必填/預設值有明確定義？ |
| 出參 | 成功/失敗包裝統一？分頁結構一致？ |
| 異常 | 錯誤碼體系統一？還是混合拋異常/返 null？ |

### ❌ 反例：三種返回路徑混用

```typescript
// Service A：成功返回 data，失敗返 null
async function getUser(id: string): Promise<User | null> {
    const user = await db.user.findUnique({ where: { id } })
    return user
}

// Service B：成功返回 data，失敗拋異常
async function getOrder(id: string): Promise<Order> {
    const order = await db.order.findUnique({ where: { id } })
    if (!order) throw new NotFoundError('order not found')
    return order
}

// Service C：自定義包裝
async function getProduct(id: string): Promise<{ ok: boolean, data?: Product, error?: string }> {
    // ...
}
```

**問題**：調用方需要為每個 service 寫不同的處理邏輯：

```typescript
const user = await getUser(id)
if (!user) { /* 處理 null */ }

try {
    const order = await getOrder(id)
} catch (e) { /* 處理異常 */ }

const result = await getProduct(id)
if (!result.ok) { /* 處理 ok 字段 */ }
```

### ✅ 正例：統一契約

```typescript
// 全項目統一響應類型
type Result<T> = { code: 0, data: T } | { code: number, message: string }

async function getUser(id: string): Promise<Result<User>> {
    const user = await db.user.findUnique({ where: { id } })
    if (!user) return { code: 404, message: 'user not found' }
    return { code: 0, data: user }
}

async function getOrder(id: string): Promise<Result<Order>> { /* 同樣的包裝 */ }
async function getProduct(id: string): Promise<Result<Product>> { /* 同樣的包裝 */ }

// 調用方處理邏輯統一
const result = await getUser(id)
if (result.code !== 0) {
    return handleError(result)
}
const user = result.data
```

### 改造手段

1. **統一響應包裝**：項目級 `Result<T>` / `ApiResponse<T>` 類型
2. **邊界異常攔截**：業務層拋異常 → middleware/interceptor 轉統一格式
3. **早期 return**：用 guard clause 替代深嵌套，函數仍有多個 return 點但語義清晰
4. **分頁結構統一**：`{ list, total, page, pageSize }` 等結構跨接口一致

---

## 速查總結

| 原則 | 紅線 | 改造方向 |
|------|------|---------|
| 調用深度 | > 5 層 | 扁平化、事件解耦、合併適配器 |
| 扇出 | > 5 | 抽核心、事件化、門面 |
| 扇入 | 越多越好 | 抽工具/純函數複用 |
| 邊界清晰 | 多種返回路徑 | 統一 Result 類型，邊界攔截 |
