class_name GroundLine
extends Node3D
## A broad dashed line lying on the ground from a man to the place he means to go, with a head on it. It keeps about the same
## width on the screen from any height, runs the way he'll go, and when he changes his mind it swings over to the new place.
## It is built again only while it swings.

const STEPS := 40
const SWING := 0.34              ## seconds, on the wall clock

var points := PackedVector2Array()     ## where it lies now
var ends := -1                         ## the cell it is making for
var strong := 1.0
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _k := 1.0
var _mesh := ImmediateMesh.new()
var _mat: ShaderMaterial
var _under: ShaderMaterial
var _field: Field
var _wide := 0.0
static var _shader: Shader
static var _ghost: Shader

const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never%s;
uniform vec4 dye : source_color = vec4(1.0);
uniform float wide = 0.5;
uniform float strong = 1.0;
uniform float dash = 3.0;
void vertex() { VERTEX += vec3(UV2.x, 0.0, UV2.y) * wide; }
void fragment() {
	float s = abs(UV.y);
	float at = fract((UV.x - TIME * 2.4) / dash);
	float cut = smoothstep(0.0, 0.05, at) * (1.0 - smoothstep(0.62, 0.67, at));
	float on = mix(cut, 1.0, COLOR.r);
	float rim = smoothstep(0.62, 0.72, s) * (1.0 - COLOR.r) + COLOR.g;
	ALBEDO = mix(dye.rgb, vec3(0.03, 0.02, 0.015), clamp(rim, 0.0, 1.0));
	ALPHA = on * strong * (1.0 - smoothstep(0.92, 1.0, s) * (1.0 - COLOR.r)) * %s;
}
"""

func _init(f: Field, dye: Color) -> void:
	_field = f
	if _shader == null:
		_shader = Shader.new(); _shader.code = CODE % ["", "0.95"]
		_ghost = Shader.new(); _ghost.code = CODE % [", depth_test_disabled", "0.85"]
	_mat = ShaderMaterial.new(); _mat.shader = _shader
	_under = ShaderMaterial.new(); _under.shader = _ghost
	_mat.next_pass = _under           # where men or trees stand in front of it, it can still be made out
	for m: ShaderMaterial in [_mat, _under]: m.set_shader_parameter("dye", dye); m.render_priority = 3
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -10, -20), Vector3(240, 40, 240))
	add_child(mi)
	visible = false

## one of them drawn once behind the curtain, so that the first real one doesn't hold the game up
static func warm(f: Field, stage: Node3D, at: Vector3) -> void:
	var l := GroundLine.new(f, Color.WHITE)
	stage.add_child(l)
	l.global_position = Vector3.ZERO
	l.aim(PackedVector2Array([Vector2(at.x, at.z), Vector2(at.x + 1.0, at.z), Vector2(at.x + 2.0, at.z)]), 0, true)

static func release() -> void: _shader = null; _ghost = null

func fade(k: float) -> void:
	if k == strong: return
	strong = k
	for m: ShaderMaterial in [_mat, _under]: m.set_shader_parameter("strong", k)

## along these places from now on. The first time, or `now`, it is simply there
func aim(road: PackedVector2Array, end: int, now := false) -> void:
	var to := _even(road)
	if to.is_empty(): visible = false; points.clear(); ends = -1; return
	ends = end
	if to == _to and visible: return
	_to = to
	if points.is_empty() or not visible or now: points = to; _k = 1.0; _draw_it()
	else: _from = points.duplicate(); _k = 0.0
	visible = true

func swinging() -> bool: return _k < 1.0

func _process(d: float) -> void:
	if not visible: return
	if _k < 1.0:
		_k = minf(1.0, _k + d / maxf(Engine.time_scale, 0.01) / SWING)
		var e := 1.0 - pow(1.0 - _k, 3.0)
		for i in STEPS: points[i] = _from[i].lerp(_to[i], e)
		_draw_it()
	var cam := get_viewport().get_camera_3d()
	if cam == null or points.is_empty(): return
	var mid := points[STEPS / 2]
	var w := snappedf(clampf(cam.global_position.distance_to(Vector3(mid.x, 2.0, mid.y)) * 0.0078, 0.3, 0.92), 0.02)
	if w != _wide:
		_wide = w
		for m: ShaderMaterial in [_mat, _under]: m.set_shader_parameter("wide", w); m.set_shader_parameter("dash", 1.2 + w * 3.4)

## corners rounded off, and then the same number of points at even distances
static func _even(road: PackedVector2Array) -> PackedVector2Array:
	if road.size() < 2: return PackedVector2Array()
	var p := road
	for turn in 2:
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1: q.append(p[i].lerp(p[i + 1], 0.25)); q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[-1])
		p = q
	var long := 0.0
	for i in p.size() - 1: long += p[i].distance_to(p[i + 1])
	var out := PackedVector2Array()
	var seg := 0
	var gone := 0.0
	for i in STEPS:
		var want := long * i / (STEPS - 1.0)
		while seg < p.size() - 2 and gone + p[seg].distance_to(p[seg + 1]) < want: gone += p[seg].distance_to(p[seg + 1]); seg += 1
		out.append(p[seg].lerp(p[seg + 1], clampf((want - gone) / maxf(p[seg].distance_to(p[seg + 1]), 0.001), 0.0, 1.0)))
	return out

func _at(p: Vector2) -> Vector3: return Vector3(p.x, maxf(_field.height_at(p.x, p.y), Field.WATER_Y) + 0.32, p.y)

func _draw_it() -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var at: Array[Vector3] = []
	var side: Array[Vector2] = []
	var long: Array[float] = []
	var far := 0.0
	for i in STEPS:
		at.append(_at(points[i]))
		var way := (points[mini(i + 1, STEPS - 1)] - points[maxi(i - 1, 0)]).normalized()
		side.append(Vector2(-way.y, way.x))
		if i: far += points[i].distance_to(points[i - 1])
		long.append(far)
	var last := STEPS - 1
	for i in STEPS - 1:
		if long[i] > far - 1.5: last = i; break
		for q: Array in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			_mesh.surface_set_color(Color(0, 0, 0, 1))
			_mesh.surface_set_uv(Vector2(long[q[0]], q[1]))
			_mesh.surface_set_uv2(side[q[0]] * float(q[1]))
			_mesh.surface_add_vertex(at[q[0]])
	# the head: a dark one, and his colour on top of it
	var way := (points[-1] - points[last]).normalized()
	var s := Vector2(-way.y, way.x)
	for dark: bool in [true, false]:
		var g := 0.55 if dark else 0.0
		for q: Vector2 in [Vector2(2.6 + g * 1.7, 0), Vector2(-1.4 - g, 2.1 + g * 1.5), Vector2(-1.4 - g, -2.1 - g * 1.5)]:
			_mesh.surface_set_color(Color(1, 1.0 if dark else 0.0, 0, 1))
			_mesh.surface_set_uv(Vector2.ZERO)
			_mesh.surface_set_uv2(way * q.x + s * q.y)
			_mesh.surface_add_vertex(at[-1] + Vector3(0, 0.02 if dark else 0.06, 0))
	_mesh.surface_end()
