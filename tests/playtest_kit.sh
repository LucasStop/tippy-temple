#!/usr/bin/env bash
# O lançador do Mac só abre o jogo depois do aceite da licença, e os avisos da
# Godot saem inteiros. O `open` é falso: nada é aberto.
set -euo pipefail
cd "$(dirname "$0")/.."
fake="$(mktemp -d)"
trap 'rm -rf "$fake"' EXIT
printf '#!/bin/bash\necho "ABRIU $*"\n' >"$fake/open"
chmod +x "$fake/open"

expect() {
	local got
	got="$(printf "$1" | PATH="$fake:$PATH" native/macos/jogar-online.command 2>/dev/null | tail -n 1)" || true
	[ "$got" = "$2" ] || { echo "FALHOU: entrada '$1' deu '$got', esperado '$2'" >&2; exit 1; }
}
app="ABRIU -n Templo Torto.app --args --"
for no in '\n' 'n\n' 'sair\n' 'sem chance\n'; do expect "$no" "O jogo não foi aberto."; done
expect 's\n\n\n' "$app --online --players=2"
expect 'SIM\n  \n3\n' "$app --online --players=3"
expect 'S\n ABC123 \n' "$app --online=ABC123"

notices="$(godot --headless --path . -s tests/notices.gd </dev/null 2>/dev/null)"
for text in "BEGIN NOTICES" "GODOT ENGINE" "Mozilla Public License" "END NOTICES"; do
	grep -qF "$text" <<<"$notices" || { echo "FALHOU: avisos sem $text" >&2; exit 1; }
done
echo "pacote do playtest: ok"
