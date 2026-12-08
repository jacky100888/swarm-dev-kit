---
name: rust-dev
description: Rust 開發規範（聚焦 Axum + Tokio 後端棧），覆蓋工具鏈、錯誤處理、非同步陷阱、模組組織、依賴管理與測試規範
version: v1.0
paths:
  - "**/*.rs"
  - "**/Cargo.toml"
  - "**/Cargo.lock"
---

# Rust 開發規範

> 參考來源：Rust API Guidelines、Rust Async Book、tokio.rs、Axum 官方示例、Effective Rust

**適用範圍**：後端 Web 服務（Axum + Tokio 路線）。CLI/wasm/嵌入式不在本規範覆蓋範圍內。

---

## 工具鏈

```bash
# 格式化
cargo fmt --all
# 靜態檢查，warning 當 error
cargo clippy --all-targets -- -D warnings
# 測試
cargo test --all-features
# CVE 掃描（獨立安裝）
cargo audit
# 許可證/重複依賴檢查（獨立安裝）
cargo deny check
# 檢測未使用依賴
cargo machete
```

**edition**：新項目預設 `edition = "2024"`，老項目保持 `2021` 不強遷。

**版本基線**（寫死，避免重複決策）：
- Tokio `1.x`，Axum `0.8`，tower-http `0.6`
- serde `1`、tracing `0.1`、tracing-subscriber `0.3`
- DB：sqlx `0.8`（runtime-tokio-rustls）

---

## 命名約定

| 類型 | 規則 | 示例 |
|------|------|------|
| 模組/文件 | snake_case | `user_service.rs` |
| 函數/變量 | snake_case | `fetch_user`, `db_pool` |
| 類型/Trait/Enum | UpperCamelCase | `UserRepo`, `AppError` |
| 常量/靜態 | SCREAMING_SNAKE_CASE | `MAX_RETRY` |
| 泛型 | 單大寫或 UpperCamelCase | `T`, `Req`, `Resp` |
| 生命週期 | 短小寫 | `'a`, `'ctx` |

**禁止**：`common`、`util`、`helper`、`base` 等無意義模組名。模組按職責命名（`api`、`db`、`service`）。

---

## 模組組織

參照 `apple-store-price-rs` / `org-site-backend` 的實證拆分，按職責切文件，**不堆 `lib.rs`**：

```
src/
├── main.rs          # 僅 bootstrap：日誌初始化、讀配置、建路由、啟服務
├── config.rs        # 配置加載（env / toml）
├── error.rs         # AppError + IntoResponse impl
├── db.rs            # 資料庫連接池/遷移
├── api.rs           # 路由聚合 + handler
├── service/         # 業務邏輯（無副作用層）
│   └── user.rs
└── models.rs        # 領域類型 + serde 派生
```

**可見性**：`pub(crate)` 優先於 `pub`。只在確實要對外暴露時才用 `pub`。

---

## 錯誤處理（核心）

**分場景選邊**：

| 場景 | 選擇 | 理由 |
|------|------|------|
| 庫 crate | `thiserror` | 調用方需要按變體匹配 |
| 二進制應用頂層 | `anyhow` | 只關心"成功/失敗 + 上下文" |
| 跨邊界（handler / 公共 API） | 自定義 `AppError` + `IntoResponse` | 控制對外錯誤形態 |

**禁止**生產程式碼出現：
- `.unwrap()` / `.expect()`（僅測試和 `const` 上下文可用）
- `panic!()`（僅用於"邏輯上不可達"且帶 SAFETY 註釋）

clippy 配置（在 `Cargo.toml` 或 `clippy.toml`）：

```toml
[lints.clippy]
unwrap_used = "deny"
expect_used = "deny"
panic = "deny"
```

**錯誤傳播用 `?`**，跨類型用 `From` 實現自動轉換：

```rust
#[derive(thiserror::Error, Debug)]
pub enum AppError {
    #[error("db error: {0}")]
    Db(#[from] sqlx::Error),
    #[error("not found")]
    NotFound,
    #[error("bad request: {0}")]
    BadRequest(String),
}
```

詳見 `references/async-axum.md` 的 `IntoResponse` 實現。

---

## 非同步編程紅線

**1. 阻塞調用必須丟到 `spawn_blocking`**

```rust
// ❌ 在 async fn 裡直接調用阻塞 API
let data = std::fs::read("big.bin")?;

// ✅
let data = tokio::task::spawn_blocking(|| std::fs::read("big.bin")).await??;
```

判定標準：CPU 密集 > 10ms、`std::fs`、`std::thread::sleep`、同步 DB driver、`reqwest::blocking` —— 都必須 `spawn_blocking`。

**2. 不要跨 `.await` 持有 `std::sync::Mutex`**

```rust
// ❌ 編譯能過，運行時死鎖/性能崩潰
let g = std_mutex.lock().unwrap();
do_async().await;

// ✅ 用 tokio::sync::Mutex
let g = tokio_mutex.lock().await;
do_async().await;
```

**3. `Rc` / `RefCell` 不能跨 `.await`**：違反 `Send` 邊界，編譯報錯，改用 `Arc` / `Mutex`。

**4. `tokio::select!` 分支必須取消安全**

- 取消安全 ✅：`tokio::time::sleep`、`channel.recv`、`tokio::io::AsyncRead` 標記方法
- 取消不安全 ❌：自己實現的 `async fn`（取消時可能丟資料）

不確定時，把狀態保存到 `select!` 外部變量，分支只讀寫本地變量。

**5. 優雅停機**：用 `tokio::signal::ctrl_c()` + `axum::serve(...).with_graceful_shutdown()`。

更多陷阱見 `references/async-axum.md`。

---

## 所有權與借用最小集

**函數參數**：

| 想要 | 用 | 不要用 |
|------|------|------|
| 只讀字串 | `&str` | `&String` |
| 只讀切片 | `&[T]` | `&Vec<T>` |
| 路徑 | `&Path` | `&PathBuf` / `&str` |
| 字串入參可能多種來源 | `impl AsRef<str>` | 多個重載 |

**共享決策樹**：

```
需要跨執行緒共享？
├── 否 → 用 Box<T> 或值傳遞
└── 是 → Arc<T>
        ├── 不可變共享 → Arc<T>
        ├── 讀多寫少 → Arc<RwLock<T>>
        └── 讀寫均衡 → Arc<Mutex<T>>
```

**`Clone` 不是壞事**，但循環內 `Clone` 大對象要警覺，考慮 `Arc` 或 `Cow<'_, T>`。

---

## Axum 實戰要點

```rust
type AppState = Arc<InnerState>;

let app = Router::new()
    .nest("/api/users", user::routes())     // 按模組拆 + nest
    .layer(TraceLayer::new_for_http())       // 日誌中間件
    .layer(TimeoutLayer::new(Duration::from_secs(30)))
    .with_state(state);
```

- **State 一律 `Arc` 包裝**，不要克隆裸結構體
- **Handler 錯誤類型實現 `IntoResponse`**，統一對外形態（status + json body）
- **路由按模組拆 `fn routes() -> Router<AppState>`**，避免 `main.rs` 膨脹
- **中間件走 `tower-http`**：CORS / 超時 / 限流 / 日誌 / 靜態文件

詳見 `references/async-axum.md`。

---

## 依賴管理

**版本指定**：`Cargo.toml` 預設 caret（`"1"` 等價 `^1`），不要鎖死 `=1.2.3` 除非有相容性問題。

**features 顯式聲明**，禁止盲依賴預設值：

```toml
# ✅ 顯式開啟需要的 feature
tokio = { version = "1", features = ["macros", "rt-multi-thread", "signal"] }
reqwest = { version = "0.12", default-features = false, features = ["json", "rustls-tls"] }
```

**TLS 選 `rustls`**，避免 `openssl`（跨平台編譯麻煩）。

**升級前先 dry-run**：

```bash
cargo update --dry-run
# 獨立安裝
cargo outdated
```

`Cargo.lock` 二進制項目必須提交，庫項目不提交。

---

## 測試規範

```rust
// 非同步測試用 #[tokio::test]
#[tokio::test]
async fn fetches_user() {
    let svc = test_service().await;
    let user = svc.find(1).await.unwrap();   // 測試程式碼可以 .unwrap()
    assert_eq!(user.name, "alice");
}

// 表驅動：可選用 rstest crate
#[rstest::rstest]
#[case(1, 2, 3)]
#[case(-1, 1, 0)]
fn adds(#[case] a: i32, #[case] b: i32, #[case] expected: i32) {
    assert_eq!(a + b, expected);
}
```

- **單元測試**：`#[cfg(test)] mod tests { ... }` 緊貼被測程式碼
- **集成測試**：`tests/` 頂層目錄，每個文件獨立 crate
- **測試中允許 `.unwrap()`**（失敗即測試失敗，正是預期）

---

## unsafe 紅線

**業務程式碼原則禁用 `unsafe`**。

如必須使用（FFI / 極端性能場景）：
1. 塊前必須有 `// SAFETY: ...` 註釋，說明保持的不變量
2. 縮小 `unsafe` 塊到最小範圍
3. 優先封裝成 safe API 對外暴露
4. 走 code review，單獨標記審查

---

## 性能要點

| 陷阱 | 解決 |
|------|------|
| 循環內 `format!` / 字串拼接 | 用 `String::with_capacity` + `write!` |
| Vec 頻繁擴容 | `Vec::with_capacity(n)` |
| 循環內 `.clone()` 大對象 | 借用或 `Arc` |
| `Box<dyn Trait>` 濫用 | 優先泛型 `<T: Trait>`（靜態分發） |
| `String` 當 key | 優先 `&str` 或 `Cow<'static, str>` |
| 阻塞 IO 在 async 裡 | `spawn_blocking`（見非同步章節） |

性能分析：

```bash
cargo build --release
# 火焰圖（獨立安裝）
cargo flamegraph
# criterion 基準測試
cargo bench
```

---

## 詳細參考

| 文件 | 內容 |
|------|------|
| `references/rust-style.md` | 命名細則、`From`/`TryFrom` 規範、newtype 模式、迭代器優先 |
| `references/async-axum.md` | spawn_blocking 邊界、select! 取消安全、tower 中間件組合、IntoResponse 模式、shutdown 信號 |

---

> 📋 本回復遵循：`rust-dev` - [具體章節]
