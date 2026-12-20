"""Builds the battlefield's vegetation and rocks with Blender (bpy, run headless) from CC0 sources.

  game/assets/env/props/vegetation.glb  olive_0..2 (gnarled olive trees) and scrub (a maquis bush):
      bark from Poly Haven's island_tree_02 scan, leaf cards from build_leaves.py's atlas. Leaf cards
      carry normals pointing out of the crown, and vertex colour R darkens the inside of the crown.
  game/assets/env/props/rocks.glb       rock_0, rock_1: Poly Haven rock_07 and rock_09 photoscans,
      decimated to a few hundred triangles with 512 px textures.

Run: python3 -I tools/art/env/build_leaves.py && python3 -I tools/art/env/build_props.py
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
LEAVES = os.path.join(ph.CACHE, "olive_leaves.png")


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


def cards(g: Geo, rng: random.Random, centre: Vector, crown: Vector, count: int, spread: float, size: tuple, mat: int, lift: float = 0.35) -> None:
    for _ in range(count):
        # a card somewhere in the clump, facing a random way but mostly up and out
        off = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.7))).normalized() * spread * rng.uniform(0.2, 1.0)
        c = centre + off
        nrm = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) + lift)).normalized()
        ref = Vector((0, 0, 1)) if abs(nrm.z) < 0.95 else Vector((1, 0, 0))
        ax = nrm.cross(ref).normalized()
        ay = nrm.cross(ax).normalized()
        rot = rng.uniform(0, math.tau)
        ax, ay = ax * math.cos(rot) + ay * math.sin(rot), -ax * math.sin(rot) + ay * math.cos(rot)
        s = rng.uniform(*size)
        half = rng.randrange(2) * 0.5
        corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        vs, uvs, cols = [], [], []
        for cx, cy in corners:
            p = c + ax * cx * s * 0.5 + ay * cy * s * 0.5
            # light the crown as one soft ball: normals point out from its centre, tipped up a little
            n = (p - crown).normalized() + Vector((0, 0, 0.35))
            vs.append(g.vert(p, n))
            uvs.append((half + (cx * 0.5 + 0.5) * 0.5, cy * 0.5 + 0.5))
            depth = (p - crown).length / max(spread * 2.2, 0.01)
            cols.append(max(0.45, min(1.0, 0.45 + depth * 0.45 + (p.z - crown.z) * 0.12)))
        g.face(vs, uvs, mat, cols)


def olive(name: str, seed: int, bark, leaves) -> bpy.types.Object:
    rng = random.Random(seed)
    g = Geo()
    stems = rng.choice([1, 2, 2, 3])
    crown = Vector((0, 0, rng.uniform(2.5, 2.9)))
    clumps = []
    for s in range(stems):
        a = rng.uniform(0, math.tau) if s == 0 else a + math.tau / stems + rng.uniform(-0.5, 0.5)
        base = Vector((math.cos(a) * 0.08 * (stems > 1), math.sin(a) * 0.08 * (stems > 1), 0))
        top = Vector((math.cos(a) * rng.uniform(0.25, 0.5), math.sin(a) * rng.uniform(0.25, 0.5), rng.uniform(1.0, 1.4)))
        pts = branch(rng, base + Vector((0, 0, -0.15)), top, 5, 0.09)
        r0 = rng.uniform(0.15, 0.2) / math.sqrt(stems)
        tube(g, pts, [r0 * (1.25 if i == 0 else 1.0) * (1 - 0.35 * i / 5) for i in range(6)], 6, 0)
        for limb in range(2):
            b = a + rng.uniform(-1.0, 1.0)
            end = Vector((math.cos(b) * rng.uniform(0.7, 1.4), math.sin(b) * rng.uniform(0.7, 1.4), rng.uniform(2.1, 2.9)))
            lp = branch(rng, top, end, 3, 0.12)
            tube(g, lp, [r0 * 0.6 * (1 - 0.5 * i / 3) for i in range(4)], 5, 0, v0=2.0)
            clumps.append(end + Vector((0, 0, 0.25)))
    clumps.append(crown + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0.55)))
    per = max(9, 62 // len(clumps))
    for c in clumps:
        cards(g, rng, c, crown, per, 0.75, (1.05, 1.5), 1)
    ob = g.finish(name, [bark, leaves])
    return ob


def scrub(name: str, seed: int, leaves) -> bpy.types.Object:
    rng = random.Random(seed)
    g = Geo()
    centre = Vector((0, 0, 0.35))
    for k in range(4):
        a = k / 4 * math.tau + rng.uniform(-0.4, 0.4)
        c = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, rng.uniform(0.3, 0.55)))
        cards(g, rng, c, centre, 5, 0.4, (0.75, 1.05), 0, lift=0.6)
    return g.finish(name, [leaves])


def vegetation() -> None:
    reset()
    bark_d = ph.texture("island_tree_02", "Diffuse")  # the branch bark
    files = ph.files("island_tree_02")
    inc = files["gltf"]["1k"]["gltf"]["include"]
    bark_d = ph.fetch(inc["textures/island_tree_02_branches_diff_1k.jpg"]["url"])
    bark_n = ph.fetch(inc["textures/island_tree_02_branches_nor_gl_1k.jpg"]["url"])
    bark = pbr_material("olive_bark", image(bark_d, "olive_bark_diff", 512), image(bark_n, "olive_bark_nor", 512, True), 0.92)
    leaf_img = image(LEAVES, "olive_leaves")
    leaves = pbr_material("olive_leaves", leaf_img, None, 0.75, alpha=True)
    scrub_leaves = pbr_material("scrub_leaves", leaf_img, None, 0.8, alpha=True)
    for i in range(3):
        ob = olive("olive_%d" % i, 11 + i * 7, bark, leaves)
        ob.location.x = i * 6
    ob = scrub("scrub", 5, scrub_leaves)
    ob.location.x = 20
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
        export_vertex_color="ACTIVE", export_image_format="AUTO", export_yup=True)
    print("wrote", path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    vegetation()
    rocks()
