mod db;
mod http;
mod templates;
mod worker;

use pgrx::prelude::*;

// Re-export so Windows MSVC exports the symbol from `pg_server.dll`.
pub use worker::pg_server_worker_main;

::pgrx::pg_module_magic!(name, version);

#[allow(non_snake_case)]
#[pg_guard]
pub extern "C-unwind" fn _PG_init() {
    if unsafe { !pg_sys::process_shared_preload_libraries_in_progress } {
        warning!(
            "pg_server must be loaded via shared_preload_libraries to start its background worker"
        );
        return;
    }

    worker::register();
}

#[pg_extern]
fn hello_pg_server() -> &'static str {
    "Hello from Rust inside PostgreSQL!"
}

#[cfg(any(test, feature = "pg_test"))]
#[pg_schema]
mod tests {
    use pgrx::prelude::*;

    #[pg_test]
    fn test_hello_pg_server() {
        assert_eq!(
            "Hello from Rust inside PostgreSQL!",
            crate::hello_pg_server()
        );
    }
}

#[cfg(test)]
pub mod pg_test {
    pub fn setup(_options: Vec<&str>) {}

    #[must_use]
    pub fn postgresql_conf_options() -> Vec<&'static str> {
        vec!["shared_preload_libraries = 'pg_server'"]
    }
}
