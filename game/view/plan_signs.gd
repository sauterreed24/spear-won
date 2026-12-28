class_name PlanSigns
extends Node3D
## What the ground gives away about the enemy general's plan: birds up from a wood with men in it, dust behind a rise.
## And, once he has been read, the rings on the ground: gold round the one thing it all depends on, red round the place
## he wants us to come to.

const BIRDS := 22
const R := HexMap.HR

var field: Field
var _birds: MultiMeshInstance3D
var _bm: ShaderMaterial
var _since := 0.0
var _dust := Vector3.INF
var _next := 0.0
var _rings: Array[MeshInstance3D] = []
var _drawn := ""
var _sign := ""

static var _bird: ArrayMesh
static var _flock: Shader

var home: Node3D       ## the battle view, whose dust and clock this uses

func _init(f: Field, view: Node3D) -> void:
	field = f
	home = view
	name = "PlanSigns"

static func release() -> void: _bird = null; _flock = null

# ------------------------------------------------------------------ birds and dust

## `s` is Plan.sign_of: {} or {k, i}
func give(s: Dictionary) -> void:
	var key := "" if s.is_empty() else "%s%d" % [s.k, int(s.i)]
	if key == _sign: return
	_sign = key
	_dust = Vector3.INF
	if _birds: _birds.visible = false
	if s.is_empty(): return
	var at := field.cell_pos(field.map.cells[int(s.i)])
	if s.k == "dust": _dust = at; _next = 0.0
	else: put_up(at)

func put_up(at: Vector3) -> void:
	if _birds == null: _make_birds()
	_birds.position = at
	_since = 0.0
	_birds.visible = true

func _make_birds() -> void:
	if _bird == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# two swept wings and a body with a tail
		for s: float in [-1.0, 1.0]:
			for p: Array in [[Vector3(0, 0, 0.2), 0.0], [Vector3(s * 0.62, 0, -0.1), s], [Vector3(0, 0, -0.1), 0.0], [Vector3(0, 0, 0.2), 0.0], [Vector3(s * 0.4, 0, 0.16), s * 0.55], [Vector3(s * 0.62, 0, -0.1), s]]:
				st.set_uv(Vector2(p[1], 0)); st.add_vertex(p[0])
			for p: Vector3 in [Vector3(0, 0, 0.36), Vector3(s * 0.09, 0, 0.0), Vector3(0, 0, -0.42), Vector3(0, 0, -0.2), Vector3(s * 0.13, 0, -0.44), Vector3(0, 0, -0.42)]:
				st.set_uv(Vector2.ZERO); st.add_vertex(p)
		_bird = st.commit()
	if _flock == null: _flock = load("res://view/flock.gdshader")
	_bm = ShaderMaterial.new()
	_bm.shader = _flock
	_birds = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _bird
	mm.instance_count = BIRDS
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in BIRDS:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(float(i) / BIRDS, r.randf(), r.randf(), r.randf()))
	mm.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 18, 20))
	_birds.multimesh = mm
	_birds.material_override = _bm
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_birds)

func _process(d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if _birds and _birds.visible:
		_since += d
		_bm.set_shader_parameter("at", _since)
		if cam: _bm.set_shader_parameter("big", lerpf(1.0, 2.0, smoothstep(16.0, 60.0, cam.global_position.distance_to(_birds.position))))
	if _dust != Vector3.INF:
		_next -= d
		if _next <= 0.0:
			_next = randf_range(0.07, 0.13)
			_puff(_dust)

## men walking about where nobody can see them, on dry ground
func _puff(at: Vector3) -> void:
	var fx := Fx.of(home)
	var a := randf() * TAU
	var p := Fx.ground(at + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 2.8))
	# paler than any ground here, and carried up well over the rise
	fx.toss(p + Vector3(0, 0.5, 0), Vector3(randf_range(0.3, 0.9), randf_range(1.8, 4.2), randf_range(-0.2, 0.2)), Color(1.15, 1.04, 0.86, 1.0), randf_range(4.2, 7.0), randf_range(3.2, 4.6), randi() % 4, 0.0, 0.35)

# ------------------------------------------------------------------ the rings

## `list` is Plan.rings: [{i, r, what}]
func ring(list: Array) -> void:
	var key := str(list)
	if key == _drawn: return
	_drawn = key
	for m in _rings: m.queue_free()
	_rings.clear()
	for x: Dictionary in list: if int(x.i) >= 0: _rings.append(_draw(int(x.i), int(x.r), Color("#ffd25a") if x.what == "hinge" else Color("#ff5a3c")))

func rings() -> int: return _rings.size()

var _line: MeshInstance3D
var _line_of := ""

## his companies marked out on the ground, by the cells they stand on, while the player is making up his mind about them
func outline(cells: Array) -> void:
	var key := str(cells)
	if key == _line_of: return
	_line_of = key
	if _line: _line.queue_free(); _line = null
	if cells.is_empty(): return
	var on := {}
	for i in cells: on[int(i)] = field.map.cells[int(i)]
	_line = _lay(on, Color("#ff6a45"), true)
	_line.material_override.set_shader_parameter("glow", Color(1.0, 0.42, 0.27, 0.55))

## round each of these cells, for whoever puts it up to take away again
func hexes(cells: Array, col: Color, glow: float) -> MeshInstance3D:
	var on := {}
	for i in cells: on[int(i)] = field.map.cells[int(i)]
	var mi := _lay(on, col, true)
	mi.material_override.set_shader_parameter("glow", Color(col, glow))
	return mi

## the outer edge of every hex within r of a hex, laid on the ground
func _draw(i: int, r: int, col: Color) -> MeshInstance3D:
	var on := {}
	for h in field.map.within(field.map.cells[i], r): on[h.i] = h
	return _lay(on, col)

## the edge round a number of hexes, or round each of them (`each`)
func _lay(on: Dictionary, col: Color, each := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 1.0 if each else 1.06
	# in War the towns he wants lie among cliffs, and a broad ring drawn up the face of one is a red wall
	var near := 0.8 if field.war and not each else 0.42
	for h: Cell in on.values():
		var m := field.map.world(h)
		for k in 6:
			var a0 := deg_to_rad(60 * k - 30); var a1 := deg_to_rad(60 * (k + 1) - 30)
			var mid := (a0 + a1) * 0.5
			var beyond := field.cell_at_world(m.x + cos(mid) * HexMap.HW, m.y + sin(mid) * HexMap.HW)
			if not each and beyond and on.has(beyond.i): continue
			# five places along the side of the hex, each with a point inside and a point outside
			var at: Array[Vector3] = []
			for s in 5:
				var way := Vector2(cos(a0), sin(a0)).lerp(Vector2(cos(a1), sin(a1)), s / 4.0) * R
				# ...so there it lies level from its inner side to its outer
				var flat := maxf(field.height_at(m.x + way.x * near, m.y + way.y * near), field.height_at(m.x + way.x * far, m.y + way.y * far)) if field.war and not each else -INF
				for k2: float in [near, far]:
					var e := way * k2
					var x := m.x + e.x; var z := m.y + e.y
					at.append(Vector3(x, maxf(flat if flat > -INF else field.height_at(x, z), Field.WATER_Y) + 0.1, z))
			for s in 4:
				for q: int in [0, 1, 3, 0, 3, 2]:
					st.set_uv(Vector2(1, q % 2))
					st.add_vertex(at[s * 2 + q])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/unit_ring.gdshader")
	mat.set_shader_parameter("army", col)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## once behind the curtain, so nothing is made ready in the middle of a battle
func warm(at: Vector3) -> void:
	put_up(at)
	_since = 2.5
	_puff(at)

func warmed() -> void:
	if _birds: _birds.visible = false
	_sign = ""      # a battle taken up again had them over the right wood: the next give() puts them back
