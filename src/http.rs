use axum::{response::Html, routing::get, Router};
use std::sync::mpsc;
use std::thread::{self, JoinHandle};
use tokio::net::TcpListener;
use tokio::sync::oneshot;

pub const DEFAULT_ADDR: &str = "127.0.0.1:8080";

pub struct HttpServer {
    shutdown_tx: Option<oneshot::Sender<()>>,
    thread: Option<JoinHandle<()>>,
}

impl HttpServer {
    /// Starts Axum on a dedicated thread so PostgreSQL's main thread stays free for signals and SPI.
    pub fn start(addr: &str) -> Result<Self, String> {
        let addr = addr.to_owned();
        let (ready_tx, ready_rx) = mpsc::sync_channel::<Result<(), String>>(1);
        let (shutdown_tx, shutdown_rx) = oneshot::channel::<()>();

        let thread = thread::Builder::new()
            .name("pg_server_http".into())
            .spawn(move || run_runtime(addr, ready_tx, shutdown_rx))
            .map_err(|err| format!("failed to spawn HTTP thread: {err}"))?;

        match ready_rx.recv() {
            Ok(Ok(())) => Ok(Self {
                shutdown_tx: Some(shutdown_tx),
                thread: Some(thread),
            }),
            Ok(Err(err)) => {
                let _ = thread.join();
                Err(err)
            }
            Err(_) => {
                let _ = thread.join();
                Err("HTTP thread exited before binding".into())
            }
        }
    }

    pub fn stop(mut self) {
        if let Some(tx) = self.shutdown_tx.take() {
            let _ = tx.send(());
        }
        if let Some(handle) = self.thread.take() {
            let _ = handle.join();
        }
    }
}

fn run_runtime(
    addr: String,
    ready_tx: mpsc::SyncSender<Result<(), String>>,
    shutdown_rx: oneshot::Receiver<()>,
) {
    let rt = match tokio::runtime::Builder::new_current_thread()
        .enable_all()
        .build()
    {
        Ok(rt) => rt,
        Err(err) => {
            let _ = ready_tx.send(Err(format!("failed to build tokio runtime: {err}")));
            return;
        }
    };

    rt.block_on(async move {
        let listener = match TcpListener::bind(&addr).await {
            Ok(listener) => listener,
            Err(err) => {
                let _ = ready_tx.send(Err(format!("failed to bind {addr}: {err}")));
                return;
            }
        };

        let _ = ready_tx.send(Ok(()));

        let app = Router::new()
            .route("/", get(index))
            .route("/health", get(health));

        let _ = axum::serve(listener, app)
            .with_graceful_shutdown(async move {
                let _ = shutdown_rx.await;
            })
            .await;
    });
}

async fn index() -> Html<&'static str> {
    Html(
        r#"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>pgServer</title>
  <style>
    body { font-family: system-ui, sans-serif; max-width: 640px; margin: 4rem auto; padding: 0 1rem; line-height: 1.6; }
    code { background: #f3f4f6; padding: 0.15rem 0.4rem; border-radius: 4px; }
  </style>
</head>
<body>
  <h1>pgServer</h1>
  <p>This page is served directly by <strong>Rust (Axum)</strong> running inside a <strong>PostgreSQL</strong> background worker.</p>
  <p>Health check: <a href="/health"><code>/health</code></a></p>
</body>
</html>"#,
    )
}

async fn health() -> &'static str {
    "ok"
}
