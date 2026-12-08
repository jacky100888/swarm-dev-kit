---
name: cc-status
description: 結構化 Codex 配置與任務狀態檢查工作流，適用於顯式 status、配置診斷、同步結果核對或任務盤點場景；聚焦 Codex 配置與項目內 .codex 任務狀態。
---

# CC Status

當用戶明確要求 status、查看 Codex 配置狀態，或排查 sync 後的生效情況時，使用本技能。

不要用於：

- Claude 或 Gemini 的狀態診斷
- 正式 code review
- 變更項目程式碼實現

## 核心方式

1. 同時看項目內 `.codex/` 權威源和用戶級 `~/.codex/`、`~/.agents/skills/` 部署產物。
2. 檢查全域入口是否齊全：`AGENTS.md`、`rules/`、`instructions/`、`skills/`、`*.config.toml` profiles。
3. 檢查 `AGENTS.md` 是否包含受管區塊，`rules/`、`instructions/`、`skills/` 與 profiles 是否保留 manifest。
4. 檢查 `codex` CLI 是否可用，並報告版本。
5. 若 `codex execpolicy check` 可用，抽樣驗證當前 rules 的 `allow/prompt/forbidden` 是否符合預期。
6. 補查當前項目是否具備 `new-feature` 任務持久化前置條件：項目內 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/` 是否存在。
7. 補查 `.codex/tasks/` 根目錄中的活動任務：當前主任務、候選任務、被打斷點、最近更新時間，以及是否出現多個任務同時標成 `進行中` 的衝突。
8. 補查當前項目根目錄 `AGENTS.md` 是否存在、是否包含 `AUTO:*` 自動區塊，以及項目級上下文是否明顯缺失。
9. 如果項目內與用戶級數量不一致，優先判斷是不是還沒執行同步腳本。
10. 若項目內骨架齊全但仍無法持久化任務，優先判斷是不是當前 Codex 會話的 sandbox / workspace scope 只覆蓋了受限目錄，而不是項目根目錄本身可寫。
11. 輸出狀態、缺口和下一步，不做泛泛而談的環境描述。

## 輸出要求

- 明確區分“項目權威源”和“用戶級生效配置”
- 明確區分“文件已同步”與“規則已生效”
- 明確區分“配置狀態”與“任務狀態”
- 報告缺失項、數量差異、受管區塊異常和明顯異常
- 若當前項目缺少 `.codex/tasks/` 或 `.codex/templates/`，明確提示這會影響 `new-feature` 持久化，並建議先執行 `$project-init` 或 `$project-scan`
- 若當前項目缺少根目錄 `AGENTS.md`，或 `AGENTS.md` 明顯缺少項目全貌/自動區塊，明確建議執行 `$project-scan`
- 若存在活動任務，報告當前主線、候選任務、阻塞或打斷狀態，以及建議先恢復哪一項
- 若發現多個任務同時處於 `進行中`，明確指出這是狀態衝突，建議先用 `cc-task-state` 收斂
- 若檢測不到問題，要直接說明狀態正常
- 若懷疑未同步，明確建議執行 `tools/sync-config.sh`
- 若骨架已齊全但任務寫入仍失敗，必須明確區分“項目根目錄確實不可寫”和“當前會話仍在受限 sandbox / workspace scope 中執行”

## 按需展開

- 檢查項：`references/status-checks.md`
