# syntax=docker/dockerfile:1

FROM rust:1-bookworm AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    build-essential \
    clang \
    libclang-dev \
    pkg-config \
    libssl-dev \
    && install -d /usr/share/postgresql-common/pgdg \
    && curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc \
       -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc \
    && echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" \
       > /etc/apt/sources.list.d/pgdg.list \
    && apt-get update && apt-get install -y --no-install-recommends \
       postgresql-17 \
       postgresql-server-dev-17 \
    && rm -rf /var/lib/apt/lists/*

RUN cargo install --locked cargo-pgrx --version 0.20.1 \
    && cargo pgrx init --pg17 /usr/lib/postgresql/17/bin/pg_config

WORKDIR /build
COPY Cargo.toml Cargo.lock pg_server.control ./
COPY src ./src

RUN cargo pgrx package \
    --pg-config /usr/lib/postgresql/17/bin/pg_config \
    --out-dir /out \
    --no-default-features \
    --features pg17

# Minimal runtime image (non-root UID 1000 for Hugging Face Spaces compatibility)
FROM debian:bookworm-slim AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    locales \
    && sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && locale-gen \
    && install -d /usr/share/postgresql-common/pgdg \
    && curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc \
       -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc \
    && echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" \
       > /etc/apt/sources.list.d/pgdg.list \
    && apt-get update && apt-get install -y --no-install-recommends \
       postgresql-17 \
    && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    PORT=10000 \
    PG_SERVER_DB=pg_server \
    SEED_DEMO=true \
    SECURE_COOKIES=true

COPY --from=builder /out/ /

WORKDIR /app
COPY db ./db
COPY docker/entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh \
    && useradd -m -u 1000 user \
    && mkdir -p /home/user/pgdata /home/user/pgrun \
    && chown -R 1000:1000 /home/user /app

USER 1000
EXPOSE 10000

ENTRYPOINT ["/app/entrypoint.sh"]
