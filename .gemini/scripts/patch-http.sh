#!/usr/bin/env bash
set -euo pipefail

# [0/4] 版本檢查
echo "[0/4] 檢查 Gemini CLI 版本 ..."
if ! command -v gemini >/dev/null 2>&1; then
    echo "❌ 未找到 gemini 命令。"
    exit 1
fi

# 獲取當前版本號
CURRENT_VERSION=$(gemini --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "0.0.0")
MIN_VERSION="0.35.0"

# 簡易版本比較函數
version_ge() {
    [ "$(printf '%s\n%s' "$1" "$2" | sort -V | head -n1)" = "$2" ]
}

if ! version_ge "$CURRENT_VERSION" "$MIN_VERSION"; then
    echo "⚠️ 當前版本 $CURRENT_VERSION 低於 $MIN_VERSION，不受該協議限制影響，無需補丁。"
    exit 0
fi

echo "[1/4] 查找 Gemini CLI 核心文件 ..."

# 搜尋路徑列表
SEARCH_PATHS=()

# 1. npm 全域路徑
if command -v npm >/dev/null 2>&1; then
    NPM_ROOT=$(npm root -g 2>/dev/null || true)
    if [[ -n "$NPM_ROOT" ]]; then
        SEARCH_PATHS+=("$NPM_ROOT")
    fi
fi

# 2. Homebrew 路徑
GEMINI_PATH=$(which gemini 2>/dev/null || true)
if [[ -n "$GEMINI_PATH" ]]; then
    # 處理符號鏈接
    REAL_GEMINI_PATH="$GEMINI_PATH"
    if [[ -L "$GEMINI_PATH" ]]; then
        LINK_TARGET=$(readlink "$GEMINI_PATH")
        if [[ "$LINK_TARGET" == /* ]]; then
            REAL_GEMINI_PATH="$LINK_TARGET"
        else
            REAL_GEMINI_PATH="$(dirname "$GEMINI_PATH")/$LINK_TARGET"
        fi
    fi
    # 查找 libexec 或 node_modules 目錄
    BASE_DIR=$(dirname "$(dirname "$REAL_GEMINI_PATH")")
    if [[ -d "$BASE_DIR/libexec/lib/node_modules" ]]; then
        SEARCH_PATHS+=("$BASE_DIR/libexec/lib/node_modules")
    fi
    if [[ -d "$BASE_DIR/lib/node_modules" ]]; then
        SEARCH_PATHS+=("$BASE_DIR/lib/node_modules")
    fi
fi

target=""
for p in "${SEARCH_PATHS[@]}"; do
    if [[ -d "$p" ]]; then
        # 在該路徑下查找包含特定錯誤信息的 contentGenerator.js
        found=$(grep -rl "Custom base URL must use HTTPS unless it is localhost" "$p" 2>/dev/null \
          | grep 'contentGenerator\.js$' \
          | grep -v '\.test\.js$' \
          | head -1 || true)
        if [[ -n "$found" ]]; then
            target="$found"
            break
        fi
    fi
done

if [[ -z "$target" ]]; then
  echo "未找到目標文件。請確認已安裝 @google/gemini-cli 或 @google/gemini-cli-core。"
  exit 1
fi

echo "找到目標文件: $target"

if [[ ! -w "$target" ]]; then
  echo "當前用戶無寫權限，請用 sudo 運行此腳本。"
  exit 1
fi

echo "[2/4] 創建備份 ..."
backup="${target}.bak.$(date +%Y%m%d_%H%M%S)"
cp "$target" "$backup"
echo "備份已保存: $backup"

echo "[3/4] 應用補丁 ..."
TARGET_FILE="$target" python3 - <<'PY'
import os
import re
from pathlib import Path

p = Path(os.environ["TARGET_FILE"])
s = p.read_text(encoding="utf-8")

if "Custom base URL must use HTTP or HTTPS." in s:
    print("已是補丁狀態，無需重複修改。")
    raise SystemExit(0)

pattern = re.compile(
    r"""if\s*\(\s*url\.protocol\s*!==\s*'https:'\s*&&\s*!LOCAL_HOSTNAMES\.includes\(url\.hostname\)\s*\)\s*\{\s*throw new Error\('Custom base URL must use HTTPS unless it is localhost\.'\);\s*\}""",
    re.S,
)

replacement = """if (!['http:', 'https:'].includes(url.protocol)) {
        throw new Error('Custom base URL must use HTTP or HTTPS.');
    }"""

new_s, count = pattern.subn(replacement, s, count=1)
if count != 1:
    raise SystemExit("未匹配到目標程式碼（版本可能已變化），已保留備份，請手動檢查。")

p.write_text(new_s, encoding="utf-8")
print("補丁已寫入。")
PY

echo "[4/4] 驗證結果 ..."
if grep -q "Custom base URL must use HTTP or HTTPS." "$target"; then
  echo "✅ Patch 成功"
else
  echo "❌ Patch 可能失敗，請檢查 $target 與備份 $backup"
  exit 1
fi

echo
echo "完成。若需回滾："
echo "mv \"$backup\" \"$target\""
