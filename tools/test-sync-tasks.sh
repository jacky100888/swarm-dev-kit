#!/usr/bin/env bash
# 只在隔離 HOME 測試，避免載入使用者的外掛和任務。
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
export HOME="$fixture/home" SWARM_DEV_KIT_SYNC_TARGETS=claude,codex
mkdir -p "$fixture/kit/tools" "$HOME"
cp "$root/tools/sync-config.sh" "$fixture/kit/tools/"
for platform in .claude .codex; do
    mkdir -p "$fixture/kit/$platform" "$HOME/$platform/tasks/archived"
    for part in commands templates rules skills global instructions profiles hooks tools CLAUDE.md; do
        if [[ -e "$root/$platform/$part" ]]; then
            cp -R "$root/$platform/$part" "$fixture/kit/$platform/"
        fi
    done
    printf 'keep\n' > "$HOME/$platform/tasks/current.md"
    printf 'keep\n' > "$HOME/$platform/tasks/archived/past.md"
done
for pass in 1 2; do
    bash "$fixture/kit/tools/sync-config.sh" </dev/null > "$fixture/log" 2>&1 || { cat "$fixture/log"; exit 1; }
    for platform in .claude .codex; do
        for task in current.md archived/past.md; do
            grep -qx keep "$HOME/$platform/tasks/$task" || { echo "FAIL $platform/tasks/$task"; exit 1; }
        done
    done
    if grep '^cp:' "$fixture/log"; then exit 1; fi
    test -d "$HOME/.codex/project-template/.codex/tasks/archived"
    echo "PASS $pass"
done
