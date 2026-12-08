# README Update

`project-scan` 負責生成或刷新項目級 `README.md`。處理時按以下順序執行：

1. 讀取現有 `README.md`、`AGENTS.md`、`.claude/CLAUDE.md` 和技術棧信號文件。
2. 區分掃描事實與推斷；無法確認的啟動方式、端口、部署方式、許可證和項目描述必須標註“待確認”。
3. 若 `README.md` 不存在，生成最小可用 README，包含項目概述、技術棧、目錄結構、快速開始、配置說明和許可證。
4. 若 `README.md` 已存在且包含 `<!-- AUTO:* -->` 區塊，只更新自動區塊，保留手寫內容。
5. 若 `README.md` 已存在但沒有自動區塊，先讓用戶選擇：追加自動區塊、首次全量重建或跳過。
6. 不為追求完整而編造命令；無法從倉庫確認時寫“待確認”。

推薦自動區塊：

- `<!-- AUTO:tech-stack -->`：技術棧表格
- `<!-- AUTO:directory -->`：主要目錄結構
- `<!-- AUTO:quick-start -->`：啟動與訪問方式
- `<!-- AUTO:docker -->`：Docker 部署方式（僅倉庫已有 Docker 相關文件時生成）

最小 README 結構：

~~~markdown
# [項目名稱]

作者：Jacky

## 項目概述

[項目描述；無法確認時寫“待確認”]

<!-- AUTO:tech-stack -->
## 技術棧

| 層級 | 技術 | 版本 |
|------|------|------|
| 後端 | 待確認 | 待確認 |
<!-- /AUTO:tech-stack -->

<!-- AUTO:directory -->
## 目錄結構

```text
[項目名]/
└── ...
```
<!-- /AUTO:directory -->

<!-- AUTO:quick-start -->
## 快速開始

- 啟動方式：待確認
- 訪問地址：待確認
<!-- /AUTO:quick-start -->

## 許可證

待確認
~~~
