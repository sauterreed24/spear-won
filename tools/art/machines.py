"""Build the war chariot and the stone-thrower for Spear-Won's crowd renderer.

Run with Blender's Python module (bpy), headless (bpy is only used for its maths here):
    python tools/art/machines.py [out-dir]          (default game/assets/machines)

Nothing is downloaded. Both machines are modelled from timber, wicker, sinew, bronze and iron parts
laid out to period references, rigged with a few rigid bones and animated by procedure. Their crews
are soldiers (tools/art/humans.py --crew); the chariot's team are the cavalry's horses
(tools/art/horses.py), placed by the game in front of the pole.

    chariot   A Punic two-horse war car: a D-shaped wicker breastwork on a plank floor over the axle,
              two six-spoked wheels, a curved draught pole up to a yoke on the horses' necks.
              Clips: idle, roll (one turn of the wheels; the game sets its rate from the ground
              speed), attack (the car lurches as the team lunges), hit, die (the car goes over).
              Seats: "driver" (front, right), "warrior" (rear, left), standing on the floor.
    engine    Diades' torsion stone-thrower (a palintonon) on a four-wheeled bed: twin sinew springs
              in a timber frame, two arms, a bowstring, a slider with a claw in a trough on the stock,
              and a windlass at the back. Clips: idle (drawn and loaded), roll (the crew push it),
              shoot (release at RELEASE seconds, then the crew run the slider forward, wind it back
              and load the next stone), hit, die (the frame breaks and the arms fall).

Outputs per machine: <name>.json (bones, clips, kits, seats, speed), <name>_anim.bin, <kit>.bin.
Wood (CUSTOM2.z = 6) carries its grain direction in CUSTOM2.x (0.1 along x, 0.2 y, 0.3 z, rest
axes in Godot space); soldier.gdshader draws the grain.
"""
import sys, os, json, math
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import horses as H
from mathutils import Vector, Matrix

ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ARGS[0] if ARGS else os.path.join(ROOT, "game/assets/machines")
os.makedirs(OUT, exist_ok=True)

P, V = H.P, H.V
C3, C4, C4i = H.C3, H.C4, H.C4i
T, about, kf, ease = H.T, H.about, H.kf, H.ease
Part = H.Part
FPS = 24

WOODP = 6.0
OAK = (0.46, 0.33, 0.20); PINE = (0.58, 0.45, 0.30); DARK = (0.30, 0.21, 0.13); WICKER = (0.62, 0.50, 0.32)
SINEW = (0.33, 0.24, 0.17); BRONZE = H.BRONZE; IRON = (0.34, 0.33, 0.32); ROPE = (0.60, 0.52, 0.36)
LEATHER = H.LEATHER; TINT = H.TINT; STONE = (0.52, 0.49, 0.44); GOLD = H.GOLD

# ------------------------------------------------------------------ primitives (Blender axes: x left, -y forward, z up)

def grain_code(axis):
    """The grain axis of a part, in Godot's rest axes, coded for the shader."""
    a = C3 @ Vector(axis)
    i = max(range(3), key=lambda k: abs(a[k]))
    return 0.1 * (i + 1)

def box(c, size, w, col, wood=True, axis=None, metal=0.0, rough=0.8, mask=0.0, R=None):
    """A box centred at c with half... full sizes (x, y, z), turned by R (3x3) about its centre."""
    p = Part(); c = Vector(c); R = R if R is not None else Matrix.Identity(3)
    sx, sy, sz = [s / 2 for s in size]
    if axis is None:
        axis = [(1, 0, 0), (0, 1, 0), (0, 0, 1)][max(range(3), key=lambda k: size[k])]
    g = grain_code(R @ Vector(axis))
    for ax in range(3):
        for sg in (1, -1):
            n = [0.0, 0.0, 0.0]; n[ax] = sg
            u_ = (ax + 1) % 3; v_ = (ax + 2) % 3
            ext = [sx, sy, sz]; ids = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                q = [0.0, 0.0, 0.0]; q[ax] = sg * ext[ax]; q[u_] = a * ext[u_]; q[v_] = b * ext[v_]
                if wood: ids.append(p.add(c + R @ Vector(q), R @ Vector(n), w, col, g, 0.85, WOODP, mask))
                else: ids.append(p.add(c + R @ Vector(q), R @ Vector(n), w, col, metal, rough, 0.0, mask))
            p.tri(ids[0], ids[1], ids[2]); p.tri(ids[0], ids[2], ids[3])
    return p

def beam(a, b, th, w, col, wood=True, up=(0, 0, 1), width=None, metal=0.0, rough=0.8, mask=0.0):
    """A squared timber from a to b, th thick (and `width` wide)."""
    a = Vector(a); b = Vector(b); d = b - a; L = d.length; y = d.normalized()
    upv = Vector(up)
    if abs(upv.dot(y)) > 0.95: upv = Vector((1, 0, 0)) if abs(y.x) < 0.9 else Vector((0, 1, 0))
    x = y.cross(upv).normalized(); z = x.cross(y)
    R = Matrix((x, y, z)).transposed()
    return box((a + b) / 2, (width or th, L, th), w, col, wood, (0, 1, 0), metal, rough, mask, R)

def cyl(a, b, r, sides, w, col, wood=False, metal=0.0, rough=0.7, caps=True, r2=None, mask=0.0):
    """A cylinder (or cone, r2) from a to b."""
    a = Vector(a); b = Vector(b)
    path = [a, b]
    rad = [r, r if r2 is None else r2]
    if wood:
        p = H.tube(path, rad, sides, [w, w], col, 0.85, grain_code(b - a), WOODP, mask)
    else:
        p = H.tube(path, rad, sides, [w, w], col, rough, metal, 0.0, mask)
    if caps:
        d = (b - a).normalized()
        for end, ctr, nn in ((0, a, -d), (1, b, d)):
            ring = list(range(end * sides, end * sides + sides))
            ci = p.add(ctr, nn, w, col, *( (grain_code(b - a), 0.85, WOODP, mask) if wood else (metal, rough, 0.0, mask)))
            for k in range(sides):
                if end == 0: p.tri(ci, ring[(k + 1) % sides], ring[k])
                else: p.tri(ci, ring[k], ring[(k + 1) % sides])
    return p

def sphere(c, r, w, col, rings=6, segs=10, rough=0.9):
    p = Part(); c = Vector(c); ids = []
    for j in range(rings + 1):
        th = math.pi * j / rings; row = []
        for k in range(segs):
            ph = 2 * math.pi * k / segs
            d = Vector((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)))
            # a rough-dressed stone: not quite round
            rr = r * (1.0 + 0.06 * math.sin(3 * ph + 2 * th) + 0.04 * math.cos(5 * th))
            row.append(p.add(c + d * rr, d, w, col, 0.0, rough))
        ids.append(row)
    for j in range(rings):
        for k in range(segs):
            a, b, cc, d = ids[j][k], ids[j][(k + 1) % segs], ids[j + 1][k], ids[j + 1][(k + 1) % segs]
            p.tri(a, cc, d); p.tri(a, d, b)
    return p

def wheel(hub, r, spokes, rim_w, w, col, far=False, axis=(1, 0, 0)):
    """A spoked wheel in the plane across `axis`, its hub at `hub`."""
    p = Part(); hub = Vector(hub); ax = Vector(axis).normalized()
    u = Vector((0, 0, 1)); v = ax.cross(u).normalized()
    n = 10 if far else 18
    # felloe: a ring of short squared segments
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        p0 = hub + (u * math.cos(a0) + v * math.sin(a0)) * (r - rim_w / 2)
        p1 = hub + (u * math.cos(a1) + v * math.sin(a1)) * (r - rim_w / 2)
        p.extend(beam(p0, p1, rim_w, w, col, True, up=tuple(ax), width=0.06))
    # spokes and nave
    for i in range(spokes):
        a0 = 2 * math.pi * (i + 0.5) / spokes
        d = u * math.cos(a0) + v * math.sin(a0)
        p.extend(cyl(hub + d * 0.06, hub + d * (r - rim_w * 0.8), 0.018 if not far else 0.022, 4 if far else 5, w, col, True, caps=False))
    p.extend(cyl(hub - ax * 0.13, hub + ax * 0.13, 0.065, 6 if far else 10, w, DARK, True))
    if not far:
        # an iron tyre band round the felloe's outer face
        for i in range(n):
            a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
            p0 = hub + (u * math.cos(a0) + v * math.sin(a0)) * (r + 0.006)
            p1 = hub + (u * math.cos(a1) + v * math.sin(a1)) * (r + 0.006)
            p.extend(beam(p0, p1, 0.012, w, IRON, False, up=tuple(ax), width=0.065, metal=0.7, rough=0.5))
    return p

def bone_weights(p, b):
    for i in range(len(p.w)): p.w[i] = {b: 1.0}
    return p

# ------------------------------------------------------------------ skeletons and posing

class Rig:
    def __init__(s):
        s.bones = []; s.bdef = {}
    def bone(s, name, parent, h, t, deform=True):
        s.bones.append(name); s.bdef[name] = (parent, Vector(h), Vector(t), deform)
    def pose(s, local):
        """local: bone -> matrix about its rest head (in rest world axes), or ('abs', M) for a matrix
        given outright. Returns bone -> skinning matrix."""
        D = {}
        for b in s.bones:
            par, h, t, _ = s.bdef[b]
            m = local.get(b, Matrix())
            if isinstance(m, tuple): D[b] = m[1]; continue
            D[b] = (D[par] if par else Matrix()) @ about(h, m)
        return D

def write_part(p, bones):
    BI = {n: i for i, n in enumerate(bones)}
    n = len(p.v)
    pos = np.zeros((n, 3), np.float32); nrm = np.zeros((n, 3), np.float32)
    col = np.zeros((n, 4), np.float32); ext = np.zeros((n, 4), np.float32)
    bon = np.zeros((n, 4), np.float32); wts = np.zeros((n, 4), np.float32); uvs = np.zeros((n, 2), np.float32)
    for i in range(n):
        pos[i] = C3 @ p.v[i]; nrm[i] = (C3 @ p.n[i]).normalized()
        col[i] = p.col[i]; ext[i] = p.mr[i]
        top = sorted(p.w[i].items(), key=lambda kv: -kv[1])[:4]
        sm = sum(x for _, x in top) or 1.0
        for k, (b, x) in enumerate(top): bon[i][k] = BI[b]; wts[i][k] = x / sm
        if not top: wts[i][0] = 1.0
    idx = np.array(p.tris, dtype=np.int32).reshape(-1)
    return n, len(p.tris), [("pos", pos), ("nrm", nrm), ("uv", uvs), ("col", col), ("bones", bon), ("weights", wts), ("extra", ext), ("idx", idx)]

def godot_rows(M):
    G = C4 @ M @ C4i
    return [G[r][c] for r in range(3) for c in range(4)]

def export(name, rig, clips, kits, seats, speed, extra=None):
    rows = []; table = {}; seat_rows = {k: {} for k in seats}
    for cname, loop, frames in clips:
        start = len(rows)
        for k in seats: seat_rows[k][cname] = []
        for D in frames:
            r = []
            for b in rig.bones: r += godot_rows(D[b])
            rows.append(r)
            for k, (b, M) in seats.items(): seat_rows[k][cname].append([round(x, 5) for x in godot_rows(D[b] @ M)])
        table[cname] = {"row": start, "frames": len(frames), "loop": loop, "fps": FPS}
        print(name, "clip", cname, len(frames))
    data = np.array(rows, dtype=np.float32)
    data.tofile(os.path.join(OUT, name + "_anim.bin"))
    meta = {"bones": rig.bones, "clips": table, "anim": name + "_anim.bin", "anim_rows": int(data.shape[0]),
            "anim_floats_per_row": int(data.shape[1]), "kits": {}, "seats": seat_rows, "speed": speed}
    if extra: meta.update(extra)
    for kname, part in kits.items():
        H.orient(part)
        n, t, blobs = write_part(part, rig.bones)
        s = {"name": "kit", "verts": n, "tris": t, "arrays": {}}
        off = 0; chunks = []
        for key, arr in blobs:
            b = arr.tobytes(); s["arrays"][key] = [off, len(b)]; off += len(b); chunks.append(b)
        fname = kname.replace("@", "_") + ".bin"
        with open(os.path.join(OUT, fname), "wb") as f:
            for c in chunks: f.write(c)
        meta["kits"][kname] = {"file": fname, "surfaces": [s]}
        print("kit", kname, n, "verts", t, "tris")
    with open(os.path.join(OUT, name + ".json"), "w") as f: json.dump(meta, f, separators=(",", ":"))

# ------------------------------------------------------------------ the chariot

WR = 0.46                 # wheel radius
AXLE_F = -0.28            # the axle runs under the back of the car
TRACK = 0.66              # hub offset from the centre line
FLOOR = 0.56              # floor height
YOKE = (2.32, 1.36)       # where the yoke sits on the horses' necks (the horses stand at f = 1.75)

def chariot_rig():
    r = Rig()
    r.bone("root", None, V(0, 0), V(0.4, 0), False)
    r.bone("car", "root", V(AXLE_F, WR), V(AXLE_F + 0.5, WR))
    r.bone("wheel_l", "car", V(AXLE_F, WR, TRACK), V(AXLE_F, WR, TRACK + 0.2))
    r.bone("wheel_r", "car", V(AXLE_F, WR, -TRACK), V(AXLE_F, WR, -TRACK - 0.2))
    return r

def chariot_mesh(far=False):
    k = Part(); w = {"car": 1.0}
    hw = 0.5                         # half-width of the car
    f0, f1 = -0.42, 0.42             # back and front of the floor
    # floor: planks on two side bearers, the axle under it
    k.extend(box(P((f0 + f1) / 2, FLOOR, 0), (hw * 2, f1 - f0, 0.05), w, PINE, axis=(0, 1, 0)))
    for s in (1, -1): k.extend(beam(P(f0, FLOOR - 0.05, s * (hw - 0.05)), P(f1, FLOOR - 0.05, s * (hw - 0.05)), 0.07, w, DARK))
    k.extend(cyl(P(AXLE_F, WR, -TRACK - 0.1), P(AXLE_F, WR, TRACK + 0.1), 0.04, 8, w, DARK, True))
    # breastwork: a D of bent rails, wicker panels between, a front rail at waist height
    n = 6 if far else 12
    rail_h = FLOOR + 0.52
    pts = []
    for i in range(n + 1):
        a = math.pi * i / n                           # 0 at the left back corner, pi at the right
        x = hw * math.cos(a); f = 0.06 + (f1 - 0.06) * math.sin(a)
        pts.append((f, x))
    for i in range(n):
        (fa, xa), (fb, xb) = pts[i], pts[i + 1]
        # the sides dip toward the open back
        ha = FLOOR + 0.22 + 0.30 * math.sin(math.pi * i / n) ** 0.6
        hb = FLOOR + 0.22 + 0.30 * math.sin(math.pi * (i + 1) / n) ** 0.6
        # the panel: front panels painted in the army's colour, the sides wicker
        painted = 0.3 < (i + 0.5) / n < 0.7
        col = TINT if painted else WICKER
        q = Part()
        a0 = Vector(P(fa, FLOOR, xa)); b0 = Vector(P(fb, FLOOR, xb))
        a1 = Vector(P(fa, ha, xa)); b1 = Vector(P(fb, hb, xb))
        nrm = (b0 - a0).cross(Vector((0, 0, 1))).normalized()
        gc = grain_code((0, 0, 1))
        ids = [q.add(a0, nrm, w, col, gc, 0.9, WOODP, 1.0 if painted else 0.0), q.add(b0, nrm, w, col, gc, 0.9, WOODP, 1.0 if painted else 0.0),
               q.add(b1, nrm, w, col, gc, 0.9, WOODP, 1.0 if painted else 0.0), q.add(a1, nrm, w, col, gc, 0.9, WOODP, 1.0 if painted else 0.0)]
        q.tri(ids[0], ids[1], ids[2]); q.tri(ids[0], ids[2], ids[3])
        k.extend(q)
        # the top rail
        k.extend(cyl(a1 + Vector((0, 0, 0.01)), b1 + Vector((0, 0, 0.01)), 0.022, 5, w, DARK, True, caps=False))
        if not far and i % 2 == 0:
            k.extend(cyl(a0, a1, 0.018, 4, w, DARK, True, caps=False))
    if not far:
        # a gilt boss on the painted front, a bronze-shod rail cap, a quiver of javelins on the side
        c = Vector(P(f1 + 0.01, FLOOR + 0.32, 0))
        k.extend(cyl(c - Vector((0, 0.0, 0)), c + Vector((0, -0.03, 0)), 0.09, 10, w, GOLD, False, 0.8, 0.35))
        for s in (1,):
            qa = Vector(P(-0.05, FLOOR + 0.05, s * (hw + 0.03))); qb = Vector(P(0.2, FLOOR + 0.6, s * (hw + 0.06)))
            k.extend(cyl(qa, qb, 0.06, 6, w, LEATHER, False, 0.0, 0.8))
            for j in range(3):
                off = Vector((0, 0.02 * (j - 1), 0.01 * j))
                k.extend(cyl(qb + off, qb + off + (qb - qa).normalized() * 0.55, 0.009, 3, w, PINE, True, caps=False))
    # draught pole: from under the floor, curving up to the yoke
    pole = []
    for i in range(9):
        t = i / 8
        f = f1 - 0.25 + (YOKE[0] - (f1 - 0.25)) * t
        u = (FLOOR - 0.07) + (YOKE[1] - FLOOR + 0.07) * (t ** 2.2)
        pole.append(Vector(P(f, u)))
    k.extend(H.tube(pole, [0.045 - 0.012 * (i / 8) for i in range(9)], 5 if far else 7, [w] * 9, DARK, 0.85, grain_code((0, 1, 0)), WOODP))
    # yoke across both necks with a saddle on each
    yc = Vector(P(*YOKE)) + Vector((0, 0, 0.02))
    k.extend(beam(yc + Vector((0.72, 0, 0.04)), yc - Vector((0.72, 0, -0.04)), 0.07, w, DARK, up=(0, 1, 0)))
    for s in (1, -1):
        ys = Vector(P(YOKE[0], YOKE[1] - 0.06, s * 0.42))
        k.extend(box(ys, (0.16, 0.12, 0.18), w, DARK, axis=(0, 0, 1)))
        if not far:
            # breast strap from the yoke saddle round the horse's chest
            k.extend(cyl(ys + Vector((0.07 * s, -0.02, -0.1)), Vector(P(YOKE[0] + 0.25, 1.05, s * 0.42 + s * 0.14)), 0.016, 4, w, LEATHER, False, 0, 0.8, caps=False))
            k.extend(cyl(ys + Vector((-0.07 * s, -0.02, -0.1)), Vector(P(YOKE[0] + 0.25, 1.05, s * 0.42 - s * 0.14)), 0.016, 4, w, LEATHER, False, 0, 0.8, caps=False))
            # reins back to the car
            k.extend(cyl(Vector(P(YOKE[0] + 0.85, 1.55, s * 0.42)), Vector(P(f1 - 0.05, FLOOR + 0.9, s * 0.18)), 0.008, 3, w, LEATHER, False, 0, 0.8, caps=False))
    for s, b in ((1, "wheel_l"), (-1, "wheel_r")):
        k.extend(bone_weights(wheel(P(AXLE_F, WR, s * TRACK), WR, 6, 0.055, w, OAK, far), b))
    return k

def chariot_clips(r):
    def car(fwd=0.0, up=0.0, pitch=0.0, roll=0.0, yaw=0.0, wheel=0.0, wl=None, wr=None, pivot=None):
        pv = pivot if pivot is not None else V(AXLE_F, WR)
        M = T(V(fwd, up)) @ about(pv, H.rot(pitch, yaw, roll))
        a = wheel if wl is None else wl; b = wheel if wr is None else wr
        return r.pose({"car": M, "wheel_l": Matrix.Rotation(a, 4, "X"), "wheel_r": Matrix.Rotation(b, 4, "X")})
    clips = []
    # idle: the team shifts and the car rocks on its axle now and then
    N = 72; fr = []
    for i in range(N + 1):
        t = i / FPS
        rock = kf(t, [(0, 0.0), (1.0, 0.0), (1.25, 1.0), (1.6, -0.4), (2.0, 0.0), (3.0, 0.0)])
        fr.append(car(fwd=0.04 * rock, pitch=0.015 * rock, wheel=0.04 * rock))
    clips.append(("idle", True, fr))
    # roll: one turn of the wheels with the car's jolting
    N = 24; fr = []
    for i in range(N + 1):
        u = i / N
        b = 0.012 * math.sin(2 * math.pi * 3 * u) + 0.006 * math.sin(2 * math.pi * 5 * u + 1)
        fr.append(car(up=abs(b), pitch=0.012 * math.sin(2 * math.pi * 2 * u), roll=0.02 * math.sin(2 * math.pi * u), wheel=2 * math.pi * u))
    clips.append(("roll", True, fr))
    # attack: the team lunges, the car jerks forward, then settles back
    N = 30; fr = []
    for i in range(N + 1):
        t = i / FPS
        j = kf(t, [(0, 0.0), (0.18, 0.0), (0.35, 1.0), (0.7, 0.6), (1.25, 0.0)])
        fr.append(car(fwd=0.45 * j, pitch=-0.04 * j + 0.03 * kf(t, [(0, 0), (0.35, 0), (0.45, 1), (0.7, 0)]), roll=0.03 * j, wheel=0.45 * j / WR))
    clips.append(("attack", False, fr))
    N = 16; fr = []
    for i in range(N + 1):
        t = i / FPS
        j = kf(t, [(0, 0.0), (0.08, 1.0), (0.3, 0.5), (0.66, 0.0)])
        fr.append(car(fwd=-0.08 * j, roll=0.06 * j, yaw=0.04 * j, wheel=-0.15 * j))
    clips.append(("hit", False, fr))
    # die: a wheel gives, the car tips over onto its right side and the free wheel spins on
    N = 48; fr = []
    pivot = V(AXLE_F, 0.0, -(TRACK + 0.05))
    for i in range(N + 1):
        t = i / FPS
        tip = kf(t, [(0, 0.0), (0.2, 0.0), (0.75, 1.0), (0.85, 0.94), (0.95, 1.0)])
        sink = kf(t, [(0, 0.0), (0.15, 1.0)])
        fr.append(car(up=-0.08 * sink, pitch=-0.12 * tip, roll=-1.45 * tip, yaw=0.15 * tip, pivot=pivot,
                      wl=4.0 * t + 2.0 * tip, wr=0.3 * tip))
    clips.append(("die", False, fr))
    return clips

def build_chariot():
    r = chariot_rig()
    kits = {"chariot": chariot_mesh(False), "chariot@far": chariot_mesh(True)}
    seats = {"driver": ("car", T(V(0.12, FLOOR + 0.025, -0.2))), "warrior": ("car", T(V(-0.2, FLOOR + 0.025, 0.2)))}
    export("chariot", r, chariot_clips(r), kits, seats, {"roll": 2 * math.pi * WR, "idle": 0.0},
           {"team": {"f": 1.75, "x": 0.42}})

# ------------------------------------------------------------------ the stone-thrower

STOCK_H = 1.18            # top of the stock (the trough) at the springs
ELEV = math.radians(8)    # the stock is raised a little toward the front
SPRING_F = 0.95           # the spring frame stands near the front
SPRING_X = 0.36           # each spring's offset from the centre line
ARM_L = 0.95
ARM_REST = math.radians(12)     # arms when slack: a little behind straight out
SLIDE = 0.95              # how far the slider travels back when drawn
CLAW0 = ARM_L * math.sin(ARM_REST)   # the claw's rest place behind the springs: on the slack string
BW = 0.24                 # wheel radius of the bed
RELEASE = 0.32            # seconds into "shoot" when the arms snap forward

def stock_pt(f, up=0.0, x=0.0):
    """A point on the stock's top, f metres forward of the springs' centre (negative behind)."""
    return V(SPRING_F + f * math.cos(ELEV), STOCK_H + f * math.sin(ELEV) + up, x)

def engine_rig():
    r = Rig()
    r.bone("root", None, V(0, 0), V(0.4, 0), False)
    r.bone("frame", "root", V(0, 0.5), V(0.6, 0.5))
    for s, sd in ((1, "l"), (-1, "r")):
        sp = V(SPRING_F, STOCK_H + 0.02, s * SPRING_X)
        r.bone("arm_" + sd, "frame", sp, sp + Vector((s * 0.3, 0, 0)))
    r.bone("slider", "frame", stock_pt(-CLAW0, 0.06), stock_pt(-CLAW0 + 0.3, 0.06))
    r.bone("winch", "frame", stock_pt(-WINCH, 0.1), stock_pt(-WINCH, 0.1) + Vector((0.3, 0, 0)))
    r.bone("stone", "slider", stock_pt(STONE_F, 0.16), stock_pt(STONE_F, 0.36))
    for s, sd in ((1, "l"), (-1, "r")):
        r.bone("string_" + sd, "frame", arm_tip(s, ARM_REST), claw_pt(0.0))
    for i, (sx, sf) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))):
        r.bone("wheel%d" % i, "frame", V(sf * 0.85, BW, sx * 0.62), V(sf * 0.85, BW, sx * 0.82))
    return r

def arm_dir(s, ang):
    """Arm direction for side s at angle ang behind straight out (Blender axes; +y is backward)."""
    return Vector((s * math.cos(ang), math.sin(ang), 0.0))

def arm_tip(s, ang):
    sp = V(SPRING_F, STOCK_H + 0.02, s * SPRING_X)
    return sp + arm_dir(s, ang) * ARM_L + Vector((0, 0, 0.0))

def claw_pt(slide):
    """The claw at the slider's front, slid back `slide` metres."""
    return stock_pt(-CLAW0 - slide, 0.12)

WINCH = 2.2               # the windlass, behind the springs along the stock
STONE_F = -CLAW0 + 0.1    # the stone's rest place, against the string in front of the claw
STRING_HALF = None

def arm_for_slide(slide):
    """The arm angle at which the bowstring (fixed length) reaches the claw slid back `slide`."""
    tip0 = arm_tip(1, ARM_REST); c0 = claw_pt(0.0)
    L = (Vector((tip0.x, tip0.y, 0)) - Vector((c0.x, c0.y, 0))).length
    c = claw_pt(slide)
    lo, hi = ARM_REST, math.radians(85)
    for _ in range(40):
        m = (lo + hi) / 2
        t = arm_tip(1, m)
        if (Vector((t.x, t.y, 0)) - Vector((c.x, c.y, 0))).length > L: hi = m
        else: lo = m
    return lo

def engine_mesh(far=False):
    k = Part(); fw = {"frame": 1.0}
    # the bed: two long sills, cross-pieces, four solid wheels
    for s in (1, -1):
        k.extend(beam(V(-1.15, 0.42, s * 0.5), V(1.15, 0.42, s * 0.5), 0.14, fw, OAK))
    for f in (-0.95, -0.2, 0.55, 1.0):
        k.extend(beam(V(f, 0.5, 0.6), V(f, 0.5, -0.6), 0.1, fw, OAK))
    for i, (sx, sf) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))):
        c = V(sf * 0.85, BW, sx * 0.62)
        wp = cyl(c - Vector((0.05, 0, 0)), c + Vector((0.05, 0, 0)), BW, 8 if far else 12, {"wheel%d" % i: 1.0}, OAK, True)
        k.extend(wp)
        if not far: k.extend(cyl(c - Vector((0.07, 0, 0)), c + Vector((0.07, 0, 0)), 0.06, 6, {"wheel%d" % i: 1.0}, IRON, False, 0.6, 0.5))
    # the stand: posts up to the stock, braced
    for f in (SPRING_F - 0.1, -0.55):
        for s in (1, -1):
            top = stock_pt(f - SPRING_F, -0.12, s * 0.12)
            k.extend(beam(V(f, 0.55, s * 0.32), top, 0.09, fw, OAK))
    # the stock: a long trough of two rails, the slider rides on it
    L0, L1 = -2.4, 0.35
    for s in (1, -1):
        k.extend(beam(stock_pt(L0, -0.03, s * 0.12), stock_pt(L1, -0.03, s * 0.12), 0.09, fw, OAK, width=0.08))
    k.extend(beam(stock_pt(L0, -0.08), stock_pt(L1, -0.08), 0.05, fw, PINE, width=0.3))
    # the spring frame: top and bottom beams, outer and inner stanchions, the sinew bundles
    for u in (STOCK_H - 0.42, STOCK_H + 0.42):
        k.extend(beam(V(SPRING_F, u, 0.62), V(SPRING_F, u, -0.62), 0.14, fw, OAK, up=(0, 1, 0)))
        if not far:
            for s in (1, -1):
                # bronze washers (the modioli) holding each bundle
                k.extend(cyl(V(SPRING_F, u + (0.07 if u > STOCK_H else -0.07), s * SPRING_X), V(SPRING_F, u + (0.11 if u > STOCK_H else -0.11), s * SPRING_X), 0.12, 10, fw, BRONZE, False, 0.8, 0.4))
                k.extend(beam(V(SPRING_F, u + (0.12 if u > STOCK_H else -0.12), s * SPRING_X - 0.14), V(SPRING_F, u + (0.12 if u > STOCK_H else -0.12), s * SPRING_X + 0.14), 0.035, fw, IRON, False, metal=0.7, rough=0.5))
    for x in (0.62, 0.12, -0.12, -0.62):
        k.extend(beam(V(SPRING_F, STOCK_H - 0.42, x), V(SPRING_F, STOCK_H + 0.42, x), 0.1, fw, OAK, width=0.12))
    for s in (1, -1):
        k.extend(cyl(V(SPRING_F, STOCK_H - 0.36, s * SPRING_X), V(SPRING_F, STOCK_H + 0.36, s * SPRING_X), 0.1, 6 if far else 10, fw, SINEW, False, 0.0, 0.9))
    if not far:
        # painted boards on the front of the frame, in the army's colour
        for s in (1, -1):
            k.extend(box(V(SPRING_F + 0.08, STOCK_H, s * 0.37), (0.24, 0.02, 0.6), fw, TINT, axis=(0, 0, 1), mask=1.0))
    # arms: tapering timbers from the springs, each with a bronze tip
    for s, sd in ((1, "l"), (-1, "r")):
        aw = {"arm_" + sd: 1.0}
        sp = V(SPRING_F, STOCK_H + 0.02, s * SPRING_X)
        tip = arm_tip(s, ARM_REST)
        k.extend(cyl(sp, tip, 0.06, 6, aw, OAK, True, r2=0.035))
        k.extend(cyl(tip - (tip - sp).normalized() * 0.05, tip + (tip - sp).normalized() * 0.02, 0.04, 6, aw, BRONZE, False, 0.8, 0.4))
    # the bowstring, one bone per half (stretched by the bake)
    for s, sd in ((1, "l"), (-1, "r")):
        k.extend(cyl(arm_tip(s, ARM_REST), claw_pt(0.0), 0.012, 4, {"string_" + sd: 1.0}, SINEW, False, 0, 0.8, caps=False))
    # the slider with its claw and the trigger
    sw = {"slider": 1.0}
    k.extend(beam(stock_pt(-CLAW0, 0.05), stock_pt(-CLAW0 - 1.0, 0.05), 0.07, sw, PINE, width=0.16))
    if not far:
        k.extend(box(claw_pt(0.0) + Vector((0, 0.06, -0.02)), (0.1, 0.12, 0.1), sw, IRON, False, metal=0.7, rough=0.5))
        k.extend(beam(stock_pt(-CLAW0 - 0.1, 0.12), stock_pt(-CLAW0 - 0.35, 0.22), 0.03, sw, IRON, False, metal=0.6, rough=0.5))
    # the windlass at the back: an axle with handspikes, a rope to the slider
    ww = {"winch": 1.0}
    wc = stock_pt(-WINCH, 0.1)
    k.extend(cyl(wc - Vector((0.42, 0, 0)), wc + Vector((0.42, 0, 0)), 0.07, 8, ww, OAK, True))
    for s in (1, -1):
        for j in range(4):
            a = math.pi / 2 * j + 0.4
            d = Vector((0, math.cos(a), math.sin(a)))
            hub = wc + Vector((s * 0.36, 0, 0))
            k.extend(cyl(hub, hub + d * 0.42, 0.022, 4, ww, DARK, True, caps=False))
    k.extend(cyl(stock_pt(-CLAW0 - 1.0, 0.06), wc + Vector((0, 0, -0.02)), 0.012, 4, {"slider": 1.0}, ROPE, False, 0, 0.9, caps=False))
    # the stone in the trough
    k.extend(sphere(stock_pt(STONE_F, 0.16), 0.11 if not far else 0.12, {"stone": 1.0}, STONE, 4 if far else 6, 6 if far else 10))
    if not far:
        # a spare stone or two on the bed
        for j, (f, x) in enumerate(((-0.6, 0.38), (-0.8, 0.3))):
            k.extend(sphere(V(f, 0.64 + 0.1, x), 0.11, fw, STONE))
    return k

def engine_pose(r, slide=SLIDE, arm=None, winch=0.0, stone=1.0, frame=None, arm_l=None, arm_r=None, slider_extra=None, wheels=0.0):
    """slide: how far back the slider is; arm: arm angle (by default the one the string's length gives)."""
    if arm is None: arm = arm_for_slide(slide)
    loc = {}
    if frame is not None: loc["frame"] = frame
    d = Vector(stock_pt(-1.0) - stock_pt(0.0)).normalized()
    loc["slider"] = T(d * slide) if slider_extra is None else slider_extra
    loc["winch"] = Matrix.Rotation(winch, 4, "X")
    loc["stone"] = Matrix.Scale(max(stone, 1e-4), 4)
    for s, sd in ((1, "l"), (-1, "r")):
        a = arm if (arm_l if s == 1 else arm_r) is None else (arm_l if s == 1 else arm_r)
        loc["arm_" + sd] = Matrix.Rotation(s * (a - ARM_REST), 4, "Z")
    for i in range(4): loc["wheel%d" % i] = Matrix.Rotation(wheels, 4, "X")
    D = r.pose(loc)
    # bowstring halves: map the rest segment (tip to claw) onto the posed one, stretched along it
    for s, sd in ((1, "l"), (-1, "r")):
        a0 = arm_tip(s, ARM_REST); b0 = claw_pt(0.0)
        a1 = D["arm_" + sd] @ a0
        if slider_extra is None and slide < 0.02 and arm < ARM_REST + 0.3:
            b1 = D["frame"] @ claw_pt(0.0)
        else:
            b1 = D["slider"] @ b0
        # when the string isn't held by the claw (just after release) it runs straight between the tips
        if stone < 0 or (arm_l is not None or arm_r is not None):
            b1 = (D["arm_l"] @ arm_tip(1, ARM_REST) + D["arm_r"] @ arm_tip(-1, ARM_REST)) / 2
        v0 = b0 - a0; v1 = b1 - a1
        R = v0.normalized().rotation_difference(v1.normalized()).to_matrix().to_4x4()
        k = v1.length / v0.length
        # stretch along the segment only
        y = v0.normalized()
        S = Matrix.Identity(4)
        for i_ in range(3):
            for j_ in range(3): S[i_][j_] = (1.0 if i_ == j_ else 0.0) + (k - 1.0) * y[i_] * y[j_]
        D["string_" + sd] = T(a1) @ R @ S @ T(-a0)
    return D

def engine_clips(r):
    clips = []
    # idle: drawn and loaded, a creak of the frame now and then
    N = 48; fr = []
    for i in range(N + 1):
        t = i / FPS
        c = kf(t, [(0, 0.0), (0.9, 0.0), (1.1, 1.0), (1.4, 0.0), (2.0, 0.0)])
        fr.append(engine_pose(r, frame=about(V(0, 0.4), H.rot(pitch=0.004 * c))))
    clips.append(("idle", True, fr))
    # roll: the bed's wheels turn once (the crew push it); loaded as in idle
    N = 24; fr = []
    for i in range(N + 1):
        u = i / N
        fr.append(engine_pose(r, wheels=2 * math.pi * u, frame=T(V(0, 0.006 * abs(math.sin(2 * math.pi * 3 * u))))))
    clips.append(("roll", True, fr))
    # shoot: release, then run the slider forward, wind it back, load
    N = 84; fr = []
    for i in range(N + 1):
        t = i / FPS
        rel = t - RELEASE
        if rel < 0:
            # the aimer settles and pulls the trigger
            fr.append(engine_pose(r, frame=about(V(0, 0.4), H.rot(pitch=0.003 * math.sin(t * 20)))))
            continue
        # arms: snap forward past slack, then ring down
        snap = min(1.0, rel / 0.06)
        ring = math.exp(-rel * 9.0) * math.cos(rel * 55.0) * 0.18 if rel > 0.06 else 0.0
        drawn = arm_for_slide(SLIDE)
        arm = drawn + (ARM_REST - 0.12 - drawn) * ease(snap) + (0.12 * ease(min(1.0, max(0.0, (rel - 0.06) / 0.15)))) + ring
        # recoil: the frame bucks up at the front and settles
        kick = kf(rel, [(0, 0.0), (0.04, 1.0), (0.25, -0.3), (0.5, 0.0)])
        frame = T(V(-0.04 * kick, 0.02 * kick)) @ about(V(-0.9, 0.3), H.rot(pitch=0.035 * kick))
        # the slider: still drawn at first, run forward to catch the string, then wound back
        fwd_ = kf(t, [(0, 0.0), (0.75, 0.0), (1.1, 1.0)])
        back = kf(t, [(0, 0.0), (1.2, 0.0), (2.7, 1.0)])
        slide = SLIDE * (1 - fwd_) if t < 1.15 else SLIDE * back
        caught = t >= 1.15
        winch = 0.0 if t < 1.2 else (t - 1.2) / 1.5 * 2 * math.pi * 2.2 if t < 2.7 else 2 * math.pi * 2.2
        stone = 0.0 if rel > 0.03 and t < 3.0 else 1.0
        if t > 2.95: stone = min(1.0, (t - 2.95) / 0.1)
        if not caught:
            # string straight between the tips while the slider runs up to it
            D = engine_pose(r, slide=slide, arm=arm, winch=winch, stone=-1.0, frame=frame, arm_l=arm, arm_r=arm)
            D["stone"] = D["slider"] @ about(r.bdef["stone"][1], Matrix.Scale(max(stone, 1e-4), 4))
        else:
            D = engine_pose(r, slide=slide, winch=winch, stone=stone, frame=frame)
        fr.append(D)
    clips.append(("shoot", False, fr))
    # hit
    N = 14; fr = []
    for i in range(N + 1):
        t = i / FPS
        j = kf(t, [(0, 0.0), (0.06, 1.0), (0.25, 0.4), (0.58, 0.0)])
        fr.append(engine_pose(r, frame=T(V(-0.06 * j, 0.0)) @ about(V(0, 0.3), H.rot(roll=0.05 * j, yaw=0.04 * j))))
    clips.append(("hit", False, fr))
    # die: the front wheels give, the frame pitches down onto its nose and slews, the arms tear loose
    N = 54; fr = []
    for i in range(N + 1):
        t = i / FPS
        fall = kf(t, [(0, 0.0), (0.15, 0.0), (0.7, 1.0), (0.8, 0.93), (0.9, 1.0)])
        frame = T(V(0.1 * fall, -0.18 * fall)) @ about(V(1.1, 0.0), H.rot(pitch=-0.3 * fall, roll=0.22 * fall, yaw=0.12 * fall))
        D = engine_pose(r, frame=frame, stone=1.0 if t < 0.5 else 1.0)
        # arms: snap free and drop to the ground beside the frame
        for s, sd in ((1, "l"), (-1, "r")):
            drop = kf(t - (0.1 if s == 1 else 0.25), [(0, 0.0), (0.2, 0.0), (0.75, 1.0)])
            sp = V(SPRING_F, STOCK_H + 0.02, s * SPRING_X)
            M = T(V(0.2 * drop, -(STOCK_H - 0.08) * drop, s * 0.35 * drop)) @ about(sp, H.rot(roll=s * 1.2 * drop, yaw=s * 0.6 * drop))
            D["arm_" + sd] = D["frame"] @ M
        # the string goes slack between the fallen arm tips
        for s, sd in ((1, "l"), (-1, "r")):
            a0 = arm_tip(s, ARM_REST); b0 = claw_pt(0.0)
            D["string_" + sd] = D["arm_" + sd] @ T(Vector((0, 0, 0))) @ about(a0, Matrix.Scale(0.4, 4))
        # the slider slides forward off the stock
        sl = kf(t, [(0, 0.0), (0.4, 0.0), (1.0, 1.0)])
        D["slider"] = D["frame"] @ T(V(0.9 * sl, -0.5 * sl, 0.2 * sl)) @ T(Vector(stock_pt(-1.0) - stock_pt(0.0)).normalized() * SLIDE)
        D["stone"] = D["slider"] @ T(V(0.3 * sl, -0.6 * sl))
        fr.append(D)
    clips.append(("die", False, fr))
    return clips

def build_engine():
    r = engine_rig()
    kits = {"engine": engine_mesh(False), "engine@far": engine_mesh(True)}
    # the stone's launch point (where the game starts its flight), in the engine's own space
    rel = godot_rows(T(stock_pt(STONE_F - SLIDE, 0.16)))
    export("engine", r, engine_clips(r), kits, {}, {"roll": 2 * math.pi * BW, "idle": 0.0},
           {"release": RELEASE, "muzzle": [round(rel[3], 3), round(rel[7], 3), round(rel[11], 3)]})

if __name__ == "__main__":
    build_chariot()
    build_engine()
