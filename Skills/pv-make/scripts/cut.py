"""Render a frame-counted cut list. Local assets only. Never overwrite existing output."""
import argparse
import json
import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from media import ffmpeg, inspect


def number(value, lo, hi):
    if type(value) not in (float, int) or not math.isfinite(value) or not lo <= value <= hi:
        raise ValueError(f"{value!r} is outside [{lo}, {hi}]")
    return value


def keys(c, name, frames, bounds):
    """Validate local output-frame keys before building any filter expressions."""
    rows = c[name]
    if not isinstance(rows, list) or not rows:
        raise ValueError(f"{name} requires at least one keyframe")
    last = -1
    for row in rows:
        if not isinstance(row, list) or len(row) != 1 + len(bounds):
            raise ValueError(f"Each {name} keyframe needs {1 + len(bounds)} values")
        if type(row[0]) is not int or not last < row[0] < frames:
            raise ValueError(f"{name} frame numbers must increase strictly within 0–{frames-1}")
        last = row[0]
        for value, (low, high) in zip(row[1:], bounds):
            number(value, low, high)
    return rows


def curve(points, variable):
    """Cosine easing with a hold before the first and after the last key."""
    expr = f"{points[0][1]:.12g}"
    for (a, x), (b, y) in zip(points, points[1:]):
        if x != y:
            expr += f"{(y-x)/2:+.12g}*(1-cos(PI*clip(({variable}-{a})/{b-a},0,1)))"
    return f"({expr})"


def camera(c, w, h):
    if c.get("fit") != "crop" or "zoom" in c or "anchor" in c:
        raise ValueError("camera applies only to crop and replaces static zoom and anchor with keyframes")
    rows = keys(c, "camera", c["frames"], [(1, 3), (0, 1), (0, 1)])
    # The perspective filter counts its first input as 1. Map a floating-point
    # source rectangle to the viewport without rounding every move to pixels.
    z, x, y = [curve([(r[0], r[i]) for r in rows], "in-1") for i in (1, 2, 3)]
    width = f"(min(W,H*{w}/{h})/{z})"
    height = f"(min(H,W*{h}/{w})/{z})"
    left, top = f"(W-{width})*{x}", f"(H-{height})*{y}"
    coords = [(left, top), (left+"+"+width, top),
              (left, top+"+"+height), (left+"+"+width, top+"+"+height)]
    corners = ":".join(f"x{i}='{u}':y{i}='{v}'" for i, (u, v) in enumerate(coords))
    return (f"perspective={corners}:eval=frame:interpolation=cubic,"
            f"scale={w}:{h}:flags=lanczos:out_color_matrix=bt709")


def render(plan, out):
    cfg = json.loads(plan.read_text(encoding="utf-8"))
    fps = cfg.get("fps", 60)
    w, h = cfg.get("size", [1920, 1080])
    if fps not in (24, 25, 30, 48, 50, 60) or not all(type(x) is int and x > 0 and x%2 == 0 for x in (w,h)):
        raise ValueError("Use an integer output frame rate and even dimensions")
    if out.suffix.lower() != ".mp4" or out.exists():
        raise ValueError("Specify a new MP4 output path")
    shots = cfg["shots"]
    frames = sum(c["frames"] for c in shots)
    if not shots or frames != round(cfg["seconds"]*fps) or not all(
            type(c["frames"]) is int and c["frames"] > 0 for c in shots):
        raise ValueError("Check the shot frame counts and target duration")
    clock = 48000 // fps
    graph, inputs, info = [], [], {}
    cmd = [ffmpeg(), "-nostdin", "-hide_banner", "-loglevel", "error", "-xerror",
           "-filter_complex_threads", "4", "-n"]

    def source(c, length, kind):
        start = number(c.get("start", 0), 0, 1e7)
        path = (plan.parent / c["file"]).resolve(strict=True)
        if not path.is_file():
            raise ValueError("Only local files are supported")
        if path not in info:
            info[path] = inspect(path)
        meta = info[path]
        if kind not in meta:
            raise ValueError(f"{path} has no {kind} stream")
        still = path.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}
        if still and (start or kind != "video"):
            raise ValueError("Still images must start at 0")
        duration = meta[kind]["seconds"] or meta["seconds"]
        if not still and (not duration or start + length > duration + .001):
            raise ValueError(f"The requested end time {start+length:.3f}s exceeds the duration of {path}")
        cmd.extend(["-threads", "2"])
        if still:
            cmd.extend(["-loop", "1", "-framerate", str(fps)])
        else:
            cmd.extend(["-ss", str(start)])
        cmd.extend(["-t", f"{length+.10:.8f}", "-i", str(path)])
        inputs.append(path)
        return len(inputs)-1, meta

    def audio(i, c, speed, n, label, delay=0):
        gain = number(c.get("db", 0), -100, 30)
        samples = n * clock
        edge = min(round(number(c.get("fade", .008), 0, 30) * 48000), samples // 2)
        # afade duration=0 falls back to FFmpeg's default sample count.
        fades = (f"afade=t=in:ns={edge},afade=t=out:ss={samples-edge}:ns={edge},"
                 if edge else "")
        envelope = ""
        if "envelope" in c:
            rows = keys(c, "envelope", n, [(-100, 30)])
            if i is None:
                raise ValueError("Cannot change volume on a muted shot or one without audio. Check envelope")
            # Use the local sample clock after speed conversion, before track delay.
            db = curve([(frame*clock, value) for frame, value in rows], "n")
            envelope = f"aeval=exprs='val(ch)*pow(10,{db}/20)':c=same,"
        src = f"[{i}:a:0]aresample=48000:async=1:first_pts=0,atempo={speed}," if i is not None else (
            "anullsrc=r=48000:cl=stereo,")
        graph.append(f"{src}aformat=sample_fmts=fltp:channel_layouts=stereo,volume={gain}dB,"
                     f"apad,atrim=end_sample={samples},asetpts=N/SR/TB,{envelope}{fades}"
                     f"adelay={delay*clock}S:all=1[{label}]")

    for j, c in enumerate(shots):
        n = c["frames"]
        speed = number(c.get("speed", 1), .5, 2)
        i, meta = source(c, n/fps*speed, "video")
        fit = c.get("fit", "contain")
        if "camera" in c:
            scale = camera(c, w, h)
        elif fit == "contain":
            scale = (f"scale={w}:{h}:force_original_aspect_ratio=decrease:force_divisible_by=2:"
                     f"flags=lanczos:out_color_matrix=bt709,pad={w}:{h}:(ow-iw)/2:(oh-ih)/2")
        elif fit == "crop":
            z = number(c.get("zoom", 1), 1, 3)
            x, y = [number(val, 0, 1) for val in c.get("anchor", [.5,.5])]
            scale = (f"scale={2*round(w*z/2)}:{2*round(h*z/2)}:force_original_aspect_ratio=increase:"
                     f"force_divisible_by=2:flags=lanczos:out_color_matrix=bt709,"
                     f"crop={w}:{h}:(iw-ow)*{x}:(ih-oh)*{y}")
        else:
            raise ValueError("Set fit to contain or crop")
        graph.append(f"[{i}:v:0]setpts=(PTS-STARTPTS)/{speed},fps={fps}:start_time=0,"
                     f"{scale},setsar=1,format=yuv420p,tpad=stop_mode=clone:stop=2,"
                     f"trim=end_frame={n},setpts=N/({fps}*TB)[v{j}]")
        audio(i if "audio" in meta and not c.get("mute") else None, c, speed, n, f"a{j}")
    for kind in "va":
        streams = "".join(f"[{kind}{j}]" for j in range(len(shots)))
        graph.append(f"{streams}concat=n={len(shots)}:v={int(kind=='v')}:a={int(kind=='a')}[main{kind}]")
    tracks = "[maina]"
    for j, layer in enumerate(cfg.get("audio", [])):
        at, n = layer["at"], layer["frames"]
        if not (type(at) is int and type(n) is int and 0 <= at < at+n <= frames):
            raise ValueError("Check the audio track start and frame count")
        i, _ = source(layer, n/fps, "audio")
        audio(i, layer, 1, n, f"mix{j}", at)
        tracks += f"[mix{j}]"
    gain = number(cfg.get("master_db", 0), -60, 24)
    graph.append(f"{tracks}amix=inputs={1+len(cfg.get('audio', []))}:duration=first:normalize=0,"
                 f"volume={gain}dB,alimiter=limit=0.8:level=false:latency=true,"
                 f"apad,atrim=end_sample={frames*clock}[sound]")
    cmd.extend(["-filter_complex", ";".join(graph), "-map", "[mainv]", "-map", "[sound]",
                "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p",
                "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
                "-r", str(fps), "-c:a", "aac", "-b:a", "320k", "-ar", "48000", "-ac", "2",
                "-map_metadata", "-1", "-metadata", "title="+cfg["title"], "-movflags", "+faststart"])
    out.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=out.parent) as tmp:
        movie = Path(tmp)/"cut.mp4"
        subprocess.run([*cmd, str(movie)], check=True)
        result = inspect(movie)
        if (result["video"]["frames"] != frames or
                abs(result["audio"]["seconds"] - frames/fps) > .025):
            raise ValueError("Rendered duration mismatch. Check source endings and timestamps")
        out.hardlink_to(movie)
    print(json.dumps(inspect(out), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("plan", type=Path)
    p.add_argument("out", type=Path)
    args = p.parse_args()
    render(args.plan, args.out)
