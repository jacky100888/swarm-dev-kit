---
applyTo: "**"
---

# 查詢性能安全規範

> 完整規範見 `.claude/skills/query-performance-safety/`，本文件是 Copilot 倉庫級精簡版。

防止 N+1、IN 子句過長、遞歸記憶體炸裂、嵌套重複查詢、索引缺失、快取失效等高頻性能陷阱。

## 6 個核心陷阱速記

| 陷阱 | 錯誤做法 | 正確做法 |
|------|---------|---------|
| 循環內單條查詢 → N+1 | `for (Order o : orders) { findById(o.userId) }` | 先批量 IN 查詢落 Map，循環查 Map |
| IN 子句不分批 | 直接 5000 個 ID 進 IN | `IN_BATCH_SIZE=500` 分批合併；SUM/COUNT 也分批 |
| BFS/遞歸只限 depth | 只 `depth ≤ 3` 不限總數 | 加 `MAX_TOTAL_NODES=5000` 硬上限 + log.warn 截斷 |
| 嵌套 service 重複查詢 | `count + sum + list` 各跑一遍 BFS | 上提為返回 list 的底層方法，上層一次調用 |
| 大表缺索引 | 新增 `findByXxx` 但 xxx 列無索引 | 實體加 `@Index` + Flyway 顯式 CREATE INDEX，EXPLAIN 驗證 |
| 快取反模式 | `@Cacheable("user")` key 不帶 tenantId / 含 Pageable | key 顯式列穩定字段 + 含 tenantId；寫操作配 `@CacheEvict` |

## 隱式 N+1（最坑）

循環內調 `convertToDTO()` / `toResponseDto()` / `enrichEntity()` —— 一個函數藏 4-5 次 `findById`，循環 N 次 = N×K 次 SQL。

**修復策略**：
- 策略 A：先用 entity 篩選/分組，只對真正展示的批量預加載關聯
- 策略 B：場景化輕量 DTO（列表用 lightweight，詳情用完整）
- 策略 C：提供 `convertToDTOs(List<T>)` 批量版

## Repository 必須配套批量方法

| 單條 | 必須配套 |
|------|---------|
| `findById` | `findAllById` / `findByIdIn` |
| `findByTenantIdAndId` | `findByTenantIdAndIdIn` |
| `findByFooId` | `findByFooIdIn` |

## 性能預算速查

| 查詢模式 | 可接受 SQL 數 | 警戒線 |
|---------|--------------|--------|
| 單實體查詢 | 1-3 | > 5 |
| 列表（N 外鍵 join） | 1 + 外鍵種類數 | 與 N 相關即不可接受 |
| BFS/遞歸 | depth × 1 + IN 批次數 | 與節點數線性相關 |
| 聚合統計 | 1 SUM 或分批數 | 全量加載到記憶體 |

## 嗅探信號

- service / handler 方法裡搜 `findById(` / `getOne(` / `findOne(`，是否在循環/stream 鏈中
- `convertToDTO` / `toXxxDto` / `enrich` 是否被循環調用
- IN 查詢參數 list 無 size 上限，可能 > 500
- `@Cacheable` key 包含 `Pageable` 或不含 tenantId
- 同 Controller 內多次調用同一底層重查詢
