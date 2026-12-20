"""Builds the game's audio from the web build's score and effects, plus a few sounds synthesized here.

Run: python tools/audio/synth.py <out-dir>   (needs numpy and ffmpeg)

Music: each web-build track is cut to its exact loop length and saved as Ogg Vorbis, so Godot loops
it without a gap. Effects: the web build's recorded samples, plus synthesized ones for sounds the
web build made live in the browser (bow, javelin, flank blow, turn drum, interface ticks) and two
ambience loops (wind, surf).
"""
import json, os, subprocess, sys, wave
import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = sys.argv[1]
rng = np.random.default_rng(7)

def ff(*a):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *a], check=True)

def write(name, x, loop=False):
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1: x = np.stack([x, x], 1)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * 0.89
    tmp = os.path.join(OUT, name + ".wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    ff("-i", tmp, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg"))
    os.remove(tmp)

def t(d): return np.arange(int(d * SR)) / SR

def band(x, lo, hi, soft=0.3):
    """noise shaped in the frequency domain: a smooth band from lo to hi Hz"""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); X = np.fft.rfft(x)
    g = 1 / (1 + ((lo / np.maximum(f, 1)) ** 2) ** (1 / soft)) / (1 + ((f / hi) ** 2) ** (1 / soft))
    return np.fft.irfft(X * g, n)

def env(n, a, d, curve=3.0):
    tt = np.arange(n) / SR
    e = np.where(tt < a, tt / max(a, 1e-4), np.exp(-(tt - a) / d * curve / 3))
    return e

def sweep(f0, f1, d, kind="sine"):
    tt = t(d); f = f0 * (f1 / f0) ** (tt / d); ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "tri": return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw": return 2 * ((ph / (2 * np.pi)) % 1) - 1
    return np.sin(ph)

def noise(d): return rng.standard_normal(int(d * SR))

def pad(x, d):
    y = np.zeros(int(d * SR)); y[:min(len(x), len(y))] = x[:len(y)]; return y

def pan(x, p):
    return np.stack([x * np.sqrt(0.5 * (1 - p)), x * np.sqrt(0.5 * (1 + p))], 1)

# ---------------------------------------------------------------- music
os.makedirs(os.path.join(OUT, "music"), exist_ok=True)
os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)
loops = json.load(open(os.path.join(ROOT, "music", "loops.json")))
for f in sorted(os.listdir(os.path.join(ROOT, "music"))):
    if not f.endswith(".mp3"): continue
    k = f[:-4]
    a = ["-i", os.path.join(ROOT, "music", f)]
    if k in loops: a += ["-t", "%.5f" % loops[k]]
    ff(*a, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, "music", k + ".ogg"))

# ---------------------------------------------------------------- recorded effects
for f in sorted(os.listdir(os.path.join(ROOT, "sfx"))):
    if f.endswith(".mp3"):
        ff("-i", os.path.join(ROOT, "sfx", f), "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, "sfx", f[:-4] + ".ogg"))

# ---------------------------------------------------------------- synthesized effects
S = os.path.join("sfx")
def save(n, x): write(os.path.join(S, n), x)

# bow: a string twang, then the hiss of a volley in flight
d = 0.9; n = int(d * SR)
tw = sum(sweep(f, f * 0.55, 0.25, "tri") * env(int(0.25 * SR), 0.002, 0.18) * v for f, v in [(310, 1), (330, 0.7), (295, 0.6)])
hiss = band(noise(d), 2200, 7000) * env(n, 0.25, 0.5) * 0.5
save("bow", pad(tw, d) + hiss)

# javelin / sling: a whoosh
d = 0.6; n = int(d * SR)
save("throw", band(noise(d), 500, 1800) * np.sin(np.linspace(0, np.pi, n)) ** 2)

# flank and rear: a drum-like blow from the side, the rear one heavier
for name, f0, d in [("flank", 150, 0.6), ("rear", 120, 0.8)]:
    n = int(d * SR)
    x = sweep(f0, f0 / 3.2, d) * env(n, 0.003, d * 0.6) + band(noise(d), 60, 900) * env(n, 0.002, d * 0.4) * 0.6
    save(name, x)

# thud: stone or body on earth
d = 0.5; n = int(d * SR)
save("thud", sweep(80, 36, d) * env(n, 0.002, 0.3) + band(noise(d), 40, 600) * env(n, 0.001, 0.2) * 0.7)

# charge: men breaking into a run, a low rumble of feet
d = 1.4; n = int(d * SR)
feet = np.zeros(n)
for i in range(60):
    s = int(rng.uniform(0, d - 0.1) * SR); k = int(0.07 * SR)
    feet[s:s + k] += band(noise(0.07), 60, 500)[:k] * env(k, 0.002, 0.05) * rng.uniform(0.3, 1)
save("charge", feet * np.minimum(1, np.linspace(0, 3, n)) * np.minimum(1, np.linspace(4, 0, n)))

# march: a two-second loop of a company's footfalls and kit rattle, made seamless
d = 2.0; n = int(d * SR); x = np.zeros(n)
for i in range(16):
    for side in (0, 1):
        s = int(((i * 0.125 + side * 0.0625 + rng.uniform(-0.012, 0.012)) % d) * SR); k = int(0.08 * SR)
        hit = band(noise(0.08), 70, 700)[:k] * env(k, 0.003, 0.06) * rng.uniform(0.5, 1)
        hit += band(noise(0.08), 3000, 8000)[:k] * env(k, 0.001, 0.02) * 0.15
        idx = (np.arange(k) + s) % n; x[idx] += hit
write(os.path.join(S, "march"), x)

# interface: a soft wooden tick, an order given, the turn drum, a level gained
d = 0.12; n = int(d * SR)
save("click", sweep(1800, 900, d) * env(n, 0.001, 0.03) * 0.6 + band(noise(d), 1500, 5000) * env(n, 0.0005, 0.01) * 0.3)
d = 0.35; n = int(d * SR)
save("order", (sweep(392, 392, d, "tri") * 0.6 + sweep(588, 588, d, "tri") * 0.3) * env(n, 0.01, 0.2))
d = 1.2; n = int(d * SR)
x = np.zeros(n)
for o, v in [(0, 1), (0.28, 0.7)]:
    k = int(0.7 * SR); s = int(o * SR)
    x[s:s + k] += (sweep(95, 42, 0.7) * env(k, 0.004, 0.45) + band(noise(0.7), 40, 260) * env(k, 0.002, 0.1) * 0.5)[:n - s] * v
save("turn", x)
d = 1.4; n = int(d * SR); x = np.zeros(n)
for i, m in enumerate([62, 66, 69, 74]):
    f = 440 * 2 ** ((m - 69) / 12); s = int(i * 0.11 * SR); k = n - s
    tone = sweep(f, f, (k + 2) / SR, "tri") + 0.35 * sweep(2.003 * f, 2.003 * f, (k + 2) / SR)
    x[s:] += tone[:k] * env(k, 0.003, 0.9)
save("level", x)

# ---------------------------------------------------------------- ambience loops (seamless)
def seamless(x, fade):
    """loop x without a seam by crossfading its tail into its head"""
    k = int(fade * SR); w = np.linspace(0, 1, k)[:, None] if x.ndim == 2 else np.linspace(0, 1, k)
    head = x[:k] * w + x[-k:] * (1 - w)
    return np.concatenate([head, x[k:-k]])

d = 26.0; n = int(d * SR); tt = t(d)
L = band(noise(d), 250, 900, 0.5) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.07 * tt + 1))
R = band(noise(d), 330, 1100, 0.5) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.05 * tt + 2.3))
gust = band(noise(d), 600, 2400, 0.5) * np.clip(np.sin(2 * np.pi * 0.031 * tt), 0, 1) ** 3 * 0.5
write("amb_wind", seamless(np.stack([L + gust * 0.6, R + gust], 1), 3.0))

d = 30.0; n = int(d * SR); tt = t(d)
sw = np.zeros(n)
for c in np.arange(0.5, d, 5.3):
    sw += np.exp(-((tt - c - rng.uniform(-0.6, 0.6)) / 1.1) ** 2)
low = band(noise(d), 60, 400, 0.5) * (0.3 + sw)
foam = band(noise(d), 1500, 7000, 0.5) * np.roll(sw, int(0.6 * SR)) ** 1.5 * 0.45
x = np.stack([low + foam * 0.8, low * 0.9 + foam], 1)
write("amb_surf", seamless(x, 3.0))
print("audio written to", OUT)
