---
description: 檢查 ToolSearch（WebSearch）是否可用
---

驗證當前 Claude Code 環境是否支持 ToolSearch 工具。

## 執行步驟

### 1. 嘗試調用 WebSearch

使用 WebSearch 工具搜索關鍵詞 `Claude Code CLI`。

### 2. 獲取本機版本

使用 Bash 執行 `claude --version` 獲取用戶當前安裝的 Claude Code 版本號。

### 3. 判斷結果

**如果搜索成功返回結果**：

```
✅ ToolSearch 可用

搜索功能正常，你的 Claude Code 已支持 WebSearch/ToolSearch。

好處：
- 大幅減少 token 佔用（工具定義不再內嵌上下文）
- 模型表現更好（上下文更乾淨，注意力不被稀釋）
- 對話輪次更多（同樣的上下文窗口可以增加數輪對話）

當前 Claude Code 版本為 {claude --version 的輸出}。
```

**如果搜索失敗或報錯**：

```
❌ ToolSearch 不可用

可能原因：
1. 使用第三方中轉地址，域名未通過白名單檢查
2. Claude Code 版本不支持

解決方案：
  python tools/patch-toolsearch.py 或者
  python3 tools/patch-toolsearch.py

腳本會自動檢測安裝位置並解除域名限制，執行後重啟 claude 即可。
```
