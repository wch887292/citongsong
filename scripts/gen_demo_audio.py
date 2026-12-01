import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "app", "src", "main", "assets", "audio")

SCALE = [220.00, 246.94, 277.18, 329.63, 369.99, 440.00, 493.88, 554.37, 659.25, 739.99]


def synth_note(freq, dur, vol, timbre):
    n = int(SR * dur)
    samples = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.02) * math.exp(-2.2 * t / dur)
        s = math.sin(2 * math.pi * freq * t)
        if timbre == "flute":
            s += 0.35 * math.sin(4 * math.pi * freq * t)
            s += 0.12 * math.sin(6 * math.pi * freq * t)
        elif timbre == "pluck":
            s += 0.5 * math.sin(6 * math.pi * freq * t) * math.exp(-6 * t)
        else:
            s += 0.25 * math.sin(4 * math.pi * freq * t)
        samples.append(vol * env * s)
    return samples


def render(seconds, seed, timbre, tempo, out_path):
    rnd = random.Random(seed)
    total = int(SR * seconds)
    buf = [0.0] * total
    pos = 0
    while pos < total:
        idx = rnd.randrange(len(SCALE))
        dur = tempo * rnd.uniform(0.8, 1.25)
        vol = rnd.uniform(0.55, 0.85)
        for v in synth_note(SCALE[idx], dur, vol, timbre):
            if pos >= total:
                break
            buf[pos] += v
            pos += 1
        pos += int(SR * rnd.uniform(0.02, 0.10))
    peak = max(1e-9, max(abs(x) for x in buf))
    gain = min(1.0, 0.85 / peak)
    frames = [int(32767 * gain * x) for x in buf]
    with wave.open(out_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(frames), *frames))
    print(f"OK {out_path} {seconds}s")


CONFIG = [
    ("demo_01.wav", 32, 1, "flute", 0.55),
    ("demo_02.wav", 36, 2, "flute", 0.62),
    ("demo_03.wav", 34, 3, "string", 0.58),
    ("demo_04.wav", 28, 4, "pluck", 0.42),
    ("demo_05.wav", 30, 5, "pluck", 0.45),
    ("demo_06.wav", 30, 6, "string", 0.44),
    ("demo_07.wav", 30, 7, "pluck", 0.34),
    ("demo_08.wav", 28, 8, "pluck", 0.36),
    ("demo_09.wav", 34, 9, "flute", 0.60),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, sec, seed, timbre, tempo in CONFIG:
        render(sec, seed, timbre, tempo, os.path.join(OUT, name))


if __name__ == "__main__":
    main()