#!/usr/bin/env bash
# sync-skill.sh - 單向同步 Claude skills 到其他 5 平台
#
# Usage:
#   ./tools/sync-skill.sh                    # 同步所有 Claude skill
#   ./tools/sync-skill.sh redis-safety       # 只同步指定 skill
#   ./tools/sync-skill.sh --target codex     # 只同步到指定平台
#   ./tools/sync-skill.sh --dry-run          # 僅打印計劃，不實際操作
#   ./tools/sync-skill.sh --force            # 覆蓋已存在的 skill
#
# Codex agents/openai.yaml 保護：
#   sync_to_codex 預設生成短模板（interface + policy.allow_implicit_invocation: true），
#   適用於 safety / dev 類隱式觸發 skill。
#   若目標 .codex/skills/cc-*/agents/openai.yaml 已存在，即使加 --force 也會
#   保留該 yaml 原內容，僅同步 SKILL.md / references 等其他文件。
#   如需強制重置 yaml，請手動刪除目標 agents/openai.yaml 後再 sync。
#
# Copilot 人工精簡保護：
#   sync_to_copilot 預設生成 AUTO-GENERATED 長版本（帶 <!-- AUTO-GENERATED ... --> 註釋）。
#   若目標文件已不含該註釋（視為人工接管的精簡版），即使 --force 也會跳過，
#   防止用戶手動精簡的內容被腳本回寫覆蓋。
#   如需重置回 AUTO-GENERATED 版本，請手動 rm 目標文件後再 sync。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

SRC_DIR="${REPO_ROOT}/.claude/skills"
GEMINI_DIR="${REPO_ROOT}/.gemini/skills"
CURSOR_DIR="${REPO_ROOT}/.cursor/skills"
CODEX_DIR="${REPO_ROOT}/.codex/skills"
COPILOT_DIR="${REPO_ROOT}/.github/instructions"
ANTIGRAVITY_DIR="${REPO_ROOT}/.antigravity/skills"
ROOT_SKILLS_DIR="${REPO_ROOT}/skills"

DRY_RUN=0
FORCE=0
TARGET="all"
SKILL_NAME=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --force)
            FORCE=1
            shift
            ;;
        --target)
            TARGET="$2"
            shift 2
            ;;
        --target=*)
            TARGET="${1#*=}"
            shift
            ;;
        -h|--help)
            grep -E '^# ' "$0" | sed 's/^# //'
            exit 0
            ;;
        -*)
            echo "❌ 未知參數: $1" >&2
            exit 1
            ;;
        *)
            SKILL_NAME="$1"
            shift
            ;;
    esac
done

case "${TARGET}" in
    all|gemini|cursor|codex|copilot|antigravity) ;;
    *)
        echo "❌ --target 必須是 all/gemini/cursor/codex/copilot/antigravity 之一" >&2
        exit 1
        ;;
esac

if [[ ! -d "${SRC_DIR}" ]]; then
    echo "❌ 源目錄不存在: ${SRC_DIR}" >&2
    exit 1
fi

log() {
    local prefix=""
    [[ "${DRY_RUN}" -eq 1 ]] && prefix="[DRY] "
    printf '%s%s\n' "${prefix}" "$1"
}

run() {
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        printf '[DRY] %s\n' "$*"
    else
        "$@"
    fi
}

skill_exists_at_target() {
    local target_path="$1"
    [[ -e "${target_path}" ]]
}

should_sync() {
    local target_path="$1"
    local skill="$2"
    local platform="$3"
    if skill_exists_at_target "${target_path}" && [[ "${FORCE}" -eq 0 ]]; then
        log "⏭️  跳過 ${platform}/${skill}（已存在，--force 強制覆蓋）"
        return 1
    fi
    return 0
}

# verify 是各專案自己的技能，所有平台都讀專案內同一份，不改寫成全域路徑。
normalize_non_claude_skill_text() {
    local target_path="$1"

    if [[ -d "${target_path}" ]]; then
        find "${target_path}" -type f \( -name '*.md' -o -name '*.toml' -o -name '*.yaml' \) -print0 \
            | xargs -0 sed -i.bak \
                -e "s/\`superpowers:systematic-debugging\`/通用系統化調試流程/g" \
                -e "s|\`/fix debug\`|通用系統化調試流程|g" \
                -e "s/\`superpowers:brainstorming\`/通用頭腦風暴流程/g" \
                -e "s/\`superpowers:writing-plans\`/通用計劃編寫流程/g" \
                -e "s/superpowers 自身的優先級規則/用戶顯式指令優先原則/g" \
                -e "s/走通用 systematic-debugging/走通用系統化調試流程/g" \
                -e "s|\.claude/skills/|~/.agents/skills/|g" \
                -e "s|~/.agents/skills/verify/|.claude/skills/verify/|g"
        find "${target_path}" -type f -name '*.bak' -delete
    elif [[ -f "${target_path}" ]]; then
        sed -i.bak \
            -e "s/\`superpowers:systematic-debugging\`/通用系統化調試流程/g" \
            -e "s|\`/fix debug\`|通用系統化調試流程|g" \
            -e "s/\`superpowers:brainstorming\`/通用頭腦風暴流程/g" \
            -e "s/\`superpowers:writing-plans\`/通用計劃編寫流程/g" \
            -e "s/superpowers 自身的優先級規則/用戶顯式指令優先原則/g" \
            -e "s/走通用 systematic-debugging/走通用系統化調試流程/g" \
            -e "s|\.claude/skills/|~/.agents/skills/|g" \
            -e "s|~/.agents/skills/verify/|.claude/skills/verify/|g" \
            "${target_path}"
        rm -f "${target_path}.bak"
    fi
}

sync_to_gemini() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}"
    local dst="${GEMINI_DIR}/${skill}"

    should_sync "${dst}" "${skill}" "gemini" || return 0

    log "📦 Gemini ← ${skill}"
    run mkdir -p "${GEMINI_DIR}"
    run rm -rf "${dst}"
    run cp -R "${src}" "${dst}"
    [[ "${DRY_RUN}" -eq 1 ]] || normalize_non_claude_skill_text "${dst}"
}


sync_to_root_skills() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}"
    local dst="${ROOT_SKILLS_DIR}/${skill}"

    log "📦 root skills/ ← ${skill}"
    run mkdir -p "${ROOT_SKILLS_DIR}"
    run rm -rf "${dst}"
    run cp -R "${src}" "${dst}"
}

sync_to_antigravity() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}"
    local dst="${ANTIGRAVITY_DIR}/${skill}"

    should_sync "${dst}" "${skill}" "antigravity" || return 0

    log "📦 Antigravity ← ${skill}"
    run mkdir -p "${ANTIGRAVITY_DIR}"
    run rm -rf "${dst}"
    run cp -R "${src}" "${dst}"

    if [[ "${DRY_RUN}" -eq 0 ]]; then
        local tmp_file
        tmp_file="$(mktemp)"
        awk '
            BEGIN { in_fm=0; keep=0 }
            NR==1 && /^---$/ { in_fm=1; print; next }
            in_fm && /^---$/ { in_fm=0; print; next }
            in_fm {
                if ($0 ~ /^(name|description):/) { keep=1; print; next }
                if ($0 ~ /^[a-zA-Z0-9_-]+:/) { keep=0; next }
                if (keep) { print }
                next
            }
            { print }
        ' "${dst}/SKILL.md" > "${tmp_file}"
        mv "${tmp_file}" "${dst}/SKILL.md"

        normalize_non_claude_skill_text "${dst}"
    fi
}

sync_to_cursor() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}"
    local dst="${CURSOR_DIR}/${skill}"

    should_sync "${dst}" "${skill}" "cursor" || return 0

    log "📦 Cursor ← ${skill}"
    run mkdir -p "${CURSOR_DIR}"
    run rm -rf "${dst}"
    run cp -R "${src}" "${dst}"
    [[ "${DRY_RUN}" -eq 1 ]] || normalize_non_claude_skill_text "${dst}"
}

sync_to_codex() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}"
    local cc_name="cc-${skill}"
    local dst="${CODEX_DIR}/${cc_name}"

    should_sync "${dst}" "${cc_name}" "codex" || return 0

    local preserve_openai_yaml=0
    local existing_openai_yaml=""
    if [[ -f "${dst}/agents/openai.yaml" ]]; then
        preserve_openai_yaml=1
        existing_openai_yaml="$(cat "${dst}/agents/openai.yaml")"
        log "🛡️  保護 codex/${cc_name}/agents/openai.yaml（已存在，將保留原內容）"
    fi

    log "📦 Codex ← ${cc_name}"
    run mkdir -p "${CODEX_DIR}"
    run rm -rf "${dst}"
    run cp -R "${src}" "${dst}"

    if [[ "${DRY_RUN}" -eq 0 ]]; then
        local tmp_file
        tmp_file="$(mktemp)"
        awk '
            BEGIN { in_fm=0; keep=0 }
            NR==1 && /^---$/ { in_fm=1; print; next }
            in_fm && /^---$/ { in_fm=0; print; next }
            in_fm {
                if ($0 ~ /^(name|description):/) { keep=1; print; next }
                if ($0 ~ /^[a-zA-Z0-9_-]+:/) { keep=0; next }
                if (keep) { print }
                next
            }
            { print }
        ' "${dst}/SKILL.md" > "${tmp_file}"
        mv "${tmp_file}" "${dst}/SKILL.md"
    fi

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        log "  - frontmatter name 改為 ${cc_name}"
        log "  - 替換內部跨 skill 引用為 cc- 前綴"
        if [[ "${preserve_openai_yaml}" -eq 1 ]]; then
            log "  - 保留原 agents/openai.yaml"
        else
            log "  - 生成 agents/openai.yaml（短模板）"
        fi
        return 0
    fi

    sed -i.bak "s/^name: ${skill}$/name: ${cc_name}/" "${dst}/SKILL.md"
    rm -f "${dst}/SKILL.md.bak"

    local other_skills
    other_skills="$(find "${SRC_DIR}" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; \
        | grep -vFx "${skill}" | LC_ALL=C sort -u)"

    while IFS= read -r other; do
        [[ -n "${other}" ]] || continue
        find "${dst}" -type f \( -name '*.md' -o -name '*.yaml' \) -print0 \
            | xargs -0 sed -i.bak \
                -e "s/\`${other}\`/\`cc-${other}\`/g" \
                -e "s|/${other}/|/cc-${other}/|g" \
                -e "s|/${other})|/cc-${other})|g"
    done <<< "${other_skills}"

    normalize_non_claude_skill_text "${dst}"
    find "${dst}" -type f -name '*.bak' -delete

    sed -i.bak "s/\`${skill}\`/\`${cc_name}\`/g" "${dst}/SKILL.md"
    rm -f "${dst}/SKILL.md.bak"

    mkdir -p "${dst}/agents"
    if [[ "${preserve_openai_yaml}" -eq 1 ]]; then
        printf '%s\n' "${existing_openai_yaml}" > "${dst}/agents/openai.yaml"
    else
        local desc
        desc="$(awk '/^description:/{sub(/^description: */,""); print; exit}' "${src}/SKILL.md")"
        cat > "${dst}/agents/openai.yaml" <<YAML
interface:
  display_name: "${cc_name}"
  short_description: >-
    ${desc}
policy:
  allow_implicit_invocation: true
YAML
    fi
}

sync_to_copilot() {
    local skill="$1"
    local src="${SRC_DIR}/${skill}/SKILL.md"
    local dst="${COPILOT_DIR}/${skill}.instructions.md"

    if [[ -f "${dst}" ]] && ! grep -q "AUTO-GENERATED by tools/sync-skill.sh" "${dst}"; then
        log "🛡️  保護 copilot/${skill}.instructions.md（無 AUTO-GENERATED 標記，視為人工精簡，跳過；如需重置請手動 rm 後再 sync）"
        return 0
    fi

    should_sync "${dst}" "${skill}" "copilot" || return 0

    log "📦 Copilot ← ${skill}.instructions.md（半自動，需人工精簡）"
    run mkdir -p "${COPILOT_DIR}"

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        log "  - 提取 SKILL.md 主體生成精簡版（applyTo: **）"
        return 0
    fi

    local title body
    title="$(awk '/^# /{sub(/^# */,""); print; exit}' "${src}")"
    body="$(awk 'BEGIN{p=0} /^# /{if(p==0){p=1;next}} /^## (規則溯源|相關 skill|與其他 skill 的邊界)/{p=0} p==1{print}' "${src}")"

    {
        echo "---"
        echo "applyTo: \"**\""
        echo "---"
        echo ""
        echo "<!-- AUTO-GENERATED by tools/sync-skill.sh from .claude/skills/${skill}/SKILL.md -->"
        echo "<!-- 建議人工精簡到 ~50 行以下，符合 Copilot 倉庫級指令風格 -->"
        echo ""
        echo "# ${title}"
        echo ""
        echo "${body}"
    } > "${dst}"
    normalize_non_claude_skill_text "${dst}"
}

list_skills_to_sync() {
    if [[ -n "${SKILL_NAME}" ]]; then
        if [[ ! -d "${SRC_DIR}/${SKILL_NAME}" ]]; then
            echo "❌ skill 不存在: ${SRC_DIR}/${SKILL_NAME}" >&2
            exit 1
        fi
        echo "${SKILL_NAME}"
    else
        find "${SRC_DIR}" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; \
            | LC_ALL=C sort
    fi
}

sync_one_skill() {
    local skill="$1"
    case "${TARGET}" in
        all)
            sync_to_root_skills "${skill}"
            sync_to_antigravity "${skill}"
            sync_to_gemini "${skill}"
            sync_to_cursor "${skill}"
            sync_to_codex "${skill}"
            sync_to_copilot "${skill}"
            ;;
        antigravity) sync_to_antigravity "${skill}" ;;
        gemini)  sync_to_gemini "${skill}" ;;
        cursor)  sync_to_cursor "${skill}" ;;
        codex)   sync_to_codex "${skill}" ;;
        copilot) sync_to_copilot "${skill}" ;;
    esac
}

main() {
    log "🚀 sync-skill (target=${TARGET}, dry-run=${DRY_RUN}, force=${FORCE})"

    local skills
    skills="$(list_skills_to_sync)"
    local count
    count="$(echo "${skills}" | wc -l | tr -d ' ')"

    log "📋 待同步 ${count} 個 skill"

    while IFS= read -r skill; do
        [[ -n "${skill}" ]] || continue
        log ""
        log "── ${skill} ──"
        sync_one_skill "${skill}"
    done <<< "${skills}"

    log ""
    log "✅ 完成"

    if [[ "${TARGET}" == "codex" || "${TARGET}" == "all" ]]; then
        if [[ "${DRY_RUN}" -eq 0 ]]; then
            log "🔎 運行 Codex 後置校驗..."
            if command -v rg >/dev/null 2>&1; then
                log "  - 檢查遺漏的特定平台字串:"
                rg "superpowers|\.claude/skills|^version:|^paths:" "${CODEX_DIR}" || log "    ✓ 未發現殘留"
            else
                log "  - 檢查遺漏的特定平台字串 (grep):"
                grep -rE "superpowers|\.claude/skills|^version:|^paths:" "${CODEX_DIR}" || log "    ✓ 未發現殘留"
            fi
            log "  - Git 空白符檢查:"
            git -C "${REPO_ROOT}" diff --check -- "${CODEX_DIR}"
        fi
    fi
}

main
