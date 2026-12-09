#!/usr/bin/env bash
# Monta o MNote2.app e o .dmg a partir do binário macOS já compilado.
# Os arquivos de dados (.dci, listas, temas, run_python.sh) ficam ao lado do
# executável em Contents/MacOS, como no Linux (/usr/bin), porque o editor os
# procura na pasta do executável.
#
# Uso: scripts/build_macapp.sh <binario_MNote2> <arquitetura> [saida]
#   arquitetura: x86_64 ou arm64 (só entra no nome do .dmg)
#   saida: diretório onde o .dmg é gravado (padrão: dist/)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BINARY="${1:?informe o binário compilado}"
ARCH="${2:?informe a arquitetura (x86_64 ou arm64)}"
OUTDIR="${3:-$ROOT/dist}"

VERSION="$(sed -n "s/.*MNOTE_APP_VERSION *= *'\([0-9.]*\)'.*/\1/p" "$ROOT/src/mnote_version.pas")"
[ -n "$VERSION" ] || { echo "versão não encontrada em src/mnote_version.pas" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/MNote2.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

install -m 0755 "$BINARY" "$APP/Contents/MacOS/MNote2"
for f in c.dci delphi32.dci python.dci sql.dci \
         clist.txt javalist.txt pascallist.txt phplist.txt pythonlist.txt sqllist.txt; do
  [ -f "$ROOT/src/$f" ] && install -m 0644 "$ROOT/src/$f" "$APP/Contents/MacOS/$f"
done
install -m 0755 "$ROOT/src/run_python.sh" "$APP/Contents/MacOS/run_python.sh"
if [ -d "$ROOT/themes" ]; then
  mkdir -p "$APP/Contents/MacOS/themes"
  install -m 0644 "$ROOT"/themes/*.json "$APP/Contents/MacOS/themes/"
fi
install -m 0644 "$ROOT/mnote.example.cfg" "$APP/Contents/Resources/mnote.example.cfg"
install -m 0644 "$ROOT/LICENSE" "$APP/Contents/Resources/LICENSE"

# Ícone .icns gerado do PNG do projeto.
ICONSET="$STAGE/MNote2.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z $size $size "$ROOT/src/MNote2.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z $double $double "$ROOT/src/MNote2.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/MNote2.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>MNote2</string>
  <key>CFBundleDisplayName</key><string>MNote2</string>
  <key>CFBundleIdentifier</key><string>br.com.maurinsoft.mnote2</string>
  <key>CFBundleExecutable</key><string>MNote2</string>
  <key>CFBundleIconFile</key><string>MNote2</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>10.15</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
EOF

# Assinatura ad hoc: sem conta de desenvolvedor Apple o app não é notarizado,
# mas a assinatura local evita o erro "app danificado" em alguns macOS.
codesign --force --deep --sign - "$APP" || echo "aviso: codesign ad hoc falhou"

DMGROOT="$STAGE/dmg"
mkdir -p "$DMGROOT" "$OUTDIR"
cp -R "$APP" "$DMGROOT/"
ln -s /Applications "$DMGROOT/Applications"
DMG="$OUTDIR/MNote2-$VERSION-macos-$ARCH.dmg"
hdiutil create -volname "MNote2 $VERSION" -srcfolder "$DMGROOT" -ov -format UDZO "$DMG"
echo "Gerado: $DMG"
