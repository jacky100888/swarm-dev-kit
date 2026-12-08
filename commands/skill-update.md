---
description: 更新 swarm-dev-kit 配置體系到最新版本
---

# swarm-dev-kit 更新器

更新已安裝的 swarm-dev-kit 配置體系到最新版本。

---

## 執行步驟

### 第 1 步：檢查安裝狀態

```bash
INSTALL_DIR="$HOME/.claude/external/swarm-dev-kit"

if [ ! -d "$INSTALL_DIR" ]; then
  echo "❌ 未檢測到安裝"
  echo ""
  echo "請先執行 /skill-install 安裝配置體系"
  exit 1
fi

echo "📦 檢查更新..."
echo ""

cd "$INSTALL_DIR"

# 檢查是否是 Git 倉庫
if [ ! -d ".git" ]; then
  echo "❌ 錯誤：安裝目錄不是 Git 倉庫"
  echo "建議重新安裝：/skill-install"
  exit 1
fi
```

### 第 2 步：顯示當前版本

```bash
echo "當前版本:"
git log -1 --pretty=format:"%h - %s (%ar)" 2>/dev/null
echo ""
echo ""

# 獲取遠程更新
git fetch origin main

# 檢查是否有更新
LOCAL=$(git rev-parse HEAD)
REMOTE=$(git rev-parse origin/main)

if [ "$LOCAL" = "$REMOTE" ]; then
  echo "✅ 已是最新版本，無需更新"
  exit 0
fi

echo "🔄 發現新版本，準備更新..."
echo ""
```

### 第 3 步：顯示變更摘要

```bash
echo "📝 變更摘要:"
echo ""
git log --oneline HEAD..origin/main | head -10
echo ""

# 如果變更超過 10 條，顯示提示
CHANGE_COUNT=$(git rev-list --count HEAD..origin/main)
if [ "$CHANGE_COUNT" -gt 10 ]; then
  echo "（共 $CHANGE_COUNT 個變更，僅顯示最近 10 個）"
  echo ""
fi
```

### 第 4 步：拉取最新程式碼

```bash
echo "⬇️  拉取最新程式碼..."
echo ""

git pull origin main

if [ $? -ne 0 ]; then
  echo "❌ 更新失敗"
  echo ""
  echo "可能原因："
  echo "  1. 網路連接問題"
  echo "  2. 本地有未提交的修改"
  echo "  3. 合併衝突"
  echo ""
  echo "建議："
  echo "  - 檢查網路連接"
  echo "  - 或重新安裝：/skill-install"
  exit 1
fi

echo "✓ 程式碼更新完成"
```

### 第 5 步：重新同步配置

```bash
echo ""
echo "🔧 重新同步配置..."
echo ""

if [ -f "./tools/sync-config.sh" ]; then
  ./tools/sync-config.sh
else
  echo "❌ 錯誤：找不到同步腳本"
  exit 1
fi
```

### 第 6 步：顯示更新結果

```bash
echo ""
echo "✅ 更新完成！"
echo ""
echo "📝 新版本:"
git log -1 --pretty=format:"%h - %s (%ar)"
echo ""
echo ""
echo "🔄 配置已生效，無需重啟"
echo ""
echo "💡 提示："
echo "  - 查看完整變更：cd $INSTALL_DIR && git log"
echo "  - 查看狀態：/status"
echo ""
echo "📖 文件：https://github.com/jacky100888/swarm-dev-kit"
```

---

## 錯誤處理

**未安裝**：
```bash
if [ ! -d "$INSTALL_DIR" ]; then
  echo "❌ 未檢測到安裝，請先執行："
  echo "  /skill-install"
  exit 1
fi
```

**網路錯誤**：
```bash
if ! git pull origin main; then
  echo "❌ 網路錯誤，請檢查："
  echo "  1. 網路連接是否正常"
  echo "  2. 是否可以訪問 GitHub"
  echo "  3. 是否需要配置代理"
  exit 1
fi
```

**本地修改衝突**：
```bash
# 如果有本地修改，提示用戶
if ! git diff-index --quiet HEAD --; then
  echo "⚠️  檢測到本地修改"
  echo ""
  echo "建議："
  echo "  1. 備份本地修改"
  echo "  2. 重新安裝：/skill-install"
  exit 1
fi
```

---

## 注意事項

- 更新前會顯示變更摘要
- 自動重新同步配置到 `~/.claude/`
- 如果本地有修改，建議重新安裝
- 更新後配置立即生效，無需重啟

---

## 規則溯源

```
> 📋 本回復遵循：`skill-update` - swarm-dev-kit 更新器
```
