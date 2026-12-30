class_name CounselView
extends Node3D
## Your own plans in War on the screen (Counsel): the table with every plan drawn over the island, the plan you took kept in one line at the top on the
## left, and what whoever it was has to say when it's over.

const DYES := [Color("#ffb400"), Color("#ff3f7a"), Color("#12c98a"), Color("#3f8cff")]
const PEBBLE := 0.95
const HIGH := 2.2              ## metres over the ground, so that a wood doesn't hide it

var v: BattleView
var w: War
var _lines := {}               ## who -> the nodes that draw his plan
var _chip: Button
var _pic: TextureRect
var _text: Label
var _seen := ""

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "CounselView"

func _ready() -> void:
	_chip = Button.new()
	_chip.focus_mode = Control.FOCUS_NONE
	_chip.visible = false
	for st: Array in [["normal", Color(UIKit.GLAZE, 0.78), Color(UIKit.TERRA, 0.45)], ["hover", Color(UIKit.GLAZE, 0.92), UIKit.GOLD], ["pressed", Color(UIKit.GLAZE, 0.95), Color.WHITE]]:
		_chip.add_theme_stylebox_override(st[0], UIKit.box(st[1], st[2], 1, 9, 6))
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 7)
	hb.position = Vector2(7, 4)
	_chip.add_child(hb)
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(26, 26)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_pic)
	_text = UIKit.label("", 15, UIKit.CREAM)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_text)
	_chip.pressed.connect(_show_it)
	v.hud.add_child(_chip)
	v.hud.move_child(_chip, 0)

func _exit_tree() -> void: if is_instance_valid(_chip): _chip.queue_free()

func _process(_d: float) -> void:
	if not _chip.visible: return
	_chip.modulate.a = v.hud.top.modulate.a
	_chip.position = Vector2(v.hud.top.position.x + (0.0 if v.hud.roll.position.x > 60.0 else 54.0), v.hud.top.position.y + v.hud.top.size.y + 6.0)

# ------------------------------------------------------------------ the table

func ask() -> void:
	if not Counsel.laid(w) or v.b.over: return
	v._autosave()
	if not v.hud.auto:
		await v._let_finish(3.0)
		if v.war_ui: v.war_ui.close()
		if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
		_draw_all()
		Audio.sfx("war_canvas")
		Audio.sfx("op_lamp")
		await v.wait(0.8)
	var who := await CounselCards.put(v)
	Counsel.take(w, who)
	_wipe()
	v._refresh()
	await v.play(v.b.take_events())
	v._sync()
	v._pull_back()

func _from() -> Vector3:
	var L := Scheme.packs(w, "A")
	var c: Cell = Scheme.middle(w, L[0]) if L.size() else w.cap_cell("A")
	return v.field.cell_pos(c) if c else Vector3.ZERO

func _goals(p: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in p.targets: out.append(v.field.cell_pos(v.b.map.cells[i]))
	if p.ids.size():
		var u := v.b.unit_by_id(p.ids[0])
		if u: out.append(v.field.cell_pos(v.b.hex_of(u)))
	if p.k == "gates":
		var L := w.towns_of("N").map(func(t: Dictionary) -> Vector3: return v.field.cell_pos(w.cell(t)))
		var from := _from()
		L.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
		for x: Vector3 in L.slice(0, Counsel.TOWNS + 1): out.append(x)
	return out

func _draw_all() -> void:
	_wipe()
	var from := _from()
	var box := AABB(from, Vector3.ZERO)
	var T: Array = Counsel.of(w).table
	for i in T.size():
		var p: Dictionary = T[i]
		var col: Color = DYES[i % DYES.size()]
		var L: Array = []
		var at := from + Vector3((i - (T.size() - 1) * 0.5) * 3.0, 0, 0)
		var pts: Array[Vector3] = [at]
		for g in _goals(p):
			box = box.expand(g)
			L.append(_ring(g, col))
			if p.k == "gates": L.append(_road([at, g] as Array[Vector3], col, 0.65))
			else:
				# two of them may want to go the same way, so each has his own side of it
				if pts.size() == 1: pts.append(at.lerp(g, 0.5) + (g - at).cross(Vector3.UP).normalized() * (i - 1.0) * 3.5)
				pts.append(g)
		if pts.size() > 1: L.append(_road(pts, col, 1.0))
		_lines[p.who] = L
	var mid := box.get_center()
	# all of it in the upper half, over the cards
	var far := clampf(maxf(box.size.x * 1.15, box.size.z * 2.1) + 44.0, 72.0, 130.0)
	v.rig.look_at_point(mid + Vector3(0, 0, far * 0.10), far)

func _height(x: float, z: float) -> float: return float(v._height.call(x, z)) + HIGH

## pebbles laid out one after another from the army to what he wants
func _road(pts: Array[Vector3], col: Color, big: float) -> Node3D:
	var road := Curve3D.new()
	road.bake_interval = 0.5
	road.up_vector_enabled = false
	for p in pts: road.add_point(Vector3(p.x, 0, p.z))
	var whole := road.get_baked_length()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pebble(col)
	var n := maxi(2, int(whole / (PEBBLE * big * 2.7)))
	mm.instance_count = n
	for k in n:
		var at := road.sample_baked(whole * (k + 1.0) / (n + 0.6))
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9).scaled(Vector3(1.0, 0.45, 0.86 + 0.14 * sin(k * 2.3)) * PEBBLE * big), Vector3(at.x, _height(at.x, at.z), at.z)))
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(a)
	mm.visible_instance_count = 0
	create_tween().tween_property(mm, "visible_instance_count", n, 1.1)
	return a

static func _pebble(col: Color) -> Mesh:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 10
	m.rings = 5
	m.material = _paint(col)
	return m

static func _paint(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.3
	mat.roughness = 0.5
	mat.no_depth_test = true
	mat.render_priority = 6
	return mat

func _ring(at: Vector3, col: Color) -> Node3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = HexMap.HR * 0.92
	t.outer_radius = HexMap.HR * 1.06
	t.rings = 40
	t.ring_segments = 6
	m.mesh = t
	m.material_override = _paint(col)
	m.scale.y = 0.15
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = Vector3(at.x, _height(at.x, at.z), at.z)
	return m

## a card is under the pointer: only his is left on the map
func point(who: String) -> void:
	for x: String in _lines: for n: Node3D in _lines[x]: if is_instance_valid(n): n.visible = who == "" or x == who

func _wipe() -> void:
	for x: String in _lines: for n: Node3D in _lines[x]: if is_instance_valid(n): n.queue_free()
	_lines.clear()

# ------------------------------------------------------------------ while it runs

## the towns it's about, for the signs on the ground (GeneralShow)
func rings() -> Array:
	var p := Counsel.plan(w)
	if p.is_empty() or not p.k in ["road", "seat"]: return []
	return p.targets.filter(func(i: int) -> bool: return not Counsel._holds(w, i)).map(func(i: int) -> Dictionary: return {"i": i, "r": 1, "what": "hinge"})

func sync() -> void:
	var p := Counsel.plan(w)
	_chip.visible = p.size() > 0 and not v.b.over
	if not _chip.visible: _seen = ""; return
	var n := Counsel.left(w)
	var far := Counsel.far(w)
	var t := "%s%s · %s" % [Counsel.task(w, p), " (%s)" % far if far != "" else "", "%d turns" % n if n > 1 else "1 turn" if n == 1 else "last turn"]
	if t == _seen: return
	_seen = t
	_pic.texture = Portraits.texture(CounselTalk.face(p.who), 64)
	_text.text = t
	_text.add_theme_color_override("font_color", UIKit.CREAM if n > 1 else Color("#ffb08a"))
	_chip.tooltip_text = "%s plan. %s Your men hit %d%% harder at what it's about. If it runs out of days your side loses %d will." % [Counsel._whose(p.who), Counsel.gain(w, p), roundi((Counsel.HIT - 1.0) * 100), -Counsel.LATE]
	_chip.custom_minimum_size = Vector2(_text.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 50.0, 34)
	_chip.size = _chip.custom_minimum_size

func _show_it() -> void:
	var p := Counsel.plan(w)
	if p.is_empty() or v.busy: return
	var L := _goals(p)
	if L.size(): v.rig.look_at_point(L[0] if L.size() == 1 else (L[0] + L[1]) * 0.5)

func play(e: Dictionary) -> bool:
	if e.e != "counsel": return false
	var quick := KingCharge.quick(v)
	var who: String = e.get("who", "")
	if e.what == "table": return true
	var name_: String = Counsel.NAME.get(who, "")
	match str(e.what):
		"took": v.hud.banner("%s plan" % Counsel._whose(who), Counsel.task(w, Counsel.plan(w)) if Counsel.plan(w).size() else "", "gold"); Audio.sfx("order")
		"got": v.hud.banner(str(e.n), "%s plan is %s done" % [Counsel._whose(who), "half" if Counsel.plan(w).size() else "all"], "gold")
		"off": v.hud.banner("%s was right" % name_, "%s loses %d will" % [w.leader("B"), -Counsel.WILL[e.k]], "gold"); Audio.sfx("war_seal")
		"late": v.hud.banner("%s ran out of days" % name_, "Your side loses %d will" % -Counsel.LATE, "red")
		"goes":
			var n: UnitNode = v.nodes.get(int(e.id))
			if n and not quick: await v._follow(n.position); n.anim_cheer()
			v.hud.banner("%s has gone by himself" % name_, "Put a company beside him and he'll fall in with you", "red"); Audio.sfx("horn")
		"falls_in": v.hud.banner("%s falls in with you" % name_, "His company takes your orders now", "gold"); Audio.sfx("drill_shout")
		"his_off": v.hud.banner("%s did it without you" % name_, "%s loses %d will" % [w.leader("B"), -Battle.jround(Counsel.WILL[e.k] * 0.5)], "gold")
		"his_lost": v.hud.banner("%s lost his company" % name_, "Your side loses %d will" % -Counsel.HIS_LOST, "red")
	var said := CounselTalk.after(who, e.what, str(e.get("n", "")))
	var over: Unit = v.b.unit_by_id(int(e.id)) if e.has("id") else null
	if over == null: over = v.b.hero_of("A")
	if said != "" and over and not quick: await v._play_one({"e": "word", "id": over.id, "c": CounselTalk.face(who), "text": said})
	if not quick: await v.wait(1.2)
	sync()
	return true
