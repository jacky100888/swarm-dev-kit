# 第三方 API HTTP 客戶端選型

> 調用微信、支付寶等國內平台 API 時的 HTTP 客戶端相容性問題與解決方案

---

## 問題背景

Spring Boot 的 `RestTemplate` 預設使用 `HttpURLConnection` 作為底層 HTTP 客戶端。該客戶端在發送 POST 請求時，與部分國內平台（微信、支付寶等）的 CDN/WAF 層存在相容性問題，已知會觸發 HTTP 412（Precondition Failed）或 403。

**典型表現**：
- GET 請求正常（如 `code2Session`、`getAccessToken`）
- POST 請求返回 412/403，body 為空，Content-Length: 0
- Response headers 極簡（只有 `Connection: keep-alive` + `Content-Length: 0`），缺少目標 API 的標準 headers

**根因**：`HttpURLConnection` 在 HTTPS POST 場景下的請求頭、連接複用、chunked encoding 等行為與某些 CDN 的預期不一致，被 CDN 層直接攔截。

---

## 推薦方案

### 方案一：java.net.http.HttpClient（JDK 11+，推薦）

```java
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

HttpClient httpClient = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(5))
        .build();

HttpRequest request = HttpRequest.newBuilder()
        .uri(URI.create(url))
        .timeout(Duration.ofSeconds(5))
        .header("Content-Type", "application/json")
        .header("Accept", "application/json")
        .POST(HttpRequest.BodyPublishers.ofString(jsonBody))
        .build();

HttpResponse<String> response = httpClient.send(
        request, HttpResponse.BodyHandlers.ofString());

int statusCode = response.statusCode();
String body = response.body();
```

### 方案二：RestTemplate + Apache HttpClient

```xml
<dependency>
    <groupId>org.apache.httpcomponents.client5</groupId>
    <artifactId>httpclient5</artifactId>
</dependency>
```

```java
@Bean
public RestTemplate restTemplate() {
    return new RestTemplateBuilder()
            .requestFactory(() -> new HttpComponentsClientHttpRequestFactory())
            .build();
}
```

---

## 診斷方法

當第三方 API 調用失敗時，按以下順序排查：

1. **檢查 response body 和 headers**：如果 body 為空且 headers 極簡，大概率是 CDN/WAF 層攔截，不是 API 本身的錯誤
2. **對比 GET 和 POST**：同一 API 的 GET 正常但 POST 異常 → HTTP 客戶端相容性問題
3. **檢查 HTTP 客戶端**：確認是否使用了 `HttpURLConnection`（RestTemplate 預設）
4. **換客戶端驗證**：切換到 `java.net.http.HttpClient` 或 Apache HttpClient 後重試

---

## 已知受影響的 API

| 平台 | 接口 | 方法 | 現象 |
|------|------|------|------|
| 微信 | `phonenumber.getPhoneNumber` | POST | 412 + 空 body |
| 微信 | 其他需要 POST 的服務端 API | POST | 可能觸發 412/403 |

> 注：GET 類接口（如 `code2Session`、`getAccessToken`）不受影響。
