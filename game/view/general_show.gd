class_name GeneralShow
extends Node3D
## The enemy general, as the player sees him across the field. His standard and his men turn to the one thing his plan
## depends on. Clicking him puts us behind his shoulder for a moment, looking where he looks, and brings out the wax
## tablet to say what he's up to. This also shows his plans being made, sprung and broken, his commands, the words said
## over people's heads, and the men who come out of hiding. BattleView owns one and passes it the events; nothing here
## changes the rules, except that picking a drawing asks Plan.say.

const EVENTS := ["plan", "look", "call", "word", "foe_command", "foe_mom", "hide", "reveal", "army", "ledger"]
const LOOK_FOR := 2.0            ## seconds behind his shoulder
const READ := 2.3                ## a line over somebody's head is left up at least so long
const FOE_RED := Color("#ff5a3c")

var v: BattleView
var bar: ArmyBar
var tablet: PlanTablet
var signs: PlanSigns
var looking := false             ## the camera is behind his shoulder, or on its way there or back
var _skip := false
var _flag: StandardNode = null
var _flag_of := 0                ## the id of the company it stands with
var _at := -1                    ## the hex he is looking at, as the screen last heard
var _stay := {}                  ## the view to go back to, while we're watching him
var _words: Array[Dictionary] = []
var _free_at := 0                ## when the line now being said has been up long enough
var _herald: PanelContainer
var _herald_l: Label
var _herald_tw: Tween

func _init(view: BattleView) -> void:
	v = view
	name = "GeneralShow"

func _ready() -> void:
	signs = PlanSigns.new(v.field, v)
	add_child(signs)
	bar = v.hud.army
	bar.tapped.connect(func(t: String) -> void: if v.touch: v.hud.show_words(t if not v.hud.tip.visible else ""))
	tablet = PlanTablet.new()
	v.hud.add_child(tablet)
	tablet.picked.connect(func(k: String) -> void: guess(k))
	_herald = PanelContainer.new()
	_herald.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.88), Color("#c25a48"), 1, 10, 8))
	_herald.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 9)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_herald.add_child(hb)
	hb.add_child(Icons.rect("horn", 26, Color("#ff9a72")))
	_herald_l = UIKit.title("", 23, Color("#ffcfb0"))
	hb.add_child(_herald_l)
	_herald.modulate.a = 0.0
	v.hud.add_child(_herald)

func _process(d: float) -> void:
	_place()
	_turn_men(d)
	_speak()
	var k := v.rig.shoulder_k
	if k > 0.0:
		UnitNode.grow = lerpf(UnitNode.grow, 1.0, k)
		# whatever stands between us and the thing he's looking at thins out
		var n: UnitNode = v.nodes.get(_flag_of)
		if n and _at >= 0 and k > 0.4: RenderingServer.global_shader_parameter_set("focus_pt", n.position.lerp(v.field.cell_pos(v.b.map.cells[_at]), 0.7) + Vector3(0, 1.0, 0))

## once behind the curtain
func warm(stage: Node3D, at: Vector3) -> void:
	signs.warm(at)
	var s := StandardNode.make("car", FOE_RED)
	stage.add_child(s)
	s.position = at
	for p: Dictionary in Plan.choices(): PlanTablet.drawing(p.k)
	signs.ring([{"i": v.field.cell_near(at.x, at.z).i, "r": 1, "what": "hinge"}])

func warmed() -> void:
	signs.warmed()
	signs.ring([])
	sync()

# ------------------------------------------------------------------ the look

func general() -> Unit: return Plan.general(v.b) if Plan.on(v.b) else null

## everything as the rules have it now
func sync() -> void:
	var b := v.b
	bar.sync(b)
	bar.visible = bar.visible and not v.drawing and not v.royal.throwing
	if not Plan.on(b): return
	var c := Plan.look(b)
	_look_at(c.i if c else -1)
	signs.give(Plan.sign_of(b) if b.turn_started else {})
	signs.ring(Plan.rings(b))

func _look_at(i: int) -> void:
	_at = i
	_raise_flag()
	if _flag: _flag.at = v.field.cell_pos(v.b.map.cells[i]) if i >= 0 else Vector3.INF

## his standard stands where its bearer stood; the man keeps his place beside it
func _raise_flag() -> void:
	var g := general()
	var n: UnitNode = v.nodes.get(g.id) if g else null
	if n == null: return
	if is_instance_valid(_flag) and _flag_of == g.id and _flag.get_parent() == n: return
	_flag = StandardNode.make(g.fac, UnitNode.CLOTH.get(g.fac, Color("#a3201f")).lightened(0.12))
	_flag_of = g.id
	n.add_child(_flag)
	_flag.position = Vector3(0.4, 0, 0.3)
	for m: Dictionary in n.men:
		if int(m.role) == Regalia.STANDARD and n.crowd.worn.has(m.h):
			n.crowd.remove(n.crowd.worn[m.h])
			n.crowd.worn.erase(m.h)

## the men of his company turn on the spot to look. Their painted edge keeps to the way the company faces
func _turn_men(d: float) -> void:
	var n: UnitNode = v.nodes.get(_flag_of)
	if n == null: return
	var want := 0.0
	if _at >= 0 and not n.routed and n._step <= 0.5 and not n.fighting:
		var to := v.field.cell_pos(v.b.map.cells[_at]) - n.position
		if Vector2(to.x, to.z).length() > 0.5: want = wrapf(atan2(to.x, to.z) + PI - n.body.rotation.y, -PI, PI)
	n.gaze = want if absf(angle_difference(n.gaze, want)) < 0.004 else lerp_angle(n.gaze, want, 1.0 - exp(-d * 3.4))
	if is_instance_valid(_flag) and n.men.size() and not n.beasts:
		# where the bearer stands, among men who have turned
		for m: Dictionary in n.men:
			if int(m.role) != Regalia.STANDARD or not m.alive: continue
			_flag.global_position = (n.man_pos(m) + Vector3(0, 0, 0)) + Basis(Vector3.UP, n.body.rotation.y + n.gaze) * Vector3(0.24, 0, -0.16)
			_flag.global_position.y = float(n.height_fn.call(_flag.global_position.x, _flag.global_position.z)) if n.height_fn.is_valid() else n.position.y
			break
	elif is_instance_valid(_flag): _flag.position = n.body.basis * Vector3(1.7, 0, 1.2)

## what the pointer adds when it rests on a company
func words(o: Unit) -> String:
	var t := ""
	if o == general():
		if takes(o): t += "\n[color=#eabd45]He keeps looking at something. Click him to see what[/color]"
		elif _at >= 0: t += "\n[color=#eabd45]He keeps looking at something[/color]"
		if Plan.read(v.b) and Plan.live(v.b): t += "\n%s: %s" % [Plan.NAMES[v.b.plan.kind], Plan.TELLS[v.b.plan.kind]]
	if Breath.due(v.b, o): t += "\n[color=#8fcf6a]No enemy within %d hexes, so they'll get %d back next turn, up to %d%% of full strength[/color]" % [Breath.NEAR, Breath.gain(o), roundi(Breath.MOST * 100)]
	return t

## is this a click on him, and not a blow at him
func takes(o: Unit) -> bool:
	if o == null or v.preview or o != general() or _at < 0: return false
	if v.sel == null: return true
	if v.mode == "act" or v.moved: return not o in v.b.targets_from(v.sel, v.b.hex_of(v.sel))
	return not v.atk_set.has(v.b.hex_of(o).i)

func tap(o: Unit) -> void:
	v.busy = true
	v.hud.hide_forecast()
	v.hud.hover_tip("")
	if v.prompts and v.prompts.cur in ["look", "call"]: v.prompts.close()       # he's doing it
	await look()
	v.busy = false
	if v.sel == null: v.info_unit = o
	v._refresh()
	offer()

## behind his shoulder, looking where he looks, and back. A click cuts it short
func look() -> void:
	var g := general()
	var n: UnitNode = v.nodes.get(g.id) if g else null
	if n == null or _at < 0: return
	looking = true
	_skip = false
	var hidden := _hide_signs(true)
	v.rig.enabled = false
	v.rig.shoulder = shoulder_at(n, v.field.cell_pos(v.b.map.cells[_at]))
	Structures.set_param("gone", 1.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(v.hud, "modulate:a", 0.0, 0.3)
	await _swing(1.0, 0.75)
	# a light falls on it, so there's no doubt which spot he means
	Fx.of(v)._ripple(Fx.ground(v.field.cell_pos(v.b.map.cells[_at])), Color(1.0, 0.82, 0.4, 0.9), HexMap.HW * 0.7, 1.7, true)
	await _pause(LOOK_FOR)
	tw = create_tween()
	tw.tween_property(v.hud, "modulate:a", 1.0, 0.35).set_delay(0.2)
	await _swing(0.0, 0.6)
	v.rig.enabled = true
	_hide_signs(false, hidden)
	Structures.set_param("gone", 0.0)
	looking = false

func _swing(to: float, secs: float) -> void:
	var from := v.rig.shoulder_k
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t = 1.0 if _skip or v.hud.auto else minf(1.0, t + get_process_delta_time() / secs)
		v.rig.shoulder_k = lerpf(from, to, smoothstep(0.0, 1.0, t))

func _pause(secs: float) -> void:
	var t := 0.0
	while t < secs and not _skip and not v.hud.auto:
		await get_tree().process_frame
		t += get_process_delta_time()

func _input(e: InputEvent) -> void:
	if not looking: return
	var go: bool = e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventScreenTouch and e.pressed
	if go: _skip = true
	if go or e is InputEventMouseButton: get_viewport().set_input_as_handled()

## where to stand for it: a little behind him and to one side, higher when there are walls about him
func shoulder_at(n: UnitNode, to: Vector3) -> Transform3D:
	var p := n.position
	var way := to - p
	way.y = 0
	if way.length() < 0.6: way = v._centre("A") - p; way.y = 0
	way = way.normalized()
	var right := way.cross(Vector3.UP)
	var cls: String = n.info.cls
	var tall := 5.2 if cls == "ele" else 2.7 if n.info.mounted or cls == "chariot" else 1.8
	var far := Vector2(to.x - p.x, to.z - p.z).length()
	var c := v.b.hex_of(v.b.unit_by_id(n.id))
	var built := func(x: Cell) -> bool: return x != null and x.t in ["wall", "gate", "fort", "town", "temple"]
	var walls: bool = v.b.map.within(c, 1).any(built)
	# over whichever shoulder has the fewer walls beside it
	if walls:
		var in_way := [0, 0]
		for s in 2:
			for k: float in [0.4, 1.0, 1.6]:
				var q := p + way * HexMap.HW * k + right * (3.2 if s == 0 else -3.2)
				if built.call(v.field.cell_at_world(q.x, q.z)): in_way[s] += 1
		if in_way[1] < in_way[0]: right = -right
	var up := 3.4 if built.call(c) else 3.0 if walls else 1.2
	var back := 4.4 + tall * 0.5 + up * 0.45
	var eye := p - way * back + right * 1.7 + Vector3(0, tall + up, 0)
	for i in 8:
		var g := v.field.height_at(eye.x, eye.z) + 1.6
		if eye.y < g: eye.y = g
		# ground in the way: climb until what he sees can be seen
		var hid := 0.0
		for s: float in [0.3, 0.5, 0.7, 0.85]:
			var q := eye.lerp(to + Vector3(0, 1.2, 0), s)
			hid = maxf(hid, v.field.height_at(q.x, q.z) + 0.3 - q.y)
		if hid <= 0.0: break
		eye.y += hid * 0.7 + 0.3
	# a little over the spot itself, so there's some country behind it
	var aim := to + Vector3(0, 1.0 + minf(far, 24.0) * 0.05, 0)
	return Transform3D(Basis.looking_at(aim - eye), eye)

## plates, orders and marks have no place in what he sees
func _hide_signs(on: bool, were: Array = []) -> Array:
	if on:
		v.field.clear_marks()
		v._no_marks()
		signs.visible = signs._sign.begins_with("birds") or signs._sign.begins_with("dust")
		for m in signs._rings: m.visible = false
		for id in v.nodes:
			var n: UnitNode = v.nodes[id]
			for x: Node3D in [n.bar_bg, n.ring, n.wreath]:
				if x and x.visible: x.visible = false; were.append(x)
		return were
	for x in were: if is_instance_valid(x): x.visible = true
	signs.visible = true
	for m in signs._rings: if is_instance_valid(m): m.visible = true
	return []

# ------------------------------------------------------------------ saying what he's up to

func offer() -> void:
	var b := v.b
	if not Plan.can_call(b) or v.busy: return
	tablet.touch = v.touch
	if v.prompts and not v.prompts.off(): FieldPrompts.mark_seen("call")         # the tablet says all of that itself
	tablet.open(b.plan.used.filter(func(k: String) -> bool: return k != b.plan.kind))
	Audio.sfx("order", Vector3.INF, -6.0)

func guess(k: String) -> void:
	if v.busy or not Plan.can_call(v.b): tablet.close(); return
	tablet.close()
	v.busy = true
	Plan.say(v.b, k)
	await v.play(v.b.take_events())
	v.busy = false
	v._refresh()

func _place() -> void:
	var vs := v.get_viewport().get_visible_rect().size
	if tablet.visible:
		if v.busy or v.hud.forecast.visible or v.b.over or not Plan.can_call(v.b): tablet.close()
		var s := tablet.get_combined_minimum_size()
		tablet.size = s
		tablet.position = Vector2(vs.x - s.x - 10.0, v.hud.under())
	if _herald.modulate.a > 0.0:
		_herald.size = Vector2.ZERO
		_herald.position = Vector2((vs.x - _herald.size.x) * 0.5, v.hud.under())

## right click or Esc
func back_out() -> bool:
	if not tablet.visible: return false
	tablet.close()
	return true

# ------------------------------------------------------------------ what happens

## before any event is shown: if we were watching him and this isn't about him, go back to the field
func before(e: Dictionary) -> void:
	if _stay.size() and not e.e in ["word", "look", "army", "ledger", "chron", "text", "reveal"]: await _go_back()

## an army is breaking: nobody finishes his sentence, and the view goes on from wherever it is
func clear() -> void:
	_words.clear()
	if _herald_tw: _herald_tw.kill()
	_herald.modulate.a = 0.0
	tablet.close()
	if _stay.is_empty(): return
	_stay = {}
	_curtain(false)

func done() -> void:
	if _stay.size(): _go_back()
	sync()

func _go_back() -> void:
	var s := _stay
	_stay = {}
	v.rig._goal_target = s.t; v.rig._goal_dist = s.d; v.rig._goal_yaw = s.y
	_curtain(false)
	await v.wait(0.35)

## the orders and the cards are out of the way while something big is on
func _curtain(on: bool) -> void:
	if v.hud.auto: return
	v.hud.clear_for_fight(on)
	v.hud.ord.modulate.a = 0.0 if on else 1.0

## go and look at a spot for a while
func _watch(p: Vector3, near := 30.0, yaw := INF) -> void:
	if v.hud.auto: return
	var r := v.rig
	if _stay.is_empty(): _stay = {"t": r._goal_target, "d": r._goal_dist, "y": r._goal_yaw}
	v._no_marks()
	r.look_at_point(p, near)
	if yaw != INF: r._goal_yaw = r._goal_yaw + wrapf(yaw - r._goal_yaw, -PI, PI)

func play(e: Dictionary) -> void:
	var b := v.b
	match e.e:
		"plan": await _show_plan(e)
		"look":
			_look_at(int(e.i))
			if _stay.size(): await v.wait(1.3 if int(e.i) >= 0 else 0.3)
		"call":
			v.hud.banner("You've read him" if e.right else "That isn't it", Plan.NAMES[e.k] if e.right else "He gets 1 momentum", "gold" if e.right else "red")
			Audio.sfx("spear_won" if e.right else "rear", Vector3.INF, -3.0)
			v.hud.set_top(b, b.scenario.objective() if b.scenario else "")
			bar.set_mom(b.foe_mom)
			signs.ring(e.rings)
			for r: Dictionary in e.rings: v._ripple(v.field.cell_pos(b.map.cells[int(r.i)]), (int(r.r) + 0.5) * HexMap.HW)
			if e.rings.size(): await v._follow(v.field.cell_pos(b.map.cells[int(e.i)]))
			await v.wait(0.8)
		"word":
			var who := b.unit_by_id(int(e.id))
			if who: say(who.id, e.c, who.name, e.text)
			if _stay.size(): await v.wait(1.5)
		"foe_mom": bar.set_mom(int(e.n))
		"foe_command": await _show_command(e)
		"army":
			bar.moved(e)
			if _stay.size(): await v.wait(0.9)
		"ledger":
			if e.has("side"): bar.because(e.side, e.why, float(e.n))
		"hide": for id in e.ids: v._lift(int(id))
		"reveal": await _show_reveal(e)

func say(id: int, face: String, who: String, t: String) -> void: _words.append({"id": id, "c": face, "n": who, "t": t})

## one line at a time over the head of whoever says it, and nobody waits for it
func _speak() -> void:
	if _words.is_empty() or _herald.modulate.a > 0.05 or Time.get_ticks_msec() < _free_at or v.hud.dialogue_open() or looking or _filming(): return
	var w: Dictionary = _words.pop_front()
	var n: UnitNode = v.nodes.get(int(w.id))
	var u := v.b.unit_by_id(int(w.id))
	if n == null or u == null: return
	_free_at = Time.get_ticks_msec() + int(READ * 1000.0 / clampf(v.spd, 1.0, 2.0))
	var up := 6.2 if u.cls == "ele" else 4.4
	v.hud.shout(w.c, w.n, w.t, n, func() -> Vector3: return n.global_position + Vector3(0, up, 0))

## a scene is on with the orders and the cards put away: a line said now would be read by nobody
func _filming() -> bool: return v.hud.modulate.a < 0.9 or v.has_node("BreakShow")

func herald(t: String) -> void:
	_herald_l.text = t
	if _herald_tw: _herald_tw.kill()
	_herald_tw = create_tween()
	_herald_tw.tween_property(_herald, "modulate:a", 1.0, 0.15)
	_herald_tw.tween_interval(1.9)
	_herald_tw.tween_property(_herald, "modulate:a", 0.0, 0.4)

## a horn, his name and what he has ordered, and a red light over the companies it falls on
func _show_command(e: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	herald("%s: %s" % [e.name, e.n])
	bar.set_mom(int(e.left))
	Audio.sfx("horn", n.position if n else Vector3.INF)
	if n: n.anim_cheer(); v._settle_later(n, 1.2)
	var mid := Vector3.ZERO
	var on: Array[UnitNode] = []
	for id in e.ids: if v.nodes.has(int(id)): on.append(v.nodes[int(id)]); mid += v.nodes[int(id)].position
	if on.size(): await _see(mid / on.size())
	for x in on: mark(x)
	if int(e.i) >= 0: Fx.burst(v, v.field.cell_pos(v.b.map.cells[int(e.i)]), "fear", HexMap.HW * 0.7)
	await v.wait(0.9)

## bring a spot into view, clear of the bar at the top and the orders at the bottom
func _see(p: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	var vs := get_viewport().get_visible_rect().size
	var at := cam.unproject_position(p)
	if v.hud.auto or not cam.is_position_behind(p) and Rect2(70, 130, vs.x - 140, vs.y - 280).has_point(at): return
	v.rig.look_at_point(p)
	await v.wait(0.45)

## the whole screen takes a colour for a blink
func _blaze(col: Color, secs: float) -> void:
	if v.hud.auto: return
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.hud.add_child(r)
	v.hud.move_child(r, 0)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(r.queue_free)

func mark(n: UnitNode, col := FOE_RED) -> void:
	n.flash(col)
	Fx.of(v)._ripple(Fx.ground(n.position), Color(col, 0.95), HexMap.HW * 0.62, 0.9, true)

func _show_reveal(e: Dictionary) -> void:
	var at := v.field.cell_pos(v.b.map.hex_at(int(e.q), int(e.r)))
	_watch(at, 27.0)
	await v.wait(0.4)
	signs.give({})
	var n := v._spawn(e, false)
	Audio.sfx("horn", at)
	Fx.burst(v, at, "dust")
	# they come forward out of wherever they were
	n.position = at + n.body.global_basis.z * 3.4
	n.pace = v.spd
	n.shift(at, 0.7 / v.spd, false)
	mark(n, FOE_RED if e.why == "sprung" else UIKit.GOLD)
	v._pop(at + Vector3(0, 4.6, 0), {"sprung": "Out of hiding", "found": "Found them"}.get(e.why, "They come out"), UIKit.RED if e.why == "sprung" else UIKit.GOLD, 1.1)
	await v.wait(0.8)

func _show_plan(e: Dictionary) -> void:
	var b := v.b
	var g := general()
	var n: UnitNode = v.nodes.get(g.id) if g else null
	match e.what:
		"made":
			# he tells his officers, and then he looks. We see both
			if n == null: return
			_watch(n.position, 40.0)
			Audio.sfx("order", n.position)
			await v.wait(0.7)
		"dropped":
			_look_at(-1)
			herald("%s gives up his plan" % g.name if g else "He gives up his plan")
			await v.wait(0.9)
		"sprung": await _sprung(e, n)
		"broken": await _broken(e, n)

## it comes down on us: the drums, his strikers lit one after another, and time held for a breath
func _sprung(e: Dictionary, n: UnitNode) -> void:
	signs.ring([])
	signs.give({})
	var on: Array[UnitNode] = []
	var mid := Vector3.ZERO
	for id in e.ids: if v.nodes.has(int(id)): on.append(v.nodes[int(id)]); mid += v.nodes[int(id)].position
	_curtain(true)
	_blaze(Color(0.75, 0.08, 0.04, 0.42), 1.1)
	Audio.sfx("rear", Vector3.INF)
	Audio.sfx("horn", Vector3.INF, -2.0)
	if on.size(): _watch(mid / on.size(), 34.0)
	elif n: _watch(n.position, 34.0)
	await v.wait(0.45)
	v.hud.banner("He springs his plan", Plan.NAMES[e.k], "red")
	for x in on:
		mark(x)
		x.anim_cheer(); v._settle_later(x, 1.2)
		Audio.sfx("thud", x.position)
		Fx.shake(v, 0.3, x.position)
		await v.wait(0.22)
	await v.wait(1.1)
	_look_at(-1)

## we have broken it. His standard drops, his men look round, and ours see it
func _broken(e: Dictionary, n: UnitNode) -> void:
	var b := v.b
	signs.give({})
	_curtain(true)
	var i := int(e.i)
	if i >= 0:
		# first the thing it all hung on
		var p := v.field.cell_pos(b.map.cells[i])
		_watch(p, 30.0)
		await v.wait(0.5)
		Audio.sfx("spear_won", Vector3.INF)
		_blaze(Color(1.0, 0.78, 0.34, 0.5), 0.9)
		Fx.burst(v, p, "command", HexMap.HW * 3.0)
		Fx.shake(v, 0.45, p)
		for id in e.ids:
			var x: UnitNode = v.nodes.get(int(id))
			if x: x.flash(UIKit.GOLD); x.anim_hurt(); v._settle_later(x, 1.0)
		await v.wait(0.5)
	signs.ring([])
	v.hud.banner("You've broken his plan", Plan.NAMES[e.k], "gold")
	Audio.sfx("horn", Vector3.INF, -3.0)
	for id in v.nodes:
		var x: UnitNode = v.nodes[id]
		if x.info.side == "A" and not x.routed and not x.fighting: x.anim_cheer(); v._settle_later(x, 1.6)
	await v.wait(0.8)
	if n:
		# then him, from in front, as the standard comes down
		var from := v.field.cell_pos(b.map.cells[i]) if i >= 0 else v._centre("A")
		var d := from - n.position
		_watch(n.position + Vector3(0, 0.8, 0), 14.0, atan2(d.x, d.z) + 0.35)
		await v.wait(0.45)
		if is_instance_valid(_flag): _flag.let_go(5.0)
		_look_at(-1)
		n.anim_hurt(); v._settle_later(n, 0.9)
		v._slowmo(0.45, 0.6)
		await v.wait(StandardNode.FALL)
		Audio.sfx("collapse", n.position, -4.0)
		Fx.of(v).dust(Fx.ground(n.position), 10, 2.4)
		Fx.shake(v, 0.35, n.position)
		await v.wait(0.7)
