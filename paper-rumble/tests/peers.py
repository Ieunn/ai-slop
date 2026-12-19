"""End-to-end verification at normal speed in two independent OS processes."""
import os
import pathlib
import subprocess
import sys
import time
import tempfile
from zipfile import ZipFile
import shutil

root=pathlib.Path(__file__).resolve().parents[1]
work=root/".work"
release=work/"unpacked"/"PaperRumble"
server=work/"unpacked"/"PaperRumble-Lobby"/"relay.py"
lag="--jitter" in sys.argv
group="--group" in sys.argv
params=[arg for arg in sys.argv[1:] if arg not in ("--jitter","--group")]
if group and params: raise SystemExit("--group checks an exported ZIP only")
debug=bool(params)
if debug:
    executable=pathlib.Path(params[0]).resolve()
    server=root/"server"/"relay.py"
else:
    executable=release/"PaperRumble.exe"
options=["--headless"]+(["--path",str(root/"game")] if debug else [])
children=[]
work.mkdir(exist_ok=True)
test=tempfile.TemporaryDirectory(prefix="lobby-run-",dir=work)
private=pathlib.Path(test.name)
try:
    if group:
        name="PaperRumble-Win64.zip"
        archive=private/name
        shutil.copyfile(root/"dist"/name,archive)
        generator=server.with_name("make_client.py")
        subprocess.run([sys.executable,str(generator),str(archive),"127.0.0.1:38187"],check=True)
        delivery=private/(archive.stem+"-Group.zip")
        with ZipFile(delivery) as z:
            assert z.read("PaperRumble/server.txt").decode("utf-8-sig").strip()=="127.0.0.1:38187"
            z.extractall(private)
        executable=private/"PaperRumble"/"PaperRumble.exe"
        print("Test release with preset in freshly generated group archive",flush=True)
    if lag:
        relay=subprocess.Popen([sys.executable,str(root/"tests"/"delay.py")]+(["--source"] if debug else []))
    else:
        relay=subprocess.Popen([sys.executable,str(server),"--host","127.0.0.1","--port","38187"])
    children.append(relay)
    time.sleep(.36)
    assert relay.poll() is None,"lobby failed to start"
    for i in range(2):
        env={**os.environ,"APPDATA":str(private/f"process-app-{i}"),"LOCALAPPDATA":str(private/f"process-local-{i}")}
        args=[str(executable),*options,"--log-file",str(work/f"peer{i}.log"),"--","--verify-lobby"]
        if group: args.append("--verify-preset")
        child=subprocess.Popen(args,env=env,cwd=executable.parent,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
        children.append(child)
        time.sleep(.48)
    checks=[]
    for i,child in enumerate(children[1:]):
        code=child.wait(timeout=205)
        lines=(work/f"peer{i}.log").read_text(encoding="utf-8").splitlines()
        print(*lines[-7:],sep="\n",flush=True)
        assert code==0 and not any("ERROR:" in l for l in lines),f"client {i} failed"
        assert any("PEER LOBBY PASS" in l for l in lines)
        if group: assert any("PEER PRESET PASS" in l for l in lines)
        if lag:
            rewinds=next(int(l.split()[2]) for l in lines if l.startswith("PEER ROLLBACK "))
            assert rewinds>0,"no rollbacks during jitter test"
        checks.append(next(l for l in lines if l.startswith("PEER END ")))
    assert checks[0]==checks[1],checks
    print("INDEPENDENT CLIENTS MATCH",checks[0],flush=True)
finally:
    for child in children:
        if child.poll() is None:
            child.terminate()
            child.wait(6)
    test.cleanup()
