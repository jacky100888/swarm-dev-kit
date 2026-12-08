├── profiles/
│   ├── cc-fast-api.toml
│   ├── cc-balanced.toml
│   ├── cc-deep.toml
│   └── cc-custom-instructions.toml
├── skills/
│   ├── cc-core-defensive/
│   ├── cc-bash-style/
│   ├── cc-ops-safety/
│   ├── cc-go-dev/
│   ├── cc-java-dev/
│   ├── cc-frontend-dev/
│   ├── cc-python-dev/
│   ├── cc-fix/
│   ├── cc-review/
│   ├── cc-design/
│   ├── cc-requirement/
│   ├── cc-size-check/
│   ├── cc-commit-msg/
│   ├── cc-optimize/
│   ├── cc-status/
│   ├── cc-new-feature/
│   └── cc-project-init/
├── templates/
├── tasks/
└── manifests/
    └── sync-map.md
```

### 關鍵原則

- `.codex/` 是項目級權威源
- `~/.codex/` 和 `~/.agents/skills/` 是部署產物
- `~/.codex/config.toml` 只增量合併本項目的具名 profiles，不覆蓋用戶當前預設值
- `~/.codex/instructions/` 只同步當前項目受管的說明文件，供 profile 相對引用
- `AGENTS.md` 必須薄，語言與流程細節交給 skills
- `model_instructions_file` 優先放在專用 profile，對應文件放在 `.codex/instructions/`
- 不要把“世界觀設定”“親密關係口吻”“玩笑切換詞”這類長篇人格 prompt 塞進 `.codex/global/AGENTS.md`；如確有風格偏好，只保留 1-2 條輕量互動原則，並預設專業輸出
- rules 應優先區分“檢查類”與“修改類”命令：只讀排查儘量放行，變更動作保持確認
- rules 只負責審批和危險動作控制，不承載編碼規範

---

# Part 4: Cursor 配置

> **定位**：Cursor 採用“項目內 rules + skills 按需語義匹配 + 命令式技能相容同步”的方案。項目內 `.cursor/rules/` 是主路徑；用戶級主要複用 `~/.cursor/skills/` 和 `~/.cursor/templates/`。

---

## 1. 快速開始

首次使用或更新 `.cursor/` 後，在項目根目錄執行：

- **macOS/Linux**: `./tools/sync-config.sh`
- **Windows**: `tools\sync-config.bat`

腳本會把 `.cursor/` 中適合跨項目複用的內容分發到 Cursor 的用戶級目錄：

| 類型 | 用戶級落點 | 作用 |
|------|-----------|------|
| Skills | `~/.cursor/skills/` | 按需語義匹配的通用技能 |
| Commands | `~/.cursor/skills/` | `.cursor/commands/*.md` 轉換出的 `/命令` 相容層 |
| Templates | `~/.cursor/templates/` | 命令依賴的模板文件 |

另外，腳本仍會把 `.cursor/rules/*.mdc` 相容性同步到 `~/.cursor/rules/`，但項目內 `.cursor/rules/` 仍是主路徑；跨項目個人偏好優先放 Cursor Settings 的 User Rules。

### 1.1 零費力（自動生效）- Rules

**你需要做什麼：在項目內保留 `.cursor/rules/`，同步一次 skills/templates，然後正常使用 Cursor**

這些規則放在當前項目 `.cursor/rules/` 中時會自動生效：

| 規則 | 類型 | 作用 |
|------|------|------|
| `defensive.mdc` | Always Apply | 防止測試篡改、過度工程化、中途放棄 |
| `ops-safety.mdc` | Glob 匹配 | 操作 .sh/Dockerfile 時觸發運維安全規則 |
| `bash-style.mdc` | Glob 匹配 | 操作 .sh/Dockerfile/Makefile 時觸發 Bash 規範 |
| `doc-sync.mdc` | Glob 匹配 | 修改配置文件時提醒更新文件 |
| `date-calc.mdc` | Glob 匹配 | 操作程式碼文件時觸發日期計算規則 |
| `file-size-limit.mdc` | Glob 匹配 | 操作程式碼文件時觸發行數限制規則 |

**Cursor 規則類型說明**：

| 類型 | frontmatter | 行為 |
|------|-------------|------|
| Always Apply | `alwaysApply: true` | 每次會話都加載 |
| Glob 匹配 | `globs: "**/*.go"` | 匹配文件時加載 |
| 智能匹配 | `description` 必填 | Agent 根據描述決定是否應用 |
| 手動引用 | 無特殊標記 | 僅在 @ 提及規則時應用 |

### 1.2 低費力（自動觸發）- Skills

**你需要做什麼：正常寫程式碼**

Cursor Agent 會根據技能的 `description` 語義匹配，自動加載對應技能：

| 技能 | 觸發條件 | 提供的幫助 |
|------|---------|-----------|
| `go-dev` | 操作 `.go` 文件 | 命名約定、錯誤處理、併發編程、測試規範 |
| `java-dev` | 操作 `.java` 文件 | 命名約定、異常處理、Spring 規範、併發安全 |
| `frontend-dev` | 操作 `.vue/.tsx/.css` 等 | UI 風格約束、Vue/React 規範、TypeScript |
| `python-dev` | 操作 `.py` 文件 | 類型註解、pytest、非同步編程 |
| `bash-style` | 操作 `.sh/Dockerfile/Makefile` 等 | 註釋規範、tee 寫入、heredoc |
| `ops-safety` | 執行系統命令、服務器運維 | 風險說明、回滾方案 |
| `redis-safety` | 操作 Redis 相關程式碼 | 禁用 KEYS、SCAN 替代、Pipeline |
| `api-design-safety` | 設計或修改 REST API 響應結構 | 防止泛型重載歧義、響應字段語義混淆 |
| `storage-url-safety` | 使用 MinIO/OSS/S3 等對象存儲 | URL 策略選擇、Bucket 配置、安全性檢查 |
| `size-check` | 描述"簡化程式碼"、"檢查文件大小" | 程式碼簡化審查、文件行數掃描 |
| `ruanzhu` | 執行 `/ruanzhu` 或描述"軟著" | 軟著源程式碼 DOCX 生成規範 |
| `ui-ux-pro-max` | 描述"設計感"、"專業UI" | 配色、排版、動效、響應式、無障礙 |

### 1.3 Cursor 與其他工具的差異

| 特性 | Claude Code / Gemini | Codex | Cursor |
|------|---------------------|-------|--------|
| 規則格式 | Markdown + `paths` | `.rules` 審批文件 | `.mdc`（Markdown Config） |
| 技能觸發 | `paths` 文件匹配 | 隱式/顯式 | `description` 語義匹配 |
| 命令系統 | `/command` 或 `$skill` | `$skill-name` | `/command`（當前通過命令式技能相容層實現） |
| 部署方式 | 覆蓋式 / 增量 | 受管區塊合併 + 增量 | 項目內 rules + 用戶級 skills/templates 複用 |

### 1.4 主動調用 - Commands

**你需要做什麼：在 Cursor 對話中輸入 `/命令名`**

當前為相容跨項目複用，命令會同步成 `~/.cursor/skills/{name}/SKILL.md`，以 `/` 前綴觸發：

| 命令 | 分類 | 說明 |
|------|------|------|
| `/fix [問題]` | 日常 | 快速修復或系統化調試（`/fix debug`） |
| `/review` | 日常 | 程式碼審查（`/review quick`、`/review security`） |
| `/commit-msg` | 日常 | 分析變更生成結構化 commit message |
| `/new-feature [功能]` | 開發 | 新功能全流程（審問 → 設計 → 實現），支持中斷恢復 |
| `/design [功能]` | 開發 | 技術設計文件（`/design checklist` 質量檢查） |
| `/requirement [功能]` | 開發 | 需求文件（`/requirement interrogate` 極刑審問） |
| `/optimize` | 開發 | 系統優化掃描（`/optimize ux/perf/code`） |
| `/style-extract` | 開發 | 從程式碼或設計圖提取樣式變量 |
| `/project-init` | 初始化 | 為新項目生成 Cursor 配置腳手架 |
| `/project-scan` | 初始化 | 掃描項目生成全套配置 |
| `/ruanzhu` | 工具 | 軟著源程式碼 DOCX 生成 |
| `/status` | 診斷 | 顯示當前配置加載狀態 |

---

## 2. 常見場景速查

| 場景 | 推薦方式 | 費力度 |
|------|---------|--------|
| 日常寫程式碼 | 直接寫，Rules + Skills 自動生效 | ⭐ |
| 修個小 Bug | `/fix 問題描述` | ⭐ |
| 正式程式碼審查 | `/review` 或 `/review quick` | ⭐⭐ |
| 寫 Go 程式碼 | 直接寫，go-dev 自動加載 | ⭐ |
| 寫 Vue 組件 | 直接寫，frontend-dev 自動加載 | ⭐ |
| 生成 commit | `/commit-msg` | ⭐ |
| 新功能開發 | `/new-feature 功能描述` | ⭐⭐ |
| 系統優化 | `/optimize` 或 `/optimize perf` | ⭐⭐ |
| 執行系統命令 | 描述操作，ops-safety 自動觸發 | ⭐⭐ |
| 程式碼瘦身 | 描述"簡化程式碼"或"檢查文件大小" | ⭐⭐ |

---

## 3. 最佳實踐

### 3.1 規則分層

- **Always Apply**（`defensive`）：核心防禦規則，每次對話都加載
- **Glob 匹配**：按文件類型觸發，不操作相關文件時不消耗 token
- **Skills**：更詳細的規範，由 Agent 根據語義按需加載
- **Commands**：顯式 `/命令` 調用，按需觸發工作流

### 3.2 與其他工具共用

本項目的 Cursor 配置與 Claude Code、Gemini CLI、Codex 各自獨立。規則內容語義一致，但格式適配各工具的原生機制。

### 3.3 避免的做法

- ❌ 不要手動修改 `~/.cursor/skills/` 中由本項目同步的文件；`~/.cursor/rules/` 若存在，也只應視為相容性補充（會被同步覆蓋，以 manifest 文件 `.swarm-dev-kit-managed` 追蹤）
- ❌ 不要把其他規則設為 Always Apply（除 `defensive` 外，其他規則按需加載更省 token）
- ✅ 添加個人規則/技能時，避免與本項目文件同名

---

## 4. 目錄結構

```
.cursor/
├── rules/                       # 規則：.mdc 格式
│   ├── defensive.mdc            # 防禦性規則（Always Apply）
│   ├── ops-safety.mdc           # 運維安全（Glob 匹配）
│   ├── bash-style.mdc           # Bash 核心規範（Glob 匹配）
│   ├── doc-sync.mdc             # 文件同步（Glob 匹配）
│   ├── date-calc.mdc            # 日期計算（Glob 匹配）
│   └── file-size-limit.mdc      # 文件行數限制（Glob 匹配）
├── skills/                      # 技能：SKILL.md 格式（自動語義匹配）
│   ├── go-dev/
│   ├── java-dev/
│   ├── frontend-dev/
│   ├── python-dev/
│   ├── bash-style/
│   ├── ops-safety/
│   ├── redis-safety/
