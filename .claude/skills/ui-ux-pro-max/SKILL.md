---
name: ui-ux-pro-max
description: 專業級 UI/UX 設計規範，需要高質量介面設計時手動觸發或描述"設計感/專業UI"時自動觸發。覆蓋視覺層次、配色體系、排版節奏、互動微動效、響應式適配等。日常前端開發由 frontend-dev skill + frontend-design 外掛覆蓋。
version: v1.1
---

# UI/UX Pro Max — 專業級介面設計規範

> 目標：生成有設計感、可直接交付的前端介面，告別 AI 模板風。

---

## 設計哲學

```
剋制 > 堆砌          — 少即是多，每個元素都有存在理由
層次 > 裝飾          — 用空間和對比建立信息層次，而非邊框和分割線
一致 > 創意          — 系統化的設計語言優於零散的創意點綴
功能 > 形式          — 美觀服務於可用性，永遠不反過來
```

---

## 反 AI 風格清單

### 嚴格禁止

| 類別 | 禁止項 |
|------|--------|
| 配色 | 藍紫霓虹漸變、大面積線性漸變背景、熒光色強調 |
| 效果 | 玻璃擬態(glassmorphism)、發光描邊、霓虹陰影、粒子背景 |
| 佈局 | 居中大卡片+圓角過度、無限堆疊的 card-in-card |
| 裝飾 | 無意義幾何圖形、裝飾性網格線、浮動氣泡 |
| 圖標 | 純裝飾性 emoji、圖標代替文字說明 |
| 文案 | "Powered by AI"、營銷式誇張用語 |

### 識別 AI 模板風的信號

- 所有卡片等寬等高、間距完全一致 → 缺乏視覺節奏
- 主色只有一個藍/紫 → 缺乏色彩層次
- 陰影千篇一律 `shadow-lg` → 沒有深度層次
- 按鈕全是漸變填充 → 缺乏操作層級

---

## 配色體系

### 構建方法

```
1. 確定品牌主色（1 個）
2. 派生 5 級明暗梯度（50/100/300/500/700）
3. 選擇 1 個功能強調色（CTA / 重要操作）
4. 語義色：success/warning/error/info 各 1 個
5. 中性色：gray 7 級梯度（50~900）
```

### CSS 變量模板

```css
:root {
  /* 主色梯度 */
  --color-primary-50: #f0f7ff;
  --color-primary-100: #e0efff;
  --color-primary-300: #7cb8ff;
  --color-primary-500: #2b7de9;   /* 主色 */
  --color-primary-700: #1a56a8;

  /* 中性色 */
  --color-gray-50: #fafafa;
  --color-gray-100: #f5f5f5;
  --color-gray-200: #e8e8e8;
  --color-gray-300: #d4d4d4;
  --color-gray-500: #737373;
  --color-gray-700: #404040;
  --color-gray-900: #171717;

  /* 語義色 */
  --color-success: #22c55e;
  --color-warning: #f59e0b;
  --color-error: #ef4444;
  --color-info: #3b82f6;

  /* 文字 */
  --text-primary: var(--color-gray-900);
  --text-secondary: var(--color-gray-500);
  --text-disabled: var(--color-gray-300);

  /* 背景 */
  --bg-page: var(--color-gray-50);
  --bg-card: #ffffff;
  --bg-hover: var(--color-gray-100);

  /* 邊框 */
  --border-default: var(--color-gray-200);
  --border-strong: var(--color-gray-300);
}
```

### 暗色模式

```css
[data-theme="dark"] {
  --text-primary: #f5f5f5;
  --text-secondary: #a3a3a3;
  --bg-page: #0a0a0a;
  --bg-card: #171717;
  --bg-hover: #262626;
  --border-default: #2e2e2e;
  --border-strong: #404040;
}
```

---

## 排版系統

### 字號梯度（rem）

| Token | Size | 用途 |
|-------|------|------|
| --text-xs | 0.75rem | 輔助說明、標籤 |
| --text-sm | 0.875rem | 次要文字、表格內容 |
| --text-base | 1rem | 正文 |
| --text-lg | 1.125rem | 小標題、強調 |
| --text-xl | 1.25rem | 區塊標題 |
| --text-2xl | 1.5rem | 頁面標題 |
| --text-3xl | 1.875rem | 大標題 / Hero |

### 行高

| 場景 | line-height |
|------|-------------|
| 標題 | 1.2 ~ 1.3 |
| 正文 | 1.5 ~ 1.6 |
| 緊湊（標籤/按鈕） | 1 ~ 1.2 |

### 字重

```
Regular (400) — 正文
Medium (500)  — 次標題、強調
Semibold (600) — 標題
Bold (700)    — 僅用於極少數 Hero 場景
```

---

## 間距系統

### 8px 基準網格

```css
:root {
  --space-1: 0.25rem;  /* 4px  — 緊湊內間距 */
  --space-2: 0.5rem;   /* 8px  — 元素內間距 */
  --space-3: 0.75rem;  /* 12px — 相關元素間距 */
  --space-4: 1rem;     /* 16px — 標準間距 */
  --space-5: 1.25rem;  /* 20px */
  --space-6: 1.5rem;   /* 24px — 區塊內間距 */
  --space-8: 2rem;     /* 32px — 區塊間距 */
  --space-10: 2.5rem;  /* 40px */
  --space-12: 3rem;    /* 48px — 大區塊分隔 */
  --space-16: 4rem;    /* 64px — 頁面級分隔 */
}
```

### 間距使用原則

| 關係 | 間距 |
|------|------|
| 同組元素（label + input） | space-1 ~ space-2 |
| 相關元素（表單字段之間） | space-3 ~ space-4 |
| 區塊內填充 | space-4 ~ space-6 |
| 區塊之間 | space-8 ~ space-12 |
| 頁面級留白 | space-12 ~ space-16 |

---

## 視覺層次

### 建立層次的 5 種手段（按優先級）

```
1. 大小對比    — 標題 vs 正文字號差 ≥ 1.5 倍
2. 色彩權重    — 深色 = 重要，淺色 = 輔助
3. 空白分隔    — 用留白代替分割線
4. 位置關係    — 重要信息靠上靠左（LTR 佈局）
5. 視覺修飾    — 最後手段：邊框、背景色、圖標
```

### 信息密度控制

| 場景 | 策略 |
|------|------|
| 後臺表格/列表 | 緊湊模式，行高 40~48px，減少留白 |
| 詳情頁/表單 | 舒適模式，合理分組+留白 |
| 營銷/落地頁 | 寬鬆模式，大量留白突出核心信息 |
| 儀表盤 | 混合模式，卡片緊湊 + 卡片間寬鬆 |

---

## 陰影系統

### 層級化陰影

```css
:root {
  --shadow-xs: 0 1px 2px rgba(0, 0, 0, 0.04);
  --shadow-sm: 0 1px 3px rgba(0, 0, 0, 0.06), 0 1px 2px rgba(0, 0, 0, 0.04);
  --shadow-md: 0 4px 6px rgba(0, 0, 0, 0.05), 0 2px 4px rgba(0, 0, 0, 0.04);
  --shadow-lg: 0 10px 15px rgba(0, 0, 0, 0.06), 0 4px 6px rgba(0, 0, 0, 0.04);
  --shadow-xl: 0 20px 25px rgba(0, 0, 0, 0.08), 0 8px 10px rgba(0, 0, 0, 0.04);
}
```

### 使用規則

| 元素 | 陰影 | 說明 |
|------|------|------|
| 普通卡片 | shadow-xs 或 border | 平面感，不浮起 |
| 懸浮卡片 | hover: shadow-md | 互動反饋 |
| 下拉菜單/彈窗 | shadow-lg | 明確浮層關係 |
| 模態框 | shadow-xl | 最高層級 |

---

## 圓角系統

```css
:root {
  --radius-sm: 4px;    /* 按鈕、輸入框、標籤 */
  --radius-md: 8px;    /* 卡片、彈窗 */
  --radius-lg: 12px;   /* 大卡片、圖片容器 */
  --radius-xl: 16px;   /* 模態框、特殊容器 */
  --radius-full: 9999px; /* 膠囊按鈕、頭像 */
}
```

**原則**：同一頁面圓角不超過 3 種尺寸，保持一致性。

---

## 互動微動效

### 原則

```
1. 有目的 — 每個動效都傳達狀態變化
2. 快速   — 200~300ms，不拖沓
3. 自然   — ease-out 為主，模擬物理慣性
```

### 常用 Timing

```css
:root {
  --duration-fast: 150ms;     /* hover、focus */
  --duration-normal: 250ms;   /* 展開/收起、淡入淡出 */
  --duration-slow: 350ms;     /* 頁面切換、模態框 */

  --ease-default: cubic-bezier(0.4, 0, 0.2, 1);   /* 通用 */
  --ease-in: cubic-bezier(0.4, 0, 1, 1);           /* 退出 */
  --ease-out: cubic-bezier(0, 0, 0.2, 1);          /* 進入 */
  --ease-spring: cubic-bezier(0.34, 1.56, 0.64, 1); /* 彈性（慎用） */
}
```

### 狀態過渡模板

```css
/* 按鈕 hover */
.btn {
  transition: background-color var(--duration-fast) var(--ease-default),
              box-shadow var(--duration-fast) var(--ease-default),
              transform var(--duration-fast) var(--ease-default);
}
.btn:hover {
  transform: translateY(-1px);
  box-shadow: var(--shadow-sm);
}
.btn:active {
  transform: translateY(0);
}

/* 卡片 hover */
.card {
  transition: box-shadow var(--duration-normal) var(--ease-default);
}
.card:hover {
  box-shadow: var(--shadow-md);
}

/* 淡入 */
.fade-enter {
  opacity: 0;
  transform: translateY(8px);
}
.fade-enter-active {
  transition: opacity var(--duration-normal) var(--ease-out),
              transform var(--duration-normal) var(--ease-out);
}
```

### 禁止的動效

- ❌ 超過 500ms 的動畫（用戶感知為"卡"）
- ❌ 旋轉、彈跳、脈衝等花哨效果
- ❌ 頁面加載時的入場動畫（除首屏 Hero）
- ❌ 無限循環動畫（除 loading 指示器）

---

## 響應式設計

### 斷點

```css
/* Mobile First */
--bp-sm: 640px;    /* 大屏手機 */
--bp-md: 768px;    /* 平板 */
--bp-lg: 1024px;   /* 筆記本 */
--bp-xl: 1280px;   /* 桌面 */
--bp-2xl: 1536px;  /* 大屏 */
```

### 適配策略

| 元素 | 方案 |
|------|------|
| 佈局 | Grid/Flex 自適應，避免固定寬度 |
| 字號 | clamp() 流式縮放 |
| 間距 | 移動端減半或使用較小 token |
| 導航 | lg 以下摺疊為漢堡菜單 |
| 表格 | md 以下轉為卡片列表 |
| 圖片 | srcset + sizes，或 picture 元素 |

### 流式字號示例

```css
h1 { font-size: clamp(1.5rem, 2vw + 1rem, 2.5rem); }
h2 { font-size: clamp(1.25rem, 1.5vw + 0.75rem, 1.875rem); }
```

---

## 組件設計模式

### 按鈕層級

```
Primary（主操作）   — 實心填充主色，每頁最多 1~2 個
Secondary（次操作） — 描邊/淺色背景
Tertiary（輔助）    — 純文字按鈕，無背景無邊框
Danger（危險操作）  — 紅色系，需二次確認
```

### 表單設計

| 規則 | 說明 |
|------|------|
| Label 始終可見 | 不依賴 placeholder 傳達字段含義 |
| 錯誤提示就近 | 在輸入框下方，紅色小字 |
| 必填標記 | `*` 在 label 後，顏色 --color-error |
| 分組 | 相關字段用標題/間距分組，不用邊框圍起來 |
| 操作區 | 主按鈕靠右（或靠左，全站統一） |

### 空狀態設計

```
1. 簡潔插圖或圖標（不要大面積灰色區域）
2. 一句話說明當前狀態
3. 一個明確的行動按鈕（如有）
4. 不要用 "Oops!" 等擬人化表達
```

### 加載狀態

```
骨架屏（Skeleton）  — 首選，保持佈局穩定
Spinner             — 僅用於局部操作（按鈕內、小區域）
進度條              — 文件上傳等可量化進度
```

---

## 無障礙基礎

| 規則 | 要求 |
|------|------|
| 顏色對比度 | 正文 ≥ 4.5:1，大字 ≥ 3:1（WCAG AA） |
| 焦點可見 | focus-visible 樣式清晰可辨 |
| 鍵盤導航 | Tab 順序合理，可鍵盤操作所有互動 |
| 語義化 HTML | 正確使用 heading 層級、landmark 元素 |
| Alt 文本 | 功能性圖片必須有 alt |

---

## 程式碼輸出要求

### 生成頁面/組件時必須

1. **使用 CSS 變量** — 不硬編碼顏色/間距/字號
2. **響應式** — 至少覆蓋移動端 + 桌面端
3. **互動狀態完整** — hover / focus / active / disabled
4. **語義化標籤** — 不濫用 div
5. **暗色模式** — 提供 `[data-theme="dark"]` 變量覆蓋

### 生成順序

```
1. 定義設計 tokens（CSS 變量）
2. 搭建頁面結構（HTML / Template）
3. 實現佈局（Grid / Flex）
4. 填充組件內容
5. 添加互動狀態和微動效
6. 響應式適配
```

### 樣式組織

```
/* 1. CSS 變量 / Tokens */
/* 2. Reset / Base */
/* 3. Layout */
/* 4. Components */
/* 5. Utilities（極少量） */
/* 6. 響應式覆蓋 */
```

---

## 設計評審檢查清單

在生成 UI 程式碼後，自查以下項目：

- [ ] 視覺層次清晰：標題、正文、輔助文字 3 級以上
- [ ] 間距節奏感：不是所有間距都一樣
- [ ] 配色剋制：主色點綴，不是大面積鋪色
- [ ] 沒有 AI 模板風信號（見反 AI 風格清單）
- [ ] 互動狀態完整：hover、focus、disabled、loading、empty、error
- [ ] 響應式基本可用
- [ ] 對比度達標
- [ ] 無多餘裝飾性元素

---

## 規則溯源

```
> 📋 本回復遵循：`ui-ux-pro-max` - [具體章節]
```
