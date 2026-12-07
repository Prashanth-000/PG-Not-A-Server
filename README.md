# PG-Not-A-Server

A PostgreSQL extension (`pg_server`) written in Rust that embeds a generic HTTP runtime directly inside PostgreSQL—serving an entire web application (routing, auth, business logic, HTML templates, CSS, and media) straight from PostgreSQL tables and PL/pgSQL functions with no separate backend service.

## Architecture

Traditional web stack:

```text
Browser ──HTTP──▶ Backend Server ──TCP/SQL──▶ PostgreSQL
```

`PG-Not-A-Server` stack:

```text
Browser ──HTTP──▶ PostgreSQL (Rust catch-all HTTP engine ──SPI──▶ site_code.handle_request)
                                                                       ├── site_code.routes
                                                                       ├── site_code.templates / assets
                                                                       └── site_data.*
```

Rust acts solely as a generic HTTP ↔ PostgreSQL transport layer (one catch-all Axum fallback route + MiniJinja template renderer). All application routing, authentication, business logic, HTML templates, CSS, and user data live inside PostgreSQL.

### Database Schema Split

- **`site_code`** — Website code & logic:
  - `site_code.routes` — Regex route table (`method`, `pattern`, `handler_fn`, `priority`) dispatched dynamically by `site_code.handle_request`.
  - `site_code.templates` — MiniJinja HTML templates (`base.html`, `home.html`, `login.html`, `signup.html`, `post.html`, `profile.html`).
  - `site_code.assets` — Static frontend assets (`style.css`) served via `/assets/*`.
  - PL/pgSQL functions — Auth (`pgcrypto` bcrypt + session tokens), posts, feed queries, media lookup, likes, recursive-CTE nested comments, profiles, and follows.
- **`site_data`** — Application data (UUID primary keys):
  - `users`, `sessions`, `media` (`BYTEA`, ≤5 MB), `posts`, `comments` (self-referencing `parent_comment_id`), `likes`, `follows`.

Both schemas and the entire application are restored idempotently from a single file: [`db/site.sql`](db/site.sql). Updating routes, SQL logic, HTML, or CSS only requires re-running `\i db/site.sql`—no Rust recompile or PostgreSQL restart.

## Features

- Account signup & login by email (`UUID` primary key, case-insensitive unique email & handle, `pgcrypto` password hashing, `HttpOnly` session cookies)
- Text posts, image-only posts, and image-with-caption posts (images stored as `BYTEA` in `site_data.media` and served at `/media/{id}`)
- Global (`All`) and `Following` feeds
- Post likes (toggleable)
- Nested comments (comment-on-comments queried via PostgreSQL `WITH RECURSIVE` CTE)
- User profiles (`/u/{handle}`) with follower/following counts and Follow/Unfollow

## Tech Stack

- **Runtime Extension:** Rust + [`pgrx`](https://github.com/pgcentralfoundation/pgrx) (`0.20.1`)
- **HTTP Transport:** [`axum`](https://github.com/tokio-rs/axum) + [`tokio`](https://tokio.rs/)
- **SSR Renderer:** [`minijinja`](https://docs.rs/minijinja)
- **Application & Database:** PostgreSQL 17+ (`PL/pgSQL`, `pgcrypto`)

## Roadmap

- [x] Core `pgrx` extension scaffold (`pg_server`)
- [x] PostgreSQL Background Worker (`bgworker`) lifecycle integration
- [x] Embedded generic Axum HTTP transport on `127.0.0.1:8080`
- [x] Thread-safe in-process SPI channel bridge (`src/db.rs`)
- [x] Database-stored HTML/CSS (`site_code`), table-driven router (`site_code.routes`), and single restore script (`db/site.sql`)
- [x] Social feed application (`site_data` + `site_code` PL/pgSQL): auth, text & image posts, likes, nested comments, follows, profiles, and feeds

## Prerequisites

- Rust toolchain (`rustc`, `cargo`)
- [`cargo-pgrx`](https://crates.io/crates/cargo-pgrx) `0.20.1` initialized with PostgreSQL 17
- LLVM / `clang`
- **Windows:** Visual Studio Build Tools (MSVC C/C++ workload)

## Quick Start

For full environment installation, `postgresql.conf` details, contributor rules, and troubleshooting, see [DEV.md](DEV.md).

### Windows (PowerShell)

1. Enable preloading in `%USERPROFILE%\.pgrx\data-17\postgresql.conf`:

   ```ini
   shared_preload_libraries = 'pg_server'
   ```

2. Load the 64-bit Visual Studio developer environment:

   ```powershell
   & "C:\Program Files\Microsoft Visual Studio\18\Community\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
   ```

3. Build the extension and start PostgreSQL 17:

   ```powershell
   cargo pgrx run pg17
   ```

4. Inside `psql`, restore the schemas, tables, routes, functions, templates, and CSS:

   ```sql
   \i db/site.sql
   ```

5. *(Optional)* Load the 1,000-user demo dataset with sample `BYTEA` photos:

   ```sql
   \i db/seed_demo.sql
   ```

6. Open **`http://127.0.0.1:8080`** in your browser.

### Docker / Cloud Hosting

A multi-stage [`Dockerfile`](Dockerfile) builds `pg_server.so` against PostgreSQL 17, initializes the database automatically, and exposes only the embedded HTTP port (TCP `5432` is disabled):

```powershell
docker build -t pg-not-a-server .
docker run --rm -p 10000:10000 -e SECURE_COOKIES=false pg-not-a-server
```

Pushes to `main` automatically build and publish `ghcr.io/prashanth-000/pg-not-a-server:latest` via GitHub Actions, which can be deployed directly on container hosts such as Render (with `/health` as the health check path).

## Project Structure

```text
pgServer/
├── Cargo.toml         # Crate, pgrx, Axum, and MiniJinja dependencies
├── Dockerfile         # Multi-stage Linux build & non-root PostgreSQL 17 runtime
├── DEV.md             # Full developer setup, config, and troubleshooting guide
├── pg_server.control  # PostgreSQL extension manifest
├── .github/workflows/
│   └── docker.yml     # CI/CD build and push to GitHub Container Registry
├── docker/
│   └── entrypoint.sh  # First-boot DB initialization & schema restore
├── db/
│   ├── site.sql       # Single idempotent restore script (site_code + site_data)
│   └── seed_demo.sql  # Optional 1,000-user demo dataset with BYTEA photos
└── src/
    ├── lib.rs         # Extension entrypoints (_PG_init) and SQL functions
    ├── worker.rs      # PostgreSQL background worker lifecycle
    ├── db.rs          # Thread-safe SPI channel bridge (dispatch + load_templates)
    ├── templates.rs   # Runtime MiniJinja SSR renderer
    └── http.rs        # Generic catch-all Axum HTTP transport
```
