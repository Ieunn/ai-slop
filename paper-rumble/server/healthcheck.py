"""Check a running Paper Rumble lobby. --pair also exercises a private room."""
import argparse
from contextlib import ExitStack
import socket
import sys

from relay import PROTOCOL


def probe(address, pair=False):
    with ExitStack() as stack:
        def connect():
            conn = stack.enter_context(socket.create_connection(address, 3))
            stream = stack.enter_context(conn.makefile("rb"))

            def send(data):
                conn.sendall(data + b"\n")

            def receive(prefix):
                while True:
                    line = stream.readline(193).strip()
                    if line.startswith(prefix):
                        return line
                    if not line.startswith(b"LIST "):
                        raise RuntimeError(f"Expected {prefix!r}, got {line!r}")

            return send, receive

        send, receive = connect()
        send(b"HEALTH")
        current = receive(b"OK ")
        if current != b"OK " + PROTOCOL:
            raise RuntimeError(f"Expected {PROTOCOL!r}, got {current!r}. Redeploy the matching lobby.")
        if not pair:
            return
        a, b = connect(), connect()
        for send, receive in (a, b):
            send(b"HI " + PROTOCOL + b" *")
            receive(b"LOBBY")
        a[0](b"CREATE PRIVATE")
        room = a[1](b"ROOM ").split()[1]
        b[0](b"JOIN " + room)
        b[1](b"ROOM " + room + b" 1 0")
        for send, receive in (a, b):
            receive(b"PAIRED")
        for src, dst in ((a, b), (b, a)):
            src[0](b"F 1 16")
            dst[1](b"F 1 16")
        a[0](b"LEAVE")
        a[1](b"LOBBY")
        b[1](b"LOBBY LEFT")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=36143)
    parser.add_argument("--pair", action="store_true")
    args = parser.parse_args()
    try:
        probe((args.host, args.port), args.pair)
    except (OSError, RuntimeError) as exc:
        sys.exit(f"Lobby check failed: {exc}")
    print("OK", PROTOCOL.decode(), "private room and two-way relay" if args.pair else "lobby")
