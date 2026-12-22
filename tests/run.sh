#!/usr/bin/env bash
# Roda a suíte do gdUnit4. Entrada fechada: sem isso, um erro de compilação abre
# o depurador da Godot e o comando espera uma tecla para sempre.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 </dev/null
exec godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	--ignoreHeadlessMode -a "${1:-res://tests}" </dev/null
