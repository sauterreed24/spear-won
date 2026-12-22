"""Paints the leaf atlas for every tree and bush on the battlefield: four 512 px tiles in a 1024 px sheet.

  top left      olive: long narrow leaves, grey-green above and silver beneath
  top right     holm oak and lentisk: short, broad, dark leaves with a waxy light side
  bottom left   pine: tufts of long needles
  bottom right  cypress and broom: feathery upright sprays

Each leaf is drawn from nothing (ours, no photographs), shaded with a lit and a shaded half and a pale rib,
darker where it lies deep in the cluster. Output: tools/art/env/.cache/leaves.png, embedded into
vegetation.glb by build_props.py. Run: python3 -I tools/art/env/build_leaves.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.environ.get("PH_CACHE", os.path.join(HERE, ".cache"))
OUT = os.path.join(CACHE, "leaves.png")
T = 512


def leaf(length: float, width: float, col, rng: random.Random) -> Image.Image:
    """One leaf standing upright, drawn four times too large and shrunk."""
    k = 4
    w, h = max(3, int(width * k)), max(6, int(length * k))
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = yy / (h - 1)
    x = (xx / (w - 1)) * 2 - 1
    half = np.maximum(np.sin(np.pi * np.clip(t, 0, 1) ** 0.85), 0) ** 0.75
    a = np.clip((half - np.abs(x)) * w * 0.35, 0, 1)
    shade = np.where(x < 0, 1.12, 0.86) + 0.1 * (1 - t)
    rib = np.exp(-((x * w / 2) ** 2) / (0.9 * k * 0.35) ** 2) * 0.22
    rgb = np.stack([np.clip(c * shade + rib, 0, 1) for c in col], -1)
    arr = np.concatenate([rgb, a[..., None]], -1)
    im = Image.fromarray((arr * 255).astype(np.uint8), "RGBA")
    return im.resize((max(2, w // 2), max(3, h // 2)), Image.LANCZOS)


def jitter(col, rng: random.Random, v=0.13, h=0.04):
    b = rng.uniform(1 - v, 1 + v)
    return [min(1.0, max(0.0, c * b + rng.uniform(-h, h) * 0.5)) for c in col]


def sprig_tile(seed: int, n_sprigs: int, per: int, length, ratio, cols, spread: float) -> Image.Image:
    """Sprigs fanning out of the middle, each a curved twig with leaves up both sides."""
    rng = random.Random(seed)
    S = T * 2
    cv = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    c = S / 2
    for s in range(n_sprigs):
        layer = s / max(1, n_sprigs - 1)          # early ones lie deepest
        a = rng.uniform(0, math.tau)
        r0 = rng.uniform(0.0, 0.42) * S * (0.45 + 0.55 * rng.random())
        x = c + math.cos(a) * r0 * 0.75
        y = c + math.sin(a) * r0 * 0.75
        d = a + rng.uniform(-0.9, 0.9)
        L = S * rng.uniform(*spread)
        bend = rng.uniform(-0.9, 0.9)
        pts = []
        for i in range(per + 1):
            t = i / per
            pts.append((x + math.cos(d + bend * t) * L * t, y + math.sin(d + bend * t) * L * t, d + bend * t))
        dr = ImageDraw.Draw(cv)
        dark = 0.42 + 0.58 * layer
        dr.line([(p[0], p[1]) for p in pts], fill=(int(96 * dark), int(80 * dark), int(56 * dark), 255), width=5)
        for i, (px, py, pd) in enumerate(pts):
            for side in (-1, 1):
                col = jitter(rng.choice(cols), rng)
                col = [v * dark for v in col]
                ln = rng.uniform(*length) * (1.0 - 0.35 * i / per) * 2
                im = leaf(ln, ln * rng.uniform(*ratio), col, rng)
                ang = pd + side * rng.uniform(0.35, 0.95)
                im = im.rotate(-math.degrees(ang) - 90, resample=Image.BICUBIC, expand=True)
                ex = px + math.cos(ang) * ln * 0.9 - im.width / 2
                ey = py + math.sin(ang) * ln * 0.9 - im.height / 2
                if ex < 4 or ey < 4 or ex + im.width > S - 4 or ey + im.height > S - 4:
                    continue
                cv.alpha_composite(im, (int(ex), int(ey)))
    return cv.resize((T, T), Image.LANCZOS)


def pine_tile(seed: int) -> Image.Image:
    rng = random.Random(seed)
    S = T * 2
    cv = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(cv)
    n = 95
    for s in range(n):
        dark = 0.4 + 0.6 * s / n
        a = rng.uniform(0, math.tau)
        r = math.sqrt(rng.random()) * 0.36 * S
        x, y = S / 2 + math.cos(a) * r, S / 2 + math.sin(a) * r
        for i in range(46):
            b = rng.uniform(0, math.tau)
            L = S * rng.uniform(0.055, 0.115)
            col = jitter([0.30, 0.40, 0.17], rng, 0.25)
            g = tuple(int(255 * min(1, c * dark * 1.15)) for c in col) + (255,)
            ex, ey = x + math.cos(b) * L, y + math.sin(b) * L
            if not (6 < ex < S - 6 and 6 < ey < S - 6):
                continue
            dr.line([(x, y), (ex, ey)], fill=g, width=5)
    return cv.resize((T, T), Image.LANCZOS)


def spray_tile(seed: int) -> Image.Image:
    """Upright feathery sprays: the tile's top is the outside of the crown."""
    rng = random.Random(seed)
    S = T * 2
    cv = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(cv)
    n = 120
    for s in range(n):
        dark = 0.4 + 0.6 * s / n
        x = S * (0.5 + rng.gauss(0, 0.17))
        y = S * rng.uniform(0.35, 0.97)
        d = -math.pi / 2 + rng.gauss(0, 0.32) + (x / S - 0.5) * 0.8
        L = S * rng.uniform(0.14, 0.3)
        for i in range(26):
            t = i / 25
            px, py = x + math.cos(d) * L * t, y + math.sin(d) * L * t
            for side in (-1, 1):
                ln = S * 0.034 * (1.15 - t) + 6
                b = d + side * rng.uniform(0.3, 0.7)
                col = jitter([0.27, 0.36, 0.19], rng, 0.22)
                g = tuple(int(255 * min(1, c * dark * 1.15)) for c in col) + (255,)
                ex, ey = px + math.cos(b) * ln, py + math.sin(b) * ln
                if 6 < ex < S - 6 and 6 < ey < S - 6:
                    dr.line([(px, py), (ex, ey)], fill=g, width=9)
    return cv.resize((T, T), Image.LANCZOS)


def bleed(im: Image.Image) -> Image.Image:
    """Fill the empty texels with the average leaf colour round them, so mipmaps never grow dark or pale rims."""
    a = np.asarray(im).astype(np.float32) / 255
    out = a[..., :3].copy()
    for r in (2, 6, 18, 60, 200):
        al = Image.fromarray((a[..., 3] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
        w = np.asarray(al).astype(np.float32) / 255
        chans = []
        for c in range(3):
            pm = Image.fromarray((a[..., c] * a[..., 3] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
            chans.append(np.asarray(pm).astype(np.float32) / 255)
        col = np.stack(chans, -1) / np.maximum(w[..., None], 1e-3)
        if r == 2:
            done = a[..., 3] > 0.35
        hole = ~done & (w > 0.02)
        out[hole] = col[hole]
        done |= hole
    a[..., :3] = out
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA")


def main() -> None:
    olive = [(0.42, 0.47, 0.30), (0.36, 0.42, 0.25), (0.62, 0.66, 0.53), (0.47, 0.50, 0.33)]
    oak = [(0.25, 0.33, 0.14), (0.31, 0.39, 0.17), (0.21, 0.28, 0.13), (0.38, 0.43, 0.20)]
    tiles = [
        sprig_tile(1, 92, 9, (23, 33), (0.20, 0.27), olive, (0.16, 0.30)),
        sprig_tile(2, 96, 8, (19, 27), (0.42, 0.58), oak, (0.12, 0.24)),
        pine_tile(3),
        spray_tile(4),
    ]
    sheet = Image.new("RGBA", (T * 2, T * 2), (0, 0, 0, 0))
    for i, t in enumerate(tiles):
        cov = (np.asarray(t)[..., 3] > 110).mean()
        print("tile", i, "coverage %.2f" % cov)
        sheet.paste(bleed(t), ((i % 2) * T, (i // 2) * T))
    os.makedirs(CACHE, exist_ok=True)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
