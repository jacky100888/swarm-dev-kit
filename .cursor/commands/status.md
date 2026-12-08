---
name: /status
id: status
category: 診斷
description: 顯示當前 Cursor 配置加載狀態（Rules / Skills / 可用命令）
---

顯示當前 Cursor 配置的加載狀態，幫助診斷配置問題。

## 輸出格式

```
## 當前配置狀態

### Project Rules（當前項目 .cursor/rules/）
- defensive.mdc - 防禦性規則（Always Apply）
- ops-safety.mdc - 運維安全（Glob 匹配）
- bash-style.mdc - Bash 規範（Glob 匹配）
- doc-sync.mdc - 文件同步（Glob 匹配）
- date-calc.mdc - 日期計算（Glob 匹配）
- file-size-limit.mdc - 文件行數限制（Glob 匹配）

### User Skills（用戶級 ~/.cursor/skills/）
[列出已安裝的技能目錄]
- go-dev — Go 開發規範
- java-dev — Java 開發規範
- frontend-dev — 前端開發規範
- python-dev — Python 開發規範
- bash-style — Bash 編寫規範
- ops-safety — 運維安全規範
- redis-safety — Redis 安全規範
- size-check — 程式碼簡化與行數檢查
- ruanzhu — 軟著 DOCX 生成
- ui-ux-pro-max — 專業級 UI/UX 規範

### Commands（可用命令）
日常：/fix, /review, /review quick, /commit-msg
開發：/new-feature, /review security, /optimize, /style-extract
設計：/design, /design checklist, /requirement, /requirement interrogate
初始化：/project-init, /project-scan
工具/診斷：/ruanzhu, /status

### 相容性說明
- 項目級規則以當前倉庫 `.cursor/rules/` 為主
- `~/.cursor/skills/` 中的 `/命令` 入口來自 `.cursor/commands/*.md` 的命令式技能相容同步
- 若需跨項目個人偏好，優先檢查 Cursor Settings 中的 User Rules
```

## 執行步驟

1. 列出當前項目 `.cursor/rules/` 下所有 `.mdc` 文件
2. 列出 `~/.cursor/skills/` 下所有技能目錄
3. 對比 `.cursor/commands/*.md` 與 `~/.cursor/skills/{name}/SKILL.md` 是否一一對應
4. 如存在 `~/.cursor/rules/`，僅作為相容性補充檢查，不作為唯一真源
5. 對比項目源 `.cursor/` 和用戶級 `~/.cursor/`，提示是否需要重新同步
