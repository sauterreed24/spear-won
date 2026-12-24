"""The sounds of the set pieces: the boat's oars, the drill's silence and its shout, the wagon coming down the hill.
Built with the tools and the recorded bronze of king.py.

Run: python tools/audio/pieces.py [name ...]
"""
import os, sys
import numpy as np
import king as K
from king import N, T, add, band, curve, ease, flesh, modes, puff, rec, room, sound, squeeze, splinter, thump, u, warcry, white, pitched

MINE = ["boat_row", "drill_turn", "drill_shout", "wagon_roll", "wagon_hit"]

@sound(rate=32000, q=1, peak=-6, tail=0.5)
def boat_row():
    """four quick strokes of ten oars, the leathers creaking and the water going by"""
    d = 3.6; y = np.zeros(N(d))
    for s in (0.05, 0.85, 1.65, 2.45):
        for i in range(10):
            o = s + K.rng.normal(0, 0.022); k = u(0.4, 1)
            add(y, puff(0.4, 260, 2400, 0.075, 0.015), o, 0.32 * k)
            add(y, modes(0.14, [u(160, 260), u(380, 560)], [0.035, 0.02], [1, 0.5]), o - 0.01, 0.2 * k)
            add(y, puff(0.4, 900, 4800, 0.1, 0.06), s + 0.44 + K.rng.normal(0, 0.03), 0.07 * k)
        add(y, thump(120, 62, 0.4, 0.02, 0.09), s, 0.55)
    wash = band(white(d), 200, 1800) * ease(d, (0, 0.2), (0.6, 1), (2.8, 1), (d, 0)) * (0.7 + 0.3 * np.sin(2 * np.pi * T(d) / 0.8))
    return y + wash * 0.09

@sound(rate=32000, q=1, peak=-9, tail=0.25)
def drill_turn():
    """two hundred pikes going over together and not a word said: ash knocking on ash, leather, one stamp"""
    d = 0.9; y = np.zeros(N(d))
    for i in range(26):
        at = 0.06 + abs(K.rng.normal(0, 0.05)); f = u(500, 950)
        add(y, modes(0.12, [f, f * 1.7, f * 2.9], [0.03, 0.018, 0.01], [1, 0.6, 0.3]), at, u(0.05, 0.2))
        add(y, puff(0.2, 300, 1500, 0.05, 0.02), at, 0.06)
    for i in range(22): add(y, thump(110, 55, 0.2, 0.02, 0.045) + puff(0.2, 150, 1400, 0.02) * 0.6, 0.34 + K.rng.normal(0, 0.012), u(0.1, 0.25))
    add(y, puff(0.5, 400, 2500, 0.12, 0.1), 0.0, 0.22)
    return room(y, 0.5, 0.25, 150, 3000)

@sound(rate=32000, q=2, peak=-1.2, tail=0.6, head=0.0006)
def drill_shout():
    """the whole company at once, with every pike beaten on its shield"""
    d = 2.6; y = np.zeros(N(d))
    y += warcry(d, 0.0, 0.42, 1.35, men=46, rise=1.02, seed_low=112, alala=0.0, spread=0.03) * 1.0
    cl = [rec("clash1"), rec("clash2"), rec("clash3")]
    for at, g in ((0.03, 1.0), (0.5, 0.75), (0.97, 0.8)):
        for i in range(9):
            add(y, modes(0.3, [u(150, 190), u(265, 320), u(410, 490)], [0.06, 0.045, 0.03], [1, 0.6, 0.35]) + puff(0.3, 250, 2200, 0.018) * 0.8, at + abs(K.rng.normal(0, 0.014)), g * 0.12)
        add(y, thump(100, 46, 0.5, 0.03, 0.12), at, g * 0.5)
        add(y, pitched(cl[int(u(0, 3))], 0.7), at, g * 0.16)
    y = room(np.tanh(y * 1.25), 1.6, 0.4, 150, 3400, 0.02)
    return np.tanh(squeeze(y / np.abs(y).max(), 0.3) * 1.5)

@sound(rate=32000, q=1, peak=-2.5, tail=0.25, head=0.02)
def wagon_roll():
    """a ton and a half of stone on four wooden wheels, faster all the way"""
    d = 3.4; y = np.zeros(N(d)); t = T(d)
    v = ease(d, (0, 0.25), (1.2, 0.7), (2.6, 1.0), (d, 1.0))
    low = band(white(d), 35, 170) * (0.4 + v)
    grit = band(white(d), 300, 2400) * v * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(5 + 9 * v) / K.SR)))
    y += low / low.std() * 0.32 + grit / grit.std() * 0.07
    at = 0.05
    while at < d - 0.1:                      # every rut lifts it and drops the load back on the boards
        g = float(np.interp(at, t, v))
        add(y, thump(u(95, 140), 48, 0.3, 0.02, 0.06) + puff(0.3, 200, 1500, 0.025) * 0.5, at, g * u(0.35, 0.8))
        for _ in range(3):
            f = u(300, 700)
            add(y, modes(0.12, [f, f * 1.8, f * 2.7], [0.03, 0.02, 0.012], [1, 0.6, 0.4]), at + u(0, 0.05), g * u(0.06, 0.2))
        for _ in range(2): add(y, puff(0.03, 900, 5000, 0.004) + modes(0.03, [u(1400, 2600)], [0.006], [0.6]), at + u(0.01, 0.09), g * u(0.06, 0.18))
        at += u(0.09, 0.2) / (0.5 + g)
    c = 0.0
    while c < d - 0.4:                       # an axle that wants grease
        L = u(0.2, 0.34); f = u(620, 900)
        add(y, band(np.sign(np.sin(2 * np.pi * np.cumsum(curve(L, (0, f), (L / 2, f * 1.25), (L, f * 0.9))) / K.SR)), 500, 3000) * np.sin(np.linspace(0, np.pi, N(L))) ** 2, c, 0.035)
        c += u(0.3, 0.5)
    return np.tanh(y * 1.1)

@sound(rate=32000, q=2, peak=-1.5, tail=0.5, head=0.0006)
def wagon_hit():
    """it stops: the pole goes, the boards go, and the stones come out over the front"""
    d = 2.4; y = np.zeros(N(d))
    add(y, thump(95, 32, 1.0, 0.06, 0.26), 0, 0.8)
    for at, g in ((0.0, 1.0), (0.05, 0.8), (0.13, 0.6), (0.27, 0.45)): add(y, flesh(), at, g * 0.7)
    for at, g in ((0.0, 1.1), (0.07, 0.9), (0.2, 0.7), (0.42, 0.4)): add(y, splinter(), at, g)
    for i in range(34):
        at = 0.12 + abs(K.rng.normal(0, 0.45)); f = u(180, 520)
        add(y, modes(0.14, [f, f * 1.6, f * 2.4], [0.02, 0.014, 0.008], [1, 0.7, 0.4]) + puff(0.14, 200, 2600, 0.01) * 0.8, at, u(0.15, 0.55) * np.exp(-at / 0.8))
    add(y, pitched(rec("clash2"), 0.66), 0.01, 0.6)
    y = room(np.tanh(y * 1.1), 1.0, 0.3, 90, 3400, 0.01)
    return np.tanh(squeeze(y / np.abs(y).max(), 0.32) * 1.5)

if __name__ == "__main__":
    for name in sys.argv[1:] or MINE:
        K.make(name)
        print("%-16s %6.1f KB" % (name, os.path.getsize(os.path.join(K.OUT, name + ".ogg")) / 1024))
