---
name: /project-init
id: project-init
category: 初始化
description: 為新項目初始化 Cursor 配置（生成 rules 和 skills 腳手架）
---

為當前項目生成 Cursor 配置。

## 項目信息收集

### 1. 基本信息

**項目名稱**：從參數或目錄名推斷

**項目描述**（一句話）：
> 請描述這個項目是做什麼的

### 2. 技術棧

**後端**（可多選）：
- [ ] Go + Gin
- [ ] Java + Spring Boot
- [ ] Node.js + Express
- [ ] Python + FastAPI
- [ ] 其他

**前端**（可多選）：
- [ ] Vue 3 + TypeScript
- [ ] React + TypeScript
- [ ] 無前端
- [ ] 其他

**資料庫**：
- [ ] SQLite
- [ ] MySQL
- [ ] PostgreSQL
- [ ] MongoDB
- [ ] 其他

### 3. 項目約定

**啟動方式**、**資料庫遷移方式**、**特殊約定**

---

## 生成配置

根據收集的信息，在項目根目錄生成：

1. `.cursor/rules/project.mdc` — 項目級規則（技術棧、約定、核心約束）
2. 建議從 swarm-dev-kit 同步通用規則和技能

### 項目規則模板

```markdown
---
description: [項目名稱] 項目配置
alwaysApply: true
---
# [項目名稱] 項目配置

## 技術棧

| 層級 | 技術 | 版本 |
|------|------|------|
| 後端 | [後端框架] | [版本] |
| 前端 | [前端框架] | [版本] |
| 資料庫 | [資料庫] | [版本] |

## 項目約定

| 約定 | 說明 |
|------|------|
| 啟動方式 | [啟動命令] |
| 資料庫遷移 | [遷移方式] |

## 核心約束

**必須做的**：
- 發現類型錯誤和潛在 Bug
- 提示更優雅的寫法
- 補充缺失的異常處理

**禁止做的**：
- 過度重構已工作的程式碼
- 添加未要求的功能
- 修改測試來匹配錯誤程式碼
```

## 完成後操作

1. 將生成的內容寫入 `.cursor/rules/project.mdc`
2. 如果目錄不存在，先創建 `.cursor/rules/`
3. 提示用戶檢查並調整
4. 建議運行 `./tools/sync-config.sh` 同步通用規則和技能
