#!/usr/bin/env python3
"""Return a local audio excerpt as JSON with a WAV data URL and source times."""

import argparse
import base64
import io
import json
import math
import os
import shutil
import subprocess
import sys
import wave
from pathlib import Path

RATE = 44100
CHANNELS = 2
SAMPLE_BYTES = 2
FRAME_BYTES = CHANNELS * SAMPLE_BYTES


def ffmpeg_candidates():
    yield os.getenv("AUDIO_ANALYZE_FFMPEG")
    try:
        import imageio_ffmpeg

        yield imageio_ffmpeg.get_ffmpeg_exe()
    except (ImportError, OSError, RuntimeError):
        pass
    yield shutil.which("ffmpeg")


def find_ffmpeg() -> str:
    for binary in ffmpeg_candidates():
        if not binary:
            continue
        try:
            probe = subprocess.run(
                [binary, "-version"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10
            )
        except (OSError, subprocess.TimeoutExpired):
            continue
        if probe.returncode == 0:
            return binary
    setup = Path(__file__).resolve().with_name("setup_env.py")
    raise RuntimeError(f'No working FFmpeg found. Run python3 "{setup}" or set AUDIO_ANALYZE_FFMPEG.')


def listen(file: str | Path, start: float = 0, seconds: float = 20) -> dict:
    path = Path(file).resolve()
    if not path.is_file():
        raise ValueError("Expected a local audio file.")
    if not (0 <= start * RATE < 2**53 and 0 < seconds <= 30):
        raise ValueError("Use a nonnegative start and a duration of up to 30 seconds.")
    first = math.floor(start * RATE + 0.5)
    count = math.floor(seconds * RATE + 0.5)
    if count < 1:
        raise ValueError("Duration must round to at least one audio frame.")

    # Trim after resampling for sample-accurate alignment on compressed sources.
    # One extra frame distinguishes an exact final excerpt from a mid-track cut.
    result = subprocess.run(
        [
            find_ffmpeg(), "-nostdin", "-v", "error", "-xerror",
            "-protocol_whitelist", "file",
            "-format_whitelist", "wav,aiff,mp3,flac,ogg,mov,mp4,m4a,3gp,3g2,mj2,aac,matroska,webm,asf",
            "-i", str(path), "-map", "0:a:0", "-map_metadata", "-1", "-map_chapters", "-1",
            "-af", f"aresample={RATE},atrim=start_sample={first}:end_sample={first + count + 1}",
            "-ac", str(CHANNELS), "-c:a", "pcm_s16le", "-bitexact", "-f", "s16le", "pipe:1",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )
    if result.returncode:
        raise RuntimeError("Could not decode the local audio stream.")
    available = len(result.stdout) // FRAME_BYTES
    if not available:
        raise ValueError("No audio at this position.")

    frames = min(count, available)
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as wav:
        wav.setnchannels(CHANNELS)
        wav.setsampwidth(SAMPLE_BYTES)
        wav.setframerate(RATE)
        wav.writeframes(result.stdout[:frames * FRAME_BYTES])
    return {
        "start": first / RATE,
        "end": (first + frames) / RATE,
        "more": available > count,
        "audio": "data:audio/wav;base64," + base64.b64encode(buffer.getvalue()).decode("ascii"),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, help="Local audio file")
    parser.add_argument("start", nargs="?", type=float, default=0, help="Start in seconds (default: 0)")
    parser.add_argument("seconds", nargs="?", type=float, default=20, help="Duration (default: 20, max: 30)")
    args = parser.parse_args()
    try:
        part = listen(args.file, args.start, args.seconds)
    except (OSError, ValueError, RuntimeError) as exc:
        parser.error(str(exc))
    json.dump(part, sys.stdout)
    sys.stdout.write("\n")


if __name__ == "__main__":
    from setup_env import PYTHON

    # Do not resolve the venv symlink: it can point to the same base Python.
    if PYTHON.is_file() and Path(sys.executable) != PYTHON:
        os.execv(PYTHON, [str(PYTHON), "-B", str(Path(__file__).resolve()), *sys.argv[1:]])
    main()
