# Combat sound pack cut from the orchestral sample libraries: metal, wood, hide, bronze.
import numpy as np, glob, subprocess, os
from orch import load, SR, lib
from engine import eq, hpf, lpf, peak, shelf, wav_write
from scipy.signal import resample_poly
from fractions import Fraction
V = '/tmp/smp/vsco/'; OUT = '/home/claude/tactics/sfx/'
def pitch(x, semi):
    if not semi: return x
    f = Fraction(2 ** (-semi / 12)).limit_denominator(300); return resample_poly(x, f.numerator, f.denominator, axis=1).astype(np.float32)
def fit(x, n):
    y = np.zeros((2, n), np.float32); m = min(n, x.shape[1]); y[:, :m] = x[:, :m]; return y
def fade(x, sec):
    k = int(sec * SR); x = x.copy(); x[:, -k:] *= np.linspace(1, 0, k) ** 2; return x
def noise(n, lo, hi, dec, seed=1):
    r = np.random.default_rng(seed).standard_normal((2, n)).astype(np.float32); r = eq(r, hpf(lo), lpf(hi)); return r * np.exp(-np.arange(n) / SR / dec)
def save(name, x, peakdb=-1.0):
    x = x / (np.abs(x).max() + 1e-9) * 10 ** (peakdb / 20); w = '/tmp/smp/' + name + '.wav'; wav_write(w, x)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-ac', '2', '-ar', '44100', '-c:a', 'libmp3lame', '-q:a', '4', OUT + name + '.mp3'], check=True); os.remove(w)
anv = sorted(glob.glob(V + 'Percussion/Anvil_Hit1_v*_Sum.wav'))
# sword on shield and helmet: anvil strikes pitched, with a short scrape of noise
for i, (f, semi) in enumerate([(anv[-1], 5), (anv[-2], 2), (anv[-1], 8)]):
    a = pitch(load(f), semi); n = int(0.55 * SR); x = fit(a, n) * 0.8 + noise(n, 2500, 11000, 0.025, i) * 0.35
    x = eq(x, hpf(300), peak(3500, 3, 1.0)); save(f'clash{i + 1}', fade(x, 0.25))
# spear on hide shield: low tenor drum, muted, with a wooden knock
ten = sorted(glob.glob(V + 'VSCO 1 Percussion/drums/tenor/tenor_lower/tenor_f*_1.wav')) + sorted(glob.glob(V + 'VSCO 1 Percussion/drums/tenor/tenor_lower/tenor_mf_*.wav'))
clv = sorted(glob.glob(V + 'Percussion/Claves1_Hit_v3_*.wav'))
for i in range(2):
    n = int(0.4 * SR); x = fit(pitch(load(ten[i]), -3 - i * 2), n) * np.exp(-np.arange(n) / SR / 0.09) + fit(pitch(load(clv[i % len(clv)]), -7), n) * 0.35
    save(f'shield{i + 1}', fade(eq(x, hpf(60), lpf(6000)), 0.15))
# body blows: soft bass drum and a dull thump
bd = sorted(glob.glob(V + 'Percussion/BDrumNewhit_v3_*.wav')) + sorted(glob.glob(V + 'Percussion/BDrumNewhit_v5_*.wav'))
for i in range(2):
    n = int(0.45 * SR); x = fit(pitch(load(bd[i]), 4 + i * 2), n) * np.exp(-np.arange(n) / SR / 0.12) + noise(n, 80, 900, 0.05, 9 + i) * 0.5
    save(f'body{i + 1}', fade(eq(x, hpf(45), lpf(3500)), 0.15))
# critical blow: anvil, bass drum and a choked crash together
crash = sorted(glob.glob(V + 'Percussion/cymbal-crash1_ff_*.wav'))
n = int(1.1 * SR); x = fit(pitch(load(anv[-1]), 3), n) * 0.9 + fit(load(sorted(glob.glob(V + 'Percussion/BDrumNewhit_v7_*.wav'))[0]), n) * 0.9 + fit(load(crash[0]), n) * 0.45 * np.exp(-np.arange(n) / SR / 0.25)
save('critHit', fade(eq(x, hpf(40)), 0.4))
# the glint before a critical: finger cymbal and a bell tap
fc = sorted(glob.glob('/tmp/smp/sso/Sonatina Symphonic Orchestra/Samples/Percussion/finger_cymbal-hi*.wav'))
n = int(1.0 * SR); x = fit(pitch(load(fc[0]), 5), n); save('glint', fade(eq(x, hpf(1200)), 0.5), -4)
# war horn: the trumpets and horns sound a long rising call
L = lib(); n = int(1.9 * SR)
def note(ins, m, dur, vel=1.0):
    s, lay = L[ins].pick(m, vel); x = L[ins].data(s, m); from orch import looped; y = looped(x, n).copy(); env = np.ones(n, np.float32); a = int(0.12 * SR); env[:a] = np.linspace(0, 1, a); r = int(0.5 * SR); env[-r:] *= np.linspace(1, 0, r) ** 2; return y * env
x = note('hns', 50, 1.9) * 1.0 + note('tpt', 62, 1.9) * 0.55 + note('tbns', 38, 1.9) * 0.6
save('horn', eq(x, hpf(70)), -2)
# hooves: a galloping triplet on the low drum, muffled
n = int(1.4 * SR); x = np.zeros((2, n), np.float32); rng = np.random.default_rng(4); t = 0.0
while t < 1.25:
    for k, dt in enumerate((0.0, 0.07, 0.14)):
        s = load(ten[(k + int(t * 10)) % len(ten)]); i = int((t + dt + rng.uniform(-0.008, 0.008)) * SR); m = min(n - i, int(0.12 * SR))
        if m > 0: x[:, i:i + m] += pitch(s, -6)[:, :m] * (0.6 + 0.4 * rng.random()) * np.exp(-np.arange(m) / SR / 0.03)
    t += 0.36
save('gallop', fade(eq(x, hpf(50), lpf(1800)), 0.3), -3)
# a wall or gate coming down
tt = sorted(glob.glob('/tmp/smp/sso/Sonatina Symphonic Orchestra/Samples/Percussion/tamtam-*.wav'))
n = int(2.2 * SR); x = fit(load(tt[0]), n) * 0.6 + fit(load(sorted(glob.glob(V + 'Percussion/BDrumNewhit_v7_*.wav'))[1]), n) + noise(n, 60, 2500, 0.6, 7) * 0.7
save('collapse', fade(eq(x, hpf(35)), 0.8))
print(sorted(os.listdir(OUT)))
