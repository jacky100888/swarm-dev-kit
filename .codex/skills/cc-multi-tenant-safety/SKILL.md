---
name: cc-multi-tenant-safety
description: 當程式碼涉及多租戶隔離（TenantContext、tenantId、租戶攔截器/過濾器、X-Tenant-Code）時觸發。防止租戶越權訪問、資料串租戶等安全問題。
---

# 多租戶隔離安全規範

當系統涉及多租戶架構時，防止租戶間資料越權訪問。

---

## 陷阱 #1: 租戶上下文來源信任錯誤

**場景**: 攔截器/過濾器從請求頭（如 `X-Tenant-Code`）設置租戶上下文，但未與認證 token 中的 tenantId 做一致性校驗

### 問題根因

請求頭可以被客戶端任意偽造。如果後端只信任請求頭中的租戶標識，攻擊者只需修改 header 就能訪問其他租戶的資料。

### 錯誤示例

```java
// ❌ 錯誤: 只信任請求頭，未校驗 token
@Override
public boolean preHandle(HttpServletRequest request, ...) {
    String tenantCode = request.getHeader("X-Tenant-Code");
    TenantMiniAppConfig config = configRepository.findByTenantCode(tenantCode);
    TenantContext.setTenantId(config.getTenantId());  // 直接信任 header
    return true;
}
// 攻擊者拿著 tenantId=1 的 token，配上 X-Tenant-Code: OTHER_TENANT
// 就能讀到其他租戶的資料
```

### 正確做法

```java
// ✅ 正確: header 只做路由定位，必須與 token tenantId 校驗一致
@Override
public boolean preHandle(HttpServletRequest request, ...) {
    String tenantCode = request.getHeader("X-Tenant-Code");
    TenantMiniAppConfig config = configRepository.findByTenantCode(tenantCode);

    // 從認證 token 中取出 tenantId（真相源）
    Long tokenTenantId = (Long) request.getAttribute("tokenTenantId");
    if (tokenTenantId != null && !tokenTenantId.equals(config.getTenantId())) {
        response.setStatus(403);
        response.getWriter().write("{\"code\":403,\"message\":\"租戶信息不匹配\"}");
        return false;
    }

    TenantContext.setTenantId(config.getTenantId());
    return true;
}
```

### 檢查清單

- [ ] 租戶上下文的最終來源是否以認證 token 為準
- [ ] 請求頭中的租戶標識是否只用於路由定位，而非直接信任
- [ ] token 中的 tenantId 與請求頭租戶是否做了一致性校驗
- [ ] 校驗不通過時是否返回 403 而非靜默放行

---

## 陷阱 #1.5: Service 層調用 `Repository.findById(id)` 缺租戶過濾

> 與陷阱 #2 並行：陷阱 #2 是「全域過濾兜底」，本陷阱是「顯式深度防禦」。即使項目已用 Hibernate `@Filter` / MyBatis 攔截器，仍建議 Service 層顯式調用 `findByTenantIdAndId`——主鍵直查在二級快取命中、`getReferenceById` 等路徑上常常繞過全域過濾。兩層一起用，可讀性也更好（看 Service 程式碼就知道隔離了 tenantId）。

**場景**: 即使有了全域過濾機制，開發者在 Service 裡直接 `repo.findById(id)` 仍可能繞過過濾——主鍵查詢常常被 JPA/Hibernate 當成"按 ID 直查"，跳過 entity filter

### 問題根因

- JPA 二級快取 / `findById` 走持久化上下文，會跳過 `@Filter`
- 攻擊者拿到任意 ID（訂單號、用戶 ID 可能從其他渠道枚舉）就能跨租戶讀
- 單個漏點就足以洩露：N+1 優化時常常出現 `for (X x : list) { ... repo.findById(x.foreignKey) ... }`，每次都漏 tenantId

### 錯誤示例

```java
// ❌ 錯誤：直接按主鍵查
WxUser buyer = wxUserRepository.findById(buyerUserId).orElse(null);

// ❌ 錯誤：N+1 修復時也漏掉
List<User> users = userIds.stream()
    .map(id -> userRepository.findById(id).orElse(null))  // ← 無租戶過濾
    .toList();

// ❌ 錯誤：批量 IN 也忘記帶 tenantId
List<User> users = userRepository.findAllById(userIds);
```

### 正確做法

Repository 必須提供「帶 tenantId 的主鍵查詢」方法，Service 一律調用它：

```java
// ✅ Repository 強制提供租戶感知方法
public interface WxUserRepository extends JpaRepository<WxUser, Long> {
    Optional<WxUser> findByTenantIdAndId(Long tenantId, Long id);
    List<WxUser> findByTenantIdAndIdIn(Long tenantId, Collection<Long> ids);
}

// ✅ Service 一律帶 tenantId
WxUser buyer = wxUserRepository.findByTenantIdAndId(tenantId, buyerUserId).orElse(null);

// ✅ 批量也帶
Map<Long, WxUser> userMap = wxUserRepository
        .findByTenantIdAndIdIn(tenantId, userIds)
        .stream()
        .collect(Collectors.toMap(WxUser::getId, u -> u));
```

### 嗅探信號（review/審計時按這些 grep）

```bash
# 1. Service 層任何裸 findById（絕大多數應遷移）
grep -rn "Repository.findById(" src/main/java/**/service/

# 2. JpaRepository 預設方法（這些都"按 ID 直查"，繞開 entity filter）
grep -rnE "(findById|getOne|getById|getReferenceById|findAllById)\(" src/main/java/

# 3. 檢查是否所有 Repository 都有租戶感知主鍵方法
grep -L "findByTenantIdAndId" src/main/java/**/repository/*Repository.java
```

### 檢查清單

- [ ] Service 層禁止裸 `findById` / `getOne` / `getReferenceById` / `findAllById`
- [ ] 每個 Repository 至少提供 `findByTenantIdAndId` 和 `findByTenantIdAndIdIn`
- [ ] 引入新 Repository 時，主鍵方法和 IN 方法**必須**租戶感知
- [ ] CI 檢查（可選）：掃描 `*Service.java` 裡的 `findById(` 調用並失敗構建
- [ ] 跨租戶管理後臺的"超管"接口需要獨立 endpoint + 顯式註釋（不能複用業務 findById）

---

## 陷阱 #2: 資料查詢層缺少全域租戶過濾

**場景**: 部分查詢繞過了租戶過濾，導致跨租戶資料洩露

### 問題根因

依賴開發者在每個查詢中手動加 `WHERE tenant_id = ?`，容易遺漏。

### 錯誤示例

```java
// ❌ 錯誤: 忘記加租戶過濾
@Query("SELECT p FROM Product p WHERE p.categoryId = :categoryId")
List<Product> findByCategoryId(@Param("categoryId") Long categoryId);
// 返回所有租戶的商品
```

### 正確做法

```java
// ✅ 方案1: JPA/Hibernate 全域過濾器（推薦）
@Entity
@FilterDef(name = "tenantFilter", parameters = @ParamDef(name = "tenantId", type = Long.class))
@Filter(name = "tenantFilter", condition = "tenant_id = :tenantId")
public class Product {
    private Long tenantId;
}

// ✅ 方案2: 基類強制攜帶 tenantId
public abstract class TenantAwareEntity {
    @Column(name = "tenant_id", nullable = false)
    private Long tenantId;
}

// ✅ 方案3: MyBatis 攔截器自動追加 tenant_id 條件
@Intercepts(@Signature(type = Executor.class, method = "query", ...))
public class TenantInterceptor implements Interceptor {
    // 自動在 SQL 中追加 AND tenant_id = ?
}
```

### 檢查清單

- [ ] 是否有全域租戶過濾機制（Hibernate Filter / MyBatis 攔截器 / 基類）
- [ ] 新增查詢方法時是否自動受租戶過濾保護
- [ ] 原生 SQL / @Query 是否手動加了 tenant_id 條件
- [ ] 跨租戶管理接口（超級管理員）是否有獨立的繞過機制

---

## 陷阱 #3: 前端未處理租戶不匹配的 403

**場景**: 後端返回 403（租戶不匹配），但前端沒有正確處理，用戶看到空白頁或無提示

### 錯誤示例

```typescript
// ❌ 錯誤: 只處理 401，忽略 403
request.interceptors.response.use(
  response => response,
  error => {
    if (error.response?.status === 401) {
      clearAuth();
      redirectToLogin();
    }
    return Promise.reject(error);  // 403 被靜默吞掉
  }
);
```

### 正確做法

```typescript
// ✅ 正確: 403 租戶不匹配時清理登錄態並跳轉
request.interceptors.response.use(
  response => response,
  error => {
    const status = error.response?.status;
    const message = error.response?.data?.message || '';

    if (status === 401) {
      clearAuth();
      redirectToLogin();
    } else if (status === 403 && message.includes('租戶')) {
      clearAuth();
      redirectToLogin();
      showToast('登錄狀態異常，請重新登錄');
    }
    return Promise.reject(error);
  }
);
```

### 檢查清單

- [ ] 前端是否統一處理了 403 狀態碼
- [ ] 租戶不匹配的 403 是否清理登錄態並跳轉登錄頁
- [ ] 是否給用戶明確的錯誤提示（而非空白頁）

---

## 陷阱 #4: 租戶 ID 輸入框允許手動輸入

**場景**: 管理後臺的配置表單中，租戶 ID 使用手動輸入框，容易輸錯

### 錯誤示例

```tsx
// ❌ 錯誤: 手動輸入租戶 ID，容易輸錯
<InputNumber placeholder="請輸入租戶ID" />
```

### 正確做法

```tsx
// ✅ 正確: 下拉選擇租戶名稱，提交時自動轉為 tenantId
<Select
  placeholder="請選擇租戶"
  onChange={(value) => {
    form.setFieldsValue({ tenantId: value });
    const tenant = tenants.find(t => t.id === value);
    form.setFieldsValue({ tenantCode: tenant?.tenantCode });
  }}
>
  {tenants.map(t => (
    <Option key={t.id} value={t.id}>
      {t.tenantName} / {t.tenantCode}
    </Option>
  ))}
</Select>
```

### 檢查清單

- [ ] 管理後臺中租戶相關字段是否使用下拉選擇而非手動輸入
- [ ] 下拉選項是否展示租戶名稱（而非只展示 ID）
- [ ] 選擇租戶後是否自動帶出關聯字段（如 tenantCode）

---

## 陷阱 #5: 功能級授權 ≠ 資料級隔離

**場景**: 僅對特定租戶/角色/訂閱級開放的功能，只在前端用 `isYmhwTenant` / `hasPermission` / `isPaid` 隱藏入口，後端 endpoint 沒有獨立的功能授權校驗

### 問題根因

前端 UI 控制（按鈕隱藏、菜單過濾）只是**用戶體驗優化**，不是安全邊界。任意已登錄用戶只要知道 endpoint 路徑，繞過 UI 直接調用接口，就能使用本不該有的能力。這與"資料層租戶隔離"是兩個不同維度：

- **資料層（陷阱 #1/#2）**：訪問的資料範圍（你的資料 vs 他人的資料）
- **業務層（本陷阱）**：可以使用的功能（你能用什麼功能 vs 別人能用什麼功能）

典型場景：
- 租戶專屬功能（如 YMHW 小程序發貨模板導出，僅魚米好物租戶可用）
- 角色專屬功能（僅管理員可批量刪除/批量導出）
- 訂閱/版本專屬功能（付費版 AI 分析、企業版高級報表）
- 功能開關（feature flag 灰度發佈）

### 錯誤示例

```java
// ❌ 錯誤: 後端只過濾當前租戶資料，沒校驗"該租戶是否啟用該功能"
@PostMapping("/orders/miniapp-shipping-template/export")
public ResponseEntity<byte[]> export(@RequestBody ExportRequest req) {
    Long tenantId = TenantContext.getTenantId();
    // 只查當前租戶的訂單（資料隔離 OK），但任何已登錄租戶都能調用這個接口
    return service.export(tenantId, req.getOrderIds());
}
```

```tsx
// 前端通過 isYmhwTenant 隱藏入口（只是體驗優化，不是安全邊界）
{isYmhwTenant && <Button onClick={handleExport}>導出小程序發貨模板</Button>}
```

### 正確做法

```java
// ✅ 正確: endpoint 入口處獨立校驗"該租戶是否啟用該功能"
@PostMapping("/orders/miniapp-shipping-template/export")
public ResponseEntity<byte[]> export(@RequestBody ExportRequest req) {
    Long tenantId = TenantContext.getTenantId();

    // 關鍵: 後端獨立校驗租戶編碼/功能開關，不依賴前端
    TenantMiniAppConfig config = configRepository.findByTenantId(tenantId)
        .orElseThrow(() -> new BusinessException(403, "未啟用小程序發貨模板導出"));
    if (!"YMHW".equalsIgnoreCase(config.getTenantCode())) {
        throw new BusinessException(403, "僅魚米好物租戶支持導出小程序發貨模板");
    }

    return service.export(tenantId, req.getOrderIds());
}
```

### 實現策略

| 授權依據 | 實現方式 | 適用場景 |
|---------|---------|---------|
| 租戶編碼白名單 | endpoint 入口 if 校驗 / `@RequireTenantCode` 註解 + AOP | 單個/少量租戶專屬 |
| 角色權限 | `@PreAuthorize("hasRole('ADMIN')")` / Spring Security / Casbin | RBAC 體系內 |
| 訂閱狀態 | endpoint 入口校驗當前訂閱是否覆蓋該功能 | SaaS 分版本 |

> **優先級**：1-2 個 endpoint 用直接 if 校驗（最簡、可讀性高）；3 個以上同樣限制再考慮 AOP/middleware 抽象，避免過度工程化。

### 檢查清單

- [ ] endpoint 入口是否有"該用戶/租戶是否啟用該功能"的獨立校驗（不依賴前端隱藏）
- [ ] 授權依據是否明確（租戶編碼 / 角色 / 功能開關 / 訂閱狀態）
- [ ] 校驗失敗時是否返回 403 + 業務可讀的原因（不是 500 或空白響應）
- [ ] 是否做過"繞過 UI 直接調用 API"的滲透測試（用 curl/Postman 模擬非授權租戶）

### 多語言示例

完整的 Java（Spring Boot 註解 AOP）/ Go（Gin middleware）/ TypeScript（Express middleware + NestJS Guard）實現示例見 `references/multi-lang-examples.md`。

---

## 檢查清單（多租戶隔離）

**認證與授權**:
- [ ] 租戶上下文最終來源是否以認證 token 為準
- [ ] 請求頭/參數中的租戶標識是否只做路由，不做信任
- [ ] token tenantId 與路由租戶是否做了一致性校驗
- [ ] 校驗失敗是否返回 403

**功能授權**（業務層，參見陷阱 #5）:
- [ ] 僅特定租戶/角色/訂閱級開放的功能，endpoint 入口是否有獨立校驗
- [ ] 是否避免了"只在前端隱藏按鈕，後端無校驗"的反模式
- [ ] 授權失敗返回 403 + 業務可讀原因
- [ ] 是否做過"繞過 UI 直接調用 API"的滲透測試

**資料隔離**:
- [ ] 是否有全域租戶過濾機制
- [ ] 新增查詢是否自動受租戶過濾保護
- [ ] 原生 SQL 是否手動加了 tenant_id 條件
- [ ] 是否有跨租戶資料洩露的測試用例

**前端處理**:
- [ ] 403 租戶不匹配是否正確處理
- [ ] 租戶相關配置是否使用下拉選擇
- [ ] 列表頁是否展示租戶名稱而非 ID

---

## 適用範圍

- Java: Spring Boot + JPA/Hibernate / MyBatis
- Go: Gin + GORM / sqlx
- Node.js: Express + Prisma / TypeORM
- Python: FastAPI + SQLAlchemy

---

## 規則溯源

```
> 📋 本回復遵循：`cc-multi-tenant-safety` - [章節名]
```
