---
name: cc-code-quality-principles
description: 當編寫新模組、設計接口、重構程式碼或程式碼審查時觸發。提供經典模組化六原則檢查清單（大小適中/調用深度/扇入扇出/邊界清晰/作用域內聚/可預測性），適用於 PR/Review/新模組設計場景。
---

# 模組化設計六原則

> 經典軟體工程設計原則在 AI 協作場景下的現代化清單。
> 用作新模組設計、重構、程式碼審查時的對照表，不替代具體執行 skill。

## 觸發場景

- 編寫新模組、新服務、新接口
- 用戶說"設計"、"拆分模組"、"評審"、"重構"
- `/review`、`/new-feature`、`/optimize`、`/design` 命令在設計階段
- 評估技術債時對照原則定位壞味道

---

## 六原則速查表

| # | 原則 | 一句話 | 衡量指標 | 詳細案例 |
|---|------|--------|---------|---------|
| 1 | 模組大小適中 | 單文件控制在職責邊界內 | 行數/職責數 | 引用 [size-check](../cc-size-check/) |
| 2 | 減少調用深度 | 調用鏈儘量 ≤ 3 層 | 棧深度 | [modularity.md#調用深度](references/modularity.md) |
| 3 | 多扇入，少扇出 | 被複用 > 主動依賴 | 依賴數/被依賴數 | [modularity.md#扇入扇出](references/modularity.md) |
| 4 | 接口邊界清晰 | 入參/出參/異常統一 | 統一響應包裝 | [modularity.md#邊界清晰](references/modularity.md) |
| 5 | 作用域內聚 | 改 A 不波及 B | 跨模組副作用 | 引用 [refactor-safety](../cc-refactor-safety/) |
| 6 | 功能可預測 | 同輸入→同輸出 | 冪等/無副作用/可測 | [predictability.md](references/predictability.md) |

---

## 1. 模組大小適中

> 主要執行交給 `cc-size-check` skill；本 skill 僅作總綱提示。

**核心**：單文件超限是**設計信號**，不是格式問題。提示職責過載，應拆分。

**預設閾值**：Java ≤ 300 / Go ≤ 400 / Vue ≤ 200 / TS ≤ 300 / Python ≤ 300（項目可覆蓋）。

---

## 2. 減少調用深度

❌ **反例**：`Controller → ServiceA → ServiceB → ServiceC → DAO → Mapper`（6 層）。定位 bug 需要逐層進棧，新人難以理解。

✅ **正例**：`Controller → Service → Repository`（3 層），其餘通過事件/隊列/純函數解耦。

**衡量**：調用棧深度 > 5 即視為壞味道。詳見 [modularity.md#調用深度](references/modularity.md)。

---

## 3. 多扇入，少扇出

❌ **反例**：`OrderService.createOrder()` 依賴 UserService、CouponService、PaymentService、StockService、NotifyService、AuditService、CacheService、MetricsService（扇出 8）。改一處可能炸 8 處。

✅ **正例**：`StringUtils.toCamelCase()` 被項目 30 處複用（扇入 30）。複用價值高，無下游汙染。

**衡量**：單方法直接依賴數 ≤ 5；被依賴數越多越好。詳見 [modularity.md#扇入扇出](references/modularity.md)。

---

## 4. 接口邊界清晰 + 統一錯誤返回

> 現代化改寫"單入口單出口"原則。早期 return / guard clause 優於深嵌套。

❌ **反例**：成功返回 `{data}`、失敗拋異常、還有一種返 `null`，調用方需要 3 種處理路徑。

✅ **正例**：統一 `{code, data, message}` 包裝，異常在邊界層（middleware / interceptor）集中處理。一個出入口契約對所有調用方一致。

詳見 [modularity.md#邊界清晰](references/modularity.md)。

---

## 5. 作用域內聚

> 主要執行交給 `cc-refactor-safety` 與 `cc-multi-tenant-safety` skill。

**核心**：
- 模組內的修改不應越界影響其他模組
- 私有實現不暴露成公共 API
- 跨模組通信走**明確的 API、事件或消息**，不通過共享可變狀態

---

## 6. 功能可預測

❌ **反例**：
- 同一筆 HTTP 重試扣兩次款（無冪等鍵）
- 定時任務跨夜失敗（依賴系統時區）
- 單測時靈時不靈（依賴外部狀態）

✅ **正例**：
- 冪等鍵去重（寫操作必有）
- 時間統一 UTC，按需在邊界轉換
- 純函數優先，副作用集中在邊界（IO/DB/網路）

詳見 [predictability.md](references/predictability.md)。

---

## 檢查清單（PR / Review 對照）

新增或修改模組前，逐條過一遍：

- [ ] **大小**：單文件未超行數限制？參考 `cc-size-check`
- [ ] **深度**：調用鏈 ≤ 3 層？沒有 A→B→C→D→E 的長鏈？
- [ ] **扇出**：直接依賴數 ≤ 5？是否引入了過多 service？
- [ ] **邊界**：接口入參/出參/異常有統一約定？
- [ ] **作用域**：修改是否越界影響了其他模組？
- [ ] **冪等**：重試/重複調用是否安全？
- [ ] **隱式依賴**：是否依賴時區、當前時間、隨機數等隱式環境？

---

## 與其他 skill 的邊界

| 原則 | 主要執行 skill | 本 skill 角色 |
|------|---------------|--------------|
| 1 大小適中 | `cc-size-check` | 觸發提示 |
| 2 調用深度 | 無獨立 skill | **本 skill 主導** |
| 3 扇入扇出 | 無獨立 skill | **本 skill 主導** |
| 4 邊界清晰 | `cc-api-design-safety` | 決策對照 |
| 5 作用域內聚 | `cc-refactor-safety` / `cc-multi-tenant-safety` | 觸發提示 |
| 6 可預測 | `cc-time-zone-safety` / `cc-redis-safety` / `cc-query-performance-safety` | **本 skill 主導，專項 skill 處理具體陷阱** |

本 skill 是**總綱與決策對照表**，具體執行細節在上述各 skill 內。

---

## 規則溯源

```
> 📋 本回復遵循：`cc-code-quality-principles` - [原則編號]
```
