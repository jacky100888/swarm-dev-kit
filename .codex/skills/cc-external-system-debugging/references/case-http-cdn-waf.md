# Case: HTTP CDN/WAF 攔截 — body 空 + headers 極簡

> 來源:從 `claude-code-defensive.md`「HTTP 錯誤診斷」段落遷移並擴展

---

## 現象

調用第三方 HTTP API,出現以下症狀組合:

- 狀態碼 4xx/5xx,但 **response body 為空**
- response headers **極簡**(缺少目標 API 應有的標準 headers,如 `X-Request-Id`、`X-RateLimit-*` 等)
- 狀態碼可能是 403 / 503 / 451 / 502,而非業務正常錯誤碼

---

## 黑盒類型

**網路中間層** — CDN(Cloudflare/AWS CloudFront/阿里雲 CDN)、WAF(ModSecurity/Cloudflare WAF/騰訊雲 T-Sec)、反向代理(Nginx/Envoy)。

---

## 優先懷疑順序

| 優先級 | 假設 | 驗證方法 |
|------|------|--------|
| **1**(最優先) | CDN/WAF 攔截 | 看 `Server` / `Via` headers;空 body + 極簡 headers 強信號 |
| 2 | HTTP 客戶端相容性(TLS/HTTP2/UA) | 換 `curl -v` 看是否同樣異常;比對 UA |
| 3 | API 真實業務錯誤 | 當且僅當前兩條排除後 |

❌ **不要先懷疑 API 本身的業務錯誤** — 業務錯誤一般會有 JSON body 和標準 headers。

---

## 關鍵診斷方法

### 1. 同一 API 比對 GET vs POST

如果 GET 請求正常返回(有 body、headers 完整),POST 同樣路徑異常 → **HTTP 客戶端相容性問題**(常見:Apache HttpClient 舊版與 HTTP/2 不相容、某些 SDK 預設禁用 keep-alive 觸發 WAF 速率限制等)。

### 2. 用 curl -v 復現

```bash
curl -v \
  -H "User-Agent: <你程式碼裡實際的 UA>" \
  -X POST "https://api.example.com/endpoint" \
  -d '{"key":"value"}'
```

觀察:
- TLS 握手是否成功
- 是否經過 Cloudflare / Akamai 等中間節點(看 `Server: cloudflare`、`Via:`)
- response headers 與你程式碼看到的是否一致

### 3. 查 Server / Via headers

| Header 值 | 含義 |
|---------|------|
| `Server: cloudflare` | Cloudflare CDN/WAF |
| `Server: AmazonS3` 或 `AmazonCloudFront` | AWS |
| `Via: 1.1 google` | Google Cloud Load Balancer |
| `X-Cache: HIT/MISS` | 經過 CDN |
| `cf-ray: ...` | Cloudflare 標識 |

如果存在以上任一,基本可確認請求被中間層處理過,**業務錯誤的概率很低**。

---

## 常見根因

1. **WAF 速率限制**:UA 缺失/異常被識別為爬蟲
2. **WAF body 規則**:請求 body 含 SQL 注入特徵字符被攔截
3. **HTTP/2 相容性**:舊版 SDK 強制 HTTP/1.1 被 CDN 降級失敗
4. **TLS 版本**:舊版 SDK 僅支持 TLS 1.0/1.1 被現代 CDN 拒絕
5. **地理位置封禁**:服務器 IP 段被 WAF GeoIP 黑名單

---

## 教訓

1. **空 body + 極簡 headers 是 CDN/WAF 攔截的指紋** — 不是 API 業務錯誤
2. **GET 正常 POST 異常** → HTTP 客戶端相容性
3. **優先看中間層**:`Server`、`Via`、`cf-ray` headers
4. **永遠先用 curl -v 復現**,不要只在程式碼層猜

---

## 相關 skill

- [SKILL.md](../SKILL.md) — 總方法論
- `cc-api-design-safety` — 自己設計 API 時的 headers 規範(對比視角)
