---
name: optimize
description: 結構化系統優化掃描工作流，適用於顯式 optimize、性能評估、體驗評估或程式碼質量掃描場景；預設輸出問題與建議，不直接改程式碼。
---

# Optimize

當用戶明確要求 optimize、做優化掃描，或只看 `ux`、`perf`、`code` 某一類改進時，使用本技能。

不要用於：

- 直接修復單個 bug
- 正式 security review
- 無證據的大規模重構
- 代替需求分析或設計文件

## 核心方式

1. 先限定範圍：全量、前端、後端或指定目錄。
2. 範圍很大時，先給規模預估和熱點，再決定是否全掃。
3. 根據模式組織檢查項：`full`、`ux`、`perf`、`code`。
4. 所有結論都要落在具體程式碼證據上，不做空泛建議。
5. 預設輸出排序後的優化報告；只有用戶明確點名某項時，才進入實現。

## 輸出要求

- 先給項目概覽和掃描範圍
- findings 按影響優先級排序
- 每條建議同時說明收益、代價和前置條件
- 沒有明顯問題時，要明確寫出，並指出盲區或未掃描範圍

## 按需展開

- 範圍選擇：`references/scope-selection.md`
- 模式定義：`references/optimize-modes.md`
- 報告格式：`references/report-format.md`
- 輸出模板：`templates/optimize-report.md`
