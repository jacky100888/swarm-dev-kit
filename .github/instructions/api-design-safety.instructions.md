---
applyTo: "**"
---

# API 設計安全規範

> 完整規範見 `.claude/skills/api-design-safety/`，本文件是 Copilot 倉庫級精簡版。

防止響應字段錯位、類型歧義、產物完整性缺失、異常類型用錯等 REST API 設計缺陷。

## 6 個核心陷阱速記

| 陷阱 | 錯誤做法 | 正確做法 |
|------|---------|---------|
| 泛型重載歧義 | `return ApiResponse.success(stringValue)` → 進入 message 字段 | 明確 `success("提示", value)` 或 `<T>success(value)` 或包 DTO |
| 字段語義不清 | data 放 URL string；message 放堆棧 | message=用戶提示；data=業務資料；code=業務狀態碼 |
| 空值不一致 | 時返 null 時返 `new VO()` | 單對象 `null`；列表 `[]`；分頁 `{list:[], total:0}` |
| HTTP/業務碼混淆 | 業務失敗 `throw new RuntimeException` → HTTP 500 | 業務失敗 HTTP 200 + 業務 code 4xx；只有程式碼 bug 才 500 |
| 產物缺字段靜默 | 缺 `mchId/transactionId` 時空字串兜底，Excel 能生成微信拒收 | 生成前預校驗，缺失列出業務 ID（訂單號）並拋 BusinessException 整體失敗 |
| 業務錯用框架異常 | `throw new IllegalArgumentException("分類不存在")` → 500 + 堆棧 | `throw new BusinessException("分類不存在")` → 200 + code + 友好 message |

## 響應字段語義

| 字段 | 用途 | 示例 |
|------|------|------|
| `code` | 業務狀態碼 | 200/400/500 |
| `message` | 用戶可讀提示 | "上傳成功"、"參數錯誤" |
| `data` | 業務資料 | `{"url":"..."}` / `[...]` |

## 異常類型對照

| 場景 | 拋什麼 | HTTP |
|------|--------|------|
| 業務規則不滿足 | `BusinessException` | 200 + code 4xx |
| 參數格式錯誤 | `BusinessException` 或 `@Valid` 觸發 | 200 + code 400 |
| 資源不存在 | `BusinessException` / `NotFoundException` | 200 + code 404 |
| 無權限 | `AccessDeniedException` (Security 處理) | 403 |
| 未認證 | `AuthenticationException` (Security 處理) | 401 |
| 程式碼 bug | `IllegalStateException` / `AssertionError` 冒泡 | 500（應告警） |

**核心**：業務可預期錯 → `BusinessException`；程式碼 bug → 讓框架異常冒泡告警。

## 下游產物必填字段三層次（生成前一次畫全）

| 層次 | 含義 | 例子 |
|------|------|------|
| 業務字段 | 每條記錄自身必填 | 訂單號、金額、狀態 |
| 依賴配置 | 整個產物所需全域配置 | `mchId`、API 憑證、模板 ID |
| 外鍵關聯 | 必須關聯的其他實體 | 支付記錄（交易號非空）、物流單（公司+單號都在） |

**必填判斷依據**來自下游消費方文件（微信開放平台/對賬規範/第三方 API spec），不是源資料方便填。

## 嗅探信號

- Service 裡 `throw new IllegalArgumentException(...)` 或 `throw new RuntimeException(...)` 包業務錯
- `orElseThrow(() -> new IllegalArgumentException(...))` 表達"找不到資源"
- 導出/對賬文件程式碼用 `""` / `null` / `0` 兜底缺失字段
- 業務失敗返回 HTTP 500（應 200 + code 4xx）
- `data` 字段放了 String / 錯誤信息混進 `message` / 列表返回 `null`
