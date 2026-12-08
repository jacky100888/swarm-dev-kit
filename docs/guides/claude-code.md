# Part 1: Claude Code 配置

---

## 1. 快速開始

### 1.1 零費力（自動生效）- Rules

**你需要做什麼：什麼都不用做**

這些規則始終自動加載，在後臺默默保護你：

| 規則 | 作用 | 觸發場景 |
|------|------|---------|
| `claude-code-defensive.md` | 防止測試篡改、過度工程化、中途放棄 | 始終生效 |
| `file-size-limit.md` | 文件行數超限時警告，提供簡化選項 | 修改程式碼文件時 |
| `ops-safety.md` | 危險命令確認、回滾方案、風險提示 | 始終生效（詳細規範見 skills） |
| `doc-sync.md` | 配置/結構變更時提醒更新文件 | 修改配置時 |
| `bash-style.md` | Bash 核心規範：禁止行尾註釋 | 始終生效（詳細規範見 skills） |
| `date-calc.md` | 日期加減保持日不變，禁止預設月末對齊 | 始終生效 |

**效果示例**：
- Claude 不會修改測試來適配錯誤程式碼
- 文件行數超限時自動警告，可選擇立即簡化或稍後處理
- 執行 `sysctl` 等危險命令前會提示風險和回滾方案
- 新增命令後會提醒你更新 README

### 1.2 低費力（自動觸發）- Skills

**你需要做什麼：正常寫程式碼**

操作相關文件時自動加載對應的開發規範：

| 技能 | 觸發條件 | 提供的幫助 |
|------|---------|-----------|
| `go-dev` | 操作 `.go` 文件 | 命名約定、錯誤處理、併發編程、測試規範 |
| `java-dev` | 操作 `.java` 文件 | 命名約定、異常處理、Spring 規範、不可變集合、執行緒池、程式碼模式 |
| `frontend-dev` | 操作 `.vue/.tsx/.css` 等 | UI 風格約束、Vue/React 規範、TypeScript |
| `python-dev` | 操作 `.py` 文件 | 類型註解、Pydantic、pytest、uv 工具鏈 |
| `bash-style` | 操作 `.sh/Dockerfile/Makefile/.md` 等 | 註釋規範、tee 寫入、heredoc、腳本規範 |
| `ops-safety` | 執行系統命令、服務器運維 | 風險說明、回滾方案、問題排查原則 |
| `redis-safety` | 操作 Redis 相關程式碼 | 禁用 KEYS、SCAN 替代、Pipeline、TTL 規範 |
| `refactor-safety` | 重構程式碼（提取組件、合併邏輯） | 重構安全檢查清單、防止丟失原始上下文 |
| `field-mapping-safety` | 重構字段映射（dataIndex、枚舉映射） | 防止字段名推測錯誤、枚舉映射不完整 |
| `api-design-safety` | 設計或修改 REST API 響應結構 | 防止泛型重載歧義、響應字段語義混淆、空值處理不一致 |
| `storage-url-safety` | 使用 MinIO/OSS/S3 等對象存儲 | URL 策略選擇（公開/預簽名/CDN）、Bucket 配置、安全性檢查 |
| `external-system-debugging` | 瀏覽器、編輯器、CDN/WAF、剪貼板、IM 平台、第三方 SaaS 等外部系統異常 | 先抓真實環境資料，再基於證據推理 |
| `size-check` | `/size-check` 或描述"簡化程式碼" | 完整程式碼簡化審查、全項目文件行數掃描 |

**效果示例**：
- 寫 Go 程式碼時，自動遵循 Effective Go 規範
- 寫 Vue 組件時，自動使用 Composition API + TypeScript
- 文件行數超限時，Rules 層會自動警告
- 需要全項目掃描時，調用 `/size-check` 獲取完整報告
- 不操作這些文件時，不消耗額外 token

### 1.3 中費力（顯式調用）- Commands

**你需要做什麼：輸入 `/命令名`**

#### 高頻命令（日常使用）

| 命令 | 用途 | 使用示例 |
|------|------|---------|
| `/fix` | 快速修復 Bug | `/fix 登錄接口返回 500` |
| `/fix debug` | 複雜問題排查（復現→假設→驗證→修復） | `/fix debug 定時任務不執行` |
| `/review` | 正式程式碼審查 | `/review` |
| `/review quick` | 快速審查（git diff + 簡要意見） | `/review quick` |
| `/commit-msg` | 生成 git commit message | `/commit-msg` 或 `/commit-msg all` |

#### 中頻命令（按需使用）

| 命令 | 用途 | 使用示例 |
|------|------|---------|
| `/review security` | 安全審查當前分支程式碼 | `/review security` |
| `/optimize` | 系統優化（UX/性能/程式碼/安全/語法糖/最佳實踐） | `/optimize` 或 `/optimize perf` |
| `/new-feature` | 新功能全流程（需求→設計→實現） | `/new-feature 用戶導出功能` |
| `/design doc` | 生成技術設計文件框架 | `/design doc 用戶權限模組` |
| `/requirement doc` | 生成需求文件框架 | `/requirement doc 報表功能` |

#### 低頻命令（特定場景）

| 命令 | 用途 | 使用示例 |
|------|------|---------|
| `/skill-install` | 一鍵安裝 swarm-dev-kit 配置體系 | `/skill-install` |
| `/skill-update` | 更新配置體系到最新版本 | `/skill-update` |
| `/requirement interrogate` | 需求極刑審問，挖掘邏輯漏洞 | `/requirement interrogate 用戶要導出資料` |
| `/design checklist` | 生成設計質量檢查清單 | `/design checklist` |
| `/project-init` | 為新項目初始化 Claude Code 配置 | `/project-init` |
| `/project-scan` | 掃描項目生成配置（CLAUDE.md/restart.sh/ignore/Docker） | `/project-scan` |
| `/style-extract` | 從程式碼或設計圖提取樣式變量 | `/style-extract` |
| `/ruanzhu` | 生成軟著源程式碼 DOCX 文件 | `/ruanzhu "系統名稱" 60` |
| `/check-toolsearch` | 檢查 ToolSearch/WebSearch 是否可用 | `/check-toolsearch` |
| `/cache-patch` | 1h 快取補丁 | `/cache-patch` 或 `/cache-patch status` |
| `/patch` | Claude Code 綜合補丁（一鍵全部） | `/patch` 或 `/patch status` |
| `/status` | 顯示當前配置狀態（Rules/Skills/LSP） | `/status` |


`/cache-patch`驗證效果:
![cache-check](../../pic/cache-check.png)


注：`/patch` 只是讓 CC 繞過 Chrome 訂閱檢查。如需要自定義渠道的外掛，可以掃碼聯繫作者免費獲取外掛地址，僅供學習使用。

![Chrome 外掛獨立配置介面（可指定自定義模型）](../../pic/cc-chrome-plugin-1.png)

Claude Code 聯動 Chrome 擴展效果圖：
![Claude Code 聯動 Chrome 擴展效果圖](../../pic/cc-chrome-plugin-2.png)

### 1.4 Claude Code 推薦外掛（聲明式安裝）

本項目通過 `.claude/plugins.json` 聲明瞭推薦的外掛。

| 外掛 | 用途 |
|------|------|
| `context7` | 精準第三方庫文件查詢 |
| `frontend-design` | 生成高質量前端介面程式碼 |
| `gopls-lsp` | Go 語言 LSP 支持 |
| `jdtls-lsp` | Java 語言 LSP 支持 |
| `playwright` | 瀏覽器自動化測試 |
| `pyright-lsp` | Python 語言 LSP 支持 |
| `security-guidance` | 程式碼安全審計指導 |
| `typescript-lsp` | TypeScript/JS LSP 支持 |
| `superpowers` | 結構化開發框架：TDD、調試、頭腦風暴 |
| `code-review` | 多審查者程式碼審查 + 置信度評分 |

**推薦安裝方式：**
運行 `./tools/sync-config.sh`，腳本會自動檢測缺失的外掛並引導你一鍵安裝。

**手動安裝：**
```bash
claude plugin install context7@claude-plugins-official
claude plugin install frontend-design@claude-plugins-official
# ... 其他外掛同理
```

---

## 2. 常見場景速查

| 場景 | 推薦方式 | 費力度 |
|------|---------|--------|
| 日常寫程式碼 | 直接寫，Rules + Skills 自動生效 | ⭐ |
| 修個小 Bug | `/fix 問題描述` | ⭐⭐ |
| 提交前快速看看 | `/review quick` | ⭐⭐ |
| 生成 commit message | `/commit-msg` | ⭐⭐ |
| 正式程式碼審查 | `/review` | ⭐⭐ |
| 複雜 Bug 排查 | `/fix debug 問題描述` | ⭐⭐⭐ |
| 安全審查 | `/review security` | ⭐⭐⭐ |
| 系統優化評估 | `/optimize` | ⭐⭐⭐ |
| 開發新功能 | `/new-feature 功能名` | ⭐⭐⭐ |
| 新項目初始化 | `/project-init` | ⭐⭐⭐ |

```
遇到 Bug？
├─ 簡單 Bug → /fix 問題描述
└─ 複雜 Bug → /fix debug 問題描述

程式碼審查？
├─ 快速看看 → /review quick
├─ 正式審查 → /review
└─ 安全審查 → /review security

新功能？
├─ 完整流程 → /new-feature 功能名
└─ 只要設計 → /design doc 模組名

系統優化？
├─ 全量評估 → /optimize
├─ 僅性能 → /optimize perf
├─ 僅程式碼質量 → /optimize code
└─ 僅 UX → /optimize ux
```

---

## 3. 綜合補丁工具

### 補丁項一覽

| 補丁 | 說明 | 管理工具 |
|------|------|---------|
| Chrome 訂閱繞過 | `/chrome` 命令不再要求 claude.ai 訂閱 | `patch-claude.py` |
| Context Warning 禁用 | 禁用上下文接近上限時的警告（不影響 auto-compact） | `patch-claude.py` |
| Auth conflict 抑制 | 抑制 Chrome 補丁導致的誤觸發 OBK 警告 | `patch-claude.py` |
| Read/Search 摺疊禁用 | 禁止 Read/Search 工具結果摺疊 | `patch-claude.py` |
| ToolSearch 域名解除 | 允許 ToolSearch 訪問任意域名（第三方中轉用戶） | `patch-toolsearch.py` |
| 1h Prompt Cache | 啟用 1 小時 prompt 快取 | `claude-1h-cache-patch.js` |

### 支持的安裝方式

bun 官方二進制 / npm / pnpm / Homebrew / VS Code / Cursor

### 使用方法

**1. 一鍵全部補丁（推薦）**

```bash
/patch
```

**2. 查看全部補丁狀態**

```bash
/patch status
```

**3. 單獨管理某項補丁**

```bash
/patch toolsearch    # ToolSearch 域名解除
/patch cache         # 1h Prompt Cache
/patch tui           # 互動式 TUI（Chrome/Context/Auth/Collapse）
/patch restore       # 還原 patch-claude.py 管理的補丁
```

> **注意**：Claude Code 更新後補丁會被覆蓋，需重新執行 `/patch`。

---

## 4. 最佳實踐

### 4.1 讓自動化為你工作

- **不要干預 Rules**：它們在後臺保護你，比如防止 Claude 修改測試
- **不要手動加載 Skills**：操作相關文件時自動生效
- **相信防禦機制**：複雜任務會自動要求確認計劃後再執行

### 4.2 避免的做法

- ❌ 不要繞過 Rules 的保護機制
- ❌ 不要在簡單任務上使用複雜命令
- ❌ 不要忽略文件同步提醒

### 4.3 上下文管理（省 token）

- 一個 session 一個任務，避免"順便再幫我..."加速上下文膨脹
- 旁路問題用 `/btw`，問答不寫入對話歷史，不消耗上下文
- 長任務在 60-70% 時主動 `/compact`，compact 前先把關鍵決策記到任務文件
- 大文件用 Grep 定位 + Read 局部讀取，避免整文件加載

---

## 5. 常見問題

### Q: 為什麼 Claude 總是先說明計劃再執行？

A: 這是 `claude-code-defensive.md` 規則的要求。複雜任務（超過 3 個步驟或涉及多個文件）必須先說明計劃，等你確認後再執行。這是為了防止 Claude 盲目修改程式碼。

### Q: 為什麼執行系統命令時 Claude 會問很多問題？

A: 這是 `ops-safety.md` 規則的要求。危險命令（如 sysctl、iptables）必須說明影響範圍、風險等級和回滾方案。這是為了防止誤操作導致系統故障。

### Q: 為什麼 Claude 提醒我更新文件？

A: 這是 `doc-sync.md` 規則的要求。當你修改了配置（commands/skills/rules）或項目結構時，會提醒你同步更新相關文件，保持文件與程式碼一致。

### Q: 如何添加新的語言支持？

A: 在 `.claude/skills/` 下創建新目錄（如 `rust-dev/`），添加 `SKILL.md` 文件定義觸發條件和規範內容，然後更新本文件。

### Q: 為什麼重構程式碼時 Claude 會反覆確認原始程式碼？

A: 這是 `refactor-safety` 和 `field-mapping-safety` skill 以及 `claude-code-defensive.md` 規則的要求。重構容易丟失原始上下文，導致：
1. **表格列順序錯誤**：列順序錯亂、列遺漏
2. **字段名推測錯誤**：使用了錯誤的字段名（changedAt vs createdAt）
3. **枚舉映射不完整**：遺漏部分枚舉值
4. **循環依賴**：提取子服務時回調父服務，導致啟動失敗

Claude 會：
1. 完整讀取原始程式碼（不憑記憶或推測）
2. 製作對比清單（列/字段/枚舉映射）
3. 逐項驗證一致性（數量/順序/命名）
4. 檢查依賴方向（拆分後是否存在循環依賴）
5. 運行時測試（TypeScript 無法檢測字段名錯誤）

這是為了防止"假設驅動重構"、"記憶重構"和"字段名推測錯誤"。

---

## 6. 目錄結構

```
.claude/
├── CLAUDE.md                     # 核心配置：身份、偏好、技術棧
├── rules/                        # 規則：始終加載（精簡版）
│   ├── claude-code-defensive.md  # 防禦性規則
│   ├── ops-safety.md             # 運維安全（核心）
│   ├── doc-sync.md               # 文件同步
│   ├── bash-style.md             # Bash 核心規範
│   └── date-calc.md              # 日期計算規則
├── skills/                       # 技能：按需加載（完整版）
│   ├── go-dev/
│   ├── java-dev/
│   ├── frontend-dev/
│   ├── python-dev/
│   ├── bash-style/               # Bash 完整規範
│   ├── ops-safety/               # 運維安全完整規範
│   ├── redis-safety/             # Redis 安全與性能規範
│   ├── refactor-safety/          # 重構安全檢查清單
│   ├── field-mapping-safety/     # 字段映射安全檢查
│   ├── size-check/               # 程式碼簡化 + 文件行數掃描
│   └── ruanzhu/                  # 軟著源程式碼生成
├── commands/                     # 命令：顯式調用
│   ├── fix.md                    # 快速修復 / 系統化調試
│   ├── review.md                 # 程式碼審查（full/quick/security）
│   ├── design.md                 # 技術設計（doc/checklist）
│   ├── requirement.md            # 需求分析（doc/interrogate）
│   ├── optimize.md               # 系統優化（full/ux/perf/code）
│   ├── check-toolsearch.md      # ToolSearch 可用性檢查
│   ├── ruanzhu.md                # 軟著源程式碼 DOCX 生成
│   ├── status.md
│   └── ...
└── templates/                    # 模板文件
    └── ruanzhu/                  # 軟著生成腳本

tools/                            # 工具腳本（不同步到 ~/.claude/）
├── patch-toolsearch.py           # ToolSearch 域名限制解除補丁
├── sync-config.sh                # 配置同步腳本（macOS/Linux）
└── sync-config.bat               # 配置同步腳本（Windows）
```

### 核心概念

| 類型 | 加載時機 | 觸發方式 | 適用場景 |
|------|---------|---------|---------|
| **Rules** | 始終加載 | 自動生效 | 核心約束、防禦規則 |
| **Skills** | 按需加載 | 根據文件類型自動觸發 | 語言規範、領域知識 |
| **Commands** | 調用時加載 | 用戶輸入 `/命令名` | 明確的工作流任務 |

### Rules 與 Skills 的關鍵區別

> **重要**：Rules 的 `paths` frontmatter 只是語義提示，**不影響加載**。

| 特性 | Rules | Skills |
|------|-------|--------|
| 加載時機 | 每次對話啟動時**全部加載** | 啟動時僅加載名稱和描述 |
| 內容加載 | 完整內容立即加載 | 匹配時才加載完整內容 |
| `paths` 作用 | 條件應用（不節省 tokens） | N/A |
| Token 消耗 | 始終消耗 | 按需消耗 |

**最佳實踐**：
- Rules 保持精簡（核心禁止項），詳細規範放 Skills
- 例如 `bash-style`：rules 放 37 行核心規則，skills 放 200+ 行完整規範

### 設計理念

1. **按需加載**：語言規範用 Skills，只在操作相關文件時加載，節省 tokens
2. **規則溯源**：每次回覆聲明依據的規則/技能，便於追蹤和調整
3. **簡潔優先**：CLAUDE.md 只放身份/偏好，具體約束放 rules

---

## 7. 開發指南

### LSP 服務器配置（v2.0.67+ 支持）

> **前提**：需安裝 `@anthropic-ai/claude-code@2.0.67` 或更高版本。

#### 安裝命令

```bash
# Go
go install golang.org/x/tools/gopls@latest

# TypeScript/JavaScript + Vue
npm install -g typescript typescript-language-server @vue/language-server

# Python
npm install -g pyright

# Java (macOS)
brew install jdtls
```

#### LSP 使用策略

LSP 的核心優勢是"精準打擊"——查找定義時只返回相關程式碼，而非整個文件，可節省大量 Token。

| 場景 | 建議 | 原因 |
|------|------|------|
| 查找定義/引用 | 優先用 LSP | 精準定位，節省 ~99% Token |
| 理解模組整體邏輯 | 讀取完整文件 | 避免"管中窺豹"，獲取完整上下文 |
| 大型項目導航 | LSP + 選擇性讀文件 | 混合策略最優 |

#### 注意事項

- **環境就緒**：使用前確保依賴已安裝（`npm install` / `go mod download`）
- **避免過度依賴**：複雜邏輯需要讀取完整文件上下文
- **LSP 失敗時**：退回到讀取文件的方式

### 修改現有配置

1. 在 `.claude/` 下修改對應文件
2. 在本項目目錄啟動 Claude Code 測試
3. 驗證功能符合預期
4. 複製到 `~/.claude/` 正式使用

### 新增命令（Command）

1. 創建 `.claude/commands/<name>.md`
2. 編寫 frontmatter（description）和內容
3. 測試 `/<name>` 命令
4. 更新本文件的命令列表

**命令模板**：

```markdown
---
description: 命令的簡要描述
---

命令的詳細說明和執行邏輯。

## 輸入

「$ARGUMENTS」— 用戶輸入的參數

## 流程

### 第 1 步：...
### 第 2 步：...

## 輸出格式

...
```

### 新增技能（Skill）

1. 創建 `.claude/skills/<name>/SKILL.md`
2. 編寫 frontmatter（name、description）和內容
3. 可選：添加 `references/` 目錄存放詳細參考
4. 測試觸發是否正確
5. 更新本文件的技能列表

**技能模板**：

```markdown
---
name: skill-name
description: 當用戶操作 xxx 文件時觸發。提供 xxx 開發規範。
---

# 技能名稱

## 核心規範

...

## 詳細參考

詳細內容見 `references/` 目錄。
```

### 測試驗證

```bash
# 在本項目目錄啟動 Claude Code
cd /path/to/swarm-dev-kit
claude

# 測試命令
> /fix 測試問題

# 測試技能（操作相關文件類型）
> 幫我看看這個 Go 程式碼有什麼問題

# 檢查配置加載
> /memory
```
