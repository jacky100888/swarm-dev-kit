# 案例：OpenResty 代理關鍵詞子串匹配誤判正常文章內容

> 關鍵詞：代理網關、關鍵詞過濾、純子串匹配、強/弱特徵拆分、長正文誤判

---

## 問題

正常的長文章大綱響應（4657 字節 JSON，文章主題是 "OpenResty + Cloudflare 防禦"）被代理判定為「偽成功錯誤內容」，命中關鍵詞後觸發站點切換 + 模型標記不可用。

## 根因

`detectPseudoSuccessUpstreamErrorInChatResponse` 調用 `containsPseudoSuccessUpstreamErrorValue`，對 `message.content` 做純子串匹配。其中 `pseudoSuccessGatewayErrorPatterns` 包含 `"cloudflare"`、`"502 bad gateway"`、`"bad gateway"` 等高頻詞，沒有長度或上下文限制。

本次響應正文裡包含 `"Cloudflare"` 字面值（文章主題就是它），被關鍵詞命中誤判。

## 修復方案

將關鍵詞拆為兩組：

| 類型 | 特徵 | 判定規則 |
|------|------|---------|
| 強特徵 | 完整錯誤句/HTML 錯誤頁（如 `<html`、`cf-ray:`） | 任何長度命中 |
| 弱特徵 | 單詞/短語級（如 `cloudflare`、`bad gateway`） | 僅 ≤512 字節內容命中 |

## 通用教訓

1. **純子串匹配的關鍵詞黑名單在長正文中必然誤判**，必須要有長度或上下文限制
2. **技術術語（Cloudflare、502、bad gateway）作為正常文章主題時必然出現**，不能當錯誤特徵
3. **短錯誤消息和長正文應使用不同的匹配策略**
4. 修復後必須加回歸測試：長正文含關鍵詞不誤判 + 短錯誤消息仍能命中

## 參考

- `~/.agents/skills/cc-api-proxy-safety/SKILL.md` — 關鍵詞匹配通用規範
- `external-system-debugging/SKILL.md` — 資料採集方法論
