#!/bin/bash
set -e

# Gemini CLI 一鍵安裝腳本
# 用法: bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-gemini.sh)

echo "=== swarm-dev-kit Gemini CLI 安裝器 ==="
echo ""

# 依賴檢查
check_dependencies() {
    local missing_deps=()

    if ! command -v git &> /dev/null; then
        missing_deps+=("git")
    fi

    if ! command -v rsync &> /dev/null; then
        missing_deps+=("rsync")
    fi

    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo "❌ 缺少依賴：${missing_deps[*]}"
        echo ""
        echo "請先安裝："
        for dep in "${missing_deps[@]}"; do
            echo "  - $dep"
        done
        exit 1
    fi
}

echo "🔍 檢查依賴..."
check_dependencies
echo "  ✓ git"
echo "  ✓ rsync"
echo ""

# 檢查是否已安裝
INSTALL_DIR="$HOME/.gemini/.swarm-dev-kit"
if [ -d "$INSTALL_DIR" ]; then
    echo "⚠️  檢測到已安裝"
    echo ""
    echo "安裝位置: $INSTALL_DIR"
    cd "$INSTALL_DIR"
    echo "當前版本: $(git log -1 --pretty=format:'%h - %s (%ar)' 2>/dev/null || echo '無法獲取版本信息')"
    echo ""
    echo "是否更新到最新版本？(y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "❌ 取消安裝"
        exit 0
    fi
    echo ""
    echo "🔄 更新現有安裝..."
    if ! git pull origin main; then
        echo "❌ 更新失敗，請檢查網路連接或手動更新"
        exit 1
    fi
else
    echo "📦 開始安裝..."
    echo ""

    # 檢查目錄權限
    if [ ! -w "$HOME" ]; then
        echo "❌ 權限錯誤：無法寫入 $HOME"
        exit 1
    fi

    # 創建父目錄
    mkdir -p "$HOME/.gemini"

    # Clone 到 Gemini 配置目錄
    if ! git clone https://github.com/jacky100888/swarm-dev-kit.git "$INSTALL_DIR"; then
        echo "❌ 克隆失敗，請檢查："
        echo "  1. 網路連接是否正常"
        echo "  2. 是否可以訪問 GitHub"
        echo "  3. 是否需要配置代理"
        exit 1
    fi
    cd "$INSTALL_DIR"
    echo "  ✓ 倉庫克隆完成"
fi

echo ""
echo "🔧 同步配置到 Gemini CLI..."

# 執行同步腳本（只同步 Gemini 部分）
if [ -f "./tools/sync-config.sh" ]; then
    GEMINI_DIR="$HOME/.gemini"

    mkdir -p "$GEMINI_DIR/commands"
    mkdir -p "$GEMINI_DIR/skills"
    mkdir -p "$GEMINI_DIR/rules"
    mkdir -p "$GEMINI_DIR/policies"

    # 同步 commands
    if [ -d ".gemini/commands" ]; then
        rsync -a --delete .gemini/commands/ "$GEMINI_DIR/commands/"
        echo "  ✓ commands/"
    fi

    # 同步 skills
    if [ -d ".gemini/skills" ]; then
        rsync -a --delete .gemini/skills/ "$GEMINI_DIR/skills/"
        echo "  ✓ skills/"
    fi

    # 同步 rules
    if [ -d ".gemini/rules" ]; then
        rsync -a .gemini/rules/ "$GEMINI_DIR/rules/"
        echo "  ✓ rules/"
    fi

    # 同步 policies
    if [ -d ".gemini/policies" ]; then
        rsync -a .gemini/policies/ "$GEMINI_DIR/policies/"
        echo "  ✓ policies/"
    fi

    # 同步 GEMINI.md（如果不存在）
    if [ -f ".gemini/GEMINI.md" ] && [ ! -f "$GEMINI_DIR/GEMINI.md" ]; then
        cp .gemini/GEMINI.md "$GEMINI_DIR/GEMINI.md"
        echo "  ✓ GEMINI.md"
    fi

    # 同步 settings.json（如果不存在）
    if [ -f ".gemini/settings.json" ] && [ ! -f "$GEMINI_DIR/settings.json" ]; then
        cp .gemini/settings.json "$GEMINI_DIR/settings.json"
        echo "  ✓ settings.json"
    fi

    # 創建 manifest 標記
    echo "swarm-dev-kit" > "$GEMINI_DIR/commands/.swarm-dev-kit-managed"
    echo "swarm-dev-kit" > "$GEMINI_DIR/skills/.swarm-dev-kit-managed"
    echo "swarm-dev-kit" > "$GEMINI_DIR/rules/.swarm-dev-kit-managed"
else
    echo "❌ 錯誤：找不到同步腳本"
    exit 1
fi

echo ""
echo "✅ 安裝完成！"
echo ""
echo "📝 已同步配置到："
echo "  - $GEMINI_DIR/commands/"
echo "  - $GEMINI_DIR/skills/"
echo "  - $GEMINI_DIR/rules/"
echo "  - $GEMINI_DIR/policies/"
echo ""

# 安裝驗證
echo "🔍 驗證安裝..."
verify_success=true

if [ ! -d "$GEMINI_DIR/skills" ] || [ -z "$(ls -A "$GEMINI_DIR/skills" 2>/dev/null)" ]; then
    echo "  ⚠️  skills/ 目錄為空"
    verify_success=false
fi

if [ ! -d "$GEMINI_DIR/rules" ] || [ -z "$(ls -A "$GEMINI_DIR/rules" 2>/dev/null)" ]; then
    echo "  ⚠️  rules/ 目錄為空"
    verify_success=false
fi

if [ "$verify_success" = true ]; then
    echo "  ✓ 配置文件完整"
    echo ""
    echo "🔄 配置已生效，無需重啟"
else
    echo ""
    echo "⚠️  部分配置可能未同步成功，請檢查上述目錄"
fi

echo ""
echo "💡 提示："
echo "  - 更新配置：重新運行此腳本"
echo "  - 驗證安裝：在 Gemini CLI 中執行 /skills list"
echo "  - 卸載：刪除 $INSTALL_DIR 和上述配置目錄"
echo ""
echo "📖 文件：https://github.com/jacky100888/swarm-dev-kit"
