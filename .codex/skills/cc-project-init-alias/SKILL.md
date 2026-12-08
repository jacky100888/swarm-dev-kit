---
name: cc-project-init
description: project-init 的相容別名；當用戶按 swarm-dev-kit 前綴顯式調用 cc-project-init 時，轉入標準 project-init 初始化流程。
---

# CC Project Init Alias

這是 `$project-init` 的相容入口。

當用戶顯式調用 `cc-project-init` 時，按 `.codex/skills/cc-project-init/SKILL.md` 的標準 `project-init` 流程執行：

1. 讀取當前倉庫現狀，判斷項目形態和已存在配置。
2. 生成或更新項目級 `AGENTS.md`。
3. 初始化項目級 `.codex/tasks/`、`.codex/tasks/archived/`、`.codex/templates/` 最小骨架。
4. 只在用戶明確要求時補充額外腳手架文件。
5. 若用戶期望生成或刷新 `README.md`，說明該能力屬於 `$project-scan`，並建議繼續執行 `$project-scan`。

不要在本別名裡維護第二套初始化規則；若主流程變化，應同步更新 `cc-project-init/SKILL.md`。
