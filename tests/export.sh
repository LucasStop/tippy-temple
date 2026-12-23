#!/usr/bin/env bash
# Exporta para um sistema (macOS, Windows ou Linux) e falha se faltar arquivo.
# A Godot pode sair com código 0 mesmo quando a exportação falha.
set -euo pipefail
# No Mac, a Godot monta o pacote numa pasta temporária de nome fixo: duas exportações
# ao mesmo tempo, em worktrees diferentes, se atropelariam. A segunda espera a vez.
if [ -z "${EXPORT_TURN:-}" ] && command -v lockf >/dev/null; then
	EXPORT_TURN=1 exec lockf -k "$(getconf DARWIN_USER_TEMP_DIR)tippy-temple-export.lock" "$0" "$@"
fi
cd "$(dirname "$0")/.."
case "${1:?uso: tests/export.sh macOS|Windows|Linux}" in
	macOS) files=(build/tippy-temple-macos.zip) ;;
	Windows) files=(build/windows/tippy-temple.exe build/windows/tippy-temple.pck) ;;
	Linux) files=(build/linux/tippy-temple.x86_64 build/linux/tippy-temple.pck) ;;
	*) echo "sistema desconhecido: $1" >&2; exit 2 ;;
esac
# Chaves esquecidas por um tests/playtest_build.sh interrompido iriam junto sem aviso.
if [ -e net/eos_credentials.gd ] && [ -z "${WITH_EPIC_KEYS:-}" ]; then
	echo "net/eos_credentials.gd existe: apague, ou use tests/playtest_build.sh" >&2; exit 1
fi
rm -f "${files[@]}"
mkdir -p "$(dirname "${files[0]}")"
godot --headless --path . --import </dev/null
godot --headless --path . --export-release "$1" </dev/null
for f in "${files[@]}"; do [ -s "$f" ] || { echo "faltou $f" >&2; exit 1; }; done
# Sem a extensão, o jogo abre no Mac mas ignora os controles de native/xpad.
if [ "$1" = macOS ]; then
	unzip -l "${files[0]}" '*/Frameworks/xpad.dylib' >/dev/null || { echo "faltou xpad.dylib no pacote" >&2; exit 1; }
fi
# Sem menu aprovado, o código da sala entra por este arquivo, ao lado do jogo.
if [ "$1" = Windows ]; then
	awk '{ printf "%s\r\n", $0 }' native/windows/jogar-online.bat >build/windows/jogar-online.bat
fi
ls -l "${files[@]}"
