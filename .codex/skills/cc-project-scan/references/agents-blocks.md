# AGENTS Blocks

項目級 `AGENTS.md` 建議拆成“手寫區 + 自動區”。

手寫區適合保留：

- 項目概述
- 核心業務邊界
- 高風險區域或禁改約定
- 與 Codex 協作偏好
- 用戶補充的歷史經驗

自動區建議使用以下標記：

```md
<!-- AUTO:tech-stack -->
<!-- /AUTO:tech-stack -->

<!-- AUTO:directory -->
<!-- /AUTO:directory -->

<!-- AUTO:commands -->
<!-- /AUTO:commands -->

<!-- AUTO:api-contract -->
<!-- /AUTO:api-contract -->

<!-- AUTO:risk-areas -->
<!-- /AUTO:risk-areas -->
```

區塊內容建議：

- `tech-stack`
  - 語言、框架、資料庫、中間件、前端棧、構建工具
- `directory`
  - 核心目錄及職責，不展開完整目錄樹
- `commands`
  - 開發、構建、測試、運行、容器相關命令
- `api-contract`
  - 成功響應包裝、分頁結構、篩選項結構、錯誤碼約定
  - 不確定時寫“待用戶確認”
- `risk-areas`
  - 部署、遷移、環境配置、CI/CD、代理或網關配置等敏感位置

更新規則：

- 只替換對應 `AUTO:*` 區塊內部內容
- 區塊外內容視為用戶手寫內容，預設保留
- 若首次引入自動區塊，應先確認“全量重建”還是“追加自動區塊”
