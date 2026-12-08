---
name: cc-field-mapping-safety
description: 當重構涉及字段映射（dataIndex、枚舉映射、類型轉換）時觸發。防止字段名推測錯誤，確保字段映射的正確性。
---

# 字段映射安全規範

## 觸發場景

- 重構表格列定義（dataIndex、columns）
- 重構枚舉類型映射（typeMap、statusMap）
- 重構資料轉換邏輯（render 函數、formatter）
- 類型定義中有多個相似字段（changedAt vs createdAt）

---

## 核心原則

**不要根據類型定義推測字段名，必須查看原始程式碼的實際使用**

---

## 檢查清單

### 1. 字段名驗證

- [ ] 查看原始程式碼的 dataIndex
- [ ] 查看後端 API 返回的實際字段名
- [ ] 優先使用必填字段，避免可選字段
- [ ] 注意字段名的細微差異（changedAt vs createdAt、changeType vs operationType）

### 2. 枚舉映射驗證

- [ ] 對照原始程式碼，逐個檢查枚舉值
- [ ] 確保映射完整（不遺漏任何枚舉值）
- [ ] 檢查枚舉值的拼寫（UPLOAD vs Upload）
- [ ] 檢查枚舉值的顏色、文本是否一致

### 3. 運行時測試

- [ ] TypeScript 類型檢查通過（必要但不充分）
- [ ] 在實際環境中測試功能
- [ ] 檢查是否顯示 "Invalid Date"、"undefined"、空白
- [ ] 檢查枚舉值是否都有對應的映射

---

## 常見陷阱

### 陷阱 1: 類型定義有歧義

**場景**：類型定義中有多個相似字段

```typescript
interface InvoiceHistory {
  changedAt?: string  // 可選字段
  createdAt: string   // 必填字段
  changeType?: string // 錯誤字段
  operationType: string // 正確字段
}
```

**錯誤做法**：
```typescript
// ❌ 根據類型定義推測，選擇了可選字段
dataIndex: 'changedAt'  // 可能為 undefined → Invalid Date
dataIndex: 'changeType' // 字段不存在 → 顯示為空
```

**正確做法**：
```typescript
// ✅ 查看原始程式碼的實際使用
git show HEAD~1:src/components/InvoiceHistoryTab.tsx

// 原始程式碼使用 createdAt（必填）和 operationType（正確）
dataIndex: 'createdAt'
dataIndex: 'operationType'
```

### 陷阱 2: 枚舉映射不完整

**場景**：重構時遺漏部分枚舉值

**錯誤做法**：
```typescript
// ❌ 只保留了 3 個類型
typeMap: {
  CREATE: { text: '創建', color: 'green' },
  UPDATE: { text: '更新', color: 'blue' },
  DELETE: { text: '刪除', color: 'red' },
}
```

**正確做法**：
```typescript
// ✅ 查看原始程式碼，確保完整
git show HEAD~1:src/components/InvoiceHistoryTab.tsx

// 原始程式碼有 10 個類型
typeMap: {
  UPLOAD: { text: '上傳發票', color: 'blue' },
  OCR_START: { text: '開始OCR', color: 'cyan' },
  OCR_SUCCESS: { text: 'OCR成功', color: 'green' },
  OCR_FAILED: { text: 'OCR失敗', color: 'red' },
  OCR_RETRY: { text: '重試OCR', color: 'orange' },
  MANUAL_EDIT: { text: '手動編輯', color: 'orange' },
  LINK_ORDER: { text: '關聯訂單', color: 'purple' },
  UNLINK_ORDER: { text: '取消關聯', color: 'magenta' },
  FIELD_CONFIRM: { text: '確認字段', color: 'green' },
  DELETE: { text: '刪除發票', color: 'red' },
}
```

### 陷阱 3: TypeScript 無法檢測

**場景**：字段名錯誤但 TypeScript 不報錯

```typescript
// ❌ TypeScript 不會報錯（changedAt 在類型定義中存在）
dataIndex: 'changedAt'  // 類型檢查通過
render: (val: string) => new Date(val).toLocaleString()
// 運行時：val 為 undefined → Invalid Date
```

**正確做法**：
```typescript
// ✅ 運行時測試 + 防禦性編程
dataIndex: 'createdAt'
render: (val: string) => {
  if (!val) return '-'
  try {
    return new Date(val).toLocaleString('zh-CN')
  } catch {
    return val
  }
}
```

### 陷阱 4: rowKey 使用可選字段

**場景**：rowKey 使用了可能為 undefined 的字段

**錯誤做法**：
```typescript
// ❌ changedAt 可能為 undefined
rowKey={(record, index) => `${record.changedAt}-${index}`}
// 結果：undefined-0, undefined-1 → key 重複
```

**正確做法**：
```typescript
// ✅ 使用必填字段 id
rowKey={(record) => record.id}
```

### 陷阱 5: 同步覆蓋時未考慮"源端缺失"和"人工調整"

**場景**：從外部源（雷珏、ERP、CRM）定時/手動同步資料到本系統，每次同步都直接覆蓋目標字段。

#### 風險 5.1：源端字段為 null/缺失 → 清空目標端已有值

```java
// ❌ 源端這次沒返回 categoryId，目標端 categoryId 被清成 null
public void syncFromExternal(ExternalDetail detail) {
    Product product = productRepository.findById(detail.getProductId()).orElseThrow();
    Long categoryId = resolveCategory(detail);  // 可能返回 null
    product.setCategoryId(categoryId);  // null 也覆蓋 → 用戶之前手動設置的分類被清空
    productRepository.save(product);
}

// ✅ 源端缺失則不覆蓋
public void syncFromExternal(ExternalDetail detail) {
    Product product = productRepository.findById(detail.getProductId()).orElseThrow();
    Long categoryId = resolveCategory(detail);
    if (categoryId != null && !Objects.equals(product.getCategoryId(), categoryId)) {
        product.setCategoryId(categoryId);
        productRepository.save(product);
    }
}
```

#### 風險 5.2：用戶手動調整後被下一次同步覆蓋

**場景**：用戶在系統裡把雷珏導入的商品分類從「家居」改到「辦公用品」，下次雷珏導入又強制覆蓋回「家居」→ 用戶操作被悄悄丟棄。

**伴隨策略（last-sync-value pattern）**：在 mapping 表裡記錄"上次同步時給目標端的值"，再覆蓋前判斷目標端是否仍等於該值。如果不等說明用戶手動改過，跳過覆蓋。

```java
// 1. mapping 表新增 last_category_id 字段
@Entity
public class LeijueProductMapping {
    private Long productId;
    private Long lastCategoryId;  // 上次同步時設置的 categoryId
    // ...
}

// 2. 同步時按"伴隨策略"判定
private boolean syncCategoryField(Product product, Long newCategoryId, Long lastCategoryId) {
    if (newCategoryId == null) return false;  // 源缺失不動（風險 5.1）

    boolean isInitial = product.getCategoryId() == null;
    boolean followingLastSync = Objects.equals(product.getCategoryId(), lastCategoryId);

    if (isInitial || followingLastSync) {
        product.setCategoryId(newCategoryId);
        return true;
    } else {
        log.info("跳過覆蓋，目標已被人工調整: productId={}, current={}, lastSync={}, source={}",
                product.getId(), product.getCategoryId(), lastCategoryId, newCategoryId);
        return false;
    }
}

// 3. 同步成功後更新 lastCategoryId
if (newCategoryId != null) {
    mapping.setLastCategoryId(newCategoryId);
}
```

#### 決策矩陣

| 源端值 | 目標當前值 == lastSyncValue | 決策 |
|--------|----------------------------|------|
| null | 任意 | **不動**（源缺失不清空） |
| 有值 | true（仍是上次同步值） | **覆蓋**（用戶未改過，跟隨同步） |
| 有值 | false（與上次不一致） | **跳過**（用戶改過，不要覆蓋） |
| 有值 | 目標為 null | **覆蓋**（首次同步） |

#### 何時不需要伴隨策略

- 不可由用戶編輯的字段（如外部唯一 ID、訂單號、外部狀態碼）：直接覆蓋即可
- 計算字段（如統計快照）：每次重算覆蓋
- 主資料強一致場景（如供應商目錄）：明確以外部為準

#### 檢查清單

- [ ] 同步流程裡寫 `entity.setXxx(newValue)` 前是否有 null 判斷
- [ ] 源端字段為 null 時是否會錯誤清空目標端
- [ ] 用戶可編輯的字段是否考慮"人工調整不被覆蓋"
- [ ] 需要伴隨策略的字段是否在 mapping 表裡有 `last_xxx` 列
- [ ] 跳過同步時是否打 `log.info` 便於排查

---

## 驗證流程

### 1. 靜態檢查

```bash
# TypeScript 類型檢查
npm run type-check

# ESLint 檢查
npm run lint
```

### 2. 運行時測試

- [ ] 在開發環境中測試功能
- [ ] 檢查是否顯示 "Invalid Date"
- [ ] 檢查是否顯示 "undefined" 或空白
- [ ] 檢查枚舉值是否都有對應的映射
- [ ] 檢查 rowKey 是否唯一

### 3. 對比驗證

```bash
# 查看原始程式碼
git show HEAD~1:src/components/InvoiceHistoryTab.tsx

# 製作對比清單
| 字段 | 原始程式碼 | 重構後 | 狀態 |
|------|---------|--------|------|
| 時間字段 | createdAt | changedAt | ❌ 錯誤 |
| 操作類型 | operationType | changeType | ❌ 錯誤 |
| 枚舉映射 | 10 個 | 3 個 | ❌ 不完整 |
| rowKey | record.id | record.changedAt | ❌ 錯誤 |
```

---

## 防禦性編程

### 1. 可選字段處理

```typescript
// ✅ 檢查字段是否存在
render: (val: string) => {
  if (!val) return '-'
  return val
}
```

### 2. 日期格式化

```typescript
// ✅ 捕獲異常
render: (val: string) => {
  if (!val) return '-'
  try {
    return new Date(val).toLocaleString('zh-CN', {
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      hour12: false,
    })
  } catch {
    return val
  }
}
```

### 3. 枚舉映射

```typescript
// ✅ 提供預設值
render: (type: string) => {
  const config = typeMap[type] || { text: type, color: 'default' }
  return <Tag color={config.color}>{config.text}</Tag>
}
```

---

## 規則溯源

```
> 📋 本回復遵循：`cc-field-mapping-safety` - [章節]
```
