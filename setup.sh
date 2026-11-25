#!/usr/bin/env bash
#
# Mug ☕ — configuração em um comando.
#
# Gera (ou reaproveita) o API_TOKEN, escreve Backend/.env e semeia o token no
# Keychain pra que o app já encontre na primeira abertura. Opcionalmente pede a
# chave da Anthropic pra habilitar chat e captura inteligente.
#
# Uso:  ./setup.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/Backend/.env"
EXAMPLE_FILE="$SCRIPT_DIR/Backend/.env.example"

# Serviço/conta que o app usa pra ler o token do Keychain (ver Keychain.swift).
KEYCHAIN_SERVICE="com.mug.app"
KEYCHAIN_ACCOUNT="api-token"

echo "☕ Configurando o Mug..."
echo

# 1) API_TOKEN — reaproveita o do .env se já existir, senão gera um novo.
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
  echo "→ Gerado um novo API_TOKEN."
else
  echo "→ Reaproveitando o API_TOKEN existente em Backend/.env."
fi

# 2) ANTHROPIC_API_KEY — opcional.
EXISTING_KEY=""
if [ -f "$ENV_FILE" ]; then
  EXISTING_KEY="$(grep -E '^ANTHROPIC_API_KEY=' "$ENV_FILE" | head -1 | cut -d= -f2- || true)"
fi

echo
echo "Chave da Anthropic (opcional) — habilita o chat e a captura inteligente."
echo "Pegue em https://console.anthropic.com → Settings → API Keys. Deixe vazio pra pular."
if [ -n "$EXISTING_KEY" ]; then
  echo "(já existe uma chave no .env; deixe vazio pra mantê-la)"
fi
printf "ANTHROPIC_API_KEY: "
read -r INPUT_KEY || INPUT_KEY=""
ANTHROPIC_API_KEY="${INPUT_KEY:-$EXISTING_KEY}"

# Mantém os demais valores do .env (ou cai nos padrões do .env.example).
CLAUDE_MODEL="claude-sonnet-5-5"
DATABASE_PATH="db.sqlite"
PORT="8080"
if [ -f "$ENV_FILE" ]; then
  CLAUDE_MODEL="$(grep -E '^CLAUDE_MODEL=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$CLAUDE_MODEL")"
  DATABASE_PATH="$(grep -E '^DATABASE_PATH=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$DATABASE_PATH")"
  PORT="$(grep -E '^PORT=' "$ENV_FILE" | head -1 | cut -d= -f2- || echo "$PORT")"
fi

# 3) Escreve o Backend/.env.
cat > "$ENV_FILE" <<EOF
API_TOKEN=$API_TOKEN
ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY
CLAUDE_MODEL=$CLAUDE_MODEL
DATABASE_PATH=$DATABASE_PATH
PORT=$PORT
EOF
echo
echo "→ Backend/.env escrito."

# 4) Semeia o token no Keychain do usuário (o app lê daqui).
if command -v security >/dev/null 2>&1; then
  security add-generic-password \
    -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w "$API_TOKEN" -U -A >/dev/null 2>&1
  echo "→ Token semeado no Keychain (serviço $KEYCHAIN_SERVICE)."
else
  echo "⚠️  'security' não encontrado — cole o token manualmente no app (Configurações → Token da API)."
fi

echo
echo "✅ Pronto! Agora, em dois terminais:"
echo "   1)  cd Backend && swift run"
echo "   2)  cd MacApp  && swift run"
echo
echo "O app aparece como uma caneca na barra de menus. A URL padrão"
echo "(http://127.0.0.1:$PORT) e o token já estão configurados."
if [ -z "$ANTHROPIC_API_KEY" ]; then
  echo
  echo "ℹ️  Sem chave da Anthropic: a captura cria tarefas simples e o chat fica desligado."
  echo "   Rode ./setup.sh de novo quando quiser adicioná-la."
fi
