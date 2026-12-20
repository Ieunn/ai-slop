"""Drive real TCP loopback connections via the very same relay shipped to players."""
from pathlib import Path
import os
import sys
import subprocess
import socket
import time

root=Path(__file__).resolve().parents[1]
os.chdir(root)
env=os.environ.copy()
env.update({"APPDATA":str(root/".work/appdata"),"LOCALAPPDATA":str(root/".work/local"),"PYTHONUTF8":"1"})
port=38176
local=("127.0.0.1",port)
def check_lobby():
    from contextlib import ExitStack
    with ExitStack() as stack:
        def guest():
            sock=stack.enter_context(socket.create_connection(local,2))
            sock.settimeout(2)
            stream=stack.enter_context(sock.makefile("rb"))
            def send(data):
                sock.sendall(data+b"\n")
            def expect(prefix,contains=None):
                for _ in range(80):
                    got=stream.readline().strip()
                    if got.startswith(prefix) and (contains is None or contains in got):
                        return got
                    if not got.startswith(b"LIST "):
                        raise AssertionError((prefix,got))
                raise AssertionError("no matching list update")
            send(b"HI PAPER-1.0 *")
            expect(b"LOBBY")
            return send,expect,sock

        a,b,c,d,e=[guest() for _ in range(5)]
        a[0](b"CREATE PRIVATE")
        private=a[1](b"ROOM ").split()
        assert private[2:]==[b"0",b"0"]
        assert private[1] not in b[1](b"LIST 5")
        b[0](b"QUICK")
        public=b[1](b"ROOM ").split()
        assert public[2:]==[b"0",b"1"]
        listing=c[1](b"LIST 5",public[1])
        assert private[1] not in listing
        c[0](b"QUICK")
        assert c[1](b"ROOM ").split()[1:]==[public[1],b"1",b"1"]
        c[1](b"PAIRED")
        b[1](b"PAIRED")
        b[0](b"PICK 7 2 1 1")
        assert c[1](b"PICK ")==b"PICK 7 2 1 1"
        d[0](b"JOIN "+private[1])
        assert d[1](b"ROOM ").split()[1:]==[private[1],b"1",b"0"]
        a[1](b"PAIRED")
        d[1](b"PAIRED")
        e[0](b"JOIN "+private[1])
        e[1](b"NOTICE FULL")
        e[0](b"JOIN 000000")
        e[1](b"NOTICE MISSING")
        e[0](b"JOIN xyz")
        e[1](b"NOTICE CODE")
        # Frame streams must never cross from one room into another.
        for n in range(120):
            a[0](b"F %d 1073741823"%n)
            c[0](b"F %d 2048"%n)
        for n in range(120):
            assert d[1](b"F ")==b"F %d 1073741823"%n
            assert b[1](b"F ")==b"F %d 2048"%n
        a[0](b"LEAVE")
        assert a[1](b"LOBBY")==b"LOBBY"
        assert d[1](b"LOBBY")==b"LOBBY LEFT"
        b[0](b"AGAIN 0")
        c[1](b"AGAIN 0")
        e[0](b"JOIN "+private[1])
        e[1](b"NOTICE MISSING")
        c[2].shutdown(socket.SHUT_RDWR)
        assert b[1](b"LOBBY")==b"LOBBY LEFT"
        a[0](b"CREATE OPEN")
        code=a[1](b"ROOM ").split()[1]
        e[1](b"LIST 4",code)
        a[0](b"CANCEL")
        a[1](b"LOBBY")
        e[0](b"JOIN "+code)
        e[1](b"NOTICE MISSING")
        a[0](b"PING 120")
        a[1](b"PONG 120")
        print("Lobby 5 clients, two simultaneous rooms, 240 isolated inputs, quick, private, cancel, dropout PASS",flush=True)

relay=subprocess.Popen([sys.executable,"server/relay.py","--host",local[0],"--port",str(port)],env=env)
try:
    for attempt in range(50):
        if relay.poll() is not None: raise RuntimeError("cannot open relay test port")
        try:
            with socket.create_connection(local,0.15): break
        except OSError: time.sleep(.05)
    with socket.create_connection(local,2) as a, socket.create_connection(local,2) as b, socket.create_connection(local,2) as c:
        a.sendall(b"HI PAPER-1.0 3281\n")
        assert a.recv(70)==b"SEAT 0\n"
        b.sendall(b"HI PAPER-1.0 3281\n")
        assert a.recv(70)==b"PAIRED\n"
        c.sendall(b"HI PAPER-1.0 3281\n")
        assert c.recv(70)==b"ERROR FULL\n"
    with socket.create_connection(local,2) as old:
        old.sendall(b"HI PAPER-6 *\n")
        assert old.recv(70)==b"ERROR VERSION\n"
    subprocess.run([sys.executable,"server/healthcheck.py","--port",str(port),"--pair"],check=True,timeout=12)
    check_lobby()
    engine=sys.argv[1] if len(sys.argv)>1 else "godot"
    for suite in ("network","flow"):
        subprocess.run([engine,"--headless","--path","game","--script",str(root/("tests/"+suite+".gd")),"--log-file",str(root/(".work/relay_"+suite+".log")),"--","relay"],env=env,check=True,timeout=110)
finally:
    relay.terminate()
    relay.wait(timeout=5)
