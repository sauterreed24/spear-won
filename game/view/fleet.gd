class_name Fleet
extends Node3D
## The ships behind an army that came by sea: triremes and transports run up stern first on the sand or
## riding at anchor. They row in when the story brings them (arrive) and burn when it says so (burn).
## A chapter lists them in Scenario.ships(); the pieces are modelled in build_structures.py.

const DRAFT := {"war": 1.0, "cargo": 1.3}     ## how deep each hull sits
const LEN := {"war": 11.0, "cargo": 6.8}      ## half length
const MAST := {"war": 1.0, "cargo": 0.4}      ## where the mast stands, along the hull

var field: Field
var ships: Array[Node3D] = []
var _t := 0.0
var _burn_mat: ShaderMaterial
var _hull_mat: ShaderMaterial    ## like the buildings', but never thinned out before the camera, and no lamps

func setup(f: Field, list: Array) -> void:
	field = f
	name = "Fleet"
	_hull_mat = Structures.material(false).duplicate()
	_hull_mat.set_shader_parameter("see_through", 0.0)
	_hull_mat.set_shader_parameter("windows", 0.0)
	for s: Dictionary in list: _add(s)

## where a column and row of the map (fractions and numbers past its edge allowed) lie in the world
static func spot(col: float, row: float) -> Vector2:
	return Vector2(col * HexMap.HW, row * HexMap.HR * 1.5)

func _add(s: Dictionary) -> void:
	var kind: String = s.get("kind", "war")
	var n := Node3D.new()
	var w := spot(s.at[0], s.at[1])
	var yaw := deg_to_rad(float(s.get("yaw", 0.0)))
	var fwd := Vector2(cos(yaw), -sin(yaw))
	# each end rests on the ground or floats, whichever is higher, so a beached ship lies stern up on the sand
	var l: float = LEN[kind] * 0.75
	var y_bow := _keel_y(w + fwd * l, kind)
	var y_stern := _keel_y(w - fwd * l, kind)
	n.position = Vector3(w.x, (y_bow + y_stern) * 0.5, w.y)
	n.rotation = Vector3(0, yaw, atan2(y_bow - y_stern, l * 2.0))
	var afloat := maxf(y_bow, y_stern) <= Field.WATER_Y - float(DRAFT[kind]) + 0.02
	n.set_meta("kind", kind)
	n.set_meta("afloat", afloat)
	n.set_meta("base", n.transform)
	n.set_meta("ph", w.x * 0.37 + w.y * 0.21)
	add_child(n)
	_part(n, "ship_" + kind)
	if s.get("rig", afloat):
		var r := _part(n, "rig_" + kind)
		r.position.x = MAST[kind]
	ships.append(n)

func _keel_y(p: Vector2, kind: String) -> float:
	return maxf(field.height_at(p.x, p.y) - 0.15, Field.WATER_Y - float(DRAFT[kind]))

func _part(n: Node3D, piece: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Structures.mesh(piece)
	mi.material_override = Structures.material(false) if piece.begins_with("rig") else _hull_mat
	if Field.quality == 0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi

## ships afloat lift and roll a little on the swell
func _process(delta: float) -> void:
	_t += delta
	for n in ships:
		if not n.get_meta("afloat"): continue
		var ph: float = n.get_meta("ph")
		var base: Transform3D = n.get_meta("base")
		var off: Vector3 = n.get_meta("off", Vector3.ZERO)
		n.transform = Transform3D(base.basis * Basis.from_euler(Vector3(sin(_t * 0.8 + ph) * 0.035, 0, sin(_t * 0.6 + ph * 1.7) * 0.012)),
			base.origin + off + Vector3(0, sin(_t * 0.7 + ph) * 0.07, 0))

	for n in _rowing: _row(n)

const OARS := 15
var _rowing: Array[Node3D] = []

## run out the oars of a trireme (or ship them again); the stroke is worked in _row while they are out
func _oars(n: Node3D, out: bool) -> void:
	if str(n.get_meta("kind")) != "war": return
	if not out:
		_rowing.erase(n)
		if n.has_node("Oars"): n.get_node("Oars").queue_free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Structures.mesh("oar")
	mm.instance_count = OARS * 2
	var mi := MultiMeshInstance3D.new()
	mi.name = "Oars"
	mi.multimesh = mm
	mi.material_override = _hull_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	_rowing.append(n)
	_row(n)

func _row(n: Node3D) -> void:
	var mm: MultiMesh = (n.get_node("Oars") as MultiMeshInstance3D).multimesh
	var a := _t * 2.6 + float(n.get_meta("ph"))
	for k in OARS:
		var x := lerpf(-7.0, 6.9, k / float(OARS - 1))
		var lag := a - k * 0.05
		var sweep := sin(lag) * 0.42          # fore and aft
		var dip := cos(lag) * 0.16 - 0.1      # in the water on the pull, clear of it on the way back
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			var bs := Basis(Vector3.UP, (0.0 if s == 0 else PI) + sweep * side) * Basis(Vector3.RIGHT, -dip)
			mm.set_instance_transform(k * 2 + s, Transform3D(bs, Vector3(x, 2.12, 2.3 * side)))

func centre() -> Vector3:
	var p := Vector3.ZERO
	for n in ships: p += n.position
	return p / maxf(ships.size(), 1.0)

## more ships come in from the sea, stern first as galleys land, over `sec` seconds
func arrive(list: Array, sec: float) -> void:
	var first := ships.size()
	for s: Dictionary in list: _add(s)
	for i in range(first, ships.size()):
		var n := ships[i]
		n.set_meta("afloat", true)
		var out: Vector3 = (n.get_meta("base") as Transform3D).basis.x
		out.y = 0.0
		var from := out.normalized() * (34.0 + 5.0 * (i - first))
		n.set_meta("off", from)
		_oars(n, true)
		var tw := create_tween()
		tw.tween_method(func(v: Vector3) -> void: n.set_meta("off", v), from, Vector3.ZERO, sec * (0.85 + 0.15 * ((i - first) % 3))) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_oars.bind(n, false))

## the whole fleet slides off the sand and pulls out to sea
func depart(sec: float) -> void:
	for i in ships.size():
		var n := ships[i]
		var base: Transform3D = n.get_meta("base")
		var out := base.basis.x
		out.y = 0.0
		var level := base
		level.basis = Basis(Vector3.UP, n.rotation.y)
		level.origin.y = Field.WATER_Y - float(DRAFT[n.get_meta("kind")])
		n.set_meta("afloat", true)
		var tw := create_tween()
		_oars(n, true)
		tw.tween_interval(sec * 0.04 * (i % 5))
		tw.tween_method(func(v: float) -> void:
			n.set_meta("base", base.interpolate_with(level, minf(v * 4.0, 1.0)))
			n.set_meta("off", out.normalized() * v * 60.0), 0.0, 1.0, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## set the fleet alight, one ship after another: flames along the deck, smoke, and the timber going black
func burn(sec: float) -> void:
	if ships.is_empty(): return
	_burn_mat = _hull_mat.duplicate()
	var step := sec * 0.6 / ships.size()
	for i in ships.size():
		var n := ships[i]
		get_tree().create_timer(step * i).timeout.connect(_light.bind(n))
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _burn_mat.set_shader_parameter("charred", v), 0.0, 0.85, sec * 1.6)

func _light(n: Node3D) -> void:
	if not is_instance_valid(n): return
	for c in n.get_children():
		if c is MeshInstance3D: (c as MeshInstance3D).material_override = _burn_mat
	var kind: String = n.get_meta("kind")
	var l: float = LEN[kind]
	var r := RandomNumberGenerator.new()
	r.seed = int(n.position.x * 100.0)
	var list := []
	var count := 14 if Field.quality > 0 else 8
	for k in count:
		var x := lerpf(-l * 0.8, l * 0.8, k / float(count - 1)) + r.randf_range(-0.5, 0.5)
		list.append([Vector3(x, (2.5 if kind == "war" else 2.2) + r.randf_range(-0.05, 0.25), r.randf_range(-1.1, 1.1)), r.randf_range(1.6, 3.6)])
	var fl := Field.flame_mesh(list, 0.12)
	n.add_child(fl)
	n.add_child(_smoke(l))
	if Field.quality > 0:
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.55, 0.22)
		li.light_energy = 4.0
		li.omni_range = 16.0
		li.position = Vector3(0, 5.0, 0)
		n.add_child(li)

static func _smoke(l: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 32 if Field.quality > 0 else 16
	p.lifetime = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(l * 0.7, 0.3, 0.6)
	p.position = Vector3(0, 4.2, 0)
	p.direction = Vector3(0.35, 1, 0.1)
	p.spread = 12.0
	p.gravity = Vector3(0.35, 0.25, 0.0)
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 3.0
	p.scale_amount_min = 3.4
	p.scale_amount_max = 6.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	p.angle_max = 360.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.2, 0.13, 0.09, 0.0), Color(0.11, 0.09, 0.08, 0.75), Color(0.17, 0.16, 0.155, 0.5), Color(0.35, 0.34, 0.33, 0.0)])
	p.color_ramp = g
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var tg := Gradient.new()
	tg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	tg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	tex.gradient = tg
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	var q := QuadMesh.new()
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
