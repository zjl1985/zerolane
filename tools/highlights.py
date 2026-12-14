"""Encode a continuous free-flight clip or a full escort and 18 seconds of excerpts.

Input is the default 30 fps, 1440 x 810 Movie Maker AVI. Only footage and sound
from that file are used. No interpolation, titles, different score, or new HUD.
"""

import argparse
import json
import subprocess
import zipfile
from pathlib import Path

BUILD = Path(__file__).resolve().parents[1] / "build"
# Half-open video frame intervals, synced to the 48 kHz game mix.
SHOTS = [
    (36, 138),  # Departure
    (219, 282),  # First interception
    (747, 822),  # Recover a supply
    (1767, 1854),  # Warden arrives
    (2337, 2409),  # Clear the blockade
    (2475, 2550),  # Approach
    (2685, 2751),  # Dock and see results
]
FPS = 30
assert sum(end - start for start, end in SHOTS) == 18 * FPS
COLOR = "in_color_matrix=bt601:out_color_matrix=bt709:in_range=full:out_range=tv:flags=lanczos"
FORMAT = "format=yuv420p"


def probe(movie, minimum_frames=SHOTS[-1][1]):
    args = ["ffprobe", "-v", "error", "-show_streams", "-of", "json", movie]
    streams = json.loads(subprocess.check_output(args))["streams"]
    video = next(s for s in streams if s["codec_type"] == "video")
    audio = next(s for s in streams if s["codec_type"] == "audio")
    if (video["codec_name"], video["r_frame_rate"], audio["sample_rate"]) != ("mjpeg", "30/1", "48000"):
        raise ValueError("Expected Godot Movie Maker AVI at 30 FPS and 48 kHz")
    if int(video.get("nb_frames", 0)) < minimum_frames:
        raise ValueError("Recording is shorter than the requested duration.")
    return float(video["duration"])


def montage(width):
    graph = []
    clips = []
    for i, (start, end) in enumerate(SHOTS):
        duration = (end - start) / FPS
        graph.append(f"[0:v]trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS[v{i}]")
        fade = 0.38 if i + 1 == len(SHOTS) else 0.06
        graph.append(
            f"[0:a]atrim=start_sample={start * 1600}:end_sample={end * 1600},"
            f"asetpts=PTS-STARTPTS,afade=t=in:d=0.04,afade=t=out:st={duration - fade:.6f}:d={fade}[a{i}]"
        )
        clips.append(f"[v{i}][a{i}]")
    graph.append("".join(clips) + f"concat=n={len(SHOTS)}:v=1:a=1[cut][audio]")
    graph.append(f"[cut]scale={width}:-2:{COLOR},{FORMAT}[video]")
    return ["-filter_complex", ";".join(graph), "-map", "[video]", "-map", "[audio]"]


def encode(source, name, filters, video, sound):
    dest = BUILD / f"Zerolane-{name}.mp4"
    # Leave an existing preview intact if the encode is interrupted.
    pending = dest.with_suffix(".tmp.mp4")
    subprocess.run(
        [
            "ffmpeg",
            "-loglevel",
            "error",
            "-nostdin",
            "-y",
            "-filter_complex_threads",
            "2",
            "-filter_threads",
            "2",
            "-i",
            source,
            *filters,
            "-c:v",
            "libx264",
            "-threads",
            "4",
            "-preset",
            "fast",
            "-colorspace",
            "bt709",
            "-color_primaries",
            "bt709",
            "-color_trc",
            "bt709",
            "-g",
            "60",
            *video,
            "-c:a",
            "aac",
            "-b:a",
            sound,
            "-movflags",
            "+faststart",
            pending,
        ],
        check=True,
    )
    pending.replace(dest)
    print(name, round(dest.stat().st_size / 1e6, 2), "MB", flush=True)
    return dest


def sector_clip(source):
    """Encode one uninterrupted 18 s pass, excluding only shutdown frames."""
    probe(source, 18 * FPS)
    for width, label, crf, cap, buffer, audio in [
        (1440, "sector", "17", "9900k", "13200k", "160k"),
        (960, "sector-mobile", "23", "1650k", "2450k", "112k"),
    ]:
        dest = encode(
            source,
            label,
            ["-t", "18", "-vf", f"scale={width}:-2:{COLOR},{FORMAT}", "-af", "afade=t=out:st=17.6:d=0.4"],
            ["-crf", crf, "-maxrate", cap, "-bufsize", buffer],
            audio,
        )
        if width == 960:
            with zipfile.ZipFile(BUILD / "Zerolane-sector.zip", "w") as archive:
                archive.write(dest, arcname=dest.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("avi", nargs="?", type=Path)
    parser.add_argument("--sector", action="store_true", help="encode the continuous sector demo")
    args = parser.parse_args()
    if args.sector:
        sector_clip(args.avi or BUILD / "sector.avi")
        raise SystemExit(0)
    source = args.avi or BUILD / "escort.avi"
    duration = probe(source)
    BUILD.mkdir(exist_ok=True)
    encode(
        source,
        "18s",
        [*montage(1440), "-r", "30"],
        ["-crf", "17", "-maxrate", "9900k", "-bufsize", "13200k"],
        "160k",
    )
    mobile = encode(
        source,
        "mobile",
        [*montage(960), "-r", "30"],
        ["-crf", "23", "-maxrate", "1650k", "-bufsize", "2450k"],
        "112k",
    )
    with zipfile.ZipFile(BUILD / "Zerolane-clip.zip", "w") as archive:
        archive.write(mobile, arcname=mobile.name)
    encode(
        source,
        "escort",
        ["-vf", f"scale={COLOR},{FORMAT}", "-af", f"afade=t=out:st={duration - 1.1:.6f}:d=1"],
        ["-crf", "20", "-maxrate", "6400k", "-bufsize", "12800k"],
        "160k",
    )
