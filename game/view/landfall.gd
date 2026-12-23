class_name Landfall
extends Node3D
## Where the opening's last shot comes down: the real beach at first light, the king's spear standing in the wet sand
## and the king himself wading up past it, seen from where Menon stands. Built with the field, behind the film.

const SPEAR := Vector2i(11, 10)         ## the hex the spear stands in
const HIGH := 1.74                      ## a man's eyes
const WADE := 1.05                      ## his pace, metres a second

var eye: Camera3D
var spear: Node3D
var view: BattleView
var film: Opening                       ## while it runs, he walks by its clock
var foot := Vector3.ZERO                ## where the point goes in
var _king := -1
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := -1.0
var _home := -1.0                       ## how far the camera is on its way to the player's own view, 0 to 1
var _was := Transform3D()
var _hid: Array[Node3D] = []

static func on(v: BattleView) -> Landfall:
	var l := Landfall.new()
	l.view = v
	v.add_child(l)
	return l

func _ready() -> void:
	var f := view.field
	var c := view.b.map.at(SPEAR.x, SPEAR.y)
	foot = f.cell_pos(c)
	foot.y = f.height_at(foot.x, foot.z)
	spear = _stand_in()
	add_child(spear)
	spear.global_position = foot
	if spear.has_method("stand"): spear.call("stand", foot)
	if spear.has_method("set_own"): spear.call("set_own", "A")
	eye = Camera3D.new()
	eye.fov = 40
	eye.near = 0.1
	eye.far = 1100
	add_child(eye)
	# from behind the spear, standing in the shallows and looking up the beach to the fort
	var at := foot + Vector3(1.9, 0, 5.6)
	at.y = maxf(f.height_at(at.x, at.z), Field.WATER_Y) + HIGH
	eye.look_at_from_position(at, foot + Vector3(0.5, 1.45, 0), Vector3.UP)
	_from = foot + Vector3(-1.5, 0, 3.6)
	_to = foot + Vector3(-0.7, 0, -6.0)
	if Crowd.has_kit("foot_king"):
		# the man who will be sitting his horse in a minute: gilded cuirass, white plumes, purple to the hem
		_king = view.crowd.add("foot_king", UnitNode.TYRIAN, 0.31, 9999)
		view.crowd.wear(_king, "king|mac|w_lance", UnitNode.TYRIAN, Regalia.seed_of(Regalia.OFFICER, 0.5), 9999)
		view.crowd.play(_king, "march_free")
	_place(0.0)

## no plates or painted edges: this is what a man sees, not a general. Done once the field has been drawn with them, so
## the first look at them after the film finds them ready
func bare() -> void:
	for n: UnitNode in view.nodes.values():
		for x: Node3D in [n.ring, n.bar_bg, n.bar_fill]:
			if x and x.visible: x.visible = false; _hid.append(x)

## the battle's own spear when there is one, or a plain one of the same shape
static func _stand_in() -> Node3D:
	if ResourceLoader.exists("res://view/spear_node.gd"):
		var s: GDScript = load("res://view/spear_node.gd")
		return s.call("make")
	var n := Node3D.new()
	var part := func(r0: float, r1: float, y0: float, y1: float, col: Color, metal: float) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r0; m.top_radius = r1; m.height = y1 - y0; m.radial_segments = 10; m.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col; mat.metallic = metal; mat.roughness = 0.42 if metal > 0.0 else 0.8
		var mi := MeshInstance3D.new()
		mi.mesh = m; mi.material_override = mat
		mi.position.y = (y0 + y1) * 0.5
		n.add_child(mi)
	part.call(0.004, 0.034, -0.12, 0.06, Color(0.88, 0.66, 0.26), 0.7)
	part.call(0.034, 0.014, 0.06, 0.2, Color(0.88, 0.66, 0.26), 0.7)
	part.call(0.021, 0.021, 0.2, 0.32, Color(0.7, 0.48, 0.2), 0.6)
	part.call(0.017, 0.015, 0.32, 2.42, Color(0.42, 0.27, 0.15), 0.0)
	part.call(0.021, 0.021, 1.2, 1.44, Color(0.36, 0.1, 0.24), 0.0)
	part.call(0.02, 0.005, 2.42, 2.64, Color(0.7, 0.48, 0.2), 0.6)
	return n

## where the spear is on the screen, so the painted one can be turned onto it: its foot, its length and how far it leans
func aim(film: Opening) -> void:
	var a := film.in_picture(eye.unproject_position(foot))
	var end: Vector3 = spear.call("top", eye.global_position) if spear.has_method("top") else foot + Vector3(0, 2.64, 0)
	var b := film.in_picture(eye.unproject_position(end))
	film.goal = a
	film.goal_len = a.distance_to(b) * 1290.0 / 1364.0      # the painted one is measured without the spike on its butt
	film.goal_lean = (b - a).angle() + PI * 0.5

## the king walks from now on
func go() -> void:
	eye.make_current()
	_t = 0.0

func walking() -> bool: return _t >= 0.0

func _place(t: float) -> void:
	if _king < 0: return
	var k := t * WADE / _from.distance_to(_to)
	var p := _from.lerp(_to, k)
	p.y = maxf(view.field.height_at(p.x, p.z), Field.WATER_Y - 0.45)
	var d := (_to - _from).normalized()
	view.crowd.place(_king, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) + PI).scaled(Vector3.ONE * 1.08), p))

## the player's own view takes over from here, in one move
func home() -> void:
	_was = eye.global_transform
	eye.v_offset = 0.0
	_home = 0.0

func _process(d: float) -> void:
	if _t < 0.0: return
	_t = film.t - Opening.TURN if is_instance_valid(film) and not film.over() else _t + d
	_place(_t)
	if _home < 0.0:
		# standing there, breathing
		eye.v_offset = sin(_t * 1.3) * 0.006
		return
	_home = minf(1.0, _home + d / 2.6)
	var k := _home * _home * (3.0 - 2.0 * _home)
	var to := view.rig.cam.global_transform
	var at := _was.interpolate_with(to, k)
	at.origin.y = maxf(at.origin.y, view.field.height_at(at.origin.x, at.origin.z) + 1.2)
	eye.global_transform = at
	eye.fov = lerpf(40.0, view.rig.cam.fov, k)
	if _home >= 1.0: done()

func done() -> void:
	for x in _hid: if is_instance_valid(x): x.visible = true
	if _t >= 0.0 or eye.current: view.rig.cam.make_current()
	if _king >= 0: view.crowd.remove(_king)
	_king = -1
	queue_free()
