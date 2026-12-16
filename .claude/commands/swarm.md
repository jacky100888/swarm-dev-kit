---
description: 使用 Swarm 依目標與風險分工，執行測試與獨立驗收
argument-hint: "功能需求或任務描述"
---

# Swarm 開發

任務目標：「$ARGUMENTS」

依 `swarm-workflow` 處理本次任務。Lulu 以 GPT-6.3 Astra 統籌，日常 High，重大任務才用 Ultra，優先延續同一任務。
先確認交付目標、授權、驗收條件與共用檔呼叫端。小改動可交一位開發者。新 UI 優先用 Stitch，Astra 可補位。
修 bug 先寫失敗測試，合併後同輪測過所影響的路徑。測試通過再獨立驗收，回報實測結果和未驗項目。
