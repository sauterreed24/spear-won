class_name EnvProps
extends RefCounted
## Everything that stands on the battlefield's ground: olive trees and scrub, grass tufts, rocks, the
## fort, the camp and houses. Repeated things are MultiMeshes (one draw per kind of thing), placed from
## each hex's terrain with a fixed seed so the field looks the same every time it is built.

const PROPS := "res://assets/env/props/"
const BUILD := "res://assets/env/structures/"

## prop density for each Field.quality
const DENSITY := [0.45, 1.0, 1.5]

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}

static func build(f: Field) -> void:
	var dens: float = DENSITY[clampi(Field.quality, 0, 2)]
	var trees: Array = []      # [variant, Transform3D]
	var shrubs: Array[Transform3D] = []
	var rocks: Array = []      # [variant, Transform3D]
	var grass: Array[Transform3D] = []
	var grass_col: Array[Color] = []
	for c in f.map.cells:
		var r := RandomNumberGenerator.new()
		r.seed = c.i * 7919 + 13
		var ctr := f.map.world(c)
		match c.t:
			"forest":
				# a few smaller trees round the edge of the hex, so the company inside stays
				# readable from the tactics camera; the hex shares trees with its neighbours
				var n := 3 + int(r.randf() < 0.45)
				var a0 := r.randf() * TAU
				for k in n:
					var a := a0 + TAU * k / n + r.randf_range(-0.3, 0.3)
					var p := ctr + Vector2(cos(a), sin(a)) * r.randf_range(1.85, 2.3)
					trees.append([r.randi_range(0, 2), _xf(f, p, r.randf_range(0.68, 0.9), r.randf() * TAU)])
				for k in int(3 * dens):
					var a := r.randf() * TAU
					var p := ctr + Vector2(cos(a), sin(a)) * r.randf_range(1.2, 2.3)
					shrubs.append(_xf(f, p, r.randf_range(0.6, 1.0), r.randf() * TAU))
			"hill":
				for k in 2:
					var p := ctr + _ring(r, 1.0, 2.2)
					rocks.append([r.randi_range(0, 1), _xf(f, p, r.randf_range(0.35, 0.75), r.randf() * TAU, true)])
				if r.randf() < 0.6:
					shrubs.append(_xf(f, ctr + _ring(r, 1.4, 2.3), r.randf_range(0.6, 1.0), r.randf() * TAU))
			"mount":
				for k in 4:
					var p := ctr + _ring(r, 0.0, 2.3)
					rocks.append([r.randi_range(0, 1), _xf(f, p, r.randf_range(0.7, 1.6), r.randf() * TAU, true)])
				if r.randf() < 0.5:
					shrubs.append(_xf(f, ctr + _ring(r, 0.8, 2.2), r.randf_range(0.5, 0.9), r.randf() * TAU))
			"plain", "meadow":
				if r.randf() < 0.1:
					trees.append([r.randi_range(0, 2), _xf(f, ctr + _ring(r, 1.8, 2.3), r.randf_range(0.75, 1.0), r.randf() * TAU)])
				if r.randf() < 0.35:
					shrubs.append(_xf(f, ctr + _ring(r, 1.5, 2.3), r.randf_range(0.5, 0.9), r.randf() * TAU))
				if r.randf() < 0.12:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 1.4, 2.3), r.randf_range(0.2, 0.4), r.randf() * TAU, true)])
			"sand":
				if r.randf() < 0.25:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 0.8, 2.3), r.randf_range(0.25, 0.6), r.randf() * TAU, true)])
			"fort": _fort(f, c)
			"camp": _camp(f, c)
			"town", "temple", "ruin": _house(f, c)
		# grass tufts
		var g := 0
		match c.t:
			"plain": g = 10
			"meadow": g = 16
			"farm": g = 7
			"hill": g = 8
			"forest": g = 8
			"road", "camp", "fort": g = 4
			"mount": g = 3
			"marsh": g = 20
			"sand": g = 2
		for k in int(g * dens):
			var p := ctr + Vector2(r.randf_range(-2.2, 2.2), r.randf_range(-2.4, 2.4))
			var h := f.height_at(p.x, p.y)
			if h < Field.WATER_Y + 0.25: continue
			var s := r.randf_range(0.7, 1.3)
			grass.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.3), s)), Vector3(p.x, h - 0.03, p.y)))
			grass_col.append(_grass_col(c.t, r))
	_outer(f, trees, shrubs, grass, grass_col, dens)
	_tree_multis(f, trees)
	_shrub_multi(f, shrubs)
	_rock_multis(f, rocks)
	_grass_multi(f, grass, grass_col)

static func _ring(r: RandomNumberGenerator, a: float, b: float) -> Vector2:
	var ang := r.randf() * TAU
	return Vector2(cos(ang), sin(ang)) * r.randf_range(a, b)

static func _xf(f: Field, p: Vector2, s: float, yaw: float, tilt := false) -> Transform3D:
	var b := Basis(Vector3.UP, yaw)
	if tilt: b = Basis(Vector3(1, 0, 0), randf_range(-0.25, 0.25)) * b
	return Transform3D(b.scaled(Vector3(s, s, s)), Vector3(p.x, f.height_at(p.x, p.y) - 0.05 * s, p.y))

static func _grass_col(t: String, r: RandomNumberGenerator) -> Color:
	var straw := Color("#d6c27f"); var gold := Color("#d5b453"); var sage := Color("#a3b45c"); var olive := Color("#7d8d48")
	match t:
		"meadow", "marsh": return sage.lerp(olive, r.randf()).lerp(straw, r.randf() * 0.35)
		"farm": return gold.lerp(straw, r.randf() * 0.5)
		"forest": return olive.lerp(sage, r.randf())
	return straw.lerp(sage, r.randf() * 0.45).lerp(gold, r.randf() * 0.3)

## a few trees and plenty of grass on the land beyond the field, so its edge doesn't show
static func _outer(f: Field, trees: Array, shrubs: Array[Transform3D], grass: Array[Transform3D], grass_col: Array[Color], dens: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var x0 := f.min_x - 55.0; var x1 := f.max_x + 55.0
	var z0 := f.min_z - 60.0; var z1 := f.max_z + 30.0
	for k in int(520 * dens):
		var p := Vector2(r.randf_range(x0, x1), r.randf_range(z0, z1))
		if p.x > f.min_x and p.x < f.max_x and p.y > f.min_z and p.y < f.max_z: continue
		var h := f.height_at(p.x, p.y)
		if h < Field.WATER_Y + 0.6: continue
		var roll := r.randf()
		if roll < 0.22:
			trees.append([r.randi_range(0, 2), Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.2)), Vector3(p.x, h - 0.05, p.y))])
		elif roll < 0.45:
			shrubs.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.6, 1.1)), Vector3(p.x, h - 0.05, p.y)))
	for k in int(600 * dens):
		var p := Vector2(r.randf_range(f.min_x - 18.0, f.max_x + 18.0), r.randf_range(f.min_z - 18.0, f.max_z + 6.0))
		if p.x > f.min_x and p.x < f.max_x and p.y > f.min_z and p.y < f.max_z: continue
		var h := f.height_at(p.x, p.y)
		if h < Field.WATER_Y + 0.3: continue
		var s := r.randf_range(0.7, 1.3)
		grass.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, h - 0.03, p.y)))
		grass_col.append(_grass_col("plain" if r.randf() < 0.6 else "meadow", r))

# ------------------------------------------------------------------ meshes from the prop models

## a mesh from a .glb by its node name, with leaf surfaces given the foliage shader
static func model(path: String, node := "") -> Mesh:
	var key := path + ":" + node
	if _mesh_cache.has(key): return _mesh_cache[key]
	if not ResourceLoader.exists(path): return null
	var ps: PackedScene = load(path)
	var root := ps.instantiate()
	var mi := _find_mesh(root, node)
	var mesh: Mesh = null
	if mi:
		mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			var m := mi.get_active_material(s)
			mesh.surface_set_material(s, _prop_material(m))
	root.free()
	_mesh_cache[key] = mesh
	return mesh

static func _find_mesh(n: Node, node: String) -> MeshInstance3D:
	if n is MeshInstance3D and (node == "" or n.name == node or n.get_parent().name == node): return n
	for ch in n.get_children():
		var m := _find_mesh(ch, node)
		if m: return m
	return null

static func _prop_material(m: Material) -> Material:
	if not (m is BaseMaterial3D): return m
	var bm: BaseMaterial3D = m
	var nm := bm.resource_name.to_lower()
	if nm.contains("leaves"):
		if _mat_cache.has(nm): return _mat_cache[nm]
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://view/foliage.gdshader")
		sm.set_shader_parameter("leaves", bm.albedo_texture)
		if nm.begins_with("scrub"):
			# maquis: darker and denser than the olives' grey-green
			sm.set_shader_parameter("tint", Color(0.72, 0.8, 0.6))
			sm.set_shader_parameter("sway", 0.4)
		else:
			sm.set_shader_parameter("tint", Color(1.0, 1.02, 0.95))
		_mat_cache[nm] = sm
		return sm
	if nm.contains("bark"):
		# trunks fade with the leaves where they would stand in front of the fight
		if _mat_cache.has(nm): return _mat_cache[nm]
		var bk := ShaderMaterial.new()
		bk.shader = preload("res://view/bark.gdshader")
		bk.set_shader_parameter("albedo_tex", bm.albedo_texture)
		bk.set_shader_parameter("normal_tex", bm.normal_texture)
		_mat_cache[nm] = bk
		return bk
	# stone: matt, as the art direction asks
	bm.roughness = maxf(bm.roughness, 0.85)
	return bm

static func _multi(f: Field, mesh: Mesh, xf: Array, shadows := true, vis_end := 0.0, name := "") -> MultiMeshInstance3D:
	if xf.is_empty() or mesh == null: return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = name
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0: mi.visibility_range_end = vis_end
	f.add_child(mi)
	return mi

static func _tree_multis(f: Field, trees: Array) -> void:
	for v in 3:
		var xf: Array = []
		for t in trees:
			if t[0] == v: xf.append(t[1])
		_multi(f, model(PROPS + "vegetation.glb", "olive_%d" % v), xf, true, 0.0, "Olives%d" % v)

static func _shrub_multi(f: Field, shrubs: Array[Transform3D]) -> void:
	_multi(f, model(PROPS + "vegetation.glb", "scrub"), shrubs, Field.quality >= 1, 0.0, "Scrub")

static func _rock_multis(f: Field, rocks: Array) -> void:
	for v in 2:
		var xf: Array = []
		for t in rocks:
			if t[0] == v: xf.append(t[1])
		_multi(f, model(PROPS + "rocks.glb", "rock_%d" % v), xf, true, 0.0, "Rocks%d" % v)

# ------------------------------------------------------------------ grass

static func _grass_mesh() -> ArrayMesh:
	if _mesh_cache.has("grass"): return _mesh_cache.grass
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 7:
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.12)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.06, 0.22)
		var h := r.randf_range(0.28, 0.55)
		var w := r.randf_range(0.026, 0.04)
		var side := Vector3(-sin(a), 0, cos(a)) * w
		var mid := root + lean * 0.45 + Vector3(0, h * 0.55, 0)
		var tip := root + lean + Vector3(0, h, 0)
		var n := Vector3(cos(a), 0.6, sin(a)).normalized()
		var pts := [[root - side, 0.0], [root + side, 0.0], [mid - side * 0.7, 0.55], [mid + side * 0.7, 0.55], [tip, 1.0]]
		for tri in [[0, 1, 2], [1, 3, 2], [2, 3, 4]]:
			for k in tri:
				st.set_normal(n)
				st.set_uv(Vector2(0, pts[k][1]))
				st.add_vertex(pts[k][0])
	var mesh := st.commit()
	_mesh_cache.grass = mesh
	return mesh

static func _grass_multi(f: Field, xf: Array[Transform3D], cols: Array[Color]) -> void:
	if xf.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _grass_mesh()
	mm.instance_count = xf.size()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		var c := cols[i]
		mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, r.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Grass"
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://view/grass.gdshader")
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(mi)

# ------------------------------------------------------------------ buildings

static func _tex_mat(name: String, tint: Color, scale: float, rough := 0.9) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [name, tint.to_html(), scale]
	if _mat_cache.has(key): return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(BUILD + name + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(BUILD + name + "_nor.jpg")
	m.normal_scale = 0.8
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m

static func _plain_mat(c: Color) -> StandardMaterial3D:
	var key := "plain|" + c.to_html()
	if _mat_cache.has(key): return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	_mat_cache[key] = m
	return m

## collects boxes and prisms per material, then makes one mesh with a surface per material
class Builder:
	var parts: Dictionary = {}   # Material -> SurfaceTool
	func add(mesh: PrimitiveMesh, xf: Transform3D, mat: Material) -> void:
		if not parts.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			parts[mat] = st
		(parts[mat] as SurfaceTool).append_from(mesh, 0, xf)
	func box(size: Vector3, pos: Vector3, mat: Material, rot := 0.0) -> void:
		var b := BoxMesh.new(); b.size = size
		add(b, Transform3D(Basis(Vector3.UP, rot), pos), mat)
	func commit(parent: Node3D, pos: Vector3) -> MeshInstance3D:
		var mesh := ArrayMesh.new()
		for mat in parts:
			var st: SurfaceTool = parts[mat]
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		parent.add_child(mi)
		return mi

static func _fort(f: Field, c: Cell) -> void:
	var stone := _tex_mat("large_sandstone_blocks_01", Color(1.0, 0.97, 0.9) if c.style == "punic" else Color(0.95, 0.9, 0.82), 0.45)
	var wood := _tex_mat("rough_wood", Color(0.75, 0.62, 0.5), 0.8)
	var b := Builder.new()
	# a ring wall of six stretches with a gap at the gate, merlons along the top, and a square tower
	var R := 2.1
	for i in 6:
		if i == 1: continue
		var a := deg_to_rad(60 * i)
		var p := Vector3(sin(a), 0, cos(a)) * R
		b.box(Vector3(2.45, 1.5, 0.5), p + Vector3(0, 0.55, 0), stone, a)
		for m in 4:
			var off := (m - 1.5) * 0.6
			var mp := p + Vector3(cos(a), 0, -sin(a)) * off + Vector3(0, 1.45, 0)
			b.box(Vector3(0.32, 0.3, 0.52), mp, stone, a)
	b.box(Vector3(1.6, 3.8, 1.6), Vector3(-1.2, 1.6, -0.9), stone)
	for m in 4:
		var a := deg_to_rad(90 * m + 45)
		b.box(Vector3(0.36, 0.38, 0.36), Vector3(-1.2 + sin(a) * 0.62, 3.65, -0.9 + cos(a) * 0.62), stone)
	# gate posts and a lintel of timber at the gap
	var ga := deg_to_rad(60)
	var gp := Vector3(sin(ga), 0, cos(ga)) * R
	var side := Vector3(cos(ga), 0, -sin(ga))
	b.box(Vector3(0.22, 1.9, 0.22), gp + side * 0.75 + Vector3(0, 0.75, 0), wood, ga)
	b.box(Vector3(0.22, 1.9, 0.22), gp - side * 0.75 + Vector3(0, 0.75, 0), wood, ga)
	b.box(Vector3(1.8, 0.2, 0.3), gp + Vector3(0, 1.65, 0), wood, ga)
	var n := b.commit(f, f.cell_pos(c) + Vector3(0, -0.2, 0))
	n.name = "Fort"
	if c.own != "": _flag(f, f.cell_pos(c) + Vector3(-1.2, 3.4, -0.9), c.own, 2.6)

static func _flag(f: Field, base: Vector3, own: String, h: float) -> void:
	var b := Builder.new()
	var cy := CylinderMesh.new(); cy.top_radius = 0.035; cy.bottom_radius = 0.045; cy.height = h; cy.radial_segments = 6
	b.add(cy, Transform3D(Basis(), Vector3(0, h * 0.5, 0)), _tex_mat("rough_wood", Color(0.7, 0.58, 0.45), 1.0))
	b.box(Vector3(0.04, 0.7, 1.1), Vector3(0, h - 0.4, 0.56), _plain_mat(Field.fac_color(own)))
	b.commit(f, base).name = "Flag"

static func _camp(f: Field, c: Cell) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = c.i * 31 + 7
	var linen := _tex_mat("rough_linen", Color(0.82, 0.74, 0.6), 1.6)
	var wood := _tex_mat("rough_wood", Color(0.72, 0.6, 0.48), 0.8)
	var b := Builder.new()
	for k in 3:
		var pr := PrismMesh.new(); pr.size = Vector3(1.3, 1.1, 1.7)
		var a := deg_to_rad(120 * k + 90 + r.randf_range(-15, 15))
		b.add(pr, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 1.85, 0.5, cos(a) * 1.85)), linen)
		var cy := CylinderMesh.new(); cy.top_radius = 0.03; cy.bottom_radius = 0.03; cy.height = 1.35; cy.radial_segments = 5
		b.add(cy, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 1.85, 0.62, cos(a) * 1.85) + Vector3(cos(a), 0, -sin(a)) * 0.0), wood)
	# a ring of stones round a cold hearth and a stack of stakes
	for k in 7:
		var a := TAU * k / 7
		var sp := SphereMesh.new(); sp.radius = 0.11; sp.height = 0.16; sp.radial_segments = 6; sp.rings = 3
		b.add(sp, Transform3D(Basis(), Vector3(cos(a) * 0.38 + 0.4, 0.04, sin(a) * 0.38 - 0.3)), _tex_mat("large_sandstone_blocks_01", Color(0.8, 0.76, 0.7), 1.0))
	for k in 5:
		var cy := CylinderMesh.new(); cy.top_radius = 0.04; cy.bottom_radius = 0.05; cy.height = 1.6; cy.radial_segments = 5
		b.add(cy, Transform3D(Basis(Vector3(0, 0, 1), PI / 2).rotated(Vector3.UP, 0.3 + k * 0.05), Vector3(-0.6, 0.06 + k * 0.09, 0.8 + k * 0.02)), wood)
	b.commit(f, f.cell_pos(c)).name = "Camp"
	if c.own != "": _flag(f, f.cell_pos(c) + Vector3(1.4, 0, -1.2), c.own, 3.2)

static func _house(f: Field, c: Cell) -> void:
	var plaster := _tex_mat("white_plaster_rough_01", Color(1.0, 0.97, 0.9), 0.6)
	var tiles := _tex_mat("clay_roof_tiles", Color(1.0, 0.9, 0.85), 0.7)
	var b := Builder.new()
	for k in 3:
		var a := deg_to_rad(120 * k + 30)
		var p := Vector3(sin(a) * 1.8, 0, cos(a) * 1.8)
		b.box(Vector3(1.4, 1.3, 1.2), p + Vector3(0, 0.6, 0), plaster, a)
		var pr := PrismMesh.new(); pr.size = Vector3(1.55, 0.45, 1.35)
		b.add(pr, Transform3D(Basis(Vector3.UP, a), p + Vector3(0, 1.47, 0)), tiles)
	b.commit(f, f.cell_pos(c)).name = "Houses"
