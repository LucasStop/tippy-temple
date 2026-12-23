#!/usr/bin/env python3
"""Mata com SIGKILL um lado da sala e mede quanto o outro leva para perceber.

Sobe host e convidado em processos da Godot, com o proxy de 100 ms no meio, e
só encerra processos que ele mesmo criou. A US-07 pede até 10 s; o teste falha em
8 s, porque sem o `set_timeout` do convidado os tempos ficam entre 8,6 e 11 s.
"""

import os
import queue
import signal
import socket
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROXY = os.path.join(ROOT, "tests", "e2e", "udp_proxy.py")
LIMIT = 8.0


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def spawn(*command):
    process = subprocess.Popen(
        command,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    process.lines = queue.Queue()
    process.log = []

    def read():
        for line in process.stdout:
            process.log.append(line.rstrip())
            process.lines.put(line.strip())

    process.reader = threading.Thread(target=read, daemon=True)
    process.reader.start()
    return process


def expect(process, prefix, timeout=30.0):
    end = time.monotonic() + timeout
    while True:
        try:
            line = process.lines.get(timeout=max(0.0, end - time.monotonic()))
        except queue.Empty:
            raise SystemExit(f"FALHOU: sem '{prefix}' em {timeout} s") from None
        if line.startswith(prefix):
            return line


def godot(role, port):
    script = "res://tests/e2e/session_probe.gd"
    # 3600 quadros a 60 fps: a sonda morre sozinha se este script for morto.
    command = ("godot", "--headless", "--path", ROOT, "--quit-after", "3600", "-s", script)
    return spawn(*command, "--", role, str(port))


def drop(victim_role):
    host_port, proxy_port = free_port(), free_port()
    started = []
    try:
        proxy = spawn(
            sys.executable, "-u", PROXY, "--port", str(proxy_port),
            "--target", f"127.0.0.1:{host_port}",
        )  # fmt: skip
        started.append(proxy)
        expect(proxy, "proxy em")
        sides = {"host": godot("host", host_port)}
        started.append(sides["host"])
        expect(sides["host"], "EVENT ready")
        sides["join"] = godot("join", proxy_port)
        started.append(sides["join"])
        for side in sides.values():
            expect(side, "EVENT joined")
        time.sleep(1.0)
        victim = sides.pop(victim_role)
        survivor = next(iter(sides.values()))
        while not survivor.lines.empty():
            line = survivor.lines.get()
            if line.startswith(("EVENT left", "EVENT ended")):
                raise SystemExit(f"FALHOU: a sala caiu antes do kill ({line})")
        killed = time.monotonic()
        victim.kill()  # SIGKILL: nenhum aviso de saída.
        # Host morto chega como `ended` HOST_LEFT (1); convidado, como `left`.
        event = "EVENT ended 1" if victim_role == "host" else "EVENT left"
        expect(survivor, event, LIMIT + 5.0)
        took = time.monotonic() - killed
        print(f"{victim_role} morto: o outro lado percebeu em {took:.1f} s")
        if took > LIMIT:
            raise SystemExit(f"FALHOU: passou de {LIMIT} s")
    finally:
        for process in started:
            process.kill()
            process.wait()


if __name__ == "__main__":
    # Sem isso, SIGTERM pula o `finally` e deixa o proxy rodando.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    drop("host")
    drop("join")
