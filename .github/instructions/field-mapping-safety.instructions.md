---
applyTo: "**"
---

# 字段映射安全規範

> 完整規範見 `.claude/skills/field-mapping-safety/`，本文件是 Copilot 倉庫級精簡版。

**核心原則**：不要根據類型定義推測字段名，必須查看原始程式碼（`git show HEAD~1:file`）的實際使用。

## 觸發場景

- 重構表格列定義（dataIndex、columns）
- 重構枚舉類型映射（typeMap、statusMap）
- 重構資料轉換邏輯（render、formatter）
- 類型有多個相似字段（changedAt vs createdAt、changeType vs operationType）

## 5 個核心陷阱速記

| 陷阱 | 錯誤做法 | 正確做法 |
|------|---------|---------|
| 類型有歧義 | 按類型猜可選字段 `dataIndex: 'changedAt'`（可選） | 查原始程式碼用必填字段 `dataIndex: 'createdAt'` |
| 枚舉不完整 | 重構只保留 3 個，實際原程式碼有 10 個 | `git show` 原程式碼逐個核對枚舉 |
| TS 不報錯 | TS 類型檢查通過但運行時 undefined → "Invalid Date" | 運行時實測 + 防禦性 `if (!val) return '-'` |
| rowKey 用可選字段 | `rowKey={r => ${r.changedAt}-${i}}` 重複 key | 用必填 `rowKey={r => r.id}` |
| 同步覆蓋人工調整 | 外部源 null 也覆蓋 / 用戶手改後被下次同步覆蓋回 | 源端 null 不動 + last-sync-value 模式（mapping 表加 `last_xxx` 列對比） |

## 同步覆蓋決策矩陣（陷阱 #5）

| 源端值 | 目標 == lastSyncValue | 決策 |
|--------|---------------------|------|
| null | 任意 | 不動（源缺失不清空） |
| 有值 | true（仍是上次同步值） | 覆蓋（跟隨同步） |
| 有值 | false（用戶改過） | 跳過 + log.info |
| 有值 | 目標為 null | 覆蓋（首次同步） |

## 必檢清單

- [ ] dataIndex/字段名是否查了 `git show HEAD~1:file` 而非類型推測
- [ ] 枚舉映射是否對照原程式碼逐個核對（完整性 + 拼寫）
- [ ] rowKey 是否使用必填字段（id），不是可選字段
- [ ] render 函數是否有空值/異常防禦（`if (!val) return '-'` + try/catch）
- [ ] 同步流程 `setXxx(newValue)` 前是否有 null 判斷
- [ ] 用戶可編輯字段是否考慮"人工調整不被覆蓋"（last-sync-value 模式）

## 嗅探信號

程式碼評審看到立即懷疑：
- TypeScript 中 dataIndex 寫的是可選字段（如帶 `?` 的字段）
- typeMap / statusMap 條目數比原程式碼少
- `rowKey` 用了非 id 字段或拼接字段
- 外部同步程式碼 `entity.setXxx(value)` 前後無 null 判斷
