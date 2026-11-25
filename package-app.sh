#!/usr/bin/env bash
#
# Empacota o Mug como um Mug.app de verdade (com Info.plist e LSUIElement).
#
# Apps de barra de menus (MenuBarExtra) e atalhos globais só funcionam de forma
# confiável a partir de um bundle .app — não do executável cru do `swift run`.
#
# Uso:  ./package-app.sh          # build release (padrão)
#       ./package-app.sh debug    # build debug (mais rápido)
#
set -euo pipefail

CONFIG="${1:-release}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$SCRIPT_DIR/MacApp"
OUT="$SCRIPT_DIR/Mug.app"

echo "☕ Empacotando o Mug ($CONFIG)..."
cd "$APP_DIR"
swift build -c "$CONFIG"

BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
BIN="$BIN_DIR/Mug"
if [ ! -x "$BIN" ]; then
  echo "✗ Binário não encontrado em $BIN"; exit 1
fi

# (Re)cria a estrutura do bundle.
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"

cp "$BIN" "$OUT/Contents/MacOS/Mug"

# Copia os bundles de recurso das dependências (ex.: KeyboardShortcuts).
for bundle in "$BIN_DIR"/*.bundle; do
  [ -e "$bundle" ] || continue
  cp -R "$bundle" "$OUT/Contents/Resources/"
done

# Ícone do app (gerado por make-icon.sh), se existir.
ICON="$APP_DIR/Mug.icns"
if [ -f "$ICON" ]; then
  cp "$ICON" "$OUT/Contents/Resources/Mug.icns"
fi

cat > "$OUT/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Mug</string>
  <key>CFBundleDisplayName</key><string>Mug</string>
  <key>CFBundleIdentifier</key><string>com.mug.app</string>
  <key>CFBundleExecutable</key><string>Mug</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleIconFile</key><string>Mug</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHighResolutionCapable</key><true/>
  <!-- App completo: aparece no Dock e tem janela principal, além da barra de menus. -->
  <!-- O backend é HTTP em localhost; libera a conexão insegura só para ele. -->
  <key>NSAppTransportSecurity</key>
  <dict>
    <key>NSExceptionDomains</key>
    <dict>
      <key>127.0.0.1</key>
      <dict><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict>
      <key>localhost</key>
      <dict><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict>
    </dict>
  </dict>
</dict>
</plist>
PLIST

# Assinatura ad-hoc (suficiente pra rodar localmente).
codesign --force --deep --sign - "$OUT" >/dev/null 2>&1 || true

echo "✅ Criado: $OUT"
echo
echo "Para rodar:  open \"$OUT\""
echo "(abre a janela principal + a caneca na barra de menus)"
