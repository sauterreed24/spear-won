"""The third, furthest level of detail for the crowd: "<kit>@dot", about 300 triangles a man, 350 a horse.

    pip install numpy fast-simplification
    python tools/art/crowd_lod.py            (run again after tools/art/humans.py or horses.py)

Reads each kit's "@far" mesh, swaps thin weapons for three-sided rods that don't shimmer, joins the skin and
the kit into one surface and boils the rest down by quadric error. Each corner follows one bone, which costs
the graphics card a quarter of the work of the nearer meshes. It also finds the shield in every kit (its
centre, its two axes and its size in the rest pose) so the soldier shader can paint a device on it.
"""
import gzip, json, os
import numpy as np
import fast_simplification as fs

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets")
KEYS = [("pos", 3), ("nrm", 3), ("uv", 2), ("col", 4), ("bones", 4), ("weights", 4), ("extra", 4)]

def load(d, k):
    raw = open(os.path.join(d, k["file"]), "rb").read()
    if raw[:2] == b"\x1f\x8b": raw = gzip.decompress(raw)
    out = {n: [] for n, _ in KEYS}; idx = []; base = 0
    for s in k["surfaces"]:
        a = s["arrays"]
        for n, c in KEYS: out[n].append(np.frombuffer(raw, np.float32, a[n][1] // 4, a[n][0]).reshape(-1, c))
        idx.append(np.frombuffer(raw, np.int32, a["idx"][1] // 4, a["idx"][0]).reshape(-1, 3) + base)
        base += len(out["pos"][-1])
    return {n: np.concatenate(v).copy() for n, v in out.items()}, np.concatenate(idx)

def comps(n, tris):
    p = np.arange(n)
    def f(i):
        while p[i] != i: p[i] = p[p[i]]; i = p[i]
        return i
    for a, b, c in tris:
        a, b, c = f(a), f(b), f(c); p[b] = a; p[c] = a
    return np.array([f(i) for i in range(n)])

def weld(pos, *more):
    key = np.round(pos, 4)
    _, first, inv = np.unique(np.concatenate([key] + [m.reshape(len(pos), -1) for m in more], 1), axis=0, return_index=True, return_inverse=True)
    return first, inv.reshape(-1)

def rod(y0, y1, r, bone, col, mr, nv):
    """a three-sided rod along +y through the weapon's grip"""
    ps, ns = [], []
    for y in (y0, y1):
        for k in range(3):
            a = 2.0944 * k; ps.append((r * np.cos(a), y, r * np.sin(a))); ns.append((np.cos(a), 0, np.sin(a)))
    t = []
    for k in range(3):
        a, b = k, (k + 1) % 3; t += [(a, b, 3 + b), (a, 3 + b, 3 + a)]
    n = len(ps)
    o = {"pos": np.array(ps), "nrm": np.array(ns), "uv": np.zeros((n, 2)), "col": np.tile(col, (n, 1)), "extra": np.tile(mr, (n, 1)),
         "bones": np.tile([bone, 0, 0, 0], (n, 1)), "weights": np.tile([1, 0, 0, 0], (n, 1))}
    return o, np.array(t) + nv

def build(d, meta, name, target):
    a, tris = load(d, meta["kits"][name + "@far"])
    bones = meta["bones"]; wset = {i for i, b in enumerate(bones) if b.startswith("w_")}
    first, inv = weld(a["pos"], a["extra"][:, 3:], a["bones"][:, :1])
    a = {k: v[first] for k, v in a.items()}; tris = inv[tris]
    tris = tris[(tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])]
    top = a["bones"][np.arange(len(a["pos"])), a["weights"].argmax(1)].astype(int)
    drop = np.isin(top, list(wset)) | ((a["extra"][:, 2] > 0.5) & (a["extra"][:, 2] < 1.5))
    parts = []; nv = 0
    # weapons on their own bones become rods with a bright head
    for b in sorted(set(top[np.isin(top, list(wset))])):
        p = a["pos"][top == b]; lo, hi = p[:, 1].min(), p[:, 1].max()
        near = (abs(p[:, 0]) < 0.1) & (abs(p[:, 2]) < 0.1)
        if not near.any(): continue
        head = 0.34 if bones[b] != "w_jav" else 0.2
        for y0, y1, r, c, m in ((lo, hi - head, 0.017, (0.42, 0.29, 0.17, 0), (0, 0.7, 0, 0)), (hi - head, hi, 0.026, (0.6, 0.61, 0.62, 0), (0.8, 0.35, 0, 0))):
            o, t = rod(y0, y1, r, b, c, m, nv); parts.append((o, t)); nv += len(o["pos"])
    keep = ~drop[tris].any(1); tris = tris[keep]
    used = np.unique(tris); remap = -np.ones(len(a["pos"]), int); remap[used] = np.arange(len(used))
    a = {k: v[used] for k, v in a.items()}; tris = remap[tris]
    want = target - sum(len(t) for _, t in parts)
    # thin things on the hands (swords, bows) keep a share of their own so the body can't swallow them
    cid = comps(len(a["pos"]), tris)
    tb = a["bones"][np.arange(len(a["pos"])), a["weights"].argmax(1)].astype(int)
    hand = {i for i, b in enumerate(bones) if b in ("hand_l", "hand_r")}
    small = np.zeros(len(a["pos"]), bool)
    for c in np.unique(cid):
        m = cid == c
        if set(tb[m]) <= hand and a["extra"][m, 3].max() < 0.5: small |= m
    for sel, share in ((small, 0.14), (~small, 1.0)):
        t = tris[sel[tris].all(1)]
        if len(t) == 0: continue
        u = np.unique(t); rm = -np.ones(len(a["pos"]), int); rm[u] = np.arange(len(u)); t = rm[t]
        q = {k: v[u] for k, v in a.items()}
        n = int(want * share)
        if len(t) > n:
            pos = q["pos"].astype(np.float32); m0 = np.arange(len(pos)); p0 = pos; t0 = t.astype(np.int32)
            for cell in (0.0, 0.03, 0.045, 0.06, 0.075):
                if cell > 0:
                    # layers of cloth and armour lie close over each other: gather them into one skin first
                    key = np.floor(pos / cell).astype(int) * 2 + (q["extra"][:, 3:] > 0.5)
                    _, fi, m0 = np.unique(np.concatenate([key, key[:, :1] * 0], 1), axis=0, return_index=True, return_inverse=True)
                    m0 = m0.reshape(-1); p0 = np.stack([np.bincount(m0, pos[:, k]) / np.bincount(m0) for k in range(3)], 1).astype(np.float32)
                    t0 = m0[t]; t0 = t0[(t0[:, 0] != t0[:, 1]) & (t0[:, 1] != t0[:, 2]) & (t0[:, 0] != t0[:, 2])]
                    _, ui = np.unique(np.sort(t0, 1), axis=0, return_index=True); t0 = t0[ui].astype(np.int32)
                if len(t0) <= n: p1, t1, m = p0, t0, m0; break
                _, t1, col = fs.simplify(p0, t0, target_count=n, agg=7, return_collapses=True)
                p1, t1, m = fs.replay_simplification(p0, t0, col); m = m[m0]
                if len(t1) <= n * 1.12: break
        else: p1, t1, m = q["pos"], t, np.arange(len(q["pos"]))
        o = {k: np.zeros((len(p1), v.shape[1])) for k, v in q.items()}
        o["pos"] = np.array(p1, dtype=float)
        for i in range(len(p1)):
            src = np.where(m == i)[0]
            if len(src) == 0: src = np.array([((q["pos"] - p1[i]) ** 2).sum(1).argmin()])
            j = src[((q["pos"][src] - p1[i]) ** 2).sum(1).argmin()]
            same = src[q["extra"][src, 3] == q["extra"][j, 3]]
            o["uv"][i] = q["uv"][j]
            o["col"][i] = q["col"][same].mean(0)
            o["extra"][i] = q["extra"][j]; o["extra"][i][:2] = q["extra"][same, :2].mean(0)
            o["bones"][i][0] = q["bones"][j][q["weights"][j].argmax()]; o["weights"][i][0] = 1
            nn = q["nrm"][src].sum(0); o["nrm"][i] = nn / max(np.linalg.norm(nn), 1e-6) if np.linalg.norm(nn) > 0.2 else q["nrm"][j]
        parts.append((o, np.array(t1) + nv)); nv += len(p1)
        want -= len(t1)
    out = {k: np.concatenate([p[0][k] for p in parts]).astype(np.float32) for k, _ in KEYS}
    t = np.concatenate([p[1] for p in parts]).astype(np.int32)
    s = {"name": "all", "verts": len(out["pos"]), "tris": len(t), "arrays": {}}; off = 0; blob = b""
    for k, b in [(k, out[k].tobytes()) for k, _ in KEYS] + [("idx", t.reshape(-1).tobytes())]:
        s["arrays"][k] = [off, len(b)]; off += len(b); blob += b
    f = name + "_dot.bin"
    open(os.path.join(d, f), "wb").write(gzip.compress(blob, 9, mtime=0))
    meta["kits"][name + "@dot"] = {"file": f, "surfaces": [s]}
    print(name, len(t), "tris", len(out["pos"]), "verts")

def shield(d, meta, name):
    """centre, right, up and half sizes of the shield strapped to the left forearm, in the rest pose"""
    a, tris = load(d, meta["kits"][name])
    b = meta["bones"].index("lowerarm_l")
    m = (a["bones"][:, 0] == b) & (a["weights"][:, 0] > 0.99) & (a["extra"][:, 3] < 0.5)
    first, inv = weld(a["pos"]); t = inv[tris]; cid = comps(len(first), t)[inv]
    best = None
    for c in np.unique(cid[m]):
        s = m & (cid == c)
        if not (cid == c)[~m].any() and (best is None or s.sum() > best.sum()): best = s
    if best is None: return None
    p = a["pos"][best].astype(float)
    if np.ptp(p, 0).max() < 0.4: return None
    nr = a["nrm"][best]
    c = (p.max(0) + p.min(0)) / 2
    _, _, vt = np.linalg.svd(p - p.mean(0), full_matrices=False)
    n = vt[2]; c = p.mean(0) + 0
    # outward: away from the forearm
    fa = a["pos"][(a["bones"][:, 0] == b) & (a["extra"][:, 3] > 0.5)].mean(0)
    if (c - fa).dot(n) < 0: n = -n
    u, v = vt[1], vt[0]
    if np.ptp((p - c) @ vt[0]) < np.ptp((p - c) @ vt[1]) * 1.12: # round: which way up is known only roughly
        pass
    pu, pv = (p - c) @ u, (p - c) @ v
    c = c + u * (pu.max() + pu.min()) / 2 + v * (pv.max() + pv.min()) / 2
    return {"c": [round(float(x), 4) for x in c], "u": [round(float(x), 4) for x in u], "v": [round(float(x), 4) for x in v],
            "n": [round(float(x), 4) for x in n], "r": [round(float(np.ptp(pu) / 2), 4), round(float(np.ptp(pv) / 2), 4)]}

for path, target in (("units/humans.json", 330), ("horses/horses.json", 360), ("crew/crew.json", 300)):
    f = os.path.join(ROOT, path); d = os.path.dirname(f)
    meta = json.load(open(f))
    names = [k for k in meta["kits"] if "@" not in k]
    for n in names: build(d, meta, n, target)
    if path.startswith("units"):
        meta["shields"] = {n: s for n in names if (s := shield(d, meta, n))}
        for n, s in meta["shields"].items(): print("shield", n, s)
    json.dump(meta, open(f, "w"), indent=1)
