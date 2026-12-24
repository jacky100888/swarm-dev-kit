<div align="center">

# swarm-dev-kit

**多模型 Swarm 協作與防禦性 AI 編碼配置體系**
**Multi-Model Swarm Workflow & Defensive AI Coding Config Kit**

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.2.0-blue.svg)](.claude-plugin/plugin.json)
[![Platforms](https://img.shields.io/badge/platforms-Antigravity%20%7C%20Claude%20%7C%20Codex%20%7C%20Gemini%20%7C%20Cursor%20%7C%20Copilot-purple.svg)](#2-supported-platforms--models)

[繁體中文](#繁體中文介紹) · [English](#english-overview)

</div>

---

## 繁體中文介紹

`swarm-dev-kit` 不是零散的提示詞集合，而是一套面向**多模型協作工程**的可維護配置系統。
它將 **依風險分工的 Swarm 工作流** 與 **防禦性工程規範（Rules / Skills / Slash Commands）** 統一封裝，一次維護即可自動同步到六大主流 AI 開發工具（Antigravity CLI、Claude Code、Codex、Gemini CLI、Cursor、GitHub Copilot）。

### 1. Swarm 工作流

以 [Swarm 規則](.claude/skills/swarm-workflow/SKILL.md) 為準。Lulu 用目前對話的模型統籌，日常 effort 用 medium 或 high，難題再調高。只有 Jacky 點名或需要大型平行研究時，才另開 Codex Ultra。同一任務優先延續對話，依難度、風險、額度與可用性分工。簡單修改由 Lulu 直接做，或交一位開發者。

- **設計**　有契約或架構需求時優先交 Claude-Spec（Fable 5.2 High，額度不足時暫用 Opus 5.6 High）。新 UI 優先由 Gemini-Design 使用 Stitch，既有設計可沿用，Lulu 或負責的開發者可補位。實作後以瀏覽器驗證。
- **開發**　Codex-Dev 主責核心與整合，Gemini-Dev 可協作低風險功能及文件。修 bug 先寫失敗測試，修完轉綠。改共用檔先列呼叫端，合併後同輪驗證。送驗前實際啟動程式，操作受影響的路徑，步驟記在專案的 `.claude/skills/verify/SKILL.md`。
- **驗收**　Claude-Accept 獨立驗收，預設使用 Opus 5.6 High。主驗無法執行或 Jacky 指定時由 Claude-QA（Sonnet 5.6 High）接手，兩者唯讀，不例行重複驗收。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收。權限、金流、schema migration、併發或風險不明時加 Daybreak-Red 一次。退件限可重現問題，由原開發者修正，複驗失敗項目及直接受影響的路徑。

在 Mac 手動使用 Codex 時，日常可執行 `codex -p cc-balanced`，重大任務可執行 `codex -p cc-deep`。安裝不改個人預設模型，也不會自動建立團隊或切換正在使用的對話。

### 2. 核心防禦性工程底線

- **契約對齊優先**：前後端聯調異常時，先核對後端真實 Handler 與統一成功回應格式，禁止以前端臨時相容長期掩蓋後端失配。
- **單檔行數硬限制**：Java ≤ 300、Go ≤ 400、Vue / TSX / JSX ≤ 200、TS / JS / Python ≤ 300（排除空行與純註解），超限前先拆模組。
- **零佔位符與零竄改**：嚴禁留下 `TODO` / `MVP` 佔位實作；嚴禁修改測試來適配錯誤程式碼，或開啟全域忽略開關（`skipLibCheck`、`-DskipTests`、`@ts-nocheck`）。
- **乾淨的 Git 提交**：覆蓋系統預設行為，嚴禁在 Commit Message 中自動寫入 `Co-Authored-By` 或 AI 署名。
- **統一語言規範**：回覆、註解與技術文件預設採用繁體中文（台灣習慣用語，`zh-Hant-TW`），技術術語與程式碼識別符保持英文原文。

### 2.5 硬防護安全攔截（Hooks & Policies）— 防止 AI 亂刪檔案

除了軟性的 Markdown 規則外，本套件在四個執行入口內建**執行前硬攔截**，即使在自動核准模式下也不會誤刪專案或破壞歷史：

| 平台 | 硬攔截機制 | 攔截範圍 |
| :--- | :--- | :--- |
| **Claude Code** | `PreToolUse` Hook（`hooks/guard-dangerous-ops.py` + `hooks/hooks.json`） | 攔截 `Bash` 危險刪除（`rm -rf` 非白名單目錄、`sudo rm`、`find -delete`）、破壞性 Git（`reset --hard`、`clean -fd`、`push --force/-f`、`checkout -- .`、`branch -D`）、`DROP TABLE/DATABASE`、`curl \| sh`、`Co-Authored-By` 偷塞署名，以及 `Write`/`Edit` 覆寫 `.env*` 與 SSH/私鑰憑證 |
| **Gemini CLI** | 高優先級 `policies/dangerous-ops.toml` (`priority = 900`, `decision = "deny"`) | 硬拒絕 `rm`、`sudo rm`、`git reset --hard`、`git clean`、`git push --force/-f`、`git checkout -- .`、`git branch -D`、`chmod -R 777`、`mkfs`、`dd` |
| **Codex** | `.codex/global/rules/cc-dangerous-ops.rules` (`decision = "forbidden"`) | 封鎖 `rm`、`sudo rm`、`git reset --hard`、`git clean -fd`、`git push --force/-f`、`git checkout -- .`、`git restore .`、`git branch -D`、`chmod -R 777`、`mkfs/dd/shred` |
| **Cursor** | `beforeShellExecution` Hook（`.cursor/hooks.json` 共用同一支 Python 攔截器） | 與 Claude Code 同步共用所有 Shell 危險指令與 `.env` 重新導向攔截規則 |

> ✅ 安全例外：允許針對明確建置暫存目錄（如 `rm -rf dist`、`node_modules/.cache`、`/tmp/...`）清理；可隨時執行 `python3 tools/test-hooks.py` 驗證全部 33 項安全攔截測試。

### 3. 快速開始與六平台同步

#### 方式 A：一鍵同步至本機六大 CLI / IDE（推薦）

```bash
git clone https://github.com/jacky100888/swarm-dev-kit.git
cd swarm-dev-kit
./tools/sync-config.sh
```

同步目標目錄：
- **Claude Code**：`~/.claude/`（`CLAUDE.md`、`rules/`、`skills/`、`commands/`、`templates/`）
- **Antigravity CLI**：`~/.gemini/config/`（`AGENTS.md`、`rules/`、`skills/`）
- **Gemini CLI**：`~/.gemini/`（`GEMINI.md`、`settings.json`、`commands/`、`skills/`、`rules/`、`policies/`）
- **Codex**：`~/.codex/` 與 `~/.agents/skills/`（受管合併 `AGENTS.md`、模型 Profiles、39 個 `cc-*` Skills）
- **Cursor**：`~/.cursor/`（`rules/`、`skills/`、`templates/`，保留原有設定與外掛）
- **GitHub Copilot**：`~/.github/`（`copilot-instructions.md` 與 `instructions/`）

> 💡 若只需同步特定工具，可指定環境變數：
> `SWARM_DEV_KIT_SYNC_TARGETS="claude,antigravity,codex" ./tools/sync-config.sh`

#### 方式 B：Claude Code Plugin Marketplace 安裝

在 Claude Code 會話中直接執行：

```bash
/plugin marketplace add jacky100888/swarm-dev-kit
/plugin install swarm-dev-kit@swarm-dev-kit
```

#### 單一真實來源（SSOT）維護 Skill

新增或修改任何 Skill 時，只需編輯 `.claude/skills/<skill-name>/`，再執行以下命令自動轉換並同步到全部平台與根目錄 `skills/`：

```bash
./tools/sync-skill.sh --force
```

### 4. 內建工作流指令與 24 個專項 Skills

| 指令 | 用途 |
| :--- | :--- |
| `/swarm` | 根據交付條件決定分工和驗收範圍 |
| `/design doc` | 需要時產出技術規格與契約 |
| `/new-feature` | 依需求與契約實作、測試、交接 |
| `/review` | 獨立驗收。支援 `full`、`quick`、`security`、`backup` |
| `/requirement`、`/fix`、`/optimize`、`/commit-msg`、`/project-init`、`/project-scan` | 需求澄清、修復、重構、提交與專案管理 |


**內建 24 個跨平台 Skills**：
- **協作與品質**：`swarm-workflow`、`code-quality-principles`、`refactor-safety`、`size-check`、`external-system-debugging`
- **後端與語言**：`go-dev`、`java-dev`、`python-dev`、`rust-dev`、`bash-style`
- **前端與 UI**：`frontend-dev`、`ui-ux-pro-max`
- **安全與生產防呆**：`api-design-safety`、`api-proxy-safety`、`field-mapping-safety`、`multi-tenant-safety`、`payment-callback-safety`、`query-performance-safety`、`redis-safety`、`storage-url-safety`、`streaming-export-safety`、`time-zone-safety`、`async-task-pattern`、`ops-safety`

---

## English Overview

`swarm-dev-kit` is a maintainable, cross-platform AI coding configuration system designed around the **risk-based Swarm workflow**. Maintain your defensive engineering rules, domain skills, and slash commands once, and sync them cleanly across **Antigravity CLI, Claude Code, Codex, Gemini CLI, Cursor, and GitHub Copilot**.

### 1. Multi-Model Swarm Architecture

Lulu coordinates with whichever model runs the current conversation, at medium or high effort, raising it only for hard problems. A separate Codex Ultra conversation is opened only when Jacky asks for it or for large parallel research. Reuse an existing conversation for the same role and task. Assign work by scope, availability and risk. The [workflow](.claude/skills/swarm-workflow/SKILL.md) describes the roles and evidence.

- Claude-Spec (Fable 5.2 High, with Opus 5.6 High as a temporary fallback) clarifies contracts when needed. Gemini-Design uses Stitch for new UI. Lulu or the assigned developer can take over design and iteration. Verify the result in a browser.
- Codex-Dev leads implementation. Gemini-Dev can take well-defined work. Reproduce bugs with a failing test first. After integration, test all affected callers together.
- Claude-Accept (Opus 5.6 High) independently verifies the result. Claude-QA (Sonnet 5.6 High) takes over when the primary reviewer is unavailable or Jacky requests it. Both are read-only. When Opus wrote the change, Claude-QA or another non-Opus member reviews it instead. Add one targeted Daybreak-Red review for permissions, payments, schema migrations, concurrency or unclear risk. Return reproducible failures to the original developer and retest affected paths.

### 2. Supported Platforms & Models

- **Antigravity CLI** (`.antigravity/`): `AGENTS.md`, frontmatter-scoped rules, 24 synced skills
- **Claude Code** (`.claude/` & `.claude-plugin/`): `CLAUDE.md`, rules, skills, commands, project templates, Marketplace plugin support
- **Codex** (`.codex/`): `AGENTS.md` managed block, `cc-balanced` (Astra High), `cc-deep` (Astra Ultra) and optional profiles, dangerous command guards, 39 `cc-*` skills
- **Gemini CLI** (`.gemini/`): `GEMINI.md`, `gemini-4-neon` / `gemini-4-hydrogen` aliases, TOML commands, skill namespace isolation
- **Cursor** (`.cursor/`): `.mdc` rules, skills, commands, templates
- **GitHub Copilot** (`.github/`): `copilot-instructions.md` and path-scoped `.instructions.md`

### 3. Quick Start

```bash
# 1. Clone and sync to all local CLIs / IDEs
git clone https://github.com/jacky100888/swarm-dev-kit.git
cd swarm-dev-kit
./tools/sync-config.sh

# 2. Edit a skill in .claude/skills/ and sync across all 6 platforms + root skills/
./tools/sync-skill.sh --force
```

Or install directly in **Claude Code**:

```bash
/plugin marketplace add jacky100888/swarm-dev-kit
/plugin install swarm-dev-kit@swarm-dev-kit
```

### 4. Defensive Engineering Guardrails

- **API Contract First**: Never mask backend response/pagination mismatches with permanent frontend workarounds.
- **Hard File-Size Limits**: Java ≤ 300, Go ≤ 400, Vue/TSX/JSX ≤ 200, TS/JS/Python ≤ 300 effective lines. Split modules proactively before exceeding limits.
- **Zero Placeholders & Zero Test Tampering**: No `TODO`/`MVP` stubs, no modifying tests to fit broken code, no global compiler/linter bypass flags (`skipLibCheck`, `-DskipTests`, `@ts-nocheck`).
- **Clean Git History**: Automatically forbids `Co-Authored-By` or AI trailers in commit messages.

---

### 4.5 Hard Safety Guardrails (Hooks & Policies)

Prompt rules alone are soft guardrails. `swarm-dev-kit` enforces **pre-execution hard blocks** across all major CLIs/IDEs:

- **Claude Code (`PreToolUse`)** & **Cursor (`beforeShellExecution`)**: Powered by a zero-dependency Python 3 guard (`hooks/guard-dangerous-ops.py`) that blocks destructive `rm -rf` (outside safe build caches like `dist` / `node_modules/.cache` / `/tmp/`), `sudo rm`, `git reset --hard`, `git clean -fd`, `git push --force/-f`, `git checkout -- .`, `git branch -D`, `find -delete`, `curl | sh`, `DROP TABLE/DATABASE`, AI `Co-Authored-By` commit trailers, and direct overwrites of `.env*` / SSH keys / `.pem` / `.key` files.
- **Gemini CLI (`policies/dangerous-ops.toml`)**: High-priority (`priority = 900`) `decision = "deny"` policy rules paired with read-only git allow rules.
- **Codex (`.codex/global/rules/cc-dangerous-ops.rules`)**: Native `forbidden` prefix rules for destructive file, git, and system commands.
- Run `python3 tools/test-hooks.py` anytime to verify all 33 automated safety guard test cases.

## 授權聲明 / License

本專案採用 **[MIT License](./LICENSE)** 開源釋出，個人、團隊與商業專案皆可自由使用、修改與分發。
Released under the **[MIT License](./LICENSE)** — free for personal, team, and commercial use.
