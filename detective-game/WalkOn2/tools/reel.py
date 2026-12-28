"""Join the Godot Movie Maker takes. Preserve the animation and reading speed.
Usage: python tools/reel.py --ffmpeg ffmpeg. Input is under dev/masters/.
"""
import argparse
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TAKES = ["opening", "negative", "dailies"]
CUTS = {
    "WalkOn2": [(0, 9, 1431), (1, 452, 1090), (2, 305, 1401), (2, 3145, 4577)],
    "WalkOn2-Long": [(0, 9, 3453), (1, 12, 3086), (2, 12, 4580)]
}
def encode(ffmpeg, name, sections):
    args = [ffmpeg, "-hide_banner", "-v", "error", "-y", "-nostdin", "-filter_complex_threads", "4"]
    parts = []
    concat = ""
    duration = 0
    for index, (source, first, end) in enumerate(sections):
        n = end - first
        filename = ROOT / "dev" / "masters" / (TAKES[source] + ".avi")
        args.extend(["-threads", "3", "-ss", f"{first / 60:.8f}", "-t", f"{n / 60:.8f}", "-i", str(filename)])
        # Keep each take on its exact frame and audio sample boundaries.
        vf = f"[{index}:v]trim=end_frame={n},setpts=PTS-STARTPTS,setsar=1"
        af = f"[{index}:a]atrim=end_sample={800 * n},asetpts=PTS-STARTPTS"
        af += ",afade=t=in:d=0.12"
        if index == len(sections) - 1:
            vf += f",fade=t=out:s={n-29}:n=28"
            af += f",afade=t=out:st={n/60-.56:.5f}:d=0.55"
        else:
            af += f",afade=t=out:st={n/60-.16:.5f}:d=0.15"
        parts += [vf + f"[v{index}]", af + f"[a{index}]"]
        concat += f"[v{index}][a{index}]"
        duration += n
    parts.append(concat + f"concat=n={len(sections)}:v=1:a=1[v][a]")
    parts.append("[v]scale=in_color_matrix=bt601:out_color_matrix=bt709:in_range=pc:out_range=tv,format=yuv420p[screen]")
    parts.append("[a]volume=5.5dB[stereo]")
    folder = ROOT / "Reel"
    folder.mkdir(exist_ok=True)
    path = folder / (name + ".mp4")
    args += ["-filter_complex", ";".join(parts), "-map", "[screen]", "-map", "[stereo]",
             "-c:v", "libx264", "-preset", "medium", "-threads", "6", "-crf", "16", "-r", "60",
             "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
             "-movflags", "+faststart", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", str(path)]
    subprocess.run(args, check=True)
    # Read every frame and both audio channels of the deliverable.
    cmd = [ffmpeg, "-v", "error", "-xerror", "-nostdin", "-i", str(path),
           "-progress", "pipe:1", "-nostats", "-f", "null", "-"]
    info = subprocess.run(cmd, check=True, capture_output=True, text=True)
    frames = int([l.split("=")[1] for l in info.stdout.splitlines() if l.startswith("frame=")][-1])
    if abs(frames - duration) > 1:
        raise RuntimeError((frames, duration))
    print(f"{path.name}: {frames} frames, {frames/60:.2f} s, {path.stat().st_size:,} bytes", flush=True)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--only", choices=CUTS)
    options = parser.parse_args()
    for output, cuts in CUTS.items():
        if options.only in (None, output):
            encode(options.ffmpeg, output, cuts)
