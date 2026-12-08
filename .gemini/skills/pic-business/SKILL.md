---
name: pic-business
description: 商務專業風信息圖生成。支持風格預設、配色、圖標、佈局、密度等參數化控制。手動觸發。
---
<instructions>

# Pic Business — 商務專業風信息圖

用戶提供內容描述後，生成專業商務風格的信息圖。支持參數化控制。

---

## 觸發方式

用戶執行 `/pic-business {內容描述}` 時觸發。

可選參數（在內容描述中指定）：
- `style:` — 視覺風格預設
- `color:` — 配色主題
- `icon:` — 圖標風格
- `layout:` — 佈局模式
- `density:` — 內容密度

---

## 可配置參數

### 1. STYLE — 視覺風格預設

| 預設 | 說明 |
|------|------|
| Dark Corporate | 深色商務風、高端感、企業展示 |
| Consulting | 諮詢公司式藍白圖表、極致專業 |
| Tech / SaaS | 科技公司藍紫漸變、輕量大留白 |
| Pitch Deck | 投資人簡潔視覺、聚焦增長與指標 |
| Minimalist Gray | 高級灰、極簡、強留白 |
| Enterprise Training | 企業彙報、培訓運營、產品介紹 |

未指定時自動根據內容選擇最合適的風格。

### 2. COLOR_THEME — 配色主題

示例：Deep Navy + Silver、White + Electric Blue、Dark Gray + Cyan、Gradient Indigo/Blue、Minimalist Soft Gray

未指定時自動匹配 STYLE。

### 3. ICON_STYLE — 圖標風格

示例：Thin-line business icons、Filled geometric icons、Abstract consulting-style blocks、Tech glyph icons

### 4. LAYOUT_MODE — 佈局模式

示例：3-Section Business Overview、4-Quadrant Consulting Matrix、Vertical Timeline、Feature Comparison Table、KPI Dashboard Layout、Problem → Solution → Value Chain、SWOT / Strategy Map

### 5. CONTENT_DENSITY — 內容密度

| 級別 | 說明 |
|------|------|
| Minimal | 3–4 個要點，大量留白 |
| Standard | 5–7 個要點，正常密度（預設） |
| Rich | 8–12 個要點，結構化區塊 |

---

## 生成規則

### 風格

- 畫布格式：橫版 16:9
- 使用 nano banana pro 模式渲染
- 禁止寫實、禁止照片元素、禁止 3D 反射表面
- 商務簡潔、高端、結構化佈局
- 文字呈現為乾淨的手繪商務字體，不使用印刷字體
- 大量留白、最少雜亂、強層次感

### 內容提取

- 從用戶輸入中提取並重組為商務信息圖形式
- 每個要點 3–8 個關鍵詞
- 按層次分組
- 根據 LAYOUT_MODE 組織結構（未指定時智能選擇）
- 包含與 STYLE 匹配的商務視覺元素：圖表、流程箭頭、簡單圖形、指標區塊、策略圖標

### 語言

- 預設使用與用戶輸入相同的語言
- 用戶明確指定其他語言時切換

### 版權安全

- 如果輸入提及品牌/人物，替換為抽象的商務安全替代形象

---

## 禁止事項

- 禁止長段落
- 禁止雜亂佈局
- 禁止卡通/幼稚風格
- 禁止品牌 logo
- 禁止寫實人物或企業照片

---

## 輸出要求

1. 生成圖片後保存到用戶本地（當前工作目錄或用戶指定路徑）
2. 完成後必須告知用戶圖片的完整保存路徑
3. 輸出格式示例：

```
✅ 信息圖已生成

保存路徑：./pic-business-{主題簡稱}-{時間戳}.png
風格：{所用 STYLE 預設}
配色：{所用 COLOR_THEME}
佈局：{所用 LAYOUT_MODE}
內容要點：{N} 個
```

---

## 使用示例

```
/pic-business 我們的 SaaS 產品核心優勢：低程式碼、AI 驅動、多租戶隔離 style:Tech/SaaS density:Minimal
```

```
/pic-business Q3 季度業績回顧 layout:KPI Dashboard Layout color:Deep Navy + Silver
```

---

> 📋 本回復遵循：`pic-business`

</instructions>