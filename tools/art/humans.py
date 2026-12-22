"""Build the soldiers for Spear-Won's crowd renderer.

Run with Blender's Python module (bpy), headless:
    python tools/art/humans.py <quaternius-download-dir> <out-dir>

Inputs (all CC0, from Quaternius): the Universal Base Characters male body, and the Universal
Animation Library 1 and 2 clips, which share one skeleton.

Outputs, read by game/view/crowd.gd:
    humans.json      bones, animation clips, and one entry per kit (archetype) with its mesh surfaces
    anim.bin         float32 rows: for every baked frame, a 3x4 skinning matrix per bone (Godot axes)
    <kit>.bin        float32 vertex streams and int32 indices for each surface of that kit
    body_*.jpg/png   the body's colour (light and dark skin), normal and roughness maps

Every kit is the shared body plus armour, clothes, shield and weapon modelled here from simple
shapes and from the body's own surface, bound to the same skeleton, so every clip fits every man.

    python tools/art/humans.py --crew <quaternius-download-dir> <out-dir>   (e.g. game/assets/crew)

builds instead the crews of the elephants, chariots and stone-throwers: their own kits (mahouts,
drivers, javelin men, engineers) and clips (riding a neck, driving, winding a windlass, loading,
pushing), as crew.json, crew_anim.bin and crew_*.bin. Same skeleton, so the game draws them alike.
"""
import bpy, bmesh, sys, os, json, math, gzip
import numpy as np
from mathutils import Vector, Matrix

SRC = sys.argv[-2]
OUT = sys.argv[-1]
CREW = "--crew" in sys.argv
os.makedirs(OUT, exist_ok=True)
UBC = os.path.join(SRC, "universal-base-characters/Universal Base Characters[Standard]/Base Characters")
UAL = [os.path.join(SRC, "universal-animation-library/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"),
       os.path.join(SRC, "universal-animation-library-2/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb")]

# Blender (z up, figure facing -y) to Godot (y up, figure facing -z): (x, y, z) -> (-x, z, y)
C3 = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
C4 = C3.to_4x4()
C4i = C4.inverted()

# ------------------------------------------------------------------ load

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(UBC, "Godot - UE/Superhero_Male_FullBody.gltf"))
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
body = bpy.data.objects["SuperHero_Male"]
for o in list(bpy.data.objects):
    if o.type == "MESH" and o != body: bpy.data.objects.remove(o)
keep = set(bpy.data.objects)
for f in UAL: bpy.ops.import_scene.gltf(filepath=f)
for a in bpy.data.actions: a.use_fake_user = True
for o in list(bpy.data.objects):
    if o not in keep: bpy.data.objects.remove(o)
sc = bpy.context.scene
SKEL = [b.name for b in arm.data.bones]
# weapons carried in the right hand get their own bone, aimed per clip at bake time (upright at rest,
# levelled to thrust, angled up to throw), rather than following the twist of the fist.
# name: (length, grip from the butt)
WEAPONS = {"w_spear": (2.5, 0.9), "w_pike": (5.6, 1.9), "w_jav": (1.5, 0.6), "w_lance": (3.4, 1.3)}
BONES = SKEL + list(WEAPONS)
BI = {n: i for i, n in enumerate(BONES)}
AW = arm.matrix_world.copy()

def bone_head(n): return AW @ arm.data.bones[n].head_local
LEFT = 1.0 if bone_head("hand_l").x > 0 else -1.0       # +x is the figure's left when this is 1
HIP = bone_head("thigh_l").z; KNEE = bone_head("calf_l").z; ANKLE = bone_head("foot_l").z
NECK = bone_head("neck_01").z; HEAD = bone_head("Head")
print("left sign", LEFT, "hip", HIP, "knee", KNEE, "ankle", ANKLE, "neck", NECK)

# ------------------------------------------------------------------ the crowd body: decimated, applied

def apply_mods(o):
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers):
        if m.type != "ARMATURE": bpy.ops.object.modifier_apply(modifier=m.name)

# two levels of detail: near for the close camera, far for the usual battle view
FAR = False
def decimated(ratio):
    o = body_src.copy(); o.data = body_src.data.copy(); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    d = o.modifiers.new("dec", "DECIMATE"); d.ratio = ratio
    apply_mods(o)
    print("body", ratio, "verts", len(o.data.vertices), "tris", sum(len(p.vertices) - 2 for p in o.data.polygons))
    return o
body_src = body
BODIES = {False: decimated(0.17), True: decimated(0.05)}
body = BODIES[False]

def weights_of(o):
    names = {g.index: g.name for g in o.vertex_groups}
    out = []
    for v in o.data.vertices:
        d = {}
        for g in v.groups:
            if g.weight > 0.001 and names[g.group] in BI: d[names[g.group]] = d.get(names[g.group], 0) + g.weight
        out.append(d)
    return out

def use_body(far):
    global body, BW, BV, BN, FAR
    FAR = far
    body = BODIES[far]
    BW = weights_of(body)
    BV = [body.matrix_world @ v.co for v in body.data.vertices]
    BN = [(body.matrix_world.to_3x3() @ v.normal).normalized() for v in body.data.vertices]
use_body(False)
def seg(n, lo=4): return max(lo, int(round(n * (0.6 if FAR else 1.0))))

def wsum(d, names): return sum(d.get(n, 0.0) for n in names)

# ------------------------------------------------------------------ mesh building helpers

class Part:
    """Geometry in world (rest) space with per-vertex bone weights and material values."""
    def __init__(s):
        s.v = []; s.n = []; s.w = []; s.col = []; s.mr = []; s.tris = []
    def add(s, p, n, w, col, metal=0.0, rough=0.8, part=0.0, mask=0.0):
        s.v.append(Vector(p)); s.n.append(Vector(n).normalized()); s.w.append(dict(w))
        s.col.append((col[0], col[1], col[2], mask)); s.mr.append((metal, rough, part, 0.0))
        return len(s.v) - 1
    def tri(s, a, b, c): s.tris.append((a, b, c))
    def extend(s, o):
        base = len(s.v)
        s.v += o.v; s.n += o.n; s.w += o.w; s.col += o.col; s.mr += o.mr
        s.tris += [(a + base, b + base, c + base) for a, b, c in o.tris]

def shell(select, offset, col, metal=0.0, rough=0.8, mask=0.0, offset_fn=None, col_fn=None):
    """A layer over the body: every body face whose corners all pass `select`, pushed out along the normal."""
    p = Part(); remap = {}
    for poly in body.data.polygons:
        vs = list(poly.vertices)
        if not all(select(i) for i in vs): continue
        ids = []
        for i in vs:
            if i not in remap:
                off = offset_fn(i) if offset_fn else offset
                c, m = (col_fn(i) if col_fn else (col, mask))
                remap[i] = p.add(BV[i] + BN[i] * off, BN[i], BW[i], c, metal, rough, 0.0, m)
            ids.append(remap[i])
        for k in range(1, len(ids) - 1): p.tri(ids[0], ids[k], ids[k + 1])
    return p

def lathe(profile, segs, xf, w, col_fn, metal=0.0, rough=0.6):
    """Revolve (radius, height) pairs about local z, then place with matrix xf."""
    p = Part(); rings = []
    nx = xf.to_3x3()
    for j, (r, h) in enumerate(profile):
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            loc = Vector((r * math.cos(a), r * math.sin(a), h))
            # normal from the profile slope
            r0, h0 = profile[max(0, j - 1)]; r1, h1 = profile[min(len(profile) - 1, j + 1)]
            t = Vector((r1 - r0, h1 - h0)); nn = Vector((t.y, -t.x)).normalized() if t.length > 1e-6 else Vector((0, 1))
            n = Vector((nn.x * math.cos(a), nn.x * math.sin(a), nn.y))
            c, m = col_fn(r, h, a)
            ring.append(p.add(xf @ loc, nx @ n, w, c, metal, rough, 0.0, m))
        rings.append(ring)
    for j in range(len(rings) - 1):
        for i in range(segs):
            a, b = rings[j][i], rings[j][(i + 1) % segs]
            c, d = rings[j + 1][i], rings[j + 1][(i + 1) % segs]
            p.tri(a, b, d); p.tri(a, d, c)
    return p

def box(size, xf, w, col, metal=0.0, rough=0.7, mask=0.0):
    p = Part(); sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    nx = xf.to_3x3()
    faces = [((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]), ((-1, 0, 0), [(-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)]),
             ((0, 1, 0), [(1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)]), ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]),
             ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]), ((0, 0, -1), [(-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)])]
    for n, cs in faces:
        ids = [p.add(xf @ Vector((c[0] * sx, c[1] * sy, c[2] * sz)), nx @ Vector(n), w, col, metal, rough, 0.0, mask) for c in cs]
        p.tri(ids[0], ids[1], ids[2]); p.tri(ids[0], ids[2], ids[3])
    return p

def frame_at(origin, axis_z, up_hint=Vector((0, 0, 1))):
    z = axis_z.normalized()
    x = up_hint.cross(z)
    if x.length < 1e-4: x = Vector((1, 0, 0)).cross(z)
    x.normalize(); y = z.cross(x)
    m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = origin
    return m

# ------------------------------------------------------------------ poses: author kit in a pose, bind it at rest

arm.animation_data_create()
def set_pose(action, frac):
    act = bpy.data.actions[action]
    arm.animation_data.action = act
    try: arm.animation_data.action_slot = act.slots[0]
    except Exception: pass
    f0, f1 = act.frame_range
    sc.frame_set(int(round(f0 + (f1 - f0) * frac)))
    bpy.context.view_layer.update()

def pose_mat(bone): return AW @ arm.pose.bones[bone].matrix
def rest_mat(bone): return AW @ arm.data.bones[bone].matrix_local
def to_rest(bone, m_pose):
    """A transform authored relative to `bone` in the current pose, moved to the bind (rest) pose."""
    return rest_mat(bone) @ pose_mat(bone).inverted() @ m_pose

def grip(side):
    """Centre and axis of the fist of hand `side` ('l' or 'r') in the current pose."""
    pb = lambda n: AW @ arm.pose.bones[n].head
    i0, p0 = pb("index_01_" + side), pb("pinky_01_" + side)
    i2, p2 = pb("index_02_" + side), pb("pinky_02_" + side)
    axis = ((i0 - p0) + (i2 - p2)).normalized()
    ctr = (i0 + p0 + i2 + p2) / 4
    wrist = pb("hand_" + side)
    palm = (ctr - wrist).normalized()
    return ctr + palm * 0.01, axis

# ------------------------------------------------------------------ colours

BRONZE = (0.62, 0.42, 0.2); GOLD = (0.85, 0.65, 0.28); LINEN = (0.86, 0.82, 0.72); WOOD = (0.42, 0.29, 0.17)
LEATHER = (0.36, 0.24, 0.15); SILVER = (0.78, 0.79, 0.8); STEEL = (0.5, 0.51, 0.53); MAILC = (0.46, 0.42, 0.37); CREAM = (0.9, 0.86, 0.74); CRIMSON = (0.5, 0.07, 0.09); SINEW = (0.72, 0.62, 0.46); IRON = (0.55, 0.55, 0.56); WHITE = (0.93, 0.91, 0.86); HAIR = (0.12, 0.09, 0.07)
TINT = (0.85, 0.85, 0.85)   # painted: the game tints these by army (mask 1)

# what a surface is made of, for the shader (the same slot as the optional parts below, which end at 6)
LINEN_M, MAIL_M, WOOL_M, HAMMERED_M, CHECK_M = 7.0, 8.0, 9.0, 10.0, 11.0
def made_of(p, m):
    p.mr = [(a, b, m if c == 0.0 else c, d) for a, b, c, d in p.mr]
    return p

# ------------------------------------------------------------------ clothes and armour from the body

TORSO = ["pelvis", "spine_01", "spine_02", "spine_03"]
def tunic(col=TINT, mask=1.0):
    def sel(i):
        d = BW[i]; z = BV[i].z
        if wsum(d, ["neck_01", "Head"]) > 0.25: return False
        if z < HIP + 0.02: return False         # the skirt takes over here
        if wsum(d, TORSO + ["clavicle_l", "clavicle_r"]) > 0.45: return True
        if wsum(d, ["upperarm_l", "upperarm_r"]) > 0.5:
            return (BV[i] - bone_head("upperarm_" + ("l" if BV[i].x * LEFT > 0 else "r"))).length < 0.13
        return False
    return made_of(shell(sel, 0.012, col, 0.0, 0.9, mask), WOOL_M)

def yoke(col, mask, trim=None):
    """The shoulder flaps of a linen corslet: a broad band over each shoulder, tied down on the chest."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([tuple(v) for v in BV], [tuple(q.vertices) for q in body.data.polygons])
    top = bone_head("clavicle_l").z; sp = bone_head("spine_03"); n = 6 if FAR else 12
    p = Part()
    for sx in (-1, 1):
        rows = []
        for j in range(n + 1):
            t = j / n; a = math.radians(-38 + 205 * t)      # from the breast, over the shoulder, to the shoulder blade
            d = Vector((0, -math.cos(a), math.sin(a)))
            row = []
            for e, out in ((-1, 0.026), (-0.86, 0.045), (0.86, 0.045), (1, 0.026)):
                o = Vector((sx * 0.102 + e * 0.047, sp.y, top - 0.09))
                loc, nor, _i, _d = tree.ray_cast(o + d * 0.6, -d, 0.6)
                if loc is None: loc, nor = o + d * 0.1, d
                k = min(range(len(BV)), key=lambda q: (BV[q] - loc).length_squared)
                w = {b: x for b, x in BW[k].items() if b in TORSO or b.startswith("clavicle")} or {"spine_03": 1.0}
                tot = sum(w.values()); w = {b: x / tot for b, x in w.items()}
                row.append(p.add(loc + d * out, (nor + d + Vector((e * 0.8 if abs(e) == 1 else 0, 0, 0))).normalized(), w, col, 0.0, 0.85, 0.0, mask))
            rows.append(row)
        for j in range(n):
            for x in range(3):
                A, B = rows[j], rows[j + 1]
                p.tri(A[x], A[x + 1], B[x + 1]); p.tri(A[x], B[x + 1], B[x])
    return made_of(p, LINEN_M)

def mail(hem_drop=0.1):
    """An iron mail shirt to the hips with short sleeves and doubled shoulders."""
    def sel(i):
        d = BW[i]; z = BV[i].z
        if wsum(d, ["neck_01", "Head"]) > 0.3: return False
        if wsum(d, ["upperarm_l", "upperarm_r"]) > 0.5:
            return (BV[i] - bone_head("upperarm_" + ("l" if BV[i].x * LEFT > 0 else "r"))).length < 0.11
        return wsum(d, TORSO + ["clavicle_l", "clavicle_r"]) > 0.45 and z > HIP + 0.02
    k = made_of(shell(sel, 0.026, MAILC, 0.12, 0.6), MAIL_M)
    k.extend(made_of(yoke(MAILC, 0.0), MAIL_M))
    for i in range(len(k.mr)): k.mr[i] = (0.12, 0.6, MAIL_M, 0.0)
    k.extend(made_of(skirt(HIP - hem_drop, MAILC, 0.0, flare=0.062, metal=0.12, rough=0.6), MAIL_M))
    return k

def trousers(col, mask):
    """Celtic bracae: loose on the thigh, tied in at the ankle."""
    def sel(i):
        d = BW[i]; z = BV[i].z
        return wsum(d, ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "spine_01"]) > 0.6 and ANKLE + 0.03 < z < HIP + 0.1
    def off(i):
        z = BV[i].z
        return 0.012 + 0.022 * max(0.0, math.sin(math.pi * min(1.0, (z - ANKLE) / (HIP - ANKLE))))
    return made_of(shell(sel, 0.02, col, 0.0, 0.95, mask, offset_fn=off), CHECK_M)

def shoes(high=0.0, col=LEATHER):
    """Leather shoes; high adds a boot up the shin."""
    def sel(i):
        d = BW[i]
        return wsum(d, ["foot_l", "foot_r", "ball_l", "ball_r"]) > 0.35 or (wsum(d, ["calf_l", "calf_r"]) > 0.5 and BV[i].z < ANKLE + 0.02 + high)
    return shell(sel, 0.007, col, 0.0, 0.75)

def belt(col=LEATHER, z=None, wide=0.03):
    z = HIP + 0.1 if z is None else z
    def sel(i): return wsum(BW[i], TORSO) > 0.6 and abs(BV[i].z - z) < wide + 0.02
    return shell(sel, 0.034, col, 0.0, 0.6)

def pectoral(kind="square"):
    """A bronze plate on the chest and its straps: the Roman square one or the Italian three discs."""
    c = bone_head("spine_03"); front = min(BV[k].y for k in range(len(BV)) if wsum(BW[k], TORSO) > 0.6 and abs(BV[k].x) < 0.08 and abs(BV[k].z - c.z) < 0.08)
    p = Part(); w = {"spine_03": 1.0}
    if kind == "square":
        p.extend(box((0.23, 0.018, 0.23), Matrix.Translation((0, front - 0.03, c.z + 0.02)), w, BRONZE, 0.8, 0.35))
        p.extend(box((0.17, 0.018, 0.17), Matrix.Translation((0, front - 0.037, c.z + 0.02)), w, tuple(x * 1.15 for x in BRONZE), 0.8, 0.3))
    else:
        for x, z in ((-0.075, 0.06), (0.075, 0.06), (0.0, -0.06)):
            xf = frame_at(Vector((x, front - 0.018, c.z + z)), Vector((0, -1, 0)))
            p.extend(lathe([(0.0, 0.03), (0.045, 0.026), (0.078, 0.012), (0.08, 0.0)], seg(14, 8), xf, w, lambda r, h, a: (BRONZE, 0.0), 0.8, 0.33))
    p = made_of(p, HAMMERED_M)
    def strap(i):
        v = BV[i]; d = BW[i]
        if wsum(d, ["neck_01", "Head", "upperarm_l", "upperarm_r"]) > 0.35: return False
        return wsum(d, TORSO + ["clavicle_l", "clavicle_r"]) > 0.55 and v.z > c.z - 0.13 and (0.06 < abs(v.x) < 0.125 or abs(v.z - c.z + 0.06) < 0.035)
    p.extend(shell(strap, 0.024, LEATHER, 0.0, 0.7))
    return p

def torque():
    n = bone_head("neck_01"); near = [BV[k] for k in range(len(BV)) if abs(BV[k].z - n.z - 0.015) < 0.03 and wsum(BW[k], ["neck_01", "spine_03", "clavicle_l", "clavicle_r"]) > 0.6 and abs(BV[k].x) < 0.11]
    if not near: return Part()
    cy = (min(v.y for v in near) + max(v.y for v in near)) / 2; R = 0.092
    p = Part(); m = seg(18, 10); w = {"spine_03": 0.5, "neck_01": 0.5}
    for k in range(m):
        a0 = math.pi * 2 * k / m; d = Vector((math.sin(a0), -math.cos(a0), 0))
        xf = frame_at(Vector((0, cy, n.z + 0.01 - 0.02 * math.cos(a0))) + d * R, Vector((d.y, -d.x, 0)))
        p.extend(box((0.022, 0.022, 2.1 * math.pi * R / m), xf, w, GOLD, 0.9, 0.28))
    return p

def cuirass(col, metal, rough, mask=0.0, band=None):
    lo = HIP + 0.06
    def sel(i):
        d = BW[i]; z = BV[i].z
        if wsum(d, ["neck_01", "Head", "upperarm_l", "upperarm_r"]) > 0.35: return False
        return wsum(d, TORSO + ["clavicle_l", "clavicle_r"]) > 0.55 and z > lo
    def cf(i):
        if band and abs(BV[i].z - (lo + 0.07)) < 0.045: return band, 1.0
        return col, mask
    return made_of(shell(sel, 0.028, col, metal, rough, mask, col_fn=cf), HAMMERED_M if metal > 0.4 else LINEN_M)

def greaves():
    def sel(i):
        d = BW[i]; z = BV[i].z
        return wsum(d, ["calf_l", "calf_r"]) > 0.6 and ANKLE + 0.05 < z < KNEE + 0.04
    return made_of(shell(sel, 0.012, BRONZE, 0.8, 0.35), HAMMERED_M)

def skirt(hem, col, mask, strips=False, flare=0.07, trim=None, metal=0.0, rough=0.85):
    """A skirt or a ring of leather strips round the hips, swinging with the thighs."""
    segs = seg(20, 10); rows = 2 if FAR else 4
    top = HIP + 0.1
    pc = bone_head("pelvis")
    p = Part(); grid = []
    ts = [j / rows for j in range(rows + 1)]
    if trim: ts = [x * 0.88 for x in ts] + [0.8801, 1.0]
    trim_from = rows + 1
    rows = len(ts) - 1
    for j in range(rows + 1):
        t = ts[j]; z = top + (hem - top) * t
        near = [k for k in range(len(BV)) if abs(BV[k].z - z) < 0.055 and wsum(BW[k], TORSO + ["thigh_l", "thigh_r"]) > 0.5]
        row = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            dirv = Vector((math.sin(a), -math.cos(a), 0))      # a = 0 is the front (-y)
            r = 0.12
            for k in near:
                d = BV[k] - Vector((pc.x, pc.y, BV[k].z))
                if d.length > 1e-4 and d.normalized().dot(dirv) > (0.86 if abs(dirv.x) < 0.5 and dirv.y < 0 else 0.93): r = max(r, d.length)
            r += 0.02 + flare * t
            if strips and i % 2 == 1: r -= 0.008
            pos = Vector((pc.x, pc.y, z)) + dirv * r
            side = "thigh_l" if dirv.x * LEFT > 0 else "thigh_r"
            k = min(1.0, abs(dirv.x) * 1.6)
            wt = {"pelvis": 1.0 - 0.65 * t * k}
            if k > 0: wt[side] = 0.65 * t * k
            if k < 1.0:
                for s in ("thigh_l", "thigh_r"): wt[s] = wt.get(s, 0) + 0.3 * t * (1 - k)
                wt["pelvis"] -= 0.6 * t * (1 - k)
            c = col
            if strips: c = tuple(x * (0.82 if i % 2 else 1.0) for x in col)
            m = mask
            if trim and j >= trim_from: c, m = trim
            row.append(p.add(pos, dirv, wt, c, metal, rough, 0.0, m))
        grid.append(row)
    for j in range(rows):
        for i in range(segs):
            a, b = grid[j][i], grid[j][(i + 1) % segs]; c, d = grid[j + 1][i], grid[j + 1][(i + 1) % segs]
            p.tri(a, c, d); p.tri(a, d, b)
    return made_of(p, WOOL_M if metal == 0.0 else 0.0)

def strips(hem, col, mask, flare=0.06, trim=None):
    """Pteruges: two layers of stiff linen strips hanging from the corslet, each strip its own."""
    k = Part()
    for layer in range(1 if FAR else 2):
        base = skirt(hem + 0.03 * layer, col, mask, flare=flare)
        n = seg(20, 10); rows = 2 if FAR else 4
        p = Part()
        for i in range(n):
            for side in (0,):
                q = []
                for j in range(rows + 1):
                    a = base.v[j * n + i]; b = base.v[j * n + (i + 1) % n]
                    na = base.n[j * n + i]; wa = base.w[j * n + i]; wb = base.w[j * n + (i + 1) % n]
                    f0, f1 = (0.07, 0.93) if not layer else (0.42, 0.58)
                    if layer:   # the under layer shows in the gaps
                        f0, f1 = -0.3, 0.3
                    pa, pb = a.lerp(b, f0) + na * (0.012 - 0.01 * layer), a.lerp(b, f1) + na * (0.012 - 0.01 * layer)
                    c, m = (trim if trim and j == rows else (col, mask))
                    c = tuple(x * (0.96 if i % 2 else 1.0) * (0.75 if layer else 1.0) for x in c)
                    q.append((p.add(pa, na, wa, c, 0.0, 0.8, 0.0, m), p.add(pb, na, wb, c, 0.0, 0.8, 0.0, m)))
                for j in range(rows):
                    a, b = q[j]; c, d = q[j + 1]
                    p.tri(a, c, d); p.tri(a, d, b)
        k.extend(p)
    return made_of(k, LINEN_M)

def helmet(kind, col=BRONZE, metal=0.8, crest=None, crest_mask=1.0, plumes=None, tail=None):
    """Bronze helmet round the head: 'phrygian' (Macedonian, tall forward peak), 'attic' (cheek guards),
    'boeotian' (open with a brim), 'pilos' (simple cone)."""
    hv = [k for k in range(len(BV)) if BW[k].get("Head", 0) > 0.6]
    lo = Vector((min(BV[k].x for k in hv), min(BV[k].y for k in hv), min(BV[k].z for k in hv)))
    hi = Vector((max(BV[k].x for k in hv), max(BV[k].y for k in hv), max(BV[k].z for k in hv)))
    c = (lo + hi) / 2; rad = (hi - lo) / 2
    ctr = Vector((c.x, c.y + rad.y * 0.08, hi.z - rad.x * 1.05))
    R = Vector((rad.x * 1.18, rad.y * 1.05 + 0.012, rad.x * 1.2))
    p = Part(); w = {"Head": 1.0}
    segs, rings = seg(16, 10), seg(9, 6)
    grid = []
    for j in range(rings + 1):
        th = math.pi / 2 * j / rings * 1.55           # from the top down past the equator
        row = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            d = Vector((math.sin(th) * math.sin(a), -math.sin(th) * math.cos(a), math.cos(th)))
            front = max(0.0, math.cos(a))            # 1 at the face
            pos = ctr + Vector((d.x * R.x, d.y * R.y, d.z * R.z))
            if kind == "phrygian":
                pos += Vector((0, -0.07, 0.06)) * (max(0.0, d.z) ** 3) * (0.4 + 0.6 * front)
                pos.z += 0.05 * max(0.0, d.z) ** 2
            if kind == "pilos": pos.z += 0.12 * max(0.0, d.z) ** 3
            if kind == "konos": pos.z += 0.16 * max(0.0, d.z) ** 2.2
            if kind == "montefortino": pos.z += 0.045 * max(0.0, d.z) ** 3
            row.append((pos, d, th, front))
        grid.append(row)
    keepv = {}
    def cut(th, front, a):
        # how far down the helmet reaches at this angle: brow line at the face, cheeks at the side, nape at the back
        side = abs(math.sin(a))
        if kind == "attic": lim = 1.05 * (1 - front) + 0.98 * front * (1 - side) + 1.5 * side * front
        elif kind == "boeotian": lim = 1.12
        elif kind in ("pilos", "konos", "cap"): lim = 1.08
        elif kind == "montefortino": lim = 1.04 + 0.28 * max(0.0, -math.cos(a))
        else: lim = 1.0 + 0.5 * (1 - front)
        return th <= lim * (math.pi / 2) * (1.0 if front < 0.5 else 1.0)
    for j, row in enumerate(grid):
        for i, (pos, d, th, front) in enumerate(row):
            a = 2 * math.pi * i / segs
            if cut(th, front, a):
                if kind == "attic" and front > 0.6 and th > math.pi / 2 * 0.98 and abs(math.sin(a)) < 0.35: continue
                n = Vector((d.x / R.x, d.y / R.y, d.z / R.z)).normalized()
                keepv[(j, i)] = p.add(pos, n, w, col, metal, 0.35)
    for j in range(rings):
        for i in range(segs):
            q = [(j, i), (j, (i + 1) % segs), (j + 1, (i + 1) % segs), (j + 1, i)]
            if all(k in keepv for k in q):
                a, b, cc, dd = [keepv[k] for k in q]
                p.tri(a, b, cc); p.tri(a, cc, dd)
    if kind == "boeotian":   # a flared brim
        brim = lathe([(R.x * 0.98, 0.0), (R.x * 1.35, -0.03)], segs, Matrix.Translation(ctr - Vector((0, 0, R.z * 0.15))), w, lambda r, h, a: (col, 0.0), metal, 0.35)
        p.extend(brim)
    rim = lambda out, drop, c=col, me=metal: lathe([(1.0, 0.012), (1.0 + out, -drop)], segs, Matrix.Translation(ctr - Vector((0, 0, R.z * 0.12))) @ Matrix.Diagonal((R.x * 1.0, R.y * 1.0, 1.0, 1.0)), w, lambda r, h, a: (c, 0.0), me, 0.35)
    if kind == "konos": p.extend(rim(0.1, 0.008))
    if kind == "montefortino":
        p.extend(rim(0.07, 0.006))
        p.extend(lathe([(0.0, 0.05), (0.02, 0.04), (0.024, 0.02), (0.012, 0.0)], seg(8, 6), Matrix.Translation(ctr + Vector((0, 0, R.z + 0.035))), w, lambda r, h, a: (col, 0.0), metal, 0.35))
        for sx in (-1, 1):      # cheek plates
            xf = Matrix.Translation(ctr + Vector((sx * R.x * 0.93, -R.y * 0.42, -R.z * 0.62))) @ Matrix.Rotation(sx * 0.35, 4, "Z")
            p.extend(box((0.012, 0.085, 0.125), xf, w, col, metal, 0.35))
        if plumes:              # three tall feathers
            for sx in (-0.05, 0.0, 0.05):
                xf = Matrix.Translation(ctr + Vector((sx * 0.7, 0.0, R.z + 0.04))) @ Matrix.Rotation(sx * 6.5, 4, "Y")
                q = []
                for hw, z, y in ((0.006, 0.0, 0.0), (0.024, 0.07, 0.0), (0.027, 0.15, 0.008), (0.018, 0.21, 0.02), (0.002, 0.25, 0.034)):
                    c = tuple(x * (0.75 + z) for x in plumes[0])
                    q.append([p.add(xf @ Vector((e * hw, y, z)), (0, -1, 0.2), w, c, 0.0, 0.95, 0.0, plumes[1]) for e in (-1, 1)])
                for m_ in range(4):
                    a, b = q[m_]; c, d = q[m_ + 1]
                    p.tri(a, b, d); p.tri(a, d, c)
    if tail:                    # a horsehair tail hanging from the crown
        n = 4 if FAR else 8; rows = []
        for j in range(n):
            t = j / (n - 1); an = math.pi * (0.5 + 0.62 * t)
            root = ctr + Vector((0, -math.cos(an) * R.y * (1.12 + 0.25 * t), math.sin(an) * R.z * 1.05 + 0.075 * (1 - t)))
            hw = 0.034 * (0.55 + 0.9 * math.sin(math.pi * min(1.0, 0.12 + 0.8 * t))) * (1.0 if j < n - 1 else 0.3)
            out = Vector((0, -math.cos(an), math.sin(an)))
            c = tuple(x * (0.8 if j % 2 else 1.0) for x in tail[0])
            rows.append([p.add(root + Vector((sx * hw, 0, 0)) + out * d, Vector((sx * 0.6, 0, 0)) + out * (1 if d > 0 else -0.3), w, c, 0.0, 0.95, 0.0, tail[1]) for sx, d in ((-1, -0.02), (-0.7, 0.025), (0.7, 0.025), (1, -0.02))])
        for j in range(n - 1):
            for x in range(3):
                A, B = rows[j], rows[j + 1]
                p.tri(A[x], A[x + 1], B[x + 1]); p.tri(A[x], B[x + 1], B[x])
    for i in range(len(p.mr)):
        if p.mr[i][0] > 0.4 and p.mr[i][2] == 0.0: p.mr[i] = (p.mr[i][0], p.mr[i][1], HAMMERED_M, 0.0)
    if crest:
        top = ctr + Vector((0, 0, R.z))
        n = 6 if FAR else 14
        # one smooth fan of horsehair from the brow to the nape, thick at the root and thin at the edge
        rows = []
        for k in range(n):
            t = k / (n - 1)
            a = math.pi * (0.15 + 0.78 * t)
            root = ctr + Vector((0, -math.cos(a) * R.y * 1.0, math.sin(a) * R.z * 1.0 + 0.03))
            out = Vector((0, -math.cos(a) * 0.75, math.sin(a) + 0.15)).normalized()
            h = 0.045 + 0.085 * math.sin(math.pi * (0.08 + 0.82 * t)) ** 0.7
            edge = root + out * h
            shade_ = 0.86 if k % 2 else 1.0
            c0 = tuple(x * 0.7 for x in crest); c1 = tuple(x * shade_ for x in crest)
            rows.append([p.add(root + Vector((sx * 0.018, 0, 0)), (sx, 0, 0), w, c0, 0.0, 0.95, 0.0, crest_mask) for sx in (-1, 1)] +
                        [p.add(edge + Vector((sx * 0.011, 0, 0)), Vector((sx, 0, 0)) + out * 0.6, w, c1, 0.0, 0.95, 0.0, crest_mask) for sx in (-1, 1)])
        for k in range(n - 1):
            A, B = rows[k], rows[k + 1]
            for x, y in ((0, 2), (2, 3), (3, 1)):
                p.tri(A[x], A[y], B[y]); p.tri(A[x], B[y], B[x])
        for e in (rows[0], rows[-1]): p.tri(e[0], e[2], e[3]); p.tri(e[0], e[3], e[1])
    return p

def on_face(p, shapes, height, col, mask=0.0, metal=0.0, rough=0.6):
    """Paint on a shield: flat polygons (lists of x, y) laid just over its face."""
    # cut each shape small enough to follow the curve
    def cut(t, k):
        if k == 0: return [t]
        a, b, c = t; m = lambda u, v: ((u[0] + v[0]) / 2, (u[1] + v[1]) / 2)
        ab, bc, ca = m(a, b), m(b, c), m(c, a)
        return [x for q in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)) for x in cut(q, k - 1)]
    small = []
    for pts in shapes:
        size = max(math.dist(u, v) for u in pts for v in pts)
        if len(pts) <= 4 and size > 0.15 and not FAR:
            for i in range(1, len(pts) - 1): small += [list(t) for t in cut((pts[0], pts[i], pts[i + 1]), 2 if size > 0.22 else 1)]
        else: small.append(pts)
    for pts in small:
        if len(pts) == 3:
            p.tri(*[p.add((x, y, height(x, y) + 0.006), (0, 0, 1), {}, col, metal, rough, 0.0, mask) for x, y in pts]); continue
        cx = sum(q[0] for q in pts) / len(pts); cy = sum(q[1] for q in pts) / len(pts)
        c0 = p.add((cx, cy, height(cx, cy) + 0.007), (0, 0, 1), {}, col, metal, rough, 0.0, mask)
        ids = [p.add((x, y, height(x, y) + 0.006), (0, 0, 1), {}, col, metal, rough, 0.0, mask) for x, y in pts]
        for i in range(len(ids)): p.tri(c0, ids[i], ids[(i + 1) % len(ids)])

def arc(cx, cy, r0, r1, a0, a1, n=6):
    """A curved band, as quads."""
    out = []
    for k in range(n):
        x, y = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
        out.append([(cx + r * math.cos(a), cy + r * math.sin(a)) for r, a in ((r0, x), (r1, x), (r1, y), (r0, y))])
    return out

def disc(cx, cy, r, n=12): return [[(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n)) for k in range(n)]]

def aspis_h(x, y):
    r = math.hypot(x, y) / 0.46
    return 0.11 - 0.012 * min(r / 0.35, 1.0) - max(0.0, r - 0.35) / 0.35 * 0.032 - max(0.0, r - 0.7) * 0.05

TANIT = [[(0.0, 0.03), (-0.13, -0.2), (0.13, -0.2)], [(-0.16, 0.03), (-0.16, 0.06), (0.16, 0.06), (0.16, 0.03)],
         [(-0.16, 0.06), (-0.16, 0.12), (-0.13, 0.12), (-0.13, 0.06)], [(0.13, 0.06), (0.13, 0.12), (0.16, 0.12), (0.16, 0.06)]] + disc(0.0, 0.14, 0.062)

def triskeles():
    out = disc(0, 0, 0.055)
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 2
        rot = lambda x, y: (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a))
        for q in ([(0.03, -0.04), (0.17, -0.005), (0.19, 0.045), (0.03, 0.04)], [(0.15, 0.0), (0.19, 0.02), (0.15, 0.17), (0.115, 0.16)], [(0.115, 0.16), (0.15, 0.17), (0.09, 0.2), (0.07, 0.18)]):
            out.append([rot(x, y) for x, y in q])
    return out

def shield(kind, face, face_mask, emblem=None, paint=CREAM, metal=0.0, rough=0.5):
    """A shield in its own frame: face toward local -z... returned in a local frame (z = outward)."""
    w = {}
    if kind == "aspis":
        R = 0.46
        prof = [(0.0, 0.11), (R * 0.35, 0.1), (R * 0.7, 0.07), (R * 0.9, 0.035), (R * 0.93, 0.02), (R, 0.02), (R + 0.012, 0.0), (R - 0.01, -0.01), (0.0, -0.02)]
        def cf(r, h, a):
            if r >= R * 0.92: return BRONZE, 0.0
            if h < 0: return LEATHER, 0.0
            return face, face_mask
        p = lathe(prof, seg(26), Matrix(), w, cf, metal, rough)
        for i in range(len(p.mr)):
            if p.col[i][:3] == BRONZE: p.mr[i] = (0.7, 0.4, HAMMERED_M, 0.0)
        if emblem in ("tanit", "triskeles"): on_face(p, TANIT if emblem == "tanit" else triskeles(), aspis_h, paint, 0.0, 0.8 if paint == GOLD else 0.0, 0.4)
        if emblem == "star":
            q = Part(); c0 = q.add((0, 0, 0.115), (0, 0, 1), w, GOLD, 0.9, 0.3, 1.0)
            pts = []
            for i in range(32):
                a = 2 * math.pi * i / 32; r = 0.2 if i % 2 == 0 else 0.07
                z = 0.112 - 0.1 * (r / R) ** 2 * 0.6
                pts.append(q.add((r * math.cos(a), r * math.sin(a), z), (0, 0, 1), w, GOLD, 0.9, 0.3, 1.0))
            for i in range(32): q.tri(c0, pts[i], pts[(i + 1) % 32])
            p.extend(q)
        return p
    if kind == "pelte":     # small crescent-cut wicker shield
        R = 0.32
        prof = [(0.0, 0.05), (R * 0.6, 0.04), (R, 0.0), (R - 0.01, -0.01), (0, -0.015)]
        def cf(r, h, a):
            if r >= R * 0.95: return LEATHER, 0.0
            return face, face_mask
        p = lathe(prof, seg(20), Matrix(), w, cf, 0.0, 0.8)
        # flatten into a crescent by pushing the top in
        for i, v in enumerate(p.v):
            if v.y > R * 0.55: v.y = R * 0.55 - (v.y - R * 0.55) * 0.5
        return p
    if kind in ("oval", "scutum"):      # the thureos and the Roman scutum: tall, bent round the body, a wooden spine
        RX, RY, bend = (0.33, 0.6, 0.55) if kind == "scutum" else (0.31, 0.56, 0.25)
        prof = [(0.0, 0.0), (0.45, 0.0), (0.8, 0.0), (0.94, 0.0), (0.945, 0.008), (1.0, 0.006), (1.0, -0.012), (0.0, -0.014)]
        def cf(r, h, a):
            if r > 0.942: return (LEATHER if kind == "oval" else BRONZE), 0.0
            if h < -0.01: return WOOD, 0.0
            return face, face_mask
        p = lathe(prof, seg(28), Matrix(), w, cf, 0.0, 0.65)
        hgt = lambda x, y: 0.06 - bend * x * x
        for i, v in enumerate(p.v):
            v.x *= RX; v.y *= RY; v.z += hgt(v.x, v.y)
            p.n[i] = Vector((2 * bend * v.x, 0, 1)).normalized() * (1 if p.n[i].z >= 0 else -1)
        spine = lathe([(0.004, -0.42), (0.022, -0.3), (0.036, -0.1), (0.05, 0.0), (0.036, 0.1), (0.022, 0.3), (0.004, 0.42)], 8, Matrix.Translation((0, 0, 0.062)) @ Matrix.Rotation(-math.pi / 2, 4, "X"), w, lambda r, h, a: (WOOD, 0.0), 0.0, 0.7)
        p.extend(spine)
        p.extend(box((0.24, 0.11, 0.012), Matrix.Translation((0, 0, 0.078)), w, IRON, 0.75, 0.4))
        p.extend(lathe([(0.0, 0.075), (0.035, 0.06), (0.055, 0.02), (0.057, 0.0)], seg(10, 6), Matrix.Translation((0, 0, 0.075)), w, lambda r, h, a: (IRON, 0.0), 0.75, 0.4))
        if emblem == "wings":     # a pair of wings above and below the boss
            sh = []
            for sy in (-1, 1):
                for sx in (-1, 1):
                    for k in range(3):
                        y0 = sy * (0.12 + 0.085 * k); sh.append([(sx * 0.05, y0), (sx * (0.24 - 0.045 * k), y0 + sy * 0.05), (sx * (0.2 - 0.04 * k), y0 + sy * 0.09), (sx * 0.05, y0 + sy * 0.05)])
            on_face(p, sh, hgt, paint)
        elif emblem == "swirl":   # Celtic trumpet spirals, one above and one below
            sh = []
            for sy in (-1, 1):
                sh += arc(0.0, sy * 0.3, 0.1, 0.145, 0.3, 5.2, 9) + arc(sy * 0.05, sy * 0.3, 0.035, 0.07, 2.4, 7.4, 8)
            on_face(p, sh, hgt, paint)
        elif emblem == "bands":   # Iberian: two broad bars across
            on_face(p, [[(-0.26, sy * 0.3 - 0.04), (0.26, sy * 0.3 - 0.04), (0.26, sy * 0.3 + 0.04), (-0.26, sy * 0.3 + 0.04)] for sy in (-1, 1)], hgt, paint)
        return p
    raise ValueError(kind)

def place(part, xf, bone):
    """Move a part built in its own frame by xf (rest space) and bind it rigidly to one bone."""
    nx = xf.to_3x3()
    for i in range(len(part.v)):
        part.v[i] = xf @ part.v[i]; part.n[i] = (nx @ part.n[i]).normalized(); part.w[i] = {bone: 1.0}
    return part

def shaft(length, r0, r1, col, head=None, head_len=0.25, head_col=IRON, butt=None):
    """A spear, pike or javelin along local +z from z=0 (butt) to z=length (point)."""
    w = {}
    prof = [(r1 * 0.6, 0.0), (r1, 0.02), (r0, length - head_len)]
    p = lathe(prof, 6, Matrix(), w, lambda r, h, a: (col, 0.0), 0.0, 0.7)
    if head:
        hp = [(r0 * 1.4, length - head_len), (head_len * 0.16, length - head_len * 0.65), (0.003, length)]
        p.extend(lathe(hp, 6, Matrix(), w, lambda r, h, a: (head_col, 0.0), 0.85, 0.3))
    if butt:
        p.extend(lathe([(r1 * 1.3, -0.14), (r1 * 1.3, 0.0)], 6, Matrix(), w, lambda r, h, a: (BRONZE, 0.0), 0.8, 0.4))
    return p

def sword(blade=0.62):
    w = {}
    p = box((0.045, 0.006, blade), Matrix.Translation((0, 0, 0.09 + blade / 2)), w, IRON, 0.9, 0.25)
    p.extend(box((0.12, 0.025, 0.025), Matrix.Translation((0, 0, 0.08)), w, BRONZE, 0.8, 0.4))
    p.extend(box((0.03, 0.03, 0.12), Matrix.Translation((0, 0, 0.01)), w, LEATHER, 0.0, 0.8))
    return p

def bow():
    w = {}; p = Part(); n = 14; L = 1.25
    at = lambda t: Vector((0, -0.12 * (1 - (2 * t) ** 2) + 0.06 * (2 * t) ** 4, t * L))
    for k in range(n):
        t0, t1 = k / n - 0.5, (k + 1) / n - 0.5
        d = at(t1) - at(t0); mid = (t0 + t1) / 2
        p.extend(box((0.024 - 0.022 * abs(mid), 0.03 - 0.026 * abs(mid), d.length * 1.08), frame_at((at(t0) + at(t1)) / 2, d, Vector((1, 0, 0))), w, LEATHER if abs(mid) < 0.08 else WOOD, 0.0, 0.7))
    p.extend(box((0.003, 0.003, L * 0.98), Matrix.Translation((0, 0.02, 0)), w, LINEN, 0.0, 0.9))
    return p

# ------------------------------------------------------------------ kits

def hold(part, side, along, grip_at, pose=("Idle_Shield_Loop", 0.3), up=None):
    """Put an item (built along local +z) in the fist of hand `side`, gripped `grip_at` metres from its
    base, pointing toward `along` ('fwd' picks the end of the fist axis facing forward)."""
    set_pose(*pose)
    ctr, axis = grip(side)
    if along == "fwd" and axis.dot(Vector((0, -1, 0))) < 0: axis = -axis
    if along == "up" and axis.z < 0: axis = -axis
    xf = frame_at(ctr, axis, up or Vector((0, 0, 1))) @ Matrix.Translation((0, 0, -grip_at))
    return place(part, to_rest("hand_" + side, xf), "hand_" + side)

def on_forearm(part, pose=("Idle_Shield_Loop", 0.3), out=0.1, lift=0.0, upright=False):
    """Strap a shield to the left forearm, its face to the front in the holding pose."""
    set_pose(*pose)
    a = AW @ arm.pose.bones["lowerarm_l"].head; b = AW @ arm.pose.bones["hand_l"].head
    mid = a.lerp(b, 0.55)
    fwd = Vector((0, -1, 0.0))
    xf = frame_at(mid + fwd * out + Vector((0, 0, lift)), fwd, Vector((0, 0, 1)) if upright else (b - a).normalized())
    return place(part, to_rest("lowerarm_l", xf), "lowerarm_l")

def cloak(col, mask):
    """A short cloak (chlamys) hanging from the shoulders down the back, swaying with the body."""
    cols = seg(9, 6); rows = 3 if FAR else 7
    top = bone_head("spine_03").z + 0.12; bot = KNEE + 0.12
    p = Part(); grid = []
    back = [k for k in range(len(BV)) if BN[k].y > 0.2 and wsum(BW[k], TORSO + ["clavicle_l", "clavicle_r"]) > 0.4]
    for j in range(rows + 1):
        t = j / rows; z = top + (bot - top) * t
        row = []
        for i in range(cols + 1):
            u = i / cols - 0.5
            x = u * (0.42 + 0.18 * t)
            near = [k for k in back if abs(BV[k].x - x) < 0.06 and abs(BV[k].z - z) < 0.06]
            y = max([BV[k].y for k in near], default=None)
            if y is None: y = grid[j - 1][i].y - 0.0 if j > 0 else 0.12
            pos = Vector((x, y + 0.035 + 0.06 * t * t, z))
            if j > 0: pos.y = max(pos.y, grid[j - 1][i].y + 0.004)
            wt = {"spine_03": 1.0 - t} if t < 1 else {}
            wt["spine_02"] = wt.get("spine_02", 0) + 0.5 * t
            wt["pelvis"] = wt.get("pelvis", 0) + 0.5 * t
            row.append(pos)
        grid.append(row)
    ids = []
    for j in range(rows + 1):
        r = []
        for i in range(cols + 1):
            t = j / rows
            wt = {"spine_03": max(0.0, 1.0 - 1.6 * t), "spine_02": min(0.6, 1.2 * t), "pelvis": max(0.0, 1.4 * t - 0.4)}
            wt = {k: v for k, v in wt.items() if v > 0}
            c = tuple(x * (0.92 if (i % 2) else 1.0) for x in col)
            r.append(p.add(grid[j][i], (0, 1, 0), wt, c, 0.0, 0.9, WOOL_M, mask))
        ids.append(r)
    for j in range(rows):
        for i in range(cols):
            a, b, c, d = ids[j][i], ids[j][i + 1], ids[j + 1][i], ids[j + 1][i + 1]
            p.tri(a, c, d); p.tri(a, d, b)
    return p

def carried(part, wname):
    """A right-hand weapon built along +z from its butt: move the grip to the origin and bind it to its bone."""
    length, grip_at = WEAPONS[wname]
    for i in range(len(part.v)):
        part.v[i] = part.v[i] - Vector((0, 0, grip_at)); part.w[i] = {wname: 1.0}
    return part

HAIRDIR = os.path.join(SRC, "universal-base-characters/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)")
def hair(name, col, part_id):
    """A hairstyle or beard from the base character kit, bound to the head, as an optional part."""
    if FAR:                     # far off, a man's hair is a cap of colour; without it he looks shaved
        if name == "Hair_Beard": return Part()
        k = helmet("cap", col=col, metal=0.0)
        k.mr = [(0.0, 0.8, part_id, d) for a, b, c, d in k.mr]
        return k
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HAIRDIR, name + ".gltf"))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == "MESH":
            d = o.modifiers.new("dec", "DECIMATE"); d.ratio = 0.45 if name == "Hair_Long" else 0.3
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="dec")
    p = Part()
    for o in new:
        if o.type != "MESH" or o.name.startswith("Icosphere"): continue
        me = o.data; mw = o.matrix_world; nx = mw.to_3x3()
        remap = {}
        for poly in me.polygons:
            ids = []
            for vi in poly.vertices:
                if vi not in remap:
                    v = me.vertices[vi]
                    remap[vi] = p.add(mw @ v.co, (nx @ v.normal).normalized(), {"Head": 1.0}, col, 0.0, 0.75, part_id)
                ids.append(remap[vi])
            for k in range(1, len(ids) - 1): p.tri(ids[0], ids[k], ids[k + 1])
    for o in new: bpy.data.objects.remove(o)
    if name == "Hair_Long":     # thinned out, it sinks into the crown: lift it clear
        c = bone_head("Head") + Vector((0, 0, 0.08))
        for i, v in enumerate(p.v): p.v[i] = v + (v - c).normalized() * 0.014
    return p

# optional parts: 1 the army badge on the shield, 2 a beard, 3 hair; the game decides who shows them
BEARD, HAIRP = 2.0, 3.0

def corslet(trim=(TINT, 1.0), body=LINEN, m=0.0, under=True):
    """The linen corslet: body, shoulder flaps edged in the army's colour, two layers of strips, the tunic showing below."""
    k = cuirass(body, 0.0, 0.85, m, band=trim[0])
    k.extend(yoke(trim[0], trim[1]))
    k.extend(strips(HIP - 0.1, body, m, trim=trim))
    if under: k.extend(skirt(HIP - 0.21, TINT, 1.0, flare=0.055))
    return k

def bronze(under=True, col=BRONZE, metal=0.85):
    k = cuirass(col, metal, 0.3)
    k.extend(strips(HIP - 0.09, CREAM, 0.0, trim=(TINT, 1.0)))
    if under: k.extend(skirt(HIP - 0.21, TINT, 1.0, flare=0.055))
    return k

def spear(): return carried(shaft(2.5, 0.016, 0.02, WOOD, head=True, butt=True), "w_spear")
def lance(): return carried(shaft(3.4, 0.014, 0.019, WOOD, head=True, head_len=0.22, butt=True), "w_lance")
def javelins(k, pose=("Idle_Shield_Loop", 0.3)):
    k.extend(carried(shaft(1.5, 0.01, 0.012, WOOD, head=True, head_len=0.14), "w_jav"))
    for j in (-1, 1):
        sp = shaft(1.5, 0.01, 0.012, WOOD, head=True, head_len=0.14)
        xf = Matrix.Rotation(math.radians(80 + 6 * j), 4, "X") @ Matrix.Translation((0.04 * j, 0, -0.75))
        k.extend(on_forearm(place(sp, xf, "lowerarm_l"), pose=pose, out=-0.02))

def kit(name):
    k = Part()
    beard = lambda col=HAIR: k.extend(hair("Hair_Beard", col, BEARD))
    if name == "hoplite":         # the Greeks of Sicily: crested helmet, linen corslet, the three legs of the island on the shield
        k.extend(tunic()); k.extend(corslet()); k.extend(greaves()); k.extend(shoes()); k.extend(helmet("attic", crest=TINT)); beard()
        k.extend(on_forearm(shield("aspis", TINT, 1.0, emblem="triskeles"))); k.extend(spear())
    elif name in ("hoplite_mac", "silver"):      # the hypaspists; the Silver Shields are the same men with better kit
        fine = name == "silver"
        k.extend(tunic())
        k.extend(bronze() if fine else corslet())
        k.extend(greaves()); k.extend(shoes()); k.extend(helmet("phrygian", col=GOLD if fine else BRONZE, metal=0.85, crest=CREAM if fine else TINT, crest_mask=0.0 if fine else 1.0)); beard()
        k.extend(on_forearm(shield("aspis", SILVER if fine else TINT, 0.0 if fine else 1.0, emblem="star", metal=0.4 if fine else 0.0, rough=0.35 if fine else 0.5))); k.extend(spear())
    elif name == "agema":         # the King's own guard: sword, purple cloak, gilded helmet
        k.extend(tunic()); k.extend(bronze()); k.extend(greaves()); k.extend(shoes()); k.extend(cloak(TINT, 1.0))
        k.extend(helmet("phrygian", col=GOLD, metal=0.9, crest=TINT))
        k.extend(on_forearm(shield("aspis", TINT, 1.0, emblem="star"))); k.extend(hold(sword(), "r", "up", 0.0))
    elif name == "hero_mac":      # Menon and Macedonian officers: gilded helmet, bronze cuirass, cloak, sword
        k.extend(tunic()); k.extend(bronze(col=(0.7, 0.5, 0.24))); k.extend(greaves()); k.extend(shoes(0.1))
        k.extend(helmet("phrygian", col=GOLD, metal=0.9, crest=WHITE, crest_mask=0.0)); k.extend(cloak(TINT, 1.0)); k.extend(belt(LEATHER))
        k.extend(on_forearm(shield("aspis", BRONZE, 0.0, emblem="star", metal=0.6, rough=0.35))); k.extend(hold(sword(), "r", "up", 0.0))
    elif name == "pikeman":       # the phalanx
        k.extend(tunic()); k.extend(corslet()); k.extend(greaves()); k.extend(shoes()); k.extend(helmet("phrygian", crest=None)); beard()
        k.extend(on_forearm(shield("pelte", BRONZE, 0.0), out=0.06))
        k.extend(carried(shaft(5.6, 0.016, 0.024, WOOD, head=True, head_len=0.3, butt=True), "w_pike"))
    elif name == "libyan":        # Carthage's African spearmen: long loose tunics, plain cone helmets, the sign of Tanit
        k.extend(tunic()); k.extend(skirt(KNEE + 0.05, TINT, 1.0, flare=0.09, trim=(CREAM, 0.0))); k.extend(yoke(CREAM, 0.0)); k.extend(belt(LEATHER)); k.extend(shoes())
        k.extend(helmet("konos", col=(0.55, 0.4, 0.22))); beard()
        k.extend(on_forearm(shield("aspis", CREAM, 0.0, emblem="tanit", paint=CRIMSON), upright=True)); k.extend(spear())
    elif name == "sacred":        # the Sacred Band: citizens of Carthage in white and gold
        k.extend(tunic(WHITE, 0.0)); k.extend(cuirass(GOLD, 0.85, 0.3)); k.extend(strips(HIP - 0.1, WHITE, 0.0, trim=(GOLD, 0.0))); k.extend(skirt(HIP - 0.22, WHITE, 0.0, flare=0.055, trim=(TINT, 1.0)))
        k.extend(greaves()); k.extend(shoes()); k.extend(cloak(WHITE, 0.0)); k.extend(helmet("attic", col=GOLD, metal=0.9, crest=WHITE, crest_mask=0.0)); beard()
        k.extend(on_forearm(shield("aspis", WHITE, 0.0, emblem="tanit", paint=GOLD), upright=True)); k.extend(spear())
    elif name == "swordsman":     # Campanians and other Italians for hire: three-disc breastplate, feathers, oval shield
        k.extend(tunic()); k.extend(skirt(HIP - 0.2, TINT, 1.0, flare=0.06, trim=(CREAM, 0.0))); k.extend(pectoral("discs")); k.extend(belt(BRONZE, wide=0.035)); k.extend(greaves()); k.extend(shoes())
        k.extend(helmet("montefortino", plumes=(TINT, 1.0))); beard()
        k.extend(on_forearm(shield("oval", TINT, 1.0, emblem="bands"), upright=True)); k.extend(hold(sword(), "r", "up", 0.0))
    elif name == "iberian":       # white tunics edged in crimson, sinew caps, the curved sword
        k.extend(tunic(WHITE, 0.0)); k.extend(skirt(HIP - 0.24, WHITE, 0.0, flare=0.07, trim=(CRIMSON, 0.0))); k.extend(belt(BRONZE, wide=0.03)); k.extend(shoes(0.1))
        k.extend(helmet("cap", col=SINEW, metal=0.0, tail=(TINT, 1.0))); beard()
        k.extend(on_forearm(shield("oval", TINT, 1.0, emblem="bands"), upright=True)); k.extend(hold(sword(0.55), "r", "up", 0.0))
    elif name == "celt":          # bare to the waist, checked trousers, a gold torque, long hair, a long sword
        k.extend(trousers(TINT, 1.0)); k.extend(belt(LEATHER, z=HIP + 0.09, wide=0.03)); k.extend(shoes()); k.extend(torque())
        k.extend(hair("Hair_Long", (0.42, 0.24, 0.1), HAIRP)); k.extend(hair("Hair_Beard", (0.42, 0.24, 0.1), BEARD))
        k.extend(on_forearm(shield("scutum", (0.24, 0.33, 0.24), 0.0, emblem="swirl"), upright=True)); k.extend(hold(sword(0.82), "r", "up", 0.0))
    elif name == "hastatus":      # the young men of the first line: a square plate on the chest
        k.extend(tunic()); k.extend(skirt(HIP - 0.24, TINT, 1.0, flare=0.065)); k.extend(pectoral()); k.extend(belt()); k.extend(shoes())
        k.extend(helmet("montefortino", plumes=((0.1, 0.08, 0.1), 0.0)))
        k.extend(on_forearm(shield("scutum", TINT, 1.0, emblem="wings"), upright=True)); k.extend(hold(sword(), "r", "up", 0.0))
    elif name == "princeps":      # men in their prime, in mail
        k.extend(tunic()); k.extend(mail()); k.extend(skirt(HIP - 0.24, TINT, 1.0, flare=0.06)); k.extend(belt()); k.extend(shoes()); k.extend(greaves())
        k.extend(helmet("montefortino", tail=(TINT, 1.0))); beard()
        k.extend(on_forearm(shield("scutum", TINT, 1.0, emblem="wings", paint=GOLD), upright=True)); k.extend(hold(sword(), "r", "up", 0.0))
    elif name == "triarius":      # the oldest, with the long spear
        k.extend(tunic()); k.extend(mail()); k.extend(skirt(HIP - 0.24, TINT, 1.0, flare=0.06)); k.extend(belt()); k.extend(shoes()); k.extend(greaves()); k.extend(cloak((0.45, 0.36, 0.25), 0.0))
        k.extend(helmet("montefortino", plumes=(CREAM, 0.0))); beard((0.4, 0.38, 0.36))
        k.extend(on_forearm(shield("scutum", CREAM, 0.0, emblem="wings", paint=CRIMSON), upright=True)); k.extend(spear())
    elif name == "militia":       # farmers with a spear and whatever hung on the wall
        k.extend(tunic((0.55, 0.45, 0.31), 0.0)); k.extend(skirt(KNEE + 0.12, (0.55, 0.45, 0.31), 0.0, flare=0.085, trim=(TINT, 1.0))); k.extend(belt()); k.extend(shoes())
        k.extend(hair("Hair_SimpleParted", HAIR, HAIRP)); beard()
        k.extend(on_forearm(shield("oval", (0.5, 0.37, 0.22), 0.0), upright=True)); k.extend(spear())
    elif name == "skirmisher":    # javelin men: one in the throwing hand, two spare behind the shield
        k.extend(tunic()); k.extend(skirt(KNEE + 0.14, TINT, 1.0, flare=0.09, trim=(CREAM, 0.0))); k.extend(belt()); k.extend(shoes(0.08))
        k.extend(hair("Hair_SimpleParted", HAIR, HAIRP)); beard()
        k.extend(on_forearm(shield("pelte", TINT, 1.0), out=0.05)); javelins(k)
    elif name == "archer":
        k.extend(tunic()); k.extend(skirt(KNEE + 0.14, TINT, 1.0, flare=0.09, trim=(CREAM, 0.0))); k.extend(belt()); k.extend(shoes(0.14)); k.extend(helmet("pilos", col=LEATHER, metal=0.0)); beard()
        k.extend(hold(bow(), "l", "up", 0.0, pose=("Idle_Loop", 0.3)))
        k.extend(place(box((0.12, 0.1, 0.55), Matrix.Translation((0, 0, 0)), {}, LEATHER), Matrix.Translation(bone_head("spine_03") + Vector((LEFT * 0.08, 0.2, 0.0))) @ Matrix.Rotation(math.radians(-20), 4, "Y"), "spine_03"))
    elif name == "slinger":       # Balearic islanders: a rough tunic, a bag of stones, spare slings round the head
        k.extend(tunic((0.62, 0.52, 0.37), 0.0)); k.extend(skirt(KNEE + 0.16, (0.62, 0.52, 0.37), 0.0, flare=0.09, trim=(TINT, 1.0))); k.extend(belt(TINT if False else LEATHER)); k.extend(shoes())
        k.extend(hair("Hair_SimpleParted", HAIR, HAIRP)); beard()
        k.extend(on_forearm(box((0.18, 0.12, 0.22), Matrix(), {}, LEATHER), out=0.0))
    elif name == "cav_mac":       # the Companions: Boeotian helmet, bronze cuirass, cloak, cornel-wood lance
        k.extend(tunic()); k.extend(bronze(under=False)); k.extend(shoes(0.12)); k.extend(helmet("boeotian", col=BRONZE, crest=None)); beard()
        k.extend(cloak(TINT, 1.0)); k.extend(lance())
    elif name == "cav":           # Greek, Punic and Italian horsemen: crested helmet, linen corslet, small shield
        k.extend(tunic()); k.extend(corslet(under=False)); k.extend(shoes(0.12)); k.extend(helmet("attic", crest=TINT)); beard()
        k.extend(on_forearm(shield("pelte", TINT, 1.0), pose=("Idle_Loop", 0.3), out=0.05)); k.extend(lance())
    elif name == "lcav":          # scouts: felt cap, no armour, a lance
        k.extend(tunic()); k.extend(skirt(KNEE + 0.16, TINT, 1.0, flare=0.08)); k.extend(belt()); k.extend(shoes(0.12)); k.extend(helmet("pilos", col=LEATHER, metal=0.0)); beard()
        k.extend(lance())
    elif name == "numidian":      # bareback riders: a short tunic, a small round shield, a fistful of javelins
        k.extend(tunic(CREAM, 0.0)); k.extend(skirt(KNEE + 0.2, CREAM, 0.0, flare=0.08, trim=(TINT, 1.0))); k.extend(belt())
        k.extend(hair("Hair_SimpleParted", HAIR, HAIRP)); beard()
        k.extend(on_forearm(shield("pelte", LEATHER, 0.0), pose=("Idle_Loop", 0.3), out=0.05)); javelins(k, ("Idle_Loop", 0.3))
    return k

def shade(parts, dist=0.22, rays=20):
    """Bake how much open sky each point sees into its colour (cloth under armour, the neck under a helmet)."""
    from mathutils.bvhtree import BVHTree
    # what a man carries is painted flat: it moves about him, so it never sits in one shadow
    keep = lambda w: not any(b.startswith("w_") for b in w) and not (len(w) == 1 and next(iter(w)) in ("lowerarm_l", "hand_l", "hand_r"))
    verts = []; tris = []
    for p in parts:
        base = len(verts); verts += [tuple(v) for v in p.v]
        tris += [tuple(x + base for x in t) for t in p.tris if keep(p.w[t[0]]) and not 0.5 < p.mr[t[0]][2] < 3.5]
    tree = BVHTree.FromPolygons(verts, tris)
    dirs = []
    for k in range(rays):
        z = (k + 0.5) / rays; a = k * 2.399963; q = math.sqrt(1 - z * z)
        dirs.append(Vector((q * math.cos(a), q * math.sin(a), z)))
    for p in parts:
        for i in range(len(p.v)):
            if not keep(p.w[i]): continue
            n = p.n[i]; m = frame_at(Vector((0, 0, 0)), n).to_3x3(); o = p.v[i] + n * 0.006; hit = 0.0
            for d in dirs:
                h = tree.ray_cast(o, m @ d, dist)
                if h[0] is not None: hit += 1.0 - 0.6 * h[3] / dist
            a = max(0.3, 1.0 - 0.85 * hit / rays); c = p.col[i]
            p.col[i] = (c[0] * a, c[1] * a, c[2] * a, c[3])

KITS = ["hoplite", "hoplite_mac", "hero_mac", "pikeman", "swordsman", "skirmisher", "archer", "slinger",
        "cav_mac", "cav", "lcav", "numidian", "libyan", "sacred", "iberian", "celt", "hastatus", "princeps", "triarius",
        "militia", "silver", "agema"]

# ------------------------------------------------------------------ clips

LEFT_ARM = [b for b in SKEL if b.endswith("_l") and not b.startswith(("thigh", "calf", "foot", "ball"))]
UPPER = ["spine_01", "spine_02", "spine_03", "neck_01", "Head"] + [b for b in SKEL if b.endswith(("_l", "_r")) and not b.startswith(("thigh", "calf", "foot", "ball"))]
CLIPS = [
    # name, action, loop, upper-body pose held still (or None), how right-hand weapons are carried
    ("idle", "Idle_Shield_Loop", True, None, "rest"),
    ("idle_free", "Idle_Loop", True, None, "rest"),
    ("march", "Walk_Loop", True, ("Idle_Shield_Loop", 0.3, "upper"), "rest"),
    ("march_free", "Walk_Loop", True, None, "rest"),
    ("run", "Jog_Fwd_Loop", True, ("Idle_Shield_Loop", 0.3, "upper"), "rest"),
    ("ready", "Idle_Shield_Loop", True, None, "level"),
    ("thrust", "Punch_Jab", False, ("Idle_Shield_Loop", 0.3, "left"), "level"),
    ("slash", "Sword_Regular_A", False, None, "rest"),
    ("slash2", "Sword_Attack", False, None, "rest"),
    ("throw", "OverhandThrow", False, ("Idle_Shield_Loop", 0.3, "left"), "throw"),
    ("throw_free", "OverhandThrow", False, None, "throw"),
    ("shoot", "Pistol_Shoot", False, None, "rest"),
    ("aim", "Pistol_Aim_Neutral", True, None, "rest"),
    ("block", "Shield_OneShot", False, None, "level"),
    ("hit", "Hit_Chest", False, None, "rest"),
    ("knock", "Hit_Knockback", False, None, "rigid"),
    ("die", "Death01", False, None, "rigid"),
    ("cheer", "Spell_Simple_Shoot", False, None, "rest"),
    # in the saddle: the legs held astride, the upper body from the clip
    ("ride", "Idle_Loop", True, ("ride",), "carry"),
    ("ride_strike", "Punch_Jab", False, ("ride",), "level"),
    ("ride_throw", "OverhandThrow", False, ("ride",), "throw"),
    ("ride_hit", "Hit_Chest", False, ("ride",), "carry"),
    ("ride_cheer", "Spell_Simple_Shoot", False, ("ride",), "carry"),
]

LEGS = [b for b in SKEL if b.startswith(("thigh", "calf", "foot", "ball"))]
_ride_pelvis = {}

def _aim(name, d_world):
    """Point a pose bone along a world direction, keeping its roll close to what it was."""
    pb = arm.pose.bones[name]
    A = AW.inverted().to_3x3()
    y = (A @ d_world).normalized()
    cur = pb.matrix.copy()
    z = cur.to_3x3().col[0].cross(y).normalized()
    x = y.cross(z).normalized()
    M = Matrix((x, y, z)).transposed().to_4x4(); M.translation = cur.translation
    pb.matrix = M
    bpy.context.view_layer.update()

def ride_legs():
    """Seat the man astride: pelvis upright and still, thighs down and forward around the barrel,
    lower legs hanging back under the knee, toes forward."""
    if not _ride_pelvis:
        set_pose("Idle_Loop", 0.0)
        _ride_pelvis["basis"] = arm.pose.bones["pelvis"].matrix_basis.copy()
    arm.pose.bones["pelvis"].matrix_basis = _ride_pelvis["basis"]
    bpy.context.view_layer.update()
    down = -UP
    for side, out in (("l", Vector((LEFT, 0, 0))), ("r", Vector((-LEFT, 0, 0)))):
        _aim("thigh_" + side, (down * 0.55 + FWD * 0.62 + out * 0.38).normalized())
        _aim("calf_" + side, (down * 0.96 - FWD * 0.12 + out * 0.08).normalized())
        _aim("foot_" + side, (FWD * 0.85 + down * 0.45 + out * 0.1).normalized())

def ride_seat():
    """Where the pelvis sits in the riding pose (Godot axes), so the game can put it on the saddle."""
    set_pose("Idle_Loop", 0.0)
    arm.animation_data.action = None
    ride_legs()
    p = C3 @ (AW @ arm.pose.bones["pelvis"].head)
    return [round(p.x, 4), round(p.y, 4), round(p.z, 4)]

FWD = Vector((0, -1, 0)); UP = Vector((0, 0, 1)); RIGHT = Vector((-LEFT, 0, 0))
_idle_ref = {}
def weapon_frame(wname, mode):
    """World transform of a right-hand weapon bone (weapon modelled along +z, grip at the origin)."""
    length, grip_at = WEAPONS[wname]
    c, axis = grip("r")
    if mode == "rigid":
        # follow the hand from where it held the weapon at rest
        return (AW @ arm.pose.bones["hand_r"].matrix) @ _idle_ref[wname]
    if mode == "hide":
        # laid aside: shrunk to nothing in the fist
        return Matrix.Translation(c) @ Matrix.Scale(1e-4, 4)
    if mode == "carry":
        # held up and a little forward, as a rider carries a lance
        return frame_at(c, (UP + FWD * 0.45).normalized(), FWD)
    if mode == "level": d = (FWD - UP * 0.06).normalized()
    elif mode == "throw": d = (FWD + UP * 0.5).normalized()
    else: d = (UP + FWD * 0.14 + RIGHT * 0.05).normalized()
    m = frame_at(c, d, FWD if abs(d.z) > 0.9 else UP)
    if mode == "rest":
        # upright with the butt on the ground beside the foot
        shift = (0.03 - c.z) / d.z + grip_at
        if shift > 0: m = m @ Matrix.Translation((0, 0, shift))
    return m

def capture_idle_refs():
    set_pose("Idle_Shield_Loop", 0.0)
    hand = AW @ arm.pose.bones["hand_r"].matrix
    for w in WEAPONS:
        _idle_ref[w] = hand.inverted() @ weapon_frame(w, "rest")

def bake(clips=None, anim_file="anim.bin"):
    rows = []; table = {}
    capture_idle_refs()
    set_pose("Idle_Loop", 0.0)
    _ride_pelvis["basis"] = arm.pose.bones["pelvis"].matrix_basis.copy()
    for name, action, loop, upper, wmode in (clips or CLIPS):
        act = bpy.data.actions[action]
        f0, f1 = [int(round(x)) for x in act.frame_range]
        hold_basis = {}
        riding = bool(upper) and upper[0] == "ride"
        if upper and not riding:
            set_pose(upper[0], upper[1])
            held = {"upper": UPPER, "left": LEFT_ARM, "legs": LEGS + ["pelvis", "root"]}[upper[2]]
            hold_basis = {b: arm.pose.bones[b].matrix_basis.copy() for b in held}
        start = len(rows)
        for f in range(f0, f1 + 1):
            arm.animation_data.action = act
            try: arm.animation_data.action_slot = act.slots[0]
            except Exception: pass
            sc.frame_set(f)
            if upper:
                arm.animation_data.action = None
                for b, m in hold_basis.items(): arm.pose.bones[b].matrix_basis = m
                if riding: ride_legs()
            bpy.context.view_layer.update()
            row = []
            for b in BONES:
                if b in WEAPONS:
                    # the weapon bone's bind pose is the world origin, so its skinning matrix is its frame
                    S = weapon_frame(b, wmode)
                else:
                    S = AW @ arm.pose.bones[b].matrix @ arm.data.bones[b].matrix_local.inverted() @ AW.inverted()
                G = C4 @ S @ C4i
                for r in range(3): row += [G[r][0], G[r][1], G[r][2], G[r][3]]
            rows.append(row)
            if upper:
                # restore the clip for the next frame
                arm.animation_data.action = act
        table[name] = {"row": start, "frames": len(rows) - start, "loop": loop, "fps": sc.render.fps}
        print("clip", name, action, len(rows) - start)
    arm.animation_data.action = None
    data = np.array(rows, dtype=np.float32)
    data.tofile(os.path.join(OUT, anim_file))
    return table, data.shape

# ------------------------------------------------------------------ export

def body_part(name=""):
    """The body, less what the clothes always cover: a hip or thigh moving under a tunic would show through it."""
    p = Part()
    me = body.data
    low, high = (ANKLE + 0.08, HIP + 0.06) if name == "celt" else (HIP - 0.14, bone_head("spine_03").z - 0.02)
    def hid(i):
        d = BW[i]
        if not low < BV[i].z < high: return False
        if name == "celt": return wsum(d, ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "spine_01"]) > 0.7
        return wsum(d, TORSO) > 0.7 or (BV[i].z > HIP - 0.14 and wsum(d, ["pelvis", "thigh_l", "thigh_r"]) > 0.7)
    me.calc_loop_triangles() if hasattr(me, "calc_loop_triangles") else None
    uvl = me.uv_layers.active.data
    remap = {}
    for tri in me.loop_triangles:
        if all(hid(i) for i in tri.vertices): continue
        ids = []
        for li in tri.loops:
            vi = me.loops[li].vertex_index
            uv = tuple(round(x, 5) for x in uvl[li].uv)
            key = (vi, uv)
            if key not in remap:
                remap[key] = p.add(BV[vi], BN[vi], BW[vi], (1, 1, 1), 0.0, 0.6, 0.0, 0.0)
                p.mr[remap[key]] = (0.0, 0.6, 0.0, 1.0)     # w = 1 marks the body surface
                p.uv = getattr(p, "uv", {}); p.uv[remap[key]] = uv
            ids.append(remap[key])
        p.tri(*ids)
    return p

def write_part(p, path_prefix, uv=False):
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
        if not top: wts[i][0] = 1.0; bon[i][0] = BI["pelvis"]
        if uv: u = p.uv[i]; uvs[i] = (u[0], 1.0 - u[1])
    idx = np.array(p.tris, dtype=np.int32).reshape(-1)
    blobs = [("pos", pos), ("nrm", nrm), ("uv", uvs), ("col", col), ("bones", bon), ("weights", wts), ("extra", ext), ("idx", idx)]
    return n, len(p.tris), blobs

def export():
    table, shape = bake()
    meta = {"bones": BONES, "clips": table, "anim_rows": shape[0], "anim_floats_per_row": shape[1], "kits": {},
            "ride_pelvis": ride_seat()}
    for far in (False, True):
        use_body(far)
        for base in KITS:
            kname = base + ("@far" if far else "")
            bp = body_part(base); kp = kit(base)
            shade([bp, kp])
            surfaces = []; offset = 0; chunks = []
            for sname, part, uv in (("body", bp, True), ("kit", kp, False)):
                n, t, blobs = write_part(part, None, uv)
                s = {"name": sname, "verts": n, "tris": t, "arrays": {}}
                for key, arr in blobs:
                    b = arr.tobytes(); s["arrays"][key] = [offset, len(b)]; offset += len(b); chunks.append(b)
                surfaces.append(s)
            with open(os.path.join(OUT, kname.replace("@", "_") + ".bin"), "wb") as f:
                f.write(gzip.compress(b"".join(chunks), 9, mtime=0))
            meta["kits"][kname] = {"file": kname.replace("@", "_") + ".bin", "surfaces": surfaces}
            print("kit", kname, [(s["name"], s["verts"], s["tris"]) for s in surfaces])
    with open(os.path.join(OUT, "humans.json"), "w") as f: json.dump(meta, f, indent=1)

# ------------------------------------------------------------------ crews of beasts and engines

CREW_KITS = ["crew_driver", "crew_jav", "crew_pike", "crew_crew"]

def crew_kit(name):
    k = Part()
    if name == "crew_driver":     # mahouts and charioteers: a tunic in the army's colour, bare-headed
        k.extend(tunic()); k.extend(skirt(KNEE + 0.16, TINT, 1.0, flare=0.08))
        k.extend(hair("Hair_SimpleParted", HAIR, HAIRP)); k.extend(hair("Hair_Beard", HAIR, BEARD))
    elif name == "crew_jav":      # the fighting man on a beast or in a car: helmet, linen corslet, javelins
        k.extend(tunic()); k.extend(cuirass(LINEN, 0.0, 0.85, 0.0, band=TINT)); k.extend(skirt(HIP - 0.15, TINT, 1.0, strips=True, flare=0.06))
        k.extend(helmet("attic", crest=TINT))
        k.extend(hair("Hair_Beard", HAIR, BEARD))
        k.extend(on_forearm(shield("pelte", TINT, 1.0), out=0.05))
        k.extend(carried(shaft(1.5, 0.01, 0.012, WOOD, head=True, head_len=0.14), "w_jav"))
        for j in (-1, 1):
            sp = shaft(1.5, 0.01, 0.012, WOOD, head=True, head_len=0.14)
            xf = Matrix.Rotation(math.radians(80 + 6 * j), 4, "X") @ Matrix.Translation((0.04 * j, 0, -0.75))
            k.extend(on_forearm(place(sp, xf, "lowerarm_l"), out=-0.02))
    elif name == "crew_pike":     # a tower man with a long spear
        k.extend(tunic()); k.extend(cuirass(LINEN, 0.0, 0.85, 0.0, band=TINT)); k.extend(skirt(HIP - 0.15, LINEN, 0.0, strips=True))
        k.extend(helmet("phrygian", crest=TINT))
        k.extend(on_forearm(shield("pelte", BRONZE, 0.0), out=0.06))
        k.extend(carried(shaft(3.4, 0.014, 0.019, WOOD, head=True, head_len=0.24, butt=True), "w_lance"))
    elif name == "crew_crew":     # the engineers who work a stone-thrower: work tunics, felt caps
        k.extend(tunic()); k.extend(skirt(KNEE + 0.16, LINEN, 0.0, flare=0.08))
        k.extend(helmet("pilos", col=LEATHER, metal=0.0))
        k.extend(hair("Hair_Beard", HAIR, BEARD))
    return k

CREW_CLIPS = [
    ("idle", "Idle_Shield_Loop", True, None, "rest"),
    ("idle_free", "Idle_Loop", True, None, "rest"),
    ("ready", "Idle_Shield_Loop", True, None, "level"),
    ("throw", "OverhandThrow", False, ("Idle_Shield_Loop", 0.3, "left"), "throw"),
    ("thrust", "Punch_Jab", False, ("Idle_Shield_Loop", 0.3, "left"), "level"),
    ("hit", "Hit_Chest", False, None, "rest"),
    ("die", "Death01", False, None, "rigid"),
    ("cheer", "Spell_Simple_Shoot", False, None, "rest"),
    # astride an elephant's neck or back
    ("ride", "Idle_Loop", True, ("ride",), "carry"),
    ("ride_strike", "Punch_Jab", False, ("ride",), "level"),
    ("ride_throw", "OverhandThrow", False, ("ride",), "throw"),
    ("ride_hit", "Hit_Chest", False, ("ride",), "carry"),
    ("ride_cheer", "Spell_Simple_Shoot", False, ("ride",), "carry"),
    ("ride_goad", "Sword_Regular_A", False, ("ride",), "carry"),
    # standing in a chariot: the driver's arms out to the reins, feet braced
    ("drive", "Driving_Loop", True, ("Idle_Loop", 0.0, "legs"), "hide"),
    ("drive_whip", "Sword_Regular_A", False, ("Idle_Loop", 0.0, "legs"), "hide"),
    ("brace", "Idle_Rail_Loop", True, None, "carry"),
    # working a stone-thrower
    ("crew_idle", "Idle_FoldArms_Loop", True, None, "hide"),
    ("push", "Push_Loop", True, None, "hide"),
    ("wind", "TreeChopping_Loop", True, ("Idle_Loop", 0.0, "legs"), "hide"),
    ("load", "Farm_Harvest", False, None, "hide"),
    ("release", "Interact", False, None, "hide"),
]

def export_crew():
    table, shape = bake(CREW_CLIPS, "crew_anim.bin")
    meta = {"bones": BONES, "clips": table, "anim": "crew_anim.bin", "anim_rows": shape[0], "anim_floats_per_row": shape[1],
            "kits": {}, "ride_pelvis": ride_seat()}
    for far in (False, True):
        use_body(far)
        for base in CREW_KITS:
            kname = base + ("@far" if far else "")
            bp = body_part(); kp = crew_kit(base)
            shade([bp, kp])
            surfaces = []; offset = 0; chunks = []
            for sname, part, uv in (("body", bp, True), ("kit", kp, False)):
                n, t, blobs = write_part(part, None, uv)
                s = {"name": sname, "verts": n, "tris": t, "arrays": {}}
                for key, arr in blobs:
                    b = arr.tobytes(); s["arrays"][key] = [offset, len(b)]; offset += len(b); chunks.append(b)
                surfaces.append(s)
            with open(os.path.join(OUT, kname.replace("@", "_") + ".bin"), "wb") as f:
                f.write(gzip.compress(b"".join(chunks), 9, mtime=0))
            meta["kits"][kname] = {"file": kname.replace("@", "_") + ".bin", "surfaces": surfaces}
            print("kit", kname, [(s["name"], s["verts"], s["tris"]) for s in surfaces])
    with open(os.path.join(OUT, "crew.json"), "w") as f: json.dump(meta, f, indent=1)
    print("crew done")

if CREW:
    export_crew()
    sys.exit(0)

export()

# textures for the body, downsized for the crowd
from PIL import Image
T = os.path.join(UBC, "Textures")
for src, dst, mode in [("T_Superhero_Male_Ligh.png", "body_light.jpg", "RGB"), ("T_Superhero_Male_Dark.png", "body_dark.jpg", "RGB"),
                       ("Normals Unity - Godot/T_Superhero_Male_Normal.png", "body_normal.png", "RGB"), ("T_Superhero_Male_Roughness.png", "body_rough.jpg", "L")]:
    im = Image.open(os.path.join(T, src)).convert(mode).resize((1024, 1024), Image.LANCZOS)
    im.save(os.path.join(OUT, dst), quality=90) if dst.endswith(".jpg") else im.save(os.path.join(OUT, dst))
print("done")
