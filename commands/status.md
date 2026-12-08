---
description: 顯示當前加載的配置狀態
---

顯示當前 Claude Code 配置的加載狀態，幫助診斷配置問題。

## 輸出格式

```
## 當前配置狀態

### Rules（始終生效）
- claude-code-defensive.md - 防禦性規則
- ops-safety.md - 運維安全
- doc-sync.md - 文件同步
- bash-style.md - Bash 編寫規範
- lsp-usage.md - LSP 使用規則

### Skills（按需加載）
[根據本次會話操作的文件類型列出]
- go-dev（已觸發：操作了 .go 文件）
- 或：暫無觸發

### LSP（語言服務器）
[檢查各 LSP 服務器狀態]
- gopls: ✅ 可用 / ❌ 未安裝
- typescript-language-server: ✅ 可用 / ❌ 未安裝
- pyright: ✅ 可用 / ❌ 未安裝

### Commands（可用命令）
日常：/fix, /review, /review quick, /commit-msg
開發：/new-feature, /review security
設計：/design, /design checklist, /requirement, /requirement interrogate
初始化：/project-init, /project-scan, /style-extract
工具：/ruanzhu
診斷：/status, /check-toolsearch
```

## 執行步驟

1. 列出 `~/.claude/rules/` 下所有 `.md` 文件
2. 檢查本次會話是否觸發了任何 Skill
3. 檢查 LSP 服務器安裝狀態（gopls, typescript-language-server, pyright, jdtls）
4. 列出所有可用命令

## LSP 檢查命令

```bash
# Go
which gopls

# TypeScript
which typescript-language-server

# Python
which pyright

# Java (macOS)
which jdtls
```
