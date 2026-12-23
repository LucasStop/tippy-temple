#!/usr/bin/env python3
"""Proxy UDP que atrasa cada sentido, para simular a internet entre instâncias.

  udp_proxy.py --port 24600 --target 127.0.0.1:24565 [--listen 0.0.0.0] [--delay-ms 50]
  udp_proxy.py --selftest

Atende vários clientes: cada um ganha um soquete próprio até o alvo.
"""

import argparse
import asyncio
import socket
import time


class Upstream(asyncio.DatagramProtocol):
    """Soquete de um cliente até o alvo; devolve as respostas só a ele."""

    def __init__(self, proxy, client):
        self.proxy = proxy
        self.client = client
        self.transport = None
        self.waiting = []

    def connection_made(self, transport):
        self.transport = transport
        for data in self.waiting:
            transport.sendto(data)

    def send(self, data):
        if self.transport is None:
            self.waiting.append(data)
        else:
            self.transport.sendto(data)

    def datagram_received(self, data, addr):
        self.proxy.later(self.proxy.transport.sendto, data, self.client)

    def error_received(self, exc):
        pass  # Alvo morto responde "porta fechada"; para o jogo é só silêncio.


class Proxy(asyncio.DatagramProtocol):
    def __init__(self, target, delay):
        self.target = target
        self.delay = delay
        self.clients = {}  # ponytail: nunca esvazia, o processo dura um teste
        self.tasks = []
        self.transport = None

    def later(self, send, *args):
        asyncio.get_running_loop().call_later(self.delay, send, *args)

    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, addr):
        upstream = self.clients.get(addr)
        if upstream is None:
            upstream = self.clients[addr] = Upstream(self, addr)
            loop = asyncio.get_running_loop()
            opening = loop.create_datagram_endpoint(lambda: upstream, remote_addr=self.target)
            self.tasks.append(loop.create_task(opening))
        self.later(upstream.send, data)

    def error_received(self, exc):
        pass


async def start(listen, port, target, delay):
    loop = asyncio.get_running_loop()
    return await loop.create_datagram_endpoint(
        lambda: Proxy(target, delay), local_addr=(listen, port)
    )


def _round_trips(port, out):
    """Dois clientes ao mesmo tempo: cada um só pode receber a própria resposta."""
    clients = [socket.socket(socket.AF_INET, socket.SOCK_DGRAM) for _ in range(2)]
    try:
        for turn in range(10):
            sent = time.monotonic()
            for index, client in enumerate(clients):
                client.settimeout(2.0)
                client.sendto(b"%d:%d" % (index, turn), ("127.0.0.1", port))
            for index, client in enumerate(clients):
                reply = client.recv(64)
                assert reply == b"%d:%d" % (index, turn), f"resposta trocada: {reply}"
                out.append(time.monotonic() - sent)
    finally:
        for client in clients:
            client.close()


class Echo(asyncio.DatagramProtocol):
    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, addr):
        self.transport.sendto(data, addr)


async def selftest(delay):
    loop = asyncio.get_running_loop()
    echo, _ = await loop.create_datagram_endpoint(Echo, local_addr=("127.0.0.1", 0))
    target = echo.get_extra_info("sockname")
    transport, _ = await start("127.0.0.1", 0, target, delay)
    port = transport.get_extra_info("sockname")[1]
    times = []
    await loop.run_in_executor(None, _round_trips, port, times)
    transport.close()
    echo.close()
    low, high = min(times) * 1000, max(times) * 1000
    print(f"ida e volta: min {low:.1f} ms, max {high:.1f} ms, {len(times)} medidas")
    expected = delay * 2000
    # 5 ms de folga para o relógio do laço; 60 para uma máquina carregada.
    assert low >= expected - 5, f"atraso menor que o pedido: {low:.1f} ms"
    assert high <= expected + 60, f"atraso muito acima do pedido: {high:.1f} ms"


async def serve(args):
    host, port = args.target.rsplit(":", 1)
    await start(args.listen, args.port, (host, int(port)), args.delay_ms / 1000)
    print(f"proxy em {args.listen}:{args.port} -> {args.target}, {args.delay_ms} ms", flush=True)
    await asyncio.Event().wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--listen", default="127.0.0.1")
    parser.add_argument("--port", type=int)
    parser.add_argument("--target", help="endereco:porta do host do jogo")
    parser.add_argument("--delay-ms", type=float, default=50.0, help="por sentido")
    parser.add_argument("--selftest", action="store_true")
    args = parser.parse_args()
    if args.selftest:
        asyncio.run(selftest(args.delay_ms / 1000))
    elif args.port is None or args.target is None:
        parser.error("--port e --target são obrigatórios")
    else:
        try:
            asyncio.run(serve(args))
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
