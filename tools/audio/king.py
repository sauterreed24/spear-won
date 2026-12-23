"""The sounds of the opening, the king's spear and the king's charge, built from nothing but numbers and the
recorded effects already in sfx/ (the bronze and the horn).

Run: python tools/audio/king.py [name ...]   (needs numpy and ffmpeg; writes game/assets/audio/sfx/*.ogg)

Every sound has its own fixed seed, so one can be remade without disturbing the rest. tools/audio/look.py
draws them, and prints how loud each one is beside the older effects.
"""
import os, subprocess, sys, wave, zlib
import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game/assets/audio/sfx")
rng = np.random.default_rng(0)
SOUNDS = {}

# ---------------------------------------------------------------- tools

def sound(rate=32000, q=2, peak=-1.0, tail=0.03, head=0.002, loop=False):
    """peak in dB; tail and head are fades in seconds so nothing starts or ends on a click"""
    def deco(fn):
        SOUNDS[fn.__name__] = (fn, rate, q, peak, tail, head, loop)
        return fn
    return deco

def make(name):
    global rng
    fn, rate, q, peak, tail, head, loop = SOUNDS[name]
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    x = np.asarray(fn(), float)
    x = x - x.mean()
    if loop:                             # begin and end at the quietest moment, so played once it doesn't click either
        e = np.convolve(np.concatenate([x[-600:], x, x[:600]]) ** 2, np.ones(1201), "valid")
        x = np.roll(x, -int(np.argmin(e + (np.sign(x) == np.sign(np.roll(x, 1))) * 1e9)))
    else:
        a, b = max(1, int(head * SR)), int(tail * SR)
        x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
        x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    n = int(round(len(x) * rate / SR))
    X = np.fft.rfft(x)[: n // 2 + 1]
    f = np.arange(len(X)) / max(1, n // 2)
    X = X * (0.5 + 0.5 * np.cos(np.pi * np.clip((f - 0.9) / 0.1, 0, 1)))
    x = np.fft.irfft(X, n)
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    path = os.path.join(OUT, name + ".ogg")
    wav = path[:-4] + ".tmp.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
        w.writeframes((x * 32767).round().astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path], check=True)
    os.remove(wav)

def rec(name):
    """one of the recorded effects, mono"""
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(ROOT, "sfx", name + ".mp3"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], check=True, capture_output=True)
    return np.frombuffer(r.stdout, "<f4").astype(float)

def N(d): return int(d * SR)
def T(d): return np.arange(N(d)) / SR
def white(d): return rng.standard_normal(N(d))
def u(a, b): return rng.uniform(a, b)
def db(v): return 10 ** (v / 20)

def curve(d, *pts):
    """straight lines through (second, value) points"""
    return np.interp(T(d), [p[0] for p in pts], [p[1] for p in pts])

def ease(d, *pts):
    """the same, with soft corners"""
    x = curve(d, *pts)
    k = max(3, N(min(0.04, d / 8)))
    w = np.hanning(k); w /= w.sum()
    return np.convolve(np.pad(x, k, "edge"), w, "same")[k:-k]

def band(x, lo, hi, slope=2.0):
    n = len(x); f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    g = 1 / np.sqrt(1 + (lo / f) ** (2 * slope)) / np.sqrt(1 + (f / hi) ** (2 * slope))
    return np.fft.irfft(np.fft.rfft(x) * g, n)

def pitched(x, k):
    """faster and higher by k"""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)

def add(buf, x, at, g=1.0):
    i = int(at * SR)
    k = min(len(x) // 3, 260)            # whatever is left ringing at its end is let down, never cut off
    x = np.concatenate([x[:-k], x[-k:] * np.linspace(1, 0, k)])
    if i < 0: x = x[-i:]; i = 0
    m = min(len(x), len(buf) - i)
    if m > 0: buf[i:i + m] += x[:m] * g

def shaped(x, gain):
    """a filter that moves: gain(f, t) -> (frames, bins)"""
    n, hop = 1024, 256
    w = np.hanning(n + 1)[:-1]
    y = np.pad(x, (n, n * 2))
    k = (len(y) - n) // hop
    idx = np.arange(n)[None] + hop * np.arange(k)[:, None]
    F = np.fft.rfft(y[idx] * w, axis=1)
    F *= gain(np.fft.rfftfreq(n, 1 / SR)[None], ((np.arange(k) * hop - n / 2) / SR)[:, None])
    fr = np.fft.irfft(F, n, axis=1) * w
    out = np.zeros(len(y))
    for o in range(4):                   # frames four apart don't overlap
        part = fr[o::4]
        out[o * hop:o * hop + part.size] += part.ravel()
    return out[n:n + len(x)] / 1.5

def room(x, secs, wet, lo=200, hi=5000, pre=0.004):
    """the place it happens in: early and late reflections, darker as they go"""
    n = N(secs)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / (secs / 5))
    ir = band(ir, lo, hi, 1.0); ir[:N(pre)] = 0
    ir /= np.sqrt((ir ** 2).sum())
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
    return x + y * wet

def modes(d, freqs, decays, amps):
    """something struck: a set of ringing tones, each dying at its own speed"""
    t = T(d); y = np.zeros(len(t))
    for f, k, a in zip(freqs, decays, amps): y += a * np.sin(2 * np.pi * f * t + u(0, 0.4)) * np.exp(-t / k)
    return y

def thump(f0, f1, d, drop=0.03, decay=0.09):
    """weight landing: a low tone that falls as it dies"""
    t = T(d); f = f1 + (f0 - f1) * np.exp(-t / drop)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay) * np.minimum(1, t / 0.0015)

def puff(d, lo, hi, decay, attack=0.001):
    t = T(d); return band(white(d + 0.02)[:len(t)], lo, hi) * np.exp(-t / decay) * np.minimum(1, t / attack)

def squeeze(x, amount=0.5, win=0.03):
    """bring the quieter parts up under the loud ones, so a blow has a body behind its first edge"""
    k = N(win); e = np.sqrt(np.convolve(np.pad(x, k, "edge") ** 2, np.hanning(k) / np.hanning(k).sum(), "same")[k:-k])
    e /= e.max()
    return x / (e + 0.08) ** amount

def drift(d, hz, amount):
    """a slow random wander, for anything a living thing does"""
    k = max(4, int(d * hz) + 3)
    return 1 + amount * np.interp(np.linspace(0, k - 1, N(d)), np.arange(k), rng.standard_normal(k))

VOWEL = {"a": (740, 1180, 2600, 3400), "e": (530, 1750, 2500, 3400), "o": (480, 860, 2450, 3300), "u": (340, 750, 2300, 3200), "i": (320, 2100, 2850, 3500), "l": (360, 1050, 2500, 3300)}

def mouth(x, vowels, size=1.0, bright=1.0, wide=1.0):
    """x said through a mouth that moves: vowels [(second, letter)...]"""
    ts = [v[0] for v in vowels]
    def g(f, t):
        out = 0.012 * bright
        for k, (bw, a) in enumerate(((95, 1.0), (125, 0.62 * bright), (190, 0.36 * bright), (260, 0.24 * bright))):
            c = np.interp(t, ts, [VOWEL[v[1]][k] for v in vowels]) * size
            out = out + a / np.sqrt(1 + ((f - c) / (bw * wide * 0.7)) ** 2)
        return out
    return shaped(x, g)

def throat(d, f0, rough=0.2, air=0.1, tilt=700):
    """the buzz of a man's voice before his mouth shapes it. f0 is an array"""
    n = N(d)
    jit = drift(d, 60, 0.01 + rough * 0.05)
    ph = np.cumsum(f0[:n] * jit) / SR + u(0, 1)
    saw = 1 - 2 * (ph % 1)
    half = 1 + rough * 0.7 * np.sign(np.sin(np.pi * ph)) * drift(d, 25, 0.5)        # the rasp: every other pulse is weaker
    x = saw * half
    x = band(x, 60, tilt, 0.5)
    return x / x.std() + white(d)[:n] * air

def heart(level=1.0):
    """one beat: the first sound longer and lower than the second"""
    y = np.zeros(N(0.75))
    add(y, thump(62, 38, 0.3, 0.05, 0.075) + puff(0.3, 110, 420, 0.03, 0.008) * 0.55, 0.02)
    add(y, thump(74, 48, 0.22, 0.04, 0.05) + puff(0.22, 140, 520, 0.02, 0.006) * 0.5, 0.31, 0.62)
    # driven hard, then dulled: the overtones are what a small speaker can play of it
    return band(np.tanh(y * 1.4) * 0.6 + np.tanh(y * 5 + 0.25) * 0.4 - np.tanh(0.25) * 0.4, 34, 480, 1.0) * level

def breath(d, start, end, a, b, c, size=1.0, rasp=0.0, bright=1.0):
    """air through a throat between two seconds, with levels a, b, c on the way"""
    t = T(d)
    e = ease(d, (0, 0), (start, 0), (start + (end - start) * 0.2, a), (start + (end - start) * 0.55, b), (start + (end - start) * 0.85, c), (end, 0), (d, 0))
    x = white(d)
    if rasp:                             # a wet, uneven catch in it
        fl = np.zeros(len(t)); at = start
        while at < end:
            add(fl, np.exp(-T(0.03) / 0.007), at, u(0.3, 1)); at += u(0.018, 0.05)
        x = x * (1 - rasp * 0.6 + rasp * 2.0 * fl)
    return x * e ** 1.3 * drift(d, 9, 0.12)

# ---------------------------------------------------------------- the horses

def hoof(near=1.0, hard=0.3):
    """one foot on dry turf: the weight, the turf giving way, a little of what's under it, and crumbs flying up"""
    d = 0.2; k = u(0.85, 1.15)
    y = thump(120 * k, 52 * k, d, 0.016, 0.042) * 1.0
    y += puff(d, 150, 650 + 500 * near, 0.022) * 0.55
    y += puff(d, 1100, 3600, 0.006) * 0.28 * near * (0.5 + hard)
    y += modes(d, [u(420, 520), u(880, 1050)], [0.012, 0.008], [0.25, 0.16]) * hard
    for _ in range(int(3 * near)): add(y, puff(0.02, 1800, 5200, 0.003), u(0.03, 0.12), u(0.02, 0.08) * near)
    return y

def strides(t0, t1, r0, r1, phase=0.0):
    """when each foot of one horse lands, from a canter (three beats) opening into a gallop (four and a gap)"""
    out = []; at = t0 + phase / r0
    while at < t1:
        k = np.clip((at - t0) / (t1 - t0), 0, 1); r = r0 + (r1 - r0) * k
        feet = [(0.0, 0.0, 0.75), (0.29, 0.105, 0.7), (0.31, 0.30, 0.95), (0.55, 0.415, 1.0)]
        for a, b, w in feet: out.append((at + (a + (b - a) * min(1, k * 1.7)) / r + u(-0.005, 0.005), w * u(0.85, 1.1)))
        at += 1 / r
    return out

def jingle(d=0.16):
    f = [u(2600, 3300), u(3900, 4700), u(5600, 6700), u(7400, 8600)]
    return modes(d, f, [0.045, 0.035, 0.025, 0.018], [0.5, 1, 0.8, 0.4]) * np.minimum(1, T(d) / 0.0008)

def warcry(d, start, peak, end, men=36, rise=1.0, seed_low=105, alala=0.5, spread=0.5):
    """a crowd of men shouting. Some hold one long note, some give the old cry, alalalai"""
    y = np.zeros(N(d))
    for i in range(men):
        s = start + abs(rng.normal(0, spread)); e = end + rng.normal(0, 0.06)
        if e - s < 0.35: continue
        f = u(seed_low, seed_low * 2.1)
        f0 = f * ease(d, (0, 1), (s, 0.88), (s + 0.18, 1.12), ((s + peak) / 2, 1.18 * rise), (peak, 1.36 * rise), (e, 1.2), (d, 1.0)) * drift(d, 5, 0.018)
        x = throat(d, f0, rough=u(0.35, 1.0), air=u(0.08, 0.25), tilt=1500)
        size = u(0.9, 1.1)
        env_ = ease(d, (0, 0), (s, 0), (s + 0.12, 0.55), (peak, 1.0), (max(e - 0.1, peak + 0.02), 0.85), (e + 0.12, 0), (d, 0))
        if rng.random() < alala:
            r = u(5.2, 6.6); v = []; k = 0; at = s
            while at < e: v += [(at, "a"), (at + 0.55 / r, "a"), (at + 0.75 / r, "l")]; at += 1 / r; k += 1
            env_ = env_ * (0.72 + 0.28 * np.clip(np.cos(2 * np.pi * r * (T(d) - s - 0.28 / r)) * 2 + 0.6, -1, 1))
        else: v = [(s, "o"), (s + 0.25, "a"), (peak, "a"), (e, rng.choice(["a", "e", "o"]))]
        far = u(0.35, 1.0)
        z = mouth(x, v, size, 0.8 + far * 0.9, 1.25) * env_
        add(y, z, 0, 0.3 + far * 0.7)
    return y / (np.abs(y).max() + 1e-9)

@sound(rate=44100, q=3, peak=-1.6, tail=0.3)
def king_charge():
    d = 4.25; t = T(d); y = np.zeros(len(t))
    herd = np.zeros(len(t)); lead = np.zeros(len(t)); kit = np.zeros(len(t)); snort = np.zeros(len(t))
    # he goes first, alone for half a breath, and thirteen more come up behind him
    for h in range(14):
        me = h == 0; t0 = 0.0 if me else 0.35 + h * 0.055 + u(0, 0.12)
        near = 1.0 if me else u(0.25, 0.8)
        for at, w in strides(t0, 3.92, u(1.55, 1.75), u(2.45, 2.75), 0 if me else u(0, 1)):
            swell = 0.55 + 0.45 * min(1, at / 3.4)
            add(lead if me else herd, hoof(near, 0.55 if me else 0.25), at, w * swell * (1.0 if me else near * min(1, (at - 0.2) / 1.6)))
        r = 1.65; at = t0
        while at < 3.85:                 # bits and buckles once a stride, and the horse's breath with it
            k = at / 3.9; r = 1.65 + 0.9 * k
            for _ in range(3 if me else 1): add(kit, jingle(), at + u(0, 0.16), u(0.3, 1) * near * (0.5 + 0.5 * k))
            if near > 0.45: add(snort, puff(0.2, 500, 2600, 0.055, 0.03), at + 0.2 / r, near * (0.35 + 0.65 * k))
            at += 1 / r
    # the ground itself
    rum = band(white(d), 28, 95) * curve(d, (0, 0), (0.5, 0.08), (2.2, 0.45), (3.75, 1.0), (d, 0.3)) ** 1.2
    rum *= 1 + 0.35 * np.sin(2 * np.pi * np.cumsum(curve(d, (0, 5), (4, 10.5))) / SR)
    wind = shaped(white(d), lambda f, tt: 1 / (1 + (f / np.interp(tt, [0, 3.8], [250, 1500])) ** 2) * (f > 90)) * curve(d, (0, 0), (0.8, 0.05), (3.8, 1), (d, 0.2)) ** 1.6
    men = warcry(d, 1.0, 3.55, 3.85, men=48, rise=1.12, alala=0.55, spread=0.7)
    first = warcry(d, 0.75, 3.3, 3.8, men=2, rise=1.05, seed_low=135, alala=0.0, spread=0.05)
    body = lambda x: band(x, 25, 120, 1) * 0.55 + band(x, 160, 900, 1) * 1.5 + band(x, 1200, 7000, 1) * 1.7
    y = np.tanh(body(lead) * 1.5) * 0.95 + np.tanh(body(herd) * 0.7) * 0.9 + kit * 0.045 + snort * 0.16 + rum / np.abs(rum).max() * 0.5 + wind / np.abs(wind).max() * 0.3
    y = y * ease(d, (0, 0.62), (1.5, 0.72), (3.6, 1.0), (3.95, 1.0), (d, 0.35))
    y += men * 1.3 * ease(d, (0, 0.12), (1.2, 0.2), (2.4, 0.5), (3.6, 1.0), (d, 1.0)) + first * 0.4
    y = room(y, 0.7, 0.28, 120, 3800)
    return np.tanh(y * 1.15)

def splinter(d=0.5):
    """a spear shaft going: a crack, then the grain tearing"""
    y = np.zeros(N(d))
    add(y, puff(0.06, 500, 6000, 0.006, 0.0004) + modes(0.06, [640, 1130, 1790, 2600], [0.016, 0.012, 0.009, 0.006], [1, 0.8, 0.6, 0.4]) * 0.6, 0)
    at = 0.004
    while at < d * 0.6:
        k = np.exp(-at / 0.09)
        add(y, puff(0.02, u(900, 2000), u(3500, 7500), u(0.0015, 0.004), 0.0003), at, k * u(0.2, 1)); at += rng.exponential(0.006 + at * 0.09)
    return y

def flesh(d=0.4, w=1.0):
    y = thump(105, 44, d, 0.02, 0.07) + puff(d, 90, 700, 0.035, 0.002) * 0.9 + puff(d, 500, 1900, 0.012, 0.002) * 0.28
    return (np.tanh(y * 1.6) * 0.6 + band(np.tanh(y * 4), 170, 1100, 1) * 0.75) * w

@sound(rate=44100, q=3, peak=-2.8, tail=0.5, head=0.0006)
def king_impact():
    d = 2.1; y = np.zeros(N(d)); t = T(d)
    low = thump(92, 31, 1.1, 0.07, 0.3)
    add(y, low, 0.0, 0.62)
    # a horse's chest against a shield wall, then the second rank, then what falls over
    for at, g in ((0.0, 1.0), (0.021, 0.8), (0.055, 0.75), (0.098, 0.6), (0.165, 0.5), (0.27, 0.36), (0.41, 0.3), (0.62, 0.2)): add(y, flesh(), at, g * 0.8)
    for at, g in ((0.003, 1.0), (0.062, 0.75), (0.185, 0.4)): add(y, splinter(), at, g * 1.15)
    for at, g in ((0.0, 0.9), (0.034, 0.65), (0.12, 0.5), (0.3, 0.3), (0.47, 0.2)):       # hide over wood: the shields
        add(y, modes(0.3, [u(150, 185), u(265, 310), u(410, 480)], [0.06, 0.045, 0.03], [1, 0.6, 0.35]) + puff(0.3, 250, 2200, 0.018) * 0.9, at, g * 0.85)
    # bronze, from the recorded blows, lower than a sword would give
    cl = [rec("clash1"), rec("clash2"), rec("clash3")]
    for i, (at, k, g) in enumerate(((0.004, 0.62, 0.85), (0.047, 0.74, 0.6), (0.11, 0.9, 0.42), (0.235, 0.7, 0.32), (0.39, 1.02, 0.2), (0.6, 0.83, 0.13), (0.86, 1.1, 0.08))): add(y, pitched(cl[i % 3], k), at, g * 1.35)
    add(y, band(rec("critHit"), 130, 8000), 0.0, 0.6)
    # men have the wind knocked out of them, and the horses go on through
    for i in range(7):
        s = u(0.03, 0.2); f = u(120, 220); L = u(0.22, 0.5)
        x = throat(L, f * np.linspace(1.25, 0.75, N(L)), 0.9, 0.5, 1400)
        add(y, mouth(x, [(0, "a"), (L * 0.5, "o"), (L, "u")], u(0.92, 1.08), 1.2, 1.3) * np.exp(-T(L) / (L * 0.4)) * np.minimum(1, T(L) / 0.012), s, 0.13)
    for h in range(4):
        for at, w in strides(0.24 + u(0, 0.15), 1.5, 2.5, 2.3, u(0, 0.5)): add(y, hoof(0.7, 0.3), at, w * 0.5 * np.exp(-(at - 0.24) / 0.75))
    for i in range(16): add(y, puff(0.07, 200, 2600, 0.012), u(0.25, 1.5), u(0.02, 0.09))     # clods and kit coming down
    dust = band(white(d), 120, 1500) * np.exp(-t / 0.5) * np.minimum(1, t / 0.05)
    y += dust * 0.2
    y = band(y, 38, 16000, 1); y -= band(y, 20, 105, 1) * 0.5       # leave the weight, but not all of the room
    y = room(np.tanh(y * 1.1), 1.3, 0.34, 90, 3600, 0.012)
    return np.tanh(squeeze(y / np.abs(y).max(), 0.38) * 1.7)

@sound(rate=32000, q=3, peak=-4, tail=0.1)
def king_breath():
    d = 1.2; t = T(d)
    # everything falls away: the noise of the field closes down to nothing in a third of a second
    fall = shaped(white(d), lambda f, tt: 1 / (1 + (f / np.interp(tt, [0, 0.4], [2400, 90])) ** 4)) * np.exp(-t / 0.13) * np.minimum(1, t / 0.02)
    sub = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-t / 0.12)) / SR) * np.exp(-t / 0.22) * np.minimum(1, t / 0.03)
    # he breathes in through the mouth, sharply, and shuts his throat on it
    x = white(d) * ease(d, (0, 0), (0.1, 0), (0.24, 0.4), (0.5, 0.85), (0.63, 1.0), (0.665, 0), (d, 0)) ** 1.4
    v = mouth(x, [(0.1, "u"), (0.4, "o"), (0.64, "a")], 1.02, 2.0, 2.4)
    v = band(v, 350, 9000, 1.5)
    y = v / np.abs(v).max() * 0.9 + fall / np.abs(fall).max() * 0.34 + sub * 0.3
    add(y, puff(0.05, 200, 900, 0.008, 0.002), 0.655, 0.13)
    add(y, heart()[:N(0.3)] * np.linspace(1, 0, N(0.3)) ** 0.5, 0.86, 0.5)
    return y

# ---------------------------------------------------------------- the spear

@sound(rate=32000, q=2, peak=-2)
def spear_throw():
    d = 0.95; y = np.zeros(N(d)); L = 0.34
    f0 = curve(L, (0, 118), (0.09, 172), (L, 104))
    g = mouth(throat(L, f0, 1.0, 0.35, 1300), [(0, "u"), (0.08, "a"), (L, "o")], 1.0, 1.3, 1.3)
    g *= ease(L, (0, 0), (0.03, 0.5), (0.1, 1), (0.2, 0.6), (L, 0))
    y[:len(g)] += g / np.abs(g).max() * 0.75
    w = shaped(white(d), lambda f, tt: np.exp(-((np.log(np.maximum(f, 20)) - np.log(np.interp(tt, [0.05, 0.2, 0.9], [500, 1700, 620]))) / 0.42) ** 2))
    w *= ease(d, (0, 0), (0.07, 0), (0.17, 1), (0.34, 0.45), (0.8, 0.08), (d, 0))
    y += w / np.abs(w).max() * 0.8
    add(y, puff(0.12, 300, 2500, 0.03, 0.02), 0.06, 0.12)       # his sleeve
    return y

@sound(rate=22050, q=2, peak=-9, tail=0.5, head=0.12)
def spear_hum():
    d = 2.6; t = T(d)
    # an ash shaft bending as it flies: two bending tones a little apart so they beat, and air torn off its edge
    f = 1 + 0.012 * np.sin(2 * np.pi * 2.1 * t)
    beat = 0.62 + 0.38 * np.sin(2 * np.pi * np.cumsum(17 - 2.5 * t) / SR)
    y = sum(a * np.sin(2 * np.pi * np.cumsum(h * f) / SR + p) for h, a, p in ((86, 1, 0), (88.6, 0.55, 1), (172, 0.6, 2), (237, 0.5, 0.4), (241, 0.3, 2.2), (464, 0.14, 1)))
    air = band(white(d), 380, 1500) * beat * 0.75
    return (y * beat * 0.6 + air) * drift(d, 6, 0.08)

@sound(rate=32000, q=3, peak=-1.5, tail=0.3, head=0.0008)
def spear_land():
    d = 1.7; t = T(d); y = np.zeros(len(t))
    drum = thump(150, 52, 0.8, 0.03, 0.15)
    add(y, drum * 0.38 + band(np.tanh(drum * 5), 130, 900, 1) * 1.0, 0, 0.8)                                      # one drum under it
    add(y, puff(0.4, 120, 1500, 0.045, 0.001), 0, 1.9)                                   # dry sand taking it
    add(y, puff(0.3, 2200, 8000, 0.035, 0.003), 0.004, 0.2)
    add(y, modes(0.3, [385, 830, 1420], [0.03, 0.02, 0.012], [1, 0.6, 0.4]), 0.001, 0.4)
    # the shaft shivering: it knocks at the speed it bends, slower and softer
    q = np.zeros(len(t)); at = 0.03; r = 27.0
    while at < 1.35:
        add(q, modes(0.09, [215, 390, 640, 1010], [0.024, 0.018, 0.011, 0.007], [1, 0.7, 0.35, 0.2]), at, np.exp(-(at - 0.03) / 0.33)); at += 1 / r; r *= 0.997
    y += q * 0.4
    for i in range(24): add(y, puff(0.02, 1500, 6500, 0.004), 0.08 + rng.exponential(0.16), u(0.01, 0.06))      # sand coming down
    return np.tanh(squeeze(room(y, 0.6, 0.16), 0.2) * 1.0)

@sound(rate=32000, q=2, peak=-1.5, tail=0.35, head=0.01)
def spear_won():
    d = 1.9; y = np.zeros(N(d))
    h = band(rec("horn"), 80, 5200)[N(0.16):]
    h[:N(0.03)] *= np.linspace(0, 1, N(0.03))
    a = pitched(h, 1.12); b = pitched(h, 1.5)
    a = a[:N(0.42)] * ease(0.42, (0, 1), (0.33, 0.9), (0.42, 0))
    b = b[:N(0.95)] * ease(0.95, (0, 0.9), (0.55, 1), (0.95, 0))
    add(y, a, 0.0, 0.62); add(y, b, 0.3, 0.8)
    men = warcry(d, 0.34, 0.85, 1.35, men=30, rise=1.05, alala=0.1, spread=0.1)
    y = y / np.abs(y).max() * 0.62 + men * 0.75
    for i in range(9): add(y, modes(0.15, [u(170, 210), u(330, 400)], [0.04, 0.025], [1, 0.5]) + puff(0.15, 300, 2500, 0.012) * 0.6, 0.5 + i * 0.075 + u(-0.02, 0.02), 0.09)  # spears on shields
    return np.tanh(room(y, 0.7, 0.25) * 1.1)

@sound(rate=32000, q=2, peak=-2.5, tail=0.4, head=0.004)
def spear_lost():
    d = 1.9; y = np.zeros(N(d))
    # the shaft wrenched out and thrown down, a low horn that falls, and somebody else's men cheering farther off
    add(y, puff(0.25, 200, 1600, 0.05, 0.03), 0.0, 0.5)
    for at, g, k in ((0.2, 1, 1), (0.31, 0.6, 1.07), (0.39, 0.4, 0.95), (0.45, 0.25, 1.1)):
        add(y, modes(0.25, [310 * k, 720 * k, 1290 * k, 2050 * k], [0.05, 0.03, 0.018, 0.01], [1, 0.8, 0.5, 0.25]) + puff(0.25, 300, 3000, 0.01) * 0.6, at, g * 0.5)
    h = band(rec("horn"), 60, 1700); L = 1.35
    fall = np.cumsum(ease(L, (0, 0.8), (0.4, 0.76), (L, 0.6)))
    low = np.interp(fall, np.arange(len(h)), h) * ease(L, (0, 0), (0.1, 1), (0.7, 0.8), (L, 0))
    add(y, low / np.abs(low).max(), 0.38, 0.62)
    men = band(warcry(d, 0.55, 1.0, 1.45, men=22, seed_low=98, alala=0.0, spread=0.15), 120, 1300)
    y += men / np.abs(men).max() * 0.33
    return room(np.tanh(y), 0.9, 0.35, 150, 2600)

# ---------------------------------------------------------------- the opening

def inside(x, hi=2600):
    """heard from inside the head: the skull takes the top off and the chest adds to the bottom"""
    return band(x, 90, hi, 1.2) + band(x, 70, 260) * 0.9

@sound(rate=22050, q=2, peak=-6, tail=0.2)
def op_breath():
    d = 4.6
    a = mouth(breath(d, 0.05, 1.75, 0.5, 0.8, 0.7, rasp=0.55), [(0, "u"), (1.7, "o")], 0.98, 1.5, 2.6)
    b = mouth(breath(d, 2.0, 4.45, 1.0, 0.62, 0.3, rasp=0.8), [(2.0, "a"), (4.4, "u")], 0.94, 1.1, 2.4)
    f0 = curve(d, (0, 70), (2, 82), (4.4, 58))
    moan = mouth(throat(d, f0, 1.0, 0.0, 500), [(0, "u")], 0.95, 0.5) * ease(d, (0, 0), (2.05, 0), (2.4, 1), (3.2, 0.4), (3.9, 0), (d, 0))
    return inside(a * 0.8 + b) + inside(moan) * 0.10

@sound(rate=22050, q=2, peak=-8, tail=0.3)
def op_breath_last():
    d = 3.0
    a = mouth(breath(d, 0.05, 0.62, 0.5, 0.7, 0.45, rasp=0.9), [(0, "u"), (0.6, "o")], 0.98, 1.3, 2.6)
    b = mouth(breath(d, 0.85, 2.85, 0.8, 0.28, 0.07, rasp=1.0), [(0.85, "a"), (2.7, "u")], 0.94, 0.9, 2.4)
    y = inside(a * 0.75 + b, 2100)
    add(y, puff(0.06, 200, 800, 0.012, 0.004), 0.66, 0.05)
    return y

@sound(rate=16000, q=3, peak=-3, tail=0.15)
def heartbeat(): return heart()

def step(shod):
    """one foot on a stone floor, bare or nailed, with the cloak behind it"""
    d = 0.4; y = np.zeros(N(d))
    if shod:
        for k in range(5): add(y, modes(0.05, [u(2300, 3400), u(4300, 6200)], [0.007, 0.004], [1, 0.7]) + puff(0.05, 1500, 7000, 0.003), u(0, 0.022) if k < 3 else 0.075 + u(0, 0.02), u(0.12, 0.3))
        y += np.pad(thump(150, 85, 0.2, 0.01, 0.03), (0, len(y) - N(0.2))) * 0.6
        add(y, puff(0.12, 1800, 5000, 0.03, 0.01), 0.1, 0.05)
    else:
        y += np.pad(thump(135, 78, 0.25, 0.012, 0.035) + puff(0.25, 260, 1900, 0.02, 0.002) * 2.2, (0, len(y) - N(0.25))) * 0.8
        add(y, puff(0.12, 700, 3000, 0.018, 0.004), 0.06, 0.3)
    return y

def passing(shod):
    """one man goes by the bed: four steps, nearest at the second"""
    d = 2.1; y = np.zeros(N(d)); at = 0.05
    for i, g in enumerate((0.55, 0.95, 1.0, 0.5)):
        add(y, step(shod), at, g * u(0.9, 1.1))
        add(y, puff(0.3, 900, 4200, 0.08, 0.07), at + 0.1, 0.045)
        if shod and i % 2: add(y, jingle(), at + 0.03, 0.03)
        at += 0.46 + u(-0.02, 0.02)
    return room(y, 0.9, 0.35, 150, 3500, 0.01)

@sound(rate=32000, q=1, peak=-9, tail=0.25)
def op_feet1(): return passing(False)
@sound(rate=32000, q=1, peak=-9, tail=0.25)
def op_feet2(): return passing(True)
@sound(rate=32000, q=1, peak=-9, tail=0.25)
def op_feet3(): return passing(False)

def talker(d, loop_len, f, busy, heat=0.0):
    """one man talking with the words taken out: syllables, phrases that fall at the end, and pauses"""
    y = np.zeros(N(loop_len)); at = u(0, 0.8)
    size = u(0.92, 1.1)
    while at < d:
        L = u(0.9, 2.4) * (0.7 if heat else 1.0); v = []; e = [(0, 0)]; s = 0.05; r = u(4.6, 6.2) + heat
        while s < L - 0.12:
            w = 1 / r * u(0.7, 1.4)
            v += [(s, "l" if rng.random() < 0.4 else "u"), (s + w * 0.35, rng.choice(list("aeoiua"))), (s + w * 0.8, rng.choice(list("aeo")))]
            k = u(0.55, 1.0); e += [(s, 0.1), (s + w * 0.3, k), (s + w * 0.7, k * 0.8), (s + w * 0.95, 0.12)]; s += w
        e += [(L - 0.05, 0.05), (L, 0)]
        n = N(L)
        up = 1.0 + heat * 0.35
        f0 = f * up * ease(L, (0, 1.05), (L * 0.3, 1.18), (L * 0.8, 0.95), (L, 0.8)) * drift(L, 6, 0.05)
        x = mouth(throat(L, f0, 0.25 + heat * 0.4, 0.12, 900 + heat * 700), v, size, 1.0 + heat * 0.5, 1.1) * ease(L, *e)
        i = (N(at) + np.arange(n)) % len(y); y[i] += x[:n]
        at += L + rng.exponential((1 - busy) * 1.8) + 0.15
    return y

@sound(rate=16000, q=2, peak=-9, loop=True)
def op_murmur():
    d = 12.0; y = np.zeros(N(d))
    for i, f in enumerate((96, 118, 88, 104, 138)): y += talker(d - 0.5, d, f, 0.5) * (1.0, 0.8, 0.6, 0.35, 0.3)[i]
    # a room full of bed curtains, then dulled as if from under water. Wrapped round so it loops without a seam
    z = np.tile(y, 2); z = room(z, 1.1, 0.5, 120, 1500)[len(y):]
    return band(z, 90, 620, 1.6) + band(z, 600, 2200) * 0.10

@sound(rate=32000, q=1, peak=-5, tail=0.25, head=0.08)
def op_argue():
    d = 4.2; y = np.zeros(N(d))
    for f in (104, 121, 133, 98, 146): y += talker(d - 1.6, d, f, 0.9, 1.0) * u(0.6, 1.0)
    return room(y, 0.9, 0.3, 150, 4000)

@sound(rate=22050, q=0, peak=-22, tail=0.8, head=0.5)
def op_lamp():
    d = 4.0; y = band(white(d), 2600, 8500) * drift(d, 7, 0.12) * 0.16 + band(white(d), 120, 420) * drift(d, 11, 0.35) * 0.05
    for i in range(16): add(y, puff(0.02, 1500, 7000, u(0.0015, 0.004), 0.0004), u(0.3, d - 0.4), u(0.1, 0.45))
    return y

def silver(d, k=1.0, ring=0.3):
    """a small silver coin struck: its own tones are not in tune with each other"""
    f = np.array([5150, 7380, 8840, 11900, 3480]) * k
    return modes(d, f, np.array([1.0, 0.7, 0.55, 0.3, 0.5]) * ring, [1, 0.75, 0.5, 0.35, 0.22]) * np.minimum(1, T(d) / 0.0003)

@sound(rate=32000, q=2, peak=-9, tail=0.08, head=0.0005)
def op_coin_teeth():
    d = 0.6; y = np.zeros(N(d))
    for at, g in ((0.0, 0.55), (0.085, 1.0), (0.108, 0.4)):
        add(y, silver(0.12, 0.93, 0.012) + modes(0.12, [1750, 2900], [0.008, 0.005], [1.2, 0.8]) + puff(0.12, 1200, 6000, 0.002), at + 0.02, g)
    add(y, puff(0.3, 300, 1600, 0.05, 0.03), 0.16, 0.09)
    return inside(y, 9000) + y * 0.4

@sound(rate=32000, q=2, peak=-6, tail=0.2, head=0.0005)
def op_coin_palm():
    d = 0.8; y = np.zeros(N(d))
    for at, g in ((0.01, 1.0), (0.15, 0.4), (0.21, 0.16)):
        add(y, puff(0.12, 250, 1700, 0.012, 0.001) + thump(210, 140, 0.12, 0.01, 0.018) * 0.7, at, g * 0.9)
        add(y, silver(0.3, 0.97, 0.03), at, g * 0.24)
    add(y, puff(0.4, 500, 2600, 0.09, 0.08), 0.36, 0.06)
    return y

@sound(rate=32000, q=2, peak=-7, tail=0.12)
def op_ring_scrape():
    d = 1.25; y = np.zeros(N(d)); at = 0.05
    # gold over a knuckle sticks and slips: many tiny catches, thick in the middle, and it comes free with a tick
    e = lambda s: np.interp(s, [0, 0.15, 0.5, 0.72, 0.8, 0.95], [0.15, 0.55, 0.4, 1.0, 0.7, 0.0])
    while at < 0.92:
        add(y, modes(0.05, [u(2700, 3000), u(4500, 5000), u(6900, 7700)], [0.007, 0.005, 0.003], [1, 0.8, 0.5]) + puff(0.05, 900, 5000, 0.004) * 0.9, at, e(at) * u(0.25, 1)); at += u(0.003, 0.013)
    y += band(white(d), 700, 3200) * np.clip(np.interp(T(d), [0, 0.1, 0.5, 0.75, 0.93], [0, 0.22, 0.14, 0.42, 0]), 0, 1) * drift(d, 40, 0.5) * 0.4
    add(y, modes(0.35, [2850, 4720, 7300], [0.09, 0.06, 0.04], [1, 0.8, 0.4]), 0.94, 0.4)
    return y

@sound(rate=32000, q=0, peak=-4, tail=0.15, head=0.0003)
def op_ring_roll():
    """dropped at 0, rolling in smaller and smaller circles, flat at 7.7 s"""
    d = 8.0; flat = 7.7; t = T(d); y = np.zeros(len(t))
    tone = np.array([2480, 4410, 6930, 9700]); amp = [1.0, 0.8, 0.45, 0.2]
    def hit(g, dec=0.16): return (modes(0.7, tone * u(0.995, 1.005), np.array([1, 0.7, 0.45, 0.3]) * dec, amp) + puff(0.7, 900, 9000, 0.0025, 0.0003) * 1.2 + modes(0.7, [430], [0.01], [0.5])) * np.minimum(1, T(0.7) / 0.0003) * g
    at, gap, g = 0.0, 0.36, 1.0
    for i in range(6): add(y, hit(g), at); at += gap; gap *= 0.62; g *= 0.62
    # then it runs on its rim. It leans further over all the time, and the faster it goes round the lower it lies
    left = np.maximum(flat - t, 1e-3)
    rate = np.clip(1.25 * (flat / left) ** 0.72, 0, 46)
    ph = np.cumsum(rate) / SR
    lean = (0.5 + 0.5 * np.cos(2 * np.pi * ph)) ** 3                         # the side that touches comes round to us
    grain = band(white(d), 700, 9500) * (0.6 + 0.4 * band(white(d), 20, 90) * 3)
    n = np.fft.rfftfreq(len(t), 1 / SR)
    R = sum(a / np.sqrt(1 + ((n - f) / b) ** 2) for f, a, b in zip(tone, (1, 0.9, 0.5, 0.25), (16, 24, 40, 60)))
    ring = np.fft.irfft(np.fft.rfft(grain) * (R + 0.018), len(t)); ring /= ring.std()
    lvl = np.interp(t, [0, 0.75, 1.3, 4.5, 6.8, 7.45, flat, flat + 0.012], [0, 0, 0.30, 0.24, 0.32, 0.5, 0.62, 0])
    y += np.clip(ring, -4, 4) * 0.16 * lvl / 0.3 * (0.22 + 0.78 * lean)
    k = np.flatnonzero(np.diff(np.floor(ph)) > 0) / SR                       # and it knocks once each time round
    for s in k[k > 1.0]: add(y, hit(1, 0.05)[:N(0.25)], s, 0.1 + 0.16 * np.clip((s - 4) / 3.7, 0, 1))
    add(y, hit(1, 0.022) * 0.7 + np.pad(puff(0.1, 300, 2400, 0.006), (0, N(0.7) - N(0.1))), flat, 0.55)
    return room(y, 0.8, 0.16, 300, 6000, 0.008)

@sound(rate=32000, q=2, peak=-8, tail=0.3)
def op_wine():
    d = 2.6; y = np.zeros(N(d))
    lvl = lambda s: np.interp(s, [0, 0.12, 0.5, 1.9, 2.15, 2.3], [0, 1, 0.8, 0.75, 0.3, 0])
    at = 0.03
    while at < 2.3:                      # wine is bubbles: each one a short note that climbs as it closes
        f = np.exp(rng.normal(np.log(1050), 0.42)) * (0.85 + 0.3 * at); L = min(0.12, 18 / f); t = T(L)
        add(y, np.sin(2 * np.pi * np.cumsum(f * (1 + 0.35 * t / L)) / SR) * np.exp(-t / (L / 4)) * np.minimum(1, t / 0.001), at, lvl(at) * rng.exponential(0.3)); at += rng.exponential(0.0042)
    s = shaped(white(d), lambda f, tt: np.exp(-((f - np.interp(tt, [0, 2.2], [560, 980])) / 160) ** 2) + 0.12 * (f > 900) * np.exp(-f / 3500))
    y += s * lvl(T(d)) * 0.35
    for i, a in enumerate((2.33, 2.44, 2.47)): add(y, np.sin(2 * np.pi * np.cumsum(np.linspace(900, 1700, N(0.05))) / SR) * np.exp(-T(0.05) / 0.012), a - 0.04, 0.35)
    return room(y, 0.6, 0.18)

@sound(rate=32000, q=2, peak=-3, tail=0.25, head=0.0005)
def op_cup_drop():
    d = 1.8; y = np.zeros(N(d))
    def hit(k, g): return (modes(0.8, np.array([690, 1540, 2630, 3920, 5480]) * k, [0.16, 0.13, 0.09, 0.05, 0.03], [0.8, 1, 0.7, 0.45, 0.3]) + puff(0.8, 500, 7000, 0.004, 0.0004) * 1.2 + thump(210, 120, 0.8, 0.01, 0.02)) * g
    at, gap, g = 0.005, 0.27, 1.0
    for i in range(6): add(y, hit(u(0.97, 1.03), g), at); at += gap; gap *= 0.6; g *= 0.55
    r = np.clip(np.sin(2 * np.pi * np.cumsum(curve(d, (0, 6), (1.7, 2.5))) / SR), 0, 1) ** 2        # it rolls on its side and rocks
    y += band(white(d), 600, 3000) * r * np.interp(T(d), [0, 0.5, 0.7, 1.6], [0, 0, 0.05, 0])
    return room(y, 0.9, 0.28, 200, 5000, 0.008)

@sound(rate=22050, q=2, peak=-6, loop=True)
def op_oars():
    """two strokes, three seconds each: it goes round without a seam"""
    d = 6.0; y = np.zeros(N(d) * 2)
    for s in (0.0, 3.0, 6.0, 9.0):
        for i in range(12):
            o = s + 0.25 + rng.normal(0, 0.03); k = u(0.3, 1)
            add(y, puff(0.5, 250, 2600, 0.09, 0.02), o, 0.28 * k)                                    # the blades go in
            add(y, modes(0.16, [u(150, 260), u(380, 560)], [0.035, 0.02], [1, 0.5]), o - 0.02 + u(0, 0.03), 0.16 * k)
            add(y, puff(0.8, 900, 5000, 0.2, 0.12), s + 1.28 + rng.normal(0, 0.05), 0.07 * k)        # and come out dripping
        for i in range(5):                                                                            # leather and wood taking the strain
            L = u(0.35, 0.6); at = s + 0.4 + u(0, 0.25); r = curve(L, (0, u(38, 60)), (L, u(75, 120)))
            p = np.cumsum(r) / SR; tick = np.zeros(N(L)); tick[np.flatnonzero(np.diff(np.floor(p)) > 0)] = 1
            f = u(500, 900); c = np.convolve(tick, modes(0.03, [f, f * 1.9, f * 3.1], [0.006, 0.004, 0.003], [1, 0.6, 0.3]))[:N(L)]
            add(y, c * np.sin(np.linspace(0, np.pi, N(L))), at, 0.14)
        add(y, thump(120, 62, 0.4, 0.02, 0.09) + puff(0.4, 100, 700, 0.02) * 0.4, s + 0.22, 0.5)       # the beat they row to
    y = y[N(d):]
    n = len(y); w = np.fft.rfft(rng.standard_normal(n)); f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    sea = np.fft.irfft(w * (1 / (1 + (f / 700) ** 1.6)) * (f > 90), n); sea /= sea.std()                 # circular, so it joins up
    y = y + sea * 0.055 * (0.8 + 0.3 * np.sin(2 * np.pi * T(d) / 3.0 - 1.2))
    y[-N(0.01):] *= 1
    return y

def gull(f, L, crack=0.12):
    """kee-ow: up fast, over the top, and down"""
    f0 = f * ease(L, (0, 0.72), (L * 0.16, 1.0), (L * 0.4, 1.06), (L * 0.75, 0.8), (L, 0.6)) * drift(L, 14, 0.012)
    ph = np.cumsum(f0) / SR
    y = sum(a * np.sin(2 * np.pi * k * ph + k) for k, a in ((1, 0.55), (2, 1.0), (3, 0.75), (4, 0.42), (5, 0.25), (6, 0.12)))
    y *= 1 + crack * np.sign(np.sin(np.pi * ph))
    y += band(white(L), 1500, 6000)[:len(y)] * 0.2
    return y * ease(L, (0, 0), (L * 0.1, 0.8), (L * 0.35, 1), (L * 0.8, 0.5), (L, 0))

@sound(rate=22050, q=1, peak=-9, tail=0.6)
def op_gulls():
    d = 6.0; y = np.zeros(N(d))
    for at, f, g in ((0.2, 880, 1.0), (3.35, 960, 0.45)):
        add(y, gull(f, 0.62), at, g)
        for i in range(5): add(y, gull(f * u(1.0, 1.07), 0.3 - i * 0.012), at + 0.72 + i * 0.31, g * (0.85 - i * 0.12))
    for at, f in ((1.6, 1040), (2.9, 1100), (4.7, 860)): add(y, band(gull(f, 0.55), 300, 2600), at, 0.2)
    return room(band(y, 500, 6500), 1.4, 0.5, 400, 4500, 0.03)

@sound(rate=32000, q=2, peak=-7, tail=0.2, head=0.0004)
def coin_cup():
    """an obol dropped on the others in a clay cup, for the table in camp"""
    d = 0.95; y = np.zeros(N(d))
    clay = lambda: modes(0.3, [1180, 2140, 3390], [0.04, 0.026, 0.016], [1, 0.7, 0.4]) + puff(0.3, 700, 5000, 0.003, 0.0004)
    for at, g, k in ((0.0, 1.0, 1.0), (0.115, 0.55, 1.035), (0.185, 0.34, 0.97), (0.225, 0.2, 1.01), (0.25, 0.1, 0.99)):
        add(y, silver(0.7, k, 0.12), at + 0.004, g * 0.6); add(y, clay(), at + 0.004, g * 0.5)
    return room(y, 0.3, 0.12, 500, 6000)

if __name__ == "__main__":
    for name in sys.argv[1:] or SOUNDS:
        make(name)
        print("%-16s %6.1f KB" % (name, os.path.getsize(os.path.join(OUT, name + ".ogg")) / 1024))
    print("all told %.0f KB" % (sum(os.path.getsize(os.path.join(OUT, n + ".ogg")) for n in SOUNDS if os.path.exists(os.path.join(OUT, n + ".ogg"))) / 1024))
