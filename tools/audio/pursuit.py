"""The sounds of an army breaking and of the turn after it, made the way king.py makes the king's: from numbers, with
nothing recorded in them.

Run: python tools/audio/pursuit.py [name ...]   (needs numpy and ffmpeg; writes game/assets/audio/sfx/*.ogg)
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import king
from king import N, T, SOUNDS, add, band, curve, ease, drift, make, modes, puff, room, sound, thump, u, white, np

def board(f, ring=0.05):
    """a shield let go: a wooden drum with a bronze skin, face down in the dirt"""
    d = 0.5
    y = modes(d, [f, f * 1.62, f * 2.31, f * 3.4], [ring, ring * 0.7, ring * 0.5, ring * 0.3], [1, 0.7, 0.45, 0.25])
    y += modes(d, [f * 6.1, f * 8.7, f * 11.3], [ring * 1.5, ring, ring * 0.7], [0.16, 0.1, 0.07])
    return y + thump(130, 70, d, 0.008, 0.05) * 0.5 + puff(d, 300, 2600, 0.02, 0.001) * 0.35

@sound(rate=22050, q=1, peak=-5, tail=0.4, head=0.003)
def shields_down():
    """thirty men letting go of theirs over half a second, some of them landing on each other's"""
    d = 1.7; y = np.zeros(N(d))
    for i in range(26):
        at = 0.02 + abs(king.rng.normal(0.3, 0.2)); g = u(0.2, 0.75); f = u(150, 290)
        add(y, board(f, u(0.03, 0.07)), at, g)
        if u(0, 1) < 0.45:
            gap = u(0.07, 0.12)
            for k in range(3): add(y, board(f * 1.05, 0.03), at + gap * (k + 1) * (1 - 0.13 * k), g * 0.35 * 0.55 ** k)
    for i in range(9):      # spears after them, wood on wood
        f = u(420, 760); add(y, modes(0.25, [f, f * 2.7, f * 5.1], [0.03, 0.02, 0.01], [1, 0.4, 0.2]), u(0.1, 0.9), u(0.12, 0.3))
    return room(y, 0.7, 0.2, 140, 5200, 0.01)

@sound(rate=22050, q=1, peak=-9, tail=1.2, head=0.7)
def wind_gust():
    """the quiet after: one long breath of wind over open ground"""
    d = 5.0; t = T(d)
    lift = ease(d, (0, 0.1), (1.3, 1.0), (2.2, 0.55), (3.1, 0.85), (d, 0.1))
    y = band(white(d), 90, 520) * lift + band(white(d), 380, 900, 3.0) * lift ** 2 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.37 * t)) * 0.6
    return y + band(white(d), 2200, 6500) * lift ** 3 * drift(d, 5, 0.3) * 0.1      # dry grass in it

@sound(rate=22050, q=0, peak=-7, tail=1.6, head=0.25)
def men_running():
    """some hundreds of men running from us, out of step, and getting farther off"""
    d = 5.5; y = np.zeros(N(d))
    feet = [thump(u(95, 150), u(50, 70), 0.16, 0.006, 0.03) + puff(0.16, 450, u(2200, 4500), 0.022, 0.002) * 1.3 for _ in range(12)]
    for i in range(46):
        at = u(0, 0.35); pace = u(0.27, 0.35); g = u(0.15, 0.6)
        while at < d - 0.2:
            add(y, feet[int(u(0, 12))], at + u(-0.02, 0.02), g * u(0.7, 1.0)); at += pace
    for i in range(20): add(y, modes(0.1, [u(1800, 3600), u(4000, 6000)], [0.012, 0.007], [1, 0.5]), u(0.1, d - 0.5), u(0.05, 0.16))      # what they still wear
    y = y * np.interp(T(d), [0, 1.2, d], [1, 0.95, 0.25])
    return room(y, 0.8, 0.25, 90, 4600, 0.01)

def shout(f, L):
    """one man crying out, open mouthed and going up at the end of his breath"""
    f0 = f * ease(L, (0, 0.85), (L * 0.2, 1.25), (L * 0.6, 1.1), (L, 0.7)) * drift(L, 18, 0.03)
    ph = np.cumsum(f0) / king.SR
    s = sum(np.sin(2 * np.pi * k * ph + k * 1.7) / k ** 0.7 for k in range(1, 15))
    y = band(s, 620, 980, 2.5) + band(s, 1100, 1500, 3.0) * 0.6 + band(s, 2400, 3200, 3.0) * 0.25 + band(white(L), 900, 3500)[:len(s)] * 0.25
    return y / (np.abs(y).max() + 1e-9) * ease(L, (0, 0), (L * 0.12, 1), (L * 0.55, 0.8), (L, 0))

@sound(rate=22050, q=1, peak=-9, tail=0.5, head=0.01)
def fear_cry():
    """the hindmost see who is coming"""
    d = 1.7; y = np.zeros(N(d))
    for i in range(9): add(y, shout(u(170, 300), u(0.35, 0.75)), u(0, 0.8), u(0.25, 0.8))
    return room(band(y, 250, 4200), 1.0, 0.35, 250, 3800, 0.015)

@sound(rate=22050, q=1, peak=-3, tail=0.7, head=0.02)
def ride_down():
    """horses coming up from behind, into the backs of them and through"""
    d = 2.6; y = np.zeros(N(d))
    for h in range(9):
        at = u(0, 0.3); beat = u(0.37, 0.43); g = u(0.3, 0.8)
        while at < d - 0.3:
            for k, w in ((0.0, 0.7), (0.09, 0.8), (0.2, 1.0)):
                add(y, thump(u(100, 135), 55, 0.16, 0.004, 0.035) + puff(0.16, 300, 2200, 0.018, 0.001) * 0.4, at + k + u(-0.01, 0.01), g * w * np.interp(at, [0, 0.9, d], [0.4, 1, 0.45]))
            at += beat
    for i in range(12):
        at = 0.85 + abs(king.rng.normal(0, 0.35)); g = u(0.3, 0.9)
        add(y, thump(90, 45, 0.3, 0.004, 0.07) + puff(0.3, 150, 1200, 0.035, 0.002) * 0.6, at, g)
        if i % 3 == 0: add(y, board(u(180, 300), 0.04), at + 0.03, g * 0.5)
    for i in range(5): add(y, shout(u(160, 260), u(0.25, 0.5)), u(0.75, 1.5), u(0.1, 0.25))
    return room(y, 0.7, 0.2, 110, 4500, 0.01)

@sound(rate=22050, q=1, peak=-6, tail=0.7, head=0.01)
def camp_taken():
    """a chest over on its side and the coin out of it, canvas pulled down, and the men who found it"""
    d = 2.9; y = np.zeros(N(d))
    add(y, puff(0.7, 200, 1800, 0.16, 0.08) + band(white(0.7), 300, 1400) * ease(0.7, (0, 0), (0.12, 1), (0.3, 0.3), (0.42, 0.8), (0.7, 0)) * 0.25, 0.0, 0.5)
    for k, g in ((0.45, 1.0), (0.56, 0.4)): add(y, board(170, 0.05), k, g * 0.8)
    for i in range(70):
        at = 0.5 + abs(king.rng.normal(0, 0.38)); add(y, king.silver(0.25, u(0.72, 0.95), 0.09), at, 0.16 * u(0.3, 1) * np.exp(-(at - 0.5) * 1.2))
    for i in range(12): add(y, shout(u(120, 190), u(0.6, 1.0)), 0.85 + u(0, 0.3), u(0.1, 0.26))
    return room(y, 0.8, 0.25, 130, 7000, 0.01)

MINE = [k for k, v in SOUNDS.items() if v[0].__module__ == __name__]

if __name__ == "__main__":
    for name in sys.argv[1:] or MINE:
        make(name)
        print("%-16s %6.1f KB" % (name, os.path.getsize(os.path.join(king.OUT, name + ".ogg")) / 1024))
