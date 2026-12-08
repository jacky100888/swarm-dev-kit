# 前端開發與 UI 風格規範

作者：Jacky
版本：v1.0
日期：2025-12-17
狀態：草稿

> **部署位置**: `~/.claude/rules/frontend-style.md`
> **作用範圍**: 前端/介面相關程式碼
> **參考來源**: Vue 官方風格指南、Element Plus 最佳實踐

---
paths:
  - "**/*.vue"
  - "**/*.tsx"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.js"
  - "**/*.css"
  - "**/*.scss"
  - "**/*.less"
  - "**/*.html"
  - "**/package.json"
  - "**/vite.config.*"
---

## 0. 適用原則

<!-- [註釋] 僅在涉及前端/介面開發時遵循本規則 -->

- **僅在涉及前端/介面開發時遵循**本規則
- **預設使用框架/組件庫的腳手架風格**: 不做"AI 設計稿"，不做大改主題色
- **技術棧優先級**: Vue > React；預設使用 TypeScript

---

## 1. UI 視覺風格

<!-- [註釋] 這是最重要的約束，防止 AI 生成"炫酷科技風" -->

### 1.1 嚴格禁止（常見 AI 風格）

- ❌ 藍紫色霓虹漸變背景、發光描邊、玻璃擬態（glassmorphism）
- ❌ 大面積漸變、過多裝飾性幾何圖形、無意義的動效堆疊
- ❌ 隨機生成的"科技感"插畫/圖標，或多套圖標混用
- ❌ UI 文案中使用 emoji（除非產品明確要求）
- ❌ 賽博風、暗黑科技風、AI 風格 UI

### 1.2 後臺/管理系統（預設風格）

<!-- [註釋] 大多數情況下都是後臺系統 -->

**目標**: "像一個成熟企業後臺"，而不是宣傳頁

| 要素 | 要求 |
|------|------|
| 主題 | 使用組件庫預設主題 + 預設佈局 |
| 配色 | 黑白灰為主 + 1 個主色點綴，避免漸變 |
| 信息密度 | 適中，表格、篩選、分頁、表單用標準組件 |
| 動效 | 剋制，僅保留必要的互動反饋（hover/focus/loading） |

**可選風格**（保持一致，不要混搭）：
- Element Plus 預設風格（推薦）
- Ant Design Vue 風格
- Naive UI 風格

### 1.3 前臺宣傳/官網（如需要）

**目標**: "簡約、大氣、留白足、排版高級"

- ✅ 大留白 + 清晰柵格 + 強排版層級
- ✅ 顏色剋制: 白/淺灰背景 + 深色文字 + 少量強調色
- ✅ 輕量動效: 小範圍的漸顯/滾動過渡即可

### 1.4 不確定時先問

如果需求不明確，必須先問清楚：
1. 這是 **後臺管理** 還是 **前臺宣傳**？
2. 期望風格是 **預設腳手架/企業後臺/Apple 官網** 哪一種？
3. 是否已有品牌色/組件庫/參考站點/設計稿？

---

## 2. 技術棧預設選擇

<!-- [註釋] 可根據實際項目調整 -->

### 2.1 Vue 技術棧（首選）

| 層級 | 選擇 |
|------|------|
| 框架 | Vue 3 + TypeScript |
| 構建 | Vite |
| 路由 | Vue Router 4 |
| 狀態管理 | Pinia |
| UI 組件庫 | Element Plus |
| HTTP | Axios |

### 2.2 React 技術棧（備選）

| 層級 | 選擇 |
|------|------|
| 框架 | React 18 + TypeScript |
| 構建 | Vite |
| 路由 | React Router 6 |
| 狀態管理 | Zustand |
| UI 組件庫 | Ant Design |
| 資料請求 | TanStack Query |

---

## 3. Vue 編碼規範

<!-- [註釋] Vue 3 Composition API 風格 -->

### 3.1 組件基礎

**必須使用 Composition API + `<script setup>`**：

```vue
<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import type { User } from '@/types'

// Props 定義
const props = defineProps<{
  userId: number
  title?: string
}>()

// Emits 定義
const emit = defineEmits<{
  (e: 'update', value: string): void
  (e: 'delete', id: number): void
}>()

// 響應式狀態
const loading = ref(false)
const user = ref<User | null>(null)

// 計算屬性
const displayName = computed(() => user.value?.name ?? '未知用戶')

// 生命週期
onMounted(async () => {
  await fetchUser()
})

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
    <el-button @click="emit('delete', props.userId)">刪除</el-button>
  </div>
</template>

<style scoped>
.user-card {
  padding: 16px;
}
</style>
```

### 3.2 命名約定

| 類型 | 約定 | 示例 |
|------|------|------|
| 組件文件 | PascalCase.vue | `UserCard.vue` |
| 組件目錄 | 可複用放 `components/`，頁面放 `views/` | |
| Composables | useXxx.ts | `useAuth.ts` |
| Store | useXxxStore.ts | `useUserStore.ts` |
| 類型文件 | xxx.d.ts 或 types/ 目錄 | `user.d.ts` |

### 3.3 組件組織

```vue
<script setup lang="ts">
// 1. 導入（按順序：vue → 第三方 → 項目內部）
import { ref, computed } from 'vue'
import { ElMessage } from 'element-plus'
import { useUserStore } from '@/stores/user'

// 2. Props & Emits
const props = defineProps<{...}>()
const emit = defineEmits<{...}>()

// 3. Store & Composables
const userStore = useUserStore()

// 4. 響應式狀態
const loading = ref(false)

// 5. 計算屬性
const isAdmin = computed(() => userStore.role === 'admin')

// 6. 生命週期鉤子
onMounted(() => {...})

// 7. 方法
function handleSubmit() {...}
</script>
```

### 3.4 Props 規範

```typescript
// ✅ 好：使用 TypeScript 類型定義
const props = defineProps<{
  id: number
  title: string
  disabled?: boolean
}>()

// ✅ 好：需要預設值時使用 withDefaults
const props = withDefaults(defineProps<{
  title: string
  size?: 'small' | 'medium' | 'large'
}>(), {
  size: 'medium'
})

// ❌ 差：使用運行時聲明（除非需要複雜驗證）
const props = defineProps({
  id: {
    type: Number,
    required: true
  }
})
```

### 3.5 樣式規範

```vue
<!-- ✅ 好：使用 scoped 防止樣式汙染 -->
<style scoped>
.container {
  padding: 16px;
}
</style>

<!-- ✅ 好：需要穿透組件庫樣式時 -->
<style scoped>
.container :deep(.el-input__inner) {
  border-radius: 8px;
}
</style>

<!-- ❌ 差：全域樣式（除非確實需要） -->
<style>
.container {
  padding: 16px;
}
</style>
```

### 3.6 樣式組織規範

**核心原則**：全域/共享樣式統一放 `src/assets/styles/`，組件級 scoped 樣式保留在 SFC 內。

#### 目錄結構

```
src/assets/styles/
├── variables.scss      # 設計變量（顏色、字號、間距、斷點）
├── mixins.scss         # 可複用 mixin（響應式、文本截斷等）
├── reset.scss          # 瀏覽器重置 / normalize
├── common.scss         # 全域公共樣式（佈局工具類、通用過渡）
└── index.scss          # 統一入口，按順序導入上述文件
```

#### 導入方式

```typescript
// main.ts - 統一導入全域樣式
import '@/assets/styles/index.scss'
```

```scss
// assets/styles/index.scss
@import './reset.scss';
@import './variables.scss';
@import './mixins.scss';
@import './common.scss';
```

```vue
<!-- 組件中使用變量/mixin 時，通過 vite 自動注入，無需手動 import -->
<!-- vite.config.ts 配置 css.preprocessorOptions.scss.additionalData -->
<style scoped lang="scss">
.card {
  color: $text-primary;
  @include text-ellipsis;
}
</style>
```

#### 規則

| 規則 | 說明 |
|------|------|
| 全域樣式放 `assets/styles/` | 變量、mixin、reset、公共類 |
| scoped 樣式留在組件內 | 組件私有樣式使用 `<style scoped>` |
| 禁止在組件中寫非 scoped 全域樣式 | 需要全域樣式時加到 `common.scss` |
| 內聯 `<style>` 塊不超過 30 行 | 超過時提取公共部分到 `assets/styles/` |

---

## 4. 狀態管理（Pinia）

<!-- [註釋] Vue 3 推薦使用 Pinia -->

### 4.1 Store 定義

```typescript
// stores/user.ts
import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import type { User } from '@/types'

export const useUserStore = defineStore('user', () => {
  // State
  const user = ref<User | null>(null)
  const token = ref<string>('')

  // Getters
  const isLoggedIn = computed(() => !!token.value)
  const userName = computed(() => user.value?.name ?? '')

  // Actions
  async function login(username: string, password: string) {
    const res = await api.login(username, password)
    token.value = res.token
    user.value = res.user
  }

  function logout() {
    token.value = ''
    user.value = null
  }

  return {
    user,
    token,
    isLoggedIn,
    userName,
    login,
    logout
  }
})
```

### 4.2 在組件中使用

```vue
<script setup lang="ts">
import { useUserStore } from '@/stores/user'
import { storeToRefs } from 'pinia'

const userStore = useUserStore()

// ✅ 好：使用 storeToRefs 保持響應性
const { user, isLoggedIn } = storeToRefs(userStore)

// ✅ 好：actions 直接解構
const { login, logout } = userStore
</script>
```

---

## 5. API 請求規範

<!-- [註釋] 統一的 API 調用方式 -->

### 5.1 API 模組組織

```typescript
// api/index.ts - 統一導出
export * from './user'
export * from './site'

// api/user.ts - 用戶相關 API
import request from '@/utils/request'
import type { User, LoginParams, LoginResult } from '@/types'

export function login(params: LoginParams): Promise<LoginResult> {
  return request.post('/api/v1/login', params)
}

export function getUserInfo(): Promise<User> {
  return request.get('/api/v1/user/info')
}

export function updateUser(id: number, data: Partial<User>): Promise<User> {
  return request.put(`/api/v1/users/${id}`, data)
}
```

### 5.2 請求封裝

```typescript
// utils/request.ts
import axios from 'axios'
import { ElMessage } from 'element-plus'
import { useUserStore } from '@/stores/user'

const request = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL,
  timeout: 10000
})

// 請求攔截
request.interceptors.request.use(config => {
  const userStore = useUserStore()
  if (userStore.token) {
    config.headers.Authorization = `Bearer ${userStore.token}`
  }
  return config
})

// 響應攔截
request.interceptors.response.use(
  response => {
    const { code, message, data } = response.data
    if (code === 0) {
      return data
    }
    ElMessage.error(message || '請求失敗')
    return Promise.reject(new Error(message))
  },
  error => {
    ElMessage.error(error.message || '網路錯誤')
    return Promise.reject(error)
  }
)

export default request
```

---

## 6. 互動狀態規範

<!-- [註釋] 完整的互動狀態是用戶體驗的基礎 -->

### 6.1 必須處理的狀態

| 狀態 | 說明 | 示例 |
|------|------|------|
| loading | 加載中 | 骨架屏、加載動畫 |
| empty | 空資料 | "暫無資料" 提示 |
| error | 錯誤 | 錯誤信息 + 重試按鈕 |
| disabled | 禁用 | 按鈕置灰 |
| submitting | 提交中 | 按鈕 loading + 防重複點擊 |

### 6.2 示例實現

```vue
<template>
  <div class="list-container">
    <!-- 加載狀態 -->
    <el-skeleton v-if="loading" :rows="5" animated />

    <!-- 錯誤狀態 -->
    <el-result v-else-if="error" icon="error" :title="error">
      <template #extra>
        <el-button @click="fetchData">重試</el-button>
      </template>
    </el-result>

    <!-- 空狀態 -->
    <el-empty v-else-if="list.length === 0" description="暫無資料" />

    <!-- 正常內容 -->
    <template v-else>
      <div v-for="item in list" :key="item.id">
        {{ item.name }}
      </div>
    </template>
  </div>
</template>

<script setup lang="ts">
const loading = ref(false)
const error = ref('')
const list = ref<Item[]>([])

async function fetchData() {
  loading.value = true
  error.value = ''
  try {
    list.value = await api.getList()
  } catch (e) {
    error.value = e.message || '加載失敗'
  } finally {
    loading.value = false
  }
}
</script>
```

---

## 7. TypeScript 規範

<!-- [註釋] 前端也要嚴格使用 TypeScript -->

### 7.1 基本要求

- 預設使用 TypeScript，禁止大範圍 `any`
- 必須為 API 響應定義類型
- 組件 Props 和 Emits 必須有類型定義

### 7.2 類型定義位置

```
src/
├── types/
│   ├── index.ts        # 統一導出
│   ├── user.ts         # 用戶相關類型
│   ├── site.ts         # 站點相關類型
│   └── api.ts          # API 通用類型
```

### 7.3 類型定義示例

```typescript
// types/user.ts
export interface User {
  id: number
  username: string
  email: string
  role: 'admin' | 'user'
  createdAt: string
}

export interface LoginParams {
  username: string
  password: string
}

export interface LoginResult {
  token: string
  user: User
}

// types/api.ts
export interface ApiResponse<T = unknown> {
  code: number
  message: string
  data: T
}

export interface PageParams {
  page: number
  pageSize: number
}

export interface PageResult<T> {
  list: T[]
  total: number
}
```

---

## 8. 目錄結構

<!-- [註釋] 推薦的前端項目結構 -->

```
web/
├── src/
│   ├── api/                 # API 請求模組
│   │   ├── index.ts
│   │   ├── user.ts
│   │   └── site.ts
│   ├── assets/              # 靜態資源
│   │   ├── images/
│   │   └── styles/
│   ├── components/          # 通用組件
│   │   ├── common/         # 基礎通用組件
│   │   └── business/       # 業務通用組件
│   ├── composables/         # 組合式函數
│   │   ├── useAuth.ts
│   │   └── useTable.ts
│   ├── layouts/             # 佈局組件
│   │   └── DefaultLayout.vue
│   ├── router/              # 路由配置
│   │   └── index.ts
│   ├── stores/              # Pinia stores
│   │   ├── index.ts
│   │   └── user.ts
│   ├── types/               # TypeScript 類型
│   │   └── index.ts
│   ├── utils/               # 工具函數
│   │   ├── request.ts
│   │   └── format.ts
│   ├── views/               # 頁面組件
│   │   ├── home/
│   │   └── user/
│   ├── App.vue
│   └── main.ts
├── index.html
├── package.json
├── tsconfig.json
└── vite.config.ts
```

---

## 9. 程式碼檢查工具

<!-- [註釋] 可根據項目實際配置調整 -->

### 9.1 推薦配置

```bash
# 安裝依賴
npm install -D eslint prettier eslint-plugin-vue @typescript-eslint/parser
```

### 9.2 常用命令

```bash
npm run lint          # 程式碼檢查
npm run lint:fix      # 自動修復
npm run format        # 格式化
```

---

## 10. 性能優化

<!-- [註釋] 先寫正確的程式碼，再優化性能 -->

### 核心原則

| 原則 | 說明 |
|------|------|
| **先正確後優化** | 先確保功能正確，再考慮性能 |
| **先測量後優化** | 用 DevTools 定位瓶頸 |
| **用戶感知優先** | 優化用戶能感知到的性能問題 |

### 組件渲染優化

```vue
<script setup lang="ts">
import { computed, shallowRef } from 'vue'

// ✅ 使用 computed 快取計算結果
const filteredList = computed(() =>
  list.value.filter(item => item.active)
)

// ✅ 大列表使用 shallowRef
const largeList = shallowRef<Item[]>([])

// ✅ 使用 v-once 標記靜態內容
// <div v-once>{{ staticContent }}</div>

// ✅ 使用 v-memo 快取列表項（Vue 3.2+）
// <div v-for="item in list" :key="item.id" v-memo="[item.id, item.selected]">
</script>
```

### 列表渲染優化

```vue
<template>
  <!-- ✅ 大列表使用虛擬滾動 -->
  <el-table-v2
    :columns="columns"
    :data="data"
    :height="400"
    :row-height="50"
  />

  <!-- ✅ 或使用第三方虛擬列表 -->
  <VirtualList
    :data-key="'id'"
    :data-sources="list"
    :data-component="ItemComponent"
    :estimate-size="50"
  />

  <!-- ❌ 避免：大列表直接渲染 -->
  <div v-for="item in hugeList" :key="item.id">
    {{ item.name }}
  </div>
</template>
```

### 懶加載

```typescript
// ✅ 路由懶加載
const routes = [
  {
    path: '/dashboard',
    component: () => import('@/views/Dashboard.vue')
  }
]

// ✅ 組件懶加載
const HeavyComponent = defineAsyncComponent(() =>
  import('@/components/HeavyComponent.vue')
)

// ✅ 圖片懶加載
<el-image :src="url" lazy />

// ✅ 條件懶加載（僅在需要時加載）
<template>
  <HeavyComponent v-if="showHeavy" />
</template>
```

### 狀態管理優化

```typescript
// ✅ 按需訂閱狀態（避免不必要的重渲染）
const userStore = useUserStore()
const userName = computed(() => userStore.name)  // 僅訂閱 name

// ❌ 差：訂閱整個 store
const { name, age, email, ...rest } = storeToRefs(userStore)

// ✅ 大資料使用 shallowRef
const tableData = shallowRef<TableRow[]>([])
function updateData(newData: TableRow[]) {
  tableData.value = newData  // 替換整個陣列
}
```

### 網路請求優化

```typescript
// ✅ 請求防抖（搜索場景）
import { useDebounceFn } from '@vueuse/core'

const debouncedSearch = useDebounceFn((keyword: string) => {
  api.search(keyword)
}, 300)

// ✅ 請求快取
const cache = new Map<string, { data: any; timestamp: number }>()
const CACHE_TTL = 5 * 60 * 1000  // 5 分鐘

async function fetchWithCache(url: string) {
  const cached = cache.get(url)
  if (cached && Date.now() - cached.timestamp < CACHE_TTL) {
    return cached.data
  }
  const data = await fetch(url).then(r => r.json())
  cache.set(url, { data, timestamp: Date.now() })
  return data
}

// ✅ 取消重複請求
const controller = new AbortController()
fetch(url, { signal: controller.signal })
// 取消：controller.abort()
```

### 打包優化

```typescript
// vite.config.ts
export default defineConfig({
  build: {
    // ✅ 分包策略
    rollupOptions: {
      output: {
        manualChunks: {
          'vendor': ['vue', 'vue-router', 'pinia'],
          'element-plus': ['element-plus'],
        }
      }
    },
    // ✅ 壓縮配置
    minify: 'terser',
    terserOptions: {
      compress: {
        drop_console: true,  // 生產環境移除 console
      }
    }
  }
})
```

### 避免常見陷阱

| 陷阱 | 解決方案 |
|------|---------|
| 大列表直接渲染 | 使用虛擬滾動 |
| 頻繁觸發計算屬性 | 檢查依賴是否過多 |
| 未使用 key 或 key 不穩定 | 使用唯一穩定的 key |
| 在模板中調用方法 | 改用 computed |
| 監聽整個對象 | 使用 `{ deep: false }` 或監聽具體屬性 |
| 未取消的請求/定時器 | 在 onUnmounted 中清理 |

### 性能分析工具

```bash
# Chrome DevTools
# - Performance 面板：錄製運行時性能
# - Lighthouse：整體性能評分
# - Vue DevTools：組件渲染性能

# 打包分析
npm install -D rollup-plugin-visualizer
# 然後在 vite.config.ts 中配置
```

---

## 11. 前端高頻陷阱

> 從實際踩坑中提煉的通用問題模式，適用於 Vue 3、React、Vite 及其他前端框架。

### 11.1 HMR 累積態破壞 scoped CSS（Vite）

**症狀**：多次連續 HMR（多個 `.vue` / `.css` 同時修改）後，某個頁面的佈局完全錯亂——元素位置偏移、寬度撐滿、scoped 樣式失效。**硬刷新（Cmd+Shift+R）可能恢復，優先懷疑 HMR 累積態，再排查程式碼問題**。

**根因**：
- Vite 對多個文件同時進行 HMR 時，`<style scoped src="@/assets/styles/auth-login.css">` 這種寫法偶發性丟失 `data-v-xxx` 注入
- scoped CSS 失效 → 組件樣式被全域樣式覆蓋 → layout 錯亂
- **先用硬刷新區分 HMR 累積態和真實樣式問題**，不要直接斷言"不是程式碼缺陷"

**修復流程**：
1. **先硬刷新（Cmd+Shift+R）**：如果恢復正常 → HMR 累積態，程式碼無問題
2. 如果仍異常，排查真實的樣式/程式碼問題
3. 只有項目確實在使用 PWA/Service Worker（如 vite-plugin-pwa）時，才去 DevTools → Application → Service Workers → Unregister
3. 再刷新一次

**預防**：`<style scoped src="...">` 寫法風險高於 `<style scoped>` 內聯樣式，優先在組件內寫 scoped 樣式而非從外部 import。

### 11.2 組件/表格列三處同步

> 後端新增字段、前端新增列或 Tab 時，必須同步檢查三處。

**場景 1：表格新增列**

```typescript
// 三處必須同時加：
// 1. 列定義（columns 陣列）
{ key: 'leijueCategoryMap', title: '雷珏分類映射', width: 200 },

// 2. 列顯隱開關（ALL_COL_KEYS）
const ALL_COL_KEYS = ['name', 'category', 'leijueCategoryMap', /* 原來已有的 */];

// 3. 列顯隱標籤文本（用於 UI 展示）
const columnLabels: Record<string, string> = {
  leijueCategoryMap: '雷珏分類映射',
};
```

**場景 2：新增 Tab 頁**

```typescript
// 組件文件存在 ≠ 已註冊到路由/Tab
// 必須檢查是否有類似以下配置引用了該組件
const items = [
  { key: 'products', label: '商品列表', children: <ProductManagement /> },
  { key: 'leijue', label: '雷珏分類映射', children: <LeijueCategoryMap /> }, // 新增這行！
];
```

**檢查清單**：
- [ ] 列定義（columns）是否已添加
- [ ] 列顯隱開關（ALL_COL_KEYS / columnKeys 等）是否已包含
- [ ] 列顯隱標籤文本（columnLabels）是否已對應
- [ ] 如果新增 Tab/路由：配置陣列是否已引用組件

### 11.3 useCallback 閉包引用過期

**症狀**：`useCallback` 依賴 `[selectedParent?.id]`，觸發回調時閉包內用的是舊 `selectedParent` 對象，`selectedParent.children` 或 `selectedParent.someMethod()` 取到的是過期值。

**根因**：
```tsx
// ❌ 錯誤：依賴只檢查 id，閉包捕獲了舊對象引用
const loadCategories = useCallback(() => {
  // selectedParent 對象引用仍是舊的
  if (selectedParent?.children) { ... }
}, [selectedParent?.id]);

// ✅ 正確：直接依賴對象引用
const loadCategories = useCallback(() => {
  if (selectedParent?.children) { ... }
}, [selectedParent]);
```

**判定規則**：`useCallback` 的依賴陣列必須覆蓋回調內實際讀取的所有 reactive values。如果閉包內只用了 `selectedParent?.id` 這一屬性，依賴 `[selectedParent?.id]` 就夠；如果閉包內訪問了對象的屬性（`.children`、`.someMethod()`、API 參數），則依賴應使用對象引用本身 `[selectedParent]`。

### 11.4 controlled vs uncontrolled 誤用（antd 高頻）

> 核心已在 SKILL.md 中描述。此處簡記檢查清單：

**判定規則**：要麼"傳值 + 監聽"全套，要麼用 `defaultXxx`。**不要只傳值不監聽**。

- antd Table `pagination={{ pageSize: 20 }}` → 用戶切頁/每頁條數立即被覆蓋
- antd Tree `defaultExpandAll` + setState → 每次 render 重置回全展開
- antd Tabs `activeKey` 無 `onChange` → 用戶點擊 Tab 不切換

### 11.5 useEffect 雙輪詢衝突

> 一個 `setTimeout` 遞歸 polling 和一個 `setInterval` polling 並存，導致每次觸發 2 次接口。`setInterval` 的 useEffect 重建 → 舊定時器殘留。

**修復**：只能用一套 polling 機制（詳見 SKILL.md 陷阱 #3）。

### 11.6 非同步任務前端配合

> 後端同步接口超時（30s+），前端不需要加 timeout 重試。後端改為 trigger + polling 模式時，前端配合實現：

| UX 項 | 實現 |
|-------|------|
| 觸發按鈕 RUNNING 狀態 | `loading + disabled`，文案變 `"回填中 N%"` |
| 頂部進度提示 | `<Alert type="info">` + `<Progress percent={N} />` |
| mount 時檢查狀態 | 任意用戶進來都能看到進度 |
| 完成時自動刷主列表 | `useEffect` 監聽 status 變化 |
| 錯誤透傳 | `state.errorMessage` 直接 `message.error()` |

### 11.7 跨組件狀態同步（revision counter 模式）

> Redux/Zustand 引入太重，prop drilling 又麻煩的場景：用 revision counter。

```tsx
// 父級維護 counter
const [categoryRevision, setCategoryRevision] = useState(0);
const bump = () => setCategoryRevision(n => n + 1);

// 子組件 useEffect 監聽
useEffect(() => {
  if (categoryRevision > 0) loadCategories();
}, [categoryRevision]);
```

### 11.8 請求體完整性

> 用戶選擇的字段必須全部傳入 API，用 TypeScript interface 約束請求體防止遺漏。

```typescript
// ❌ 支付方式 UI 存在，但請求體沒傳 payMethod
// ✅ 用 interface 類型約束確保字段全部傳入
interface CreateOrderRequest {
  items: OrderItem[]
  payMethod: 'wechat' | 'points' | 'mixed'
}
```

---

## 規則溯源要求

當回覆明確受到本規則約束時，在回覆末尾聲明：

```
> 📋 本回復遵循規則：`frontend-style.md` - [具體章節]
```

示例：
```
> 📋 本回復遵循規則：`frontend-style.md` - UI 視覺風格
> 📋 本回復遵循規則：`frontend-style.md` - Vue 編碼規範
```

---

## 參考資料

- [Vue 3 官方文件](https://vuejs.org/)
- [Vue 風格指南](https://vuejs.org/style-guide/)
- [Element Plus](https://element-plus.org/)
- [Pinia 官方文件](https://pinia.vuejs.org/)
- [TypeScript 官方文件](https://www.typescriptlang.org/)
