# Mug ☕ — assistente pessoal na barra de menus (macOS)

**Mug** é um app nativo de macOS que vive só na barra de menus (sem ícone no Dock).
O ícone é uma caneca de café que **esvazia** conforme você conclui as tarefas do dia
e **solta fumacinha** quando há um compromisso chegando.

Ao clicar no ícone, abre um painel com:

1. **Tarefas do dia** — listar, marcar como feita, adicionar, apagar.
2. **Agenda do dia** — compromissos de hoje com contagem regressiva para o próximo.
3. **Captura rápida** — atalho global (`⌥Espaço`) abre uma caixinha; texto em linguagem
   natural ("ligar pro dentista sexta 15h") vira tarefa ou compromisso.
4. **Chat com IA** — pergunte sobre o dia e peça ações ("cria uma tarefa pra revisar o contrato").

Os dados ficam num **backend próprio em Swift (Vapor)** com SQLite. A IA é o **Claude
(API da Anthropic)**, chamada **apenas pelo backend** — a chave nunca vai para o app.

![Estados do ícone da caneca](docs/mug_icons.png)

---

## Começando rápido

```bash
git clone <este-repo> mug && cd mug
./setup.sh          # gera o token, escreve Backend/.env e configura o app
```

O `setup.sh` gera um `API_TOKEN`, grava em `Backend/.env`, semeia o token no
Keychain (pra o app já encontrar) e, se você quiser, guarda a chave da Anthropic.
Depois, em dois terminais:

```bash
cd Backend && swift run    # sobe o backend em http://127.0.0.1:8080
cd MacApp  && swift run    # a caneca aparece na barra de menus, já configurada
```

É isso. As seções abaixo detalham cada passo e a configuração manual, caso prefira.

## Requisitos

- macOS 14+
- Xcode 16+ / Swift 6 (testado com Swift 6.3)
- Uma chave da Anthropic (opcional — sem ela, a captura usa um fallback e o chat fica indisponível)

## Estrutura

```
mug/
├── MugKit/     # pacote compartilhado (DTOs), sem dependências
├── Backend/    # servidor Vapor 4 + Fluent + SQLite
└── MacApp/     # app da barra de menus (executável SwiftPM)
```

---

## 1. Configurar o backend

```bash
cd Backend
cp .env.example .env     # ou deixe o ./setup.sh fazer isso por você
# edite o .env:
#   API_TOKEN=<um-token-forte>       (obrigatório)
#   ANTHROPIC_API_KEY=<sua-chave>    (opcional)
#   CLAUDE_MODEL=claude-sonnet-5-5
#   DATABASE_PATH=db.sqlite
#   PORT=8080
```

> **Gerando um token:** qualquer string secreta serve. Ex.: `openssl rand -hex 24`.

As variáveis podem vir do `.env` (carregado automaticamente pelo Vapor) ou do ambiente.

### Rodar

```bash
cd Backend
swift run           # sobe em http://127.0.0.1:8080
curl http://127.0.0.1:8080/health   # {"status":"ok"}
```

As migrations rodam sozinhas no boot. O banco fica em `DATABASE_PATH`.

### Testes

```bash
cd Backend && swift test
```

---

## 2. Rodar o app

```bash
cd MacApp
swift run           # aparece só o ícone da caneca na barra de menus
```

Na primeira vez, abra as **Configurações** (ícone de engrenagem no painel):

- **URL do backend** — padrão `http://127.0.0.1:8080`.
- **Token da API** — o mesmo `API_TOKEN` do backend (guardado no **Keychain**).
- **Atalho da captura rápida** — padrão `⌥Espaço`, reconfigurável.
- **Testar conexão** — chama `/health` e `/api/today`.

### Mudar o atalho

Em Configurações → *Captura rápida*, clique no gravador de atalho e tecle a nova combinação.

---

## 3. Empacotar como `.app` (opcional)

O `MacApp` roda direto com `swift run`, mas alguns recursos (abrir ao iniciar sessão via
`SMAppService`) só funcionam com um bundle `.app` assinado.

**Opção simples (Xcode):**

```bash
cd MacApp && open Package.swift
```

No Xcode, selecione o scheme **Mug**, defina um time de assinatura e use
*Product → Archive* (ou *Product → Build*). Ajuste o `Info.plist` do target com:

- `LSUIElement = YES` — esconde o app do Dock (equivale ao `.accessory`).
- Exceção de ATS para `localhost`/`127.0.0.1`, já que o backend é HTTP:

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSExceptionDomains</key>
  <dict>
    <key>127.0.0.1</key>
    <dict>
      <key>NSExceptionAllowsInsecureHTTPLoads</key><true/>
    </dict>
    <key>localhost</key>
    <dict>
      <key>NSExceptionAllowsInsecureHTTPLoads</key><true/>
    </dict>
  </dict>
</dict>
```

> Rodando como executável SwiftPM (`swift run`) **não** há problema de ATS com
> `127.0.0.1`; a exceção acima só é necessária no bundle `.app`.

---

## 4. Deixar o backend rodando em segundo plano (launchd)

Crie `~/Library/LaunchAgents/com.mug.backend.plist` (ajuste os caminhos):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.mug.backend</string>
  <key>ProgramArguments</key>
  <array>
    <string>/caminho/para/mug/Backend/.build/release/App</string>
    <string>serve</string>
  </array>
  <key>WorkingDirectory</key><string>/caminho/para/mug/Backend</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>API_TOKEN</key><string>SEU_TOKEN</string>
    <key>ANTHROPIC_API_KEY</key><string>SUA_CHAVE</string>
    <key>CLAUDE_MODEL</key><string>claude-sonnet-5-5</string>
    <key>DATABASE_PATH</key><string>/caminho/para/mug/Backend/db.sqlite</string>
    <key>PORT</key><string>8080</string>
  </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>/tmp/mug-backend.out.log</string>
  <key>StandardErrorPath</key><string>/tmp/mug-backend.err.log</string>
</dict>
</plist>
```

Compile em release e carregue:

```bash
cd Backend && swift build -c release
launchctl load ~/Library/LaunchAgents/com.mug.backend.plist
```

---

## Notas de implementação

- **Datas:** no fio, tudo em ISO 8601. Backend e app usam `.iso8601` no `JSONEncoder/Decoder`.
  O cliente sempre envia o início/fim do dia local; o backend não decide fuso.
- **Segurança:** a chave da Anthropic existe só no backend; o token do app fica no Keychain.
  `.env` e `db.sqlite` estão no `.gitignore`.
- **Concorrência estrita do Swift 6** ligada. Os poucos `@unchecked Sendable` (modelos Fluent,
  `LiveClaudeClient`) têm justificativa em comentário: são usados só no escopo de uma request.
- **Versões:** este projeto segue a documentação atual de Vapor 4, Fluent 4,
  `KeyboardShortcuts` 2.x e a Messages API da Anthropic (`anthropic-version: 2023-06-01`).
  Se alguma dessas APIs mudar, siga a versão vigente.

## Fora do escopo da v1

Sincronização com Google Calendar/Notion/Lembretes, múltiplos usuários, deploy em nuvem,
HTTPS, histórico de chat persistente, notificações do sistema e Pomodoro — o código foi
desenhado para acomodar essas extensões depois.

> **Autenticação:** o Mug usa um token fixo compartilhado (Bearer), adequado para uso
> local single-user. Cada pessoa gera o seu — ele nunca é commitado. Para multiusuário/
> nuvem, o caminho seria login + tokens de curta duração (OAuth/PKCE + JWT).

## Hospedar o backend

Para parar de rodar o backend localmente, veja **[DEPLOY.md](DEPLOY.md)** — deploy
com Docker no Fly.io / Railway / Render / VPS. Depois é só apontar a URL do app
para o servidor (ainda single-user, com token fixo).

## Licença

[MIT](LICENSE).
