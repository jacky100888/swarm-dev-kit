#!/usr/bin/env bash
# verify-gemini-new-feature.sh - 驗證 Gemini /new-feature 任務文件路徑修復
#
# 用法：
#   ./tools/verify-gemini-new-feature.sh                # 僅校驗本倉庫 toml 配置
#   ./tools/verify-gemini-new-feature.sh /path/project  # 也校驗目標項目同步狀態
#
# 校驗範圍：
#   1. 本倉庫 .gemini/commands/new-feature.toml 關鍵聲明齊全
#   2. 目標項目（若給）的 toml 與本倉庫一致
#   3. 輸出實地驗證步驟清單（用戶跑 gemini 後手動確認）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SRC_TOML="${REPO_ROOT}/.gemini/commands/new-feature.toml"

TARGET_PROJECT="${1:-}"

GREEN="\033[0;32m"
RED="\033[0;31m"
YELLOW="\033[0;33m"
NC="\033[0m"

pass() { printf "${GREEN}✅${NC} %s\n" "$1"; }
fail() { printf "${RED}❌${NC} %s\n" "$1"; exit 1; }
warn() { printf "${YELLOW}⚠️ ${NC} %s\n" "$1"; }

assert_toml_contains() {
    local toml="$1"
    local pattern="$2"
    local desc="$3"
    if grep -qE "${pattern}" "${toml}"; then
        pass "${desc}"
    else
        fail "${desc}（缺失模式: ${pattern}）"
    fi
}

echo "════════════════════════════════════════"
echo "  Gemini /new-feature 路徑修復驗證"
echo "════════════════════════════════════════"
echo ""

echo "▶ 第 1 步：本倉庫 toml 關鍵聲明校驗"
echo "  源文件: ${SRC_TOML}"
echo ""

[[ -f "${SRC_TOML}" ]] || fail ".gemini/commands/new-feature.toml 不存在"

assert_toml_contains "${SRC_TOML}" "\.gemini/tasks/" \
    "聲明任務文件路徑為 .gemini/tasks/"

assert_toml_contains "${SRC_TOML}" "cc-new-feature|cc-task-state|cc-\\*" \
    "禁止改派到 cc-* skill 系列"

assert_toml_contains "${SRC_TOML}" "禁止.*\.codex/tasks|不得.*\.codex/tasks" \
    "明確禁止寫入 .codex/tasks/"

echo ""

if [[ -n "${TARGET_PROJECT}" ]]; then
    echo "▶ 第 2 步：目標項目同步一致性校驗"
    echo "  目標: ${TARGET_PROJECT}"
    echo ""

    TARGET_TOML="${TARGET_PROJECT}/.gemini/commands/new-feature.toml"
    if [[ ! -f "${TARGET_TOML}" ]]; then
        fail "目標項目缺 .gemini/commands/new-feature.toml；請先在目標項目跑 ./tools/sync-config.sh"
    fi
    pass "目標項目存在 new-feature.toml"

    if diff -q "${SRC_TOML}" "${TARGET_TOML}" > /dev/null 2>&1; then
        pass "目標 toml 與本倉庫一致"
    else
        fail "目標 toml 與本倉庫不一致；diff:"
        diff "${SRC_TOML}" "${TARGET_TOML}" | head -30
    fi

    if [[ -d "${TARGET_PROJECT}/.gemini" ]]; then
        pass "目標項目 .gemini/ 目錄存在"
    else
        warn "目標項目無 .gemini/ 目錄（首次同步後才會有）"
    fi

    if [[ -d "${TARGET_PROJECT}/.codex/tasks" ]]; then
        warn "目標項目存在 .codex/tasks/ —— 若是歷史任務文件，請確認非由 Gemini /new-feature 寫入"
        ls "${TARGET_PROJECT}/.codex/tasks/" 2>/dev/null | head -5
    fi

    echo ""
else
    echo "▶ 第 2 步：跳過（未傳目標項目路徑）"
    echo "  提示：./tools/verify-gemini-new-feature.sh /path/to/your/project"
    echo ""
fi

echo "▶ 第 3 步：實地手動驗證步驟（用戶在目標項目執行）"
echo ""
cat <<'EOF'
  1. 進入任意已用 sync-config.sh 同步過的項目目錄

  2. 啟動 Gemini CLI 觸發 /new-feature
     $ gemini
     > /new-feature 測試任務

  3. 等待 Gemini 創建任務文件後，查任務文件落點：
     $ find .gemini/tasks/ -name "*.md" -mmin -5 2>/dev/null
     $ find .codex/tasks/  -name "*.md" -mmin -5 2>/dev/null
     $ find ~/.codex/tasks/ -name "*.md" -mmin -5 2>/dev/null

  4. 預期結果：
     ✅ .gemini/tasks/ 下出現新 .md（路徑修復成功）
     ❌ .codex/tasks/ 或 ~/.codex/tasks/ 下出現新 .md（路徑汙染未修復，需排查）
EOF

echo ""
echo "════════════════════════════════════════"
pass "靜態校驗全部通過；請按第 3 步完成實地驗證"
echo "════════════════════════════════════════"
