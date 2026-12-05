use crate::db::{self, DbClient};
use crate::http::{self, HttpServer};
use pgrx::bgworkers::*;
use pgrx::prelude::*;
use std::time::Duration;

const WORKER_DB: &str = "pg_server";
const POLL_INTERVAL: Duration = Duration::from_millis(10);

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
    BackgroundWorker::connect_worker_to_spi(Some(WORKER_DB), None);

    let (db_client, mut db_worker) = db::channel();

    // Never call Postgres/pgrx APIs from the HTTP thread; report startup errors back here.
    let server = match start_http(db_client) {
        Ok(server) => {
            log!(
                "pg_server listening on http://{} (db: '{}')",
                http::DEFAULT_ADDR,
                WORKER_DB
            );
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

fn start_http(db: DbClient) -> Result<HttpServer, String> {
    HttpServer::start(http::DEFAULT_ADDR, db)
}
