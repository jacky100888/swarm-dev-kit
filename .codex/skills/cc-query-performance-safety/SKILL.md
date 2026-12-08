---
name: cc-query-performance-safety
description: 當程式碼涉及循環內查詢、批量 ID 查詢、IN 子句、BFS/遞歸遍歷、嵌套 service 調用時觸發。防止 N+1 查詢、IN 子句過長、遞歸記憶體炸裂等性能陷阱。
---

# 查詢性能安全規範

當程式碼涉及資料庫或遠程服務的批量查詢時，防止 N+1、IN 子句過長、遞歸無界等高頻性能陷阱。

> 與 `cc-multi-tenant-safety` 配合：本 skill 關注「查詢效率」，租戶隔離遵循後者。

---

## 陷阱 #1: 循環內調用單條查詢 → N+1

**場景**: `for / stream / forEach` 內部直接調用 `repo.findById(...)` 或同等單條遠程調用

### 問題根因

每次循環觸發一次 SQL/HTTP，N 個元素就是 N 次往返。100 元素 = 100 次 SQL，1000 元素就是 1000 次。本地開發資料少看不出來，生產環境直接拖垮接口。

### 嗅探信號

只要在 service / handler 方法裡看到以下任一模式，立即懷疑 N+1：

```java
// ❌ 模式 1：顯式 for
for (Order o : orders) {
    User u = userRepository.findById(o.getUserId()).orElse(null);
}

// ❌ 模式 2：stream 鏈
orders.stream()
      .map(o -> userRepository.findById(o.getUserId()))
      .collect(...);

// ❌ 模式 3：輔助方法被循環調用
for (Item i : items) {
    enrichItem(i);  // 裡面又 findById 一次
}

// ❌ 模式 4：嵌套調用
List<X> list = repoA.findByY(y);
for (X x : list) {
    x.setZ(repoB.findById(x.getZId()).orElse(null));
}
```

### 正確做法

「**先批量拿 → 落到 Map → 循環裡查 Map**」三步走：

```java
// ✅ 1. 收集所有外鍵 ID
List<Long> userIds = orders.stream()
        .map(Order::getUserId)
        .filter(Objects::nonNull)
        .distinct()
        .toList();

// ✅ 2. 一次 IN 查詢，落到 Map
Map<Long, User> userMap = userRepository
        .findByTenantIdAndIdIn(tenantId, userIds)
        .stream()
        .collect(Collectors.toMap(User::getId, u -> u));

// ✅ 3. 循環內只查 Map，零額外 SQL
for (Order o : orders) {
    User u = userMap.get(o.getUserId());
}
```

### Repository 必須提供的批量方法

| 單條方法 | 必須配套 | 用途 |
|---------|---------|------|
| `findById` | `findAllById` / `findByIdIn` | 已知主鍵集合 |
| `findByTenantIdAndId` | `findByTenantIdAndIdIn` | 多租戶場景批量 |
| `findByFooId` | `findByFooIdIn` | 已知外鍵集合 |

新增帶 IN 的方法時**必須**和單條方法成對出現，避免上層不得不寫 N+1。

### 隱式 N+1：循環內調 DTO 轉換函數

最坑的一種 N+1 ——`convertToDTO()` / `toResponseDto()` / `enrichEntity()` 這類輔助方法看起來"一個函數搞定一切"，但內部可能藏著 4-5 次 `findById`，循環裡調一次就是 N×K 次 SQL。

```java
// ❌ 看起來無害，實際觸發 24000 次 SQL（6000 商品 × 4 次內部查詢）
public Map<String, List<ProductDTO>> findDuplicates() {
    List<Product> products = productRepository.findByTenantId(tenantId);
    Map<String, List<ProductDTO>> groups = new HashMap<>();
    for (Product p : products) {
        String key = normalize(p.getProductName() + p.getSpecification());
        groups.computeIfAbsent(key, k -> new ArrayList<>())
              .add(convertToDTO(p));  // ❌ 內部每次都查 category/supplier/image/price
    }
    return groups;
}

private ProductDTO convertToDTO(Product p) {
    return ProductDTO.builder()
        .categoryName(categoryRepository.findById(p.getCategoryId())...)     // +1
        .supplier(productSupplierRepository.findByProductId(p.getId())...)   // +1
        .imageUrl(productImageRepository.findByProductId(p.getId())...)      // +1
        .priceTiers(priceTierRepository.findByProductId(p.getId())...)       // +1
        .build();
}
```

#### 修復策略

**策略 A：兩階段處理**（推薦，適合"先篩選再展示"）

```java
// ✅ 階段 1：用 entity 做篩選/分組，零額外查詢
Map<String, List<Product>> grouped = new HashMap<>();
for (Product p : products) {
    grouped.computeIfAbsent(key, k -> new ArrayList<>()).add(p);  // entity，不轉 DTO
}

// 只對真正要展示的（如重複組 ≥ 2）做後續處理
grouped.entrySet().removeIf(e -> e.getValue().size() < 2);

// 階段 2：批量預加載關聯資料
Set<Long> categoryIds = grouped.values().stream()
    .flatMap(List::stream)
    .map(Product::getCategoryId)
    .filter(Objects::nonNull)
    .collect(Collectors.toSet());
Map<Long, String> categoryNameMap = categoryRepository.findAllById(categoryIds).stream()
    .collect(Collectors.toMap(ProductCategory::getId, ProductCategory::getCategoryName));

// 階段 3：用 Map 轉 DTO，零額外查詢
Map<String, List<ProductDTO>> result = new HashMap<>();
grouped.forEach((k, list) -> {
    result.put(k, list.stream()
        .map(p -> toLightweightDTO(p, categoryNameMap))
        .toList());
});
```

**策略 B：場景化輕量 DTO 轉換器**（推薦，結合策略 A）

不同場景用不同 DTO 轉換函數。完整版給詳情接口，輕量版給列表/查重接口：

```java
// ✅ 列表/查重：只填實際需要的字段
private ProductDTO toLightweightDTO(Product p, Map<Long, String> categoryNameMap) {
    return ProductDTO.builder()
        .id(p.getId())
        .skuCode(p.getSkuCode())
        .productName(p.getProductName())
        .specification(p.getSpecification())
        .categoryId(p.getCategoryId())
        .categoryName(p.getCategoryId() == null ? null : categoryNameMap.get(p.getCategoryId()))
        .status(p.getStatus())
        .build();
    // 不填 supplier/image/priceTiers，列表場景用不到
}

// 詳情：用完整 convertToDTO
public ProductDTO getDetail(Long id) {
    return convertToDTO(productRepository.findById(id).orElseThrow());
}
```

**策略 C：批量版 convertToDTO**（適合必須返回完整 DTO 的列表接口）

```java
public List<ProductDTO> convertToDTOs(List<Product> products) {
    // 一次性預加載全部關聯
    Set<Long> categoryIds = products.stream().map(Product::getCategoryId).filter(Objects::nonNull).collect(Collectors.toSet());
    Set<Long> productIds = products.stream().map(Product::getId).collect(Collectors.toSet());

    Map<Long, ProductCategory> categoryMap = categoryRepository.findAllById(categoryIds).stream()
        .collect(Collectors.toMap(ProductCategory::getId, c -> c));
    Map<Long, List<ProductImage>> imageMap = productImageRepository.findByProductIdIn(productIds).stream()
        .collect(Collectors.groupingBy(ProductImage::getProductId));
    // ... 其他關聯

    // 轉換時只查 Map
    return products.stream()
        .map(p -> toDTOWithPreloaded(p, categoryMap, imageMap, ...))
        .toList();
}
```

#### 嗅探信號

程式碼評審時只要看到以下模式立即懷疑：

- 任意循環（for/stream/forEach）裡調用 `convertToDTO(...)` / `toResponseDto(...)` / `to...DTO(...)` / `enrich...(...)`
- 看似"一行搞定"的輔助方法，其實跨了多個 Repository
- 接口響應時間隨資料量線性增長，但單條資料看不到明顯慢點
- 資料庫 SQL 數 = 列表數 × 某個常數

### 檢查清單（陷阱 #1 全部場景）

- [ ] service 方法裡搜 `findById(` / `getOne(` / `getReferenceById(` / `findOne(`，是否在循環或 stream 鏈中
- [ ] 每個 list-aware 方法的 SQL 次數與列表大小是否解耦（理想是 O(1) 或 O(log N) 而非 O(N)）
- [ ] enrichment 輔助方法是否被循環調用（隱式 N+1）
- [ ] 跨 service 調用（A.getDetail() → B.findX()）是否在循環裡
- [ ] 查重 / 列表 / 統計接口：是否在循環裡調用 DTO 轉換
- [ ] DTO 轉換函數內部 `findXxx` 調用次數 × 列表大小是否能接受
- [ ] 是否區分了"列表輕量 DTO" vs "詳情完整 DTO"
- [ ] 批量場景是否提供了 `convertToDTOs(List<T>)` 版本

---

## 陷阱 #2: IN 子句不分批

**場景**: 拿到一個大 list 直接傳給 `WHERE id IN (...)`，沒有上限保護

### 問題根因

- MySQL `max_allowed_packet`（預設 16M）超限會 fail
- Oracle `IN` 單次最多 1000 個參數
- PostgreSQL 雖無硬限制但單條 SQL 解析與計劃生成成本隨參數線性增長
- 單條超長 SQL 也會繞過查詢計劃快取

### 錯誤示例

```java
// ❌ 5000 個 ID 直接塞進 IN
List<User> users = userRepository.findByTenantIdAndIdIn(tenantId, allIds);
```

### 正確做法

固定 `IN_BATCH_SIZE = 500`，分批查詢後合併：

```java
private static final int IN_BATCH_SIZE = 500;

private List<User> findUsersByIds(Long tenantId, List<Long> ids) {
    List<User> result = new ArrayList<>(ids.size());
    for (int i = 0; i < ids.size(); i += IN_BATCH_SIZE) {
        List<Long> batch = ids.subList(i, Math.min(i + IN_BATCH_SIZE, ids.size()));
        result.addAll(userRepository.findByTenantIdAndIdIn(tenantId, batch));
    }
    return result;
}
```

**聚合 SUM/COUNT/AVG 的分批**：

```java
private long sumByBatches(Long tenantId, List<Long> ids) {
    long total = 0L;
    for (int i = 0; i < ids.size(); i += IN_BATCH_SIZE) {
        List<Long> batch = ids.subList(i, Math.min(i + IN_BATCH_SIZE, ids.size()));
        Long val = repository.sumByIds(tenantId, batch);
        if (val != null) total += val;
    }
    return total;
}
```

> JPA 用戶也可藉助 `Lists.partition` (Guava) 或 `CollectionUtils.partition` (Apache Commons)。

### 檢查清單

- [ ] 所有傳入 IN 的 list 是否經過分批（grep `IN (` / `findByIdIn` / `findAllById`）
- [ ] 項目級 `IN_BATCH_SIZE` 常量是否統一在 500 或更小
- [ ] 聚合查詢（SUM/COUNT）也已分批
- [ ] 入口參數（如批量刪除接口）是否限制了最大 list 長度

---

## 陷阱 #3: BFS/遞歸遍歷無總節點上限

**場景**: 邀請樹、組織架構、文件夾、評論樹等遞歸結構，按 depth 限制但不限 totalNodes

### 問題根因

`depth ≤ 3` 看似安全，但每層節點數可能爆炸：層 1=1000 → 層 2=100×1000=10萬 → 層 3 可能百萬級。全部加載到記憶體就是 OOM。

### 錯誤示例

```java
// ❌ 只限 depth，不限總數
public List<User> collectDescendants(Long tenantId, WxUser self) {
    Map<Long, WxUser> visited = new LinkedHashMap<>();
    visited.put(self.getId(), self);
    List<Long> currentLevelIds = List.of(self.getId());
    for (int depth = 1; depth <= MAX_INVITE_DEPTH && !currentLevelIds.isEmpty(); depth++) {
        List<WxUser> nextLevel = repo.findByInviterIdIn(tenantId, currentLevelIds);
        // 沒有總數限制，nextLevel 可能 10w+
        ...
    }
}
```

### 正確做法

加 `MAX_TOTAL_NODES` 硬上限 + `log.warn` 截斷 + 接口語義文件化：

```java
private static final int MAX_INVITE_DEPTH = 3;
private static final int MAX_TOTAL_NODES = 5000;

public List<User> collectDescendants(Long tenantId, WxUser self) {
    Map<Long, WxUser> visited = new LinkedHashMap<>();
    visited.put(self.getId(), self);

    List<Long> currentLevelIds = List.of(self.getId());
    for (int depth = 1; depth <= MAX_INVITE_DEPTH && !currentLevelIds.isEmpty(); depth++) {
        if (visited.size() >= MAX_TOTAL_NODES) {
            log.warn("BFS 節點達上限 {}，截斷: root={}, depth={}",
                     MAX_TOTAL_NODES, self.getId(), depth);
            break;
        }
        List<User> nextLevel = repo.findByInviterIdIn(tenantId, currentLevelIds);
        List<Long> nextIds = new ArrayList<>(nextLevel.size());
        for (User u : nextLevel) {
            if (visited.size() >= MAX_TOTAL_NODES) break;
            if (visited.putIfAbsent(u.getId(), u) == null) {
                nextIds.add(u.getId());
            }
        }
        currentLevelIds = nextIds;
    }
    return new ArrayList<>(visited.values());
}
```

**何時改用流式 / 分頁 / 非同步**:

- 節點數預期 > MAX_TOTAL_NODES 的 80% → 考慮改為分頁/流式遍歷，避免一次性載入
- 真的需要全量統計 → 用 SUM/COUNT 聚合 SQL，不要拉全量到記憶體再 .size()/.stream().mapToLong()

### 檢查清單

- [ ] 遞歸/BFS 是否同時有 `MAX_DEPTH` 和 `MAX_TOTAL_NODES`
- [ ] 截斷時是否 `log.warn` 留痕（生產排查依據）
- [ ] 接口註釋/文件是否說明「最大返回節點數」語義
- [ ] 統計場景是否優先用聚合 SQL 而非全量加載

---

## 陷阱 #4: 嵌套 service 調用造成隱式重複查詢

**場景**: 同一個接口內調用 `getDetail()` + `countMembers()` + `getMembers()`，每個內部都跑一次完整 BFS / 大表查詢

### 問題根因

每個 public service 方法封裝了一套查詢，單獨看都合理；組合調用時同樣的 BFS 跑 3 次。前端把它當作"查 1 個接口"，後端實際是 3 倍 SQL。

### 錯誤示例

```java
public TeamDetailVO getMyTeamDetail(Long tenantId, Long userId) {
    int memberCount = teamMemberService.countMembers(tenantId, userId);  // BFS #1
    Long totalPoints = teamMemberService.sumPoints(tenantId, userId);    // BFS #2（內部又調 collectDescendants）
    List<Member> members = teamMemberService.listMembers(tenantId, userId); // BFS #3
    return ...;
}
```

### 正確做法

**提取共享底層方法返回 list**，上層只跑一次：

```java
public TeamDetailVO getMyTeamDetail(Long tenantId, Long userId) {
    // 單次 BFS 拿到全量隊員
    List<User> members = teamMemberService.collectDescendants(tenantId, user);

    int memberCount = members.size();
    Long totalPoints = pointsRepository.sumBySourceUserIds(tenantId,
            members.stream().map(User::getId).toList());
    return TeamDetailVO.builder()
            .memberCount(memberCount)
            .totalPoints(totalPoints)
            .members(toVO(members))
            .build();
}

// countMembers / listMembers 標 @Deprecated 或直接刪除，避免外部繼續踩坑
```

### 檢查清單

- [ ] 同一 controller 方法內是否多次調用同一底層重查詢（grep 調用次數）
- [ ] 是否存在「`countXxx` + `listXxx`」並存且都跑完整查詢
- [ ] 拆分子 service 時，被複用的底層查詢是否上提為公共方法
- [ ] 標 `@Deprecated` 的舊方法是否在合理迭代內刪除

---

## 陷阱 #5: 大表 WHERE / IN 缺失索引

**場景**: 新增 `findByXxx` 方法，但 xxx 列沒有索引；或新增 `sourceUserId IN (...)` 聚合，但該列只被 SELECT 用過

### 問題根因

SUM/IN 1000 行也許還能撐，5000 行直接全表掃描，CPU 飆到 100%。索引在小表上看不出差異，生產資料規模下決定接口生死。

### 檢查方法

每次新增 Repository 查詢方法，對照實體類的 `@Index` 註解 + Flyway 遷移腳本：

```java
// ✅ 實體上聲明索引
@Entity
@Table(name = "points_pending", indexes = {
    @Index(name = "idx_pending_source_user", columnList = "tenant_id, source_user_id"),
    @Index(name = "idx_pending_confirmed_at", columnList = "tenant_id, confirmed_at"),
})
public class PointsPending { ... }
```

```sql
-- ✅ Flyway 顯式建索引（實體註解不會自動建索引到已存在的表）
CREATE INDEX idx_pending_source_user ON points_pending (tenant_id, source_user_id);
```

### 檢查清單

- [ ] 新增 `findByXxx` 時，xxx 列是否有索引（聯合索引含 tenant_id）
- [ ] WHERE 條件命中索引（用 `EXPLAIN` 驗證，不是猜）
- [ ] 範圍查詢字段放在聯合索引最後（如 `idx (tenant_id, status, created_at)`）
- [ ] 軟刪除字段（`deleted_at`）需要時也要加入索引

---

## 陷阱 #6: 快取 / 二級快取反模式

**場景**: 用了 `@Cacheable` 但參數包含 `Pageable` 或大對象，導致 cache key 幾乎不命中；或快取了租戶敏感資料但 key 沒帶 tenantId

### 錯誤示例

```java
// ❌ key 包含 Pageable，每次翻頁都是新 key
@Cacheable("products")
public Page<Product> list(Pageable pageable, String keyword) { ... }

// ❌ 跨租戶快取汙染
@Cacheable("user")
public User findById(Long id) { ... }
```

### 正確做法

```java
// ✅ key 顯式列出穩定字段 + 快取粒度匹配業務
@Cacheable(value = "products", key = "#tenantId + ':' + #keyword + ':' + #page")
public List<Product> list(Long tenantId, String keyword, int page) { ... }

// ✅ 租戶隔離的快取 key
@Cacheable(value = "user", key = "#tenantId + ':' + #id")
public User findById(Long tenantId, Long id) { ... }
```

### 檢查清單

- [ ] `@Cacheable` 的 key 是否穩定（不含 Pageable、Date.now 等不穩定參數）
- [ ] 多租戶場景 key 是否包含 tenantId
- [ ] 寫操作是否配套 `@CacheEvict`
- [ ] 快取 TTL 是否與業務一致性要求匹配（強一致就別上快取）

---

## 性能預算速查表

| 查詢模式 | 可接受 SQL 數 | 警戒線 |
|---------|--------------|--------|
| 單實體查詢接口 | 1–3 | > 5 |
| 列表查詢（N 個外鍵 join） | 1 + 外鍵種類數 | 與 N 相關即不可接受 |
| BFS/遞歸（≤ MAX_TOTAL_NODES） | depth × 1 + IN 批次數 | 與節點數線性相關 |
| 聚合統計 | 1（SUM）/ 分批數 | 全量加載到記憶體計算 |

---

## 多語言示例

完整的 Java / Go / Python / Node.js 實現見 `references/multi-lang-examples.md`。

---

## 規則溯源

```
> 📋 本回復遵循：`cc-query-performance-safety` - [章節名]
```
