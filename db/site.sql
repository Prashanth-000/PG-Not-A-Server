
CREATE EXTENSION IF NOT EXISTS pgcrypto;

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

.nav {
  display: flex;
  align-items: center;
  gap: 0.75rem;
}

.nav form { margin: 0; }

.btn {
  display: inline-block;
  background: var(--accent);
  color: #fff;
  border: none;
  border-radius: 999px;
  padding: 0.45rem 1rem;
  font-size: 0.92rem;
  font-weight: 600;
  cursor: pointer;
}
.btn:hover { opacity: 0.9; text-decoration: none; }

.btn-ghost {
  background: transparent;
  color: var(--text);
  border: 1px solid var(--border);
}

.field {
  margin-bottom: 1rem;
}

.field label {
  display: block;
  font-size: 0.88rem;
  color: var(--muted);
  margin-bottom: 0.35rem;
}

.field input, .field textarea {
  width: 100%;
  background: var(--bg);
  color: var(--text);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 0.65rem 0.75rem;
  font-size: 0.96rem;
  font-family: inherit;
}

.field input:focus, .field textarea:focus {
  outline: none;
  border-color: var(--accent);
}

.alert {
  background: rgba(244, 63, 94, 0.14);
  border: 1px solid rgba(244, 63, 94, 0.45);
  color: #fda4af;
  border-radius: 8px;
  padding: 0.75rem 0.9rem;
  margin-bottom: 1rem;
  font-size: 0.92rem;
}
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
      <nav class="nav">
        {% if current_user %}
          <span class="muted">@{{ current_user.handle }}</span>
          <form method="post" action="/logout">
            <button type="submit" class="btn btn-ghost">Log out</button>
          </form>
        {% else %}
          <a class="btn btn-ghost" href="/login">Log in</a>
          <a class="btn" href="/signup">Sign up</a>
        {% endif %}
      </nav>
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
  {% if current_user %}
    <section class="card">
      <h1>Welcome, {{ current_user.display_name }}</h1>
      <p class="muted">Signed in as <code>@{{ current_user.handle }}</code> ({{ current_user.email }})</p>
      <p class="muted">User ID: <code>{{ current_user.id }}</code></p>
    </section>
  {% else %}
    <section class="card">
      <h1>Welcome to PG-Not-A-Server</h1>
      <p class="muted">A mini-Twitter running 100% inside PostgreSQL—HTML, CSS, auth, and posts all live in DB tables.</p>
      <p>
        <a class="btn" href="/signup">Create account</a>
        <a class="btn btn-ghost" href="/login">Log in</a>
      </p>
    </section>
  {% endif %}

  <section class="card">
    <h2>Live PostgreSQL Engine</h2>
    <dl class="kv">
      <dt>Database</dt><dd><code>{{ info.database }}</code></dd>
      <dt>Server Time</dt><dd><code>{{ info.now }}</code></dd>
      <dt>Active Connections</dt><dd><code>{{ info.active_connections }}</code></dd>
    </dl>
  </section>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'signup.html',
    $html${% extends "base.html" %}
{% block title %}Sign up · PG-Not-A-Server{% endblock %}
{% block content %}
  <section class="card">
    <h1>Create your account</h1>
    {% if error %}
      <div class="alert">{{ error }}</div>
    {% endif %}
    <form method="post" action="/signup">
      <div class="field">
        <label for="email">Email</label>
        <input id="email" name="email" type="email" required value="{{ email or '' }}" placeholder="you@example.com" />
      </div>
      <div class="field">
        <label for="handle">Handle (3-30 letters, numbers, or _)</label>
        <input id="handle" name="handle" type="text" required value="{{ handle or '' }}" placeholder="alice_dev" />
      </div>
      <div class="field">
        <label for="display_name">Display name</label>
        <input id="display_name" name="display_name" type="text" required value="{{ display_name or '' }}" placeholder="Alice" />
      </div>
      <div class="field">
        <label for="password">Password (min 6 chars)</label>
        <input id="password" name="password" type="password" required minlength="6" />
      </div>
      <button type="submit" class="btn">Sign up</button>
    </form>
    <p class="muted" style="margin-top: 1rem;">Already have an account? <a href="/login">Log in</a></p>
  </section>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'login.html',
    $html${% extends "base.html" %}
{% block title %}Log in · PG-Not-A-Server{% endblock %}
{% block content %}
  <section class="card">
    <h1>Log in</h1>
    {% if error %}
      <div class="alert">{{ error }}</div>
    {% endif %}
    <form method="post" action="/login">
      <div class="field">
        <label for="email">Email</label>
        <input id="email" name="email" type="email" required value="{{ email or '' }}" placeholder="you@example.com" />
      </div>
      <div class="field">
        <label for="password">Password</label>
        <input id="password" name="password" type="password" required />
      </div>
      <button type="submit" class="btn">Log in</button>
    </form>
    <p class="muted" style="margin-top: 1rem;">New here? <a href="/signup">Create an account</a></p>
  </section>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

-- site_data tables

CREATE TABLE IF NOT EXISTS site_data.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email TEXT NOT NULL,
    handle TEXT NOT NULL CHECK (handle ~ '^[a-zA-Z0-9_]{3,30}$'),
    display_name TEXT NOT NULL CHECK (length(btrim(display_name)) > 0 AND length(display_name) <= 60),
    password_hash TEXT NOT NULL,
    bio TEXT NOT NULL DEFAULT '' CHECK (length(bio) <= 200),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Case-insensitive unique indexes on email and handle.
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email_lower
    ON site_data.users (lower(email));
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_handle_lower
    ON site_data.users (lower(handle));

CREATE TABLE IF NOT EXISTS site_data.sessions (
    token TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON site_data.sessions (user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_expires_at ON site_data.sessions (expires_at);

CREATE TABLE IF NOT EXISTS site_data.media (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    uploader_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    content_type TEXT NOT NULL CHECK (content_type IN ('image/jpeg', 'image/png', 'image/webp', 'image/gif')),
    data BYTEA NOT NULL CHECK (octet_length(data) > 0 AND octet_length(data) <= 5242880),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS site_data.posts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    author_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    body TEXT CHECK (body IS NULL OR length(body) <= 500),
    media_id UUID REFERENCES site_data.media(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK ((body IS NOT NULL AND length(btrim(body)) > 0) OR media_id IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS idx_posts_created_at ON site_data.posts (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_posts_author_created ON site_data.posts (author_id, created_at DESC);

CREATE TABLE IF NOT EXISTS site_data.comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES site_data.posts(id) ON DELETE CASCADE,
    parent_comment_id UUID REFERENCES site_data.comments(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    body TEXT NOT NULL CHECK (length(btrim(body)) > 0 AND length(body) <= 500),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_comments_post_created ON site_data.comments (post_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_comments_parent ON site_data.comments (parent_comment_id);

CREATE TABLE IF NOT EXISTS site_data.likes (
    user_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    post_id UUID NOT NULL REFERENCES site_data.posts(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, post_id)
);

CREATE INDEX IF NOT EXISTS idx_likes_post_id ON site_data.likes (post_id);

CREATE TABLE IF NOT EXISTS site_data.follows (
    follower_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    following_id UUID NOT NULL REFERENCES site_data.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (follower_id, following_id),
    CHECK (follower_id <> following_id)
);

CREATE INDEX IF NOT EXISTS idx_follows_following_id ON site_data.follows (following_id);

-- site_code auth functions

CREATE OR REPLACE FUNCTION site_code.auth_signup(
    p_email TEXT,
    p_handle TEXT,
    p_display_name TEXT,
    p_password TEXT
) RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_email TEXT := btrim(coalesce(p_email, ''));
    v_handle TEXT := ltrim(btrim(coalesce(p_handle, '')), '@');
    v_display TEXT := btrim(coalesce(p_display_name, ''));
    v_user_id UUID;
    v_token TEXT;
BEGIN
    IF position('@' IN v_email) = 0 OR length(v_email) < 5 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Please enter a valid email address.');
    END IF;

    IF v_handle !~ '^[a-zA-Z0-9_]{3,30}$' THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Handle must be 3-30 letters, numbers, or underscores.');
    END IF;

    IF length(v_display) = 0 OR length(v_display) > 60 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Display name must be between 1 and 60 characters.');
    END IF;

    IF length(coalesce(p_password, '')) < 6 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Password must be at least 6 characters.');
    END IF;

    IF EXISTS (SELECT 1 FROM site_data.users WHERE lower(email) = lower(v_email)) THEN
        RETURN jsonb_build_object('ok', false, 'error', 'An account with that email already exists.');
    END IF;

    IF EXISTS (SELECT 1 FROM site_data.users WHERE lower(handle) = lower(v_handle)) THEN
        RETURN jsonb_build_object('ok', false, 'error', 'That handle is already taken.');
    END IF;

    INSERT INTO site_data.users (email, handle, display_name, password_hash)
    VALUES (v_email, v_handle, v_display, crypt(p_password, gen_salt('bf')))
    RETURNING id INTO v_user_id;

    v_token := encode(gen_random_bytes(32), 'hex');
    INSERT INTO site_data.sessions (token, user_id, expires_at)
    VALUES (v_token, v_user_id, now() + interval '7 days');

    RETURN jsonb_build_object(
        'ok', true,
        'token', v_token,
        'user', jsonb_build_object(
            'id', v_user_id,
            'email', v_email,
            'handle', v_handle,
            'display_name', v_display,
            'bio', ''
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.auth_login(
    p_email TEXT,
    p_password TEXT
) RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_email TEXT := btrim(coalesce(p_email, ''));
    v_user RECORD;
    v_token TEXT;
BEGIN
    SELECT id, email, handle, display_name, bio, password_hash
    INTO v_user
    FROM site_data.users
    WHERE lower(email) = lower(v_email);

    IF NOT FOUND OR v_user.password_hash <> crypt(coalesce(p_password, ''), v_user.password_hash) THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Invalid email or password.');
    END IF;

    v_token := encode(gen_random_bytes(32), 'hex');
    INSERT INTO site_data.sessions (token, user_id, expires_at)
    VALUES (v_token, v_user.id, now() + interval '7 days');

    RETURN jsonb_build_object(
        'ok', true,
        'token', v_token,
        'user', jsonb_build_object(
            'id', v_user.id,
            'email', v_user.email,
            'handle', v_user.handle,
            'display_name', v_user.display_name,
            'bio', v_user.bio
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.auth_current_user(p_token TEXT)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT jsonb_build_object(
        'id', u.id,
        'email', u.email,
        'handle', u.handle,
        'display_name', u.display_name,
        'bio', u.bio
    )
    FROM site_data.sessions s
    JOIN site_data.users u ON u.id = s.user_id
    WHERE s.token = p_token
      AND s.expires_at > now()
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION site_code.auth_logout(p_token TEXT)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM site_data.sessions WHERE token = p_token;
    RETURN jsonb_build_object('ok', true);
END;
$$;
