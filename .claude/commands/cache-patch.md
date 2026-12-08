# /cache-patch - Claude Code 1h 快取補丁

> **參數說明**：`$ARGUMENTS` 由 Claude Code 自動傳遞，對應用戶輸入的參數部分（如 `/cache-patch status` 中的 `status`）。

**立即執行以下命令，不做任何檢測、搜索或判斷：**

```bash
cp ~/.claude/templates/cache-patch/claude-1h-cache-patch.js ./claude-1h-cache-patch.js && node claude-1h-cache-patch.js $ARGUMENTS && rm claude-1h-cache-patch.js
```

## 參數映射

| 用戶輸入 | $ARGUMENTS |
|---------|-----------|
| `/cache-patch` | `patch` |
| `/cache-patch status` | `status` |
| `/cache-patch restore` | `restore` |

## 禁止事項

- ❌ 檢測 Node.js 是否安裝
- ❌ 搜索 Claude Code 安裝目錄
- ❌ 手動修改任何文件
- ❌ 自行編寫補丁邏輯

## 唯一允許的操作

✅ 執行上面的 bash 命令（一條命令，用 && 連接）

## 說明

腳本會自動：
- 檢測當前 Claude Code 是否已應用補丁
- 如果已生效，顯示狀態信息
- 如果未生效，應用 1h 快取補丁
- 支持還原到原始狀態
