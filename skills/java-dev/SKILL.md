---
name: java-dev
description: Java 開發規範，包含命名約定、異常處理、Spring Boot 最佳實踐等
version: v3.0
paths:
  - "**/*.java"
  - "**/pom.xml"
  - "**/build.gradle"
  - "**/build.gradle.kts"
---

# Java 開發規範

> 參考來源: Google Java Style Guide、阿里巴巴 Java 開發手冊

---

## 工具鏈

```bash
# Maven
mvn clean compile                    # 編譯
mvn test                             # 運行測試
mvn verify                           # 運行所有檢查

# Gradle
./gradlew build                      # 構建
./gradlew test                       # 運行測試
```

---

## 命名約定

| 類型 | 規則 | 示例 |
|------|------|------|
| 包名 | 全小寫，域名反轉 | `com.example.project` |
| 類名 | 大駝峰，名詞/名詞短語 | `UserService`, `HttpClient` |
| 方法名 | 小駝峰，動詞開頭 | `findById`, `isValid` |
| 常量 | 全大寫下劃線分隔 | `MAX_RETRY_COUNT` |
| 布林返回值 | is/has/can 前綴 | `isActive()`, `hasPermission()` |

---

## 類成員順序

```java
public class Example {
    // 1. 靜態常量
    public static final String CONSTANT = "value";

    // 2. 靜態變量
    private static Logger logger = LoggerFactory.getLogger(Example.class);

    // 3. 實例變量
    private Long id;

    // 4. 構造函數
    public Example() { }

    // 5. 靜態方法
    public static Example create() { return new Example(); }

    // 6. 實例方法（公共 → 私有）
    public void doSomething() { }
    private void helperMethod() { }

    // 7. getter/setter（或使用 Lombok）
}
```

---

## DTO/VO 類規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止手寫 getter/setter | DTO、VO、Request、Response 類一律使用 Lombok |
| ✅ 使用 `@Data` | 普通 DTO |
| ✅ 使用 `@Value` | 不可變 DTO |
| ✅ 使用 `@Builder` | 字段較多時配合使用 |
| ⚠️ Entity 類慎用 `@Data` | JPA Entity 的 equals/hashCode 會影響 Hibernate 代理 |

```java
// ❌ 手寫 getter/setter
public class UserDTO {
    private Long id;
    private String name;
    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    // ... 大量樣板程式碼
}

// ✅ 使用 Lombok
@Data
public class UserDTO {
    private Long id;
    private String name;
}
```

---

## 批量查詢規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止 IN 子句超過 500 個參數 | SQL 解析開銷大，執行計劃不穩定 |
| ✅ 超過時分批查詢 | 每批 500，合併結果 |
| ✅ 封裝通用工具方法 | 避免每處手寫分批邏輯 |

```java
// ❌ 1700 個 ID 一次查詢
List<User> users = userRepository.findByIdIn(allIds); // IN 子句過長

// ✅ 分批查詢工具方法
public static <T, R> List<R> batchQuery(List<T> params, int batchSize,
                                         Function<List<T>, List<R>> queryFn) {
    List<R> result = new ArrayList<>();
    for (int i = 0; i < params.size(); i += batchSize) {
        List<T> batch = params.subList(i, Math.min(i + batchSize, params.size()));
        result.addAll(queryFn.apply(batch));
    }
    return result;
}

// 使用
List<User> users = batchQuery(allIds, 500, ids -> userRepository.findByIdIn(ids));
```

---

## N+1 查詢防範

| 規則 | 說明 |
|------|------|
| ❌ 禁止循環內調用 Repository/Mapper | stream/forEach/for 內每次迭代觸發一次查詢 |
| ✅ 循環外批量查詢，結果轉 Map | 查詢次數從 N 降為 1（或 distinct 數） |

```java
// ❌ N+1：循環內逐行查詢 count
records.forEach(record -> {
    long count = deviceRepo.countByDeviceId(record.getDeviceId()); // 每條觸發一次查詢
    record.setDeviceCount(count);
});

// ✅ 循環外批量查詢 + Map 查找
List<String> deviceIds = records.stream()
    .map(Record::getDeviceId).distinct().collect(Collectors.toList());
Map<String, Long> countMap = deviceRepo.countByDeviceIdIn(deviceIds).stream()
    .collect(Collectors.toMap(CountDTO::getDeviceId, CountDTO::getCount));
records.forEach(r -> r.setDeviceCount(countMap.getOrDefault(r.getDeviceId(), 0L)));
```

常見 N+1 場景及修復模式：

| 場景 | 循環內（❌） | 循環外（✅） |
|------|------------|------------|
| count | `repo.countByXxx(id)` | `repo.countByXxxIn(ids)` → `Map<id, count>` |
| findById | `repo.findById(id)` | `repo.findByIdIn(ids)` → `Map<id, entity>` |
| exists | `repo.existsByXxx(id)` | `repo.findXxxIn(ids)` → `Set<id>` + `set.contains()` |

---

## 併發安全規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止 read-modify-write | 先讀餘額再寫回，併發下丟失更新 |
| ❌ 禁止 check-then-act 無兜底 | 先檢查再操作，併發下條件失效 |
| ✅ 使用原子更新 SQL | `UPDATE SET balance = balance + :delta WHERE id = :id` |
| ✅ 或使用樂觀鎖 | `@Version` 字段 + 重試機制 |
| ✅ 唯一索引兜底 | 防重複插入的最後防線 |

```java
// ❌ read-modify-write 競態條件
PointsAccount account = accountRepo.findById(id);
account.setBalance(account.getBalance() + points); // 併發時丟失更新
accountRepo.save(account);

// ✅ 方案一：原子更新 SQL
@Modifying
@Query("UPDATE PointsAccount SET balance = balance + :points WHERE id = :id")
int addBalance(@Param("id") Long id, @Param("points") int points);

// ✅ 方案二：樂觀鎖
@Version
private Long version; // Entity 中添加版本字段
```

```java
// ❌ check-then-act 無兜底（併發下可能重複結算）
if (!rewardRepo.existsByTenantIdAndPeriod(tenantId, period)) {
    rewardRepo.save(new RankingReward(...));
}

// ✅ 唯一索引兜底 + 異常捕獲
// DDL: UNIQUE INDEX uk_tenant_period (tenant_id, ranking_type, period, rank_position)
try {
    rewardRepo.save(new RankingReward(...));
} catch (DataIntegrityViolationException e) {
    log.warn("重複結算已被唯一索引攔截: tenantId={}, period={}", tenantId, period);
}
```

---

## 異常處理

```java
// ✅ 好：捕獲具體異常，添加上下文
try {
    user = userRepository.findById(id);
} catch (DataAccessException e) {
    throw new ServiceException("Failed to find user: " + id, e);
}

// ✅ 好：資源自動關閉
try (InputStream is = new FileInputStream(file)) {
    // 使用資源
}

// ❌ 差：捕獲過寬
catch (Exception e) { e.printStackTrace(); }
```

---

## 空值處理

```java
// ✅ 使用 Optional
public Optional<User> findById(Long id) {
    return userRepository.findById(id);
}

// ✅ 參數校驗
public void updateUser(User user) {
    Objects.requireNonNull(user, "user must not be null");
}

// ✅ 安全的空值處理
String name = Optional.ofNullable(user)
    .map(User::getName)
    .orElse("Unknown");
```

---

## 併發編程

```java
// ✅ 使用 ExecutorService
ExecutorService executor = Executors.newFixedThreadPool(10);
Future<Result> future = executor.submit(() -> doWork());

// ✅ 使用 CompletableFuture
CompletableFuture<User> future = CompletableFuture
    .supplyAsync(() -> findUser(id))
    .thenApply(user -> enrichUser(user));

// ❌ 差：直接創建執行緒
new Thread(() -> doWork()).start();
```

---

## 測試規範 (JUnit 5)

```java
class UserServiceTest {
    @Test
    @DisplayName("根據 ID 查找用戶 - 用戶存在時返回用戶")
    void findById_whenUserExists_returnsUser() {
        // given
        when(userRepository.findById(1L)).thenReturn(Optional.of(expected));

        // when
        Optional<User> result = userService.findById(1L);

        // then
        assertThat(result).isPresent();
        assertThat(result.get().getName()).isEqualTo("test");
    }
}
```

---

## Spring Boot 規範

```java
// ✅ 構造函數注入
@Service
@RequiredArgsConstructor
public class UserService {
    private final UserRepository userRepository;
}
```

| 主題 | 一句話規則 |
|------|----------|
| 注入方式 | 用 `@RequiredArgsConstructor` 構造函數注入，不用 `@Autowired` 字段注入 |
| Auth 降級 | optional-auth 路徑遇無效/過期 token 降級為匿名，不返回 401/403 |
| 循環依賴 | Spring Boot 3.x 預設禁止構造器循環依賴，從大 Service 拆分子 Service 時先用工具類共享方法，再考慮 `@Lazy` |
| self-invocation | `this.method()` 不走代理，`@Transactional`/`@Async`/`@Cacheable` 全部失效；用 self-injection 或拆 Bean |
| `@Modifying` JPA | 必須在 `@Transactional` 中調用，否則拋 `Executing an update/delete query` |
| 分頁參數 | 全棧統一 0-based，Controller `defaultValue = "0"`，Service 直接 `PageRequest.of(page, size)` |

> 詳細規則、修復模板和檢查清單見 `references/spring.md`

---

## 輸入校驗規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止 `@RequestBody` 不加 `@Valid` | 所有請求體必須校驗 |
| ✅ DTO 字段加約束註解 | `@NotBlank`、`@Size`、`@Pattern` 等 |
| ✅ 數值字段加範圍約束 | `@Min`、`@Max`、`@Positive` 等 |
| ✅ 分頁參數加上限 | `size` 必須 `@Max(100)` 防止大量查詢 |
| ✅ 枚舉/狀態字段白名單校驗 | 自定義校驗器或 `@Pattern` |

**常見 DTO 字段校驗速查**：

| 字段類型 | 必須註解 | 說明 |
|---------|---------|------|
| 數量 quantity | `@NotNull @Min(1)` | 防止 0 或負數（負數可導致反向操作） |
| 金額 amount/price | `@NotNull @Positive` | 或 `@DecimalMin("0.01")` |
| 分頁 size | `@Min(1) @Max(100)` | 防止 `size=999999` 拖垮資料庫 |
| 分頁 page | `@Min(1)` | 頁碼從 1 開始 |
| 百分比 rate | `@Min(0) @Max(100)` | 視業務定義範圍 |

```java
// ❌ 無校驗，任意輸入直接進入業務邏輯
@PostMapping("/ship")
public Result ship(@RequestBody ShippingRequest request) { ... }

// ✅ 完整校驗
@PostMapping("/ship")
public Result ship(@RequestBody @Valid ShippingRequest request) { ... }

public record ShippingRequest(
    @NotNull Long orderId,
    @NotBlank @Size(max = 500) String shippingInfo,
    @Pattern(regexp = "pending|shipped|delivered") String giftStatus
) {}

// ❌ quantity 只有 @NotNull，負數會導致 Redis DECRBY 反向加庫存
public record CreateOrderRequest(
    @NotNull Integer quantity  // 可提交 0 或負數
) {}

// ✅ 數量必須 >= 1
public record CreateOrderRequest(
    @NotNull @Min(1) Integer quantity
) {}

// ❌ 分頁無上限，用戶可傳 size=999999
@GetMapping("/orders")
public Result list(@RequestParam int page, @RequestParam int size) { ... }

// ✅ 分頁參數加約束
@GetMapping("/orders")
public Result list(@RequestParam @Min(1) int page,
                   @RequestParam @Min(1) @Max(100) int size) { ... }
```

---

## 性能優化

| 陷阱 | 解決方案 |
|------|---------|
| N+1 查詢 | 見「N+1 查詢防範」章節 |
| 循環拼接字串 | 使用 `StringBuilder` |
| 頻繁裝箱拆箱 | 使用原始類型流 |
| 未指定集合初始容量 | `new ArrayList<>(size)` |

---

## 第三方 API HTTP 客戶端選型

| 規則 | 說明 |
|------|------|
| ❌ 避免 `RestTemplate` 預設客戶端調用國內平台 API | 預設 `HttpURLConnection` 的 POST 請求與微信/支付寶等 CDN 存在相容性問題（已知觸發 412/403） |
| ✅ 優先用 `java.net.http.HttpClient`（JDK 11+） | 現代 HTTP 客戶端，無 CDN 相容性問題 |
| ✅ 或配置 `HttpComponentsClientHttpRequestFactory` | 讓 RestTemplate 底層走 Apache HttpClient |

**診斷特徵**：HTTP 錯誤 + body 為空 + response headers 極簡（只有 Connection/Content-Length）= CDN 層攔截，不是 API 本身的響應。同一 API 的 GET 正常但 POST 異常時，優先懷疑 HTTP 客戶端相容性。

---

## Native SQL 規範

### 別名避免 MySQL 保留字

`@Query(nativeQuery = true)` 中的列別名如果是 MySQL 保留字，會導致語法錯誤。

**高頻踩坑保留字**：`year_month`, `order`, `status`, `key`, `value`, `name`, `type`, `date`, `time`, `rank`, `range`, `rows`, `column`, `user`, `role`, `group`

| 規則 | 說明 |
|------|------|
| ✅ 使用短別名或縮寫 | `ym`, `ord_status`, `cnt` |
| ✅ 或用反引號轉義 | `` `year_month` `` |
| ❌ 禁止直接用保留字做別名 | `as year_month`、`as order`、`as rank` |

```java
// ❌ year_month 是 MySQL 保留字（INTERVAL YEAR_MONTH）
@Query(value = """
    SELECT DATE_FORMAT(o.order_date, '%Y-%m') as year_month,
           COUNT(*) as cnt
    FROM orders o
    GROUP BY year_month
    """, nativeQuery = true)

// ✅ 改用非保留字別名
@Query(value = """
    SELECT DATE_FORMAT(o.order_date, '%Y-%m') as ym,
           COUNT(*) as cnt
    FROM orders o
    GROUP BY ym
    """, nativeQuery = true)
```

---

## 日誌規範

```java
// ✅ 參數化日誌
log.debug("Finding user by id: {}", userId);
log.info("User {} logged in successfully", username);
log.error("Failed to process order {}", orderId, exception);

// ❌ 差：字串拼接
log.debug("Finding user by id: " + userId);
```

---

## Spring Bean 命名衝突

**場景**：Spring 啟動時 `BeanDefinitionStoreException`，或 "no qualifying bean
of type X found" 看似找不到 Bean。

### 問題根因

Spring 預設按類名首字母小寫生成 bean name。衝突有兩類：

- **子場景 A：同名同類型** —— 兩個 `@Service`/`@Controller` 類同名（不同包）
- **子場景 B：同名異類型** —— `@Bean(name=X)` 註冊的對象與 `@Component`/`@Service`
  類的預設 bean name 撞車 ⚠️ 更隱蔽

### 子場景 A：兩個同名 Controller / Service

```java
// ❌ 兩個包下同名類，bean name 都是 miniAppConfigController
// com.trade.controller.MiniAppConfigController
@RestController
public class MiniAppConfigController { }

// com.trade.controller.mini.MiniAppConfigController
@RestController
public class MiniAppConfigController { }
// → 啟動報 BeanDefinitionStoreException
```

**修復**：

```java
// ✅ 方案1: 改類名（推薦）
@RestController
public class MiniPublicConfigController { }

// ✅ 方案2: 顯式指定 bean name
@RestController("miniPublicConfigController")
public class MiniAppConfigController { }
```

### 子場景 B：`@Bean` 與 `@Service` 異類型同名 ⚠️

最坑的一種 —— 錯誤信息可能表現為"找不到 Bean"，根因卻是命名覆蓋。

```java
// ❌ AsyncConfig 註冊執行緒池
@Configuration
public class AsyncConfig {
    @Bean(name = "priceBatchUpdateExecutor")  // 名字和下面那個 Service 衝突
    public Executor priceBatchUpdateExecutor() { ... }
}

// ❌ 同時 @Service 類的預設 bean name 就是 priceBatchUpdateExecutor
@Service
public class PriceBatchUpdateExecutor { ... }

// ❌ 業務程式碼注入
@RequiredArgsConstructor
public class PriceBatchUpdateService {
    private final PriceBatchUpdateExecutor priceBatchUpdateExecutor;
    // 啟動時報: no qualifying bean of type PriceBatchUpdateExecutor
}
```

**兩種後果，都很糟**：

| 狀態 | 表現 | 誤診概率 |
|------|------|---------|
| 未開 overriding | `BeanDefinitionStoreException`，定位明確 | 低 |
| 開了 overriding | 執行緒池 Bean 覆蓋 Service Bean → 注入 `PriceBatchUpdateExecutor` 時找到的是 `Executor` 類型 → 報 `no qualifying bean of type`，根因被掩蓋 | **高，常排查幾小時** |

**絕對不要這樣修**：

```properties
# ❌ AI 反射式開全域開關，掩蓋問題
spring.main.allow-bean-definition-overriding=true
```

> 詳見 `claude-code-defensive.md` - 嚴格禁止 #8「用全域開關掩蓋錯誤」

**正確修復**：

```java
// ✅ 區分語義：執行緒池叫 ThreadPool / TaskExecutor，業務類保持類名
@Bean(name = "priceBatchUpdateThreadPool")
public Executor priceBatchUpdateThreadPool() { ... }

@Service
public class PriceBatchUpdateExecutor { ... }  // 業務類不動

// 調用方同步改 @Qualifier
@RequiredArgsConstructor
public class PriceBatchUpdateTaskScheduler {
    @Qualifier("priceBatchUpdateThreadPool")
    private final Executor threadPool;
    private final PriceBatchUpdateExecutor executor;  // 注入業務 Bean
}
```

### Bean 命名約定（避免衝突）

| 類型 | 後綴 / 命名約定 |
|------|---------------|
| 業務服務 | `XxxService` / `XxxManager` / `XxxExecutor`（如果"執行器"是業務概念） |
| 執行緒池 Bean | `XxxThreadPool` / `XxxTaskExecutor` |
| 配置 Bean | `XxxConfig` / `XxxProperties` |
| 資料源 Bean | `XxxDataSource` / `XxxJdbcTemplate` |
| HTTP 客戶端 | `XxxRestTemplate` / `XxxHttpClient` |
| MQ Bean | `XxxListenerContainer` / `XxxTemplate` |

**鐵律**：`@Bean(name=)` 的命名不要和任何 `@Component`/`@Service`/`@Controller`/`@Repository`
類的預設 Bean name 撞車。

### 排查命令

```bash
# 在項目裡 grep 是否有重名
grep -rn "@Bean(name = \"priceBatchUpdateExecutor\"" src/
grep -rn "class PriceBatchUpdateExecutor" src/

# 啟動時打開 DEBUG 看 Bean 註冊
# logging.level.org.springframework.beans.factory=DEBUG
```

### 檢查清單

- [ ] 新增 Controller/Service 時，是否檢查項目中是否已有同名類
- [ ] 新增 `@Bean(name=X)` 時，是否檢查 `class X` 是否存在
- [ ] 不同包下的同名類是否使用了不同的類名或顯式 bean name
- [ ] 啟動報 `BeanDefinitionStoreException` 或 `no qualifying bean of type` 時，**優先排查同名 Bean**
- [ ] 臨時啟用 `allow-bean-definition-overriding=true` 後，是否在根因修復後**及時移除**（絕大多數情況不應啟用）

---

## 詳細參考

| 文件 | 內容 |
|------|------|
| `references/java-style.md` | 命名約定、異常處理、Spring Boot、測試規範 |
| `references/spring.md` | Spring Boot 完整規範：注入、Auth 降級、循環依賴、self-invocation 陷阱、分頁參數 |
| `references/collections.md` | 不可變集合（Guava）、字串分割 |
| `references/concurrency.md` | 執行緒池配置、CompletableFuture 超時 |
| `references/concurrency-db-patterns.md` | Get-Or-Create 併發、N+1 防範、原子更新、Redis+DB 一致性 |
| `references/code-patterns.md` | 衛語句、枚舉優化、策略工廠模式 |
| `references/date-time.md` | 日期加減、賬期計算、禁止月末對齊 |
| `references/http-client.md` | 第三方 API HTTP 客戶端選型、CDN 相容性問題 |

---

> 📋 本回復遵循：`java-dev` - [具體章節]
