"""Builds the battlefield's architecture with Blender (bpy, run headless): walls, towers, gatehouses and
their doors, Punic and Greek houses, the fortlet, the Macedonian camp, temples, the sanctuary of Eryx,
the citadel of Lilybaeum, ruins, braziers, torches and the fleet's ships.

  game/assets/env/structures/arch.glb   one mesh per piece, named as below

Every piece is modelled in Godot's axes (x east, y up, z south) with its origin at the middle of its
footprint on the ground, and foundations running below y = 0 so it can stand on a slope. All pieces
share one material: each face keeps its texture layer in UV.x (see build_arch_textures.py; layer 9 means
"plain colour") and a tint in its vertex colour. view/arch.gdshader maps the textures in the piece's own
axes, so courses of stone stay level and roof tiles run down the roof whatever way a piece is turned.

Sizes follow the art direction: a hex is 4.5 m across, a man 1.8 m, curtain walls 6 m to the walk,
towers 10 to 12 m.

Run: python3 -I tools/art/env/build_structures.py
"""
import math
import os
import random

import bpy  # noqa: I001  (bpy must come first: it provides bmesh)
import bmesh
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env/structures")

# texture layers (build_arch_textures.py)
ASHLAR, MUD, WHITE, RUBBLE, LIME, WOOD, TILE, LEATHER = range(8)
FLAT = 9

# plain colours (layer FLAT)
DARK = (0.035, 0.03, 0.028)
BRONZE = (0.36, 0.25, 0.12)
IRON = (0.12, 0.11, 0.1)
ROPE = (0.55, 0.46, 0.33)
TERRA = (0.62, 0.32, 0.18)
CHAR = (0.08, 0.06, 0.05)
EARTH = (0.42, 0.34, 0.25)
PAINT_RED = (0.55, 0.12, 0.08)
PAINT_BLUE = (0.1, 0.16, 0.3)


def g2b(p) -> Vector:
    """Godot axes to Blender axes (glTF export turns them back)."""
    return Vector((p[0], -p[2], p[1]))


class Piece:
    """A mesh built from convex solids. Each solid keeps one texture layer and tint; its edges are
    bevelled unless it asks not to be, or the edge lies on a module end (so modules join seamlessly)."""

    def __init__(self, name: str, seed: int = 1) -> None:
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.col = self.bm.loops.layers.float_color.new("Col")
        self.bw = self.bm.edges.layers.float.new("bevel_weight_edge")
        self.rng = random.Random(seed)
        self.xf = Matrix.Identity(4)
        self.end_x = None

    def solid(self, pts, layer: int, tint=(1.0, 1.0, 1.0), bevel: bool = True, jitter: float = 0.0,
              layer_fn=None, smooth: bool = False, flag: float = 0.0) -> None:
        vs = [self.bm.verts.new(g2b(self.xf @ Vector(p))) for p in pts]
        res = bmesh.ops.convex_hull(self.bm, input=vs, use_existing_faces=False)
        loose = [v for v in res.get("geom_interior", []) + res.get("geom_unused", []) if isinstance(v, bmesh.types.BMVert)]
        if loose:
            bmesh.ops.delete(self.bm, geom=list(set(loose)), context="VERTS")
        faces = [f for f in res["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid]
        edges = list({e for f in faces for e in f.edges})
        bmesh.ops.dissolve_limit(self.bm, angle_limit=0.01, verts=[], edges=edges, delimit=set())
        vset = [v for v in vs if v.is_valid]
        faces = list({f for v in vset for f in v.link_faces})
        j = 1.0 + self.rng.uniform(-jitter, jitter)
        c = tuple(min(1.2, t * j) for t in tint)
        for f in faces:
            f.smooth = smooth
            ly = layer
            if layer_fn:
                n = f.normal
                ly = layer_fn(Vector((n.x, n.z, -n.y)))   # back to Godot axes
            for lp in f.loops:
                lp[self.uv].uv = (ly + 0.5, flag)
                lp[self.col] = (c[0], c[1], c[2], 1.0)
            for e in f.edges:
                w = 1.0 if bevel else 0.0
                if self.end_x is not None and w > 0:
                    a, b = e.verts[0].co, e.verts[1].co
                    if abs(abs(a.x) - self.end_x) < 1e-3 and abs(abs(b.x) - self.end_x) < 1e-3:
                        w = 0.0
                e[self.bw] = w

    def box(self, x0, x1, y0, y1, z0, z1, layer, tint=(1.0, 1.0, 1.0), bevel=True, jitter=0.0, flag=0.0) -> None:
        pts = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        self.solid(pts, layer, tint, bevel, jitter, flag=flag)

    def cyl(self, x, z, y0, y1, r0, r1, sides, layer, tint=(1.0, 1.0, 1.0), bevel=False, rings=None, smooth=False,
            a0=0.0) -> None:
        """a frustum, or with rings=[(y, r)...] a lathe, round the vertical axis at (x, z)"""
        rings = rings or [(y0, r0), (y1, r1)]
        pts = []
        for y, r in rings:
            if r <= 1e-4:
                pts.append((x, y, z))
                continue
            for k in range(sides):
                a = a0 + k / sides * math.tau
                pts.append((x + math.cos(a) * r, y, z + math.sin(a) * r))
        self.solid(pts, layer, tint, bevel, smooth=smooth)

    def beam(self, a, b, w, h, layer, tint=(1.0, 1.0, 1.0), bevel=False) -> None:
        """a square timber (or rope) from point a to point b"""
        a = Vector(a)
        b = Vector(b)
        d = (b - a).normalized()
        ref = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        u = d.cross(ref).normalized() * (w / 2)
        v = d.cross(u).normalized() * (h / 2)
        pts = [tuple(p + su * u + sv * v) for p in (a, b) for su in (-1, 1) for sv in (-1, 1)]
        self.solid(pts, layer, tint, bevel)

    def push(self, m: Matrix) -> Matrix:
        old = self.xf
        self.xf = self.xf @ m
        return old

    def finish(self, bevel_w: float = 0.05) -> bpy.types.Object:
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(MAT)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        me.color_attributes.active_color = me.color_attributes["Col"]
        if bevel_w > 0:
            md = ob.modifiers.new("bevel", "BEVEL")
            md.width = bevel_w
            md.segments = 1
            md.limit_method = "WEIGHT"
        return ob


def T(x=0.0, y=0.0, z=0.0) -> Matrix:
    return Matrix.Translation((x, y, z))


def RY(deg: float) -> Matrix:
    return Matrix.Rotation(math.radians(deg), 4, "Y")


def RX(deg: float) -> Matrix:
    return Matrix.Rotation(math.radians(deg), 4, "X")


def RZ(deg: float) -> Matrix:
    return Matrix.Rotation(math.radians(deg), 4, "Z")


# ------------------------------------------------------------------ walls

WALL_L = 4.0   # one curtain module; Godot stretches modules a little to fit each run


def merlon_row(p: Piece, x_list, y0, z0, z1, w, h, layer, cap_layer, cap=True) -> None:
    for x in x_list:
        p.box(x - w / 2, x + w / 2, y0, y0 + h, z0, z1, layer, jitter=0.03)
        if cap:
            p.box(x - w / 2 - 0.05, x + w / 2 + 0.05, y0 + h, y0 + h + 0.1, z0 - 0.04, z1 + 0.04, cap_layer)


def wall(style: str, lo: bool) -> None:
    """a curtain wall module from x -2 to 2; the battlements face +z (outside)"""
    p = Piece(f"wall_{style}{'_lo' if lo else ''}", 11)
    e = WALL_L / 2
    p.end_x = e
    if style == "P":
        # ashlar socle and lower wall, a string course, plastered mud brick above, lime coping
        p.box(-e, e, -3.0, 0.5, -1.62, 1.62, ASHLAR, (0.86, 0.84, 0.8))
        p.box(-e, e, 0.5, 3.0, -1.42, 1.42, ASHLAR)
        p.box(-e, e, 3.0, 3.22, -1.5, 1.5, ASHLAR, (1.05, 1.03, 1.0))
        p.box(-e, e, 3.22, 6.0, -1.38, 1.38, MUD)
        p.box(-e, e, 6.0, 6.18, -1.47, 1.47, WHITE, (0.93, 0.9, 0.84))
        p.box(-e, e, 6.18, 6.95, 0.98, 1.4, MUD)
        p.box(-e, e, 6.18, 6.62, -1.4, -1.12, MUD)
        if not lo:
            merlon_row(p, (-1.0, 1.0), 6.95, 0.98, 1.4, 1.0, 0.78, MUD, WHITE)
            # drain spouts under the coping, and putlog holes left from the scaffolding
            for x in (-1.3, 0.9):
                p.box(x - 0.09, x + 0.09, 5.78, 5.9, 1.38, 1.7, ASHLAR, (0.9, 0.88, 0.85), bevel=False)
            for x, y in ((-1.6, 4.3), (0.2, 4.6), (1.5, 4.2), (-0.6, 5.2)):
                p.box(x - 0.1, x + 0.1, y, y + 0.16, 1.37, 1.385, FLAT, DARK, bevel=False)
    else:
        # Elymian and Greek: rubble faced with polygonal limestone, an ashlar socle and coping
        p.box(-e, e, -3.0, 0.45, -1.5, 1.5, LIME, (0.82, 0.8, 0.76))
        p.box(-e, e, 0.45, 5.4, -1.28, 1.28, RUBBLE)
        p.box(-e, e, 5.4, 5.62, -1.36, 1.36, LIME)
        p.box(-e, e, 5.62, 6.3, 0.88, 1.28, RUBBLE)
        p.box(-e, e, 5.62, 6.0, -1.28, -1.02, RUBBLE)
        if not lo:
            merlon_row(p, (-1.0, 1.0), 6.3, 0.88, 1.28, 1.05, 0.72, LIME, LIME, cap=False)
    p.finish(0.04)


def tower_body(p: Piece, style: str, s: float, h: float, lo: bool, door: bool = True, cx: float = 0.0) -> None:
    """a square tower of half-width s with its battlements from height h, centred at x = cx"""
    old = p.push(T(cx, 0, 0))
    if style == "P":
        p.box(-s - 0.2, s + 0.2, -3.0, 0.7, -s - 0.2, s + 0.2, ASHLAR, (0.86, 0.84, 0.8))
        p.box(-s, s, 0.7, h * 0.44, -s, s, ASHLAR)
        p.box(-s - 0.12, s + 0.12, h * 0.44, h * 0.44 + 0.22, -s - 0.12, s + 0.12, ASHLAR, (1.05, 1.03, 1.0))
        p.box(-s + 0.04, s - 0.04, h * 0.44 + 0.22, h, -s + 0.04, s - 0.04, MUD)
        p.box(-s - 0.14, s + 0.14, h, h + 0.22, -s - 0.14, s + 0.14, WHITE, (0.93, 0.9, 0.84))
        body, cap = MUD, WHITE
    else:
        p.box(-s - 0.15, s + 0.15, -3.0, 0.5, -s - 0.15, s + 0.15, LIME, (0.82, 0.8, 0.76))
        p.box(-s, s, 0.5, h, -s, s, RUBBLE)
        if not lo:
            # limestone quoins, laid long and short up each corner
            y = 0.5
            k = 0
            while y < h - 0.3:
                for sx in (-1, 1):
                    for sz in (-1, 1):
                        lx = 0.95 if k % 2 == 0 else 0.5
                        lz = 0.5 if k % 2 == 0 else 0.95
                        x0, x1 = (s - lx, s + 0.03) if sx > 0 else (-s - 0.03, -s + lx)
                        z0, z1 = (s - lz, s + 0.03) if sz > 0 else (-s - 0.03, -s + lz)
                        p.box(x0, x1, y, y + 0.48, z0, z1, LIME, bevel=False, jitter=0.05)
                y += 0.5
                k += 1
        p.box(-s - 0.1, s + 0.1, h, h + 0.22, -s - 0.1, s + 0.1, LIME)
        body, cap = RUBBLE, LIME
    top = h + 0.22
    t = 0.42
    ph = 0.75
    for (x0, x1, z0, z1) in ((-s, s, s - t, s), (-s, s, -s, -s + t), (-s, -s + t, -s, s), (s - t, s, -s, s)):
        p.box(x0, x1, top, top + ph, z0, z1, body)
    if not lo:
        mw = 0.85
        for o in (-s + mw / 2, 0.0, s - mw / 2):
            for (x0, x1, z0, z1) in ((o - mw / 2, o + mw / 2, s - t, s), (o - mw / 2, o + mw / 2, -s, -s + t),
                                     (-s, -s + t, o - mw / 2, o + mw / 2), (s - t, s, o - mw / 2, o + mw / 2)):
                p.box(x0, x1, top + ph, top + ph + 0.75, z0, z1, body, jitter=0.03)
                if style == "P":
                    p.box(x0 - 0.04, x1 + 0.04, top + ph + 0.75, top + ph + 0.84, z0 - 0.04, z1 + 0.04, cap)
        # arrow slits and windows
        yw = h * 0.62
        for fz in (-1, 1):
            for o in (-s * 0.45, s * 0.45):
                p.box(o - 0.16, o + 0.16, yw, yw + 1.05, fz * s - 0.012, fz * s + 0.012, FLAT, DARK, bevel=False)
                p.box(o - 0.26, o + 0.26, yw + 1.05, yw + 1.2, fz * s - 0.05, fz * s + 0.05, cap, bevel=False)
        for fx in (-1, 1):
            p.box(fx * s - 0.012, fx * s + 0.012, yw, yw + 1.05, -0.16, 0.16, FLAT, DARK, bevel=False)
            p.box(fx * s - 0.012, fx * s + 0.012, h * 0.3, h * 0.3 + 0.8, -0.13, 0.13, FLAT, DARK, bevel=False)
    if door:
        # a door on the town side (-z) under a stone lintel
        lay = ASHLAR if style == "P" else LIME
        p.box(-0.55, 0.55, 0.65, 2.55, -s - 0.012, -s + 0.012, FLAT, DARK, bevel=False)
        p.box(-0.78, 0.78, 2.55, 2.85, -s - 0.08, -s + 0.1, lay)
        p.box(-0.78, -0.55, 0.65, 2.55, -s - 0.06, -s + 0.06, lay, bevel=False)
        p.box(0.55, 0.78, 0.65, 2.55, -s - 0.06, -s + 0.06, lay, bevel=False)
    p.xf = old


def tower(style: str, lo: bool) -> None:
    p = Piece(f"tower_{style}{'_lo' if lo else ''}", 21)
    tower_body(p, style, 2.6, 9.4 if style == "P" else 9.0, lo)
    p.finish(0.05)


# ------------------------------------------------------------------ gatehouse and doors

GATE_W = 1.9     # half-width of the passage
DOOR_H = 3.5
SPRING = 3.55    # the arch springs here


def gatehouse(style: str, lo: bool) -> None:
    """two towers astride the passage (x from -1.9 to 1.9), an arch on the outer face (+z) carrying the
    wall walk across; the doors hang just inside the arch and the passage is open to the sky behind"""
    p = Piece(f"gate_{style}{'_lo' if lo else ''}", 31)
    s = 2.3
    cx = GATE_W + s
    for sx in (-1, 1):
        tower_body(p, style, s, 10.4 if style == "P" else 10.0, lo, door=False, cx=sx * cx)
    lay_face = ASHLAR if style == "P" else LIME
    upper = MUD if style == "P" else RUBBLE
    R = GATE_W
    ring = 0.5
    top = 6.25
    zf0, zf1 = 0.85, 1.75
    n = 9
    for k in range(n):
        a0 = math.pi * k / n
        a1 = math.pi * (k + 1) / n
        poly = [(math.cos(a) * R, SPRING + math.sin(a) * R) for a in (a0, a1)]
        for a in (a0, a1):
            ca, sa = math.cos(a), math.sin(a)
            tx = (GATE_W / abs(ca)) if abs(ca) > 1e-6 else 1e9
            ty = (top - SPRING) / sa if sa > 1e-6 else 1e9
            t = min(tx, ty)
            poly.append((ca * t, SPRING + sa * t))
        for cxx, cyy in ((GATE_W, top), (-GATE_W, top)):
            ang = math.atan2(cyy - SPRING, cxx)
            if a0 < ang < a1:
                poly.append((cxx, cyy))
        pts = [(x, y, z) for (x, y) in poly for z in (zf0, zf1)]
        p.solid(pts, lay_face, (0.95, 0.93, 0.9), bevel=False)
        vp = [(math.cos(a) * r, SPRING + math.sin(a) * r, z) for a in (a0 + 0.01, a1 - 0.01) for r in (R - 0.02, R + ring) for z in (zf0 - 0.04, zf1 + 0.04)]
        p.solid(vp, lay_face, (1.03, 1.0, 0.96) if k % 2 else (0.98, 0.96, 0.92), bevel=True)
    # the timber tympanum filling the arch above the doors
    tym = [(math.cos(a) * (R - 0.02), SPRING + math.sin(a) * (R - 0.02), z) for a in [math.pi * i / 12 for i in range(13)] for z in (0.62, 0.78)]
    p.solid(tym, WOOD, (0.55, 0.45, 0.36), bevel=False)
    p.box(-R, R, SPRING - 0.2, SPRING + 0.02, 0.55, 0.85, WOOD, (0.6, 0.5, 0.4))
    for sx in (-1, 1):
        p.box(sx * GATE_W - 0.25, sx * GATE_W + 0.25, SPRING - 0.25, SPRING, zf0 - 0.06, zf1 + 0.06, lay_face, (1.04, 1.0, 0.95))
    # wall walk over the arch, battlements outside
    p.box(-GATE_W - 0.05, GATE_W + 0.05, top, top + 0.25, 0.1, 1.8, upper)
    p.box(-GATE_W, GATE_W, top + 0.25, top + 1.0, 1.36, 1.78, upper)
    if not lo:
        merlon_row(p, (-1.05, 1.05), top + 1.0, 1.36, 1.78, 0.95, 0.75, upper, WHITE if style == "P" else LIME, cap=style == "P")
    if style == "P":
        # a painted plaque over the arch
        p.box(-0.35, 0.35, 5.62, 6.05, 1.75, 1.8, FLAT, PAINT_RED, bevel=False)
    p.box(-GATE_W, GATE_W, -0.4, 0.06, 0.4, 1.0, lay_face, (0.8, 0.78, 0.75))
    p.finish(0.04)


def door(state: str) -> None:
    """one door leaf, hinged at x = 0 and closing toward +x, 3.5 m tall: intact, damaged or broken"""
    p = Piece(f"door_{state}", 41 + len(state))
    w = GATE_W - 0.02
    n = 7
    pw = w / n
    rng = random.Random(5)
    broken = {"intact": set(), "damaged": {2, 3, 5}, "broken": set(range(7))}[state]
    for i in range(n):
        x0 = i * pw + 0.006
        x1 = (i + 1) * pw - 0.006
        tint = (0.62 + rng.uniform(-0.06, 0.06), 0.5 + rng.uniform(-0.05, 0.05), 0.4)
        if i not in broken:
            p.box(x0, x1, 0.0, DOOR_H, -0.07, 0.07, WOOD, tint, bevel=False)
            continue
        if state == "damaged":
            gap0 = rng.uniform(1.0, 1.6)
            gap1 = gap0 + rng.uniform(0.6, 1.1)
            low = [(x0, 0, -0.07), (x1, 0, -0.07), (x0, 0, 0.07), (x1, 0, 0.07),
                   (x0, gap0 + rng.uniform(-0.2, 0.25), -0.07), (x1, gap0 + rng.uniform(-0.25, 0.2), 0.07),
                   (x0 + pw * 0.4, gap0 + 0.3, 0.0)]
            p.solid(low, WOOD, tint, bevel=False)
            high = [(x0, DOOR_H, -0.07), (x1, DOOR_H, -0.07), (x0, DOOR_H, 0.07), (x1, DOOR_H, 0.07),
                    (x0, gap1 + rng.uniform(-0.2, 0.2), 0.07), (x1, gap1 + rng.uniform(-0.2, 0.2), -0.07),
                    (x0 + pw * 0.6, gap1 - 0.3, 0.0)]
            p.solid(high, WOOD, tint, bevel=False)
        else:
            if i in (0, 1, 3, 6):
                y0 = DOOR_H - rng.uniform(0.7, 1.9)
                st = [(x0, DOOR_H, -0.07), (x1, DOOR_H, -0.07), (x0, DOOR_H, 0.07), (x1, DOOR_H, 0.07),
                      (x0, y0, 0.07), (x1, y0 + rng.uniform(-0.3, 0.3), -0.07), (x0 + pw * 0.5, y0 - 0.35, 0.0)]
                p.solid(st, WOOD, tint, bevel=False)
            if i in (0, 4, 6):
                y1 = rng.uniform(0.3, 0.9)
                st = [(x0, 0, -0.07), (x1, 0, -0.07), (x0, 0, 0.07), (x1, 0, 0.07),
                      (x0, y1, 0.07), (x1, y1 + 0.2, -0.07), (x0 + pw * 0.5, y1 + 0.3, 0.0)]
                p.solid(st, WOOD, tint, bevel=False)
    # battens on the inner face, bronze bands and studs on the outer face
    for k, y in enumerate((0.45, 1.75, 3.05)):
        if state == "broken" and y < 2.5:
            continue
        if state == "damaged" and k == 1:
            old = p.push(T(0, y, 0) @ RZ(-9))
            p.box(0.02, w * 0.55, -0.11, 0.11, -0.16, -0.07, WOOD, (0.5, 0.4, 0.32), bevel=False)
            p.xf = old
            continue
        p.box(0.02, w - 0.02, y - 0.11, y + 0.11, -0.16, -0.07, WOOD, (0.52, 0.42, 0.33), bevel=False)
        p.box(0.0, w, y - 0.06, y + 0.06, 0.07, 0.085, FLAT, BRONZE, bevel=False)
        for s in range(6):
            if state != "intact" and rng.random() < 0.4:
                continue
            xs = 0.15 + s * (w - 0.3) / 5
            p.box(xs - 0.035, xs + 0.035, y - 0.035, y + 0.035, 0.085, 0.11, FLAT, BRONZE, bevel=False)
    if state != "broken":
        p.box(0.0, w, 0.0, 0.3, 0.07, 0.09, FLAT, BRONZE, bevel=False)
    p.box(-0.06, 0.08, 0.0, DOOR_H + 0.05, -0.1, 0.1, WOOD, (0.45, 0.36, 0.29), bevel=False)
    p.finish(0)


def gate_debris() -> None:
    """splintered planks and fallen stones in the passage of a broken gate"""
    p = Piece("gate_debris", 51)
    rng = random.Random(9)
    for i in range(9):
        x = rng.uniform(-1.6, 1.6)
        z = rng.uniform(-1.2, 1.6)
        L = rng.uniform(0.6, 1.8)
        old = p.push(T(x, 0.04 + i * 0.012, z) @ RY(rng.uniform(0, 180)) @ RZ(rng.uniform(-8, 8)))
        p.box(-L / 2, L / 2, 0, 0.06, -0.13, 0.13, WOOD, (0.6, 0.48, 0.38), bevel=False)
        p.xf = old
    for i in range(7):
        x = rng.uniform(-1.7, 1.7)
        z = rng.uniform(-0.4, 2.2)
        sx = rng.uniform(0.3, 0.6)
        old = p.push(T(x, -0.1, z) @ RY(rng.uniform(0, 90)) @ RX(rng.uniform(-15, 15)))
        p.box(-sx / 2, sx / 2, 0, sx * 0.7, -sx * 0.4, sx * 0.4, ASHLAR, (0.9, 0.86, 0.8), jitter=0.06)
        p.xf = old
    p.finish(0.03)


# ------------------------------------------------------------------ houses

def house_punic(v: int) -> None:
    """a Punic house standing on a hex corner: whitewashed mud brick on a stone socle, a flat roof with a
    parapet; variants add an upper room and outside stair, an awning, jars and a reed screen on the roof"""
    rng = random.Random(100 + v)
    p = Piece(f"house_P{v}", 100 + v)
    w, d = [(1.05, 0.95), (1.15, 1.0), (1.2, 0.85), (1.0, 1.0)][v]
    h = [3.0, 3.2, 2.8, 3.1][v]
    wt = (1.0, 0.99, 0.95)
    p.box(-w - 0.04, w + 0.04, -1.2, 0.42, -d - 0.04, d + 0.04, ASHLAR, (0.82, 0.8, 0.76))
    p.box(-w, w, 0.42, h, -d, d, WHITE, wt)
    lip = 0.12
    for (x0, x1, z0, z1) in ((-w, w, d - lip, d), (-w, w, -d, -d + lip), (-w, -w + lip, -d, d), (w - lip, w, -d, d)):
        p.box(x0, x1, h, h + 0.32, z0, z1, WHITE, wt)
    p.box(w - 0.3, w - 0.18, h - 0.1, h + 0.02, d, d + 0.3, FLAT, TERRA, bevel=False)
    p.box(-0.32, 0.32, 0.42, 1.95, d - 0.01, d + 0.012, FLAT, DARK, bevel=False)
    p.box(-0.45, 0.45, 1.95, 2.1, d - 0.02, d + 0.06, WOOD, (0.5, 0.4, 0.32), bevel=False)
    for x in (-w * 0.6, w * 0.55):
        p.box(x - 0.13, x + 0.13, h - 0.85, h - 0.55, -d - 0.012, -d + 0.01, FLAT, DARK, bevel=False)
    p.box(w - 0.01, w + 0.012, h - 0.9, h - 0.6, -0.12, 0.12, FLAT, DARK, bevel=False)
    if v == 1:
        h2 = h + 2.2
        p.box(-w, 0.15, h, h2, -d, 0.2, WHITE, (0.97, 0.95, 0.9))
        for (x0, x1, z0, z1) in ((-w, 0.15, 0.2 - lip, 0.2), (-w, 0.15, -d, -d + lip), (-w, -w + lip, -d, 0.2), (0.15 - lip, 0.15, -d, 0.2)):
            p.box(x0, x1, h2, h2 + 0.28, z0, z1, WHITE, (0.97, 0.95, 0.9))
        p.box(-0.55, -0.1, h + 0.05, h + 1.6, 0.19, 0.212, FLAT, DARK, bevel=False)
        p.box(-0.3, -0.05, h + 1.2, h + 1.5, -d - 0.012, -d, FLAT, DARK, bevel=False)
        steps = 9
        for k in range(steps):
            y = 0.42 + (h - 0.42) * (k + 1) / steps
            z0 = -d + 0.05 + k * (2 * d - 0.2) / steps
            p.box(w, w + 0.55, 0.0, y, z0, z0 + (2 * d - 0.2) / steps + 0.02, WHITE, (0.9, 0.88, 0.83), bevel=False)
    if v == 2:
        for x in (-0.9, 0.9):
            p.box(x - 0.05, x + 0.05, 0.0, 2.3, d + 0.9, d + 1.0, WOOD, (0.55, 0.45, 0.35), bevel=False)
        p.box(-1.0, 1.0, 2.3, 2.38, d, d + 1.05, WOOD, (0.5, 0.4, 0.32), bevel=False)
        old = p.push(T(0, 2.4, d + 0.5) @ RX(-8))
        p.box(-1.05, 1.05, 0.0, 0.025, -0.55, 0.55, FLAT, (0.84, 0.74, 0.56), bevel=False, flag=1.0)
        p.xf = old
    if v in (0, 3):
        for k in range(3 if v == 0 else 2):
            x = -w + 0.4 + k * 0.38
            z = -d + 0.4 + rng.uniform(-0.05, 0.1)
            p.cyl(x, z, 0, 0, 0, 0, 8, FLAT, TERRA, rings=[(h, 0.08), (h + 0.18, 0.17), (h + 0.42, 0.16), (h + 0.55, 0.07)])
        if v == 3:
            for x in (0.2, w - 0.15):
                p.box(x - 0.04, x + 0.04, h, h + 1.3, d - 0.3, d - 0.22, WOOD, (0.5, 0.4, 0.3), bevel=False)
            p.box(0.2, w - 0.15, h + 1.25, h + 1.31, -0.2, d - 0.22, WOOD, (0.5, 0.4, 0.3), bevel=False)
            p.box(0.15, w - 0.1, h + 1.31, h + 1.34, -0.25, d - 0.18, FLAT, (0.8, 0.7, 0.5), bevel=False, flag=1.0)
    if v in (1, 3):
        # a band of red paint under the parapet, as at Kerkouane
        p.box(-w - 0.006, w + 0.006, h - 0.16, h - 0.04, -d - 0.006, d + 0.006, FLAT, (0.6, 0.18, 0.1), bevel=False)
    p.finish(0.035)


def house_greek(v: int) -> None:
    """a Greek or Elymian house: rubble socle, plastered walls, a tiled gable roof"""
    p = Piece(f"house_G{v}", 200 + v)
    w, d = [(1.1, 0.95), (1.2, 1.0), (1.0, 0.9), (1.15, 0.85)][v]
    h = [2.6, 2.9, 2.5, 2.7][v] + (1.6 if v == 1 else 0.0)
    plaster = [(0.97, 0.93, 0.85), (0.93, 0.86, 0.74), (0.99, 0.97, 0.92), (0.9, 0.84, 0.74)][v]
    p.box(-w - 0.05, w + 0.05, -1.2, 0.5, -d - 0.05, d + 0.05, RUBBLE, (0.9, 0.88, 0.84))
    p.box(-w, w, 0.5, h, -d, d, WHITE if v != 3 else MUD, plaster)
    ov = 0.18
    rh = 0.78
    pts = [(sx * (w + ov), h - 0.04, sz * (d + ov)) for sx in (-1, 1) for sz in (-1, 1)] + \
          [(sx * (w + ov), h + rh, 0.0) for sx in (-1, 1)] + \
          [(sx * (w + ov), h + 0.08, sz * (d + ov)) for sx in (-1, 1) for sz in (-1, 1)]
    p.solid(pts, TILE, (1.0, 0.95, 0.92), bevel=False, layer_fn=lambda n: WHITE if abs(n.x) > 0.8 else (TILE if n.y > 0 else WOOD))
    p.box(-w - ov, w + ov, h + rh - 0.04, h + rh + 0.06, -0.08, 0.08, TILE, (0.85, 0.78, 0.72), bevel=False)
    p.box(-0.3, 0.3, 0.5, 1.95, d - 0.01, d + 0.012, FLAT, DARK, bevel=False)
    p.box(-0.42, 0.42, 1.95, 2.08, d - 0.02, d + 0.06, LIME, bevel=False)
    for x in (-w * 0.55, w * 0.55):
        p.box(x - 0.14, x + 0.14, h - 0.85, h - 0.45, -d - 0.012, -d + 0.01, FLAT, DARK, bevel=False)
    if v == 1:
        for x in (-w * 0.5, w * 0.5):
            p.box(x - 0.15, x + 0.15, h - 1.0, h - 0.55, d - 0.01, d + 0.012, FLAT, DARK, bevel=False)
            p.box(x - 0.2, x + 0.2, h - 1.08, h - 1.0, d - 0.02, d + 0.1, WOOD, (0.5, 0.4, 0.3), bevel=False)
    if v == 2:
        for x in (-0.85, 0.85):
            p.cyl(x, d + 0.8, 0.0, 2.05, 0.07, 0.06, 6, WOOD, (0.55, 0.45, 0.35))
        pts = [(sx * 1.05, 2.05, d + 0.98) for sx in (-1, 1)] + [(sx * 1.05, 2.45, d) for sx in (-1, 1)] + \
              [(sx * 1.05, 2.12, d + 0.98) for sx in (-1, 1)] + [(sx * 1.05, 2.52, d) for sx in (-1, 1)]
        p.solid(pts, TILE, (0.95, 0.9, 0.88), bevel=False, layer_fn=lambda n: TILE if n.y > 0.2 else WOOD)
    if v == 0:
        p.cyl(0, 0, 0, 0, 0, 0, 8, FLAT, TERRA, rings=[(0.0, 0.1), (0.25, 0.22), (0.6, 0.2), (0.75, 0.08)], a0=0.0)
    p.finish(0.035)


# ------------------------------------------------------------------ the fortlet

HR = 2.6   # hex radius


def hex_vert(i: int, r: float = HR) -> tuple:
    """corner i of a pointy-top hex in (x, z)"""
    a = math.radians(60 * i - 30)
    return (math.cos(a) * r, math.sin(a) * r)


def fort(style: str) -> None:
    """a small fort filling one hex: a ring wall on five sides, the gate on the side between corners 1
    and 2 (+z), and square towers at three corners"""
    p = Piece(f"fort_{style}", 61)
    R = 2.55
    wt = 0.55
    wh = 2.7
    body = MUD if style == "P" else RUBBLE
    base = ASHLAR if style == "P" else LIME
    cap = WHITE if style == "P" else LIME
    for i in range(6):
        a = hex_vert(i, R)
        b = hex_vert(i + 1, R)
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        L = math.dist(a, b) + 0.3
        frame = T(mx, 0, mz) @ RY(-ang)
        old = p.push(frame)
        if i == 1:
            for sx in (-1, 1):
                p.box(sx * 0.95 - 0.33, sx * 0.95 + 0.33, -1.5, wh + 0.4, -wt / 2, wt / 2, base)
            p.box(-1.3, 1.3, wh - 0.2, wh + 0.1, -wt / 2 - 0.05, wt / 2 + 0.05, WOOD, (0.55, 0.45, 0.35))
            for sx in (-1, 1):
                p.xf = old @ frame @ T(sx * 0.62, 0, -wt / 2) @ RY(sx * 70)
                p.box(-0.62 if sx > 0 else 0.0, 0.0 if sx > 0 else 0.62, 0, 2.2, -0.05, 0.05, WOOD, (0.6, 0.48, 0.38), bevel=False)
        else:
            p.box(-L / 2, L / 2, -1.5, 0.6, -wt / 2 - 0.08, wt / 2 + 0.08, base, (0.86, 0.84, 0.8))
            p.box(-L / 2, L / 2, 0.6, wh, -wt / 2, wt / 2, body)
            p.box(-L / 2, L / 2, wh, wh + 0.1, -wt / 2 - 0.04, wt / 2 + 0.04, cap, (0.93, 0.9, 0.85))
            for k in range(3):
                x = -L / 2 + 0.35 + k * (L - 0.7) / 2
                p.box(x - 0.28, x + 0.28, wh + 0.1, wh + 0.65, wt / 2 - 0.22, wt / 2, body, jitter=0.03)
        p.xf = old
    for i in (0, 3, 5):
        x, z = hex_vert(i, R)
        old = p.push(T(x, 0, z) @ RY(-(60 * i - 30)))
        s = 0.8
        p.box(-s - 0.1, s + 0.1, -1.5, 0.6, -s - 0.1, s + 0.1, base, (0.86, 0.84, 0.8))
        p.box(-s, s, 0.6, 4.6, -s, s, body)
        p.box(-s - 0.08, s + 0.08, 4.6, 4.75, -s - 0.08, s + 0.08, cap, (0.93, 0.9, 0.85))
        for (x0, x1, z0, z1) in ((-s, s, s - 0.22, s), (-s, s, -s, -s + 0.22), (-s, -s + 0.22, -s, s), (s - 0.22, s, -s, s)):
            p.box(x0, x1, 4.75, 5.15, z0, z1, body)
        for ox in (-s + 0.25, s - 0.25):
            for oz in (-s + 0.25, s - 0.25):
                p.box(ox - 0.25, ox + 0.25, 5.15, 5.6, oz - 0.25, oz + 0.25, body, jitter=0.03)
        p.box(s - 0.01, s + 0.012, 3.0, 3.7, -0.1, 0.1, FLAT, DARK, bevel=False)
        p.xf = old
    p.finish(0.03)


# ------------------------------------------------------------------ the camp

def tent(v: int) -> None:
    """a Macedonian leather tent: a ridge tent of sewn goatskins on two poles with low side walls, guy
    ropes and pegs. v 1 is an officer's tent with an awning before the door (+x)"""
    p = Piece(f"tent_{v}", 70 + v)
    L = 1.35 if v == 0 else 1.7
    W = 0.95 if v == 0 else 1.15
    H = 1.75 if v == 0 else 2.15
    wall = 0.45
    tint = (0.92, 0.84, 0.72) if v == 0 else (0.98, 0.92, 0.8)
    dim = (tint[0] * 0.88, tint[1] * 0.88, tint[2] * 0.88)
    for sz in (-1, 1):
        pts = [(sx * L, H, 0.0) for sx in (-1, 1)] + [(sx * L, wall, sz * W) for sx in (-1, 1)] + \
              [(sx * L, H - 0.04, sz * 0.03) for sx in (-1, 1)] + [(sx * L, wall - 0.03, sz * (W - 0.04)) for sx in (-1, 1)]
        p.solid(pts, LEATHER, tint, bevel=False)
        p.box(-L, L, 0.0, wall, sz * W - 0.02, sz * W + 0.02, LEATHER, dim, bevel=False)
    back = [(-L + dx, y, z) for dx in (0.0, 0.03) for (y, z) in ((0.0, -W), (0.0, W), (wall, -W), (wall, W), (H, 0.0))]
    p.solid(back, LEATHER, tint, bevel=False)
    front = [(L - 0.02, 0.0, -W * 0.55), (L - 0.02, 0.0, W * 0.55), (L - 0.02, H * 0.85, -0.05), (L - 0.02, H * 0.85, 0.05),
             (L - 0.05, 0.0, -W * 0.55), (L - 0.05, 0.0, W * 0.55)]
    p.solid(front, FLAT, DARK, bevel=False)
    for sz in (-1, 1):
        fl = [(L, 0.0, sz * W), (L, wall, sz * W), (L, H, 0.0), (L, 0.0, sz * W * 0.55), (L, H * 0.85, sz * 0.05),
              (L + 0.03, 0.0, sz * W), (L + 0.03, wall, sz * W), (L + 0.03, H, 0.0)]
        p.solid(fl, LEATHER, (tint[0] * 0.95, tint[1] * 0.93, tint[2] * 0.9), bevel=False)
    for k in range(1, 4):
        x = -L + k * 2 * L / 4
        for sz in (-1, 1):
            p.beam((x, H + 0.005, 0.0), (x, wall + 0.005, sz * (W + 0.005)), 0.03, 0.012, FLAT, (0.45, 0.36, 0.27))
    for sx in (-1, 1):
        p.box(sx * L - 0.04, sx * L + 0.04, 0.0, H + 0.22, -0.04, 0.04, WOOD, (0.5, 0.4, 0.3), bevel=False)
        top = (sx * (L + 0.04), H + 0.12, 0.0)
        peg = (sx * (L + 1.0), 0.02, 0.0)
        p.beam(top, peg, 0.022, 0.022, FLAT, ROPE)
        p.box(peg[0] - 0.03, peg[0] + 0.03, -0.05, 0.14, -0.03, 0.03, WOOD, (0.55, 0.45, 0.35), bevel=False)
        for sz in (-1, 1):
            e = (sx * L * 0.7, wall + 0.02, sz * W)
            pg = (sx * L * 0.85, 0.02, sz * (W + 0.75))
            p.beam(e, pg, 0.018, 0.018, FLAT, ROPE)
            p.box(pg[0] - 0.025, pg[0] + 0.025, -0.05, 0.12, pg[2] - 0.025, pg[2] + 0.025, WOOD, (0.55, 0.45, 0.35), bevel=False)
    if v == 1:
        for sz in (-1, 1):
            p.box(L + 1.05, L + 1.12, 0.0, H * 0.82, sz * 0.75 - 0.035, sz * 0.75 + 0.035, WOOD, (0.5, 0.4, 0.3), bevel=False)
        aw = [(L + dx, H * (0.92 if dx == 0 else 0.8) + dy, sz * 0.85) for dx in (0.0, 1.15) for dy in (0.0, 0.03) for sz in (-1, 1)]
        p.solid(aw, LEATHER, (1.0, 0.95, 0.85), bevel=False)
        p.box(L + 0.3, L + 0.7, 0.0, 0.42, -0.55, -0.15, WOOD, (0.55, 0.42, 0.32))
        p.box(L + 0.25, L + 0.6, 0.0, 0.4, 0.2, 0.6, WOOD, (0.4, 0.3, 0.22))
        p.box(L + 0.24, L + 0.61, 0.33, 0.37, 0.19, 0.61, FLAT, BRONZE, bevel=False)
    p.finish(0)


def palisade() -> None:
    """2.6 m of sharpened stakes on an earth bank; the ditch side is +z"""
    p = Piece("palisade", 81)
    rng = random.Random(3)
    L = 1.3
    bank = [(sx * L, 0.0, sz * 0.75) for sx in (-1, 1) for sz in (-1, 1)] + [(sx * L, 0.45, sz * 0.25) for sx in (-1, 1) for sz in (-1, 1)] + \
           [(sx * L, -0.4, sz * 0.9) for sx in (-1, 1) for sz in (-1, 1)]
    p.solid(bank, FLAT, EARTH, bevel=False)
    n = 11
    for k in range(n):
        x = -L + (k + 0.5) * 2 * L / n
        h = rng.uniform(1.55, 1.85)
        r = 0.075
        lean = rng.uniform(-0.04, 0.04)
        ring = [i * math.tau / 5 for i in range(5)]
        p.solid([(x + math.cos(a) * r + lean, 0.1, math.sin(a) * r) for a in ring] +
                [(x + math.cos(a) * r * 0.9 + lean * 2, h, math.sin(a) * r * 0.9 + 0.03) for a in ring] +
                [(x + lean * 2, h + 0.22, 0.03)], WOOD, (0.62 + rng.uniform(-0.06, 0.06), 0.5, 0.38), bevel=False)
    p.box(-L, L, 1.05, 1.12, 0.07, 0.13, WOOD, (0.5, 0.4, 0.3), bevel=False)
    p.finish(0)


def camp_gear() -> None:
    """a stack of sarissas, shields on a rack, the hearth ring with charred logs, a water jar"""
    p = Piece("camp_gear", 91)
    rng = random.Random(4)
    for k in range(7):
        a = k / 7 * math.tau
        base = Vector((math.cos(a) * 0.55, 0.0, math.sin(a) * 0.55))
        top = Vector((math.cos(a + 2.5) * 0.06, 4.6 + rng.uniform(-0.3, 0.3), math.sin(a + 2.5) * 0.06))
        p.beam(tuple(base), tuple(top), 0.035, 0.035, WOOD, (0.6, 0.48, 0.36))
        tip = top + (top - base).normalized() * 0.35
        p.beam(tuple(top), tuple(tip), 0.045, 0.02, FLAT, IRON)
    rack = T(1.25, 0, 0.2) @ RY(30)
    old = p.push(rack)
    p.box(-0.7, 0.7, 0.75, 0.82, -0.03, 0.03, WOOD, (0.5, 0.4, 0.3), bevel=False)
    for x in (-0.68, 0.68):
        p.box(x - 0.03, x + 0.03, 0.0, 0.85, -0.03, 0.03, WOOD, (0.5, 0.4, 0.3), bevel=False)
    for k, x in enumerate((-0.42, 0.05, 0.5)):
        p.xf = old @ rack @ T(x, 0.47, 0.1) @ RX(-14)
        ring = [(math.cos(a) * 0.45, math.sin(a) * 0.45, z) for a in [i * math.tau / 14 for i in range(14)] for z in (-0.03, 0.03)]
        p.solid(ring, FLAT, BRONZE if k != 1 else (0.42, 0.1, 0.12), bevel=False)
    p.xf = old
    hx, hz = -1.1, 0.6
    for k in range(9):
        a = k / 9 * math.tau
        cx, cz = hx + math.cos(a) * 0.45, hz + math.sin(a) * 0.45
        p.box(cx - 0.1, cx + 0.1, -0.05, 0.13, cz - 0.08, cz + 0.08, ASHLAR, (0.7, 0.66, 0.6), jitter=0.1)
    p.cyl(hx, hz, -0.02, 0.03, 0.4, 0.4, 10, FLAT, (0.12, 0.1, 0.09))
    for k in range(4):
        a = k / 4 * math.pi + 0.3
        p.beam((hx + math.cos(a) * 0.38, 0.06, hz + math.sin(a) * 0.38), (hx - math.cos(a) * 0.3, 0.16, hz - math.sin(a) * 0.3), 0.09, 0.09, FLAT, CHAR)
    p.cyl(-0.3, -1.2, 0, 0, 0, 0, 9, FLAT, TERRA, rings=[(0.0, 0.12), (0.3, 0.28), (0.75, 0.26), (0.92, 0.1), (1.0, 0.12)])
    p.finish(0.02)


def standard() -> None:
    """the company standard: a tall pole with a crossbar and a gilt finial; the cloth hangs from y 3.9"""
    p = Piece("standard", 95)
    p.cyl(0, 0, -0.3, 4.2, 0.045, 0.035, 6, WOOD, (0.5, 0.38, 0.28))
    p.box(-0.75, 0.75, 3.85, 3.92, -0.03, 0.03, WOOD, (0.5, 0.38, 0.28), bevel=False)
    p.cyl(0, 0, 0, 0, 0, 0, 8, FLAT, (0.75, 0.55, 0.2), rings=[(4.2, 0.05), (4.32, 0.11), (4.42, 0.06), (4.52, 0.0)])
    p.finish(0)


def banner_cloth() -> None:
    """a hanging cloth 1.4 wide and 1.7 long, top edge at y 0; flag 1 lets the shader sway it"""
    p = Piece("banner", 96)
    n = 5
    for k in range(n):
        p.box(-0.7, 0.7, -(k + 1) * 1.7 / n, -k * 1.7 / n, -0.012, 0.012, FLAT, (1, 1, 1), bevel=False, flag=1.0)
    p.finish(0)


# ------------------------------------------------------------------ temples

def column(p: Piece, x: float, z: float, h: float, r: float, sides: int = 20) -> None:
    """a Doric column: a shaft with entasis (twenty flat faces read as flutes), echinus and abacus"""
    rings = []
    for i in range(5):
        t = i / 4
        rings.append((t * h * 0.86, r * (1.0 - 0.2 * t + 0.06 * math.sin(t * math.pi))))
    p.cyl(x, z, 0, 0, 0, 0, sides, LIME, (1.02, 1.0, 0.95), rings=rings)
    p.cyl(x, z, 0, 0, 0, 0, 12, LIME, (1.04, 1.02, 0.97), rings=[(h * 0.86, r * 0.8), (h * 0.9, r * 1.12), (h * 0.93, r * 1.12)])
    p.box(x - r * 1.18, x + r * 1.18, h * 0.93, h, z - r * 1.18, z + r * 1.18, LIME, (1.04, 1.02, 0.97))


def temple_body(p: Piece, nx: int, nz: int, sp: float, ch: float, cr: float, peri: bool, steps: int = 3) -> None:
    """a Doric temple, long axis along x and front at +x, nz columns across the front"""
    hw = (nz - 1) * sp / 2 + cr * 1.6
    hl = (nx - 1) * sp / 2 + cr * 1.6
    sh = 0.22 * (cr / 0.45)
    p.box(-hl - steps * sh - 0.3, hl + steps * sh + 0.3, -2.5, 0.0, -hw - steps * sh - 0.3, hw + steps * sh + 0.3, LIME, (0.84, 0.82, 0.78))
    for k in range(steps):
        o = (steps - k) * sh
        p.box(-hl - o, hl + o, k * sh, (k + 1) * sh, -hw - o, hw + o, LIME, (0.96 + k * 0.02, 0.94 + k * 0.02, 0.9))
    y0 = steps * sh
    cols = []
    if peri:
        for i in range(nx):
            x = -hl + cr * 1.6 + i * sp
            cols += [(x, -hw + cr * 1.6), (x, hw - cr * 1.6)]
        for j in range(1, nz - 1):
            z = -hw + cr * 1.6 + j * sp
            cols += [(-hl + cr * 1.6, z), (hl - cr * 1.6, z)]
    else:
        for j in range(nz):
            cols.append((hl - cr * 1.6, -hw + cr * 1.6 + j * sp))
    old = p.push(T(0, y0, 0))
    for (x, z) in cols:
        column(p, x, z, ch, cr)
    p.xf = old
    # cella with a dark doorway toward the front
    back = sp * 1.3 if peri else sp * 1.1
    cl = hl - back
    cw = hw - (sp * 0.95 if peri else cr * 1.6)
    front = cl if peri else hl - sp * 1.0
    p.box(-cl, front, y0, y0 + ch, -cw, cw, LIME, (1.0, 0.97, 0.92))
    p.box(front - 0.01, front + 0.012, y0, y0 + ch * 0.62, -cw * 0.35, cw * 0.35, FLAT, DARK, bevel=False)
    # entablature: architrave, a frieze with dark blue triglyphs over a red band, cornice
    ea = y0 + ch
    p.box(-hl, hl, ea, ea + cr * 1.15, -hw, hw, LIME, (1.03, 1.0, 0.95))
    fr0 = ea + cr * 1.15
    fr1 = fr0 + cr * 1.2
    p.box(-hl + 0.04, hl - 0.04, fr0, fr1, -hw + 0.04, hw - 0.04, LIME, (0.98, 0.95, 0.9))
    p.box(-hl - 0.01, hl + 0.01, fr0 - 0.06, fr0, -hw - 0.01, hw + 0.01, FLAT, PAINT_RED, bevel=False)
    tw = cr * 0.75
    for i in range((nx - 1) * 2 + 1):
        x = -hl + cr * 1.6 + i * sp / 2
        for sz in (-1, 1):
            p.box(x - tw / 2, x + tw / 2, fr0, fr1, sz * hw - 0.03, sz * hw + 0.03, FLAT, PAINT_BLUE, bevel=False)
    for j in range((nz - 1) * 2 + 1):
        z = -hw + cr * 1.6 + j * sp / 2
        for sx in (-1, 1):
            p.box(sx * hl - 0.03, sx * hl + 0.03, fr0, fr1, z - tw / 2, z + tw / 2, FLAT, PAINT_BLUE, bevel=False)
    p.box(-hl - 0.18, hl + 0.18, fr1, fr1 + cr * 0.45, -hw - 0.18, hw + 0.18, LIME, (1.05, 1.02, 0.97))
    rt = fr1 + cr * 0.45
    rh = hw * 0.28
    ov = 0.18
    roof = [(sx * (hl + ov), rt, sz * (hw + ov)) for sx in (-1, 1) for sz in (-1, 1)] + [(sx * (hl + ov), rt + rh, 0.0) for sx in (-1, 1)] + \
           [(sx * (hl + ov), rt + 0.1, sz * (hw + ov)) for sx in (-1, 1) for sz in (-1, 1)]
    p.solid(roof, TILE, (1.0, 0.95, 0.92), bevel=False, layer_fn=lambda n: LIME if abs(n.x) > 0.8 else TILE)
    # painted tympana, set back under the raking cornices
    for sx in (-1, 1):
        tym = [(sx * (hl + d), rt, sz * (hw - 0.1)) for d in (0.02, -0.12) for sz in (-1, 1)] + [(sx * (hl + d), rt + rh - 0.12, 0.0) for d in (0.02, -0.12)]
        p.solid(tym, FLAT, (0.42, 0.13, 0.09), bevel=False)
        for sz in (-1, 1):
            p.beam((sx * (hl + 0.1), rt + 0.05, sz * (hw + 0.1)), (sx * (hl + 0.1), rt + rh + 0.02, 0.0), 0.3, 0.16, LIME, (1.05, 1.02, 0.97))
        p.box(sx * (hl + 0.1) - 0.12, sx * (hl + 0.1) + 0.12, rt + rh, rt + rh + 0.5, -0.12, 0.12, FLAT, (0.7, 0.52, 0.2), bevel=False)
    p.box(-hl - ov, hl + ov, rt + rh - 0.04, rt + rh + 0.07, -0.09, 0.09, TILE, (0.85, 0.78, 0.72), bevel=False)


def temple_small() -> None:
    """a small prostyle shrine for a temple hex: four columns, front at +x, an altar before it"""
    p = Piece("temple_small", 111)
    temple_body(p, nx=3, nz=4, sp=1.0, ch=3.3, cr=0.24, peri=False, steps=3)
    p.box(2.95, 3.55, -0.5, 0.95, -0.35, 0.35, LIME, (1.0, 0.96, 0.9))
    p.box(2.9, 3.6, 0.95, 1.05, -0.4, 0.4, LIME, (1.05, 1.0, 0.95))
    p.finish(0.03)


def sanctuary_eryx() -> None:
    """the sanctuary of the Lady of Eryx: a hexastyle Doric temple (front +x) inside a walled temenos
    whose gateway faces +z, a great altar before the temple, statues on bases"""
    p = Piece("eryx_sanctuary", 121)
    old = p.push(T(-1.5, 0, -2.6))
    temple_body(p, nx=11, nz=6, sp=1.62, ch=5.2, cr=0.46, peri=True, steps=3)
    p.xf = old
    p.box(8.2, 10.4, -1.0, 1.0, -3.6, -1.6, LIME, (0.98, 0.95, 0.9))
    p.box(8.05, 10.55, 1.0, 1.15, -3.75, -1.45, LIME, (1.05, 1.0, 0.95))
    for k in range(3):
        p.box(7.6 - k * 0.3, 8.2, -1.0, 0.33 * (k + 1), -3.4, -1.8, LIME, (0.95, 0.92, 0.88), bevel=False)
    for (x, z) in ((7.5, 2.0), (-9.0, 3.2), (3.5, 4.6)):
        p.box(x - 0.45, x + 0.45, -0.8, 1.1, z - 0.45, z + 0.45, LIME, (1.0, 0.97, 0.92))
        p.cyl(x, z, 0, 0, 0, 0, 8, FLAT, (0.22, 0.28, 0.22), rings=[(1.1, 0.24), (2.0, 0.2), (2.6, 0.18), (2.75, 0.12), (3.0, 0.0)])
    X, Z = 12.0, 8.6
    wh = 2.1
    t = 0.6
    segs = [((-X, -Z), (X, -Z)), ((X, -Z), (X, Z)), ((-X, Z), (-X, -Z)), ((-X, Z), (-1.6, Z)), ((1.6, Z), (X, Z))]
    for (a, b) in segs:
        x0, x1 = min(a[0], b[0]) - t / 2, max(a[0], b[0]) + t / 2
        z0, z1 = min(a[1], b[1]) - t / 2, max(a[1], b[1]) + t / 2
        p.box(x0, x1, -2.0, wh, z0, z1, RUBBLE)
        p.box(x0 - 0.06, x1 + 0.06, wh, wh + 0.16, z0 - 0.06, z1 + 0.06, LIME)
    for sx in (-1, 1):
        p.box(sx * 1.6 - 0.35, sx * 1.6 + 0.35, -1.0, 3.6, Z - 0.8, Z + 0.8, LIME, (1.0, 0.97, 0.92))
    old = p.push(T(0, 0, Z))
    for x in (-0.7, 0.7):
        column(p, x, 0.75, 3.2, 0.22, 16)
        column(p, x, -0.75, 3.2, 0.22, 16)
    p.xf = old
    p.box(-2.0, 2.0, 3.2, 3.75, Z - 1.0, Z + 1.0, LIME, (1.03, 1.0, 0.95))
    roof = [(sx * 2.15, 3.75, Z + sz * 1.1) for sx in (-1, 1) for sz in (-1, 1)] + [(0.0, 4.45, Z + sz * 1.1) for sz in (-1, 1)]
    p.solid(roof, TILE, bevel=False, layer_fn=lambda n: LIME if abs(n.z) > 0.8 else TILE)
    p.box(-X + 0.3, X - 0.3, -0.6, 0.06, 1.8, Z - 0.3, LIME, (0.8, 0.78, 0.74), bevel=False)
    p.finish(0.04)


def citadel() -> None:
    """the citadel of Lilybaeum: a tall square keep with corner turrets on a battered ashlar base,
    plastered mud brick above, its great door toward +x"""
    p = Piece("citadel", 131)
    s = 4.6
    h = 12.5
    p.box(-s - 0.3, s + 0.3, -3.0, 1.0, -s - 0.3, s + 0.3, ASHLAR, (0.84, 0.82, 0.78))
    p.solid([(sx * (s + 0.25), 1.0, sz * (s + 0.25)) for sx in (-1, 1) for sz in (-1, 1)] +
            [(sx * s, 5.6, sz * s) for sx in (-1, 1) for sz in (-1, 1)], ASHLAR, bevel=True)
    p.box(-s - 0.12, s + 0.12, 5.6, 5.85, -s - 0.12, s + 0.12, ASHLAR, (1.06, 1.03, 1.0))
    p.box(-s + 0.05, s - 0.05, 5.85, h, -s + 0.05, s - 0.05, MUD, (1.02, 1.0, 0.96))
    p.box(-s - 0.16, s + 0.16, h, h + 0.25, -s - 0.16, s + 0.16, WHITE, (0.93, 0.9, 0.84))
    top = h + 0.25
    t = 0.45
    for (x0, x1, z0, z1) in ((-s, s, s - t, s), (-s, s, -s, -s + t), (-s, -s + t, -s, s), (s - t, s, -s, s)):
        p.box(x0, x1, top, top + 0.8, z0, z1, MUD)
    for k in range(6):
        o = -s + 1.3 + k * (2 * s - 2.6) / 5
        for (x0, x1, z0, z1) in ((o - 0.42, o + 0.42, s - t, s), (o - 0.42, o + 0.42, -s, -s + t), (-s, -s + t, o - 0.42, o + 0.42), (s - t, s, o - 0.42, o + 0.42)):
            p.box(x0, x1, top + 0.8, top + 1.55, z0, z1, MUD, jitter=0.03)
            p.box(x0 - 0.04, x1 + 0.04, top + 1.55, top + 1.64, z0 - 0.04, z1 + 0.04, WHITE)
    for sx in (-1, 1):
        for sz in (-1, 1):
            old = p.push(T(sx * (s - 0.6), 0, sz * (s - 0.6)))
            tower_body(p, "P", 1.35, h + 3.0, False, door=False)
            p.xf = old
    for k in range(4):
        o = -s + 2.1 + k * (2 * s - 4.2) / 3
        for y in (7.2, 9.8):
            for f in (-1, 1):
                p.box(o - 0.2, o + 0.2, y, y + 1.15, f * s - 0.012, f * s + 0.012, FLAT, DARK, bevel=False)
                p.box(f * s - 0.012, f * s + 0.012, y, y + 1.15, o - 0.2, o + 0.2, FLAT, DARK, bevel=False)
    p.box(-s - 0.01, s + 0.01, h - 0.55, h - 0.3, -s - 0.01, s + 0.01, FLAT, (0.55, 0.15, 0.1), bevel=False)
    # the great door toward +x under a stepped lintel, with steps up to it
    p.box(s + 0.1, s + 0.13, 1.0, 4.2, -0.9, 0.9, FLAT, DARK, bevel=False)
    for k, (w, y) in enumerate(((1.25, 4.2), (1.05, 4.55), (0.85, 4.85))):
        p.box(s + 0.05, s + 0.5 - k * 0.1, y, y + 0.35, -w, w, ASHLAR, (1.05, 1.02, 0.98))
    for sz in (-1, 1):
        p.box(s + 0.05, s + 0.45, 1.0, 4.2, sz * 0.9 - 0.18, sz * 0.9 + 0.18, ASHLAR, bevel=False)
    for k in range(4):
        p.box(s + 0.3 + k * 0.4, s + 0.7 + k * 0.4, -1.0, 1.0 - k * 0.25, -1.4, 1.4, ASHLAR, (0.9, 0.88, 0.84), bevel=False)
    p.finish(0.05)


# ------------------------------------------------------------------ ruins

def ruin() -> None:
    """a fallen shrine: broken column stumps, drums in the grass, wall stubs and scattered blocks"""
    p = Piece("ruin", 141)
    rng = random.Random(8)
    for (x, z, h) in ((-1.6, -1.0, 2.1), (-0.7, -1.7, 0.8), (1.5, -1.1, 1.5)):
        p.box(x - 0.42, x + 0.42, -0.5, 0.2, z - 0.42, z + 0.42, LIME, (0.82, 0.8, 0.76))
        p.cyl(x, z, 0, 0, 0, 0, 16, LIME, (0.95, 0.92, 0.86), rings=[(0.2, 0.3), (0.2 + h * 0.5, 0.285), (0.2 + h, 0.27)])
        ring = [i * math.tau / 7 for i in range(7)]
        p.solid([(x + math.cos(a) * 0.27, 0.2 + h, z + math.sin(a) * 0.27) for a in ring] +
                [(x + 0.1, 0.2 + h + 0.28, z - 0.05), (x - 0.12, 0.2 + h + 0.12, z + 0.1)], LIME, (0.95, 0.92, 0.86), bevel=False)
    for (x, z, a) in ((0.4, 1.6, 20), (1.9, 0.6, 75), (-1.8, 1.2, 140)):
        old = p.push(T(x, 0.24, z) @ RY(a) @ RZ(90))
        p.cyl(0, 0, -0.35, 0.35, 0.29, 0.29, 16, LIME, (0.92, 0.9, 0.85))
        p.xf = old
    for (x0, x1, z0, z1, h) in ((-2.1, -0.2, 1.9, 2.4, 1.2), (-2.4, -1.9, -0.2, 1.9, 0.7), (0.6, 2.0, 2.1, 2.5, 0.5)):
        p.box(x0, x1, -0.6, h, z0, z1, RUBBLE, (0.9, 0.88, 0.84))
        for k in range(3):
            xx = rng.uniform(x0, x1)
            zz = rng.uniform(z0, z1)
            p.box(xx - 0.25, xx + 0.25, h, h + rng.uniform(0.1, 0.4), zz - 0.2, zz + 0.2, RUBBLE, (0.9, 0.88, 0.84), bevel=False)
    for k in range(8):
        x = rng.uniform(-2.2, 2.2)
        z = rng.uniform(-2.2, 2.2)
        if x * x + z * z < 1.2:
            continue
        sx = rng.uniform(0.35, 0.7)
        old = p.push(T(x, -0.1, z) @ RY(rng.uniform(0, 90)) @ RZ(rng.uniform(-12, 12)))
        p.box(-sx / 2, sx / 2, 0, sx * 0.55, -sx * 0.35, sx * 0.35, LIME, (0.88, 0.85, 0.8), jitter=0.06)
        p.xf = old
    p.finish(0.03)


# ------------------------------------------------------------------ fire furniture

def brazier() -> None:
    """a bronze brazier on a tripod; view/flame.gdshader draws its fire at y 1.05"""
    p = Piece("brazier", 151)
    for k in range(3):
        a = k / 3 * math.tau
        p.beam((math.cos(a) * 0.38, 0.0, math.sin(a) * 0.38), (math.cos(a) * 0.18, 0.85, math.sin(a) * 0.18), 0.045, 0.045, FLAT, BRONZE)
    p.cyl(0, 0, 0, 0, 0, 0, 12, FLAT, BRONZE, rings=[(0.78, 0.12), (0.88, 0.3), (1.0, 0.4), (1.04, 0.4)])
    p.cyl(0, 0, 0.98, 1.06, 0.36, 0.3, 10, FLAT, (0.2, 0.08, 0.04))
    p.finish(0)


def torch() -> None:
    """a pole torch, its burning head at y 2.0"""
    p = Piece("torch", 152)
    p.cyl(0, 0, -0.2, 1.9, 0.04, 0.035, 6, WOOD, (0.45, 0.36, 0.28))
    p.cyl(0, 0, 1.75, 2.0, 0.075, 0.07, 7, FLAT, (0.15, 0.08, 0.04))
    p.finish(0)


# ------------------------------------------------------------------ build

# ------------------------------------------------------------------ ships

PITCH = (0.075, 0.062, 0.052)
LINEN = (0.78, 0.72, 0.6)


def _raw(p: Piece, pts, want, layer, tint, smooth=False) -> None:
    """one face from points in Godot axes, wound so that it faces the way `want` points"""
    vs = [p.bm.verts.new(g2b(p.xf @ Vector(q))) for q in pts]
    f = p.bm.faces.new(vs)
    f.normal_update()
    if f.normal.dot(g2b(want)) < 0:
        f.normal_flip()
    f.smooth = smooth
    for lp in f.loops:
        lp[p.uv].uv = (layer + 0.5, 0.0)
        lp[p.col] = (tint[0], tint[1], tint[2], 1.0)


def hull(p: Piece, L: float, B: float, stations: int, half, keel, sheer, deck: float, bands, full: float) -> None:
    """a planked hull along x (bow at +x): half(u), keel(u), sheer(u) give half-breadth, keel height and
    gunwale height at u from -1 (stern) to 1 (bow); bands = [(t0, t1, layer, tint)] from keel to gunwale"""
    us = [-math.cos(i / stations * math.pi) * 0.35 + (i / stations * 2 - 1) * 0.65 for i in range(stations + 1)]

    def at(u: float, t: float, inset: float = 0.0) -> tuple:
        b = max(half(u) * B - inset, 0.02)
        y = keel(u) + (sheer(u) - keel(u)) * t
        return (u * L, y, b * (math.sin(t * math.pi / 2) ** full))

    rows = sorted({t for bnd in bands for t in (bnd[0], bnd[1], (bnd[0] + bnd[1]) / 2)})
    for a, b in zip(us, us[1:]):
        for sgn in (-1, 1):
            S = lambda q: (q[0], q[1], q[2] * sgn)  # noqa: E731
            for t0, t1 in zip(rows, rows[1:]):
                tm = (t0 + t1) / 2
                ly, tint = next((bnd[2], bnd[3]) for bnd in bands if bnd[0] <= tm <= bnd[1])
                q = [S(at(a, t0)), S(at(b, t0)), S(at(b, t1)), S(at(a, t1))]
                _raw(p, q, (0, -0.35 * (1 - tm), sgn), ly, tint, smooth=True)
            # gunwale and the inside of the bulwark
            o0, o1, i0, i1 = S(at(a, 1)), S(at(b, 1)), S(at(a, 1, 0.12)), S(at(b, 1, 0.12))
            _raw(p, [o0, o1, i1, i0], (0, 1, 0), WOOD, (0.8, 0.68, 0.52))
            d0 = (i0[0], min(deck, i0[1] - 0.02), i0[2])
            d1 = (i1[0], min(deck, i1[1] - 0.02), i1[2])
            _raw(p, [i0, i1, d1, d0], (0, 0, -sgn), WOOD, (0.6, 0.5, 0.4))
            if sgn == 1:
                e0, e1 = (d0[0], d0[1], -d0[2]), (d1[0], d1[1], -d1[2])
                _raw(p, [d0, d1, e1, e0], (0, 1, 0), WOOD, (0.86, 0.76, 0.62))


def ship_war() -> None:
    """a trireme, 27 m from ram to stern post, keel at y 0, waterline at 1.0; the bow is at +x"""
    p = Piece("ship_war", 71)
    L, B = 12.0, 1.9

    def half(u: float) -> float:
        a = abs(u)
        return max(0.0, 1.0 - a ** (3.4 if u < 0 else 2.8)) ** 0.75

    def keel(u: float) -> float:
        return 0.0 + (1.9 * max(0.0, (-u - 0.72) / 0.28) ** 2) + 0.35 * max(0.0, (u - 0.85) / 0.15) ** 2

    def sheer(u: float) -> float:
        return 2.15 + 0.95 * max(0.0, -u - 0.45) ** 1.5 * 2.4 + 0.75 * max(0.0, u - 0.6) ** 1.4 * 3.0

    hull(p, L, B, 30, half, keel, sheer, 1.72, [
        (0.0, 0.5, FLAT, PITCH), (0.5, 0.78, WOOD, (0.78, 0.6, 0.42)), (0.78, 0.9, FLAT, PAINT_RED),
        (0.9, 1.0, WOOD, (0.9, 0.74, 0.55))], 0.55)
    # the outrigger carrying the top bank of oars, with its open ports
    for s in (-1, 1):
        p.box(-7.6, 7.4, 1.72, 1.86, s * 1.55 if s > 0 else -2.35, 2.35 if s > 0 else -1.55, WOOD, (0.66, 0.52, 0.38))
        p.box(-7.6, 7.4, 2.28, 2.42, s * 2.22 if s > 0 else -2.38, 2.38 if s > 0 else -2.22, WOOD, (0.8, 0.64, 0.46))
        for k in range(16):
            x = -7.5 + k * (14.8 / 15)
            p.beam((x, 1.8, s * 2.28), (x, 2.35, s * 2.28), 0.1, 0.1, WOOD, (0.7, 0.55, 0.4))
        # wales along the hull
        p.box(-9.2, 9.4, 1.18, 1.3, min(s * 1.6, s * 1.86), max(s * 1.6, s * 1.86), WOOD, (0.5, 0.38, 0.28))
        # shields of the marines hung along the deck rail
        for k in range(9):
            x = -5.6 + k * 1.4
            n = 12
            z = s * 2.42
            ring = [(x + math.cos(i / n * math.tau) * 0.42, 2.62 + math.sin(i / n * math.tau) * 0.42, z) for i in range(n)]
            p.solid(ring + [(x, 2.62, z + s * 0.13)], FLAT, PAINT_RED if k % 3 == 0 else BRONZE if k % 3 == 1 else (0.7, 0.64, 0.5), bevel=False, smooth=True)
        # the eye on the bow
        for r, zz, c in ((0.3, 1.0, (0.86, 0.82, 0.72)), (0.17, 1.03, (0.06, 0.08, 0.14))):
            x = 10.0
            hz = half(x / L) * B * 0.92
            ring = [(x + math.cos(i / 12 * math.tau) * r * 1.35, 2.0 + math.sin(i / 12 * math.tau) * r * 0.8, s * (hz + d)) for i in range(12) for d in (0.0, 0.1 * zz)]
            p.solid(ring, FLAT, c, bevel=False)
        # steering oars
        p.beam((-10.3, 3.0, s * 1.25), (-11.1, 0.7, s * 1.9), 0.13, 0.13, WOOD, (0.8, 0.64, 0.46))
        p.beam((-10.85, 1.45, s * 1.7), (-11.25, 0.3, s * 2.0), 0.5, 0.08, WOOD, (0.7, 0.55, 0.4))
    # fighting deck down the middle with stanchions, open along the sides over the rowers
    p.box(-8.4, 8.6, 2.42, 2.54, -1.35, 1.35, WOOD, (0.9, 0.78, 0.62))
    for k in range(9):
        for s in (-1, 1):
            x = -8.0 + k * 2.0
            p.beam((x, 1.7, s * 1.2), (x, 2.45, s * 1.2), 0.12, 0.12, WOOD, (0.6, 0.48, 0.35))
    # the ram: a timber snout sheathed in bronze with three fins
    p.solid([(11.2, 0.35, -0.3), (11.2, 0.35, 0.3), (11.2, 1.35, -0.28), (11.2, 1.35, 0.28),
             (13.4, 0.62, -0.2), (13.4, 0.62, 0.2), (13.4, 1.1, -0.2), (13.4, 1.1, 0.2)], FLAT, BRONZE)
    for y in (0.68, 0.86, 1.04):
        p.box(12.9, 13.9, y - 0.05, y + 0.05, -0.36, 0.36, FLAT, BRONZE)
    # stem post, curling back
    for a, b in (((11.6, 1.2, 0), (12.0, 3.0, 0)), ((12.0, 2.95, 0), (11.75, 3.9, 0)), ((11.75, 3.85, 0), (11.25, 4.2, 0))):
        p.beam(a, b, 0.26, 0.3, WOOD, (0.62, 0.44, 0.3), bevel=True)
    # the stern ornament: a fan of planks curling forward over the helmsman
    for j in range(4):
        z = (j - 1.5) * 0.17
        r = 1.5 - 0.13 * abs(j - 1.5)
        last = (-11.3, 2.4, z * 0.6)
        for k in range(1, 8):
            a = math.radians(200 - k * 24)
            q = (-10.75 + math.cos(a) * r * 0.95, 3.85 + math.sin(a) * r, z * (0.6 + k * 0.16))
            p.beam(last, q, 0.13, 0.24 - k * 0.018, WOOD, (0.7, 0.5, 0.33) if j % 2 else PAINT_RED_W)
            last = q
    # the captain's shelter: hoops and a hide awning
    n = 7
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        q0 = (math.cos(a0) * 0.95, math.sin(a0) * 1.0)
        q1 = (math.cos(a1) * 0.95, math.sin(a1) * 1.0)
        p.solid([(x, 2.75 + q[1] * m, q[0] * m) for x in (-10.1, -8.5) for q in (q0, q1) for m in (1.0, 0.95)], LEATHER, (0.95, 0.85, 0.7), bevel=False)
    p.finish(0.025)


PAINT_RED_W = (0.95, 0.42, 0.3)


def oar() -> None:
    """one oar of the top bank, its pivot at the origin, the blade out along +z"""
    p = Piece("oar", 74)
    p.beam((0, 0.12, -0.9), (0, -0.6, 3.4), 0.08, 0.08, WOOD, (0.85, 0.7, 0.5))
    p.beam((0, -0.52, 3.0), (0, -0.74, 4.2), 0.22, 0.05, WOOD, (0.8, 0.62, 0.44))
    p.finish(0.0)


def ship_cargo() -> None:
    """a round-bellied transport, 15 m, keel at y 0, waterline at 1.3; the bow is at +x"""
    p = Piece("ship_cargo", 72)
    L, B = 7.4, 2.6

    def half(u: float) -> float:
        return max(0.0, 1.0 - abs(u) ** 2.5) ** 0.62

    def keel(u: float) -> float:
        return 1.7 * max(0.0, (abs(u) - 0.6) / 0.4) ** 2

    def sheer(u: float) -> float:
        return 2.7 + 1.5 * max(0.0, abs(u) - 0.35) ** 1.7 * (1.5 if u < 0 else 1.15)

    hull(p, L, B, 24, half, keel, sheer, 2.1, [
        (0.0, 0.52, FLAT, PITCH), (0.52, 0.84, WOOD, (0.86, 0.68, 0.48)), (0.84, 0.93, FLAT, (0.2, 0.26, 0.24)),
        (0.93, 1.0, WOOD, (0.9, 0.74, 0.55))], 0.5)
    for s in (-1, 1):
        p.box(-4.6, 4.6, 1.75, 1.9, min(s * 2.2, s * 2.66), max(s * 2.2, s * 2.66), WOOD, (0.5, 0.38, 0.28))
        p.beam((-5.9, 4.0, s * 1.3), (-7.0, 0.9, s * 2.2), 0.15, 0.15, WOOD, (0.8, 0.64, 0.46))
        p.beam((-6.6, 1.95, s * 1.9), (-7.1, 0.5, s * 2.25), 0.6, 0.09, WOOD, (0.7, 0.55, 0.4))
    p.beam((7.1, 2.4, 0), (7.6, 4.6, 0), 0.28, 0.32, WOOD, (0.62, 0.44, 0.3), bevel=True)
    p.beam((-7.1, 2.4, 0), (-7.5, 5.0, 0), 0.28, 0.32, WOOD, (0.62, 0.44, 0.3), bevel=True)
    p.beam((-7.5, 4.9, 0), (-6.8, 5.7, 0), 0.24, 0.26, WOOD, (0.62, 0.44, 0.3), bevel=True)
    # stern deck and cabin
    p.box(-6.1, -3.3, 2.85, 2.97, -1.45, 1.45, WOOD, (0.9, 0.78, 0.62))
    p.box(-5.7, -4.0, 2.97, 4.05, -0.95, 0.95, WOOD, (0.8, 0.66, 0.5))
    p.box(-5.85, -3.85, 4.05, 4.15, -1.1, 1.1, LEATHER, (0.95, 0.85, 0.7))
    p.box(-4.05, -3.96, 2.97, 3.85, -0.35, 0.35, FLAT, DARK, bevel=False)
    # the open hold: grain sacks, jars and hay for the horses
    p.box(-2.7, 2.7, 2.1, 2.3, -1.75, 1.75, FLAT, DARK, bevel=False)
    r = p.rng
    for k in range(16):
        x, z = r.uniform(-2.3, 2.2), r.uniform(-1.3, 1.3)
        q = p.push(T(x, 2.3 + r.uniform(0, 0.18), z) @ RY(r.uniform(0, 180)))
        p.cyl(0, 0, 0, 0, 0, 0, 9, FLAT, (0.36, 0.28, 0.17), rings=[(0, 0.26), (0.1, 0.36), (0.24, 0.4), (0.4, 0.33), (0.52, 0.14)], smooth=True)
        p.xf = q
    for k in range(7):
        x, z = 3.1 + (k % 4) * 0.5, -0.8 + (k // 4) * 0.8 + (k % 2) * 0.2
        p.cyl(x, z, 0, 0, 0, 0, 8, FLAT, TERRA, rings=[(2.1, 0.09), (2.45, 0.22), (2.8, 0.2), (2.98, 0.08), (3.12, 0.1)], smooth=True)
    p.finish(0.025)


def _rig(name: str, h: float, yard: float, base: float, fore: float, aft: float, beam: float) -> None:
    """mast, lowered-brailed sail on its yard, and stays; stands at a hull's middle"""
    p = Piece(name, 73)
    p.cyl(0, 0, base - 0.6, h, 0.17, 0.1, 10, WOOD, (0.82, 0.66, 0.48), smooth=True)
    p.cyl(0, 0, h - 0.35, h - 0.05, 0.2, 0.26, 10, WOOD, (0.6, 0.46, 0.32))
    y = h - 0.75
    p.beam((0.2, y, -yard), (0.2, y, yard), 0.15, 0.15, WOOD, (0.7, 0.54, 0.38))
    # the sail brailed up in heavy scallops
    n = 9
    for k in range(n):
        z0, z1 = -yard * 0.94 + k * yard * 1.88 / n, -yard * 0.94 + (k + 1) * yard * 1.88 / n
        zm = (z0 + z1) / 2
        d = 0.55 + 0.35 * (1 - abs(zm) / yard)
        pts = [(0.05, y - 0.02, z0), (0.4, y - 0.02, z0), (0.05, y - 0.02, z1), (0.4, y - 0.02, z1),
               (0.0, y - 0.22, z0), (0.45, y - 0.22, z0), (0.0, y - 0.22, z1), (0.45, y - 0.22, z1),
               (0.02, y - d * 0.8, zm - 0.2), (0.44, y - d * 0.8, zm - 0.2), (0.02, y - d * 0.8, zm + 0.2),
               (0.44, y - d * 0.8, zm + 0.2), (0.22, y - d, zm)]
        p.solid(pts, FLAT, LINEN if k % 2 else tuple(c * 0.93 for c in LINEN), bevel=False, smooth=True)
    for a, b in (((0, h - 0.3, 0), (fore, base + 0.6, 0)), ((0, h - 0.3, 0), (-aft, base + 1.0, 0)),
                 ((0, h - 0.5, 0), (-1.2, base, beam)), ((0, h - 0.5, 0), (-1.2, base, -beam)),
                 ((0, h - 0.5, 0), (1.0, base, beam)), ((0, h - 0.5, 0), (1.0, base, -beam))):
        p.beam(a, b, 0.045, 0.045, FLAT, ROPE)
    p.finish(0.02)


MAT = None


def main() -> None:
    global MAT
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MAT = bpy.data.materials.new("arch")
    for st in ("P", "G"):
        for lo in (False, True):
            wall(st, lo)
            tower(st, lo)
            gatehouse(st, lo)
        fort(st)
    for s in ("intact", "damaged", "broken"):
        door(s)
    gate_debris()
    for v in range(4):
        house_punic(v)
        house_greek(v)
    tent(0)
    tent(1)
    palisade()
    camp_gear()
    standard()
    banner_cloth()
    temple_small()
    sanctuary_eryx()
    citadel()
    ruin()
    brazier()
    torch()
    ship_war()
    ship_cargo()
    oar()
    _rig("rig_war", 9.6, 3.9, 2.4, 10.8, 9.6, 1.9)
    _rig("rig_cargo", 9.8, 4.4, 2.3, 7.0, 6.6, 2.4)
    dg = bpy.context.evaluated_depsgraph_get()
    total = 0
    for ob in bpy.context.scene.objects:
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        me.calc_loop_triangles()
        n = len(me.loop_triangles)
        total += n
        print(f"  {ob.name:18s} {n:6d} tris")
        ev.to_mesh_clear()
    print("total", total)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.abspath(os.path.join(OUT, "arch.glb"))
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_normals=True, export_apply=True, export_texcoords=True,
        export_vertex_color="ACTIVE", export_materials="PLACEHOLDER", export_yup=True)
    print("wrote", path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    main()
