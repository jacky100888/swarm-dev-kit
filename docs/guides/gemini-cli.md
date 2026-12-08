
---

# Part 2: Gemini CLI 配置（前端設計）

> **定位**：Gemini CLI 專注於前端設計和開發，技術棧為 Vue 3 + TypeScript + Element Plus。

---

## 1. 快速開始

### 1.1 零費力（自動生效）- GEMINI.md

**你需要做什麼：什麼都不用做**

GEMINI.md 自動加載，提供以下保護：

| 規則 | 作用 |
|------|------|
| UI 風格約束 | 禁止霓虹漸變、玻璃擬態、賽博風 |
| 程式碼質量 | 完整實現，禁止 MVP/佔位/TODO |
| 中文交流 | 統一使用中文回覆和註釋 |
| MCP 工具指南 | 規範工具調用，避免濫用 |

**效果示例**：
- Gemini 不會生成"AI 風格"的炫酷 UI
- 預設使用 Element Plus 主題，保持企業後臺風格
- 自動使用 Composition API + TypeScript

### 1.2 低費力（自動觸發）- Skills

**你需要做什麼：正常寫程式碼**

修改對應語言的文件或調整頁面佈局時，Gemini 會自動激活對應技能（獨立維護在 `.gemini/skills/`，語義與其他工具保持一致）：

| 技能 | 觸發條件 | 提供的幫助 |
|------|---------|-----------|
| `frontend-safety` | 修改 Vue/React 組件、調整佈局、創建覆蓋層 | 資料綁定保護、佈局一致性、覆蓋層定位規範 |
| `go-dev` | 操作 `.go` 文件 | 命名約定、錯誤處理、併發編程、測試規範 |
| `java-dev` | 操作 `.java` 文件 | 命名約定、異常處理、Spring 規範、Java 最佳實踐 |
| `python-dev` | 操作 `.py` 文件 | 類型註解、Pydantic、pytest、uv 工具鏈 |
| `bash-style` | 操作 `.sh/Dockerfile/Makefile/.md` 等 | 註釋規範、tee 寫入、heredoc、腳本規範 |
| `ops-safety` | 執行系統命令、服務器運維 | 風險說明、回滾方案、問題排查原則 |
| `api-design-safety` | 設計或修改 REST API 響應結構 | 防止泛型重載歧義、響應字段語義混淆 |
| `storage-url-safety` | 使用 MinIO/OSS/S3 等對象存儲 | URL 策略選擇、Bucket 配置、安全性檢查 |

**效果示例**：
- 修改 Vue 組件時，自動保護資料綁定和事件不被意外修改
- 調整佈局時，確保間距使用 4px 倍數、與其他頁面一致
- 開發 Go 或 Java 程式碼時，Gemini CLI 同樣能提供專業的編碼規範支持

### 1.3 中費力（顯式調用）- Commands

**你需要做什麼：輸入 `/命令名`**

| 命令 | 用途 | 使用示例 |
|------|------|---------|
| `/layout` | 重構頁面佈局 | `/layout src/views/Home.vue` |
| `/layout-check` | 檢查頁面佈局一致性 | `/layout-check src/views/` |
| `/vue-split` | 拆分大型 Vue 文件 | `/vue-split src/views/Home.vue` |
| `/fix` | 快速修復前端 Bug | `/fix 按鈕點擊無響應` |
| `/code-review` | 審查前端程式碼 | `/code-review` |
| `/quick-review` | 快速審查 | `/quick-review` |
| `/commit-msg` | 生成 git commit message | `/commit-msg` 或 `/commit-msg all` |
| `/debug` | 複雜問題排查 | `/debug 表格資料不顯示` |
| `/patch-http` | 解除自定義 HTTP Base URL 限制 | `/patch-http` |

### 1.4 Gemini CLI 推薦擴展（聲明式安裝）

本項目通過 `.gemini/extensions.json` 聲明瞭推薦的擴展。

| 擴展 | 用途 | 安裝地址 |
|------|------|---------|
| `context7` | 提供精準的第三方庫文件查詢和程式碼示例（Context7 增強） | [GitHub](https://github.com/upstash/context7) |
| `chrome-devtools-mcp` | 用於前端頁面真機調試、Lighthouse 審計與性能監控 | [GitHub](https://github.com/ChromeDevTools/chrome-devtools-mcp) |

**推薦安裝方式：**
運行 `./tools/sync-config.sh`，腳本會自動檢測缺失的擴展並引導你一鍵安裝。

**手動一鍵安裝：**
```bash
gemini extensions install https://github.com/upstash/context7 && \
gemini extensions install https://github.com/ChromeDevTools/chrome-devtools-mcp
```

更多擴展請訪問：[Gemini Extensions 商店](https://geminicli.com/extensions/)

---

## 2. 前端場景速查

| 場景 | 推薦方式 | 費力度 |
|------|---------|--------|
| 寫 Vue 組件 | 直接寫，規則自動生效 | ⭐ |
| 頁面佈局重構 | `/layout 文件路徑` | ⭐⭐ |
| 佈局一致性檢查 | `/layout-check` | ⭐⭐ |
| Vue 文件過大 | `/vue-split 文件路徑` | ⭐⭐ |
| 修復樣式問題 | `/fix 問題描述` | ⭐⭐ |
| 組件程式碼審查 | `/code-review` | ⭐⭐ |
| 查 Vue/Element 文件 | 讓 Gemini 調用 Context7 | ⭐ |
| 響應式適配 | 描述斷點需求 | ⭐⭐ |
| 複雜互動調試 | `/debug 問題描述` | ⭐⭐⭐ |
| 解除 HTTP URL 限制 | `/patch-http` | ⭐⭐ |

```
佈局問題？
├─ 簡單調整 → /fix 問題描述
├─ 整體重構 → /layout 文件路徑
└─ 一致性檢查 → /layout-check

組件開發？
├─ 新組件 → 描述需求，讓 Gemini 生成
└─ 改現有 → 先 /quick-review 或 /code-review，再修改

樣式問題？
├─ 單個元素 → /fix 樣式描述
└─ 整體風格 → 檢查是否符合 Element Plus 規範
```

---

## 3. 最佳實踐

### 3.1 UI 風格約束

**後臺管理系統（預設風格）**

| 要素 | 要求 |
|------|------|
| 主題 | Element Plus 預設主題 |
| 配色 | 黑白灰為主 + 1 個主色點綴 |
| 佈局 | 標準後臺佈局（側邊欄 + 頂欄 + 內容區） |
| 動效 | 剋制，僅保留必要互動反饋 |

**嚴格禁止**：
- ❌ 藍紫色霓虹漸變、發光描邊
- ❌ 玻璃擬態（glassmorphism）
- ❌ 賽博風、暗黑科技風
- ❌ 大面積漸變、裝飾性幾何圖形
- ❌ UI 文案中使用 emoji

### 3.2 Vue 組件規範

```vue
<!-- ✅ 推薦寫法 -->
<script setup lang="ts">
import { ref, computed } from 'vue'
import type { User } from '@/types'

const props = defineProps<{
  userId: number
}>()

const loading = ref(false)
const user = ref<User | null>(null)
</script>

<template>
  <div class="user-card">
    <!-- 內容 -->
  </div>
</template>

<style scoped>
.user-card {
  padding: 16px;
}
</style>
```

### 3.3 MCP 工具使用

| 工具 | 使用場景 | 技巧 |
|------|---------|------|
| Context7 | 查 Vue/Element Plus 文件 | 先 `resolve-library-id`，再查文件 |
| Desktop Commander | 批量修改組件文件 | 設置路徑範圍，避免全倉掃描 |
| Sequential-Thinking | 複雜頁面設計 | 規劃前必用 |

**Context7 查詢示例**：
```
幫我查一下 Element Plus 的 Table 組件如何實現可編輯單元格
```

### 3.4 避免的做法

- ❌ 不要讓 Gemini 自由發揮 UI 設計
- ❌ 不要忽略 Element Plus 現有組件
- ❌ 不要在簡單問題上用複雜命令
- ❌ 不要跳過程式碼審查直接提交

---

## 4. 常見問題

### Q: Gemini 生成的 UI 太花哨怎麼辦？

A: GEMINI.md 中已有 UI 風格約束。如果還是生成花哨樣式，可以明確說：
```
請使用 Element Plus 預設主題，保持簡潔的後臺管理風格，不要使用漸變和裝飾性元素
```

### Q: 如何讓 Gemini 查最新的 Vue 文件？

A: Gemini 會自動調用 Context7 查詢文件。你也可以直接說：
```
幫我查一下 Vue 3 的 defineModel 怎麼用
```

### Q: /layout 命令支持什麼輸入？

A: 支持以下輸入方式：
- 文件路徑：`/layout src/views/Home.vue`
- URL：`/layout https://example.com`
- 描述需求：`/layout 把這個頁面改成左右兩欄佈局`

### Q: 組件太複雜，Gemini 生成不完整怎麼辦？

A: 分步驟處理：
1. 先讓 Gemini 生成組件框架
2. 逐個功能點完善
3. 最後 `/code-review` 檢查

---

## 5. 目錄結構

```
.gemini/
├── .env.example        # 網路代理配置模板（需重命名為 .env）
├── GEMINI.md           # 核心規則（通過 @import 引入 rules）
├── settings.json       # 用戶設置
├── policies/           # 安全策略（允許 git 等命令執行）
│   ├── git-rules.toml
│   └── help-rules.toml
├── rules/              # 規則：通過 @import 始終加載
│   ├── defensive.md        # 防禦性編碼規範
│   ├── doc-sync.md         # 文件同步規範
│   ├── ops-safety.md       # 運維安全規範
│   ├── file-size-limit.md  # 文件行數限制
│   └── frontend-style.md   # 前端規範補充
├── skills/             # 技能：按需激活（v0.24.0+）
│   ├── bash-style/
│   ├── frontend-safety/
│   ├── go-dev/
│   ├── java-dev/
│   ├── ops-safety/
│   └── python-dev/
└── commands/           # 自定義命令（.toml 格式）
    ├── layout.toml         # 佈局重構
    ├── layout-check.toml   # 佈局一致性檢查
    ├── vue-split.toml      # Vue 文件拆分
    ├── fix.toml            # 快速修復
    ├── debug.toml          # 系統化調試
    ├── code-review.toml    # 正式審查
    ├── quick-review.toml   # 快速審查
    ├── commit-msg.toml     # 生成 commit message
    └── patch-http.toml     # 解除 HTTP Base URL 限制
├── scripts/            # 輔助腳本
    └── patch-http.sh       # 補丁執行腳本
```

---

## 6. 配置層級

Gemini CLI 支持層級配置，優先級從低到高：

1. 系統預設 → `/etc/gemini-cli/`
2. **用戶全域** → `~/.gemini/`
3. **項目級** → `<project>/.gemini/`
4. 環境變量
5. 命令行參數

GEMINI.md 同樣支持層級：
- 全域：`~/.gemini/GEMINI.md`
- 項目：`<project>/GEMINI.md`
- 子目錄：`<subdir>/GEMINI.md`

---

## 7. 認證配置

Gemini CLI 需要認證才能使用，支持兩種認證方式。

### 認證方式對比

| 方式 | 適用場景 | 優點 | 缺點 |
|------|---------|------|------|
| **OAuth 登錄** | edu 賬號、企業賬號 | 配額更高、無需管理密鑰 | 首次需瀏覽器認證 |
| **API Key** | 個人賬號、自動化場景 | 配置簡單、無需瀏覽器 | 免費配額有限 |

> **建議**：edu 賬號或企業賬號優先使用 OAuth 登錄，可獲得更高的使用配額。

### 方式 A：OAuth 登錄（推薦 edu/企業賬號）

首次啟動時會自動跳轉瀏覽器認證：

```bash
gemini
# 瀏覽器會打開 Google 登錄頁面
# 登錄後授權即可，之後會自動保存憑證
```

認證信息保存在 `~/.gemini/` 目錄下，後續啟動無需重複認證。

### 方式 B：API Key（推薦個人賬號）

#### 獲取 API Key

1. 訪問 [Google AI Studio](https://aistudio.google.com/app/apikey)
2. 登錄 Google 賬號
3. 點擊 "Create API Key" 創建密鑰
4. 複製生成的密鑰

#### 配置 API Key

```bash
# 將密鑰寫入 ~/.gemini/.env（推薦）
echo 'GEMINI_API_KEY="你的API密鑰"' >> ~/.gemini/.env
```

或者添加到 shell 配置文件：

```bash
# ~/.zshrc 或 ~/.bashrc
export GEMINI_API_KEY="你的API密鑰"

# 重新加載配置
source ~/.zshrc
```

### 驗證認證

```bash
gemini
# 如果不再跳轉瀏覽器認證，說明配置成功
```

> **注意**：API Key 是敏感信息，請勿提交到程式碼倉庫或分享給他人。
