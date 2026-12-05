use crate::db::{DbClient, HttpRequest, HttpResponse};
use crate::templates;
use axum::{
    extract::{DefaultBodyLimit, FromRequest, Multipart, Query, Request, State},
    http::{header, HeaderMap, HeaderValue, StatusCode},
    response::{Html, IntoResponse, Redirect, Response},
    Form, Router,
};
use serde_json::{Map, Value};
use std::collections::HashMap;
use std::sync::mpsc;
use std::thread::{self, JoinHandle};
use tokio::net::TcpListener;
use tokio::sync::oneshot;

pub const DEFAULT_ADDR: &str = "127.0.0.1:8080";
const MAX_UPLOAD_BODY_BYTES: usize = 6 * 1024 * 1024;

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

        // All routing is delegated to `site_code.routes` via `site_code.handle_request`.
        let app = Router::new()
            .fallback(handle_request)
            .layer(DefaultBodyLimit::max(MAX_UPLOAD_BODY_BYTES))
            .with_state(db);

        let _ = axum::serve(listener, app)
            .with_graceful_shutdown(async move {
                let _ = shutdown_rx.await;
            })
            .await;
    });
}

fn parse_cookies(headers: &HeaderMap) -> Map<String, Value> {
    let mut map = Map::new();
    let Some(raw) = headers.get(header::COOKIE).and_then(|v| v.to_str().ok()) else {
        return map;
    };
    for part in raw.split(';') {
        if let Some((k, v)) = part.trim().split_once('=') {
            if !k.is_empty() {
                map.insert(k.trim().to_string(), Value::String(v.trim().to_string()));
            }
        }
    }
    map
}

async fn handle_request(
    State(db): State<DbClient>,
    Query(query): Query<HashMap<String, String>>,
    req: Request,
) -> Response {
    let method = req.method().as_str().to_string();
    let path = req.uri().path().to_string();
    let content_type = req
        .headers()
        .get(header::CONTENT_TYPE)
        .and_then(|v| v.to_str().ok())
        .unwrap_or("")
        .to_string();
    let cookies = parse_cookies(req.headers());

    let mut form_map = Map::new();
    let mut file_content_type = String::new();
    let mut file_bytes = Vec::new();

    if content_type.starts_with("multipart/form-data") {
        if let Ok(mut multipart) = Multipart::from_request(req, &db).await {
            while let Ok(Some(field)) = multipart.next_field().await {
                let Some(name) = field.name().map(str::to_string) else {
                    continue;
                };
                if field.file_name().is_some() {
                    let ct = field.content_type().unwrap_or_default().to_string();
                    if let Ok(bytes) = field.bytes().await {
                        if !bytes.is_empty() && file_bytes.is_empty() {
                            file_content_type = ct;
                            file_bytes = bytes.to_vec();
                        }
                    }
                } else if let Ok(text) = field.text().await {
                    form_map.insert(name, Value::String(text));
                }
            }
        }
    } else if content_type.starts_with("application/x-www-form-urlencoded") {
        if let Ok(Form(fields)) = Form::<HashMap<String, String>>::from_request(req, &db).await {
            for (k, v) in fields {
                form_map.insert(k, Value::String(v));
            }
        }
    }

    let db_req = HttpRequest {
        method,
        path,
        query_json: serde_json::to_string(&query).unwrap_or_else(|_| "{}".to_string()),
        cookies_json: serde_json::to_string(&cookies).unwrap_or_else(|_| "{}".to_string()),
        form_json: serde_json::to_string(&form_map).unwrap_or_else(|_| "{}".to_string()),
        file_content_type,
        file_bytes,
    };

    let db_res = match db.dispatch(db_req).await {
        Ok(res) => res,
        Err(err) => {
            return (
                StatusCode::SERVICE_UNAVAILABLE,
                format!("site_code.handle_request failed (did you run \\i db/site.sql?): {err}"),
            )
                .into_response();
        }
    };

    build_response(&db, db_res).await
}

async fn build_response(db: &DbClient, db_res: HttpResponse) -> Response {
    let status = StatusCode::from_u16(db_res.status).unwrap_or(StatusCode::OK);

    let mut res = match db_res.kind.as_str() {
        "template" => {
            let loaded = match db.load_templates().await {
                Ok(t) => t,
                Err(err) => return (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
            };
            let name = db_res.template_name.as_deref().unwrap_or("home.html");
            match templates::render(&loaded, name, db_res.ctx) {
                Ok(html) => (status, Html(html)).into_response(),
                Err(err) => (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
            }
        }
        "redirect" => {
            let target = db_res.location.as_deref().unwrap_or("/");
            Redirect::to(target).into_response()
        }
        "binary" => (status, db_res.body_bytes).into_response(),
        _ => (status, db_res.body_text.unwrap_or_default()).into_response(),
    };

    if let Some(ct) = db_res.content_type {
        if let Ok(val) = HeaderValue::from_str(&ct) {
            res.headers_mut().insert(header::CONTENT_TYPE, val);
        }
    }
    if let Some(cookie) = db_res.set_cookie {
        if let Ok(val) = HeaderValue::from_str(&cookie) {
            res.headers_mut().insert(header::SET_COOKIE, val);
        }
    }
    if let Some(cc) = db_res.cache_control {
        if let Ok(val) = HeaderValue::from_str(&cc) {
            res.headers_mut().insert(header::CACHE_CONTROL, val);
        }
    }

    res
}
