# Java 開發規範

作者：Jacky
版本：v1.0
日期：2025-12-17
狀態：草稿

> **部署位置**: `~/.claude/rules/java-style.md`
> **作用範圍**: 所有 Java 項目
> **參考來源**: Google Java Style Guide、阿里巴巴 Java 開發手冊

---
paths:
  - "**/*.java"
  - "**/pom.xml"
  - "**/build.gradle"
  - "**/build.gradle.kts"
---

## 工具鏈

<!-- [註釋] 可根據項目調整，如使用 Checkstyle、SpotBugs 等 -->

- 格式化: IDE 內置格式化（遵循 Google Java Style 或團隊規範）
- 靜態檢查: SpotBugs、PMD、Checkstyle
- 構建工具: Maven 或 Gradle
- 測試: JUnit 5 + Mockito

```bash
# Maven 常用命令
mvn clean compile                    # 編譯
mvn test                             # 運行測試
mvn verify                           # 運行所有檢查
mvn spotbugs:check                   # SpotBugs 檢查

# Gradle 常用命令
./gradlew build                      # 構建
./gradlew test                       # 運行測試
./gradlew check                      # 運行所有檢查
```

## 命名約定

<!-- [註釋] 遵循 Java 社區通用規範 -->

### 包命名
- 全部小寫，用域名反轉: `com.example.project`
- 單詞間不用分隔符

```java
// ✅ 好
package com.qiandao.service;
package org.example.util;

// ❌ 差
package com.qianDao.Service;    // 不要用大寫
package com.qian_dao.service;   // 不要用下劃線
```

### 類命名
- 大駝峰（PascalCase）: `UserService`、`HttpClient`
- 類名應是名詞或名詞短語
- 接口名可用形容詞: `Runnable`、`Comparable`

```java
// ✅ 好
public class UserService { }
public class HttpRequestHandler { }
public interface Serializable { }

// ❌ 差
public class userService { }    // 應大寫開頭
public class Do_Something { }   // 不要用下劃線
```

### 方法命名
- 小駝峰（camelCase）: `getUserById`、`isValid`
- 動詞或動詞短語開頭
- 布林返回值用 `is`/`has`/`can` 前綴

```java
// ✅ 好
public User findById(Long id) { }
public boolean isActive() { }
public boolean hasPermission(String role) { }

// ❌ 差
public User FindById(Long id) { }    // 應小寫開頭
public boolean active() { }          // 布林值應用 is 前綴
```

### 變量命名
- 小駝峰: `userId`、`orderList`
- 常量全大寫下劃線分隔: `MAX_RETRY_COUNT`
- 避免單字符命名（循環變量除外）

```java
// ✅ 好
private Long userId;
private List<Order> orderList;
public static final int MAX_RETRY_COUNT = 3;

// ❌ 差
private Long UserId;              // 應小寫開頭
private List<Order> ol;           // 名稱不清晰
public static final int maxRetry; // 常量應全大寫
```

### 泛型類型參數
- 單個大寫字母: `T`（類型）、`E`（元素）、`K`（鍵）、`V`（值）、`N`（數字）

```java
// ✅ 好
public class Box<T> { }
public interface Map<K, V> { }
public <E> List<E> filterList(List<E> list, Predicate<E> predicate) { }
```

## 程式碼組織

### 類成員順序

<!-- [註釋] 建議順序，可根據團隊習慣調整 -->

```java
public class Example {
    // 1. 靜態常量
    public static final String CONSTANT = "value";

    // 2. 靜態變量
    private static Logger logger = LoggerFactory.getLogger(Example.class);

    // 3. 實例變量（按訪問級別：public → protected → package → private）
    private Long id;
    private String name;

    // 4. 構造函數
    public Example() { }
    public Example(Long id) { this.id = id; }

    // 5. 靜態方法
    public static Example create() { return new Example(); }

    // 6. 實例方法（公共方法 → 私有方法）
    public void doSomething() { }
    private void helperMethod() { }

    // 7. getter/setter（放最後或使用 Lombok）
    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
}
```

### import 規範
- 不使用通配符 `import *`（IDE 自動管理除外）
- 靜態導入單獨分組
- 按字母順序排列

```java
// ✅ 好
import java.util.ArrayList;
import java.util.List;

import org.springframework.stereotype.Service;

import com.qiandao.model.User;

import static org.junit.jupiter.api.Assertions.assertEquals;
```

### 項目結構（Maven 標準）

<!-- [註釋] 遵循 Maven 約定優於配置 -->

```
project/
├── src/
│   ├── main/
│   │   ├── java/
│   │   │   └── com/example/project/
│   │   │       ├── controller/      # Web 層
│   │   │       ├── service/         # 業務層
│   │   │       │   └── impl/
│   │   │       ├── repository/      # 資料訪問層
│   │   │       ├── model/           # 領域模型
│   │   │       │   ├── entity/      # JPA 實體
│   │   │       │   ├── dto/         # 資料傳輸對象
│   │   │       │   └── vo/          # 視圖對象
│   │   │       ├── config/          # 配置類
│   │   │       └── util/            # 工具類
│   │   └── resources/
│   │       └── application.yml
│   └── test/
│       └── java/
└── pom.xml
```

## 異常處理

<!-- [註釋] 異常處理是 Java 開發的重點 -->

### 基本原則
- 優先使用標準異常
- 不要捕獲 `Exception` 或 `Throwable`（除非在最頂層）
- 不要忽略異常（空 catch 塊）
- 異常信息要有意義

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
try {
    doSomething();
} catch (Exception e) {  // 太寬泛
    e.printStackTrace(); // 不要用 printStackTrace
}

// ❌ 差：忽略異常
try {
    doSomething();
} catch (IOException e) {
    // 空的 catch 塊，異常被吞掉
}
```

### 自定義異常
- 業務異常繼承 `RuntimeException`
- 必須提供有意義的消息

```java
public class BusinessException extends RuntimeException {
    private final String errorCode;

    public BusinessException(String errorCode, String message) {
        super(message);
        this.errorCode = errorCode;
    }

    public BusinessException(String errorCode, String message, Throwable cause) {
        super(message, cause);
        this.errorCode = errorCode;
    }

    public String getErrorCode() {
        return errorCode;
    }
}
```

## 空值處理

<!-- [註釋] NPE 是 Java 最常見的錯誤，需特別注意 -->

### 基本原則
- 優先使用 `Optional` 表示可能為空的返回值
- 參數校驗放在方法開頭
- 使用 `Objects.requireNonNull()` 快速失敗

```java
// ✅ 好：使用 Optional
public Optional<User> findById(Long id) {
    return userRepository.findById(id);
}

// ✅ 好：參數校驗
public void updateUser(User user) {
    Objects.requireNonNull(user, "user must not be null");
    Objects.requireNonNull(user.getId(), "user.id must not be null");
    // ...
}

// ✅ 好：安全的空值處理
String name = Optional.ofNullable(user)
    .map(User::getName)
    .orElse("Unknown");

// ❌ 差：返回 null 表示"沒找到"
public User findById(Long id) {
    return userRepository.findById(id).orElse(null);  // 調用方容易忘記判空
}
```

## 註釋規範

<!-- [註釋] Javadoc 是 Java 文件的標準方式 -->

### Javadoc
- 所有公共 API 必須有 Javadoc
- 描述"做什麼"而非"怎麼做"

```java
/**
 * Finds a user by their unique identifier.
 *
 * @param id the user's unique identifier, must not be null
 * @return an Optional containing the user if found, empty otherwise
 * @throws IllegalArgumentException if id is null
 */
public Optional<User> findById(Long id) {
    // ...
}
```

### 行內註釋
- 解釋"為什麼"而非"是什麼"
- 避免廢話註釋

```java
// ✅ 好：解釋原因
// 使用同步塊而非 ConcurrentHashMap，因為需要原子地檢查並更新多個字段
synchronized (lock) {
    // ...
}

// ❌ 差：廢話註釋
// 獲取用戶 ID
Long userId = user.getId();  // 程式碼已經很清楚了
```

## 併發編程

<!-- [註釋] Java 併發是複雜話題，以下是基本原則 -->

### 基本原則
- 優先使用高層併發工具（`ExecutorService`、`CompletableFuture`）
- 避免直接使用 `Thread`、`wait/notify`
- 使用執行緒安全的集合（`ConcurrentHashMap`、`CopyOnWriteArrayList`）

```java
// ✅ 好：使用 ExecutorService
ExecutorService executor = Executors.newFixedThreadPool(10);
Future<Result> future = executor.submit(() -> doWork());

// ✅ 好：使用 CompletableFuture
CompletableFuture<User> future = CompletableFuture
    .supplyAsync(() -> findUser(id))
    .thenApply(user -> enrichUser(user));

// ❌ 差：直接創建執行緒
new Thread(() -> doWork()).start();  // 沒有生命週期管理
```

### 執行緒安全
- 優先使用不可變對象
- 使用 `@ThreadSafe`、`@NotThreadSafe` 註解標記（如果項目引入了 JSR-305）

```java
// ✅ 不可變對象是執行緒安全的
public final class User {
    private final Long id;
    private final String name;

    public User(Long id, String name) {
        this.id = id;
        this.name = name;
    }

    // 只有 getter，沒有 setter
}
```

## 測試規範

<!-- [註釋] 使用 JUnit 5 + Mockito -->

### 測試方法命名
- 描述測試場景和預期結果
- 使用 `@DisplayName` 提供可讀描述

```java
class UserServiceTest {

    @Test
    @DisplayName("根據 ID 查找用戶 - 用戶存在時返回用戶")
    void findById_whenUserExists_returnsUser() {
        // given
        Long userId = 1L;
        User expected = new User(userId, "test");
        when(userRepository.findById(userId)).thenReturn(Optional.of(expected));

        // when
        Optional<User> result = userService.findById(userId);

        // then
        assertThat(result).isPresent();
        assertThat(result.get().getName()).isEqualTo("test");
    }

    @Test
    @DisplayName("根據 ID 查找用戶 - 用戶不存在時返回空")
    void findById_whenUserNotExists_returnsEmpty() {
        // given
        when(userRepository.findById(anyLong())).thenReturn(Optional.empty());

        // when
        Optional<User> result = userService.findById(999L);

        // then
        assertThat(result).isEmpty();
    }
}
```

### 測試結構
- 使用 Given-When-Then 或 Arrange-Act-Assert 模式
- 每個測試只驗證一個行為

```java
@Test
void createOrder_withValidData_createsAndReturnsOrder() {
    // Given (Arrange)
    OrderRequest request = new OrderRequest(/* ... */);
    when(productService.checkStock(anyLong())).thenReturn(true);

    // When (Act)
    Order result = orderService.createOrder(request);

    // Then (Assert)
    assertThat(result).isNotNull();
    assertThat(result.getStatus()).isEqualTo(OrderStatus.CREATED);
    verify(orderRepository).save(any(Order.class));
}
```

## 日誌規範

<!-- [註釋] 使用 SLF4J + Logback/Log4j2 -->

### 基本原則
- 使用 SLF4J 作為日誌門面
- 使用參數化日誌，避免字串拼接
- 選擇合適的日誌級別

```java
// ✅ 好：參數化日誌
private static final Logger log = LoggerFactory.getLogger(UserService.class);

log.debug("Finding user by id: {}", userId);
log.info("User {} logged in successfully", username);
log.warn("Failed to send email to {}, will retry", email);
log.error("Failed to process order {}", orderId, exception);

// ❌ 差：字串拼接（即使不輸出也會執行拼接）
log.debug("Finding user by id: " + userId);
```

### 日誌級別
- `ERROR`: 系統錯誤，需要立即關注
- `WARN`: 警告，可能的問題
- `INFO`: 重要業務事件
- `DEBUG`: 調試信息
- `TRACE`: 詳細追蹤信息

## Spring 相關規範

<!-- [註釋] 如果項目使用 Spring，以下是補充規範 -->

### 依賴注入
- 優先使用構造函數注入
- 使用 Lombok 的 `@RequiredArgsConstructor` 簡化

```java
// ✅ 好：構造函數注入
@Service
@RequiredArgsConstructor
public class UserService {
    private final UserRepository userRepository;
    private final EmailService emailService;

    // 不需要 @Autowired，Spring 4.3+ 自動注入
}

// ❌ 差：字段注入
@Service
public class UserService {
    @Autowired
    private UserRepository userRepository;  // 不利於測試
}
```

### REST Controller
- 使用 `@RestController` 而非 `@Controller` + `@ResponseBody`
- 路徑使用小寫和連字符: `/api/user-profiles`

```java
@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {

    private final UserService userService;

    @GetMapping("/{id}")
    public ResponseEntity<UserDto> findById(@PathVariable Long id) {
        return userService.findById(id)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<UserDto> create(@Valid @RequestBody CreateUserRequest request) {
        UserDto created = userService.create(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }
}
```

## 性能考慮

<!-- [註釋] 先寫正確的程式碼，再優化性能 -->

### 核心原則

| 原則 | 說明 |
|------|------|
| **先正確後優化** | 先確保功能正確，再考慮性能 |
| **先測量後優化** | 用 JProfiler/VisualVM 定位瓶頸 |
| **避免過早優化** | 可讀性優先，除非有明確的性能需求 |

### 資料庫查詢優化

```java
// ❌ N+1 查詢問題
List<User> users = userRepository.findAll();
for (User user : users) {
    List<Order> orders = orderRepository.findByUserId(user.getId());
}

// ✅ 使用 JOIN FETCH 或 @EntityGraph
@Query("SELECT u FROM User u LEFT JOIN FETCH u.orders")
List<User> findAllWithOrders();

// ✅ 或使用 @EntityGraph
@EntityGraph(attributePaths = {"orders"})
List<User> findAll();

// ✅ 批量查詢
List<Long> userIds = users.stream().map(User::getId).toList();
List<Order> orders = orderRepository.findByUserIdIn(userIds);
Map<Long, List<Order>> orderMap = orders.stream()
    .collect(Collectors.groupingBy(Order::getUserId));
```

### 集合與 Stream 優化

```java
// ✅ 選擇合適的集合類型
List<User> users = new ArrayList<>(expectedSize);  // 預分配容量
Set<String> unique = new HashSet<>(expectedSize);  // O(1) 查找
Map<Long, User> userMap = new HashMap<>(expectedSize);

// ❌ 差：多次遍歷
long count = list.stream().filter(x -> x > 0).count();
List<Integer> filtered = list.stream().filter(x -> x > 0).toList();

// ✅ 好：單次遍歷收集多個結果
record Stats(long count, List<Integer> filtered) {}
Stats stats = list.stream()
    .filter(x -> x > 0)
    .collect(Collectors.teeing(
        Collectors.counting(),
        Collectors.toList(),
        Stats::new
    ));

// ❌ 差：頻繁裝箱拆箱
List<Integer> numbers = ...;
int sum = numbers.stream().mapToInt(Integer::intValue).sum();

// ✅ 好：使用原始類型流
int[] numbers = ...;
int sum = Arrays.stream(numbers).sum();
```

### 字串處理

```java
// ❌ 差：循環拼接字串
String result = "";
for (String s : strings) {
    result += s;  // 每次創建新對象
}

// ✅ 好：使用 StringBuilder
StringBuilder sb = new StringBuilder(estimatedSize);
for (String s : strings) {
    sb.append(s);
}
String result = sb.toString();

// ✅ 好：使用 String.join 或 Collectors.joining
String result = String.join(",", strings);
String result = strings.stream().collect(Collectors.joining(","));
```

### 連接池配置

```yaml
# HikariCP 推薦配置
spring:
  datasource:
    hikari:
      maximum-pool-size: 10          # CPU 核心數 * 2
      minimum-idle: 5
      idle-timeout: 300000           # 5 分鐘
      connection-timeout: 20000      # 20 秒
      max-lifetime: 1200000          # 20 分鐘
```

### 避免常見陷阱

| 陷阱 | 解決方案 |
|------|---------|
| N+1 查詢 | 使用 JOIN FETCH 或批量查詢 |
| 循環中拼接字串 | 使用 `StringBuilder` |
| 頻繁裝箱拆箱 | 使用原始類型或原始類型流 |
| 未指定集合初始容量 | `new ArrayList<>(size)` |
| 同步方法粒度過大 | 縮小同步塊範圍 |
| 未關閉資源 | 使用 try-with-resources |

### 性能分析工具

```bash
# JVM 參數（開發環境）
-XX:+PrintGCDetails -XX:+PrintGCTimeStamps

# 使用 VisualVM 或 JProfiler 進行分析
# 或使用 async-profiler
./profiler.sh -d 30 -f profile.html <pid>
```

## 規則溯源要求

當回覆明確受到本規則約束時，在回覆末尾聲明：

```
> 📋 本回復遵循規則：`java-style.md` - [具體章節]
```

---

## 參考資料

- [Google Java Style Guide](https://google.github.io/styleguide/javaguide.html)
- [阿里巴巴 Java 開發手冊](https://github.com/alibaba/p3c)
- [Effective Java (3rd Edition)](https://www.oreilly.com/library/view/effective-java/9780134686097/)
- [Spring Boot Best Practices](https://docs.spring.io/spring-boot/docs/current/reference/html/)
