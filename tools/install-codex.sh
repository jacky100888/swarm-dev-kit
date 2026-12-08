#!/bin/bash
set -e

# Codex CLI 一鍵安裝腳本
# 用法: bash <(curl -sL https://raw.githubusercontent.com/jacky100888/swarm-dev-kit/main/tools/install-codex.sh)

echo "=== swarm-dev-kit Codex CLI 安裝器 ==="
echo ""

# 依賴檢查
check_dependencies() {
    local missing_deps=()

    if ! command -v git &> /dev/null; then
        missing_deps+=("git")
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
echo ""

# 檢查是否已安裝
INSTALL_DIR="$HOME/.codex/.swarm-dev-kit"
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
    mkdir -p "$HOME/.codex"

    # Clone 到 Codex 配置目錄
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
echo "🔧 同步配置到 Codex CLI..."
echo ""

if [ -f "./tools/sync-config.sh" ]; then
    SWARM_DEV_KIT_SYNC_TARGETS=codex ./tools/sync-config.sh
else
    echo "❌ 錯誤：找不到同步腳本"
    exit 1
fi

CODEX_DIR="$HOME/.codex"
AGENTS_SKILLS_DIR="$HOME/.agents/skills"

echo ""
echo "✅ 安裝完成！"
echo ""
echo "📝 已同步配置到："
echo "  - $CODEX_DIR/AGENTS.md"
echo "  - $CODEX_DIR/rules/"
echo "  - $CODEX_DIR/instructions/"
echo "  - $CODEX_DIR/*.config.toml"
echo "  - $AGENTS_SKILLS_DIR/"
echo ""

# 安裝驗證
echo "🔍 驗證安裝..."
verify_success=true

if [ ! -d "$AGENTS_SKILLS_DIR" ] || [ -z "$(ls -A "$AGENTS_SKILLS_DIR" 2>/dev/null)" ]; then
    echo "  ⚠️  skills/ 目錄為空"
    verify_success=false
fi

if [ ! -d "$CODEX_DIR/rules" ] || [ -z "$(ls -A "$CODEX_DIR/rules" 2>/dev/null)" ]; then
    echo "  ⚠️  rules/ 目錄為空"
    verify_success=false
fi

if [ ! -f "$CODEX_DIR/cc-balanced.config.toml" ]; then
    echo "  ⚠️  cc-balanced profile 未同步"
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
echo "  - 會話內安裝：在 Codex 中執行 \$skill-installer install"
echo "  - 卸載：刪除 $INSTALL_DIR 和上述配置目錄"
echo ""
echo "📖 文件：https://github.com/jacky100888/swarm-dev-kit"
