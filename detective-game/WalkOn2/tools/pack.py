"""Build the two hand-off archives from a clean Windows release and its sources.

python tools/pack.py --extract-check
Requires Python 3.10 or newer. Run tools/release.ps1 -Destination Distribution
before packaging. The release and sources are compared before they are zipped.
"""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {'.godot', '.git', '__pycache__', '.vs', '.vscode', '.idea'}
SKIP = {'.bak', '.part', '.pck', '.avi', '.tmp', '.log', '.pyc', '.mp4'}
BINARY = {'.png', '.jpg', '.jpeg', '.ogg', '.webp'}
ALLOWED_TOOLS = ['play.ps1', 'release.ps1', 'verify.ps1', 'pack.py', 'reel.py']


def fingerprint(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda: f.read(1048576), b''):
            digest.update(chunk)
    return digest.hexdigest()


def files(root: Path):
    for p in sorted(root.rglob('*')):
        if not p.is_file() or p.is_symlink() or not p.resolve().is_relative_to(root.resolve()):
            continue
        parts = p.relative_to(root).parts
        if any(k in SKIP_DIRS for k in parts) or p.suffix.lower() in SKIP:
            continue
        if p.name.startswith('.') and p.name != '.gdignore':
            continue
        if p.name in ('Thumbs.db', 'desktop.ini', 'export_credentials.cfg'):
            continue
        yield p


def collect(release: Path) -> tuple[list[Path], list[Path]]:
    game = ROOT / 'Game'
    if not (game/'Book'/'.gdignore').is_file():
        raise RuntimeError("Missing Book/.gdignore")
    preset = (game/'export_presets.cfg').read_text('utf-8')
    if 'custom_template/release=""' not in preset:
        raise RuntimeError("Finish the export and remove local template paths first.")
    windows = [release/'WalkOn2.exe', release/'先读我.txt', release/'改图和改字.md']
    source = [ROOT/'README.md', ROOT/'.gitignore']
    source += [ROOT/'tools'/f for f in ALLOWED_TOOLS]
    source += list(files(ROOT/'Design'))
    source += list(files(ROOT/'Legal'))
    for p in files(game):
        rel = p.relative_to(game)
        if rel.parts[0] == 'fonts' and p.name not in {'Text.ttf', 'Text.ttf.import'}:
            continue
        source.append(p)
        if rel.parts[0] == 'Book' and p.name != '.gdignore':
            packed = release/rel
            if not packed.is_file() or fingerprint(p) != fingerprint(packed):
                raise RuntimeError(f'Book mismatch: {rel}')
            windows.append(packed)
    for p in files(ROOT/'Legal'):
        path = release/p.relative_to(ROOT)
        if fingerprint(p) != fingerprint(path):
            raise RuntimeError(f'Notice mismatch: {p.name}')
        windows.append(path)
    for name in ['先读我.txt', '改图和改字.md']:
        if (ROOT/'Design'/name).read_text('utf-8') != (release/name).read_text('utf-8-sig'):
            raise RuntimeError(f'Refresh {name} in the release')
    for p in source + windows:
        if not p.is_file():
            raise FileNotFoundError(p)
    return windows, source


def package(kind: str, root: Path, paths: list[Path], check: Path | None) -> Path:
    output = ROOT/f'WalkOn2-{kind}.zip'
    temp = output.with_suffix('.zip.part')
    base = 'WalkOn2' if kind == 'Windows' else 'WalkOn2-Source'
    entries = {f'{base}/{p.relative_to(root).as_posix()}': p for p in paths}
    if len(entries) != len(paths):
        raise ValueError('Duplicate archive name')
    with ZipFile(temp, 'w', compression=ZIP_DEFLATED, compresslevel=6) as z:
        for name, p in sorted(entries.items()):
            how = ZIP_STORED if p.suffix.lower() in BINARY else ZIP_DEFLATED
            z.write(p, arcname=name, compress_type=how)
    with ZipFile(temp) as z:
        if z.testzip() is not None or set(z.namelist()) != set(entries):
            raise RuntimeError('Archive failed verification')
        if check:
            folder = check / ('试玩包 目录' if kind == 'Windows' else '源码 目录')
            folder.mkdir(parents=True, exist_ok=False)
            z.extractall(folder)
            for name, p in entries.items():
                if fingerprint(folder/name) != fingerprint(p):
                    raise RuntimeError(f'Extraction mismatch: {name}')
            print('Checked', folder/base, flush=True)
    temp.replace(output)
    print(output.name, len(entries), 'files', output.stat().st_size, 'bytes', flush=True)
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--release', default='Distribution')
    parser.add_argument('--extract-check', action='store_true')
    options = parser.parse_args()
    release = (ROOT/options.release).resolve()
    windows, source = collect(release)
    check = None
    if options.extract_check:
        check = ROOT/'dev'/'check'
        k = 1
        while check.exists():
            k += 1
            check = ROOT/'dev'/f'check-{k}'
        check.mkdir(parents=True)
    outputs = [package('Windows', release, windows, check), package('Source', ROOT, source, check)]
    for video in ('WalkOn2.mp4', 'WalkOn2-Long.mp4'):
        if (p := ROOT/'Reel'/video).is_file():
            outputs.append(p)
    lines = [f'{fingerprint(p)}  {p.relative_to(ROOT).as_posix()}\n' for p in outputs]
    (ROOT/'SHA256SUMS.txt').write_text(''.join(lines), encoding='utf-8', newline='\n')


if __name__ == '__main__':
    main()
