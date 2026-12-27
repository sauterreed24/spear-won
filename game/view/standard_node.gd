class_name StandardNode
extends Node3D
## The enemy general's standard. It stands among his guard, leans toward whatever he can't stop looking at, and its two
## long ribbons fly the same way, so the look can be read from the height the game is played at. It grows as the eye
## draws away from it. When there's nothing on his mind it stands straight and the ribbons hang.

const LONG := 5.0            ## metres of it above the ground
const TIED := 4.2
const LEAN := 0.4            ## how far it leans, in radians
const FALL := 0.6            ## seconds from upright to the ground
const TURN := 3.4            ## how fast it swings round

static var _shader: Shader
static var _meshes := {}

var at: Vector3 = Vector3.INF      ## the spot he is looking at, or INF
var limp := 1.0
var low := 0.0                     ## 1 where it stands in a crush: it shrinks to a man's size, or it would hide who else is there
var _way := Vector3(0, 0, 1)       ## level, in the world
var _m: ShaderMaterial
var _body: MeshInstance3D
var _drop := 0.0                   ## seconds it has left to lie where it fell, and how long it lies in all
var _lies := 1.0

static func make(fac: String, dye: Color) -> StandardNode:
	var n := StandardNode.new()
	n.name = "Standard"
	if _shader == null: _shader = load("res://view/standard.gdshader")
	var top := fac if fac in ["car", "rom"] else ""
	if not _meshes.has(top): _meshes[top] = _build(top)
	n._m = ShaderMaterial.new()
	n._m.shader = _shader
	n._give("tie", TIED)
	n._give("dye", dye)
	n._give("fill", Crowd.fill)
	n._body = MeshInstance3D.new()
	n._body.mesh = _meshes[top]
	n._body.material_override = n._m
	n._body.custom_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 30, 28))
	n._body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.add_child(n._body)
	return n

static func release() -> void:
	_shader = null; _over = null; _meshes.clear()

static var _over: Shader           ## the same thing drawn thin over whatever stands in front of it
var _through: ShaderMaterial = null

func _give(what: String, x: Variant) -> void:
	_m.set_shader_parameter(what, x)
	if _through: _through.set_shader_parameter(what, x)

## among walls and towers the head of the pole and the ribbons are seen through them, faintly
func see_through(on: bool) -> void:
	if on == (_through != null): return
	if not on:
		_through = null
		_m.next_pass = null
		return
	if _over == null: _over = load("res://view/standard_over.gdshader")
	var had := {}
	for k: String in ["tie", "dye", "trim", "fill"]:
		var x: Variant = _m.get_shader_parameter(k)
		if x != null: had[k] = x
	_through = ShaderMaterial.new()
	_through.shader = _over
	for k: String in had: _through.set_shader_parameter(k, had[k])
	_m.next_pass = _through

## the plan is gone: the pole drops, the ribbons fall down it, and it's slow to come up again
func let_go(secs := 2.6) -> void: _drop = secs; _lies = secs

## already pointing, with no swing
func snap() -> void:
	var w := _want()
	if w != Vector3.ZERO: _way = w
	limp = 0.0 if w != Vector3.ZERO else 1.0
	_fly()

func _want() -> Vector3:
	if at == Vector3.INF: return Vector3.ZERO
	var d := at - global_position
	d.y = 0
	return d.normalized() if d.length() > 0.5 else Vector3.ZERO

## how large it is drawn at this distance: [height, girth, cloth]
static func size_at(d: float) -> Vector3:
	var k := smoothstep(10.0, 62.0, d)
	return Vector3(lerpf(0.86, 2.4, k), lerpf(1.0, 5.4, k), lerpf(0.62, 3.0, k))

func _process(d: float) -> void:
	var w := _want()
	_drop = maxf(0.0, _drop - d)
	if w != Vector3.ZERO and _drop <= 0.0:
		var a := atan2(_way.x, _way.z)
		var turn := angle_difference(a, atan2(w.x, w.z))
		a += turn * (1.0 - exp(-d * TURN))
		_way = Vector3(sin(a), 0, cos(a))
	limp = move_toward(limp, 0.0 if w != Vector3.ZERO and _drop <= 0.0 else 1.0, d * (1.1 if _drop <= 0.0 else 3.0))
	_fly()

func _fly() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var s := size_at(cam.global_position.distance_to(global_position)) * lerpf(1.0, 0.55, low)
		_give("tall", s.x); _give("thick", s.y); _give("flag", s.z)
	var side := Vector3.UP.cross(_way).normalized()
	_body.global_basis = Basis(side, LEAN * (1.0 - limp))
	var fell := 0.0
	if _drop > 0.0:
		# it goes over sideways, faster as it goes, and somebody has to pick it up again
		var gone := (_lies - _drop) / FALL
		var over := gone * gone if gone < 1.0 else 1.0 - 0.07 * sin(minf(1.0, (gone - 1.0) * 1.6) * PI)
		fell = minf(over, smoothstep(0.0, 0.9, _drop))
		_body.global_basis = Basis(_way, -1.32 * fell) * _body.global_basis
	var inv := _body.global_basis.inverse()
	_give("way", inv * _way)
	_give("sky", (inv * Vector3.UP).lerp(Vector3.UP, fell).normalized())      # on the ground the cloth lies along the pole
	_give("limp", limp)

static func _build(fac: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := func(a: Vector3, b: Vector3, rings: Array, sides: int, part: float) -> void:
		var y := (b - a)
		var up := y.normalized()
		var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
		var z := x.cross(up)
		for i in rings.size() - 1:
			for k in sides:
				for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
					var g: Vector2 = rings[q[0]]
					var t := TAU * float(q[1]) / sides
					var out := x * cos(t) + z * sin(t)
					st.set_normal(out); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2(part, 0))
					st.add_vertex(a + y * g.x + out * g.y)
	var disc := [Vector2(0, 0.0), Vector2(0.1, 1.0), Vector2(0.9, 1.0), Vector2(1, 0.0)]
	var round := func(r: float) -> Array: return disc.map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * r))
	tube.call(Vector3(0, -0.3, 0), Vector3(0, LONG, 0), [Vector2(0, 0.032), Vector2(1, 0.024)], 7, 0.0)
	tube.call(Vector3(0, LONG - 0.12, 0), Vector3(0, LONG + 0.08, 0), [Vector2(0, 0.024), Vector2(0.3, 0.07), Vector2(0.6, 0.05), Vector2(1, 0.02)], 8, 1.0)
	tube.call(Vector3(0, TIED - 0.07, 0), Vector3(0, TIED + 0.07, 0), [Vector2(0, 0.03), Vector2(0.2, 0.055), Vector2(0.8, 0.055), Vector2(1, 0.03)], 8, 1.0)
	match fac:
		"car":
			# the disc in the crescent, twice, set across each other, so it's the same sign from every side
			for turn: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
				var across := turn.cross(Vector3.UP)
				tube.call(Vector3(0, LONG + 0.36, 0) - turn * 0.04, Vector3(0, LONG + 0.36, 0) + turn * 0.04, round.call(0.17), 14, 1.0)
				for k in 10:
					var a0 := PI * (1.0 + k / 10.0); var a1 := PI * (1.0 + (k + 1) / 10.0)
					var c := Vector3(0, LONG + 0.42, 0)
					tube.call(c + across * cos(a0) * 0.32 + Vector3.UP * sin(a0) * 0.32, c + across * cos(a1) * 0.32 + Vector3.UP * sin(a1) * 0.32,
						[Vector2(0, 0.045 * sin(PI * (k + 0.2) / 10.2)), Vector2(1, 0.045 * sin(PI * (k + 1.0) / 10.2))], 6, 1.0)
		"rom":
			for k in 3: tube.call(Vector3(0, TIED - 0.5 - k * 0.34, -0.06), Vector3(0, TIED - 0.5 - k * 0.34, 0.06), round.call(0.15), 12, 1.0)
			tube.call(Vector3(0, LONG, 0), Vector3(0, LONG + 0.5, 0), [Vector2(0, 0.03), Vector2(0.35, 0.16), Vector2(0.7, 0.13), Vector2(1, 0.0)], 9, 1.0)
		_:
			tube.call(Vector3(0, LONG, 0), Vector3(0, LONG + 0.7, 0), [Vector2(0, 0.028), Vector2(0.12, 0.06), Vector2(0.22, 0.03), Vector2(0.45, 0.11), Vector2(1, 0.0)], 7, 1.0)
	# two ribbons: only their places matter, the shader flies them
	for w: float in [-1.0, 1.0]:
		for i in 18:
			for j in 2:
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					st.set_normal(Vector3.UP); st.set_uv(Vector2(q[0] / 18.0, q[1] / 2.0)); st.set_uv2(Vector2(2, w))
					st.add_vertex(Vector3(q[0] / 18.0, TIED, q[1] / 2.0 * 0.01 + w * 0.01))
	return st.commit()
