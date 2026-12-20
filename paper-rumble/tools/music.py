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
from scipy.ndimage import maximum_filter1d, uniform_filter1d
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
    first = round(track["opening_s"] * RATE)
    if start < 0 or end + fade > len(x) or not start + fade < first < end:
        raise ValueError(f"Invalid loop region: {name}")
    # Cut a whole number of bars, including any rest deliberately skipped.
    # Retain the downbeat of the next phrase after each overlap.
    loop = x[start:end].copy()
    angle = np.linspace(0, np.pi / 2, fade, dtype="float32")[:, None]
    dry, wet = np.cos(angle), np.sin(angle)
    loop[:fade] = x[end:end + fade] * dry + loop[:fade] * wet
    cursor = first - start
    if "omit_s" in track:
        before, size = [round(v * RATE) for v in track["omit_s"]]
        at = before - start
        if not fade < at < at + size < n - fade or at <= cursor < at + size + fade:
            raise ValueError(f"Invalid rest: {name}")
        loop[at + size:at + size + fade] *= wet
        loop[at + size:at + size + fade] += loop[at:at + fade] * dry
        loop = np.concatenate([loop[:at], loop[at + size:]])
        if cursor > at:
            cursor -= size
        n -= size
    # Start on the hook. Move the edit into the song, leaving contiguous
    # samples at the actual engine loop point, close to a stereo zero crossing.
    radius = round(0.009 * RATE)
    area = loop[cursor-radius:cursor+radius]
    cursor += np.argmin(np.max(np.abs(area), axis=1)) - radius
    loop = np.roll(loop, -cursor, axis=0)
    loop *= track["rms"] / rms(loop)
    # One look-ahead envelope for both channels preserves the stereo image.
    # Smooth on a circle, including the transient at the start of playback.
    envelope = maximum_filter1d(np.max(np.abs(loop), axis=1), size=377, mode="wrap")
    gain = np.minimum(1, .734 / np.maximum(envelope, 1e-6))
    loop *= uniform_filter1d(gain, size=217, mode="wrap")[:, None]
    # A millisecond around the chosen zero crossing protects against
    # independent first and last Vorbis window reconstruction errors.
    edge_fade = np.sin(np.linspace(0, np.pi / 2, 57, dtype="float32"))[:, None]
    loop[:57] *= edge_fade
    loop[-57:] *= edge_fade[::-1]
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
    if rate != RATE or mix.shape != loop.shape or peak > .97 or edge > .04 or not np.all(np.isfinite(mix)):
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
