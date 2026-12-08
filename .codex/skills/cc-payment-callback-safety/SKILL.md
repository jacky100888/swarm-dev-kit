---
name: cc-payment-callback-safety
description: 當程式碼涉及支付回調、webhook 通知、notify_url、微信支付/支付寶回調處理時觸發。防止回調偽造、重放攻擊、金額篡改等支付安全問題。
---

# 支付回調安全規範

當系統涉及第三方支付回調（微信支付、支付寶等）或 webhook 通知時，防止偽造、篡改和重放攻擊。

---

## 陷阱 #1: 回調未驗證平台簽名

**場景**: 收到支付回調後直接解密/解析並處理，未驗證請求確實來自支付平台

### 問題根因

支付回調地址暴露在公網，任何人都可以偽造請求。如果不驗籤，攻擊者可以構造假的"支付成功"通知。

### 錯誤示例

```java
// ❌ 錯誤: 直接解密處理，未驗籤
@PostMapping("/payment/callback/wechat")
public String wechatCallback(@RequestBody String body) {
    JsonNode json = objectMapper.readTree(body);
    // 直接嘗試解密 resource
    String decrypted = decryptAesGcm(ciphertext, apiV3Key, nonce, aad);
    processPayment(decrypted);  // 誰發來的都處理
    return "{\"code\":\"SUCCESS\"}";
}
```

### 正確做法

```java
// ✅ 正確: 先驗籤，再解密，再處理
@PostMapping("/payment/callback/wechat")
public String wechatCallback(
    @RequestBody String body,
    @RequestHeader("Wechatpay-Signature") String signature,
    @RequestHeader("Wechatpay-Timestamp") String timestamp,
    @RequestHeader("Wechatpay-Nonce") String nonce,
    @RequestHeader("Wechatpay-Serial") String serial) {

    // 1. 用微信支付平台公鑰驗籤（不是商戶私鑰）
    String message = timestamp + "\n" + nonce + "\n" + body + "\n";
    PublicKey platformKey = loadPlatformPublicKey(serial);
    if (!verifySignature(message, signature, platformKey)) {
        return "{\"code\":\"FAIL\",\"message\":\"驗籤失敗\"}";
    }

    // 2. 驗籤通過後再解密和處理
    String decrypted = decryptAesGcm(ciphertext, apiV3Key, nonce, aad);
    processPayment(decrypted);
    return "{\"code\":\"SUCCESS\"}";
}
```

### 關鍵區分

| 密鑰/證書 | 用途 | 持有方 |
|-----------|------|--------|
| 商戶私鑰 | 商戶請求微信時簽名 | 商戶 |
| 商戶 API 證書 | 商戶身份標識 | 商戶 |
| 微信支付平台公鑰/證書 | 驗證微信回調簽名 | 微信平台簽發，商戶持有公鑰 |
| API V3 Key | 解密回調通知體 | 商戶 |

### 檢查清單

- [ ] 回調入口是否在解密前先驗證平台簽名
- [ ] 驗籤使用的是平台公鑰/證書，而非商戶私鑰
- [ ] 是否按 `Wechatpay-Serial` 匹配對應平台證書（支持證書輪換）
- [ ] 驗籤失敗是否直接拒絕，不繼續處理

---

## 陷阱 #2: 未做防重放校驗

**場景**: 攻擊者截獲一份真實的支付成功回調，重複發送給系統

### 問題根因

合法的舊回調報文簽名仍然有效，僅靠驗籤無法防止重放。

### 錯誤示例

```java
// ❌ 錯誤: 驗籤通過就直接處理，不檢查是否重複
if (verifySignature(message, signature, platformKey)) {
    processPayment(decrypted);  // 同一筆單可能被處理多次
}
```

### 正確做法

```java
// ✅ 正確: 三層防重放
// 第 1 層: 時間戳窗口
long callbackTime = Long.parseLong(timestamp);
long now = Instant.now().getEpochSecond();
if (Math.abs(now - callbackTime) > 300) {  // 5 分鐘窗口
    return "{\"code\":\"FAIL\",\"message\":\"timestamp expired\"}";
}

// 第 2 層: 按 transaction_id 冪等
String transactionId = payData.get("transaction_id").asText();
if (paymentRecordRepository.existsByTransactionIdAndStatus(
        transactionId, "SUCCESS")) {
    log.info("重複通知，已處理: transactionId={}", transactionId);
    return "{\"code\":\"SUCCESS\"}";  // 返回成功，讓平台停止重試
}

// 第 3 層: 訂單狀態機冪等
TradeOrder order = orderRepository.findByOrderNumber(outTradeNo);
if (order.getPaymentStatus() == PaymentStatus.PAID) {
    log.info("訂單已支付，跳過: orderId={}", order.getId());
    return "{\"code\":\"SUCCESS\"}";
}
```

### 檢查清單

- [ ] 是否校驗回調時間戳窗口（建議 5 分鐘）
- [ ] 是否按 transaction_id 做冪等判重
- [ ] 是否檢查訂單當前狀態（防止已支付訂單被重複處理）
- [ ] 重複通知是否返回成功（讓平台停止重試）

---

## 陷阱 #3: 信任回調中的金額

**場景**: 直接使用回調報文中的金額作為入賬依據，未與本地訂單金額校驗

### 問題根因

即使驗籤通過，也應以本地訂單金額為準做一致性校驗，防止訂單錯配或極端情況下的金額不一致。

### 錯誤示例

```java
// ❌ 錯誤: 直接用回調金額入賬
int paidAmount = payData.get("amount").get("total").asInt();
order.setPaidAmount(paidAmount);  // 不校驗是否與下單金額一致
order.setStatus("PAID");
```

### 正確做法

```java
// ✅ 正確: 回調金額必須與本地訂單金額嚴格一致
int callbackAmountFen = payData.get("amount").get("total").asInt();
int expectedAmountFen = order.getTotalAmount()
    .multiply(BigDecimal.valueOf(100)).intValue();

if (callbackAmountFen != expectedAmountFen) {
    log.error("金額不一致: callback={}, expected={}, orderId={}",
        callbackAmountFen, expectedAmountFen, order.getId());
    // 標記異常，不入賬
    paymentRecord.setReconcileStatus("MISMATCHED");
    paymentRecord.setReconcileErrorMessage("金額不一致");
    return;
}
```

### 檢查清單

- [ ] 回調金額是否與本地訂單應付金額做了嚴格比對
- [ ] 金額比對的口徑是否與下單請求一致（同一個字段）
- [ ] 金額不一致時是否拒絕入賬並記錄異常
- [ ] 是否有封裝方法明確"微信支付金額口徑"（防止後續改動導致口徑分叉）

---

## 陷阱 #4: 回調與對賬走不同的校驗邏輯

**場景**: 回調鏈路有完整校驗，但"手動對賬"鏈路跳過了部分校驗

### 問題根因

對賬補單和回調處理本質上都是"確認支付成功"，如果走不同的校驗邏輯，容易在對賬鏈路留下安全缺口。

### 錯誤示例

```java
// ❌ 錯誤: 回調有完整校驗
public void handleCallback(JsonNode payData, TradeOrder order) {
    validateAmount(payData, order);
    validateMchId(payData, config);
    validateAppId(payData, config);
    processPayment(order, transactionId);
}

// ❌ 錯誤: 對賬直接補單，跳過校驗
public void reconcile(PaymentRecord record) {
    JsonNode queryResult = queryWechatOrder(outTradeNo);
    if ("SUCCESS".equals(tradeState)) {
        processPayment(order, transactionId);  // 沒有校驗金額/商戶號
    }
}
```

### 正確做法

```java
// ✅ 正確: 抽取統一校驗函數，回調和對賬都複用
public void validatePaymentResult(
    JsonNode payData, TradeOrder order, TenantConfig config) {
    // 1. out_trade_no 一致
    // 2. transaction_id 非空
    // 3. appid 一致
    // 4. mchid 一致
    // 5. 金額一致
    // 任何一項不通過都拋異常
}

// 回調鏈路
public void handleCallback(JsonNode payData, TradeOrder order, TenantConfig config) {
    validatePaymentResult(payData, order, config);
    processPayment(order, transactionId);
}

// 對賬鏈路
public void reconcile(PaymentRecord record) {
    JsonNode queryResult = queryWechatOrder(outTradeNo);
    validatePaymentResult(queryResult, order, config);  // 同一套校驗
    processPayment(order, transactionId);
}
```

### 檢查清單

- [ ] 回調和對賬是否複用同一套支付結果校驗邏輯
- [ ] 對賬補單是否也校驗了金額、商戶號、AppID
- [ ] "人工點擊對賬按鈕"本身是否不算支付成功依據
- [ ] 對賬是否只信任支付平台訂單查詢 API 的真實返回

---

## 陷阱 #5: 佔位/TODO 實現上線

**場景**: 支付查詢、對賬等關鍵邏輯使用佔位實現，但未被發現就上線了

### 錯誤示例

```java
// ❌ 錯誤: 佔位實現，返回假資料
private JsonNode queryWechatOrderStatus(PaymentRecord record) {
    // TODO: 接入微信支付訂單查詢 V3 API
    log.warn("微信訂單查詢 API 待實現: orderId={}", record.getOrderId());
    return objectMapper.createObjectNode()
        .put("trade_state", "NOTPAY")
        .put("trade_state_desc", "未支付(佔位)");
}
```

### 正確做法

```java
// ✅ 正確: 佔位實現必須明確失敗，不能返回看似正常的假資料
private JsonNode queryWechatOrderStatus(PaymentRecord record) {
    throw new UnsupportedOperationException(
        "微信訂單查詢 API 未實現，請先完成接入");
}
```

### 檢查清單

- [ ] 支付相關的 TODO/佔位實現是否會拋異常而非返回假資料
- [ ] 是否有日誌或監控能發現佔位邏輯被觸發
- [ ] 上線前是否檢查了支付鏈路中的所有 TODO

---

## 檢查清單（支付回調安全）

**驗籤與防偽**:
- [ ] 回調是否驗證了平台簽名
- [ ] 驗籤使用的是平台公鑰/證書（非商戶私鑰）
- [ ] 是否支持平台證書輪換（按 serial 匹配）

**防重放**:
- [ ] 是否校驗時間戳窗口
- [ ] 是否按 transaction_id 做冪等
- [ ] 是否檢查訂單狀態機

**業務校驗**:
- [ ] 金額是否與本地訂單嚴格一致
- [ ] out_trade_no 是否與本地訂單號一致
- [ ] appid / mchid 是否與租戶配置一致
- [ ] 回調與對賬是否複用同一套校驗

**實現完整性**:
- [ ] 支付鏈路是否有佔位/TODO 實現
- [ ] 佔位實現是否會明確失敗（而非返回假資料）

---

## 適用範圍

- 微信支付 API v3
- 支付寶開放平台
- Stripe Webhooks
- PayPal IPN/Webhooks
- 其他第三方支付/webhook 通知

---

## 規則溯源

```
> 📋 本回復遵循：`cc-payment-callback-safety` - [章節名]
```
