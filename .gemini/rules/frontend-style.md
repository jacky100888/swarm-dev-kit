---
paths:
  - "**/*.vue"
  - "**/*.tsx"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.js"
  - "**/*.css"
  - "**/*.scss"
---
# 前端開發規範（補充）

> 補充 GEMINI.md 和 frontend-safety skill 未覆蓋的前端規範。
> UI 風格約束見 GEMINI.md，佈局/覆蓋層規範見 skills/frontend-safety/。

---

## 1. 狀態管理（Pinia）

### Store 定義
使用 Composition API 風格定義 Store，保持響應性。

---

## 2. API 請求與資料一致性規範

### 請求對齊深度要求 (Deep Alignment)
- **攔截器感知**：定義 API 前必須讀取 `request.ts` 確認響應解包邏輯。
- **泛型對齊**：`Promise<T>` 必須與解包後的真實 JSON 100% 對齊。
- **工具鏈補齊**：缺少 `PATCH/DELETE` 封裝時，必須先補全工具類，嚴禁使用 `(request as any)`。

---

## 3. TypeScript 與 互動狀態
- **DTO 定義**：嚴禁大範圍使用 `any`。
- **UX 標準**：必須處理 `loading` (n-spin), `empty` (n-empty), `error` (n-result), `submitting` (loading 屬性)。

---

## 4. 嚴格模式與變量約束 (Strict Mode)

> 預設所有項目均已開啟 TypeScript 嚴格模式（如 `noUnusedLocals`）。

- **嚴禁無用變量**：在編寫 Vue 模板的 `v-for` 循環時，如果循環體內不使用 `index`，**絕對禁止**聲明 `(item, index)`，必須直接寫為 `item in list`。
- **嚴禁無用導入**：在 `<script setup>` 中，程式碼重構或刪減後，必須同步清理未使用的 `import` 語句和局部變量。

---

> 📋 本回復遵循：`frontend-style` - [章節]
