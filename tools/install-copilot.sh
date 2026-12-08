#!/bin/bash
set -e

# GitHub Copilot 一鍵安裝腳本
# 用法: bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-copilot.sh)

echo "=== swarm-dev-kit GitHub Copilot 安裝器 ==="
echo ""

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

INSTALL_DIR="$HOME/.config/github-copilot/swarm-dev-kit"
TARGET_GITHUB_DIR="$HOME/.github"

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

    if [ ! -w "$HOME" ]; then
        echo "❌ 權限錯誤：無法寫入 $HOME"
        exit 1
    fi

    mkdir -p "$HOME/.config/github-copilot"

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
echo "🔧 同步配置到 GitHub Copilot..."

mkdir -p "$TARGET_GITHUB_DIR/instructions"

if [ -d ".github/instructions" ]; then
    rsync -a --delete .github/instructions/ "$TARGET_GITHUB_DIR/instructions/"
    echo "  ✓ instructions/"
fi

if [ -f ".github/copilot-instructions.md" ]; then
    cp .github/copilot-instructions.md "$TARGET_GITHUB_DIR/copilot-instructions.md"
    echo "  ✓ copilot-instructions.md"
fi

if [ -f "AGENTS.md" ]; then
    cp AGENTS.md "$TARGET_GITHUB_DIR/AGENTS.md"
    echo "  ✓ AGENTS.md"
else
    echo "  ⚠️  未找到倉庫根 AGENTS.md，已跳過"
fi

echo "swarm-dev-kit" > "$TARGET_GITHUB_DIR/instructions/.swarm-dev-kit-managed"

echo ""
echo "✅ 安裝完成！"
echo ""
echo "📝 已同步配置到："
echo "  - $TARGET_GITHUB_DIR/copilot-instructions.md"
echo "  - $TARGET_GITHUB_DIR/instructions/"
echo "  - $TARGET_GITHUB_DIR/AGENTS.md（若倉庫存在）"
echo ""
echo "💡 提示："
echo "  - 更新配置：重新運行此腳本"
echo "  - GitHub Copilot coding agent 會優先讀取倉庫內 AGENTS.md 與 .github/copilot-instructions.md"
echo "  - 若使用本機用戶級兜底，可複用已同步到 $TARGET_GITHUB_DIR 的配置"
echo ""
echo "📖 文件：https://github.com/jacky100888/swarm-dev-kit"
