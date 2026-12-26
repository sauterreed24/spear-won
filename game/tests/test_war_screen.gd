extends GutTest
## The battle screen of a War with a dozen companies a side: the panels fit, the sides are told apart, the pointer picks what
## is under it, and the orders a company keeps are on the screen.

const G := preload("res://tests/field_ground.gd")

func before_all() -> void: get_tree().root.content_scale_size = Vector2i(1366, 768)
func after_all() -> void:
	get_tree().root.content_scale_size = Vector2i.ZERO
	UnitNode.sides = {}

func _view(b: Battle) -> BattleView:
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.spd = 60.0
	v.hud.visible = true
	v.rig.look_at_point(v.field.cell_pos(G.mid(b)), 40.0)
	v.rig.snap()
	v._refresh()
	return v

## two lines a hex apart, our general behind, the ground ours to give orders on
func _two(gap := 1, foe := "car", pfac := "mac", kind := "hoplite") -> Battle:
	var b := G.war(foe, pfac)
	b.scenario.state.landing = {}
	for i in 5:
		G.put(b, "A", i - 2, gap, kind)
		G.put(b, "B", i - 2, 0)
	G.put(b, "A", 0, gap + 2, "hero", {"hero": true, "name": "Menon"})
	b.phase = "player"
	b.cp = 6
	b.newly = {}
	b.events.clear()
	return b

func _ours(b: Battle) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
func _his(b: Battle) -> Array: return b.side_units("B")

func _fits(v: BattleView, what: String) -> void:
	var h := v.hud
	var box := h.forecast.get_global_rect()
	var words := h.fc_words.get_global_rect()
	assert_false(box.intersects(h.end_btn.get_global_rect()), "%s: End turn is free" % what)
	assert_gte(box.position.y, 0.0, "%s: on the screen" % what)
	assert_gte(box.position.x, 0.0)
	assert_lte(box.end.y, v.hud.ord.position.y, "%s: on the screen" % what)
	for x: Button in h.fc_box.find_children("*", "Button", true, false):
		if x.is_visible_in_tree(): assert_true(box.grow(1).encloses(x.get_global_rect()), "%s: its buttons are in it" % what)
	if words.size.y <= h._fc_scroll.size.y + 1.0:
		assert_lt(box.size.y - words.size.y, 130.0, "%s: no empty paper under the words" % what)

func test_a_tall_forecast_and_then_a_short_one_both_fit() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(3)
	var u: Unit = _ours(b)[2]
	var t: Unit = _his(b)[2]
	var f := b.forecast(u, t)
	var tall := f.duplicate(true)
	tall.bolt = []
	for i in 14: tall.bolt.append("The ground helps them here and there and there again")
	tall.fall = "He could fall here"
	v.hud.show_forecast(u, t, tall, ["Strike", func() -> void: pass], [["From another side", func() -> void: pass, "strike", false, ""]], func() -> void: pass)
	await wait_process_frames(4)
	_fits(v, "tall")
	var high := v.hud.forecast.size.y
	v.hud.show_forecast(u, t, f, ["Strike", func() -> void: pass], [], func() -> void: pass)
	await wait_process_frames(4)
	_fits(v, "short")
	assert_lt(v.hud.forecast.size.y, high, "it comes down to the size of what it says")
	v.hud.show_order("Step forward", "One line.", ["Go", func() -> void: pass], func() -> void: pass)
	await wait_process_frames(4)
	_fits(v, "order")

func test_the_ground_being_decided_is_not_behind_the_panel() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(3)
	var u: Unit = _ours(b)[4]
	var t: Unit = _his(b)[4]
	# the fight starts out at the right edge, where the panel comes up
	v.rig.look_at_point(v.field.cell_pos(b.hex_of(t)) + Vector3(-17, 0, 0), 40.0)
	v.rig.snap()
	await v._select(u)
	v._plan_attack(u, t)
	await wait_process_frames(6)
	v.rig.snap()
	await wait_process_frames(2)
	var room := v.hud.forecast.get_global_rect()
	for c: Cell in [b.hex_of(t), v.plan.dest]:
		assert_false(room.has_point(v.rig.cam.unproject_position(v.field.cell_pos(c))), "both hexes can be seen")

func test_the_two_sides_have_a_colour_each_whoever_they_are() -> void:
	for x: Array in [["mac", "car"], ["mac", "rom"], ["mac", "syr"], ["rom", "car"], ["car", "rom"], ["car", "syr"], ["rom", "mac"], ["rom", "syr"], ["syr", "rom"], ["syr", "mac"]]:
		var d := UnitNode.war_dyes(x[0], x[1])
		var a: Color = d.A
		var z: Color = d.B
		assert_gt(absf(fposmod(a.h - z.h + 0.5, 1.0) - 0.5), 0.1, "%s and %s are far apart" % x)
	var b := _two(1, "car", "rom")
	var v := _view(b)
	for u in b.units:
		if u.side == "N" or not v.nodes.has(u.id): continue
		assert_eq(v.nodes[u.id]._ring_mat.get_shader_parameter("army"), UnitNode.sides[u.side], "%s stands on its side's colour" % u.name)

func test_a_company_in_the_story_keeps_its_own_colours() -> void:
	var c := Campaign.create()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(Chapters.make("beach").build(c, 1.0, 11), c)
	assert_eq(UnitNode.sides, {})

func test_plates_give_way_and_whoever_matters_is_whole() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(5)
	var signs := func() -> int: return _all(v).filter(func(n: UnitNode) -> bool: return n.small).size()
	v.rig.look_at_point(v.field.cell_pos(G.mid(b)), 90.0)
	v.rig.snap()
	await wait_process_frames(4)
	assert_eq(signs.call(), _all(v).size(), "from high up everybody is a sign")
	var u: Unit = _ours(b)[2]
	await v._select(u)
	v.rig.look_at_point(v.field.cell_pos(G.mid(b)), 90.0)
	v.rig.snap()
	await wait_process_frames(4)
	assert_false(v.nodes[u.id].small, "but the chosen one")
	for t: Unit in _his(b):
		assert_eq(v.nodes[t.id].small, not v.atk_set.has(b.hex_of(t).i), "and whoever it can strike")

func _all(v: BattleView) -> Array: return v._plate_on.keys().filter(func(i: int) -> bool: return v.b.unit_by_id(i).side != "N").map(func(i: int) -> UnitNode: return v.nodes[i])

func test_the_pointer_picks_the_plate_then_the_men_then_the_town() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(12)
	for u: Unit in _ours(b) + _his(b):
		var r: Rect2 = v._plate_on[u.id]
		assert_eq(v._pick_unit(r.get_center()), u, "%s by its plate" % u.name)
	var u: Unit = _ours(b)[0]
	assert_eq(v._pick_unit(v.rig.cam.unproject_position(v.nodes[u.id].position)), u, "by the men")
	var w := b.scenario as War
	var c := w.cell(w.state.towns[0])
	v.rig.look_at_point(v.field.cell_pos(c), 40.0)
	v.rig.snap()
	await wait_process_frames(12)
	assert_eq(v._pick_cell(v.rig.cam.unproject_position(v.field.cell_pos(c) + Vector3(0, 2.0, 0))), c, "a town by its houses")

# ------------------------------------------------------------------ orders

func test_one_button_goes_through_the_three_standing_orders() -> void:
	var b := _two()
	var v := _view(b)
	var u: Unit = _ours(b)[2]
	Standing.give(b, u, "with")
	await v._select(u)
	var names := {"with": "Stay with the army", "hold": "Hold here", "advance": "Go at them"}
	for k: String in ["with", "hold", "advance", "with"]:
		assert_eq(Standing.of(u), k)
		var row := v._actions()
		var one := row.filter(func(a: Array) -> bool: return a[0] in names.values())
		assert_eq(one.size(), 1)
		assert_eq(one[0][0], names[k])
		one[0][1].call()
	assert_eq(v.sel, u, "and he is still chosen")
	assert_eq(Standing.of(Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).unit_by_id(u.id)), "hold", "it is in the save")

func test_the_arrows_show_what_will_be_done_and_change_nothing() -> void:
	var b := _two()
	var v := _view(b)
	var before := JSON.stringify(b.to_dict())
	v._wishes(true)
	var l := v.wishes()
	assert_eq(l.size(), b.on_their_own().size(), "one for each without an order")
	for x: Array in l:
		var d := Standing.will_do(b, x[0])
		assert_eq(x[1], d.go)
		assert_eq((x[2] as Unit).id if x[2] else -1, int(d.strike))
	assert_eq(JSON.stringify(b.to_dict()), before, "looking costs nothing")
	v._wishes(false)
	assert_eq(v.wishes(), [])

func test_a_companys_name_stays_in_the_field_when_the_pointer_goes_to_a_button() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(6)
	var u: Unit = _his(b)[2]
	var over := func(p: Vector2) -> void:
		var mv := InputEventMouseMotion.new()
		mv.position = p; mv.global_position = p; mv.relative = Vector2(1, 1)
		get_viewport().push_input(mv, true)
	over.call(v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1.0, 0)))
	await wait_process_frames(3)
	assert_true(v.hud.hov.visible, "his name comes up out in the field")
	assert_eq(v._over, u.id)
	over.call(v.hud.end_btn.get_global_rect().get_center())
	await wait_process_frames(3)
	assert_false(v.hud.hov.visible, "and doesn't follow the pointer on to End turn")
	assert_eq(v._over, -1)

func test_end_turn_asks_once_on_the_button() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(2)
	v._end_turn()
	assert_eq(b.phase, "player")
	assert_true(v.hud.asking_end)
	assert_eq(v.hud.end_btn.text, "6 commands left.\nEnd the turn?")
	await v._select(_ours(b)[0])
	v._refresh()
	assert_false(v.hud.asking_end, "anything else takes the question back")
	assert_eq(v.hud.end_btn.text, "End turn")
	b.cp = 0
	assert_false(v._worth_asking(), "nothing to spend")
	b.cp = 6
	for u in _his(b): G.kill(b, u)
	assert_false(v._worth_asking(), "nobody to spend it on")

func test_a_strike_that_cant_be_paid_is_grey_and_says_why() -> void:
	var b := _two()
	var v := _view(b)
	var u: Unit = _ours(b)[2]
	b.cp = 0
	await v._select(u)
	v._plan_attack(u, _his(b)[2])
	assert_eq(v.cant_pay(u), "Needs %d command" % b.cost(u))
	var no := v.hud.fc_box.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text.begins_with("Needs"))
	assert_eq(no.size(), 1)
	assert_true(no[0].disabled)
	var hp: float = (_his(b)[2] as Unit).hp
	await v._do_attack(u, _his(b)[2], b.hex_of(u))
	assert_eq((_his(b)[2] as Unit).hp, hp, "and nothing happens")
	await wait_process_frames(2)

func test_buying_a_command_keeps_the_company_and_the_blow() -> void:
	var b := _two()
	b.cp = 0
	var v := _view(b)
	v.hud.auto = true
	var u: Unit = _ours(b)[2]
	var t: Unit = _his(b)[2]
	await v._select(u)
	v._plan_attack(u, t)
	b.mom = 6
	var had := b.cp
	await v.command("press")
	assert_eq(b.cp, had + 1)
	assert_eq(v.sel, u)
	assert_eq(v.plan.get("t"), t)
	await wait_process_frames(2)

func test_bows_shoot_from_out_of_reach() -> void:
	var b := _two(2, "car", "mac", "archer")
	var v := _view(b)
	var u: Unit = _ours(b)[2]
	var t: Unit = _his(b)[2]
	await v._select(u)
	var c := v._safe_spot(u, t)
	assert_true(t in b.targets_from(u, c))
	var here := float(b.danger_at(u, c).get("dmg", 0))
	var usual := float(b.danger_at(u, b.attack_spot(u, t, false)).get("dmg", 0))
	assert_lte(here, usual, "never into more than before")
	assert_false(_his(b).any(func(o: Unit) -> bool: return HexMap.dist(o, c) <= 1), "not beside anybody")

# ------------------------------------------------------------------ pages, the strip, the lessons

func test_escape_puts_the_page_away_first() -> void:
	var b := _two()
	var v := _view(b)
	await v._select(_ours(b)[0])
	v.war_ui.open_town((b.scenario as War).state.towns[0])
	await wait_process_frames(3)
	assert_true(v.war_ui.is_open())
	assert_gt(v.war_ui.get_index(), v.hud.get_index(), "a page lies over what is on the field")
	assert_true(v._back_out())
	assert_false(v.war_ui.is_open())
	assert_not_null(v.sel, "and the company is still chosen")
	await wait_process_frames(2)
	assert_lt(v.war_ui.get_index(), v.hud.get_index())
	assert_true(v._back_out())
	assert_null(v.sel)

func test_the_strip_keeps_its_order_and_the_eye_its_height() -> void:
	var b := _two()
	var v := _view(b)
	v.hud.auto = false
	await wait_process_frames(2)
	var ids := func() -> Array: return v.hud.roll.get_children().filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).map(func(x: Node) -> String: return str(x.words).get_slice("\n", 0))
	var was: Array = ids.call()
	assert_true("Menon" in str(was[0]))
	b.units.reverse()
	v._refresh()
	await wait_process_frames(2)
	assert_eq(ids.call(), was)
	v.rig.look_at_point(v.field.cell_pos(G.mid(b)), 70.0)
	v.rig.snap()
	await v._from_roll(_ours(b)[4].id)
	assert_almost_eq(v.rig._goal_dist, 70.0, 0.01)

func test_orders_that_dont_fit_are_shorter_before_they_are_bare() -> void:
	assert_eq(Hud.short_of("Stay with the army"), "With army")
	assert_eq(Hud.short_of("Take ship · 40 dr."), "Ship · 40 dr.")
	assert_eq(Hud.short_of("Strike"), "Strike")

func test_a_beaten_company_is_ridden_down_by_a_click_near_it() -> void:
	var b := G.war("car")
	b.scenario.state.landing = {}
	G.lines(b, 5, 5, "companion")
	G.put(b, "A", 0, 3, "hero", {"hero": true, "name": "Menon"})
	G.far(b, "B")
	b.phase = "player"
	b.cp = 5
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2])
	G.fields(b)[-1].B.ledger = 200.0
	b.check_end()
	if not WarPursuit.asking(b): pending("the ground gave no pursuit"); return
	WarPursuit.choose(b, "ride")
	WarPursuit.after(b)
	b.events.clear()
	var v := _view(b)
	await wait_process_frames(6)
	var prey := WarPursuit.prey(b).filter(func(o: Unit) -> bool: return v._catchers(o).size() > 0)
	assert_gt(prey.size(), 0)
	for o in b.side_units("B"): if o.routed and not v._catchers(o).size(): assert_true(v._runaway(o))
	var t: Unit = prey[0]
	v.rig.look_at_point(v.nodes[t.id].position, 40.0)
	v.rig.snap()
	await wait_process_frames(10)
	var box := v._body_box(v.nodes[t.id])
	var n := b.side_units("B").size()
	assert_true(await v._ride_down(box.get_center() + Vector2(0, box.size.y * 0.5 + 12.0)), "a click beside it is enough")
	assert_lt(b.side_units("B").size(), n, "somebody is gone")
	await wait_process_frames(2)

func test_the_two_armies_lesson_comes_with_the_first_field() -> void:
	var b := _two()
	var v := _view(b)
	FieldPrompts.path = "user://test-war-screen.json"
	FieldPrompts.forget()
	FieldPrompts.enabled = true
	v.prompts._told = v.prompts._now()         # he has had his lesson for this turn
	v._teach()
	assert_ne(v.prompts.cur, "armybreak", "no field, no lesson")
	v.prompts.close()
	Fields.opened(b, _ours(b)[2], _his(b)[2])
	v.general._words.clear()
	v.general._free_at = 0
	b.take_events()
	v._teach()
	assert_eq(v.prompts.cur, "armybreak")
	FieldPrompts.forget()
	FieldPrompts.path = "user://field-prompts.json"
	FieldPrompts.enabled = false

func test_a_lost_company_is_one_line() -> void:
	var b := _two()
	var v := _view(b)
	var u: Unit = _ours(b)[0]
	G.kill(b, u)
	await v.play(b.take_events())
	assert_string_contains(v.general._herald_l.text, u.name.trim_prefix("The "))
	await wait_process_frames(2)

func test_the_view_stays_for_a_quiet_march_and_goes_to_somebody_new() -> void:
	var b := _two()
	var v := _view(b)
	await wait_process_frames(2)
	b.phase = "enemy"
	var o := G.far(b, "B")
	var m := G.mid(b)
	var step := func(c: Cell) -> Array:
		var was := [o.q, o.r]
		b.place_unit(o, c)
		return [{"e": "move", "id": o.id, "path": [was, [c.q, c.r]], "facing": 0}]
	b.take_events()
	v._sync()
	var eye: Vector3 = v.rig._goal_target
	var quiet: Array = b.map.cells.filter(func(c: Cell) -> bool: return c.t == "plain" and HexMap.dist(c, m) > 7 and b.unit_at(c) == null \
		and not (b.scenario as War).state.towns.any(func(t: Dictionary) -> bool: return t.side == "A" and HexMap.dist((b.scenario as War).cell(t), c) <= 3))
	v._computer = true          # as while a turn is played out
	await v.play(step.call(quiet[0]))
	v._computer = false
	assert_eq(v.rig._goal_target, eye, "nobody watched him go")
	var by: Cell = b.map.within(m, 4).filter(func(c: Cell) -> bool: return b.unit_at(c) == null and HexMap.dist(c, m) == 4)[0]
	assert_true(v._news(step.call(by)[0]), "he is by our men for the first time")
	assert_false(v._news({"e": "move", "id": o.id, "path": [[by.q, by.r]]}), "and only once")
	await wait_process_frames(2)

func test_relieve_names_the_company_by_its_number() -> void:
	var b := _two()
	b.auto = false
	var v := _view(b)
	var L := _ours(b)
	v._select(L[2])
	v._refresh()
	await wait_process_frames(2)
	# somebody has just been raised and nobody has a number yet: the card and its orders are written first
	v._nums = {}; v._many = {}
	v._refresh_card()
	var said: Array = v.hud.actions.get_children().filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).map(func(x: Button) -> String: return x.text).filter(func(x: String) -> bool: return x.begins_with("Relieve "))
	assert_eq(said.size(), 2)
	assert_ne(said[0], said[1], str(said))
	var got: Array = v._actions().filter(func(x: Array) -> bool: return str(x[0]).begins_with("Relieve ")).map(func(x: Array) -> String: return str(x[0]))
	assert_eq(got.size(), 2)
	assert_ne(got[0], got[1])
	assert_true(("Relieve " + v.called(L[1])) in got, str(got))
	assert_ne(v.called(L[1]), L[1].name)
	b.relieve(L[2], L[1])
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "chron" and v.called(L[1]) in str(e.txt)), "and the log says which")

func test_a_click_on_somebody_out_of_reach_says_so() -> void:
	var b := _two(1)
	b.auto = false
	var v := _view(b)
	var u: Unit = _ours(b)[0]
	v._select(u)
	v._plan_attack(u, G.far(b, "B"))
	assert_true(v.hud.hint.visible)
	assert_eq(v.hud.hint_l.text, "Out of reach this turn")
	assert_eq(b.cp, 6)
	v.war_ui.open_town((b.scenario as War).state.towns[0])
	assert_false(v.hud.hint.visible, "a page puts it away")

func test_the_strike_button_says_when_it_costs_two() -> void:
	var b := _two(1)
	b.auto = false
	var v := _view(b)
	var u: Unit = _ours(b)[2]
	v._select(u)
	v._plan_attack(u, _his(b)[2])
	assert_eq(b.cost(u), 1)
	assert_false("command" in _words(v.hud.forecast), "one is what everything costs")
	v._drop_plan()
	b.remove_unit(b.hero_of("A"))
	assert_eq(b.cost(u), 2)
	v._plan_attack(u, _his(b)[2])
	assert_string_contains(_words(v.hud.forecast), "2 command")

func _words(n: Node) -> String:
	var t := str(n.get("text")) if n.get("text") != null else ""
	for c in n.get_children(): t += " " + _words(c)
	return t

func test_escape_at_step_forward_holds_the_line() -> void:
	var b := _two(1)
	b.auto = false
	var v := _view(b)
	var u: Unit = _ours(b)[2]
	var gone: Unit = _his(b)[2]
	var at := b.hex_of(gone)
	b.remove_unit(gone)
	b.follow = {"id": u.id, "i": at.i}
	v.hud.show_order("Step forward?", "", ["Step forward", func(): pass], v._hold_line, "Hold the line", [])
	assert_true(v._back_out())
	assert_eq(b.follow, {})
	assert_false(v.hud.forecast.visible)
	assert_ne(b.hex_of(u), at, "they stayed where they were")

func test_short_names_still_tell_one_company_from_another() -> void:
	for l: Array in [["Relieve Syracusan Hoplites", "Relieve Syracusan Peltasts", "Relieve Syracusan Horse"], ["Relieve War Chariots", "Relieve War Elephants"],
			["Step through Hastati II", "Step through Principes II", "Step through Principes"], ["Relieve Pezhetairoi II", "Relieve Pezhetairoi IV"]]:
		var short: Array = l.map(func(x: String) -> String: return Hud.short_of(x))
		for x: String in short: assert_eq(short.count(x), 1, str(short))
	assert_eq(Hud.short_of("Relieve Pezhetairoi IV"), "Relieve Pezh. IV")

func test_a_fight_beside_a_town_is_not_watched_through_it() -> void:
	var b := _two(1)
	var v := _view(b)
	var w := b.scenario as War
	var seen := 0
	for t: Dictionary in w.state.towns:
		var c := w.cell(t)
		for h in b.map.neighbors(c):
			for o in b.map.neighbors(h):
				if HexMap.dist(o, c) != 1 or h.i > o.i: continue
				v._saved_view = {}
				v._close_in(v.field.cell_pos(h), v.field.cell_pos(o))
				var mid := (v.field.cell_pos(h) + v.field.cell_pos(o)) * 0.5
				var yaw := v.rig._goal_yaw
				var here := v._houses_before(mid, yaw)
				var there := v._houses_before(mid, yaw + PI)
				if here > there: fail_test("the fight by %s is watched through %d towns, %d the other way" % [t.name, here, there])
				if here < there: seen += 1
	assert_gt(seen, 10)
