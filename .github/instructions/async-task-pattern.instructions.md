---
applyTo: "**"
---

# 非同步任務模式規範

> 完整規範見 `.claude/skills/async-task-pattern/`，本文件是 Copilot 倉庫級精簡版。

操作可能跑 > 10 秒（批量資料、遠程 API 批量調用、全表掃描）時，必須用 `triggerAsync()` + `getStatus()` 非同步狀態機模式。

## 觸發條件

滿足任一即屬本規範覆蓋：
- 單次處理 ≥ 1000 條
- 遠程批量調用 batch × 延遲 > 5s
- 歷史已出過 504/502/30s timeout
- 用戶描述"卡住"、"轉圈很久"、"點完沒反應"

## 5 個核心陷阱速記

| 陷阱 | 錯誤做法 | 正確做法 |
|------|---------|---------|
| 同步阻塞 | Controller 同步算 30s+ | 立即返回任務態，Executor 非同步執行 |
| 狀態快取無界 | `ConcurrentHashMap<Long, State>` 永不清理 | 入口清理 + TTL（推薦）/ 定時任務 / LRU |
| 子執行緒丟 Context | `executor.execute(() -> run())` | 子執行緒入口手動 `TenantContext.setTenantId(tenantId)` + finally clear（同樣適用 SecurityContext/MDC） |
| 重複觸發併發跑 | 用戶連點兩次 → 起兩個任務覆蓋狀態 | RUNNING 時 `return existing.snapshot()`，前端按鈕 disabled |
| 前端雙 polling | mount 用 setTimeout + status 變 RUNNING 又起 setInterval | 只能有一套 polling，由依賴 status 的 effect 接管 |

## 必檢清單

- [ ] 真的需要非同步？同步可壓到 < 5s 就別上
- [ ] 觸發接口立即返回，不帶任何業務計算
- [ ] 狀態快取有 TTL/LRU；RUNNING 拒絕重複觸發
- [ ] 子執行緒恢復 TenantContext / SecurityContext / MDC
- [ ] FAILED 狀態的 `errorMessage` 透傳給前端
- [ ] 前端只有一套 polling 機制 + 按鈕 RUNNING 時 disabled

## 反模式

- ❌ 啟動新 `Thread()` 而非 Executor（OOM 風險）
- ❌ 狀態塞 HTTP Session（多實例失效）/ 寫文件（容器重啟丟）
- ❌ 同類內調用 `@Async` 方法（self-invocation 不走代理）
- ❌ 前端 `setInterval` 不 cleanup（路由切換後還在跑）

## 嗅探信號

程式碼評審看到立即懷疑：
- Controller 內直接做循環 + JPA 寫庫 + 遠程調用
- 成員變量是 `ConcurrentHashMap<X, State>` 但找不到 evict 邏輯
- `executor.execute(...)` 內引用了 `TenantContext.getXxx()` 但前面沒 setTenantId
