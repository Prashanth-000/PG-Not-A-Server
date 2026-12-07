use crate::db::{self, DbClient};
use crate::http::{self, HttpServer};
use pgrx::bgworkers::*;
use pgrx::prelude::*;
use std::time::Duration;

const DEFAULT_WORKER_DB: &str = "pg_server";
const POLL_INTERVAL: Duration = Duration::from_millis(10);

fn worker_db() -> String {
    std::env::var("PG_SERVER_DB").unwrap_or_else(|_| DEFAULT_WORKER_DB.to_string())
}

fn listen_addr() -> String {
    if let Ok(addr) = std::env::var("PG_SERVER_ADDR") {
        if !addr.trim().is_empty() {
            return addr;
        }
    }
    if let Ok(port) = std::env::var("PORT") {
        if !port.trim().is_empty() {
            return format!("0.0.0.0:{}", port.trim());
        }
    }
    http::DEFAULT_ADDR.to_string()
}

pub fn register() {
    BackgroundWorkerBuilder::new("pg_server")
        .set_function("pg_server_worker_main")
        .set_library("pg_server")
        .enable_spi_access()
        .load();
}

#[pg_guard]
#[unsafe(no_mangle)]
pub extern "C-unwind" fn pg_server_worker_main(_arg: pg_sys::Datum) {
    BackgroundWorker::attach_signal_handlers(SignalWakeFlags::SIGHUP | SignalWakeFlags::SIGTERM);

    let db_name = worker_db();
    let addr = listen_addr();
    BackgroundWorker::connect_worker_to_spi(Some(&db_name), None);

    let (db_client, mut db_worker) = db::channel();

    // Never call Postgres/pgrx APIs from the HTTP thread; report startup errors back here.
    let server = match start_http(&addr, db_client) {
        Ok(server) => {
            log!("pg_server listening on http://{} (db: '{}')", addr, db_name);
            server
        }
        Err(err) => {
            warning!("pg_server failed to start HTTP server: {err}");
            return;
        }
    };

    // Returns `false` on SIGTERM for clean shutdown.
    while BackgroundWorker::wait_latch(Some(POLL_INTERVAL)) {
        if BackgroundWorker::sighup_received() {
            log!("pg_server worker received SIGHUP");
        }
        db_worker.process_pending();
    }

    log!("pg_server shutting down HTTP server");
    server.stop();
}

fn start_http(addr: &str, db: DbClient) -> Result<HttpServer, String> {
    HttpServer::start(addr, db)
}
