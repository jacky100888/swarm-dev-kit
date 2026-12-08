# Template: 瀏覽器粘貼行為差異(佔位框架)

> 這是一個**模板文件**(template),不是已發生的案例(case)。踩到具體坑後請按下方結構填入,並改名為 `case-{system}-{symptom}.md`。

---

## 何時啟用本模板

調試涉及**瀏覽器粘貼行為**的 bug 時,先用本模板的「資料採集模板」抓資料,再決定填什麼內容到「待補充章節」。

---

## 待觀察方向

| 方向 | 典型差異點 |
|------|---------|
| Chrome vs Safari vs Firefox 的 Clipboard API | `navigator.clipboard.read()` 支持的 mime type 不同 |
| 富文本編輯器對 HTML mime 的處理 | 有的優先 text/plain,有的優先 text/html |
| 移動端瀏覽器 webview 行為 | iOS WKWebView 對粘貼的 HTML sanitize 行為 |
| `paste` 事件的 ClipboardData 與 Clipboard API 差異 | 非同步 vs 同步,可訪問的內容類型不同 |
| 操作系統級剪貼板 mime 優先級 | macOS `pbpaste -Prefer html` vs Linux `xclip -selection clipboard -t text/html` |

---

## 資料採集模板(預填,可直接給用戶複製)

調試粘貼問題時,**第一步**讓用戶在目標瀏覽器 Console 執行:

```javascript
const items = await navigator.clipboard.read();
for (const item of items) {
  console.log('mime types:', item.types);
  for (const type of item.types) {
    const blob = await item.getType(type);
    const text = await blob.text();
    console.log(`[${type}]\n`, text);
  }
}
```

或者在 paste 事件裡:

```javascript
element.addEventListener('paste', (e) => {
  for (const type of e.clipboardData.types) {
    console.log(`[${type}]`, e.clipboardData.getData(type));
  }
});
```

---

## 待補充章節(踩坑後填寫,完成後改名為 case-*)

- 現象
- 黑盒類型
- 錯誤調試路徑(輪次表)
- 真實根因
- 修復方案
- 教訓

參考 `case-csdn-paste-list.md` 的完整結構。

---

## 相關 skill

- [SKILL.md](../SKILL.md) — 總方法論
