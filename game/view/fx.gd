class_name Fx
extends Node3D
## Dust, sparks, flights of arrows and what lies about afterwards. One of these serves a whole battlefield and
## lives under its Crowd. It keeps fixed pools (a ring: the oldest makes way for the newest), and the graphics
## card works out where everything has got to, so a battle's worth of dust is one draw and no script time.
##
##   Fx.burst(self, pos, "command")          gold ripple on the ground; also "rally", "dust", "impact", "arrows", "fire", "fear"
##   Fx.hit(self, pos, 1.0, true)            where blows land: dust, clods, sparks and a knock to the camera
##   await wait(Fx.volley(a, d, spd, fire))  a company's flight of missiles; gives back the seconds until it strikes
##   Fx.shake(self, 0.4)                     a knock to the camera, 0 to 1

const PUFFS := [420, 640, 900]
const SHAFTS := 420
const SHIELDS := 90
const GLOW := 4
const SPARK := 5
const FLAME := 6
const CLOD := 7
const GOLD := Color(1.0, 0.76, 0.3)

static var _here: Fx
static var _ring: Shader      ## kept, or it would be made ready again for every ring there is
## the colour of the ground's dust, sunlit; a field may set its own
static var earth := Color(0.86, 0.73, 0.54)

var _puffs: MultiMesh
var _puff := 0
var _shafts: MultiMesh
var _shaft := 0
var _litter: MultiMesh
var _shield := 0
var _mats: Array[ShaderMaterial] = []
var _shake := 0.0
var _shook := false
var _clock := 0.0
var _lit := false
var crowd: Crowd

## the battlefield's own Fx, made the first time anything needs it
static func of(parent: Node3D) -> Fx:
	var c: Crowd = UnitNode.field_crowd if is_instance_valid(UnitNode.field_crowd) and (UnitNode.field_crowd as Crowd).is_inside_tree() else null
	if is_instance_valid(_here) and not _here.is_queued_for_deletion() and _here.is_inside_tree() and _here.crowd == c: return _here
	_here = Fx.new()
	_here.crowd = c
	if c: c.add_child(_here)
	else: parent.add_child(_here)
	_here.top_level = true
	_here.global_transform = Transform3D()
	return _here

## called with the rest of the shared resources before the engine shuts down
static func release() -> void:
	_here = null
	_ring = null

static func ground(p: Vector3) -> Vector3:
	if UnitNode.field_height.is_valid(): p.y = float(UnitNode.field_height.call(p.x, p.z))
	return p

static func wet(p: Vector3) -> bool: return UnitNode.field_height.is_valid() and float(UnitNode.field_height.call(p.x, p.z)) < 0.24

func _init() -> void:
	name = "Fx"
	_puffs = _pool(QuadMesh.new(), PUFFS[Quality.get_level()], "res://view/fx.gdshader", 2)
	_mats[0].set_shader_parameter("sheet", load("res://assets/units/fx.png"))
	_shafts = _pool(_shaft_mesh(), SHAFTS, "res://view/fx_shaft.gdshader", 0)
	_litter = _pool(_shield_mesh(), SHIELDS, "", 0, shield_paint())

func now() -> float: return crowd.now() if crowd else _clock

func _pool(mesh: Mesh, n: int, sh: String, prio: int, mat: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(-99, 0.01, 0), Vector3.ZERO), Vector3.ZERO))
	mm.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))
	if sh != "":
		var m := ShaderMaterial.new()
		m.shader = load(sh)
		m.render_priority = prio
		_mats.append(m)
		mat = m
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

## a rod crossed by its feathers and closed by a point, one unit long, along +z
static func _shaft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, bright: float, lum: float) -> void:
		for p: Vector3 in [a, b, c, a, c, d]:
			st.set_uv(Vector2(bright, lum)); st.set_color(Color.WHITE); st.set_normal(Vector3.UP); st.add_vertex(p)
	for turn in [0.0, PI * 0.5]:
		var s := Vector3(cos(turn), sin(turn), 0)
		var z := Vector3(0, 0, 1)
		quad.call(-s, s, s + z * 0.9, -s + z * 0.9, 0.0, 0.4 + turn * 0.4)
		quad.call(-s * 1.9 + z * 0.88, s * 1.9 + z * 0.88, s * 0.3 + z, -s * 0.3 + z, 1.0, 0.6 + turn * 0.25)
		quad.call(-s * 3.2, s * 3.2, s * 1.4 + z * 0.17, -s * 1.4 + z * 0.17, 0.75, 1.0)
	return st.commit()

## what every shield lying on the ground is drawn with, whoever dropped it
static func shield_paint() -> StandardMaterial3D:
	var lit := StandardMaterial3D.new()
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	lit.roughness = 0.7
	lit.cull_mode = BaseMaterial3D.CULL_DISABLED
	return lit

## its owner's colour, scuffed and dusty: in clean paint they were the brightest things on the field. One in four is bare wood
static func scuffed(tint: Color) -> Color:
	if randf() < 0.25: return Color(0.3, 0.23, 0.14)
	return Color.from_hsv(tint.h, tint.s * 0.7, minf(tint.v * randf_range(0.38, 0.6), 0.36))

## a shield lying face up: a shallow bowl with a rim and a painted ring
static func _shield_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.1, Color(1.1, 0.95, 0.7)], [0.14, 0.095, Color(1.1, 0.95, 0.7)], [0.15, 0.094, Color.WHITE], [0.27, 0.075, Color.WHITE], [0.28, 0.074, Color(1.1, 0.95, 0.7)], [0.33, 0.06, Color(1.1, 0.95, 0.7)], [0.34, 0.058, Color.WHITE], [0.42, 0.03, Color.WHITE], [0.43, 0.03, Color(0.7, 0.55, 0.35)], [0.46, 0.0, Color(0.7, 0.55, 0.35)]]
	var n := 14
	for i in rings.size() - 1:
		for k in n:
			for q: Array in [[i, k], [i + 1, k + 1], [i, k + 1], [i, k], [i + 1, k], [i + 1, k + 1]]:      # clockwise from above, or the light takes them from below and they're black
				var g: Array = rings[q[0]]
				var a := TAU * float(q[1]) / n
				st.set_color(g[2]); st.set_normal(Vector3(cos(a) * float(g[0]), 0.6, sin(a) * float(g[0])).normalized())
				st.add_vertex(Vector3(cos(a) * float(g[0]), g[1], sin(a) * float(g[0])))
	return st.commit()

## how bright this field's light leaves dust and wood
func _light() -> void:
	_lit = true
	var c := Vector3(0.22, 0.24, 0.3)
	var top: Node = get_parent()
	while top and not top is BattleView and top.get_parent() is Node3D: top = top.get_parent()
	if top:
		for l: DirectionalLight3D in top.find_children("*", "DirectionalLight3D", true, false):
			if l.visible: c += Vector3(l.light_color.r, l.light_color.g, l.light_color.b) * minf(l.light_energy, 2.0) * 0.55
	c = c.min(Vector3(1.15, 1.1, 1.05))
	for m in _mats: m.set_shader_parameter("sun", c)

func _process(d: float) -> void:
	if not crowd:
		_clock += d
		RenderingServer.global_shader_parameter_set("crowd_time", _clock)
	if _shake <= 0.0 and not _shook: return
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	_shake = maxf(0.0, _shake - d * 1.9)
	var a := _shake * _shake * 0.32
	var t := now() * 31.0
	cam.h_offset = a * (sin(t) + 0.5 * sin(t * 2.3 + 1.0))
	cam.v_offset = a * (sin(t * 1.27 + 2.0) + 0.5 * sin(t * 2.9))
	_shook = _shake > 0.0

func _exit_tree() -> void:
	if not _shook or not get_viewport(): return
	var cam := get_viewport().get_camera_3d()
	if cam: cam.h_offset = 0.0; cam.v_offset = 0.0

## a knock to the camera, weaker the further off it lands
static func shake(parent: Node3D, k: float, at := Vector3.INF) -> void:
	var f := of(parent)
	var cam := f.get_viewport().get_camera_3d() if f.is_inside_tree() else null
	if cam and at != Vector3.INF: k *= clampf(24.0 / maxf(cam.global_position.distance_to(at), 1.0), 0.0, 1.0)
	f._shake = clampf(maxf(f._shake, k), 0.0, 1.0)

## one quad into the air. cell: 0 to 3 puffs, then GLOW, SPARK, FLAME, CLOD. `wait` seconds from now
func toss(p: Vector3, vel: Vector3, col: Color, size: float, life: float, cell: int, fall := 0.0, drag := 1.6, wait := 0.0) -> void:
	if not _lit: _light()
	var i := _puff
	_puff = (_puff + 1) % _puffs.instance_count
	_puffs.set_instance_transform(i, Transform3D(Basis(vel, Vector3(now() + wait, life, size), Vector3(fall, drag, cell + randf() * 0.99)), p))
	_puffs.set_instance_color(i, col)

static func few(n: float) -> int: return ceili(n * [0.5, 0.8, 1.15][Quality.get_level()])

## earth kicked up round p: n puffs over `spread` metres
func dust(p: Vector3, n: float, spread: float, size := 1.0, life := 1.5, wait := 0.0, dir := Vector3.ZERO, thick := 0.55) -> void:
	var sea := wet(p)
	for k in few(n):
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var q := ground(p + out * spread * sqrt(randf())) + Vector3(0, 0.12 + size * 0.16, 0)
		var c := Color(0.85, 0.92, 0.95) if sea else earth * randf_range(0.82, 1.12)
		c.a = minf(1.0, thick * 1.6) * randf_range(0.7, 1.0)
		if sea: toss(q, out * 0.8 + Vector3(0, randf_range(1.6, 3.2), 0), c, size * 0.4, 0.7, randi() % 4, -7.0, 0.5, wait)
		else: toss(q, out * randf_range(0.2, 0.9) * size + dir + Vector3(0, randf_range(0.25, 0.8), 0), c, size * randf_range(0.7, 1.35), life * randf_range(0.7, 1.25), randi() % 4, 0.0, 1.5, wait + randf() * 0.1)

func clods(p: Vector3, n: float, up := 3.6, wait := 0.0, col := Color(0.2, 0.14, 0.09)) -> void:
	for k in few(n):
		var a := randf() * TAU
		toss(p + Vector3(cos(a), 0, sin(a)) * randf() * 0.8, Vector3(cos(a) * randf_range(0.6, 2.2), up * randf_range(0.5, 1.1), sin(a) * randf_range(0.6, 2.2)), col * randf_range(0.7, 1.4), randf_range(0.05, 0.14), 0.95, CLOD, -9.8, 0.3, wait)

func sparks(p: Vector3, n: float, wait := 0.0) -> void:
	for k in few(n):
		var a := randf() * TAU
		toss(p + Vector3(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1), randf_range(-0.1, 0.1)), Vector3(cos(a) * randf_range(1.0, 3.4), randf_range(0.4, 3.2), sin(a) * randf_range(1.0, 3.4)), Color(1.0, 0.72, 0.34, 1.0), randf_range(0.05, 0.1), randf_range(0.16, 0.38), SPARK, -9.0, 1.2, wait)
	toss(p, Vector3.ZERO, Color(1.0, 0.8, 0.5, 0.55), 0.38, 0.11, GLOW, 0.0, 0.0, wait)

## where blows land, `k` strong (the battle view's _impact)
static func hit(parent: Node3D, p: Vector3, k := 1.0, with_sparks := true) -> void:
	var f := of(parent)
	var g := ground(p)
	f.dust(g, 10.0 * k, 1.7, 1.3, 1.6)
	f.clods(g + Vector3(0, 0.2, 0), 5.0 * k)
	if with_sparks:
		for j in ceili(2.0 * k): f.sparks(g + Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 1.6), randf_range(-1.2, 1.2)), 5.0, randf() * 0.18)
	shake(parent, 0.3 * k, g)

## a man goes down: the thump of him a moment later, and very little blood
func fall(p: Vector3, wait: float, big := false) -> void:
	p = ground(p)
	dust(p, 5.0 if big else 1.6, 0.7 if big else 0.35, 1.5 if big else 0.75, 1.3, wait + 0.7, Vector3.ZERO, 0.5)
	if Quality.get_level() == 0: return
	for k in 4:
		var a := randf() * TAU
		toss(p + Vector3(0, 1.2, 0), Vector3(cos(a) * 0.8, randf_range(0.5, 1.7), sin(a) * 0.8), Color(0.2, 0.018, 0.012), randf_range(0.03, 0.06), 0.55, CLOD, -9.8, 0.3, wait)

## a shield left where it fell
func drop_shield(p: Vector3, tint: Color, wait: float) -> void:
	var a := randf() * TAU
	p = ground(p + Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 0.8))
	if UnitNode.field_height.is_valid() and p.y < Field.WATER_Y + 0.3: return           # bronze and oak go to the bottom, and none lies in the wash
	var c := scuffed(tint)
	var xf := Transform3D(Basis.from_euler(Vector3(randf_range(-0.22, 0.22), randf() * TAU, randf_range(-0.22, 0.22))), p + Vector3(0, 0.03, 0))
	get_tree().create_timer(wait + 0.75).timeout.connect(func() -> void:
		_litter.set_instance_transform(_shield, xf)
		_litter.set_instance_color(_shield, c)
		_dropped.append(_shield)
		_shield = (_shield + 1) % SHIELDS)

var _dropped: Array[int] = []      ## shields that have fallen since the ground was last gone over, and before that
var _lying: Array[int] = []

## the shields that have lain here a while are gathered up (War, where the same ground is fought over for twenty turns)
func gather() -> void:
	for i in _lying: if not i in _dropped: _litter.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_lying = _dropped
	_dropped = []

## one shaft from p to q, there in `sec`; `stay` seconds stuck where it struck
func shoot(p: Vector3, q: Vector3, sec: float, arc: float, long: float, thick: float, stay: float, col: Color, wait := 0.0) -> void:
	if not _lit: _light()
	var i := _shaft
	_shaft = (_shaft + 1) % SHAFTS
	_shafts.set_instance_transform(i, Transform3D(Basis(q - p, Vector3(now() + wait, sec, arc), Vector3(long, thick, stay)), p))
	_shafts.set_instance_color(i, col)

const STAY := 70.0

## a company's missiles at another: a flight that climbs, falls and strikes, some in the men, the rest left
## standing in the ground. Gives back the seconds until most of it has landed
static func volley(a: UnitNode, d: UnitNode, spd := 1.0, fire := false) -> float:
	var f := of(a)
	var froms: Array[Vector3] = []
	if a.men.is_empty(): froms.append(a.global_position + Vector3(0, 2, 0))
	for m in a.men:
		if not m.alive: continue
		froms.append(a.man_pos(m) + Vector3(0, 1.7 + (1.0 if a.riders else 2.4 if a.beasts else 0.0), 0))
	var arrows := a.kit == "archer"
	var stones := a.kit == "slinger"
	var each := 2 if froms.size() < 30 and not stones else 1
	if a.beasts: each = 3
	if froms.is_empty(): return 0.0
	var gap := a.global_position.distance_to(d.global_position)
	var air := clampf(gap / (24.0 if stones else 15.0 if arrows else 13.0), 0.45, 1.1) / spd
	var spots: Array[Vector3] = []
	for m in d.men: if m.alive: spots.append(d.man_pos(m))
	var hits := 0
	for p in froms:
		for j in each:
			var wait := (randf() * 0.22 + j * 0.16) / spd
			var sec := air * randf_range(0.92, 1.08)
			var q: Vector3
			var stay := STAY
			if randf() < 0.45 and spots.size():
				q = spots[randi() % spots.size()] + Vector3(randf_range(-0.2, 0.2), randf_range(0.8, 1.5) + (0.7 if d.riders else 0.0), randf_range(-0.2, 0.2))
				if d.beasts: q.y += 0.8
				stay = 0.02
				hits += 1
				if stones or randf() < 0.3: f.sparks(q, 3.0, wait + sec)
			else:
				var r := randf() * TAU
				q = ground(d.global_position + Vector3(cos(r), 0, sin(r)) * sqrt(randf()) * 2.7)
				if randf() < 0.5: f.dust(q, 1.0, 0.1, 0.5, 0.8, wait + sec)
			var arc := gap * randf_range(0.24, 0.32) if arrows else gap * randf_range(0.05, 0.09) if stones else gap * randf_range(0.14, 0.2)
			f.shoot(p, q, sec, arc, 0.95 if arrows else 0.16 if stones else 1.55, 0.011 if arrows else 0.04 if stones else 0.015, 0.0 if stones else stay, Color(0.32, 0.21, 0.12) if not stones else Color(0.5, 0.47, 0.42), wait)
			if fire and j == 0: f._burning(p, q, sec, arc, wait, stay > 1.0)
	if not stones: d.stick(clampi(hits / 4, 1, 7), air)
	return air + 0.22 / spd

## fire on the wing: flame at the head and smoke behind it, laid out along the flight before it happens
func _burning(p: Vector3, q: Vector3, sec: float, arc: float, wait: float, lands: bool) -> void:
	var n := few(5.0)
	for k in n:
		var t := (k + 0.6) / n
		var at := p.lerp(q, t) + Vector3(0, sin(t * PI) * arc, 0)
		var on := (q - p) / sec
		toss(at, on * 0.75, Color(1.0, 0.5, 0.14, 0.95), 0.42, 0.24, GLOW, 0.0, 2.0, wait + t * sec - 0.06)
		toss(at, Vector3(0, 0.3, 0) + on * 0.1, Color(0.2, 0.18, 0.17, 0.4), 0.4, 0.9, randi() % 4, 0.0, 1.0, wait + t * sec)
	if lands: _flame(q, wait + sec, 2.2)

func _flame(p: Vector3, wait: float, burn: float) -> void:
	for k in few(4.0):
		toss(p + Vector3(randf_range(-0.12, 0.12), 0.2, randf_range(-0.12, 0.12)), Vector3(0, 0.5, 0), Color(1.0, 0.48, 0.13, 0.95), randf_range(0.35, 0.6), 0.55, FLAME, 0.0, 1.0, wait + k * burn / 4.0 * randf_range(0.8, 1.1))
	toss(p + Vector3(0, 0.6, 0), Vector3(0.2, 0.9, 0), Color(0.16, 0.14, 0.13, 0.4), 1.0, 1.8, randi() % 4, 0.0, 0.6, wait + 0.4)

## an effect by name, at a spot on the field. `r`: how wide, in metres, for those that spread (0 leaves it as it is)
static func burst(parent: Node3D, pos: Vector3, kind: String, r := 0.0) -> void:
	var f := of(parent)
	var p := ground(pos)
	match kind:
		"command":
			f._ripple(p, Color(1.0, 0.74, 0.26, 0.95), r if r > 0.0 else 4.4, 1.15)
			for k in few(12.0):
				var a := randf() * TAU
				f.toss(p + Vector3(cos(a), 0.15, sin(a)) * randf_range(0.8, 2.3), Vector3(0, randf_range(0.5, 1.2), 0), Color(1.0, 0.76, 0.34, 0.8), randf_range(0.06, 0.12), randf_range(0.6, 1.1), GLOW, 0.0, 0.8, randf() * 0.3)
		"rally":
			f._ripple(p, Color(0.98, 0.93, 0.78, 0.9), 4.2, 1.0, true)
			f.dust(p, 8.0, 2.0, 0.8, 1.1)
			for k in few(14.0):
				var a := randf() * TAU
				f.toss(p + Vector3(cos(a), 0.3, sin(a)) * randf_range(0.5, 2.0), Vector3(0, randf_range(1.2, 2.4), 0), Color(1.0, 0.86, 0.55, 0.8), randf_range(0.07, 0.13), randf_range(0.7, 1.2), GLOW, 0.0, 0.9, randf() * 0.35)
		"dust": f.dust(p, 20.0, 2.6, 1.9, 2.2, 0.0, Vector3(0, 0.35, 0), 0.5)
		"impact":
			hit(parent, p, 2.0)
			f.dust(p, 12.0, 1.0, 1.5, 1.9, 0.0, Vector3(0, 0.5, 0))
		"arrows":
			var wide := r if r > 0.0 else 2.6
			for k in clampi(int(wide * wide * 5.0), 20, 220):
				var a := randf() * TAU
				var q := ground(p + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * wide)
				var from := q + Vector3(randf_range(-2.0, 2.0) - 9.0, 13.0, randf_range(-2.0, 2.0))
				var wait := randf() * 0.4
				f.shoot(from, q, 0.55, 1.5, 0.95, 0.011, STAY, Color(0.32, 0.21, 0.12), wait)
				if k % 2 == 0: f.dust(q, 1.0, 0.1, 0.55, 0.8, wait + 0.55)
		"fire":
			for k in 7:
				var a := randf() * TAU
				f._flame(ground(p + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * 2.0), randf() * 0.3, 2.4)
			f.toss(p + Vector3(0, 0.8, 0), Vector3.ZERO, Color(1.0, 0.45, 0.14, 0.5), 5.0, 1.4, GLOW, 0.0, 1.0)
			for k in few(6.0): f.toss(p + Vector3(randf_range(-1.4, 1.4), 1.0, randf_range(-1.4, 1.4)), Vector3(0.3, 1.3, 0), Color(0.13, 0.12, 0.115, 0.5), 1.8, 2.6, randi() % 4, 0.0, 0.5, randf() * 0.9)
		"fear":
			f._ripple(p, Color(0.07, 0.045, 0.06, 0.85), r if r > 0.0 else 4.4, 1.1)
			for k in few(12.0):
				var a := TAU * k / 12.0
				f.toss(p + Vector3(cos(a), 0.12, sin(a)) * 0.9, Vector3(cos(a) * 3.0, 0.4, sin(a) * 3.0), Color(0.24, 0.2, 0.18, 0.5), 1.0, 1.2, randi() % 4, 0.0, 1.8)

static func _ripple_shader() -> Shader:
	if _ring == null: _ring = load("res://view/fx_ripple.gdshader")
	return _ring

## a small one hung in front of the eye, so its shader is ready before the first is wanted: those on the ground may be out of
## the picture while everything is being made ready
static func warm_ring(stage: Node3D, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = _ripple_shader()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(mi)
	mi.global_position = at

## a ring that runs over the lie of the ground
func _ripple(p: Vector3, col: Color, r: float, sec: float, inward := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	var m := 5
	for j in m + 1:
		for k in n + 1:
			var a := TAU * k / n
			st.set_uv(Vector2(float(j) / m, a / TAU))
			st.add_vertex(ground(p + Vector3(cos(a), 0, sin(a)) * r * j / m) - p + Vector3(0, 0.1, 0))
	for j in m:
		for k in n:
			var i := j * (n + 1) + k
			for q in [i, i + 1, i + n + 2, i, i + n + 2, i + n + 1]: st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = _ripple_shader()
	mat.set_shader_parameter("tone", col)
	mat.set_shader_parameter("inward", 1.0 if inward else 0.0)
	mat.render_priority = 1
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = p
	var tw := mi.create_tween()
	tw.tween_method(func(t: float) -> void: mat.set_shader_parameter("t", t), 0.0, 1.0, sec)
	tw.tween_callback(mi.queue_free)
