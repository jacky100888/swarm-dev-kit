# Resume Policy

恢復優先級：

1. 用戶顯式要求 `--resume` 或“繼續上次任務”
2. `.codex/tasks/` 中存在明顯未完成任務（忽略 `archived/`）
3. 兩者都沒有時，開始新任務

處理原則：

- 每次運行先確保項目內 `.codex/tasks/` 與 `.codex/tasks/archived/` 存在；必須先嚐試 `mkdir -p .codex/tasks/archived`，若可創建則不把“目錄缺失”視為不可寫
- 即使 `.codex/tasks/` 已存在，也必須先嚐試項目根目錄寫入動作；不能因為“已有骨架”就跳過寫入檢查
- 每次運行先掃描 `.codex/tasks/` 根目錄；狀態已是“已完成”的任務直接移到 `.codex/tasks/archived/`
- 未完成任務只有一個時，直接詢問是否繼續
- 有多個未完成任務時，列出名稱和更新時間，讓用戶選
- 用戶拒絕恢復時，把舊任務移到 `.codex/tasks/archived/` 後再開始新任務
- 已完成任務不留在 `.codex/tasks/` 根目錄，完成後移動到 `.codex/tasks/archived/`
- 僅當項目目錄在目錄已創建後仍確認不可寫時，才允許回退到 `~/.codex/tasks/`；並在輸出中明確說明原因與影響
- 不要靜默覆蓋舊任務文件
