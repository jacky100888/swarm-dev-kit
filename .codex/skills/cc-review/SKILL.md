---
name: cc-review
description: 結構化程式碼審查工作流，適用於顯式 quick/full/security review；不負責普通實現或 bug 修復流程。
---

# CC Review

當用戶明確要求 review、quick review 或 security review 時，使用本技能。

不要用於：

- 普通編碼實現
- 直接 bug 修復
- 語言細節規範
- 環境級風險判斷

## 審查模式

用戶可以指定審查目標：

- **審查當前分支**：`$cc-review`、`$cc-review quick`、`$cc-review security`
- **審查指定提交**：`$cc-review <commit-hash>`、`$cc-review quick <commit-hash>`、`$cc-review security <commit-hash>`

參數解析規則：
1. 優先匹配模式關鍵字（quick/security/full）
2. 其他參數視為 commit hash
3. 參數順序靈活（`$cc-review quick abc123` 或 `$cc-review abc123 quick` 均可）

### Quick Review

面向當前 diff 或指定提交，快速給出高價值反饋。

**Git 命令**：
- 當前分支：`git diff --stat` + `git diff`
- 指定提交：`git show --stat <commit>` + `git show <commit>`

### Full Review

圍繞受影響調用鏈、輸入輸出契約和回歸面做更完整的審查。

**Git 命令**：
- 當前分支：`git diff --merge-base origin/HEAD`
- 指定提交：`git show <commit>`

### Security Review

重點檢查認證授權、輸入校驗、命令執行、資料暴露和權限邊界。

**Git 命令**：
- 當前分支：`git diff --merge-base origin/HEAD`
- 指定提交：`git show <commit>`

## 預設優先級

1. 錯誤行為和明顯 bug
2. 回歸風險
3. 缺失校驗或錯誤處理
4. 安全問題
5. 缺失或薄弱測試
6. 可維護性問題

## Commit Hash 驗證

當用戶指定 commit hash 時，必須先驗證其有效性：

```bash
# 驗證 commit 是否存在
if ! git rev-parse --verify "$TARGET^{commit}" >/dev/null 2>&1; then
  echo "❌ 錯誤：無效的 commit hash: $TARGET"
  echo ""
  echo "請檢查："
  echo "1. commit hash 是否正確（可以是完整 hash 或短 hash）"
  echo "2. commit 是否存在於當前倉庫"
  echo ""
  echo "提示：使用 'git log' 查看可用的 commit"
  exit 1
fi

# 獲取完整 hash 和提交信息
FULL_HASH=$(git rev-parse "$TARGET")
COMMIT_MSG=$(git log -1 --pretty=format:"%s" "$TARGET")
```

審查報告開頭應包含審查範圍信息：

```markdown
### 審查範圍

**提交**: `<full-hash>`
**信息**: <commit-message>
**作者**: <author-name> <<author-email>>
**時間**: <commit-date>
```

## 輸出要求

- 預設使用簡體中文輸出；只有用戶明確要求英文或需要保留外部英文材料時才切換。
- 標題、嚴重度和結論使用中文命名，例如“發現的問題”“待確認問題”“殘餘風險”“總結”“高/中/低”。
- findings 優先，按嚴重度排序。
- 儘量帶精確文件引用。
- 總結保持簡短，放在 findings 之後。
- 若沒有發現問題，要明確寫出“未發現明確問題”，並說明殘餘風險或驗證盲區。
- **建議項必須打分類標籤**（✅本輪修復 / 📝技術債 / ❌拒絕），禁用「留給下次迭代」等懸空話術，詳見 `references/quick-review.md` 與 `references/full-review.md`。

## 按需展開

- 審查優先級：`references/review-priority.md`
- Quick Review：`references/quick-review.md`
- Full Review：`references/full-review.md`
- Security Review：`references/security-review.md`
