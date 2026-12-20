"""Master the stereo loops listed in score.json from lossless renders.

    python tools/music.py /path/to/renders

Requires numpy, scipy, soundfile>=0.13 with Vorbis support. Normal builds
use the checked-in Ogg files. Cut points come from the actual takes.
"""
import argparse
import json
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

RATE = 44100
HERE = Path(__file__).resolve().parent


def rms(x):
    return float(np.sqrt(np.mean(np.square(x))))


def master(path, track, out):
    name = track["name"]
    x, sr = sf.read(path / (name + ".flac"), dtype="float32", always_2d=True)
    if sr != 48000 or x.shape[1] != 2:
        raise ValueError(f"Expected 48 kHz stereo: {name}")
    x = resample_poly(x, 147, 160, axis=0)
    x = sosfilt(butter(2, 29, fs=RATE, btype="highpass", output="sos"), x, axis=0).astype(np.float32)
    start, n, fade = [round(track[k] * RATE) for k in ("in_s", "length_s", "blend_s")]
    end = start + n
    if end + fade > len(x):
        raise ValueError(f"Insufficient post-roll: {name}")
    # Use post-roll at the beginning so seam smoothing never shifts the beat.
    loop = x[start:end].copy()
    angle = np.linspace(0, np.pi / 2, fade, dtype="float32")[:, None]
    loop[:fade] = x[end:end + fade] * np.cos(angle) + loop[:fade] * np.sin(angle)
    loop *= track["rms"] / rms(loop)
    # Leave transients intact until the soft knee and allow for Vorbis overshoot.
    hot = np.abs(loop) > .695
    loop[hot] = np.sign(loop[hot]) * (.695 + .191 * np.tanh((np.abs(loop[hot]) - .695) / .191))
    target = out / (name + ".ogg")
    pending = target.with_suffix(".tmp")
    # The Windows libvorbis build uses stack buffers proportional to each write.
    with sf.SoundFile(pending, "w", samplerate=RATE, channels=2, format="OGG",
                      subtype="VORBIS", compression_level=.52) as ogg:
        for i in range(0, n, 8192):
            ogg.write(loop[i:i + 8192])
    mix, rate = sf.read(pending, dtype="float32", always_2d=True)
    peak = np.max(np.abs(mix))
    edge = np.max(np.abs(mix[0] - mix[-1]))
    if rate != RATE or mix.shape != loop.shape or peak > 1 or not np.all(np.isfinite(mix)):
        raise ValueError(f"Bad encode: {name}, peak {peak}")
    pending.replace(target)
    print(f"{name:6} {n / RATE:.2f}s  rms {rms(mix):.3f}  peak {peak:.3f}  wrap {edge:.4f}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("--out", type=Path, default=HERE.parent / "game" / "audio")
    args = cli.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for item in json.loads((HERE / "score.json").read_text(encoding="utf8")):
        master(args.source, item, args.out)
