#!/usr/bin/env python3
"""Generate original, royalty-free WAV assets for Block Master."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path("assets/audio")
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050

def write(name, samples):
    with wave.open(str(OUT / name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(v * 32767)))) for v in samples))

def tone(freq, duration, volume=0.2, decay=4.0, slide=0.0):
    count = int(RATE * duration)
    out = []
    for i in range(count):
        t = i / RATE
        env = math.exp(-decay * t)
        phase = 2 * math.pi * (freq * t + slide * t * t / 2)
        out.append(volume * env * math.sin(phase))
    return out

def mix(*tracks):
    size = max(map(len, tracks))
    out = [0.0] * size
    for track in tracks:
        for i, value in enumerate(track):
            out[i] += value
    peak = max(1.0, max(abs(v) for v in out))
    return [v / peak * 0.85 for v in out]

# A seamless, quiet ambient loop with gentle layered tones.
music = []
for i in range(RATE * 8):
    t = i / RATE
    fade = min(1.0, t * 3, (8 - t) * 3)
    value = (0.035 * math.sin(2 * math.pi * 110 * t)
             + 0.022 * math.sin(2 * math.pi * 164.81 * t)
             + 0.018 * math.sin(2 * math.pi * 220 * t)
             + 0.008 * math.sin(2 * math.pi * 329.63 * t))
    music.append(value * fade)
write("music.wav", music)
write("block.wav", tone(560, 0.09, 0.22, 22, -2100))
noise = [random.uniform(-1, 1) * math.exp(-17 * i / RATE) * 0.28 for i in range(int(RATE * 0.38))]
write("blast.wav", mix(noise, tone(105, 0.38, 0.38, 7, -180)))
write("collect.wav", mix(tone(880, 0.12, 0.22, 8), [0.0] * int(RATE * 0.10) + tone(1174.66, 0.16, 0.2, 9)))
write("victory.wav", mix(tone(523.25, 0.24, 0.2, 3), [0.0] * int(RATE * 0.16) + tone(659.25, 0.24, 0.2, 3), [0.0] * int(RATE * 0.32) + tone(783.99, 0.48, 0.2, 2)))
write("combo.wav", mix(tone(392.00, 0.16, 0.22, 5), [0.0] * int(RATE * 0.08) + tone(523.25, 0.18, 0.22, 5), [0.0] * int(RATE * 0.16) + tone(659.25, 0.22, 0.2, 4)))
write("gameover.wav", mix(tone(196.00, 0.28, 0.24, 3, -40), [0.0] * int(RATE * 0.12) + tone(146.83, 0.36, 0.22, 2.4, -30)))
print("Generated Block Master music and sound effects.")
