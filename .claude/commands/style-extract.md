---
description: 從程式碼或設計圖提取樣式變量
allowed-tools: Read, Grep, Glob
---

從 Vue 組件或設計圖中提取樣式規範。

## 輸入

「$ARGUMENTS」

**支持的輸入類型**：
| 輸入 | 示例 | 說明 |
|------|------|------|
| 目錄 | `web/src` | 掃描所有樣式文件 |
| 文件 | `Card.vue` | 分析單個組件 |
| 圖片 | `design.png` | 識別設計稿樣式 |
| 空 | | 預設掃描 `web/src` |

---

## 模式 A：程式碼提取（目錄/文件）

### A1. 掃描樣式文件

查找以下文件：
- `*.vue` 中的 `<style>` 塊
- `*.css` / `*.scss` 文件
- Element Plus 主題變量覆蓋

### A2. 提取變量

| 類別 | 提取內容 |
|------|---------|
| 顏色 | `--el-color-*`、自定義顏色變量 |
| 字體 | `font-size`、`font-family`、`font-weight` |
| 間距 | `padding`、`margin`、`gap` 常用值 |
| 圓角 | `border-radius` 常用值 |
| 陰影 | `box-shadow` 定義 |

### A3. 輸出 JSON

```json
{
  "source": "程式碼提取",
  "path": "[掃描路徑]",
  "colors": {
    "primary": "#409EFF",
    "success": "#67C23A",
    "warning": "#E6A23C",
    "danger": "#F56C6C"
  },
  "typography": {
    "font_family": "Helvetica Neue, PingFang SC, ...",
    "font_sizes": ["12px", "14px", "16px", "18px"]
  },
  "spacing": ["4px", "8px", "12px", "16px", "24px"],
  "border_radius": {
    "small": "2px",
    "base": "4px",
    "large": "8px"
  }
}
```

### A4. 差異分析

與 `frontend-style.md` 規範對比，列出不一致的地方。

---

## 模式 B：圖片識別（設計稿/截圖）

### B1. 讀取圖片

使用 Read 工具讀取圖片文件，進行視覺分析。

### B2. 識別樣式

從圖片中識別：
- **顏色**：主色、輔助色、背景色、文字色
- **字體**：標題字號、正文字號、字重
- **間距**：元素間距、內邊距規律
- **圓角**：按鈕、卡片、輸入框的圓角
- **陰影**：卡片陰影、彈窗陰影

### B3. 輸出 CSS 變量

```css
:root {
  /* 從設計圖識別 - [圖片文件名] */

  /* 顏色 */
  --color-primary: #409EFF;
  --color-secondary: #909399;
  --color-text: #303133;
  --color-text-secondary: #606266;
  --color-background: #F5F7FA;

  /* 字體 */
  --font-size-title: 18px;
  --font-size-body: 14px;
  --font-size-small: 12px;

  /* 間距 */
  --spacing-xs: 4px;
  --spacing-sm: 8px;
  --spacing-md: 16px;
  --spacing-lg: 24px;

  /* 圓角 */
  --radius-sm: 2px;
  --radius-base: 4px;
  --radius-lg: 8px;

  /* 陰影 */
  --shadow-card: 0 2px 12px rgba(0, 0, 0, 0.1);
}
```

### B4. 使用建議

給出如何將識別的樣式應用到項目中的建議。

---

## 輸出

無論哪種模式，最終輸出：
1. 提取的樣式變量（JSON 或 CSS 格式）
2. 與現有規範的差異分析
3. 統一建議
