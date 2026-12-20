"""Builds the ground material arrays for the battlefield from Poly Haven photoscans (CC0).

Output (game/assets/env/ground/):
  ground_albedo.webp  layers stacked top to bottom, RGB = colour, A = height (for height blending)
  ground_normal.webp  same layers, RG = OpenGL normal XY, B = roughness, A = ambient occlusion
Godot imports both as Texture2DArray (see the .import files). Run: python3 -I tools/art/env/build_ground.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polyhaven as ph  # noqa: E402
from PIL import Image  # noqa: E402

# layer order matters: field.gd and terrain.gdshader use these indices
LAYERS = ["sand_01", "withered_grass", "leafy_grass", "dry_ground_rocks", "rock_face_03"]
RES = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env/ground")


def load(asset: str, kind: str, mode: str) -> Image.Image:
    im = Image.open(ph.texture(asset, kind)).convert(mode)
    return im.resize((RES, RES), Image.LANCZOS) if im.size != (RES, RES) else im


def stretch(im: Image.Image) -> Image.Image:
    lo, hi = im.getextrema()
    if hi <= lo:
        return im
    return im.point(lambda v: int((v - lo) * 255 / (hi - lo)))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    alb = Image.new("RGBA", (RES, RES * len(LAYERS)))
    nrm = Image.new("RGBA", (RES, RES * len(LAYERS)))
    for i, a in enumerate(LAYERS):
        d = load(a, "Diffuse", "RGB")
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
