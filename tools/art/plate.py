"""Draws the two small sheets the companies need: units/plate.png, the class and state icons on a company's
plate with their short words, and units/fx.png, the puffs, sparks and flames of the fighting.

    pip install numpy pillow scipy
    python tools/art/plate.py
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom

A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets")
K = 8      # drawn large, then brought down
C = 64

def cell(fn):
    im = Image.new("L", (C * K, C * K), 0); d = ImageDraw.Draw(im)
    s = K
    def L(pts, w=5, fill=255): d.line([(x * s, y * s) for x, y in pts], fill=fill, width=int(w * s), joint="curve"); [d.ellipse([(x - w / 2) * s, (y - w / 2) * s, (x + w / 2) * s, (y + w / 2) * s], fill=fill) for x, y in (pts[0], pts[-1])]
    def P(pts, fill=255): d.polygon([(x * s, y * s) for x, y in pts], fill=fill)
    def O(x, y, r, fill=255, ry=None): ry = ry or r; d.ellipse([(x - r) * s, (y - ry) * s, (x + r) * s, (y + ry) * s], fill=fill)
    def R(x, y, r, w=5, a0=0, a1=360): d.arc([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], a0, a1, fill=255, width=int(w * s))
    fn(L, P, O, R)
    return im.resize((C, C), Image.LANCZOS)

def spearhead(P, x, y, dx, dy, l=17, w=6):
    n = math.hypot(dx, dy); dx /= n; dy /= n
    P([(x + dx * l, y + dy * l), (x + dx * l * .35 - dy * w, y + dy * l * .35 + dx * w), (x, y), (x + dx * l * .35 + dy * w, y + dy * l * .35 - dx * w)])

def spear(L, P, O, R):
    O(24, 38, 19); O(24, 38, 13, 0); O(24, 38, 6)
    L([(30, 60), (47, 20)], 4.5); spearhead(P, 46, 22, 17, -40, 19, 6)
def pike(L, P, O, R):
    for x in (14, 29, 44): L([(x - 5, 61), (x + 3, 20)], 4); spearhead(P, x + 2.6, 22, 8, -41, 18, 5)
def sword(L, P, O, R):
    P([(50, 6), (55, 11), (28, 43), (21, 36)]); L([(15, 34), (30, 49)], 6); L([(21, 43), (11, 53)], 7); O(10, 54, 5)
def bow(L, P, O, R):
    R(16, 32, 27, 6, -72, 72); L([(24, 7), (24, 57)], 2.5); L([(8, 32), (50, 32)], 4); P([(60, 32), (46, 24), (46, 40)])
def sling(L, P, O, R):
    L([(12, 8), (30, 38)], 3.5); L([(56, 14), (38, 40)], 3.5); O(34, 44, 13); O(34, 41, 6, 0); O(34, 43, 5.5)
def javelin(L, P, O, R):
    for o in (0, 15): L([(8 + o, 56), (40 + o, 18)], 4); spearhead(P, 38 + o, 20, 32, -38, 16, 5)
def horse(L, P, O, R):
    P([(20, 60), (18, 44), (22, 30), (31, 18), (34, 6), (40, 14), (47, 20), (56, 36), (54, 42), (47, 42), (41, 36), (38, 40), (42, 50), (45, 60)])
    P([(17, 48), (11, 40), (14, 26), (24, 13), (30, 10), (22, 28)]); O(43, 24, 2.2, 0)
def elephant(L, P, O, R):
    O(26, 28, 21, ry=17); O(43, 25, 14); P([(7, 30), (7, 58), (17, 58), (18, 42), (30, 42), (31, 58), (41, 58), (42, 34)])
    L([(52, 28), (56, 42), (54, 52), (59, 54)], 6); O(39, 25, 8, 0, 10); O(38, 25, 6, 255, 8); L([(47, 35), (53, 40)], 3)
def chariot(L, P, O, R):
    R(22, 42, 17, 5); O(22, 42, 4); [L([(22, 42), (22 + 15 * math.cos(a), 42 + 15 * math.sin(a))], 2.5) for a in (0.4, 1.45, 2.5, 3.54, 4.6, 5.65)]
    P([(8, 24), (12, 8), (18, 8), (17, 20), (36, 20), (38, 26)]); L([(34, 34), (60, 28)], 4.5)
def engine(L, P, O, R):
    L([(8, 54), (56, 54)], 6); L([(16, 54), (32, 34)], 5); L([(48, 54), (32, 34)], 5); L([(14, 40), (52, 16)], 6); O(52, 14, 8); R(28, 30, 16, 4, 190, 330)
def crown(L, P, O, R):
    P([(8, 50), (6, 20), (19, 34), (32, 10), (45, 34), (58, 20), (56, 50)]); O(6, 18, 4); O(58, 18, 4); O(32, 9, 5); L([(10, 57), (54, 57)], 5)
def skull(L, P, O, R):
    P([(18, 60), (14, 34), (20, 14), (32, 6), (44, 14), (50, 34), (46, 60), (37, 60), (35, 40), (29, 40), (27, 60)]); L([(32, 2), (32, 26)], 6)
    P([(18, 30), (28, 30), (28, 36), (20, 38)], 0); P([(46, 30), (36, 30), (36, 36), (44, 38)], 0)
# states
def wall(L, P, O, R):
    for x in (15, 32, 49): O(x, 34, 14); O(x, 34, 9.5, 0); O(x, 34, 5)
def ready(L, P, O, R):
    R(32, 32, 21, 5); [L([(32 + 13 * dx, 32 + 13 * dy), (32 + 29 * dx, 32 + 29 * dy)], 5) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]; O(32, 32, 5)
def pinned(L, P, O, R):
    for x in (16, 32, 48): L([(x, 6), (x, 42)], 4.5); P([(x, 54), (x - 8, 38), (x + 8, 38)])
    L([(6, 59), (58, 59)], 4.5)
def duped(L, P, O, R):
    R(32, 21, 14, 7, 170, 400); L([(41, 30), (32, 38), (32, 44)], 7); O(32, 56, 5)
def taunted(L, P, O, R):
    P([(6, 24), (18, 24), (42, 8), (42, 52), (18, 38), (6, 38)]); L([(14, 38), (18, 56)], 7); R(42, 30, 15, 5, -50, 50)
def braced(L, P, O, R):
    P([(32, 5), (55, 14), (52, 40), (32, 60), (12, 40), (9, 14)]); P([(32, 15), (46, 20), (44, 37), (32, 49), (20, 37), (18, 20)], 0); O(32, 30, 6)
def tired(L, P, O, R):
    P([(32, 4), (45, 28), (49, 40), (44, 54), (32, 60), (20, 54), (15, 40), (19, 28)]); P([(24, 38), (29, 50), (38, 53), (30, 55), (21, 48)], 0)
def waver(L, P, O, R):
    L([(16, 60), (16, 6)], 5); P([(18, 8), (34, 12), (54, 6), (47, 20), (55, 34), (36, 38), (18, 33)]); P([(33, 4), (40, 4), (33, 22), (42, 22), (28, 44), (32, 26), (25, 26)], 0)
def star(L, P, O, R):
    # sixteen rays, every other one shorter, with a ring cut through them: as unit_plate.gdshader draws it
    pts = []
    for i in range(32):
        a = math.pi * i / 16; r = 29 * ((1.0 if i % 4 == 0 else .78) if i % 2 == 0 else .34)
        pts.append((32 + r * math.sin(a), 32 - r * math.cos(a)))
    P(pts); O(32, 32, 10.2, 0); O(32, 32, 7.6)
def acted(L, P, O, R): L([(10, 34), (26, 50), (54, 14)], 9)
# a company that broke, and the turns until it is in order again: 1, 2 and 3
def one(L, P, O, R): L([(21, 19), (35, 8), (35, 57)], 9)
def two(L, P, O, R): R(32, 22, 18, 9, 185, 392); L([(44, 31), (15, 55), (50, 55)], 9)
def three(L, P, O, R): R(31, 20, 16, 9, 190, 90 + 360); R(31, 44, 18, 9, 270, 530)

W, H = 512, 512
sheet = Image.new("L", (W, H), 0)
for i, f in enumerate([spear, pike, sword, bow, sling, javelin, horse, elephant, chariot, engine, crown, skull, star]): sheet.paste(cell(f), (i % 8 * C, i // 8 * C))
for i, f in enumerate([wall, ready, pinned, duped, taunted, braced, tired, waver, acted, one, two, three]): sheet.paste(cell(f), (i % 8 * C, 128 + i // 8 * C))
font = ImageFont.truetype(os.path.join(A, "fonts/AlegreyaSans-ExtraBold.ttf"), 44 * 2)
for i, w in enumerate(["Wall", "Ready", "Pinned", "Duped", "Taunted", "Braced", "Tired", "Wavers", "Done", "Broken", "Broken", "Broken"]):
    im = Image.new("L", (256, 128), 0); d = ImageDraw.Draw(im); b = d.textbbox((0, 0), w, font=font)
    k = min(1.0, 236 / (b[2] - b[0]))
    big = Image.new("L", (b[2] - b[0] + 4, 128), 0); ImageDraw.Draw(big).text((2 - b[0], 104), w, font=font, fill=255, anchor="ls")
    big = big.resize((int(big.width * k), 128), Image.LANCZOS); im.paste(big, ((256 - big.width) // 2, 0))
    sheet.paste(im.resize((128, 64), Image.LANCZOS), (i % 4 * 128, 256 + i // 4 * 64))
Image.merge("LA", (Image.new("L", (W, H), 255), sheet)).save(os.path.join(A, "units/plate.png"), optimize=True)

# ---- fx: 4 x 2 cells of 128. Puffs carry their own light and shade in the colour, thickness in the alpha
rng = np.random.default_rng(7); N = 128
yy, xx = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1; rr = np.hypot(xx, yy)
def noise(seed, octs=((4, 1.0), (8, .55), (16, .3), (32, .16))):
    r = np.random.default_rng(seed); o = np.zeros((N, N))
    for n, a in octs:
        g = zoom(r.random((n + 3, n + 3)), N / n, order=3)[:N, :N]; o += (g - .5) * a
    return o
cells = []
for k in range(4):
    # a clump of overlapping billows, lit from above
    hgt = np.zeros((N, N)); r = np.random.default_rng(40 + k)
    for j in range(26):
        a = r.random() * 6.283; q = r.random() ** .7 * .62; s = .12 + r.random() * .3 * (1 - q)
        d = 1 - ((xx - q * math.cos(a)) ** 2 + (yy - q * math.sin(a)) ** 2) / s ** 2
        hgt = np.maximum(hgt, np.sqrt(np.clip(d, 0, 1)) * s * 1.5)
    hgt = gaussian_filter(hgt, 3.5) + noise(k + 3) * .12
    gy, gx = np.gradient(gaussian_filter(hgt, 2.0)); lum = np.clip(.8 + gy * 5 + gx * 1.6 + noise(k + 20) * .12, .5, 1.0)
    soft = np.clip(1 - rr, 0, 1) ** 1.1
    al = np.clip(gaussian_filter(np.clip(hgt * 2.2, 0, 1), 5) * (1 + noise(k + 9) * 1.5), 0, 1) * soft * 1.5
    al = np.clip(al, 0, 1)
    cells.append((lum, al * .95))
cells.append((np.ones((N, N)), np.clip(1 - rr, 0, 1) ** 2.2))                                     # glow
cells.append((np.ones((N, N)), np.clip(1 - np.abs(xx) * 5.5, 0, 1) ** 1.5 * np.clip(1 - np.abs(yy), 0, 1) ** .7))   # streak
fl = np.clip(1 - np.hypot(xx * (1.5 + .9 * (1 - yy) * .5), (yy - .28) * np.where(yy > .28, 1.5, .85)) + noise(77) * .9, 0, 1)
cells.append((np.clip(.55 + fl, 0, 1), np.clip(fl * 2.4, 0, 1) * np.clip((1 - rr) * 4, 0, 1)))          # flame
ch = (np.abs(xx * .9 + yy * .35) + np.abs(yy * .8 - xx * .2) < .55 + noise(5) * .3).astype(float)
cells.append((np.clip(.8 - yy * .3, .4, 1), gaussian_filter(ch, 1.2)))                              # clod, splinter
out = np.zeros((N * 2, N * 4, 2))
for i, (l, a) in enumerate(cells): out[i // 4 * N:(i // 4 + 1) * N, i % 4 * N:(i % 4 + 1) * N] = np.stack([l, a], -1)
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "LA").save(os.path.join(A, "units/fx.png"), optimize=True)
