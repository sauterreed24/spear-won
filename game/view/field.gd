class_name Field
extends Node3D
## The battlefield: a continuous terrain mesh shaped from the hex heights, the sea, placeholder trees and
## buildings, the soft hex grid, highlight overlays and the light for the chapter. Placeholder art for R2;
## R3 swaps in real ground materials and models behind the same calls.

const WATER_Y := 0.25
const STEP := 0.75   ## terrain mesh spacing in metres

var map: HexMap
var tod := "dawn"
var heights: PackedFloat32Array   ## per cell
var cols_c: Array[Color] = []     ## per cell
var terrain: MeshInstance3D
var grid: MeshInstance3D
var fans: Dictionary = {}         ## cell index -> draped hex mesh
var marks: Node3D
var fires: Dictionary = {}        ## cell index -> Node3D
var min_x: float; var max_x: float; var min_z: float; var max_z: float
var noise := FastNoiseLite.new()
var _ctr := PackedVector2Array()     ## cell centres
var _nb: Array[PackedInt32Array] = []  ## each cell and its neighbours
var sun: DirectionalLight3D
var env: WorldEnvironment

static func ter_color(t: String) -> Color:
	return Color.hex((int(DB.ter(t).col) << 8) | 0xff)

func build(m: HexMap, time_of_day := "dawn") -> void:
	map = m
	tod = time_of_day
	noise.seed = 7
	noise.frequency = 0.08
	heights.resize(map.cells.size())
	for c in map.cells:
		heights[c.i] = _cell_h(c)
		cols_c.append(_cell_col(c))
		_ctr.append(map.world(c))
		var nb := PackedInt32Array([c.i])
		for n in map.neighbors(c): nb.append(n.i)
		_nb.append(nb)
	var a := map.world(map.cells[0])
	var b := map.world(map.cells[map.cells.size() - 1])
	min_x = a.x - HexMap.HW; max_x = b.x + HexMap.HW
	min_z = a.y - HexMap.HR; max_z = b.y + HexMap.HR
	_build_terrain()
	_build_water()
	_build_grid()
	_build_props()
	_build_light()
	marks = Node3D.new()
	add_child(marks)

func _cell_h(c: Cell) -> float:
	var h := float(DB.ter(c.t).h)
	if c.t == "mount": h += 1.5
	return h

func _cell_col(c: Cell) -> Color:
	var col := ter_color(c.t)
	match c.t:
		"plain": col = Color("#c9b46e")
		"meadow": col = Color("#a3b45c")
		"farm": col = Color("#d5b453")
		"forest": col = Color("#6f7d3e")
		"hill": col = Color("#a9a167")
		"mount": col = Color("#a89c86")
		"sand": col = Color("#e8d5a5")
		"sea": col = Color("#c9b98f")
		"river", "ford": col = Color("#8f8a63")
		"road": col = Color("#cdb48a")
		"camp": col = Color("#b9a477")
		"fort": col = Color("#cdbf9f")
		"marsh": col = Color("#8e9a62")
	return col

## centre of a cell in the world, on the ground
func cell_pos(c: Cell) -> Vector3:
	var w := map.world(c)
	return Vector3(w.x, stand_h(c), w.y)

func stand_h(c: Cell) -> float:
	var w := map.world(c)
	return maxf(height_at(w.x, w.y), WATER_Y - 0.35)

## the cell under a world point (standard cube rounding)
func cell_at_world(x: float, z: float) -> Cell:
	var r := z / (1.5 * HexMap.HR)
	var q := x / HexMap.HW - r / 2.0
	var cx := q; var cz := r; var cy := -q - r
	var rx := roundf(cx); var ry := roundf(cy); var rz := roundf(cz)
	var dx := absf(rx - cx); var dy := absf(ry - cy); var dz := absf(rz - cz)
	if dx > dy and dx > dz: rx = -ry - rz
	elif dy > dz: ry = -rx - rz
	else: rz = -rx - ry
	return map.hex_at(int(rx), int(rz))

## the nearest real cell to any world point (clamped to the field)
func cell_near(x: float, z: float) -> Cell:
	var c := cell_at_world(x, z)
	if c: return c
	var row := clampi(roundi(z / (1.5 * HexMap.HR)), 0, map.rows - 1)
	var q := x / HexMap.HW - row / 2.0
	var col := clampi(roundi(q + (row - (row & 1)) / 2.0), 0, map.cols - 1)
	return map.at(col, row)

## terrain height at a world point: hex heights blended smoothly over the neighbours, plus a little noise
func height_at(x: float, z: float) -> float:
	var c := cell_near(x, z)
	var sw := 0.0
	var sh := 0.0
	var R := HexMap.HR * 1.55
	for i in _nb[c.i]:
		var w := _ctr[i]
		var d := sqrt((x - w.x) * (x - w.x) + (z - w.y) * (z - w.y))
		var k := maxf(0.0, 1.0 - d / R)
		k = k * k * k
		sw += k; sh += k * heights[i]
	var h := sh / maxf(sw, 1e-4)
	var rough := 0.12
	if c.t == "hill": rough = 0.5
	elif c.t == "mount": rough = 1.6
	elif c.water(): rough = 0.05
	return h + noise.get_noise_2d(x, z) * rough

func color_at(x: float, z: float) -> Color:
	var c := cell_near(x, z)
	var sw := 0.0
	var acc := Color(0, 0, 0, 0)
	var R := HexMap.HR * 1.2
	for i in _nb[c.i]:
		var w := _ctr[i]
		var d := sqrt((x - w.x) * (x - w.x) + (z - w.y) * (z - w.y))
		var k := maxf(0.0, 1.0 - d / R)
		k = k * k
		sw += k; acc += cols_c[i] * k
	var col := acc / maxf(sw, 1e-4)
	var nv := noise.get_noise_2d(x * 3.1, z * 3.1)
	return col.darkened(0.06 + nv * 0.08) if nv > 0 else col.lightened(-nv * 0.06)

func _build_terrain() -> void:
	# fine spacing over the field, growing steps beyond it so the land reaches the horizon cheaply
	var xs := _axis(min_x, max_x)
	var zs := _axis(min_z, max_z)
	var nx := xs.size()
	var nz := zs.size()
	var verts := PackedVector3Array(); verts.resize(nx * nz)
	var colors := PackedColorArray(); colors.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := xs[i]
			var z := zs[j]
			var inside := x >= min_x and x <= max_x and z >= min_z and z <= max_z
			var h := height_at(x, z)
			var col := color_at(x, z)
			if not inside:
				# beyond the field the land rolls away into low hills, and the sea keeps going
				var cx := clampf(x, min_x + 0.1, max_x - 0.1)
				var cz := clampf(z, min_z + 0.1, max_z - 0.1)
				var out_d := Vector2(x - cx, z - cz).length()
				var cc := cell_near(cx, cz)
				var k := smoothstep(0.0, 14.0, out_d)
				if cc.water():
					h = lerpf(h, -4.0, k)
				else:
					var land := 1.4 + (noise.get_noise_2d(x * 0.35, z * 0.35) + 0.4) * 5.0 + out_d * 0.08
					h = lerpf(h, land, k)
					col = col.lerp(Color("#b5a56c").lerp(Color("#8f9a58"), clampf(noise.get_noise_2d(x * 0.2, z * 0.2) + 0.5, 0, 1)), k * 0.7)
			verts[j * nx + i] = Vector3(x, h, z)
			colors[j * nx + i] = col
	var idx := PackedInt32Array()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in verts.size():
		st.set_color(colors[k])
		st.add_vertex(verts[k])
	for k in idx: st.add_index(k)
	st.generate_normals()
	terrain = MeshInstance3D.new()
	terrain.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	terrain.material_override = m
	add_child(terrain)

func _axis(a: float, b: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var inner := 6.0
	var v := a - inner
	while v <= b + inner:
		out.append(v); v += STEP
	var step := STEP
	v = out[out.size() - 1]
	while v < b + 220.0:
		step *= 1.18; v += step; out.append(v)
	var lo := PackedFloat32Array()
	step = STEP
	v = out[0]
	while v > a - 220.0:
		step *= 1.18; v -= step; lo.append(v)
	lo.reverse()
	lo.append_array(out)
	return lo

func _build_water() -> void:
	var w := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(max_x - min_x + 440, max_z - min_z + 440)
	p.subdivide_width = 1; p.subdivide_depth = 1
	w.mesh = p
	w.position = Vector3((min_x + max_x) / 2, WATER_Y, (min_z + max_z) / 2)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/water.gdshader")
	w.material_override = sm
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)

## a hex draped on the ground, shrunk a little so neighbours read apart
func fan(c: Cell) -> Mesh:
	if fans.has(c.i): return fans[c.i]
	var ctr := map.world(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	var rings := 3
	var R := HexMap.HR * 0.94
	for i in 6:
		var a0 := deg_to_rad(60 * i - 30)
		var a1 := deg_to_rad(60 * (i + 1) - 30)
		for ring in rings:
			var f0 := float(ring) / rings
			var f1 := float(ring + 1) / rings
			var p00 := Vector2(cos(a0), sin(a0)) * R * f0
			var p01 := Vector2(cos(a1), sin(a1)) * R * f0
			var p10 := Vector2(cos(a0), sin(a0)) * R * f1
			var p11 := Vector2(cos(a1), sin(a1)) * R * f1
			for tri in [[p00, p10, p11], [p00, p11, p01]]:
				if ring == 0 and tri[1] == p11 and tri[2] == p01: continue
				for v in tri:
					var vv: Vector2 = v
					var x := ctr.x + vv.x; var z := ctr.y + vv.y
					st.set_uv(Vector2(vv.length() / R, 0))
					st.add_vertex(Vector3(x, maxf(height_at(x, z), WATER_Y) + 0.07, z))
	var mesh := st.commit()
	fans[c.i] = mesh
	return mesh

func _build_grid() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wid := 0.07
	for c in map.cells:
		if c.t == "sea" or c.t == "mount": continue
		var ctr := map.world(c)
		for i in 3:   # three edges per cell, the rest belong to neighbours
			var a0 := deg_to_rad(60 * i - 30)
			var a1 := deg_to_rad(60 * (i + 1) - 30)
			var p0 := ctr + Vector2(cos(a0), sin(a0)) * HexMap.HR
			var p1 := ctr + Vector2(cos(a1), sin(a1)) * HexMap.HR
			var dir := (p1 - p0).normalized()
			var nrm := Vector2(-dir.y, dir.x) * wid
			var seg := 4
			for s in seg:
				var q0 := p0.lerp(p1, float(s) / seg)
				var q1 := p0.lerp(p1, float(s + 1) / seg)
				var y0 := maxf(height_at(q0.x, q0.y), WATER_Y) + 0.05
				var y1 := maxf(height_at(q1.x, q1.y), WATER_Y) + 0.05
				var A := Vector3(q0.x - nrm.x, y0, q0.y - nrm.y); var B := Vector3(q0.x + nrm.x, y0, q0.y + nrm.y)
				var C := Vector3(q1.x - nrm.x, y1, q1.y - nrm.y); var D := Vector3(q1.x + nrm.x, y1, q1.y + nrm.y)
				for v in [A, B, C, B, D, C]: st.add_vertex(v)
	grid = MeshInstance3D.new()
	grid.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.15, 0.1, 0.05, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	grid.material_override = m
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grid)

func _rng_for(c: Cell) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = c.i * 7919 + 13
	return r

func _build_props() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var crown_cols: Array[Color] = []
	var grass: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for c in map.cells:
		var r := _rng_for(c)
		var ctr := map.world(c)
		match c.t:
			"forest":
				for k in 4 + r.randi_range(0, 2):
					# trees stand round the edge of the hex so the company inside stays visible
					var a := r.randf() * TAU
					var off := Vector2(cos(a), sin(a)) * r.randf_range(1.5, 2.1)
					var p := ctr + off
					var y := height_at(p.x, p.y)
					var s := r.randf_range(0.7, 1.05)
					trunks.append(Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(p.x, y + 1.0 * s, p.y)))
					crowns.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s * 1.1, s * r.randf_range(0.9, 1.3), s * 1.1)), Vector3(p.x, y + 2.9 * s, p.y)))
					crown_cols.append(Color("#56662f").lerp(Color("#7d8d48"), r.randf()))
			"meadow", "plain", "farm", "hill":
				var n := 6 if c.t == "meadow" else 3
				for k in n:
					var p := ctr + Vector2(r.randf_range(-2.0, 2.0), r.randf_range(-2.0, 2.0))
					var y := height_at(p.x, p.y)
					var s := r.randf_range(0.6, 1.2)
					grass.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), Vector3(p.x, y, p.y)))
				if c.t == "hill":
					for k in 2:
						var p := ctr + Vector2(r.randf_range(-1.8, 1.8), r.randf_range(-1.8, 1.8))
						var s := r.randf_range(0.4, 0.9)
						rocks.append(Transform3D(Basis(Vector3(r.randf(), 1, r.randf()).normalized(), r.randf() * TAU).scaled(Vector3(s * 1.3, s, s)), Vector3(p.x, height_at(p.x, p.y), p.y)))
			"mount":
				for k in 3:
					var p := ctr + Vector2(r.randf_range(-1.8, 1.8), r.randf_range(-1.8, 1.8))
					var s := r.randf_range(0.9, 1.8)
					rocks.append(Transform3D(Basis(Vector3(r.randf(), 1, r.randf()).normalized(), r.randf() * TAU).scaled(Vector3(s * 1.3, s, s)), Vector3(p.x, height_at(p.x, p.y), p.y)))
			"fort": _fort(c)
			"camp": _camp(c)
			"town", "temple", "ruin": _house(c)
	var trunk := CylinderMesh.new(); trunk.top_radius = 0.12; trunk.bottom_radius = 0.2; trunk.height = 2.0; trunk.radial_segments = 6
	_multi(trunk, trunks, UnitNode.mat(Color("#5a4030")))
	var crown := SphereMesh.new(); crown.radius = 1.3; crown.height = 2.4; crown.radial_segments = 8; crown.rings = 5
	_multi(crown, crowns, null, crown_cols)
	var tuft := CylinderMesh.new(); tuft.top_radius = 0.0; tuft.bottom_radius = 0.35; tuft.height = 0.6; tuft.radial_segments = 5
	_multi(tuft, grass, UnitNode.mat(Color("#9aa453")))
	var rock := SphereMesh.new(); rock.radius = 0.8; rock.height = 1.2; rock.radial_segments = 6; rock.rings = 3
	_multi(rock, rocks, UnitNode.mat(Color("#b0a58e")))

func _multi(mesh: Mesh, xf: Array[Transform3D], m: Material, cols: Array[Color] = []) -> void:
	if xf.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors: mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if m: mi.material_override = m
	else:
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.roughness = 0.9
		mi.material_override = sm
	add_child(mi)

func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, rot := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation.y = rot
	mi.material_override = UnitNode.mat(col)
	parent.add_child(mi)

func _fort(c: Cell) -> void:
	var n := Node3D.new()
	n.position = cell_pos(c)
	add_child(n)
	var stone := Color("#d8cbb0")
	if c.style == "punic": stone = Color("#e6ddc8")
	# a low wall round the hex with a gap at the front, and a tower
	for i in 6:
		if i == 1: continue
		var a := deg_to_rad(60 * i)
		var p := Vector3(sin(a), 0, cos(a)) * 2.15
		_box(n, Vector3(2.4, 1.4, 0.45), p + Vector3(0, 0.7, 0), stone, a)
	_box(n, Vector3(1.4, 3.6, 1.4), Vector3(-1.3, 1.8, -1.0), stone.darkened(0.05))
	if c.own != "":
		var pole := MeshInstance3D.new()
		var cy := CylinderMesh.new(); cy.top_radius = 0.04; cy.bottom_radius = 0.04; cy.height = 3.0
		pole.mesh = cy; pole.position = Vector3(-1.3, 5.0, -1.0); pole.material_override = UnitNode.mat(UnitNode.WOOD)
		n.add_child(pole)
		_box(n, Vector3(0.05, 0.7, 1.1), Vector3(-1.3, 6.0, -0.45), UnitNode.fac_color(c.own))

func _camp(c: Cell) -> void:
	var n := Node3D.new()
	n.position = cell_pos(c)
	add_child(n)
	var r := _rng_for(c)
	for k in 3:
		var t := MeshInstance3D.new()
		var pr := PrismMesh.new(); pr.size = Vector3(1.1, 1.0, 1.4)
		t.mesh = pr
		var a := deg_to_rad(120 * k + 90 + r.randf_range(-15, 15))
		t.position = Vector3(sin(a) * 1.95, 0.5, cos(a) * 1.95)
		t.rotation.y = a
		t.material_override = UnitNode.mat(Color("#e2d6b8"))
		n.add_child(t)
	if c.own != "": _box(n, Vector3(0.05, 0.6, 0.9), Vector3(1.6, 3.0, -1.0), UnitNode.fac_color(c.own))

func _house(c: Cell) -> void:
	var n := Node3D.new()
	n.position = cell_pos(c)
	add_child(n)
	var r := _rng_for(c)
	for k in 3:
		var a := deg_to_rad(120 * k + 30)
		var p := Vector3(sin(a) * 1.8, 0, cos(a) * 1.8)
		_box(n, Vector3(1.2, 1.2, 1.1), p + Vector3(0, 0.6, 0), Color("#e8dfca"), a)

func _build_light() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	match tod:
		"dawn":
			# low peach sun from the sea side, cool blue-grey shadows, a little mist
			sun.rotation_degrees = Vector3(-34, 205, 0)
			sun.light_color = Color("#ffcfa4")
			sun.light_energy = 1.3
			sun.shadow_opacity = 0.75
			sm.sky_top_color = Color("#5d7fa8")
			sm.sky_horizon_color = Color("#f0c4a0")
			sm.ground_horizon_color = Color("#d8b898")
			sm.ground_bottom_color = Color("#6a5a50")
			e.ambient_light_color = Color("#8fa2c0")
			e.fog_light_color = Color("#e8c8b0")
		_:
			sun.rotation_degrees = Vector3(-60, 150, 0)
			sun.light_color = Color("#fff4e0")
			sun.light_energy = 1.5
			sm.sky_top_color = Color("#4f86c6")
			sm.sky_horizon_color = Color("#c8dbe8")
			e.ambient_light_color = Color("#a0b4c8")
			e.fog_light_color = Color("#d8e0e8")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.fog_enabled = true
	e.fog_density = 0.0025
	e.fog_sky_affect = 0.3
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.05
	e.ssao_enabled = true
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.04
	env = WorldEnvironment.new()
	env.environment = e
	add_child(env)
	add_child(sun)

# ---------------------------------------------------------------- overlays

const MARK_COLS := {
	"move": Color(0.3, 0.6, 1.0, 0.42),
	"reach": Color(1.0, 0.35, 0.25, 0.16),
	"target": Color(1.0, 0.25, 0.2, 0.55),
	"path": Color(1.0, 0.85, 0.35, 0.5),
	"dest": Color(1.0, 0.85, 0.35, 0.7),
	"danger": Color(0.85, 0.15, 0.1, 0.22),
	"sel": Color(1.0, 0.95, 0.75, 0.45),
	"hover": Color(1.0, 1.0, 1.0, 0.25),
	"intent": Color(1.0, 0.45, 0.1, 0.5),
}
var _mark_mats := {}

func _mark_mat(kind: String) -> StandardMaterial3D:
	if _mark_mats.has(kind): return _mark_mats[kind]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = MARK_COLS[kind]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	m.no_depth_test = false
	_mark_mats[kind] = m
	return m

func clear_marks(layer := "") -> void:
	for ch in marks.get_children():
		if layer == "" or ch.get_meta("layer", "") == layer:
			ch.queue_free()
			marks.remove_child(ch)

func mark(c: Cell, kind: String, layer := "sel") -> void:
	if not c: return
	var mi := MeshInstance3D.new()
	mi.mesh = fan(c)
	mi.material_override = _mark_mat(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("layer", layer)
	marks.add_child(mi)

func set_fire(c: Cell, n: int) -> void:
	if n <= 0:
		if fires.has(c.i): fires[c.i].queue_free(); fires.erase(c.i)
		return
	if fires.has(c.i): return
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.direction = Vector3.UP
	p.spread = 15
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.5
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.0
	var q := QuadMesh.new(); q.size = Vector2(0.8, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.8, 0.3, 0.9))
	g.set_color(1, Color(0.6, 0.1, 0.0, 0.0))
	p.color_ramp = g
	p.position = cell_pos(c) + Vector3(0, 0.5, 0)
	add_child(p)
	fires[c.i] = p

## the point where a screen ray meets the ground
func ray_ground(from: Vector3, dir: Vector3) -> Vector3:
	var t := 0.0
	var prev := from
	for i in 1200:
		t += 0.4
		var p := from + dir * t
		var h := maxf(height_at(p.x, p.z), WATER_Y)
		if p.y <= h:
			# refine between prev and p
			var lo := t - 0.4
			var hi := t
			for k in 8:
				var mid := (lo + hi) / 2
				var pm := from + dir * mid
				if pm.y <= maxf(height_at(pm.x, pm.z), WATER_Y): hi = mid
				else: lo = mid
			return from + dir * hi
		prev = p
	return Vector3.INF
