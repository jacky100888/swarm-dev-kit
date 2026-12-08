---
name: cc-bash-style
description: 當用戶操作 .sh、Dockerfile、Makefile、.yml、.yaml 文件，或在 Markdown 中編寫 bash 程式碼塊時觸發。提供 Bash 編寫規範。
---

# Bash 編寫規範

版本：v1.0
更新：2026-01

---

## 1. 註釋規範

### 禁止行尾註釋

- ❌ **禁止行尾註釋**（如 `command # 註釋`）
- ✅ 註釋應獨佔一行，放在程式碼上方

**適用範圍**：
- Shell 腳本文件（.sh）
- Markdown 文件中的 bash 程式碼塊
- Dockerfile、Makefile 中的 shell 命令

```bash
# ❌ 錯誤：行尾註釋
curl -X POST https://api.example.com/data # 發送請求
docker run -d nginx # 啟動容器
cp -r src/ dist/ # 複製文件

# ✅ 正確：註釋獨佔一行
# 發送請求
curl -X POST https://api.example.com/data

# 啟動容器
docker run -d nginx

# 複製文件
cp -r src/ dist/
```

**原因**：
- 複製粘貼時容易帶上註釋導致命令出錯
- 長命令 + 註釋 = 超長行，可讀性差
- Heredoc 塊內 `#` 不是註釋而是內容

---

## 2. 文件寫入方式

### 推薦方式：tee 命令

```bash
# ✅ 推薦：簡潔、無嵌套引號
sudo tee /etc/fail2ban/jail.d/docker-nginx.local > /dev/null << 'EOF'
[docker-nginx]
enabled = true
filter = docker-nginx
logpath = /var/log/nginx/access.log
maxretry = 5
EOF
```

### 追加內容

```bash
# ✅ 追加到文件
sudo tee -a /etc/hosts > /dev/null << 'EOF'
192.168.1.100 myserver
EOF

# ✅ 單行追加
echo '192.168.1.100 myserver' | sudo tee -a /etc/hosts
```

### 避免的寫法

```bash
# ❌ 避免：嵌套引號複雜，易出錯
sudo bash -c 'cat > /etc/xxx << EOF
content
EOF'

# ❌ 避免：需要轉義內容中的特殊字符
sudo sh -c "echo 'line1\nline2' > /etc/xxx"
```

### 方式對比

| 方式 | 優點 | 缺點 | 推薦場景 |
|------|------|------|---------|
| `sudo tee` | 簡潔、無嵌套 | 需 `> /dev/null` 抑制輸出 | **首選** |
| `sudo bash -c 'cat >'` | 無需 tee | 嵌套引號複雜 | 不推薦 |
| 臨時文件 + mv | 可先驗證 | 步驟多 | 複雜配置 |

---

## 3. Heredoc 引號規則

### 禁止變量展開（推薦預設）

```bash
# ✅ 'EOF' 帶引號：內容原樣輸出，不解析變量
sudo tee /etc/xxx > /dev/null << 'EOF'
$HOME 不會被展開
$(command) 不會被執行
EOF
```

### 需要變量展開

```bash
# EOF 不帶引號：變量會被展開
sudo tee /etc/xxx > /dev/null << EOF
當前用戶: $USER
當前目錄: $(pwd)
EOF
```

### 選擇原則

| 場景 | 用法 | 原因 |
|------|------|------|
| 配置文件 | `<< 'EOF'` | 避免意外展開 |
| 模板生成 | `<< EOF` | 需要插入變量 |
| 不確定時 | `<< 'EOF'` | 更安全 |

---

## 4. 權限與路徑

### 需要 root 權限

```bash
# ✅ 正確：tee 配合 sudo
echo 'content' | sudo tee /etc/xxx

# ❌ 錯誤：重定向在 sudo 之外，權限不足
sudo echo 'content' > /etc/xxx
```

### 路徑帶空格

```bash
# ✅ 正確：雙引號包裹路徑
sudo tee "/etc/my config/file.conf" > /dev/null << 'EOF'
content
EOF
```

---

## 5. 腳本規範

### 文件頭

```bash
#!/usr/bin/env bash
set -euo pipefail

# 腳本說明（一句話）
```

### set 選項說明

| 選項 | 作用 |
|------|------|
| `-e` | 命令失敗時退出 |
| `-u` | 使用未定義變量時報錯 |
| `-o pipefail` | 管道中任一命令失敗則整體失敗 |

### 變量使用

```bash
# ✅ 推薦：使用 ${} 包裹
echo "Hello, ${name}"

# ✅ 推薦：設置預設值
db_host="${DB_HOST:-localhost}"

# ❌ 避免：裸變量（易與後續字符混淆）
echo "Hello, $name_suffix"
```

---

## 6. 常用模式

### 檢查命令是否存在

```bash
if ! command -v docker &> /dev/null; then
    echo "docker 未安裝"
    exit 1
fi
```

### 檢查文件/目錄

```bash
# 文件存在
[[ -f /path/to/file ]] && echo "文件存在"

# 目錄存在
[[ -d /path/to/dir ]] || mkdir -p /path/to/dir
```

### 安全刪除

```bash
# ✅ 使用變量時防止誤刪
rm -rf "${dir:?}"/*

# ❌ 危險：變量為空時會刪除根目錄
rm -rf $dir/*
```

---

## 7. 文件中的程式碼塊

在 Markdown 文件中編寫 bash 命令時，同樣遵循以上規範：

````markdown
## 安裝配置

創建配置文件：

```bash
sudo tee /etc/myapp/config.yml > /dev/null << 'EOF'
server:
  port: 8080
  host: 0.0.0.0
EOF
```
````

---

## 參考資料

- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
- [Bash Pitfalls](https://mywiki.wooledge.org/BashPitfalls)
- [ShellCheck](https://www.shellcheck.net/)
