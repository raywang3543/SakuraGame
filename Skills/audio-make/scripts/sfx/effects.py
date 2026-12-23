"""Stereo floating point processing for short events."""
import subprocess
from functools import cache

import numpy as np

from msp_common import find_ffmpeg

RATE = 48000
MAX_SECONDS = 30


def number(value, label, low, high):
    if type(value) not in (int, float) or not low <= value <= high:
        raise ValueError(f"{label} must be a number in [{low}, {high}]")
    return value


def fields(obj, allowed, label):
    if not isinstance(obj, dict):
        raise ValueError(f"{label} must be an object")
    unknown = obj.keys() - set(allowed)
    if unknown:
        raise ValueError(f"unknown {label} options: {', '.join(sorted(unknown))}")


def frames(ms):
    return round(ms * RATE / 1000)


@cache
def ffmpeg():
    path = find_ffmpeg()
    if not path:
        raise RuntimeError("Install imageio-ffmpeg in scripts/.venv or set MSP_FFMPEG")
    return path


def run_audio(data, filters, *, wav=False, meter=False):
    source = ["-f", "wav"] if wav else ["-f", "f32le", "-ar", str(RATE), "-ac", "2"]
    dest = ["-f", "null", "-"] if meter else [
        "-t", str(MAX_SECONDS + 1), "-ar", str(RATE), "-ac", "2", "-f", "f32le", "-"
    ]
    proc = subprocess.run(
        [ffmpeg(), "-v", "error", "-xerror", *source, "-i", "pipe:0", "-af", filters, *dest],
        input=data, capture_output=True, timeout=45,
    )
    if proc.returncode:
        raise ValueError(proc.stderr.decode(errors="replace").strip() or "audio processing failed")
    if meter:
        return proc.stdout.decode()
    audio = np.frombuffer(proc.stdout, dtype="<f4").reshape(-1, 2).copy()
    if not 0 < len(audio) <= RATE * MAX_SECONDS or not np.isfinite(audio).all():
        raise ValueError("empty, non-finite or overlong audio (maximum 30 seconds)")
    return audio


def retime(audio, pitch, speed):
    """Resample for pitch, compensate duration with WSOLA. Pad short attacks for atempo."""
    if pitch == 0 and speed == 1:
        return audio
    n = round(len(audio) / speed)
    if n > RATE * MAX_SECONDS:
        raise ValueError("retimed audio exceeds 30 seconds")
    hz = round(RATE * 2 ** (pitch / 12))
    tempo = speed * RATE / hz
    chain = [f"asetrate={hz}", f"aresample={RATE}", "apad=pad_dur=0.25"]
    while tempo < 0.5 or tempo > 2:
        factor = 0.5 if tempo < 0.5 else 2
        chain.append(f"atempo={factor}")
        tempo /= factor
    chain += [f"atempo={tempo}", f"apad=whole_len={n}", f"atrim=end_sample={n}"]
    return run_audio(audio.astype("<f4").tobytes(), ",".join(chain))


def reverb(audio, seconds, wet):
    """Convolve each channel with a deterministic diffuse, exponentially decaying room response."""
    length = round(seconds * RATE)
    n = len(audio) + length - 1
    if n > MAX_SECONDS * RATE:
        raise ValueError("reverb tail exceeds 30 seconds")
    rng = np.random.default_rng(17)
    impulse = rng.standard_normal((length, 2)) * np.geomspace(1, 0.001, length)[:, None]
    impulse[:frames(8)] = 0
    impulse /= np.linalg.norm(impulse, axis=0)
    size = 1 << (n - 1).bit_length()
    result = np.empty((n, 2), dtype=np.float32)
    for channel in range(2):
        spectrum = np.fft.rfft(audio[:, channel], size) * np.fft.rfft(impulse[:, channel], size)
        result[:, channel] = np.fft.irfft(spectrum, size)[:n] * wet
    result[:len(audio)] += audio * (1 - wet)
    return result


def process(audio, effects):
    if not isinstance(effects, list):
        raise ValueError("effects must be an ordered list")
    for fx in effects:
        if not isinstance(fx, dict):
            raise ValueError("each effect must be an object")
        kind = fx.get("type")
        if kind == "reverb":
            fields(fx, ["type", "seconds", "wet"], "reverb")
            duration = number(fx.get("seconds", 0.5), "seconds", 0.05, 5)
            wet = number(fx.get("wet", 0.2), "wet", 0, 1)
            if wet:
                audio = reverb(audio, duration, wet)
            continue
        if kind in ("lowpass", "highpass", "eq"):
            options = ["type", "hz", "q"]
            fields(fx, options + (["db"] if kind == "eq" else []), kind)
            hz = number(fx.get("hz"), "hz", 20, 22000)
            q = number(fx.get("q", 0.707), "q", 0.1, 20)
            spec = f"{'equalizer' if kind == 'eq' else kind}=f={hz}:t=q:w={q}"
            if kind == "eq":
                spec += f":g={number(fx.get('db'), 'db', -24, 24)}"
        elif kind == "compressor":
            fields(fx, ["type", "threshold_db", "ratio", "attack_ms", "release_ms"], kind)
            threshold = number(fx.get("threshold_db", -16), "threshold_db", -60, 0)
            ratio = number(fx.get("ratio", 3), "ratio", 1, 20)
            attack = number(fx.get("attack_ms", 5), "attack_ms", 0.1, 100)
            release = number(fx.get("release_ms", 80), "release_ms", 1, 2000)
            spec = f"acompressor=threshold={10**(threshold/20)}:ratio={ratio}:attack={attack}:release={release}"
        elif kind == "distortion":
            fields(fx, ["type", "drive_db"], kind)
            drive = 10 ** (number(fx.get("drive_db", 6), "drive_db", 0, 36) / 20)
            audio = np.tanh(audio * drive)
            continue
        else:
            raise ValueError(f"unknown effect {kind!r}")
        audio = run_audio(audio.astype("<f4").tobytes(), spec)
    return audio
