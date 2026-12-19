"""Create the two final deliveries, using explicit allow lists and stable names."""
from pathlib import Path
import shutil
import sys
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
GAME = DIST / "PaperRumble"
BINARY = ["PaperRumble.exe", "PaperRumble.pck"]
DOCS = ["快速上手.txt", "角色取材.md", "server.txt"]
CHART = "经典出招表.png"
LOBBY = ["联机说明.txt", "腾讯云部署.md", "relay.py", "healthcheck.py", "paper-rumble.service",
         "运行大厅.cmd", "make_client.py", "制作群友包.cmd", "Dockerfile", "compose.yaml", ".dockerignore"]


def archive(kind, folder, directory, names):
    result = DIST / f"PaperRumble-{kind}.zip"
    stage = result.with_suffix(".zip.tmp")
    with ZipFile(stage, "w", ZIP_DEFLATED, compresslevel=6) as packed:
        for name in sorted(names):
            packed.write(directory / name, folder + "/" + name)
    stage.replace(result)
    print(f"{result.name}   {len(names)} files   {result.stat().st_size:,} bytes", flush=True)
    return result


def main():
    for name in BINARY:
        path = GAME / name
        if not path.is_file() or path.stat().st_size < 5_000_000:
            raise FileNotFoundError(path)
    licenses = [p.relative_to(ROOT).as_posix() for p in (ROOT / "licenses").glob("*.txt")]
    (GAME / "licenses").mkdir(exist_ok=True)
    for name in DOCS + licenses:
        if name in DOCS and name.endswith(".txt"):
            data = (ROOT / name).read_text(encoding="utf-8-sig").replace("\n", "\r\n")
            (GAME / name).write_bytes(data.encode("utf-8-sig"))
        else:
            shutil.copy2(ROOT / name, GAME / name)
    shutil.copy2(ROOT / "reference" / CHART, GAME / CHART)
    game = archive("Win64", "PaperRumble", GAME, BINARY + DOCS + licenses + [CHART])
    lobby = archive("Lobby", "PaperRumble-Lobby", ROOT / "server", LOBBY)
    if "--unpack-test" in sys.argv:
        for item in (game, lobby):
            with ZipFile(item) as packed:
                packed.extractall(ROOT / ".work" / "unpacked")


if __name__ == "__main__":
    main()
