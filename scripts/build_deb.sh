#!/usr/bin/env bash
# Gera o pacote .deb do MNote2 a partir de um binário Linux já compilado.
# Compressão xz: compatível com dpkg antigos (Debian 11, Raspberry Pi OS bullseye),
# que não leem o zstd padrão do Ubuntu 22.04+.
#
# Uso: scripts/build_deb.sh <binario_MNote2> <arquitetura_debian> [saida]
#   arquitetura_debian: amd64, arm64, armhf ou i386
#   saida: diretório onde o .deb é gravado (padrão: bin/)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BINARY="${1:?informe o binário compilado}"
ARCH="${2:?informe a arquitetura (amd64, arm64, armhf, i386)}"
OUTDIR="${3:-$ROOT/bin}"

VERSION="$(sed -n "s/.*MNOTE_APP_VERSION *= *'\([0-9.]*\)'.*/\1/p" "$ROOT/src/mnote_version.pas")"
[ -n "$VERSION" ] || { echo "versão não encontrada em src/mnote_version.pas" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
PKG="$STAGE/mnote2"

# Estrutura base do pacote (mantém o layout histórico /usr/bin + dados ao lado).
mkdir -p "$PKG/DEBIAN" "$PKG/usr/bin" "$PKG/usr/share/applications" \
         "$PKG/usr/share/icons/hicolor/256x256/apps" "$PKG/usr/share/pixmaps" \
         "$PKG/usr/share/doc/mnote2"

install -m 0755 "$BINARY" "$PKG/usr/bin/mnote2"
for f in c.dci delphi32.dci python.dci sql.dci \
         clist.txt javalist.txt pascallist.txt phplist.txt pythonlist.txt sqllist.txt; do
  [ -f "$ROOT/src/$f" ] && install -m 0644 "$ROOT/src/$f" "$PKG/usr/bin/$f"
done
install -m 0755 "$ROOT/src/run_python.sh" "$PKG/usr/bin/run_python.sh"

# O editor procura temas em <exe>/themes (ver TfrmMNote.ThemeFilePath).
if [ -d "$ROOT/themes" ]; then
  mkdir -p "$PKG/usr/bin/themes"
  install -m 0644 "$ROOT"/themes/*.json "$PKG/usr/bin/themes/"
fi

install -m 0644 "$ROOT/src/MNote2.png" "$PKG/usr/share/icons/hicolor/256x256/apps/mnote2.png"
install -m 0644 "$ROOT/src/MNote2.png" "$PKG/usr/share/pixmaps/mnote2.png"
install -m 0644 "$ROOT/LICENSE" "$PKG/usr/share/doc/mnote2/copyright"
install -m 0644 "$ROOT/mnote.example.cfg" "$PKG/usr/share/doc/mnote2/mnote.example.cfg"

cat > "$PKG/usr/share/applications/mnote2.desktop" <<EOF
[Desktop Entry]
Name=MNote2
GenericName=IDE com IA
Comment=IDE leve com editor, banco de dados, tarefas e assistentes de IA
Icon=mnote2
Exec=/usr/bin/mnote2 %F
Terminal=false
Type=Application
Categories=Development;IDE;TextEditor;
StartupNotify=true
EOF

SIZE="$(du -sk "$PKG/usr" | cut -f1)"
cat > "$PKG/DEBIAN/control" <<EOF
Package: mnote2
Version: $VERSION
Section: devel
Priority: optional
Architecture: $ARCH
Installed-Size: $SIZE
Depends: libgtk2.0-0 | libgtk2.0-0t64, libsqlite3-0
Recommends: python3, libpq5, libssl3 | libssl3t64
Maintainer: Marcelo Maurin <maurinsoft.com.br>
Homepage: https://github.com/marcelomaurin/MNote2
Description: IDE leve com editor, banco de dados e assistentes de IA
 MNote2 é uma IDE desktop escrita em Lazarus/Free Pascal, com editor em
 abas, busca de projeto, autocomplete, gestão de tarefas, MQuery2,
 terminal, SSH/SFTP e assistência multi-IA por texto ou voz.
EOF

mkdir -p "$OUTDIR"
OUT="$OUTDIR/mnote2-${VERSION}_${ARCH}.deb"
dpkg-deb -Zxz --root-owner-group --build "$PKG" "$OUT"
echo "Pacote gerado: $OUT"
