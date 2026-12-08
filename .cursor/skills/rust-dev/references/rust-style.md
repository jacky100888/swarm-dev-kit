# Rust 風格細則

> 配合 `SKILL.md` 使用。本文聚焦命名細節、類型設計模式與日常 idioms。

---

## 命名細則

### API Guidelines 命名約定

| 類型 | 規則 | 反例 |
|------|------|------|
| 轉換方法 | `as_xxx`（無消耗借用）/ `to_xxx`（有代價借用）/ `into_xxx`（消耗所有權） | `get_xxx_as`, `convert_to` |
| Getter | 不加 `get_` 前綴：`fn name(&self)` | `fn get_name()` |
| Setter | 用 `set_xxx`，返回 `&mut Self` 可鏈式 | - |
| 布林判斷 | `is_xxx` / `has_xxx` / `should_xxx` | `flag`, `enabled_or_not` |
| 構造器 | `new` 預設，多個用 `with_xxx` / `from_xxx` | `create`, `make` |
| iterator | 實現 `IntoIterator` + 方法名 `iter` / `iter_mut` / `into_iter` | `get_iter` |

### 類型命名

- **泛型參數**：單字母僅用 `T/U/V/K/V`（容器場景），其餘用 `Req`/`Resp`/`Ctx` 等可讀名
- **生命週期**：預設 `'a`、`'b`；語義化時用 `'src`、`'ctx`、`'static`
- **newtype** 包裝：直接用領域名，不帶 `Wrapper` 後綴

```rust
// ✅
pub struct UserId(pub i64);
pub struct Email(String);

// ❌
pub struct UserIdWrapper(i64);
pub struct EmailString(String);
```

---

## 模組可見性

```rust
// 預設 pub(crate)，只有跨 crate 才用 pub
pub(crate) fn helper() { }

// 測試專用 API：用 #[cfg(test)] 或 pub(crate) 配合 #[doc(hidden)]
#[cfg(test)]
pub(crate) fn test_only() { }
```

**re-export 在 `lib.rs` / `main.rs`**：

```rust
mod api;
mod service;
mod error;

pub use error::AppError;     // 對外暴露的穩定 API
pub(crate) use service::*;    // crate 內複用
```

---

## `From` / `TryFrom` 實現規範

**優先實現 `From`/`TryFrom`**，不要手寫 `to_xxx` 方法（除非有副作用或語義不對稱）：

```rust
// ✅
impl From<UserRow> for User {
    fn from(row: UserRow) -> Self {
        User { id: row.id, name: row.name }
    }
}

impl TryFrom<&str> for Email {
    type Error = AppError;
    fn try_from(s: &str) -> Result<Self, Self::Error> {
        if s.contains('@') { Ok(Email(s.into())) }
        else { Err(AppError::BadRequest("invalid email".into())) }
    }
}
```

**有 `From`，自動獲得 `Into`**，handler 裡直接 `.into()`：

```rust
let user: User = row.into();
```

---

## newtype 模式

**何時用**：領域類型不能用裸 `i64` / `String` 混用時。

```rust
pub struct UserId(pub i64);
pub struct OrderId(pub i64);

// 編譯期阻止類型混淆：UserId 不能傳給要 OrderId 的函數
fn fetch_order(id: OrderId) -> Order { ... }
```

**派生派對**：

```rust
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, serde::Serialize, serde::Deserialize)]
pub struct UserId(pub i64);
```

---

## 迭代器優先於顯式循環

```rust
// ❌ 顯式循環
let mut result = Vec::new();
for x in &items {
    if x.active {
        result.push(x.name.clone());
    }
}

// ✅ 迭代器
let result: Vec<_> = items.iter()
    .filter(|x| x.active)
    .map(|x| x.name.clone())
    .collect();
```

**常用組合**：

| 操作 | 方法 |
|------|------|
| 累加 | `.sum()` / `.product()` / `.fold(init, f)` |
| 分組 | `.chunks(n)` / `.windows(n)` |
| 去重 | `.collect::<HashSet<_>>()` |
| 排序後去重 | `.sort(); .dedup();` |
| 配對 | `.zip(other)` |
| 累計枚舉 | `.enumerate()` |
| 提前終止 | `.find(pred)` / `.any(pred)` / `.all(pred)` |
| 錯誤傳播 | `.collect::<Result<Vec<_>, _>>()` |

---

## 字串處理

| 場景 | 選擇 |
|------|------|
| 參數：只讀 | `&str` |
| 參數：需要所有權 | `String` |
| 參數：兩種來源混合 | `impl Into<String>` |
| 字段：可借用靜態 | `Cow<'static, str>` |
| 拼接：多次 | `String::with_capacity` + `push_str` |
| 格式化：一次 | `format!()` |

```rust
// ✅ 大量拼接預分配
let mut s = String::with_capacity(items.len() * 16);
for item in &items {
    s.push_str(&item.name);
    s.push(',');
}
```

---

## 派生與序列化

**標配派生**：

```rust
// 值類型
#[derive(Debug, Clone)]
pub struct User { ... }

// 可比較/可作 key
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct UserId(pub i64);

// API DTO
#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UserDto {
    pub user_id: i64,
    pub display_name: String,
}
```

**`#[serde(rename_all = "camelCase")]`**：與前端約定一致，避免逐字段 `rename`。

**可選字段**：

```rust
#[derive(serde::Deserialize)]
pub struct UpdateUser {
    #[serde(default)]
    pub name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub email: Option<String>,
}
```

---

## Trait 設計

**優先泛型 `<T: Trait>`（靜態分發）**，性能敏感場景避免 `Box<dyn Trait>`：

```rust
// ✅ 靜態分發，零成本
fn process<R: Repo>(repo: &R) { ... }

// ⚠️ 動態分發，有 vtable 開銷，但參數類型可異構
fn process(repo: &dyn Repo) { ... }
```

**`async fn` in trait**：edition 2024 原生支持，老 edition 需要 `async-trait` crate。

**Trait 命名**：

- 行為：`Reader` / `Writer` / `Display`
- 轉換：`From` / `Into` / `TryFrom`
- 標記：`Send` / `Sync` / `Sized`

---

## 常用 lints 推薦

`Cargo.toml`：

```toml
[lints.rust]
unsafe_code = "deny"
missing_docs = "warn"           # 庫 crate 加

[lints.clippy]
all = "warn"
pedantic = "warn"               # 嚴格模式，新項目建議
nursery = "warn"
unwrap_used = "deny"
expect_used = "deny"
panic = "deny"
todo = "warn"
dbg_macro = "warn"
print_stdout = "warn"           # 防止誤用 println! 替代日誌
```
