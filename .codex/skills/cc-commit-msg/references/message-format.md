# Message Format

預設檢查順序：

1. `git diff --cached --stat`
2. `git diff --cached`
3. 用戶明確要求 `all` 時，再看 `git diff --stat` 和 `git diff`

輸出結構：

```markdown
## 建議的 Commit Message

<type>: <subject>

- 變更點 1
- 變更點 2

## 變更文件

| 文件 | 說明 |
|------|------|
| path/to/file | 核心改動 |

## 快速提交（heredoc，強制）

git add <文件列表> && git commit -m "$(cat <<'EOF'
<type>: <subject>

- 變更點 1
- 變更點 2
EOF
)"
```

約束：

- **輸出語言**：`type` 保留英文（feat/fix/refactor 等 Conventional Commit 關鍵字），`subject` 與 `body` 必須使用簡體中文
- `subject` 保持單一主題，**最長不超過 80 字符**
- `body` 只寫用戶真正關心的行為變化
- **必須**給出 heredoc 落盤命令，不允許只給 message 文本而不給命令
- **禁止** `git commit -m "feat: x\n- a\n- b"` 這類單行寫法（shell 不解析 `\n`，body 會被吞）
- 如果 staged 為空且用戶也沒要求 `all`，先明確說明輸入為空
