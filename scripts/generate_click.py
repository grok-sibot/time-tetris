#!/usr/bin/env python3
"""Regenerate the soft detent click used by Time Tetris."""
import math
import os
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "Apps", "TimeTetris", "Resources", "click.wav")

sr = 44100
dur = 0.012
freq = 1800.0
n = int(sr * dur)

os.makedirs(os.path.dirname(PATH), exist_ok=True)
with wave.open(PATH, "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(sr)
    frames = bytearray()
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 280)
        sample = env * (
            0.55 * math.sin(2 * math.pi * freq * t)
            + 0.25 * math.sin(2 * math.pi * freq * 2.7 * t)
        )
        val = max(-1.0, min(1.0, sample * 0.35))
        frames += struct.pack("<h", int(val * 32767))
    w.writeframes(frames)

print(f"wrote {PATH} ({os.path.getsize(PATH)} bytes)")
