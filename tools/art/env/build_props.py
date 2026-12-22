"""Builds the battlefield's vegetation and rocks with Blender (bpy, run headless) from CC0 sources.

  game/assets/env/props/vegetation.glb  olives, holm oaks, umbrella pines, a cypress, maquis and broom:
      bark from Poly Haven's island_tree_02 scan, leaf cards from build_leaves.py's sheet. Each crown is a
      few billows: a dark solid core with leaf cards laid over it. Cards carry normals pointing out of the
      billow; vertex colour R darkens the inside and underside, G marks the solid core.
  game/assets/env/props/rocks.glb       rock_0, rock_1: Poly Haven rock_07 and rock_09 photoscans,
      decimated to a few hundred triangles with 512 px textures.

Run: python3 -I tools/art/env/build_leaves.py && python3 -I tools/art/env/build_props.py [trees|rocks]
"""
import math
import os
import random
import sys

import bpy  # noqa: I001  (bpy must come first: it provides bmesh)
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import polyhaven as ph  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env/props")
LEAVES = os.path.join(ph.CACHE, "leaves.png")


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def image(path: str, name: str, size: int = 0, non_color: bool = False) -> bpy.types.Image:
    img = bpy.data.images.load(path)
    img.name = name
    if size and img.size[0] > size:
        img.scale(size, size)
    if non_color:
        img.colorspace_settings.name = "Non-Color"
    img.pack()
    return img


def pbr_material(name: str, diff: bpy.types.Image, nor: bpy.types.Image | None, rough: float, alpha: bool = False) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = diff
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if alpha:
        nt.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
    if nor:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = nor
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = 0.0
    return mat


class Geo:
    """Accumulates verts/faces with per-loop UVs, per-vertex normals and colours, then makes an object."""

    def __init__(self) -> None:
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.col = self.bm.loops.layers.float_color.new("Col")
        self.normals: list[Vector] = []

    def vert(self, p: Vector, n: Vector) -> bmesh.types.BMVert:
        v = self.bm.verts.new(p)
        self.normals.append(n.normalized())
        return v

    def face(self, vs, uvs, mat: int, cols=None) -> None:
        f = self.bm.faces.new(vs)
        f.material_index = mat
        f.smooth = True
        for i, loop in enumerate(f.loops):
            loop[self.uv].uv = uvs[i]
            c = cols[i] if cols else 1.0
            loop[self.col] = (c, c, c, 1.0)

    def finish(self, name: str, mats: list) -> bpy.types.Object:
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        for m in mats:
            me.materials.append(m)
        me.normals_split_custom_set_from_vertices(self.normals)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def tube(g: Geo, pts: list[Vector], radii: list[float], sides: int, mat: int, v0: float = 0.0) -> None:
    rings = []
    vcoord = v0
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
        u = t.cross(ref).normalized()
        w = t.cross(u)
        if i > 0:
            vcoord += (p - pts[i - 1]).length / (2 * math.pi * max(radii[i], 0.03)) * 0.5
        ring = []
        for k in range(sides + 1):
            a = k / sides * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            ring.append((g.vert(p + d * radii[i], d), k / sides, vcoord))
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(sides):
            vs = [r0[k][0], r0[k + 1][0], r1[k + 1][0], r1[k][0]]
            uvs = [(r0[k][1], r0[k][2]), (r0[k + 1][1], r0[k + 1][2]), (r1[k + 1][1], r1[k + 1][2]), (r1[k][1], r1[k][2])]
            g.face(vs, uvs, mat)


def branch(rng: random.Random, start: Vector, end: Vector, n: int, wobble: float) -> list[Vector]:
    pts = []
    for i in range(n + 1):
        t = i / n
        p = start.lerp(end, t)
        if 0 < i < n:
            p += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.3, 0.3))) * wobble
        pts.append(p)
    return pts


# the four tiles of the leaf sheet: (u0, v0) of each half-size square
OLIVE, OAK, PINE, SPRAY = (0.0, 0.5), (0.5, 0.5), (0.0, 0.0), (0.5, 0.0)


def sphere_dirs(rng: random.Random, n: int) -> list[Vector]:
    """n directions spread evenly over a ball, in a random turn."""
    out = []
    turn = rng.uniform(0, math.tau)
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - z * z)
        a = turn + i * 2.399963
        out.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    return out


def core(g: Geo, c: Vector, rad: Vector, tile, mat: int, rng: random.Random, dark: float) -> None:
    """A dark, lumpy ball inside each clump: it stops the sky showing through and gives the crown weight.
    Green in the vertex colour marks it as solid for the leaf shader."""
    rings, seg = 4, 7
    grid = []
    for j in range(rings + 1):
        ph = math.pi * j / rings
        row = []
        for i in range(seg + 1):
            a = math.tau * (i % seg) / seg
            d = Vector((math.sin(ph) * math.cos(a), math.sin(ph) * math.sin(a), math.cos(ph)))
            k = 0.9 + 0.2 * math.sin(a * 3 + c.x * 5 + j)
            row.append((g.vert(c + Vector((d.x * rad.x, d.y * rad.y, d.z * rad.z)) * k, d), i / seg, j / rings, d.z))
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            q = [grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]]
            if j == 0:
                q = [q[0], q[1], q[2]]
            elif j == rings - 1:
                q = [q[0], q[1], q[3]]
            f = g.bm.faces.new([v[0] for v in q])
            f.material_index = mat
            f.smooth = True
            for v, loop in zip(q, f.loops):
                loop[g.uv].uv = (tile[0] + 0.14 + v[1] * 0.22, tile[1] + 0.14 + v[2] * 0.22)
                loop[g.col] = (dark + 0.12 * v[3], 1.0, 0.0, 1.0)


def clump(g: Geo, rng: random.Random, c: Vector, rad: Vector, crown: Vector, n: int, size: tuple, tile, mat: int,
          upright: float = 0.0, solid: float = 0.7, tilt: float = 0.55, ao: float = 1.0) -> None:
    """One billow of the crown: leaf cards laid over a ball like shingles, facing outward with some tilt."""
    if solid > 0:
        core(g, c, rad * solid, tile, mat, rng, 0.34 * ao)
    for d in sphere_dirs(rng, n):
        p0 = c + Vector((d.x * rad.x, d.y * rad.y, d.z * rad.z)) * rng.uniform(0.72, 1.04)
        nrm = (d + Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * tilt * 0.55).normalized()
        up = Vector((0, 0, 1))
        if abs(nrm.z) > 0.93:
            up = Vector((math.cos(rng.uniform(0, 6.28)), math.sin(rng.uniform(0, 6.28)), 0))
        ax = up.cross(nrm).normalized()
        ay = nrm.cross(ax).normalized()
        rot = rng.uniform(0, math.tau) * (1.0 - upright) + rng.gauss(0, 0.22) * upright
        ax, ay = ax * math.cos(rot) + ay * math.sin(rot), -ax * math.sin(rot) + ay * math.cos(rot)
        s = rng.uniform(*size)
        flip = -1 if rng.random() < 0.5 else 1
        vs, uvs, cols = [], [], []
        for cx, cy in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
            p = p0 + ax * cx * s * 0.5 + ay * cy * s * 0.5
            # lit as a soft billow: normals run out from the clump, leaning toward the whole crown's
            n1 = (p - c).normalized() * 0.65 + (p - crown).normalized() * 0.45 + Vector((0, 0, 0.18)) + nrm * 0.25
            vs.append(g.vert(p, n1))
            uvs.append((tile[0] + 0.004 + (cx * flip * 0.5 + 0.5) * 0.492, tile[1] + 0.004 + (cy * 0.5 + 0.5) * 0.492))
            k = 0.62 + 0.26 * d.z + 0.16 * min(1.0, (p - crown).length / 1.6)
            cols.append(max(0.3, min(1.0, k * ao)))
        f = g.bm.faces.new(vs)
        f.material_index = mat
        f.smooth = True
        for i, loop in enumerate(f.loops):
            loop[g.uv].uv = uvs[i]
            loop[g.col] = (cols[i], 0.0, 0.0, 1.0)


def limbs(g: Geo, rng: random.Random, fork: Vector, ends: list[Vector], r: float, sides: int = 5) -> None:
    for e in ends:
        lp = branch(rng, fork, e, 3, 0.1)
        tube(g, lp, [r, r * 0.8, r * 0.55, r * 0.3], sides, 0, v0=2.0)


def olive(name: str, seed: int, mats) -> bpy.types.Object:
    """Old, low and wide: a twisted bole split near the ground, a broken crown of silver-green billows."""
    rng = random.Random(seed)
    g = Geo()
    crown = Vector((0, 0, 2.05))
    boles = rng.choice([1, 2, 2])
    n = rng.randint(5, 6)
    lobes = []
    for i in range(n):
        a = math.tau * i / n + rng.uniform(-0.35, 0.35)
        r = rng.uniform(0.75, 1.15)
        lobes.append((Vector((math.cos(a) * r, math.sin(a) * r, rng.uniform(1.75, 2.35))), rng.uniform(0.62, 0.86)))
    lobes.append((Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), 2.75)), rng.uniform(0.75, 0.9)))
    turn = rng.uniform(0, math.tau)
    for b in range(boles):
        a = turn + math.tau * b / boles
        k = 0.13 if boles > 1 else 0.0
        base = Vector((math.cos(a) * k, math.sin(a) * k, -0.2))
        fork = Vector((math.cos(a) * (k + 0.22), math.sin(a) * (k + 0.22), rng.uniform(0.95, 1.25)))
        pts = branch(rng, base, fork, 5, 0.1)
        r0 = 0.27 / math.sqrt(boles)
        tube(g, pts, [r0 * v for v in (1.7, 1.12, 0.95, 0.9, 0.86, 0.7)], 8, 0)
        limbs(g, rng, fork, [c for i, (c, _) in enumerate(lobes) if i % boles == b], r0 * 0.5)
    for c, r in lobes:
        clump(g, rng, c, Vector((r, r, r * 0.8)), crown, 17, (0.95, 1.3), OLIVE, 1, solid=0.62)
    return g.finish(name, mats)


def oak(name: str, seed: int, mats) -> bpy.types.Object:
    """Holm oak: a broad dark dome on a short stout trunk."""
    rng = random.Random(seed)
    g = Geo()
    crown = Vector((0, 0, 2.7))
    fork = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 1.35))
    tube(g, branch(rng, Vector((0, 0, -0.2)), fork, 4, 0.05), [0.36, 0.25, 0.22, 0.2, 0.18], 8, 0)
    lobes = []
    for i in range(6):
        a = math.tau * i / 6 + rng.uniform(-0.25, 0.25)
        r = rng.uniform(1.1, 1.45)
        lobes.append((Vector((math.cos(a) * r, math.sin(a) * r, rng.uniform(2.15, 2.6))), rng.uniform(0.85, 1.05)))
    for i in range(3):
        a = math.tau * i / 3 + rng.uniform(-0.4, 0.4)
        lobes.append((Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, rng.uniform(3.15, 3.5))), rng.uniform(0.85, 1.05)))
    limbs(g, rng, fork, [c for c, _ in lobes[:6]], 0.12)
    for c, r in lobes:
        clump(g, rng, c, Vector((r, r, r * 0.82)), crown, 18, (1.05, 1.45), OAK, 1, solid=0.72)
    return g.finish(name, mats)


def pine(name: str, seed: int, mats) -> bpy.types.Object:
    """Umbrella pine: a tall bare trunk, a little bowed, under a flat parasol."""
    rng = random.Random(seed)
    g = Geo()
    lean = Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0))
    top = Vector((lean.x, lean.y, 4.3))
    pts = [Vector((0, 0, -0.2)), Vector((lean.x * 0.05, lean.y * 0.05, 1.1)), Vector((lean.x * 0.3, lean.y * 0.3, 2.3)),
           Vector((lean.x * 0.7, lean.y * 0.7, 3.4)), top]
    tube(g, pts, [0.27, 0.18, 0.16, 0.14, 0.11], 8, 0)
    crown = top + Vector((0, 0, 0.1))
    lobes = [(top + Vector((0, 0, 0.75)), 1.15)]
    n = 6
    for i in range(n):
        a = math.tau * i / n + rng.uniform(-0.25, 0.25)
        r = rng.uniform(1.15, 1.55)
        lobes.append((top + Vector((math.cos(a) * r, math.sin(a) * r, rng.uniform(0.3, 0.6))), rng.uniform(0.85, 1.1)))
    limbs(g, rng, pts[3], [c - Vector((0, 0, 0.15)) for c, _ in lobes[1:]], 0.075)
    for c, r in lobes:
        clump(g, rng, c, Vector((r, r, r * 0.5)), crown, 16, (0.95, 1.3), PINE, 1, solid=0.66, tilt=0.4)
    return g.finish(name, mats)


def cypress(name: str, seed: int, mats) -> bpy.types.Object:
    rng = random.Random(seed)
    g = Geo()
    H = 6.6
    tube(g, [Vector((0, 0, -0.2)), Vector((0, 0, 0.8))], [0.17, 0.12], 6, 0)
    crown = Vector((0, 0, H * 0.45))
    levels = 9
    for j in range(levels):
        t = j / (levels - 1)
        z = 0.75 + t * (H - 1.35)
        r = 0.62 * (math.sin(math.pi * min(1.0, 0.24 + t * 0.78)) ** 0.8) + 0.06
        c = Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), z))
        clump(g, rng, c, Vector((r, r, 0.62)), Vector((0, 0, z - 0.4)), 11, (0.72, 0.98), SPRAY, 1, upright=1.0, solid=0.72, tilt=0.3)
    return g.finish(name, mats)


def bush(name: str, seed: int, tile, mats, h: float, w: float, n_lobes: int, per: int, size: tuple, upright: float) -> bpy.types.Object:
    rng = random.Random(seed)
    g = Geo()
    crown = Vector((0, 0, h * 0.3))
    for i in range(n_lobes):
        a = math.tau * i / n_lobes + rng.uniform(-0.5, 0.5)
        r = w * rng.uniform(0.35, 0.6) if n_lobes > 1 else 0.0
        c = Vector((math.cos(a) * r, math.sin(a) * r, h * rng.uniform(0.34, 0.52)))
        rr = w * rng.uniform(0.45, 0.62)
        clump(g, rng, c, Vector((rr, rr, h * 0.48)), crown, per, size, tile, 0, upright=upright, solid=0.66)
    return g.finish(name, mats)


def vegetation() -> None:
    reset()
    inc = ph.files("island_tree_02")["gltf"]["1k"]["gltf"]["include"]
    bark_d = ph.fetch(inc["textures/island_tree_02_branches_diff_1k.jpg"]["url"])
    bark_n = ph.fetch(inc["textures/island_tree_02_branches_nor_gl_1k.jpg"]["url"])
    bark = pbr_material("bark", image(bark_d, "bark_diff", 512), image(bark_n, "bark_nor", 512, True), 0.92)
    sheet = image(LEAVES, "leaves")
    leaf = {k: pbr_material("leaves_" + k, sheet, None, 0.8, alpha=True) for k in ("olive", "oak", "pine", "cypress", "maquis", "broom")}
    made = [olive("olive_%d" % i, 11 + i * 7, [bark, leaf["olive"]]) for i in range(3)]
    made += [oak("oak_%d" % i, 41 + i * 5, [bark, leaf["oak"]]) for i in range(2)]
    made += [pine("pine_%d" % i, 61 + i * 3, [bark, leaf["pine"]]) for i in range(2)]
    made += [cypress("cypress_0", 71, [bark, leaf["cypress"]])]
    # lentisk and myrtle domes, a low sprawl for under the trees, broom and rosemary cushions
    made += [bush("maquis_0", 81, OAK, [leaf["maquis"]], 1.0, 0.75, 3, 9, (0.6, 0.85), 0.0)]
    made += [bush("maquis_1", 83, OLIVE, [leaf["maquis"]], 0.55, 0.95, 4, 7, (0.55, 0.8), 0.0)]
    made += [bush("broom_0", 87, SPRAY, [leaf["broom"]], 0.8, 0.55, 2, 9, (0.6, 0.8), 0.85)]
    for i, ob in enumerate(made):
        ob.location.x = i * 7
        print(ob.name, "tris", sum(len(p.vertices) - 2 for p in ob.data.polygons))
    export("vegetation.glb")


def rocks() -> None:
    reset()
    for i, asset in enumerate(["rock_07", "rock_09"]):
        path = ph.gltf(asset)
        bpy.ops.import_scene.gltf(filepath=path)
        obs = [o for o in bpy.context.selected_objects if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        if len(obs) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = "rock_%d" % i
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        mod = ob.modifiers.new("dec", "DECIMATE")
        mod.ratio = min(1.0, 420.0 / max(tris, 1))
        bpy.ops.object.modifier_apply(modifier=mod.name)
        # one metre across, resting on its lowest point, centred
        bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
        mn = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
        mx = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
        size = max(mx.x - mn.x, mx.y - mn.y)
        ob.location -= Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z + (mx.z - mn.z) * 0.12))
        bpy.ops.object.transform_apply(location=True)
        ob.scale = Vector((1, 1, 1)) / size
        bpy.ops.object.transform_apply(scale=True)
        ob.location.x = i * 3
        for m in ob.data.materials:
            m.name = "rock_%d_mat" % i
        print(ob.name, "tris", sum(len(p.vertices) - 2 for p in ob.data.polygons))
    for img in bpy.data.images:
        if img.size[0] > 512:
            img.scale(512, 512)
        img.pack()
    export("rocks.glb")


def export(fname: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    path = os.path.abspath(os.path.join(OUT, fname))
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_normals=True, export_apply=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_image_format="AUTO", export_yup=True)
    print("wrote", path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    if "rocks" not in sys.argv:
        vegetation()
    if "trees" not in sys.argv:
        rocks()
