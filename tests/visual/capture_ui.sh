#!/usr/bin/env bash
# Captura um estado da interface em janela real. Uso:
#   tests/visual/capture_ui.sh --out=/tmp/menu.png [--state=t01-menu] \
#     [--lang=pt_BR|en] [--text=100|125|150] [--size=1920x1080]
# Sai com 1 se a janela não ficou no tamanho pedido.
set -euo pipefail
cd "$(dirname "$0")/../.."
until mkdir /tmp/templo-janela.lock 2>/dev/null; do sleep 1; done
trap 'rmdir /tmp/templo-janela.lock' EXIT
godot --headless --path . --import >/dev/null 2>&1 </dev/null
godot --path . res://tests/visual/capture_ui.tscn -- "$@" </dev/null
