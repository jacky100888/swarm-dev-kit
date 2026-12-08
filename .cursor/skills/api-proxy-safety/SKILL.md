---
name: api-proxy-safety
description: 網關/代理/WAF/CDN 中間件的安全關鍵詞匹配實現規範，防止純子串匹配誤判正常響應內容中的技術術語（如 Cloudflare、502、error）
version: v1.0
paths:
  - "**/*proxy*"
  - "**/*gateway*"
  - "**/*waf*"
  - "**/*middleware*"
  - "**/*interceptor*"
  - "**/*filter*"
  - "**/*openapi*"
  - "**/*nginx*"
  - "**/*openresty*"
  - "**/*rewrite*"
  - "**/*redirect*"
  - "**/*security*"
---

# API 代理安全關鍵詞匹配規範

> 網關/WAF/CDN 中間件實現關鍵詞匹配時，避免純子串匹配導致正常響應內容被誤判。

---

## 核心問題

### 純子串匹配的誤判

```go
// ❌ 誤判：純子串匹配，長正文中的正常用詞也會命中
var pseudoSuccessPatterns = []string{
    "cloudflare",
    "502 bad gateway",
    "bad gateway",
    "reconnecting",
    "upstream error",
}
```

當業務響應正文包含這些關鍵詞的**字面值**（如文章主題就是 "Cloudflare"），純子串匹配會觸發誤判，導致：
- 正常響應被當作偽成功錯誤
- 觸發站點切換 / 上游降級
- 錯誤標記模型/節點不可用

**關鍵事實**：關鍵詞出現在長正文中 ≠ 響應存在問題。

---

## 解決方案：強/弱特徵拆分 + 分層判定

將關鍵詞按風險特徵拆分為兩組，並配合 HTTP 元資料做分層判定：

### 分層判定原則（推薦）

使用正文關鍵詞匹配前，先通過 HTTP 元資料排除絕大多數正常響應：

| 判定層 | 檢查項 | 優先級 |
|--------|--------|--------|
| 1. HTTP status | `2xx`=正常, `5xx`/`429`/某些`403`=錯誤 | 最高 |
| 2. Content-Type | `text/event-stream` 保持流式處理, `application/json` 檢查 schema | ↑ |
| 3. 響應 schema / 錯誤字段 | JSON 中 `error.code` / `error.message` / `success:false` 等 | ↑ |
| 4. 正文關鍵詞匹配 | 強/弱特徵，僅作為**啟發式證據**，不作為唯一事實 | 最低 |

> **正文關鍵詞只是啟發式證據**：正常用戶內容可能包含技術術語字面值（如 Cloudflare、502、bad gateway），關鍵詞命中不必然等於響應錯誤，必須結合 status/schema 做綜合判斷。

### 強特徵（任何長度命中）

完整錯誤語句或 HTML 錯誤頁特徵。**這些模式極長且內容特殊，正常用戶內容中幾乎不可能出現**，可任意長度命中：

| 特徵 | 說明 |
|------|------|
| `exceeded retry limit, last status: 429 too many requests` | 完整 429 錯誤句 |
| `must be enabled in your dashboard first` | 完整儀表盤引導句 |
| `unexpected status 502 bad gateway: error code: 502` | 完整 502 錯誤句（含 UUID） |
| `<html` / `<title>5` / `cf-ray:` | HTML 錯誤頁特徵 |

```go
var pseudoSuccessChatStrongPatterns = []string{
    "exceeded retry limit, last status: 429 too many requests",
    "must be enabled in your dashboard first",
    "unexpected status 502 bad gateway: error code: 502",
    "reconnecting...",
    "<html",
    "<title>5",
    "cf-ray:",
}
```

### 弱特徵（僅 ≤512 字節內容命中）

單詞級或短語級關鍵詞。**極短內容（≤512 字節）中命中才判為錯誤**，避免長正文中技術術語誤判：

| 特徵 | 說明 |
|------|------|
| `429 too many requests` | 短版 429 |
| `502 bad gateway` / `bad gateway` | 短版 502 |
| `upstream error` / `upstream connect error` | 上游錯誤 |
| `just a moment` | CDN 挑戰 |
| `cloudflare` | CDN 品牌名 |
| `must be enabled in your dashboard first` | 短版引導句 |

```go
var pseudoSuccessChatWeakPatterns = []string{
    "429 too many requests",
    "502 bad gateway",
    "bad gateway",
    "upstream error",
    "upstream connect error",
    "just a moment",
    "cloudflare",
    "must be enabled in your dashboard first",
}
```

### 判定邏輯

```go
func containsPseudoSuccessInChatResponse(content string) bool {
    // 先檢查 HTTP status 和響應 schema（應有上層調用保證）
    // 正文關鍵詞僅作為啟發式證據

    // 強特徵：任何長度命中
    for _, p := range pseudoSuccessChatStrongPatterns {
        if strings.Contains(strings.ToLower(content), p) {
            return true
        }
    }
    // 弱特徵：僅 ≤512 字節命中
    if len(content) > 512 {
        return false
    }
    low := strings.ToLower(content)
    for _, p := range pseudoSuccessChatWeakPatterns {
        if strings.Contains(low, p) {
            return true
        }
    }
    return false
}
```

---

## 不同場景的匹配策略

| 場景 | 策略 | 原因 |
|------|------|------|
| **聊天響應正文**（長文本） | 強特徵任意長度 + 弱特徵僅 ≤512 字節命中 | 正文可能包含技術術語字面值 |
| **錯誤消息**（短文本） | 全量匹配，無需長度限制 | error message 本身很短，且不含正常用戶內容 |
| **流式響應片段**（分塊） | 參考 HTTP streaming 分類目標實現 | 等待完整塊再匹配，或按內容格式切割後匹配 |

---

## 隱含缺陷判定

實現關鍵詞匹配時，用以下問題自檢：

- [ ] 匹配的關鍵詞在正常用戶內容中**是否可能出現**？
- [ ] 如果出現，是否按**正文長度**做了分級？
- [ ] 同樣關鍵詞出現在短錯誤消息 vs 長正常文章裡，判定邏輯是否不同？
- [ ] 是否有回歸測試覆蓋**長正文誤判**場景？

**自測案例**：

| 內容 | 長度 | 正確判定 | 說明 |
|------|------|---------|------|
| `"exceeded retry limit, last status: 429 too many requests"` | 短 | 錯誤 | 強特徵命中 |
| `"Cloudflare（文章主題）..."` + 4657 字正文 | 長 | 正常 | 弱特徵+超長→不命中 |
| `"502 Bad Gateway"`（純錯誤） | 短 | 錯誤 | 弱特徵+短→命中 |
| `"502 Bad Gateway: 配置 Nginx 反向代理時..."` + 完整博客 | 長 | 正常 | 弱特徵+超長→不命中，無強特徵 |

---

## 與相關 skill 的邊界

| skill | 關係 |
|-------|------|
| `external-system-debugging` | 本 skill 的**上游**：面對 CDN/WAF 網關行為異常時，先走外部系統方法論抓真實資料，再回來看匹配邏輯實現是否正確 |
| `api-design-safety` | 本 skill 聚焦**代理中間件的安全匹配實現**，而非 API 本身的設計規範 |
| `ops-safety` | 本 skill 不涉及運維操作安全、危險命令等 |

---

## 規則溯源

```
> 📋 本回復遵循：`api-proxy-safety` - [章節]
```
