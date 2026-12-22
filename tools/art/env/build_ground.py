"""Builds the ground material arrays for the battlefield from Poly Haven photoscans (CC0).

Output (game/assets/env/ground/):
  ground_albedo.webp  layers stacked top to bottom, RGB = colour, A = height (for height blending)
  ground_normal.webp  same layers, RG = OpenGL normal XY, B = roughness, A = ambient occlusion
Godot imports both as Texture2DArray (see the .import files). Run: python3 -I tools/art/env/build_ground.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
import polyhaven as ph  # noqa: E402
from PIL import Image  # noqa: E402

# layer order matters: field.gd and terrain.gdshader use these indices
# each photograph is graded so its average lands on the art direction's palette (sRGB); the same averages
# are written into land.gdshaderinc, so the grass can take the colour of the ground it grows from
LAYERS = [
    ("sand_01", (212, 192, 150)),           # beach
    ("withered_grass", (190, 166, 112)),    # straw and stubble
    ("grass_ground", (124, 130, 76)),       # pasture
    ("coast_sand_01", (188, 172, 140)),     # beaten limestone earth: roads, camps
    ("rock_face_03", (170, 160, 143)),      # crags
    ("aerial_rocks_04", (134, 128, 88)),    # stony scrub
    ("forest_leaves_03", (92, 79, 54)),     # litter under the trees
]
RES = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env/ground")


def load(asset: str, kind: str, mode: str) -> Image.Image:
    im = Image.open(ph.texture(asset, kind)).convert(mode)
    return im.resize((RES, RES), Image.LANCZOS) if im.size != (RES, RES) else im


def grade(im: Image.Image, target) -> Image.Image:
    """Scale each channel in linear light so the picture's average becomes the target colour, keeping a little
    of the photograph's own cast."""
    a = (np.asarray(im).astype(np.float32) / 255) ** 2.2
    lum = a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    a = a * 0.75 + lum[..., None] * 0.25
    t = (np.array(target, np.float32) / 255) ** 2.2
    for _ in range(3):
        a = np.clip(a * (t / a.mean((0, 1))), 0, 1)
    return Image.fromarray((a ** (1 / 2.2) * 255 + 0.5).astype(np.uint8), "RGB")


def stretch(im: Image.Image) -> Image.Image:
    lo, hi = im.getextrema()
    if hi <= lo:
        return im
    return im.point(lambda v: int((v - lo) * 255 / (hi - lo)))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    alb = Image.new("RGBA", (RES, RES * len(LAYERS)))
    nrm = Image.new("RGBA", (RES, RES * len(LAYERS)))
    for i, (a, target) in enumerate(LAYERS):
        d = grade(load(a, "Diffuse", "RGB"), target)
        h = stretch(load(a, "Displacement", "L"))
        n = load(a, "nor_gl", "RGB")
        r = load(a, "Rough", "L")
        ao = load(a, "AO", "L")
        alb.paste(Image.merge("RGBA", (*d.split(), h)), (0, i * RES))
        nr, ng, _ = n.split()
        nrm.paste(Image.merge("RGBA", (nr, ng, r, ao)), (0, i * RES))
        print("layer", i, a)
    alb.save(os.path.join(OUT, "ground_albedo.webp"), quality=90, method=6)
    nrm.save(os.path.join(OUT, "ground_normal.webp"), quality=94, method=6)
    for f in ("ground_albedo.webp", "ground_normal.webp"):
        print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
