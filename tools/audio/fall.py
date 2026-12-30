"""The sound of a town burning, for War for Sicily. Built with the tools of king.py.

Run: python tools/audio/fall.py
"""
import os, sys
import numpy as np
import king as K
from king import N, add, band, ease, modes, puff, room, sound, thump, u, white

@sound(rate=32000, q=1, peak=-3, tail=0.9, head=0.02)
def town_burns():
    """roofs catching one after another: a low roar that grows, timber cracking in it, and one beam that comes down"""
    d = 6.2; y = np.zeros(N(d))
    grow = ease(d, (0, 0), (0.7, 0.5), (2.4, 1), (4.6, 0.85), (d, 0))
    flap = 1 + 0.45 * band(white(d), 2, 9) / (np.abs(band(white(d), 2, 9)).max() + 1e-9) * 2
    roar = band(white(d), 45, 420) * flap
    y += roar / roar.std() * 0.16 * grow
    air = band(white(d), 700, 3800) * flap
    y += air / air.std() * 0.035 * grow
    at = 0.25
    while at < d - 0.6:                      # cracks, thick and thin
        k = u(0.15, 1) ** 2
        add(y, puff(0.05, 900, 7000, 0.003 + 0.004 * k), at, 0.75 * k)
        if k > 0.45: add(y, modes(0.12, [u(180, 420), u(600, 1100)], [0.02, 0.01], [1, 0.6]), at, 0.4 * k)
        at += K.rng.exponential(0.06) + 0.012
    b = 3.1                                  # and the beam
    add(y, modes(0.5, [140, 310, 520], [0.09, 0.06, 0.04], [1, 0.7, 0.5]), b - 0.12, 0.5)
    add(y, thump(95, 40, 1.0, 0.04, 0.2), b, 1.1)
    add(y, puff(0.9, 200, 3200, 0.16, 0.01), b, 0.6)
    return room(np.tanh(y * 1.1), 0.9, 0.16, 120, 3600)

if __name__ == "__main__":
    K.make("town_burns")
    print(os.path.getsize(os.path.join(K.OUT, "town_burns.ogg")))
