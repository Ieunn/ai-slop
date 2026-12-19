"""Give the actual lobby a loopback input stream with repeatable delivery stalls."""
import asyncio
import sys
import contextlib
from pathlib import Path

# The normal server is unmodified. Limit this harness to same-machine tests.
src = Path(__file__).resolve().parents[1]
sys.path.insert(0, str((src/"server") if "--source" in sys.argv else
                       (src/".work"/"unpacked"/"PaperRumble-Lobby")))
from relay import Rooms


class DelayedLines:
    def __init__(self):
        self.q = asyncio.Queue()
        self.loop = asyncio.get_running_loop()

    async def buffer(self, reader):
        count = 0
        while True:
            line = await reader.readline()
            # About 65 ms each way. A burst periodically holds later frames back.
            ms = 55 + (count * 13) % 19 + (151 if count % 197 == 53 else 0)
            self.q.put_nowait((self.loop.time() + ms * 0.001, line))
            if not line:
                return
            count += 1

    async def readline(self):
        when, data = await self.q.get()
        wait = when - self.loop.time()
        if wait > 0:
            await asyncio.sleep(wait)
        return data


async def run():
    rooms = Rooms()

    async def connect(reader, writer):
        pipe = DelayedLines()
        pump = asyncio.create_task(pipe.buffer(reader))
        try:
            await rooms.accept(pipe, writer)
        finally:
            pump.cancel()
            with contextlib.suppress(asyncio.CancelledError, ConnectionError):
                await pump

    server = await asyncio.start_server(connect, "127.0.0.1", 38187, limit=192)
    print("Local lobby with 55-73 ms input delay per direction and periodic 151 ms stalls", flush=True)
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    asyncio.run(run())
