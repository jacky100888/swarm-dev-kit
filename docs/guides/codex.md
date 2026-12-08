### 7.3 網路與代理配置（國內用戶必看）

如果在使用過程中遇到 `gpt-5.5` 會話頻繁 `reconnecting`、連接超時，或安裝/執行擴展明顯卡頓，這通常是網路原因導致。

本項目提供了一份可直接參考的代理配置模板 `.codex/.env.example`。實際生效文件使用 `.codex/.env`，該文件只在本地維護，不提交到 GitHub。

**使用方法**：
1. 打開項目內模板文件：
   ```bash
   cat .codex/.env.example
   ```
2. 按你本地代理客戶端（如 Clash Verge）的實際端口修改文件內容：
   ```env
   HTTP_PROXY=http://127.0.0.1:你的端口
   HTTPS_PROXY=http://127.0.0.1:你的端口
   NO_PROXY=localhost,127.0.0.1,.npmmirror.com
   ```
3. 選擇生效範圍：
   - 複製 `.codex/.env.example` 為 `.codex/.env`：只對當前項目生效
   - 複製到 `~/.codex/.env`：讓其他項目也複用這份全域代理配置
4. 注意同步邊界：`tools/sync-config.sh` 不會自動把該模板同步到 `~/.codex/.env`，避免覆蓋你本機已有代理配置。

---

# Part 3: Codex 配置

> **定位**：Codex 採用”極薄全域 AGENTS + 審批 rules + 漸進式 skills”的通用方案。項目內 `.codex/` 是權威源，用戶級是部署產物。

## 1. 快速開始

### 1.0 一鍵安裝（推薦）

**方式 1：會話內安裝**

在 Codex 會話中執行：

```bash
$skill-installer install https://github.com/jacky100888/swarm-dev-kit/.codex/skills/cc-skill-installer
```

**方式 2：Shell 腳本**

在終端執行：
```bash
bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-codex.sh)
```

> **說明**：
> - 方式 1 需要在 Codex 會話中執行，適合已經在使用 Codex 的用戶
> - 方式 2 可以在任何終端執行，無需進入 Codex 會話
> - 兩種方式都會自動同步配置到 `~/.codex/` 和 `~/.agents/skills/`

---

### 1.1 手動同步（開發者）

首次使用或更新 `.codex/` 後，在項目根目錄執行：

- **macOS/Linux**: `./tools/sync-config.sh`
- **Windows**: `tools\sync-config.bat`

腳本會把 `.codex/` 分發到 Codex 官方支持的用戶級入口：

| 類型 | 用戶級落點 | 作用 |
|------|-----------|------|
| Global AGENTS | `~/.codex/AGENTS.md` | 極薄全域原則，常駐加載 |
| Rules | `~/.codex/rules/` | 審批與危險命令控制 |
| Instructions | `~/.codex/instructions/` | 供 profile 通過 `model_instructions_file` 引用 |
| Skills | `~/.agents/skills/` | 漸進式披露，按需加載 |

說明：項目內 `.codex/skills/` 是 swarm-dev-kit 的權威維護源；同步後落到 `~/.agents/skills/`，由 Codex 按官方 skill 發現機制加載。

同時還會生成一個“其他項目可複用的項目骨架”：

| 類型 | 用戶級落點 | 作用 |
|------|-----------|------|
| Project skeleton | `~/.codex/project-template/.codex/` | 給其他項目複製 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/` 骨架 |

如果你準備在**其他項目**裡使用 `$cc-new-feature`，建議先在該項目根目錄執行：

```bash
mkdir -p .codex
cp -R ~/.codex/project-template/.codex/tasks ./.codex/
cp -R ~/.codex/project-template/.codex/templates ./.codex/
```

這樣 `$cc-new-feature` 在檢查項目內 `.codex/tasks/` 時會直接命中可寫目錄，而不是誤判為“項目目錄不可寫”。

如果該項目根目錄下還沒有 `.codex/tasks/`，`$project-init` 會優先在項目內創建 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/`。若當前 Codex 會話對該項目目錄沒有寫權限，應該觸發平台原生審批提示；用戶授權後繼續初始化，而不是直接回退成“目錄不可寫”的文本提示。

`$project-init` 預設不生成 `README.md`。如果你希望 Codex 掃描項目並生成或刷新 `README.md`、技術棧、目錄結構和快速開始說明，請繼續執行 `$project-scan`。

注意：`./tools/sync-config.sh` 只負責把項目模板和技能同步到用戶級位置，不會替你在“其他項目”裡實際創建項目級 `.codex/tasks/`。因此，**同步完成後**，你仍然需要在目標項目裡運行 `$project-init` 或 `$cc-new-feature`，讓它在當前項目根目錄真正落盤任務骨架與任務文件。

如果當前 Codex 會話對該項目目錄尚未拿到寫權限，`cc-new-feature` / `project-init` 在嘗試初始化項目內 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/` 時，應優先觸發 Codex 平台原生審批提示，由用戶授權後繼續；這不是自定義 UI 彈窗，而是平台自帶的寫入授權流程。

如果你在其他項目裡執行 `$cc-new-feature` 時**沒有看到平台審批提示**，而是直接收到“項目內 `.codex/tasks/` 不可寫”之類的文本提示，優先按下面順序排查：

1. **先看項目內是否已有 `.codex/tasks/` 骨架**
   ```bash
   ls -la .codex
   ls -la .codex/tasks
   ```
   如果目錄本來就不存在，先執行 `$project-init`，或先複製用戶級骨架到當前項目。

2. **再判斷 workflow 是否真的走到了 mkdir 寫入動作**
   - 如果只是文本里說“不可寫”，但沒有實際嘗試初始化 `.codex/tasks/`
   - 那說明這次會話還沒走到可觸發審批的寫命令
   - 這類情況優先重新執行 `$project-init`，讓項目級 `.codex` 骨架先落地
   - 注意：對一個**不存在的目錄**直接做 `test -w .codex/tasks`，本來就會返回失敗；這隻能說明“目錄還沒創建”，不能直接得出“目錄不可寫”

3. **最後再判斷是不是當前項目根目錄本身就不在可寫工作區**
   - 即使規則允許 `mkdir -p .codex/tasks ...` 走審批
   - 如果當前會話對整個項目目錄沒有可寫權限，仍可能在授權後失敗

4. **如果項目內骨架已齊全但仍無法寫入**
   - 優先懷疑當前 Codex 會話運行在受限 sandbox / workspace scope 中
   - 這時“目錄存在”不代表“當前會話已對該目錄具備寫權限”
   - 需要確保會話是在目標項目根目錄啟動，或者重啟到覆蓋該項目的可寫工作區後再試

可直接套用的結論模板：

- **目錄缺失**：先做項目級初始化，問題不在沙箱結論本身
- **目錄存在但未觸發審批**：優先懷疑 workflow 還沒走到真正的項目根目錄寫入動作
- **目錄存在且寫入被攔截**：優先懷疑當前會話仍在受限 sandbox / workspace scope 中

推薦順序：

```text
新項目 / 其他項目
  └─ 先 $project-init
      └─ 再 $cc-new-feature
```

這樣通常比直接在“還沒有項目級 `.codex` 骨架”的倉庫裡先跑 `$cc-new-feature` 更穩。

如果你已經看到項目內有 `.codex/tasks/`，但 `$cc-new-feature` 仍然提示無法持久化任務，優先判斷兩件事：

1. 當前會話是否真的在**項目根目錄**執行了寫入動作
2. 當前項目目錄是否在 Codex 的可寫工作區內；如果是首次寫入，應該先看到平台審批提示
3. 當前會話是否其實還停留在受限 sandbox / workspace scope 中，導致“目錄存在”但“寫入仍被攔截”

**為什麼不是直接複製到 `~/.codex/`？**

因為 `~/.codex/` 同時還是 Codex 的運行態目錄，會包含認證、歷史、日誌和快取。項目只同步受管配置，不覆蓋運行態文件。

---

### 1.2 啟用 `cc-custom-instructions`

`cc-custom-instructions` 不是日常開發預設 profile。

推薦只在需要專用說明文件的授權場景下啟用，例如：

- CTF / 靶場 / challenge 環境分析
- 受控網站或 API 的逆向排查、互動鏈路還原
- 普通 `cc-balanced` / `cc-deep` 工作流不適合承載的專門研究任務

如果你希望使用項目內 `model_instructions_file` 對應的專用 profile，按以下步驟操作：

1. 編輯 `.codex/instructions/custom.md`
2. 執行 `./tools/sync-config.sh` 或 `tools\sync-config.bat`
3. 使用 `codex --profile cc-custom-instructions`

這樣會讓 `cc-custom-instructions` profile 掛接 `.codex/instructions/custom.md`，並通過同步後的 `~/.codex/instructions/custom.md` 生效。
普通修 Bug、日常重構、程式碼審查、提交信息生成等場景，仍優先使用 `cc-balanced`、`cc-deep` 或對應 workflow skills。

---

### 1.3 零費力（自動生效）- Global AGENTS + Rules

**你需要做什麼：同步一次配置，然後正常使用 Codex**

這些內容在 Codex 啟動後自動生效：

| 組件 | 用戶級位置 | 作用 |
|------|-----------|------|
| Global AGENTS | `~/.codex/AGENTS.md` | 極薄全域原則：先讀程式碼、最小改動、驗證、分層、預設簡體中文交流 |
| Rules | `~/.codex/rules/*.rules` | 審批、危險命令控制、預設安全邊界 |
| Instructions | `~/.codex/instructions/*.md` | 供專用 profile 通過 `model_instructions_file` 掛接說明文件 |
| Profiles | `~/.codex/{profile}.config.toml` | 提供 `cc-fast-api`、`cc-balanced`、`cc-deep`、`cc-custom-instructions` 等預設模式 |

**效果示例**：
- Codex 會優先先讀程式碼、配置和腳本，再下結論
- 預設使用簡體中文回覆，程式碼、命令、日誌和報錯保持原文
- 遇到危險命令或越權執行時，會進入審批控制
- 只讀排查命令會盡量低摩擦放行，例如 `docker ps`、`kubectl get pods`、`systemctl status nginx`
- 可以按任務複雜度切換 `codex --profile cc-balanced` 或 `codex --profile cc-deep`

---

### 1.4 低費力（自動觸發）- Implicit Skills

**你需要做什麼：正常描述任務，或直接操作相關語言文件**

這些技能允許隱式觸發，適合日常編碼和環境敏感場景：

| 技能 | 觸發條件 | 提供的幫助 |
|------|---------|-----------|
| `cc-core-defensive` | 普通編碼任務 | 最小改動、邊界控制、定向驗證 |
| `cc-go-dev` | Go 場景 | 錯誤處理、包結構、併發、測試 |
| `cc-java-dev` | Java / Spring 場景 | 異常、集合、服務分層、測試 |
| `cc-frontend-dev` | React / Vue / TS / CSS 場景 | UI 規範、組件邊界、樣式、前端測試 |
| `cc-python-dev` | Python 場景 | 類型註解、Pydantic、pytest、uv |
| `cc-bash-style` | Shell / Dockerfile / Makefile / 命令片段 | 註釋、heredoc、tee、腳本規範 |
| `cc-ops-safety` | 系統命令、容器、部署、資料庫操作 | 風險說明、回滾方案、影響面控制 |
| `cc-api-design-safety` | 設計或修改 REST API 響應結構 | 防止泛型重載歧義、響應字段語義混淆 |
| `cc-storage-url-safety` | 使用 MinIO/OSS/S3 等對象存儲 | URL 策略選擇、Bucket 配置、安全性檢查 |
| `cc-external-system-debugging` | 瀏覽器、編輯器、CDN/WAF、剪貼板、IM 平台、第三方 SaaS 等外部系統異常 | 先抓真實環境資料，再基於證據推理 |

**效果示例**：
- 寫 Go、Java、Python 或前端程式碼時，會自動帶上對應語言規範
- 修改腳本或命令片段時，會補充 Bash 風格約束
- 涉及部署、資料庫、服務操作時，會優先考慮安全和回滾

---

### 1.5 中費力（顯式調用）- Workflow Skills

**你需要做什麼：在 Codex 對話裡輸入 `$skill-name`**

Codex 的顯式 workflow skill 不走 Claude Code 的 `/命令` 風格。本項目統一按 Codex Skills 的顯式調用方式使用，例如：`$cc-commit-msg`、`$optimize perf`、`$cc-new-feature 用戶導出功能`。其中 `fix`、`commit-msg`、`new-feature`、`review`、`status` 為避免與 Codex 內置能力或 Gemini CLI 同名 user command 衝突，統一使用 `cc-` 前綴：`$cc-fix`、`$cc-commit-msg`、`$cc-new-feature`、`$cc-review`、`$cc-status`。

注意：`$review quick` 更可能命中 Codex 內置 review 能力，而不是本倉庫定義的 `cc-review` skill。若你希望使用本項目約定的中文化審查格式和輸出結構，請明確使用 `$cc-review quick`。

如果剛同步完 skills 但沒看到新入口，重啟 Codex 即可。

#### 高頻 skill（日常使用）

| 場景 | Claude Code | Codex |
|------|-------------|-------|
| 修個小 Bug | `/fix 登錄接口返回 500` | `$cc-fix 登錄接口返回 500` |
| 快速程式碼審查 | `/review quick` | `$cc-review quick` |
| 正式程式碼審查 | `/review` | `$cc-review` |
| 生成 commit message | `/commit-msg` 或 `/commit-msg all` | `$cc-commit-msg` 或 `$cc-commit-msg all` |

#### 中頻 skill（按需使用）

| 場景 | Claude Code | Codex |
|------|-------------|-------|
| 安全審查 | `/review security` | `$cc-review security` |
| 系統優化 | `/optimize` 或 `/optimize perf` | `$optimize` 或 `$optimize perf` |
| 新功能全流程 | `/new-feature 用戶導出功能` | `$cc-new-feature 用戶導出功能` |
| 技術設計 | `/design doc 用戶權限模組` | `$design doc 用戶權限模組` |
| 需求澄清 | `/requirement interrogate 用戶要導出資料` | `$requirement interrogate 用戶要導出資料` |
| 程式碼體量/複雜度掃描 | `/size-check` | `$size-check` |

#### 低頻 skill（特定場景）

| 場景 | Claude Code | Codex |
|------|-------------|-------|
| 新項目初始化 | `/project-init` | `$project-init`（相容 `$cc-project-init`） |
| 掃描並生成項目文件 | `/project-scan` | `$project-scan` |
| 檢查配置狀態 | `/status` | `$cc-status` |

說明：`$project-init` 負責項目級 `AGENTS.md` 與 `.codex` 骨架；`$project-scan` 負責掃描項目並生成或刷新 `AGENTS.md` / `README.md`。

## 2. 常見場景速查

| 場景 | 推薦方式 | 費力度 |
|------|---------|--------|
| 日常寫程式碼 | 直接描述任務，Global AGENTS + Rules + Implicit Skills 自動生效 | ⭐ |
| 修個小 Bug | `$cc-fix 問題描述` | ⭐⭐ |
| 提交前快速看看 | `$cc-review quick` | ⭐⭐ |
| 生成 commit message | `$cc-commit-msg` | ⭐⭐ |
| 正式程式碼審查 | `$cc-review` | ⭐⭐ |
| 安全審查 | `$cc-review security` | ⭐⭐⭐ |
| 系統優化評估 | `$optimize` | ⭐⭐⭐ |
| 開發新功能 | `$cc-new-feature 功能名` | ⭐⭐⭐ |
| 新項目初始化 | `$project-init` | ⭐⭐⭐ |
| 掃描並生成 README | `$project-scan` | ⭐⭐⭐ |
| 授權 CTF / 靶場等專用研究場景 | 編輯 `custom.md` 後執行 `codex --profile cc-custom-instructions` | ⭐⭐ |
| 檢查 Codex 配置是否生效 | `$cc-status` | ⭐⭐ |

```text
遇到 Bug？
├─ 簡單 Bug → $cc-fix 問題描述
└─ 複雜問題排查 → $cc-fix debug 問題描述

程式碼審查？
├─ 快速看看 → $cc-review quick
├─ 正式審查 → $cc-review
└─ 安全審查 → $cc-review security

新功能？
├─ 完整流程 → $cc-new-feature 功能名
└─ 只要設計 → $design doc 模組名

系統優化？
├─ 全量評估 → $optimize
├─ 僅性能 → $optimize perf
├─ 僅程式碼質量 → $optimize code
└─ 僅 UX → $optimize ux

配置是否生效？
└─ 查看狀態 → $cc-status
```

## 3. 漸進式披露設計

Codex 配置按多層拆分：

| 層級 | 位置 | 說明 |
|------|------|------|
| 常駐最小層 | `.codex/global/AGENTS.md` | 只保留跨項目都成立的總綱 |
| 審批控制層 | `.codex/global/rules/` | 只放允許/提示/禁止執行的命令規則 |
| 說明文件層 | `.codex/instructions/*.md` | 供 profile 通過 `model_instructions_file` 引用的說明文件 |
| 主規範層 | `.codex/skills/` → `~/.agents/skills/` | 項目內維護權威源，同步後由 Codex 按需加載 |
| 模式切換層 | `.codex/profiles/*.toml` → `~/.codex/{profile}.config.toml` | 以具名 profile 提供 fast / balanced / deep 模式，不改用戶預設值 |

skills 又分為兩類：

- **隱式技能**：如 `cc-core-defensive`、`cc-go-dev`、`cc-frontend-dev`、`cc-external-system-debugging`，普通編碼或外部黑盒調試場景可自動命中
- **顯式 workflow skills**：目錄仍保留 `cc-*` 前綴，但顯式調用名儘量使用短名，如 `fix`、`design`、`requirement`、`size-check`、`commit-msg`、`optimize`、`new-feature`、`project-init`、`project-scan`；`review` 和 `status` 暫保留 `cc-*` 以避免與 Codex 內置命令混淆

新增的顯式 workflow skills 主要覆蓋：

| Skill | 用途 |
|------|------|
| `commit-msg` | 分析 staged 或 all diff，生成結構化 commit message |
| `optimize` | 做 `full/ux/perf/code` 四種模式的優化掃描，預設只輸出報告 |
| `cc-status` | 檢查項目權威源、用戶級配置、profiles 和同步缺口 |
| `new-feature` | 需求澄清 → 設計 → 實現 → 驗證，任務狀態持久化到項目內 `.codex/tasks/`，已完成任務會歸檔到 `.codex/tasks/archived/` |
| `project-init` | 初始化新倉庫：生成項目級 `AGENTS.md`，並按需落腳手架模板 |
| `cc-project-init` | `project-init` 的相容別名，適合按 swarm-dev-kit 前綴顯式調用 |
| `project-scan` | 掃描項目：生成或刷新項目級 `AGENTS.md` / `README.md`，保留已有手寫內容 |

> 說明：Codex 相關腳手架模板不再集中放在根 `.codex/templates/`；`project-init` 需要的 `AGENTS.md`、Docker、compose、restart 等資源跟隨 skill 放在 `cc-project-init/assets/`，這樣同步後即可直接使用。README 生成和增量更新由 `project-scan` 負責。

### Profile 模式

項目內還維護了 4 個 Codex profile：

Codex 0.134.0+ 使用獨立 profile 文件：`--profile cc-balanced` 會讀取 `~/.codex/cc-balanced.config.toml`。因此本倉庫的 `.codex/profiles/*.toml` 使用頂層配置項，且同步腳本不再把 `[profiles.*]` 合併進 `~/.codex/config.toml`。

| Profile | 用途 | 建議配置                                            |
|---------|------|-------------------------------------------------|
| `cc-fast-api` | API key 環境下的快模式 | `gpt-5.4-mini`                                  |
| `cc-balanced` | 日常主力 | `gpt-5.5` + `medium`                            |
| `cc-deep` | 複雜審查、深度分析 | `gpt-5.5` + `high`                              |
| `cc-custom-instructions` | 授權 CTF / 靶場 / 專用研究任務使用的說明文件 profile | `gpt-5.5` + `high` + `./instructions/custom.md` |

使用方式：

```bash
codex --profile cc-fast-api
codex exec --profile cc-balanced "review this change"
codex --profile cc-deep
codex --profile cc-custom-instructions
```

> 說明：這裡的 `cc-fast-api` 是**項目自定義的快 profile**，適合 API key 場景；它不是把用戶預設配置切到官方 Fast mode credits。這樣可以在不動頂層預設配置的前提下，按需切換速度與深度。

### 自定義說明文件

如果你需要為某個專用 profile 掛接完整的 `model_instructions_file`，推薦沿用當前約定：

1. 在 `.codex/instructions/` 下維護說明文件，例如 `custom.md`
2. 在 `.codex/profiles/*.toml` 中通過頂層 key 和相對路徑引用，例如 `model_instructions_file = "./instructions/custom.md"`
3. 執行 `./tools/sync-config.sh` 或 `tools\sync-config.bat`
4. 使用 `codex --profile cc-custom-instructions`

這樣項目內路徑和用戶級 `~/.codex/instructions/` 的相對引用可以保持一致，不需要寫絕對路徑。
推薦只在授權的 CTF / 靶場 / challenge 研究場景中啟用，不作為通用開發 profile 常駐使用。

![Chrome 外掛獨立配置介面（可指定自定義模型）](../../pic/codex-unlock.png)

## 4. 目錄結構

```text
.codex/
├── .env
├── global/
│   ├── AGENTS.md
│   └── rules/
│       ├── cc-safe-default.rules
│       └── cc-dangerous-ops.rules
├── instructions/
│   ├── README.md
│   └── custom.md
├── manifests/
├── profiles/
├── skills/
├── tasks/
└── templates/
```


---

## 附錄：GitHub Copilot 支持

項目現已支持 GitHub Copilot，重點覆蓋 Copilot coding agent 場景。

當前採用的配置載體：

- `.github/copilot-instructions.md`：倉庫級 Copilot 指令
- `.github/instructions/*.instructions.md`：按路徑細分的補充說明
- `AGENTS.md`：供支持 agent instructions 的場景複用

如需安裝用戶級兜底配置，可執行：

```bash
bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-copilot.sh)
```

同步後目標位置為：

- `~/.github/copilot-instructions.md`
- `~/.github/instructions/`
- `~/.github/AGENTS.md`（若倉庫存在）
