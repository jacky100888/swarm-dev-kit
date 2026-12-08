# /patch - Claude Code 綜合補丁

統一補丁入口，根據參數執行不同操作。

## 參數映射

| 用戶輸入 | 執行命令 |
|---------|---------|
| `/patch` | `python3 ~/.claude/tools/patch-claude.py --auto && node ~/.claude/templates/cache-patch/claude-1h-cache-patch.js patch && python3 tools/patch-toolsearch.py --auto` |
| `/patch status` | `python3 ~/.claude/tools/patch-claude.py --status` |
| `/patch restore` | `python3 ~/.claude/tools/patch-claude.py --auto --restore` |
| `/patch tui` | `python3 ~/.claude/tools/patch-claude.py` |
| `/patch toolsearch` | `python3 tools/patch-toolsearch.py --auto` |
| `/patch cache` | `cp ~/.claude/templates/cache-patch/claude-1h-cache-patch.js ./claude-1h-cache-patch.js && node claude-1h-cache-patch.js patch && rm claude-1h-cache-patch.js` |

## 執行規則

**立即執行對應的 bash 命令，不做任何檢測、搜索或判斷。**

## 禁止事項

- ❌ 檢測 Python/Node.js 是否安裝
- ❌ 搜索 Claude Code 安裝目錄
- ❌ 手動修改任何文件
- ❌ 自行編寫補丁邏輯

## 說明

`/patch`（無參數）會依次執行三個工具，應用全部 6 項補丁：

由 `patch-claude.py` 管理（4 項）：
- Chrome 訂閱檢查繞過（/chrome 命令）
- Context Warning 禁用
- Auth conflict 警告抑制
- Read/Search 摺疊禁用

由獨立工具管理（2 項）：
- 1h Prompt Cache 啟用（JS 腳本）
- ToolSearch 域名限制解除（Python 腳本）

`/patch status` 會展示全部 6 項補丁的當前狀態。
