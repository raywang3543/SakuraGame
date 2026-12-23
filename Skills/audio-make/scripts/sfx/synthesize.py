"""Resolve source files relative to the effect manifest, never to the output directory."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import wave

import numpy as np

from msp_common import SKILL_DIR, find_soundfont
from sfx.effects import RATE, fields, number, run_audio


def resolve(base, value, extensions):
    if not isinstance(value, str) or not value.strip():
        raise ValueError("expected a local file path")
    path = (base / Path(value).expanduser()).resolve()
    if not path.is_file() or path.suffix.lower() not in extensions:
        raise ValueError(f"expected an existing {'/'.join(extensions)} file: {path}")
    return path


def plinkfx(source, base, work):
    fields(source, ["plinkfx", "variant"], "PlinkFX")
    recipe = source["plinkfx"]
    if isinstance(recipe, str):
        recipe = json.loads(resolve(base, recipe, [".json"]).read_text(encoding="utf-8"))
    if not isinstance(recipe, dict) or not recipe.get("layers"):
        raise ValueError("plinkfx requires an original recipe with layers")
    seed = source.get("variant", 0)
    if type(seed) is not int or not 0 <= seed <= 2**31 - 1:
        raise ValueError("variant must be a nonnegative 31-bit integer")
    node = shutil.which("node")
    cli = Path(os.environ.get("PLINKFX_CLI", SKILL_DIR.parents[1] / "ThirdParty/PlinkFX/dist/cli.js"))
    if not node or not cli.is_file():
        raise RuntimeError("PlinkFX source needs Node and ThirdParty/PlinkFX/dist/cli.js (or PLINKFX_CLI)")
    params = work / "recipe.json"
    params.write_text(json.dumps(recipe, allow_nan=False), encoding="utf-8")
    path = work / "source.wav"
    proc = subprocess.run(
        [node, str(cli), "render", str(params), "--rate", str(RATE), "--variant", str(seed), "-o", str(path)],
        capture_output=True, text=True, timeout=40,
    )
    if proc.returncode:
        raise ValueError(proc.stderr.strip() or "PlinkFX render failed")
    with wave.open(str(path), "rb") as stream:
        if (stream.getnchannels(), stream.getsampwidth(), stream.getframerate()) != (1, 2, RATE):
            raise ValueError("unexpected PlinkFX WAV format")
        samples = np.frombuffer(stream.readframes(stream.getnframes()), dtype="<i2")
    if not samples.size or not samples.any():
        raise ValueError("silent PlinkFX source")
    if np.max(np.abs(samples.astype(np.int32))) >= 32767:
        raise ValueError("PlinkFX source reached full scale. Lower the recipe gain")
    # Match the equal-power mono upmix used for WAV samples.
    return np.repeat(samples[:, None], 2, axis=1).astype(np.float32) / (32768 * 2**0.5)


def score(source, base, work):
    import tinysoundfont as ts
    from render_audio import _to_midi, render_wav

    fields(source, ["score", "soundfont", "tail_seconds"], "score")
    path = resolve(base, source["score"], [".mid", ".midi", ".abc", ".musicxml", ".xml", ".mxl"])
    font = (resolve(base, source["soundfont"], [".sf2", ".sf3"])
            if "soundfont" in source else find_soundfont())
    if not font:
        raise ValueError("no SoundFont found for score source")
    if path.suffix.lower() not in (".mid", ".midi"):
        from compose import load_score, save_score
        path = save_score(load_score(path), work / "source.musicxml")
    midi = work / "source.mid"
    _to_midi(path, midi)
    out = work / "source.wav"
    release = number(source.get("tail_seconds", 0.4), "tail_seconds", 0, 5)
    if max((event.t for event in ts.midi.load(str(midi))), default=0) + release > 30:
        raise ValueError("use a short score for an event sound (maximum 30 seconds)")
    render_wav(midi, out, font, sample_rate=RATE, tail_seconds=release, normalize_to=0.8)
    return out


def synthesize(source, base, work):
    if not isinstance(source, dict):
        raise ValueError("source must be an object")
    if "plinkfx" in source:
        return plinkfx(source, base, work)
    if "score" in source:
        path = score(source, base, work)
    else:
        fields(source, ["wav"], "WAV")
        path = resolve(base, source.get("wav"), [".wav"])
    with path.open("rb") as stream:
        data = stream.read(64 * 1024 * 1024 + 1)
    if len(data) > 64 * 1024 * 1024:
        raise ValueError("WAV exceeds 64 MiB")
    return run_audio(data, f"aresample={RATE}", wav=True)
