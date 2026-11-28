# Hosting the Mug backend ☕

A guide to running the backend on a server so you no longer run it locally. It's
still **single-user** (fixed token) — no login. The app just points at the server URL.

> The `Dockerfile` and `fly.toml` are already in the repo. The build context is the
> **repo root** (the Dockerfile needs both `MugKit/` and `Backend/`).

---

## Option A — Fly.io (recommended, has a free tier)

Prerequisites: a Fly.io account and `flyctl` (`brew install flyctl`), then `fly auth login`.

### 1. Pick a name and region
Edit `fly.toml` and change `app = "mug-backend"` to a unique name of your own
(e.g. `mug-backend-yourname`). Region `gru` = São Paulo.

### 2. Create the app and volume (once)
```bash
cd mug
fly apps create mug-backend-yourname          # same name as in fly.toml
fly volumes create mug_data --region gru --size 1
```

### 3. Set the secrets
```bash
# generate a strong token (the SAME one goes into the app later)
TOKEN=$(openssl rand -hex 24)
echo "Your API_TOKEN: $TOKEN"   # save it

fly secrets set API_TOKEN="$TOKEN"
fly secrets set ANTHROPIC_API_KEY="sk-ant-..."   # optional (AI chat/capture)
fly secrets set CLAUDE_MODEL="claude-sonnet-5-5"
```
> The backend **won't start** without `API_TOKEN`. Secrets stay only on the server.

### 4. Deploy
```bash
fly deploy
```
At the end it prints the URL, something like `https://mug-backend-yourname.fly.dev`.

### 5. Test
```bash
curl https://mug-backend-yourname.fly.dev/health      # {"status":"ok"}
```

### 6. Point the app at the server
In Mug: **Settings** →
- **Backend URL:** `https://mug-backend-yourname.fly.dev`
- **API token:** the same `$TOKEN` from step 3
- Click **Test connection**.

Done — no more running the backend locally. HTTPS needs no ATS exception.

---

## Option B — Railway / Render

Both build from the `Dockerfile` automatically:

1. Create a new project pointing at this repository (or deploy via CLI).
2. **Build:** detects the `Dockerfile` at the root.
3. **Variables/Secrets:** `API_TOKEN`, `ANTHROPIC_API_KEY`, `CLAUDE_MODEL`.
   - Keep the `PORT` the platform injects (the backend reads `PORT` from the env).
4. **Persistent disk:** mount a volume and point `DATABASE_PATH` at it
   (e.g. `/data/db.sqlite`). Without a volume, `db.sqlite` is lost on each deploy.
5. Grab the public URL and set it in the app (same as step 6 above).

---

## Option C — Your own VPS (Hetzner, DigitalOcean, etc.)

```bash
# on the server, with Docker installed and the repo cloned:
docker build -t mug-backend .
docker volume create mug_data
docker run -d --name mug --restart unless-stopped \
  -p 8080:8080 \
  -e API_TOKEN="your-token" \
  -e ANTHROPIC_API_KEY="sk-ant-..." \
  -v mug_data:/data \
  mug-backend
```
Put a reverse proxy (Caddy/Nginx) in front for HTTPS on your own domain.

---

## Notes

- **AI cost:** every chat/capture call uses **your** Anthropic credits. Since it's
  just you, that's fine — but it's something to control if you ever open it up to
  other users (that's Stage 2: login + per-user limits).
- **Backup:** the entire state is the `db.sqlite` file on the volume. You can
  download/back it up (on Fly: `fly ssh console` and copy `/data/db.sqlite`).
- **Sleep when idle:** in `fly.toml`, `min_machines_running = 0` lets the machine
  sleep and wake on the first request (cheaper, with a small cold-start delay). For
  always-instant responses, use `min_machines_running = 1`.
- **Running locally still works:** just point the app URL back at
  `http://127.0.0.1:8080` and start the backend with `swift run`.
