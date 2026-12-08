# 程式碼模式與重構

> 消除 if/else 嵌套，提高程式碼可讀性

---

## 衛語句（Guard Clause）

提前處理異常/邊界情況並 return，減少嵌套層級。

```java
// ❌ 嵌套過深
public void process(User user) {
    if (user != null) {
        if (user.isActive()) {
            if (user.hasPermission()) {
                // 業務邏輯...
            }
        }
    }
}

// ✅ 衛語句：提前 return
public void process(User user) {
    if (user == null) return;
    if (!user.isActive()) return;
    if (!user.hasPermission()) return;

    // 業務邏輯...
}
```

**適用場景**：參數校驗、權限檢查、狀態判斷

---

## 枚舉替代多分支

用枚舉封裝 code 與 message 的映射關係。

```java
// ❌ 冗長的 if/else
public String getMessage(int code) {
    if (code == 1) return "成功";
    else if (code == -1) return "失敗";
    else if (code == -2) return "超時";
    else return "未知";
}

// ✅ 枚舉封裝
public enum ResultCode {
    SUCCESS(1, "成功"),
    FAIL(-1, "失敗"),
    TIMEOUT(-2, "超時");

    private final int code;
    private final String message;

    ResultCode(int code, String message) {
        this.code = code;
        this.message = message;
    }

    public static String getMessage(int code) {
        return Arrays.stream(values())
            .filter(e -> e.code == code)
            .findFirst()
            .map(e -> e.message)
            .orElse("未知");
    }
}
```

**適用場景**：狀態碼、錯誤碼、類型映射

---

## 策略 + 工廠模式

消除業務分支，支持擴展。

```java
// 1. 定義策略接口
public interface PayStrategy {
    void pay();
}

// 2. 實現具體策略（每個類自注冊）
@Service
public class AliPay implements PayStrategy {
    @PostConstruct
    public void init() {
        PayFactory.register("ali", this);
    }

    @Override
    public void pay() {
        System.out.println("支付寶支付");
    }
}

// 3. 工廠類
public class PayFactory {
    private static final Map<String, PayStrategy> STRATEGIES = new HashMap<>();

    public static void register(String code, PayStrategy strategy) {
        STRATEGIES.put(code, strategy);
    }

    public static PayStrategy get(String code) {
        return STRATEGIES.get(code);
    }
}

// 4. 調用
PayFactory.get("ali").pay();
```

**適用場景**：支付方式、消息處理、導出格式等多實現場景

---

## Random 重用

避免每次創建新實例。

```java
// ❌ 每次創建新實例
public void doSomething() {
    Random rand = new Random();  // 低效，可能非隨機
    int value = rand.nextInt();
}

// ✅ 重用實例
private static final Random RANDOM = new SecureRandom();

public void doSomething() {
    int value = RANDOM.nextInt();
}

// ✅ 多執行緒場景
int value = ThreadLocalRandom.current().nextInt();
```

| 場景 | 推薦 |
|------|------|
| 單執行緒 | `SecureRandom` 實例重用 |
| 多執行緒 | `ThreadLocalRandom.current()` |

---

## 選擇原則

```
簡單分支（2-3個）？
├─ 是 → 保持 if/else 或三目運算符
└─ 否 → 分支有業務含義？
         ├─ 是（如狀態碼）→ 枚舉
         └─ 否（如策略選擇）→ 策略+工廠
```

**警惕過度設計**：簡單的 if/else 不需要設計模式。

---

## 規則溯源

```
> 📋 本回復遵循：`java-dev/code-patterns.md` - [具體章節]
```
