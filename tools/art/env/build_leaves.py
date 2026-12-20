"""Paints the leaf-cluster atlas for olive trees and scrub from real photographed leaves and twigs
(Poly Haven's searsia_lucida scan, CC0): leaves are cut from the scan, narrowed and greyed toward
olive leaves, and scattered along a scanned twig. Two clusters side by side, 1024x512 RGBA.

Output: tools/art/env/.cache/olive_leaves.png (embedded into vegetation.glb by build_props.py)
Run: python3 -I tools/art/env/build_leaves.py
"""
import math
import os
import random
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polyhaven as ph  # noqa: E402

OUT = os.path.join(ph.CACHE, "olive_leaves.png")


def components(mask: np.ndarray, min_area: int) -> list[tuple[int, int, int, int]]:
    """Bounding boxes of 4-connected regions of a boolean mask."""
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    boxes = []
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            if not mask[y, x] or seen[y, x]:
                continue
            q = deque([(y, x)])
            seen[y, x] = True
            y0 = y1 = y
            x0 = x1 = x
            n = 0
            while q:
                cy, cx = q.popleft()
                n += 1
                y0, y1, x0, x1 = min(y0, cy), max(y1, cy), min(x0, cx), max(x1, cx)
                for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            if n >= min_area:
                boxes.append((x0, y0, x1 + 1, y1 + 1))
    return boxes


def sprite(src: Image.Image, box, thresh: int) -> Image.Image:
    im = src.crop(box)
    a = np.asarray(im.convert("L")).astype(np.float32)
    alpha = np.clip((a - thresh) * 8.0, 0, 255).astype(np.uint8)
    out = im.convert("RGBA")
    out.putalpha(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(0.6)))
    return out


def olive_grade(leaf: Image.Image, rng: random.Random) -> Image.Image:
    """Grey the leaf toward olive: dark grey-green on top, silvery underneath."""
    arr = np.asarray(leaf).astype(np.float32)
    rgb = arr[..., :3] / 255.0
    lum = rgb @ np.array([0.3, 0.59, 0.11])
    under = rng.random() < 0.35
    base = np.array([0.62, 0.66, 0.55]) if under else np.array([0.36, 0.42, 0.26])
    base = base * rng.uniform(0.88, 1.12)
    col = base[None, None, :] * (0.55 + lum[..., None] * 0.9)
    col = col * 0.8 + rgb * 0.2 * (0.75 if under else 0.6)
    arr[..., :3] = np.clip(col * 255.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def cluster(leaves: list[Image.Image], twigs: list[Image.Image], size: int, seed: int) -> Image.Image:
    rng = random.Random(seed)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    # a twig from the bottom centre fanning up, then leaves along it
    twig = rng.choice(twigs)
    s = size * 0.95 / max(twig.size)
    twig = twig.resize((max(1, int(twig.width * s)), max(1, int(twig.height * s))), Image.LANCZOS)
    twig = twig.rotate(rng.uniform(-15, 15), resample=Image.BICUBIC, expand=True)
    tx = (size - twig.width) // 2
    ty = size - twig.height
    canvas.alpha_composite(twig, (max(tx, 0), max(ty, 0)))
    ta = np.asarray(canvas)[..., 3]
    ys, xs = np.nonzero(ta > 128)
    cx, cy = size / 2, size * 0.55
    n = 230
    for i in range(n):
        if len(xs) and rng.random() < 0.45:
            k = rng.randrange(len(xs))
            px, py = xs[k], ys[k]
        else:
            ang = rng.uniform(0, math.tau)
            r = math.sqrt(rng.random()) * 0.4 * size
            px, py = cx + math.cos(ang) * r, cy + math.sin(ang) * r * 0.85
        leaf = olive_grade(rng.choice(leaves), rng)
        # olive leaves are long and narrow
        L = size * rng.uniform(0.1, 0.15)
        lw = L * rng.uniform(0.26, 0.34)
        leaf = leaf.resize((max(2, int(lw)), max(2, int(L))), Image.LANCZOS)
        away = math.degrees(math.atan2(px - cx, -(py - cy)))
        leaf = leaf.rotate(-away + rng.uniform(-55, 55), resample=Image.BICUBIC, expand=True)
        # leaves deeper in the cluster are a little darker
        d = math.hypot(px - cx, py - cy) / (size * 0.5)
        dark = 0.72 + 0.28 * min(d, 1.0)
        a = np.asarray(leaf).astype(np.float32)
        a[..., :3] *= dark
        leaf = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
        canvas.alpha_composite(leaf, (int(px - leaf.width / 2), int(py - leaf.height / 2)))
    # keep the edge ragged but inside the card
    a = np.asarray(canvas).copy()
    yy, xx = np.mgrid[0:size, 0:size]
    edge = np.minimum(np.minimum(xx, size - 1 - xx), np.minimum(yy, size - 1 - yy))
    a[..., 3] = (a[..., 3] * np.clip(edge / 6.0, 0, 1)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def main() -> None:
    src = Image.open(ph.texture("searsia_lucida", "Diffuse", fmt="png")).convert("RGB")
    arr = np.asarray(src.convert("L"))
    top = arr[:420, 20:512] > 40
    boxes = [b for b in components(top, 2000) if b[0] > 2 and b[2] < top.shape[1] - 2 and b[1] > 2 and b[3] < top.shape[0] - 2]
    leaves = [sprite(src, (x0 + 20, y0, x1 + 20, y1), 40) for x0, y0, x1, y1 in boxes]
    twig_box = (10, 370, 270, 1010)
    twigs = [sprite(src, twig_box, 45), sprite(src, (280, 500, 512, 1024), 45)]
    print("leaves", len(leaves))
    size = 512
    atlas = Image.new("RGBA", (size * 2, size), (0, 0, 0, 0))
    atlas.paste(cluster(leaves, twigs, size, 1), (0, 0))
    atlas.paste(cluster(leaves, twigs, size, 2), (size, 0))
    # bleed colour into the transparent texels so mipmaps don't darken the edges
    rgb = atlas.convert("RGB").filter(ImageFilter.MaxFilter(5))
    bled = Image.composite(atlas.convert("RGB"), rgb, atlas.getchannel("A").point(lambda v: 255 if v > 8 else 0))
    bled.putalpha(atlas.getchannel("A"))
    bled.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
