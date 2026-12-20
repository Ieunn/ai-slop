#!/usr/bin/env python3
"""Paper Rumble lobby and input relay. Python 3.10+, no dependencies."""
import argparse
import asyncio
import contextlib
import re
import secrets
import socket
from dataclasses import dataclass, field

PROTOCOL = b"PAPER-1.0"
CODE = re.compile(rb"[0-9]{4,8}")
FRAME = re.compile(rb"(?:PICK|F|HASH|AGAIN)(?: -?[0-9]{1,16}){1,4}\n")
HEARTBEAT = re.compile(rb"(?:PING|PONG) [0-9]{1,16}\n")


@dataclass(eq=False)
class Guest:
    writer: asyncio.StreamWriter
    lobby: bool
    room: object = None
    seat: int = -1

    def send(self, value):
        if not self.writer.is_closing():
            self.writer.write(value + b"\n")


@dataclass
class Room:
    code: bytes
    public: bool
    players: list = field(default_factory=list)


class Rooms:
    def __init__(self):
        self.rooms = {}
        self.guests = set()

    def available(self):
        return [room for room in self.rooms.values() if room.public and len(room.players) == 1]

    def announce(self):
        codes = [room.code for room in self.available()][:12]
        total = sum(player.lobby for player in self.guests)
        line = b"LIST %d" % total + (b" " + b" ".join(codes) if codes else b"")
        for player in self.guests:
            if player.lobby and not player.room:
                player.send(line)

    def seat(self, player, code, create=False, public=False):
        if player.room:
            return
        if not CODE.fullmatch(code):
            player.send(b"NOTICE CODE" if player.lobby else b"ERROR CODE")
            return
        if code not in self.rooms:
            if not create:
                player.send(b"NOTICE MISSING")
                return
            self.rooms[code] = Room(code, public)
        room = self.rooms[code]
        if len(room.players) == 2:
            player.send(b"NOTICE FULL" if player.lobby else b"ERROR FULL")
            return
        player.seat = len(room.players)
        room.players.append(player)
        player.room = room
        if player.lobby:
            player.send(b"ROOM %s %d %d" % (room.code, player.seat, room.public))
        else:
            player.send(b"SEAT %d" % player.seat)
        if player.seat == 1:
            for peer in room.players:
                peer.send(b"PAIRED")
        self.announce()

    def create(self, player, public):
        while True:
            code = str(secrets.randbelow(900000) + 100000).encode()
            if code not in self.rooms:
                return self.seat(player, code, True, public)

    def leave(self, player, gone=False):
        if gone:
            self.guests.discard(player)
        if player.room:
            room = player.room
            self.rooms.pop(room.code, None)
            for guest in room.players:
                guest.room = None
                guest.seat = -1
                if guest is player and gone:
                    continue
                if guest.lobby:
                    # Return to the lobby and explain the reason in one record.
                    # TCP may deliver separate lines on different game ticks.
                    opponent_left = guest is not player and len(room.players) == 2
                    guest.send(b"LOBBY LEFT" if opponent_left else b"LOBBY")
                else:
                    guest.send(b"ERROR GONE")
                    guest.writer.close()
        self.announce()

    def menu(self, player, data):
        if data == b"LIST":
            self.announce()
        elif data == b"QUICK":
            waiting = self.available()
            if waiting:
                self.seat(player, waiting[0].code)
            else:
                self.create(player, True)
        elif data in (b"CREATE OPEN", b"CREATE PRIVATE"):
            self.create(player, data == b"CREATE OPEN")
        elif data.startswith(b"JOIN "):
            self.seat(player, data[5:])
        # Old frame packets may already be in transit when a peer leaves.

    async def accept(self, reader, writer):
        player = None
        try:
            writer.get_extra_info("socket").setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            greeting = (await asyncio.wait_for(reader.readline(), 10)).strip().split()
            if greeting == [b"HEALTH"]:
                # Do not create a ghost player or broadcast a room list for Docker.
                writer.write(b"OK " + PROTOCOL + b"\n")
                await writer.drain()
                return
            if len(greeting) != 3 or greeting[:2] != [b"HI", PROTOCOL]:
                writer.write(b"ERROR VERSION\n")
                await writer.drain()
                return
            code = greeting[2]
            lobby = code == b"*"
            player = Guest(writer, lobby)
            self.guests.add(player)
            if lobby:
                player.send(b"LOBBY")
                self.announce()
            else:
                self.seat(player, code, True)
                if not player.room:
                    return
            await writer.drain()
            while not writer.is_closing():
                paired = player.room and len(player.room.players) == 2
                timeout = 35 if paired or lobby else 900
                line = await asyncio.wait_for(reader.readline(), timeout)
                if not line:
                    break
                # The room can change while the coroutine is waiting for this line.
                paired = player.room and len(player.room.players) == 2
                data = line.rstrip(b"\r\n")
                if HEARTBEAT.fullmatch(line) and not paired:
                    if data.startswith(b"PING "):
                        player.send(b"PONG " + data[5:])
                elif data in (b"LEAVE", b"CANCEL"):
                    if not lobby:
                        break
                    self.leave(player)
                elif lobby and not player.room:
                    self.menu(player, data)
                elif paired and (FRAME.fullmatch(line) or HEARTBEAT.fullmatch(line)):
                    other = player.room.players[1 - player.seat].writer
                    other.write(line)
                    await other.drain()
                await writer.drain()
        except (ConnectionError, OSError, asyncio.TimeoutError, ValueError):
            pass
        finally:
            if player is not None:
                self.leave(player, True)
            writer.close()
            with contextlib.suppress(ConnectionError, OSError):
                await writer.wait_closed()


async def run(host, port):
    rooms = Rooms()
    server = await asyncio.start_server(rooms.accept, host, port, limit=192)
    print(f"Paper Rumble 1.0 - TCP {host}:{port} - Ctrl+C stops the server", flush=True)
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=36143)
    args = parser.parse_args()
    try:
        asyncio.run(run(args.host, args.port))
    except KeyboardInterrupt:
        pass
