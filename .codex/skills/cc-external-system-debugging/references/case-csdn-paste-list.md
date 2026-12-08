# Case: CSDN paste 列表 bug — HTML→MD 轉換丟 start 屬性

> 來源:`wx-doc-public` 項目「AI 生成多平台文章」複製到 CSDN 後列表顯示異常(2026-06)

---

## 現象

複製 AI 生成的多平台文章到 CSDN 後,「常見誤區」小節的 4 個有序列表項:

- 每項獨立成 `<ol>`,**全部顯示 "1."**(而不是 1/2/3/4)
- 項之間**間距異常巨大**

微信、51cto 顯示正常。

---

## 黑盒類型

**第三方編輯器** — CSDN 富文本編輯器底層是 Markdown 編輯器,粘貼 HTML 會觸發 HTML→MD 轉換。

---

## 錯誤調試路徑(3 輪才定位根因)

| 輪次 | 假設 | 錯在哪 |
|------|------|--------|
| 1 | 主題渲染輸出 `<p>1. xxx</p>` 文本偽列表 → 寫"合併 p 段落"函數 | 後端早已渲染為真 `<ol>`,函數完全 no-op |
| 2 | 後端為每個 paragraph 輸出獨立 ol → 寫"合併相鄰 ol"函數 | ol 之間隔著 `<p>` 解釋段落,`nextElementSibling` 不命中,還是 no-op |
| 3 | **讓用戶在 Console 打印實際 HTML 結構** | 3 分鐘定位:start 連續但被 p 隔開 → 正確修復 |

---

## 真實根因(第 3 輪資料揭示)

後端結構正常,但與 CSDN 編輯器特性不相容:

1. AI 生成文章時,把"常見誤區"的 4 個項作為 4 個獨立 paragraph 輸出
2. 後端 `theme_render_list.go` 把每個 paragraph 單獨走 `processMarkdown`,渲染為:

```html
<ol><li>項1</li></ol>
<p>項1的解釋</p>
<ol start="2"><li>項2</li></ol>
<p>項2的解釋</p>
<ol start="3"><li>項3</li></ol>
<p>項3的解釋</p>
<ol start="4"><li>項4</li></ol>
<p>項4的解釋</p>
```

3. 4 個獨立 ol,通過 `start` 屬性接力編號
4. **微信**:保留 start 屬性 → 4 個 ol 視覺上像連續編號 → 用戶以為正常
5. **CSDN**:底層是 Markdown 編輯器,HTML→MD 轉換時**丟棄 start 屬性** → 4 個 ol 全回退 start=1 → 4 個 "1.",每個 ol 的預設 margin 累積 → 巨大間距

---

## 修復方案

`web/frontend/src/composables/result/useResultCopy.js` 的 `copyToClipboard` 在寫入剪貼板前,加一步 `mergeAdjacentLists(doc)`:

- **ol 類型**:跳過中間的 `<p>` 段落,**start 數字必須連續才合併**(1→2→3→4 才合)
- 中間被跳過的 `<p>` 用 `appendChild` 移到前一個 `<li>` 內部,作為該項的詳細說明
- **ul 類型**:嚴格相鄰才合併(無 start 可驗證,保守處理)
- 用 **DOM 節點搬移 + TreeWalker**,不用 `innerHTML`(避開 XSS 風險 + hook 告警)

合併後 CSDN 收到一個真正的 4 項 `<ol>`,不再被 start 丟失影響。

---

## 教訓

1. **程式碼沒說謊**:後端 ol 的 start 確實連續,前端 HTML 結構也對
2. **黑盒系統的行為不在程式碼裡**:CSDN HTML→MD 轉換的"丟 start 屬性"是未文件化行為
3. **第 1 步就該抓資料**:第 3 輪才用 `el.outerHTML` 抓 DOM 結構,前 2 輪在憑推理寫無效修復
4. **跨平台差異是強信號**:微信正常 vs CSDN 異常 → 第一反應應是"CSDN 處理流程必然不同",而不是"前端程式碼有 bug"
5. **資料採集模板**:瀏覽器粘貼/編輯器渲染 → 優先抓 outerHTML 對比

---

## 相關 skill

- [SKILL.md](../SKILL.md) — 總方法論
- 同類案例可參考 `case-browser-paste-format.md`
