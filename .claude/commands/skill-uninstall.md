---
description: 卸載 swarm-dev-kit 配置體系（僅 Plugin Marketplace 安裝）
---

# swarm-dev-kit 卸載器

卸載通過 Plugin Marketplace 安裝的 swarm-dev-kit 配置體系。

**注意**：此命令僅卸載 Plugin Marketplace 安裝，不影響 external 方式安裝。

---

## 執行步驟

### 第 1 步：檢測安裝

```bash
# 檢查 Plugin Marketplace 安裝位置
PLUGIN_CACHE=$(find "$HOME/.claude/plugins/cache" -name "swarm-dev-kit" -type d 2>/dev/null | head -1)
PLUGIN_INSTALLED="$HOME/.claude/plugins/installed/swarm-dev-kit@swarm-dev-kit"
PLUGIN_MARKETPLACE="$HOME/.claude/plugins/marketplaces/swarm-dev-kit"

if [ -z "$PLUGIN_CACHE" ] && [ ! -d "$PLUGIN_INSTALLED" ] && [ ! -d "$PLUGIN_MARKETPLACE" ]; then
  echo "❌ 未檢測到 Plugin Marketplace 安裝"
  echo ""
  echo "如果你是通過 external 方式安裝，請手動刪除："
  echo "  rm -rf ~/.claude/external/swarm-dev-kit"
  exit 1
fi

echo "✅ 檢測到 Plugin Marketplace 安裝"
echo ""
```

### 第 2 步：顯示卸載內容 + 二次確認

```bash
echo "📋 將要刪除以下內容："
echo ""

if [ -n "$PLUGIN_CACHE" ]; then
  echo "  - 外掛快取: $PLUGIN_CACHE"
fi

if [ -d "$PLUGIN_INSTALLED" ]; then
  echo "  - 已安裝外掛: $PLUGIN_INSTALLED"
fi

if [ -d "$PLUGIN_MARKETPLACE" ]; then
  echo "  - Marketplace 源: $PLUGIN_MARKETPLACE"
fi

echo ""
echo "✅ 將保留以下配置（不會刪除）："
echo ""
echo "  - 用戶配置: ~/.claude/CLAUDE.md"
echo "  - 規則文件: ~/.claude/rules/"
echo "  - 技能文件: ~/.claude/skills/"
echo "  - 命令文件: ~/.claude/commands/"
echo "  - 其他用戶自定義配置"
echo ""
echo "⚠️  確認卸載？此操作不可恢復。"
echo ""
echo "請輸入 'yes' 確認卸載，或輸入 'no' 取消："
```

等待用戶輸入：
- 輸入 `yes` → 繼續執行卸載
- 輸入其他內容 → 取消卸載，退出

### 第 3 步：執行卸載

```bash
echo ""
echo "🗑️  開始卸載..."
echo ""

# 刪除外掛快取
if [ -n "$PLUGIN_CACHE" ]; then
  rm -rf "$PLUGIN_CACHE"
  if [ $? -eq 0 ]; then
    echo "✓ 已刪除外掛快取"
  else
    echo "✗ 刪除外掛快取失敗"
  fi
fi

# 刪除已安裝外掛
if [ -d "$PLUGIN_INSTALLED" ]; then
  rm -rf "$PLUGIN_INSTALLED"
  if [ $? -eq 0 ]; then
    echo "✓ 已刪除已安裝外掛"
  else
    echo "✗ 刪除已安裝外掛失敗"
  fi
fi

# 刪除 marketplace 源
if [ -d "$PLUGIN_MARKETPLACE" ]; then
  rm -rf "$PLUGIN_MARKETPLACE"
  if [ $? -eq 0 ]; then
    echo "✓ 已刪除 Marketplace 源"
  else
    echo "✗ 刪除 Marketplace 源失敗"
  fi
fi

echo ""
echo "✅ 卸載完成"
```

### 第 4 步：重裝提示

```bash
echo ""
echo "📝 如需重新安裝，請執行："
echo ""
echo "  /plugin marketplace add jacky100888/swarm-dev-kit"
echo "  /plugin install swarm-dev-kit@swarm-dev-kit"
echo ""
echo "或訪問項目主頁："
echo "  https://github.com/jacky100888/swarm-dev-kit"
echo ""
```

---

## 注意事項

1. **僅卸載 Plugin Marketplace 安裝**：不影響 external 方式安裝
2. **保留用戶配置**：不刪除 `~/.claude/` 下的用戶自定義配置
3. **需要二次確認**：防止誤操作
4. **清理臨時文件**：刪除所有外掛相關的快取和臨時文件

---

## 卸載後

卸載後，以下內容會被刪除：
- `~/.claude/plugins/cache/swarm-dev-kit/`
- `~/.claude/plugins/installed/swarm-dev-kit@swarm-dev-kit/`
- `~/.claude/plugins/marketplaces/swarm-dev-kit/`

以下內容會保留：
- `~/.claude/CLAUDE.md`
- `~/.claude/rules/`
- `~/.claude/skills/`
- `~/.claude/commands/`
- 其他用戶自定義配置
