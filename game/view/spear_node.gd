class_name SpearNode
extends Node3D
## The king's spear on the field: as long as a sarissa, thrown point first, standing in the ground with a pennant
## near the butt. The pennant is plain linen until a company takes it, then Macedon's purple or the enemy's red, torn
## and hanging. The whole thing is one mesh and one draw (spear.gdshader). It grows as the eye draws away from it, so
## it can be found from the top of the sky, and its cloth always flies more or less across the view.

const LONG := 5.4            ## metres of it above the ground
const DEEP := 0.45           ## and below
const TIED := 4.55           ## where the pennant's top corner is
const LINEN := [Color("#ece0c2"), Color("#b98a4a")]
const OURS := [Color("#6b2f92"), Color("#e8b445")]
const THEIRS := [Color("#bf2a22"), Color("#5a1512")]

static var _mesh: ArrayMesh
static var _shader: Shader

var own := ""
var ours: Array = OURS     ## our cloth and its edge
var _m: ShaderMaterial
var _body: MeshInstance3D
var _hang := 0.35
var _q := 0.0                ## seconds since it struck; quivering while under 2
var _quiver := false
var _flying := false
var _lean := Vector3(0.13, 0, 0.09)
var _wind := Vector2(1, 0)
var _turn: Tween

static func make() -> SpearNode:
	var n := SpearNode.new()
	n.name = "Spear"
	if _shader == null: _shader = load("res://view/spear.gdshader")
	if _mesh == null: _mesh = _build()
	n._m = ShaderMaterial.new()
	n._m.shader = _shader
	n._m.set_shader_parameter("set_at", TIED)
	n._m.set_shader_parameter("earth", Fx.earth.darkened(0.25))
	n._m.set_shader_parameter("fill", Crowd.fill)
	n._body = MeshInstance3D.new()
	n._body.mesh = _mesh
	n._body.material_override = n._m
	n._body.custom_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 20, 18))
	n._body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.add_child(n._body)
	n._dress(LINEN, 0.0, 0.0)
	n._hang_to(0.12)
	return n

## called with the rest of the shared resources before the engine shuts down
static func release() -> void:
	_mesh = null; _shader = null

func _dress(cols: Array, torn: float, star: float) -> void:
	_m.set_shader_parameter("dye", cols[0]); _m.set_shader_parameter("trim", cols[1])
	_m.set_shader_parameter("torn", torn); _m.set_shader_parameter("star", star)

func _hang_to(v: float) -> void:
	_hang = v
	_m.set_shader_parameter("hang", v)

func _rest() -> float: return 1.02 if own == "B" else 0.12

## standing there already
func stand(at: Vector3) -> void:
	_flying = false
	_quiver = false
	position = at
	_body.rotation = _lean
	_m.set_shader_parameter("buried", 1.0)
	_m.set_shader_parameter("bend", Vector2.ZERO)
	visible = true

## thrown from one place to another. `from` is the hand that throws it, `to` the ground it lands on
func fly(from: Vector3, to: Vector3, secs: float) -> void:
	visible = true
	_flying = true
	_quiver = false
	_m.set_shader_parameter("buried", 0.0)
	_m.set_shader_parameter("bend", Vector2.ZERO)
	var had := _hang
	var gap := from.distance_to(to)
	var arc := clampf(gap * 0.3, 2.5, 9.0)
	var t := 0.0
	Audio.sfx("spear_throw", from)
	Audio.sfx("spear_hum", from)
	while t < 1.0 and is_inside_tree() and _flying:
		t = minf(1.0, t + get_process_delta_time() / maxf(secs, 0.05))
		position = from.lerp(to, t) + Vector3(0, 4.0 * arc * t * (1.0 - t), 0)
		var way := (to - from) + Vector3(0, 4.0 * arc * (1.0 - 2.0 * t), 0)
		_body.basis = _along(way)
		_hang_to(lerpf(had, -1.45, minf(1.0, t * 5.0)))
		# its middle rides the arc until the point is nearly down
		_body.position = -_body.basis.y * LONG * 0.5 * (1.0 - smoothstep(0.75, 1.0, t))
		await get_tree().process_frame
	if not is_inside_tree(): return
	_flying = false
	_body.position = Vector3.ZERO
	position = to
	# it leans back the way it came
	var back := from - to
	back.y = 0
	back = back.normalized() if back.length() > 0.1 else Vector3.BACK
	_lean = Vector3(back.z, 0, -back.x) * 0.2
	var land := _body.quaternion
	_body.rotation = _lean
	var up := _body.quaternion
	_m.set_shader_parameter("buried", 1.0)
	_q = 0.0
	_quiver = true
	Audio.sfx("spear_land", to)
	var fx := Fx.of(self)
	fx.dust(to, 13.0, 0.5, 1.15, 1.6)
	fx.clods(to + Vector3(0, 0.1, 0), 9.0, 4.4, 0.0, Fx.earth.darkened(0.55))
	Fx.shake(self, 0.3, to)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(k: float) -> void: _body.quaternion = land.slerp(up, k), 0.0, 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(_hang_to, _hang, _rest(), 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished

## -y, the point, along the way it is going
static func _along(way: Vector3) -> Basis:
	var y := -way.normalized()
	var x := y.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Basis(x, y, x.cross(y))

## who holds it: "" nobody yet, "A" us, "B" the enemy. The old cloth drops, the new one goes up
func set_own(side: String) -> void:
	if side == own: return
	own = side
	var cols: Array = {"A": ours, "B": THEIRS}.get(side, LINEN)
	var torn := 1.0 if side == "B" else 0.0
	var star := 1.0 if side == "A" else 0.0
	if _turn: _turn.kill()
	if not is_inside_tree(): _dress(cols, torn, star); _hang_to(_rest()); return
	_turn = create_tween()
	_turn.tween_method(_hang_to, _hang, 1.5, 0.28).set_ease(Tween.EASE_IN)
	_turn.tween_callback(func() -> void:
		_dress(cols, torn, star)
		_q = 1.1; _quiver = true
		Fx.of(self).dust(global_position, 4.0, 0.6, 0.9, 1.2))
	_turn.tween_method(_hang_to, 1.5, _rest(), 0.55).set_trans(Tween.TRANS_BACK if side != "B" else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## how much larger than life it is drawn at this distance: [height, girth, cloth]
static func size_at(d: float) -> Vector3:
	var k := smoothstep(14.0, 84.0, d)
	return Vector3(lerpf(0.8, 2.5, k), lerpf(1.0, 5.6, k), lerpf(0.9, 4.0, k))

## the top of the butt as an eye at `from` sees it, leaning as it leans and as tall as it is drawn from there
func top(from: Vector3) -> Vector3:
	return _body.global_transform * Vector3(0, LONG * size_at(from.distance_to(global_position)).x, 0)

var choosing := false        ## the player has a company or an aim in hand
var _rolled := 0.0

func _process(d: float) -> void:
	if _quiver:
		_q += d
		var a := exp(-_q * 2.6) * 0.62
		_m.set_shader_parameter("bend", Vector2(sin(_q * 34.0), sin(_q * 29.0 + 0.8) * 0.4) * a)
		if _q > 2.2: _quiver = false; _m.set_shader_parameter("bend", Vector2.ZERO)
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var s := size_at(cam.global_position.distance_to(global_position))
	# while a hex is being chosen the pennant is rolled in, or it would lie over the very ground in question
	_rolled = move_toward(_rolled, 1.0 if choosing and not _flying else 0.0, d * 5.0)
	s.z = lerpf(s.z, minf(s.z, 1.0), _rolled)
	_m.set_shader_parameter("tall", s.x); _m.set_shader_parameter("thick", s.y); _m.set_shader_parameter("flag", s.z)
	# theirs hangs down the shaft close by, but it has to be found from above too, so the wind gets under it there
	if own == "B" and not (_turn and _turn.is_running()): _hang_to(lerpf(_rest(), 0.4, smoothstep(18.0, 40.0, cam.global_position.distance_to(global_position))))
	# across the view, a little toward the eye, and it swings round lazily when the view turns
	var r := cam.global_basis.x * 0.94 + cam.global_basis.z * 0.3
	var flat := _body.global_basis.inverse() * Vector3(r.x, 0, r.z).normalized()
	var w := Vector2(flat.x, flat.z)
	if w.length() < 0.1: return
	_wind = w.normalized() if _flying else _wind.lerp(w.normalized(), 1.0 - exp(-d * 2.5)).normalized()
	if not _wind.is_finite() or _wind == Vector2.ZERO: _wind = Vector2(1, 0)
	_m.set_shader_parameter("wind", _wind)

static func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# turned pieces: (height, radius), part
	var turned := func(rings: Array, sides: int, part: float) -> void:
		for i in rings.size() - 1:
			for k in sides:
				for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
					var g: Vector2 = rings[q[0]]
					var a := TAU * float(q[1]) / sides
					st.set_normal(Vector3(cos(a), 0.15, sin(a)).normalized())
					st.set_uv(Vector2(float(q[1]) / sides, g.x / LONG)); st.set_uv2(Vector2(part, 0))
					st.add_vertex(Vector3(cos(a) * g.y, g.x, sin(a) * g.y))
	turned.call([Vector2(0.42, 0.024), Vector2(1.8, 0.026), Vector2(3.4, 0.024), Vector2(LONG - 0.42, 0.019)], 7, 0.0)
	# the leaf of the point, most of it in the ground, and its socket
	turned.call([Vector2(-DEEP, 0.0), Vector2(-0.18, 0.055), Vector2(-0.02, 0.062), Vector2(0.12, 0.03), Vector2(0.16, 0.036), Vector2(0.42, 0.028)], 6, 1.0)
	# the spike on the butt
	turned.call([Vector2(LONG - 0.46, 0.022), Vector2(LONG - 0.42, 0.042), Vector2(LONG - 0.36, 0.03), Vector2(LONG - 0.3, 0.046), Vector2(LONG - 0.22, 0.034), Vector2(LONG, 0.0)], 6, 1.0)
	turned.call([Vector2(2.3, 0.031), Vector2(2.75, 0.031)], 7, 2.0)
	# earth thrown up round it
	for k in 9:
		var a := TAU * k / 9.0; var a2 := TAU * (k + 1) / 9.0
		var r := 0.32 + 0.1 * sin(k * 2.4); var r2 := 0.32 + 0.1 * sin((k + 1) % 9 * 2.4)
		var h := 0.12 + 0.05 * cos(k * 3.1); var h2 := 0.12 + 0.05 * cos((k + 1) % 9 * 3.1)
		var o := Vector3(cos(a) * r, -0.06, sin(a) * r); var o2 := Vector3(cos(a2) * r2, -0.06, sin(a2) * r2)
		var m := Vector3(cos(a) * 0.15, h, sin(a) * 0.15); var m2 := Vector3(cos(a2) * 0.15, h2, sin(a2) * 0.15)
		for q: Array in [[o, 0.2], [m, 1.0], [m2, 1.0], [o, 0.2], [m2, 1.0], [o2, 0.2], [m, 1.0], [Vector3(0, 0.02, 0), 0.0], [m2, 1.0]]:
			st.set_normal(((q[0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.2, 0)).normalized())
			st.set_uv(Vector2(q[1], 0)); st.set_uv2(Vector2(3, 0)); st.add_vertex(q[0])
	# the cloth: only its places matter, the shader hangs it
	for i in 14:
		for j in 5:
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(q[0] / 14.0, q[1] / 5.0)); st.set_uv2(Vector2(4, 0))
				st.add_vertex(Vector3(q[0] / 14.0, TIED - q[1] / 5.0, 0))
	return st.commit()
