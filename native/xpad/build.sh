#!/usr/bin/env bash
# Gera xpad.dylib (Apple Silicon e Intel). Rodar no Mac depois de mudar xpad.c e
# commitar o resultado: o CI exporta no Linux, que não compila para Mac.
set -euo pipefail
cd "$(dirname "$0")"
here=$PWD
headers=$(mktemp -d)
trap 'rm -rf "$headers"' EXIT
(cd "$headers" && godot --headless --dump-gdextension-interface >/dev/null 2>&1) || true
[ -s "$headers/gdextension_interface.h" ] || { echo "sem cabeçalho da Godot" >&2; exit 1; }
/usr/bin/clang -dynamiclib -O2 -std=c11 -Wall -Werror -fvisibility=hidden \
	-arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -I "$headers" \
	-install_name @rpath/xpad.dylib -o "$here/xpad.dylib" xpad.c \
	-framework IOKit -framework CoreFoundation
strip -x xpad.dylib
codesign -f -s - xpad.dylib
lipo -archs xpad.dylib
