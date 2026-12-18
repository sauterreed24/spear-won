# Composition helpers for the orchestral score
import numpy as np
from orch import Score, lib, note_of, SR, oneshot
from engine import hpf, lpf, peak, shelf
VEL = {'ppp': 0.14, 'pp': 0.22, 'p': 0.34, 'mp': 0.48, 'mf': 0.62, 'f': 0.78, 'ff': 0.92, 'fff': 1.0}
def N(x): return note_of(x) if isinstance(x, str) else x
BUSES = {
    'vln': dict(pan=-0.42, width=0.65, verb=0.3), 'vln2': dict(pan=-0.15, width=0.55, verb=0.3), 'vla': dict(pan=0.12, width=0.5, verb=0.3),
    'vc': dict(pan=0.32, width=0.5, verb=0.3), 'cb': dict(pan=0.48, width=0.4, verb=0.28, eqs=(hpf(30),)),
    'hn': dict(pan=-0.22, width=0.7, verb=0.45, dist=0.3), 'tpt': dict(pan=0.12, width=0.45, verb=0.4, dist=0.15), 'tbn': dict(pan=0.32, width=0.5, verb=0.45, dist=0.3),
    'tba': dict(pan=0.38, width=0.3, verb=0.4, dist=0.3), 'ww': dict(pan=0.0, width=0.35, verb=0.38, dist=0.1), 'solo': dict(pan=-0.05, width=0.3, verb=0.42),
    'harp': dict(pan=-0.36, width=0.6, verb=0.36), 'lyre': dict(pan=0.2, width=0.5, verb=0.32), 'choir': dict(pan=0.0, width=1.0, verb=0.55, dist=0.25),
    'drums': dict(pan=0.0, width=0.9, verb=0.26, eqs=(hpf(32),)), 'hand': dict(pan=0.18, width=0.6, verb=0.25), 'timp': dict(pan=-0.12, width=0.55, verb=0.4, dist=0.3),
    'cym': dict(pan=0.1, width=1.0, verb=0.32),
}
class W(Score):
    def __init__(self, *a, **k):
        super().__init__(*a, **k); self.L = lib()
        for name, kw in BUSES.items(): self.bus(name, **kw)
    def x(self, inst, bus, bar, beat, beats, notes, vel, g=1.0, swell=None, att=0.0, rel=None, off=0.0):
        if notes is None or isinstance(notes, (str, int)): notes = [notes]
        for n in notes: self.note(self.L[inst], bus, self.t(bar, beat), beats * self.beat, N(n), vel, g, swell, att, rel, off=off)
    def line(self, inst, bus, bar, seq, vel, g=1.0, leg=0.08, att=0.03, beat0=0.0, rel=None):
        b = beat0
        for it in seq:
            n, d = it[0], it[1]; v = it[2] if len(it) > 2 else vel
            if n is not None:
                for nn in (n if isinstance(n, (list, tuple)) else [n]): self.note(self.L[inst], bus, self.t(bar, b), d * self.beat + leg, N(nn), v, g, att=att, rel=rel)
            b += d
    def pat(self, inst, bus, bar, nbars, pat, note=None, vel=0.7, g=1.0, step=0.25, acc=1.22, dur=None, hum=0.006):
        for k in range(nbars):
            for i, c in enumerate(pat):
                if c in '. ': continue
                v = vel * (acc if c == 'X' else 0.55 if c == 'o' else 1.0)
                nn = note(k, i) if callable(note) else note
                if isinstance(nn, (list, tuple)):
                    for q in nn: self.note(self.L[inst], bus, self.t(bar + k, i * step), (dur or step) * self.beat, N(q), min(1, v), g, hum=hum)
                else: self.note(self.L[inst], bus, self.t(bar + k, i * step), (dur or step) * self.beat, N(nn), min(1, v), g, hum=hum)
    def lyre(self, bar, beat, notes, vel=0.6, g=1.0, strum=0.035, ring=2.2):
        # kithara / lyre: plucked gut strings (Karplus-Strong), strummed upward
        from engine import Strings
        if not hasattr(self, '_ly'): self._ly = Strings()
        for i, n in enumerate(notes if isinstance(notes, (list, tuple)) else [notes]):
            self._ly.add(self.t(bar, beat) + i * strum, ring, N(n), vel=vel * g, bright=0.3, pick=0.2)
    def finish_lyre(self, g=0.8):
        if hasattr(self, '_ly'):
            y = self._ly.render(self.n / SR, seed=5, jitter=0.004)[:self.n]
            from engine import eq
            y = eq(y, hpf(140), peak(1800, 2, 1.0), lpf(4800)); self.buses['lyre'].x[0, :len(y)] += y * g; self.buses['lyre'].x[1, :len(y)] += y * g
