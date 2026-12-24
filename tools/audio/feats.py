"""The sounds of the set pieces: the ropes, the linen, the bars of the gate and the engines on the ships. Built from
numbers with the tools of king.py, one fixed seed each.

Run: python tools/audio/feats.py [name ...]   (needs numpy and ffmpeg; writes game/assets/audio/sfx/*.ogg)
"""
import os, sys
import numpy as np
import king
from king import sound, room, thump, puff, modes, band, white, ease, add, u, N, T, SR

OURS = ("rope", "knock_loose", "linen", "bars", "deck_shot", "stone_fall")

def creak(d, f0, f1, grain):
    """wood or flax under load: it sticks and slips, a string of small knocks with a box round them"""
    y = np.zeros(N(d)); at = 0.0
    while at < d - 0.02:
        k = at / d
        add(y, modes(0.05, [f0 + (f1 - f0) * k, (f0 + (f1 - f0) * k) * 2.31], [0.012, 0.006], [1, 0.5]), at, 0.5 + 0.5 * np.sin(np.pi * k))
        at += grain * u(0.6, 1.5) * (1.15 - 0.5 * np.sin(np.pi * k))
    return y

@sound(rate=22050, q=1, peak=-7, tail=0.3)
def rope():
    """a coil dropped down a wall, then weight coming on it, hand over hand"""
    d = 2.6; y = np.zeros(N(d))
    fall = band(white(0.45), 700, 4200) * ease(0.45, (0, 0), (0.08, 0.5), (0.4, 0.9), (0.45, 0)); add(y, fall, 0.0, 0.3)
    for i in range(5): add(y, puff(0.12, 400, 2600, 0.02), 0.4 + i * 0.05 + u(0, 0.02), 0.5 - i * 0.07)
    for i in range(5):
        s = 0.72 + i * 0.36
        add(y, creak(0.26, 330 + u(-30, 30), 250, 0.011), s, 0.55)
        add(y, puff(0.16, 500, 3000, 0.03, 0.012), s + 0.17, 0.35)      # a foot on the stones
    return room(y, 0.7, 0.25, 250, 3500, 0.01)

@sound(rate=22050, q=1, peak=-6, tail=0.25)
def knock_loose():
    """a foot goes, stone off the wall, and it rattles down"""
    d = 1.3; y = np.zeros(N(d))
    add(y, band(white(0.22), 300, 2600) * ease(0.22, (0, 0), (0.03, 1), (0.22, 0)), 0.0, 0.5)
    at = 0.12; g = 1.0
    while at < 1.0:
        add(y, modes(0.08, [u(700, 1500), u(1900, 3200)], [0.014, 0.008], [1, 0.6]) + puff(0.08, 500, 4000, 0.006), at, g * 0.6)
        at += u(0.05, 0.16); g *= 0.88
    return room(y, 0.8, 0.3, 300, 4000, 0.012)

@sound(rate=22050, q=1, peak=-5, tail=0.3)
def linen():
    """a sheet shaken out in the wind: three cracks and the flutter after them"""
    d = 1.9; y = np.zeros(N(d))
    for at, g in ((0.05, 1.0), (0.42, 0.7), (0.95, 0.85)):
        add(y, puff(0.2, 180, 2600, 0.028, 0.004) + thump(150, 85, 0.2, 0.02, 0.04) * 0.5, at, g)
        for i in range(9): add(y, puff(0.07, 250, 1800, 0.014, 0.004), at + 0.08 + i * 0.036 + u(0, 0.01), g * 0.34 * (1 - i / 10))
    wind = band(white(d), 200, 1100) * ease(d, (0, 0), (0.3, 1), (1.3, 0.7), (d, 0)); y += wind * 0.05
    return room(y, 0.5, 0.12, 200, 3500)

@sound(rate=22050, q=1, peak=-4, tail=0.5)
def bars():
    """two bars lifted out of their brackets and dropped, then a gate that hasn't been oiled"""
    d = 3.1; y = np.zeros(N(d))
    knock = lambda f: np.pad(modes(0.35, [f * 2.1, f * 3.4, f * 5.2], [0.05, 0.03, 0.016], [0.5, 0.35, 0.2]), (0, N(0.45) - N(0.35))) + thump(f, f * 0.55, 0.45, 0.02, 0.08)
    add(y, band(white(0.3), 200, 1500) * ease(0.3, (0, 0), (0.1, 1), (0.3, 0)), 0.0, 0.25)
    add(y, knock(130), 0.28, 1.0); add(y, knock(112), 0.52, 0.8)
    add(y, creak(1.7, 190, 300, 0.016), 0.85, 0.5)
    add(y, creak(1.5, 455, 380, 0.009), 1.0, 0.22)
    low = band(white(1.8), 40, 190) * ease(1.8, (0, 0), (0.3, 1), (1.4, 0.8), (1.8, 0)); add(y, low, 0.8, 0.35)
    add(y, knock(92), 2.6, 0.9)
    return room(y, 1.1, 0.35, 120, 2600, 0.015)

@sound(rate=22050, q=1, peak=-3, tail=0.3, head=0.0006)
def deck_shot():
    """the arms of a stone-thrower going home against their pads, on a hollow deck"""
    d = 1.0; y = np.zeros(N(d))
    add(y, puff(0.15, 900, 6000, 0.004, 0.0004), 0.0, 0.5)
    add(y, thump(210, 66, 0.6, 0.018, 0.12), 0.012, 1.0)
    add(y, modes(0.5, [148, 236, 391, 612], [0.12, 0.08, 0.05, 0.03], [0.6, 0.5, 0.35, 0.2]), 0.012, 0.7)
    add(y, band(white(0.5), 300, 2400) * ease(0.5, (0, 0), (0.04, 1), (0.5, 0)), 0.03, 0.18)     # the stone leaving
    add(y, creak(0.4, 260, 210, 0.02), 0.35, 0.18)
    return room(y, 0.6, 0.22, 120, 3000, 0.006)

@sound(rate=22050, q=1, peak=-6, tail=0.05, head=0.05)
def stone_fall():
    """stones coming down out of the sky: a rush that drops as it nears"""
    d = 1.15; t = T(d)
    y = np.zeros(N(d))
    for at, f in ((0.0, 1.0), (0.12, 0.9), (0.23, 1.1)):
        L = d - at
        tt = T(L); c = (1500 * f) * (0.36 ** (tt / L))
        ph = 2 * np.pi * np.cumsum(c) / SR
        n = band(white(L), 30, 260); n /= np.abs(n).max()
        whoosh = np.sin(ph + n * 5.0) * ease(L, (0, 0), (L * 0.7, 0.45), (L * 0.97, 1), (L, 0.3))
        add(y, whoosh, at, 0.5)
    y += band(white(d), 200, 1600)[: N(d)] * ease(d, (0, 0), (0.7, 0.3), (1.1, 1), (d, 0.4)) * 0.4
    return y

if __name__ == "__main__":
    for name in sys.argv[1:] or OURS:
        king.make(name)
        print("%-12s %5.1f KB" % (name, os.path.getsize(os.path.join(king.OUT, name + ".ogg")) / 1024))
