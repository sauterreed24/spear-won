class_name EnvProps
extends RefCounted
## Everything that grows or lies on the battlefield's ground: woods of olive, holm oak and pine, maquis and
## broom, rocks and loose stones, and the grass that follows the camera. Buildings are in Structures.
## Repeated things are MultiMeshes (one draw per kind of thing), placed from each hex's terrain with a fixed
## seed so the field looks the same every time it is built. Everything that stands on the ground also
## darkens it and drops leaves there (Field.shade_ground), so nothing floats.

const PROPS := "res://assets/env/props/"

## prop density for each Field.quality
const DENSITY := [0.5, 1.0, 1.4]

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}

static var _put: Dictionary = {}      ## model name -> Array[Transform3D]
static var _lit := Rect2()            ## trees inside this cast shadows
static var _wood := FastNoiseLite.new()

static func build(f: Field) -> void:
	var dens: float = DENSITY[clampi(Field.quality, 0, 2)]
	_put.clear()
	var m: float = [2.0, 10.0, 45.0][clampi(Field.quality, 0, 2)]
	_lit = Rect2(f.min_x - m, f.min_z - m, f.max_x - f.min_x + m * 2.0, f.max_z - f.min_z + m * 2.0)
	_wood.seed = 12
	_wood.frequency = 0.022
	var rocks: Array = []      # [variant, Transform3D]
	var stones: Array[Transform3D] = []
	for c in f.map.cells:
		var r := RandomNumberGenerator.new()
		r.seed = c.i * 7919 + 13
		var ctr := f.map.world(c)
		if f.vale and (c.t in ["mount", "hill", "road", "gate"] or f.vale.step.has(c.i)):
			if c.t == "mount": f.vale.plant(f, c, r, dens)
			continue
		match c.t:
			"forest":
				# trees round the edge of the hex, so the company inside stays readable from the tactics
				# camera; the hex shares them with its neighbours, and undergrowth closes the gaps
				var n := 4 + int(r.randf() < 0.4)
				var a0 := r.randf() * TAU
				for k in n:
					var a := a0 + TAU * k / n + r.randf_range(-0.3, 0.3)
					var p := ctr + Vector2(cos(a), sin(a)) * r.randf_range(1.9, 2.4)
					_tree(f, _kind_at(p, r, true), p, r.randf_range(0.72, 1.0), r)
				for k in int(5 * dens):
					_bush(f, "maquis_1" if r.randf() < 0.65 else "maquis_0", ctr + _ring(r, 1.3, 2.5), r.randf_range(0.55, 1.05), r)
			"hill":
				for k in 2:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 1.2, 2.3), r.randf_range(0.35, 0.95), r, true)])
				for k in int(3 * dens):
					_bush(f, ["maquis_0", "broom_0", "maquis_1"][r.randi() % 3], ctr + _ring(r, 1.4, 2.4), r.randf_range(0.5, 1.0), r)
				if r.randf() < 0.14:
					var p := ctr + _ring(r, 1.9, 2.4)
					_tree(f, _kind_at(p, r, false), p, r.randf_range(0.7, 0.95), r)
				_stones(f, stones, ctr, int(8 * dens), 0.09, 0.26, r)
			"mount":
				# crags near the crest, scree spilling down the flanks, a little maquis in the gullies
				for k in 3:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 0.0, 1.8), r.randf_range(1.4, 2.8), r, true)])
				for k in int(4 * dens):
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 1.2, 3.2), r.randf_range(0.3, 0.7), r, true)])
				for k in int(4 * dens):
					_bush(f, "maquis_0" if r.randf() < 0.6 else "maquis_1", ctr + _ring(r, 1.4, 3.0), r.randf_range(0.45, 1.0), r)
				if r.randf() < 0.3: _tree(f, "pine", ctr + _ring(r, 1.6, 2.8), r.randf_range(0.5, 0.75), r)
				_stones(f, stones, ctr, int(12 * dens), 0.1, 0.3, r)
			"plain", "meadow", "ruin":
				# bushes come in drifts, with open ground between
				var drift := _wood.get_noise_2d(ctr.x * 3.1 + 80.0, ctr.y * 3.1)
				if r.randf() < 0.07:
					var p := ctr + _ring(r, 2.1, 2.5)
					_tree(f, _kind_at(p, r, false), p, r.randf_range(0.65, 0.85), r)
				if drift > 0.12:
					var knot := ctr + _ring(r, 1.9, 2.5)
					for k in 2 + int(r.randf() * 2.0 * dens):
						_bush(f, ["maquis_0", "broom_0", "maquis_1", "broom_0"][r.randi() % 4], knot + _ring(r, 0.1, 0.9), r.randf_range(0.3, 0.8), r)
				if r.randf() < 0.12:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 1.6, 2.3), r.randf_range(0.2, 0.45), r, true)])
				if r.randf() < 0.4: _stones(f, stones, ctr, int(3 * dens), 0.06, 0.15, r)
			"farm":
				# an old olive on the headland here and there
				if r.randf() < 0.16: _tree(f, "olive", ctr + _ring(r, 2.0, 2.5), r.randf_range(0.75, 1.0), r)
				if r.randf() < 0.3 * dens: _bush(f, "maquis_1", ctr + _ring(r, 2.0, 2.5), r.randf_range(0.4, 0.7), r)
			"sand":
				if r.randf() < 0.2:
					rocks.append([r.randi_range(0, 1), _xf(f, ctr + _ring(r, 0.8, 2.3), r.randf_range(0.2, 0.55), r, true)])
				_stones(f, stones, ctr, int(3 * dens), 0.05, 0.14, r)
			"river", "ford":
				_stones(f, stones, ctr, int(9 * dens), 0.08, 0.24, r)
			"marsh":
				for k in int(3 * dens): _bush(f, "broom_0", ctr + _ring(r, 1.2, 2.4), r.randf_range(0.5, 0.9), r)
			"temple", "town":
				if r.randf() < 0.2: _tree(f, "cypress", ctr + _ring(r, 2.2, 2.5), r.randf_range(0.6, 0.8), r)
	# loose stones thrown to the sides of the tracks
	var rr := RandomNumberGenerator.new()
	rr.seed = 77
	for s in f._roads:
		var a: Vector2 = s[0]; var b: Vector2 = s[1]
		for k in int(2.0 * dens + rr.randf()):
			var side: float = (1.0 if rr.randf() < 0.5 else -1.0) * rr.randf_range(0.8, 1.6)
			var p := a.lerp(b, rr.randf()) + (b - a).orthogonal().normalized() * side
			stones.append(_stone_xf(f, p, rr.randf_range(0.05, 0.16), rr))
	_outer(f, rocks, dens)
	for nm in _put:
		var low: bool = nm.begins_with("maquis") or nm.begins_with("broom")
		_multi(f, model(PROPS + "vegetation.glb", nm.trim_suffix("@far")), _put[nm], not nm.ends_with("@far") and (Field.quality >= 2 or not low), 0.0, "Veg_" + nm.replace("@", "_").replace("#", "_"))
	_rock_multis(f, rocks)
	_stone_multi(f, stones)
	_grass_patches(f)
	_put.clear()

## what kind of tree belongs here: each wood keeps mostly to one kind, so the country has its own places
static func _kind_at(p: Vector2, r: RandomNumberGenerator, wood: bool) -> String:
	var n := _wood.get_noise_2d(p.x, p.y) + r.randf_range(-0.16, 0.16)
	if n > 0.2: return "pine" if wood else "olive"
	if n < -0.02: return "olive"
	return "oak"

## a kind can have its leaves in another colour: "oak_gold", "pine_dark" (LEAF_LOOK)
static func _add(nm: String, xf: Transform3D) -> void:
	# far outside the field nothing needs to cast a shadow you could see
	if xf.origin.x < _lit.position.x or xf.origin.z < _lit.position.y or xf.origin.x > _lit.end.x or xf.origin.z > _lit.end.y: nm += "@far"
	if not _put.has(nm): _put[nm] = []
	_put[nm].append(xf)

static func _tree(f: Field, kind: String, p: Vector2, s: float, r: RandomNumberGenerator) -> void:
	if f.road_dist(p.x, p.y) < 1.3: return
	var h := f.height_at(p.x, p.y)
	if h < Field.WATER_Y + 0.4: return
	var turned := kind.get_slice("_", 1) if "_" in kind else ""          # an oak whose leaves have turned
	kind = kind.get_slice("_", 0)
	var nm: String = kind + "_" + str(r.randi_range(0, {"olive": 2, "oak": 1, "pine": 1}.get(kind, 0))) + ("#" + turned if turned != "" else "")
	var wide: float = {"olive": 2.0, "oak": 2.4, "pine": 2.2}.get(kind, 0.9)
	var k: float = {"oak": 0.86, "pine": 0.86}.get(kind, 1.0) * s
	# no two alike: a little lean, a little taller or squatter
	var b := Basis(Vector3(1, 0, 0), r.randf_range(-0.07, 0.07)) * Basis(Vector3.UP, r.randf() * TAU)
	_add(nm, Transform3D(b.scaled(Vector3(k, k * r.randf_range(0.88, 1.14), k)), Vector3(p.x, h - 0.05, p.y)))
	f.shade_ground(p.x, p.y, wide * k * 1.15, 0.55)

static func _bush(f: Field, nm: String, p: Vector2, s: float, r: RandomNumberGenerator) -> void:
	if f.road_dist(p.x, p.y) < 1.2: return
	var h := f.height_at(p.x, p.y)
	if h < Field.WATER_Y + 0.4: return
	_add(nm, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.2), s)), Vector3(p.x, h - 0.06, p.y)))
	f.shade_ground(p.x, p.y, 1.3 * s + 0.4, 0.45)

static func _stones(f: Field, out: Array[Transform3D], ctr: Vector2, n: int, a: float, b: float, r: RandomNumberGenerator) -> void:
	for k in n:
		out.append(_stone_xf(f, ctr + Vector2(r.randf_range(-2.3, 2.3), r.randf_range(-2.4, 2.4)), lerpf(a, b, r.randf() * r.randf()), r))

static func _stone_xf(f: Field, p: Vector2, s: float, r: RandomNumberGenerator) -> Transform3D:
	var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3(1, 0, 0), r.randf_range(-0.4, 0.4))
	return Transform3D(b.scaled(Vector3(s * r.randf_range(0.8, 1.5), s, s)), Vector3(p.x, f.height_at(p.x, p.y) + s * 0.1, p.y))

static func _ring(r: RandomNumberGenerator, a: float, b: float) -> Vector2:
	var ang := r.randf() * TAU
	return Vector2(cos(ang), sin(ang)) * r.randf_range(a, b)

static func _xf(f: Field, p: Vector2, s: float, r: RandomNumberGenerator, tilt := false) -> Transform3D:
	var b := Basis(Vector3.UP, r.randf() * TAU)
	if tilt: b = Basis(Vector3(1, 0, 0), r.randf_range(-0.25, 0.25)) * b
	if s < 1.0: f.shade_ground(p.x, p.y, s * 0.7 + 0.4, 0.4)
	return Transform3D(b.scaled(Vector3(s, s, s)), Vector3(p.x, f.height_at(p.x, p.y) - 0.05 * s, p.y))

## the country beyond the field: groves planted in rows, woods on the slopes, single pines and cypresses
## against the sky, thinning out toward the hills
static func _outer(f: Field, rocks: Array, dens: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var inside := func(p: Vector2, m: float) -> bool: return p.x > f.min_x - m and p.x < f.max_x + m and p.y > f.min_z - m and p.y < f.max_z + m
	var reach := 120.0
	for k in int(900 * dens):
		# thickest close to the field, where they show
		var t := r.randf() * r.randf()
		var side := r.randi() % 4
		var p := Vector2(r.randf_range(f.min_x - 40.0, f.max_x + 40.0), f.min_z - 1.0 - t * reach)
		if side == 1: p.y = f.max_z + 1.0 + t * reach * 0.4
		elif side == 2: p = Vector2(f.min_x - 1.0 - t * reach, r.randf_range(f.min_z - 40.0, f.max_z + 20.0))
		elif side == 3: p = Vector2(f.max_x + 1.0 + t * reach, r.randf_range(f.min_z - 40.0, f.max_z + 20.0))
		if inside.call(p, 0.5): continue
		var h := f.height_at(p.x, p.y)
		if h < Field.WATER_Y + 0.7: continue
		var n := _wood.get_noise_2d(p.x * 1.6 + 200.0, p.y * 1.6)
		if n > 0.05 or h > 14.0 and n > -0.1:
			_tree(f, _kind_at(p, r, true), p, r.randf_range(0.8, 1.35), r)
		elif r.randf() < 0.1: _tree(f, ["olive", "oak", "pine", "cypress"][r.randi() % 4], p, r.randf_range(0.8, 1.2), r)
		elif r.randf() < 0.55: _bush(f, ["maquis_0", "broom_0", "maquis_1"][r.randi() % 3], p, r.randf_range(0.7, 1.5), r)
		elif r.randf() < 0.12: rocks.append([r.randi_range(0, 1), _xf(f, p, r.randf_range(0.5, 1.6), r, true)])
	# olive groves, planted square, and a line of cypresses by some of them
	for g in 7:
		var c := Vector2(r.randf_range(f.min_x - 30.0, f.max_x + 30.0), f.min_z - r.randf_range(14.0, 60.0))
		if g >= 4: c = Vector2((f.min_x - r.randf_range(16.0, 50.0)) if g % 2 else (f.max_x + r.randf_range(16.0, 50.0)), r.randf_range(f.min_z, f.max_z))
		var yaw := 0.3 + (g % 3) * 0.4
		for i in 5:
			for j in 4:
				var p := c + Vector2((i - 2) * 5.2, (j - 1.5) * 5.2).rotated(yaw) + Vector2(r.randf_range(-0.4, 0.4), r.randf_range(-0.4, 0.4))
				if inside.call(p, 1.0) or f.height_at(p.x, p.y) < Field.WATER_Y + 0.9 or r.randf() < 0.1: continue
				_tree(f, "olive", p, r.randf_range(0.85, 1.05), r)
		if g % 2 == 0:
			for i in 6:
				var p := c + Vector2((i - 2.5) * 3.4, 12.5).rotated(yaw)
				if inside.call(p, 1.0): continue
				_tree(f, "cypress", p, r.randf_range(0.8, 1.1), r)

# ------------------------------------------------------------------ meshes from the prop models

## the leaf materials in use, and the orders they give way to: [texture of marks, columns and rows]
static var leafy: Array[ShaderMaterial] = []
static var orders: Array = []
static func heed_orders(m: ShaderMaterial) -> void:
	if orders.is_empty(): return
	m.set_shader_parameter("cell_tex", orders[0])
	m.set_shader_parameter("cell_map", orders[1])

## each kind's leaves: colour, the colour of the young leaves outside, how much it sways
const LEAF_LOOK := {
	"olive": [Color(0.98, 0.98, 0.9), Color(1.0, 1.0, 0.92), 1.0],
	"oak": [Color(1.05, 0.92, 0.82), Color(1.0, 0.98, 0.8), 0.7],
	"pine": [Color(1.15, 0.98, 0.88), Color(1.0, 0.98, 0.78), 0.8],
	"cypress": [Color(1.05, 1.0, 0.86), Color(0.95, 0.95, 0.8), 0.9],
	"maquis": [Color(1.1, 0.95, 0.8), Color(1.0, 0.97, 0.76), 0.4],
	"broom": [Color(1.35, 1.25, 0.8), Color(1.0, 0.97, 0.7), 0.5],
	"gold": [Color(2.1, 1.25, 0.45), Color(1.0, 0.95, 0.7), 0.7],
	"rust": [Color(2.0, 0.78, 0.36), Color(1.0, 0.92, 0.72), 0.7],
	"dark": [Color(0.72, 0.8, 0.78), Color(0.95, 1.0, 0.84), 0.8],
}

## a mesh from a .glb by its node name, with leaf surfaces given the foliage shader
static func model(path: String, node := "") -> Mesh:
	var key := path + ":" + node
	if _mesh_cache.has(key): return _mesh_cache[key]
	if not ResourceLoader.exists(path): return null
	var ps: PackedScene = load(path)
	var root := ps.instantiate()
	var mi := _find_mesh(root, node.get_slice("#", 0))
	var mesh: Mesh = null
	if mi:
		mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			var m := mi.get_active_material(s)
			mesh.surface_set_material(s, _prop_material(m, node.get_slice("#", 1) if "#" in node else ""))
	root.free()
	_mesh_cache[key] = mesh
	return mesh

static func _find_mesh(n: Node, node: String) -> MeshInstance3D:
	if n is MeshInstance3D and (node == "" or n.name == node or n.get_parent().name == node): return n
	for ch in n.get_children():
		var m := _find_mesh(ch, node)
		if m: return m
	return null

static func _prop_material(m: Material, turned := "") -> Material:
	if not (m is BaseMaterial3D): return m
	var bm: BaseMaterial3D = m
	var nm := bm.resource_name.to_lower()
	if nm.begins_with("leaves"):
		if turned != "": nm += "#" + turned
		if _mat_cache.has(nm): return _mat_cache[nm]
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://view/foliage.gdshader")
		leafy.append(sm)
		heed_orders(sm)
		sm.set_shader_parameter("leaves", bm.albedo_texture)
		var look: Array = LEAF_LOOK.get(turned if turned != "" else nm.trim_prefix("leaves_"), LEAF_LOOK.oak)
		sm.set_shader_parameter("tint", look[0])
		sm.set_shader_parameter("sun_tint", look[1])
		sm.set_shader_parameter("sway", look[2])
		_mat_cache[nm] = sm
		return sm
	if nm.contains("bark"):
		# trunks fade with the leaves where they would stand in front of the fight
		if _mat_cache.has(nm): return _mat_cache[nm]
		var bk := ShaderMaterial.new()
		bk.shader = preload("res://view/bark.gdshader")
		leafy.append(bk)
		heed_orders(bk)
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

static func _rock_multis(f: Field, rocks: Array) -> void:
	for v in 2:
		var xf: Array = []
		for t in rocks:
			if t[0] == v: xf.append(t[1])
		_multi(f, model(PROPS + "rocks.glb", "rock_%d" % v), xf, true, 0.0, "Rocks%d" % v)

## loose stones: twenty little faces each, thousands of them for one draw
static func _stone_multi(f: Field, xf: Array[Transform3D]) -> void:
	if not _mesh_cache.has("stone"):
		var r := RandomNumberGenerator.new()
		r.seed = 8
		var sp := SphereMesh.new()
		sp.radius = 1.0; sp.height = 1.5
		sp.radial_segments = 6; sp.rings = 2
		var arr := sp.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var seen := {}
		for i in vs.size():
			var key := vs[i].snapped(Vector3.ONE * 0.01)
			if not seen.has(key): seen[key] = r.randf_range(0.72, 1.15)
			vs[i] = vs[i] * seen[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in arr[Mesh.ARRAY_INDEX]: st.add_vertex(vs[i])
		st.generate_normals()
		var m := st.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#b3a78e")
		mat.roughness = 0.95
		mat.metallic_specular = 0.2
		m.surface_set_material(0, mat)
		_mesh_cache.stone = m
	_multi(f, _mesh_cache.stone, xf, Field.quality >= 2, 0.0, "Stones")

# ------------------------------------------------------------------ grass

## a tuft: `blades` stalks, `segs` joints each (1 = a single spike), a flower head on some
static func _tuft(blades: int, segs: int, spread: float, h0: float, h1: float, w: float, head: bool) -> ArrayMesh:
	var key := "tuft%d_%d_%s" % [blades, segs, head]
	if _mesh_cache.has(key): return _mesh_cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = 99 + blades
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector3, side: float, t: float, sd: Vector3, hd: float) -> void:
		st.set_color(Color(hd, 0, 0))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(side, t))
		st.set_uv2(Vector2(sd.x, sd.z))
		st.add_vertex(p)
	for b in blades:
		var a := TAU * b / blades + r.randf_range(-0.5, 0.5)
		var out := Vector3(cos(a), 0, sin(a))
		var root := out * r.randf_range(0.02, spread)
		var lean := out.rotated(Vector3.UP, r.randf_range(-0.6, 0.6)) * r.randf_range(0.08, 0.3)
		var h := r.randf_range(h0, h1)
		var sd := Vector3(-sin(a + 0.5), 0, cos(a + 0.5))
		var at := func(t: float) -> Vector3: return root + lean * t * t + Vector3(0, h * t * (1.0 - 0.18 * t), 0)
		var ww := func(t: float) -> float: return w * (1.0 - t * 0.55)
		if segs == 1:
			for v: Array in [[-1.0, 0.0], [1.0, 0.0]]: put.call(at.call(0.0) + sd * v[0] * w, v[0], 0.0, sd, 0.0)
			put.call(at.call(1.0), 0.0, 1.0, sd, 0.0)
			continue
		var m: Vector3 = at.call(0.55)
		var q := [[at.call(0.0) - sd * w, -1.0, 0.0], [at.call(0.0) + sd * w, 1.0, 0.0], [m - sd * ww.call(0.55), -1.0, 0.55], [m + sd * ww.call(0.55), 1.0, 0.55], [at.call(1.0), 0.0, 1.0]]
		for i in [0, 1, 2, 1, 3, 2, 2, 3, 4]: put.call(q[i][0], q[i][1], q[i][2], sd, 0.0)
		if head and b % 2 == 0:
			var tip: Vector3 = at.call(1.0)
			var e := 0.026
			var x := Vector3(e, 0, 0); var z := Vector3(0, 0, e); var y := Vector3(0, e * 0.6, 0)
			for tri: Array in [[tip - x, tip + z, tip + y], [tip + z, tip + x, tip + y], [tip + x, tip - z, tip + y], [tip - z, tip - x, tip + y]]:
				for p: Vector3 in tri: put.call(p, 0.0, 1.0, sd, 1.0)
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh

## [near tufts, far tufts, flowers] for each Field.quality
const GRASS_N := [[3000, 3500, 0], [9000, 14000, 700], [20000, 30000, 1600]]
const NEAR_PATCH := 34.0
const FAR_PATCH := 96.0

static func _grass_patches(f: Field) -> void:
	f._grass.clear()
	var n: Array = GRASS_N[clampi(Field.quality, 0, 2)]
	_grass_patch(f, _tuft(9, 2, 0.24, 0.3, 0.62, 0.016, false), n[0], NEAR_PATCH, -1.0, 1.0, "GrassNear")
	_grass_patch(f, _tuft(9, 1, 0.42, 0.34, 0.66, 0.026, false), n[1], FAR_PATCH, -1.0, 1.15, "GrassFar")
	if n[2] > 0: _grass_patch(f, _tuft(4, 2, 0.12, 0.42, 0.7, 0.01, true), n[2], NEAR_PATCH, -1.0, 1.0, "Flowers", 1.0)

static func _grass_patch(f: Field, mesh: Mesh, count: int, size: float, inner: float, tall: float, name: String, kind := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var r := RandomNumberGenerator.new()
	r.seed = 5 + count
	# one tuft to a square, shaken about: even cover with no bald spots or heaps
	var side := int(ceil(sqrt(float(count))))
	var step := size / side
	for i in count:
		var p := Vector2((i % side + r.randf()) * step, (i / side + r.randf()) * step)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0, p.y)))
		mm.set_instance_custom_data(i, Color(r.randf_range(0.02, 0.95), r.randf_range(0.7, 1.3), kind, r.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = name
	mi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://view/grass.gdshader")
	sm.set_shader_parameter("patch_size", size)
	sm.set_shader_parameter("inner", inner)
	sm.set_shader_parameter("tall", tall)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(mi)
	f._grass.append([mi, size])
