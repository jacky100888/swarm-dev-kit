# Async + Axum 實戰

> 配合 `SKILL.md` 使用。本文是 Tokio + Axum 後端棧的踩坑手冊和模板程式碼。

---

## Tokio 運行時配置

```rust
// main.rs
#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    tracing_subscriber::fmt()
        .with_env_filter(tracing_subscriber::EnvFilter::from_default_env())
        .init();

    let state = AppState::new().await?;
    let app = build_router(state);

    let listener = tokio::net::TcpListener::bind("0.0.0.0:3000").await?;
    tracing::info!("listening on {}", listener.local_addr()?);

    axum::serve(listener, app)
        .with_graceful_shutdown(shutdown_signal())
        .await?;
    Ok(())
}

async fn shutdown_signal() {
    let ctrl_c = async {
        tokio::signal::ctrl_c().await.expect("install ctrl_c handler");
    };

    #[cfg(unix)]
    let terminate = async {
        tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate())
            .expect("install signal handler")
            .recv()
            .await;
    };

    #[cfg(not(unix))]
    let terminate = std::future::pending::<()>();

    tokio::select! {
        _ = ctrl_c => {},
        _ = terminate => {},
    }
    tracing::info!("shutdown signal received");
}
```

**features 選擇**：

```toml
tokio = { version = "1", features = ["macros", "rt-multi-thread", "signal"] }
```

- `rt-multi-thread`：多執行緒運行時（生產預設）
- 單測可用 `rt`（單執行緒，更確定）

---

## Axum 路由組織

**按模組拆 `fn routes()`，main 僅做組合**：

```rust
// src/user/mod.rs
pub fn routes() -> Router<AppState> {
    Router::new()
        .route("/", get(list_users).post(create_user))
        .route("/:id", get(get_user).put(update_user).delete(delete_user))
}

// src/main.rs
let app = Router::new()
    .nest("/api/users", user::routes())
    .nest("/api/orders", order::routes())
    .layer(TraceLayer::new_for_http())
    .layer(TimeoutLayer::new(Duration::from_secs(30)))
    .with_state(state);
```

---

## State 一律 Arc 包裝

```rust
#[derive(Clone)]
pub struct AppState {
    pub db: Arc<sqlx::SqlitePool>,
    pub http: Arc<reqwest::Client>,
    pub cfg: Arc<Config>,
}

// handler 提取
async fn list_users(State(state): State<AppState>) -> Result<Json<Vec<User>>, AppError> {
    let users = sqlx::query_as::<_, User>("SELECT * FROM users")
        .fetch_all(state.db.as_ref())
        .await?;
    Ok(Json(users))
}
```

**不要**：克隆裸結構體；用 `Arc<Mutex<AppState>>`（State 本身只讀，內部字段各自決定併發策略）。

---

## 錯誤統一 IntoResponse

```rust
// src/error.rs
use axum::{http::StatusCode, response::{IntoResponse, Response}, Json};

#[derive(thiserror::Error, Debug)]
pub enum AppError {
    #[error("db error: {0}")]
    Db(#[from] sqlx::Error),
    #[error("not found")]
    NotFound,
    #[error("bad request: {0}")]
    BadRequest(String),
    #[error(transparent)]
    Other(#[from] anyhow::Error),
}

impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        let (status, msg) = match &self {
            AppError::Db(e) if matches!(e, sqlx::Error::RowNotFound) => {
                (StatusCode::NOT_FOUND, "not found".to_string())
            }
            AppError::Db(_) | AppError::Other(_) => {
                tracing::error!(error = ?self, "internal error");
                (StatusCode::INTERNAL_SERVER_ERROR, "internal error".to_string())
            }
            AppError::NotFound => (StatusCode::NOT_FOUND, self.to_string()),
            AppError::BadRequest(_) => (StatusCode::BAD_REQUEST, self.to_string()),
        };
        (status, Json(serde_json::json!({ "error": msg }))).into_response()
    }
}
```

**關鍵點**：
- 5xx 錯誤**只在 server 端記日誌，不把內部細節回給客戶端**
- 4xx 錯誤可以把原因回給客戶端
- `#[from]` 讓 `?` 自動轉換

---

## spawn_blocking 邊界

**判定標準**：調用預期耗時 > 10ms，或調用了同步 IO，必須 `spawn_blocking`：

```rust
// ❌ 阻塞整個 worker
async fn parse_big_csv(path: &str) -> Result<Vec<Row>, AppError> {
    let content = std::fs::read_to_string(path)?;   // 同步 IO
    Ok(csv::parse(&content))                          // CPU 密集
}

// ✅
async fn parse_big_csv(path: String) -> Result<Vec<Row>, AppError> {
    tokio::task::spawn_blocking(move || {
        let content = std::fs::read_to_string(&path)?;
        Ok(csv::parse(&content))
    })
    .await
    .map_err(|e| AppError::Other(e.into()))?
}
```

**規模閾值**：`spawn_blocking` 預設執行緒池上限 512，不適合海量調用，海量 CPU 任務用 `rayon`。

---

## `tokio::select!` 取消安全

**取消安全方法**（可以放心放在 `select!` 任一分支）：

- `tokio::time::sleep` / `tokio::time::timeout`
- `tokio::sync::mpsc::Receiver::recv`
- `tokio::sync::broadcast::Receiver::recv`
- `tokio::signal::ctrl_c`
- `AsyncRead::read` / `AsyncWrite::write`（標記為取消安全的部分）

**取消不安全**：

- 自己寫的 `async fn`（不知道內部狀態機能否安全恢復）
- `tokio::io::AsyncReadExt::read_exact`（部分讀取後取消，已讀字節會丟）

**安全模式**：狀態保存在 `select!` 外部，分支只處理事件：

```rust
let mut buf = Vec::new();
loop {
    tokio::select! {
        // ✅ 狀態在循環外，每次循環重新進入分支
        msg = rx.recv() => {
            let Some(msg) = msg else { break; };
            buf.push(msg);
        }
        _ = tokio::time::sleep(Duration::from_secs(1)) => {
            flush(&mut buf).await?;
        }
    }
}
```

---

## Mutex 選擇

| 類型 | 何時用 |
|------|--------|
| `std::sync::Mutex` | 極短臨界區（< 1µs），不跨 `.await` |
| `tokio::sync::Mutex` | 跨 `.await` 持鎖，或臨界區涉及 IO |
| `tokio::sync::RwLock` | 讀多寫少，讀取也跨 `.await` |
| `parking_lot::Mutex` | 高性能同步鎖，但同樣不能跨 `.await` |
| `arc-swap` / `ArcSwap` | 只讀快照配置/路由表，無鎖讀取 |

**陷阱**：

```rust
// ❌ 跨 await 持有 std Mutex，編譯能過但等價同步阻塞
let guard = std_mutex.lock().unwrap();
db.query().await?;     // 整個 worker 卡住等鎖

// ✅ tokio Mutex
let guard = tokio_mutex.lock().await;
db.query().await?;
```

---

## 超時與限流

```rust
use tower_http::{
    timeout::TimeoutLayer,
    limit::RequestBodyLimitLayer,
    cors::CorsLayer,
};

let app = Router::new()
    .merge(api_routes())
    .layer(TimeoutLayer::new(Duration::from_secs(30)))    // 全域請求超時
    .layer(RequestBodyLimitLayer::new(2 * 1024 * 1024))   // body 2MB 限制
    .layer(CorsLayer::permissive())
    .layer(TraceLayer::new_for_http());
```

**handler 內部超時**：

```rust
match tokio::time::timeout(Duration::from_secs(5), upstream.fetch()).await {
    Ok(Ok(data)) => Ok(data),
    Ok(Err(e)) => Err(e.into()),
    Err(_) => Err(AppError::BadRequest("upstream timeout".into())),
}
```

---

## 客戶端複用

**`reqwest::Client` 一次創建全域複用**：連接池在內部，複用才有意義。

```rust
// AppState 持有
pub struct AppState {
    pub http: Arc<reqwest::Client>,
}

// 創建時配置預設值
let http = reqwest::Client::builder()
    .timeout(Duration::from_secs(10))
    .pool_max_idle_per_host(20)
    .user_agent("app-store-price/0.1")
    .build()?;
```

**禁止**：每次請求 `reqwest::Client::new()`（連接池失效）。

---

## 後臺任務

```rust
// 應用啟動時 spawn 後臺任務
let handle = tokio::spawn(async move {
    let mut interval = tokio::time::interval(Duration::from_secs(60));
    loop {
        interval.tick().await;
        if let Err(e) = sync_data(&state).await {
            tracing::error!(error = ?e, "background sync failed");
        }
    }
});
```

**注意**：
- 後臺任務 panic 不會傳播到主執行緒，必須 `tracing::error!` 記錄
- `JoinHandle` 不持有時任務繼續運行，需要停止時用 `tokio::sync::oneshot` 或 cancellation token
- 優雅停機配合 `tokio_util::sync::CancellationToken`

---

## 日誌（tracing）

```rust
// 初始化
tracing_subscriber::fmt()
    .with_env_filter(EnvFilter::try_from_default_env().unwrap_or_else(|_| "info".into()))
    .with_target(false)
    .json()              // 生產用 json，開發用預設
    .init();

// handler 內帶上下文
#[tracing::instrument(skip(state), fields(user_id = %id))]
async fn get_user(State(state): State<AppState>, Path(id): Path<i64>) -> Result<Json<User>, AppError> {
    tracing::debug!("fetching user");
    // ...
}
```

**level 用法**：
- `error!`：需要人工介入
- `warn!`：可恢復異常
- `info!`：關鍵業務事件
- `debug!`：調試期細節
- `trace!`：極詳細，預設關

---

## 測試 Axum

```rust
use axum::body::Body;
use http_body_util::BodyExt;
use tower::ServiceExt;

#[tokio::test]
async fn list_users_returns_200() {
    let app = build_router(test_state().await);

    let resp = app
        .oneshot(
            axum::http::Request::builder()
                .uri("/api/users")
                .body(Body::empty())
                .unwrap()
        )
        .await
        .unwrap();

    assert_eq!(resp.status(), StatusCode::OK);
    let body = resp.into_body().collect().await.unwrap().to_bytes();
    let users: Vec<User> = serde_json::from_slice(&body).unwrap();
    assert!(!users.is_empty());
}
```

**端到端**：直接用 `tokio::net::TcpListener::bind("127.0.0.1:0")` 啟真實端口，配合 `reqwest` 測試。

---

## 常見編譯錯誤速查

| 錯誤 | 原因 | 修復 |
|------|------|------|
| `cannot be sent between threads safely` | 跨 await 持有非 Send 類型（Rc/RefCell/MutexGuard） | 改 Arc/tokio::sync::Mutex，或縮小作用域 |
| `borrowed value does not live long enough` | 借用跨過持有者的作用域 | 改成 owned，或用 `Arc` |
| `cannot move out of borrowed content` | 在借用上調 owned 方法 | `.clone()` 或重構資料流 |
| `the trait `Future` is not implemented` | 忘了 `.await` 或拿了 `async fn` 當普通函數 | 加 `.await` |
| `mismatched types: expected `Pin<Box<...>>`` | 早期 async-trait 風格未啟用 edition 2024 | 升級 edition 或加 `#[async_trait]` |
