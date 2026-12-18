import numpy as np, random
from engine import *
DRUM = dict(K=36, S=38, s=37, H=42, O=46, P=44, C=49, c=57, R=51, B=53, T1=50, T2=48, T3=45, T4=43, F=41, X=39, Ch=52, Sp=55)
def PC(root, oct_=True, fifth=True): return [root] + ([root + 7] if fifth else []) + ([root + 12] if oct_ else [])
class Song:
    def __init__(self, bpm, bars, beats=4, sub=4, swing=0.0, kit=8, seed=1, pre=0.0):
        self.bpm, self.bars, self.beats, self.sub, self.swing, self.pre = bpm, bars, beats, sub, swing, pre
        self.spb = 60.0 / bpm; self.total = pre + bars * beats * self.spb + 6.0
        self.rhyL, self.rhyR, self.lead, self.lead2, self.clean, self.slide, self.bassE = Strings(), Strings(), Strings(), Strings(), Strings(), Strings(), Strings()
        self.drums = Sampler(128, kit, self.total, 1.0); self.bass = Sampler(0, 34, self.total, 1.0)
        self.extra = {}; self.rnd = random.Random(seed)
    def t(self, bar, step=0.0):
        """time of a 16th-step (or 8th-triplet if sub==3) inside a bar, with swing on off-steps"""
        st = step; frac = st - int(st); i = int(st)
        sw = self.swing * self.spb / self.sub * 0.5 if (i % 2 == 1) else 0.0
        return self.pre + (bar * self.beats + (i + frac) / self.sub) * self.spb + sw
    def d(self, steps): return steps * self.spb / self.sub
    def inst(self, name, bank, prog, gain=1.0):
        if name not in self.extra: self.extra[name] = Sampler(bank, prog, self.total, gain)
        return self.extra[name]
    # --- rhythm guitar: chord hits on both double-tracked guitars ---
    def chord(self, bar, step, length, notes, vel=0.85, mute=0, bright=0.65, gap=0.92, to=None, glide=0.0, both=True, strum=0.006):
        t0 = self.t(bar, step); du = self.d(length) * gap
        for side, g in ((self.rhyL, 0), (self.rhyR, 1)):
            if not both and g: continue
            for k, m in enumerate(notes):
                g_t = t0 + k * strum * (1 if g == 0 else 0.8) + self.rnd.uniform(-0.004, 0.004)
                side.add(g_t, du, m, vel * self.rnd.uniform(0.92, 1.0), mute, bright, (m + to) if to is not None else None, glide)
    def riff(self, bar, pattern, root_bass=True, bass_oct=-12, vel=0.85):
        """pattern: list of (step, length, notes, flags) flags: 'm' palm mute, 'a' accent, 's<n>' slide by n semis"""
        for st, ln, notes, fl in pattern:
            if notes is None: continue
            mute = 1 if 'm' in fl else 0; v = vel * (1.12 if 'a' in fl else 1.0) * (0.85 if mute else 1)
            to = None; gl = 0.0
            if 's' in fl:
                k = fl.index('s'); n = fl[k + 1:].split(',')[0]; to = int(n); gl = self.d(ln) * 0.6
            self.chord(bar, st, ln, notes, v, mute, 0.7 if 'a' in fl else 0.62, 0.9 if mute else 0.95, to, gl)
            if root_bass: self.bassnote(bar, st, ln, notes[0] + bass_oct + 12, 96 if mute else 108, to=to)
    def bassnote(self, bar, step, length, m, vel=105, to=None):
        t0 = self.t(bar, step); du = self.d(length) * 0.92
        self.bass.hit(t0, m, vel, du, pan=0.0, sustain=True)
        self.bassE.add(t0, du, m, 0.7, 0, 0.35, m + to if to is not None else None, self.d(length) * 0.6 if to else 0.0)
    def drum(self, bar, lines, vel=None):
        """lines: dict name -> 16-char string; '.' rest, 'x' hit, 'X' accent, 'g' ghost"""
        for name, pat in lines.items():
            key = DRUM[name]; n = len(pat)
            for i, ch in enumerate(pat):
                if ch == '.': continue
                v = {'x': 100, 'X': 124, 'g': 52, 'o': 78}.get(ch, 100)
                if vel: v = min(127, int(v * vel))
                step = i * (self.beats * self.sub) / n
                tt = self.t(bar, step) + self.rnd.uniform(-0.003, 0.003) + (0.004 if name in ('S',) else 0)
                self.drums.hit(tt, key, int(v * self.rnd.uniform(0.9, 1.0)))
    def fill(self, bar, beats_from=2, kind='toms', vel=1.0):
        n = int((self.beats - beats_from) * self.sub); seq = ['S', 'S', 'T1', 'T1', 'T2', 'T2', 'T3', 'T4'] if kind == 'toms' else ['S'] * 8
        for i in range(n):
            nm = seq[int(i / n * len(seq))]; self.drums.hit(self.t(bar, beats_from * self.sub + i), DRUM[nm], int((90 + 30 * i / n) * vel))
    def lead_note(self, bar, step, length, m, vel=0.8, to=None, glide=0.0, vib=0.35, vibr=5.6, vibdel=0.18, mute=2, track=None):
        (track or self.lead).add(self.t(bar, step), self.d(length), m, vel, mute, 0.75, to, glide, vib, vibr, vibdel, 0.2)
    def phrase(self, bar, notes, track=None, vel=0.8):
        """notes: list of (step_from_bar_start, length, midi, extra) ; extra: dict(bend=semis, vib=depth)"""
        for st, ln, m, ex in notes:
            b = bar + int(st // (self.beats * self.sub)); s = st % (self.beats * self.sub)
            bend = ex.get('bend'); gl = ex.get('glide', self.d(ln) * 0.35) if bend else 0.0
            self.lead_note(b, s, ln, m, ex.get('vel', vel), (m + bend) if bend else None, gl, ex.get('vib', 0.3 if ln >= 4 else 0.0), track=track)
    # --- render everything to a stereo mix ---
    def render(self, mix=None, rhythm_gain=38, lead_gain=60, verb=0.12, bass_mode='mix', drums_room=0.14, lead_delay=0.0, extras_verb=0.25):
        mix = mix or {}; T = self.total; out = np.zeros((2, int(T * SR) + 1))
        def put(x, g=1.0):
            n = min(out.shape[1], x.shape[1]); out[:, :n] += x[:, :n] * g
        if self.rhyL.notes:
            gL = amp(self.rhyL.render(T, 11, 0.003), gain=rhythm_gain); gR = amp(self.rhyR.render(T, 23, 0.003), gain=rhythm_gain * 0.95, pres=3.0, mid=(700, 1.5))
            gtr = np.stack([gL * 0.95 + gR * 0.12, gR * 0.95 + gL * 0.12]); put(gtr + reverb(gtr, 'room') * 0.12, mix.get('rhythm', 1.0))
        if self.clean.notes:
            c = clean_amp(self.clean.render(T, 31, 0.002), drive=mix.get('clean_drive', 2.5)); cs = pan(c, -0.25); put(cs + reverb(cs, 'plate') * 0.35, mix.get('clean', 0.8))
        if self.slide.notes:
            s = amp(self.slide.render(T, 37), gain=14, pres=2.0, cab_lp=4800, level=0.5); ss = pan(s, 0.3); ss = delay(ss, 60 / self.bpm * 0.75, 0.35, 0.2); put(ss + reverb(ss, 'hall') * 0.4, mix.get('slide', 0.8))
        if self.lead.notes:
            l = amp(self.lead.render(T, 41), gain=lead_gain, pres=4.5, mid=(900, 4.0), level=0.32); ls = pan(l, 0.08)
            if lead_delay: ls = delay(ls, lead_delay, 0.35, 0.22)
            put(ls + reverb(ls, 'hall') * 0.28, mix.get('lead', 0.9))
        if self.lead2.notes:
            l = amp(self.lead2.render(T, 43), gain=lead_gain, pres=4.0, mid=(850, 3.5), level=0.3); ls = pan(l, -0.35)
            put(ls + reverb(ls, 'hall') * 0.28, mix.get('lead2', 0.75))
        if self.bassE.notes or np.any(self.bass.L):
            b = self.bass.stereo()[0]
            be = self.bassE.render(T, 51) if self.bassE.notes else np.zeros_like(b)
            n = min(len(b), len(be)); bb = b[:n] * 1.0 + eq(np.tanh(be[:n] * 3.0), lpf(2200), hpf(40)) * 0.28
            bb = eq(np.tanh(bb * 1.6) / 1.2, hpf(38), peak(80, 2.0, 0.9), peak(700, 1.5, 1.0), lpf(5000))
            bb = comp(bb, -16, 4, 0.003, 0.1); put(pan(bb, 0) * 0.9, mix.get('bass', 1.0))
        d = self.drums.stereo(); d = eq(d, hpf(30), peak(60, 2.0, 1.0), peak(400, -2.5, 0.9), peak(4500, 2.0, 0.8), shelf(10000, 1.5, hi=True))
        dc = comp(d, -20, 4, 0.002, 0.08) * 1.7  # parallel crush
        dd = d * 0.8 + dc * 0.45; put(dd + reverb(dd, 'room') * drums_room, mix.get('drums', 1.0))
        for nm, s in self.extra.items():
            x = s.stereo(); put(x + reverb(x, 'hall') * extras_verb, mix.get(nm, 0.7))
        return out
    def loop_mix(self, body_bars, out):
        """cut one loop of body_bars from a render whose arrangement repeated the body twice (start at body 2)"""
        a = int(self.t(body_bars) * SR); b = int(self.t(body_bars * 2) * SR); L = out[:, a:b].copy()
        k = int(0.04 * SR); w = np.linspace(0, np.pi / 2, k); fo, fi = np.cos(w), np.sin(w)
        L[:, -k:] = L[:, -k:] * fo + out[:, a - k:a] * fi   # end blends into what originally led into the start
        return L
