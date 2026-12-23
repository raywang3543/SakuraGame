"""Measure the stereo mix and verify the actual quantized PCM before publishing."""
import math
import wave

import numpy as np

from sfx.effects import RATE, frames, number, run_audio


def measure(audio):
    if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) < 1 / 32768:
        raise ValueError("empty, silent or non-finite mix")
    # The meter needs a complete 400 ms window even for a 40 ms UI click.
    log = run_audio(audio.astype("<f4").tobytes(),
                    "apad=pad_dur=0.4,ebur128=metadata=1:peak=true,ametadata=print:file=-",
                    meter=True)
    momentary, peak = [], float(np.max(np.abs(audio)))
    for line in log.splitlines():
        key, _, value = line.partition("=")
        if key == "lavfi.r128.M":
            momentary.append(float(value))
        elif key == "lavfi.r128.true_peak":
            peak = max(peak, float(value))
    if not momentary or "lavfi.r128.true_peak=" not in log:
        raise ValueError("FFmpeg stereo loudness and true peak measurement unavailable")
    return max(momentary), 20 * math.log10(peak)


def finish(audio, master, path):
    ceiling = number(master.get("ceiling_dbtp", -1.2), "ceiling_dbtp", -12, -1)
    target = master.get("target_lufs")
    before, tp = measure(audio)
    gain = 0 if target is None else number(target, "target_lufs", -60, -5) - before
    # Leave a margin for meter rounding and quantization, preserving dynamics.
    gain = min(gain, ceiling - tp - 0.05)
    pcm = np.rint(audio * 10 ** (gain / 20) * 32767)
    if np.max(np.abs(pcm)) >= 32767:
        raise ValueError("clipping after gain adjustment")
    pcm = pcm.astype("<i2")
    decoded = pcm.astype(np.float32) / 32768
    loudness, true_peak = measure(decoded)
    if true_peak > ceiling:
        raise ValueError("true peak exceeds ceiling after PCM conversion")
    dc = float(np.max(np.abs(decoded.mean(axis=0, dtype=np.float64))))
    if dc > 0.01:
        raise ValueError("excessive DC offset. Add a highpass filter")
    if np.max(np.abs(decoded[[0, -1]])) > 0.01:
        raise ValueError("abrupt start or end. Add a fade or extend the tail")
    notes = []
    if target is not None and abs(loudness - target) > 2:
        notes.append("True peak ceiling limits loudness. Review dynamics before raising gain.")
    active = np.flatnonzero(np.max(np.abs(decoded), axis=1) > np.max(np.abs(decoded)) * 0.001)
    if active[0] > frames(10):
        notes.append("More than 10 ms leading silence. Check trigger timing.")
    if len(audio) - 1 - active[-1] > frames(250):
        notes.append("More than 250 ms trailing silence. Check voice lifetime.")
    if len(audio) > RATE * 4:
        notes.append("Longer than four seconds. Check overlapping triggers.")
    window = frames(10)
    if len(decoded) >= 3 * window:
        rms = np.sqrt(np.mean(decoded[-2*window:].reshape(2, window, 2)**2, axis=1))
        if np.any((rms[1] > np.max(np.abs(decoded), axis=0) * 0.01) & (rms[1] > 0.708 * rms[0])):
            notes.append("Tail may be truncated. Check the last 10 ms.")
    with wave.open(str(path), "wb") as out:
        out.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(pcm.tobytes())
    return {"duration_ms": round(len(audio) * 1000 / RATE, 3), "true_peak_dbtp": round(true_peak, 3),
            "momentary_max_lufs": loudness, "gain_db": round(gain, 3), "max_dc": round(dc, 6),
            "warnings": notes}
