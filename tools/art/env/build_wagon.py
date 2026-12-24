"""Builds the loaded wagon that stands outside the gate of Eryx (Wagons in the rules), with the same tools, textures
and material as the buildings (build_structures.py).

  game/assets/env/structures/wagon.glb   wagon_body, wagon_wheel, wagon_spill

Godot's axes, a man is 1.8 m. The wagon goes toward -z, pole first; the body's origin is on the ground between the
axles, a wheel's is the middle of its hub, its axle along x. AXLES and RADIUS are what view/wagon_node.gd turns them by.

Run: python3 -I tools/art/env/build_wagon.py   (needs bpy; add its folder with BPY=...)
"""
import math
import os
import random
import sys

if os.environ.get("BPY"):
    sys.path.insert(0, os.environ["BPY"])
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import build_structures as bs  # noqa: E402
from build_structures import FLAT, IRON, LIME, ROPE, RUBBLE, WOOD, Piece  # noqa: E402

RADIUS = 0.62
AXLES = (-0.95, 1.0)
HALF = 0.92          # from the middle to a wheel
OLD = (0.66, 0.52, 0.38)
PALE = (0.86, 0.7, 0.5)


def body() -> None:
    p = Piece("wagon_body", 91)
    r = random.Random(4)
    y = RADIUS + 0.12
    # axles, bolsters and the long perch between them
    for z in AXLES:
        p.beam((-HALF - 0.16, RADIUS, z), (HALF + 0.16, RADIUS, z), 0.13, 0.13, WOOD, OLD)
        p.box(-0.62, 0.62, RADIUS, y + 0.04, z - 0.11, z + 0.11, WOOD, OLD)
        for s in (-1, 1):
            p.beam((s * (HALF + 0.12), RADIUS - 0.13, z), (s * (HALF + 0.12), RADIUS + 0.15, z), 0.035, 0.035, FLAT, IRON)
    p.beam((0, RADIUS + 0.02, -1.5), (0, RADIUS + 0.02, 1.4), 0.14, 0.12, WOOD, OLD)
    # the bed: planks side by side, no two the same length
    for k in range(6):
        x = -0.66 + k * 0.225
        p.box(x, x + 0.21, y + 0.04, y + 0.11, -1.62 - r.uniform(0, 0.08), 1.6 + r.uniform(0, 0.1), WOOD, PALE, jitter=0.12)
    top = y + 0.11
    # rails and stakes down both sides, leaning out, and boards across the ends
    for s in (-1, 1):
        for z in (-1.5, -0.72, 0.05, 0.8, 1.5):
            p.beam((s * 0.7, y - 0.05, z), (s * 0.86, top + 0.74, z), 0.085, 0.085, WOOD, OLD, bevel=True)
        for h, t in ((0.12, PALE), (0.36, OLD), (0.6, PALE)):
            o = 0.7 + 0.2 * h
            p.beam((s * (o - 0.05), top + h, -1.62), (s * (o - 0.05), top + h + r.uniform(-0.02, 0.02), 1.62), 0.045, 0.17, WOOD, t)
        p.beam((s * 0.8, top + 0.66, -1.5), (s * 0.8, top + 0.66, -1.5 + 0.02), 0.13, 0.13, FLAT, ROPE)
    for z in (-1.55, 1.55):
        for h in (0.12, 0.36):
            p.beam((-0.72, top + h, z), (0.72, top + h, z), 0.17, 0.045, WOOD, OLD)
    # the load: field stones, big ones low and lumps on top
    for k in range(34):
        a = k / 34
        w = 1.0 - max(0.0, a - 0.55) * 1.3
        c = (r.uniform(-0.48, 0.48) * w, top + 0.14 + a * 0.72, r.uniform(-1.32, 1.32) * w)
        s = r.uniform(0.2, 0.34) * (1.08 - a * 0.35)
        pts = []
        for i in range(13):
            u = 1 - 2 * (i + 0.5) / 13
            q = math.sqrt(1 - u * u)
            t = i * 2.4 + k
            j = r.uniform(0.78, 1.12)
            pts.append((c[0] + math.cos(t) * q * s * j, c[1] + u * s * 0.72 * j, c[2] + math.sin(t) * q * s * j * 1.15))
        g = r.uniform(0.72, 1.05)
        p.solid(pts, RUBBLE if k % 3 else LIME, (g, g * 0.98, g * 0.94), bevel=False)
    # ropes over the load
    for z in (-0.62, 0.66):
        pts = [(-0.84, top + 0.62, z), (-0.46, top + 0.98, z), (0.05, top + 1.1, z + 0.04), (0.5, top + 0.97, z), (0.84, top + 0.62, z)]
        for a, b in zip(pts, pts[1:]):
            p.beam(a, b, 0.05, 0.05, FLAT, ROPE)
    # the pole, held up by a crutch so that it points where it will go, its end cut to a point and burnt hard
    p.beam((0, RADIUS + 0.05, -1.35), (0, 1.02, -3.3), 0.15, 0.15, WOOD, PALE, bevel=True)
    p.solid([(-0.08, 0.95, -3.28), (0.08, 0.95, -3.28), (-0.08, 1.1, -3.28), (0.08, 1.1, -3.28), (0, 1.09, -3.85)], FLAT, (0.09, 0.065, 0.05), bevel=False)
    for s in (-1, 1):
        p.beam((s * 0.5, RADIUS + 0.02, -1.0), (0, RADIUS + 0.13, -1.95), 0.1, 0.1, WOOD, OLD)
    for z in (-2.0, -3.1):
        p.beam((0, RADIUS + 0.1 - (z + 2.0) * 0.16, z), (0, RADIUS + 0.1 - (z + 2.0) * 0.16, z - 0.13), 0.2, 0.2, FLAT, ROPE)
    p.finish(0.02)


def wheel() -> None:
    """a heavy country wheel: a rim of six felloes, a cross-bar and two struts, an iron tyre"""
    p = Piece("wagon_wheel", 92)
    n = 18
    w = 0.075
    for k in range(n):
        a0, a1 = (math.tau * i / n for i in (k, k + 1))
        for r0, r1, wide, layer, tint in ((RADIUS - 0.15, RADIUS - 0.025, w, WOOD, PALE if k % 3 else OLD), (RADIUS - 0.03, RADIUS, w + 0.012, FLAT, IRON)):
            pts = [(x, math.cos(a) * q, math.sin(a) * q) for x in (-wide, wide) for a in (a0, a1) for q in (r0, r1)]
            p.solid(pts, layer, tint, bevel=False)
    p.beam((0, -RADIUS + 0.1, 0), (0, RADIUS - 0.1, 0), 0.09, 0.2, WOOD, PALE, bevel=True)
    for z in (-0.2, 0.2):
        p.beam((0, -RADIUS * 0.05, 0), (0, 0, z * 2.4), 0.08, 0.1, WOOD, OLD, bevel=True)
        for s in (-1, 1):
            p.beam((0, 0, z * 0.6), (0, s * (RADIUS - 0.16), z * 1.35), 0.07, 0.08, WOOD, OLD)
    pts = [(x, math.cos(math.tau * i / 10) * q, math.sin(math.tau * i / 10) * q) for x, q in ((-0.17, 0.09), (-0.1, 0.14), (0.1, 0.14), (0.17, 0.09)) for i in range(10)]
    p.solid(pts, WOOD, (0.5, 0.38, 0.27), bevel=False, smooth=True)
    p.finish(0.015)


def spill() -> None:
    """the load where it lands: stones thrown forward (-z) and out over three metres, thinner the farther they go"""
    p = Piece("wagon_spill", 93)
    r = random.Random(11)
    for k in range(24):
        a, d = r.uniform(-1.3, 1.3), r.uniform(0.1, 1.0) ** 0.8 * 2.3
        s = r.uniform(0.13, 0.3) * (1.15 - d * 0.2)
        c = (math.sin(a) * d, s * 0.42, -math.cos(a) * d)
        pts = []
        for i in range(12):
            u = 1 - 2 * (i + 0.5) / 12
            q = math.sqrt(1 - u * u)
            t = i * 2.4 + k
            j = r.uniform(0.78, 1.12)
            pts.append((c[0] + math.cos(t) * q * s * j, c[1] + u * s * 0.72 * j, c[2] + math.sin(t) * q * s * j * 1.15))
        g = r.uniform(0.72, 1.05)
        p.solid(pts, RUBBLE if k % 3 else LIME, (g, g * 0.98, g * 0.94), bevel=False)
    p.finish(0.015)


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bs.MAT = bpy.data.materials.new("arch")
    body()
    wheel()
    spill()
    path = os.path.abspath(os.path.join(bs.OUT, "wagon.glb"))
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_normals=True, export_apply=True, export_texcoords=True,
        export_vertex_color="ACTIVE", export_materials="PLACEHOLDER", export_yup=True)
    print("wrote", path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    main()
