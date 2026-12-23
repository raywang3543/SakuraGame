"""Arrange individual one-shots on a sample-aligned stereo timeline."""
import numpy as np

from sfx.effects import MAX_SECONDS, RATE, fields, frames, number, process, retime
from sfx.synthesize import synthesize


def mix(tracks, base, work):
    result = np.zeros((0, 2), dtype=np.float32)
    timeline = []
    for index, track in enumerate(tracks, 1):
        try:
            fields(track, ["name", "source", "at_ms", "trim_ms", "duration_ms", "pitch",
                           "speed", "gain_db", "pan", "fade_in_ms", "fade_out_ms", "effects"], "track")
            name = track.get("name", f"Track {index}")
            if not isinstance(name, str) or not name.strip():
                raise ValueError("expected a track name")
            offset = frames(number(track.get("at_ms", 0), "at_ms", 0, 30000))
            start = frames(number(track.get("trim_ms", 0), "trim_ms", 0, 30000))
            length = frames(number(track.get("duration_ms", 30000), "duration_ms", 0.1, 30000))
            audio = synthesize(track.get("source"), base, work)[start:start + length]
            if not len(audio):
                raise ValueError("trim removed the whole source")
            pitch = number(track.get("pitch", 0), "pitch", -12, 12)
            speed = number(track.get("speed", 1), "speed", 0.5, 2)
            audio = retime(audio, pitch, speed)
            for key, view in [("fade_in_ms", audio), ("fade_out_ms", audio[::-1])]:
                n = frames(number(track.get(key, 0), key, 0, 30000))
                if n > len(view):
                    raise ValueError(f"{key} exceeds the clip duration")
                if n:
                    view[:n] *= np.linspace(0, 1, n)[:, None]
            audio = process(audio, track.get("effects", []))
            gain = number(track.get("gain_db", 0), "gain_db", -100, 36)
            pan = number(track.get("pan", 0), "pan", -1, 1)
            audio *= 10 ** (gain / 20) * np.sqrt([1 - pan, 1 + pan])
            if not np.isfinite(audio).all() or not audio.any():
                raise ValueError("silent or non-finite track after processing")
            end = offset + len(audio)
            if end > RATE * MAX_SECONDS:
                raise ValueError("track ends after 30 seconds")
            if len(result) < end:
                result = np.pad(result, ((0, end - len(result)), (0, 0)))
            result[offset:end] += audio
            timeline.append({"name": name, "start_frame": offset, "end_frame": end})
        except (ValueError, RuntimeError, OSError) as exc:
            raise ValueError(f"track {index}: {exc}") from exc
    return result, timeline
