# 集合與字串處理

> Java 8 環境下的集合和字串最佳實踐

---

## 不可變集合（Guava）

### 為什麼需要不可變集合？

`static final` 只保證引用不變，集合內容仍可被修改：

```java
// ❌ 危險：final 無法阻止內容被修改
private static final Map<String, String> CONFIG = new HashMap<>();
static {
    CONFIG.put("key", "value");
}
// 任何地方都能執行 CONFIG.put("hack", "data") 或 CONFIG.clear()
```

### Guava 依賴

```xml
<dependency>
    <groupId>com.google.guava</groupId>
    <artifactId>guava</artifactId>
    <version>32.1.2-jre</version>
</dependency>
```

### ImmutableMap vs ImmutableSortedMap

| 需求 | 選擇 | 說明 |
|------|------|------|
| 鍵值查找，順序不重要 | `ImmutableMap` | 更通用，性能稍好 |
| 需要鍵有序遍歷 | `ImmutableSortedMap` | 按自然順序或 Comparator 排列 |

```java
// 無序場景：狀態碼映射
private static final ImmutableMap<String, String> PERIOD_NAME_MAP = ImmutableMap.of(
    "M", "月度",
    "Q", "季度",
    "H", "半年度",
    "Y", "年度"
);

// 有序場景：月份映射（需要按 1,2,3... 順序遍歷）
private static final ImmutableSortedMap<Integer, String> MONTH_MAP =
    new ImmutableSortedMap.Builder<Integer, String>(Comparator.naturalOrder())
        .put(1, "一月")
        .put(2, "二月")
        // ...
        .build();
```

### 創建方式

| 方式 | 適用場景 | 示例 |
|------|---------|------|
| `of()` | 少量固定元素（≤5個） | `ImmutableMap.of("k1", "v1", "k2", "v2")` |
| `builder()` | 動態構建或超過5個 | `ImmutableMap.builder().put(...).build()` |
| `copyOf()` | 從已有集合創建 | `ImmutableSet.copyOf(existingSet)` |
| `toImmutableXxx()` | Stream 收集 | `.collect(ImmutableSet.toImmutableSet())` |

### ImmutableSet / ImmutableList

```java
// Set：自動去重，保持插入順序
ImmutableSet<String> tags = ImmutableSet.of("java", "spring", "java");
// 結果：[java, spring]

// List：保持順序，允許重複
ImmutableList<String> items = ImmutableList.of("a", "b", "a");
// 結果：[a, b, a]

// 替代 Arrays.asList()
ImmutableList<Integer> codes = ImmutableList.of(
    BudgetUsageTypeEnum.FROZEN.getValue(),
    BudgetUsageTypeEnum.UNFROZEN.getValue()
);
```

### 與 JDK 的區別

| 特性 | Guava Immutable* | Collections.unmodifiableXxx |
|------|-----------------|----------------------------|
| 真正不可變 | ✅ 防禦性拷貝，完全獨立 | ❌ 只是視圖，原集合變它也變 |
| null 元素 | ❌ 不允許（快速失敗） | ✅ 允許 |
| 執行緒安全 | ✅ 天然安全 | ⚠️ 取決於原集合 |

---

## 字串分割

### StringUtils.split vs String.split

| 特性 | `StringUtils.split(str, sep)` | `String.split(regex)` |
|------|------------------------------|----------------------|
| 分隔符類型 | 普通字串 | 正則表達式 |
| null 處理 | ✅ 返回 null | ❌ 拋 NPE |
| 連續分隔符 | 合併為一個 | 產生空串 |
| 結果含空串 | ❌ 不包含 | ✅ 包含中間空串 |
| 性能 | ⚡ 更快 | 🐌 涉及正則編譯 |

### 常見陷阱

```java
String ip = "192.168.1.1";

// ❌ 陷阱：. 在正則中匹配任意字符
ip.split(".");           // 結果：[] 空陣列！

// ✅ 正確：轉義或用 StringUtils
ip.split("\\.");         // 結果：[192, 168, 1, 1]
StringUtils.split(ip, "."); // 結果：[192, 168, 1, 1]
```

```java
String path = "/home//user/";

// String.split：保留中間空串
path.split("/");         // ["", "home", "", "user"]
path.split("/", -1);     // ["", "home", "", "user", ""]

// StringUtils.split：乾淨結果
StringUtils.split(path, "/"); // ["home", "user"]
```

### 選擇原則

```
需要正則匹配？
├─ 是 → String.split(regex)
│       └─ 性能敏感？→ Pattern.compile() 預編譯
└─ 否 → 輸入可能為 null？
         ├─ 是 → StringUtils.split()
         └─ 否 → 需要控制分割次數？
                  ├─ 是 → String.split(str, limit)
                  └─ 否 → StringUtils.split()（更安全）
```

---

## 規則溯源

```
> 📋 本回復遵循：`java-dev/collections.md` - [具體章節]
```
