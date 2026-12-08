# 安裝驗證指南

安裝完成後，請按照以下步驟驗證配置是否正確加載。

## Claude Code

### 驗證配置加載

```bash
/status
```

應該看到：
- ✅ Rules 已加載（6+ 個規則）
- ✅ Skills 已加載（10+ 個技能）
- ✅ Commands 已加載（15+ 個命令）

### 驗證 Plugin Marketplace

```bash
/plugin list
```

應該看到 `swarm-dev-kit@swarm-dev-kit` 在已安裝列表中。

### 測試基本功能

```bash
# 測試命令
/fix 測試問題

# 測試技能（創建一個 .go 文件）
# 應該自動觸發 go-dev 技能
```

---

## Codex

### 驗證配置加載

```bash
$cc-status
```

應該看到：
- ✅ Global AGENTS 已加載
- ✅ Rules 已加載
- ✅ Skills 已同步到 `~/.agents/skills/`

### 驗證文件存在

```bash
# 檢查 AGENTS.md
cat ~/.codex/AGENTS.md | head -20

# 檢查 skills
ls ~/.agents/skills/ | grep cc-
```

### 測試基本功能

```bash
# 測試 workflow skill
$cc-fix 測試問題

# 測試 commit message 生成
$cc-commit-msg
```

---

## Gemini CLI

### 驗證配置加載

啟動 Gemini CLI 後，檢查配置：

```bash
# 檢查 skills
/skills list
```

應該看到：
- `go-dev`
- `java-dev`
- `frontend-dev`
- `python-dev`
- 等技能

### 驗證文件存在

```bash
# 檢查 GEMINI.md
cat ~/.gemini/GEMINI.md | head -20

# 檢查 skills
ls ~/.gemini/skills/
```

### 測試基本功能

```bash
# 測試命令
/fix 測試問題

# 測試 Context7 查詢
幫我查一下 Vue 3 的 defineModel 怎麼用
```

---

## Cursor

### 驗證配置加載

在 Cursor 中打開項目，檢查：

1. **Rules**：查看 `.cursor/rules/` 目錄
   ```bash
   ls .cursor/rules/
   ```
   應該看到 `.mdc` 文件

2. **Skills**：查看 `~/.cursor/skills/`
   ```bash
   ls ~/.cursor/skills/ | grep -E "(go-dev|java-dev|frontend-dev)"
   ```

### 測試基本功能

在 Cursor Agent 中：

```bash
# 測試命令
/fix 測試問題

# 測試技能（創建一個 .go 文件）
# 應該自動觸發 go-dev 技能
```

---

## 常見驗證問題

### 配置未加載

**症狀**：`/status` 或 `$cc-status` 顯示配置未加載

**解決方案**：
1. 確認安裝腳本執行成功
2. 重啟 CLI/IDE
3. 檢查文件權限：`ls -la ~/.claude/` 或 `~/.codex/`

### Skills 未觸發

**症狀**：操作 `.go` 文件時，go-dev 技能未自動加載

**解決方案**：
1. 確認 skills 目錄存在：`ls ~/.claude/skills/go-dev/`
2. 檢查 `SKILL.md` 的 frontmatter 是否正確
3. 重啟 CLI/IDE

### Commands 無法執行

**症狀**：輸入 `/fix` 提示命令不存在

**解決方案**：
1. 確認 commands 目錄存在：`ls ~/.claude/commands/`
2. 檢查文件權限：`chmod +r ~/.claude/commands/*.md`
3. 重啟 CLI/IDE

---

## 完整性檢查清單

### Claude Code

- [ ] `~/.claude/CLAUDE.md` 存在
- [ ] `~/.claude/rules/` 包含 6+ 個 `.md` 文件
- [ ] `~/.claude/skills/` 包含 10+ 個子目錄
- [ ] `~/.claude/commands/` 包含 15+ 個 `.md` 文件
- [ ] `/status` 命令可執行

### Codex

- [ ] `~/.codex/AGENTS.md` 存在
- [ ] `~/.codex/rules/` 包含 `.rules` 文件
- [ ] `~/.agents/skills/` 包含 `cc-*` 子目錄
- [ ] `$cc-status` 命令可執行

### Gemini CLI

- [ ] `~/.gemini/GEMINI.md` 存在
- [ ] `~/.gemini/skills/` 包含技能子目錄
- [ ] `~/.gemini/commands/` 包含 `.toml` 文件
- [ ] `/skills list` 命令可執行

### Cursor

- [ ] `.cursor/rules/` 包含 `.mdc` 文件
- [ ] `~/.cursor/skills/` 包含技能子目錄
- [ ] `/fix` 命令可執行
