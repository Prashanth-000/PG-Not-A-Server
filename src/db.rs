use pgrx::bgworkers::BackgroundWorker;
use pgrx::prelude::*;
use serde::Serialize;
use std::panic::AssertUnwindSafe;
use tokio::sync::{mpsc, oneshot};

type DbJob = Box<dyn FnOnce() + Send + 'static>;

#[derive(Debug, Clone, Serialize)]
pub struct ServerInfo {
    pub database: String,
    pub version: String,
    pub now: String,
    pub active_connections: i64,
}

#[derive(Debug, Clone)]
pub struct Asset {
    pub content_type: String,
    pub body: String,
}

#[derive(Clone)]
pub struct DbClient {
    tx: mpsc::UnboundedSender<DbJob>,
}

pub struct DbWorker {
    rx: mpsc::UnboundedReceiver<DbJob>,
}

pub fn channel() -> (DbClient, DbWorker) {
    let (tx, rx) = mpsc::unbounded_channel();
    (DbClient { tx }, DbWorker { rx })
}

impl DbWorker {
    /// Drains queued DB jobs on PostgreSQL's main thread (the only thread allowed to call SPI).
    pub fn process_pending(&mut self) {
        while let Ok(job) = self.rx.try_recv() {
            let job = AssertUnwindSafe(job);
            // Move the whole AssertUnwindSafe wrapper into the closure (avoid Rust 2021 field capture).
            BackgroundWorker::transaction(move || {
                let job = job;
                (job.0)();
            });
        }
    }
}

impl DbClient {
    async fn execute<F, T>(&self, f: F) -> Result<T, String>
    where
        F: FnOnce() -> Result<T, String> + Send + 'static,
        T: Send + 'static,
    {
        let (reply_tx, reply_rx) = oneshot::channel();
        let job: DbJob = Box::new(move || {
            let _ = reply_tx.send(f());
        });

        self.tx
            .send(job)
            .map_err(|_| "database worker channel closed".to_string())?;

        reply_rx
            .await
            .map_err(|_| "database worker dropped reply".to_string())?
    }

    pub async fn server_info(&self) -> Result<ServerInfo, String> {
        self.execute(|| {
            Spi::connect(|client| {
                let mut rows = client
                    .select(
                        "SELECT
                            current_database()::text,
                            version(),
                            now()::text,
                            (SELECT count(*)::bigint FROM pg_stat_activity)",
                        None,
                        &[],
                    )
                    .map_err(|err| err.to_string())?;

                let row = rows
                    .next()
                    .ok_or_else(|| "no server info row returned".to_string())?;

                let database = row
                    .get_datum_by_ordinal(1)
                    .map_err(|err| err.to_string())?
                    .value::<String>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or_default();
                let version = row
                    .get_datum_by_ordinal(2)
                    .map_err(|err| err.to_string())?
                    .value::<String>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or_default();
                let now = row
                    .get_datum_by_ordinal(3)
                    .map_err(|err| err.to_string())?
                    .value::<String>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or_default();
                let active_connections = row
                    .get_datum_by_ordinal(4)
                    .map_err(|err| err.to_string())?
                    .value::<i64>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or(0);

                Ok(ServerInfo {
                    database,
                    version,
                    now,
                    active_connections,
                })
            })
        })
        .await
    }

    pub async fn load_templates(&self) -> Result<Vec<(String, String)>, String> {
        self.execute(|| {
            Spi::connect(|client| {
                let rows = client
                    .select("SELECT name, body FROM site_code.templates", None, &[])
                    .map_err(|err| err.to_string())?;

                let mut out = Vec::new();
                for row in rows {
                    let name = row
                        .get_datum_by_ordinal(1)
                        .map_err(|err| err.to_string())?
                        .value::<String>()
                        .map_err(|err| err.to_string())?
                        .unwrap_or_default();
                    let body = row
                        .get_datum_by_ordinal(2)
                        .map_err(|err| err.to_string())?
                        .value::<String>()
                        .map_err(|err| err.to_string())?
                        .unwrap_or_default();
                    out.push((name, body));
                }
                Ok(out)
            })
        })
        .await
    }

    pub async fn get_asset(&self, path: String) -> Result<Option<Asset>, String> {
        self.execute(move || {
            Spi::connect(|client| {
                let mut rows = client
                    .select(
                        "SELECT content_type, body FROM site_code.assets WHERE path = $1",
                        Some(1),
                        &[path.into()],
                    )
                    .map_err(|err| err.to_string())?;

                let Some(row) = rows.next() else {
                    return Ok(None);
                };

                let content_type = row
                    .get_datum_by_ordinal(1)
                    .map_err(|err| err.to_string())?
                    .value::<String>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or_else(|| "application/octet-stream".to_string());
                let body = row
                    .get_datum_by_ordinal(2)
                    .map_err(|err| err.to_string())?
                    .value::<String>()
                    .map_err(|err| err.to_string())?
                    .unwrap_or_default();

                Ok(Some(Asset { content_type, body }))
            })
        })
        .await
    }
}
