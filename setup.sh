#!/usr/bin/env bash
#
# Mug ☕ — one-command setup.
#
# Generates (or reuses) the API_TOKEN, writes Backend/.env, and seeds the token
# into the Keychain so the app finds it on first launch. Optionally asks for the
# Anthropic key to enable chat and smart capture.
#
# Usage:  ./setup.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/Backend/.env"
EXAMPLE_FILE="$SCRIPT_DIR/Backend/.env.example"

# Service/account the app uses to read the token from the Keychain (see Keychain.swift).
KEYCHAIN_SERVICE="com.mug.app"
KEYCHAIN_ACCOUNT="api-token"

echo "☕ Setting up Mug..."
echo

# 1) API_TOKEN — reuse the one in .env if present, otherwise generate a new one.
API_TOKEN=""
if [ -f "$ENV_FILE" ]; then
  API_TOKEN="$(grep -E '^API_TOKEN=' "$ENV_FILE" | head -1 | cut -d= -f2- || true)"
fi

if [ -z "$API_TOKEN" ]; then
  if command -v openssl >/dev/null 2>&1; then
    API_TOKEN="$(openssl rand -hex 24)"
  else
    API_TOKEN="$(head -c 48 /dev/urandom | xxd -p | tr -d '\n')"
  fi
  echo "→ Generated a new API_TOKEN."
else
  echo "→ Reusing the existing API_TOKEN from Backend/.env."
fi

# 2) ANTHROPIC_API_KEY — optional.
EXISTING_KEY=""
if [ -f "$ENV_FILE" ]; then
  EXISTING_KEY="$(grep -E '^ANTHROPIC_API_KEY=' "$ENV_FILE" | head -1 | cut -d= -f2- || true)"
fi

echo
echo "Anthropic API key (optional) — enables chat and smart capture."
echo "Get one at https://console.anthropic.com → Settings → API Keys. Leave empty to skip."
if [ -n "$EXISTING_KEY" ]; then
  echo "(a key already exists in .env; leave empty to keep it)"
fi
printf "ANTHROPIC_API_KEY: "
read -r INPUT_KEY || INPUT_KEY=""
ANTHROPIC_API_KEY="${INPUT_KEY:-$EXISTING_KEY}"

# Keep the other .env values (or fall back to the .env.example defaults).
CLAUDE_MODEL="claude-sonnet-5-5"
DATABASE_PATH="db.sqlite"
PORT="8080"
if [ -f "$ENV_FILE" ]; then
  CLAUDE_MODEL="$(grep -E '^CLAUDE_MODEL=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$CLAUDE_MODEL")"
  DATABASE_PATH="$(grep -E '^DATABASE_PATH=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$DATABASE_PATH")"
  PORT="$(grep -E '^PORT=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$PORT")"
fi

# 3) Write Backend/.env.
cat > "$ENV_FILE" <<EOF
API_TOKEN=$API_TOKEN
ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY
CLAUDE_MODEL=$CLAUDE_MODEL
DATABASE_PATH=$DATABASE_PATH
PORT=$PORT
EOF
echo
echo "→ Wrote Backend/.env."

# 4) Seed the token into the user's Keychain (the app reads it from here).
if command -v security >/dev/null 2>&1; then
  security add-generic-password \
    -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w "$API_TOKEN" -U -A >/dev/null 2>&1
  echo "→ Seeded the token into the Keychain (service $KEYCHAIN_SERVICE)."
else
  echo "⚠️  'security' not found — paste the token manually in the app (Settings → API token)."
fi

echo
echo "✅ Done! Now, in two terminals:"
echo "   1)  cd Backend && swift run"
echo "   2)  ./package-app.sh && open Mug.app"
echo
echo "The app opens its window and a coffee mug shows up in the menu bar. The default"
echo "URL (http://127.0.0.1:$PORT) and the token are already configured."
if [ -z "$ANTHROPIC_API_KEY" ]; then
  echo
  echo "ℹ️  Without an Anthropic key: capture creates plain tasks and chat is disabled."
  echo "   Run ./setup.sh again whenever you want to add one."
fi
