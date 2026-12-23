#!/bin/bash
# Protótipo: abre a sala online sem menu, como native/windows/jogar-online.bat.
cd "$(dirname "$0")" || exit 1
read -r -p "Você leu e aceita a LICENCA.txt? (S para aceitar): " aceite
case "${aceite//[[:space:]]/}" in
[sS] | [sS][iI][mM]) ;;
*) echo "O jogo não foi aberto."; exit 1 ;;
esac
read -r -p "Código da sala (só Enter cria uma sala nova): " codigo
codigo="${codigo//[[:space:]]/}"
if [ -n "$codigo" ]; then
	exec open -n "Templo Torto.app" --args -- "--online=$codigo"
fi
read -r -p "Quantos jogadores, de 2 a 4 (só Enter: 2): " jogadores
exec open -n "Templo Torto.app" --args -- --online "--players=${jogadores:-2}"
