"""Inventory, timecoded video contact sheets, video checks and Bilibili cover checks."""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys

try:
    import av
except ModuleNotFoundError as exc:
    exc.add_note(f'Run "{sys.executable}" -B "{Path(__file__).resolve().parents[2] / "setup_env.py"}" and retry.')
    raise

MEDIA = set("mov mp4 m4v mkv webm avi ts mts m2ts flv ogv mp3 flac m4a ogg opus wav aac aiff caf".split())
SKIP = {"成片", "build", "node_modules", "__pycache__", "DerivedData"}


def ffmpeg():
    options = [os.getenv("PV_FFMPEG"), "ffmpeg"]
    try:
        import imageio_ffmpeg
        options.append(imageio_ffmpeg.get_ffmpeg_exe())
    except (ImportError, RuntimeError):
        pass
    for exe in filter(None, options):
        try:
            probe = subprocess.run([exe, "-version"], capture_output=True, timeout=8)
            if probe.returncode == 0:
                return exe
        except (OSError, subprocess.TimeoutExpired):
            continue
    raise RuntimeError("Set PV_FFMPEG or rerun Skills/setup_env.py")


def inspect(path):
    path = Path(path).resolve(strict=True)
    with av.open(str(path)) as source:
        v = next((s for s in source.streams.video if not (s.disposition & av.stream.Disposition.attached_pic)), None)
        a = next(iter(source.streams.audio), None)
        data = dict(path=str(path), title=source.metadata.get("title", ""),
                    seconds=source.duration / av.time_base if source.duration else None)
        if v:
            c = v.codec_context
            data["video"] = dict(codec=c.name, width=c.width, height=c.height,
                                 fps=float(v.average_rate or 0), frames=v.frames,
                                 seconds=float(v.duration*v.time_base) if v.duration else None,
                                 pix_fmt=c.pix_fmt, bt709=c.colorspace == 1)
        if a:
            c = a.codec_context
            data["audio"] = dict(codec=c.name, rate=c.sample_rate, channels=c.channels,
                                 seconds=float(a.duration*a.time_base) if a.duration else None)
        return data


def scan(paths):
    seen = set()
    for item in paths:
        if not item.exists():
            raise FileNotFoundError(item)
        for path in sorted(item.rglob("*")) if item.is_dir() else [item]:
            if item.is_dir():
                if any(s.startswith(".") or s in SKIP for s in path.relative_to(item).parts):
                    continue
                if path.suffix.lower()[1:] not in MEDIA or path.is_symlink():
                    continue
            if not path.is_file() or path.resolve() in seen:
                continue
            seen.add(path.resolve())
            try:
                yield inspect(path)
            except (OSError, ValueError) as exc:
                yield {"path": str(path), "error": str(exc)}


def sheet(path, out, count, start, end):
    """Sample decoded video by timestamp, including variable-rate sources."""
    from PIL import Image, ImageDraw
    if out.exists() or not 1 <= count <= 80:
        raise ValueError("Use a new output path and 1–80 samples")
    with av.open(str(path)) as src:
        v = next(s for s in src.streams.video if not (s.disposition & av.stream.Disposition.attached_pic))
        origin = v.start_time or 0
        end = end if end is not None else (float(v.duration*v.time_base) if v.duration else src.duration / av.time_base)
        if not 0 <= start < end:
            raise ValueError("Invalid time range")
        cols = min(count, 4)
        result = Image.new("RGB", (cols*336, math.ceil(count/cols)*216), "#101318")
        draw = ImageDraw.Draw(result)
        v.codec_context.thread_type = "AUTO"
        for i in range(count):
            t = start + i * (end - start) / count
            seek = origin + int(t / v.time_base)
            src.seek(seek, stream=v, backward=True)
            for frame in src.decode(v):
                if frame.pts is not None and frame.pts >= seek:
                    break
            else:
                raise ValueError(f"Cannot decode at {t:.3f}s")
            pic = frame.to_image()
            pic.thumbnail((332, 188))
            x, y = i % cols * 336, i // cols * 216
            result.paste(pic, (x+(336-pic.width)//2, y+(188-pic.height)//2))
            draw.text((x+6, y+191), f"{float((frame.pts-origin)*v.time_base):.3f}s", fill="white")
        with out.open("xb") as f:
            result.save(f, "JPEG", quality=91)


def covers(home, space):
    """Check both exported files without modifying the artwork."""
    from PIL import Image

    results = {}
    for slot, path, size in (("home", home, (1200, 900)), ("space", space, (1920, 1080))):
        row = results[slot] = dict(path=str(path), expected=size, ok=False)
        try:
            with Image.open(path) as image:
                image.load()
                rotated = image.getexif().get(274) in (5, 6, 7, 8)
                row.update(actual=image.size, rotated=rotated, ok=image.size == size and not rotated)
        except (OSError, ValueError, Image.DecompressionBombError) as exc:
            row["error"] = str(exc)
    print(json.dumps(results, ensure_ascii=False, indent=2))
    return 0 if all(row["ok"] for row in results.values()) else 1


def audit(path, seconds, fps, width, height):
    info = inspect(path)
    v, a = info.get("video", {}), info.get("audio", {})
    if not v or not a or not (seconds > 0 and fps > 0):
        raise ValueError("Valid video and audio streams, target duration and frame rate are required")
    cmd = [ffmpeg(), "-nostdin", "-hide_banner", "-nostats", "-xerror", "-i", str(path),
           "-map", "0:v:0", "-map", "0:a:0",
           "-vf", "blackdetect=d=0.15:pix_th=0.06,freezedetect=n=-50dB:d=0.4",
           "-af", "silencedetect=n=-50dB:d=0.4,loudnorm=I=-14:TP=-1.5:LRA=10:print_format=json",
           "-f", "null", "-"]
    job = subprocess.run(cmd, stderr=subprocess.PIPE, text=True, errors="replace")
    log = job.stderr
    if job.returncode:
        raise RuntimeError(log[-1200:])
    found = re.search(r'\{\s*"input_i"[^}]+\}', log)
    if not found:
        raise RuntimeError("No audio measurements obtained")
    mix = json.loads(found.group())
    loud, peak = float(mix["input_i"]), float(mix["input_tp"])
    with av.open(str(path)) as src:
        video = src.streams.video[0]
        stamps = sorted(pkt.pts for pkt in src.demux(video) if pkt.pts is not None)
        cadence = len(stamps) == round(seconds*fps) and all(
            abs(pts * float(video.time_base) - idx/fps) <= float(video.time_base)*.51
            for idx, pts in enumerate(stamps))
    checks = {
        "cadence": cadence,
        "resolution": (v["width"], v["height"]) == (width, height),
        "frames": v["frames"] == round(seconds*fps) and abs(v["fps"]-fps) < 0.001,
        "duration": all(abs((d or 0)-seconds) < 1/fps for d in (info["seconds"], v["seconds"])),
        "sync_length": abs((a["seconds"] or 0)-seconds) < max(1/fps, .025),
        "video": v["codec"] == "h264" and v["pix_fmt"] == "yuv420p" and v["bt709"],
        "audio": a["codec"] == "aac" and a["rate"] == 48000 and a["channels"] == 2,
        "loudness": -16 <= loud <= -12 and peak <= -1.0,
    }
    with path.open("rb") as f:
        info["sha256"] = hashlib.file_digest(f, "sha256").hexdigest()
    info.update(checks=checks, LUFS=mix["input_i"], dBTP=mix["input_tp"],
                review=[line.partition("] ")[2] for line in log.splitlines()
                        if re.search(r"black_start:|freeze_(start|end):|silence_(start|end):", line)])
    print(json.dumps(info, ensure_ascii=False, indent=2))
    return 0 if all(checks.values()) else 1


def main():
    p = argparse.ArgumentParser(description=__doc__)
    subs = p.add_subparsers(dest="action", required=True)
    subs.add_parser("scan").add_argument("paths", type=Path, nargs="+")
    s = subs.add_parser("sheet")
    s.add_argument("path", type=Path)
    s.add_argument("out", type=Path)
    s.add_argument("--count", type=int, default=24)
    s.add_argument("--start", type=float, default=0)
    s.add_argument("--end", type=float)
    c = subs.add_parser("covers", help="Check pixel dimensions for the home and profile covers")
    c.add_argument("--home", type=Path, required=True)
    c.add_argument("--space", type=Path, required=True)
    q = subs.add_parser("audit")
    q.add_argument("path", type=Path)
    for k, val in dict(seconds=90., fps=60., width=1920, height=1080).items():
        q.add_argument("--"+k, type=type(val), default=val)
    args = vars(p.parse_args())
    action = args.pop("action")
    if action == "scan":
        data = list(scan(**args))
        print(json.dumps(data, ensure_ascii=False, indent=2))
        return int(not data or any("error" in row for row in data))
    if action == "sheet":
        return sheet(**args)
    if action == "covers":
        return covers(**args)
    return audit(**args)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ModuleNotFoundError as exc:
        sys.exit(f'{exc}. Run "{sys.executable}" -B "{Path(__file__).resolve().parents[2] / "setup_env.py"}" and retry.')
