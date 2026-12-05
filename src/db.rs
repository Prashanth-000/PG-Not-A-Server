use pgrx::bgworkers::BackgroundWorker;
use pgrx::prelude::*;
use pgrx::spi::SpiHeapTupleData;
use serde_json::Value;
use std::panic::AssertUnwindSafe;
use tokio::sync::{mpsc, oneshot};

type DbJob = Box<dyn FnOnce() + Send + 'static>;

#[derive(Debug, Clone)]
pub struct HttpRequest {
    pub method: String,
    pub path: String,
    pub query_json: String,
    pub cookies_json: String,
    pub form_json: String,
    pub file_content_type: String,
    pub file_bytes: Vec<u8>,
}

#[derive(Debug, Clone)]
pub struct HttpResponse {
    pub kind: String,
    pub status: u16,
    pub content_type: Option<String>,
    pub location: Option<String>,
    pub set_cookie: Option<String>,
    pub cache_control: Option<String>,
    pub template_name: Option<String>,
    pub ctx: Value,
    pub body_text: Option<String>,
    pub body_bytes: Vec<u8>,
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

fn col_i32(row: &SpiHeapTupleData<'_>, ordinal: usize) -> Result<i32, String> {
    row.get_datum_by_ordinal(ordinal)
        .map_err(|err| err.to_string())?
        .value::<i32>()
        .map_err(|err| err.to_string())
        .map(|opt| opt.unwrap_or(200))
}

fn col_bytes(row: &SpiHeapTupleData<'_>, ordinal: usize) -> Result<Vec<u8>, String> {
    row.get_datum_by_ordinal(ordinal)
        .map_err(|err| err.to_string())?
        .value::<Vec<u8>>()
        .map_err(|err| err.to_string())
        .map(|opt| opt.unwrap_or_default())
}

fn parse_response_row(row: &SpiHeapTupleData<'_>) -> Result<HttpResponse, String> {
    let status = u16::try_from(col_i32(row, 2)?).unwrap_or(200);
    let ctx = match col_opt_str(row, 8)? {
        Some(raw) => serde_json::from_str(&raw).map_err(|err| err.to_string())?,
        None => Value::Null,
    };

    Ok(HttpResponse {
        kind: col_str(row, 1)?,
        status,
        content_type: col_opt_str(row, 3)?,
        location: col_opt_str(row, 4)?,
        set_cookie: col_opt_str(row, 5)?,
        cache_control: col_opt_str(row, 6)?,
        template_name: col_opt_str(row, 7)?,
        ctx,
        body_text: col_opt_str(row, 9)?,
        body_bytes: col_bytes(row, 10)?,
    })
}

const DISPATCH_SQL: &str = "SELECT
    kind, status, content_type, location, set_cookie,
    cache_control, template_name, ctx::text, body_text, body_bytes
FROM site_code.handle_request($1, $2, $3, $4, $5, $6, $7)";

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

    pub async fn dispatch(&self, req: HttpRequest) -> Result<HttpResponse, String> {
        self.execute(move || {
            Spi::connect_mut(|client| {
                let mut rows = client
                    .update(
                        DISPATCH_SQL,
                        Some(1),
                        &[
                            req.method.into(),
                            req.path.into(),
                            req.query_json.into(),
                            req.cookies_json.into(),
                            req.form_json.into(),
                            req.file_content_type.into(),
                            req.file_bytes.into(),
                        ],
                    )
                    .map_err(|err| err.to_string())?;

                let row = rows
                    .next()
                    .ok_or_else(|| "site_code.handle_request returned no row".to_string())?;
                parse_response_row(&row)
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
}
