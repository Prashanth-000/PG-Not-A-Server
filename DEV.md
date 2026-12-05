# Developer Setup Guide

Complete local setup, PostgreSQL configuration, daily workflow, and troubleshooting guide for developing `pg_server`.

---

## 1. Prerequisites

### Windows (Primary Dev Setup)

1. **Rust toolchain** (`rustc`, `cargo`)
   Install via [rustup](https://rustup.rs/) using the `x86_64-pc-windows-msvc` target.

2. **Visual Studio / Build Tools (C++ workload)**
   Install Visual Studio (or Visual Studio Build Tools) with **Desktop development with C++** (MSVC compiler + Windows 10/11 SDK headers such as `crtdefs.h`).

3. **LLVM / Clang**
   Required by `bindgen` to parse PostgreSQL C headers (`postgres.h`).
   ```powershell
   winget install LLVM.LLVM
   ```
   Verify `clang --version` works in a new terminal.

4. **`cargo-pgrx` (exact version match)**
   The CLI version **must** match the `pgrx` version pinned in `Cargo.toml` (`=0.20.1`):
   ```powershell
   cargo install --locked cargo-pgrx --version 0.20.1
   ```

### Linux / macOS

Install standard C build tools (`build-essential` / Xcode CLT), `libclang`, `pkg-config`, and `cargo-pgrx 0.20.1` as above. No `Launch-VsDevShell.ps1` step is needed.

---

## 2. Initialize `pgrx`

Initialize a `pgrx`-managed PostgreSQL 17 instance:

```powershell
cargo pgrx init --pg17 download
```

Verify managed instances:

```powershell
cargo pgrx status
# Expected: Postgres v17 is stopped (or running)
```

### Important `pgrx` Paths (Windows)

| Path | Purpose |
| --- | --- |
| `%USERPROFILE%\.pgrx\config.toml` | Registered PostgreSQL versions & ports |
| `%USERPROFILE%\.pgrx\17.x\` | Managed PostgreSQL 17 binaries & C headers |
| `%USERPROFILE%\.pgrx\data-17\postgresql.conf` | PostgreSQL server configuration |
| `%USERPROFILE%\.pgrx\17.log` | PostgreSQL & `pg_server` worker logs |

---

## 3. First Boot & PostgreSQL Config Edit

Because the background worker connects to the `pg_server` database and must be registered at PostgreSQL startup, follow this order on a **brand-new** cluster:

1. **Load the Visual Studio 64-bit environment** (required in every new PowerShell window on Windows):
   ```powershell
   & "C:\Program Files\Microsoft Visual Studio\18\Community\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
   ```
   *(Adjust the Visual Studio version/edition path if you use VS 2022 or Build Tools.)*

2. **Initial run (creates the `pg_server` database automatically):**
   ```powershell
   cargo pgrx run pg17
   ```
   Exit `psql` with `\q`.

3. **Enable preloading in `%USERPROFILE%\.pgrx\data-17\postgresql.conf`:**
   Open `postgresql.conf` and add (or uncomment) at the bottom:
   ```ini
   shared_preload_libraries = 'pg_server'
   ```
   **Why this is required:** PostgreSQL normally loads extension `.dll`/`.so` files lazily on first SQL call. `shared_preload_libraries` forces PostgreSQL to load `pg_server` at server boot and invoke `_PG_init()`, which is the only phase where PostgreSQL allows registering startup background workers.

4. **Restart with `pgrx`:**
   ```powershell
   cargo pgrx run pg17
   ```

5. **Restore the database schemas, routes, functions, and UI (`db/site.sql`):**
   Inside the `psql` session opened by `cargo pgrx run pg17`:
   ```sql
   \i db/site.sql
   ```
   This enables `pgcrypto`, creates `site_code` and `site_data`, and loads all routes, PL/pgSQL handlers, templates, and CSS. Because it is idempotent, re-running `\i db/site.sql` deploys new routes, logic, or UI changes live without recompiling Rust or restarting PostgreSQL.

---

## 4. Verification Checklist

### In Browser
- `http://127.0.0.1:8080/` — Main feed (`All` / `Following`)
- `http://127.0.0.1:8080/signup` & `/login` — Account signup & login
- `http://127.0.0.1:8080/assets/style.css` — CSS served from `site_code.assets`
- `http://127.0.0.1:8080/health` — returns `ok`

### In `psql`
```sql
SELECT method, pattern, handler_fn FROM site_code.routes ORDER BY priority, pattern;
SELECT pid, backend_type, datname FROM pg_stat_activity WHERE backend_type = 'pg_server';
```

### Live PostgreSQL Logs
```powershell
Get-Content "$env:USERPROFILE\.pgrx\17.log" -Tail 50 -Wait
```
Look for:
```text
LOG:  pg_server listening on http://127.0.0.1:8080 (db: 'pg_server')
```

---

## 5. Daily Dev Commands

| Action | Command |
| --- | --- |
| Build, install, restart PG 17, open `psql` | `cargo pgrx run pg17` |
| Run Rust / `#[pg_test]` suite | `cargo pgrx test pg17` |
| Stop managed PG 17 instance | `cargo pgrx stop pg17` |
| Check PG status | `cargo pgrx status` |
| Restore / sync website UI & schemas (`psql`) | `\i db/site.sql` |
| Export only `site_code` schema | `pg_dump -d pg_server -n site_code > site_code_backup.sql` |
| Fast syntax/type check (in VS DevShell) | `cargo check` |

---

## 6. Architecture Rules for Contributors

1. **PostgreSQL internals are NOT thread-safe:**
   Never call `pgrx` APIs (`log!`, `warning!`, `Spi`, `pg_sys`) from the Axum/Tokio thread. Communicate back to the background worker's main thread over channels.
2. **DLL symbol exports on Windows MSVC:**
   Any C entrypoint invoked by PostgreSQL (`pg_server_worker_main`) must have `#[pg_guard]`, `#[unsafe(no_mangle)]`, `pub extern "C-unwind"`, and be re-exported (`pub use`) at the crate root in `src/lib.rs`.
3. **Panic safety:**
   Keep `panic = "unwind"` in `Cargo.toml` and `#[pg_guard]` on all C entrypoints so Rust panics convert into PostgreSQL errors instead of crashing the cluster.
4. **Clean shutdown:**
   Use `BackgroundWorker::wait_latch(...)` (never `std::thread::sleep`) on the worker's main thread so `SIGTERM` triggers immediate graceful shutdown of the HTTP server.
5. **Keep Rust generic:**
   Do not add application routes, SQL queries, or HTML/CSS in Rust. Register new routes in `site_code.routes` with matching PL/pgSQL handlers, templates, and assets inside `db/site.sql`.

---

## 7. Troubleshooting

### `site_code.handle_request failed` (`503 Service Unavailable`)
**Cause:** `db/site.sql` has not been loaded into the `pg_server` database yet.
**Fix:** Run `\i db/site.sql` inside `psql` (no restart needed) and refresh the browser.

### Slow rebuilds (`pgrx-pg-sys` recompiling on every run)
**Cause:** `rust-analyzer` (running outside VS DevShell) and `cargo pgrx run` share `target/` with different environment variables, invalidating the compiled PostgreSQL bindings cache.
**Fix:** `.vscode/settings.json` sets `"rust-analyzer.cargo.targetDir": true` to isolate `rust-analyzer` into `target/rust-analyzer`. Keep running `cargo pgrx run pg17` from the same VS DevShell terminal so incremental builds stay around ~2–4 seconds.

### `fatal error: 'crtdefs.h' file not found`
**Cause:** `clang.exe` ran in a plain PowerShell without MSVC `INCLUDE` paths.
**Fix:** Run `Launch-VsDevShell.ps1` (Section 3, step 1) in the same terminal before running `cargo pgrx run pg17`.

### `Postgres 'pg18' is not managed by pgrx`
**Cause:** `cargo pgrx run` only launches instances managed by `pgrx` (not external system PostgreSQL installs).
**Fix:** Run `cargo pgrx status` to see which version is managed (e.g. `pg17`) and pass that version to `cargo pgrx run pg17`.

### `WARNING: pg_server must be loaded via shared_preload_libraries`
**Cause:** `shared_preload_libraries = 'pg_server'` is missing from `data-17\postgresql.conf`.
**Fix:** Add it to `postgresql.conf` and restart PostgreSQL with `cargo pgrx run pg17`.

### `pg_server failed to start HTTP server: failed to bind 127.0.0.1:8080`
**Cause:** Another process is already listening on port `8080`.
**Fix:** Stop the conflicting process (check with `netstat -ano | findstr :8080`) and restart PG 17.

### Worker exits immediately on a fresh DB with `database "pg_server" does not exist`
**Cause:** `shared_preload_libraries` was enabled before the `pg_server` database existed.
**Fix:** Connect to `postgres` and run `CREATE DATABASE pg_server;`, then restart PG 17 (`cargo pgrx run pg17`).
