#!/usr/bin/env bash
# O jogo inteiro com dois processos em janela pequena, por ENet: menu, criar,
# entrar, apelido, partida, apontar, fim, pausa, sair e outra sala. Uso:
#   tests/visual/flow_ui.sh [pasta-das-capturas]
# Sai com 1 se algum passo não acontecer.
set -euo pipefail
cd "$(dirname "$0")/../.."
out="${1:-${TMPDIR:-/tmp}/templo-fluxo}"
mkdir -p "$out"
rm -f "$out"/host-*.png "$out"/guest-*.png
port=$((20000 + RANDOM % 20000))
until mkdir /tmp/templo-janela.lock 2>/dev/null; do sleep 1; done
host=""
guest=""
trap 'kill $host $guest 2>/dev/null || true; rmdir /tmp/templo-janela.lock' EXIT
godot --headless --path . --import >/dev/null 2>&1 </dev/null
play() {
  exec godot --path . res://tests/visual/flow_ui.tscn --quit-after 7200 -- \
    --enet --port="$port" --flow="$1" --out="$out" </dev/null >"$out/$1.log" 2>&1
}
play host &
host=$!
for _ in $(seq 60); do
  grep -q "FLUXO sala aberta" "$out/host.log" 2>/dev/null && break
  sleep 1
done
play guest &
guest=$!
status=0
wait $guest || status=1
wait $host || status=1
grep -h "^FLUXO\|SCRIPT ERROR" "$out/host.log" "$out/guest.log"
grep -q "FLUXO host ok" "$out/host.log" && grep -q "FLUXO guest ok" "$out/guest.log" || status=1
exit $status
