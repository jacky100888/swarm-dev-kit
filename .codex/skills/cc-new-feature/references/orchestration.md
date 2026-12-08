# Orchestration

推薦順序：

1. 清理 `.codex/tasks/` 根目錄中狀態已是“已完成”的任務，並移動到 `.codex/tasks/archived/`
2. 若 `.codex/tasks/` 不存在，先在項目內執行 `mkdir -p .codex/tasks/archived` 創建 `.codex/tasks/` 與 `.codex/tasks/archived/`
3. 即使 `.codex/tasks/` 已存在，也必須先做一次項目根目錄寫入嘗試，不能因為“已有骨架”就跳過初始化動作
4. 需求澄清
5. 設計和範圍確認
6. 創建任務文件
7. 確認進入實際實現時，將當前主任務狀態切換為 `進行中`
8. 分步實現
9. 定向驗證
10. Quick review 視角自查
11. 將已完成任務移動到對應 `.codex/tasks/archived/`；若使用了回退目錄，則移動到回退目錄下的 `archived/`

編排原則：

- 小步推進，不把所有工作壓成一個大提交
- 每一步都要能解釋“為什麼現在做”
- 修改範圍失控時，先回到任務文件收斂範圍
- 只有用戶確認方向後，才進入大改動實現
