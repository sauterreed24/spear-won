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
var _chip: Chip                ## the plan you took
var _his: Chip                 ## and what you know of his
var _held: Chip                ## and your general, while they have him

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "CounselView"

func _ready() -> void:
	_chip = Chip.new(UIKit.TERRA)
	_chip.pressed.connect(_show_it)
	_his = Chip.new(Color("#c4503a"))
	_his.pressed.connect(_show_his)
	_held = Chip.new(Color("#c4503a"))
	_held.pressed.connect(func() -> void: if not v.busy and v.war_ui: v.war_ui._general())
	for c in [_his, _chip, _held]: v.hud.add_child(c); v.hud.move_child(c, 0)

func _exit_tree() -> void: for c in [_chip, _his, _held]: if is_instance_valid(c): c.queue_free()

## yours, and his under it
func _process(_d: float) -> void:
	var at := Vector2(v.hud.top.position.x + 54.0, v.hud.top.position.y + v.hud.top.size.y + 6.0)
	for c: Chip in [_held, _chip, _his]:
		if not c.visible: continue
		c.modulate.a = v.hud.top.modulate.a
		# under the red line, if it's a long one
		var red := v.hud.warn.get_global_rect()
		if v.hud.warn.is_visible_in_tree() and v.hud.warn.modulate.a > 0.1 and Rect2(at, c.size).grow(3.0).intersects(red): at.y = red.end.y + 5.0
		c.position = at
		at.y += c.size.y + 4.0

## where they are, for whatever else wants a place up there
func rects() -> Array: return [_held, _chip, _his].filter(func(c: Chip) -> bool: return is_instance_valid(c) and c.visible).map(func(c: Chip) -> Rect2: return c.get_global_rect())

## a hex beside the one who went by himself
func hex_words(c: Cell) -> String:
	var u := Counsel.his(w)
	return "\n[color=#eabd45]%s falls in with you here[/color]" % Counsel.NAME[u.wing] if u and u.wing != "" and HexMap.dist(c, u) <= 1 else ""

# ------------------------------------------------------------------ the table

func ask() -> void:
	if not Counsel.laid(w) or v.b.over: return
	v._autosave()
	if not v.hud.auto:
		await v._let_finish(3.0)
		if v.war_ui: v.war_ui.close()
		if is_instance_valid(v.hud._bub): v.hud._bub.queue_free()      # whoever was talking has sat down
		if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
		_evening()
		_draw_all()
		Audio.sfx("war_canvas")
		Audio.sfx("op_lamp")
		await v.wait(0.8)
	var who := await CounselCards.put(v)
	Counsel.take(w, who)
	_wipe()
	_morning()
	v._refresh()
	await v.play(v.b.take_events())
	v._sync()
	v._pull_back()

# ------------------------------------------------------------------ the evening

const MOON := Color("#8fa6ff")
var _day := {}                 ## the light as it was, while it's evening
var _fires: Node3D
var _sky_tw: Tween

## the sun goes down over the island and the fires are lit: three to a company, yours and any of his you can see, and a lamp in every town
func _evening() -> void:
	var f := v.field
	if not is_instance_valid(f.sun) or not is_instance_valid(f.env) or _day.size(): return
	var e: Environment = f.env.environment
	_day = {"sun": f.sun.light_energy, "col": f.sun.light_color, "amb": e.ambient_light_energy, "exp": e.tonemap_exposure}
	if _sky_tw: _sky_tw.kill()
	_sky_tw = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_sky_tw.tween_property(f.sun, "light_color", Color("#ff8a4a"), 0.7)
	_sky_tw.tween_property(f.sun, "light_energy", float(_day.sun) * 0.6, 0.7)
	_sky_tw.tween_property(e, "ambient_light_energy", float(_day.amb) * 0.42, 1.6)
	_sky_tw.chain().tween_property(f.sun, "light_color", MOON, 0.9)
	_sky_tw.parallel().tween_property(f.sun, "light_energy", float(_day.sun) * 0.24, 0.9)
	var list := []
	for u in v.b.units:
		if not u.alive() or u.unseen or u.routed or u.side == "N": continue
		var at := v.field.cell_pos(v.b.hex_of(u))
		for k in 3:
			var a := (k * 2.1 + u.id) * 1.0
			list.append([at + Vector3(cos(a) * 2.6, 2.0, sin(a) * 2.6), 2.3 + 0.4 * sin(u.id * 1.7 + k)])
	for t: Dictionary in w.state.towns:
		var at := v.field.cell_pos(w.cell(t))
		for k in 2: list.append([at + Vector3(1.7 - k * 3.1, 2.6, 0.9 + k * 0.7), 1.5])
	_fires = Field.flame_mesh(list, 1.1)
	add_child(_fires)

func _morning() -> void:
	if _day.is_empty(): return
	var f := v.field
	if _sky_tw: _sky_tw.kill()
	if is_instance_valid(f.sun) and is_instance_valid(f.env):
		var e: Environment = f.env.environment
		_sky_tw = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		_sky_tw.tween_property(f.sun, "light_color", _day.col, 0.8)
		_sky_tw.tween_property(f.sun, "light_energy", _day.sun, 0.8)
		_sky_tw.tween_property(e, "ambient_light_energy", _day.amb, 0.8)
	_day = {}
	if is_instance_valid(_fires): _fires.queue_free()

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

## what the evening is made of, drawn once behind the loading card: the pebbles, a ring and a fire
func warm(stage: Node3D, at: Vector3) -> void:
	for col: Color in DYES:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _pebble(col)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.05), at))
		var a := MultiMeshInstance3D.new()
		a.multimesh = mm
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(a)
	var r := _ring(at, DYES[0])
	r.reparent(stage)
	r.scale = Vector3.ONE * 0.05
	stage.add_child(Field.flame_mesh([[at, 0.05]], 1.1))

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

func _pebble(col: Color) -> Mesh:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 10
	m.rings = 5
	m.material = _paint(col)
	return m

## one to a colour, and kept: the engine puts its shader together again if the last of them goes
var _paints := {}
func _paint(col: Color) -> StandardMaterial3D:
	if _paints.has(col): return _paints[col]
	var mat := StandardMaterial3D.new()
	_paints[col] = mat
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
	var u := Counsel.his(w)
	var out: Array = [{"i": v.b.hex_of(u).i, "r": 1, "what": "hinge"}] if u else []
	if p.is_empty() or not p.k in ["road", "seat"]: return out
	return out + p.targets.filter(func(i: int) -> bool: return not Counsel._holds(w, i)).map(func(i: int) -> Dictionary: return {"i": i, "r": 1, "what": "hinge"})

func sync() -> void:
	var p := Counsel.plan(w)
	var on: bool = not v.b.over and w.state.landing.is_empty() and not v.preview
	_chip.visible = p.size() > 0 and on
	if _chip.visible:
		var n := Counsel.left(w)
		var far := Counsel.far(w)
		_chip.say(CounselTalk.face(p.who), "%s%s, %s" % [Counsel.task(w, p), " (%s)" % far if far != "" else "", "%d turns" % n if n > 1 else "this turn and one more" if n == 1 else "the last turn"], UIKit.CREAM if n > 1 else Color("#ff9a6a"),
			"%s plan. %s Your men hit %d%% harder at what it's about. If it runs out of days your side loses %d will." % [Counsel._whose(p.who), Counsel.gain(w, p), roundi((Counsel.HIT - 1.0) * 100), -Counsel.LATE])
	_held.visible = OurMan.held(w) and on
	if _held.visible: _held.say("menon" if w.state.lead == "" else w.state.lead, "They have %s. Break an army of theirs, or pay %s" % [v.b.hero_name, War.dr(OurMan.PRICE)], Color("#ffcbb8"), "He's with their baggage, so any army of theirs that breaks in the field gives him back. So does their capital. A click takes you to where you can pay for him.")
	var t := his_words(w)
	_his.visible = t.size() > 0 and on
	if _his.visible: _his.say(t.c, t.t, Color("#ffcbb8"), t.tip)

## what you know about his plan, in one line. {} while he has none
static func his_words(war: War) -> Dictionary:
	if not Scheme.live(war): return {}
	var S: Dictionary = war.state.scheme
	var him := war.leader("B")
	var at: Dictionary = war.town_at(war.battle.map.cells[War._i(S.base)]) if War._i(S.base) >= 0 else {}
	var where: String = " at %s" % at.name if at.size() else ""
	var o := {"c": WarTalk.foe(war), "t": "", "tip": ""}
	if Scheme.known(war):
		var days := War._i(S.march) - war.battle.turn
		o.t = "%s means to %s%s" % [him, Scheme._means(S.kind), "" if S.kind == "bleed" else ", and he's on his way" if Scheme.out(war) else ", and marches %s" % ("next" if days <= 1 else "in %d turns" % days)]
		o.tip = "Keep him from it and his side loses heart. A click takes you there."
	elif S.called == "wrong":
		o.t = "%s is up to something%s, and you guessed wrong" % [him, where]
		o.tip = "Send a company close to his stores and you'll see what he's packing."
	else:
		o.t = "%s is on the march. What's he after?" % him if Scheme.out(war) else "%s is getting ready%s. What for?" % [him, where]
		o.tip = "Say what it is and it costs him twice as much when you spoil it. Send a company close to his stores to see what he's packing first."
	return o

func _show_it() -> void:
	var p := Counsel.plan(w)
	if p.is_empty() or v.busy: return
	var L := _goals(p)
	if L.size(): v.rig.look_at_point(L[0] if L.size() == 1 else (L[0] + L[1]) * 0.5)

## say what he's up to, or go and look at it once that has been said
func _show_his() -> void:
	if v.busy: return
	if Scheme.can_name(w) and v.general and not Scheme.known(w): v.general.offer_war(); return
	var S: Dictionary = w.state.scheme
	var on: Array = S.targets if Scheme.known(w) and S.targets.size() else [S.base]
	if War._i(on[0]) >= 0: v.rig.look_at_point(v.field.cell_pos(v.b.map.cells[War._i(on[0])]))

func play(e: Dictionary) -> bool:
	if e.e == "captive":
		v.hud.banner("%s is free" % v.b.hero_name, "He was with their baggage. He'll be at your capital next turn" if e.what == "won" else "They've been paid. He'll be at your capital next turn", "gold")
		Audio.sfx("drill_shout")
		if not KingCharge.quick(v): await v.wait(1.2)
		sync()
		return true
	if e.e != "counsel": return false
	var quick := KingCharge.quick(v)
	var who: String = e.get("who", "")
	if e.what == "table": return true
	var name_: String = Counsel.NAME.get(who, "")
	match str(e.what):
		"took": v.hud.banner("%s plan" % Counsel._whose(who), Counsel.task(w, Counsel.plan(w)) if Counsel.plan(w).size() else "", "gold"); Audio.sfx("order")
		"got": v.hud.banner(str(e.n), "%s plan is %s done" % [Counsel._whose(who), "half" if Counsel.plan(w).size() else "all"], "gold")
		"off": v.hud.banner("%s was right" % name_, "%s loses %d will" % [w.leader("B"), int(e.will)], "gold"); Audio.sfx("war_seal")
		"late": v.hud.banner("%s ran out of days" % name_, "Your side loses %d will" % -Counsel.LATE, "red")
		"goes":
			var n: UnitNode = v.nodes.get(int(e.id))
			if n and not quick: await v._follow(n.position); n.anim_cheer()
			v.hud.banner("%s has gone by himself" % name_, "He's taken the %s. Put a company beside him and they're yours again" % e.get("u", "men"), "red"); Audio.sfx("horn")
		"falls_in": v.hud.banner("%s falls in with you" % name_, "The company takes your orders again", "gold"); Audio.sfx("drill_shout")
		"his_off": v.hud.banner("%s did it without you" % name_, "%s loses %d will" % [w.leader("B"), int(e.will)], "gold")
		"joined":
			var m: UnitNode = v.nodes.get(int(e.id))
			if m and not quick: await v._follow(m.position); m.anim_cheer()
			v.hud.banner(str(e.n), "They've joined you", "gold")
		"his_lost": v.hud.banner("%s lost his company" % name_, "Your side loses %d will" % -Counsel.HIS_LOST, "red")
	var said := CounselTalk.after(who, e.what, str(e.get("n", "")))
	var over: Unit = v.b.unit_by_id(int(e.id)) if e.has("id") else null
	if over == null: over = v.b.hero_of("A")
	if said != "" and over and not quick: await v._play_one({"e": "word", "id": over.id, "c": CounselTalk.face(who), "text": said})
	if not quick: await v.wait(1.2)
	sync()
	return true

## a face and one line, to be clicked
class Chip extends Button:
	var _pic := TextureRect.new()
	var _text: Label
	var _was := ""
	func _init(rim: Color) -> void:
		focus_mode = Control.FOCUS_NONE
		visible = false
		for st: Array in [["normal", Color(UIKit.GLAZE, 0.78), Color(rim, 0.55)], ["hover", Color(UIKit.GLAZE, 0.92), UIKit.GOLD], ["pressed", Color(UIKit.GLAZE, 0.95), Color.WHITE]]:
			add_theme_stylebox_override(st[0], UIKit.box(st[1], st[2], 1, 9, 6))
		_pic.custom_minimum_size = Vector2(26, 26)
		_pic.size = Vector2(26, 26)
		_pic.position = Vector2(6, 4)
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pic)
		_text = UIKit.label("", 15, UIKit.CREAM)
		_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text.position = Vector2(39, 6)
		add_child(_text)
	func say(face: String, t: String, col: Color, tip: String) -> void:
		tooltip_text = tip
		_text.add_theme_color_override("font_color", col)
		if t == _was: return
		_was = t
		_pic.texture = Portraits.texture(face, 64)
		_text.text = t
		custom_minimum_size = Vector2(_text.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 50.0, 34)
		size = custom_minimum_size
