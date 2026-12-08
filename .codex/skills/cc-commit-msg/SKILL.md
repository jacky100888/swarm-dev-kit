---
name: cc-commit-msg
description: 結構化 git commit message 生成工作流，適用於顯式 commit message、提交說明或 commit-msg 場景；不負責實際執行 git commit。
---

# Commit Msg

當用戶明確要求生成 commit message、整理提交說明，或提到 commit-msg 時，使用本技能。

不要用於：

- 自動執行 `git add` 或 `git commit`
- 代替正式 code review
- 生成 release notes 或 changelog

## 核心方式

1. 預設先看已暫存變更；用戶明確說 `all`、全部變更或包含未暫存時，再看整個工作區 diff。
2. 先判斷這批改動是否適合一個提交；過於混雜時，先提醒拆分。
3. 根據改動意圖歸類為 `feat`、`fix`、`refactor`、`style`、`docs`、`test` 或 `chore`。
4. 先給一條可直接使用的 subject，再給 2-5 條 body 要點。
5. 順帶列出主要變更文件，幫助用戶判斷 message 是否過寬。

## 輸出要求

- 使用 Conventional Commit 風格：`<type>: <subject>`
- `subject` 簡潔聚焦，不堆砌文件名
- **輸出語言**：`type` 關鍵字保留英文（feat/fix/refactor/style/docs/test/chore），`subject` 與 `body` 必須使用簡體中文
- `body` 使用 flat bullets，說明核心改動
- 不加 emoji、AI 聲明或 `Co-Authored-By`
- 不替用戶執行提交命令

## 落盤命令（強制 heredoc）

輸出 message 後，必須額外給出可直接複製執行的 **heredoc 命令**，讓 git 正確保留 subject 單行 + 空行 + body 多行 bullet 的結構：

```bash
git add <文件列表> && git commit -m "$(cat <<'EOF'
<type>: <subject>

- 變更點1
- 變更點2
- 變更點3
EOF
)"
```

`<<'EOF'` 用單引號圍欄，避免 `$`、反引號被 shell 展開。

### 禁止的反例

- ❌ `git commit -m "feat: x\n- a\n- b"` —— `\n` 是字面字串，shell 不會解析為換行，整段會被塞進 subject 行。
- ❌ `git commit -m "feat: x - a - b"` —— body 被壓成單行，丟失 markdown 列表結構，GitHub Release / `git log` 都無法正確渲染。
- ❌ 把多個 bullet 用空格拼接進 subject —— subject 應保持單一主題，最長不超過 80 字符。

### 自驗

落盤後用 `git log -1 --pretty=format:'%s%n---%n%b'` 檢查：subject 必須單行、body 必須保留每行獨立的 `- ` bullet。

## 按需展開

- 類型選擇：`references/commit-types.md`
- 格式約束：`references/message-format.md`
