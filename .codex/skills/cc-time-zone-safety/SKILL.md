---
name: cc-time-zone-safety
description: 當程式碼出現 LocalDate.now() / LocalDateTime.now() / Instant.now() / new Date() / Date.now() / time.Now() 等"當前時間"調用，或涉及周/月/日起點、跨時區比較、資料庫時間字段時觸發。防止生產環境時區漂移導致的統計錯亂。
---

# 時區安全規範

服務端程式碼裡，"當前時間"幾乎從不應該裸調。一個 docker 鏡像預設 UTC、一個生產機配置 Asia/Shanghai，同一份程式碼跑出來的"本週起點"就差 8 小時。

> 配套：`cc-query-performance-safety`（性能） / `cc-multi-tenant-safety`（隔離）

---

## 陷阱 #1: 裸調 `.now()` 依賴 JVM 預設時區

**場景**: `LocalDate.now()` / `LocalDateTime.now()` / `Instant.now()` / `new Date()` 不傳時區

### 問題根因

- `LocalDate.now()` 在 UTC 服務器上返回的"今天"比業務時區少 1 天（凌晨場景）
- `LocalDateTime.now()` 拿到的是 JVM 預設時區時間，docker base image 經常預設 UTC
- 同一段程式碼在開發機（Asia/Shanghai）和生產（UTC）跑出不同結果，無法本地復現
- 資料庫時間通常按業務時區入庫，比較時一邊是業務時區一邊是 UTC → 偏差 8h

### 錯誤示例

```java
// ❌ 錯誤：依賴 JVM 預設時區
LocalDateTime weekStart = LocalDate.now()
        .with(DayOfWeek.MONDAY)
        .atStartOfDay();

// ❌ 錯誤：跨日切換的統計依賴預設時區
LocalDate today = LocalDate.now();
List<Order> todayOrders = orderRepository.findByCreatedAtAfter(today.atStartOfDay());

// ❌ 錯誤：Date 用預設時區
Date now = new Date();
```

### 正確做法

**項目級業務時區常量** + 所有 `.now()` 顯式傳入：

```java
// ✅ 項目常量類（如 TimeConstants.java）
public final class TimeConstants {
    /** 系統業務時區（中國大陸） */
    public static final ZoneId BIZ_ZONE = ZoneId.of("Asia/Shanghai");
    private TimeConstants() {}
}

// ✅ 業務程式碼統一傳入
LocalDateTime weekStart = LocalDate.now(BIZ_ZONE)
        .with(DayOfWeek.MONDAY)
        .atStartOfDay();

LocalDate today = LocalDate.now(BIZ_ZONE);
LocalDateTime nowBiz = LocalDateTime.now(BIZ_ZONE);
Instant instantNow = Instant.now();  // Instant 本身是 UTC 時間戳，無歧義
```

### 嗅探信號

```bash
# 任何裸 .now() 在業務程式碼中都該 review
grep -rnE "LocalDate\.now\(\)|LocalDateTime\.now\(\)|LocalTime\.now\(\)" src/main/java/ \
    | grep -v "TimeConstants\|@Configuration"

# Date 系列在新程式碼中應淘汰
grep -rnE "new Date\(\)|new GregorianCalendar\(\)" src/main/java/

# Go
grep -rnE "time\.Now\(\)" --include="*.go" .

# JS / TS
grep -rnE "new Date\(\)|Date\.now\(\)" --include="*.ts" --include="*.js" src/
```

### 檢查清單

- [ ] 項目內是否有統一的 `BIZ_ZONE` 常量
- [ ] Service / Handler 層禁止裸 `.now()`，必須顯式時區
- [ ] `Instant.now()` 可以裸用（UTC 時間戳無歧義）
- [ ] 測試用 `Clock.fixed(instant, zone)` 注入，不要硬編碼 `now()`

---

## 陷阱 #2: 周/月/日起點計算缺失時區

**場景**: 計算"本週起點 / 本月初 / 今日 00:00"用於統計聚合

### 問題根因

跨日/跨周/跨月切換時間點最敏感。如果起點用 UTC 算，業務時區下"本週一 0 點"對應 UTC 週日 16:00，導致統計錯位。

### 錯誤示例

```java
// ❌ 錯誤：周起點未指定時區
LocalDateTime weekStart = LocalDate.now()
        .with(DayOfWeek.MONDAY)
        .atStartOfDay();

// ❌ 錯誤：月起點未指定時區
LocalDateTime monthStart = LocalDate.now().withDayOfMonth(1).atStartOfDay();
```

### 正確做法

```java
// ✅ 周起點（業務週一 00:00）
LocalDateTime weekStart = LocalDate.now(BIZ_ZONE)
        .with(DayOfWeek.MONDAY)
        .atStartOfDay();

// ✅ 月起點
LocalDateTime monthStart = LocalDate.now(BIZ_ZONE).withDayOfMonth(1).atStartOfDay();

// ✅ 今日 00:00（業務時區）
LocalDateTime todayStart = LocalDate.now(BIZ_ZONE).atStartOfDay();

// ✅ 與資料庫時間字段比較（假設 DB 存的也是業務時區 LocalDateTime）
List<Order> todayOrders = orderRepository.findByCreatedAtAfter(todayStart);
```

**如果 DB 存的是 UTC `TIMESTAMP` / `Instant`**，必須先把 BIZ 起點轉 UTC：

```java
Instant todayStartUtc = LocalDate.now(BIZ_ZONE)
        .atStartOfDay(BIZ_ZONE)
        .toInstant();
```

### 檢查清單

- [ ] 所有 `with(DayOfWeek.X).atStartOfDay()` 鏈路前是否帶 `BIZ_ZONE`
- [ ] 周起點定義是否符合業務（週一 vs 週日 vs ISO 周）
- [ ] 資料庫時間字段單位與查詢參數單位一致（同為 LocalDateTime 或同為 Instant）

---

## 陷阱 #3: 資料庫與應用層時區不一致

**場景**: JDBC 預設 `serverTimezone` 與 JVM 不一致；MySQL `TIMESTAMP` 自動轉換與 `DATETIME` 不同步

### 問題根因

- MySQL `TIMESTAMP` 會按 session/server 時區做存讀轉換；`DATETIME` 是裸字串
- JDBC URL `serverTimezone=UTC` 時，Java 寫入 `2026-05-14 10:00 BIZ` 實際存為 UTC，讀出來又轉一次
- 若 JVM 用 `UTC` 但 DB session 用 `+08:00`，會出現"今天的資料"在 `WHERE created_at >= today` 查不到

### 正確做法

固定時區策略並文件化（團隊內統一選一種）：

| 策略 | DB 列類型 | JDBC URL | Java 字段 | 適用場景 |
|------|----------|----------|----------|---------|
| **A. 業務時區全棧** | `DATETIME` | `serverTimezone=Asia/Shanghai` | `LocalDateTime` | 單一時區業務（推薦 90% 中國場景） |
| **B. UTC 存儲 + 業務展示** | `TIMESTAMP` | `serverTimezone=UTC` | `Instant` / `OffsetDateTime` | 跨時區 SaaS、需要全球部署 |

**強烈禁止混用**：DB 列用 `DATETIME` 又把 `serverTimezone=UTC`，最難排查。

```yaml
# ✅ 策略 A 的連接串示例
spring:
  datasource:
    url: jdbc:mysql://host:3306/db?serverTimezone=Asia/Shanghai&useLegacyDatetimeCode=false
```

```dockerfile
# ✅ 部署層固定 JVM 時區，避免 base image 飄
ENV TZ=Asia/Shanghai
RUN ln -sf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
```

### 檢查清單

- [ ] JDBC URL 是否顯式設置 `serverTimezone`
- [ ] Dockerfile 是否固定 `TZ` 環境變量
- [ ] DB 字段類型選擇（`DATETIME` vs `TIMESTAMP`）與策略一致
- [ ] 團隊 wiki 是否文件化了時區策略

---

## 陷阱 #4: 跨時區比較的隱式陷阱

**場景**: 用戶上傳"2026-05-14 10:00"字串，後端轉換時丟失時區信息

### 錯誤示例

```java
// ❌ 錯誤：字串直接 parse 成 LocalDateTime，時區信息丟失
LocalDateTime userTime = LocalDateTime.parse(request.getTimeStr());

// ❌ 錯誤：與 Instant 比較時隱式用 JVM 時區
Instant dbTime = order.getCreatedInstant();
LocalDateTime userTime = LocalDateTime.parse(request.getTimeStr());
if (userTime.isAfter(LocalDateTime.ofInstant(dbTime, ZoneId.systemDefault()))) { ... }
```

### 正確做法

```java
// ✅ 明確字串是業務時區
LocalDateTime userLocal = LocalDateTime.parse(request.getTimeStr());
Instant userInstant = userLocal.atZone(BIZ_ZONE).toInstant();

// ✅ 比較時都轉 Instant
if (userInstant.isAfter(order.getCreatedInstant())) { ... }
```

### 檢查清單

- [ ] 用戶輸入的時間字串是否定義了時區語義（HTTP API 文件應聲明）
- [ ] 跨時區比較一律用 `Instant`，不用 `LocalDateTime` 直接比
- [ ] 日誌輸出時間是否帶時區（`yyyy-MM-dd HH:mm:ss z`）

---

## 多語言示例

### Go

```go
// ❌ 依賴系統時區
now := time.Now()

// ✅ 業務時區
var bizZone = time.FixedZone("Asia/Shanghai", 8*3600)
// 或加載 IANA
bizZone, _ := time.LoadLocation("Asia/Shanghai")

now := time.Now().In(bizZone)
weekStart := now.AddDate(0, 0, -int(now.Weekday()-time.Monday)).
    Truncate(24 * time.Hour)
```

### Python

```python
# ❌ naive datetime
from datetime import datetime
now = datetime.now()

# ✅ aware datetime
from datetime import datetime
from zoneinfo import ZoneInfo
BIZ_ZONE = ZoneInfo("Asia/Shanghai")
now = datetime.now(tz=BIZ_ZONE)
week_start = (now - timedelta(days=now.weekday())).replace(hour=0, minute=0, second=0, microsecond=0)
```

### Node.js / TypeScript

```typescript
// ❌ Date 預設本地時區
const now = new Date();
const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());

// ✅ 用 luxon 或 date-fns-tz 顯式時區
import { DateTime } from "luxon";
const BIZ_ZONE = "Asia/Shanghai";
const now = DateTime.now().setZone(BIZ_ZONE);
const weekStart = now.startOf("week");  // luxon 預設 Monday
const todayStart = now.startOf("day");

// 落庫前轉 UTC ISO
const utcIso = now.toUTC().toISO();
```

---

## 總檢查清單

**應用層**:
- [ ] 項目內有統一 `BIZ_ZONE` / `BIZ_LOCATION` 常量
- [ ] 業務程式碼無裸 `LocalDate.now()` / `LocalDateTime.now()` / `new Date()` / `time.Now()`
- [ ] 周/月/日起點計算顯式帶時區
- [ ] 測試用 `Clock.fixed()` / Mock，不依賴真實時間

**資料層**:
- [ ] JDBC URL 顯式設置 `serverTimezone`
- [ ] DB 字段類型與時區策略一致
- [ ] 跨時區比較一律用 `Instant` / UTC 時間戳

**部署層**:
- [ ] Docker / k8s 設置 `TZ` 環境變量
- [ ] CI 測試容器與生產時區一致

**接口層**:
- [ ] API 文件聲明時間參數的時區語義（ISO 8601 + 時區偏移）
- [ ] 響應時間字段帶時區（`2026-05-14T10:00:00+08:00`）

---

## 規則溯源

```
> 📋 本回復遵循：`cc-time-zone-safety` - [章節名]
```
