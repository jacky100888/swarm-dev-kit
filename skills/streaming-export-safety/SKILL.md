---
name: streaming-export-safety
description: 當程式碼涉及 Excel/CSV/JSON/PDF 大文件導出、批量序列化、記憶體裡構建大對象時觸發。防止 OOM、臨時文件殘留、同步導出阻塞 HTTP 執行緒等記憶體安全陷阱。
paths:
  - "**/*Export*.{java,py,go,ts,js}"
  - "**/*Excel*.{java,py,go,ts,js}"
  - "**/*Report*.{java,py,go,ts,js}"
  - "**/*Download*.{java,py,go,ts,js}"
  - "**/*Backup*.{java,py,go,ts,js}"
  - "**/*Writer*.{java,py,go,ts,js}"
keywords:
  - SXSSFWorkbook
  - XSSFWorkbook
  - HSSFWorkbook
  - EasyExcel
  - openpyxl
  - excelize
  - ExcelJS
  - PDFBox
  - iText
  - ReportLab
---

# 流式導出 / 大對象記憶體安全

> 當一次性 in-memory 構建資料超過 1 萬行 / 10 MB 時，必須切換為流式 API。
> 否則常見後果：**OOM**、Full GC 風暴、臨時文件殘留、HTTP 超時。

---

## 決策：什麼時候必須流式？

| 資料量級 | 推薦模式 | 備註 |
|---------|---------|------|
| ≤ 1 萬行 / ≤ 5 MB | 記憶體構建 OK | XSSFWorkbook / pandas / 普通 JSON 序列化 |
| 1 萬 ~ 10 萬行 | **強烈建議**流式 | 單機夠用，但有 OOM 風險 |
| > 10 萬行 / > 50 MB | **必須**流式 + 非同步 | 記憶體模型會爆 |
| 資料量未知（用戶驅動） | **必須**流式 + 上限保護 | 永遠按最壞情況設計 |

**核心判斷**：能不能預估上限？預估超過 1 萬行就上流式。

---

## 陷阱 #1：Excel 大資料 → XSSFWorkbook 全量加載 OOM

### 嗅探信號

程式碼評審看到以下模式立即懷疑：

- `new XSSFWorkbook()` + 循環 `createRow` 超過 1 萬次
- `EasyExcel.write(...).sheet().doWrite(data)` 中 `data.size() > 10000`
- `openpyxl.Workbook()`（未帶 `write_only=True`）+ 循環 `append`
- `excelize.NewFile()` + `SetCellValue` 大量循環
- `ExcelJS.Workbook()`（未用 `stream` 子模組）

### 正確做法：Java + Apache POI SXSSF

```java
// ❌ XSSF 全量記憶體（10w 行直接 OOM）
XSSFWorkbook wb = new XSSFWorkbook();
Sheet sheet = wb.createSheet();
for (int i = 0; i < 100_000; i++) {
    Row row = sheet.createRow(i);
    row.createCell(0).setCellValue("data");
}

// ✅ SXSSF 流式（windowSize=100，超出窗口寫臨時文件）
SXSSFWorkbook wb = null;
try {
    wb = new SXSSFWorkbook(100);
    wb.setCompressTempFiles(true);
    Sheet sheet = wb.createSheet();
    for (int i = 0; i < 100_000; i++) {
        Row row = sheet.createRow(i);
        row.createCell(0).setCellValue("data");
    }
    try (OutputStream os = new FileOutputStream("out.xlsx")) {
        wb.write(os);
    }
} finally {
    if (wb != null) {
        wb.dispose();
    }
}
```

### SXSSF 限制（**必須**告知調用方）

- ❌ 不能隨機訪問已 flush 的行（超過 windowSize 後該行不可讀）
- ❌ 不支持公式自動計算（需要預先 `evaluator.evaluateAll()`）
- ❌ 不支持 `cloneSheet`、不支持合併多個已寫出的 Sheet
- ⚠️ 臨時文件預設在 `java.io.tmpdir`，容器環境注意磁盤配額
- ⚠️ 必須 `dispose()`，否則臨時文件殘留

### EasyExcel（阿里）流式寫入

```java
// ✅ EasyExcel 預設就是流式，分批寫入
EasyExcel.write("out.xlsx", DataDTO.class)
    .registerWriteHandler(new LongestMatchColumnWidthStyleStrategy())
    .sheet("data")
    .doWrite(() -> {
        // 分頁拿資料，每次返回一批
        return loadBatch(pageNo++, BATCH_SIZE);
    });
```

### 其他語言核心 API

| 語言 | 流式 API | 關鍵差異 |
|------|---------|---------|
| Python | `openpyxl.Workbook(write_only=True)` | ❌ 不能用 `ws.cell()`，只能 `ws.append(row)`，**不可回寫** |
| Python | `pandas.read_excel(chunksize=N)` | 讀端分批；寫端用 `ExcelWriter(engine='openpyxl')` |
| Go | `f.NewStreamWriter("Sheet1")` (excelize v2.x) | 必須 `sw.Flush()`，否則資料丟失 |
| Node.js | `new ExcelJS.stream.xlsx.WorkbookWriter({filename})` | 每個 row `row.commit()`，最後 `workbook.commit()` |

> 完整程式碼示例見 `references/multi-lang-examples.md`

---

## 陷阱 #2：CSV 大文件 → 整文件 readlines / List 拼接

### 錯誤示例

```java
// ❌ 一次性讀入全部行
List<String> lines = Files.readAllLines(Paths.get("huge.csv"));

// ❌ 一次性構建全部字串
StringBuilder sb = new StringBuilder();
for (Record r : records) sb.append(r.toCsv()).append("\n");
Files.write(path, sb.toString().getBytes());
```

### 正確做法

```java
// ✅ 讀：BufferedReader 逐行
try (BufferedReader reader = Files.newBufferedReader(path)) {
    String line;
    while ((line = reader.readLine()) != null) {
        processLine(line);
    }
}

// ✅ 寫：OpenCSV CSVWriter 逐行 flush
try (CSVWriter writer = new CSVWriter(new FileWriter(path))) {
    for (Record r : records) {
        writer.writeNext(r.toArray());
    }
}
```

### 其他語言核心 API

| 語言 | 寫 | 讀 |
|------|----|----|
| Python | `csv.writer(f).writerows(iter)` | `csv.reader(f)` 迭代器 / `pandas.read_csv(chunksize=N)` |
| Go | `csv.NewWriter(f)` + `w.Flush()` 必須調用 | `csv.NewReader(f).Read()` 逐行 |
| Node.js | `csv-stringify` stream | `csv-parse` stream |

**陷阱**：Go 的 `csv.Writer` 不自動 flush，**忘記調用 `w.Flush()` 資料全在 buffer 裡**。

---

## 陷阱 #3：JSON 大陣列導出 → ObjectMapper.writeValueAsString

### 錯誤示例

```java
// ❌ 整陣列先序列化為 String，再寫文件
List<Order> orders = repo.findAll(); // 100w 行
String json = objectMapper.writeValueAsString(orders);  // OOM
Files.write(path, json.getBytes());
```

### 正確做法：JsonGenerator 流式

```java
// ✅ Jackson JsonGenerator 流式寫
try (JsonGenerator gen = objectMapper.getFactory()
        .createGenerator(new FileOutputStream(path), JsonEncoding.UTF8)) {
    gen.writeStartArray();
    int page = 0;
    Page<Order> orderPage;
    do {
        orderPage = repo.findAll(PageRequest.of(page++, 1000));
        for (Order o : orderPage.getContent()) {
            objectMapper.writeValue(gen, o);
        }
    } while (orderPage.hasNext());
    gen.writeEndArray();
}
```

### 推薦替代：JSONL（行分隔 JSON）

資料量極大時，輸出格式選 **JSONL**（每行一個 JSON 對象）比標準 JSON 陣列更友好：

```
{"id":1,"name":"a"}
{"id":2,"name":"b"}
```

下游可以一行一行解析，不需要先讀完整個文件。

### 其他語言核心 API

| 語言 | 流式 API |
|------|---------|
| Python | `orjson` 單條 dumps + 寫 `.jsonl`；或 `ijson` 讀流式 |
| Go | `json.NewEncoder(w).Encode(v)` 逐對象（天然生成 JSONL） |
| Node.js | `JSONStream.stringify()` |

---

## 陷阱 #4：PDF 大報表 → 全文件預渲染

### 錯誤示例

```java
// ❌ 一次性把所有 Page 加到 Document，再 save
PDDocument doc = new PDDocument();
for (int i = 0; i < 10_000; i++) {
    doc.addPage(buildPage(data.get(i)));  // 全部 Page 在記憶體
}
doc.save(path);
```

### 正確做法：分批寫 + flush

```java
// ✅ iText 流式：每個 Page 寫完立即 flush
try (PdfDocument doc = new PdfDocument(new PdfWriter(path))) {
    Document layout = new Document(doc);
    for (Order o : orders) {
        layout.add(buildParagraph(o));
        if (orderIndex++ % 100 == 0) {
            doc.getWriter().flush();  // 100 條 flush 一次
        }
    }
}
```

### 其他語言核心 API

| 語言 | 流式 API | 關鍵操作 |
|------|---------|---------|
| Python | `ReportLab Canvas` | 每頁 `c.showPage()` 後 `c.save()` 增量寫 |
| Go | `gofpdf.New(...)` + `pdf.AddPage()` | `OutputFileAndClose(path)` 一次寫出（記憶體大時考慮 `unidoc` 流式） |
| Node.js | `PDFKit` | `doc.pipe(fs.createWriteStream(path))` |

**注意**：很多 PDF 庫（如 PDFBox、jsPDF）**沒有真正的流式 API** —— 整文件必須留在記憶體裡。
資料量大時考慮：
1. 拆成多個 PDF
2. 改用專業流式庫（iText 商用、ReportLab）
3. 走非同步 + 文件存儲

---

## 陷阱 #5：大資料導出同步阻塞 HTTP 執行緒

### 問題

同步導出 > 30s 會被 Nginx / 網關切斷 504；HTTP 執行緒被長時間佔用，影響其他請求。

### 錯誤示例

```java
// ❌ Controller 同步生成 + 返回
@GetMapping("/export/orders")
public ResponseEntity<byte[]> exportOrders() {
    byte[] excel = buildExcelInMemory();  // 佔用 HTTP 執行緒 60s+
    return ResponseEntity.ok().body(excel);
}
```

### 正確做法：任務化 + 輪詢/通知

```java
// ✅ 接口立即返回任務 ID
@PostMapping("/export/orders")
public ExportTaskDTO export() {
    String taskId = exportTaskService.submit(...);
    return new ExportTaskDTO(taskId, "PROCESSING");
}

// ✅ 非同步執行 + 寫到對象存儲
@Async("exportExecutor")
public void execute(String taskId, ...) {
    try (SXSSFWorkbook wb = new SXSSFWorkbook(100)) {
        // 流式寫
        File temp = streamToFile(wb);
        String url = ossClient.upload(temp);
        taskRepo.complete(taskId, url);
    }
}

// ✅ 查詢接口
@GetMapping("/export/tasks/{id}")
public ExportTaskDTO query(@PathVariable String id) { ... }
```

> 詳見 `async-task-pattern` skill —— 非同步任務的狀態機、超時、重試、冪等

---

## 通用檢查清單

- [ ] 資料量預估超過 1 萬行的導出是否用了流式 API
- [ ] 臨時文件清理是否在 `try-finally` / `defer` / `with` / `using` 中（SXSSF 必須 `dispose()`）
- [ ] 臨時目錄是否檢查了磁盤配額（容器環境 `/tmp` 可能很小）
- [ ] 流式 API 的限制是否告知了調用方（不能回寫 / 不支持公式 / 必須 flush）
- [ ] 導出接口是否非同步化（任務 ID + 輪詢 / WebSocket 通知）
- [ ] 錯誤恢復：流式寫入中斷時臨時文件是否清理
- [ ] 是否設置了資料量上限（防止用戶傳 `pageSize=999999`）
- [ ] 大文件是否上傳到對象存儲而非記憶體返回

---

## 相關 skill

- `async-task-pattern` —— 非同步任務的狀態機、超時、冪等
- `query-performance-safety` —— 防止導出時 N+1、IN 子句過長
- `field-mapping-safety` —— DTO 轉換時字段映射一致性

---

## 規則溯源

```
> 📋 本回復遵循：`streaming-export-safety` - [章節]
```
