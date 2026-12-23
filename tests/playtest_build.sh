#!/usr/bin/env bash
# Versão de teste para Windows e macOS com as chaves da Epic dentro. Não distribuir:
# quem tem o arquivo consegue extrair as chaves.
#   tests/playtest_build.sh [caminho do .env]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
env_file="${1:-$root/.env}"
[ -f "$env_file" ] || { echo "sem $env_file" >&2; exit 1; }
env_file="$(cd "$(dirname "$env_file")" && pwd)/$(basename "$env_file")"
cd "$root"
keys=net/eos_credentials.gd
git check-ignore -q "$keys" || { echo "$keys não está no .gitignore" >&2; exit 1; }
[ -f addons/epic-online-services-godot/eosg.gdextension ] || {
	echo "falta a biblioteca: addons/epic-online-services-godot/download.sh" >&2; exit 1
}
log="$(mktemp)"
trap 'rm -f "$keys" "$keys.uid" "$log"' EXIT
(
	umask 077
	names=(EOS_PRODUCT_ID EOS_SANDBOX_ID EOS_DEPLOYMENT_ID EOS_CLIENT_ID EOS_CLIENT_SECRET EOS_ENCRYPTION_KEY)
	unset "${names[@]}"
	set -a
	# shellcheck disable=SC1090
	. "$env_file"
	for name in "${names[@]:0:5}"; do
		[ -n "${!name:-}" ] || { echo "falta $name" >&2; exit 1; }
	done
	# JSON é um dicionário válido em GDScript.
	printf 'extends RefCounted\nconst VALUES := %s\n' \
		"$(jq -n '$ARGS.positional as $names | env | with_entries(select(.key | IN($names[])))' --args "${names[@]}")" >"$keys"
)
rm -rf build/windows
for system in Windows macOS; do
	WITH_EPIC_KEYS=1 tests/export.sh "$system" >"$log" 2>&1 || {
		echo "a exportação para $system falhou; rode tests/export.sh $system sem as chaves para ver o motivo" >&2; exit 1
	}
done
rm -f build/templo-torto-windows.zip
(cd build/windows && zip -qr ../templo-torto-windows.zip .)
# Lista inteira antes: com pipefail, o grep -q que acha cedo derruba o unzip.
packed="$(unzip -l build/templo-torto-windows.zip)"
for file in EOSSDK-Win64-Shipping.dll libeosg.windows jogar-online.bat; do
	grep -qF "$file" <<<"$packed" || { echo "faltou $file no pacote" >&2; exit 1; }
done
echo "pronto: build/templo-torto-windows.zip e build/tippy-temple-macos.zip"
