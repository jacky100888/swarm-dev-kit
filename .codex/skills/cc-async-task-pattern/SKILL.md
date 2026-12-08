---
name: cc-async-task-pattern
description: 當 API/任務可能執行超過 10 秒（批量資料處理、遠程 API 批量調用、全表掃描、跨租戶聚合）時觸發。防止同步接口被網關 30s 超時切斷、用戶重複點擊觸發併發、狀態快取記憶體洩漏等問題。提供非同步任務狀態機標準模板。
---

# 非同步任務模式規範

當一個操作可能跑超過 **10 秒**，必須改成 `triggerAsync()` + `getStatus()` 的非同步狀態機模式。
不要讓用戶盯著一個會超時的 loading 轉圈，更不要讓他點第二下。

> 與 `cc-query-performance-safety` 配合：先用後者把同步性能壓到能跑完的範圍；只有"再優化也壓不到 10s 以內"時，才走本規範。

---

## 觸發條件

只要滿足任一條件，就屬於本 skill 的覆蓋範圍：

- 單次操作處理資料量 ≥ 1000 條（批量導入、全表掃描、跨租戶聚合）
- 鏈路裡有遠程 API 批量調用，且 batch size × 單次延遲 > 5s
- 歷史上同步實現已經出過 504/502/30s timeout
- 用戶描述裡出現"卡住"、"轉圈很久"、"點完沒反應"

---

## 陷阱 #1: 同步阻塞被網關切斷

**場景**: 6000 條商品查重，同步接口 30s 超時；前端無回執，用戶重複點擊。

### 錯誤示例

```java
// ❌ HTTP 請求執行緒內串行跑 N 次遠程調用 + JPA 寫庫
@PostMapping("/duplicates/check")
public ApiResponse<Map<String, List<ProductDTO>>> checkDuplicates() {
    return ApiResponse.success(productService.findDuplicateProducts());
    // 6000 條 × 4 次隱藏查詢 = 24000 次 SQL，必然 > 30s
}
```

後果：
- Nginx/網關預設 30-60s 截斷 → 用戶看到 502/504
- 用戶重試 → 後端執行緒池被佔滿 → 雪崩
- 前端 loading 狀態沒法跨刷新保持

### 正確模板（Spring 版）

```java
@Service
public class DuplicateChecker {
    private static final long FINISHED_STATE_TTL_MINUTES = 60;
    private final Executor executor;
    private final ProductService productService;

    // 關鍵：狀態快取按租戶隔離，永遠不要讓它無界增長
    private final Map<Long, CheckState> tenantStates = new ConcurrentHashMap<>();

    public CheckState triggerAsync() {
        evictExpiredStates();
        Long tenantId = TenantContext.getTenantId();
        // 同租戶已 RUNNING：返回當前狀態，不重複啟動
        CheckState existing = tenantStates.get(tenantId);
        if (existing != null && existing.getStatus() == Status.RUNNING) {
            return existing.snapshot();
        }
        CheckState state = new CheckState();
        state.setStatus(Status.RUNNING);
        state.setStartedAt(LocalDateTime.now());
        tenantStates.put(tenantId, state);
        executor.execute(() -> {
            try {
                TenantContext.setTenantId(tenantId);  // 子執行緒必須恢復上下文
                run(tenantId, state);
            } finally {
                TenantContext.clear();
            }
        });
        return state.snapshot();
    }

    public CheckState getStatus() {
        evictExpiredStates();
        Long tenantId = TenantContext.getTenantId();
        CheckState state = tenantStates.get(tenantId);
        if (state == null) {
            CheckState idle = new CheckState();
            idle.setStatus(Status.IDLE);
            return idle;
        }
        return state.snapshot();
    }

    private void evictExpiredStates() {
        LocalDateTime threshold = LocalDateTime.now().minusMinutes(FINISHED_STATE_TTL_MINUTES);
        tenantStates.entrySet().removeIf(entry -> {
            CheckState s = entry.getValue();
            return s.getStatus() != Status.RUNNING
                    && s.getFinishedAt() != null
                    && s.getFinishedAt().isBefore(threshold);
        });
    }

    public enum Status { IDLE, RUNNING, SUCCESS, FAILED }
}
```

```java
// Controller 立即返回
@PostMapping("/duplicates/check")
public ApiResponse<CheckState> trigger() {
    return ApiResponse.success("已觸發", duplicateChecker.triggerAsync());
}

@GetMapping("/duplicates/check/status")
public ApiResponse<CheckState> status() {
    return ApiResponse.success(duplicateChecker.getStatus());
}
```

---

## 陷阱 #2: 狀態快取無界增長 → 記憶體洩漏

**根因**：`ConcurrentHashMap<Long, State>` 作為長生命週期快取，每個進入過的租戶都留下一條記錄，FINISHED 後也不清理。

```java
// ❌ 錯誤：永遠不清理
private final Map<Long, RefreshState> tenantStates = new ConcurrentHashMap<>();
// 多租戶 SaaS 跑 3 個月後：1000 個租戶 × 平均 2KB state = 記憶體只增不減
// 若 state 裡還帶著完整結果集（duplicateGroups Map<String,List>）→ 單租戶就可能 MB 級
```

### 必須實現的清理策略

任選其一（推薦第 1 個，最簡單）：

| 策略 | 實現 | 適用 |
|------|------|------|
| **入口清理 + TTL**（推薦） | 每次 `triggerAsync`/`getStatus` 時遍歷清理 `finishedAt < now - 1h` 的非 RUNNING 狀態 | 狀態數量 < 1000，訪問頻率高 |
| 定時任務清理 | `@Scheduled(fixedRate = 600000)` 每 10 分鐘掃描 | 狀態數量大，訪問頻率低 |
| LRU 限容 | `Caffeine.newBuilder().maximumSize(500).expireAfterWrite(1, HOURS)` | 狀態超大（含完整結果） |

### 檢查清單

- [ ] 任何 `Map<X, State>` 作為成員變量時，是否有 TTL/LRU 策略
- [ ] RUNNING 狀態是否被錯誤清理（不能！）
- [ ] 清理觸發點是否在 hot path 上（每次 status 調用都清理 OK；每次 trigger 都清理 OK）
- [ ] 狀態對象裡是否塞了大塊結果集（如全部商品 DTO 列表）→ 考慮只存摘要，結果落 Redis 或 DB

---

## 陷阱 #3: 子執行緒丟失 TenantContext

非同步執行後 `ThreadLocal` 預設不傳遞。如果業務依賴 `TenantContext`，子執行緒拿不到 → 跨租戶資料串、空指針。

```java
// ❌ 子執行緒拿不到 tenantId
executor.execute(() -> run(state));

// ✅ 在子執行緒入口手動恢復
executor.execute(() -> {
    try {
        TenantContext.setTenantId(tenantId);
        run(tenantId, state);
    } finally {
        TenantContext.clear();
    }
});
```

> 同樣適用：`SecurityContextHolder`、`MDC`(日誌上下文)、自定義請求級 ThreadLocal。

---

## 陷阱 #4: 重複觸發導致併發跑

用戶點了"刷新"按鈕沒反應，再點一下 → 後端起了兩個併發任務，互相覆蓋狀態。

```java
public State triggerAsync() {
    State existing = states.get(key);
    if (existing != null && existing.getStatus() == Status.RUNNING) {
        return existing.snapshot();  // 關鍵：直接返回，不要重新啟動
    }
    // ... 啟動新任務
}
```

前端配合：按鈕在 RUNNING 狀態下 `disabled`，文案變 `"回填中 N%"`，讓任何用戶進來都看見同一任務在跑。

---

## 陷阱 #5: 前端雙 useEffect 輪詢衝突

mount 時用 `setTimeout` 遞歸 polling，狀態變 RUNNING 時又起 `setInterval` —— 兩套並存 → 每 3s 觸發 2 次接口；狀態變化讓第二個 effect 重新創建 interval → 可能爆出 N×N 個定時器。

**只能有一套 polling 機制**：mount 時只做一次初始 fetch，polling 完全由依賴 `status` 的 effect 接管。

> 完整錯誤/正確程式碼示例見 `cc-frontend-dev` skill - 陷阱 #3「useEffect 雙輪詢衝突」

---

## 前端 UX 規範

| 項 | 規範 |
|----|------|
| 觸發按鈕 | 立即變 `loading={true} disabled`，文案 `"回填中 N%"` |
| 進度可見 | 頂部加 `<Alert>` + `<Progress>`,顯示 `processed / total` |
| 任意用戶進來都能看見 | 進入頁面先 `getStatus()`，RUNNING 時自動啟動 polling |
| 切換頁面再回來 | polling 依賴 status，重新 mount 自動接續 |
| RUNNING → 完成 | `message.success/error` + 自動 `loadData()` 刷新主列表 |
| FAILED 顯示原因 | `state.errorMessage` 透傳到 message |
| 關閉瀏覽器再開 | 後端任務不受影響（在 Executor 裡跑），下次進來仍能查 |

---

## 檢查清單（Code Review）

新增非同步任務時挨條核：

- [ ] 是否真的需要非同步（同步可壓到 < 5s 就別上）
- [ ] 觸發接口立即返回，不帶任何業務計算
- [ ] 狀態快取有 TTL/LRU
- [ ] RUNNING 狀態拒絕重複觸發
- [ ] 子執行緒恢復了 TenantContext / SecurityContext / MDC
- [ ] FAILED 狀態的 `errorMessage` 透傳給前端
- [ ] 前端只有一套 polling 機制
- [ ] 前端按鈕在 RUNNING 時 disabled
- [ ] 關鍵路徑寫了 `log.info` 便於排查（開始 / 進度 / 結束）

---

## 反模式（不要這麼做）

| 反模式 | 為什麼不行 |
|--------|-----------|
| 啟動新執行緒而非 `Executor` | 不受池化管理，OOM 風險 |
| 把結果塞進 HTTP Session | 多實例部署直接失效 |
| 把狀態寫文件 | 多實例部署、容器重啟都丟 |
| 用 `@Async` 但不管返回值 | 異常被吞，用戶不知道失敗 |
| 前端輪詢用 `setInterval` 但不 cleanup | 路由切換後還在跑，反覆觸發 setState 報警 |
| 同步接口加 `@Async` 註解（self-invocation） | 不走代理，註解不生效 → 見 `cc-java-dev` skill 「Spring self-invocation 陷阱」 |

---

## 升級路徑

任務規模繼續增長時的演進方向：

| 當前規模 | 推薦方案 |
|---------|---------|
| 單租戶單進程，< 1 小時 | 本 skill 描述的 `ConcurrentHashMap` 狀態機 |
| 多實例部署，需共享狀態 | 狀態存 Redis（TTL 1h）+ 分佈式鎖 |
| 長任務（> 1 小時）或需要重試 | 上專門的任務隊列（Spring Batch / XXL-Job / RocketMQ） |
| 工作流編排 | Temporal / Activiti |

不要過早上重型方案。`ConcurrentHashMap + Executor` 能覆蓋 80% 的"同步太慢"場景。

---

## 規則溯源

```
> 📋 本回復遵循：`cc-async-task-pattern` - [章節]
```
