#!/usr/bin/env python3
"""Write original fog-city cues. No third-party recordings."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
RATE = 22050


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = bytearray()
        for sample in samples:
            clipped = max(-1.0, min(1.0, sample))
            frames += struct.pack("<h", int(clipped * 30000))
        wav.writeframes(frames)


def tone(seconds: float, freq: float, amp: float, fade: float = 0.02) -> list[float]:
    n = int(RATE * seconds)
    out = []
    for i in range(n):
        t = i / RATE
        env = 1.0
        if t < fade:
            env = t / fade
        remain = seconds - t
        if remain < fade:
            env = min(env, remain / fade)
        out.append(math.sin(2 * math.pi * freq * t) * amp * env)
    return out


def drone(seconds: float, freqs: list[float], amp: float) -> list[float]:
    n = int(RATE * seconds)
    out = []
    for i in range(n):
        t = i / RATE
        wobble = 0.85 + 0.15 * math.sin(2 * math.pi * 0.07 * t)
        sample = 0.0
        for j, freq in enumerate(freqs):
            sample += math.sin(2 * math.pi * freq * t + j) * (amp / len(freqs))
        # Soft fade at the loop ends so the repeat does not click.
        edge = min(t, seconds - t, 0.4) / 0.4
        out.append(sample * wobble * edge)
    return out


def rain(seconds: float, amp: float) -> list[float]:
    n = int(RATE * seconds)
    out = []
    state = 0.0
    seed = 17
    for i in range(n):
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x7FFFFFFF) * 2.0 - 1.0
        state = state * 0.86 + noise * 0.14
        t = i / RATE
        edge = min(t, seconds - t, 0.3) / 0.3
        out.append(state * amp * edge)
    return out


def mix(*tracks: list[float]) -> list[float]:
    length = max(len(track) for track in tracks)
    out = [0.0] * length
    for track in tracks:
        for i, sample in enumerate(track):
            out[i] += sample
    return out


def click(freq: float, seconds: float = 0.06) -> list[float]:
    return tone(seconds, freq, 0.35, fade=0.004)


def main() -> None:
    bgm = OUT / "bgm"
    ui = OUT / "ui"
    write_wav(bgm / "fog_title.wav", drone(8.0, [110.0, 164.8, 196.0], 0.22))
    write_wav(bgm / "fog_rain.wav", mix(drone(8.0, [98.0, 146.8], 0.16), rain(8.0, 0.18)))
    write_wav(bgm / "fog_study.wav", drone(8.0, [130.8, 196.0, 246.9], 0.18))
    write_wav(bgm / "fog_street.wav", mix(drone(8.0, [123.5, 185.0], 0.14), rain(8.0, 0.10)))
    write_wav(bgm / "fog_cellar.wav", drone(8.0, [82.4, 123.5, 155.6], 0.20))
    write_wav(bgm / "fog_moor.wav", mix(drone(8.0, [92.5, 138.6], 0.16), rain(8.0, 0.08)))
    write_wav(ui / "click.wav", click(880))
    write_wav(ui / "confirm.wav", click(660, 0.08))
    write_wav(ui / "cancel.wav", click(420, 0.07))
    write_wav(ui / "choice.wav", click(740, 0.07))
    print("audio written")


if __name__ == "__main__":
    main()
