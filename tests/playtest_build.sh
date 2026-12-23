#!/usr/bin/env bash
# Versão de teste para Windows e macOS com as chaves da Epic dentro. Não distribuir:
# quem tem o arquivo consegue extrair as chaves.
#   tests/playtest_build.sh [caminho do .env]
set -euo pipefail
cd "$(dirname "$0")/.."
env_file="${1:-.env}"
keys=net/eos_credentials.gd
[ -f "$env_file" ] || { echo "sem $env_file" >&2; exit 1; }
git check-ignore -q "$keys" || { echo "$keys não está no .gitignore" >&2; exit 1; }
trap 'rm -f "$keys" "$keys.uid"' EXIT
(
	umask 077
	set -a
	# shellcheck disable=SC1090
	. "$env_file"
	for key in EOS_PRODUCT_ID EOS_SANDBOX_ID EOS_DEPLOYMENT_ID EOS_CLIENT_ID EOS_CLIENT_SECRET; do
		[ -n "${!key:-}" ] || { echo "falta $key" >&2; exit 1; }
	done
	# JSON é um dicionário válido em GDScript.
	printf 'extends RefCounted\nconst VALUES := %s\n' \
		"$(jq -n 'env | with_entries(select(.key | startswith("EOS_")))')" >"$keys"
)
for system in Windows macOS; do
	log="$(mktemp)"
	tests/export.sh "$system" >"$log" 2>&1 || { grep -iE "error|faltou" "$log" | grep -v EOS_ >&2; exit 1; }
	rm -f "$log"
done
rm -f build/templo-torto-windows.zip
(cd build/windows && zip -qr ../templo-torto-windows.zip .)
echo "pronto: build/templo-torto-windows.zip e build/tippy-temple-macos.zip"
