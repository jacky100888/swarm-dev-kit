# 併發編程進階

> 執行緒池配置與 CompletableFuture 最佳實踐

---

## 執行緒池配置

### 禁止項

| 禁止 | 原因 |
|------|------|
| `Executors.newFixedThreadPool()` | 使用無界隊列，可能導致 OOM |
| `Executors.newCachedThreadPool()` | maxPoolSize = MAX_VALUE，可能創建過多執行緒 |
| `maximumPoolSize = Integer.MAX_VALUE` | 導致 `OOM: unable to create new native thread` |

### 反面教材

```java
// ❌ 教材1：文件打印執行緒池
new ThreadPoolExecutor(
    Runtime.getRuntime().availableProcessors() * 10,  // 核心執行緒過多
    Integer.MAX_VALUE,  // 致命！無限創建執行緒
    60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(100000),
    new ThreadPoolExecutor.CallerRunsPolicy()  // 幾乎不會觸發
);

// ❌ 教材2：資料校驗執行緒池
new ThreadPoolExecutor(
    Runtime.getRuntime().availableProcessors() * 20,  // 160個常駐執行緒！
    200,  // 與核心數差距太小，失去彈性
    60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(1500),
    new ThreadPoolExecutor.CallerRunsPolicy()
);
```

### 參數設置原則

| 任務類型 | 特點 | corePoolSize | maximumPoolSize |
|---------|------|--------------|-----------------|
| CPU 密集型 | 計算、編碼、演算法 | CPU 核心數 | CPU 核心數 + 1 |
| I/O 密集型 | 資料庫、網路、文件 | CPU 核心數 × 2 | CPU 核心數 × 4（或經壓測確定） |

### 最佳實踐配置

```java
private static final int CPU_COUNT = Runtime.getRuntime().availableProcessors();

// I/O 密集型任務（如文件處理）
private final ThreadPoolExecutor ioExecutor = new ThreadPoolExecutor(
    CPU_COUNT * 2,      // 核心執行緒
    CPU_COUNT * 4,      // 最大執行緒（有界！）
    60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(10000),  // 有界隊列
    new NamedThreadFactory("io-task"),
    new ThreadPoolExecutor.AbortPolicy()  // 明確拒絕
);

// CPU 密集型任務（如計算）
private final ThreadPoolExecutor cpuExecutor = new ThreadPoolExecutor(
    CPU_COUNT,
    CPU_COUNT + 1,
    60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(1000),
    new NamedThreadFactory("cpu-task"),
    new ThreadPoolExecutor.CallerRunsPolicy()  // 反壓
);
```

### 拒絕策略選擇

| 策略 | 行為 | 適用場景 |
|------|------|---------|
| `AbortPolicy` | 拋異常 | 需要感知過載、支持重試 |
| `CallerRunsPolicy` | 調用方執行 | 不丟棄任務、可接受阻塞 |
| `DiscardPolicy` | 靜默丟棄 | ⚠️ 慎用，任務不重要時 |
| `DiscardOldestPolicy` | 丟棄最老任務 | ⚠️ 慎用，有資料丟失風險 |

---

## CompletableFuture 超時處理

### 三種方式對比

| 方式 | 行為 | Future 狀態變化 | 後續 get |
|------|------|----------------|---------|
| `get(timeout, unit)` | 本次獲取超時 | 不變 | 可繼續 get |
| `orTimeout(timeout, unit)` | Future 異常完成 | 變為異常狀態 | 拋 CompletionException |
| `completeOnTimeout(value, timeout, unit)` | Future 用預設值完成 | 變為正常完成 | 返回預設值 |

### 程式碼示例

```java
CompletableFuture<String> future = CompletableFuture.supplyAsync(() -> {
    // 模擬耗時操作
    Thread.sleep(2000);
    return "完成";
});

// 方式1：溫和超時，可重試
try {
    String result = future.get(1, TimeUnit.SECONDS);
} catch (TimeoutException e) {
    // 這次超時，但 future 狀態未變，可繼續 get
}

// 方式2：強制超時終止
CompletableFuture<String> strict = future
    .orTimeout(1, TimeUnit.SECONDS);
// 超時後，後續所有 get 都拋 CompletionException

// 方式3：優雅降級
CompletableFuture<String> graceful = future
    .completeOnTimeout("預設值", 1, TimeUnit.SECONDS);
// 超時後返回"預設值"，原任務可能繼續執行
```

### 選擇原則

```
需要重試？
├─ 是 → get(timeout, unit)
└─ 否 → 需要降級預設值？
         ├─ 是 → completeOnTimeout()
         └─ 否 → orTimeout()（嚴格超時）
```

### 批量任務超時

```java
List<CompletableFuture<String>> futures = ids.stream()
    .map(id -> CompletableFuture
        .supplyAsync(() -> fetchData(id), executor)
        .completeOnTimeout("N/A", 500, TimeUnit.MILLISECONDS))
    .toList();

// 等待全部完成
CompletableFuture.allOf(futures.toArray(new CompletableFuture[0])).join();

// 收集結果
List<String> results = futures.stream()
    .map(CompletableFuture::join)
    .toList();
```

---

## 規則溯源

```
> 📋 本回復遵循：`java-dev/concurrency.md` - [具體章節]
```
