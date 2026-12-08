---
applyTo: "**"
---

# Redis 安全規範

> 完整規範見 `.claude/skills/redis-safety/`，本文件是 Copilot 倉庫級精簡版。

適用 go-redis / Jedis / redis-py / ioredis 等所有 Redis 客戶端。

## 禁止操作

| 禁止 | 替代 | 原因 |
|------|------|------|
| `KEYS *` / `KEYS pattern` | `SCAN` 遊標迭代 | KEYS 是 O(N) 阻塞，生產 Redis 會卡死 |
| `FLUSHDB` / `FLUSHALL` | 按前綴 `SCAN + DEL` | 全量刪除風險極高 |
| 無 TTL 的 `SET` | 必須設置 TTL | 防止記憶體洩漏 |

## 必須遵守

| 項 | 規則 | 速記 |
|----|------|------|
| 替代 KEYS | 用 SCAN 遊標 | Go `rdb.Scan` / Java `jedis.scan` / Python `r.scan_iter` |
| 大 key 控制 | value ≤ 10KB；集合元素 ≤ 5000 | 超過拆多 key |
| 批量調用 | 用 Pipeline，禁止循環單次調用 | `pipe := rdb.Pipeline()` → `pipe.Exec()` |
| TTL 強制 | 所有 key 必須顯式 TTL | `SET key val EX 86400` 而非 `SET key val 0` |

## 嗅探信號

程式碼評審看到以下立即懷疑：

- 任何 `KEYS(`、`keys(` 調用 → 必須改 SCAN
- `Set(ctx, key, val, 0)` / `set(key, val)`（無 TTL 參數）→ 必須加 TTL
- `for ... rdb.Get/Set` 循環 → 必須改 Pipeline
- Hash/ZSet 寫入未限制元素數量 → 必須加 ≤ 5000 校驗
