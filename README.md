# Mug ☕ — a menu bar personal assistant for macOS

**Mug** is a native macOS app that lives in the menu bar. Its icon is a coffee mug
that **fills up as you complete the day's tasks** and **puffs steam** when an event
is coming up.

Click the icon (or open the main window) to get:

1. **Today's tasks** — list, check off, add, delete.
2. **Today's agenda** — events, with a countdown to the next one.
3. **Quick capture** — a global shortcut (`⌥Space`) opens a floating box; natural
   language like *"call the dentist friday 3pm"* becomes a task or an event.
4. **AI chat** — ask about your day and request actions (*"create a task to review
   the contract"*).

All data lives in a **Swift (Vapor) backend** with SQLite. The AI is **Claude
(Anthropic API)**, called **only from the backend** — the key never reaches the app.

> **Language:** the app UI and the AI assistant reply in **Brazilian Portuguese
> (pt-BR)** by design. The code (type/function/variable names) is in English.

![Menu bar mug icon states](docs/mug_icons.png)

---

## Quick start

```bash
git clone https://github.com/agnesmaia/mug.git && cd mug
./setup.sh          # generates the token, writes Backend/.env, configures the app
```

`setup.sh` generates an `API_TOKEN`, writes it to `Backend/.env`, seeds the token
into the Keychain (so the app finds it), and optionally stores your Anthropic key.
Then:

```bash
# terminal 1 — backend
cd Backend && swift run                 # http://127.0.0.1:8080

# terminal 2 — app
./package-app.sh && open Mug.app        # builds and opens Mug.app
```

That's it. The sections below cover each step and manual configuration.

---

## Requirements

- macOS 14+
- Xcode 16+ / Swift 6 (tested with Swift 6.3)
- An Anthropic API key (optional — without it, capture falls back to a plain task
  and chat is unavailable)

## Layout

```
mug/
├── MugKit/     # shared package (DTOs), no dependencies
├── Backend/    # Vapor 4 + Fluent + SQLite server
└── MacApp/     # menu bar + window app (SwiftPM executable)
```

---

## 1. Configure the backend

```bash
cd Backend
cp .env.example .env     # or let ./setup.sh do it for you
# edit .env:
#   API_TOKEN=<a-strong-token>       (required)
#   ANTHROPIC_API_KEY=<your-key>     (optional)
#   CLAUDE_MODEL=claude-sonnet-5-5
#   DATABASE_PATH=db.sqlite
#   PORT=8080
```

> **Generating a token:** any secret string works, e.g. `openssl rand -hex 24`.

Env vars can come from `.env` (loaded automatically by Vapor) or the environment.

### Run

```bash
cd Backend
swift run           # starts at http://127.0.0.1:8080
curl http://127.0.0.1:8080/health   # {"status":"ok"}
```

Migrations run automatically on boot. The database lives at `DATABASE_PATH`.

### Tests

```bash
cd Backend && swift test
```

---

## 2. Running the app

The app is a SwiftPM executable, but a menu bar app (MenuBarExtra) and global
shortcuts only work reliably from a real `.app` bundle — not from the bare
`swift run` binary. Build the bundle and open it:

```bash
cd mug
./package-app.sh        # builds Mug.app (re-run after code changes)
open Mug.app
```

The main window opens, the mug shows up in the menu bar, and the app appears in
the Dock. Closing the window does not quit the app (it stays in the menu bar);
clicking the Dock icon reopens it.

On first launch, open **Settings** (gear icon):

- **Backend URL** — defaults to `http://127.0.0.1:8080`.
- **API token** — the same `API_TOKEN` as the backend (stored in the **Keychain**).
- **Quick capture shortcut** — defaults to `⌥Space`, rebindable.
- **Test connection** — calls `/health` and `/api/today`.

> You can also generate the app icon with `./make-icon.sh` (a colored coffee mug);
> `package-app.sh` embeds it.

---

## 3. Package as a `.app` (details)

`package-app.sh` assembles `Mug.app` with an `Info.plist` (ATS exception for
`localhost`, bundled resources, ad-hoc signed). To build from Xcode instead:

```bash
cd MacApp && open Package.swift
```

Select the **Mug** scheme, set a signing team, and use *Product → Archive*.

---

## 4. Hosting the backend

To stop running the backend locally, see **[DEPLOY.md](DEPLOY.md)** — Docker-based
deploy to Fly.io / Railway / Render / a VPS. Then point the app's URL at the
server (still single-user, with the fixed token).

---

## Implementation notes

- **Dates:** everything is ISO 8601 on the wire. Backend and app both use
  `.iso8601` on `JSONEncoder/Decoder`. The client always sends the start/end of the
  local day; the backend does not decide the time zone.
- **Security:** the Anthropic key only exists in the backend; the app token is kept
  in the Keychain. `.env` and `db.sqlite` are gitignored.
- **Swift 6 strict concurrency** is on. The few `@unchecked Sendable` uses (Fluent
  models, `LiveClaudeClient`) are justified in comments — scoped to a single request.
- **Versions:** built against Vapor 4, Fluent 4, `KeyboardShortcuts` 2.x and the
  Anthropic Messages API (`anthropic-version: 2023-06-01`).

## Out of scope (v1)

Google Calendar/Notion/Reminders sync, multiple users, cloud deploy with auth,
HTTPS, persistent chat history, system notifications and Pomodoro — the code is
designed to grow into these later.

> **Auth:** Mug uses a fixed shared bearer token, fine for local single-user use.
> Each person generates their own — it's never committed. For multi-user/cloud, the
> path would be login + short-lived tokens (OAuth/PKCE + JWT).

## License

[MIT](LICENSE).
