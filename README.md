# PG-Not-A-Server

A PostgreSQL extension written in Rust that embeds an HTTP web server directly inside PostgreSQL—serving web pages straight from the database with no separate backend service.

## Architecture

Traditional web stack:

```text
Browser ──HTTP──▶ Backend Server ──TCP/SQL──▶ PostgreSQL
```

`pg_server` stack:

```text
Browser ──HTTP──▶ PostgreSQL (pg_server Rust extension + Axum + SPI)
```

By running an Axum HTTP server inside a PostgreSQL background worker (`bgworker`) and querying data through PostgreSQL's Server Programming Interface (SPI), `pg_server` eliminates the separate application tier and network round-trips between the web server and database.

## Tech Stack

- **Language:** Rust
- **PostgreSQL Extension Framework:** [`pgrx`](https://github.com/pgcentralfoundation/pgrx) (`0.20.1`)
- **HTTP Server:** [`axum`](https://github.com/tokio-rs/axum) + [`tokio`](https://tokio.rs/)
- **Database:** PostgreSQL 17+

## Roadmap

- [x] Core `pgrx` extension scaffold (`pg_server`) with SQL entrypoint (`hello_pg_server()`)
- [x] PostgreSQL Background Worker (`bgworker`) lifecycle integration
- [x] Embedded Rust HTTP server (Axum) serving HTML responses on `127.0.0.1:8080`
- [ ] In-process SQL execution via SPI
- [ ] Database-backed routing and HTML template rendering

## Prerequisites

- Rust toolchain (`rustc`, `cargo`)
- [`cargo-pgrx`](https://crates.io/crates/cargo-pgrx) `0.20.1` initialized with PostgreSQL 17
- LLVM / `clang`
- **Windows:** Visual Studio Build Tools (MSVC C/C++ workload)

## Quick Start

For full environment installation, `postgresql.conf` details, contributor rules, and troubleshooting, see [DEV.md](DEV.md).

### Windows (PowerShell)

1. Enable preloading in your `pgrx`-managed PostgreSQL configuration (`%USERPROFILE%\.pgrx\data-17\postgresql.conf`):

   ```ini
   shared_preload_libraries = 'pg_server'
   ```

2. Load the 64-bit Visual Studio developer environment so `clang`/`bindgen` can locate MSVC headers:

   ```powershell
   & "C:\Program Files\Microsoft Visual Studio\18\Community\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
   ```

3. Build the extension and start PostgreSQL 17:

   ```powershell
   cargo pgrx run pg17
   ```

4. Open **`http://127.0.0.1:8080`** in your browser (or `/health`).

5. Inside `psql`, you can also verify the extension and worker:

   ```sql
   CREATE EXTENSION IF NOT EXISTS pg_server;
   SELECT hello_pg_server();
   SELECT pid, backend_type, datname FROM pg_stat_activity WHERE backend_type = 'pg_server';
   ```

## Project Structure

```text
pgServer/
├── Cargo.toml         # Crate, pgrx, and Axum dependencies
├── DEV.md             # Full developer setup, config, and troubleshooting guide
├── pg_server.control  # PostgreSQL extension manifest
└── src/
    ├── lib.rs         # Extension entrypoints (_PG_init) and SQL functions
    ├── worker.rs      # PostgreSQL background worker lifecycle
    └── http.rs        # Embedded Axum HTTP server and routes
```
