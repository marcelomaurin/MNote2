#!/bin/bash
# Empacota o MNote2 compilado localmente (src/MNote2) como .deb em bin/.
# Uso: ./buildlinux.sh [arquitetura_debian] [binario]
# Sem argumentos, detecta a arquitetura da máquina (amd64, arm64, armhf, i386).
set -e
cd "$(dirname "$0")"

ARQUITETURA="$1"
if [ -z "$ARQUITETURA" ]; then
	case $(uname -m) in
		x86_64)        ARQUITETURA="amd64";;
		aarch64|arm64) ARQUITETURA="arm64";;   # Raspberry Pi 64 bits
		armv7l|armv6l) ARQUITETURA="armhf";;   # Raspberry Pi 32 bits
		i386|i686)     ARQUITETURA="i386";;
		*) echo "Arquitetura não suportada: $(uname -m)"; exit 1;;
	esac
fi

BINARIO="${2:-./src/MNote2}"
echo "Arquitetura: $ARQUITETURA"
bash ./scripts/build_deb.sh "$BINARIO" "$ARQUITETURA" ./bin
