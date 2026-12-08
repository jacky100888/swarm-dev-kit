# uni-app / 小程序常見陷阱

> 針對 uni-app 開發中容易忽略的平台差異和反模式。

---

## 1. 禁止對框架返回的陣列調用變更方法

`getCurrentPages()` 返回的是框架內部頁面棧引用，調用 `pop()`/`splice()`/`shift()` 會直接修改頁面棧。

```typescript
// ❌ pop() 會刪除頁面棧最後一個元素
const pages = getCurrentPages()
const currentPage = pages.pop()  // 變更了頁面棧！

// ✅ 用索引讀取，不修改原陣列
const pages = getCurrentPages()
const currentPage = pages[pages.length - 1]
```

**通用原則**：框架返回的陣列/對象視為只讀，不調用變更方法。

---

## 2. Storage 清理必須在解析成功之後

`removeStorageSync` 放在 `finally` 或 `try` 塊頂部會導致：解析失敗時資料已被刪除，用戶無法重試。

```typescript
// ❌ 解析失敗時資料已丟失，用戶無法重試
const raw = uni.getStorageSync('order_confirm_items')
uni.removeStorageSync('order_confirm_items')  // 先刪再解析
const items = JSON.parse(raw)  // 如果這裡拋異常，資料已丟

// ❌ finally 中刪除同樣有問題
try {
  const raw = uni.getStorageSync('order_confirm_items')
  const items = JSON.parse(raw)
} finally {
  uni.removeStorageSync('order_confirm_items')  // 解析失敗也刪
}

// ✅ 僅在成功解析後刪除
const raw = uni.getStorageSync('order_confirm_items')
let items: OrderItem[]
try {
  items = JSON.parse(raw)
} catch (e) {
  uni.showToast({ title: '資料異常，請返回重試', icon: 'none' })
  return
}
// 解析成功，安全刪除
uni.removeStorageSync('order_confirm_items')
```

---

## 3. onMounted + onShow 雙觸發問題

uni-app 頁面首次加載時，`onMounted` 和 `onShow` **都會觸發**。資料加載放兩處會導致雙重請求。

```typescript
// ❌ 首次加載會觸發兩次 fetchProducts
onMounted(() => {
  fetchProducts(true)  // 第 1 次
})

onShow(() => {
  fetchProducts(true)  // 第 2 次（首次也觸發）
})

// ✅ 資料加載只放 onShow（覆蓋首次 + 返回刷新）
// onMounted 僅做一次性初始化（如事件監聽、DOM 操作）
onMounted(() => {
  // 一次性初始化，如註冊事件監聽
})

onShow(() => {
  fetchProducts(true)  // 首次 + 每次返回都刷新
})
```

| 鉤子 | 用途 | 觸發時機 |
|------|------|---------|
| `onMounted` | 一次性初始化（事件監聽、DOM） | 頁面創建時 1 次 |
| `onShow` | 資料加載、狀態刷新 | 頁面創建 + 每次從後臺/子頁面返回 |
| `onLoad` | 接收頁面參數 | 頁面創建時 1 次（早於 onMounted） |

---

## 4. 前端校驗應鏡像後端約束

後端有校驗（如 `@Min(1)`、`stock` 上限），前端必須做相同校驗提前攔截，避免用戶等待網路往返才看到錯誤。

```typescript
// ❌ 僅檢查 stock <= 0，未驗證用戶選擇數量
function handleBuy() {
  if (product.value.stock <= 0) {
    uni.showToast({ title: '商品已售罄', icon: 'none' })
    return
  }
  createOrder({ quantity: quantity.value })  // quantity 可能 > stock
}

// ✅ 鏡像後端校驗：數量 >= 1 且 <= 庫存
function handleBuy() {
  if (product.value.stock <= 0) {
    uni.showToast({ title: '商品已售罄', icon: 'none' })
    return
  }
  if (quantity.value < 1) {
    uni.showToast({ title: '數量不能小於 1', icon: 'none' })
    return
  }
  if (quantity.value > product.value.stock) {
    uni.showToast({ title: `庫存不足，剩餘 ${product.value.stock} 件`, icon: 'none' })
    return
  }
  createOrder({ quantity: quantity.value })
}
```

**原則**：前端校驗是用戶體驗優化，後端校驗是安全保障，兩者都不可省略。

---

## 規則溯源

```
> 📋 本回復遵循：`frontend-dev/miniapp-pitfalls.md` - [具體章節]
```
