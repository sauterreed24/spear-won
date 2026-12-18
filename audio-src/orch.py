# Orchestral sample renderer: VSCO-2 CE (CC0) + Sonatina Symphonic Orchestra (CC Sampling Plus) instruments,
# round robins, velocity layers, crossfade-looped sustains, seating, hall reverb, circular loop mastering.
import numpy as np, re, os, glob, random, warnings
warnings.filterwarnings('ignore')
from fractions import Fraction
from scipy.io import wavfile
from scipy.signal import resample_poly, fftconvolve, sosfilt
from engine import eq, hpf, lpf, peak, shelf, comp, make_ir, master, mtof, wav_write
SR = 44100
V = '/tmp/smp/vsco/'; S = '/tmp/smp/sso/Sonatina Symphonic Orchestra/Samples/'
CACHE = '/tmp/smp/cache/'; os.makedirs(CACHE, exist_ok=True)
NT = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def note_of(s):
    m = re.search(r'(?<![A-Za-z])([A-Ga-g])(#|b|s)?(-?\d)(?![\d])', s)
    if not m: return None
    n = NT[m.group(1).upper()] + (1 if m.group(2) in ('#', 's') else -1 if m.group(2) == 'b' else 0)
    return 12 * (int(m.group(3)) + 1) + n
def load(path):
    key = CACHE + re.sub(r'[^A-Za-z0-9]', '_', path[-120:]) + '.npy'
    if os.path.exists(key): return np.load(key)
    try: sr, x = wavfile.read(path)
    except Exception:
        import subprocess; tmp = '/tmp/smp/_conv.wav'; subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', path, tmp], check=True); sr, x = wavfile.read(tmp)
    if x.dtype == np.int16: x = x.astype(np.float32) / 32768
    elif x.dtype == np.int32: x = x.astype(np.float32) / 2147483648
    else: x = x.astype(np.float32)
    x = x.T if x.ndim == 2 else np.stack([x, x])
    if x.shape[0] > 2: x = x[:2]
    if sr != SR: f = Fraction(SR, sr).limit_denominator(2000); x = resample_poly(x, f.numerator, f.denominator, axis=1).astype(np.float32)
    # trim leading silence (keep 3 ms)
    a = np.abs(x).max(0); thr = a.max() * 0.004; i = int(np.argmax(a > thr)); x = x[:, max(0, i - int(0.003 * SR)):]
    np.save(key, x); return x

class Inst:
    """kind: sus (crossfade-looped when held), short (one-shot), perc (unpitched one-shot)"""
    def __init__(self, files, parse, kind='sus', gain=1.0, rel=0.35, lo=None, hi=None, tune=0):
        self.s = []
        for f in files:
            r = parse(os.path.basename(f), f)
            if r: n, v, rr = r; self.s.append({'n': n + tune if n is not None else None, 'v': v, 'rr': rr, 'f': f})
        assert self.s, 'no samples for instrument'
        self.kind, self.gain, self.rel = kind, gain, rel; self.rrc = 0; self.pc = {}
        self.vs = sorted(set(x['v'] for x in self.s))
    def pick(self, note, vel):
        # nearest velocity layer, then nearest pitch, alternate round robins
        lay = min(self.vs, key=lambda v: abs(v - vel)); c = [x for x in self.s if x['v'] == lay]
        if note is not None and c[0]['n'] is not None:
            # prefer sampling from below (pitching up a little) within 4 semitones
            best = min(abs(x['n'] - note) + (0.3 if x['n'] > note else 0) for x in c); c = [x for x in c if abs(abs(x['n'] - note) + (0.3 if x['n'] > note else 0) - best) < 1e-6]
        self.rrc += 1; return c[self.rrc % len(c)], lay
    def data(self, smp, note):
        d = 0 if note is None or smp['n'] is None else note - smp['n']; k = (smp['f'], d)
        if k not in self.pc:
            x = load(smp['f'])
            if d:
                f = Fraction(2 ** (-d / 12)).limit_denominator(400); x = resample_poly(x, f.numerator, f.denominator, axis=1).astype(np.float32)
            self.pc[k] = x
        return self.pc[k]

def looped(x, need):
    n = x.shape[1]
    if n >= need: return x[:, :need]
    a, b = int(n * 0.38), int(n * 0.9); seg = x[:, a:b]; xf = int(min(0.3 * SR, seg.shape[1] * 0.3))
    w = np.sqrt(np.linspace(0, 1, xf)).astype(np.float32); wi = np.sqrt(np.linspace(1, 0, xf)).astype(np.float32)
    out = [x[:, :b - xf]]; tail = x[:, b - xf:b]; tot = b - xf
    while tot < need:
        out.append(tail * wi + seg[:, :xf] * w); out.append(seg[:, xf:-xf]); tail = seg[:, -xf:]; tot += seg.shape[1] - xf
    return np.concatenate(out, axis=1)[:, :need]

class Bus:
    def __init__(self, n, pan=0.0, width=1.0, verb=0.25, eqs=(), dist=0.0):
        self.x = np.zeros((2, n), np.float32); self.pan, self.width, self.verb, self.eqs, self.dist = pan, width, verb, eqs, dist

class Score:
    def __init__(self, bpm, bars, beats=4, unit=4, tail=7.0, seed=1):
        self.bpm, self.bars, self.beats, self.unit = bpm, bars, beats, unit
        self.beat = 60.0 / bpm * (4 / unit); self.bar = self.beat * beats
        self.LEN = self.bar * bars; self.n = int((self.LEN + tail) * SR); self.buses = {}; self.rng = random.Random(seed)
    def bus(self, name, **kw):
        if name not in self.buses: self.buses[name] = Bus(self.n, **kw)
        return self.buses[name]
    def t(self, bar, beat=0.0): return (bar - 1) * self.bar + beat * self.beat
    def note(self, inst, bus, t, dur, note, vel=0.7, g=1.0, swell=None, att=0.0, rel=None, hum=0.008, off=0.0):
        """t, dur in seconds. vel 0..1 picks the layer and loudness. swell=(g0, g1) gain ramp across the note."""
        t = max(0.0, t - getattr(inst, 'pre', 0.0) + self.rng.uniform(-hum, hum))
        vel = min(1.0, max(0.02, vel * self.rng.uniform(0.95, 1.05)))
        smp, lay = inst.pick(note, vel); x = inst.data(smp, note)
        if off: x = x[:, int(off * SR):]
        rel = inst.rel if rel is None else rel
        if inst.kind == 'sus': need = int((dur + rel) * SR); y = looped(x, need).copy(); ln = int(dur * SR)
        else:
            ln = int(dur * SR); cut = min(x.shape[1], ln + int(rel * SR)) if inst.kind == 'short' else x.shape[1]; y = x[:, :max(1, cut)].copy()
        m = y.shape[1]; env = np.ones(m, np.float32)
        if inst.kind != 'perc' and ln < m: r = m - ln; env[ln:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
        if att > 0: k = min(m, int(att * SR)); env[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) ** 2
        if swell: s0, s1 = swell; k = min(m, max(1, ln)); env[:k] *= np.linspace(s0, s1, k); env[k:] *= s1
        # loudness follows velocity within the chosen layer
        amp = inst.gain * g * vel ** 1.7 / lay ** 0.55
        b = self.buses[bus]; i = int(t * SR); j = min(b.x.shape[1], i + m)
        if j > i: b.x[:, i:j] += y[:, :j - i] * env[:j - i] * amp
    def render(self, path, lufs=-15.0, hall=None, master_eq=(), dry=False):
        mix = np.zeros((2, self.n), np.float32); send = np.zeros((2, self.n), np.float32)
        for b in self.buses.values():
            x = b.x
            if b.eqs: x = eq(x, *b.eqs)
            mid = (x[0] + x[1]) / 2; side = (x[0] - x[1]) / 2 * b.width; l, r = mid + side, mid - side
            pl, pr = np.sqrt(0.5 * (1 - b.pan)) * 1.414, np.sqrt(0.5 * (1 + b.pan)) * 1.414
            x = np.stack([l * pl, r * pr])
            if b.dist: x = eq(x, lpf(9000 - 4000 * b.dist, 0.6))
            mix += x * (1 - b.verb * 0.35); send += x * b.verb
        ir = hall if hall is not None else make_ir(3.6, 3.0, 0.024, 6000, True, 7)
        wet = np.stack([fftconvolve(send[0], ir[0])[:self.n], fftconvolve(send[1], ir[1])[:self.n]])
        mix = mix + wet * 1.6
        if master_eq: mix = eq(mix, *master_eq)
        Ls = int(round(self.LEN * SR)); out = mix[:, :Ls].copy(); tl = mix[:, Ls:]; out[:, :tl.shape[1]] += tl[:, :Ls]
        if dry: return out
        return master(out, path, lufs=lufs, auto=False, circular=True, q=2), out

def oneshot(sc, path, lufs=-14.0):
    """stingers: no loop folding"""
    mix = np.zeros((2, sc.n), np.float32); send = np.zeros((2, sc.n), np.float32)
    for b in sc.buses.values():
        x = eq(b.x, *b.eqs) if b.eqs else b.x
        mid = (x[0] + x[1]) / 2; side = (x[0] - x[1]) / 2 * b.width; pl, pr = np.sqrt(0.5 * (1 - b.pan)) * 1.414, np.sqrt(0.5 * (1 + b.pan)) * 1.414
        x = np.stack([(mid + side) * pl, (mid - side) * pr]); mix += x * (1 - b.verb * 0.35); send += x * b.verb
    ir = make_ir(3.6, 3.0, 0.024, 6000, True, 7)
    mix = mix + np.stack([fftconvolve(send[0], ir[0])[:sc.n], fftconvolve(send[1], ir[1])[:sc.n]]) * 1.6
    # trim the silent end, short fade
    a = np.abs(mix).max(0); e = len(a) - int(np.argmax(a[::-1] > a.max() * 0.002)); mix = mix[:, :min(sc.n, e + int(0.2 * SR))]
    f = int(0.25 * SR); mix[:, -f:] *= np.linspace(1, 0, f)
    return master(mix, path, lufs=lufs, auto=False, circular=False, q=2)

# ---------- instrument library ----------
def P_vsco(name, f):
    n = note_of(name); m = re.search(r'_v(\d)', name); r = re.search(r'rr(\d)|_(\d)\.wav', name)
    if n is None: return None
    return n, (int(m.group(1)) if m else 2), (r.group(1) or r.group(2)) if r else '1'
def norm_layers(inst):
    vs = sorted(set(x['v'] for x in inst.s)); mp = {v: (i + 1) / len(vs) for i, v in enumerate(vs)}
    for x in inst.s: x['v'] = mp[x['v']]
    inst.vs = sorted(set(mp.values())); return inst
DYN = {'ppp': 1, 'pp': 2, 'p': 3, 'mp': 4, 'mf': 5, 'f': 6, 'ff': 7, 'fff': 8}
def P_dyn(name, f):
    m = re.search(r'_(ppp|pp|p|mp|mf|f|ff|fff)(?:_|\.)', name); r = re.search(r'_(\d)\.wav', name)
    return None, (DYN[m.group(1)] if m else 5), r.group(1) if r else '1'
def g(p): return sorted(glob.glob(p))
LIB = {}
TIMP = {1: 41, 2: 42, 3: 44, 4: 47, 5: 49}
def lib():
    if LIB: return LIB
    L = LIB; T = 12
    def VS(name, path, kind, gain, rel, tune=T): L[name] = norm_layers(Inst(g(V + path), P_vsco, kind, gain, rel, tune=tune))
    VS('vln', 'Strings/Violin Section/susVib/*.wav', 'sus', 1.0, 0.45); VS('vln_spic', 'Strings/Violin Section/Spic/*.wav', 'short', 0.9, 0.12)
    VS('vln_trem', 'Strings/Violin Section/Trem/*.wav', 'sus', 0.8, 0.4); VS('vln_pizz', 'Strings/Violin Section/Pizz/*.wav', 'short', 0.9, 0.25)
    VS('vla', 'Strings/Viola Section/susvib/*.wav', 'sus', 1.0, 0.45, 0); VS('vla_spic', 'Strings/Viola Section/spic/*.wav', 'short', 0.9, 0.12)
    VS('vla_trem', 'Strings/Viola Section/trem/*.wav', 'sus', 0.8, 0.4)
    VS('vc', 'Strings/Cello Section/susvib/*.wav', 'sus', 1.0, 0.5); VS('vc_spic', 'Strings/Cello Section/spic/*.wav', 'short', 1.0, 0.14)
    VS('vc_trem', 'Strings/Cello Section/trem/*.wav', 'sus', 0.8, 0.4); VS('vc_pizz', 'Strings/Cello Section/pizzT/*.wav', 'short', 1.0, 0.35)
    VS('solo_vln', 'Strings/Solo Violin/Arco Vib/*.wav', 'sus', 0.8, 0.35)
    L['harp'] = norm_layers(Inst(g(V + 'Strings/Harp/*.wav'), lambda n, f: (note_of(n), 1, '1'), 'short', 0.9, 1.2))
    VS('hn', 'Brass/F Horn/sus/*.wav', 'sus', 1.0, 0.35); VS('hn_stac', 'Brass/F Horn/stac/*.wav', 'short', 1.0, 0.25)
    VS('tpt', 'Brass/Trumpet/sus/*.wav', 'sus', 0.9, 0.3); VS('tpt_stac', 'Brass/Trumpet/stac/*.wav', 'short', 0.9, 0.25)
    VS('tbn', 'Brass/Tenor Trombone/sus/*.wav', 'sus', 1.0, 0.3); VS('tbn_stac', 'Brass/Tenor Trombone/stac/*.wav', 'short', 1.0, 0.25)
    VS('tba', 'Brass/Tuba/sus/*.wav', 'sus', 1.0, 0.35)
    VS('ob', 'Woodwinds/Oboe/Vib/*.wav', 'sus', 0.9, 0.25); VS('fl', 'Woodwinds/Flute/susvib/*.wav', 'sus', 0.9, 0.3)
    VS('bsn', 'Woodwinds/Bassoon/sus/*.wav', 'sus', 0.9, 0.3); VS('cl', 'Woodwinds/Clarinet/susLong/*.wav', 'sus', 0.9, 0.3, 0)
    VS('cbs', 'Strings/Solo Contrabass/SusVib/*.wav', 'sus', 1.0, 0.5)
    sso = lambda n, f: (note_of(n.split('-')[-1].replace('-PB', '')), 1, '1')
    L['cb'] = norm_layers(Inst(g(S + 'Basses/basses-sus-*.wav'), sso, 'sus', 1.1, 0.5))
    L['cb_spic'] = norm_layers(Inst(g(S + 'Basses/basses-stc-*.wav'), lambda n, f: (note_of(n.split('-')[-1]), 1, n.split('-')[2]), 'short', 1.1, 0.15))
    L['cb_pizz'] = norm_layers(Inst(g(S + 'Basses/basses-piz-*.wav'), lambda n, f: (note_of(n.split('-')[-1]), 1, n.split('-')[2]), 'short', 1.1, 0.4))
    L['cb_trem'] = norm_layers(Inst(g(S + 'Basses/basses-trm-*'), lambda n, f: (note_of(n.split('-')[-1].split('.')[0]), 1, '1'), 'sus', 1.0, 0.4))
    L['hns'] = norm_layers(Inst(g(S + 'Horns/horns-sus-*.wav'), lambda n, f: (note_of(n.split('-')[3]), 2 if '-ff-' in n else 1, '1'), 'sus', 1.0, 0.4))
    L['hns_stac'] = norm_layers(Inst(g(S + 'Horns/horns-stc-*.wav'), lambda n, f: (note_of(n.split('-')[-1]), 1, n.split('-')[2]), 'short', 1.0, 0.25))
    L['tbns'] = norm_layers(Inst(g(S + 'Trombones/trombones-sus-*.wav'), lambda n, f: (note_of(n.split('-')[-1]), 1, '1'), 'sus', 1.0, 0.35))
    L['tbns_stac'] = norm_layers(Inst(g(S + 'Trombones/trombones-stc-*.wav'), lambda n, f: (note_of(n.split('-')[-1]), 1, n.split('-')[2]), 'short', 1.0, 0.25))
    L['chf'] = norm_layers(Inst(g(S + 'Chorus/chorus-female-*.wav'), sso, 'sus', 0.9, 0.8))
    L['chm'] = norm_layers(Inst(g(S + 'Chorus/chorus-male-*.wav'), sso, 'sus', 0.9, 0.8))
    P_ = S + 'Percussion/'
    L['timp'] = norm_layers(Inst(g(P_ + 'timpani-[fp]-*.wav'), lambda n, f: (note_of(n.split('-')[-1]) + 12, 2 if '-f-' in n else 1, n.split('-')[2]), 'short', 1.1, 2.5))
    L['timp_roll'] = norm_layers(Inst([x for x in g(P_ + 'timpani-roll-*.wav') if 'crsc' not in x], lambda n, f: (note_of(n.split('-')[-1]) + 12, 1, '1'), 'sus', 0.9, 0.8))
    L['timp_cresc'] = norm_layers(Inst(g(P_ + 'timpani-roll-crsc-*.wav'), lambda n, f: (note_of(n.split('-')[-1]) + 12, 1, '1'), 'short', 0.9, 1.0))
    L['fingcym'] = Inst(g(P_ + 'finger_cymbal-*.wav'), lambda n, f: (None, 1, n), 'perc', 0.5); norm_layers(L['fingcym'])
    L['tamtam'] = Inst(g(P_ + 'tamtam-*.wav'), lambda n, f: (None, 1, n), 'perc', 0.7); norm_layers(L['tamtam'])
    L['cymroll'] = Inst(g(P_ + 'cymbal_roll-a-*.wav'), lambda n, f: (None, {'p': 1, 'mf': 2, 'f': 3}[n.split('-')[-1].split('.')[0]], '1'), 'perc', 0.6); norm_layers(L['cymroll'])
    E = V + 'VSCO 1 Percussion/drums/other/ethnic/'
    L['war'] = Inst(g(E + 'giant/hand/EthnicLargeHand_hit_*.wav'), P_dyn, 'perc', 1.0); norm_layers(L['war'])
    L['warm'] = Inst(g(E + 'giant/mallet/*.wav'), P_dyn, 'perc', 1.0); norm_layers(L['warm'])
    L['frame'] = Inst(g(E + 'congo/open/*.wav'), lambda n, f: (0 if 'High' in n else -1, DYN[re.search(r'_(pp|mp|f)_', n).group(1)], n[-5]), 'perc', 0.8); norm_layers(L['frame'])
    L['framem'] = Inst(g(E + 'congo/muted/*.wav'), lambda n, f: (0 if 'High' in n else -1, DYN[re.search(r'_(pp|mp|f)_', n).group(1)], '1'), 'perc', 0.8); norm_layers(L['framem'])
    L['tenor'] = Inst(g(V + 'VSCO 1 Percussion/drums/tenor/tenor_lower/*.wav'), P_dyn, 'perc', 0.9); norm_layers(L['tenor'])
    L['bd'] = Inst(g(V + 'Percussion/BDrumNewhit_*.wav'), lambda n, f: (None, int(re.search(r'_v(\d)', n).group(1)), re.search(r'rr(\d)', n).group(1)), 'perc', 1.0); norm_layers(L['bd'])
    L['crash'] = Inst(g(V + 'Percussion/cymbal-crash1_*.wav'), lambda n, f: (None, DYN[n.split('_')[1]], n[-5]), 'perc', 0.6); norm_layers(L['crash'])
    L['swell'] = Inst(g(V + 'Percussion/susCymb1-cresc-*.wav'), lambda n, f: (None, 1, n), 'perc', 0.5)
    L['gong'] = Inst(g(V + 'Percussion/gongHit_*.wav'), lambda n, f: (None, DYN[n.split('_')[1].split('.')[0]], '1'), 'perc', 0.7); norm_layers(L['gong'])
    L['tamb'] = Inst(g(V + 'Percussion/Tamb1-Hit_*.wav'), lambda n, f: (None, int(re.search(r'_v(\d)', n).group(1)), re.search(r'rr(\d)', n).group(1)), 'perc', 0.5); norm_layers(L['tamb'])
    for k in ('vln', 'vla', 'vc', 'cb', 'cbs', 'vln_trem', 'vla_trem', 'vc_trem', 'solo_vln'): L[k].pre = 0.06
    for k in ('hn', 'hns', 'tpt', 'tbn', 'tbns', 'tba', 'ob', 'fl', 'bsn', 'cl'): L[k].pre = 0.03
    for k in ('chf', 'chm'): L[k].pre = 0.09
    # calibrate: each instrument's loudest layer, mid note, to a common level; balance is then written in the score
    for k, ins in L.items():
        top = [x for x in ins.s if x['v'] == max(ins.vs)]
        if top[0]['n'] is not None: top.sort(key=lambda x: x['n'])
        x = load(top[len(top) // 2]['f'])
        if k in ('timp_cresc', 'swell'): ins.gain *= 0.5 / max(np.abs(x).max(), 1e-4)
        elif ins.kind == 'sus': r = np.sqrt(np.mean(x[:, int(0.15 * SR):int(1.2 * SR)] ** 2)); ins.gain *= 0.12 / max(r, 1e-4)
        elif ins.kind == 'short': r = np.sqrt(np.mean(x[:, :int(0.25 * SR)] ** 2)); ins.gain *= 0.12 / max(r, 1e-4)
        else: ins.gain *= 0.5 / max(np.abs(x).max(), 1e-4)
    return L
