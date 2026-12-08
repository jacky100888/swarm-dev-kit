---
description: 一鍵安裝 swarm-dev-kit 配置體系
---

# swarm-dev-kit 安裝器

一鍵安裝 swarm-dev-kit AI 編碼助手配置體系到 Claude Code。

---

## 執行步驟

### 第 1 步：檢查安裝狀態

```bash
# 檢查三種可能的安裝位置
EXTERNAL_DIR="$HOME/.claude/external/swarm-dev-kit"
PLUGIN_INSTALLED="$HOME/.claude/plugins/installed/swarm-dev-kit@swarm-dev-kit"
PLUGIN_CACHE=$(find "$HOME/.claude/plugins/cache" -name "swarm-dev-kit" -type d 2>/dev/null | head -1)

if [ -n "$PLUGIN_CACHE" ] || [ -d "$PLUGIN_INSTALLED" ]; then
  echo "✅ 檢測到通過 Plugin Marketplace 安裝"
  echo ""
  echo "安裝位置: ${PLUGIN_CACHE:-$PLUGIN_INSTALLED}"
  echo ""
  echo "📝 說明："
  echo "- Plugin Marketplace 安裝會自動同步 skills 和 commands"
  echo "- 如需完整配置（rules、templates 等），請繼續執行同步"
  echo ""
  echo "是否執行完整同步？"
  INSTALL_DIR="${PLUGIN_CACHE:-$PLUGIN_INSTALLED}"
elif [ -d "$EXTERNAL_DIR" ]; then
  echo "✅ 檢測到通過 external 方式安裝"
  echo ""
  echo "安裝位置: $EXTERNAL_DIR"
  echo ""
  cd "$EXTERNAL_DIR"
  echo "當前版本:"
  git log -1 --pretty=format:"%h - %s (%ar)" 2>/dev/null || echo "無法獲取版本信息"
  echo ""
  echo ""
  echo "是否更新到最新版本？"
  INSTALL_DIR="$EXTERNAL_DIR"
fi
```

如果已安裝，詢問用戶：
- Plugin Marketplace 安裝 → 詢問是否執行完整同步
- External 安裝 → 詢問是否更新
- 用戶回答"是" → 繼續執行
- 用戶回答"否" → 退出

### 第 2 步：Clone 倉庫（僅全新安裝）

**僅在未檢測到任何安裝時執行此步驟。**

```bash
echo "📦 開始安裝 swarm-dev-kit..."
echo ""

# 創建外部擴展目錄
INSTALL_DIR="$HOME/.claude/external/swarm-dev-kit"
mkdir -p "$HOME/.claude/external"

# Clone 倉庫
git clone https://github.com/jacky100888/swarm-dev-kit.git "$INSTALL_DIR"

if [ $? -ne 0 ]; then
  echo "❌ 克隆失敗，請檢查網路連接"
  exit 1
fi

echo "✓ 倉庫克隆完成"
```

### 第 3 步：執行同步腳本

```bash
echo ""
echo "🔧 同步配置到 Claude Code..."
echo ""

cd "$INSTALL_DIR"

# 執行同步腳本
if [ -f "./tools/sync-config.sh" ]; then
  ./tools/sync-config.sh
else
  echo "❌ 錯誤：找不到同步腳本"
  exit 1
fi
```

### 第 4 步：顯示安裝結果

```bash
echo ""
echo "✅ 安裝完成！"
echo ""
echo "📝 已同步配置到："
echo "  - ~/.claude/rules/"
echo "  - ~/.claude/skills/"
echo "  - ~/.claude/commands/"
echo "  - ~/.claude/templates/"
echo ""
echo "🔄 配置已生效，無需重啟"
echo ""
echo "💡 後續操作："
echo "  - 更新配置：/skill-update"
echo "  - 查看狀態：/status"
echo "  - 卸載：手動刪除 $INSTALL_DIR 和 ~/.claude/ 下的配置"
echo ""
echo "📖 文件：https://github.com/jacky100888/swarm-dev-kit"
```

---

## 錯誤處理

**網路錯誤**：
```bash
if ! git clone ...; then
  echo "❌ 網路錯誤，請檢查："
  echo "  1. 網路連接是否正常"
  echo "  2. 是否可以訪問 GitHub"
  echo "  3. 是否需要配置代理"
  exit 1
fi
```

**權限錯誤**：
```bash
if [ ! -w "$HOME/.claude" ]; then
  echo "❌ 權限錯誤：無法寫入 ~/.claude/"
  echo "請檢查目錄權限"
  exit 1
fi
```

---

## 注意事項

- 安裝位置：`~/.claude/external/swarm-dev-kit/`
- 配置同步到：`~/.claude/rules/`、`~/.claude/skills/`、`~/.claude/commands/`、`~/.claude/templates/`
- 不會覆蓋用戶自定義配置（sync-config.sh 使用增量同步）
- 支持重複安裝（自動檢測並提示更新）

---

## 規則溯源

```
> 📋 本回復遵循：`skill-install` - swarm-dev-kit 安裝器
```
