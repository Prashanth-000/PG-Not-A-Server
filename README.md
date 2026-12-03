# pgServer (`pg_server`)

A PostgreSQL extension written in Rust that embeds an HTTP web server directly inside PostgreSQL—serving web pages straight from the database with no separate backend service.

## Architecture

Traditional web stack:

```text
Browser ──HTTP──▶ Backend Server ──TCP/SQL──▶ PostgreSQL
```

`pg_server` stack:

```text
Browser ──HTTP──▶ PostgreSQL (pg_server Rust extension + SPI)
```

By running inside a PostgreSQL background worker (`bgworker`) and querying data through PostgreSQL's Server Programming Interface (SPI), `pg_server` eliminates the separate application tier and network round-trips between the web server and database.

## Tech Stack

- **Language:** Rust
- **PostgreSQL Extension Framework:** [`pgrx`](https://github.com/pgcentralfoundation/pgrx) (`0.20.1`)
- **Database:** PostgreSQL 17+

## Roadmap

- [x] Core `pgrx` extension scaffold (`pg_server`) with SQL entrypoint (`hello_pg_server()`)
- [ ] PostgreSQL Background Worker (`bgworker`) lifecycle integration
- [ ] Embedded Rust HTTP server serving HTML responses
- [ ] In-process SQL execution via SPI
- [ ] Database-backed routing and HTML template rendering

## Prerequisites

- Rust toolchain (`rustc`, `cargo`)
- [`cargo-pgrx`](https://crates.io/crates/cargo-pgrx) `0.20.1` initialized with PostgreSQL 17
- LLVM / `clang`
- **Windows:** Visual Studio Build Tools (MSVC C/C++ workload)

## Quick Start

### Windows (PowerShell)

1. Load the 64-bit Visual Studio developer environment so `clang`/`bindgen` can locate MSVC headers:

   ```powershell
   & "C:\Program Files\Microsoft Visual Studio\18\Community\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
   ```

2. Build the extension and start a `pgrx`-managed PostgreSQL 17 instance:

   ```powershell
   cargo pgrx run pg17
   ```

3. Inside `psql`, enable the extension and verify it:

   ```sql
   CREATE EXTENSION pg_server;
   SELECT hello_pg_server();
   ```

## Project Structure

```text
pgServer/
├── Cargo.toml         # Crate & pgrx extension configuration
├── pg_server.control  # PostgreSQL extension manifest
└── src/
    └── lib.rs         # Extension entrypoints and SQL functions
```
