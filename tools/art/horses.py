"""Build the horses for Spear-Won's crowd renderer.

Run with Blender's Python module (bpy), headless:
    python tools/art/horses.py [out-dir]            (default game/assets/horses)
    python tools/art/horses.py <out-dir> --preview <dir>   also render Cycles stills and gait strips

Nothing is downloaded: the horse is modelled, rigged and animated here.

Model: the body is a signed distance field (ellipsoids and tapered capsules blended with a smooth
minimum, laid out on a horse's real landmarks), meshed with surface nets, smoothed and decimated
to a crowd budget. Rig: a quadruped skeleton (spine, neck, head, ears, tail, four legs down to the
hooves), weighted by Blender's bone heat. Animation: procedural, with two-bone leg IK on planted
hooves and real footfall orders (walk LH LF RH RF, trot in diagonal pairs, transverse gallop).

Outputs, read by game/view/crowd/crowd.gd exactly like the soldiers (humans.py):
    horses.json   bones, animation clips, and one entry per kit with its mesh surface
    anim.bin      float32 rows: for every baked frame, a 3x4 skinning matrix per bone (Godot axes)
    <kit>.bin     float32 vertex streams and int32 indices
    saddle.json   per clip and frame, where a rider's pelvis sits (3x4 row-major, Godot axes)

Coat: vertices with CUSTOM2.z = 4 are coat. Their CUSTOM3 is not a colour but (shade, dark points,
white face marking); soldier.gdshader picks bay, dark bay, chestnut, grey or black by the seed.
"""
import sys, os, json, math, time
import numpy as np

ARGS = [a for a in sys.argv[1:]]
PREVIEW = None
if "--preview" in ARGS:
    i = ARGS.index("--preview"); PREVIEW = ARGS[i + 1]; del ARGS[i:i + 2]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ARGS[0] if ARGS else os.path.join(ROOT, "game/assets/horses")
os.makedirs(OUT, exist_ok=True)

import bpy, bmesh
from mathutils import Vector, Matrix, Quaternion

# Blender (z up, horse facing -y) to Godot (y up, horse facing -z): (x, y, z) -> (-x, z, y)
C3 = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
C4 = C3.to_4x4()
C4i = C4.inverted()

def P(f, u, l=0.0):
    """A point given as (forward, up, toward the horse's left) in metres. Blender: left is +x, forward -y."""
    return np.array([l, -f, u], dtype=np.float64)

def V(f, u, l=0.0): return Vector(P(f, u, l))

# ------------------------------------------------------------------ landmarks (rest pose, left side)
# A horse of about 14 hands (1.42 m at the withers), deep in the chest, short in the back, with a
# strong arched neck: the Thessalian and Nisaean type on the Parthenon frieze and the Alexander Mosaic.

WITHERS = 1.42
FX, HX = 0.165, 0.15            # lateral offset of the front and hind legs
# front leg: scapula pivot, shoulder joint, elbow, knee (carpus), fetlock, coronet, ground
F_SCAP = (0.37, 1.31); F_SHO = (0.70, 1.03); F_ELB = (0.56, 0.82); F_KNEE = (0.575, 0.45)
F_FET = (0.577, 0.155); F_COR = (0.636, 0.066); F_GND = (0.662, 0.0); F_TOE = (0.718, 0.0)
# hind leg: hip joint, stifle, hock, fetlock, coronet, ground
H_HIP = (-0.58, 1.10); H_STF = (-0.46, 0.82); H_HOCK = (-0.612, 0.51)
H_FET = (-0.598, 0.155); H_COR = (-0.552, 0.066); H_GND = (-0.53, 0.0); H_TOE = (-0.478, 0.0)
TAIL = [(-0.75, 1.31), (-0.83, 1.17), (-0.86, 1.00), (-0.87, 0.82), (-0.87, 0.60)]
POLL = (0.97, 1.69)
HEAD_PITCH = math.radians(48)  # head axis below horizontal
TAIL0 = (-0.75, 1.31)
SADDLE = (0.24, 1.385)          # where the rider sits, on the back just behind the withers

# ------------------------------------------------------------------ signed distance primitives

def ellipsoid(c, r, R=None):
    """Approximate distance to an ellipsoid centred at c with radii r (in its frame R, columns = axes)."""
    r = np.asarray(r, dtype=np.float64)
    def f(p):
        q = p - c
        if R is not None: q = q @ R          # into the ellipsoid frame
        k0 = np.linalg.norm(q / r, axis=-1)
        k1 = np.linalg.norm(q / (r * r), axis=-1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    ext = float(r.max())
    return f, (c - ext, c + ext)

def rcone(a, b, r1, r2, squash=None):
    """Distance to a capsule from a (radius r1) to b (radius r2). squash = (axis, factor) flattens it."""
    a = np.asarray(a, np.float64); b = np.asarray(b, np.float64)
    ba = b - a; L = np.linalg.norm(ba); d = ba / L
    rr = r1 - r2
    def f(p):
        q = p - a
        if squash is not None:
            ax, s = squash
            ax = np.asarray(ax, np.float64); ax = ax / np.linalg.norm(ax)
            t = q @ ax
            q = q + np.outer(t, ax) * (1.0 / s - 1.0)
        # IQ's round cone
        y = q @ d
        x = np.linalg.norm(q - np.outer(y, d), axis=-1)
        c = rr / L; s2 = math.sqrt(max(1 - c * c, 1e-9))
        k = -x * c + y * s2
        out = np.where(k < 0, np.sqrt(x * x + y * y) - r1,
              np.where(k > L * s2, np.sqrt(x * x + (y - L) ** 2) - r2, x * s2 + y * c - r1))
        if squash is not None: out = out * squash[1]
        return out
    lo = np.minimum(a - r1, b - r2); hi = np.maximum(a + r1, b + r2)
    return f, (lo, hi)

def frame(fwd_axis, up_hint=(0, 0, 1)):
    """Rotation whose columns are (x, y, z) with y along fwd_axis (for ellipsoids laid along a direction)."""
    y = np.asarray(fwd_axis, np.float64); y = y / np.linalg.norm(y)
    z = np.asarray(up_hint, np.float64); x = np.cross(y, z); x /= np.linalg.norm(x)
    z = np.cross(x, y)
    return np.stack([x, y, z], axis=1)

def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25

# ------------------------------------------------------------------ the horse as a list of primitives

PRIMS = []   # (fn, bbox, k, label)
def add(prim, k, label):
    PRIMS.append((prim[0], prim[1], k, label))

HS = 1.07   # head scale

def head_pt(s, v, x=0.0):
    """A point in the head frame: s along the head from the poll to the muzzle, v toward the forehead."""
    s, v, x = s * HS, v * HS, x * HS
    a = np.array([0.0, -math.cos(HEAD_PITCH), -math.sin(HEAD_PITCH)])
    n = np.array([0.0, -math.sin(HEAD_PITCH), math.cos(HEAD_PITCH)])
    return P(*POLL) + a * s + n * v + np.array([x, 0, 0])

HEAD_AX = np.array([0.0, -math.cos(HEAD_PITCH), -math.sin(HEAD_PITCH)])
HEAD_UP = np.array([0.0, -math.sin(HEAD_PITCH), math.cos(HEAD_PITCH)])

def ear_base(s):
    base = head_pt(-0.005, 0.075, 0.05 * s)
    tip_dir = HEAD_UP * 0.85 - HEAD_AX * 0.35 + np.array([0.28 * s, 0, 0])
    return base, tip_dir / np.linalg.norm(tip_dir)

def bezier(p0, p1, p2, t):
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2

def catmull(pts, sub):
    """Resample a list of station tuples with Catmull-Rom (every field interpolated alike)."""
    pts = [np.asarray(q, np.float64) for q in pts]
    out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(i + 2, len(pts) - 1)]
        for j in range(sub):
            t = j / sub
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out

def loft(stations, up_hint=(0, 0, 1), sub=3):
    """A tube along a line of stations (centre point, half-depth b, half-width a, egg e), with an
    elliptical section: a across the horse, b in the side plane at right angles to the line.
    e < 0 narrows the section toward its upper side (the withers, the spine)."""
    st = catmull([np.concatenate([c, [b, a, e]]) for c, b, a, e in stations], sub)
    C = np.array([q[:3] for q in st]); B = np.array([q[3] for q in st]); A = np.array([q[4] for q in st]); E = np.array([q[5] for q in st])
    up = np.asarray(up_hint, np.float64)
    def f(p):
        best = np.full(len(p), 1.0)
        for i in range(len(C) - 1):
            d = C[i + 1] - C[i]; L = np.linalg.norm(d); d = d / L
            X = np.array([1.0, 0, 0]); X = X - d * (X @ d); X /= np.linalg.norm(X)
            n = np.cross(d, X)
            if n @ up < 0: n = -n
            ext = max(A[i], A[i + 1], B[i], B[i + 1]) * 1.4 + 0.05
            lo = np.minimum(C[i], C[i + 1]) - ext; hi = np.maximum(C[i], C[i + 1]) + ext
            sel = np.nonzero(((p > lo) & (p < hi)).all(1))[0]
            if len(sel) == 0: continue
            q = p[sel] - C[i]
            t = np.clip((q @ d) / L, 0.0, 1.0)
            r = q - np.outer(t * L, d)
            a = A[i] + (A[i + 1] - A[i]) * t; b = B[i] + (B[i + 1] - B[i]) * t; e = E[i] + (E[i + 1] - E[i]) * t
            along = r @ d
            lat = r @ X; sag = r @ n
            ae = a * (1.0 + e * np.clip(sag / b, -1, 1))
            m = np.minimum(ae, b)
            k = np.sqrt((lat / ae) ** 2 + (sag / b) ** 2 + (along / m) ** 2)
            best[sel] = smin(best[sel], (k - 1.0) * m, 0.012)
        return best
    ext = max(A.max(), B.max())
    return f, (C.min(0) - ext, C.max(0) + ext)

def build_prims():
    PRIMS.clear()
    # trunk: side profile (top and bottom lines) and width, from the point of buttock to the breast
    T = [(-0.86, 1.22, 1.04, 0.07, 0.0), (-0.80, 1.29, 0.97, 0.16, 0.0), (-0.70, 1.36, 0.93, 0.205, -0.05),
         (-0.55, 1.405, 0.91, 0.232, -0.12), (-0.40, 1.41, 0.88, 0.24, -0.15), (-0.22, 1.39, 0.83, 0.255, -0.2),
         (0.00, 1.37, 0.785, 0.27, -0.22), (0.18, 1.365, 0.765, 0.265, -0.26), (0.33, 1.395, 0.765, 0.245, -0.32),
         (0.45, 1.425, 0.785, 0.21, -0.4), (0.57, 1.37, 0.83, 0.19, -0.25), (0.69, 1.24, 0.89, 0.165, -0.05),
         (0.77, 1.12, 0.95, 0.12, 0.0), (0.80, 1.06, 0.99, 0.06, 0.0)]
    add(loft([(P(f, (t + b) / 2), (t - b) / 2, w, e) for f, t, b, w, e in T]), 0.0, "body")
    for s in (1, -1):
        sc = np.array(P(*F_SHO)) - np.array(P(*F_SCAP))
        add(ellipsoid(P(0.535, 1.14, 0.165 * s), (0.07, 0.26, 0.12), frame(sc)), 0.08, "body")          # shoulder
        add(ellipsoid(P(0.615, 0.90, 0.15 * s), (0.08, 0.13, 0.14)), 0.08, "body")                     # triceps
        add(ellipsoid(P(-0.50, 1.19, 0.13 * s), (0.09, 0.22, 0.14), frame(P(1, -0.25) - P(0, 0))), 0.1, "body")   # croup muscle
    # neck, a deep, narrow arch from the chest to the poll
    N = [(0.50, 1.18, 0.25, 0.175), (0.60, 1.30, 0.235, 0.16), (0.71, 1.41, 0.205, 0.13), (0.81, 1.51, 0.17, 0.105),
         (0.89, 1.59, 0.14, 0.09), (0.95, 1.66, 0.105, 0.072), (0.99, 1.71, 0.09, 0.066)]
    add(loft([(P(f, u), b * 1.04, a * 1.1, 0.0) for f, u, b, a in N], up_hint=(0, 1, 1)), 0.09, "neck")
    c0, c1, c2 = P(0.43, 1.40), P(0.76, 1.60), P(0.96, 1.775)
    for i in range(6):          # the crest
        t = i / 5
        add(ellipsoid(bezier(c0, c1, c2, t) - np.array([0, 0, 0.03]), (0.05 - 0.02 * t, 0.09, 0.05)), 0.06, "neck")
    # the hogged mane of Greek horses: a short upright brush along the crest
    for i in range(12):
        t = 0.1 + 0.9 * i / 11
        c = bezier(c0, c1, c2, t) + np.array([0, 0.0, 0.03])
        tan = 2 * (1 - t) * (c1 - c0) + 2 * t * (c2 - c1)
        add(ellipsoid(c + np.array([0, 0, 0.01]), (0.022, 0.055, 0.06), frame(tan)), 0.012, "mane")
    # head: a loft from the poll to the muzzle (centre offset v toward the forehead, half-depth, half-width)
    H = [(-0.02, -0.01, 0.095, 0.08), (0.07, -0.03, 0.125, 0.095), (0.15, -0.045, 0.14, 0.10), (0.23, -0.03, 0.115, 0.088),
         (0.33, -0.022, 0.085, 0.074), (0.43, -0.025, 0.074, 0.066), (0.51, -0.035, 0.077, 0.066), (0.575, -0.04, 0.05, 0.045)]
    add(loft([(head_pt(s_, v), b * HS, a * HS, 0.0) for s_, v, b, a in H], up_hint=tuple(HEAD_UP)), 0.06, "head")
    for s in (1, -1):
        add(ellipsoid(head_pt(0.16, -0.08, 0.045 * s), (0.07, 0.12, 0.105), frame(HEAD_AX, HEAD_UP)), 0.04, "head")   # jowls
        add(ellipsoid(head_pt(0.535, -0.02, 0.036 * s), (0.027, 0.03, 0.027)), 0.012, "muzzle")          # nostrils
        add(ellipsoid(head_pt(0.17, 0.045, 0.07 * s), (0.03, 0.04, 0.022)), 0.02, "head")                # brow
        add(ellipsoid(head_pt(0.185, 0.02, 0.081 * s), (0.02, 0.026, 0.019)), 0.006, "eye")
        base, tip_dir = ear_base(s)
        add(ellipsoid(base + tip_dir * 0.08, (0.03, 0.09, 0.016), frame(tip_dir, (0, -1, 0.2))), 0.015, "ear")
    add(ellipsoid(head_pt(0.50, -0.10), (0.048, 0.05, 0.03), frame(HEAD_AX, HEAD_UP)), 0.02, "muzzle")      # chin
    add(ellipsoid(head_pt(0.03, 0.10), (0.03, 0.05, 0.03)), 0.015, "mane")      # forelock tuft
    # tail dock
    add(rcone(P(*TAIL0), P(-0.85, 1.12), 0.06, 0.036), 0.06, "tail")
    # legs: lofts down the side profile (centre forward, height, half-depth fore and aft, half-width, x)
    for s in (1, -1):
        FL = [(0.58, 0.90, 0.10, 0.085), (0.575, 0.77, 0.085, 0.07), (0.572, 0.64, 0.066, 0.056), (0.575, 0.53, 0.048, 0.044),
              (0.577, 0.46, 0.047, 0.047), (0.577, 0.415, 0.044, 0.041), (0.572, 0.37, 0.043, 0.032), (0.572, 0.25, 0.041, 0.03),
              (0.572, 0.19, 0.046, 0.035), (0.576, 0.152, 0.052, 0.04), (0.598, 0.115, 0.038, 0.035), (0.628, 0.075, 0.038, 0.037)]
        add(loft([(P(f, u, FX * s), b * 1.07, a * 1.14, 0.0) for f, u, b, a in FL], up_hint=(0, -1, 0)), 0.06, "fleg")
        add(rcone(P(0.640, 0.064, FX * s), P(0.664, 0.022, FX * s), 0.043, 0.057), 0.01, "hoof")
        HL = [(-0.62, 1.06, 0.19, 0.12, 0.12), (-0.615, 0.93, 0.205, 0.118, 0.125), (-0.61, 0.81, 0.19, 0.108, 0.13),
              (-0.61, 0.70, 0.145, 0.088, 0.135), (-0.612, 0.61, 0.09, 0.064, 0.14), (-0.615, 0.53, 0.055, 0.047, 0.145),
              (-0.612, 0.46, 0.046, 0.04, 0.148), (-0.608, 0.40, 0.042, 0.032, 0.15), (-0.603, 0.25, 0.04, 0.03, 0.15),
              (-0.600, 0.19, 0.045, 0.035, 0.15), (-0.598, 0.152, 0.05, 0.039, 0.15), (-0.582, 0.115, 0.037, 0.034, 0.15),
              (-0.556, 0.074, 0.037, 0.036, 0.15)]
        add(loft([(P(f, u, x * s), b * 1.06, a * 1.12, 0.0) for f, u, b, a, x in HL], up_hint=(0, -1, 0)), 0.07, "hleg")
        add(rcone(P(-0.66, 0.575, 0.145 * s), P(-0.63, 0.50, 0.145 * s), 0.026, 0.03), 0.025, "hleg")   # point of hock
        add(rcone(P(-0.548, 0.062, HX * s), P(-0.530, 0.021, HX * s), 0.041, 0.054), 0.01, "hoof")

LABELS = ["body", "neck", "mane", "head", "muzzle", "eye", "ear", "tail", "fleg", "hleg", "hoof"]

def sdf_grid(step):
    lo = np.array([-0.40, -1.48, -0.02]); hi = np.array([0.40, 1.02, 1.95])
    n = np.ceil((hi - lo) / step).astype(int) + 1
    xs = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    F = np.full(n, 1.0, dtype=np.float32)
    first = True
    for fn, (blo, bhi), k, lab in PRIMS:
        m = k + 0.02
        i0 = np.maximum(np.floor((blo - m - lo) / step).astype(int), 0)
        i1 = np.minimum(np.ceil((bhi + m - lo) / step).astype(int) + 1, n)
        sub = np.stack(np.meshgrid(xs[0][i0[0]:i1[0]], xs[1][i0[1]:i1[1]], xs[2][i0[2]:i1[2]], indexing="ij"), -1)
        d = fn(sub.reshape(-1, 3)).reshape(sub.shape[:3])
        blk = F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]]
        F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = smin(blk.astype(np.float64), d, k)
    # hooves stand on the ground: cut everything flat at z = 0
    z = xs[2][None, None, :]
    F = np.maximum(F, (-z).astype(np.float32))
    return F, lo, step

def labels_at(pts):
    """Which primitive each point is closest to (by raw distance), as an index into LABELS."""
    best = np.full(len(pts), 1e9); lab = np.zeros(len(pts), int)
    for fn, _, k, l in PRIMS:
        d = fn(pts)
        m = d < best; best[m] = d[m]; lab[m] = LABELS.index(l)
    return lab

def surface_nets(F, lo, step):
    """Mesh the zero level of a grid with naive surface nets: a vertex per cell that the surface
    crosses (the mean of its edge crossings) and a quad per crossed grid edge."""
    inside = F < 0
    nx, ny, nz = F.shape
    cell_idx = -np.ones((nx - 1, ny - 1, nz - 1), dtype=np.int64)
    acc = {}
    sums = None
    # crossings per axis
    pts_list = []; cells_list = []
    quads = []
    corners = np.zeros((nx - 1, ny - 1, nz - 1), dtype=np.uint8)
    for ax in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[ax] = slice(0, -1); b[ax] = slice(1, None)
        Fa = F[tuple(a)]; Fb = F[tuple(b)]
        cross = (Fa < 0) != (Fb < 0)
        idx = np.argwhere(cross)
        fa = Fa[cross]; fb = Fb[cross]
        t = fa / (fa - fb)
        p = lo + idx * step
        p[:, ax] += t * step
        # the four cells around this edge
        others = [i for i in range(3) if i != ax]
        for d0 in (0, -1):
            for d1 in (0, -1):
                c = idx.copy(); c[:, others[0]] += d0; c[:, others[1]] += d1
                ok = (c >= 0).all(1) & (c[:, 0] < nx - 1) & (c[:, 1] < ny - 1) & (c[:, 2] < nz - 1)
                pts_list.append(p[ok]); cells_list.append(c[ok])
        quads.append((ax, idx, Fa[cross] < 0))
    allp = np.concatenate(pts_list); allc = np.concatenate(cells_list)
    flat = np.ravel_multi_index(allc.T, cell_idx.shape)
    uniq, inv = np.unique(flat, return_inverse=True)
    vsum = np.zeros((len(uniq), 3)); cnt = np.zeros(len(uniq))
    np.add.at(vsum, inv, allp); np.add.at(cnt, inv, 1)
    verts = vsum / cnt[:, None]
    lookup = dict()
    faces = []
    for ax, idx, neg in quads:
        others = [i for i in range(3) if i != ax]
        cs = []
        for d0, d1 in ((0, 0), (-1, 0), (-1, -1), (0, -1)):
            c = idx.copy(); c[:, others[0]] += d0; c[:, others[1]] += d1
            cs.append(c)
        ok = np.ones(len(idx), bool)
        for c in cs: ok &= (c >= 0).all(1) & (c[:, 0] < nx - 1) & (c[:, 1] < ny - 1) & (c[:, 2] < nz - 1)
        q = np.stack([np.searchsorted(uniq, np.ravel_multi_index(c[ok].T, cell_idx.shape)) for c in cs], 1)
        flip = neg[ok]
        # orientation: outward normal points from inside (negative) to outside
        if ax != 1: flip = ~flip
        q[flip] = q[flip][:, ::-1]
        faces.append(q)
    return verts, np.concatenate(faces)

def sdf_at(p):
    """The horse's distance field at points p (N, 3), without a grid."""
    d = np.full(len(p), 1.0)
    for fn, (blo, bhi), k, lab in PRIMS:
        d = smin(d, fn(p), k)
    return np.maximum(d, -p[:, 2])

def sdf_normals(pts, e=2e-3):
    """Smooth normals from the distance field itself, truer than the decimated mesh's."""
    g = np.stack([sdf_at(pts + d) - sdf_at(pts - d) for d in np.eye(3) * e], 1)
    return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-12)

def surface_point(origin, direction, far=0.6):
    """Where a ray from inside the body (origin) leaves it, by bisection on the distance field."""
    o = np.asarray(origin, np.float64); dv = np.asarray(direction, np.float64); dv = dv / np.linalg.norm(dv)
    lo, hi = 0.0, far
    for _ in range(30):
        m = (lo + hi) / 2
        if sdf_at((o + dv * m)[None])[0] < 0: lo = m
        else: hi = m
    return o + dv * lo

# ------------------------------------------------------------------ the mesh: grid, surface nets, decimation

def make_body_mesh(step, target_tris):
    t0 = time.time()
    F, lo, st = sdf_grid(step)
    v, f = surface_nets(F, lo, st)
    print("surface nets", len(v), "verts", len(f), "quads", round(time.time() - t0, 1), "s")
    me = bpy.data.meshes.new("horse"); me.from_pydata(v.tolist(), [], f.tolist()); me.update()
    o = bpy.data.objects.new("horse", me); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    # detail weights: keep more of the head, ears, eyes and lower legs when decimating
    lab = labels_at(v)
    g = o.vertex_groups.new(name="detail")
    keep = {"head": 0.6, "muzzle": 0.8, "eye": 1.0, "ear": 1.0, "hoof": 0.4, "mane": 0.8, "fleg": 0.3, "hleg": 0.3, "tail": 0.3}
    for name, w in keep.items():
        ids = np.nonzero(lab == LABELS.index(name))[0].tolist()
        if ids: g.add(ids, w, "REPLACE")
    sm = o.modifiers.new("smooth", "SMOOTH"); sm.factor = 0.5; sm.iterations = 4
    bpy.ops.object.modifier_apply(modifier="smooth")
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    dec = o.modifiers.new("dec", "DECIMATE"); dec.ratio = target_tris / tris
    dec.vertex_group = "detail"; dec.invert_vertex_group = True; dec.vertex_group_factor = 2.0; dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    print("decimated to", len(me.polygons), "tris", len(me.vertices), "verts", round(time.time() - t0, 1), "s")
    return o

# ------------------------------------------------------------------ skeleton

BONES = []        # names, in order
BDEF = {}         # name -> (parent, head, tail, deform)

def bone(name, parent, h, t, deform=True):
    BONES.append(name); BDEF[name] = (parent, Vector(h), Vector(t), deform)

def build_skeleton():
    BONES.clear(); BDEF.clear()
    bone("root", None, V(0, 0), V(0.3, 0), False)
    bone("body", "root", V(0, 1.1), V(0.25, 1.1), False)
    bone("pelvis", "body", V(-0.12, 1.22), V(-0.62, 1.18))
    bone("spine1", "body", V(-0.12, 1.22), V(0.18, 1.22))
    bone("spine2", "spine1", V(0.18, 1.22), V(0.42, 1.24))
    bone("chest", "spine2", V(0.42, 1.24), V(0.62, 1.20))
    bone("neck1", "chest", V(0.56, 1.24), V(0.72, 1.42))
    bone("neck2", "neck1", V(0.72, 1.42), V(0.86, 1.56))
    bone("neck3", "neck2", V(0.86, 1.56), V(*POLL))
    bone("head", "neck3", V(*POLL), Vector(head_pt(0.56, -0.03)))
    for s, sd in ((1, "l"), (-1, "r")):
        b, d = ear_base(s)
        bone("ear_" + sd, "head", Vector(b), Vector(b + d * 0.16))
    for i in range(4):
        bone("tail%d" % (i + 1), "pelvis" if i == 0 else "tail%d" % i, V(*TAIL[i]), V(*TAIL[i + 1]))
    for s, sd in ((1, "l"), (-1, "r")):
        x = FX * s
        bone("scap_" + sd, "chest", V(*F_SCAP, 0.12 * s), V(*F_SHO, x))
        bone("arm_" + sd, "scap_" + sd, V(*F_SHO, x), V(*F_ELB, x))
        bone("fore_" + sd, "arm_" + sd, V(*F_ELB, x), V(*F_KNEE, x))
        bone("cannon_" + sd, "fore_" + sd, V(*F_KNEE, x), V(*F_FET, x))
        bone("pastern_" + sd, "cannon_" + sd, V(*F_FET, x), V(*F_COR, x))
        bone("hoof_" + sd, "pastern_" + sd, V(*F_COR, x), V(*F_GND, x))
        x = HX * s
        bone("thigh_" + sd, "pelvis", V(*H_HIP, x), V(*H_STF, x))
        bone("gaskin_" + sd, "thigh_" + sd, V(*H_STF, x), V(*H_HOCK, x))
        bone("hcannon_" + sd, "gaskin_" + sd, V(*H_HOCK, x), V(*H_FET, x))
        bone("hpastern_" + sd, "hcannon_" + sd, V(*H_FET, x), V(*H_COR, x))
        bone("hhoof_" + sd, "hpastern_" + sd, V(*H_COR, x), V(*H_GND, x))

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
    """Blender's bone heat weights (scaled up 10x while solving, which it needs at this size)."""
    for o in (mesh_obj, arm_obj): o.scale = (10, 10, 10)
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

# ------------------------------------------------------------------ parts (the soldiers' format)

class Part:
    """Geometry in rest space with per-vertex bone weights and material values (as in humans.py)."""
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

def orient(p):
    """Wind every triangle to agree with its vertex normals: the crowd shader draws both sides and
    flips the normal of back faces, so a face wound against its normals would render dark."""
    out = []
    for a, b, c in p.tris:
        g = (p.v[b] - p.v[a]).cross(p.v[c] - p.v[a])
        out.append((a, b, c) if g.dot(p.n[a] + p.n[b] + p.n[c]) >= 0 else (a, c, b))
    p.tris = out
    return p

COAT = 4.0                     # CUSTOM2.z: coat, coloured by the shader from the seed
HORN = (0.075, 0.062, 0.05); EYE = (0.025, 0.018, 0.014)
LEATHER = (0.30, 0.18, 0.10); DARK_LEATHER = (0.16, 0.10, 0.06); BRONZE = (0.62, 0.42, 0.2)
LINEN = (0.86, 0.82, 0.72); GOLD = (0.85, 0.65, 0.28); ROPE = (0.52, 0.44, 0.30)
TINT = (0.85, 0.85, 0.85)      # painted: the game tints these by army (mask 1)

def smoothstep(e0, e1, x):
    t = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
    return t * t * (3 - 2 * t)

def body_part(o, weights):
    """The horse's own surface: coat everywhere except eyes and hooves."""
    me = o.data
    me.calc_loop_triangles()
    vs = np.array([v.co[:] for v in me.vertices])
    lab = labels_at(vs)
    NRM = sdf_normals(vs)
    p = Part()
    poll = P(*POLL)
    for i, v in enumerate(me.vertices):
        L = LABELS[lab[i]]
        f, u, x = -v.co.y, v.co.z, v.co.x
        n = Vector(NRM[i])
        if L == "hoof":
            p.add(v.co, n, weights[i], HORN, 0.0, 0.55); continue
        shade, pts, blaze = 1.0, 0.0, 0.0
        # dark points: lower legs below the knee and hock, mane, forelock, tail, ear rims
        if L in ("fleg", "hleg") or (u < 0.62 and L != "body"):
            knee = 0.50 if f > 0 else 0.56
            pts = smoothstep(knee, knee - 0.12, u)
        if L in ("mane", "tail"): pts = 1.0; shade = 0.9
        if L == "ear":
            b, d = ear_base(1 if x > 0 else -1)
            pts = smoothstep(0.08, 0.16, float(np.dot(np.array(v.co) - b, d)))
        # a slightly darker top line and a lighter belly and flank
        if L in ("body", "neck"):
            shade = 1.0 - 0.07 * smoothstep(0.15, 0.25, abs(x) < 0.08 and u > 1.3 and 1.0 or 0.0) + 0.06 * smoothstep(0.95, 0.8, u)
        if L in ("head", "muzzle"):
            rel = np.array(v.co) - poll
            s_ = float(rel @ HEAD_AX) / HS; vv = float(rel @ HEAD_UP) / HS
            # a soft dark muzzle
            shade = 1.0 - 0.45 * smoothstep(0.40, 0.52, s_); pts = 0.35 * smoothstep(0.42, 0.55, s_)
            # where a blaze or star would run: the front of the face, on the midline
            if vv > -0.01: blaze = smoothstep(0.045, 0.02, abs(x)) * smoothstep(0.05, 0.12, s_) * smoothstep(0.56, 0.5, s_)
        p.add(v.co, n, weights[i], (shade, pts, blaze), 0.0, 0.5, COAT)
    # a triangle takes the material of most of its corners; where materials meet, the corner is
    # duplicated, so coat values never blend into horn or eye across a triangle
    q = Part(); copies = {}
    cls = [round(m[2]) + (10 if c[:3] == EYE else 0) for m, c in zip(p.mr, p.col)]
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

def eyes():
    """Dark, glossy eyes: small half-sunk spheres on the sides of the head, under the brow."""
    p = Part()
    for sd in (1, -1):
        c0 = head_pt(0.185, 0.02, 0.0)
        surf = surface_point(c0, np.array([sd * 1.0, 0.0, 0.0]))
        ctr = Vector(surf - np.array([sd * 0.007, 0, 0]))
        rings, segs = 5, 8
        ids = []
        for j in range(rings + 1):
            th = math.pi * j / rings
            row = []
            for k in range(segs):
                ph = 2 * math.pi * k / segs
                d = Vector((math.cos(th) * sd, math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph)))
                q = ctr + Vector((d.x * 0.017, d.y * 0.024, d.z * 0.018))
                row.append(p.add(q, d, {"head": 1.0}, EYE, 0.0, 0.12))
            ids.append(row)
        for j in range(rings):
            for k in range(segs):
                a, b, c, d = ids[j][k], ids[j][(k + 1) % segs], ids[j + 1][k], ids[j + 1][(k + 1) % segs]
                p.tri(a, c, d); p.tri(a, d, b)
    return p

def nearest_weights(pts, vs, weights):
    out = []
    for q in pts:
        d = np.einsum("ij,ij->i", vs - q, vs - q)
        idx = np.argsort(d)[:3]
        acc = {}
        tot = 0.0
        for j in idx:
            w = 1.0 / (math.sqrt(d[j]) + 0.01); tot += w
            for b, x in weights[j].items(): acc[b] = acc.get(b, 0.0) + x * w
        out.append({b: x / tot for b, x in acc.items()})
    return out

def ribbon(loop, normals, width, axis, col, rough=0.8, metal=0.0, mask=0.0, closed=True, part=0.0):
    """A strap: a band of `width` along a loop of points lying on the surface, across `axis`."""
    p = Part(); n = len(loop)
    ids = []
    for i in range(n):
        ax = axis[i] if isinstance(axis, list) else axis
        a = p.add(loop[i] - ax * width / 2, normals[i], {}, col, metal, rough, part, mask)
        b = p.add(loop[i] + ax * width / 2, normals[i], {}, col, metal, rough, part, mask)
        ids.append((a, b))
    for i in range(n if closed else n - 1):
        a, b = ids[i]; c, d = ids[(i + 1) % n]
        p.tri(a, c, d); p.tri(a, d, b)
    return p

def section_loop(center, normal, ref, n, offset, arc=(0, 2 * math.pi)):
    """Points where the plane through center (with normal) cuts the body surface, pushed out by offset."""
    c = np.asarray(center, np.float64); nn = np.asarray(normal, np.float64); nn /= np.linalg.norm(nn)
    r = np.asarray(ref, np.float64); r = r - nn * (r @ nn); r /= np.linalg.norm(r)
    q = np.cross(nn, r)
    pts = []; nrm = []
    for i in range(n):
        a = arc[0] + (arc[1] - arc[0]) * i / (n - 1 if arc[1] - arc[0] < 2 * math.pi - 1e-6 else n)
        d = r * math.cos(a) + q * math.sin(a)
        s = surface_point(c, d)
        g = np.array([sdf_at((s + e * 1e-3)[None])[0] - sdf_at((s - e * 1e-3)[None])[0] for e in np.eye(3)])
        g /= np.linalg.norm(g) + 1e-9
        pts.append(Vector(s + g * offset)); nrm.append(Vector(g))
    return pts, nrm

def tube(path, radius, sides, w_list, col, rough=0.8, metal=0.0, part=0.0, mask=0.0, closed=False):
    p = Part(); rings = []
    n = len(path)
    for i in range(n):
        a = path[(i + 1) % n] - path[i - 1] if closed else path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
        a = a.normalized()
        up = Vector((0, 0, 1)) if abs(a.z) < 0.9 else Vector((0, 1, 0))
        x = a.cross(up).normalized(); y = x.cross(a)
        r = radius[i] if isinstance(radius, list) else radius
        ring = []
        for k in range(sides):
            t = 2 * math.pi * k / sides
            d = x * math.cos(t) + y * math.sin(t)
            ring.append(p.add(path[i] + d * r, d, w_list[i], col, metal, rough, part, mask))
        rings.append(ring)
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            a, b, c, d = r0[k], r0[(k + 1) % sides], r1[k], r1[(k + 1) % sides]
            p.tri(a, b, d); p.tri(a, d, c)
    return p

def tail_hair(sides=8, m=12):
    """The long tail: a flattened, flaring tube of hair hung from the dock down the tail bones."""
    pts = [Vector(P(*TAIL[0])) + Vector((0, 0.02, -0.02))]
    for i in range(1, 5): pts.append(Vector(P(*TAIL[i])) + Vector((0, 0.06 * i / 4, 0)))
    # resample along the chain
    path = []; wl = []; rad = []
    for j in range(m + 1):
        t = j / m * 4.0
        i = min(int(t), 3); a = t - i
        q = pts[i].lerp(pts[i + 1], a)
        path.append(q)
        b0 = "tail%d" % (i + 1); b1 = "tail%d" % min(i + 2, 4)
        w = {b0: 1 - a * 0.5}
        if b1 != b0: w[b1] = a * 0.5
        if i == 0 and a < 0.3: w = {"tail1": 0.7, "pelvis": 0.3}
        wl.append(w)
        u = j / m
        rad.append((0.035 + 0.08 * math.sin(math.pi * (0.12 + 0.72 * u))) * (0.35 if j == m else 1.0))
    p = tube(path, rad, sides, wl, (0.9, 1.0, 0.0), 0.7, 0.0, COAT)
    # flatten sideways and hang the hair a little behind the buttocks
    for i, v in enumerate(p.v):
        c = path[i // sides]
        d = v - c
        p.v[i] = c + Vector((d.x * 0.55, d.y, d.z))
    for i in range(len(p.mr)): p.mr[i] = (0.0, 0.7, COAT, 0.0)
    return p

def lod_copy(o, tris):
    """A coarser copy of the weighted body for distant companies (decimation keeps the weights)."""
    o2 = o.copy(); o2.data = o.data.copy(); bpy.context.scene.collection.objects.link(o2)
    for m in list(o2.modifiers): o2.modifiers.remove(m)
    bpy.context.view_layer.objects.active = o2
    dec = o2.modifiers.new("dec", "DECIMATE"); dec.ratio = tris / len(o2.data.polygons); dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    return o2

def tack(kind, vs, weights, far=False):
    k = Part()
    def put(part):
        part.w = nearest_weights([np.array(v) for v in part.v], vs, weights)
        k.extend(part)
    if kind == "horse":
        # saddle cloth: a sheet over the back, draped straight down below the widest point of the barrel
        rows, cols = 9, 14
        grid = []
        f0, f1 = 0.45, -0.10
        for i in range(rows):
            f = f0 + (f1 - f0) * i / (rows - 1)
            ctr = P(f, 1.08)
            # corners rounded: the hem rises toward the ends
            e = abs(2 * i / (rows - 1) - 1)
            hem = 0.94 + 0.09 * e ** 5
            row = []
            for j in range(cols):
                t = 2 * j / (cols - 1) - 1          # -1 right hem, 1 left hem
                side = 1 if t >= 0 else -1
                a = abs(t)
                if a < 0.6:
                    ang = a / 0.6 * math.radians(80)
                    s_ = surface_point(ctr, np.array([math.sin(ang) * side, 0, math.cos(ang)]))
                    s_ = s_ + np.array([math.sin(ang) * side, 0, math.cos(ang)]) * 0.016
                else:
                    top = surface_point(ctr, np.array([math.sin(math.radians(80)) * side, 0, math.cos(math.radians(80))]))
                    widest = surface_point(np.array([0, -f, 1.02]), np.array([side, 0, 0.0]))
                    k_ = (a - 0.6) / 0.4
                    x = max(widest[0] * side, top[0] * side) + 0.02
                    zt = top[2]
                    s_ = np.array([x * side, -f, zt + (hem - zt) * k_])
                row.append(s_)
            grid.append(row)
        sheet = Part()
        ids = {}
        for i in range(rows):
            for j in range(cols):
                edge = i in (0, rows - 1) or j in (0, cols - 1)
                q = grid[i][j]
                nrm = Vector(q - np.array([0, q[1], 1.08])).normalized()
                ids[i, j] = sheet.add(q, nrm, {}, GOLD if edge else TINT, 0.0, 0.9, 0.0, 0.0 if edge else 1.0)
        for i in range(rows - 1):
            for j in range(cols - 1):
                a, b, c, d = ids[i, j], ids[i, j + 1], ids[i + 1, j], ids[i + 1, j + 1]
                sheet.tri(a, c, d); sheet.tri(a, d, b)
        put(sheet)
        if far: return k
        # girth and breast strap
        pts, nrm = section_loop(P(0.36, 1.05), P(1, 0.12) - P(0, 0), (0, 0, -1), 18, 0.012, arc=(-1.35, 1.35))
        put(ribbon(pts, nrm, 0.05, Vector(P(1, 0.12) - P(0, 0)).normalized(), LEATHER, closed=False))
        bp, bn = section_loop(P(0.50, 1.02), P(0.25, 0, 1) - P(0, 0), (0, -1, 0), 19, 0.012, arc=(-1.75, 1.75))
        put(ribbon(bp, bn, 0.04, Vector(P(0.25, 0, 1) - P(0, 0)).normalized(), LEATHER, closed=False))
        mid = bp[len(bp) // 2]; mn = bn[len(bn) // 2]
        disc = tube([mid - mn * 0.004, mid + mn * 0.012], 0.045, 10, [{}, {}], BRONZE, 0.35, 0.85)
        put(disc)
        # bridle: crownpiece behind the ears, browband, noseband, cheekpieces to the bit, reins to the withers
        hp = lambda s_, v_, x_=0.0: head_pt(s_, v_, x_)
        cp, cn = section_loop(hp(0.0, -0.03), HEAD_AX + HEAD_UP * 0.25, HEAD_UP, 16, 0.008)
        put(ribbon(cp, cn, 0.025, Vector(HEAD_AX), DARK_LEATHER))
        nb, nn = section_loop(hp(0.37, -0.03), HEAD_AX - HEAD_UP * 0.2, HEAD_UP, 16, 0.008)
        put(ribbon(nb, nn, 0.03, Vector(HEAD_AX), DARK_LEATHER))
        bb, bbn = section_loop(hp(0.06, 0.0), HEAD_AX, HEAD_UP, 13, 0.008, arc=(-1.2, 1.2))
        put(ribbon(bb, bbn, 0.02, Vector(HEAD_AX), BRONZE, 0.35, 0.8))
        for s in (1, -1):
            path = [Vector(surface_point(hp(0.02 + 0.47 * t, -0.03 - 0.05 * t), np.array([s, 0, 0.0])) + np.array([s * 0.008, 0, 0])) for t in np.linspace(0, 1, 7)]
            put(ribbon(path, [Vector((s, 0, 0))] * 7, 0.022, [Vector(HEAD_UP)] * 7, DARK_LEATHER, closed=False))
            bit = Vector(surface_point(hp(0.50, -0.085), np.array([s, 0, 0.0])) + np.array([s * 0.012, 0, 0]))
            ring = [bit + Vector((0, math.cos(t), math.sin(t))) * 0.025 for t in np.linspace(0, 2 * math.pi, 9)[:-1]]
            put(tube(ring, 0.006, 4, [{}] * 8, BRONZE, 0.35, 0.85, closed=True))
            # the rein runs from the bit, sagging a little, up to the neck in front of the withers
            end = Vector(surface_point(P(0.58, 1.40), np.array([s * 0.5, 0, 1.0])))
            rein = []
            for t in np.linspace(0, 1, 10):
                q = bit.lerp(end, t)
                q.z -= 0.06 * math.sin(math.pi * t)
                rein.append(q)
            put(tube(rein, 0.007, 4, [{}] * len(rein), DARK_LEATHER))
    elif kind == "horse_bare" and not far:
        # Numidians rode without bridle or saddle: a rope round the neck
        rp, rn = section_loop(P(0.74, 1.42), P(0.75, 0.6) - P(0, 0), (0, 0, 1), 16, 0.014)
        put(tube(rp, 0.014, 5, [{}] * len(rp), ROPE, closed=True))
    return k

# ------------------------------------------------------------------ posing: forward kinematics and leg IK
# Every pose is a set of skinning matrices D (rest world -> posed world, Blender axes). A bone's D is its
# parent's D times a rotation about the bone's rest head, given in rest (world) axes. The legs are
# solved: the hoof is placed (planted, or carried on a path), the fetlock follows, and two-bone IK with
# the knee or hock flexion as input finds the elbow and stifle.

def T(v): return Matrix.Translation(Vector(v))
def about(pt, M): return T(pt) @ M @ T(-Vector(pt))
def pitch_up(a): return Matrix.Rotation(-a, 4, "X")      # nose up; a hanging limb swings forward
def flex(a): return Matrix.Rotation(a, 4, "X")           # a hanging limb swings back (joint flexion)
def yaw_left(a): return Matrix.Rotation(a, 4, "Z")
def roll_left_up(a): return Matrix.Rotation(-a, 4, "Y")  # left side up, right side down
def rot(pitch=0.0, yaw=0.0, roll=0.0): return yaw_left(yaw) @ pitch_up(pitch) @ roll_left_up(roll)

LEGS = {}   # leg key -> dict of names and rest points

def leg_tables():
    LEGS.clear()
    for s, sd in ((1, "l"), (-1, "r")):
        x = FX * s
        LEGS["f" + sd] = dict(front=True, side=s, parent="chest", names=["scap_" + sd, "arm_" + sd, "fore_" + sd, "cannon_" + sd, "pastern_" + sd, "hoof_" + sd],
            pivot=V(*F_SCAP, 0.12 * s), root=V(*F_SHO, x), mid=V(*F_ELB, x), knee=V(*F_KNEE, x), fet=V(*F_FET, x), cor=V(*F_COR, x), toe=V(*F_TOE, x))
        x = HX * s
        LEGS["h" + sd] = dict(front=False, side=s, parent="pelvis", names=["thigh_" + sd, "gaskin_" + sd, "hcannon_" + sd, "hpastern_" + sd, "hhoof_" + sd],
            root=V(*H_HIP, x), mid=V(*H_STF, x), knee=V(*H_HOCK, x), fet=V(*H_FET, x), cor=V(*H_COR, x), toe=V(*H_TOE, x))
    for L in LEGS.values():
        L["l1"] = (L["mid"] - L["root"]).length
        L["la"] = (L["knee"] - L["mid"]).length; L["lb"] = (L["fet"] - L["knee"]).length
        a = (L["knee"] - L["mid"]).normalized(); b = (L["fet"] - L["knee"]).normalized()
        L["k0"] = math.acos(max(-1.0, min(1.0, a.dot(b))))

def aim(Dp, ra, rb, a, b):
    """The matrix that takes the rest segment ra-rb (child of Dp) onto the posed a-b, keeping Dp's twist."""
    Rp = Dp.to_3x3().normalized()
    d0 = (Rp @ (rb - ra)).normalized(); d1 = (b - a).normalized()
    R = d0.rotation_difference(d1).to_matrix() @ Rp
    return T(a) @ R.to_4x4() @ T(-ra)

def two_bone(root, target, l1, l2, pole):
    d = target - root; L = d.length
    L2 = min(max(L, abs(l1 - l2) + 1e-4), l1 + l2 - 1e-4)
    u = d / L
    w = (pole - u * pole.dot(u)).normalized()
    ca = (l1 * l1 + L2 * L2 - l2 * l2) / (2 * l1 * L2)
    sa = math.sqrt(max(0.0, 1 - ca * ca))
    return root + (u * ca + w * sa) * l1, root + u * L2, L - L2

STRETCH = [0.0]

def solve_leg(D, key, spec):
    """Pose one leg into D. spec: mode 'plant' (toe world point, psi heel lift, sigma fetlock sink)
    or 'air' (fet world point, phi fetlock flexion, chi coffin flexion); kappa is extra knee or hock
    flexion; scap (front only) overrides the shoulder blade's swing."""
    L = LEGS[key]; n = L["names"]
    Dp = D[L["parent"]]; Rp = Dp.to_3x3().normalized()
    fwd = (Rp @ Vector((0, -1, 0))).normalized()
    if spec["mode"] == "plant":
        # the hoof pivots on its toe: psi > 0 lifts the heel
        Rh = yaw_left(spec.get("yaw", 0.0)) @ Matrix.Rotation(spec.get("psi", 0.0), 4, "X")
        Dh = T(spec["toe"]) @ Rh @ T(-L["toe"])
        C = Dh @ L["cor"]
        F = C + (Rh @ flex(-spec.get("sigma", 0.0))).to_3x3() @ (L["fet"] - L["cor"])
    else:
        F = spec["fet"]
    if L["front"]:
        if "scap" in spec: th = spec["scap"]
        else:
            # the shoulder blade follows the limb: 45% of its swing forward or back
            up = Rp @ Vector((0, 0, 1))
            r0 = Rp @ (L["fet"] - L["pivot"]); r1 = F - Dp @ L["pivot"]
            swing = lambda r: math.atan2(r.dot(fwd), -r.dot(up))
            th = 0.45 * (swing(r1) - swing(r0)) + spec.get("scap_add", 0.0)
        Ds = Dp @ about(L["pivot"], pitch_up(th))
        D[n[0]] = Ds; n = n[1:]; Dp = Ds
    S = Dp @ L["root"]
    kap = L["k0"] + spec.get("kappa", 0.0)
    l2 = math.sqrt(L["la"] ** 2 + L["lb"] ** 2 + 2 * L["la"] * L["lb"] * math.cos(kap))
    # elbow behind the line from shoulder to fetlock; stifle in front of the hip's
    E, F2, st = two_bone(S, F, L["l1"], l2, -fwd if L["front"] else fwd)
    STRETCH[0] = max(STRETCH[0], st)
    K, _, _ = two_bone(E, F2, L["la"], L["lb"], fwd if L["front"] else -fwd)
    D[n[0]] = aim(Dp, L["root"], L["mid"], S, E)
    D[n[1]] = aim(D[n[0]], L["mid"], L["knee"], E, K)
    D[n[2]] = aim(D[n[1]], L["knee"], L["fet"], K, F2)
    if spec["mode"] == "plant":
        D[n[3]] = aim(D[n[2]], L["fet"], L["cor"], F2, C)
        D[n[4]] = Dh
    else:
        D[n[3]] = D[n[2]] @ about(L["fet"], flex(spec.get("phi", 0.0)))
        D[n[4]] = D[n[3]] @ about(L["cor"], flex(spec.get("chi", 0.0)))
    return D

def rel_angle(Da, Db):
    """The flexion angle (about the lateral axis) of Db relative to Da."""
    m = Da.to_3x3().normalized().inverted() @ Db.to_3x3().normalized()
    return math.atan2(m[2][1], m[1][1])

def pose(trunk, legs):
    """trunk: dict with 'body' (a matrix about the body pivot, in world) and per-bone rotations;
    legs: leg key -> spec. Returns bone -> D."""
    D = {"root": trunk.get("root", Matrix())}
    for b in BONES[1:]:
        par, h, t, deform = BDEF[b]
        if any(b in L["names"] for L in LEGS.values()): continue
        if b == "body":
            D[b] = D["root"] @ trunk.get("body", Matrix()); continue
        D[b] = D[par] @ about(h, trunk.get(b, Matrix()))
    for k, spec in legs.items(): solve_leg(D, k, spec)
    return D

def rest_toe(key): return LEGS[key]["toe"].copy()

# ------------------------------------------------------------------ clips

FPS = 24

def ease(x): x = min(max(x, 0.0), 1.0); return x * x * (3 - 2 * x)

def kf(t, keys):
    """Value at time t from (time, value) keys, eased between them."""
    if t <= keys[0][0]: return keys[0][1]
    for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
        if t <= t1:
            a = ease((t - t0) / (t1 - t0))
            if isinstance(v0, (tuple, list)): return tuple(x + (y - x) * a for x, y in zip(v0, v1))
            return v0 + (v1 - v0) * a
    return keys[-1][1]

def bump(s, skew=0.75, p=1.4):
    """0 at the ends of a swing, 1 near its middle (a little early)."""
    s = min(max(s, 0.0), 1.0)
    return math.sin(math.pi * s ** skew) ** p

def hermite(p0, p1, m0, m1, s):
    h00 = 2 * s ** 3 - 3 * s ** 2 + 1; h10 = s ** 3 - 2 * s ** 2 + s; h01 = -2 * s ** 3 + 3 * s ** 2; h11 = s ** 3 - s ** 2
    return p0 * h00 + m0 * h10 + p1 * h01 + m1 * h11

def body_xf(fwd=0.0, up=0.0, left=0.0, pitch=0.0, yaw=0.0, roll=0.0, pivot=None):
    pv = V(0, 1.1) if pivot is None else pivot
    return T(V(fwd, up, left)) @ about(pv, rot(pitch, yaw, roll))

def trunk_dict(body=None, **rots):
    d = {k: v for k, v in rots.items()}
    if body is not None: d["body"] = body
    return d

def R(pitch=0.0, yaw=0.0, roll=0.0): return rot(pitch, yaw, roll)

GAITS = {
    # T frames per stride, v ground speed m/s, touchdown phase per leg, duty factors, where the stance
    # is centred (m, toe ahead of its rest place), swing lift (m), knee/hock fold, fetlock fold, breakover
    "walk": dict(T=24, v=1.2, phase=dict(hl=0.0, fl=0.25, hr=0.5, fr=0.75), duty=(0.62, 0.62),
                 center=(-0.01, -0.03), lift=(0.07, 0.06), kappa=(0.75, 0.45), fold=(0.55, 0.5), psi=(0.45, 0.45), sigma=(0.12, 0.10), narrow=1.0),
    "trot": dict(T=16, v=2.8, phase=dict(hl=0.0, fr=0.02, hr=0.5, fl=0.52), duty=(0.42, 0.42),
                 center=(0.03, -0.05), lift=(0.13, 0.10), kappa=(1.45, 0.7), fold=(0.9, 0.75), psi=(0.55, 0.5), sigma=(0.25, 0.2), narrow=0.92),
    "gallop": dict(T=12, v=7.0, phase=dict(hr=0.0, hl=0.11, fr=0.33, fl=0.45), duty=(0.26, 0.28),
                 center=(0.06, 0.03), lift=(0.15, 0.12), kappa=(1.7, 0.85), fold=(1.1, 0.9), psi=(0.6, 0.55), sigma=(0.38, 0.3), narrow=0.85),
}

def gait_trunk(name, u):
    c = lambda k, ph=0.0: math.cos(2 * math.pi * (k * u - ph))
    s = lambda k, ph=0.0: math.sin(2 * math.pi * (k * u - ph))
    tail_lag = lambda a, i: a * (1 + 0.35 * i)
    if name == "walk":
        body = body_xf(up=-0.012 - 0.010 * c(2, 0.2), left=0.008 * s(1, 0.1), pitch=0.012 * c(2, 0.45), roll=0.022 * s(1, 0.05), yaw=0.012 * s(1, 0.3))
        d = trunk_dict(body,
            pelvis=R(pitch=0.015 * c(2, 0.1), roll=0.04 * s(1, 0.0), yaw=0.03 * s(1, 0.25)),
            spine2=R(yaw=-0.015 * s(1, 0.25)), chest=R(roll=-0.025 * s(1, 0.3), yaw=-0.02 * s(1, 0.5)),
            neck1=R(pitch=-0.05 * c(2, 0.35) - 0.02, yaw=0.025 * s(1, 0.5)), neck2=R(pitch=-0.02 * c(2, 0.4)),
            neck3=R(pitch=0.02 * c(2, 0.42)), head=R(pitch=0.04 * c(2, 0.45) + 0.02))
        for i in range(4): d["tail%d" % (i + 1)] = R(pitch=0.05 if i == 0 else 0.0, yaw=tail_lag(0.07, i) * s(1, 0.1 + 0.07 * i))
        d["ear_l"] = R(pitch=0.12 * s(1, 0.2) - 0.05); d["ear_r"] = R(pitch=-0.12 * s(1, 0.2) - 0.05)
        return d
    if name == "trot":
        body = body_xf(up=-0.03 - 0.025 * c(2, 0.42), pitch=0.012 * c(2, 0.3), roll=0.012 * s(1, 0.0))
        d = trunk_dict(body,
            pelvis=R(pitch=0.025 * c(2, 0.3), roll=0.02 * s(1, 0.1)), chest=R(pitch=-0.01 * c(2, 0.3)),
            neck1=R(pitch=0.05 + 0.025 * c(2, 0.55)), neck2=R(pitch=0.015 * c(2, 0.6)), head=R(pitch=-0.03 * c(2, 0.62) - 0.04))
        for i in range(4): d["tail%d" % (i + 1)] = R(pitch=(0.35 if i == 0 else 0.08) + 0.05 * c(2, 0.5 + 0.08 * i), yaw=0.04 * s(1, 0.1 * i))
        d["ear_l"] = R(pitch=-0.12); d["ear_r"] = R(pitch=-0.12)
        return d
    if name == "gallop":
        body = body_xf(up=-0.055 + 0.05 * c(1, 0.86) + 0.012 * c(2, 0.2), pitch=0.11 * c(1, 0.17), roll=0.015 * s(1, 0.3))
        d = trunk_dict(body,
            pelvis=R(pitch=0.03 + 0.14 * c(1, 0.92)), spine1=R(pitch=-0.03 * c(1, 0.92)), spine2=R(pitch=-0.025 * c(1, 0.92)),
            chest=R(pitch=0.04 * c(1, 0.6)),
            neck1=R(pitch=-0.06 - 0.13 * c(1, 0.62)), neck2=R(pitch=-0.03 * c(1, 0.66)), neck3=R(pitch=0.02 * c(1, 0.7)),
            head=R(pitch=0.05 + 0.08 * c(1, 0.7)))
        for i in range(4): d["tail%d" % (i + 1)] = R(pitch=(0.75 if i == 0 else 0.22 - 0.03 * i) + 0.08 * c(1, 0.9 + 0.1 * i), yaw=0.03 * s(1, 0.1 * i))
        d["ear_l"] = R(pitch=-0.2); d["ear_r"] = R(pitch=-0.2)
        return d
    raise ValueError(name)

def leg_key_parts(key):
    front = key[0] == "f"
    return front, (0 if front else 1)

def gait_leg(name, key, u, trunk_at, cache):
    g = GAITS[name]; front, j = leg_key_parts(key)
    ph = g["phase"][key]
    duty = g["duty"][j]
    sweep = g["v"] * duty * g["T"] / FPS
    t0 = rest_toe(key)
    x = t0.x * g["narrow"]
    def toe_at(sst):
        f = -t0.y + g["center"][j] + sweep / 2 - sweep * sst
        return Vector((x, -f, 0.0))
    def plant(sst):
        return dict(mode="plant", toe=toe_at(sst), psi=g["psi"][j] * ease((sst - 0.72) / 0.28), sigma=g["sigma"][j] * math.sin(math.pi * min(sst, 1.0)),
                    kappa=(0.0 if front else 0.10 * math.sin(math.pi * sst)))
    w = (u - ph) % 1.0
    if w < duty: return plant(w / duty)
    s = (w - duty) / (1 - duty)
    if key not in cache:
        L = LEGS[key]; n = L["names"]
        ends = []
        for uu, sst in (((ph + duty) % 1.0, 1.0), (ph % 1.0, 0.0)):
            D = pose(trunk_at(uu), {key: plant(sst)})
            ends.append((D[n[-3]] @ L["fet"], rel_angle(D[n[-3]], D[n[-2]]), rel_angle(D[n[-2]], D[n[-1]])))
        cache[key] = ends
    (F0, p0, c0), (F1, p1, c1) = cache[key]
    F = hermite(F0, F1, (F1 - F0) * 0.5 + Vector((0, 0, 0.05)), (F1 - F0) * 0.6 - Vector((0, 0, 0.1)), s)
    F = F + Vector((0, 0, g["lift"][j] * bump(s, 0.8, 1.0)))
    b = bump(s)
    return dict(mode="air", fet=F, kappa=g["kappa"][j] * b, phi=p0 + (p1 - p0) * ease(s) + g["fold"][j] * b,
                chi=c0 + (c1 - c0) * ease(s) + 0.25 * g["fold"][j] * b)

def gait_frames(name):
    g = GAITS[name]; N = g["T"]
    trunk_at = lambda u: gait_trunk(name, u)
    cache = {}
    out = []
    for i in range(N + 1):
        u = (i / N) % 1.0
        legs = {k: gait_leg(name, k, u, trunk_at, cache) for k in LEGS}
        out.append(pose(trunk_at(u), legs))
    return out

def standing_legs(**over):
    legs = {k: dict(mode="plant", toe=rest_toe(k)) for k in LEGS}
    for k, v in over.items(): legs[k].update(v)
    return legs

def mixed_leg(trunk, key, plant, air, w):
    """A leg part way (w) from a planted pose to a carried one, blending the fetlock and joint angles."""
    if w <= 0.0: return plant
    L = LEGS[key]; n = L["names"]
    st = STRETCH[0]
    D = pose(trunk, {key: plant})
    STRETCH[0] = st
    Fp = D[n[-3]] @ L["fet"]; pp = rel_angle(D[n[-3]], D[n[-2]]); cp = rel_angle(D[n[-2]], D[n[-1]])
    Dp = pose(trunk, {})[L["parent"]]
    Fa = Dp @ (L["fet"] + Vector(air.get("off", (0, 0, 0))))
    return dict(mode="air", fet=Fp.lerp(Fa, w), kappa=plant.get("kappa", 0.0) * (1 - w) + air.get("kappa", 0.0) * w,
                phi=pp * (1 - w) + air.get("phi", 0.0) * w, chi=cp * (1 - w) + air.get("chi", 0.0) * w)

def idle_frames():
    N = 96; dur = N / FPS
    out = []; post = []
    for i in range(N + 1):
        t = i / FPS
        c = lambda per, ph=0.0: math.cos(2 * math.pi * (t / per - ph))
        sw = lambda per, ph=0.0: math.sin(2 * math.pi * (t / per - ph))
        body = body_xf(left=0.008 * sw(dur), up=0.004 * sw(dur / 1, 0.25), roll=0.01 * sw(dur, 0.1))
        lower = kf(t, [(0, 0.0), (0.4, 0.0), (1.3, 1.0), (2.2, 1.0), (2.8, 0.0), (4.0, 0.0)])
        turn = kf(t, [(0, 0.0), (0.9, 0.0), (1.7, 1.0), (2.4, 0.0), (4.0, 0.0)])
        toss = kf(t, [(0, 0.0), (3.0, 0.0), (3.25, 1.0), (3.5, -0.3), (3.8, 0.0), (4.0, 0.0)])
        swish = kf(t, [(0, 0.0), (1.6, 0.0), (1.85, 1.0), (2.15, -0.8), (2.45, 0.3), (2.8, 0.0), (4.0, 0.0)])
        d = trunk_dict(body,
            neck1=R(pitch=-0.16 * lower + 0.03 * toss, yaw=0.10 * turn), neck2=R(pitch=-0.05 * lower, yaw=0.08 * turn),
            neck3=R(pitch=0.06 * lower + 0.05 * toss, yaw=0.06 * turn), head=R(pitch=0.10 * lower + 0.1 * toss, yaw=0.08 * turn, roll=-0.06 * turn),
            pelvis=R(roll=0.01 * sw(dur, 0.3)))
        for j in range(4):
            d["tail%d" % (j + 1)] = R(pitch=0.04 if j == 0 else 0.0, yaw=(0.22 + 0.12 * j) * kf(max(t - 0.06 * j, 0), [(0, 0.0), (1.6, 0.0), (1.85, 1.0), (2.15, -0.8), (2.45, 0.3), (2.8, 0.0), (4.0, 0.0)]) + 0.02 * sw(dur, 0.1 * j))
        d["ear_l"] = R(pitch=kf(t, [(0, -0.05), (0.8, -0.05), (1.0, 0.5), (1.5, 0.45), (1.8, -0.05), (4.0, -0.05)]), yaw=0.3 * turn)
        d["ear_r"] = R(pitch=kf(t, [(0, 0.0), (2.4, 0.0), (2.6, 0.55), (3.0, 0.5), (3.3, -0.1), (4.0, 0.0)]), yaw=-0.2 * kf(t, [(0, 0), (2.5, 0), (2.7, 1), (3.2, 0), (4, 0)]))
        paw = kf(t, [(0, 0.0), (0.0, 0.0), (2.9, 0.0), (3.15, 1.0), (3.35, 0.0), (4.0, 0.0)])
        toe = rest_toe("fl") + Vector((0, -0.04 * paw, 0.07 * paw))
        legs = standing_legs(fl=dict(toe=toe, psi=0.7 * paw, kappa=0.9 * paw))
        out.append(pose(d, legs))
        # breathing: the ribs widen a little (applied to the exported matrices only)
        post.append({"spine2": 1.0 + 0.012 * (0.5 - 0.5 * c(dur)), "spine1": 1.0 + 0.008 * (0.5 - 0.5 * c(dur))})
    return out, post

def rear_frames():
    N = 46; out = []
    pivot = V(-0.50, 0.45)
    for i in range(N + 1):
        t = i / FPS
        rise = kf(t, [(0, 0.0), (0.25, -0.04), (0.7, 0.92), (1.15, 0.98), (1.5, 0.35), (1.62, 0.0), (1.7, -0.025), (1.92, 0.0)])
        crouch = kf(t, [(0, 0.0), (0.25, 1.0), (0.6, 0.6), (1.2, 0.5), (1.6, 0.4), (1.92, 0.0)])
        body = T(V(-0.02 * crouch, -0.05 * crouch)) @ about(pivot, pitch_up(rise))
        d = trunk_dict(body,
            pelvis=R(pitch=0.12 * crouch), spine1=R(pitch=0.04 * max(rise, 0)),
            neck1=R(pitch=kf(t, [(0, 0.0), (0.3, 0.12), (0.8, -0.2), (1.2, -0.25), (1.6, 0.1), (1.92, 0.0)])),
            neck2=R(pitch=-0.15 * max(rise, 0)), neck3=R(pitch=0.08 * max(rise, 0)),
            head=R(pitch=kf(t, [(0, 0.0), (0.3, 0.1), (0.8, -0.35), (1.25, -0.3), (1.6, 0.05), (1.92, 0.0)]), yaw=0.1 * math.sin(t * 7) * max(rise, 0)))
        for j in range(4): d["tail%d" % (j + 1)] = R(pitch=(-0.6 if j == 0 else -0.1) * max(rise, 0) + 0.3 * crouch * (j == 0))
        d["ear_l"] = R(pitch=0.5 * max(rise, 0)); d["ear_r"] = R(pitch=0.5 * max(rise, 0))
        # with the quarters this low the tail would sink into the ground: sweep it back to lie on top
        for _ in range(60):
            Dt = pose(d, {})
            low = min((Dt[b] @ Vector(P(-0.93, z))).z for b, z in (("tail3", 0.70), ("tail4", 0.45), ("tail4", 0.30)))
            if low > 0.07: break
            for j in (2, 3, 4): d["tail%d" % j] = d.get("tail%d" % j, Matrix()) @ R(pitch=-0.02)
        air = kf(t, [(0, 0.0), (0.3, 0.0), (0.5, 1.0), (1.5, 1.0), (1.64, 0.0), (1.92, 0.0)])
        legs = standing_legs()
        for k, delay in (("fl", 0.0), ("fr", 0.09)):
            tt = t - delay
            strike = kf(tt, [(0, 0.0), (0.75, 0.0), (0.92, 1.0), (1.08, 0.0), (1.2, 0.6), (1.32, 0.0)])
            a = dict(off=(0, -0.12 - 0.22 * strike, 0.30 - 0.12 * strike), kappa=1.9 - 1.3 * strike, phi=1.1 - 0.6 * strike, chi=0.2)
            land = kf(tt, [(0, 0.0), (1.35, 0.0), (1.55, 1.0)])
            if land > 0: a = dict(off=(0, -0.12 - 0.15 * land, 0.30 - 0.32 * land), kappa=(1.9 - 1.3 * strike) * (1 - land), phi=1.1 * (1 - land) - 0.1 * land, chi=0.2 * (1 - land))
            legs[k] = mixed_leg(d, k, legs[k], a, air)
        out.append(pose(d, legs))
    return out

def hit_frames():
    N = 17; out = []
    for i in range(N + 1):
        t = i / FPS
        j = kf(t, [(0, 0.0), (0.1, 1.0), (0.3, 0.7), (0.71, 0.0)])
        body = body_xf(fwd=-0.05 * j, left=0.03 * j, pitch=0.07 * j, roll=-0.05 * j, yaw=0.04 * j)
        d = trunk_dict(body, neck1=R(pitch=0.15 * j, yaw=0.1 * j), neck3=R(pitch=0.1 * j), head=R(pitch=0.12 * j, yaw=0.2 * j, roll=0.1 * j),
                       pelvis=R(pitch=0.05 * j))
        for k in range(4): d["tail%d" % (k + 1)] = R(pitch=-0.25 * j if k == 0 else 0.0, yaw=0.1 * j * k)
        d["ear_l"] = R(pitch=0.8 * j); d["ear_r"] = R(pitch=0.8 * j)
        out.append(pose(d, standing_legs(hr=dict(kappa=0.15 * j))))
    return out

def die_frames():
    N = 60; out = []
    for i in range(N + 1):
        t = i / FPS
        buck = kf(t, [(0, 0.0), (0.2, 0.0), (0.75, 1.0), (1.0, 1.0)])
        fall = kf(t, [(0, 0.0), (0.6, 0.0), (1.25, 1.0)])
        bounce = kf(t, [(0, 0.0), (1.25, 0.0), (1.38, 1.0), (1.55, 0.0)])
        jolt = kf(t, [(0, 0.0), (0.12, 1.0), (0.35, 0.0)])
        body = body_xf(fwd=-0.03 * jolt + 0.05 * buck, up=-0.32 * buck * (1 - fall) - 0.80 * fall + 0.04 * bounce,
                       pitch=0.08 * jolt - 0.22 * buck * (1 - fall) - 0.03 * fall, roll=1.45 * fall - 0.05 * bounce, yaw=0.08 * fall)
        lie = kf(t, [(0, 0.0), (0.9, 0.0), (1.5, 1.0)])
        d = trunk_dict(body,
            neck1=R(pitch=0.15 * jolt - 0.15 * buck * (1 - lie) - 0.1 * lie, yaw=-0.18 * lie), neck2=R(pitch=-0.06 * lie, yaw=-0.2 * lie),
            neck3=R(pitch=-0.05 * lie, yaw=-0.18 * lie), head=R(pitch=0.15 * jolt + 0.1 * buck - 0.05 * lie, yaw=-0.1 * lie, roll=-0.35 * lie),
            pelvis=R(pitch=0.06 * buck))
        for k in range(4): d["tail%d" % (k + 1)] = R(pitch=-0.2 * lie * (k == 0), yaw=-0.3 * lie)
        d["ear_l"] = R(pitch=0.5 * jolt + 0.7 * lie); d["ear_r"] = R(pitch=0.5 * jolt + 0.7 * lie)
        legs = standing_legs()
        kick = kf(t, [(0, 0.0), (1.6, 0.0), (1.75, 1.0), (1.95, 0.0)])
        for k in LEGS:
            front = k[0] == "f"; top = k[1] == "l"
            w = kf(t, [(0, 0.0), (0.25 if front else 0.55, 0.0), (0.75 if front else 1.1, 1.0)])
            if front: off = (0, -0.18 + 0.32 * lie, 0.42 - 0.30 * lie); kap = 2.2 - 1.8 * lie; phi = 1.0 - 0.6 * lie
            else: off = (0, 0.02 + 0.15 * lie, 0.30 - 0.18 * lie); kap = 0.9 - 0.6 * lie; phi = 0.6 - 0.3 * lie
            if top: off = (off[0] - 0.10 * lie, off[1], off[2])
            if k == "hl": off = (off[0], off[1] + 0.2 * kick, off[2]); kap += 0.5 * kick
            legs[k] = mixed_leg(d, k, legs[k], dict(off=off, kappa=kap, phi=phi, chi=0.1), w)
        out.append(pose(d, legs))
    return out

CLIPS = [("idle", True), ("walk", True), ("trot", True), ("gallop", True), ("rear", False), ("hit", False), ("die", False)]

def clip_frames(name):
    if name in GAITS: return gait_frames(name), None
    if name == "idle": return idle_frames()
    return {"rear": rear_frames, "hit": hit_frames, "die": die_frames}[name](), None

# ------------------------------------------------------------------ export

def fix_weights(vs, lab, weights):
    """Bone heat is good on the trunk and legs; ears, hooves, eyes and the tail dock are set by hand."""
    out = []
    for i, w in enumerate(weights):
        L = LABELS[lab[i]]; x = vs[i][0]; sd = "l" if x > 0 else "r"
        w = dict(w)
        if L == "ear":
            b, d = ear_base(1 if x > 0 else -1)
            t = smoothstep(0.0, 0.05, float(np.dot(vs[i] - b, d)))
            w = {"ear_" + sd: t, "head": 1 - t}
        elif L == "eye": w = {"head": 1.0}
        elif L == "hoof": w = {("hoof_" if -vs[i][1] > 0 else "hhoof_") + sd: 1.0}
        elif L == "tail":
            t = smoothstep(1.28, 1.12, vs[i][2])
            w = {"tail1": 0.5 + 0.5 * t, "pelvis": 0.5 - 0.5 * t}
        w = {b: x for b, x in w.items() if x > 0.005 and BDEF[b][3]}
        top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
        sm = sum(x for _, x in top) or 1.0
        out.append({b: x / sm for b, x in top})
    return out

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

def scaled(D, b, k):
    """Breathing: widen the ribs about the bone's own line (export only, children unaffected)."""
    h = BDEF[b][1]
    return D @ about(h, Matrix.Diagonal((k, 1.0, 1.0 + (k - 1) * 0.5, 1.0)))

def bake(seat):
    rows = []; table = {}; saddle = {}
    for name, loop in CLIPS:
        STRETCH[0] = 0.0
        frames, post = clip_frames(name)
        start = len(rows)
        saddle[name] = []
        for fi, D in enumerate(frames):
            row = []
            for b in BONES:
                M = D[b]
                if post and b in post[fi]: M = scaled(M, b, post[fi][b])
                row += godot_rows(M)
            rows.append(row)
            saddle[name].append([round(x, 5) for x in godot_rows(D["spine2"] @ T(seat))])
        table[name] = {"row": start, "frames": len(frames), "loop": loop, "fps": FPS}
        print("clip", name, len(frames), "frames; worst leg overreach %.3f m" % STRETCH[0])
    data = np.array(rows, dtype=np.float32)
    return table, data, saddle

def build():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_prims(); build_skeleton(); leg_tables()
    # the rest pose must come out as the identity
    D = pose({}, standing_legs())
    err = max(max(abs(D[b][r][c] - (1.0 if r == c else 0.0)) for r in range(4) for c in range(4)) for b in BONES)
    print("rest pose error", err)
    assert err < 2e-3, err
    o = make_body_mesh(0.007, 3350)
    ao = make_armature()
    w = heat_weights(o, ao)
    vs = np.array([v.co[:] for v in o.data.vertices])
    w = fix_weights(vs, labels_at(vs), w)
    body, vs = body_part(o, w)
    o2 = lod_copy(o, 1050)
    vs2 = np.array([v.co[:] for v in o2.data.vertices])
    w2 = fix_weights(vs2, labels_at(vs2), group_weights(o2))
    body2, vs2 = body_part(o2, w2)
    hair = tail_hair(); hair2 = tail_hair(5, 6)
    seat_pt = surface_point(P(SADDLE[0], 1.1), np.array([0, 0, 1.0])) + np.array([0, 0, 0.02])
    seat = Vector(seat_pt)
    table, data, saddle = bake(seat)
    data.tofile(os.path.join(OUT, "anim.bin"))
    meta = {"bones": BONES, "clips": table, "anim_rows": int(data.shape[0]), "anim_floats_per_row": int(data.shape[1]), "kits": {}}
    parts = {}
    for kname in ("horse", "horse_bare", "horse@far", "horse_bare@far"):
        far = kname.endswith("@far")
        base = kname.replace("@far", "")
        k = Part()
        if far: k.extend(body2); k.extend(hair2); k.extend(tack(base, vs2, w2, far=True))
        else: k.extend(body); k.extend(hair); k.extend(eyes()); k.extend(tack(base, vs, w))
        orient(k)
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
    with open(os.path.join(OUT, "horses.json"), "w") as f: json.dump(meta, f, indent=1)
    speeds = {n: GAITS[n]["v"] if n in GAITS else 0.0 for n, _ in CLIPS}
    with open(os.path.join(OUT, "saddle.json"), "w") as f:
        json.dump({"about": "Per clip and frame, the rider's seat on the horse's back: a 3x4 row-major transform "
                   "(Godot axes, horse space; origin on top of the saddle cloth, -Z forward). speed: the ground "
                   "speed in m/s each clip is animated for, so the game can move the unit to match.",
                   "speed": speeds, "clips": saddle}, f, separators=(",", ":"))
    print("built in", round(time.time() - t0, 1), "s")
    return parts, table, data, saddle

# ------------------------------------------------------------------ previews (Cycles, CPU skinning)

COATS = [  # body, dark points: the same table as soldier.gdshader's coat()
    ((0.30, 0.13, 0.05), (0.035, 0.027, 0.022)),   # bay
    ((0.30, 0.13, 0.05), (0.035, 0.027, 0.022)),   # bay (the commonest)
    ((0.11, 0.05, 0.025), (0.03, 0.024, 0.02)),    # dark bay
    ((0.36, 0.155, 0.065), (0.3, 0.125, 0.05)),    # chestnut
    ((0.56, 0.55, 0.52), (0.22, 0.21, 0.2)),       # grey
    ((0.05, 0.042, 0.038), (0.03, 0.026, 0.023)),  # black
]

def coat_rgb(m, coat):
    body, pts = COATS[coat]
    return tuple((body[i] + (pts[i] - body[i]) * m[1]) * m[0] for i in range(3))

def preview_mesh(part, coat, tint, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata([v[:] for v in part.v], [], part.tris); me.update()
    for p in me.polygons: p.use_smooth = True
    ca = me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
    ma = me.attributes.new("mr", "FLOAT_VECTOR", "POINT")
    for i in range(len(part.v)):
        c = part.col[i]; mr = part.mr[i]
        if abs(mr[2] - COAT) < 0.1: rgb = coat_rgb(c, coat)
        elif c[3] > 0.5: rgb = tuple(tint[k] * c[0] / 0.85 for k in range(3))
        else: rgb = c[:3]
        ca.data[i].color = (rgb[0], rgb[1], rgb[2], 1.0)
        ma.data[i].vector = (mr[0], mr[1], 0.0)
    me.normals_split_custom_set_from_vertices([n[:] for n in part.n])
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    nt = mat.node_tree; bs = nt.nodes["Principled BSDF"]
    at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "col"
    am = nt.nodes.new("ShaderNodeAttribute"); am.attribute_name = "mr"
    sp = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(at.outputs["Color"], bs.inputs["Base Color"])
    nt.links.new(am.outputs["Vector"], sp.inputs[0])
    nt.links.new(sp.outputs[0], bs.inputs["Metallic"]); nt.links.new(sp.outputs[1], bs.inputs["Roughness"])
    o.data.materials.append(mat)
    return o

def skin(part, D):
    """Pose a part's vertices with skinning matrices D (CPU), returning flat coordinates."""
    mats = {b: np.array(D[b]) for b in BONES}
    V0 = np.array([v[:] + (1.0,) for v in part.v]); N0 = np.array([n[:] + (0.0,) for n in part.n])
    out = np.zeros((len(V0), 3)); nout = np.zeros((len(V0), 3))
    for i, w in enumerate(part.w):
        acc = np.zeros(4); nacc = np.zeros(4)
        if not w: w = {"spine2": 1.0}
        for b, x in w.items(): acc += x * (mats[b] @ V0[i]); nacc += x * (mats[b] @ N0[i])
        out[i] = acc[:3]; nout[i] = nacc[:3] / (np.linalg.norm(nacc[:3]) + 1e-9)
    return out, nout

def preview_scene():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.device = "CPU"
    sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.65, 0.8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 4.0; sun.data.color = (1.0, 0.9, 0.8)
    sun.rotation_euler = (math.radians(48), 0, math.radians(-35)); sc.collection.objects.link(sun)
    sun.data.angle = math.radians(3)
    gm = bpy.data.meshes.new("ground"); gm.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new("ground", gm); sc.collection.objects.link(g)
    mat = bpy.data.materials.new("g"); mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.36, 0.25, 1)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    gm.materials.append(mat)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    return sc, cam

def look(cam, at, frm, lens=50):
    cam.location = Vector(frm); cam.data.lens = lens
    cam.rotation_euler = (Vector(at) - Vector(frm)).to_track_quat("-Z", "Y").to_euler()

def render(sc, path, w=640, h=480):
    sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

def preview(parts, table, data, out):
    from PIL import Image
    os.makedirs(out, exist_ok=True)
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    sc, cam = preview_scene()
    red = (0.55, 0.08, 0.1)
    # stills of both kits
    ho = preview_mesh(parts["horse"], 0, red, "h")
    look(cam, (0, -0.15, 0.95), (4.4, -1.2, 1.3)); render(sc, os.path.join(out, "still_side.png"))
    look(cam, (0, -0.4, 1.05), (2.6, -3.6, 1.6)); render(sc, os.path.join(out, "still_front.png"))
    look(cam, (0, 0.0, 0.95), (-2.6, 3.4, 1.7)); render(sc, os.path.join(out, "still_back.png"))
    look(cam, (0, -1.15, 1.45), (0.9, -2.3, 1.6), 60); render(sc, os.path.join(out, "still_head.png"))
    bpy.data.objects.remove(ho)
    # the coats, on the bare kit
    xs = []
    for c in range(1, 6):
        o = preview_mesh(parts["horse_bare" if c % 2 else "horse"], c, red, "c%d" % c)
        o.location = (0, (c - 3) * 1.05 * 0 , 0); o.location.x = (c - 3) * 0.9
        xs.append(o)
    look(cam, (0, -0.1, 0.9), (7.5, -5.5, 2.6), 50); render(sc, os.path.join(out, "coats.png"), 960, 480)
    for o in xs: bpy.data.objects.remove(o)
    # strips of each clip, seen from the side
    ho = preview_mesh(parts["horse"], 0, red, "h")
    coords = np.zeros(len(parts["horse"].v) * 3)
    for name, loop in CLIPS:
        frames, _ = clip_frames(name)
        n = 8 if loop else 8
        picks = [int(round(i * (len(frames) - (1 if loop else 1)) / (n - (0 if loop else 1)))) for i in range(n)]
        tiles = []
        for k, fi in enumerate(picks):
            co, no = skin(parts["horse"], frames[fi])
            ho.data.vertices.foreach_set("co", co.reshape(-1)); ho.data.update()
            ho.data.normals_split_custom_set_from_vertices(no.tolist())
            look(cam, (0, -0.15, 0.9 if name != "die" else 0.5), (5.2, -0.15, 1.0), 45)
            p = os.path.join(out, "_t%d.png" % k); render(sc, p, 420, 340)
            tiles.append(Image.open(p).convert("RGB"))
        strip = Image.new("RGB", (420 * 4, 340 * 2))
        for k, im in enumerate(tiles): strip.paste(im, ((k % 4) * 420, (k // 4) * 340))
        strip.save(os.path.join(out, "clip_%s.png" % name))
        print("preview", name, picks)
    for f in os.listdir(out):
        if f.startswith("_t"): os.remove(os.path.join(out, f))

if __name__ == "__main__":
    parts, table, data, saddle = build()
    if PREVIEW: preview(parts, table, data, PREVIEW)
