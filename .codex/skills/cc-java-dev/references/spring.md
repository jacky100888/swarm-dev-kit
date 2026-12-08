# Spring Boot 進階規範

> 注入方式、Auth 降級、循環依賴防範、self-invocation 陷阱、分頁參數規範

---

## 基礎注入

```java
// ✅ 構造函數注入
@Service
@RequiredArgsConstructor
public class UserService {
    private final UserRepository userRepository;
    private final EmailService emailService;
}

// ✅ REST Controller
@RestController
@RequestMapping("/api/users")
public class UserController {
    @GetMapping("/{id}")
    public ResponseEntity<UserDto> findById(@PathVariable Long id) {
        return userService.findById(id)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }
}
```

---

## Auth Filter 降級原則

| 規則 | 說明 |
|------|------|
| ✅ optional-auth 路徑遇到無效/過期/不完整 token 時降級為匿名訪問 | 不應返回 401/403 |
| ❌ 禁止部分憑證用戶體驗差於匿名用戶 | 如：臨時 token 在公開接口返回 403 |

---

## 循環依賴防範（Spring Boot 3.x）

Spring Boot 3.x 預設禁止構造器循環依賴。從大 Service 拆分子 Service 時必須檢查依賴方向。

| 處理方式 | 優先級 | 適用場景 |
|----------|--------|---------|
| 提取公共方法到獨立工具類 | ✅ 首選 | 純工具方法（如 resolveTenantIds） |
| `@Lazy` 字段注入 | ⚠️ 應急 | 確實需要雙向調用 |
| `Function<>` 回調 | ⚠️ 備選 | 靈活但增加複雜度 |

```java
// ❌ 拆分後子服務回調父服務 → 循環依賴
@RequiredArgsConstructor
public class ReportInvoiceService {
    private final ReportService reportService; // 啟動失敗！
}

// ✅ 提取公共方法到獨立類
@Component
public class TenantHelper {
    public List<Long> resolveTenantIds(Long tenantId) { ... }
}
```

> 詳見 `cc-refactor-safety` skill - 陷阱 #5

---

## Spring self-invocation 陷阱（`@Transactional` / `@Async` / `@Cacheable` 失效）

**根因**：Spring 註解通過 AOP 代理生效，`this.someMethod()` 是直接方法調用，**不經過代理**，所以註解形同虛設。最常見的踩坑場景：

```java
@Service
public class ProductService {
    public BulkDeleteResult bulkDelete(List<Long> ids) {
        for (Long id : ids) {
            try {
                deleteProduct(id, "批量清理");  // ❌ this 調用，不走代理
                // → @Transactional 不生效
                // → 內部的 @Modifying JPA 查詢拋 "Executing an update/delete query"
                // → 全部 29 條都 failed，看起來像權限問題，實際是事務問題
            } catch (Exception e) { /* ... */ }
        }
        return result;
    }

    @Transactional
    public void deleteProduct(Long id, String reason) {
        productSupplierRepository.deleteByProductId(id);  // @Modifying 必須在事務中
        // ...
    }
}
```

### 修復方案

**方案 1：self-injection（推薦）**

```java
@Service
public class ProductService {
    @Autowired
    @Lazy  // 解決 self-injection 的循環依賴
    private ProductService self;

    public BulkDeleteResult bulkDelete(List<Long> ids) {
        for (Long id : ids) {
            self.deleteProduct(id, "批量清理");  // ✅ 走代理
        }
    }

    @Transactional
    public void deleteProduct(Long id, String reason) { /* ... */ }
}
```

**方案 2：拆分到不同 Bean**

```java
@Service @RequiredArgsConstructor
public class ProductBulkService {
    private final ProductService productService;  // 跨 Bean 調用走代理

    public BulkDeleteResult bulkDelete(List<Long> ids) {
        for (Long id : ids) productService.deleteProduct(id, "批量清理");
    }
}
```

**方案 3：`AopContext.currentProxy()`**（最少推薦，需要 `@EnableAspectJAutoProxy(exposeProxy = true)`）

```java
((ProductService) AopContext.currentProxy()).deleteProduct(id, "批量清理");
```

### 嗅探信號

程式碼評審時只要看到以下模式，立即懷疑：

- `service` 類的方法內直接調用同類另一個帶 `@Transactional` / `@Async` / `@Cacheable` 的方法
- 報錯 `Executing an update/delete query`（`@Modifying` 沒事務）
- `@Async` 方法跑在調用方執行緒而非執行緒池
- `@Cacheable` 沒命中快取反覆打資料庫

### `@Modifying` JPA 方法的事務硬約束

```java
@Modifying(clearAutomatically = true)
@Query("UPDATE Product p SET p.categoryId = :newId WHERE p.categoryId = :oldId")
int reparent(...);
```

- 調用方**必須**在 `@Transactional` 中（REQUIRED 複用現有事務也行）
- 不在事務中調用 → `InvalidDataAccessApiUsageException: Executing an update/delete query`
- 通過 self-invocation 調用帶 `@Transactional` 的包裝方法 → 同樣失敗（註解失效）

### 檢查清單

- [ ] 同類內方法調用是否依賴 `@Transactional` 註解生效
- [ ] 批量循環裡調用單條 `@Transactional` 方法時，是否通過 self proxy 調用
- [ ] `@Async` 方法是否在另一個類中（或通過 self proxy）
- [ ] 看到 `Executing an update/delete query` 錯誤，先排查 self-invocation
- [ ] `bulkXxx` 類批量方法本身是否需要 `@Transactional`（取決於"全部成功" vs "逐條獨立事務"語義）

---

## DTO 靜默忽略陷阱

Spring Boot 反序列化時，**DTO 中沒有的字段只是靜默丟掉，不報錯**。API 返回 200 不代表所有字段都更新成功。

```java
// ❌ 請求體包含 brandId: 1，但 DTO 沒有 brandId 字段
// Spring Boot 直接丟棄，不報錯
// API 返回 200，但 brandId 未更新
@Data
public class UpdateProductRequest {
    private String name;
    private BigDecimal price;
    // brandId, marketPrice, tagIds 字段缺失！
}

// ✅ 必須顯式定義所有能更新的字段
@Data
public class UpdateProductRequest {
    private String name;
    private BigDecimal price;
    private Long brandId;          // 新增
    private BigDecimal marketPrice; // 新增
    private List<Long> tagIds;     // 新增
}
```

### 排查方法

1. **對比請求體與響應體**：提交 `{brandId: 1}`，檢查響應體中的 `brandId` 是否變為 1。如果仍是舊值 → DTO 缺字段
2. **用 `curl -v` 或 HTTP 工具查看完整往返**：前端和瀏覽器 Network 面板看到的響應可能已經過前端邏輯處理，不一定是後端原始響應

### 後端已有獨立端點 ≠ 主更新接口已包含

```
PUT  /products/{id}/brand       ← 存在，只更新 brand
PUT  /products/{id}             ← 也存在，但 DTO 沒處理 brandId
```

`/products/{id}/brand` 存在 ≠ `PUT /products/{id}` 已經處理了 `brandId`。每次修改都要**同步檢查 DTO + Service 兩個地方**。

### 檢查清單

- [ ] DTO 字段是否定義了所有前端能提交的字段
- [ ] 前端提交了字段、API 返回 200、但 DB 沒更新 → 對比請求體與響應體
- [ ] 後端已有獨立端點（如 `/products/{id}/brand`）時，主更新接口（如 `PUT /products/{id}`）是否也已包含對應字段
- [ ] 新增字段是否在 `Service` 層有賦值邏輯（不只是 DTO 有字段）

---

## 分頁參數規範（Spring Data JPA）

Spring Data JPA 分頁索引從 0 開始。重構分頁參數時必須確保前後端索引基準一致。

| 規則 | 說明 |
|------|------|
| 全棧統一 0-based | 前端、Controller、Service、JPA 全部使用 0-based 索引 |
| Controller 預設值必須是 0 | `@RequestParam(defaultValue = "0") int page` |
| Service 直接使用 page | `PageRequest.of(page, size)`，不要 `page - 1` |

```java
// ❌ 錯誤：前端傳 page=0，Controller 預設值 1，Service 內部 -1
@GetMapping("/list")
public Page<Product> list(@RequestParam(defaultValue = "1") int page) {
    return service.list(page);  // Service 內部 PageRequest.of(page - 1, size)
}
// 問題：前端傳 page=0 → Service 計算 page - 1 = -1 → 異常

// ✅ 正確：全棧統一 0-based
@GetMapping("/list")
public Page<Product> list(@RequestParam(defaultValue = "0") int page) {
    return service.list(page);  // Service 內部 PageRequest.of(page, size)
}
```

**重構檢查清單**：
- [ ] 前端調用傳遞 `page: 0`（第 1 頁）
- [ ] Controller 預設值是 `0`
- [ ] Service 使用 `PageRequest.of(page, size)`（不減 1）
- [ ] 測試 `page=0` 和 `page=1` 都能正常返回資料
