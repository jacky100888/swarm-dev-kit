---
applyTo: "**"
---

# 前端開發規範

> 完整規範見 `.claude/skills/frontend-dev/`，本文件是 Copilot 倉庫級精簡版。

參考來源：Vue 官方風格指南、Element Plus 最佳實踐。

## UI 風格紅線

- ❌ 藍紫色霓虹漸變、發光描邊、玻璃擬態
- ❌ 大面積漸變、過多裝飾性幾何圖形、賽博/暗黑科技/AI 風格 UI
- ❌ UI 文案中使用 emoji
- ✅ 後臺系統預設黑白灰為主 + 1 主色點綴；用組件庫預設主題

## 技術棧

| 層級 | Vue（首選） | React（備選） |
|------|------------|--------------|
| 框架 | Vue 3 + TS | React 18 + TS |
| 構建 | Vite | Vite |
| 路由 | Vue Router 4 | React Router 6 |
| 狀態 | Pinia | Zustand |
| UI 庫 | Element Plus | Ant Design |

## 核心規範速記

| 項 | 規則 |
|----|------|
| 命名 | 組件 PascalCase.vue；composable `useXxx`；store `useXxxStore` |
| 互動狀態 | loading/empty/error/disabled/submitting 5 態必須處理 |
| API 類型安全 | `get<T>(url)` 泛型，禁止 `as any` 繞過 |
| 樣式管理 | `.vue/.tsx` 內 style/CSS-in-JS ≤ 20 行；共享樣式抽到 `src/assets/styles/` |
| 請求體完整性 | UI 表單字段必須全傳 API；用 TS interface 約束請求體 |
| API 錯誤處理 | 成功 + 失敗都處理（`if code !== 200` 必須 `message.error`）；`try/catch` 網路異常 |
| 類型複用 | `PageResponse`/`BaseResult` 統一放 `@/types/common.ts`，禁止多文件重複定義 |
| 性能 | 大列表虛擬滾動；路由 `() => import()` 懶加載；`computed` 快取；大資料用 `shallowRef` |

## React / antd 5 大陷阱

| 陷阱 | 錯誤 | 正確 |
|------|------|------|
| controlled vs uncontrolled 誤用 | `<Table pagination={{ pageSize: 20 }}>` 寫死 → 切換無效 | 要麼 `defaultPageSize` (uncontrolled)，要麼 `pageSize + onShowSizeChange` 全套 |
| Tree defaultExpandAll 被重置 | setState 後 Tree 重新渲染彈開收起的節點 | controlled `expandedKeys + onExpand` + `initialExpandDoneRef` 守衛只初次填充 |
| useEffect 雙輪詢衝突 | 一個 setTimeout 遞歸 + 一個 status 依賴 setInterval | 只能一套：mount effect 只初次 fetch，polling 由 status effect 接管 |
| 跨組件狀態同步太重 | Redux/Zustand 引入成本高，prop drilling 煩 | revision counter：父維護 `useState(0)`，bump 時 +1，子 `useEffect([counter])` 監聽 |
| 同步接口超時前端硬扛 | 在前端加 timeout 重試 | 讓後端改 trigger + polling（見 async-task-pattern），前端按鈕 disabled + 進度條 |

## 嗅探信號

- `as any` / `as unknown as` 繞過類型 → 改泛型或斷言到具體類型
- antd `<Table pagination={{ pageSize: N }}>` 沒配對 `onShowSizeChange` → controlled/uncontrolled 誤用
- `<Tree defaultExpandAll>` 出現在會 setState 的組件 → 必爆"展開被重置"
- 同一組件內兩個 useEffect 都做 polling → 定時器衝突
- API 調用 `.then(res => list = res.data)` 沒處理 `res.code !== 200` 或網路異常
- 大段 CSS-in-JS（> 20 行）或 `<style>` 塊（> 20 行）→ 抽到 assets/styles
