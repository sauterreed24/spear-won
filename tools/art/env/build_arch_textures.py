"""Builds the architecture material arrays from Poly Haven photoscans (CC0).

Output (game/assets/env/structures/):
  arch_albedo.webp  layers stacked top to bottom, RGB = colour, A = height (unused for now, kept for blends)
  arch_normal.webp  same layers, RG = OpenGL normal XY, B = roughness, A = ambient occlusion
Godot imports both as Texture2DArray (see the .import files). The layer order is the contract with
build_structures.py (each face stores its layer in UV.x) and view/arch.gdshader.

Run: python3 -I tools/art/env/build_arch_textures.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polyhaven as ph  # noqa: E402
from PIL import Image, ImageEnhance, ImageOps  # noqa: E402

# (asset, greyscale?, saturation, brightness): plaster is greyed so vertex colour and the shader set its hue
LAYERS = [
    ("old_sandstone_02", False, 0.85, 1.12),          # 0 Punic ashlar, golden sandstone
    ("clay_plaster", False, 0.75, 1.25),              # 1 mud-brick under clay and lime plaster
    ("white_plaster_rough_01", True, 1.0, 1.0),       # 2 whitewash
    ("medieval_blocks_02", False, 0.8, 1.05),         # 3 rubble and polygonal limestone (Elymian, Greek walls)
    ("large_sandstone_blocks_01", False, 0.7, 1.1),   # 4 limestone ashlar (temples, Greek work)
    ("rough_wood", False, 0.9, 1.0),                  # 5 timber
    ("clay_roof_tiles", False, 0.95, 1.0),            # 6 terracotta roof tiles
    ("fabric_leather_02", False, 0.55, 1.45),         # 7 goatskin tents
]
RES = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env/structures")


def load(asset: str, kind: str, mode: str) -> Image.Image | None:
    try:
        im = Image.open(ph.texture(asset, kind)).convert(mode)
    except Exception as e:  # some scans have no AO map
        print("  no", kind, "for", asset, e)
        return None
    return im.resize((RES, RES), Image.LANCZOS) if im.size != (RES, RES) else im


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    alb = Image.new("RGBA", (RES, RES * len(LAYERS)))
    nrm = Image.new("RGBA", (RES, RES * len(LAYERS)))
    for i, (a, grey, sat, bri) in enumerate(LAYERS):
        d = load(a, "Diffuse", "RGB")
        if grey:
            d = ImageOps.grayscale(d).convert("RGB")
        d = ImageEnhance.Color(d).enhance(sat)
        d = ImageEnhance.Brightness(d).enhance(bri)
        h = load(a, "Displacement", "L") or Image.new("L", (RES, RES), 128)
        n = load(a, "nor_gl", "RGB")
        r = load(a, "Rough", "L") or Image.new("L", (RES, RES), 220)
        ao = load(a, "AO", "L") or Image.new("L", (RES, RES), 255)
        alb.paste(Image.merge("RGBA", (*d.split(), h)), (0, i * RES))
        nr, ng, _ = n.split()
        nrm.paste(Image.merge("RGBA", (nr, ng, r, ao)), (0, i * RES))
        print("layer", i, a)
    alb.save(os.path.join(OUT, "arch_albedo.webp"), quality=88, method=6)
    nrm.save(os.path.join(OUT, "arch_normal.webp"), quality=92, method=6)
    for f in ("arch_albedo.webp", "arch_normal.webp"):
        print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
