# 位置對應集合的去重/過濾錯位 — 多語言完整示例

> 配套 `SKILL.md` 陷阱 #10「位置對應集合的去重/過濾錯位」。
> 演示兩種修復策略：A) 對齊操作（最小改動），B) 改用配對結構（推薦，從根上消除）。
>
> **注**：本文件的方案 A 在 SKILL.md 基礎版本上額外封裝了"單值時不拼接"的邊界判斷，便於直接使用；SKILL.md 內的版本更精簡，二者效果一致。

---

## 一、Java（Stream + Record）

### 錯誤示例

```java
// ❌ companies 去重後長度變了，與 numbers 索引錯位
List<String> companies = packages.stream()
    .map(ShippingPackage::getCompany)
    .filter(StringUtils::hasText)
    .distinct()
    .collect(Collectors.toList());
List<String> numbers = packages.stream()
    .map(ShippingPackage::getTrackingNo)
    .collect(Collectors.toList());
```

### 方案 A：對齊操作（保留對應關係）

```java
// ✅ 不去重，保留索引對應
List<String> companies = packages.stream()
    .map(ShippingPackage::getCompany)
    .collect(Collectors.toList());
List<String> numbers = packages.stream()
    .map(ShippingPackage::getTrackingNo)
    .collect(Collectors.toList());

String companyValue = companies.stream().distinct().count() == 1
    ? companies.get(0)
    : String.join(";", companies);
String numberValue = String.join(";", numbers);
```

### 方案 B：配對結構（推薦）

```java
public record ShippingPackage(String company, String trackingNo) {}

List<ShippingPackage> packages = order.getPackages();

String companyValue = packages.size() == 1 || packages.stream()
        .map(ShippingPackage::company).distinct().count() == 1
    ? packages.get(0).company()
    : packages.stream().map(ShippingPackage::company).collect(joining(";"));

String numberValue = packages.stream()
    .map(ShippingPackage::trackingNo)
    .collect(joining(";"));
```

任何後續操作（filter、sorted）都作用在整個 record 上，不會破壞對應關係：

```java
List<ShippingPackage> validPackages = packages.stream()
    .filter(p -> StringUtils.hasText(p.trackingNo()))
    .toList();
```

---

## 二、Go（slice + struct）

### 錯誤示例

```go
// ❌ companies 去重後長度變了，與 numbers 索引錯位
companySet := make(map[string]struct{})
var companies []string
for _, p := range packages {
    if p.Company != "" {
        if _, ok := companySet[p.Company]; !ok {
            companySet[p.Company] = struct{}{}
            companies = append(companies, p.Company)
        }
    }
}
var numbers []string
for _, p := range packages {
    numbers = append(numbers, p.TrackingNo)
}
```

### 方案 A：對齊操作

```go
companies := make([]string, 0, len(packages))
numbers := make([]string, 0, len(packages))
for _, p := range packages {
    companies = append(companies, p.Company)
    numbers = append(numbers, p.TrackingNo)
}

companyValue := joinUnique(companies)
numberValue := strings.Join(numbers, ";")
```

```go
func joinUnique(values []string) string {
    if len(values) == 0 {
        return ""
    }
    first := values[0]
    allSame := true
    for _, v := range values[1:] {
        if v != first {
            allSame = false
            break
        }
    }
    if allSame {
        return first
    }
    return strings.Join(values, ";")
}
```

### 方案 B：配對結構（推薦）

```go
type ShippingPackage struct {
    Company    string
    TrackingNo string
}

func formatShipping(packages []ShippingPackage) (companyValue, numberValue string) {
    if len(packages) == 0 {
        return "", ""
    }
    companies := make([]string, 0, len(packages))
    numbers := make([]string, 0, len(packages))
    for _, p := range packages {
        companies = append(companies, p.Company)
        numbers = append(numbers, p.TrackingNo)
    }
    return joinUnique(companies), strings.Join(numbers, ";")
}
```

後續 filter 也作用在整個 struct 上：

```go
valid := packages[:0]
for _, p := range packages {
    if p.TrackingNo != "" {
        valid = append(valid, p)
    }
}
```

---

## 三、TypeScript（Array + interface）

### 錯誤示例

```typescript
// ❌ companies 去重後長度變了，與 numbers 索引錯位
const companies = [...new Set(
  packages.map(p => p.company).filter(Boolean)
)];
const numbers = packages.map(p => p.trackingNo);
```

### 方案 A：對齊操作

```typescript
const companies = packages.map(p => p.company);
const numbers = packages.map(p => p.trackingNo);

const companyValue = new Set(companies).size === 1
  ? companies[0]
  : companies.join(';');
const numberValue = numbers.join(';');
```

### 方案 B：配對結構（推薦）

```typescript
interface ShippingPackage {
  company: string;
  trackingNo: string;
}

function formatShipping(packages: ShippingPackage[]): { companyValue: string; numberValue: string } {
  if (packages.length === 0) return { companyValue: '', numberValue: '' };

  const companies = packages.map(p => p.company);
  const numbers = packages.map(p => p.trackingNo);

  const companyValue = new Set(companies).size === 1 ? companies[0] : companies.join(';');
  const numberValue = numbers.join(';');

  return { companyValue, numberValue };
}
```

後續 filter 也作用在整個對象上：

```typescript
const validPackages = packages.filter(p => p.trackingNo);
```

---

## 四、自檢：識別"位置對應集合"的信號

如果程式碼中出現以下模式，就要警覺：

| 信號 | 例子 |
|------|------|
| 兩條 list 都從同一個源 list 派生 | `xs.map(f1)` + `xs.map(f2)` |
| 兩條 list 同時被 join/寫入相鄰列 | `String.join(";", a) + String.join(";", b)` |
| 命名是天然成對的 | `companies/numbers`、`names/ages`、`keys/values`、`questions/answers` |
| 下游消費方按位置讀取 | 微信導入、Excel 列、CSV 行、鍵值對配置 |

只要滿足"兩條 list 派生自同源 + 下游按位置消費"，就說明它們是 zip 關係，**不能單獨修改其中一條**。

---

## 五、單元測試要覆蓋的場景

不論用方案 A 還是 B，測試必須顯式覆蓋：

```java
@Test
void shouldHandleSameCompanyAcrossPackages() {
    List<ShippingPackage> packages = List.of(
        new ShippingPackage("順豐", "SF1"),
        new ShippingPackage("順豐", "SF2")
    );
    var result = formatShipping(packages);
    assertEquals("順豐", result.companyValue());
    assertEquals("SF1;SF2", result.numberValue());
}

@Test
void shouldPreservePositionWithMixedCompanies() {
    List<ShippingPackage> packages = List.of(
        new ShippingPackage("順豐", "SF1"),
        new ShippingPackage("圓通", "YT2"),
        new ShippingPackage("順豐", "SF3")
    );
    var result = formatShipping(packages);
    assertEquals("順豐;圓通;順豐", result.companyValue());
    assertEquals("SF1;YT2;SF3", result.numberValue());
}
```

第二個測試是**關鍵**——只有它能暴露 distinct 錯位問題。
