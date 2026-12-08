---
name: cc-redis-safety
description: 當用戶操作 Redis 相關程式碼（go-redis、Jedis、redis-py、ioredis）時觸發。涵蓋禁止 KEYS 命令、SCAN 替代、大 key 控制、Pipeline 批量、TTL 規範等安全與性能要點。
---
# Redis 安全規範

> 防止 Redis 常見性能和穩定性問題，適用於所有語言。

---

## 禁止操作

| 禁止 | 替代 | 原因 |
|------|------|------|
| `KEYS *` / `KEYS pattern` | `SCAN` 遊標迭代 | KEYS 是 O(N) 阻塞操作，生產環境會導致 Redis 卡死 |
| `FLUSHDB` / `FLUSHALL` | 按 key 前綴 SCAN + DEL | 全量刪除風險極高 |
| 無 TTL 的 SET | 所有 key 必須設置 TTL | 避免記憶體洩漏 |

## 必須遵守

### 1. 用 SCAN 替代 KEYS

```go
// Go (go-redis) ❌
keys, _ := rdb.Keys(ctx, "user:*").Result()

// Go (go-redis) ✅
var cursor uint64
for {
    keys, cursor, _ = rdb.Scan(ctx, cursor, "user:*", 100).Result()
    // 處理 keys
    if cursor == 0 { break }
}
```

```java
// Java (Jedis) ❌
Set<String> keys = jedis.keys("user:*");

// Java (Jedis) ✅
ScanParams params = new ScanParams().match("user:*").count(100);
String cursor = "0";
do {
    ScanResult<String> result = jedis.scan(cursor, params);
    // 處理 result.getResult()
    cursor = result.getCursor();
} while (!cursor.equals("0"));
```

```python
# Python (redis-py) ❌
keys = r.keys("user:*")

# Python (redis-py) ✅
for key in r.scan_iter(match="user:*", count=100):
    # 處理 key
```

### 2. 大 key 控制

- 單個 key 的 value 不超過 **10KB**
- 集合類型（List/Set/Hash/ZSet）元素不超過 **5000** 個
- 超過時拆分為多個 key

### 3. Pipeline 批量操作

多次 Redis 調用應使用 Pipeline 減少網路往返：

```go
// ❌ 循環單次調用
for _, id := range ids {
    rdb.Get(ctx, "user:"+id)
}

// ✅ Pipeline 批量
pipe := rdb.Pipeline()
for _, id := range ids {
    pipe.Get(ctx, "user:"+id)
}
pipe.Exec(ctx)
```

### 4. 所有 key 設置 TTL

```go
// ❌
rdb.Set(ctx, "token:123", value, 0)

// ✅
rdb.Set(ctx, "token:123", value, 24*time.Hour)
```
