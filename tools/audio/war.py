"""The sounds of War for Sicily: the herald's horn, ships running in under oars, canvas pulled off a square full of
goods, the mules, a spear going into sand, and the pen and the seal at the table. Built with the tools of king.py and
the horn that is already in sfx/.

Run: python tools/audio/war.py [name ...]
"""
import os, sys
import numpy as np
import king as K
from king import N, T, add, band, curve, ease, modes, pitched, puff, rec, room, sound, thump, u, white

MINE = ["war_herald", "war_sails", "war_canvas", "war_mules", "war_spear", "war_pen", "war_seal"]

@sound(rate=32000, q=1, peak=-3, tail=0.7, head=0.01)
def war_herald():
    """one man with a horn at the edge of the camp: two short notes and a long one, a fourth higher"""
    d = 3.0; y = np.zeros(N(d))
    h = rec("horn"); h = h / np.abs(h).max()
    # the steady part of the recorded note, past its breath
    e = np.convolve(h ** 2, np.ones(N(0.1)) / N(0.1), "same")
    a = int(np.argmax(e > e.max() * 0.35))
    for at, k, long_ in ((0.0, 1.32, 0.3), (0.36, 1.32, 0.3), (0.74, 1.76, 1.5)):
        n = pitched(h[a:], k)[:N(long_)].copy()
        m = len(n); t = np.arange(m) / K.SR
        n *= np.minimum(1, t / 0.025) * np.minimum(1, (m / K.SR - t) / min(0.3, long_ * 0.4))
        add(y, n, at, 1.0 if long_ > 1 else 0.8)
    return room(band(y, 180, 5200), 1.4, 0.35, 200, 3200, 0.03)

@sound(rate=32000, q=1, peak=-4, tail=0.6, head=0.05)
def war_sails():
    """oars, a sail coming down, and the keel running up the beach"""
    d = 3.8; y = np.zeros(N(d))
    for s in (0.05, 0.85, 1.6):
        for i in range(12):
            o = s + K.rng.normal(0, 0.025); k = u(0.4, 1)
            add(y, puff(0.4, 240, 2300, 0.08, 0.015), o, 0.3 * k)
            add(y, modes(0.14, [u(150, 250), u(360, 540)], [0.035, 0.02], [1, 0.5]), o - 0.01, 0.16 * k)
        add(y, thump(115, 58, 0.4, 0.02, 0.1), s, 0.5)
    # canvas let go, flogging as it falls
    at = 1.15
    for i in range(9):
        add(y, puff(0.22, 150, 1500, 0.035, 0.006) + puff(0.22, 900, 4200, 0.02, 0.004) * 0.35, at, 0.5 * (1 - i * 0.07))
        at += u(0.08, 0.13)
    # shingle under a keel
    g = ease(d, (0, 0), (2.25, 0), (2.4, 1), (2.9, 0.7), (3.35, 0.1), (d, 0))
    grit = band(white(d), 350, 5200) * (0.55 + 0.45 * np.abs(band(white(d), 6, 40) * 14).clip(0, 1.6))
    y += grit / grit.std() * 0.13 * g + band(white(d), 40, 180) * g * 0.9
    add(y, thump(80, 36, 0.8, 0.05, 0.2), 2.34, 0.9)
    wash = band(white(d), 200, 1700) * ease(d, (0, 0.3), (0.6, 1), (2.3, 1), (2.7, 1.8), (d, 0.2))
    return np.tanh((y + wash * 0.1) * 1.1)

@sound(rate=32000, q=1, peak=-4, tail=0.25, head=0.004)
def war_canvas():
    """two men take a corner each and pull it off"""
    d = 1.5; y = np.zeros(N(d))
    for i in range(4): add(y, puff(0.1, 500, 3000, 0.014) + modes(0.1, [u(220, 340)], [0.02], [0.5]), 0.02 + i * u(0.05, 0.07), 0.35)     # the lashings
    drag = band(white(d), 260, 3400) * ease(d, (0, 0), (0.26, 0.05), (0.5, 0.75), (0.82, 1), (0.98, 0.25), (d, 0))
    y += drag / np.abs(drag).max() * 0.6
    at = 0.52
    for i in range(6):                       # it cracks as the air gets under it
        add(y, puff(0.25, 110, 1300, 0.04, 0.004) + puff(0.25, 1100, 5000, 0.014, 0.002) * 0.45, at, 0.55 + 0.1 * i if i < 4 else 0.5)
        at += u(0.06, 0.1)
    add(y, puff(0.4, 90, 700, 0.09, 0.02), 1.06, 0.8)       # and drops in a heap
    return room(np.tanh(y * 1.2), 0.5, 0.2, 200, 3600)

@sound(rate=32000, q=1, peak=-6, tail=0.4)
def war_mules():
    """a string of them on a stony road: small hard feet, packs creaking, a bell on the first, and one that blows"""
    d = 3.0; y = np.zeros(N(d))
    for m in range(5):
        at = u(0, 0.25); step = u(0.24, 0.29); g = u(0.5, 1.0)
        while at < d - 0.25:
            f = u(620, 1050)
            add(y, modes(0.09, [f, f * 1.62, f * 2.5], [0.012, 0.008, 0.005], [1, 0.6, 0.35]) + puff(0.09, 250, 2600, 0.009) * 0.9, at + K.rng.normal(0, 0.014), g * u(0.25, 0.5))
            at += step
    for i in range(7):                       # wicker and leather
        L = u(0.12, 0.22); f = u(380, 560)
        add(y, band(np.sign(np.sin(2 * np.pi * np.cumsum(curve(L, (0, f), (L / 2, f * 1.18), (L, f * 0.95))) / K.SR)), 350, 2200) * np.sin(np.linspace(0, np.pi, N(L))) ** 2, 0.2 + i * 0.36 + u(0, 0.1), 0.05)
    for i in range(6): add(y, modes(0.5, [1780, 2930, 4310], [0.12, 0.07, 0.04], [1, 0.5, 0.25]), 0.12 + i * 0.46 + u(-0.03, 0.03), 0.09)
    L = 0.55                                 # blown out through loose lips
    blow = band(white(L), 180, 2400) * (0.35 + 0.65 * (np.sin(2 * np.pi * np.cumsum(curve(L, (0, 34), (L, 20))) / K.SR) > 0)) * ease(L, (0, 0), (0.05, 1), (0.25, 0.7), (L, 0))
    add(y, blow / np.abs(blow).max(), 1.55, 0.4)
    return np.tanh(room(y, 0.4, 0.15, 200, 3200) * 1.1)

@sound(rate=32000, q=2, peak=-2, tail=0.4, head=0.0008)
def war_spear():
    """into wet sand to the length of a forearm, and the shaft shaking after it"""
    d = 1.7; y = np.zeros(N(d))
    add(y, thump(140, 48, 0.5, 0.022, 0.09), 0, 1.0)
    add(y, puff(0.4, 700, 6500, 0.045, 0.001), 0, 0.75)
    add(y, puff(0.5, 200, 1500, 0.07, 0.004), 0.004, 0.7)
    for i in range(26): add(y, puff(0.05, 1500, 8000, 0.006), 0.05 + abs(K.rng.normal(0, 0.16)), u(0.02, 0.09))      # what it threw up, coming down
    t = T(1.5); wob = np.sin(2 * np.pi * 17 * t) * np.exp(-t / 0.3)
    add(y, (np.sin(2 * np.pi * 172 * t + 2.2 * wob) + 0.45 * np.sin(2 * np.pi * 431 * t + 3 * wob)) * np.exp(-t / 0.26) * np.minimum(1, t / 0.01), 0.012, 0.34)
    return room(np.tanh(y * 1.25), 0.6, 0.16, 150, 3000)

@sound(rate=32000, q=1, peak=-9, tail=0.12, head=0.01)
def war_pen():
    """a cut reed on papyrus: a name, and the line under it"""
    d = 1.7; y = np.zeros(N(d))
    at = 0.03
    for L in [u(0.06, 0.13) for _ in range(9)] + [0.42]:
        if at + L > d - 0.1: break
        s = band(white(L), 1300, 6200) * (0.6 + 0.4 * np.sin(2 * np.pi * u(55, 90) * T(L)))
        s = (s / np.abs(s).max() + band(white(L), 300, 900) * 0.5) * np.sin(np.linspace(0, np.pi, N(L))) ** 0.7
        add(y, s, at, u(0.5, 0.9))
        add(y, puff(0.03, 500, 3000, 0.004) + modes(0.03, [310], [0.008], [0.6]), at, 0.3)
        at += L + u(0.02, 0.055)
    return y

@sound(rate=32000, q=2, peak=-4, tail=0.2, head=0.001)
def war_seal():
    """wax dropped, and a ring pushed into it with the whole hand on a wooden table"""
    d = 1.1; y = np.zeros(N(d))
    for at in (0.02, 0.17): add(y, thump(260, 150, 0.1, 0.01, 0.016) + puff(0.1, 500, 2400, 0.007) * 0.5, at, 0.22)
    add(y, thump(150, 74, 0.5, 0.02, 0.07) + modes(0.5, [118, 236, 390], [0.07, 0.05, 0.035], [0.7, 1, 0.8]) * 0.9, 0.46, 0.8)
    add(y, puff(0.2, 250, 2400, 0.022), 0.46, 1.1)
    add(y, modes(0.3, [2350, 3710], [0.035, 0.02], [1, 0.5]), 0.468, 0.1)
    add(y, puff(0.25, 500, 2600, 0.05, 0.03), 0.6, 0.12)
    return room(np.tanh(y * 1.2), 0.4, 0.18, 120, 2600)

if __name__ == "__main__":
    for n in sys.argv[1:] or MINE:
        K.make(n)
        print(n, os.path.getsize(os.path.join(K.OUT, n + ".ogg")))
