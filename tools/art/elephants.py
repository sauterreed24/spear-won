"""Build the war elephants for Spear-Won's crowd renderer.

Run with Blender's Python module (bpy), headless:
    python tools/art/elephants.py [out-dir]          (default game/assets/elephants)

Nothing is downloaded: both elephants are modelled, rigged and animated here, the way
tools/art/horses.py builds the horse (whose distance-field and meshing helpers this script imports).

Two species, two data sets (each its own skeleton, clips and table):
    african   Carthage's elephants: the North African forest elephant (Loxodonta cyclotis), about
              2.45 m at the shoulder, a fairly level back, big rounded ears, thin straight tusks
              pointing down. A saddle cloth and rope girth; a mahout on the neck and a javelin man
              sitting behind him. No tower: the small forest elephant probably never carried one.
    indian    Alexander's elephants from the Punjab (Elephas maximus), about 2.75 m, the back
              highest in the middle, the twin domes of the head, small ears folded at the top,
              shorter upcurved tusks, pink freckling on the trunk and ears. A wooden fighting tower
              on a big saddle cloth; a mahout on the neck and two men in the tower.

Outputs, per species, read by game/view/crowd/crowd.gd like the horses:
    <sp>.json        bones, clips, kits, and per clip and frame the crew seats (3x4 row-major,
                     Godot axes, elephant space): "neck" (the mahout, astride), "back" (a rider
                     astride behind him), "tower_l"/"tower_r" (men standing in the tower)
    <sp>_anim.bin    float32 rows: a 3x4 skinning matrix per bone per baked frame (Godot axes)
    <kit>.bin        vertex streams and indices (near and far detail)

Hide: vertices with CUSTOM2.z = 5 are elephant skin. CUSTOM3 is its colour (a = how much pink
freckling), CUSTOM2.x how much of the trunk's ring wrinkles; soldier.gdshader adds the wrinkles.
"""
import sys, os, json, math, time
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import horses as H          # the distance field, meshing and posing helpers
import bpy
from mathutils import Vector, Matrix

ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ARGS[0] if ARGS else os.path.join(ROOT, "game/assets/elephants")
ONLY = [a[7:] for a in sys.argv[1:] if a.startswith("--only=")]
os.makedirs(OUT, exist_ok=True)

P, V = H.P, H.V
C3, C4, C4i = H.C3, H.C4, H.C4i
ellipsoid, rcone, frame, smin, loft = H.ellipsoid, H.rcone, H.frame, H.smin, H.loft
T, about, rot, kf, ease, bump, hermite = H.T, H.about, H.rot, H.kf, H.ease, H.bump, H.hermite
pitch_up, flex, yaw_left, roll_left_up = H.pitch_up, H.flex, H.yaw_left, H.roll_left_up
def R(pitch=0.0, yaw=0.0, roll=0.0): return rot(pitch, yaw, roll)
smoothstep = H.smoothstep
Part = H.Part
FPS = 24

# ------------------------------------------------------------------ the two species

SPECIES = {
    "african": dict(
        # trunk profile from the rump to the chest: (forward, top, bottom, half-width, egg)
        rump=((-1.13, 1.70), (0.45, 0.34, 0.47)),
        body=[(-1.42, 1.78, 1.56, 0.12, 0.0), (-1.33, 1.95, 1.36, 0.33, 0.0), (-1.18, 2.11, 1.20, 0.50, 0.0), (-0.98, 2.24, 1.10, 0.61, -0.05),
              (-0.70, 2.31, 1.06, 0.66, -0.08), (-0.30, 2.30, 1.04, 0.69, -0.10), (0.10, 2.32, 1.05, 0.69, -0.12),
              (0.45, 2.39, 1.10, 0.65, -0.15), (0.75, 2.45, 1.18, 0.58, -0.2), (1.00, 2.42, 1.30, 0.50, -0.15),
              (1.18, 2.27, 1.42, 0.40, 0.0), (1.28, 2.05, 1.58, 0.26, 0.0)],
        neck=((1.15, 2.02), (0.36, 0.48, 0.58)),
        head=dict(cran=((1.44, 2.16), (0.44, 0.50, 0.55), 28), face=((1.70, 2.02), (0.33, 0.27, 0.46)),
                  cheek=((1.48, 1.72, 0.24), (0.23, 0.32, 0.27)), jaw=((1.64, 1.48), (0.18, 0.21, 0.14)),
                  domes=None, eye=(1.66, 2.06, 0.33)),
        trunk=[(1.83, 1.94, 0.23), (1.96, 1.62, 0.175), (2.02, 1.25, 0.135), (2.03, 0.88, 0.108), (2.01, 0.52, 0.09),
               (2.03, 0.26, 0.075), (2.11, 0.13, 0.062)],
        tusk=dict(root=(1.84, 1.58, 0.17), dir=(0.52, -0.84, 0.13), length=0.62, r=0.055, curve=0.05),
        ear=dict(top=(1.30, 2.55), bot=(1.40, 1.80), side=0.40, width=0.86, hang=0.5, fold=0.0, round=0.85, stand=0.3),
        fleg=dict(sho=(0.98, 1.74), elb=(0.82, 1.16), wri=(0.84, 0.47), toe=(0.86, 0.0), x=0.42,
                  st=[(0.98, 1.74, 0.34, 0.30), (0.91, 1.45, 0.29, 0.26), (0.84, 1.17, 0.245, 0.23), (0.83, 0.94, 0.215, 0.205),
                      (0.835, 0.70, 0.198, 0.19), (0.84, 0.48, 0.186, 0.18), (0.85, 0.27, 0.19, 0.188), (0.86, 0.09, 0.21, 0.207),
                      (0.86, 0.0, 0.214, 0.212)]),
        hleg=dict(hip=(-0.86, 1.80), kne=(-0.67, 1.07), ank=(-0.78, 0.41), toe=(-0.76, 0.0), x=0.40,
                  st=[(-0.86, 1.82, 0.38, 0.30), (-0.78, 1.45, 0.32, 0.265), (-0.68, 1.08, 0.235, 0.215), (-0.72, 0.80, 0.205, 0.19),
                      (-0.76, 0.56, 0.188, 0.172), (-0.78, 0.41, 0.175, 0.165), (-0.775, 0.21, 0.178, 0.168), (-0.765, 0.06, 0.192, 0.18),
                      (-0.76, 0.0, 0.196, 0.185)]),
        tail=[(-1.36, 1.93), (-1.47, 1.66), (-1.495, 1.39), (-1.49, 1.12)],
        skin=(0.42, 0.36, 0.31), mud=(0.52, 0.40, 0.29), freckle=0.0, tower=False,
        neck_seat=(1.16, -0.13), back_seat=(0.36, -0.08)),
    "indian": dict(
        body=[(-1.30, 1.98, 1.42, 0.27, 0.0), (-1.22, 2.24, 1.18, 0.50, 0.0), (-1.02, 2.50, 1.04, 0.64, -0.05),
              (-0.70, 2.68, 0.98, 0.71, -0.08), (-0.30, 2.75, 0.95, 0.74, -0.10), (0.10, 2.74, 0.96, 0.74, -0.12),
              (0.45, 2.70, 1.00, 0.70, -0.15), (0.75, 2.64, 1.08, 0.63, -0.2), (1.00, 2.52, 1.20, 0.55, -0.15),
              (1.18, 2.30, 1.36, 0.44, 0.0), (1.28, 2.06, 1.55, 0.30, 0.0)],
        neck=((1.15, 2.06), (0.38, 0.48, 0.58)),
        head=dict(cran=((1.42, 2.18), (0.40, 0.45, 0.50), 30), face=((1.66, 2.02), (0.30, 0.24, 0.42)),
                  cheek=((1.46, 1.74, 0.22), (0.21, 0.30, 0.25)), jaw=((1.62, 1.50), (0.17, 0.2, 0.13)),
                  domes=((1.47, 2.50, 0.14), (0.19, 0.22, 0.20)), eye=(1.63, 2.08, 0.31)),
        trunk=[(1.80, 1.94, 0.22), (1.92, 1.64, 0.17), (1.97, 1.28, 0.135), (1.98, 0.90, 0.11), (1.96, 0.54, 0.09),
               (1.98, 0.28, 0.076), (2.05, 0.14, 0.064)],
        tusk=dict(root=(1.78, 1.60, 0.165), dir=(0.80, -0.55, 0.12), length=0.58, r=0.06, curve=0.22),
        ear=dict(top=(1.32, 2.40), bot=(1.38, 1.88), side=0.40, width=0.5, hang=0.14, fold=0.10, round=0.6, stand=0.12),
        fleg=dict(sho=(0.98, 1.76), elb=(0.82, 1.16), wri=(0.84, 0.47), toe=(0.86, 0.0), x=0.44,
                  st=[(0.98, 1.76, 0.36, 0.31), (0.91, 1.45, 0.30, 0.27), (0.84, 1.17, 0.255, 0.24), (0.83, 0.94, 0.225, 0.215),
                      (0.835, 0.70, 0.208, 0.2), (0.84, 0.48, 0.196, 0.19), (0.85, 0.27, 0.2, 0.198), (0.86, 0.09, 0.22, 0.217),
                      (0.86, 0.0, 0.224, 0.222)]),
        hleg=dict(hip=(-0.86, 1.84), kne=(-0.67, 1.07), ank=(-0.78, 0.41), toe=(-0.76, 0.0), x=0.42,
                  st=[(-0.86, 1.88, 0.40, 0.32), (-0.78, 1.47, 0.33, 0.275), (-0.68, 1.08, 0.245, 0.225), (-0.72, 0.80, 0.215, 0.2),
                      (-0.76, 0.56, 0.198, 0.182), (-0.78, 0.41, 0.185, 0.175), (-0.775, 0.21, 0.188, 0.178), (-0.765, 0.06, 0.2, 0.19),
                      (-0.76, 0.0, 0.205, 0.195)]),
        tail=[(-1.27, 2.08), (-1.32, 1.78), (-1.33, 1.48), (-1.32, 1.18)],
        skin=(0.44, 0.415, 0.395), mud=(0.52, 0.43, 0.34), freckle=1.0, tower=True,
        neck_seat=(1.16, -0.13), back_seat=(0.30, -0.08)),
}

SP = None       # the species being built

# ------------------------------------------------------------------ the body as a distance field

PRIMS = []
LABELS = ["body", "head", "trunk", "fleg", "hleg", "foot", "tail"]
def add(prim, k, label): PRIMS.append((prim[0], prim[1], k, label))

def build_prims():
    PRIMS.clear()
    S = SP
    add(loft([(P(f, (t + b) / 2), (t - b) / 2, w, e) for f, t, b, w, e in S["body"]], sub=3), 0.0, "body")
    # the flank and the big shoulder and haunch masses
    for s in (1, -1):
        add(ellipsoid(P(0.82, 1.80, 0.40 * s), (0.22, 0.40, 0.46)), 0.18, "body")
        add(ellipsoid(P(-0.88, 1.86, 0.40 * s), (0.25, 0.44, 0.48)), 0.2, "body")
    if S.get("rump"):       # rounds off the back end; without it the profile stops at a flat wall
        (rf, ru), rr = S["rump"]
        add(ellipsoid(P(rf, ru), rr), 0.22, "body")
    (nf, nu), nr = S["neck"]
    add(ellipsoid(P(nf, nu), nr), 0.22, "body")
    hd = S["head"]
    (cf, cu), cr, tilt = hd["cran"]
    add(ellipsoid(P(cf, cu), cr, frame(P(math.cos(math.radians(tilt)), -math.sin(math.radians(tilt))) - P(0, 0))), 0.2, "head")
    (ff, fu), fr = hd["face"]
    add(ellipsoid(P(ff, fu), fr), 0.16, "head")
    (kf_, ku, kx), kr = hd["cheek"]
    for s in (1, -1): add(ellipsoid(P(kf_, ku, kx * s), kr), 0.14, "head")
    (jf, ju), jr = hd["jaw"]
    add(ellipsoid(P(jf, ju), jr), 0.1, "head")
    if hd["domes"]:
        (df, du, dx), dr = hd["domes"]
        for s in (1, -1): add(ellipsoid(P(df, du, dx * s), dr), 0.14, "head")
    # the brow over the small eye
    ef, eu, ex = hd["eye"]
    for s in (1, -1): add(ellipsoid(P(ef - 0.01, eu + 0.06, (ex - 0.02) * s), (0.06, 0.09, 0.05)), 0.06, "head")
    # trunk: a tapering tube down to the ground
    add(loft([(P(f, u), r, r * 1.04, 0.0) for f, u, r in S["trunk"]], up_hint=(0, -1, 0), sub=3), 0.14, "trunk")
    # legs
    for s in (1, -1):
        fl = S["fleg"]; hl = S["hleg"]
        add(loft([(P(f, u, fl["x"] * s), b, a, 0.0) for f, u, b, a in fl["st"]], up_hint=(0, -1, 0), sub=3), 0.15, "fleg")
        add(loft([(P(f, u, hl["x"] * s), b, a, 0.0) for f, u, b, a in hl["st"]], up_hint=(0, -1, 0), sub=3), 0.17, "hleg")
        # the point of the elbow behind the forearm
        ef_, eu_ = fl["elb"]
        add(ellipsoid(P(ef_ - 0.12, eu_ + 0.02, fl["x"] * s), (0.13, 0.13, 0.16)), 0.1, "fleg")
        # the round feet, a little wider at the sole
        for leg, lab in ((fl, "foot"), (hl, "foot")):
            tf, _ = leg["toe"]
            r = leg["st"][-1][2]
            add(rcone(P(tf, 0.16, leg["x"] * s), P(tf + 0.01, 0.02, leg["x"] * s), r * 0.92, r * 1.04), 0.05, lab)
    # tail root
    t0, t1 = S["tail"][0], S["tail"][1]
    add(rcone(P(*t0), P(*t1), 0.07, 0.05), 0.08, "tail")

def sdf_grid(step):
    lo = np.array([-1.05, -2.35, -0.02]); hi = np.array([1.05, 1.75, 3.15])
    n = np.ceil((hi - lo) / step).astype(int) + 1
    xs = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    F = np.full(n, 1.0, dtype=np.float32)
    for fn, (blo, bhi), k, lab in PRIMS:
        m = k + 0.03
        i0 = np.maximum(np.floor((blo - m - lo) / step).astype(int), 0)
        i1 = np.minimum(np.ceil((bhi + m - lo) / step).astype(int) + 1, n)
        sub = np.stack(np.meshgrid(xs[0][i0[0]:i1[0]], xs[1][i0[1]:i1[1]], xs[2][i0[2]:i1[2]], indexing="ij"), -1)
        d = fn(sub.reshape(-1, 3)).reshape(sub.shape[:3])
        blk = F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]]
        F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = smin(blk.astype(np.float64), d, k)
    z = xs[2][None, None, :]
    F = np.maximum(F, (-z).astype(np.float32))
    return F, lo, step

def labels_at(pts):
    best = np.full(len(pts), 1e9); lab = np.zeros(len(pts), int)
    for fn, _, k, l in PRIMS:
        d = fn(pts)
        m = d < best; best[m] = d[m]; lab[m] = LABELS.index(l)
    return lab

def sdf_at(p):
    d = np.full(len(p), 1.0)
    for fn, _, k, _ in PRIMS: d = smin(d, fn(p), k)
    return np.maximum(d, -p[:, 2])

def sdf_normals(pts, e=3e-3):
    g = np.stack([sdf_at(pts + d) - sdf_at(pts - d) for d in np.eye(3) * e], 1)
    return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-12)

def surface_point(origin, direction, far=1.2):
    o = np.asarray(origin, np.float64); dv = np.asarray(direction, np.float64); dv = dv / np.linalg.norm(dv)
    lo, hi = 0.0, far
    for _ in range(32):
        m = (lo + hi) / 2
        if sdf_at((o + dv * m)[None])[0] < 0: lo = m
        else: hi = m
    return o + dv * lo

def top_at(f, l=0.0):
    """Height of the back's surface at (forward, left)."""
    return float(surface_point(P(f, 1.6, l), np.array([0, 0, 1.0]), 2.0)[2])

def make_body_mesh(step, target_tris):
    t0 = time.time()
    F, lo, st = sdf_grid(step)
    v, f = H.surface_nets(F, lo, st)
    print("surface nets", len(v), "verts", len(f), "quads", round(time.time() - t0, 1), "s")
    me = bpy.data.meshes.new("ele"); me.from_pydata(v.tolist(), [], f.tolist()); me.update()
    o = bpy.data.objects.new("ele", me); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    lab = labels_at(v)
    g = o.vertex_groups.new(name="detail")
    keep = {"head": 0.7, "trunk": 0.6, "foot": 0.4, "tail": 0.5}
    for name, w in keep.items():
        ids = np.nonzero(lab == LABELS.index(name))[0].tolist()
        if ids: g.add(ids, w, "REPLACE")
    sm = o.modifiers.new("smooth", "SMOOTH"); sm.factor = 0.5; sm.iterations = 3
    bpy.ops.object.modifier_apply(modifier="smooth")
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    dec = o.modifiers.new("dec", "DECIMATE"); dec.ratio = target_tris / tris
    dec.vertex_group = "detail"; dec.invert_vertex_group = True; dec.vertex_group_factor = 1.0; dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    print("decimated to", len(me.polygons), "tris", round(time.time() - t0, 1), "s")
    return o

def lod_copy(o, tris):
    o2 = o.copy(); o2.data = o.data.copy(); bpy.context.scene.collection.objects.link(o2)
    for m in list(o2.modifiers): o2.modifiers.remove(m)
    bpy.context.view_layer.objects.active = o2
    dec = o2.modifiers.new("dec", "DECIMATE"); dec.ratio = tris / len(o2.data.polygons); dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    return o2

# ------------------------------------------------------------------ skeleton

BONES = []; BDEF = {}
def bone(name, parent, h, t, deform=True):
    BONES.append(name); BDEF[name] = (parent, Vector(h), Vector(t), deform)

TRUNK_N = 6
def trunk_path(n=TRUNK_N):
    """The trunk's centre line resampled into n equal bones (rest pose)."""
    pts = [np.array(P(f, u)) for f, u, _ in SP["trunk"]]
    seg = [np.linalg.norm(b - a) for a, b in zip(pts, pts[1:])]
    L = sum(seg); out = []
    for i in range(n + 1):
        s = L * i / n; acc = 0.0
        for j, d in enumerate(seg):
            if s <= acc + d + 1e-9:
                out.append(pts[j] + (pts[j + 1] - pts[j]) * ((s - acc) / d)); break
            acc += d
    return out

def ear_root(s):
    """The line on the side of the head the ear hangs from, sunk a little into the skin."""
    e = SP["ear"]
    out = []
    for f, u in (e["top"], e["bot"]):
        q = surface_point(P(f, u, 0.0), np.array([s * 1.0, 0, 0]), 1.2)
        out.append(q - np.array([s * 0.03, 0, 0]))
    return out[0], out[1]

def build_skeleton():
    BONES.clear(); BDEF.clear()
    S = SP
    bone("root", None, V(0, 0), V(0.4, 0), False)
    bone("body", "root", V(0, 1.7), V(0.4, 1.7), False)
    bone("pelvis", "body", V(-0.2, 1.9), V(-1.2, 1.9))
    bone("spine1", "body", V(-0.2, 1.9), V(0.3, 1.95))
    bone("spine2", "spine1", V(0.3, 1.95), V(0.7, 2.0))
    bone("chest", "spine2", V(0.7, 2.0), V(1.05, 2.0))
    bone("neck", "chest", V(1.0, 2.0), V(1.3, 2.08))
    bone("head", "neck", V(1.3, 2.08), V(1.78, 1.92))
    tp = trunk_path()
    for i in range(TRUNK_N):
        bone("trunk%d" % (i + 1), "head" if i == 0 else "trunk%d" % i, Vector(tp[i]), Vector(tp[i + 1]))
    for s, sd in ((1, "l"), (-1, "r")):
        a, b = ear_root(s)
        bone("ear_" + sd, "head", Vector((a + b) / 2), Vector((a + b) / 2 + np.array([0.3 * s, 0.4, -0.1])))
    tl = S["tail"]
    for i in range(3):
        bone("tail%d" % (i + 1), "pelvis" if i == 0 else "tail%d" % i, V(*tl[i]), V(*tl[i + 1]))
    for s, sd in ((1, "l"), (-1, "r")):
        fl = S["fleg"]; x = fl["x"] * s
        bone("upper_f" + sd, "chest", V(*fl["sho"], x), V(*fl["elb"], x))
        bone("lower_f" + sd, "upper_f" + sd, V(*fl["elb"], x), V(*fl["wri"], x))
        bone("foot_f" + sd, "lower_f" + sd, V(*fl["wri"], x), V(*fl["toe"], x))
        hl = S["hleg"]; x = hl["x"] * s
        bone("upper_h" + sd, "pelvis", V(*hl["hip"], x), V(*hl["kne"], x))
        bone("lower_h" + sd, "upper_h" + sd, V(*hl["kne"], x), V(*hl["ank"], x))
        bone("foot_h" + sd, "lower_h" + sd, V(*hl["ank"], x), V(*hl["toe"], x))

def make_armature():
    ad = bpy.data.armatures.new("rig"); ao = bpy.data.objects.new("rig", ad)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for n in BONES:
        par, h, t, deform = BDEF[n]
        eb = ad.edit_bones.new(n); eb.head = h; eb.tail = t; eb.use_deform = deform
        if par: eb.parent = ad.edit_bones[par]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ao

def heat_weights(mesh_obj, arm_obj):
    for o in (mesh_obj, arm_obj): o.scale = (4, 4, 4)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True); arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    for o in (mesh_obj, arm_obj): o.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    return group_weights(mesh_obj)

def group_weights(mesh_obj):
    names = {g.index: g.name for g in mesh_obj.vertex_groups}
    out = []
    for v in mesh_obj.data.vertices:
        d = {}
        for g in v.groups:
            n = names[g.group]
            if n in BDEF and g.weight > 0.01: d[n] = g.weight
        out.append(d)
    return out

def chain_weights(p, chain):
    """Weights along a chain of bones (by projection onto their segments), blended at the joints."""
    q = np.asarray(p, np.float64)
    best = None
    for i, b in enumerate(chain):
        h = np.array(BDEF[b][1]); t = np.array(BDEF[b][2])
        d = t - h; L2 = d @ d
        u = float(np.clip((q - h) @ d / L2, 0.0, 1.0))
        dist = np.linalg.norm(q - (h + d * u))
        if best is None or dist < best[0]: best = (dist, i, u)
    _, i, u = best
    w = {chain[i]: 1.0}
    if u < 0.25 and i > 0: a = 0.5 - 2 * u; w = {chain[i]: 1 - a, chain[i - 1]: a}
    elif u > 0.75 and i < len(chain) - 1: a = 2 * (u - 0.75); w = {chain[i]: 1 - a, chain[i + 1]: a}
    return w

def fix_weights(vs, lab, weights):
    out = []
    trunk = ["trunk%d" % (i + 1) for i in range(TRUNK_N)]
    tail = ["tail1", "tail2", "tail3"]
    for i, w in enumerate(weights):
        L = LABELS[lab[i]]; x = vs[i][0]; sd = "l" if x > 0 else "r"
        f = -vs[i][1]; u = vs[i][2]
        w = dict(w)
        if L == "trunk":
            cw = chain_weights(vs[i], trunk)
            k = smoothstep(1.95, 1.75, u) if f < 1.95 else 1.0
            w = {b: x_ * k for b, x_ in cw.items()}
            if k < 1: w["head"] = w.get("head", 0.0) + (1 - k)
        elif L == "head" and f > 1.25:
            w = {"head": 1.0} if f > 1.4 else {"head": smoothstep(1.25, 1.4, f), "neck": 1 - smoothstep(1.25, 1.4, f)}
        elif L == "tail":
            cw = chain_weights(vs[i], tail)
            k = smoothstep(1.98, 1.85, u)
            w = {b: x_ * k for b, x_ in cw.items()}; w["pelvis"] = w.get("pelvis", 0.0) + (1 - k)
        elif L == "foot" or u < 0.30:
            front = f > 0
            if u < 0.5 and abs(abs(x) - (SP["fleg"]["x"] if front else SP["hleg"]["x"])) < 0.3:
                w = {("foot_f" if front else "foot_h") + sd: 1.0} if u < 0.30 else w
        w = {b: x_ for b, x_ in w.items() if x_ > 0.005 and BDEF[b][3]}
        top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
        sm = sum(x_ for _, x_ in top) or 1.0
        out.append({b: x_ / sm for b, x_ in top})
    return out

# ------------------------------------------------------------------ surface: hide and its colours

HIDE = 5.0
IVORY = (0.80, 0.74, 0.60); NAIL = (0.55, 0.52, 0.46); EYE = (0.03, 0.022, 0.018)
WOOD = (0.40, 0.27, 0.15); DARK_WOOD = (0.25, 0.17, 0.10); ROPE = (0.55, 0.47, 0.32)
BRONZE = H.BRONZE; GOLD = H.GOLD; TINT = H.TINT; LEATHER = H.LEATHER; LINEN = H.LINEN

def hash3(p):
    return math.modf(math.sin(p[0] * 12.9898 + p[1] * 78.233 + p[2] * 37.719) * 43758.5453)[0] % 1.0

def body_part(o, weights):
    me = o.data
    me.calc_loop_triangles()
    vs = np.array([v.co[:] for v in me.vertices])
    lab = labels_at(vs)
    NRM = sdf_normals(vs)
    # how much open sky each point sees, from the distance field itself: dark in the creases behind the legs,
    # under the belly and where the ears and trunk join
    open_ = np.ones(len(vs))
    for d, k in ((0.05, 0.9), (0.12, 0.8), (0.28, 0.6), (0.55, 0.35)):
        open_ -= k * np.clip((d - np.asarray(sdf_at(vs + NRM * d)).reshape(-1)) / d, 0, 1) * 0.42
    under = np.clip(0.72 + 0.4 * (NRM[:, 2] + 0.5), 0.6, 1.0)
    open_ = np.clip(open_, 0.3, 1.0) * under
    S = SP
    skin = np.array(S["skin"]); mud = np.array(S["mud"])
    p = Part()
    for i, v in enumerate(me.vertices):
        L = LABELS[lab[i]]
        x, f, u = v.co.x, -v.co.y, v.co.z
        n = Vector(NRM[i])
        c = skin.copy()
        # dust and dried mud on the legs and belly, darker in the creases under the body
        m = smoothstep(0.75, 0.15, u) * 0.85
        m = max(m, 0.4 * smoothstep(1.25, 0.95, u) * (1.0 if L == "body" else 0.0))
        c = c + (mud - c) * m
        if n.z < -0.4 and L == "body": c = c * 0.82
        # the top of the back paler where the sun bleaches the dust
        if n.z > 0.6 and u > 2.0: c = c * 1.08
        c = c * open_[i]
        ring = 0.0; fr = 0.0
        if L == "trunk":
            ring = 1.0
            c = c * (0.95 + 0.05 * smoothstep(0.3, 1.6, u))
        if S["freckle"] > 0:
            # pink depigmentation on the trunk base, the face and the ear edges (Asian elephants)
            if L in ("trunk", "head") and f > 1.55 and u > 1.1: fr = smoothstep(1.1, 1.7, u) * 0.9
        if L == "foot" and u < 0.13:
            # toenails round the front of the feet
            leg = S["fleg"] if f > 0 else S["hleg"]
            cx = leg["x"] * (1 if x > 0 else -1); cf = leg["toe"][0]
            ang = math.atan2(x - cx, f - cf)
            nails = 5 if f > 0 else 4
            k = (ang / (math.pi * 0.62) + 1) / 2 * nails
            if abs(ang) < math.pi * 0.62 and abs(k - math.floor(k) - 0.5) < 0.32 and u > 0.02:
                p.add(v.co, n, weights[i], NAIL, 0.0, 0.5, 0.0); continue
        p.add(v.co, n, weights[i], (float(c[0]), float(c[1]), float(c[2])), ring, 0.82, HIDE, fr)
    q = Part(); copies = {}
    cls = [round(mm[2]) for mm in p.mr]
    for t in me.loop_triangles:
        tv = list(t.vertices)
        cs = [cls[i] for i in tv]
        k = max(set(cs), key=cs.count)
        src = next(i for i in tv if cls[i] == k)
        ids = []
        for i in tv:
            key = (i, k)
            if key not in copies:
                j = i if cls[i] == k else src
                copies[key] = q.add(p.v[i], p.n[i], p.w[i], p.col[j][:3], p.mr[j][0], p.mr[j][1], p.mr[j][2], p.col[j][3])
            ids.append(copies[key])
        q.tri(*ids)
    return q, vs

def nearest_weights(pts, vs, weights):
    out = []
    for q in pts:
        d = np.einsum("ij,ij->i", vs - q, vs - q)
        idx = np.argsort(d)[:3]
        acc = {}; tot = 0.0
        for j in idx:
            w = 1.0 / (math.sqrt(d[j]) + 0.01); tot += w
            for b, x in weights[j].items(): acc[b] = acc.get(b, 0.0) + x * w
        out.append({b: x / tot for b, x in acc.items()})
    return out

def tube(path, radius, sides, w_list, col, rough=0.8, metal=0.0, part=0.0, mask=0.0, caps=False):
    p = H.tube([Vector(q) for q in path], radius, sides, w_list, col, rough, metal, part, mask)
    if caps:
        for end in (0, len(path) - 1):
            c = Vector(path[end]); d = (Vector(path[min(end + 1, len(path) - 1)]) - Vector(path[max(end - 1, 0)])).normalized()
            if end == 0: d = -d
            ci = p.add(c + d * 0.002, d, w_list[end], col, metal, rough, part, mask)
            ring = list(range(end * sides, end * sides + sides))
            for k in range(sides): p.tri(ci, ring[k], ring[(k + 1) % sides])
    return p

def eyes():
    p = Part()
    ef, eu, ex = SP["head"]["eye"]
    for s in (1, -1):
        surf = surface_point(P(ef, eu, 0.0), np.array([s * 1.0, 0.25, 0.0]))
        ctr = Vector(surf) - Vector((s * 0.012, 0, 0))
        rings, segs = 4, 8; ids = []
        for j in range(rings + 1):
            th = math.pi * j / rings; row = []
            for k in range(segs):
                ph = 2 * math.pi * k / segs
                d = Vector((math.cos(th) * s, math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph)))
                row.append(p.add(ctr + Vector((d.x * 0.03, d.y * 0.04, d.z * 0.028)), d, {"head": 1.0}, EYE, 0.0, 0.15))
            ids.append(row)
        for j in range(rings):
            for k in range(segs):
                a, b, c, d = ids[j][k], ids[j][(k + 1) % segs], ids[j + 1][k], ids[j + 1][(k + 1) % segs]
                p.tri(a, c, d); p.tri(a, d, b)
    return p

def tusks(far=False):
    p = Part(); t = SP["tusk"]
    for s in (1, -1):
        rf, ru, rx = t["root"]; d = np.array(t["dir"]); L = t["length"]
        base = P(rf, ru, rx * s)
        fwd = P(d[0], d[1], d[2] * s) - P(0, 0)
        fwd = fwd / np.linalg.norm(fwd)
        up = np.array([0, 0, 1.0]); bend = up - fwd * (up @ fwd); bend /= np.linalg.norm(bend)
        n = 4 if far else 7
        # start inside the lip so the tusk grows out of the sheath
        path = [base - fwd * 0.10 + fwd * (L + 0.1) * (i / n) + bend * t["curve"] * (i / n) ** 2 * L for i in range(n + 1)]
        rad = [t["r"] * (1.0 - 0.85 * (i / n) ** 1.6) for i in range(n + 1)]
        p.extend(tube(path, rad, 5 if far else 8, [{"head": 1.0}] * (n + 1), IVORY, 0.4, 0.0, 0.0, 0.0, caps=True))
    return p

def ear_part(far=False):
    """The ears: sheets with a thick rolled rim, hung from a root line on the side of the head and
    standing out from the neck, the back edge furthest. Big and rounded (African) or small with the
    top edge folded over (Indian). The outer face is hide; the inner face is paler and pinker."""
    p = Part(); e = SP["ear"]
    rows, cols = (4, 4) if far else (10, 9)
    for s, sd in ((1, "l"), (-1, "r")):
        a, b = ear_root(s)
        grid = []
        for i in range(rows + 1):
            v = i / rows                         # 0 top of the root, 1 bottom
            root = a + (b - a) * v
            row = []
            for j in range(cols + 1):
                t = j / cols                     # 0 at the root, 1 at the far edge
                # outline: widest a little below the top, the lower lobe hanging down
                prof = math.sin(math.pi * (0.06 + 0.9 * v)) ** e["round"]
                w = e["width"] * (0.35 + 0.65 * prof)
                back = np.array([0, 1.0, 0]) * w * t                         # +y is backward
                down = np.array([0, 0, -1.0]) * e["hang"] * t * (0.25 + 0.75 * v)
                pt = root + back + down
                sx = surface_point(np.array([0.0, pt[1], pt[2]]), np.array([s * 1.0, 0, 0]), 1.2)[0]
                stand = 0.03 + e["stand"] * t ** 1.3 + 0.04 * math.sin(math.pi * t) * (1 - v)
                pt[0] = s * max(abs(root[0]) * (1 - t), abs(sx) + stand) if t > 0 else root[0]
                if e["fold"] > 0 and v < 0.25:
                    # the Indian ear's top edge folds forward and over
                    k = (0.25 - v) / 0.25
                    pt = pt + np.array([s * 0.06 * k, -e["fold"] * k * t, -0.03 * k])
                row.append(pt)
            grid.append(row)
        ids = {}; inner = {}
        skin = np.array(SP["skin"])
        for i in range(rows + 1):
            for j in range(cols + 1):
                q = grid[i][j]
                t = j / cols; v = i / rows
                wt = {"ear_" + sd: smoothstep(0.0, 0.2, t), "head": 1 - smoothstep(0.0, 0.2, t)}
                gi = grid[min(i + 1, rows)][j] - grid[max(i - 1, 0)][j]; gj = grid[i][min(j + 1, cols)] - grid[i][max(j - 1, 0)]
                nrm = Vector(np.cross(gj, gi) * s).normalized()
                if nrm.x * s < 0: nrm = -nrm
                edge = i in (0, rows) or j == cols
                c = skin * (0.93 if edge else 1.0 + 0.05 * t)
                fr = SP["freckle"] * (0.9 if edge else 0.25 * t)
                ids[i, j] = p.add(Vector(q), nrm, wt, tuple(float(x) for x in c), 0.0, 0.85, HIDE, fr)
                # the inner face, a hair inside: pale and pink with dark veins left to the shader's cracks
                ci = skin * 0.75 + np.array([0.16, 0.09, 0.08])
                inner[i, j] = p.add(Vector(q) - nrm * 0.012, -nrm, wt, tuple(float(x) for x in ci), 0.0, 0.85, HIDE, 0.4)
        for i in range(rows):
            for j in range(cols):
                a_, b_, c_, d_ = ids[i, j], ids[i, j + 1], ids[i + 1, j], ids[i + 1, j + 1]
                p.tri(a_, c_, d_); p.tri(a_, d_, b_)
                a_, b_, c_, d_ = inner[i, j], inner[i, j + 1], inner[i + 1, j], inner[i + 1, j + 1]
                p.tri(a_, d_, c_); p.tri(a_, b_, d_)
        if not far:
            # the rolled rim round the free edge
            path = [grid[0][j] for j in range(cols + 1)] + [grid[i][cols] for i in range(1, rows + 1)] + [grid[rows][j] for j in range(cols - 1, -1, -1)]
            ws = []
            for q in path:
                ws.append({"ear_" + sd: 1.0} if abs(q[0]) > abs(a[0]) + 0.08 else {"ear_" + sd: 0.5, "head": 0.5})
            p.extend(tube(path, 0.018, 5, ws, tuple(float(x) for x in skin * 0.9), 0.85, 0.0, HIDE, SP["freckle"] * 0.9))
    return p

def tail_tuft(far=False):
    tl = SP["tail"]
    path = [Vector(P(*tl[-2])), Vector(P(*tl[-1])), Vector(P(tl[-1][0] - 0.01, tl[-1][1] - 0.22))]
    rad = [0.02, 0.026, 0.008]
    w = [{"tail2": 0.5, "tail3": 0.5}, {"tail3": 1.0}, {"tail3": 1.0}]
    p = tube(path, rad, 4 if far else 6, w, (0.08, 0.07, 0.06), 0.9)
    # a flat brush of hair at the tip
    return p

# ------------------------------------------------------------------ war gear

def drape(f0, f1, hem, depth_cols, vs, weights, col_mid, col_edge, mask_mid=1.0, lift=0.03, rows=8, cols=14, under=None):
    """A cloth laid over the back from f0 to f1 and hanging down both flanks to `hem` (height)."""
    k = Part(); grid = []
    for i in range(rows):
        f = f0 + (f1 - f0) * i / (rows - 1)
        row = []
        for j in range(cols):
            t = 2 * j / (cols - 1) - 1; side = 1 if t >= 0 else -1; a = abs(t)
            ang = a * math.radians(100)
            d = np.array([math.sin(ang) * side, 0, math.cos(ang)])
            s_ = surface_point(P(f, 1.75), d, 1.5)
            nrm = sdf_normals(s_[None])[0]
            q = s_ + nrm * lift
            # below the widest part of the barrel the cloth hangs straight down
            if a > 0.6:
                widest = surface_point(P(f, 1.65), np.array([side, 0, 0.0]), 1.5)
                q[0] = side * max(abs(q[0]), abs(widest[0]) + lift)
            if a >= 0.999 or q[2] < hem:
                q[2] = max(min(q[2], hem + (1 - a) * 0.0), hem)
            row.append(q)
        # the last column on each side is pushed straight down to the hem
        row[0] = row[0].copy(); row[0][2] = hem; row[-1] = row[-1].copy(); row[-1][2] = hem
        grid.append(row)
    sheet = Part(); ids = {}
    for i in range(rows):
        for j in range(cols):
            edge = i in (0, rows - 1) or j in (0, cols - 1)
            q = grid[i][j]
            nrm = Vector((q[0], 0, q[2] - 1.6)).normalized()
            ids[i, j] = sheet.add(Vector(q), nrm, {}, col_edge if edge else col_mid, 0.0, 0.9, 0.0, 0.0 if edge else mask_mid)
    for i in range(rows - 1):
        for j in range(cols - 1):
            a, b, c, d = ids[i, j], ids[i, j + 1], ids[i + 1, j], ids[i + 1, j + 1]
            sheet.tri(a, c, d); sheet.tri(a, d, b)
    sheet.w = nearest_weights([np.array(v) for v in sheet.v], vs, weights)
    # the cloth rides on the back: keep it off the legs' bones so it doesn't tear when they swing
    for w in sheet.w:
        for b in list(w):
            if b.startswith(("upper", "lower", "foot")): w["spine2"] = w.get("spine2", 0.0) + w.pop(b)
    k.extend(sheet)
    return k

def girth(f, vs, weights, col=ROPE, width=0.05, offset=0.035, tilt=0.0):
    """A rope or strap round the barrel at `f`."""
    n = np.array(P(1, tilt) - P(0, 0)); n /= np.linalg.norm(n)
    pts = []; nrm = []
    ref = np.array([0, 0, 1.0])
    q = np.cross(n, ref); q /= np.linalg.norm(q)
    for i in range(22):
        a = 2 * math.pi * i / 22
        d = ref * math.cos(a) + q * math.sin(a)
        s_ = surface_point(P(f, 1.7), d, 1.5)
        g = sdf_normals(s_[None])[0]
        pts.append(Vector(s_ + g * offset)); nrm.append(Vector(g))
    p = H.ribbon(pts, nrm, width, Vector(n), col, 0.9)
    p.w = nearest_weights([np.array(v) for v in p.v], vs, weights)
    for w in p.w:
        for b in list(w):
            if b.startswith(("upper", "lower", "foot")): w["spine2"] = w.get("spine2", 0.0) + w.pop(b)
    return p

def box(size, xf, w, col, metal=0.0, rough=0.7, mask=0.0):
    """An axis-aligned box (centred) moved by xf, every vertex weighted w."""
    p = Part(); sx, sy, sz = [s / 2 for s in size]
    for axis in range(3):
        for sgn in (1, -1):
            nrm = [0, 0, 0]; nrm[axis] = sgn
            u_ax = (axis + 1) % 3; v_ax = (axis + 2) % 3
            ext = [sx, sy, sz]
            corners = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                c = [0, 0, 0]; c[axis] = sgn * ext[axis]; c[u_ax] = a * ext[u_ax]; c[v_ax] = b * ext[v_ax]
                corners.append(p.add(xf @ Vector(c), (xf.to_3x3() @ Vector(nrm)).normalized(), w, col, metal, rough, 0.0, mask))
            if sgn > 0: p.tri(corners[0], corners[1], corners[2]); p.tri(corners[0], corners[2], corners[3])
            else: p.tri(corners[0], corners[2], corners[1]); p.tri(corners[0], corners[3], corners[2])
    return p

def tower(top, far=False):
    """A Hellenistic fighting tower: a plank floor on cross-beams, four corner posts, walls painted in
    the army's colour with a gilded band, round shields hung on the sides. It rides on the same blend
    of bones as the back under it, so it stays seated when the back bends."""
    p = Part(); w = dict(BLENDS.get("tower", {"spine2": 1.0}))
    cf = TOWER_F; W = 1.16; D = 1.02; Hh = 0.72
    base = Vector(P(cf, top))
    # floor and its beams
    p.extend(box((W + 0.08, D + 0.08, 0.07), Matrix.Translation(base + Vector((0, 0, 0.05))), w, WOOD))
    if not far:
        for dx in (-0.4, 0.4):
            p.extend(box((0.09, D + 0.25, 0.09), Matrix.Translation(base + Vector((dx, 0, -0.01))), w, DARK_WOOD))
    # posts
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.extend(box((0.07, 0.07, Hh + 0.12), Matrix.Translation(base + Vector((sx * W / 2, sy * D / 2, 0.08 + (Hh + 0.12) / 2))), w, DARK_WOOD))
    # walls (outer and inner faces are one box each; a merlon row on top)
    for side, (sz, pos) in {"l": ((0.04, D, Hh), (W / 2, 0)), "r": ((0.04, D, Hh), (-W / 2, 0)),
                            "f": ((W, 0.04, Hh), (0, -D / 2)), "b": ((W, 0.04, Hh), (0, D / 2))}.items():
        c = base + Vector((pos[0], pos[1], 0.08 + Hh / 2))
        p.extend(box(sz, Matrix.Translation(c), w, TINT, 0.0, 0.85, 1.0))
        # a gilded band near the top
        bsz = (sz[0] + 0.012, sz[1] + 0.012, 0.06)
        p.extend(box(bsz, Matrix.Translation(c + Vector((0, 0, Hh / 2 - 0.1))), w, GOLD, 0.6, 0.45))
        if not far:
            # merlons
            n = 3
            for k in range(n):
                t = (k + 0.5) / n - 0.5
                if side in ("l", "r"): off = Vector((0, t * D, Hh / 2 + 0.07)); msz = (0.05, D / n * 0.55, 0.14)
                else: off = Vector((t * W, 0, Hh / 2 + 0.07)); msz = (W / n * 0.55, 0.05, 0.14)
                p.extend(box(msz, Matrix.Translation(c + off), w, TINT, 0.0, 0.85, 1.0))
    if not far:
        # round shields hung on each side wall
        for s in (1, -1):
            for t in (-0.25, 0.25):
                c = base + Vector((s * (W / 2 + 0.05), t * D, 0.08 + Hh * 0.45))
                shield = tube([c - Vector((s * 0.01, 0, 0)), c + Vector((s * 0.03, 0, 0))], 0.19, 12, [w, w], BRONZE, 0.4, 0.8)
                p.extend(shield)
    return p

TOWER_F = -0.02
BLENDS = {}   # name -> {bone: weight}: how the back's skin moves under the tower and the rider's pad

def back_blend(vs, weights, cf, half_f=0.38, half_l=0.3):
    """The bone weights of the back's skin over a patch centred at cf, averaged, with the legs' share
    given to the spine (as for the saddle cloth): what something strapped flat on the back follows."""
    pts = []
    for df in (-half_f, 0.0, half_f):
        for dl in (-half_l, 0.0, half_l):
            f = cf + df
            pts.append(np.array(P(f, top_at(f, dl), dl)))
    acc = {}
    for w in nearest_weights(pts, vs, weights):
        for b, x in w.items():
            if b.startswith(("upper", "lower", "foot")): b = "spine2"
            acc[b] = acc.get(b, 0.0) + x
    top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
    tot = sum(x for _, x in top)
    return {b: x / tot for b, x in top}

def blend_matrix(D, blend):
    """Linear blend of posed bone matrices, as the skinning shader does."""
    M = Matrix(((0.0,) * 4,) * 4)
    for b, x in blend.items(): M = M + D[b] * x
    return M

def gear(vs, weights, far=False):
    S = SP
    k = Part()
    top = top_at(0.3)
    if S["tower"]:
        k.extend(drape(0.78, -0.75, 1.25, 0, vs, weights, TINT, GOLD, lift=0.035, rows=6 if far else 9, cols=10 if far else 16))
        ttop = top_at(TOWER_F) + 0.06
        k.extend(tower(ttop, far))
        if not far:
            for f in (0.5, -0.45): k.extend(girth(f, vs, weights, ROPE, 0.06, 0.05))
    else:
        k.extend(drape(0.72, -0.15, 1.55, 0, vs, weights, TINT, GOLD, lift=0.03, rows=5 if far else 8, cols=10 if far else 14))
        if not far:
            k.extend(girth(0.3, vs, weights, ROPE, 0.06, 0.045))
    if not far:
        # the neck rope the mahout hooks his feet into, and a bronze disc on the forehead
        k.extend(girth(1.08, vs, weights, ROPE, 0.05, 0.03, tilt=-0.6))
        hd = S["head"]
        c = surface_point(P(1.6, 2.25), np.array(P(1, 0.25) - P(0, 0)), 1.0)
        n = sdf_normals(c[None])[0]
        disc = tube([Vector(c - n * 0.01), Vector(c + n * 0.025)], 0.13, 12, [{"head": 1.0}] * 2, BRONZE, 0.35, 0.85)
        k.extend(disc)
    return k

# ------------------------------------------------------------------ posing

LEGS = {}
def leg_tables():
    LEGS.clear()
    S = SP
    for s, sd in ((1, "l"), (-1, "r")):
        fl = S["fleg"]; x = fl["x"] * s
        LEGS["f" + sd] = dict(front=True, parent="chest", names=["upper_f" + sd, "lower_f" + sd, "foot_f" + sd],
                              root=V(*fl["sho"], x), mid=V(*fl["elb"], x), wri=V(*fl["wri"], x), toe=V(*fl["toe"], x))
        hl = S["hleg"]; x = hl["x"] * s
        LEGS["h" + sd] = dict(front=False, parent="pelvis", names=["upper_h" + sd, "lower_h" + sd, "foot_h" + sd],
                              root=V(*hl["hip"], x), mid=V(*hl["kne"], x), wri=V(*hl["ank"], x), toe=V(*hl["toe"], x))
    for L in LEGS.values():
        L["l1"] = (L["mid"] - L["root"]).length; L["l2"] = (L["wri"] - L["mid"]).length
        # the front of the sole: the foot rolls over it when the heel lifts
        L["front_edge"] = L["toe"] + Vector((0, -0.2, 0))

STRETCH = [0.0]

def solve_leg(D, key, spec):
    """spec: mode 'plant' (toe: where the foot stands, psi: heel lift) or 'air' (wri: world point of the
    wrist or ankle, phi: the foot's fold back)."""
    L = LEGS[key]; n = L["names"]
    Dp = D[L["parent"]]; Rp = Dp.to_3x3().normalized()
    fwd = (Rp @ Vector((0, -1, 0))).normalized()
    if spec["mode"] == "plant":
        fe = L["front_edge"]
        tgt = spec["toe"] + (fe - L["toe"])
        Rh = yaw_left(spec.get("yaw", 0.0)) @ Matrix.Rotation(spec.get("psi", 0.0), 4, "X")
        Df = T(tgt) @ Rh @ T(-fe)
        W = Df @ L["wri"]
    else:
        W = spec["wri"]
    S = Dp @ L["root"]
    E, W2, st = H.two_bone(S, W, L["l1"], L["l2"], -fwd if L["front"] else fwd)
    STRETCH[0] = max(STRETCH[0], st)
    D[n[0]] = H.aim(Dp, L["root"], L["mid"], S, E)
    D[n[1]] = H.aim(D[n[0]], L["mid"], L["wri"], E, W2)
    if spec["mode"] == "plant":
        D[n[2]] = T(W2 - W) @ Df
    else:
        D[n[2]] = D[n[1]] @ about(L["wri"], flex(spec.get("phi", 0.0)))
    return D

def pose(trunk, legs):
    D = {"root": trunk.get("root", Matrix())}
    legb = set(b for L in LEGS.values() for b in L["names"])
    for b in BONES[1:]:
        par, h, t, deform = BDEF[b]
        if b in legb: continue
        if b == "body": D[b] = D["root"] @ trunk.get("body", Matrix()); continue
        D[b] = D[par] @ about(h, trunk.get(b, Matrix()))
    for k in LEGS:
        solve_leg(D, k, legs.get(k, dict(mode="plant", toe=LEGS[k]["toe"].copy())))
    return D

def rest_toe(key): return LEGS[key]["toe"].copy()

def standing_legs(**over):
    legs = {k: dict(mode="plant", toe=rest_toe(k)) for k in LEGS}
    for k, v in over.items(): legs[k].update(v)
    return legs

def carried(trunk, key, off=(0, 0, 0), phi=0.0):
    """A leg held off the ground relative to its girdle: the wrist offset from rest (Blender axes)."""
    L = LEGS[key]
    Dp = pose(trunk, {})[L["parent"]] if "_D" not in trunk else trunk["_D"][L["parent"]]
    return dict(mode="air", wri=Dp @ (L["wri"] + Vector(off)), phi=phi)

def mixed(trunk, key, plant, air, w):
    """Part way (w) from a planted leg to a carried one."""
    if w <= 0.0: return plant
    L = LEGS[key]; n = L["names"]
    st = STRETCH[0]
    D = pose(trunk, {key: plant}); STRETCH[0] = st
    Wp = D[n[1]] @ L["wri"]
    a = carried(trunk, key, air.get("off", (0, 0, 0)), air.get("phi", 0.0))
    return dict(mode="air", wri=Wp.lerp(a["wri"], w), phi=air.get("phi", 0.0) * w)

def body_xf(fwd=0.0, up=0.0, left=0.0, pitch=0.0, yaw=0.0, roll=0.0, pivot=None):
    pv = V(0, 1.7) if pivot is None else pivot
    return T(V(fwd, up, left)) @ about(pv, rot(pitch, yaw, roll))

def trunk_curl(d, curl=0.0, sway=0.0, lift=0.0, tip=0.0, phase=0.0, wave=0.0):
    """Pose the trunk: curl bends every joint toward the mouth (negative unrolls it forward), sway
    swings it sideways, lift raises it from the root, tip curls the last joints, wave sends a ripple."""
    for i in range(TRUNK_N):
        k = (i + 1) / TRUNK_N
        p_ = lift * (1.0 if i == 0 else 0.35 if i == 1 else 0.0) - curl * (0.08 + 0.12 * k) - tip * smoothstep(0.5, 1.0, k) * 0.45
        p_ += wave * math.sin(2 * math.pi * (k * 0.8 - phase)) * 0.06
        d["trunk%d" % (i + 1)] = R(pitch=p_, roll=sway * (0.05 + 0.06 * k))
    return d

def ears(d, out_l=0.0, out_r=None):
    """Ear fanning: 0 lying back on the neck, 1 spread wide."""
    if out_r is None: out_r = out_l
    d["ear_l"] = R(yaw=-1.15 * out_l, pitch=0.1 * out_l)
    d["ear_r"] = R(yaw=1.15 * out_r, pitch=0.1 * out_r)
    return d

# ------------------------------------------------------------------ clips

GAITS = {
    # lateral-sequence walk; the charge is a fast amble, never a gallop (elephants keep a foot down)
    "walk": dict(T=32, v=1.3, phase=dict(hl=0.0, fl=0.22, hr=0.5, fr=0.72), duty=0.66, lift=0.16, phi=(0.45, 0.2), center=0.02),
    "charge": dict(T=16, v=4.5, phase=dict(hl=0.0, fl=0.2, hr=0.5, fr=0.7), duty=0.45, lift=0.24, phi=(0.6, 0.25), center=0.06),
}

def gait_trunk(name, u):
    c = lambda k, ph=0.0: math.cos(2 * math.pi * (k * u - ph))
    s = lambda k, ph=0.0: math.sin(2 * math.pi * (k * u - ph))
    if name == "walk":
        body = body_xf(up=-0.015 - 0.015 * c(2, 0.15), left=0.03 * s(1, 0.05), roll=0.03 * s(1, 0.0), pitch=0.01 * c(2, 0.4), yaw=0.015 * s(1, 0.3))
        d = {"body": body, "pelvis": R(roll=0.03 * s(1, 0.0), yaw=0.025 * s(1, 0.25)), "chest": R(roll=-0.02 * s(1, 0.25)),
             "neck": R(pitch=0.02 * c(2, 0.35), yaw=0.03 * s(1, 0.5)), "head": R(pitch=0.03 * c(2, 0.45))}
        trunk_curl(d, curl=0.1, sway=1.2 * s(1, 0.55), lift=0.05, wave=0.6, phase=u)
        ears(d, 0.12 + 0.1 * s(1, 0.3), 0.12 - 0.1 * s(1, 0.3))
        for i in range(3): d["tail%d" % (i + 1)] = R(yaw=(0.1 + 0.08 * i) * s(1, 0.1 + 0.1 * i), pitch=0.05 if i == 0 else 0.0)
        return d
    if name == "charge":
        body = body_xf(up=-0.06 - 0.05 * c(2, 0.1), left=0.03 * s(1, 0.05), roll=0.04 * s(1, 0.0), pitch=0.03 * c(2, 0.3) - 0.03)
        d = {"body": body, "pelvis": R(pitch=0.03 * c(2, 0.2), roll=0.03 * s(1, 0.0)), "chest": R(pitch=-0.02 * c(2, 0.3)),
             "neck": R(pitch=0.12 + 0.03 * c(2, 0.4)), "head": R(pitch=0.10 + 0.05 * c(2, 0.5))}
        # charging elephants carry the trunk curled up against the chest, ears spread
        trunk_curl(d, curl=2.6, sway=0.3 * s(1, 0.5), lift=-0.15)
        ears(d, 0.85 + 0.12 * c(2, 0.2))
        for i in range(3): d["tail%d" % (i + 1)] = R(pitch=(0.6 if i == 0 else 0.15), yaw=0.15 * s(1, 0.1 * i))
        return d
    raise ValueError(name)

def gait_leg(name, key, u, trunk_at, cache):
    g = GAITS[name]
    ph = g["phase"][key]; duty = g["duty"]
    sweep = g["v"] * duty * g["T"] / FPS
    t0 = rest_toe(key)
    def toe_at(sst):
        return Vector((t0.x, t0.y - g["center"] - sweep / 2 + sweep * sst, 0.0))
    def plant(sst):
        return dict(mode="plant", toe=toe_at(sst), psi=0.35 * ease((sst - 0.7) / 0.3))
    w = (u - ph) % 1.0
    if w < duty: return plant(w / duty)
    s = (w - duty) / (1 - duty)
    if key not in cache:
        L = LEGS[key]; n = L["names"]
        ends = []
        for uu, sst in (((ph + duty) % 1.0, 1.0), (ph % 1.0, 0.0)):
            D = pose(trunk_at(uu), {key: plant(sst)})
            ends.append(D[n[1]] @ L["wri"])
        cache[key] = ends
    W0, W1 = cache[key]
    Wp = hermite(W0, W1, (W1 - W0) * 0.6 + Vector((0, 0, 0.1)), (W1 - W0) * 0.5 - Vector((0, 0, 0.15)), s)
    Wp = Wp + Vector((0, 0, g["lift"] * bump(s, 0.8, 1.0)))
    ph_ = g["phi"][0 if key[0] == "f" else 1]
    return dict(mode="air", wri=Wp, phi=ph_ * bump(s) + 0.3 * ph_ * (1 - ease(s * 3)))

def gait_frames(name):
    """The gait, with the body let down wherever a planted leg can't reach (an elephant's columnar
    legs vault the body over each foot, so it rides a little lower between footfalls)."""
    g = GAITS[name]; N = g["T"]
    drop = np.zeros(N)
    def trunk_at(u):
        x = (u % 1.0) * N; i = int(x) % N; a = x - int(x)
        d = gait_trunk(name, u)
        d["body"] = T(V(0, -(drop[i] * (1 - a) + drop[(i + 1) % N] * a))) @ d["body"]
        return d
    for it in range(5):
        cache = {}; out = []; st = np.zeros(N)
        for i in range(N + 1):
            u = (i / N) % 1.0
            legs = {k: gait_leg(name, k, u, trunk_at, cache) for k in LEGS}
            STRETCH[0] = 0.0
            out.append(pose(trunk_at(u), legs))
            if i < N: st[i] = STRETCH[0]
        print("  gait", name, "pass", it, "overreach %.3f" % st.max(), "drop %.3f" % drop.max())
        if st.max() < 0.004: break
        need = np.maximum(st, np.maximum(np.roll(st, 1), np.roll(st, -1))) * 1.3
        need = (np.roll(need, 1) + 2 * need + np.roll(need, -1)) / 4
        drop = drop + need
    STRETCH[0] = st.max()
    return out

def idle_frames():
    N = 120; dur = N / FPS; out = []
    for i in range(N + 1):
        t = i / FPS
        c = lambda per, ph=0.0: math.cos(2 * math.pi * (t / per - ph))
        sw = lambda per, ph=0.0: math.sin(2 * math.pi * (t / per - ph))
        # elephants rock from foot to foot; the trunk swings, the ears fan, the tail swishes
        body = body_xf(left=0.035 * sw(dur / 2), roll=0.012 * sw(dur / 2, 0.1), up=0.006 * c(dur / 2))
        lift = kf(t, [(0, 0.0), (1.4, 0.0), (2.2, 1.0), (3.0, 1.0), (3.8, 0.0), (5.0, 0.0)])
        d = {"body": body, "neck": R(pitch=0.03 * lift, yaw=0.04 * sw(dur / 2, 0.2)), "head": R(pitch=0.05 * lift, roll=0.02 * sw(dur / 2))}
        trunk_curl(d, curl=0.9 * lift + 0.1, sway=1.4 * sw(dur / 2, 0.15) * (1 - 0.5 * lift), lift=0.15 * lift, tip=1.4 * lift, wave=0.5, phase=t / dur * 2)
        fan = 0.5 - 0.5 * c(dur / 3, 0.1)
        ears(d, 0.08 + 0.45 * fan, 0.08 + 0.45 * (0.5 - 0.5 * c(dur / 3, 0.18)))
        sw_t = kf(t, [(0, 0.0), (0.6, 0.0), (0.9, 1.0), (1.3, -1.0), (1.7, 0.5), (2.0, 0.0), (5.0, 0.0)])
        for j in range(3): d["tail%d" % (j + 1)] = R(yaw=(0.25 + 0.1 * j) * sw_t + 0.03 * sw(dur / 2, 0.1 * j), pitch=0.04 if j == 0 else 0.0)
        # lifts a front foot a little as the weight comes off it
        paw = max(0.0, sw(dur / 2, 0.0)) ** 3
        toe = rest_toe("fr") + Vector((0, 0, 0.0))
        legs = standing_legs(fr=dict(psi=0.25 * paw), fl=dict(psi=0.25 * max(0.0, -sw(dur / 2, 0.0)) ** 3))
        out.append(pose(d, legs))
    return out

def attack_frames():
    """Head down and tusks into the enemy, then a sweep of the trunk across the front."""
    N = 40; out = []
    for i in range(N + 1):
        t = i / FPS
        rear = kf(t, [(0, 0.0), (0.3, 1.0), (0.45, 0.0)])
        gore = kf(t, [(0, 0.0), (0.3, 0.0), (0.55, 1.0), (0.85, 1.0), (1.2, 0.3), (1.66, 0.0)])
        sweep = kf(t, [(0, 0.0), (0.7, 0.0), (0.95, -1.0), (1.2, 1.0), (1.45, 0.2), (1.66, 0.0)])
        body = body_xf(fwd=-0.12 * rear + 0.35 * gore, up=0.05 * rear - 0.12 * gore, pitch=0.08 * rear - 0.10 * gore, yaw=0.05 * sweep)
        d = {"body": body, "neck": R(pitch=0.12 * rear - 0.28 * gore, yaw=0.15 * sweep), "head": R(pitch=0.15 * rear - 0.25 * gore, yaw=0.1 * sweep, roll=-0.1 * sweep),
             "pelvis": R(pitch=-0.03 * gore)}
        trunk_curl(d, curl=2.0 * rear + 0.8 * gore * (1 - abs(sweep)) - 0.8 * abs(sweep), sway=4.0 * sweep, lift=0.2 * rear - 0.25 * abs(sweep))
        ears(d, 0.7 + 0.3 * max(rear, gore))
        for j in range(3): d["tail%d" % (j + 1)] = R(pitch=0.5 * gore if j == 0 else 0.0, yaw=0.2 * sweep)
        legs = standing_legs()
        # a stamp forward with the right fore as the head comes down; the foot stays out in front
        st = kf(t, [(0, 0.0), (0.25, 0.0), (0.4, 1.0), (0.55, 0.0)])
        ahead = kf(t, [(0, 0.0), (0.4, 0.0), (0.55, 1.0), (1.3, 1.0), (1.66, 0.0)])
        legs["fr"] = dict(mode="plant", toe=rest_toe("fr") + Vector((0, -0.25 * ahead, 0)))
        if st > 0: legs["fr"] = mixed(d, "fr", legs["fr"], dict(off=(0, -0.15, 0.18), phi=0.6), st)
        out.append(pose(d, legs))
    return out

def rear_frames():
    """Up on the hind legs, front feet pawing, the trunk thrown up to trumpet."""
    N = 52; out = []
    hl = SP["hleg"]
    pivot = V(hl["toe"][0], 0.4)
    for i in range(N + 1):
        t = i / FPS
        rise = kf(t, [(0, 0.0), (0.3, -0.03), (0.85, 0.52), (1.4, 0.55), (1.8, 0.1), (1.95, 0.0), (2.04, -0.015), (2.17, 0.0)])
        crouch = kf(t, [(0, 0.0), (0.3, 1.0), (0.8, 0.6), (1.6, 0.5), (1.95, 0.3), (2.17, 0.0)])
        body = T(V(-0.03 * crouch, -0.06 * crouch)) @ about(pivot, pitch_up(rise))
        trump = kf(t, [(0, 0.0), (0.4, 0.0), (0.85, 1.0), (1.5, 1.0), (1.9, 0.0)])
        d = {"body": body, "pelvis": R(pitch=0.1 * crouch), "neck": R(pitch=-0.1 * trump), "head": R(pitch=-0.15 * trump)}
        trunk_curl(d, curl=-0.9 * trump, lift=0.8 * trump, tip=-0.6 * trump, sway=0.3 * math.sin(t * 9) * trump)
        ears(d, 0.15 + 0.85 * trump)
        for j in range(3): d["tail%d" % (j + 1)] = R(pitch=(-0.4 if j == 0 else -0.1) * max(rise, 0) * 2)
        air = kf(t, [(0, 0.0), (0.35, 0.0), (0.6, 1.0), (1.75, 1.0), (1.95, 0.0)])
        legs = standing_legs()
        for k, delay in (("fl", 0.0), ("fr", 0.12)):
            tt = t - delay
            paw = kf(tt, [(0, 0.0), (0.9, 0.0), (1.1, 1.0), (1.3, 0.0), (1.5, 0.7), (1.7, 0.0)])
            a = dict(off=(0, -0.25 - 0.2 * paw, 0.45 - 0.15 * paw), phi=1.2 - 0.6 * paw)
            legs[k] = mixed(d, k, legs[k], a, air)
        out.append(pose(d, legs))
    return out

def hit_frames():
    N = 18; out = []
    for i in range(N + 1):
        t = i / FPS
        j = kf(t, [(0, 0.0), (0.1, 1.0), (0.3, 0.7), (0.75, 0.0)])
        body = body_xf(fwd=-0.08 * j, left=0.05 * j, pitch=0.05 * j, roll=-0.04 * j, yaw=0.05 * j)
        d = {"body": body, "neck": R(pitch=0.12 * j, yaw=0.12 * j), "head": R(pitch=0.12 * j, yaw=0.15 * j, roll=0.1 * j)}
        trunk_curl(d, curl=1.2 * j, sway=-1.0 * j, lift=0.2 * j)
        ears(d, 0.9 * j + 0.1)
        for k in range(3): d["tail%d" % (k + 1)] = R(pitch=0.3 * j if k == 0 else 0.0)
        out.append(pose(d, standing_legs(hl=dict(psi=0.2 * j))))
    return out

def die_frames():
    """The hind legs buckle, then it goes over onto its left side."""
    N = 66; out = []
    for i in range(N + 1):
        t = i / FPS
        sag = kf(t, [(0, 0.0), (0.25, 0.0), (0.9, 1.0), (2.75, 1.0)])
        fall = kf(t, [(0, 0.0), (0.8, 0.0), (1.6, 1.0)])
        bounce = kf(t, [(0, 0.0), (1.6, 0.0), (1.72, 1.0), (1.9, 0.0)])
        jolt = kf(t, [(0, 0.0), (0.12, 1.0), (0.4, 0.0)])
        half = 0.72 if not SP["tower"] else 0.76
        drop = 1.7 - half
        body = body_xf(fwd=-0.05 * jolt, up=-0.45 * sag * (1 - fall) - drop * fall + 0.05 * bounce,
                       pitch=0.06 * jolt + 0.14 * sag * (1 - fall) + 0.02 * fall, roll=-1.48 * fall + 0.04 * bounce, yaw=0.06 * fall)
        lie = kf(t, [(0, 0.0), (1.2, 0.0), (1.9, 1.0)])
        d = {"body": body, "neck": R(pitch=0.12 * jolt - 0.15 * lie, roll=-0.2 * lie), "head": R(pitch=0.1 * jolt - 0.1 * lie, roll=-0.25 * lie),
             "pelvis": R(pitch=-0.05 * sag)}
        trunk_curl(d, curl=0.5 * jolt + 0.4 * sag - 0.6 * lie, sway=2.5 * lie, lift=0.3 * jolt - 0.3 * lie)
        ears(d, 0.8 * jolt + 0.2 * (1 - lie), 0.8 * jolt)
        for k in range(3): d["tail%d" % (k + 1)] = R(yaw=-0.4 * lie)
        legs = standing_legs()
        for k in LEGS:
            front = k[0] == "f"
            w = kf(t, [(0, 0.0), (0.2 if not front else 0.6, 0.0), (0.9 if not front else 1.4, 1.0)])
            off = (0, (-0.1 if front else 0.15) * (1 - lie), 0.3 * (1 - lie) + 0.05)
            legs[k] = mixed(d, k, legs[k], dict(off=off, phi=0.5 * (1 - lie) + 0.2), w)
        out.append(pose(d, legs))
    return out

CLIPS = [("idle", True), ("walk", True), ("charge", True), ("attack", False), ("rear", False), ("hit", False), ("die", False)]

def clip_frames(name):
    if name in GAITS: return gait_frames(name)
    return {"idle": idle_frames, "attack": attack_frames, "rear": rear_frames, "hit": hit_frames, "die": die_frames}[name]()

# ------------------------------------------------------------------ export

def write_part(p):
    BI = {n: i for i, n in enumerate(BONES)}
    n = len(p.v)
    pos = np.zeros((n, 3), np.float32); nrm = np.zeros((n, 3), np.float32)
    col = np.zeros((n, 4), np.float32); ext = np.zeros((n, 4), np.float32)
    bon = np.zeros((n, 4), np.float32); wts = np.zeros((n, 4), np.float32); uvs = np.zeros((n, 2), np.float32)
    for i in range(n):
        pos[i] = C3 @ p.v[i]; nrm[i] = (C3 @ p.n[i]).normalized()
        col[i] = p.col[i]; ext[i] = p.mr[i]
        top = sorted(p.w[i].items(), key=lambda kv: -kv[1])[:4]
        s = sum(x for _, x in top) or 1.0
        for k, (b, x) in enumerate(top): bon[i][k] = BI[b]; wts[i][k] = x / s
        if not top: wts[i][0] = 1.0; bon[i][0] = BI["spine2"]
    idx = np.array(p.tris, dtype=np.int32).reshape(-1)
    return n, len(p.tris), [("pos", pos), ("nrm", nrm), ("uv", uvs), ("col", col), ("bones", bon), ("weights", wts), ("extra", ext), ("idx", idx)]

def godot_rows(M):
    G = C4 @ M @ C4i
    return [G[r][c] for r in range(3) for c in range(4)]

def bake(seats):
    rows = []; table = {}; seat_rows = {k: {} for k in seats}
    for name, loop in CLIPS:
        STRETCH[0] = 0.0
        frames = clip_frames(name)
        start = len(rows)
        for k in seats: seat_rows[k][name] = []
        for D in frames:
            row = []
            for b in BONES: row += godot_rows(D[b])
            rows.append(row)
            for k, (b, M) in seats.items():
                if b.startswith("@"):
                    # a seat on a blend of bones: where the skinned point goes, turned as the blend turns
                    Mb = blend_matrix(D, BLENDS[b[1:]])
                    pos = (Mb @ M).to_translation()
                    S = Matrix.Translation(pos) @ Mb.to_3x3().to_quaternion().to_matrix().to_4x4() @ M.to_3x3().to_4x4()
                else:
                    S = D[b] @ M
                seat_rows[k][name].append([round(x, 5) for x in godot_rows(S)])
        table[name] = {"row": start, "frames": len(frames), "loop": loop, "fps": FPS}
        print("clip", name, len(frames), "frames; worst leg overreach %.3f m" % STRETCH[0])
    return table, np.array(rows, dtype=np.float32), seat_rows

def seat_frames():
    """Rest-pose seat transforms (Blender axes), each relative to the bone it rides on."""
    S = SP
    nf, nl = S["neck_seat"]
    neck = Vector(surface_point(P(nf, 1.9), np.array([0, 0, 1.0]), 1.5)) + Vector((0, 0, nl))
    bf, bl = S["back_seat"]
    back = Vector(surface_point(P(bf, 1.9), np.array([0, 0, 1.0]), 1.5)) + Vector((0, 0, bl + (0.05 if not S["tower"] else 0.0)))
    out = {"neck": ("neck", T(neck)), "back": ("@back", T(back))}
    if S["tower"]:
        fl = top_at(TOWER_F) + 0.06 + 0.085
        # standing men face forward; one at the front left corner, one at the back right
        out["tower_l"] = ("@tower", T(V(TOWER_F + 0.2, fl, 0.24)))
        out["tower_r"] = ("@tower", T(V(TOWER_F - 0.22, fl, -0.24)))
    return out

def build(species):
    global SP
    SP = SPECIES[species]
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_prims(); build_skeleton(); leg_tables()
    D = pose({}, standing_legs())
    err = max(max(abs(D[b][r][c] - (1.0 if r == c else 0.0)) for r in range(4) for c in range(4)) for b in BONES)
    print(species, "rest pose error", err)
    assert err < 3e-3, err
    o = make_body_mesh(0.016, 4450)
    ao = make_armature()
    w = heat_weights(o, ao)
    vs = np.array([v.co[:] for v in o.data.vertices])
    w = fix_weights(vs, labels_at(vs), w)
    BLENDS.clear()
    BLENDS["back"] = back_blend(vs, w, SP["back_seat"][0])
    BLENDS["tower"] = back_blend(vs, w, TOWER_F, 0.42, 0.42)
    print("blends", {k: {b: round(x, 2) for b, x in v.items()} for k, v in BLENDS.items()})
    body, vs = body_part(o, w)
    o2 = lod_copy(o, 1000)
    vs2 = np.array([v.co[:] for v in o2.data.vertices])
    w2 = fix_weights(vs2, labels_at(vs2), group_weights(o2))
    body2, vs2 = body_part(o2, w2)
    seats = seat_frames()
    table, data, seat_rows = bake(seats)
    data.tofile(os.path.join(OUT, species + "_anim.bin"))
    kit = "elephant_" + ("afr" if species == "african" else "ind")
    meta = {"bones": BONES, "clips": table, "anim": species + "_anim.bin", "anim_rows": int(data.shape[0]),
            "anim_floats_per_row": int(data.shape[1]), "kits": {}, "seats": seat_rows,
            "speed": {n: GAITS[n]["v"] if n in GAITS else 0.0 for n, _ in CLIPS}}
    parts = {}
    for kname in (kit, kit + "@far"):
        far = kname.endswith("@far")
        k = Part()
        if far: k.extend(body2); k.extend(ear_part(True)); k.extend(tusks(True)); k.extend(gear(vs2, w2, True))
        else: k.extend(body); k.extend(ear_part()); k.extend(tusks()); k.extend(eyes()); k.extend(tail_tuft()); k.extend(gear(vs, w))
        H.orient(k)
        parts[kname] = k
        n, t, blobs = write_part(k)
        s = {"name": "kit", "verts": n, "tris": t, "arrays": {}}
        off = 0; chunks = []
        for key, arr in blobs:
            b = arr.tobytes(); s["arrays"][key] = [off, len(b)]; off += len(b); chunks.append(b)
        fname = kname.replace("@", "_") + ".bin"
        with open(os.path.join(OUT, fname), "wb") as f:
            for c in chunks: f.write(c)
        meta["kits"][kname] = {"file": fname, "surfaces": [s]}
        print("kit", kname, n, "verts", t, "tris")
    with open(os.path.join(OUT, species + ".json"), "w") as f: json.dump(meta, f, separators=(",", ":"))
    print(species, "built in", round(time.time() - t0, 1), "s")

if __name__ == "__main__":
    for sp in (ONLY or ["african", "indian"]): build(sp)
