# Status Checks

優先檢查：

1. 項目內 `.codex/global/AGENTS.md`
2. 項目內 `.codex/global/rules/`
3. 項目內 `.codex/instructions/`
4. 項目內 `.codex/skills/`
5. 項目內 `.codex/profiles/`
6. 用戶級 `~/.codex/AGENTS.md`
7. 用戶級 `~/.codex/rules/`
8. 用戶級 `~/.codex/instructions/`
9. 用戶級 `~/.agents/skills/`
10. 用戶級 `~/.codex/{profile}.config.toml`
11. `~/.codex/AGENTS.md` 是否包含 `swarm-dev-kit codex managed:start/end`
12. `~/.codex/.swarm-dev-kit-profiles`
13. `~/.codex/rules/.swarm-dev-kit-managed`
14. `~/.codex/instructions/.swarm-dev-kit-managed`
15. `~/.agents/skills/.swarm-dev-kit-managed`
16. `~/.codex/*.config.toml` 中被本項目 profile 引用的 `./instructions/*.md` 是否存在
17. `codex --version`
18. 當前項目 `.codex/tasks/`
19. 當前項目 `.codex/tasks/archived/`
20. 當前項目 `.codex/templates/`
21. `.codex/tasks/` 根目錄中是否存在活動任務文件
22. 是否只有一個主任務處於 `進行中`
23. 是否存在明確的候選任務、被打斷狀態、恢復入口和下一步
24. 當前項目根目錄 `AGENTS.md`
25. 根目錄 `AGENTS.md` 是否包含 `<!-- AUTO:tech-stack -->` 等自動區塊
26. 當前會話是否明確在目標項目根目錄執行
27. 當前症狀是“目錄缺失”還是“目錄存在但寫入失敗”
28. 是否已經看到過平台原生審批提示
29. 若未看到審批提示，是否可能根本沒走到項目根目錄寫入動作
30. 若目錄已存在但仍寫入失敗，是否應優先懷疑當前會話仍在受限 sandbox / workspace scope 中

如果 `codex execpolicy check` 可用，再做規則抽樣驗證：

1. `docker ps` 預期 `allow`
2. `systemctl status nginx` 預期 `allow`
3. `docker compose down` 預期 `prompt`
4. `rm -rf tmp` 預期 `forbidden`

輸出時建議拆成兩段：

- 文件/同步狀態：項目權威源、用戶級部署產物、受管區塊、manifest、數量差異
- 規則生效狀態：抽樣命令、命中規則、實際決策、是否符合預期

若項目記憶體在活動任務，建議再補一段：

- 任務狀態：當前主線、候選任務、被打斷點、最近更新時間、建議恢復順序

若當前項目缺少 `.codex/tasks/`、`.codex/tasks/archived/` 或 `.codex/templates/`，建議額外單列：

- `new-feature` 前置條件：項目級 `.codex` 骨架是否齊全、是否建議先執行 `$project-init` 或 `$project-scan`

若當前項目缺少根目錄 `AGENTS.md`，或 `AGENTS.md` 不含自動區塊，建議額外單列：

- 項目級上下文狀態：`AGENTS.md` 是否已建立、是否適合執行 `$project-scan`

若當前項目骨架已齊全但任務仍無法持久化，建議額外單列：

- 當前會話是否在目標項目根目錄
- 當前會話是否已觸發平台審批
- 當前會話是否仍處在受限 sandbox / workspace scope 中
- 當前問題更像“workflow 沒走到寫入動作”還是“寫入動作已執行但被權限邊界攔截”

常見結論：

- 項目內有，用戶級沒有：通常是沒執行同步腳本
- instructions 數量不一致：通常是沒執行最新同步腳本，或用戶級目錄仍是舊結構
- skills 數量不一致：可能有未同步或手工殘留
- profiles 缺少 `.swarm-dev-kit-profiles`：通常是還沒執行最新同步腳本
- AGENTS 缺少受管區塊：通常是 `AGENTS.md` 還沒合併，或被手工覆蓋
- rules/skills 缺少 manifest：通常是沒走同步腳本，或用戶級目錄被手工改動
- 文件都在但抽樣規則不符合預期：優先懷疑用戶級 rules 不是當前項目版本，或命中了更嚴格的外部規則
- 當前項目缺少 `.codex/tasks/` 或 `.codex/templates/`：通常說明還沒做項目級初始化，先執行 `$project-init`
- `.codex/tasks/` 中多個任務同時標記為 `進行中`：通常說明任務狀態漂移，先用 `$cc-task-state` 收斂主線和候選任務
- `.codex/tasks/` 裡只有一句自然語言備註、缺少恢復入口和下一步：通常說明任務只是被記下，但還沒被結構化沉澱
- 當前項目缺少根目錄 `AGENTS.md` 或缺少自動區塊：通常說明還沒做項目級上下文初始化或刷新，先執行 `$project-scan`
- 項目骨架已齊全但仍寫入失敗：優先懷疑當前會話不在目標項目根目錄，或仍處在受限 sandbox / workspace scope 中
- `codex` 不可用：先看 CLI 是否安裝或 PATH 是否正確
