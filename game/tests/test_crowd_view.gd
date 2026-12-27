extends GutTest
## Who is who in a crowd, and what a click on the crowd does. At the ford and under the walls of Lilybaeum: no two signs lie
## over each other, a crush opens up, the walls in front of a fight go down and come up again, what glows takes the click, and
## a miss leaves the chosen company chosen. Clicks are real ones, pushed at the screen.

const AT := {"halycus": 2, "lily": 3}
var _was := []
var _gut: CanvasLayer

func before_all() -> void:
	var w := get_window()
	_was = [w.size, w.content_scale_mode, w.content_scale_size]
	w.size = Vector2i(1366, 768)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1612, 906)
	for x: Node in w.find_children("GutLayer", "CanvasLayer", true, false): x.hide(); _gut = x

func after_all() -> void:
	if _gut: _gut.show()
	var w := get_window()
	w.size = _was[0]
	w.content_scale_mode = _was[1]
	w.content_scale_size = _was[2]

func before_each() -> void: FieldPrompts.enabled = false
func after_each() -> void: await wait_process_frames(2)

func _view(key: String, ready := Callable()) -> BattleView:
	var c := Campaign.create()
	c.data.ch = AT[key]
	c.data.wears = "menon"
	var b := Chapters.make(key).build(c, 1.0, 5)
	b.auto = true
	b.start()
	if ready.is_valid(): ready.call(b)
	b.take_events()
	b.auto = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 60.0
	v.resume()
	await wait_until(func() -> bool: return not v.busy, 20.0)
	await wait_process_frames(3)
	return v

func _mouse(v: Node, p: Vector2, down: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if which == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	e.position = v.get_viewport().get_screen_transform() * p
	e.global_position = e.position
	v.get_viewport().push_input(e)

func _move(v: Node, p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = v.get_viewport().get_screen_transform() * p
	m.global_position = m.position
	m.relative = Vector2(1, 0)
	v.get_viewport().push_input(m)

func _click(v: Node, p: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	_move(v, p)
	await wait_process_frames(1)
	_mouse(v, p, true, which)
	await wait_process_frames(2)
	_mouse(v, p, false, which)
	await wait_process_frames(4)

func _see(v: BattleView, p: Vector3, dist := 40.0) -> void:
	v.rig.look_at_point(p, dist)
	v.rig.snap()
	await wait_process_frames(3)

func _lay(v: BattleView) -> void:
	for i in 6: v._plates_in = 0; v._spread_plates(0.1)

## a lump of both sides about one hex, close as they can stand
func _lump(b: Battle) -> void:
	var g: Cell = b.map.cells.filter(func(c: Cell) -> bool: return c.t == "gate" or c.water() and c.cost() < 99)[0]
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return u.cls != "siege")
	var his := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	for u: Unit in ours.slice(0, 9) + his.slice(0, 6):
		var free := b.map.cells.filter(func(c: Cell) -> bool: return c.cost() < 99 and not c.edge and b.unit_at(c) == null)
		free.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(x, g) < HexMap.dist(y, g) if HexMap.dist(x, g) != HexMap.dist(y, g) else x.i < y.i)
		b.place_unit(u, free[0])

func test_no_two_signs_lie_over_each_other_in_a_crush() -> void:
	for key: String in AT:
		var v: BattleView = await _view(key, _lump)
		var mid := v.b.side_units("A").filter(func(u: Unit) -> bool: return u.cls != "siege")[2] as Unit
		for dist: float in [34.0, 44.0]:
			await _see(v, v.nodes[mid.id].position, dist)
			_lay(v)
			assert_gt(v.plates.size(), 10, key)
			var worst := 0.0
			for i in v.plates.size(): for j in i:
				var both := (v.plates[i] as Rect2).intersection(v.plates[j])
				worst = maxf(worst, both.get_area() / minf(v.plates[i].get_area(), v.plates[j].get_area()))
			assert_lt(worst, 0.12, "%s from %d: the worst two" % [key, int(dist)])

func test_a_crush_opens_up_for_whoever_is_pointed_at() -> void:
	var v: BattleView = await _view("halycus", _lump)
	var n: UnitNode = null
	for x: UnitNode in v.nodes.values(): if x.covers and x.pressed and x.info.side == "A": n = x
	assert_not_null(n, "somebody is in a crush")
	if n == null: return
	assert_eq(n._way_to, 1.0, "his pikes and standard are down")
	v._point_out(n.id)
	await wait_process_frames(6)
	assert_eq(n._way_to, 0.0, "and up again for the one he points at")
	assert_eq(n._lifted, 2)
	assert_eq(float(n._ring_mat.get_shader_parameter("beckon")), 1.0)
	v._point_out(-1)
	await wait_process_frames(6)
	assert_eq(n._way_to, 1.0)
	assert_eq(n._lifted, 0)

func test_walls_in_front_of_a_fight_go_down_and_come_up_again() -> void:
	var v: BattleView = await _view("lily")
	var b := v.b
	var f := v.field
	f.clear_marks()
	await wait_process_frames(2)
	f._ask_sink()
	assert_eq(f._sink_to.size(), 0, "nobody has come near the walls yet, and they stand")
	var gate: Cell = b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate())[0]
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return not o.hero and o.cls != "siege")[0]
	var inside: Cell = b.map.within(gate, 2).filter(func(c: Cell) -> bool: return c.t == "town" and b.unit_at(c) == null)[0]
	var out: Cell = b.map.within(gate, 3).filter(func(c: Cell) -> bool: return c.t != "town" and c.cost() < 99 and b.unit_at(c) == null)[0]
	v.nodes[u.id].position = f.cell_pos(out)
	var foe: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "")[0]
	v.nodes[foe.id].position = f.cell_pos(inside)
	var way := f.cell_pos(gate) - f.cell_pos(inside)
	v.rig._goal_yaw = atan2(way.x, way.z)
	await _see(v, f.cell_pos(gate), 40.0)
	f._ask_sink()
	assert_true(f._sink_to.has(gate.i), "the gate is between us and them")
	for i in 20: f._sink_walls(0.1)
	assert_eq(f.sunk_at(gate), 1.0)
	assert_true(f._sink.size() < b.map.cells.size() * 0.3, "and only the walls there: %d" % f._sink.size())
	# a film wants them whole
	f._sight_film = true
	f._ask_sink()
	for i in 20: f._sink_walls(0.1)
	assert_eq(f.sunk_at(gate), 0.0)
	assert_eq(f._sink.size(), 0)

func _siege(b: Battle) -> void:
	var gate: Cell = b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate())[0]
	for c in b.map.within(gate, 1):
		var o := b.unit_at(c)
		if o: b.place_unit(o, b.map.cells.filter(func(x: Cell) -> bool: return x.cost() < 4 and b.unit_at(x) == null and HexMap.dist(x, gate) > 6)[0])
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return not o.hero and o.cls != "siege")[0]
	var town := b.map.within(gate, 3).filter(func(c: Cell) -> bool: return c.t == "town")
	var spots := b.map.neighbors(gate).filter(func(c: Cell) -> bool: return c.cost() < 99 and c.t != "town" and b.unit_at(c) == null)
	spots.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(x, town[0]) > HexMap.dist(y, town[0]))
	b.place_unit(u, spots[0])

func test_a_click_anywhere_on_the_lit_gate_strikes_it() -> void:
	var v: BattleView = await _view("lily", _siege)
	var b := v.b
	var gate: Cell = b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate())[0]
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return not o.hero and HexMap.dist(o, gate) == 1)[0]
	# from outside, as he looks at it: the doors stand up in front of the town
	var way := v.field.cell_pos(b.hex_of(u)) - v.field.cell_pos(gate)
	v.rig._goal_yaw = atan2(way.x, way.z)
	await v._select(u)
	assert_true(v.atk_set.has(gate.i), "it glows")
	await _see(v, v.field.cell_pos(gate), 36.0)
	for i in 20: v.field._ask_sink(); v.field._sink_walls(0.1)
	var hp := gate.gate_hp
	# half way up the doors, where the ground behind the pointer is the town
	var sp := v.rig.cam.unproject_position(v.field.cell_pos(gate) + Vector3(0, 1.9 if v.field.sunk_at(gate) > 0.5 else 3.4, 0))
	var g := v.rig.ground_at(sp)
	assert_ne(v.field.cell_at_world(g.x, g.z), gate, "the hex behind it is another")
	assert_null(v._pick_unit(sp), "nobody stands in the way of this click")
	assert_eq(v._glowing(sp), gate)
	await _click(v, sp)
	await wait_until(func() -> bool: return not v.busy, 20.0)
	assert_lt(gate.gate_hp, hp, "the click went to the gate")

func test_a_miss_keeps_the_chosen_company_and_says_so() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return not o.hero and b.can_order(o))[0]
	await v._select(u)
	var far: Cell = null
	for c in b.map.cells:
		if c.edge or v.rg.has(c.i) or b.map.within(c, 2).any(func(x: Cell) -> bool: return b.unit_at(x) != null or v.rg.has(x.i)): continue
		far = c
		break
	assert_not_null(far)
	await _see(v, v.field.cell_pos(far), 34.0)
	await _click(v, v.rig.cam.unproject_position(v.field.cell_pos(far)))
	assert_eq(v.sel, u, "still chosen")
	assert_true(v.hud.hint.visible)
	assert_string_contains(v.hud.hint_l.text, "can't get there")
	await _click(v, v.rig.cam.unproject_position(v.field.cell_pos(far)), MOUSE_BUTTON_RIGHT)
	assert_null(v.sel, "a right click lets go")

func test_the_forecast_gives_three_reasons_and_keeps_the_rest() -> void:
	var f := {"a": {"mods": [["Flank attack", 1.25], ["Tired", 0.9], ["High ground", 1.1], ["Charge", 1.3], ["Their general has a plan", 0.7]]}, "c": {}}
	var l := Hud.reasons(f)
	assert_eq(l[0].size(), 3)
	assert_eq(l[1].size(), 2)
	assert_string_contains(l[0][0], "Their general has a plan -30%")
	assert_string_contains(l[0][1], "Charge")
	f.says = ["One", "Two", "It costs you with Craterus"]
	f.theft = "It costs you with Craterus"
	f.breaks = true
	f.town = ["The town will shut its gates"]
	l = Hud.reasons(f)
	assert_eq(l[0].size(), 3)
	assert_string_contains(l[0][0], "This breaks them")
	assert_string_contains(l[0][1], "Craterus")
	assert_string_contains(l[0][2], "plan", "and what the numbers rest on")
	assert_eq(l[0].size() + l[1].size(), 10)

func test_long_names_fit_the_forecast() -> void:
	var v: BattleView = await _view("lily", _lump)
	var b := v.b
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return not o.hero and o.cls != "siege")[0]
	var t: Unit = b.side_units("B")[0]
	u.name = "Hypaspists of the Line, Bane of Bostar"
	v.hud.show_forecast(u, t, b.forecast(u, t), ["Strike", func() -> void: pass], [], func() -> void: pass)
	await wait_process_frames(4)
	var said := v.hud.fc_words.find_children("*", "Label", true, false).filter(func(x: Label) -> bool: return x.text == u.name)
	assert_eq(said.size(), 1)
	assert_false((said[0] as Label).clip_text)
	assert_eq((said[0] as Label).get_visible_line_count(), (said[0] as Label).get_line_count(), "all of it is there")
	assert_true(v.hud.get_viewport_rect().encloses(v.hud.forecast.get_global_rect()))

func test_a_leaf_says_what_it_was_for_once() -> void:
	var v: BattleView = await _view("lily")
	var b := v.b
	var u := b.hero_of("A")
	var d: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "" and o.cap == "")[0]
	Rivals._leaf(b, u, 1, d.name)
	Rivals._extra(b, "his_x", 1, "You took his kill")
	for e: Dictionary in b.take_events(): v.wing.play(e)
	var bar := v.hud.army
	assert_not_null(bar._why_now)
	var words := func() -> String: return (bar._why_now.find_children("*", "Label", true, false)[0] as Label).text
	assert_string_contains(words.call(), "You +1. ")
	assert_string_contains(words.call(), "broke " + d.name)
	assert_eq(bar._why_line.size(), 1, "the other waits its turn")
	assert_string_contains(bar._why_line[0][0], "Perdiccas +1. You took his kill")
	assert_true(v.hud.get_viewport_rect().encloses(bar._why_now.get_global_rect()))

func test_nothing_is_laid_over_the_line_that_says_why() -> void:
	var v: BattleView = await _view("halycus")
	v.hud.army.say_why("Craterus +1. Craterus' Veterans broke Numidians", UIKit.GREEN)
	v.general.herald("Gisgo: Wheel")
	v.hud.set_warning("Menon could fall this turn")
	v.hud.say_hint("Pick a company")
	await wait_process_frames(6)
	var why: Rect2 = v.hud.army._why_now.get_global_rect()
	for c: Control in [v.general._herald, v.hud.warn, v.hud.hint]:
		if c.visible: assert_false(why.intersects(c.get_global_rect()), str(c.name))

func test_the_count_says_why_when_men_run_and_when_they_rally() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var his := Rivals.men(b)
	Rivals._leaf(b, his[0], 2, "Libyan Spearmen")
	Rivals._leaf(b, his[1], 1, "Numidians")
	b.take_events()
	var was := Rivals.counts(b)
	his[0].routed = true
	Rivals.broke(b, his[0], null)
	his[0].routed = false
	Rivals.rallied(b, his[0])
	var es := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "leaf")
	assert_eq(es.size(), 2)
	assert_eq(WingShow.why_words(b, es[0], was), "Craterus -1. %s ran" % b.called(his[0]), "his next best takes its place")
	assert_eq(WingShow.why_words(b, es[1], es[0].count), "Craterus +1. %s rallied" % b.called(his[0]))
	his[1].routed = true
	Rivals.broke(b, his[1], null)
	assert_eq(WingShow.why_words(b, b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "leaf")[0], was), "", "nobody was counting on them")

func test_a_planned_blow_picks_out_the_one_it_falls_on() -> void:
	var v: BattleView = await _view("halycus", _lump)
	var b := v.b
	var foe: Unit = null
	for u: Unit in b.side_units("A"):
		if u.hero or not b.can_order(u): continue
		await v._select(u)
		for t: Unit in b.side_units("B"): if v.atk_set.has(b.hex_of(t).i) and b.attack_spot(u, t, false): foe = t
		if foe: break
	assert_not_null(foe, "somebody has somebody to strike")
	if foe == null: return
	v._plan_attack(v.sel, foe)
	await wait_process_frames(3)
	assert_true(v.hud.fc.visible if "fc" in v.hud else true)
	for n: UnitNode in v.nodes.values(): if n.visible: assert_eq(n._lifted, 2 if n.id == foe.id else 0, n.info.name)
	v._drop_plan()
	await wait_process_frames(8)
	assert_ne((v.nodes[foe.id] as UnitNode)._lifted, 2)
