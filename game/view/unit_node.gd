class_name UnitNode
extends Node3D
## One company on the field, drawn with placeholder figures until the real models land (R3).
## Figures are simple shapes in the faction's colours, standing in formation on a coloured ring.

const SKIN := Color(0.78, 0.6, 0.45)
const BRONZE := Color(0.72, 0.52, 0.26)
const GOLD := Color(0.93, 0.74, 0.3)
const WOOD := Color(0.45, 0.32, 0.2)
const HORSE := [Color(0.42, 0.28, 0.18), Color(0.3, 0.2, 0.14), Color(0.55, 0.42, 0.3)]

static var _mats: Dictionary = {}

var id: int
var info: Dictionary
var figs: Array[Node3D] = []
var shown := 0
var ring: MeshInstance3D
var bar_bg: MeshInstance3D
var bar_fill: MeshInstance3D
var fill_mesh: QuadMesh
var side_col: Color
var hp := 0.0
var maxhp := 1.0
var routed := false
var body: Node3D          ## everything that lunges and turns
const BAR_W := 2.2

static func mat(c: Color, unshaded := false, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [c.to_html(), unshaded, rough, metal]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m

static func fac_color(fac: String) -> Color:
	return Color.hex((int(DB.fac(fac).col) << 8) | 0xff)

func setup(v: Dictionary) -> void:
	info = v
	id = v.id
	hp = v.hp; maxhp = v.maxhp
	side_col = fac_color(v.fac)
	body = Node3D.new()
	add_child(body)
	_build_ring()
	_build_figs()
	_build_bar()
	set_facing(int(v.facing), true)
	set_hp(hp)

func _build_ring() -> void:
	ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.75; t.outer_radius = 1.95; t.rings = 24; t.ring_segments = 4
	ring.mesh = t
	ring.scale = Vector3(1, 0.12, 1)
	ring.position.y = 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = side_col.lerp(Color.WHITE, 0.15) if info.side != "A" else side_col.lerp(Color.WHITE, 0.3)
	if info.boss: m.albedo_color = Color(0.95, 0.3, 0.25)
	if info.hero: m.albedo_color = GOLD
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

## formation offsets inside a hex for n figures, front rank first (local -z is the front)
static func formation(n: int, big: bool) -> Array:
	var s := 1.5 if big else 1.0
	match n:
		1: return [Vector3.ZERO]
		2: return [Vector3(-0.85 * s, 0, 0), Vector3(0.85 * s, 0, 0)]
		3: return [Vector3(0, 0, -0.6), Vector3(-0.85, 0, 0.5), Vector3(0.85, 0, 0.5)]
		4: return [Vector3(-0.6 * s, 0, -0.55 * s), Vector3(0.6 * s, 0, -0.55 * s), Vector3(-0.6 * s, 0, 0.6 * s), Vector3(0.6 * s, 0, 0.6 * s)]
		5: return [Vector3(-0.95, 0, -0.55), Vector3(0, 0, -0.55), Vector3(0.95, 0, -0.55), Vector3(-0.5, 0, 0.55), Vector3(0.5, 0, 0.55)]
	return [Vector3(-0.95, 0, -0.55), Vector3(0, 0, -0.55), Vector3(0.95, 0, -0.55), Vector3(-0.95, 0, 0.6), Vector3(0, 0, 0.6), Vector3(0.95, 0, 0.6)]

func _build_figs() -> void:
	var cls: String = info.cls
	var n: int = info.N
	var big := cls == "ele" or cls == "chariot"
	var offs := formation(n, big or info.mounted)
	for i in n:
		var f := Node3D.new()
		f.position = offs[i]
		body.add_child(f)
		if cls == "ele": _elephant(f)
		elif cls == "chariot": _chariot(f)
		elif cls == "siege": _engine(f)
		elif info.mounted: _rider(f, i)
		else: _man(f, Vector3.ZERO, i == 0)
		figs.append(f)
	shown = n

func _mesh(parent: Node3D, m: Mesh, c: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, rough := 0.85, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(c, false, rough, metal)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static var _shapes: Dictionary = {}
static func shape(k: String) -> Mesh:
	if _shapes.has(k): return _shapes[k]
	var m: Mesh
	match k:
		"torso": var c := CapsuleMesh.new(); c.radius = 0.2; c.height = 0.9; c.radial_segments = 10; c.rings = 3; m = c
		"legs": var c := CylinderMesh.new(); c.top_radius = 0.17; c.bottom_radius = 0.12; c.height = 0.8; c.radial_segments = 8; m = c
		"head": var s := SphereMesh.new(); s.radius = 0.13; s.height = 0.26; s.radial_segments = 10; s.rings = 6; m = s
		"helm": var s := SphereMesh.new(); s.radius = 0.15; s.height = 0.18; s.is_hemisphere = true; s.radial_segments = 10; s.rings = 4; m = s
		"crest": var b := BoxMesh.new(); b.size = Vector3(0.04, 0.12, 0.3); m = b
		"shield": var c := CylinderMesh.new(); c.top_radius = 0.42; c.bottom_radius = 0.42; c.height = 0.05; c.radial_segments = 16; m = c
		"oval": var c := CylinderMesh.new(); c.top_radius = 0.34; c.bottom_radius = 0.34; c.height = 0.05; c.radial_segments = 12; m = c
		"pelte": var c := CylinderMesh.new(); c.top_radius = 0.26; c.bottom_radius = 0.26; c.height = 0.04; c.radial_segments = 10; m = c
		"spear": var c := CylinderMesh.new(); c.top_radius = 0.015; c.bottom_radius = 0.02; c.height = 2.6; c.radial_segments = 4; m = c
		"sarissa": var c := CylinderMesh.new(); c.top_radius = 0.015; c.bottom_radius = 0.025; c.height = 5.5; c.radial_segments = 4; m = c
		"sword": var b := BoxMesh.new(); b.size = Vector3(0.05, 0.7, 0.02); m = b
		"bow": var t := TorusMesh.new(); t.inner_radius = 0.48; t.outer_radius = 0.52; t.rings = 12; t.ring_segments = 3; m = t
		"jav": var c := CylinderMesh.new(); c.top_radius = 0.01; c.bottom_radius = 0.012; c.height = 1.5; c.radial_segments = 4; m = c
		"horse": var b := CapsuleMesh.new(); b.radius = 0.32; b.height = 1.7; b.radial_segments = 10; b.rings = 3; m = b
		"hneck": var b := BoxMesh.new(); b.size = Vector3(0.22, 0.7, 0.3); m = b
		"hhead": var b := BoxMesh.new(); b.size = Vector3(0.2, 0.22, 0.55); m = b
		"hleg": var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.045; c.height = 0.95; c.radial_segments = 6; m = c
		"ele": var b := CapsuleMesh.new(); b.radius = 0.85; b.height = 2.9; b.radial_segments = 12; b.rings = 4; m = b
		"eleg": var c := CylinderMesh.new(); c.top_radius = 0.24; c.bottom_radius = 0.22; c.height = 1.4; c.radial_segments = 8; m = c
		"ehead": var s := SphereMesh.new(); s.radius = 0.6; s.height = 1.1; s.radial_segments = 12; s.rings = 6; m = s
		"trunk": var c := CylinderMesh.new(); c.top_radius = 0.1; c.bottom_radius = 0.2; c.height = 1.3; c.radial_segments = 8; m = c
		"tower": var b := BoxMesh.new(); b.size = Vector3(1.0, 0.7, 1.1); m = b
		"cart": var b := BoxMesh.new(); b.size = Vector3(1.0, 0.5, 0.8); m = b
		"wheel": var c := CylinderMesh.new(); c.top_radius = 0.45; c.bottom_radius = 0.45; c.height = 0.08; c.radial_segments = 12; m = c
		"frame": var b := BoxMesh.new(); b.size = Vector3(1.2, 0.35, 2.2); m = b
		"arm": var b := BoxMesh.new(); b.size = Vector3(0.12, 0.12, 2.0); m = b
	_shapes[k] = m
	return m

## a man: legs, torso in the faction's tunic, head, helmet, shield and weapon by kind
func _man(f: Node3D, at: Vector3, lead: bool) -> void:
	var fc := side_col
	var tunic := fc.darkened(0.15)
	var cls: String = info.cls
	var hero: bool = info.hero or info.boss != ""
	var metal := GOLD if hero else BRONZE
	if info.t == "sacred": tunic = Color(0.92, 0.9, 0.84)
	_mesh(f, shape("legs"), tunic.darkened(0.3), at + Vector3(0, 0.4, 0))
	_mesh(f, shape("torso"), tunic, at + Vector3(0, 1.1, 0))
	_mesh(f, shape("head"), SKIN, at + Vector3(0, 1.72, 0))
	if cls != "skirm" and cls != "missile": _mesh(f, shape("helm"), metal, at + Vector3(0, 1.77, 0), Vector3.ZERO, Vector3.ONE, 0.4, 0.8)
	if hero: _mesh(f, shape("crest"), Color(0.95, 0.95, 0.9) if info.boss == "" else Color(0.85, 0.15, 0.12), at + Vector3(0, 1.98, 0))
	var a: int = DB.unit(info.t).a
	# shield on the left arm, facing forward (-z)
	var sh := "shield"
	if cls == "skirm" or cls == "missile" or cls == "pike": sh = "pelte"
	if info.fac == "rom" or info.t == "libyan": sh = "oval"
	if not (cls == "missile" and a == 2):
		var shield_col := Color(0.95, 0.94, 0.9) if info.t == "sacred" else fc.lerp(metal, 0.25)
		_mesh(f, shape(sh), shield_col, at + Vector3(-0.3, 1.1, -0.18), Vector3(PI / 2, 0, 0), Vector3.ONE, 0.5, 0.3)
	# weapon in the right hand
	match a:
		0:
			if cls == "pike": _mesh(f, shape("sarissa"), WOOD, at + Vector3(0.25, 1.35, -1.6), Vector3(deg_to_rad(-75), 0, 0))
			else: _mesh(f, shape("spear"), WOOD, at + Vector3(0.28, 1.4, -0.2), Vector3(deg_to_rad(-20), 0, 0))
		1: _mesh(f, shape("sword"), Color(0.75, 0.75, 0.72), at + Vector3(0.32, 1.25, -0.3), Vector3(deg_to_rad(-50), 0, 0), Vector3.ONE, 0.3, 0.9)
		2: _mesh(f, shape("bow"), WOOD, at + Vector3(-0.25, 1.25, -0.2), Vector3(0, PI / 2, PI / 2), Vector3(1, 1, 0.4))
		3: _mesh(f, shape("jav"), WOOD, at + Vector3(0.3, 1.5, 0), Vector3(deg_to_rad(-30), 0, 0))

func _rider(f: Node3D, i: int) -> void:
	var hc: Color = HORSE[i % HORSE.size()]
	if info.hero: hc = Color(0.9, 0.88, 0.84)
	_mesh(f, shape("horse"), hc, Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0))
	_mesh(f, shape("hneck"), hc, Vector3(0, 1.65, -0.8), Vector3(deg_to_rad(-30), 0, 0))
	_mesh(f, shape("hhead"), hc, Vector3(0, 1.95, -1.1), Vector3(deg_to_rad(20), 0, 0))
	for p in [Vector3(-0.18, 0.47, -0.6), Vector3(0.18, 0.47, -0.6), Vector3(-0.18, 0.47, 0.6), Vector3(0.18, 0.47, 0.6)]:
		_mesh(f, shape("hleg"), hc.darkened(0.2), p)
	_man(f, Vector3(0, 0.75, 0.1), false)

func _elephant(f: Node3D) -> void:
	var g := Color(0.5, 0.48, 0.45)
	_mesh(f, shape("ele"), g, Vector3(0, 2.1, 0), Vector3(PI / 2, 0, 0))
	_mesh(f, shape("ehead"), g, Vector3(0, 2.5, -1.7))
	_mesh(f, shape("trunk"), g, Vector3(0, 1.6, -2.1), Vector3(deg_to_rad(-15), 0, 0))
	for p in [Vector3(-0.5, 0.7, -0.9), Vector3(0.5, 0.7, -0.9), Vector3(-0.5, 0.7, 0.9), Vector3(0.5, 0.7, 0.9)]:
		_mesh(f, shape("eleg"), g.darkened(0.15), p)
	_mesh(f, shape("tower"), side_col.darkened(0.2), Vector3(0, 3.2, 0.2))
	_man(f, Vector3(0, 2.6, -0.9), false)

func _chariot(f: Node3D) -> void:
	_mesh(f, shape("cart"), WOOD, Vector3(0, 0.75, 0.6))
	_mesh(f, shape("wheel"), WOOD.darkened(0.3), Vector3(-0.55, 0.45, 0.7), Vector3(0, 0, PI / 2))
	_mesh(f, shape("wheel"), WOOD.darkened(0.3), Vector3(0.55, 0.45, 0.7), Vector3(0, 0, PI / 2))
	for x in [-0.35, 0.35]:
		var h := Node3D.new(); h.position = Vector3(x, 0, -1.2); h.scale = Vector3(0.8, 0.8, 0.8); f.add_child(h)
		_mesh(h, shape("horse"), HORSE[0], Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0))
		_mesh(h, shape("hhead"), HORSE[0], Vector3(0, 1.8, -1.0), Vector3(deg_to_rad(20), 0, 0))
	_man(f, Vector3(0, 0.6, 0.6), false)

func _engine(f: Node3D) -> void:
	_mesh(f, shape("frame"), WOOD, Vector3(0, 0.5, 0))
	_mesh(f, shape("arm"), WOOD.darkened(0.2), Vector3(0, 1.1, -0.2), Vector3(deg_to_rad(-35), 0, 0))
	for p in [Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)]: _man(f, p, false)

func _build_bar() -> void:
	var top := 3.3
	if info.mounted: top = 4.0
	if info.cls == "ele": top = 5.2
	bar_bg = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(BAR_W + 0.16, 0.36)
	bar_bg.mesh = q
	bar_bg.material_override = _bar_mat(Color(0.08, 0.05, 0.04, 0.85))
	bar_bg.position.y = top
	add_child(bar_bg)
	bar_fill = MeshInstance3D.new()
	fill_mesh = QuadMesh.new(); fill_mesh.size = Vector2(BAR_W, 0.22)
	bar_fill.mesh = fill_mesh
	var c := side_col.lerp(Color.WHITE, 0.25)
	if info.side == "A": c = Color(0.55, 0.82, 0.45)
	if info.hero or info.boss != "": c = GOLD
	bar_fill.material_override = _bar_mat(c, 1)
	bar_fill.position.y = top
	add_child(bar_fill)
	for b in [bar_bg, bar_fill]: b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _bar_mat(c: Color, prio := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.render_priority = 10 + prio
	m.fixed_size = false
	return m

func set_hp(v: float) -> void:
	hp = maxf(0, v)
	var k := clampf(hp / maxhp, 0, 1)
	fill_mesh.size = Vector2(maxf(0.001, BAR_W * k), 0.22)
	fill_mesh.center_offset = Vector3(-BAR_W / 2 + BAR_W * k / 2, 0, 0)
	# figures fall away as the company loses strength
	var want := maxi(1, ceili(figs.size() * k)) if hp > 0 else 0
	if figs.size() == 1: want = 1 if hp > 0 else 0
	for i in figs.size():
		var vis := i < want
		if figs[i].visible and not vis: _drop(figs[i])
		elif vis and not figs[i].visible: figs[i].visible = true; figs[i].rotation = Vector3.ZERO; figs[i].position.y = 0
	shown = want

func _drop(f: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(f, "rotation:x", PI / 2.2, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "position:y", -1.5, 0.6)
	tw.tween_callback(func(): f.visible = false; f.position.y = 0)

func set_facing(dir: int, snap := false) -> void:
	# direction angles are atan2(x, z); figures face local -z, so add PI
	var ang: float = HexMap.DIRANG[dir] + PI
	if snap: body.rotation.y = ang
	else:
		var cur := body.rotation.y
		var diff := wrapf(ang - cur, -PI, PI)
		create_tween().tween_property(body, "rotation:y", cur + diff, 0.2)

func set_routed(on: bool) -> void:
	routed = on
	for f in figs: f.rotation.z = 0.25 if on else 0.0

func set_selected(on: bool) -> void:
	ring.scale = Vector3(1.12, 0.2, 1.12) if on else Vector3(1, 0.12, 1)
