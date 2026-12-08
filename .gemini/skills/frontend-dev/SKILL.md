---
name: frontend-dev
description: 前端開發規範，包含 Vue 3 編碼規範、UI 風格約束、TypeScript 規範等
version: v3.0
paths:
  - "**/*.vue"
  - "**/*.tsx"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.js"
  - "**/*.css"
  - "**/*.scss"
  - "**/*.less"
  - "**/package.json"
  - "**/vite.config.*"
---

# 前端開發規範

> 參考來源: Vue 官方風格指南、Element Plus 最佳實踐

---

## UI 風格約束

### 嚴格禁止（常見 AI 風格）

- ❌ 藍紫色霓虹漸變、發光描邊、玻璃擬態
- ❌ 大面積漸變、過多裝飾性幾何圖形
- ❌ 賽博風、暗黑科技風、AI 風格 UI
- ❌ UI 文案中使用 emoji

### 後臺系統（預設風格）

| 要素 | 要求 |
|------|------|
| 主題 | 使用組件庫預設主題 |
| 配色 | 黑白灰為主 + 1 個主色點綴 |
| 動效 | 剋制，僅保留必要互動反饋 |

---

## 技術棧

| 層級 | Vue（首選） | React（備選） |
|------|------------|--------------|
| 框架 | Vue 3 + TypeScript | React 18 + TypeScript |
| 構建 | Vite | Vite |
| 路由 | Vue Router 4 | React Router 6 |
| 狀態 | Pinia | Zustand |
| UI 庫 | Element Plus | Ant Design |

---

## Vue 編碼規範

### 組件基礎

```vue
<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import type { User } from '@/types'

// Props & Emits
const props = defineProps<{ userId: number }>()
const emit = defineEmits<{ (e: 'update', value: string): void }>()

// 響應式狀態
const loading = ref(false)
const user = ref<User | null>(null)

// 計算屬性
const displayName = computed(() => user.value?.name ?? '未知用戶')

// 生命週期
onMounted(async () => { await fetchUser() })

// 方法
async function fetchUser() {
  loading.value = true
  try {
    user.value = await api.getUser(props.userId)
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="user-card">
    <h3>{{ displayName }}</h3>
  </div>
</template>

<style scoped>
.user-card { padding: 16px; }
</style>
```

### 命名約定

| 類型 | 約定 | 示例 |
|------|------|------|
| 組件文件 | PascalCase.vue | `UserCard.vue` |
| Composables | useXxx.ts | `useAuth.ts` |
| Store | useXxxStore.ts | `useUserStore.ts` |

---

## 狀態管理（Pinia）

```typescript
// stores/user.ts
export const useUserStore = defineStore('user', () => {
  const user = ref<User | null>(null)
  const token = ref<string>('')

  const isLoggedIn = computed(() => !!token.value)

  async function login(username: string, password: string) {
    const res = await api.login(username, password)
    token.value = res.token
    user.value = res.user
  }

  return { user, token, isLoggedIn, login }
})
```

---

## 互動狀態處理

**必須處理的狀態**: loading、empty、error、disabled、submitting

```vue
<template>
  <el-skeleton v-if="loading" :rows="5" animated />
  <el-result v-else-if="error" icon="error" :title="error">
    <template #extra>
      <el-button @click="fetchData">重試</el-button>
    </template>
  </el-result>
  <el-empty v-else-if="list.length === 0" description="暫無資料" />
  <template v-else>
    <!-- 正常內容 -->
  </template>
</template>
```

---

## TypeScript 規範

```typescript
// types/user.ts
export interface User {
  id: number
  username: string
  role: 'admin' | 'user'
}

export interface ApiResponse<T = unknown> {
  code: number
  message: string
  data: T
}
```

---

## API 調用類型安全

| 規則 | 說明 |
|------|------|
| ✅ API 工具函數支持泛型 | `get<T>(url): Promise<T>` 而非返回 `unknown` |
| ✅ 調用處指定泛型或斷言 | `get<UserInfo>(url)` 或 `data as typeof ref.value` |
| ❌ 禁止 `as any` 繞過 | 掩蓋類型問題，後續維護踩坑 |

```typescript
// ❌ get() 返回 unknown，賦值報 TS2322
const data = await get('/contact/config')
contact.value = data

// ❌ as any 繞過
contact.value = data as any

// ✅ 泛型約束（推薦）
const data = await get<ContactConfig>('/contact/config')
contact.value = data

// ✅ 類型斷言（最小改動）
contact.value = data as typeof contact.value
```

---

## 性能優化

| 場景 | 方案 |
|------|------|
| 大列表 | 虛擬滾動 |
| 路由 | 懶加載 `() => import()` |
| 計算 | 使用 `computed` 快取 |
| 大資料 | 使用 `shallowRef` |

```typescript
// 路由懶加載
const routes = [
  { path: '/dashboard', component: () => import('@/views/Dashboard.vue') }
]

// 請求防抖
import { useDebounceFn } from '@vueuse/core'
const debouncedSearch = useDebounceFn((keyword) => api.search(keyword), 300)
```

---

## 目錄結構

```
src/
├── assets/
│   └── styles/          # 全域/共享樣式
├── api/                 # API 請求
├── components/          # 通用組件
├── composables/         # 組合式函數
├── router/              # 路由配置
├── stores/              # Pinia stores
├── types/               # TypeScript 類型
├── utils/               # 工具函數
├── views/               # 頁面組件
├── App.vue
└── main.ts
```

---

## 樣式管理規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止在 `.vue` 中寫大段樣式 | `<style>` 塊不超過 20 行 |
| ❌ 禁止在 `.tsx` 中寫大段內聯樣式 | 樣式對象/CSS-in-JS 不超過 20 行 |
| ✅ 共享樣式抽到 `src/assets/styles/` | 按模組拆分文件 |
| ✅ 組件內只保留極簡樣式 | Vue: scoped 微調；React: className 引用 |

```
src/assets/styles/
├── variables.scss       # 變量（顏色、間距、字號）
├── common.scss          # 通用樣式
└── [module].scss        # 按模組拆分
```

---

## 請求體完整性規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止 UI 可選字段未傳入 API | 用戶選擇/輸入的字段必須全部傳入請求體 |
| ✅ 提交函數與表單字段一一對應 | 用 TypeScript interface 約束請求體 |

```typescript
// ❌ UI 有支付方式選擇器，但請求體沒傳 payMethod
const payMethod = ref<'wechat' | 'points' | 'mixed'>('wechat')

async function createOrder() {
  await api.createOrder({
    items: orderItems.value,
    addressId: selectedAddress.value.id,
    // payMethod 忘記傳了！支付方式選擇 UI 形同虛設
  })
}

// ✅ 請求體與 UI 表單字段對應
interface CreateOrderRequest {
  items: OrderItem[]
  addressId: number
  payMethod: 'wechat' | 'points' | 'mixed'  // 類型約束確保不遺漏
}

async function createOrder() {
  const request: CreateOrderRequest = {
    items: orderItems.value,
    addressId: selectedAddress.value.id,
    payMethod: payMethod.value,  // TypeScript 會提示缺少字段
  }
  await api.createOrder(request)
}
```

---

## API 錯誤處理規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止靜默忽略非成功響應 | `res.code !== 200` 時必須提示用戶 |
| ✅ 統一錯誤提示 | 非成功響應統一 `message.error` 提示 |
| ✅ 網路異常也要處理 | `try/catch` 捕獲請求異常 |

```typescript
// ❌ 只處理成功，非 200 靜默忽略
const res = await api.getList(params)
if (res.code === 200) {
  list.value = res.data
}

// ✅ 成功 + 失敗都處理
try {
  const res = await api.getList(params)
  if (res.code === 200) {
    list.value = res.data
  } else {
    message.error(res.message || '加載失敗')
  }
} catch (e) {
  message.error('網路異常，請稍後重試')
}
```

---

## React/antd 高頻陷阱

本節適用 React + Ant Design 項目（Vue + Element Plus 用戶跳過）。Vue 同類問題見 references/frontend-style.md。

### 陷阱 #1: controlled vs uncontrolled 誤用 → 用戶操作失效

`<Table pagination={{ pageSize: 20 }}>` 把 pageSize 寫死成 20 → 組件認為是 controlled 屬性，用戶切換 "10 / 50 / 100" 立刻被覆蓋回 20。底部下拉看似可點，實際無效。

| 屬性 | controlled 形式 | uncontrolled 形式（推薦） |
|------|----------------|------------------------|
| antd Table 分頁大小 | `pagination={{ pageSize, onChange }}` | `pagination={{ defaultPageSize: 20 }}` |
| antd Tree 展開 | `expandedKeys + onExpand` | `defaultExpandedKeys` 或 `defaultExpandAll` |
| antd Input 內容 | `value + onChange` | `defaultValue` |
| antd Form 字段 | Form.Item + form 實例 | `initialValue` |
| antd Tabs 當前頁 | `activeKey + onChange` | `defaultActiveKey` |

```tsx
// ❌ controlled 但沒 onChange → 用戶切換無效
<Table pagination={{ pageSize: 20, showSizeChanger: true }} />

// ✅ uncontrolled，組件自己管
<Table pagination={{
  defaultPageSize: 20,
  showSizeChanger: true,
  pageSizeOptions: [10, 20, 50, 100],
}} />

// ✅ 或完整 controlled
const [pageSize, setPageSize] = useState(20);
<Table pagination={{
  pageSize,
  onShowSizeChange: (_, size) => setPageSize(size),
  showSizeChanger: true,
}} />
```

**判定規則**：要麼 "傳值 + 監聽" 全套，要麼用 `defaultXxx`。**不要只傳值不監聽**。

### 陷阱 #2: Tree `defaultExpandAll` + setState → 編輯後被重置回全展開

`<Tree defaultExpandAll>` 是 uncontrolled 預設值，每次 `setCategories(...)` 重新渲染 Tree 都會被重置 → 用戶辛苦收起的節點全彈開。

```tsx
// ❌ 編輯分類名後整棵樹被重置成全展開
<Tree treeData={treeData} defaultExpandAll />

// ✅ controlled expandedKeys + 只在初次 mount 時填充
const [expandedKeys, setExpandedKeys] = useState<React.Key[]>([]);
const initialExpandDoneRef = useRef(false);

const loadCategories = async () => {
  const data = (await getCategoryTree()).data || [];
  setCategories(data);
  if (!initialExpandDoneRef.current && data.length > 0) {
    setExpandedKeys(collectAllCategoryKeys(data));
    initialExpandDoneRef.current = true;  // 關鍵：之後再 loadCategories 不重置
  }
};

<Tree
  treeData={treeData}
  expandedKeys={expandedKeys}
  onExpand={setExpandedKeys}
/>
```

### 陷阱 #3: useEffect 雙輪詢衝突 → 定時器爆炸

一個 useEffect 用 `setTimeout` 遞歸 polling，另一個依賴 status 的 useEffect 又起 `setInterval`。兩者並存 → 每個週期觸發 2 次接口；status 變化讓第二個 effect 重建 interval → 殘留定時器越積越多。

```tsx
// ❌ 雙 polling 共存
useEffect(() => {
  let timerId: NodeJS.Timeout | null = null;
  const pollOnce = async () => {
    const s = (await getStatus()).data;
    setRefreshState(s);
    if (s.status === 'RUNNING') {
      timerId = setTimeout(pollOnce, 3000);  // 第一套
    }
  };
  pollOnce();
  return () => { if (timerId) clearTimeout(timerId); };
}, []);

useEffect(() => {
  if (refreshState?.status !== 'RUNNING') return;
  const timerId = setInterval(async () => {  // 第二套
    setRefreshState((await getStatus()).data);
  }, 3000);
  return () => clearInterval(timerId);
}, [refreshState?.status]);
```

```tsx
// ✅ 只能一套：初次 fetch 在 mount effect，polling 由 status effect 接管
useEffect(() => {
  let cancelled = false;
  getStatus().then(resp => { if (!cancelled) setRefreshState(resp.data); });
  return () => { cancelled = true; };
}, []);

useEffect(() => {
  if (refreshState?.status !== 'RUNNING') return;
  const timerId = setInterval(async () => {
    const s = (await getStatus()).data;
    setRefreshState(s);
    if (s.status !== 'RUNNING') clearInterval(timerId);
  }, 3000);
  return () => clearInterval(timerId);
}, [refreshState?.status]);
```

> 詳見 `async-task-pattern` skill - 陷阱 #5

### 陷阱 #4: 跨組件狀態同步用 prop drilling 或全域 store 太重 → revision counter 模式

場景：分類管理 tab 改了分類名，商品列表 tab 的下拉框需要刷新。Redux/Zustand 引入成本高，prop 一層層傳又麻煩。

```tsx
// ✅ revision counter：父級維護一個數字，子組件 useEffect 監聽
const ProductPage = () => {
  const [categoryRevision, setCategoryRevision] = useState(0);
  const bumpCategoryRevision = () => setCategoryRevision(n => n + 1);

  return <Tabs items={[
    { key: 'products', children: <ProductManagement categoryRevision={categoryRevision} /> },
    { key: 'categories', children: <CategoryManagement onCategoriesChanged={bumpCategoryRevision} /> },
  ]} />;
};

// ProductManagement 內部
useEffect(() => {
  if (categoryRevision !== undefined && categoryRevision > 0) {
    loadCategories();  // 任意 > 0 的變化都觸發重新拉取
  }
}, [categoryRevision]);
```

為什麼不用 useContext？跨遠距離組件、變化頻率低、且不想讓所有 Consumer 都重渲染時，revision counter 比 Context 更輕。

### 陷阱 #5: 非同步操作可能超時 → 應改非同步任務模式

前端遇到接口 30s 超時、用戶重複點擊、loading 轉圈卡死，根因常在後端是同步接口。**不要在前端加 timeout 重試**，讓後端改成 trigger + polling 模式（見 `async-task-pattern` skill）。前端配合：

| UX 項 | 實現 |
|-------|------|
| 觸發按鈕 RUNNING 狀態 | `loading + disabled`，文案變 `"回填中 N%"` |
| 頂部進度提示 | `<Alert type="info">` + `<Progress percent={N} />` |
| 任意用戶進來都見狀態 | mount 時調一次 `getStatus()` |
| 完成時自動刷主列表 | `useEffect` 監聽 status 變化，SUCCESS 時 `loadData()` |
| 錯誤透傳 | `state.errorMessage` 直接 `message.error()` |

---

## 類型複用規範

| 規則 | 說明 |
|------|------|
| ❌ 禁止多個文件重複定義相同接口 | `PageResponse`、`BaseResult` 等 |
| ✅ 通用類型統一放 `@/types/common.ts` | 全域導出，各處引用 |

```typescript
// ❌ 每個 api 文件都定義一遍
// api/user.ts
interface PageResponse<T> { list: T[]; total: number }
// api/order.ts
interface PageResponse<T> { list: T[]; total: number } // 重複

// ✅ 統一定義，各處引用
// types/common.ts
export interface PageResponse<T> {
  list: T[]
  total: number
}

// api/user.ts
import type { PageResponse } from '@/types/common'
```

---

## 詳細參考

| 文件 | 內容 |
|------|------|
| `references/frontend-style.md` | UI 風格、Vue 3 規範、Pinia、API 封裝、性能優化 |
| `references/miniapp-pitfalls.md` | uni-app 陷阱：頁面棧只讀、Storage 清理時機、生命週期雙觸發、前端校驗鏡像 |
| `references/date-time.md` | dayjs/date-fns 日期加減、賬期計算、禁止月末對齊 |

---

> 📋 本回復遵循：`frontend-dev` - [具體章節]
