---
paths:
  - "**/*.sh"
  - "**/Dockerfile"
  - "**/Makefile"
  - "**/*.yml"
  - "**/*.yaml"
  - "**/*.md"
---
# Bash 核心規範

> 詳細規範見 `skills/bash-style/`，操作 .sh/.md/Dockerfile 等文件時自動加載。

---

## 禁止行尾註釋

```bash
# ❌ 錯誤
curl -X POST https://api.example.com # 發送請求

# ✅ 正確
# 發送請求
curl -X POST https://api.example.com
```

**適用範圍**：.sh 腳本、Markdown 程式碼塊、Dockerfile、Makefile

---

## 核心要點

| 場景 | 規範 |
|------|------|
| 文件寫入 | `sudo tee file > /dev/null << 'EOF'` |
| Heredoc | 預設用 `<< 'EOF'`（禁止變量展開） |
| 腳本頭 | `#!/usr/bin/env bash` + `set -euo pipefail` |
| 變量 | 用 `${var}` 包裹，設預設值 `${VAR:-default}` |

---

## 規則溯源

```
> 📋 本回復遵循：`bash-style.md` - [章節]
```
