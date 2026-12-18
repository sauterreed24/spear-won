# Offline rock band renderer: plucked-string guitars through an amp/cab model, sampled drums and bass, reverb, mastering.
import numpy as np, subprocess, os, random
from scipy.signal import sosfilt, fftconvolve, resample_poly
from sf2 import SF2
SR = 44100
_SF = None
def sf():
    global _SF
    if _SF is None: _SF = SF2('/tmp/gugs/GeneralUser-GS.sf2')
    return _SF
def mtof(m): return 440.0 * 2 ** ((m - 69) / 12.0)
# ---------- RBJ biquads ----------
def _bq(b, a): b = np.array(b) / a[0]; a = np.array(a) / a[0]; return np.concatenate([b, a])
def hpf(f, q=0.707):
    w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w); return _bq([(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al])
def lpf(f, q=0.707):
    w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w); return _bq([(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al])
def peak(f, g, q=1.0):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    return _bq([1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A])
def shelf(f, g, hi=False, s=0.8):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; c = np.cos(w); al = np.sin(w) / 2 * np.sqrt((A + 1 / A) * (1 / s - 1) + 2); k = 2 * np.sqrt(A) * al
    if hi: return _bq([A * ((A + 1) + (A - 1) * c + k), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - k)], [(A + 1) - (A - 1) * c + k, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - k])
    return _bq([A * ((A + 1) - (A - 1) * c + k), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - k)], [(A + 1) + (A - 1) * c + k, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - k])
def eq(x, *secs): return sosfilt(np.array(secs), x, axis=-1) if secs else x
# ---------- guitar amp ----------
def amp(di, gain=40.0, tight=110, mid=(800, 2.0), pres=4.0, cab_lp=5200, bias=0.12, level=0.25, fizz=7500):
    x = eq(di, hpf(tight, 0.8), peak(mid[0], mid[1], 0.7))
    x = np.tanh(gain * 0.25 * (x + bias)) - np.tanh(gain * 0.25 * bias)   # stage 1, asymmetric
    x = eq(x, hpf(60), peak(720, -3.5, 0.8))
    x = np.tanh(gain * 0.12 * x * 4)                                         # stage 2
    # cab: 4x12 closed-back approximation
    x = eq(x, hpf(75, 0.9), peak(115, 4.5, 1.0), peak(420, -3.0, 1.0), peak(1700, -2.0, 1.0), peak(2400, pres * 0.5, 1.3), peak(3900, 0.5, 2.0), lpf(cab_lp * 0.88, 0.75), lpf(cab_lp, 0.6), peak(fizz, -6, 1.5))
    return x * level
def clean_amp(di, drive=3.0, level=0.6):
    x = eq(di, hpf(90), peak(900, 2.0, 0.8)); x = np.tanh(drive * x) / np.tanh(drive)
    return eq(x, hpf(80), peak(2500, 2.5, 1.0), lpf(6500, 0.7)) * level
# ---------- string notes -> eks ----------
class Strings:
    def __init__(self): self.notes = []
    def add(self, t, dur, m, vel=0.8, mute=0, bright=0.6, to=None, glide=0.0, vib=0.0, vibr=5.5, vibdel=0.15, pick=0.13):
        self.notes.append((t, dur, mtof(m), vel, mute, bright, mtof(to) if to is not None else 0.0, glide, vib, vibr, vibdel, pick))
    def render(self, total, seed=1, jitter=0.0):
        path = f'/tmp/eks_{os.getpid()}_{seed}.txt'; rnd = random.Random(seed)
        with open(path, 'w') as fo:
            for i, n in enumerate(self.notes):
                t = max(0.0, n[0] + rnd.uniform(-jitter, jitter)); vel = n[3] * rnd.uniform(0.9, 1.05)
                fo.write(' '.join(f'{v:.6f}' for v in (t, n[1], n[2] * 2 ** (rnd.uniform(-4, 4) / 1200), vel) + n[4:]) + f' {seed * 100003 + i}\n')
        out = f'/tmp/eks_{os.getpid()}_{seed}.f32'
        subprocess.run(['/home/claude/music/eks', path, out, str(total)], check=True, capture_output=True)
        return np.fromfile(out, dtype=np.float32).astype(np.float64)
# ---------- sampler ----------
_cache = {}
def region(bank, prog, key, vel):
    k = (bank, prog, key, vel // 16)
    if k not in _cache: _cache[k] = sf().find(bank, prog, key, vel)
    return _cache[k]
def render_region(r, key, dur, vel, sustain=True):
    d = r['data']; ratio = 2 ** ((key - r['root'] + r['tune'] * 0) / 12.0) * r['sr'] / SR
    if r['typ'] & 0x8000 or not len(d): return np.zeros(1)
    need = int((dur + 0.6) * SR * ratio) + 4; ls, le = r['loop']
    if r['mode'] in (1, 3) and le - ls > 32 and need > len(d):
        reps = (need - ls) // (le - ls) + 2; d = np.concatenate([d[:ls]] + [d[ls:le]] * reps)
    n = min(int(len(d) / ratio) - 2, int((dur + 0.6) * SR) if r['mode'] in (1, 3) else int(len(d) / ratio) - 2)
    if n <= 0: return np.zeros(1)
    idx = np.arange(n) * ratio; y = np.interp(idx, np.arange(len(d)), d)
    amp = 10 ** (-r['atten'] / 20) * (vel / 127.0) ** 1.6
    if r['mode'] in (1, 3) or sustain:
        rl = max(0.03, min(r['release'], 0.5)); e = np.ones(n); ne = int(dur * SR)
        if ne < n: tail = np.arange(n - ne) / SR; e[ne:] = np.exp(-tail * 6.9 / rl)
        y = y * e
    return y * amp
class Sampler:
    def __init__(self, bank, prog, total, gain=1.0):
        self.bank, self.prog, self.gain = bank, prog, gain; self.L = np.zeros(int(total * SR) + 1); self.R = np.zeros_like(self.L)
    def hit(self, t, key, vel=100, dur=0.5, pan=None, sustain=False, pitch=0):
        for r in region(self.bank, self.prog, key, vel):
            y = render_region(r, key + pitch if self.bank != 128 else r['root'] + pitch, dur, vel, sustain) * self.gain
            p = r["pan"] if pan is None else pan; i = max(0, int(t * SR)); n = min(len(y), len(self.L) - i)
            if n <= 0: continue
            self.L[i:i + n] += y[:n] * np.sqrt(0.5 * (1 - p)); self.R[i:i + n] += y[:n] * np.sqrt(0.5 * (1 + p))
    def stereo(self): return np.stack([self.L, self.R])
# ---------- dynamics & space ----------
def comp(x, thr=-18, ratio=4, att=0.005, rel=0.12, makeup=0):
    mono = np.max(np.abs(x), axis=0) if x.ndim > 1 else np.abs(x)
    # envelope via block peak follower (vectorized approximation)
    blk = 64; nb = len(mono) // blk + 1; pad = np.zeros(nb * blk); pad[:len(mono)] = mono; pk = pad.reshape(nb, blk).max(1)
    env = np.zeros(nb); a_a = np.exp(-blk / (att * SR)); a_r = np.exp(-blk / (rel * SR)); e = 0
    for i in range(nb):
        v = pk[i]; e = a_a * e + (1 - a_a) * v if v > e else a_r * e + (1 - a_r) * v; env[i] = e
    db = 20 * np.log10(env + 1e-9); gr = np.minimum(0, (thr - db) * (1 - 1 / ratio)) + makeup
    g = 10 ** (np.repeat(gr, blk)[:len(mono)] / 20)
    return x * g
def make_ir(sec=2.2, decay=2.0, pre=0.012, bright=6000, er=True, seed=3):
    rng = np.random.default_rng(seed); n = int(sec * SR); t = np.arange(n) / SR
    ir = rng.standard_normal((2, n)) * np.exp(-t * 6.9 / decay)
    ir = eq(ir, lpf(bright), hpf(180))
    # darken tail progressively
    tail = eq(ir, lpf(bright * 0.35)); k = np.clip(t / decay, 0, 1); ir = ir * (1 - k) + tail * k
    p = int(pre * SR); ir = np.concatenate([np.zeros((2, p)), ir], axis=1)
    if er:
        for d, g, pan in ((0.007, 0.5, -0.6), (0.013, 0.42, 0.7), (0.019, 0.35, -0.3), (0.027, 0.3, 0.4), (0.034, 0.24, -0.8)):
            i = int(d * SR); ir[0, i] += g * (1 - pan) * 0.5; ir[1, i] += g * (1 + pan) * 0.5
    return ir / np.sqrt(np.sum(ir ** 2) / 2) * 0.35
IRS = {}
def reverb(x, kind='hall'):
    if kind not in IRS: IRS[kind] = make_ir(*{'hall': (3.2, 2.6, 0.02, 5000), 'room': (0.9, 0.55, 0.004, 7000), 'plate': (2.4, 1.8, 0.008, 8000)}[kind][:4])
    ir = IRS[kind]
    if x.ndim == 1: x = np.stack([x, x])
    return np.stack([fftconvolve(x[0], ir[0])[:x.shape[1]], fftconvolve(x[1], ir[1])[:x.shape[1]]])
def delay(x, sec, fb=0.3, mix=0.25, pp=True):
    if x.ndim == 1: x = np.stack([x, x])
    d = int(sec * SR); y = np.zeros_like(x); src = x.copy()
    for k in range(1, 6):
        g = mix * fb ** (k - 1); s = eq(src, lpf(3500), hpf(300))
        if pp and k % 2: s = s[::-1]
        y[:, d * k:] += s[:, :-d * k] * g if d * k < x.shape[1] else 0
    return x + y
def pan(x, p): return np.stack([x * np.sqrt(0.5 * (1 - p)), x * np.sqrt(0.5 * (1 + p))])
def wav_write(path, x):
    x = np.clip(x, -1, 1); from scipy.io import wavfile; wavfile.write(path, SR, (x.T * 32767).astype(np.int16))
TARGET = [(31, -14), (63, -9), (125, -9), (250, -10), (500, -10.5), (1000, -11), (2000, -12), (4000, -14.5), (8000, -20)]
def bands(x):
    m = x.mean(0) if x.ndim > 1 else x; F = np.fft.rfft(m[:min(len(m), SR * 60)]); f = np.fft.rfftfreq(min(len(m), SR * 60), 1 / SR); P = np.abs(F) ** 2; tot = P.sum()
    return [10 * np.log10(P[(f >= a) & (f < 2 * a)].sum() / tot + 1e-12) for a, _ in TARGET]
def tilt(x, strength=0.7, lim=5.0):
    secs = []
    for (a, tg), v in zip(TARGET, bands(x)):
        g = float(np.clip((tg - v) * strength, -lim, lim))
        if abs(g) > 0.4: secs.append(peak(a * 1.414, g, 0.9) if a > 31 else shelf(60, g))
    return eq(x, *secs) if secs else x
def lufs_of(path):
    r = subprocess.run(['ffmpeg', '-i', path, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
    return float(r.split('I:')[-1].split('LUFS')[0].strip())
def master(mix, path_mp3, loop=None, lufs=-10.5, tp=-0.8, q=2, auto=True, circular=True):
    from scipy.io import wavfile
    n = mix.shape[1]; pad = min(int(2.0 * SR), n // 2)
    x = np.concatenate([mix[:, -pad:], mix, mix[:, :pad]], axis=1) if circular else mix.copy()
    x = eq(x, hpf(28, 0.7))
    if auto: x = tilt(tilt(x, 0.6), 0.5)
    x = comp(x, thr=-14, ratio=2.2, att=0.012, rel=0.2)
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.5
    tmp = path_mp3.replace('.mp3', '.pre.wav'); wav_write(tmp, x); cur = lufs_of(tmp); gain = lufs - cur + 0.6
    lim = path_mp3.replace('.mp3', '.lim.wav')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-af', f'volume={gain:.2f}dB,alimiter=limit=0.9:attack=2:release=50:level=false', '-c:a', 'pcm_f32le', lim], check=True)
    sr, y = wavfile.read(lim); y = y.T
    if circular: y = y[:, pad:pad + n]
    wav_write(tmp, y)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libmp3lame', '-q:a', str(q), path_mp3], check=True)
    os.remove(lim); os.remove(tmp)
    return path_mp3
