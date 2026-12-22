#!/usr/bin/env bash
# Exporta para um sistema (macOS, Windows ou Linux) e falha se faltar arquivo.
# A Godot pode sair com código 0 mesmo quando a exportação falha.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:?uso: tests/export.sh macOS|Windows|Linux}" in
	macOS) files=(build/tippy-temple-macos.zip) ;;
	Windows) files=(build/windows/tippy-temple.exe build/windows/tippy-temple.pck) ;;
	Linux) files=(build/linux/tippy-temple.x86_64 build/linux/tippy-temple.pck) ;;
	*) echo "sistema desconhecido: $1" >&2; exit 2 ;;
esac
rm -f "${files[@]}"
mkdir -p "$(dirname "${files[0]}")"
godot --headless --path . --import </dev/null
godot --headless --path . --export-release "$1" </dev/null
for f in "${files[@]}"; do [ -s "$f" ] || { echo "faltou $f" >&2; exit 1; }; done
ls -l "${files[@]}"
