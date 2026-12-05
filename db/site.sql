
CREATE SCHEMA IF NOT EXISTS site_code;
CREATE SCHEMA IF NOT EXISTS site_data;

CREATE TABLE IF NOT EXISTS site_code.templates (
    name TEXT PRIMARY KEY,
    body TEXT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS site_code.assets (
    path TEXT PRIMARY KEY,
    content_type TEXT NOT NULL,
    body TEXT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO site_code.assets (path, content_type, body) VALUES (
    'style.css',
    'text/css; charset=utf-8',
    $css$
:root {
  --bg: #0f1419;
  --surface: #161d26;
  --border: #26313d;
  --text: #e7e9ea;
  --muted: #8b98a5;
  --accent: #1d9bf0;
}

* { box-sizing: border-box; }

body {
  margin: 0;
  background: var(--bg);
  color: var(--text);
  font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  line-height: 1.5;
}

a { color: var(--accent); text-decoration: none; }
a:hover { text-decoration: underline; }

.topbar {
  border-bottom: 1px solid var(--border);
  background: rgba(15, 20, 25, 0.9);
  position: sticky;
  top: 0;
  backdrop-filter: blur(8px);
}

.topbar-inner {
  max-width: 680px;
  margin: 0 auto;
  padding: 0.9rem 1rem;
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.brand {
  font-weight: 700;
  font-size: 1.1rem;
  color: var(--text);
}

.badge {
  font-size: 0.78rem;
  color: var(--muted);
  border: 1px solid var(--border);
  padding: 0.15rem 0.55rem;
  border-radius: 999px;
}

.container {
  max-width: 680px;
  margin: 1.5rem auto;
  padding: 0 1rem;
}

.card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 12px;
  padding: 1.25rem;
  margin-bottom: 1rem;
}

.card h1, .card h2 {
  margin-top: 0;
  font-size: 1.25rem;
}

.muted { color: var(--muted); }

code {
  background: rgba(255, 255, 255, 0.06);
  padding: 0.15rem 0.4rem;
  border-radius: 6px;
  font-size: 0.9em;
}

.kv {
  display: grid;
  grid-template-columns: max-content 1fr;
  gap: 0.6rem 1.2rem;
  margin: 1rem 0 0;
}

.kv dt { color: var(--muted); font-weight: 600; }
.kv dd { margin: 0; word-break: break-word; }
$css$
)
ON CONFLICT (path) DO UPDATE
SET content_type = EXCLUDED.content_type,
    body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'base.html',
    $html$<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{% block title %}PG-Not-A-Server{% endblock %}</title>
  <link rel="stylesheet" href="/assets/style.css" />
</head>
<body>
  <header class="topbar">
    <div class="topbar-inner">
      <a class="brand" href="/">PG-Not-A-Server</a>
      <span class="badge">Served 100% from PostgreSQL</span>
    </div>
  </header>
  <main class="container">
    {% block content %}{% endblock %}
  </main>
</body>
</html>$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'home.html',
    $html${% extends "base.html" %}
{% block title %}Home · PG-Not-A-Server{% endblock %}
{% block content %}
  <section class="card">
    <h1>Website Code Lives Inside PostgreSQL</h1>
    <p class="muted">
      This HTML came from <code>site_code.templates</code> and the stylesheet came from
      <code>site_code.assets</code>—rendered in-process with MiniJinja + SPI.
    </p>
    <dl class="kv">
      <dt>Database</dt><dd><code>{{ info.database }}</code></dd>
      <dt>Server Time</dt><dd><code>{{ info.now }}</code></dd>
      <dt>Active Connections</dt><dd><code>{{ info.active_connections }}</code></dd>
      <dt>Version</dt><dd><code>{{ info.version }}</code></dd>
    </dl>
  </section>

  <section class="card">
    <h2>Live Edit Test</h2>
    <p class="muted">
      Update any row in <code>site_code.templates</code> or <code>site_code.assets</code>
      from <code>psql</code> and refresh this page—no Rust rebuild or Postgres restart needed.
    </p>
    <p><a href="/health">Health check</a></p>
  </section>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();
