# 故障排查指南

本文件提供常見問題的排查和解決方案。

## 安裝問題

### 問題 1：網路連接失敗

**症狀**：
```
❌ 克隆失敗，請檢查網路連接
```

**原因**：
- 無法訪問 GitHub
- 網路代理配置問題
- DNS 解析失敗

**解決方案**：
1. 檢查網路連接：`ping github.com`
2. 配置代理（如果需要）：
   ```bash
   export HTTP_PROXY=http://127.0.0.1:7890
   export HTTPS_PROXY=http://127.0.0.1:7890
   ```
3. 使用鏡像源（國內用戶）：
   ```bash
   git clone https://mirror.ghproxy.com/https://github.com/jacky100888/swarm-dev-kit.git
   ```

---

### 問題 2：權限錯誤

**症狀**：
```
❌ 權限錯誤：無法寫入 ~/.claude/
```

**原因**：
- 目錄權限不足
- 文件被其他進程佔用

**解決方案**：
```bash
# 檢查權限
ls -la ~/.claude/

# 修復權限
chmod -R u+w ~/.claude/

# 如果目錄不存在，創建它
mkdir -p ~/.claude/
```

---

### 問題 3：依賴缺失

**症狀**：
```
❌ 缺少依賴：git rsync
```

**原因**：
- 系統未安裝必要工具

**解決方案**：

**macOS**：
```bash
# 安裝 Homebrew（如果未安裝）
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 安裝依賴
brew install git rsync
```

**Ubuntu/Debian**：
```bash
sudo apt update
sudo apt install git rsync
```

**CentOS/RHEL**：
```bash
sudo yum install git rsync
```

---

## 配置加載問題

### 問題 4：Rules 未加載

**症狀**：
- `/status` 顯示 Rules 數量為 0
- Claude 不遵循防禦性規則

**原因**：
- 文件路徑錯誤
- 文件權限問題
- CLI 未重啟

**解決方案**：
```bash
# 1. 檢查文件是否存在
ls ~/.claude/rules/

# 2. 檢查文件權限
chmod +r ~/.claude/rules/*.md

# 3. 重啟 Claude Code
# 退出並重新啟動
```

---

### 問題 5：Skills 未觸發

**症狀**：
- 操作 `.go` 文件時，go-dev 技能未自動加載
- `/status` 顯示 Skills 數量為 0

**原因**：
- Skills 目錄為空
- `SKILL.md` frontmatter 格式錯誤
- 文件路徑不匹配

**解決方案**：
```bash
# 1. 檢查 skills 目錄
ls ~/.claude/skills/

# 2. 檢查 go-dev 技能
cat ~/.claude/skills/go-dev/SKILL.md | head -10

# 3. 驗證 frontmatter 格式
# 應該包含：
# ---
# name: go-dev
# description: ...
# ---

# 4. 重新同步配置
cd /path/to/swarm-dev-kit
./tools/sync-config.sh
```

---

### 問題 6：Commands 無法執行

**症狀**：
- 輸入 `/fix` 提示命令不存在
- `/status` 顯示 Commands 數量為 0

**原因**：
- Commands 目錄為空
- 文件權限問題
- 命令名稱衝突

**解決方案**：
```bash
# 1. 檢查 commands 目錄
ls ~/.claude/commands/

# 2. 檢查文件權限
chmod +r ~/.claude/commands/*.md

# 3. 驗證命令格式
cat ~/.claude/commands/fix.md | head -5

# 4. 重啟 Claude Code
```

---

## Plugin Marketplace 問題

### 問題 7：Marketplace 添加失敗

**症狀**：
```
/plugin marketplace add jacky100888/swarm-dev-kit
❌ Failed to add marketplace
```

**原因**：
- GitHub 訪問受限
- 倉庫不存在或私有
- 網路問題

**解決方案**：
```bash
# 1. 驗證倉庫可訪問
curl -I https://github.com/jacky100888/swarm-dev-kit

# 2. 檢查 .claude-plugin/marketplace.json
curl https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/.claude-plugin/marketplace.json

# 3. 使用完整 URL
/plugin marketplace add https://github.com/jacky100888/swarm-dev-kit.git
```

---

### 問題 8：Plugin 安裝失敗

**症狀**：
```
/plugin install swarm-dev-kit@swarm-dev-kit
❌ Plugin not found
```

**原因**：
- Marketplace 未正確添加
- Plugin 名稱錯誤
- 快取問題

**解決方案**：
```bash
# 1. 列出已添加的 marketplaces
/plugin marketplace list

# 2. 更新 marketplace
/plugin marketplace update swarm-dev-kit

# 3. 重新安裝
/plugin install swarm-dev-kit@swarm-dev-kit
```

---

## Codex 特定問題

### 問題 9：$skill-installer 不可用

**症狀**：
```
$skill-installer install
❌ Skill not found
```

**原因**：
- Skill 未同步到 `~/.agents/skills/`
- Codex 未識別 skill

**解決方案**：
```bash
# 1. 檢查 skill 是否存在
ls ~/.agents/skills/cc-skill-installer/

# 2. 手動同步
cd /path/to/swarm-dev-kit
./tools/sync-config.sh

# 3. 使用 Shell 腳本替代
bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-codex.sh)
```

---

### 問題 10：Profile 切換無效

**症狀**：
```
codex -p cc-balanced
# 但行為未改變
```

**原因**：
- Profile 未正確合併到 `~/.codex/config.toml`
- Profile 配置錯誤

**解決方案**：
```bash
# 1. 檢查 config.toml
cat ~/.codex/config.toml | grep -A 10 "\[profiles\.\"cc-balanced\"\]"

# 2. 重新同步
cd /path/to/swarm-dev-kit
./tools/sync-config.sh

# 3. 驗證 profile
codex -p cc-balanced --version
```

---

## Gemini CLI 特定問題

### 問題 11：認證失敗

**症狀**：
```
❌ Authentication failed
```

**原因**：
- API Key 未配置
- OAuth 認證過期

**解決方案**：

**方式 A：OAuth 重新認證**
```bash
# 刪除舊憑證
rm ~/.gemini/oauth_creds.json

# 重新啟動 Gemini CLI
gemini
# 瀏覽器會自動打開認證頁面
```

**方式 B：配置 API Key**
```bash
# 獲取 API Key：https://aistudio.google.com/app/apikey
echo 'GEMINI_API_KEY="你的API密鑰"' >> ~/.gemini/.env
```

---

### 問題 12：網路超時（國內用戶）

**症狀**：
```
❌ Connection timeout
```

**原因**：
- 無法訪問 Google API
- 網路代理未配置

**解決方案**：
```bash
# 1. 複製代理配置模板
cp .gemini/.env.example .gemini/.env

# 2. 編輯 .env 文件
# HTTP_PROXY=http://127.0.0.1:你的端口
# HTTPS_PROXY=http://127.0.0.1:你的端口

# 3. 重啟 Gemini CLI
gemini
```

---

## Cursor 特定問題

### 問題 13：Rules 未生效

**症狀**：
- Cursor Agent 不遵循規則
- `.cursor/rules/` 中的規則未加載

**原因**：
- Rules 格式錯誤（`.mdc` 格式）
- `alwaysApply` 或 `globs` 配置錯誤

**解決方案**：
```bash
# 1. 檢查 rules 文件
cat .cursor/rules/defensive.mdc | head -10

# 2. 驗證 frontmatter 格式
# ---
# alwaysApply: true
# ---

# 3. 重啟 Cursor
```

---

### 問題 14：Skills 未自動觸發

**症狀**：
- 操作 `.go` 文件時，go-dev 技能未加載

**原因**：
- Skills 的 `description` 不夠明確
- Cursor Agent 未識別語義

**解決方案**：
```bash
# 1. 檢查 skill 的 description
cat ~/.cursor/skills/go-dev/SKILL.md | grep -A 5 "description"

# 2. 手動引用 skill
# 在 Cursor Agent 中輸入：@go-dev

# 3. 使用命令替代
/fix 問題描述
```

---

## 通用調試技巧

### 啟用調試模式

**Claude Code**：
```bash
claude --debug
```

**Codex**：
```bash
codex --verbose
```

**Gemini CLI**：
```bash
gemini --log-level debug
```

### 檢查日誌文件

**Claude Code**：
```bash
tail -f ~/.claude/logs/claude-code.log
```

**Codex**：
```bash
tail -f ~/.codex/logs/codex.log
```

**Gemini CLI**：
```bash
tail -f ~/.gemini/logs/gemini-cli.log
```

### 清理快取

**Claude Code**：
```bash
rm -rf ~/.claude/cache/
```

**Codex**：
```bash
rm -rf ~/.codex/cache/
```

**Gemini CLI**：
```bash
rm -rf ~/.gemini/cache/
```

---

## 獲取幫助

如果以上方法都無法解決問題，請：

1. **查看完整日誌**：啟用調試模式並複製完整錯誤信息
2. **檢查版本**：確認使用的是最新版本
3. **提交 Issue**：[GitHub Issues](https://github.com/jacky100888/swarm-dev-kit/issues)
4. **聯繫作者**：參考 README 中的聯繫方式

提交 Issue 時，請包含：
- 操作系統和版本
- CLI/IDE 版本
- 完整錯誤信息
- 復現步驟
