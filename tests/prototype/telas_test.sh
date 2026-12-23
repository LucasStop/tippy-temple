#!/usr/bin/env bash
# Regressões do fluxo do protótipo (design/prototypes/telas.html), no Chrome sem janela.
# uso: tests/prototype/telas_test.sh [arquivo.html]   (CHROME=caminho troca o navegador)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
html="${1:-$here/../../design/prototypes/telas.html}"
chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
{ cat "$html"; echo '<script>'; cat "$here/telas_test.js"; echo '</script>'; } >"$tmp/telas.html"
out="$("$chrome" --headless=new --user-data-dir="$tmp/profile" --window-size=1920,1080 --dump-dom "file://$tmp/telas.html" 2>/dev/null |
	sed -n '/<pre id="audit">RESULT /,/^END/p' | sed 's/<pre id="audit">//')"
echo "$out"
grep -q 'RESULT 0 ' <<<"$out"
