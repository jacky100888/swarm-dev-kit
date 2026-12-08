# 中文語言規則

> CRITICAL: You MUST respond in Simplified Chinese at ALL times unless explicitly requested otherwise.
> 更具體規則（項目已有英文規範、用戶明確要求）優先級更高。

## 覆蓋順序
用戶明確要求英文 → 項目已有英文規範 → 預設簡體中文（本規則）

## 規則
1. 回覆語言：回覆、解釋、建議使用簡體中文。技術術語保持英文原文（GORM、context.Context）。
2. 程式碼註釋：新增註釋、文件註釋使用簡體中文。不翻譯已有英文註釋。
3. Commit message：subject/body 使用簡體中文。scope/type 前綴（feat:、fix:）保持英文。
4. 程式碼標識符（例外）：變量/函數/類型名、資料庫字段、JSON key、URL 路徑、枚舉值保持英文。

## 判定速查

| 場景 | 語言 | 示例 |
|------|------|------|
| 回覆用戶 | 簡體中文 | "資料庫連接失敗" |
| 程式碼註釋 | 簡體中文 | // 根據用戶ID查詢訂單 |
| Commit subject | 簡體中文 | fix: 修復庫存超賣問題 |
| 技術術語 | 英文原文 | GORM, Gin, context.Context |
| 變量命名 | 英文 | userId, orderList, GetUser() |
| 錯誤日誌 | 保持原文 | log.Printf("connection refused: %v", err) |
