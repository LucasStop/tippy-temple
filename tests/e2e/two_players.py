#!/usr/bin/env python3
"""Partidas entre instâncias da Godot por ENet, com o proxy de 100 ms no meio.

  two_players.py         salas em sequência (dois, sala do menu, sala reaberta, quatro, host morto, convidado morto) e argumentos inválidos
  two_players.py jump    salto proposital de 1 m: tem de FALHAR
  two_players.py five    cinco partidas inteiras seguidas, com dois jogadores
  two_players.py report  salto só é relatado, não reprova (CI): depende da carga da máquina

Cada instância é `main.gd` com `--e2e` (ver `driver.gd`). Só encerra processos
que ele mesmo criou.
"""

import itertools
import re
import signal
import socket
import sys
import time

from session_drop import PROXY, ROOT, expect, free_port, spawn

DELAY_MS = 50  # por sentido
HOST_DEATH_LIMIT = 10.0  # US-07
# `native/xpad` só existe no Mac: fora dele a Godot reclama ao abrir e segue.
XPAD = "" if sys.platform == "darwin" else r"(?!.*native/xpad/xpad\.gdextension)"
# A Godot não espera a mixagem soltar o som que ainda toca quando o processo fecha.
# O preço de aceitar a linha: outro recurso preso na saída também passaria por aqui.
AUDIO = r"(?!.*\d+ resources still in use at exit)"
ERRORS = re.compile(rf"^{XPAD}{AUDIO}.*(SCRIPT ERROR|previously freed|ERROR:|\[ERR\])")
PORTS = itertools.count(24600)
STARTED = []
REPORT_ONLY = sys.argv[1:] == ["report"]
# Vários convidados saindo juntos: a Godot avisa um que o ENet já derrubou.
LEAVING_NOISE = "Unable to send packet on channel 0, max channels: 0"


def port():
    for candidate in PORTS:
        if candidate > 24699:
            raise SystemExit("FALHOU: sem porta livre em 24600-24699")
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            try:
                probe.bind(("0.0.0.0", candidate))
                return candidate
            except OSError:
                pass


def start(*command):
    process = spawn(*command)
    STARTED.append(process)
    return process


def game(*arguments):
    # 12000 quadros a 60 fps: a instância morre sozinha se este script for morto.
    command = ("godot", "--headless", "--path", ROOT, "--quit-after", "12000")
    return start(*command, "--", "--e2e", *arguments)


def room(players, *extra):
    host_port, proxy_port = port(), port()
    proxy = start(
        sys.executable, "-u", PROXY, "--port", str(proxy_port),
        "--target", f"127.0.0.1:{host_port}", "--delay-ms", str(DELAY_MS),
    )  # fmt: skip
    expect(proxy, "proxy em")
    host = game("--host", f"--port={host_port}", f"--players={players}", *extra)
    expect(host, "E2E up")
    rounds = [option for option in extra if option.startswith("--e2e-rounds=")]
    guests = [
        game("--join=127.0.0.1", f"--port={proxy_port}", *rounds) for _ in range(players - 1)
    ]
    return proxy, [host, *guests], proxy_port


def values(process, pattern):
    return [found.group(1) for line in process.log if (found := re.search(pattern, line))]


def jumps(name, role, process, failures):
    found = [f"{name}/{role}: {line}" for line in process.log if "E2E JUMP" in line]
    if REPORT_ONLY:
        for line in found:
            print("SALTO (não reprova):", line)
    else:
        failures += found


def finish(name, sides, failures, limit=60.0):
    """Espera cada lado sair e confere o código e os erros do log."""
    end = time.monotonic() + limit
    for role, process in sides:
        try:
            code = process.wait(max(0.1, end - time.monotonic()))
        except Exception:
            failures.append(f"{name}/{role}: não terminou em {limit:.0f} s")
            process.kill()
            code = process.wait()
        process.reader.join(5.0)
        if code != 0:
            failures.append(f"{name}/{role}: saiu com código {code}")
        done = False  # o ruído só se aceita depois de a partida do host acabar
        for line in process.log:
            done = done or line.startswith("E2E done")
            if ERRORS.search(line) and not (done and role == "host" and LEAVING_NOISE in line):
                failures.append(f"{name}/{role}: {line}")
        failures += [f"{name}/{role}: {line}" for line in process.log if "E2E FAIL" in line]
        jumps(name, role, process, failures)


def match(name, players, rounds=2, jump=False):
    """`rounds - 1` partidas inteiras e o começo da seguinte."""
    started = time.monotonic()
    proxy, instances, _ = room(players, f"--e2e-rounds={rounds}", *(["--e2e-jump"] if jump else []))
    roles = ["host"] + [f"convidado{index}" for index in range(1, players)]
    failures = []
    finish(name, list(zip(roles, instances)), failures, 60.0 + 25.0 * (rounds - 2))
    proxy.kill()
    worst, rtts, frames = [], [], []
    for role, process in zip(roles, instances):
        worst += [float(value) for value in values(process, r"done worst=([\d.]+)")]
        frames += [int(value) for value in values(process, r"frame_ms=(\d+)")]
        got = values(process, r"(result=.*)")
        if got != ["result=VICTORY gold=100"] * (rounds - 1):
            failures.append(f"{name}/{role}: resultados {got}, esperado vitória com 100 em cada")
        if not values(process, rf"round {rounds} (Arena{rounds}) players={players}"):
            failures.append(f"{name}/{role}: a rodada {rounds} não começou")
        seen = values(process, r"(pinged .*)")
        if seen != [f"pinged {players - 1} at (-4.0, 0.0, 3.0)"] * rounds:
            failures.append(f"{name}/{role}: lugares apontados {seen}")
        if not values(process, r"(last round ok)"):
            failures.append(f"{name}/{role}: a última rodada não foi conferida")
        if role != "host":
            rtts += [int(value) for value in values(process, r"rtt_ms=(\d+)")]
    if len(rtts) != players - 1 or min(rtts) < 2 * DELAY_MS:
        failures.append(f"{name}: latência medida {rtts} ms, configurada {2 * DELAY_MS} ms")
    print(
        f"{name}: pior salto {max(worst, default=float('nan')):.3f} m, "
        f"ida e volta {rtts} ms, maior quadro {max(frames, default=0)} ms, "
        f"{time.monotonic() - started:.1f} s"
    )
    return failures


def menu_room(name):
    """Sala para quatro aberta como o menu faz: começa com dois, a pedido do host."""
    host_port, proxy_port = port(), port()
    proxy = start(
        sys.executable, "-u", PROXY, "--port", str(proxy_port),
        "--target", f"127.0.0.1:{host_port}", "--delay-ms", str(DELAY_MS),
    )  # fmt: skip
    expect(proxy, "proxy em")
    host = game("--enet", f"--port={host_port}", "--e2e-menu=2")
    expect(host, "E2E up")
    guest = game("--enet", f"--port={proxy_port}", "--e2e-menu=0")
    sides = [("host", host), ("convidado", guest)]
    failures = []
    finish(name, sides, failures)
    members = ["Anfitrião look=0 playing=true", "Convidado look=1 playing=true"] * 2
    for role, process in sides:
        for pattern, expected in (
            (r"round (\d Arena\d) players=2$", ["1 Arena1", "2 Arena2"]),
            (r"member (.*)", members),
            (r"(result=.*)", ["result=VICTORY gold=100"]),
            (r"(last round ok)", ["last round ok"]),
        ):
            got = values(process, pattern)
            if got != expected:
                failures.append(f"{name}/{role}: {got}, esperado {expected}")
    proxy.kill()
    print(f"{name}: dois de quatro jogaram, com apelido e personagem iguais nos dois lados")
    return failures


def reopened(name):
    """Os dois saem e, no mesmo processo, abrem outra sala com os papéis trocados."""
    host_port, proxy_port, next_proxy_port = port(), port(), port()
    # Só é aberta perto do fim: uma da faixa poderia ser tomada por outro teste até lá.
    next_port = free_port()
    for listen, target in ((proxy_port, host_port), (next_proxy_port, next_port)):
        proxy = start(
            sys.executable, "-u", PROXY, "--port", str(listen),
            "--target", f"127.0.0.1:{target}", "--delay-ms", str(DELAY_MS),
        )  # fmt: skip
        expect(proxy, "proxy em")
    host = game("--host", f"--port={host_port}", f"--e2e-then-join={next_proxy_port}")
    expect(host, "E2E up")
    guest = game("--join=127.0.0.1", f"--port={proxy_port}", f"--e2e-then-host={next_port}")
    sides = [("host", host), ("convidado", guest)]
    failures = []
    finish(name, sides, failures, 90.0)
    for role, process in sides:
        for pattern, expected in (
            (r"round (\d Arena\d) players=2$", ["1 Arena1", "2 Arena2"] * 2),
            (r"started (\d)", ["1", "2"] * 2),
            (r"(result=.*)", ["result=VICTORY gold=100"] * 2),
            (r"announced (.*)", ["VICTORY gold=100"] * 2),
            (r"(last round ok)", ["last round ok"] * 2),
            (r"(left room)", ["left room"]),
        ):
            got = values(process, pattern)
            if got != expected:
                failures.append(f"{name}/{role}: {got}, esperado {expected}")
    print(f"{name}: os dois saíram e jogaram outra sala no mesmo processo")
    return failures


def host_killed(name):
    proxy, (host, guest), proxy_port = room(2)
    failures = []
    expect(guest, "E2E round 1")
    # Sala cheia: quem chega depois é recusado.
    late = game("--join=127.0.0.1", f"--port={proxy_port}")
    expect(late, "E2E ended REFUSED", 20.0)
    finish(name, [("atrasado", late)], failures)
    if values(guest, r"(E2E ended.*|E2E done.*)"):
        failures.append(f"{name}: a sala caiu antes do kill")
    killed = time.monotonic()
    host.kill()  # SIGKILL: nenhum aviso de saída.
    expect(guest, "E2E ended HOST_LEFT", HOST_DEATH_LIMIT + 5.0)
    took = time.monotonic() - killed
    if took > HOST_DEATH_LIMIT:
        failures.append(f"{name}: convidado levou {took:.1f} s, limite {HOST_DEATH_LIMIT} s")
    finish(name, [("convidado", guest)], failures)
    host.wait()
    host.reader.join(5.0)
    # O host morre por SIGKILL, então não passa por `finish`: só o log é conferido.
    failures += [
        f"{name}/host: {line}" for line in host.log if ERRORS.search(line) or "E2E FAIL" in line
    ]
    jumps(name, "host", host, failures)
    proxy.kill()
    worst = values(guest, r"done worst=([\d.]+)")
    print(f"{name}: convidado soube em {took:.1f} s, pior salto {worst[-1] if worst else '?'} m")
    return failures


def guest_killed(name):
    """Quem carrega a relíquia morre: os outros dois vencem, e quem chega no meio
    espera e joga a rodada seguinte."""
    proxy, (host, *guests), proxy_port = room(3)
    failures = []
    # Mata o convidado que buscou a relíquia, seja qual for a ordem de entrada.
    end = time.monotonic() + 30.0
    while not (carriers := [guest for guest in guests if "E2E carrying" in guest.log]):
        if time.monotonic() > end:
            raise SystemExit(f"FALHOU: {name}: ninguém pegou a relíquia em 30 s")
        time.sleep(0.02)
    dead = carriers[0]
    dead.kill()
    dead.wait()
    dead.reader.join(5.0)
    failures += [f"{name}/morto: {line}" for line in dead.log if ERRORS.search(line)]
    guests.remove(dead)
    expect(host, "E2E left players=2", HOST_DEATH_LIMIT)
    late = game("--join=127.0.0.1", f"--port={proxy_port}")
    finish(name, [("host", host), ("convidado", guests[0]), ("novo", late)], failures)
    if values(late, r"(E2E round .*)") != ["E2E round 2 Arena2 players=3"]:
        failures.append(f"{name}/novo: rodadas {values(late, r'(E2E round .*)')}")
    if not values(late, r"(last round ok)"):
        failures.append(f"{name}/novo: a segunda rodada não foi conferida")
    # Sem o filtro de visibilidade, chega a quem espera o estado de um templo que ele não tem.
    # Do templo novo pode chegar um pouco antes do aviso da rodada, e não faz mal.
    if any("unknown identity" in line and "Arena1" in line for line in late.log):
        failures.append(f"{name}/novo: recebeu o templo dos outros enquanto esperava")
    for role, process in (("host", host), ("convidado", guests[0])):
        if values(process, r"(result=.*)") != ["result=VICTORY gold=100"]:
            failures.append(f"{name}/{role}: resultado {values(process, r'(result=.*)')}")
        if not values(process, r"round 2 (Arena2) players=3$"):
            failures.append(f"{name}/{role}: a segunda rodada não começou com quem chegou")
        if not values(process, r"(last round ok)"):
            failures.append(f"{name}/{role}: a segunda rodada não foi conferida")
    proxy.kill()
    print(f"{name}: os outros venceram, e quem chegou no meio jogou a rodada seguinte")
    return failures


def bad_arguments(name):
    wrong = [("--host", "--port=abc"), ("--host", "--port=65536"), ("--host", "--port"), ("--join",)]
    sides = [(" ".join(arguments), game(*arguments)) for arguments in wrong]
    failures = []
    for _, process in sides:
        expect(process, "E2E ended CONNECT_FAILED", 15.0)
    finish(name, sides, failures)
    return failures


def stop_all():
    while STARTED:
        process = STARTED.pop()
        process.kill()
        process.wait()


def main():
    if sys.argv[1:] not in ([], ["jump"], ["five"], ["report"]):
        raise SystemExit(__doc__)
    jump = sys.argv[1:] == ["jump"]
    five = sys.argv[1:] == ["five"]
    scenarios = [(match, "cinco partidas", 2, 6)] if five else [(match, "dois", 2, 2, jump)]
    if not jump and not five:
        scenarios += [(menu_room, "sala do menu"), (reopened, "sala reaberta"), (match, "quatro", 4), (host_killed, "host morto"), (guest_killed, "convidado morto"), (bad_arguments, "argumentos inválidos")]
    failures = []
    # Uma sala por vez: instâncias demais travam quadros, e travada vira salto.
    try:
        for run, *arguments in scenarios:
            try:
                failures += run(*arguments)
            except SystemExit as stopped:
                failures.append(str(stopped).removeprefix("FALHOU: "))
            stop_all()
    finally:
        stop_all()
    for failure in failures:
        print("FALHOU:", failure)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    main()
