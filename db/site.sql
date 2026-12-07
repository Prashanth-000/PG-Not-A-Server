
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
  --bg: #05070a;
  --panel: rgba(9, 15, 22, 0.92);
  --panel-solid: #090f16;
  --cyan: #00f5d4;
  --magenta: #ff2e97;
  --amber: #facc15;
  --text: #dffbf7;
  --muted: #6c8294;
  --border: rgba(0, 245, 212, 0.3);
  --border-soft: rgba(0, 245, 212, 0.16);
  --glow: 0 0 22px rgba(0, 245, 212, 0.08);
  --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace;
}

* { box-sizing: border-box; }

body {
  margin: 0;
  min-height: 100vh;
  background-color: var(--bg);
  background-image:
    linear-gradient(rgba(0, 245, 212, 0.04) 1px, transparent 1px),
    linear-gradient(90deg, rgba(0, 245, 212, 0.04) 1px, transparent 1px);
  background-size: 26px 26px;
  color: var(--text);
  font-family: var(--mono);
  font-size: 14px;
  line-height: 1.6;
}

a { color: var(--cyan); text-decoration: none; }
a:hover { text-decoration: underline; text-underline-offset: 4px; }

.topbar {
  position: sticky;
  top: 0;
  z-index: 20;
  background: rgba(5, 7, 10, 0.92);
  border-bottom: 1px solid var(--border);
  backdrop-filter: blur(8px);
}

.topbar-inner {
  width: 100%;
  padding: 0.7rem 1.5rem;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  flex-wrap: wrap;
}

.brand-wrap {
  display: flex;
  align-items: center;
  gap: 0.55rem;
}

.brand {
  font-weight: 700;
  font-size: 0.98rem;
  color: var(--cyan);
  letter-spacing: 0.03em;
}

.brand:hover { text-decoration: none; }

.live-tag {
  color: var(--magenta);
  font-size: 0.78rem;
  font-weight: 700;
}

.nav {
  display: flex;
  align-items: center;
  gap: 0.85rem;
  flex-wrap: wrap;
}

.nav form { margin: 0; }

.nav-link {
  color: var(--muted);
  font-size: 0.85rem;
}

.nav-link.active {
  color: var(--cyan);
  text-decoration: underline;
  text-underline-offset: 5px;
}

.user-pill {
  color: var(--amber);
  font-size: 0.85rem;
  font-weight: 700;
}

.container {
  width: 100%;
  margin: 1.25rem 0 3rem;
  padding: 0 1.5rem;
}

.narrow {
  max-width: 820px;
  margin: 0 auto;
}

.auth-wrap {
  max-width: 480px;
  margin: 2.5rem auto;
}

.layout {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1.25rem;
  align-items: start;
}

.sidebar-right {
  display: grid;
  gap: 0;
}

@media (min-width: 860px) {
  .layout {
    grid-template-columns: 250px minmax(0, 1fr);
  }
  .sidebar-left {
    position: sticky;
    top: 4.4rem;
  }
}

@media (min-width: 1180px) {
  .layout {
    grid-template-columns: 265px minmax(0, 1fr) 295px;
  }
  .sidebar-right {
    position: sticky;
    top: 4.4rem;
  }
}

.side-nav {
  display: grid;
  gap: 0.4rem;
  margin-top: 0.85rem;
}

.side-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0.45rem 0.65rem;
  border: 1px solid var(--border-soft);
  color: var(--muted);
  font-size: 0.82rem;
  font-weight: 700;
}

.side-link:hover {
  border-color: var(--cyan);
  color: var(--text);
  text-decoration: none;
}

.side-link.active {
  background: rgba(0, 245, 212, 0.14);
  border-color: var(--cyan);
  color: var(--cyan);
}

.mini-stats {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 0.45rem;
  margin-top: 0.75rem;
  text-align: center;
}

.mini-stat {
  border: 1px solid var(--border-soft);
  background: rgba(0, 0, 0, 0.4);
  padding: 0.45rem 0.25rem;
}

.mini-stat strong {
  display: block;
  color: var(--cyan);
  font-size: 0.95rem;
}

.mini-stat span {
  font-size: 0.68rem;
  color: var(--muted);
}

.media-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 0.5rem;
}

.media-thumb {
  display: block;
  aspect-ratio: 1 / 1;
  border: 1px solid var(--border);
  overflow: hidden;
  background: #000;
}

.media-thumb img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
  transition: transform 150ms ease;
}

.media-thumb:hover img {
  transform: scale(1.05);
}

.card {
  background: var(--panel);
  border: 1px solid var(--border);
  box-shadow: var(--glow);
  padding: 1rem 1.1rem;
  margin-bottom: 1rem;
}

.card-title {
  color: var(--cyan);
  font-size: 0.8rem;
  font-weight: 700;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  padding-bottom: 0.5rem;
  margin: 0 0 0.85rem;
  border-bottom: 1px solid var(--border-soft);
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.card h1 {
  margin: 0 0 0.75rem;
  font-size: 1.15rem;
  color: var(--cyan);
}

.muted { color: var(--muted); }
.amber { color: var(--amber); }
.magenta { color: var(--magenta); }

.btn {
  display: inline-block;
  background: var(--cyan);
  color: #031210;
  border: 1px solid var(--cyan);
  padding: 0.4rem 0.9rem;
  font-family: var(--mono);
  font-size: 0.82rem;
  font-weight: 700;
  letter-spacing: 0.03em;
  cursor: pointer;
}

.btn:hover {
  background: #3bfce1;
  text-decoration: none;
}

.btn-ghost {
  background: transparent;
  color: var(--cyan);
  border: 1px solid var(--border);
}

.btn-ghost:hover {
  background: rgba(0, 245, 212, 0.1);
  border-color: var(--cyan);
}

.btn-amber {
  background: transparent;
  color: var(--amber);
  border: 1px solid rgba(250, 204, 21, 0.45);
}

.btn-amber:hover {
  background: rgba(250, 204, 21, 0.12);
}

.btn-sm {
  padding: 0.22rem 0.55rem;
  font-size: 0.75rem;
}

.field {
  margin-bottom: 0.9rem;
}

.field label {
  display: block;
  font-size: 0.78rem;
  color: var(--muted);
  margin-bottom: 0.35rem;
  text-transform: uppercase;
  letter-spacing: 0.04em;
}

.field input, .field textarea {
  width: 100%;
  background: rgba(0, 0, 0, 0.65);
  color: var(--text);
  border: 1px solid var(--border);
  padding: 0.6rem 0.75rem;
  font-size: 0.9rem;
  font-family: var(--mono);
  line-height: 1.5;
}

.field input:focus, .field textarea:focus {
  outline: none;
  border-color: var(--cyan);
  box-shadow: 0 0 0 2px rgba(0, 245, 212, 0.14);
}

.field input::placeholder, .field textarea::placeholder {
  color: #4b6173;
}

.alert {
  background: rgba(255, 46, 151, 0.12);
  border: 1px solid var(--magenta);
  color: #ff8bc3;
  padding: 0.65rem 0.85rem;
  margin-bottom: 0.9rem;
  font-size: 0.85rem;
}

.composer-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  flex-wrap: wrap;
}

.composer-tools {
  display: flex;
  align-items: center;
  gap: 0.65rem;
  flex-wrap: wrap;
}

.file-hidden {
  display: none;
}

.char-count {
  font-size: 0.78rem;
  color: var(--muted);
}

.preview-wrap {
  display: none;
  margin-bottom: 0.85rem;
  border: 1px dashed rgba(250, 204, 21, 0.45);
  padding: 0.6rem;
  background: rgba(0, 0, 0, 0.45);
}

.preview-wrap.visible {
  display: block;
}

.preview-meta {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.5rem;
  font-size: 0.78rem;
  color: var(--amber);
  margin-bottom: 0.45rem;
}

.preview-img {
  display: block;
  max-width: 100%;
  max-height: 240px;
  border: 1px solid var(--border);
}

.tabs {
  display: flex;
  gap: 0.5rem;
  margin-bottom: 1rem;
}

.tab {
  padding: 0.35rem 0.85rem;
  border: 1px solid var(--border-soft);
  color: var(--muted);
  font-size: 0.82rem;
  font-weight: 700;
}

.tab:hover {
  border-color: var(--cyan);
  color: var(--text);
  text-decoration: none;
}

.tab.active {
  background: rgba(0, 245, 212, 0.14);
  border-color: var(--cyan);
  color: var(--cyan);
}

.peer-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.5rem;
  padding: 0.4rem 0;
  border-bottom: 1px dashed var(--border-soft);
  font-size: 0.82rem;
}

.peer-row:last-child { border-bottom: none; }
.peer-row form { margin: 0; }

.peer-handle {
  color: var(--amber);
  font-weight: 700;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.sys-stats {
  font-size: 0.78rem;
  color: var(--muted);
  display: grid;
  gap: 0.3rem;
}

.sys-stats strong { color: var(--text); }

.post-header {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 0.5rem;
  flex-wrap: wrap;
  margin-bottom: 0.55rem;
  font-size: 0.83rem;
}

.post-author {
  color: var(--cyan);
  font-weight: 700;
}

.post-name {
  color: var(--muted);
  margin-left: 0.35rem;
}

.post-time {
  color: var(--magenta);
  font-size: 0.76rem;
}

.post-body {
  margin: 0.35rem 0 0.8rem;
  font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  font-size: 0.96rem;
  color: #eefcf9;
  white-space: pre-wrap;
  word-break: break-word;
}

.post-image-wrap {
  position: relative;
  margin: 0.5rem 0 0.85rem;
  border: 1px solid var(--border);
  background: #000;
}

.post-image {
  display: block;
  width: 100%;
  max-height: 480px;
  object-fit: cover;
}

.media-tag {
  position: absolute;
  bottom: 8px;
  left: 8px;
  background: rgba(5, 7, 10, 0.82);
  border: 1px solid var(--border);
  color: var(--amber);
  font-size: 0.7rem;
  padding: 0.1rem 0.45rem;
}

.post-meta {
  display: flex;
  align-items: center;
  gap: 1rem;
  font-size: 0.8rem;
  padding-top: 0.6rem;
  border-top: 1px solid var(--border-soft);
}

.post-meta form { margin: 0; }

.action-btn {
  background: transparent;
  border: 1px solid var(--border);
  color: var(--muted);
  padding: 0.22rem 0.65rem;
  font-family: var(--mono);
  font-size: 0.78rem;
  font-weight: 700;
  cursor: pointer;
}

.action-btn:hover {
  border-color: var(--magenta);
  color: var(--magenta);
}

.action-btn.liked {
  border-color: var(--magenta);
  color: var(--magenta);
  background: rgba(255, 46, 151, 0.14);
}

.comment-card {
  background: var(--panel);
  border: 1px solid var(--border-soft);
  border-left: 2px solid var(--cyan);
  padding: 0.8rem 0.95rem;
  margin-bottom: 0.65rem;
}

.comment-card.nested {
  border-left-color: var(--magenta);
}

.reply-box {
  margin-top: 0.5rem;
}

.reply-box summary {
  color: var(--amber);
  font-size: 0.78rem;
  cursor: pointer;
  user-select: none;
  list-style: none;
}

.reply-box summary:hover { text-decoration: underline; }
.reply-box form { margin-top: 0.6rem; }

.profile-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 1rem;
  flex-wrap: wrap;
}

.profile-stats {
  display: flex;
  gap: 1.4rem;
  margin-top: 0.85rem;
  padding-top: 0.7rem;
  border-top: 1px solid var(--border-soft);
  font-size: 0.84rem;
  color: var(--muted);
}

.profile-stats strong { color: var(--cyan); }

.back-link {
  display: inline-block;
  margin-bottom: 0.9rem;
  font-size: 0.82rem;
}
$css$
)
ON CONFLICT (path) DO UPDATE
SET content_type = EXCLUDED.content_type,
    body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.assets (path, content_type, body) VALUES (
    'app.js',
    'application/javascript; charset=utf-8',
    $js$
(function () {
  var bodyEl = document.getElementById("post-body");
  var countEl = document.getElementById("char-count");
  if (bodyEl && countEl) {
    var updateCount = function () {
      countEl.textContent = bodyEl.value.length + " / 500";
    };
    bodyEl.addEventListener("input", updateCount);
    updateCount();
  }

  var fileEl = document.getElementById("post-image");
  var wrapEl = document.getElementById("preview-wrap");
  var imgEl = document.getElementById("preview-img");
  var nameEl = document.getElementById("preview-name");
  var clearEl = document.getElementById("preview-clear");

  if (fileEl && wrapEl && imgEl && nameEl) {
    fileEl.addEventListener("change", function () {
      var file = fileEl.files && fileEl.files[0];
      if (!file) {
        wrapEl.classList.remove("visible");
        return;
      }
      var kb = Math.max(1, Math.round(file.size / 1024));
      nameEl.textContent = file.name + " (" + kb + " KB)";
      imgEl.src = URL.createObjectURL(file);
      wrapEl.classList.add("visible");
    });

    if (clearEl) {
      clearEl.addEventListener("click", function () {
        fileEl.value = "";
        imgEl.removeAttribute("src");
        wrapEl.classList.remove("visible");
      });
    }
  }
})();
$js$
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
  <title>{% block title %}PG://NOT-A-SERVER{% endblock %}</title>
  <link rel="stylesheet" href="/assets/style.css" />
</head>
<body>
  <header class="topbar">
    <div class="topbar-inner">
      <div class="brand-wrap">
        <a class="brand" href="/">PG://NOT-A-SERVER</a>
        <span class="live-tag">[LIVE]</span>
      </div>
      <nav class="nav">
        <a class="nav-link {% if tab == 'all' %}active{% endif %}" href="/?tab=all">--all</a>
        {% if current_user %}
          <a class="nav-link {% if tab == 'following' %}active{% endif %}" href="/?tab=following">--following</a>
          <a class="user-pill" href="/u/{{ current_user.handle }}">@{{ current_user.handle }}</a>
          <form method="post" action="/logout">
            <button type="submit" class="btn btn-ghost btn-sm">LOGOUT</button>
          </form>
        {% else %}
          <a class="btn btn-ghost btn-sm" href="/login">LOGIN</a>
          <a class="btn btn-sm" href="/signup">SIGNUP</a>
        {% endif %}
      </nav>
    </div>
  </header>
  <main class="container">
    {% block content %}{% endblock %}
  </main>
  <script src="/assets/app.js" defer></script>
</body>
</html>$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'home.html',
    $html${% extends "base.html" %}
{% block title %}FEED · PG://NOT-A-SERVER{% endblock %}
{% block content %}
  <div class="layout">
    <aside class="sidebar-left">
      <section class="card">
        <div class="card-title">
          <span>&gt; SESSION</span>
          <span class="live-tag">{% if current_user %}ONLINE{% else %}GUEST{% endif %}</span>
        </div>
        {% if current_user %}
          <div style="font-weight: 700; color: var(--text);">{{ current_user.display_name }}</div>
          <a class="amber" href="/u/{{ current_user.handle }}">@{{ current_user.handle }}</a>
          <div class="mini-stats">
            <div class="mini-stat">
              <strong>{{ sidebar.me.post_count }}</strong>
              <span>POSTS</span>
            </div>
            <div class="mini-stat">
              <strong>{{ sidebar.me.following_count }}</strong>
              <span>FOLLOWING</span>
            </div>
            <div class="mini-stat">
              <strong>{{ sidebar.me.follower_count }}</strong>
              <span>FOLLOWERS</span>
            </div>
          </div>
          <nav class="side-nav">
            <a class="side-link {% if tab == 'all' %}active{% endif %}" href="/?tab=all">
              <span>--all</span><span>&gt;</span>
            </a>
            <a class="side-link {% if tab == 'following' %}active{% endif %}" href="/?tab=following">
              <span>--following</span><span>&gt;</span>
            </a>
            <a class="side-link" href="/u/{{ current_user.handle }}">
              <span>cd /u/{{ current_user.handle }}</span><span>&gt;</span>
            </a>
          </nav>
        {% else %}
          <p class="muted" style="margin: 0 0 0.75rem; font-size: 0.82rem;">Not authenticated.</p>
          <div style="display: flex; gap: 0.5rem; flex-wrap: wrap;">
            <a class="btn btn-sm" href="/signup">SIGNUP &gt;</a>
            <a class="btn btn-ghost btn-sm" href="/login">LOGIN</a>
          </div>
        {% endif %}
      </section>

      <section class="card">
        <div class="card-title"><span>&gt; SYS_STATUS</span></div>
        <div class="sys-stats">
          <div>SCHEMA: <strong>site_code / site_data</strong></div>
          <div>ROUTES: <strong>{{ sidebar.stats.routes }}</strong></div>
          <div>USERS: <strong>{{ sidebar.stats.users }}</strong></div>
          <div>POSTS: <strong>{{ sidebar.stats.posts }}</strong></div>
          <div>MEDIA: <strong>{{ sidebar.stats.media_count }} ({{ sidebar.stats.media_kb }} KB)</strong></div>
        </div>
      </section>
    </aside>

    <section class="feed-main">
      {% if current_user %}
        <section class="card">
          <div class="card-title">
            <span>&gt; INSERT INTO site_data.posts</span>
            <span id="char-count" class="char-count">0 / 500</span>
          </div>
          {% if error %}
            <div class="alert">[ERR] {{ error }}</div>
          {% endif %}
          <form method="post" action="/posts" enctype="multipart/form-data">
            <div class="field">
              <textarea id="post-body" name="body" rows="3" maxlength="500" placeholder="Enter transmission, @{{ current_user.handle }}...">{{ draft_body or '' }}</textarea>
            </div>
            <div id="preview-wrap" class="preview-wrap">
              <div class="preview-meta">
                <span id="preview-name"></span>
                <button id="preview-clear" type="button" class="btn btn-ghost btn-sm">[x CLEAR]</button>
              </div>
              <img id="preview-img" class="preview-img" alt="Image preview" />
            </div>
            <div class="composer-footer">
              <div class="composer-tools">
                <label class="btn btn-amber btn-sm" for="post-image">[+ ATTACH_IMG]</label>
                <input id="post-image" class="file-hidden" type="file" name="image" accept="image/jpeg,image/png,image/webp,image/gif" />
              </div>
              <button type="submit" class="btn">EXEC &gt;</button>
            </div>
          </form>
        </section>

        <div class="tabs">
          <a class="tab {% if tab == 'all' %}active{% endif %}" href="/?tab=all">--all</a>
          <a class="tab {% if tab == 'following' %}active{% endif %}" href="/?tab=following">--following</a>
        </div>
      {% else %}
        <section class="card">
          <div class="card-title"><span>&gt; ACCESS_PROMPT</span></div>
          <h1>PG://NOT-A-SERVER</h1>
          <p class="muted">Authenticate to publish posts, attach BYTEA images, like, reply, and follow peers.</p>
          <p style="display: flex; gap: 0.6rem; flex-wrap: wrap;">
            <a class="btn" href="/signup">SIGNUP &gt;</a>
            <a class="btn btn-ghost" href="/login">LOGIN</a>
          </p>
        </section>
      {% endif %}

      {% if posts %}
        {% for post in posts %}
          <article class="card">
            <div class="post-header">
              <div>
                <a class="post-author" href="/u/{{ post.author_handle }}">@{{ post.author_handle }}</a>
                <span class="post-name">// {{ post.author_display_name }}</span>
              </div>
              <a class="post-time" href="/posts/{{ post.id }}">{{ post.created_at }}</a>
            </div>

            {% if post.body %}
              <p class="post-body">{{ post.body }}</p>
            {% endif %}

            {% if post.media_id %}
              <div class="post-image-wrap">
                <a href="/posts/{{ post.id }}">
                  <img class="post-image" src="/media/{{ post.media_id }}" alt="Post image" loading="lazy" />
                </a>
                <span class="media-tag">BYTEA</span>
              </div>
            {% endif %}

            <div class="post-meta">
              {% if current_user %}
                <form method="post" action="/posts/{{ post.id }}/like">
                  <input type="hidden" name="return_to" value="/?tab={{ tab }}" />
                  <button type="submit" class="action-btn {% if post.liked_by_me %}liked{% endif %}">
                    [{% if post.liked_by_me %}♥{% else %}♡{% endif %} {{ post.like_count }}]
                  </button>
                </form>
              {% else %}
                <span class="muted">[♡ {{ post.like_count }}]</span>
              {% endif %}
              <a href="/posts/{{ post.id }}">[{{ post.comment_count }} {% if post.comment_count == 1 %}REPLY{% else %}REPLIES{% endif %}]</a>
            </div>
          </article>
        {% endfor %}
      {% else %}
        <section class="card">
          <p class="muted">&gt; 0 rows returned.{% if current_user %} Execute your first post above.{% endif %}</p>
        </section>
      {% endif %}
    </section>

    <aside class="sidebar-right">
      <section class="card">
        <div class="card-title">
          <span>&gt; PEERS</span>
          <span class="muted">{{ sidebar.stats.users }}</span>
        </div>
        {% if sidebar.peers %}
          {% for peer in sidebar.peers %}
            <div class="peer-row">
              <div style="min-width: 0;">
                <a class="peer-handle" href="/u/{{ peer.handle }}">@{{ peer.handle }}</a>
                <div class="muted" style="font-size: 0.72rem;">{{ peer.follower_count }} followers</div>
              </div>
              {% if current_user %}
                <form method="post" action="/u/{{ peer.handle }}/follow">
                  <input type="hidden" name="return_to" value="/?tab={{ tab }}" />
                  <button type="submit" class="btn btn-ghost btn-sm">
                    {% if peer.is_following %}UNFOLLOW{% else %}+FOLLOW{% endif %}
                  </button>
                </form>
              {% endif %}
            </div>
          {% endfor %}
        {% else %}
          <div class="muted" style="font-size: 0.8rem;">No other peers yet. Create another user via /signup to test follows.</div>
        {% endif %}
      </section>

      <section class="card">
        <div class="card-title">
          <span>&gt; RECENT_MEDIA</span>
          <span class="amber">BYTEA</span>
        </div>
        {% if sidebar.recent_media %}
          <div class="media-grid">
            {% for m in sidebar.recent_media %}
              <a class="media-thumb" href="/posts/{{ m.post_id }}" title="@{{ m.author_handle }}">
                <img src="/media/{{ m.media_id }}" alt="Recent upload" loading="lazy" />
              </a>
            {% endfor %}
          </div>
        {% else %}
          <div class="muted" style="font-size: 0.8rem;">No images stored yet.</div>
        {% endif %}
      </section>
    </aside>
  </div>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'post.html',
    $html${% extends "base.html" %}
{% block title %}THREAD · PG://NOT-A-SERVER{% endblock %}
{% block content %}
  <div class="narrow">
    <a class="back-link" href="/">&lt;- cd /feed</a>

    <article class="card">
      <div class="post-header">
        <div>
          <a class="post-author" href="/u/{{ post.author_handle }}">@{{ post.author_handle }}</a>
          <span class="post-name">// {{ post.author_display_name }}</span>
        </div>
        <span class="post-time">{{ post.created_at }}</span>
      </div>

      {% if post.body %}
        <p class="post-body">{{ post.body }}</p>
      {% endif %}

      {% if post.media_id %}
        <div class="post-image-wrap">
          <img class="post-image" src="/media/{{ post.media_id }}" alt="Post image" />
          <span class="media-tag">BYTEA</span>
        </div>
      {% endif %}

      <div class="post-meta">
        {% if current_user %}
          <form method="post" action="/posts/{{ post.id }}/like">
            <input type="hidden" name="return_to" value="/posts/{{ post.id }}" />
            <button type="submit" class="action-btn {% if post.liked_by_me %}liked{% endif %}">
              [{% if post.liked_by_me %}♥{% else %}♡{% endif %} {{ post.like_count }}]
            </button>
          </form>
        {% else %}
          <span class="muted">[♡ {{ post.like_count }}]</span>
        {% endif %}
        <span class="muted">[{{ post.comment_count }} REPLIES]</span>
      </div>
    </article>

    {% if current_user %}
      <section class="card">
        <div class="card-title"><span>&gt; INSERT INTO site_data.comments</span></div>
        {% if error %}
          <div class="alert">[ERR] {{ error }}</div>
        {% endif %}
        <form method="post" action="/posts/{{ post.id }}/comments">
          <div class="field">
            <textarea name="body" rows="2" maxlength="500" required placeholder="Write a comment..."></textarea>
          </div>
          <button type="submit" class="btn">REPLY &gt;</button>
        </form>
      </section>
    {% else %}
      <section class="card">
        <p class="muted"><a href="/login">LOGIN</a> to like or reply to this thread.</p>
      </section>
    {% endif %}

    <section>
      {% if comments %}
        {% for c in comments %}
          <div class="comment-card {% if c.depth > 0 %}nested{% endif %}" style="margin-left: {{ c.indent }}px;">
            <div class="post-header">
              <div>
                <a class="post-author" href="/u/{{ c.author_handle }}">@{{ c.author_handle }}</a>
                <span class="post-name">// {{ c.author_display_name }}</span>
              </div>
              <span class="post-time">{{ c.created_at }}</span>
            </div>
            <p class="post-body" style="margin-bottom: 0.35rem;">{{ c.body }}</p>

            {% if current_user %}
              <details class="reply-box">
                <summary>[+ REPLY]</summary>
                <form method="post" action="/posts/{{ post.id }}/comments">
                  <input type="hidden" name="parent_comment_id" value="{{ c.id }}" />
                  <div class="field">
                    <textarea name="body" rows="2" maxlength="500" required placeholder="Reply to @{{ c.author_handle }}..."></textarea>
                  </div>
                  <button type="submit" class="btn btn-sm">SEND &gt;</button>
                </form>
              </details>
            {% endif %}
          </div>
        {% endfor %}
      {% else %}
        <section class="card">
          <p class="muted">&gt; 0 replies in this thread.</p>
        </section>
      {% endif %}
    </section>
  </div>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'profile.html',
    $html${% extends "base.html" %}
{% block title %}@{{ profile.handle }} · PG://NOT-A-SERVER{% endblock %}
{% block content %}
  <div class="narrow">
    <a class="back-link" href="/">&lt;- cd /feed</a>

    <section class="card">
      <div class="card-title"><span>&gt; USER_PROFILE</span><span class="amber">@{{ profile.handle }}</span></div>
      <div class="profile-header">
        <div>
          <h1 style="margin-bottom: 0.2rem;">{{ profile.display_name }}</h1>
          <div class="amber">@{{ profile.handle }}</div>
          {% if profile.bio %}
            <p class="post-body" style="margin: 0.65rem 0 0;">{{ profile.bio }}</p>
          {% endif %}
        </div>
        {% if current_user and not profile.is_self %}
          <form method="post" action="/u/{{ profile.handle }}/follow">
            <input type="hidden" name="return_to" value="/u/{{ profile.handle }}" />
            <button type="submit" class="btn {% if profile.is_following %}btn-ghost{% endif %}">
              {% if profile.is_following %}UNFOLLOW{% else %}+FOLLOW{% endif %}
            </button>
          </form>
        {% endif %}
      </div>

      <div class="profile-stats">
        <span>POSTS: <strong>{{ profile.post_count }}</strong></span>
        <span>FOLLOWING: <strong>{{ profile.following_count }}</strong></span>
        <span>FOLLOWERS: <strong>{{ profile.follower_count }}</strong></span>
      </div>
    </section>

    {% if posts %}
      {% for post in posts %}
        <article class="card">
          <div class="post-header">
            <div>
              <span class="post-author">@{{ post.author_handle }}</span>
              <span class="post-name">// {{ post.author_display_name }}</span>
            </div>
            <a class="post-time" href="/posts/{{ post.id }}">{{ post.created_at }}</a>
          </div>

          {% if post.body %}
            <p class="post-body">{{ post.body }}</p>
          {% endif %}

          {% if post.media_id %}
            <div class="post-image-wrap">
              <a href="/posts/{{ post.id }}">
                <img class="post-image" src="/media/{{ post.media_id }}" alt="Post image" loading="lazy" />
              </a>
              <span class="media-tag">BYTEA</span>
            </div>
          {% endif %}

          <div class="post-meta">
            {% if current_user %}
              <form method="post" action="/posts/{{ post.id }}/like">
                <input type="hidden" name="return_to" value="/u/{{ profile.handle }}" />
                <button type="submit" class="action-btn {% if post.liked_by_me %}liked{% endif %}">
                  [{% if post.liked_by_me %}♥{% else %}♡{% endif %} {{ post.like_count }}]
                </button>
              </form>
            {% else %}
              <span class="muted">[♡ {{ post.like_count }}]</span>
            {% endif %}
            <a href="/posts/{{ post.id }}">[{{ post.comment_count }} REPLIES]</a>
          </div>
        </article>
      {% endfor %}
    {% else %}
      <section class="card">
        <p class="muted">&gt; @{{ profile.handle }} has 0 posts.</p>
      </section>
    {% endif %}
  </div>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'signup.html',
    $html${% extends "base.html" %}
{% block title %}SIGNUP · PG://NOT-A-SERVER{% endblock %}
{% block content %}
  <div class="auth-wrap">
    <section class="card">
      <div class="card-title"><span>&gt; CREATE_ACCOUNT</span></div>
      {% if error %}
        <div class="alert">[ERR] {{ error }}</div>
      {% endif %}
      <form method="post" action="/signup">
        <div class="field">
          <label for="email">email</label>
          <input id="email" name="email" type="email" required value="{{ email or '' }}" placeholder="you@example.com" />
        </div>
        <div class="field">
          <label for="handle">handle (3-30 chars: a-z, 0-9, _)</label>
          <input id="handle" name="handle" type="text" required value="{{ handle or '' }}" placeholder="alice_dev" />
        </div>
        <div class="field">
          <label for="display_name">display_name</label>
          <input id="display_name" name="display_name" type="text" required value="{{ display_name or '' }}" placeholder="Alice" />
        </div>
        <div class="field">
          <label for="password">password (min 6 chars)</label>
          <input id="password" name="password" type="password" required minlength="6" />
        </div>
        <button type="submit" class="btn">CREATE_USER &gt;</button>
      </form>
      <p class="muted" style="margin-top: 1rem;">Existing peer? <a href="/login">LOGIN</a></p>
    </section>
  </div>
{% endblock %}$html$
)
ON CONFLICT (name) DO UPDATE
SET body = EXCLUDED.body,
    updated_at = now();

INSERT INTO site_code.templates (name, body) VALUES (
    'login.html',
    $html${% extends "base.html" %}
{% block title %}LOGIN · PG://NOT-A-SERVER{% endblock %}
{% block content %}
  <div class="auth-wrap">
    <section class="card">
      <div class="card-title"><span>&gt; AUTH_LOGIN</span></div>
      {% if error %}
        <div class="alert">[ERR] {{ error }}</div>
      {% endif %}
      <form method="post" action="/login">
        <div class="field">
          <label for="email">email</label>
          <input id="email" name="email" type="email" required value="{{ email or '' }}" placeholder="you@example.com" />
        </div>
        <div class="field">
          <label for="password">password</label>
          <input id="password" name="password" type="password" required />
        </div>
        <button type="submit" class="btn">AUTHENTICATE &gt;</button>
      </form>
      <p class="muted" style="margin-top: 1rem;">New peer? <a href="/signup">SIGNUP</a></p>
    </section>
  </div>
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

-- site_code post, feed, and media functions

CREATE OR REPLACE FUNCTION site_code.post_create(
    p_token TEXT,
    p_body TEXT,
    p_content_type TEXT,
    p_image BYTEA
) RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_user_id UUID;
    v_body TEXT := nullif(btrim(coalesce(p_body, '')), '');
    v_has_image BOOLEAN := octet_length(coalesce(p_image, ''::bytea)) > 0;
    v_media_id UUID;
    v_post_id UUID;
BEGIN
    SELECT s.user_id INTO v_user_id
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Please log in to post.');
    END IF;

    IF v_body IS NULL AND NOT v_has_image THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Write something or attach an image.');
    END IF;

    IF v_body IS NOT NULL AND length(v_body) > 500 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Post must be 500 characters or fewer.');
    END IF;

    IF v_has_image THEN
        IF octet_length(p_image) > 5242880 THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Image must be 5 MB or smaller.');
        END IF;

        IF coalesce(p_content_type, '') NOT IN ('image/jpeg', 'image/png', 'image/webp', 'image/gif') THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Only JPEG, PNG, WebP, and GIF images are supported.');
        END IF;

        INSERT INTO site_data.media (uploader_id, content_type, data)
        VALUES (v_user_id, p_content_type, p_image)
        RETURNING id INTO v_media_id;
    END IF;

    INSERT INTO site_data.posts (author_id, body, media_id)
    VALUES (v_user_id, v_body, v_media_id)
    RETURNING id INTO v_post_id;

    RETURN jsonb_build_object('ok', true, 'post_id', v_post_id);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.feed_list(
    p_token TEXT,
    p_tab TEXT,
    p_limit INT
) RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_me UUID;
    v_tab TEXT;
    v_limit INT := greatest(1, least(coalesce(p_limit, 50), 100));
    v_posts JSONB;
BEGIN
    SELECT s.user_id INTO v_me
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    v_tab := CASE WHEN p_tab = 'following' AND v_me IS NOT NULL THEN 'following' ELSE 'all' END;

    SELECT coalesce(jsonb_agg(item ORDER BY sort_ts DESC), '[]'::jsonb)
    INTO v_posts
    FROM (
        SELECT
            p.created_at AS sort_ts,
            jsonb_build_object(
            'id', p.id,
            'author_id', u.id,
            'author_handle', u.handle,
            'author_display_name', u.display_name,
            'body', p.body,
            'media_id', p.media_id,
            'created_at', to_char(p.created_at AT TIME ZONE 'UTC', 'Mon DD, HH24:MI') || ' UTC',
            'like_count', (SELECT count(*) FROM site_data.likes l WHERE l.post_id = p.id),
            'comment_count', (SELECT count(*) FROM site_data.comments c WHERE c.post_id = p.id),
            'liked_by_me', CASE
                WHEN v_me IS NULL THEN false
                ELSE EXISTS (SELECT 1 FROM site_data.likes l WHERE l.post_id = p.id AND l.user_id = v_me)
            END
        ) AS item
        FROM site_data.posts p
        JOIN site_data.users u ON u.id = p.author_id
        WHERE v_tab = 'all'
           OR p.author_id = v_me
           OR EXISTS (
               SELECT 1 FROM site_data.follows f
               WHERE f.follower_id = v_me AND f.following_id = p.author_id
           )
        ORDER BY p.created_at DESC
        LIMIT v_limit
    ) sub;

    RETURN v_posts;
END;
$$;

CREATE OR REPLACE FUNCTION site_code.media_get(p_media_id TEXT)
RETURNS TABLE(content_type TEXT, data BYTEA)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_id UUID;
BEGIN
    BEGIN
        v_id := p_media_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN;
    END;

    RETURN QUERY
    SELECT m.content_type, m.data
    FROM site_data.media m
    WHERE m.id = v_id
    LIMIT 1;
END;
$$;

-- site_code HTTP router types and table

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_type t
        JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'site_code' AND t.typname = 'http_request'
    ) THEN
        CREATE TYPE site_code.http_request AS (
            method TEXT,
            path TEXT,
            params JSONB,
            query JSONB,
            cookies JSONB,
            form JSONB,
            file_content_type TEXT,
            file_bytes BYTEA
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_type t
        JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'site_code' AND t.typname = 'http_response'
    ) THEN
        CREATE TYPE site_code.http_response AS (
            kind TEXT,
            status INT,
            content_type TEXT,
            location TEXT,
            set_cookie TEXT,
            cache_control TEXT,
            template_name TEXT,
            ctx JSONB,
            body_text TEXT,
            body_bytes BYTEA
        );
    END IF;
END $$;

CREATE TABLE IF NOT EXISTS site_code.routes (
    method TEXT NOT NULL,
    pattern TEXT NOT NULL,
    handler_fn TEXT NOT NULL,
    priority INT NOT NULL DEFAULT 100,
    PRIMARY KEY (method, pattern)
);

-- Response helpers

CREATE OR REPLACE FUNCTION site_code.res_template(
    p_name TEXT,
    p_ctx JSONB,
    p_status INT DEFAULT 200
) RETURNS site_code.http_response
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ('template', p_status, NULL, NULL, NULL, NULL, p_name, p_ctx, NULL, NULL)::site_code.http_response;
$$;

CREATE OR REPLACE FUNCTION site_code.res_redirect(
    p_location TEXT,
    p_set_cookie TEXT DEFAULT NULL
) RETURNS site_code.http_response
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ('redirect', 303, NULL, p_location, p_set_cookie, NULL, NULL, NULL, NULL, NULL)::site_code.http_response;
$$;

CREATE OR REPLACE FUNCTION site_code.res_text(
    p_status INT,
    p_content_type TEXT,
    p_body TEXT,
    p_cache_control TEXT DEFAULT NULL
) RETURNS site_code.http_response
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ('text', p_status, p_content_type, NULL, NULL, p_cache_control, NULL, NULL, p_body, NULL)::site_code.http_response;
$$;

CREATE OR REPLACE FUNCTION site_code.res_binary(
    p_status INT,
    p_content_type TEXT,
    p_body BYTEA,
    p_cache_control TEXT DEFAULT NULL
) RETURNS site_code.http_response
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ('binary', p_status, p_content_type, NULL, NULL, p_cache_control, NULL, NULL, NULL, p_body)::site_code.http_response;
$$;

CREATE OR REPLACE FUNCTION site_code.session_cookie(p_token TEXT)
RETURNS TEXT
LANGUAGE sql
STABLE
AS $$
    SELECT CASE
        WHEN current_setting('pg_server.secure_cookies', true) = 'on'
        THEN 'pg_session=' || p_token || '; Path=/; HttpOnly; SameSite=Lax; Secure; Max-Age=604800'
        ELSE 'pg_session=' || p_token || '; Path=/; HttpOnly; SameSite=Lax; Max-Age=604800'
    END;
$$;

CREATE OR REPLACE FUNCTION site_code.clear_session_cookie()
RETURNS TEXT
LANGUAGE sql
STABLE
AS $$
    SELECT CASE
        WHEN current_setting('pg_server.secure_cookies', true) = 'on'
        THEN 'pg_session=; Path=/; HttpOnly; SameSite=Lax; Secure; Max-Age=0'
        ELSE 'pg_session=; Path=/; HttpOnly; SameSite=Lax; Max-Age=0'
    END;
$$;

-- Route handlers

CREATE OR REPLACE FUNCTION site_code.sidebar_data(p_token TEXT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_me UUID;
    v_peers JSONB;
    v_recent_media JSONB;
    v_me_stats JSONB := jsonb_build_object('post_count', 0, 'following_count', 0, 'follower_count', 0);
BEGIN
    SELECT s.user_id INTO v_me
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    IF v_me IS NOT NULL THEN
        v_me_stats := jsonb_build_object(
            'post_count', (SELECT count(*) FROM site_data.posts WHERE author_id = v_me),
            'following_count', (SELECT count(*) FROM site_data.follows WHERE follower_id = v_me),
            'follower_count', (SELECT count(*) FROM site_data.follows WHERE following_id = v_me)
        );
    END IF;

    SELECT coalesce(jsonb_agg(item ORDER BY sort_followers DESC, sort_ts DESC), '[]'::jsonb)
    INTO v_peers
    FROM (
        SELECT
            (SELECT count(*) FROM site_data.follows f WHERE f.following_id = u.id) AS sort_followers,
            u.created_at AS sort_ts,
            jsonb_build_object(
                'handle', u.handle,
                'display_name', u.display_name,
                'follower_count', (SELECT count(*) FROM site_data.follows f WHERE f.following_id = u.id),
                'is_following', CASE
                    WHEN v_me IS NULL THEN false
                    ELSE EXISTS (
                        SELECT 1 FROM site_data.follows f
                        WHERE f.follower_id = v_me AND f.following_id = u.id
                    )
                END
            ) AS item
        FROM site_data.users u
        WHERE v_me IS NULL OR u.id <> v_me
        ORDER BY sort_followers DESC, u.created_at DESC
        LIMIT 8
    ) sub;

    SELECT coalesce(jsonb_agg(item ORDER BY sort_ts DESC), '[]'::jsonb)
    INTO v_recent_media
    FROM (
        SELECT
            p.created_at AS sort_ts,
            jsonb_build_object(
                'post_id', p.id,
                'media_id', p.media_id,
                'author_handle', u.handle
            ) AS item
        FROM site_data.posts p
        JOIN site_data.users u ON u.id = p.author_id
        WHERE p.media_id IS NOT NULL
        ORDER BY p.created_at DESC
        LIMIT 6
    ) sub;

    RETURN jsonb_build_object(
        'me', v_me_stats,
        'peers', v_peers,
        'recent_media', v_recent_media,
        'stats', jsonb_build_object(
            'routes', (SELECT count(*) FROM site_code.routes),
            'users', (SELECT count(*) FROM site_data.users),
            'posts', (SELECT count(*) FROM site_data.posts),
            'media_count', (SELECT count(*) FROM site_data.media),
            'media_kb', (SELECT coalesce(round(sum(octet_length(data)) / 1024.0), 0) FROM site_data.media)
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.render_feed_response(
    p_token TEXT,
    p_tab TEXT,
    p_error TEXT DEFAULT NULL,
    p_draft_body TEXT DEFAULT ''
) RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_user JSONB := site_code.auth_current_user(coalesce(p_token, ''));
    v_tab TEXT := CASE WHEN p_tab = 'following' AND v_user IS NOT NULL THEN 'following' ELSE 'all' END;
    v_posts JSONB := site_code.feed_list(coalesce(p_token, ''), v_tab, 50);
    v_sidebar JSONB := site_code.sidebar_data(coalesce(p_token, ''));
BEGIN
    RETURN site_code.res_template(
        'home.html',
        jsonb_build_object(
            'current_user', v_user,
            'tab', v_tab,
            'posts', v_posts,
            'sidebar', v_sidebar,
            'error', p_error,
            'draft_body', coalesce(p_draft_body, '')
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_home(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE sql
STABLE
AS $$
    SELECT site_code.render_feed_response(
        coalesce(req.cookies->>'pg_session', ''),
        coalesce(req.query->>'tab', 'all'),
        NULL,
        ''
    );
$$;

CREATE OR REPLACE FUNCTION site_code.route_post_create(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_body TEXT := coalesce(req.form->>'body', '');
    v_res JSONB;
BEGIN
    IF v_token = '' THEN
        RETURN site_code.res_redirect('/login');
    END IF;

    v_res := site_code.post_create(
        v_token,
        v_body,
        coalesce(req.file_content_type, ''),
        coalesce(req.file_bytes, ''::bytea)
    );

    IF coalesce((v_res->>'ok')::boolean, false) THEN
        RETURN site_code.res_redirect('/');
    END IF;

    RETURN site_code.render_feed_response(v_token, 'all', v_res->>'error', v_body);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_media(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_row RECORD;
BEGIN
    SELECT content_type, data
    INTO v_row
    FROM site_code.media_get(coalesce(req.params->>0, ''))
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'media not found');
    END IF;

    RETURN site_code.res_binary(
        200,
        v_row.content_type,
        v_row.data,
        'public, max-age=31536000, immutable'
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_signup_page(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF site_code.auth_current_user(coalesce(req.cookies->>'pg_session', '')) IS NOT NULL THEN
        RETURN site_code.res_redirect('/');
    END IF;

    RETURN site_code.res_template('signup.html', jsonb_build_object('current_user', NULL));
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_signup_submit(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_email TEXT := coalesce(req.form->>'email', '');
    v_handle TEXT := coalesce(req.form->>'handle', '');
    v_display TEXT := coalesce(req.form->>'display_name', '');
    v_password TEXT := coalesce(req.form->>'password', '');
    v_res JSONB := site_code.auth_signup(v_email, v_handle, v_display, v_password);
BEGIN
    IF coalesce((v_res->>'ok')::boolean, false) THEN
        RETURN site_code.res_redirect('/', site_code.session_cookie(v_res->>'token'));
    END IF;

    RETURN site_code.res_template(
        'signup.html',
        jsonb_build_object(
            'current_user', NULL,
            'error', v_res->>'error',
            'email', v_email,
            'handle', v_handle,
            'display_name', v_display
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_login_page(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF site_code.auth_current_user(coalesce(req.cookies->>'pg_session', '')) IS NOT NULL THEN
        RETURN site_code.res_redirect('/');
    END IF;

    RETURN site_code.res_template('login.html', jsonb_build_object('current_user', NULL));
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_login_submit(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_email TEXT := coalesce(req.form->>'email', '');
    v_password TEXT := coalesce(req.form->>'password', '');
    v_res JSONB := site_code.auth_login(v_email, v_password);
BEGIN
    IF coalesce((v_res->>'ok')::boolean, false) THEN
        RETURN site_code.res_redirect('/', site_code.session_cookie(v_res->>'token'));
    END IF;

    RETURN site_code.res_template(
        'login.html',
        jsonb_build_object(
            'current_user', NULL,
            'error', v_res->>'error',
            'email', v_email
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_logout(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
BEGIN
    IF v_token <> '' THEN
        PERFORM site_code.auth_logout(v_token);
    END IF;

    RETURN site_code.res_redirect('/login', site_code.clear_session_cookie());
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_asset(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_asset RECORD;
BEGIN
    SELECT content_type, body
    INTO v_asset
    FROM site_code.assets
    WHERE path = coalesce(req.params->>0, '')
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'asset not found');
    END IF;

    RETURN site_code.res_text(200, v_asset.content_type, v_asset.body);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_health(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT site_code.res_text(200, 'text/plain; charset=utf-8', 'ok');
$$;

-- Social functions (likes, nested comments, profiles, follows)

CREATE OR REPLACE FUNCTION site_code.safe_return_to(p_path TEXT, p_default TEXT DEFAULT '/')
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_path = '/' OR p_path ~ '^/[^/]' THEN p_path
        ELSE p_default
    END;
$$;

CREATE OR REPLACE FUNCTION site_code.post_like_toggle(p_token TEXT, p_post_id TEXT)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_user_id UUID;
    v_post_id UUID;
    v_deleted INT;
BEGIN
    SELECT s.user_id INTO v_user_id
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Unauthorized');
    END IF;

    BEGIN
        v_post_id := p_post_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Invalid post ID');
    END;

    DELETE FROM site_data.likes
    WHERE user_id = v_user_id AND post_id = v_post_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;

    IF v_deleted = 0 THEN
        IF NOT EXISTS (SELECT 1 FROM site_data.posts WHERE id = v_post_id) THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Post not found');
        END IF;

        INSERT INTO site_data.likes (user_id, post_id)
        VALUES (v_user_id, v_post_id)
        ON CONFLICT DO NOTHING;
    END IF;

    RETURN jsonb_build_object('ok', true);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.post_get(p_token TEXT, p_post_id TEXT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_me UUID;
    v_post_id UUID;
    v_post JSONB;
BEGIN
    BEGIN
        v_post_id := p_post_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN NULL;
    END;

    SELECT s.user_id INTO v_me
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    SELECT jsonb_build_object(
        'id', p.id,
        'author_id', u.id,
        'author_handle', u.handle,
        'author_display_name', u.display_name,
        'body', p.body,
        'media_id', p.media_id,
        'created_at', to_char(p.created_at AT TIME ZONE 'UTC', 'Mon DD, HH24:MI') || ' UTC',
        'like_count', (SELECT count(*) FROM site_data.likes l WHERE l.post_id = p.id),
        'comment_count', (SELECT count(*) FROM site_data.comments c WHERE c.post_id = p.id),
        'liked_by_me', CASE
            WHEN v_me IS NULL THEN false
            ELSE EXISTS (SELECT 1 FROM site_data.likes l WHERE l.post_id = p.id AND l.user_id = v_me)
        END
    )
    INTO v_post
    FROM site_data.posts p
    JOIN site_data.users u ON u.id = p.author_id
    WHERE p.id = v_post_id
    LIMIT 1;

    RETURN v_post;
END;
$$;

CREATE OR REPLACE FUNCTION site_code.comments_list(p_post_id TEXT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_post_id UUID;
    v_comments JSONB;
BEGIN
    BEGIN
        v_post_id := p_post_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN '[]'::jsonb;
    END;

    WITH RECURSIVE tree AS (
        SELECT
            c.id,
            c.parent_comment_id,
            c.author_id,
            c.body,
            c.created_at,
            0 AS depth,
            ARRAY[to_char(c.created_at AT TIME ZONE 'UTC', 'YYYYMMDDHH24MISSUS') || ':' || c.id::text] AS sort_path
        FROM site_data.comments c
        WHERE c.post_id = v_post_id
          AND c.parent_comment_id IS NULL

        UNION ALL

        SELECT
            c.id,
            c.parent_comment_id,
            c.author_id,
            c.body,
            c.created_at,
            t.depth + 1,
            t.sort_path || (to_char(c.created_at AT TIME ZONE 'UTC', 'YYYYMMDDHH24MISSUS') || ':' || c.id::text)
        FROM site_data.comments c
        JOIN tree t ON c.parent_comment_id = t.id
        WHERE t.depth < 10
    )
    SELECT coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', t.id,
                'parent_comment_id', t.parent_comment_id,
                'author_handle', u.handle,
                'author_display_name', u.display_name,
                'body', t.body,
                'created_at', to_char(t.created_at AT TIME ZONE 'UTC', 'Mon DD, HH24:MI') || ' UTC',
                'depth', t.depth,
                'indent', least(t.depth, 5) * 24
            )
            ORDER BY t.sort_path ASC
        ),
        '[]'::jsonb
    )
    INTO v_comments
    FROM tree t
    JOIN site_data.users u ON u.id = t.author_id;

    RETURN v_comments;
END;
$$;

CREATE OR REPLACE FUNCTION site_code.comment_create(
    p_token TEXT,
    p_post_id TEXT,
    p_parent_comment_id TEXT,
    p_body TEXT
) RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_user_id UUID;
    v_post_id UUID;
    v_parent_id UUID := NULL;
    v_body TEXT := btrim(coalesce(p_body, ''));
BEGIN
    SELECT s.user_id INTO v_user_id
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Please log in to comment.');
    END IF;

    BEGIN
        v_post_id := p_post_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Invalid post ID.');
    END;

    IF NOT EXISTS (SELECT 1 FROM site_data.posts WHERE id = v_post_id) THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Post not found.');
    END IF;

    IF length(v_body) = 0 OR length(v_body) > 500 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Comment must be between 1 and 500 characters.');
    END IF;

    IF nullif(btrim(coalesce(p_parent_comment_id, '')), '') IS NOT NULL THEN
        BEGIN
            v_parent_id := btrim(p_parent_comment_id)::uuid;
        EXCEPTION WHEN invalid_text_representation THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Invalid parent comment.');
        END;

        IF NOT EXISTS (
            SELECT 1 FROM site_data.comments
            WHERE id = v_parent_id AND post_id = v_post_id
        ) THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Parent comment not found.');
        END IF;
    END IF;

    INSERT INTO site_data.comments (post_id, parent_comment_id, author_id, body)
    VALUES (v_post_id, v_parent_id, v_user_id, v_body);

    RETURN jsonb_build_object('ok', true);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.profile_get(p_token TEXT, p_handle TEXT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_me UUID;
    v_user RECORD;
    v_posts JSONB;
BEGIN
    SELECT s.user_id INTO v_me
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    SELECT id, handle, display_name, bio
    INTO v_user
    FROM site_data.users
    WHERE lower(handle) = lower(coalesce(p_handle, ''))
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    SELECT coalesce(jsonb_agg(item ORDER BY sort_ts DESC), '[]'::jsonb)
    INTO v_posts
    FROM (
        SELECT
            p.created_at AS sort_ts,
            jsonb_build_object(
                'id', p.id,
                'author_id', v_user.id,
                'author_handle', v_user.handle,
                'author_display_name', v_user.display_name,
                'body', p.body,
                'media_id', p.media_id,
                'created_at', to_char(p.created_at AT TIME ZONE 'UTC', 'Mon DD, HH24:MI') || ' UTC',
                'like_count', (SELECT count(*) FROM site_data.likes l WHERE l.post_id = p.id),
                'comment_count', (SELECT count(*) FROM site_data.comments c WHERE c.post_id = p.id),
                'liked_by_me', CASE
                    WHEN v_me IS NULL THEN false
                    ELSE EXISTS (SELECT 1 FROM site_data.likes l WHERE l.post_id = p.id AND l.user_id = v_me)
                END
            ) AS item
        FROM site_data.posts p
        WHERE p.author_id = v_user.id
        ORDER BY p.created_at DESC
        LIMIT 50
    ) sub;

    RETURN jsonb_build_object(
        'profile', jsonb_build_object(
            'id', v_user.id,
            'handle', v_user.handle,
            'display_name', v_user.display_name,
            'bio', v_user.bio,
            'post_count', (SELECT count(*) FROM site_data.posts WHERE author_id = v_user.id),
            'follower_count', (SELECT count(*) FROM site_data.follows WHERE following_id = v_user.id),
            'following_count', (SELECT count(*) FROM site_data.follows WHERE follower_id = v_user.id),
            'is_self', (v_me IS NOT NULL AND v_me = v_user.id),
            'is_following', CASE
                WHEN v_me IS NULL THEN false
                ELSE EXISTS (
                    SELECT 1 FROM site_data.follows
                    WHERE follower_id = v_me AND following_id = v_user.id
                )
            END
        ),
        'posts', v_posts
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.follow_toggle(p_token TEXT, p_handle TEXT)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_me UUID;
    v_target UUID;
    v_deleted INT;
BEGIN
    SELECT s.user_id INTO v_me
    FROM site_data.sessions s
    WHERE s.token = p_token AND s.expires_at > now()
    LIMIT 1;

    IF v_me IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Unauthorized');
    END IF;

    SELECT id INTO v_target
    FROM site_data.users
    WHERE lower(handle) = lower(coalesce(p_handle, ''))
    LIMIT 1;

    IF v_target IS NULL OR v_target = v_me THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Cannot follow this user');
    END IF;

    DELETE FROM site_data.follows
    WHERE follower_id = v_me AND following_id = v_target;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;

    IF v_deleted = 0 THEN
        INSERT INTO site_data.follows (follower_id, following_id)
        VALUES (v_me, v_target)
        ON CONFLICT DO NOTHING;
    END IF;

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Social route handlers

CREATE OR REPLACE FUNCTION site_code.route_post_like(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_return_to TEXT := site_code.safe_return_to(coalesce(req.form->>'return_to', '/'), '/');
BEGIN
    IF v_token = '' THEN
        RETURN site_code.res_redirect('/login');
    END IF;

    PERFORM site_code.post_like_toggle(v_token, coalesce(req.params->>0, ''));
    RETURN site_code.res_redirect(v_return_to);
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_post_detail(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_post_id TEXT := coalesce(req.params->>0, '');
    v_post JSONB := site_code.post_get(v_token, v_post_id);
BEGIN
    IF v_post IS NULL THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'Post not found');
    END IF;

    RETURN site_code.res_template(
        'post.html',
        jsonb_build_object(
            'current_user', site_code.auth_current_user(v_token),
            'post', v_post,
            'comments', site_code.comments_list(v_post_id),
            'error', NULL
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_comment_create(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_post_id TEXT := coalesce(req.params->>0, '');
    v_res JSONB;
    v_post JSONB;
BEGIN
    IF v_token = '' THEN
        RETURN site_code.res_redirect('/login');
    END IF;

    v_res := site_code.comment_create(
        v_token,
        v_post_id,
        coalesce(req.form->>'parent_comment_id', ''),
        coalesce(req.form->>'body', '')
    );

    IF coalesce((v_res->>'ok')::boolean, false) THEN
        RETURN site_code.res_redirect('/posts/' || v_post_id);
    END IF;

    v_post := site_code.post_get(v_token, v_post_id);
    IF v_post IS NULL THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'Post not found');
    END IF;

    RETURN site_code.res_template(
        'post.html',
        jsonb_build_object(
            'current_user', site_code.auth_current_user(v_token),
            'post', v_post,
            'comments', site_code.comments_list(v_post_id),
            'error', v_res->>'error'
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_profile(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_data JSONB := site_code.profile_get(v_token, coalesce(req.params->>0, ''));
BEGIN
    IF v_data IS NULL THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'User not found');
    END IF;

    RETURN site_code.res_template(
        'profile.html',
        jsonb_build_object(
            'current_user', site_code.auth_current_user(v_token),
            'profile', v_data->'profile',
            'posts', v_data->'posts'
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION site_code.route_follow_toggle(req site_code.http_request)
RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_token TEXT := coalesce(req.cookies->>'pg_session', '');
    v_handle TEXT := coalesce(req.params->>0, '');
    v_return_to TEXT := site_code.safe_return_to(
        coalesce(req.form->>'return_to', '/u/' || v_handle),
        '/u/' || v_handle
    );
BEGIN
    IF v_token = '' THEN
        RETURN site_code.res_redirect('/login');
    END IF;

    PERFORM site_code.follow_toggle(v_token, v_handle);
    RETURN site_code.res_redirect(v_return_to);
END;
$$;

-- Central table-driven HTTP dispatcher

CREATE OR REPLACE FUNCTION site_code.handle_request(
    p_method TEXT,
    p_path TEXT,
    p_query_json TEXT,
    p_cookies_json TEXT,
    p_form_json TEXT,
    p_file_content_type TEXT,
    p_file_bytes BYTEA
) RETURNS site_code.http_response
LANGUAGE plpgsql
AS $$
DECLARE
    v_route RECORD;
    v_match TEXT[];
    v_req site_code.http_request;
    v_res site_code.http_response;
BEGIN
    SELECT method, pattern, handler_fn
    INTO v_route
    FROM site_code.routes
    WHERE method = upper(p_method)
      AND p_path ~ pattern
    ORDER BY priority ASC, length(pattern) DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN site_code.res_text(404, 'text/plain; charset=utf-8', 'Not Found');
    END IF;

    v_match := regexp_match(p_path, v_route.pattern);
    v_req := (
        upper(p_method),
        p_path,
        coalesce(to_jsonb(v_match), '[]'::jsonb),
        coalesce(nullif(p_query_json, '')::jsonb, '{}'::jsonb),
        coalesce(nullif(p_cookies_json, '')::jsonb, '{}'::jsonb),
        coalesce(nullif(p_form_json, '')::jsonb, '{}'::jsonb),
        coalesce(p_file_content_type, ''),
        coalesce(p_file_bytes, ''::bytea)
    )::site_code.http_request;

    EXECUTE format('SELECT * FROM site_code.%I($1)', v_route.handler_fn)
    INTO v_res
    USING v_req;

    RETURN v_res;
END;
$$;

-- Route table registrations

INSERT INTO site_code.routes (method, pattern, handler_fn, priority) VALUES
    ('GET',  '^/$',                       'route_home',           10),
    ('POST', '^/posts$',                  'route_post_create',    10),
    ('POST', '^/posts/([^/]+)/like$',     'route_post_like',      15),
    ('POST', '^/posts/([^/]+)/comments$', 'route_comment_create', 15),
    ('GET',  '^/posts/([^/]+)$',          'route_post_detail',    20),
    ('POST', '^/u/([^/]+)/follow$',       'route_follow_toggle',  15),
    ('GET',  '^/u/([^/]+)$',              'route_profile',        20),
    ('GET',  '^/media/([^/]+)$',          'route_media',          20),
    ('GET',  '^/signup$',                 'route_signup_page',    10),
    ('POST', '^/signup$',                 'route_signup_submit',  10),
    ('GET',  '^/login$',                  'route_login_page',     10),
    ('POST', '^/login$',                  'route_login_submit',   10),
    ('POST', '^/logout$',                 'route_logout',         10),
    ('GET',  '^/assets/(.+)$',            'route_asset',          20),
    ('GET',  '^/health$',                 'route_health',         10)
ON CONFLICT (method, pattern) DO UPDATE
SET handler_fn = EXCLUDED.handler_fn,
    priority = EXCLUDED.priority;
