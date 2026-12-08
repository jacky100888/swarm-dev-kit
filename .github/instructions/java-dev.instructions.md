---
applyTo: "**"
---

# Java 開發規範

> 完整規範見 `.claude/skills/java-dev/`，本文件是 Copilot 倉庫級精簡版。

參考來源：Google Java Style Guide、阿里巴巴 Java 開發手冊。

## 命名約定速記

| 類型 | 規則 | 示例 |
|------|------|------|
| 包名 | 全小寫域名反轉 | `com.example.project` |
| 類名 | 大駝峰名詞 | `UserService`, `HttpClient` |
| 方法名 | 小駝峰動詞開頭 | `findById`, `isValid` |
| 常量 | 全大寫下劃線 | `MAX_RETRY_COUNT` |
| 布林返回 | is/has/can 前綴 | `isActive()` |

## 核心規範速記

| 項 | 規則 |
|----|------|
| DTO/VO | 一律 Lombok `@Data`（不可變用 `@Value`），禁止手寫 getter/setter；Entity 慎用 `@Data` |
| 注入方式 | 構造函數注入（`@RequiredArgsConstructor`），不用 `@Autowired` 字段注入 |
| 批量查詢 | `IN_BATCH_SIZE=500` 分批，超過分批合併 |
| N+1 防範 | 循環內禁止 `repo.findById/exists/count`；改為外部批量 IN + Map 查找 |
| 併發安全 | 禁止 read-modify-write；用原子 SQL `UPDATE SET x = x + :d` 或 `@Version` 樂觀鎖；唯一索引兜底 |
| 異常處理 | 捕獲具體異常 + 加上下文，禁止 `catch (Exception)` + `e.printStackTrace()` |
| 資源釋放 | 必須 try-with-resources |
| 空值 | `Optional` + `Objects.requireNonNull(x, "msg")` |
| 併發 | 用 `ExecutorService` / `CompletableFuture`，禁止 `new Thread().start()` |
| 日誌 | 參數化 `log.info("user {}", id)`，禁止字串拼接 |

## Spring Boot 高頻陷阱

| 陷阱 | 規則 |
|------|------|
| self-invocation | `this.method()` 不走代理 → `@Transactional`/`@Async`/`@Cacheable` 失效；用 self-injection (`@Lazy` 注入自己) 或拆 Bean |
| `@Modifying` JPA | 必須在 `@Transactional` 中調用，否則拋 `Executing an update/delete query` |
| 循環依賴 | Spring Boot 3.x 預設禁止；拆 Service 時先提取共享工具類，避免子服務回調父服務 |
| 分頁參數 | 全棧統一 0-based，Controller `defaultValue = "0"`，Service `PageRequest.of(page, size)` 不減 1 |
| Auth 降級 | optional-auth 路徑遇無效 token 降級為匿名，不返回 401/403 |
| Bean 命名衝突 | `@Bean(name=X)` 不要和 `@Service class X` 的預設 bean name 撞車；**禁止用 `spring.main.allow-bean-definition-overriding=true` 掩蓋** |

## 輸入校驗

| 字段類型 | 必須註解 |
|---------|---------|
| quantity 數量 | `@NotNull @Min(1)` 防 0/負數 |
| amount/price 金額 | `@NotNull @Positive` 或 `@DecimalMin("0.01")` |
| 分頁 size | `@Min(1) @Max(100)` 防 size=999999 |
| 分頁 page | `@Min(1)` |
| RequestBody | 必須 `@Valid` |

## 其他高頻

- 第三方 API HTTP 客戶端：避免 RestTemplate 預設（HttpURLConnection）調微信/支付寶（CDN 相容性 412/403）；用 `java.net.http.HttpClient` 或 Apache HttpClient
- Native SQL 別名避開 MySQL 保留字：`year_month`/`order`/`status`/`rank` 等用短別名 `ym`/`cnt`

## 嗅探信號

- 類成員變量用 `@Autowired` 字段注入而非構造函數
- service 類內 `this.someTxMethod()` 調用帶 `@Transactional` 的方法
- 出現 `Executing an update/delete query` 錯誤 → 先排查 self-invocation
- 啟動報 `BeanDefinitionStoreException` / `no qualifying bean of type` → 優先排查同名 Bean
- application.properties 出現 `allow-bean-definition-overriding=true` → 必須移除
