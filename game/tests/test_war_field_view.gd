extends GutTest
## A crowded fight in War, on the screen: signs that never lie on each other, a click that takes who was meant, tiles with
## the numbers their companies carry, orders that keep their names, a town opened by its flag, and the weather that turns.

const G := preload("res://tests/field_ground.gd")

var _was: Vector2i
func before_all() -> void:
	_was = get_tree().root.size
	get_tree().root.size = Vector2i(1366, 768)
	get_tree().root.content_scale_size = Vector2i(1366, 768)
func after_all() -> void:
	get_tree().root.size = _was
	get_tree().root.content_scale_size = Vector2i.ZERO
	UnitNode.sides = {}
	Landing.by_itself = true
func after_each() -> void: await wait_process_frames(2)

func _view(b: Battle, dist := 40.0) -> BattleView:
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.spd = 60.0
	v.hud.visible = true
	v.rig.look_at_point(v.field.cell_pos(G.mid(b)), dist)
	v.rig.snap()
	v._refresh()
	return v

## `n` companies a side in two ranks each, face to face, with our general behind
func _lines(n := 5, ranks := 1, pfac := "mac") -> Battle:
	var b := G.war("car" if pfac != "car" else "mac", pfac)
	b.scenario.state.landing = {}
	for r in ranks:
		for i in n:
			G.put(b, "A", i - 2, 1 + r, "hoplite")
			G.put(b, "B", i - 2, -r, "hoplite")
	G.put(b, "A", 0, ranks + 2, "hero", {"hero": true, "name": "Hermon"})
	b.hero_name = "Hermon"
	b.phase = "player"
	b.cp = 12
	b.newly = {}
	b.events.clear()
	return b

func _ours(b: Battle) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
func _his(b: Battle) -> Array: return b.side_units("B")

func test_no_two_signs_lie_on_each_other() -> void:
	var b := _lines(5, 2)
	var v := _view(b)
	for dist: float in [28.0, 40.0, 56.0]:
		v.rig.look_at_point(v.field.cell_pos(G.mid(b)), dist)
		v.rig.snap()
		await wait_process_frames(40)
		var l: Array = v._plate_on.values()
		assert_gt(l.size(), 12, "at %d there are signs to look at" % dist)
		var hit := 0
		for i in l.size(): for j in i: if (l[i] as Rect2).grow(-1.0).intersects(l[j]): hit += 1
		assert_eq(hit, 0, "at %d" % dist)

func test_a_click_among_men_takes_whom_it_was_meant_for() -> void:
	var b := _lines()
	var v := _view(b)
	await wait_process_frames(20)
	var u: Unit = _ours(b)[2]
	var t: Unit = _his(b)[2]
	# where the men of both are under the pointer, and nobody's sign
	var both := v._body_box(v.nodes[u.id]).intersection(v._body_box(v.nodes[t.id]))
	var spot := Vector2.INF
	for y in range(0, int(both.size.y), 2): for x in range(0, int(both.size.x), 4):
		var p := both.position + Vector2(x, y)
		if v._plate_on.values().all(func(r: Rect2) -> bool: return not r.grow(5.0).has_point(p)) and spot == Vector2.INF: spot = p
	if spot != Vector2.INF:
		assert_eq(v._pick_unit(spot).side, "A", "with nobody chosen it is one of ours")
	await v._select(u)
	await wait_process_frames(8)
	assert_true(v.atk_set.has(b.hex_of(t).i))
	if spot != Vector2.INF: assert_eq(v._pick_unit(spot).side, "B", "with one chosen it is somebody it can strike")
	for id: int in v._plate_on: assert_eq(v._pick_unit((v._plate_on[id] as Rect2).get_center()).id, id, "a sign is always its own company's")

func _tile(v: BattleView, u: Unit) -> Control: return v.hud._tiles.get(u.id)

func test_alike_companies_have_numbers_that_last() -> void:
	var b := _lines()
	var lone := G.put(b, "A", 3, 3, "archer")
	var v := _view(b)
	await wait_process_frames(3)
	var l := _ours(b).filter(func(u: Unit) -> bool: return u != lone)
	assert_eq(l.map(func(u: Unit) -> int: return v.number_of(u.id)), [1, 2, 3, 4, 5])
	assert_eq(v.number_of(lone.id), 0, "the only one of its kind has none")
	assert_eq(v.nodes[l[2].id].number, 3, "and its sign says the same")
	assert_string_contains(str(_tile(v, l[2]).words), l[2].name + " III")
	b.remove_unit(l[1])
	l[1].hp = 0.0
	v._refresh(); v._sync()
	assert_eq([v.number_of(l[0].id), v.number_of(l[2].id)], [1, 3], "nobody else's number changes")
	var fresh := G.put(b, "A", 4, 2, "hoplite")
	v._sync()
	assert_eq(v.number_of(fresh.id), 2, "a new one takes the free number")

func test_the_strip_is_one_column_that_stays_where_it_is() -> void:
	var b := _lines(5, 2)
	for i in 5: G.put(b, "A", i - 2, 5, "peltast")
	var v := _view(b)
	await wait_process_frames(6)
	var at := func() -> Array: return v.hud._tiles.values().map(func(t: Control) -> Vector2: return t.global_position.round())
	var was: Array = at.call()
	for p: Vector2 in was: assert_eq(p.x, (was[0] as Vector2).x, "one column")
	var same: Array = v.hud._tiles.values()
	await v._select(_ours(b)[0])
	await wait_process_frames(6)
	assert_true(v.hud.card.visible)
	assert_eq(at.call(), was, "the card moves nothing")
	assert_eq(v.hud._tiles.values(), same, "and no tile was made anew under the pointer")
	assert_false(v.hud.card.get_global_rect().intersects(v.hud.roll.get_global_rect()))
	var n := v.hud._tiles.size()
	assert_lt(v.hud.size.y, 800.0)
	assert_lte((v.hud._tiles.values()[n - 1] as Control).get_global_rect().end.y, v.hud.size.y, "%d of them fit" % n)

func test_a_tile_pointed_at_lights_the_company_and_leaves_the_view() -> void:
	var b := _lines()
	var v := _view(b)
	await wait_process_frames(30)
	var u: Unit = _ours(b)[1]
	var eye := v.rig.cam.global_position
	_tile(v, u).mouse_entered.emit()
	await wait_process_frames(8)
	assert_eq(float(v.nodes[u.id]._ring_mat.get_shader_parameter("beckon")), 1.0)
	assert_eq(v.nodes[u.id]._lit, 1)
	_tile(v, u).mouse_exited.emit()
	await wait_process_frames(8)
	assert_eq(float(v.nodes[u.id]._ring_mat.get_shader_parameter("beckon")), 0.0)
	assert_eq(v.nodes[u.id]._lit, 0)
	await v._from_roll(u.id)
	await wait_process_frames(20)
	assert_eq(v.sel, u)
	assert_almost_eq(v.rig.cam.global_position, eye, Vector3.ONE * 0.05, "it was in the picture already")

func test_seven_orders_keep_their_names_and_their_room() -> void:
	var b := _lines(5, 1, "car")
	var v := _view(b)
	await v._select(_ours(b)[0])
	var names := ["Hold", "Undo march", "Stay with the army", "Hold here", "Go at them", "Found a city · 300 dr.", "Take ship · 200 dr."]
	for cmds: int in [0, 2, 5]:
		v.hud.set_commands(range(cmds).map(func(i: int) -> Array: return [Commands.known(b)[0], ""]))
		v.hud.set_actions(names.map(func(t: String) -> Array: return [t, func() -> void: pass, true, "", "hold"]))
		await wait_process_frames(5)
		var l := v.hud.actions.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
		assert_eq(l.size(), 7)
		for x: Button in l:
			if x.get_meta("bare"): assert_has(Hud.EVERYDAY, x.get_meta("name"), "only an everyday order is a bare picture")
			else: assert_ne(x.text, "")
			assert_true(v.hud.actp.get_global_rect().encloses(x.get_global_rect()), x.text)
		assert_false(v.hud.actp.get_global_rect().intersects(v.hud.ord.get_global_rect()), "%d commands: clear of End turn" % cmds)
		assert_false(v.hud.actp.get_global_rect().intersects(v.hud.card.get_global_rect()), "and of the card")
	assert_string_contains(v.hud.hold_btn.tooltip_text, "Hermon", "the player's own general")

func test_nine_orders_stay_on_one_row() -> void:
	get_tree().root.content_scale_size = Vector2i(1612, 906)   # the room the game gives itself on a 1366 by 768 screen
	var b := _lines(5, 1, "car")
	var v := _view(b)
	await v._select(_ours(b)[0])
	var names := ["Hold", "Stay with the army", "Brace", "Face", "Surgeon (1)", "Wine and bread (1)", "Relieve Pezhetairoi IV", "Relieve Hypaspists II", "Buy the gates · 2,280"]
	v.hud.set_commands([[Commands.known(b)[0], ""]])
	v.hud.set_actions(names.map(func(t: String) -> Array: return [t, func() -> void: pass, not t.begins_with("Surgeon"), "", "hold"]))
	await wait_process_frames(5)
	var l := v.hud.actions.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	assert_eq(l.size(), 9)
	for x: Button in l:
		assert_almost_eq(x.global_position.y, (l[0] as Button).global_position.y, 1.0, "one row: " + str(x.get_meta("name")))
		assert_true(v.hud.actp.get_global_rect().encloses(x.get_global_rect()), str(x.get_meta("name")))
	for i: int in [1, 6, 7, 8]: assert_false(l[i].get_meta("bare"), names[i] + " keeps its name")
	assert_false(v.hud.actp.get_global_rect().intersects(v.hud.ord.get_global_rect()), "clear of End turn")
	assert_false(v.hud.actp.get_global_rect().intersects(v.hud.card.get_global_rect()), "and of the card")
	get_tree().root.content_scale_size = Vector2i(1366, 768)

func test_a_command_that_cant_go_there_says_why() -> void:
	var b := _lines()
	var far := G.put(b, "A", -4, -4, "hoplite")
	var near := G.put(b, "A", 1, 3, "archer")
	near.acted = true
	b.mom = 8
	var k := ""
	for s: String in DB.data().skills: if DB.skill(s).get("act", "") == "again": k = s
	b.skills.append(k)
	var v := _view(b)
	await wait_process_frames(3)
	await v.command(k)
	assert_eq(v.aim_k, k)
	assert_eq(v._aim_no(far), "Too far from Hermon")
	assert_eq(v._aim_no(null), "")
	assert_ne(v._aim_no(_his(b)[0]), "")
	await v._aim_tap(far, b.hex_of(far))
	assert_eq(v.aim_k, "")
	assert_true(v.hud.hint.visible)
	assert_eq(v.hud.hint_l.text, "Too far from Hermon")

func test_the_top_line_covers_nothing() -> void:
	var b := _lines()
	var v := _view(b)
	v.hud.auto = false
	for turn: int in [3, 48]:
		for gold: int in [90, 123456]:
			b.turn = turn
			(b.scenario as War).state.gold.A = gold
			v._refresh()
			v.war_ui.refresh()
			await wait_process_frames(8)
			var l := {"turn": v.hud.top, "money": v.war_ui.bar, "army": v.hud.army, "tools": v.hud.tools}
			for x: String in l: for y: String in l:
				if x < y and l[x].visible and l[y].visible: assert_false((l[x] as Control).get_global_rect().grow(-1.0).intersects(l[y].get_global_rect()), "turn %d, %d dr.: %s and %s" % [turn, gold, x, y])
			assert_true(v.hud.top.get_global_rect().encloses(v.hud.turn_l.get_global_rect()), "the turn's number is whole")

func test_the_bar_over_a_fight_makes_way_for_speech() -> void:
	var b := _lines()
	var v := _view(b)
	v.fields._bar(77).ids = [{_ours(b)[0].id: true}, {_his(b)[0].id: true}]
	var x: FieldBars.Bar = v.fields.bars[77]
	v.fields.set_process(false)
	v._playing = 1                # a fight of the test's own, which the rules know nothing of
	for i in 5: v.fields._process(0.1)
	assert_true(x.visible)
	v.hud.shout("menon", "Hermon", "Hold them here", v.nodes[_ours(b)[0].id], func() -> Vector3: return Vector3.ZERO)
	v.hud.set_process(false)
	v.hud._bub.visible = true
	v.hud._bub.global_position = x.global_position
	v.fields._process(0.1)
	assert_false(x.visible)
	v._playing = 0

func test_a_towns_flag_and_walls_are_the_town() -> void:
	Landing.by_itself = true
	var b := War.create("car", "mac", "s", 1.0, 7, "Hamilcar", {})
	b.start(); b.take_events()
	var w := b.scenario as War
	w.state.pending = ""
	var v := _view(b)
	for t: Dictionary in w.state.towns:
		var c: Cell = b.map.cells[int(t.i)]
		if b.unit_at(c): continue
		v.rig.look_at_point(v.field.cell_pos(c), 34.0)
		v.rig.snap()
		await wait_process_frames(6)
		var at := v.field.cell_pos(c)
		for over: Vector3 in [Vector3(-0.95, 3.6, -1.65), Vector3(0.0, 1.6, -1.0), Vector3(0.6, 1.2, 1.2)]:
			var sp := v.rig.cam.unproject_position(at + over)
			if v._pick_unit(sp): continue
			assert_eq(v._pick_cell(sp), c, "%s at %s" % [t.get("n", ""), over])
	# straight down on it from close by nothing is measured inside out
	v.rig.cam.global_position = v.field.cell_pos(w.cell(w.cap_town("A"))) + Vector3(0, 1.0, 0.4)
	var r := v._box_on(v.field.cell_pos(w.cell(w.cap_town("A"))), 1.7, 1.2, 3.0)
	assert_true(r.size.x >= 0.0 and r.size.y >= 0.0)
	assert_eq(r.abs(), r)

func test_the_weather_turns_without_a_jump() -> void:
	var b := _lines()
	var v := _view(b)
	var f := v.field
	var stage := Node3D.new()
	v.add_child(stage)
	f.warm_weather(stage)
	stage.free()
	assert_false(f._mist.visible, "laid, and put away")
	for k: String in ["mist", "rain", "storm", "clear"]:
		var was := f.sun.light_energy
		var t0 := Time.get_ticks_usec()
		await v.play([{"e": "weather", "k": k}])
		assert_eq(f.wx, k)
		assert_almost_eq(f.sun.light_energy, was, 0.35, "%s comes on slowly" % k)
		for i in 40: f._process(0.1)
		assert_eq(f._turning, [])
		assert_eq(f._mist.visible, k == "mist")
		assert_eq(f._rain != null, k in ["rain", "storm"])
		gut.p("%s: %d us" % [k, Time.get_ticks_usec() - t0])
	var other := Field.new()
	other.war = true
	add_child_autofree(other)
	other.build(HexMap.parse(PackedStringArray(["sssss", "s...s", "s...s", "sssss"])), f.tod, "clear")
	assert_almost_eq(f.env.environment.tonemap_exposure, other.env.environment.tonemap_exposure, 0.001, "and the clear light is the one it began with")
	assert_almost_eq(f.sun.light_energy, other.sun.light_energy, 0.001)

func test_a_click_on_a_towns_name_opens_its_page() -> void:
	Landing.by_itself = true
	var b := War.create("car", "mac", "s", 1.0, 7, "Hamilcar", {})
	b.start(); b.take_events()
	var w := b.scenario as War
	w.state.pending = ""
	var v := _view(b)
	await wait_until(func() -> bool: return not v.busy, 10.0)
	var c := w.cell(w.cap_town("A"))
	v.rig.look_at_point(v.field.cell_pos(c), 40.0)
	v.rig.snap()
	await wait_process_frames(30)
	assert_true(v._name_on.has(c.i), "its name is in the picture")
	await v._on_tap((v._name_on[c.i] as Rect2).get_center())
	await wait_process_frames(3)
	assert_true(v.war_ui.side.visible)
	assert_eq(str(v.war_ui._head.text).to_lower(), str(w.cap_town("A").name).to_lower())

func test_envoys_say_what_they_did_at_once_and_next_turn() -> void:
	var b := _lines(2)
	var w := b.scenario as War
	var v := _view(b)
	await wait_process_frames(3)
	var h := b.hero_of("A")
	var t: Dictionary = w.state.towns.filter(func(x: Dictionary) -> bool: return x.side == "N")[0]
	b.place_unit(h, b.free_near(w.cell(t)))
	w.state.gold.A = 5000
	await v._select(h)
	var was := War._i(t.fav.get("A", 0))
	await v.war_do(func() -> void: w.send_envoys(h, t), "envoys")
	assert_true(v.hud.hint.visible)
	assert_string_contains(v.hud.hint_l.text, "%s took your gifts. Goodwill went from %d to %d" % [t.name, was, War._i(t.fav.A)])
	t.fav.A = War._i(t.fav.A) - 10
	v.hud.say_hint("")
	v._envoys_back()
	assert_string_contains(v.hud.hint_l.text, "%d of 100" % War._i(t.fav.A))
	assert_string_contains(v.hud.hint_l.text, War.dr(w.envoy_cost(t)))
	v.hud.say_hint("")
	v._envoys_back()
	assert_false(v.hud.hint.visible, "and that's all of it")
	# and from the town's own page, which is drawn again when they've gone
	h.acted = false
	v.war_ui.open_town(t)
	await v.war_do(func() -> void: w.send_envoys(h, t), "envoys")
	await wait_process_frames(3)
	assert_true(v.hud.hint.visible, "the page didn't take it away")
	assert_string_contains(v.hud.hint_l.text, t.name)

func test_a_tip_about_a_place_off_the_screen_takes_you_there() -> void:
	var b := _lines(2)
	var w := b.scenario as War
	var v := _view(b)
	await wait_process_frames(3)
	var far: Dictionary = {}
	for x: Dictionary in w.state.towns: if not v._on_screen(v.field.cell_pos(w.cell(x))): far = x
	assert_gt(far.size(), 0)
	w.state.scheme.base = int(far.i)
	var p := v.prompts
	p.cur = "canvas"
	p._body.text = FieldPrompts.brief("canvas", b)
	assert_string_contains(p._body.text, far.name)
	p.visible = true
	p._process(0.0)
	assert_true(p._go.visible, "there's a way there")
	p._go.pressed.emit()
	v.rig.snap()
	await wait_process_frames(2)
	assert_true(v._on_screen(v.field.cell_pos(w.cell(far))))
	p._process(0.0)
	assert_false(p._go.visible, "and no more of it once you're there")
	p.close()

func test_a_word_waits_for_a_page_and_not_for_ever_for_a_lesson() -> void:
	var b := _lines(2)
	var v := _view(b)
	await wait_process_frames(3)
	var h := b.hero_of("A")
	var g := v.general
	v.war_ui.open_town((b.scenario as War).state.towns[0])
	g.say(h.id, "alexander", "Alexander", "Find me a town.")
	g._speak()
	assert_eq(g._words.size(), 1, "it would be under the page")
	v.war_ui.close()
	var p := v.prompts
	p.cur = "canvas"
	p.visible = true
	g._speak()
	assert_eq(g._words.size(), 1, "the lesson is read first")
	g._lesson = Time.get_ticks_msec() - GeneralShow.LESSON - 1
	p.visible = true
	g._speak()
	assert_eq(g._words.size(), 0, "and then he's heard, lesson or no lesson")
