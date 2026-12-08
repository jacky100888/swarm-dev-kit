---
name: external-system-debugging
description: 涉及瀏覽器、編輯器、CDN/WAF、IM 平台、操作系統剪貼板、第三方 SaaS 等"外部黑盒系統"的程式碼編寫或 bug 調試時觸發。強制先抓真實環境資料再推理,避免連續 2 輪"憑程式碼推理"的修復 no-op。關鍵詞:粘貼/複製異常、跨平台顯示不一致、第三方 API 怪結果、CDN/WAF 攔截、本地復現失敗、HTML→MD 轉換丟屬性。
---

# 外部黑盒系統調試方法論

> "程式碼沒說謊,但黑盒系統的行為不在程式碼裡。"

涉及程式碼以外的環境(瀏覽器、編輯器、CDN、IM 平台、第三方 API),編碼和調試都必須**先抓真實資料,再做推理**。

---

## 何時觸發

**寫程式碼場景**
- 輸出會被第三方平台消費的內容(HTML 推送到 CSDN/微信/Notion/釘釘/飛書)
- 集成瀏覽器/操作系統 API(Clipboard / Drag-Drop / File System)
- 調用經過 CDN/WAF/反代的第三方 HTTP API
- 在 IM / 富文本編輯器中渲染內容

**調試場景**
- 跨瀏覽器/跨設備/跨終端表現不一致
- 粘貼/複製行為異常
- 第三方 API 返回怪結果(body 空、headers 不全、200 但 error)
- 本地復現失敗但線上有問題
- **連續 2 輪"憑程式碼推理"的修復都 no-op**(最強信號)

---

## 黑盒判定清單

| 維度 | 不是黑盒 | 是黑盒(觸發本 skill)|
|------|---------|------------------|
| 控制權 | 自己寫的程式碼 | 第三方/平台/瀏覽器實現 |
| 文件完備性 | 有完整 API 文件 | 文件不全或有未文件化行為 |
| 可調試性 | 能加日誌、斷點 | 只能從外部觀察輸入輸出 |
| 行為可預測 | 給定輸入必然得到給定輸出 | 同一輸入在不同環境表現不同 |

滿足任意 2 項 → 走本 skill 方法論。

---

## 資料採集模板(核心)

不同黑盒類型,**第一步該讓用戶抓什麼**:

| 黑盒類型 | 優先採集 | 工具/方法 |
|---------|---------|---------|
| 瀏覽器粘貼/複製 | 實際剪貼板 HTML | `navigator.clipboard.read()` 列出所有 mime + 打印 outerHTML |
| 第三方編輯器渲染 | 粘貼前 vs 粘貼後 DOM | DevTools Elements 拷 outerHTML 做 diff |
| 跨瀏覽器渲染 | 真機截圖 + DOM 結構 | 真機/BrowserStack;不僅看效果,要拷 DOM |
| HTTP 第三方 API | 完整 request/response | `curl -v` / Charles / mitmproxy;比對 GET vs POST |
| CDN/WAF 攔截 | 中間節點信息 | `curl -I` 看 `Server` / `Via` 頭;空 body + 極簡 headers 強信號 |
| IM 平台(微信/釘釘/飛書) | 發送+接收兩端實際渲染 | 必須真機截圖;不能只看發送端 |
| 操作系統剪貼板 | 所有可用 mime type | `navigator.clipboard.read()` / macOS `pbpaste -Prefer html` |
| 移動端 webview | UA + 實際加載的 CSS/JS | Chrome DevTools 遠程調試 |

⚠️ **抓資料必須保留原始格式**:HTML 用 outerHTML 而非 innerText,JSON 用原始字節,二進制用 hexdump。

---

## 調試決策流

```
Bug 現象 → 涉及外部黑盒?
  ├─ 是 → 資料採集模板 → 基於資料做假設 → 單變量驗證 → 修復 → 追加到 references/
  └─ 否 → 走通用 systematic-debugging
```

**關鍵節點**:
1. **不要跳過資料採集**:用戶描述的現象可能不準確,真實資料才是事實
2. **假設必須基於資料**:每個假設都要能引用具體的抓取結果,不能"我以為"
3. **單變量驗證**:一次只改一個變量,驗證假設
4. **修復後必須沉澱**:追加新案例到 `references/case-{name}.md`

---

## 反模式警示(鐵律)

| ❌ 反模式 | ✅ 正確做法 |
|---------|----------|
| "我以為瀏覽器會保留 X 屬性" | "實測這個瀏覽器對 X 屬性的行為:[抓出來的資料]" |
| 連續 2 輪"憑程式碼推理"修復都 no-op,第 3 輪繼續推理 | 第 3 輪**必須停下**,讓用戶輸出真實資料 |
| 用 try-catch / 全域 polyfill 兜底掩蓋未理解的行為 | 先理解黑盒實際行為,再決定該不該兜底 |
| 多個變量同時改嘗試碰運氣 | 單變量驗證,有據可循 |
| 修好就完,案例只在腦裡 | 追加 `references/case-{name}.md`,標題含系統名+症狀 |
| 憑"主流編輯器/瀏覽器應該都支持 X" | 列出實測過的版本,未測試的標 unknown |

---

## 與其他 skill 的邊界

| skill | 何時用 | 與本 skill 關係 |
|------|------|-------------|
| `superpowers:systematic-debugging` | 通用 bug 調試 | 上游通用方法論;本 skill 在其之上加"先抓資料"硬規則 |
| `api-design-safety` | 自己設計 API 時 | 主動設計;本 skill 是被動適配第三方 |

---

## 案例庫

修復後追加新案例到 `references/`,**命名約定**:

| 前綴 | 用途 | 何時用 |
|------|------|------|
| `case-{system}-{symptom}.md` | **真實案例**:已發生過,含具體根因/修復/教訓 | 踩過的坑沉澱 |
| `template-{system}-{symptom}.md` | **佔位框架**:未來該類系統遇到 bug 時填入的模板 | 預留方向、採集模板預填 |

template- 文件踩坑填完後請改名為 `case-`,保持語義清晰。

**當前已有**:

- [CSDN paste 列表 bug](references/case-csdn-paste-list.md) — HTML→MD 丟 start 屬性導致 4 個 "1." 和巨大間距
- [HTTP CDN/WAF 攔截](references/case-http-cdn-waf.md) — body 空 + headers 極簡,GET 正常 POST 異常
- [代理關鍵詞子串匹配誤判](references/case-proxy-keyword-misjudge.md) — 正常長文章含 Cloudflare 關鍵詞被代理誤判為偽成功錯誤,強/弱特徵拆分修復
- [瀏覽器粘貼行為差異(template)](references/template-browser-paste-format.md) — 待補充

---

## 規則溯源

```
> 📋 本回復遵循:`external-system-debugging` - [章節]
```
