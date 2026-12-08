---
name: /commit-msg
id: commit-msg
category: 日常
description: 分析程式碼變更，生成結構化的 git commit message
---

分析未提交的程式碼變更，生成結構化的 commit message。

## 執行步驟

### 1. 獲取變更內容

```bash
# 查看已暫存的變更
git diff --cached --stat
git diff --cached

# 如果沒有暫存內容，查看所有變更
git diff --stat
git diff
```

### 2. 分析變更類型

| 類型 | 適用場景 |
|------|---------|
| feat | 新功能 |
| fix | 修復 bug |
| refactor | 重構（不改變功能） |
| style | 格式調整（不影響程式碼邏輯） |
| docs | 文件更新 |
| test | 測試相關 |
| chore | 構建、依賴、配置等 |

### 3. 生成 commit message

格式要求：
```
<type>: <subject>

<body>
```

規則：
- subject: 簡潔描述，不超過 50 字符，中文
- body: 變更詳情，用列表形式，中文
- 不要加 emoji
- 不要加 AI 生成聲明
- 不要加 Co-Authored-By

### 4. 輸出格式

```
## 建議的 Commit Message

---
<type>: <subject>

- <變更點1>
- <變更點2>
- <變更點3>
---

## 變更文件

| 文件 | 變更類型 | 說明 |
|------|---------|------|
| file1 | 新增/修改/刪除 | 簡要說明 |

## 快速提交（heredoc，強制保留多行）

複製以下命令執行：

git add <文件列表> && git commit -m "$(cat <<'EOF'
<type>: <subject>

- <變更點1>
- <變更點2>
- <變更點3>
EOF
)"
```

### 5. 落盤約束

- **必須**用 heredoc（`<<'EOF'` 單引號圍欄，防變量展開），讓 git 在倉庫裡保留 subject 單行 + 空行 + body 多行 bullet 的結構。
- ❌ `git commit -m "feat: x\n- a\n- b"` —— `\n` 是字面字串，shell 不會解析，整段會塞進 subject。
- ❌ `git commit -m "feat: x - a - b"` —— body 被壓成單行，GitHub Release / `git log` 都無法渲染列表。
- ❌ 把多個 bullet 用空格拼進 subject —— subject 應保持單一主題，不超過 80 字符。
- 落盤後用 `git log -1 --pretty=format:'%s%n---%n%b'` 自驗。

---

參數說明：
- 無參數：分析已暫存的變更
- 包含 "all"：分析所有變更（含未暫存）
