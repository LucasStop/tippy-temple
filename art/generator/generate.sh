#!/usr/bin/env bash
# Regera os modelos: art/generator/generate.sh [nome...] (sem nome, todos).
# OUT=pasta grava fora do repositório, para comparar antes de trocar.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
blockbench="${BLOCKBENCH:-/Applications/Blockbench.app/Contents/MacOS/Blockbench}"
port="${PORT:-9333}"
art="$root/art/models"
assets="$root/assets/models"
if [ -n "${OUT:-}" ]; then art="$OUT" assets="$OUT"; fi
mkdir -p "$art" "$assets"
if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
	echo "porta $port ocupada" >&2
	exit 1
fi
profile="$(mktemp -d)"
"$blockbench" --remote-debugging-port="$port" --remote-debugging-address=127.0.0.1 \
	--user-data-dir="$profile" >"$profile/blockbench.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; rm -rf "$profile"' EXIT
node "$here/run.mjs" "$art" "$assets" "$port" "$@"
if [ -z "${OUT:-}" ]; then
	godot --headless --path "$root" --import >/dev/null </dev/null
	# Sem isto o editor comprime a textura na primeira vez que ela aparece em 3D.
	for file in "$assets"/*_0.png.import; do
		sed -i.bak 's|^detect_3d/compress_to=.*|detect_3d/compress_to=0|' "$file"
		rm "$file.bak"
	done
	# Os exploradores passam por game/model_import.gd, que marca as animações que repetem.
	for name in cartografa mergulhador cozinheira carteiro; do
		sed -i.bak 's|^import_script/path=.*|import_script/path="res://game/model_import.gd"|' "$assets/$name.glb.import"
		rm "$assets/$name.glb.import.bak"
		grep -q model_import.gd "$assets/$name.glb.import"
	done
	godot --headless --path "$root" --import >/dev/null </dev/null
fi
