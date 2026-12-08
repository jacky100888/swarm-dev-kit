---
name: skill-installer
description: 一鍵安裝 swarm-dev-kit 配置體系到 Codex CLI
trigger: explicit
---

# swarm-dev-kit Skill 安裝器（Codex）

一鍵安裝 swarm-dev-kit AI 編碼助手配置體系到 Codex CLI。

---

## 使用方式

```bash
$skill-installer install https://github.com/jacky100888/swarm-dev-kit/.codex/skills/cc-skill-installer
```

或指定 GitHub URL（未來擴展）：

```bash
$skill-installer install https://github.com/jacky100888/swarm-dev-kit
```

---

## 執行步驟

### 第 1 步：檢查安裝狀態

```bash
INSTALL_DIR="$HOME/.codex/.swarm-dev-kit"

if [ -d "$INSTALL_DIR" ]; then
  echo "⚠️  檢測到已安裝"
  echo ""
  echo "安裝位置: $INSTALL_DIR"
  echo ""
  cd "$INSTALL_DIR"
  echo "當前版本:"
  git log -1 --pretty=format:"%h - %s (%ar)" 2>/dev/null || echo "無法獲取版本信息"
  echo ""
  echo ""
  echo "是否更新到最新版本？(y/N)"
  read -r response
  if [[ ! "$response" =~ ^[Yy]$ ]]; then
    echo "❌ 取消安裝"
    exit 0
  fi
  echo "🔄 更新現有安裝..."
  git pull origin main
else
  echo "📦 開始安裝 swarm-dev-kit..."
  echo ""

  # 創建安裝目錄
  mkdir -p "$HOME/.codex"

  # Clone 倉庫
  git clone https://github.com/jacky100888/swarm-dev-kit.git "$INSTALL_DIR"

  if [ $? -ne 0 ]; then
    echo "❌ 克隆失敗，請檢查網路連接"
    exit 1
  fi

  cd "$INSTALL_DIR"
  echo "✓ 倉庫克隆完成"
fi
```

### 第 2 步：執行同步腳本

```bash
echo ""
echo "🔧 同步配置到 Codex..."
echo ""

if [ -f "./tools/sync-config.sh" ]; then
  # 只執行 Codex 部分的同步
  SWARM_DEV_KIT_SYNC_TARGETS=codex ./tools/sync-config.sh
else
  echo "❌ 錯誤：找不到同步腳本"
  exit 1
fi
```

### 第 3 步：顯示安裝結果

```bash
echo ""
echo "✅ 安裝完成！"
echo ""
echo "📝 已同步配置到："
echo "  - ~/.codex/AGENTS.md（受管區塊）"
echo "  - ~/.codex/rules/"
echo "  - ~/.codex/instructions/"
echo "  - ~/.codex/*.config.toml（profiles）"
echo "  - ~/.agents/skills/"
echo ""
echo "🔄 配置已生效，無需重啟"
echo ""
echo "💡 後續操作："
echo "  - 更新配置：重新運行 \$skill-installer install"
echo "  - 查看狀態：\$cc-status"
echo "  - 卸載：手動刪除 $INSTALL_DIR 和上述配置"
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
if [ ! -w "$HOME/.codex" ]; then
  echo "❌ 權限錯誤：無法寫入 ~/.codex/"
  echo "請檢查目錄權限"
  exit 1
fi
```

---

## 注意事項

- 安裝位置：`~/.codex/.swarm-dev-kit/`
- 配置同步到：`~/.codex/`、`~/.agents/skills/`
- `AGENTS.md` 使用受管區塊合併，profiles 使用獨立 `*.config.toml` 文件，不會覆蓋用戶自定義配置
- 支持重複安裝（自動檢測並提示更新）

---

## 規則溯源

```
> 📋 本回復遵循：`skill-installer` - swarm-dev-kit Codex 安裝器
```
