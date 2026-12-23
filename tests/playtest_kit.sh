#!/usr/bin/env bash
# Os textos que o acordo da Epic exige estão no projeto, e os avisos da Godot saem inteiros.
set -euo pipefail
cd "$(dirname "$0")/.."
for file in ui/legal/license_pt.txt ui/legal/license_en.txt; do
	grep -qF "Epic Games, Inc." "$file" || { echo "FALHOU: $file sem a parte da Epic" >&2; exit 1; }
done
notices="$(godot --headless --path . -s tests/notices.gd </dev/null 2>/dev/null)"
for text in "BEGIN NOTICES" "GODOT ENGINE" "Mozilla Public License" "END NOTICES"; do
	grep -qF "$text" <<<"$notices" || { echo "FALHOU: avisos sem $text" >&2; exit 1; }
done
echo "textos do pacote: ok"
