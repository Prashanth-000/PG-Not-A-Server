use crate::http::{self, HttpServer};
use pgrx::bgworkers::*;
use pgrx::prelude::*;
use std::time::Duration;

const WORKER_DB: &str = "pg_server";
const LATCH_TIMEOUT: Duration = Duration::from_secs(10);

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

    // Never call Postgres/pgrx APIs from the HTTP thread; report startup errors back here.
    let server = match HttpServer::start(http::DEFAULT_ADDR) {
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
    while BackgroundWorker::wait_latch(Some(LATCH_TIMEOUT)) {
        if BackgroundWorker::sighup_received() {
            log!("pg_server worker received SIGHUP");
        }
    }

    log!("pg_server shutting down HTTP server");
    server.stop();
}
