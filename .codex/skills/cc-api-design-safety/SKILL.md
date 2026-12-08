---
name: cc-api-design-safety
description: 當設計或修改 REST API 響應結構、處理 API 返回值，或生成 Excel/CSV/PDF/對賬文件等下游產物時觸發。防止 API 設計缺陷導致的字段錯位、類型歧義，以及生成產物時關鍵字段缺失但靜默成功的問題。
---

# API 設計安全規範

當設計或修改 REST API 響應結構時，防止常見的設計缺陷。

---

## 陷阱 #1: 泛型方法重載歧義

**場景**: 返回類型為 String 時，Java 重載解析可能匹配錯誤的方法

### 問題根因

Java 方法重載解析時，`String` 類型參數會優先匹配 `success(String message)` 而非 `success(T data)`，導致資料進入錯誤的字段。

### 錯誤示例

```java
// ApiResponse 有兩個重載:
public static <T> ApiResponse<T> success(T data)
public static <T> ApiResponse<T> success(String message, T data)

// ❌ 錯誤: String 類型匹配到 success(String message)
String avatarUrl = "http://example.com/avatar.jpg";
return ApiResponse.success(avatarUrl);
// 結果: {"code":200, "message":"http://...", "data":null}
// 前端 data.data 拿到 null，導致功能異常
```

### 正確做法

```java
// ✅ 方案1: 明確指定 message 參數（推薦）
return ApiResponse.success("上傳成功", avatarUrl);
// 結果: {"code":200, "message":"上傳成功", "data":"http://..."}

// ✅ 方案2: 使用泛型明確類型
return ApiResponse.<String>success(avatarUrl);

// ✅ 方案3: 包裝為 DTO（複雜場景推薦）
return ApiResponse.success(new UploadResult(avatarUrl));
```

### 檢查清單

- [ ] 返回 String 類型時，是否明確指定 message 參數
- [ ] 是否有單參數和雙參數的重載方法
- [ ] 前端是否正確解析 `data` 字段（而非 `message`）
- [ ] 是否有單元測試驗證響應結構

---

## 陷阱 #2: 響應字段語義不清

**場景**: `message` 和 `data` 字段職責混淆

### 規範

| 字段 | 用途 | 類型 | 示例 |
|------|------|------|------|
| `code` | 業務狀態碼 | int | 200, 400, 500 |
| `message` | 用戶可讀的提示信息 | String | "上傳成功", "參數錯誤" |
| `data` | 業務資料 | T | `{"url": "..."}`, `[...]` |
| `timestamp` | 響應時間戳 | String | ISO 8601 格式 |

### 錯誤示例

```java
// ❌ 錯誤: 把業務資料放在 message
return ApiResponse.success("avatars/2026-04/xxx.jpeg");

// ❌ 錯誤: message 包含技術細節
return ApiResponse.error("NullPointerException at line 42");
```

### 正確做法

```java
// ✅ message 是用戶提示，data 是業務資料
return ApiResponse.success("上傳成功", avatarUrl);

// ✅ 錯誤信息對用戶友好
return ApiResponse.error("文件格式不支持，請上傳 JPG/PNG 格式");
```

---

## 陷阱 #3: 空值處理不一致

**場景**: 無資料時返回 `null`、`{}`、`[]` 不統一

### 規範

| 場景 | 推薦返回 | 說明 |
|------|---------|------|
| 單個對象不存在 | `data: null` | 前端判斷 `if (!data)` |
| 列表為空 | `data: []` | 前端可直接遍歷 |
| 分頁資料為空 | `data: {list: [], total: 0}` | 保持結構一致 |

### 錯誤示例

```java
// ❌ 錯誤: 有時返回 null，有時返回空對象
if (user == null) {
    return ApiResponse.success(null);  // 不一致
}
return ApiResponse.success(new UserVO());
```

### 正確做法

```java
// ✅ 統一返回 null 表示不存在
if (user == null) {
    return ApiResponse.success(null);
}
return ApiResponse.success(userVO);

// ✅ 列表統一返回空陣列
List<UserVO> users = userService.list();
return ApiResponse.success(users);  // 永遠不返回 null
```

---

## 陷阱 #4: HTTP 狀態碼與業務狀態碼混淆

**場景**: 業務失敗時返回 HTTP 500

### 規範

| 場景 | HTTP 狀態碼 | 業務 code | 說明 |
|------|------------|----------|------|
| 成功 | 200 | 200 | 正常響應 |
| 參數錯誤 | 200 | 400 | 業務層校驗失敗 |
| 未授權 | 401 | - | 認證失敗 |
| 無權限 | 403 | - | 授權失敗 |
| 資源不存在 | 200 | 404 | 業務資源不存在 |
| 服務器錯誤 | 500 | - | 程式碼異常 |

### 錯誤示例

```java
// ❌ 錯誤: 業務失敗返回 HTTP 500
if (user == null) {
    throw new RuntimeException("用戶不存在");  // HTTP 500
}
```

### 正確做法

```java
// ✅ 業務失敗返回 HTTP 200 + 業務 code
if (user == null) {
    return ApiResponse.error(404, "用戶不存在");  // HTTP 200
}

// ✅ 只有程式碼異常才返回 HTTP 500
@ExceptionHandler(Exception.class)
public ResponseEntity<ApiResponse<?>> handleException(Exception e) {
    log.error("服務器錯誤", e);
    return ResponseEntity.status(500)
        .body(ApiResponse.error("服務器錯誤，請稍後重試"));
}
```

---

## 陷阱 #5: 生成下游產物前缺乏完整性校驗（看似成功，下游靜默失敗）

**場景**: 導出 Excel/CSV/PDF、生成對賬文件、推送第三方接口、批量通知等"產生下游消費產物"的功能，關鍵字段缺失時用空字串/null/預設值兜底，文件能生成、接口能返回 200，但下游消費方（微信導入、對賬系統、第三方平台）會靜默失敗或拒收。

### 問題根因

業務方關注"接口返回 200"和"文件生成成功"，但真實成功的判斷標準在**下游消費方**：

- 微信發貨模板要求 `mchId` 和 `transactionId` 必須存在，缺失會拒收
- 對賬文件要求每行有完整的 `訂單號 / 金額 / 時間`，缺一項整批駁回
- 物流推送要求 `快遞公司` 和 `快遞單號` 都存在，否則物流端報錯

如果生成時缺值用 `""` / `null` / `0` 兜底，調用方會以為成功，等下游消費失敗時才回頭排查，浪費時間且影響業務。

### 錯誤示例

```java
// ❌ 錯誤: 關鍵字段缺失時靜默用空值兜底，Excel 能生成但微信導入失敗
public byte[] export(Long tenantId, List<Long> orderIds) {
    String mchId = miniAppConfigRepository.findByTenantId(tenantId)
        .map(TenantMiniAppConfig::getMchId)
        .orElse("");
    Map<Long, PaymentRecord> paymentMap = loadPaymentMap(tenantId, orders);

    for (TradeOrder order : orders) {
        PaymentRecord payment = paymentMap.get(order.getId());
        String transactionId = payment != null ? payment.getTransactionId() : "";
        String company = packages.stream().map(ShippingPackage::getCompany)
            .filter(StringUtils::hasText).distinct().collect(joining(";"));
        // transactionId 為空仍會寫入 Excel，微信發貨模板按位置導入時會拒收
        writeRow(sheet, order, mchId, transactionId, company, ...);
    }
    return workbook.toByteArray();
}
```

### 正確做法

**「必填字段一次畫全 + 生成前預校驗 + 缺失列出業務 ID + 整體失敗」**

```java
public byte[] export(Long tenantId, List<Long> orderIds) {
    TenantMiniAppConfig config = miniAppConfigRepository.findByTenantId(tenantId)
        .orElseThrow(() -> new BusinessException("未配置小程序"));

    if (!StringUtils.hasText(config.getMchId())) {
        throw new BusinessException("小程序未配置微信支付商戶號，無法導出");
    }

    Map<Long, PaymentRecord> paymentMap = loadPaymentMap(tenantId, orders);
    validateRequiredFields(orders, paymentMap);

    return buildWorkbook(orders, paymentMap, config.getMchId());
}

private void validateRequiredFields(List<TradeOrder> orders, Map<Long, PaymentRecord> paymentMap) {
    List<String> missingTxn = new ArrayList<>();
    List<String> missingPackage = new ArrayList<>();
    List<String> missingCompany = new ArrayList<>();

    for (TradeOrder order : orders) {
        PaymentRecord payment = paymentMap.get(order.getId());
        if (payment == null || !StringUtils.hasText(payment.getTransactionId())) {
            missingTxn.add(order.getOrderNumber());
        }
        List<ShippingPackage> packages = resolvePackages(order);
        if (packages.isEmpty()) {
            missingPackage.add(order.getOrderNumber());
        } else if (packages.stream().anyMatch(p -> !StringUtils.hasText(p.getCompany()))) {
            missingCompany.add(order.getOrderNumber());
        }
    }

    if (!missingTxn.isEmpty()) {
        throw new BusinessException("以下訂單缺少微信支付交易單號，無法導出: " + String.join("、", missingTxn));
    }
    if (!missingPackage.isEmpty()) {
        throw new BusinessException("以下訂單缺少快遞單號，無法導出: " + String.join("、", missingPackage));
    }
    if (!missingCompany.isEmpty()) {
        throw new BusinessException("以下訂單缺少快遞公司，無法導出: " + String.join("、", missingCompany));
    }
}
```

### 必填字段三個層次（一次畫全，避免 review 多輪才補全）

下手前**先列完整清單**，否則 review 一輪發現一個，會出現"修了 mchId/transactionId，下輪才發現快遞公司/單號"的反覆返工：

| 層次 | 含義 | 例子 |
|------|------|------|
| **業務字段** | 每條業務記錄自身必填 | 訂單號、金額、數量、訂單狀態 |
| **依賴配置** | 整個產物生成所需的全域配置 | `mchId`、API 憑證、模板 ID、簽名密鑰 |
| **外鍵關聯** | 業務記錄必須關聯到的其他實體 | 關聯的支付記錄（且交易號非空）、物流單（且公司+單號都在）、收件地址 |

**判斷"必填"的依據來自下游消費方文件**（微信開放平台導入文件、對賬規範、第三方推送 API spec），不是來自源資料是否方便填。

### 檢查清單

- [ ] 下游消費方（微信、對賬、第三方 API）對哪些字段是必填的，是否查閱過其文件/規範
- [ ] 源資料中這些字段可能為空的所有路徑是否都梳理清楚（積分支付、mock 資料、未配置、外鍵缺失）
- [ ] 缺失時是否返回明確業務錯誤（含具體業務 ID）而非用空字串/null/0 兜底
- [ ] 錯誤信息是否包含可定位的業務標識（訂單號/批次號/外部單號）
- [ ] 必填字段三層次（業務字段 + 依賴配置 + 外鍵關聯）是否都覆蓋了

### 多語言示例

完整的 Java（POI）/ Go（excelize）/ TypeScript（exceljs）實現示例見 `references/multi-lang-examples.md`。

---

## 檢查清單（API 設計）

**返回值設計**:
- [ ] String 類型返回時，是否明確指定 message 參數
- [ ] `message` 字段是否只包含用戶可讀的提示信息
- [ ] `data` 字段是否只包含業務資料
- [ ] 空值處理是否統一（null / [] / {}）

**狀態碼設計**:
- [ ] HTTP 狀態碼是否只用於傳輸層（200/401/403/500）
- [ ] 業務狀態碼是否在響應體的 `code` 字段
- [ ] 業務失敗是否返回 HTTP 200 + 業務 code

**前後端協議**:
- [ ] 前端是否正確解析 `data` 字段
- [ ] 前端是否處理了 `data: null` 的情況
- [ ] 是否有 API 文件或接口測試

**產物完整性**（生成 Excel/CSV/PDF/對賬文件/批量推送時，參見陷阱 #5）:
- [ ] 必填字段三層次（業務字段 + 依賴配置 + 外鍵關聯）是否一次畫全
- [ ] 必填判斷依據是否來自下游消費方文件
- [ ] 缺失時是否拋業務錯誤（含具體業務 ID）而非空值兜底
- [ ] 錯誤信息是否包含可定位的業務標識

---

## 陷阱 #6: 業務錯用框架異常 → 全部變成 500

**場景**：在 Service 裡用 `throw new IllegalArgumentException("系統分類不可用")` 表達業務錯誤，前端拿到 500 + 一坨堆棧。

### 問題根因

Spring 預設全域異常處理把 `IllegalArgumentException` / `IllegalStateException` / `RuntimeException` 等**框架/JDK 異常**都歸類為"程式碼 bug"，返回 HTTP 500 + 通用錯誤。
項目通常有自定義的 `BusinessException`（或 `BizException`），全域 handler 把它處理成 HTTP 200 + 業務 code 4xx + 用戶友好的 message。
**用錯異常類型 → 前端拿不到正確的 message、用戶看不到原因、監控告警被業務錯刷屏。**

### 錯誤示例

```java
// ❌ 框架異常被全域 handler 處理成 500
public void updateMapping(Long id, Long categoryId) {
    ProductCategory category = repository.findById(categoryId)
        .orElseThrow(() -> new IllegalArgumentException("系統分類不存在"));
    if (category.getStatus() != ACTIVE) {
        throw new IllegalArgumentException("系統分類不可用");  // 500 + 堆棧
    }
}
```

### 正確做法

```java
// ✅ 用項目自定義業務異常
public void updateMapping(Long id, Long categoryId) {
    ProductCategory category = repository.findById(categoryId)
        .orElseThrow(() -> new BusinessException("系統分類不存在"));
    if (category.getStatus() != ACTIVE) {
        throw new BusinessException("系統分類不可用");  // 200 + code 4xx + 友好 message
    }
}
```

### 異常類型對照表

| 場景 | 拋什麼異常 | 全域 handler 處理 | HTTP 狀態 |
|------|----------|------------------|----------|
| 業務規則不滿足（金額超額、狀態不允許） | `BusinessException` | 200 + code 4xx + 業務 message | 200 |
| 參數格式錯誤（手動校驗） | `BusinessException` 或 `@Valid` 觸發的 `MethodArgumentNotValidException` | 200 + code 400 + 字段提示 | 200 |
| 資源不存在 | `BusinessException` 或自定義 `NotFoundException` | 200 + code 404 + 業務 message | 200 |
| 無權限 | `AccessDeniedException`（Spring Security 處理） | 403 | 403 |
| 未認證 | `AuthenticationException`（Spring Security 處理） | 401 | 401 |
| 程式碼 bug（不可能 null、斷言失敗） | `IllegalStateException` / `AssertionError` | 500 + 通用錯誤 + 告警 | 500 |
| 外部依賴故障（遠程 API 5xx、DB 斷連） | 讓框架異常冒泡，全域 handler 轉 500 | 500 + 通用錯誤 + 告警 | 500 |

**核心原則**：

- **業務可預期的錯** → `BusinessException`（用戶可理解、不該告警）
- **程式碼 bug / 系統故障** → 讓框架異常冒泡（應該告警、應該排查）
- **不要為了"統一拋 BusinessException"就把 NPE / 狀態機違反包裝成業務錯** —— 那會讓告警漏掉真正的 bug

### 嗅探信號

程式碼評審看到以下任一立即懷疑：

- Service 裡 `throw new IllegalArgumentException(...)` 或 `throw new RuntimeException(...)` 包業務錯
- `orElseThrow(() -> new IllegalArgumentException(...))` 表達"找不到資源"
- 前端報 500 但業務接口邏輯明顯是用戶輸入錯（應該 4xx）
- 全域異常 handler 裡沒有 `BusinessException` 的分支

### 檢查清單

- [ ] Service 拋業務錯是否用 `BusinessException`（不是 `IllegalArgumentException`）
- [ ] `orElseThrow` 是否用業務異常
- [ ] 全域異常 handler 是否區分了 `BusinessException`（200 + code 4xx） vs 其他異常（500）
- [ ] 報 500 的接口是否真的是程式碼 bug（而非業務錯誤被錯誤歸類）

---

## 適用範圍

- Java: Spring Boot REST API
- Go: Gin/Echo REST API
- Node.js: Express/Koa REST API
- Python: FastAPI/Flask REST API

---

## 規則溯源

```
> 📋 本回復遵循：`cc-api-design-safety` - API 設計安全規範
```
