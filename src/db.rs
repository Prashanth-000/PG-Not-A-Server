use pgrx::bgworkers::BackgroundWorker;
use pgrx::prelude::*;
use pgrx::spi::SpiHeapTupleData;
use serde::Serialize;
use serde_json::Value;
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

fn col_str(row: &SpiHeapTupleData<'_>, ordinal: usize) -> Result<String, String> {
    row.get_datum_by_ordinal(ordinal)
        .map_err(|err| err.to_string())?
        .value::<String>()
        .map_err(|err| err.to_string())
        .map(|opt| opt.unwrap_or_default())
}

fn col_opt_str(row: &SpiHeapTupleData<'_>, ordinal: usize) -> Result<Option<String>, String> {
    row.get_datum_by_ordinal(ordinal)
        .map_err(|err| err.to_string())?
        .value::<String>()
        .map_err(|err| err.to_string())
}

fn col_i64(row: &SpiHeapTupleData<'_>, ordinal: usize) -> Result<i64, String> {
    row.get_datum_by_ordinal(ordinal)
        .map_err(|err| err.to_string())?
        .value::<i64>()
        .map_err(|err| err.to_string())
        .map(|opt| opt.unwrap_or(0))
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

                Ok(ServerInfo {
                    database: col_str(&row, 1)?,
                    version: col_str(&row, 2)?,
                    now: col_str(&row, 3)?,
                    active_connections: col_i64(&row, 4)?,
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
                    out.push((col_str(&row, 1)?, col_str(&row, 2)?));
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

                let mut content_type = col_str(&row, 1)?;
                if content_type.is_empty() {
                    content_type = "application/octet-stream".to_string();
                }

                Ok(Some(Asset {
                    content_type,
                    body: col_str(&row, 2)?,
                }))
            })
        })
        .await
    }

    /// Invokes a read-only PostgreSQL function returning JSON/JSONB cast to text.
    pub async fn call_json_read(
        &self,
        sql: &'static str,
        args: Vec<String>,
    ) -> Result<Value, String> {
        self.execute(move || {
            Spi::connect(|client| {
                let datums: Vec<_> = args.iter().map(|s| s.as_str().into()).collect();
                let mut rows = client
                    .select(sql, Some(1), &datums)
                    .map_err(|err| err.to_string())?;

                let Some(row) = rows.next() else {
                    return Ok(Value::Null);
                };
                let Some(raw) = col_opt_str(&row, 1)? else {
                    return Ok(Value::Null);
                };
                serde_json::from_str(&raw).map_err(|err| err.to_string())
            })
        })
        .await
    }

    /// Invokes a mutating PostgreSQL function (INSERT/UPDATE/DELETE) returning JSON/JSONB cast to text.
    pub async fn call_json_write(
        &self,
        sql: &'static str,
        args: Vec<String>,
    ) -> Result<Value, String> {
        self.execute(move || {
            Spi::connect_mut(|client| {
                let datums: Vec<_> = args.iter().map(|s| s.as_str().into()).collect();
                let mut rows = client
                    .update(sql, Some(1), &datums)
                    .map_err(|err| err.to_string())?;

                let Some(row) = rows.next() else {
                    return Ok(Value::Null);
                };
                let Some(raw) = col_opt_str(&row, 1)? else {
                    return Ok(Value::Null);
                };
                serde_json::from_str(&raw).map_err(|err| err.to_string())
            })
        })
        .await
    }
}
