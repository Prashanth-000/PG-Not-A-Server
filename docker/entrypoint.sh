#!/usr/bin/env bash
set -euo pipefail

export PATH="/usr/lib/postgresql/17/bin:${PATH}"

PGDATA="${PGDATA:-/home/user/pgdata}"
PGRUN="${PGRUN:-/home/user/pgrun}"
PG_SERVER_DB="${PG_SERVER_DB:-pg_server}"
PG_SERVER_ADDR="${PG_SERVER_ADDR:-0.0.0.0:${PORT:-10000}}"
SEED_DEMO="${SEED_DEMO:-true}"
SECURE_COOKIES="${SECURE_COOKIES:-true}"

export PG_SERVER_DB PG_SERVER_ADDR

mkdir -p "${PGRUN}"

if [ ! -f "${PGDATA}/PG_VERSION" ]; then
    initdb -D "${PGDATA}" --encoding=UTF8 --auth=trust --no-instructions

    # Disable TCP 5432; expose only the embedded HTTP port and tune for 512 MB containers.
    cat >> "${PGDATA}/postgresql.conf" <<EOF
listen_addresses = ''
unix_socket_directories = '${PGRUN}'
shared_preload_libraries = 'pg_server'
shared_buffers = 64MB
max_connections = 20
work_mem = 4MB
EOF

    if [ "${SECURE_COOKIES}" = "true" ]; then
        echo "pg_server.secure_cookies = 'on'" >> "${PGDATA}/postgresql.conf"
    fi

    # Boot once without preloading so we can create the database and load schemas first.
    pg_ctl -D "${PGDATA}" -o "-c shared_preload_libraries='' -k ${PGRUN}" -w start

    createdb -h "${PGRUN}" "${PG_SERVER_DB}"
    psql -h "${PGRUN}" -d "${PG_SERVER_DB}" -v ON_ERROR_STOP=1 -c "CREATE EXTENSION IF NOT EXISTS pg_server;"
    psql -h "${PGRUN}" -d "${PG_SERVER_DB}" -v ON_ERROR_STOP=1 -f /app/db/site.sql

    if [ "${SEED_DEMO}" = "true" ] && [ -f /app/db/seed_demo.sql ]; then
        psql -h "${PGRUN}" -d "${PG_SERVER_DB}" -v ON_ERROR_STOP=1 -f /app/db/seed_demo.sql
    fi

    pg_ctl -D "${PGDATA}" -m fast -w stop
fi

exec postgres -D "${PGDATA}"
