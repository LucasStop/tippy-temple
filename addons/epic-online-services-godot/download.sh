#!/usr/bin/env bash
# Baixa o EOSG (addon e SDK da Epic) e instala nesta pasta. Os binários não vão
# para o git. Para trocar de versão: mude a tag, o commit e os SHA-256 da release.
set -euo pipefail

version=3.1.0
commit=705827e9978e97994f90c3cf7cd3923047fa6a50
url="https://github.com/3ddelano/epic-online-services-godot/releases/download/$version"
packages=(
	"macos c1e97597d2eedb8f0b1fd8626e26c7639f37f43fdcce97a861bcc97557f1355a"
	"windows 4059b3ae3f79ab3db425205dec127d8f0fbe09b568a6cb9fceb9e10a426db8b6"
	"linux 34954f30b6eade4c021f19e702ceb1589a134becdb8f80bba68dd1857c5c526c"
)

command -v shasum >/dev/null || { echo "Falta o comando shasum." >&2; exit 1; }

dest="$(cd "$(dirname "$0")" && pwd)"
cache="$dest/../../.export/eosg-$version"
mkdir -p "$cache"
stage="$(mktemp -d "$cache/stage.XXXXXX")"
trap 'rm -rf "$stage"' EXIT

# Confere os três antes de mexer no que já está instalado.
for package in "${packages[@]}"; do
	read -r system sha <<<"$package"
	zip="$cache/$system.zip"
	if [ ! -f "$zip" ]; then
		# Sem --max-time: conexão lenta continua, conexão parada cai em 30 s.
		curl -fsSL --retry 3 --connect-timeout 15 --speed-limit 1024 --speed-time 30 \
			-o "$zip.part" \
			"$url/epic-online-services-godot-$system-$commit.zip"
		mv "$zip.part" "$zip"
	fi
	if ! echo "$sha  $zip" | shasum -a 256 -c - >/dev/null; then
		rm -f "$zip"
		echo "SHA-256 não confere: $system. Nada foi instalado." >&2
		exit 1
	fi
	unzip -qo "$zip" -d "$stage"
done

# Sai tudo menos este script.
find "$dest" -mindepth 1 -maxdepth 1 ! -name download.sh \
	-exec rm -rf {} +
cp -R "$stage/epic-online-services-godot/addons/epic-online-services-godot/." "$dest/"
echo "EOSG $version instalado em $dest"
