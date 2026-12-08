---
applyTo: "**"
---

# 流式導出 / 大對象記憶體安全

> 完整規範見 `.claude/skills/streaming-export-safety/`，本文件是 Copilot 倉庫級精簡版。

資料量超過 1 萬行 / 10 MB 時必須切換為流式 API，否則 OOM、Full GC、HTTP 超時、臨時文件殘留。

## 決策

| 資料量 | 模式 |
|--------|------|
| ≤ 1 萬行 / ≤ 5 MB | 記憶體構建 OK |
| 1 萬 ~ 10 萬行 | 強烈建議流式 |
| > 10 萬行 / > 50 MB | 必須流式 + 非同步 |
| 未知量 | 必須流式 + 上限保護 |

## 5 類必須流式的場景

| 場景 | 錯誤做法 | 正確做法 |
|------|---------|---------|
| Excel | `new XSSFWorkbook()` 全量循環 | POI `SXSSFWorkbook(100)` + `dispose()` / EasyExcel / openpyxl `write_only` / excelize `StreamWriter` + `Flush()` / ExcelJS `stream.xlsx.WorkbookWriter` |
| CSV | `Files.readAllLines` / `StringBuilder` 全量拼 | OpenCSV `CSVWriter` 逐行 / Python `csv.writer` 迭代器 / Go `csv.NewWriter` 必須 `Flush` |
| JSON | `objectMapper.writeValueAsString(list)` | Jackson `JsonGenerator` 流式 / orjson + JSONL 行分隔 / Go `json.NewEncoder` |
| PDF | 全 Page 加記憶體後 `save` | iText 每 100 行 `flush` / ReportLab `Canvas.showPage` / PDFKit `pipe(stream)` |
| 同步阻塞 | Controller 直返 `byte[]` | 任務化 + 任務 ID + 輪詢 + 文件上傳 OSS |

## 必檢清單

- [ ] 預估 > 1 萬行的導出是否用流式 API
- [ ] 臨時文件清理在 `try-finally` / `defer` / `with`（SXSSF 必須 `dispose()`）
- [ ] 流式 API 限制告知調用方（不能回寫 / 不支持公式 / 必須 flush）
- [ ] 導出 > 30s 必須非同步化（見 `async-task-pattern`）
- [ ] 資料量上限保護（防 `pageSize=999999`）

## 嗅探信號

程式碼評審看到以下立即懷疑：

- `new XSSFWorkbook()` + 循環 `createRow` > 1 萬次
- `EasyExcel.write(...).doWrite(list)` 且 `list.size() > 10000`
- `openpyxl.Workbook()`（未帶 `write_only=True`）+ 循環 `append`
- `excelize.NewFile()` + 大量 `SetCellValue`
- Controller 同步生成大文件 + `return ResponseEntity.ok().body(bytes)`
