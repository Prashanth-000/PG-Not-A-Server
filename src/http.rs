use crate::db::DbClient;
use crate::templates;
use axum::{
    extract::{Path, State},
    http::{header, StatusCode},
    response::{Html, IntoResponse},
    routing::get,
    Router,
};
use minijinja::context;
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
    pub fn start(addr: &str, db: DbClient) -> Result<Self, String> {
        let addr = addr.to_owned();
        let (ready_tx, ready_rx) = mpsc::sync_channel::<Result<(), String>>(1);
        let (shutdown_tx, shutdown_rx) = oneshot::channel::<()>();

        let thread = thread::Builder::new()
            .name("pg_server_http".into())
            .spawn(move || run_runtime(addr, db, ready_tx, shutdown_rx))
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
    db: DbClient,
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
            .route("/assets/{*path}", get(serve_asset))
            .route("/health", get(health))
            .with_state(db);

        let _ = axum::serve(listener, app)
            .with_graceful_shutdown(async move {
                let _ = shutdown_rx.await;
            })
            .await;
    });
}

async fn index(State(db): State<DbClient>) -> impl IntoResponse {
    let loaded = match db.load_templates().await {
        Ok(t) => t,
        Err(err) => {
            return (
                StatusCode::SERVICE_UNAVAILABLE,
                format!("Failed to load site_code.templates (did you run \\i db/site.sql?): {err}"),
            )
                .into_response();
        }
    };

    let info = match db.server_info().await {
        Ok(info) => info,
        Err(err) => {
            return (StatusCode::INTERNAL_SERVER_ERROR, format!("SPI error: {err}")).into_response();
        }
    };

    match templates::render(&loaded, "home.html", context! { info => info }) {
        Ok(html) => Html(html).into_response(),
        Err(err) => (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
    }
}

async fn serve_asset(
    State(db): State<DbClient>,
    Path(path): Path<String>,
) -> impl IntoResponse {
    match db.get_asset(path).await {
        Ok(Some(asset)) => (
            StatusCode::OK,
            [(header::CONTENT_TYPE, asset.content_type)],
            asset.body,
        )
            .into_response(),
        Ok(None) => (StatusCode::NOT_FOUND, "asset not found").into_response(),
        Err(err) => (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
    }
}

async fn health() -> &'static str {
    "ok"
}
