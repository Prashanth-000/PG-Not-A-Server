# pgServer

A hobby project exploring running Rust directly inside PostgreSQL to serve web pages straight from the database—no separate backend service.

## Idea

Instead of:

```text
Browser -> Backend Server -> PostgreSQL
```

We want to explore:

```text
Browser -> PostgreSQL (with a Rust extension serving HTTP)
```

## Status

Just getting started—building step by step to learn Rust and PostgreSQL internals along the way.
