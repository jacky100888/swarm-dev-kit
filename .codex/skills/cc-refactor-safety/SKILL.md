---
name: cc-refactor-safety
description: 當用戶要求重構程式碼（提取組件、合併重複邏輯、重命名變量、優化結構）時觸發。提供重構安全檢查清單，防止丟失原始上下文。
---

# 重構安全規範

## 觸發場景

- 用戶說"重構"、"提取"、"合併"、"優化結構"、"簡化程式碼"
- 涉及表格列、資料結構、配置項的修改
- 合併條件分支（if/else/switch）

---

## 重構流程

### 1. 讀取原始程式碼（必須）

**不要憑記憶或推測重構**，必須完整讀取原始程式碼：

```bash
# 讀取完整文件
Read: file_path="src/views/Order.vue"

# 如果是條件分支，讀取所有分支的程式碼
Grep: pattern="if.*健康雲" -A 50 -B 5
Grep: pattern="else" -A 50 -B 5
```

**常見錯誤**：
- ❌ 只讀一個分支，推測其他分支
- ❌ 憑記憶重構表格列
- ❌ 假設兩個條件分支結構相似

---

### 2. 製作對比清單

#### 表格重構示例

**原始程式碼（健康雲租戶）**：
```
列1: 訂單編號
列2: 訂單日期
列3: 材料名稱
列4: 材料數量
列5: 單價
列6: 金額
```

**原始程式碼（非健康雲租戶）**：
```
列1: 訂單編號
列2: 創建時間
列3: 材料名稱
列4: 單價
列5: 金額
```

**對比清單**：

| 健康雲 | 非健康雲 | 狀態 |
|--------|---------|------|
| 訂單編號 | 訂單編號 | ✅ 一致 |
| 訂單日期 | 創建時間 | ⚠️ 名稱不同 |
| 材料名稱 | 材料名稱 | ✅ 一致 |
| 材料數量 | - | ❌ 非健康雲無此列 |
| 單價 | 單價 | ✅ 一致 |
| 金額 | 金額 | ✅ 一致 |

#### 資料結構重構示例

**原始接口**：
```typescript
interface Order {
  id: string
  date: string
  items: Item[]
  total: number
}
```

**重構後接口**：
```typescript
interface Order {
  id: string
  createdAt: string  // 重命名：date → createdAt
  items: Item[]
  total: number
}
```

**對比清單**：
- ✅ 字段數量一致（4 個）
- ⚠️ 字段重命名：date → createdAt
- ✅ 字段順序一致
- ✅ 字段類型一致

---

### 3. 驗證檢查點

重構完成後，必須逐項檢查：

#### 表格重構檢查

- [ ] 列數一致（原始 6 列 → 重構後 6 列）
- [ ] 列順序一致（第 1 列是訂單編號，第 2 列是日期...）
- [ ] 列名一致（或有明確映射關係）
- [ ] 沒有遺漏列
- [ ] 沒有多餘列

#### 條件分支檢查

- [ ] 所有 if/else/switch 分支都已處理
- [ ] 每個分支的邏輯與原始程式碼一致
- [ ] 沒有假設某個分支與另一個分支相似

#### 資料結構檢查

- [ ] 字段數量一致
- [ ] 字段類型一致
- [ ] 字段順序一致（如果順序重要）
- [ ] 沒有遺漏字段

---

### 4. 輸出格式

重構完成後，輸出對比清單：

```markdown
## 重構對比

### 原始結構（健康雲租戶）
- 列1: 訂單編號
- 列2: 訂單日期
- 列3: 材料名稱
- 列4: 材料數量
- 列5: 單價
- 列6: 金額

### 原始結構（非健康雲租戶）
- 列1: 訂單編號
- 列2: 創建時間
- 列3: 材料名稱
- 列4: 單價
- 列5: 金額

### 重構後結構
- 列1: 訂單編號
- 列2: 日期（健康雲顯示"訂單日期"，非健康雲顯示"創建時間"）
- 列3: 材料名稱
- 列4: 材料數量（僅健康雲顯示）
- 列5: 單價
- 列6: 金額

### 變更說明
- 合併：訂單日期 + 創建時間 → 日期（條件顯示）
- 條件顯示：材料數量僅在健康雲租戶顯示
- 刪除：無
- 新增：無
```

---

## 常見陷阱

### 1. 假設驅動重構

**錯誤示例**：
```javascript
// 只讀了健康雲租戶的程式碼
if (isHealthCloud) {
  columns = ['訂單編號', '訂單日期', '材料名稱', '材料數量', '單價', '金額']
}

// ❌ 假設非健康雲租戶只是列名不同
else {
  columns = ['訂單編號', '創建時間', '材料名稱', '材料數量', '單價', '金額']
}
```

**正確做法**：
```javascript
// 讀取兩個分支的原始程式碼
if (isHealthCloud) {
  columns = ['訂單編號', '訂單日期', '材料名稱', '材料數量', '單價', '金額']
} else {
  // 非健康雲租戶沒有"材料數量"列
  columns = ['訂單編號', '創建時間', '材料名稱', '單價', '金額']
}
```

### 2. 記憶重構

**錯誤示例**：
```javascript
// ❌ 憑記憶重構，沒有讀取原始程式碼
const columns = ['訂單編號', '材料名稱', '單價', '金額', '訂單日期']
```

**正確做法**：
```javascript
// ✅ 讀取原始程式碼，確認列順序
Read: file_path="src/views/Order.vue"
// 原始程式碼：['訂單編號', '訂單日期', '材料名稱', '材料數量', '單價', '金額']
const columns = ['訂單編號', '訂單日期', '材料名稱', '材料數量', '單價', '金額']
```

### 3. 跳過驗證

**錯誤示例**：
```javascript
// 重構完成，直接提交
// ❌ 沒有驗證列數、列順序、列名
```

**正確做法**：
```markdown
## 驗證清單
- [x] 列數一致：原始 6 列 → 重構後 6 列
- [x] 列順序一致：訂單編號、訂單日期、材料名稱、材料數量、單價、金額
- [x] 列名一致：完全一致
- [x] 沒有遺漏列
- [x] 沒有多餘列
```

### 5. 提取子模組導致循環依賴

**場景**：從大服務/組件拆分子模組時，子模組需要回調父模組的方法

#### ⚠️ 預檢流程（拆分前必須執行）

**先提取共享方法，再拆分子服務**：
```
拆分前：
1. 掃描父服務，識別被多個子服務調用的工具方法
2. 將這些方法提取到獨立 Helper/Utils 類
3. 然後再拆分子服務（此時子服務依賴 Helper，不依賴父服務）

❌ 錯誤順序：拆分子服務 → 發現循環依賴 → 修復
✅ 正確順序：提取共享方法 → 拆分子服務 → 無循環依賴
```

#### ⚠️ 重複模式警告

**如果第一個子服務提取時已出現循環依賴，後續所有子服務提取必須先檢查相同問題**：
```
真實案例：
- ReportService → 提取 ReportInvoiceService → 循環依賴（resolveTenantIds）
- ReportService → 提取 ReportPaymentService → 同樣的循環依賴！
根因：resolveTenantIds() 留在 ReportService，所有子服務都需要它
修復：應在第一次發現時就提取 TenantHelper，避免後續重複犯錯
```

**錯誤示例**：
```java
// ❌ ReportService 拆分出 ReportInvoiceService
// 但 ReportInvoiceService 又需要調用 ReportService.resolveTenantIds()
@Service
@RequiredArgsConstructor
public class ReportInvoiceService {
    private final ReportService reportService; // 循環依賴！
}
```

**正確做法（按優先級）**：
```java
// ✅ 方案1：提取公共方法到獨立工具類（推薦）
@Component
public class TenantHelper {
    public List<Long> resolveTenantIds(Long tenantId) { ... }
}

// ✅ 方案2：@Lazy 字段注入（應急）
@Service
public class ReportInvoiceService {
    @Autowired @Lazy
    private ReportService reportService;
}

// ✅ 方案3：函數式回調
public void process(Function<Long, List<Long>> tenantResolver) { ... }
```

**檢查清單**：
- [ ] **預檢**：父服務中是否有被多個子服務調用的工具方法？是 → 先提取到獨立類
- [ ] **重複檢查**：本次拆分是否與之前的拆分有相同的回調依賴？
- [ ] 畫依賴圖：拆分後是否存在 A → B → A 的循環？
- [ ] 依賴方向是否單向：父 → 子（禁止子 → 父）
- [ ] Spring Boot 3.x 預設禁止構造器循環依賴

**不僅限於 Spring**：
- Go：包級循環引用（編譯錯誤）→ 提取公共包
- Vue：組件循環引用 → 非同步組件或提取公共邏輯到 composables
- TypeScript：模組循環引用 → 提取公共模組

---

### 6. 提取狀態管理時的初始化衝突

**場景**：將組件內的 state 提取到自定義 Hook/composable/Service 時，封裝的 open 方法添加了初始化邏輯，覆蓋了調用方預設的狀態

**真實案例**：
```tsx
// 重構前：調用方直接控制狀態，時序正確
setMarkPaidText(selectedOrderNumbers)  // 1. 設置訂單號
setMarkPaidModalVisible(true)          // 2. 打開彈窗 ✅

// 重構後：提取到 useOrderModals hook
const openMarkPaidModal = () => {
  setMarkPaidText('')           // ❌ 清空了調用方剛設置的值！
  setMarkPaidModalVisible(true)
}

// 調用方：
setMarkPaidText(selectedOrderNumbers)  // 1. 設置訂單號
openMarkPaidModal()                    // 2. 內部又清空了 → 彈窗空白
```

**正確做法**：
```tsx
// ✅ 方案1：open 方法接受參數
const openMarkPaidModal = (initialText?: string) => {
  if (initialText !== undefined) setMarkPaidText(initialText)
  setMarkPaidModalVisible(true)
}

// ✅ 方案2：初始化放在 close 而非 open
const closeMarkPaidModal = () => {
  setMarkPaidText('')  // 關閉時清空是安全的
  setMarkPaidModalVisible(false)
}
```

**檢查清單**：
- [ ] 提取 open/show 方法時，檢查調用方是否在 open 之前設置了狀態
- [ ] open 方法中的初始化邏輯是否會覆蓋調用方預設的值
- [ ] 初始化/清空邏輯應放在 close 而非 open
- [ ] 如果 open 需要初始化，應通過參數傳入而非內部硬編碼

**適用範圍**：
- React：useState → useXxxModal hook
- Vue：ref → useXxxDialog composable
- Java：Service 方法添加預設值邏輯

---

### 7. UI 組件重構時的佈局結構丟失

**場景**：重構 Modal/Dialog/Drawer 等容器組件時，將複雜的 title/header/footer 簡化，導致按鈕佈局和功能丟失

**真實案例**：
```tsx
// 重構前：title 包含條件渲染的按鈕
<Modal
  title={
    <div className="flex justify-between">
      <span>發票詳情</span>
      {!editMode && <Button icon={<EditOutlined />}>編輯發票</Button>}
      {editMode && (
        <Space>
          <Button icon={<CloseOutlined />}>取消</Button>
          <Button type="primary" icon={<SaveOutlined />}>保存</Button>
        </Space>
      )}
    </div>
  }
  footer={[
    <Button key="download" type="primary" icon={<DownloadOutlined />}>
      下載原始PDF
    </Button>,
    <Button key="close">關閉</Button>,
  ]}
/>

// ❌ 重構後：title 簡化為純文本，footer 按鈕被替換
<Modal
  title={`發票詳情 - ${invoice?.invoiceNumber}`}  // 丟失編輯/取消/保存按鈕
  footer={[
    <button key="edit">編輯</button>,   // 降級為原生 button + 丟失"下載PDF"
    <button key="close">關閉</button>,
  ]}
/>
```

**檢查清單**：
- [ ] title/header/footer 的 JSX 結構是否與原始程式碼一致
- [ ] 條件渲染的按鈕（`{condition && <Button>}`）是否都保留
- [ ] 按鈕數量是否一致（重構前 N 個 → 重構後 N 個）
- [ ] 組件庫組件是否保持（Ant Design `<Button>` 不能降級為 `<button>`）
- [ ] 功能按鈕是否遺漏（如"下載"、"導出"等）

**適用範圍**：
- React：Modal、Dialog、Drawer 的 title/footer
- Vue：el-dialog、el-drawer 的 header/footer 插槽
- 任何包含條件渲染按鈕的 UI 容器組件

---

### 8. 複雜渲染邏輯被簡化替換

**場景**：重構表格列或組件時，將複雜的 render 函數（JSON 解析、條件格式化、diff 對比）替換為簡單文本顯示，導致功能降級

**真實案例**：
```tsx
// 重構前：~80 行的複雜 render，從 beforeValue/afterValue JSON 解析渲染 diff
{
  title: '變更詳情',
  key: 'changeDetails',
  render: (_, record) => {
    const oldValues = JSON.parse(record.beforeValue)
    const newValues = JSON.parse(record.afterValue)
    // ... 字段對比、顏色標記、條件渲染（新增/刪除/更新）
    return <div>{changedKeys.map(key => (
      <div>{translateFieldName(key)}: {oldValue} → {newValue}</div>
    ))}</div>
  }
}

// ❌ 重構後：簡化為讀取一個資料庫中為空的字段
{
  title: '變更摘要',
  dataIndex: 'changeSummary',  // 資料庫中此字段為空！
  render: (val) => val || '-'  // 全部顯示 -
}
```

**檢查清單**：
- [ ] 原始 render 函數超過 20 行或包含 JSON 解析？→ 不能簡化為簡單文本
- [ ] 重構後使用的字段（changeSummary）在資料庫中是否有資料？
- [ ] 渲染效果是否等價（顏色標記、diff 對比、條件顯示）
- [ ] 資料源是否一致（beforeValue/afterValue vs changeSummary）

**適用範圍**：
- 表格列的 render 函數重構
- 列表項的自定義渲染重構
- 任何包含 JSON 解析、條件格式化的渲染邏輯

---

### 4. 字段名推測重構（極其隱蔽）

**場景**：類型定義中有多個相似字段，重構時選錯了

**錯誤示例**：
```typescript
// 類型定義
interface InvoiceHistory {
  changedAt?: string  // 可選字段
  createdAt: string   // 必填字段
  changeType?: string // 錯誤字段
  operationType: string // 正確字段
}

// ❌ 根據類型定義推測，選擇了可選字段
dataIndex: 'changedAt'  // 可能為 undefined → Invalid Date
dataIndex: 'changeType' // 字段不存在 → 顯示為空

// ❌ 枚舉映射不完整
typeMap: {
  CREATE: { text: '創建', color: 'green' },
  UPDATE: { text: '更新', color: 'blue' },
  DELETE: { text: '刪除', color: 'red' },
  // 遺漏了 UPLOAD、OCR_START、OCR_SUCCESS 等 7 個類型
}
```

**正確做法**：
```typescript
// ✅ 查看原始程式碼的實際使用
git show HEAD~1:src/components/InvoiceHistoryTab.tsx

// 原始程式碼使用 createdAt（必填）和 operationType（正確）
dataIndex: 'createdAt'
dataIndex: 'operationType'

// 原始程式碼有 10 個枚舉類型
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

// ✅ 防禦性編程
render: (val: string) => {
  if (!val) return '-'
  try {
    return new Date(val).toLocaleString('zh-CN')
  } catch {
    return val
  }
}
```

**檢查清單**：
- [ ] 查看原始程式碼的實際字段名（不要只看類型定義）
- [ ] 優先使用必填字段，避免可選字段
- [ ] 枚舉映射必須完整（對照原始程式碼逐個檢查）
- [ ] 運行時測試（TypeScript 無法檢測字段名錯誤）
- [ ] 防禦性編程（if (!val) return '-'）

**為什麼 TypeScript 無法檢測**：
```typescript
// ❌ TypeScript 不會報錯（changedAt 在類型定義中存在）
dataIndex: 'changedAt'  // 類型檢查通過
render: (val: string) => new Date(val).toLocaleString()
// 運行時：val 為 undefined → Invalid Date
```

---

## 陷阱 #9: 散彈式修復（Shotgun Fix）

**場景**: 同一個問題在多個文件中重複出現，修復時逐個文件加相同的補丁程式碼，而不是抽取共享邏輯

### 問題根因

當一個橫切關注點（如圖片 URL 補全、金額格式化、權限校驗）散落在多個 Service 中時，修復者容易"哪裡報錯修哪裡"，最終在 5+ 個文件裡各寫一份幾乎相同的方法。

### 錯誤示例

```java
// ❌ 錯誤: 7 個 Service 各寫一份 resolveImageUrl
// ProductService.java
private String resolveImageUrl(String url) {
    if (url == null || url.startsWith("http")) return url;
    return minioService.getPresignedUrl(url, 60 * 24 * 7);
}

// MiniProductService.java — 又寫一份
private String resolveImageUrl(String url) { /* 同樣邏輯 */ }

// CartService.java — 又寫一份
private String resolveImageUrl(String url) { /* 同樣邏輯 */ }

// MiniOrderService.java — 又寫一份...
// MiniappHomeService.java — 又寫一份...
// ProductImageService.java — 又寫一份...
```

### 正確做法

```java
// ✅ 正確: 先全域掃描，再抽取共享工具，一次性補齊
// 第 1 步: 全域掃描受影響的位置
// Grep: pattern="getImageUrl|mainImage|imageUrl" type="java"

// 第 2 步: 抽取共享工具類
@Component
public class ImageUrlResolver {
    private final MinioService minioService;

    public String resolve(String imageUrl) {
        if (imageUrl == null || imageUrl.isBlank()) return imageUrl;
        if (imageUrl.startsWith("http://") || imageUrl.startsWith("https://")) {
            return imageUrl;
        }
        return minioService.getPresignedUrl(imageUrl, 60 * 24 * 7);
    }
}

// 第 3 步: 所有 Service 統一注入並使用
```

### 識別信號

當你發現以下情況時，應該停下來考慮是否在做散彈式修復：

| 信號 | 說明 |
|------|------|
| 同一個 private 方法在 3+ 個類裡出現 | 應抽成共享工具 |
| 修復一個接口後，用戶又報另一個接口同樣的問題 | 應先全域掃描再一次性修 |
| 修復 diff 裡有 5+ 個文件的相同改動模式 | 應抽取公共邏輯 |

### 檢查清單

- [ ] 修復前是否先做了全域掃描（grep），確認所有受影響的位置
- [ ] 同一修復模式是否出現在 3+ 個文件中（如果是，應抽取共享方法）
- [ ] 是否一次性補齊所有受影響的鏈路（而非等用戶逐個報）
- [ ] 新增的共享工具方法是否有明確的職責邊界和命名

---

## 陷阱 #10: 位置對應集合的去重/過濾錯位

**場景**: 多條 list 在最終輸出中按索引位置一一對應（如 `[公司, 單號]` / `[姓名, 年齡]` / `[字段名, 字段值]` / `[問題, 答案]`），重構時只對其中一條 `distinct()` / `filter()` / `sorted()`，其他不動 → 長度變了，索引錯位，輸出資料徹底亂套。

### 問題根因

程式碼裡兩條 `List` 看似獨立，但語義上是 zip 關係。開發者以為"去重讓結果更乾淨"，但實際上破壞了"第 i 個公司對應第 i 個單號"的隱式契約。這種錯誤特別隱蔽：

- 單元測試經常沒覆蓋（多包裹同公司的情況）
- 編譯/類型檢查不會報錯（兩條 list 類型一致）
- 測試資料巧合地都不重複時，根本看不出來
- 只有真實業務資料出現重複時才爆雷（`順豐:1, 圓通:2, 順豐:3` → 公司 `順豐;圓通`、單號 `1;2;3`）

### 錯誤示例（來自真實 review）

```java
// ❌ 錯誤: companies 去重，numbers 不去重，破壞索引對應
List<String> companies = packages.stream()
    .map(ShippingPackage::getCompany)
    .filter(StringUtils::hasText)
    .distinct()
    .collect(Collectors.toList());
List<String> numbers = packages.stream()
    .map(ShippingPackage::getTrackingNo)
    .collect(Collectors.toList());

writeRow(sheet, "快遞公司", String.join(";", companies));
writeRow(sheet, "快遞單號", String.join(";", numbers));
// packages = [順豐:SF1, 圓通:YT2, 順豐:SF3]
// companies = "順豐;圓通" (2 段)
// numbers   = "SF1;SF2;SF3" (3 段)
// 微信側導入時按位置匹配 → 圓通 ↔ SF2，順豐 ↔ SF3，物流錯亂
```

### 正確做法

#### 方案 A：對齊操作（最小改動）

要麼兩條 list 一起 distinct/filter，要麼都不動：

```java
// ✅ 都不去重，保留所有包裹按順序對應
List<String> companies = packages.stream()
    .map(ShippingPackage::getCompany)
    .collect(Collectors.toList());
List<String> numbers = packages.stream()
    .map(ShippingPackage::getTrackingNo)
    .collect(Collectors.toList());

if (companies.stream().distinct().count() == 1) {
    writeRow(sheet, "快遞公司", companies.get(0));
} else {
    writeRow(sheet, "快遞公司", String.join(";", companies));
}
writeRow(sheet, "快遞單號", String.join(";", numbers));
```

#### 方案 B：改用配對結構（推薦，從根上消除問題）

把"兩條並行 list"改成"一條 list of Pair/Record"，索引對應關係由語言保證：

```java
public record ShippingPackage(String company, String trackingNo) {}

List<ShippingPackage> packages = order.getPackages();

String companyValue = packages.size() == 1
    ? packages.get(0).company()
    : packages.stream().map(ShippingPackage::company).collect(joining(";"));
String numberValue = packages.stream()
    .map(ShippingPackage::trackingNo)
    .collect(joining(";"));
```

任何後續操作（filter、sorted、partition）都作用在整個 record 上，不會出現單字段被改而其他字段不動的情況。

### 何時用哪個

| 場景 | 推薦方案 |
|------|---------|
| 現有程式碼只是臨時拼接，改動成本高 | 方案 A：對齊操作 |
| 這兩個字段在多處一起出現，或後續可能加更多字段 | 方案 B：配對結構 |
| 字段超過 3 個還按位置對應 | 必須用方案 B（再多就讀不懂了） |

### 檢查清單

- [ ] 是否存在 2 條以上的 list 在最終輸出/拼接時按索引位置對應
- [ ] 重構時是否只對其中一條做了 distinct/filter/sorted（破壞對齊）
- [ ] 是否考慮過改用 `List<Pair>` / `List<Record>` 從根上消除並行 list
- [ ] 測試資料是否覆蓋了"重複值"場景（同公司多包裹、同名多記錄）

### 多語言示例

完整的 Java（Stream + Record）/ Go（slice + struct）/ TypeScript（Array + interface）實現示例見 `references/multi-lang-examples.md`。

---

## 規則溯源

```
> 📋 本回復遵循：`cc-refactor-safety` - [章節]
```
