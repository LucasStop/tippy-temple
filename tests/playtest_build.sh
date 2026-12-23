#!/usr/bin/env bash
# Pacotes para Windows, macOS e Linux com as chaves da Epic dentro. Quem tem o
# arquivo consegue extrair as chaves: só elas, de um cliente sem permissão de gestão.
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
# Só vem no SDK baixado do portal da Epic (docs/adr/0001-stack.md, "EOSG").
epic_notices=.export/eos-notices-1.20.1.2/ThirdPartySoftwareNotice.txt
echo "e615048c03a53e625ff6879ebdb58fd8e77c3c76d78b7f710f10e224dc8f03e2  $epic_notices" |
	shasum -a 256 -c - >/dev/null 2>&1 || { echo "falta ou não confere: $epic_notices" >&2; exit 1; }
log="$(mktemp)"
kit="$(mktemp -d)"
trap 'rm -rf "$keys" "$keys.uid" "$log" "$kit"' EXIT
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
rm -rf build/windows build/linux
for system in Windows macOS Linux; do
	WITH_EPIC_KEYS=1 tests/export.sh "$system" >"$log" 2>&1 || {
		echo "a exportação para $system falhou; rode tests/export.sh $system sem as chaves para ver o motivo" >&2; exit 1
	}
done
# Licença, instruções e avisos: o acordo da Epic só deixa distribuir com eles.
cp native/playtest/*.txt "$kit/"
cp ui/legal/license_pt.txt "$kit/LICENCA.txt"
cp ui/legal/license_en.txt "$kit/LICENSE.txt"
{
	printf 'TEMPLO TORTO: AVISOS DE TERCEIROS\n'
	for part in addons/netfox/LICENSE addons/epic-online-services-godot/LICENSE.md \
		assets/fonts/OFL-Fredoka.txt assets/fonts/OFL-Nunito.txt; do
		printf '\n===== %s =====\n\n' "$part"
		cat "$part"
	done
	printf '\n===== Godot Engine =====\n\n'
	godot --headless --path . -s tests/notices.gd </dev/null 2>/dev/null |
		sed -n '/^BEGIN NOTICES$/,/^END NOTICES$/p' | sed '1d;$d'
	printf '\n===== Epic Online Services SDK 1.20.1.2 =====\n\n'
	iconv -f WINDOWS-1252 -t UTF-8 "$epic_notices" | tr -d '\r'
} >"$kit/AVISOS-DE-TERCEIROS.txt"
for text in "GODOT ENGINE" "Mozilla Public License" "Delano Lourenco" "CityHash" \
	"Fredoka" "Nunito"; do
	grep -qF "$text" "$kit/AVISOS-DE-TERCEIROS.txt" || { echo "avisos sem $text" >&2; exit 1; }
done
rm -f build/templo-torto-windows.zip build/templo-torto-mac.zip build/templo-torto-linux.zip
cp "$kit"/*.txt build/linux/
(cd build/linux && zip -qr ../templo-torto-linux.zip .)
# O Bloco de Notas antigo só quebra linha com CRLF.
for text in "$kit"/*.txt; do
	awk '{ printf "%s\r\n", $0 }' "$text" >"build/windows/$(basename "$text")"
done
(cd build/windows && zip -qr ../templo-torto-windows.zip .)
unzip -q build/tippy-temple-macos.zip -d "$kit"
# A Godot reassina o framework da Epic e deixa o selo inválido; num app baixado, o
# Mac pode chamar isso de "danificado" e não oferecer "Abrir Mesmo Assim".
app="$kit/Templo Torto.app"
codesign --force --options runtime --sign - \
	"$app/Contents/Frameworks/libeosg.macos.template_release.framework"
codesign --force --preserve-metadata=entitlements,flags --sign - "$app"
codesign --verify --deep --strict "$app"
(cd "$kit" && zip -qry "$root/build/templo-torto-mac.zip" .)
rm build/tippy-temple-macos.zip
texts=(LICENCA.txt LICENSE.txt LEIA-ME.txt README.txt AVISOS-DE-TERCEIROS.txt)
check() {
	# Lista inteira antes: com pipefail, o grep -q que acha cedo derruba o unzip.
	local packed file
	packed="$(unzip -l "build/$1")"
	for file in "${@:2}" "${texts[@]}"; do
		grep -qF "$file" <<<"$packed" || { echo "faltou $file em $1" >&2; exit 1; }
	done
}
check templo-torto-windows.zip EOSSDK-Win64-Shipping.dll libeosg.windows
check templo-torto-mac.zip "Templo Torto.app/Contents/MacOS/Templo Torto" \
	libEOSSDK-Mac libeosg.macos
check templo-torto-linux.zip tippy-temple.x86_64 libEOSSDK-Linux libeosg.linux
echo "pronto: build/templo-torto-windows.zip, build/templo-torto-mac.zip e build/templo-torto-linux.zip"
