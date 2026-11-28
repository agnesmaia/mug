# Hospedar o backend do Mug ☕

Guia para subir o backend num servidor e parar de rodá-lo localmente. Ainda é
**single-user** (token fixo) — sem login. O app passa a apontar para a URL do servidor.

> O `Dockerfile` e o `fly.toml` já estão no repositório. O contexto de build é a
> **raiz** do repo (o Dockerfile precisa de `MugKit/` e `Backend/`).

---

## Opção A — Fly.io (recomendada, tem free-tier)

Pré-requisitos: conta no Fly.io e o `flyctl` (`brew install flyctl`), depois `fly auth login`.

### 1. Escolher um nome e região
Edite o `fly.toml` e troque `app = "mug-backend"` por um nome único seu
(ex.: `mug-backend-agnes`). Região `gru` = São Paulo.

### 2. Criar o app e o volume (uma vez)
```bash
cd /Users/agnesmaia/conductor/workspaces/mug/warsaw
fly apps create mug-backend-agnes          # mesmo nome do fly.toml
fly volumes create mug_data --region gru --size 1
```

### 3. Definir os secrets
```bash
# gere um token forte (o MESMO vai no app depois)
TOKEN=$(openssl rand -hex 24)
echo "Seu API_TOKEN: $TOKEN"   # anote

fly secrets set API_TOKEN="$TOKEN"
fly secrets set ANTHROPIC_API_KEY="sk-ant-..."   # opcional (chat/captura com IA)
fly secrets set CLAUDE_MODEL="claude-sonnet-5-5"
```
> O backend **não sobe** sem `API_TOKEN`. Os secrets ficam só no servidor.

### 4. Deploy
```bash
fly deploy
```
No fim ele mostra a URL, algo como `https://mug-backend-agnes.fly.dev`.

### 5. Testar
```bash
curl https://mug-backend-agnes.fly.dev/health      # {"status":"ok"}
```

### 6. Apontar o app para o servidor
No Mug: **Configurações** →
- **URL do backend:** `https://mug-backend-agnes.fly.dev`
- **Token da API:** o mesmo `$TOKEN` do passo 3
- Clique **Testar conexão**.

Pronto — não precisa mais rodar o backend local. HTTPS não exige exceção de ATS.

---

## Opção B — Railway / Render

Ambos buildam pelo `Dockerfile` automaticamente:

1. Crie um projeto novo apontando para este repositório (ou faça deploy via CLI).
2. **Build:** detecta o `Dockerfile` na raiz.
3. **Variáveis/Secrets:** `API_TOKEN`, `ANTHROPIC_API_KEY`, `CLAUDE_MODEL`.
   - Deixe o `PORT` que a plataforma injeta (o backend lê `PORT` do ambiente).
4. **Disco persistente:** monte um volume e aponte `DATABASE_PATH` para ele
   (ex.: `/data/db.sqlite`). Sem volume, o `db.sqlite` some a cada deploy.
5. Pegue a URL pública e configure no app (igual ao passo 6 acima).

---

## Opção C — VPS próprio (Hetzner, DigitalOcean, etc.)

```bash
# no servidor, com Docker instalado e o repo clonado:
docker build -t mug-backend .
docker volume create mug_data
docker run -d --name mug --restart unless-stopped \
  -p 8080:8080 \
  -e API_TOKEN="seu-token" \
  -e ANTHROPIC_API_KEY="sk-ant-..." \
  -v mug_data:/data \
  mug-backend
```
Coloque um reverse proxy (Caddy/Nginx) na frente para ter HTTPS num domínio seu.

---

## Observações

- **Custo da IA:** toda chamada ao chat/captura usa **seus** créditos da Anthropic.
  Como é só você, tudo bem — mas é algo a controlar se um dia abrir para outros
  usuários (aí entra a Etapa 2: login + limites por usuário).
- **Backup:** o estado todo é o arquivo `db.sqlite` no volume. Dá para baixar/backupear
  (no Fly: `fly ssh console` e copiar `/data/db.sqlite`).
- **Dormir quando ocioso:** no `fly.toml`, `min_machines_running = 0` faz a máquina
  dormir e acordar no primeiro acesso (economiza, com um pequeno atraso no 1º request).
  Para resposta sempre instantânea, use `min_machines_running = 1`.
- **Rodar local ainda funciona:** basta apontar a URL do app de volta para
  `http://127.0.0.1:8080` e subir o backend com `swift run`.
