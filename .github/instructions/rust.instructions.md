---
applyTo: "**/*.rs,**/Cargo.toml,**/Cargo.lock"
---

Rust 相關任務遵守以下約定（聚焦後端 Web，Axum + Tokio 路線）：

- 模組按職責拆 `.rs` 文件（api/db/service/models/error/config），不堆 `lib.rs`；`pub(crate)` 優先於 `pub`。
- 錯誤：庫用 `thiserror`，二進制應用用 `anyhow`，跨邊界統一 `AppError` 並實現 `IntoResponse`。
- 生產程式碼禁止 `.unwrap()` / `.expect()` / `panic!()`；配置 `clippy::unwrap_used = deny`。
- 非同步：阻塞調用必須 `tokio::task::spawn_blocking`；跨 `.await` 的鎖用 `tokio::sync::Mutex`，不用 `std::sync::Mutex`。
- `tokio::select!` 分支必須取消安全；不確定時把狀態保存到 `select!` 外部。
- 預設 `edition = "2024"`，老項目保持 2021 不強遷；TLS 選 `rustls`。
- 業務程式碼原則禁用 `unsafe`；必須用時塊前補 `// SAFETY:` 註釋說明不變量。
