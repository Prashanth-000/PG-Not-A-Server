use crate::db::DbClient;
use crate::templates;
use axum::{
    extract::{Path, State},
    http::{header, HeaderMap, HeaderValue, StatusCode},
    response::{Html, IntoResponse, Redirect, Response},
    routing::{get, post},
    Form, Router,
};
use minijinja::context;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::sync::mpsc;
use std::thread::{self, JoinHandle};
use tokio::net::TcpListener;
use tokio::sync::oneshot;

pub const DEFAULT_ADDR: &str = "127.0.0.1:8080";
const SESSION_COOKIE: &str = "pg_session";
const SESSION_MAX_AGE_SECS: u64 = 60 * 60 * 24 * 7;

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
            .route("/signup", get(signup_page).post(signup_submit))
            .route("/login", get(login_page).post(login_submit))
            .route("/logout", post(logout_submit))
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

fn read_session_cookie(headers: &HeaderMap) -> Option<String> {
    let raw = headers.get(header::COOKIE)?.to_str().ok()?;
    let prefix = format!("{SESSION_COOKIE}=");
    for part in raw.split(';') {
        if let Some(val) = part.trim().strip_prefix(&prefix) {
            if !val.is_empty() {
                return Some(val.to_string());
            }
        }
    }
    None
}

async fn current_user(db: &DbClient, headers: &HeaderMap) -> Value {
    let Some(token) = read_session_cookie(headers) else {
        return Value::Null;
    };
    db.call_json_read("SELECT site_code.auth_current_user($1)::text", vec![token])
        .await
        .unwrap_or(Value::Null)
}

async fn render_page<S: Serialize>(db: &DbClient, name: &str, ctx: S) -> Response {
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

    match templates::render(&loaded, name, ctx) {
        Ok(html) => Html(html).into_response(),
        Err(err) => (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
    }
}

fn redirect_with_cookie(location: &str, cookie: &str) -> Response {
    let mut res = Redirect::to(location).into_response();
    if let Ok(val) = HeaderValue::from_str(cookie) {
        res.headers_mut().insert(header::SET_COOKIE, val);
    }
    res
}

async fn index(State(db): State<DbClient>, headers: HeaderMap) -> Response {
    let user = current_user(&db, &headers).await;
    let info = match db.server_info().await {
        Ok(info) => info,
        Err(err) => {
            return (StatusCode::INTERNAL_SERVER_ERROR, format!("SPI error: {err}")).into_response();
        }
    };

    render_page(
        &db,
        "home.html",
        context! { current_user => user, info => info },
    )
    .await
}

#[derive(Deserialize)]
struct SignupForm {
    email: String,
    handle: String,
    display_name: String,
    password: String,
}

async fn signup_page(State(db): State<DbClient>, headers: HeaderMap) -> Response {
    if !current_user(&db, &headers).await.is_null() {
        return Redirect::to("/").into_response();
    }
    render_page(&db, "signup.html", context! { current_user => Value::Null }).await
}

async fn signup_submit(State(db): State<DbClient>, Form(form): Form<SignupForm>) -> Response {
    let res = match db
        .call_json_write(
            "SELECT site_code.auth_signup($1, $2, $3, $4)::text",
            vec![
                form.email.clone(),
                form.handle.clone(),
                form.display_name.clone(),
                form.password,
            ],
        )
        .await
    {
        Ok(v) => v,
        Err(err) => return (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
    };

    if res.get("ok").and_then(Value::as_bool) == Some(true) {
        if let Some(token) = res.get("token").and_then(Value::as_str) {
            let cookie = format!(
                "{SESSION_COOKIE}={token}; Path=/; HttpOnly; SameSite=Lax; Max-Age={SESSION_MAX_AGE_SECS}"
            );
            return redirect_with_cookie("/", &cookie);
        }
    }

    let error = res
        .get("error")
        .and_then(Value::as_str)
        .unwrap_or("Signup failed.");

    render_page(
        &db,
        "signup.html",
        context! {
            current_user => Value::Null,
            error => error,
            email => form.email,
            handle => form.handle,
            display_name => form.display_name,
        },
    )
    .await
}

#[derive(Deserialize)]
struct LoginForm {
    email: String,
    password: String,
}

async fn login_page(State(db): State<DbClient>, headers: HeaderMap) -> Response {
    if !current_user(&db, &headers).await.is_null() {
        return Redirect::to("/").into_response();
    }
    render_page(&db, "login.html", context! { current_user => Value::Null }).await
}

async fn login_submit(State(db): State<DbClient>, Form(form): Form<LoginForm>) -> Response {
    let res = match db
        .call_json_write(
            "SELECT site_code.auth_login($1, $2)::text",
            vec![form.email.clone(), form.password],
        )
        .await
    {
        Ok(v) => v,
        Err(err) => return (StatusCode::INTERNAL_SERVER_ERROR, err).into_response(),
    };

    if res.get("ok").and_then(Value::as_bool) == Some(true) {
        if let Some(token) = res.get("token").and_then(Value::as_str) {
            let cookie = format!(
                "{SESSION_COOKIE}={token}; Path=/; HttpOnly; SameSite=Lax; Max-Age={SESSION_MAX_AGE_SECS}"
            );
            return redirect_with_cookie("/", &cookie);
        }
    }

    let error = res
        .get("error")
        .and_then(Value::as_str)
        .unwrap_or("Invalid email or password.");

    render_page(
        &db,
        "login.html",
        context! {
            current_user => Value::Null,
            error => error,
            email => form.email,
        },
    )
    .await
}

async fn logout_submit(State(db): State<DbClient>, headers: HeaderMap) -> Response {
    if let Some(token) = read_session_cookie(&headers) {
        let _ = db
            .call_json_write("SELECT site_code.auth_logout($1)::text", vec![token])
            .await;
    }
    let clear = format!("{SESSION_COOKIE}=; Path=/; HttpOnly; SameSite=Lax; Max-Age=0");
    redirect_with_cookie("/login", &clear)
}

async fn serve_asset(State(db): State<DbClient>, Path(path): Path<String>) -> impl IntoResponse {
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
