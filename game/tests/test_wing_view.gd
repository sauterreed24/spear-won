extends GutTest
## The marshal on the wing as the player meets him on the battle screen: signs, lines, the count, his card, favours, the words before
## End turn, and the captains of the other side. Clicks are real ones, pressed in one picture and let go in a later one.

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

var _was := []
var _gut: CanvasLayer

func before_all() -> void:
	# the game's own scale for a 1366 by 768 window (main.gd, _fit_ui)
	var w := get_window()
	_was = [w.size, w.content_scale_mode, w.content_scale_size]
	w.size = Vector2i(1366, 768)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1612, 906)
	# the test runner's own window lies over the right of the screen and takes the clicks
	for x: Node in w.find_children("GutLayer", "CanvasLayer", true, false): x.hide(); _gut = x

func after_all() -> void:
	if _gut: _gut.show()
	var w := get_window()
	w.size = _was[0]
	w.content_scale_mode = _was[1]
	w.content_scale_size = _was[2]

func before_each() -> void: FieldPrompts.enabled = false

func _view(key: String, bones := {}, favour := {}, ready := Callable()) -> BattleView:
	var c := Campaign.create()
	c.data.ch = AT[key]
	c.data.wears = "menon"
	c.data.rivals.seleucus.bone = 0
	for id: String in bones: c.data.rivals[id].bone = bones[id]
	# (a debt he has not called in is still a debt)
	if bones.values().any(func(n: int) -> bool: return n < 0): c.data.favour = {"ch": AT[key], "id": "", "ans": 0}
	if favour.size(): c.data.favour = {"ch": AT[key], "id": favour.id, "ans": favour.ans}
	var b := Chapters.make(key).build(c, 1.0, 5)
	b.auto = true
	b.start()
	if ready.is_valid(): ready.call(b)
	b.take_events()
	return await _show(b, c)

func _show(b: Battle, c: Campaign) -> BattleView:
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 60.0
	v.resume()
	await wait_until(func() -> bool: return not v.busy, 20.0)
	await wait_process_frames(3)
	return v

func _at(v: Node, p: Vector2) -> Vector2: return v.get_viewport().get_screen_transform() * p

func _mouse(v: Node, p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = _at(v, p)
	e.global_position = e.position
	v.get_viewport().push_input(e)

func _move(v: Node, p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = _at(v, p)
	m.global_position = m.position
	m.relative = Vector2(1, 0)
	v.get_viewport().push_input(m)

func _click(v: Node, p: Vector2, pictures := 2) -> void:
	_move(v, p)
	await wait_process_frames(1)
	_mouse(v, p, true)
	await wait_process_frames(pictures)
	_mouse(v, p, false)
	await wait_process_frames(4)

func _press(v: Node, k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		v.get_viewport().push_input(e)
		await wait_process_frames(2)

func _mid(c: Control) -> Vector2: return c.get_global_rect().get_center()

## the spot on the screen a click takes for this company
func _on(v: BattleView, u: Unit) -> Vector2:
	v.rig.look_at_point(v.nodes[u.id].position, 26.0)
	v.rig.snap()
	await wait_process_frames(3)
	return v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1.0, 0))

func _still(v: BattleView) -> void: await wait_until(func() -> bool: return not v.busy, 30.0); await wait_process_frames(3)

func _words(c: Node) -> String:
	var out := ""
	for x: Node in c.find_children("*", "Control", true, false):
		if x.is_queued_for_deletion() or not (x as Control).is_visible_in_tree(): continue
		if x is Label or x is Button: out += x.text + "\n"
		elif x is RichTextLabel: out += x.get_parsed_text() + "\n"
	return out

# ------------------------------------------------------------------ whose they are, and where they go

func test_his_two_wear_his_sign_and_nobody_else_does() -> void:
	for key: String in ["halycus", "lily", "tunis"]:
		var v: BattleView = await _view(key)
		var who: String = Rivals.of(v.b).who
		for u in v.b.units:
			if not v.nodes.has(u.id): continue
			var want: String = WingShow.MARK[who] if Rivals.his(v.b, u) else "mark_captain" if v.wing.leads(u) else ""
			assert_eq((v.nodes[u.id] as UnitNode).crest, want, "%s: %s" % [key, u.name])
		assert_true(v.b.units.any(func(u: Unit) -> bool: return v.wing.leads(u)), key + " has a captain")

func test_the_line_drawn_is_the_plan_and_lights_when_pointed_at() -> void:
	var v: BattleView = await _view("lily")
	var b := v.b
	for turn in 3:
		var plan := Rivals.plan(b)
		var goes := plan.keys().filter(func(id: int) -> bool: return not v.wing._idle(b.unit_by_id(id), plan[id]))
		assert_eq(v.wing._lines.keys(), goes, "a line for each that will do something")
		for id: int in goes:
			assert_eq(v.wing._lines[id].strike, int(plan[id].strike))
			assert_true(v.wing._lines[id].dim.visible)
			v.wing.point(b.unit_by_id(id))
			await wait_process_frames(2)
			assert_true(v.wing._lines[id].lit.visible, "his line lights up")
			if int(plan[id].strike) >= 0:
				v.wing.point(b.unit_by_id(int(plan[id].strike)))
				await wait_process_frames(2)
				assert_true(v.wing._lines[id].lit.visible, "and so it does from the one he is after")
			v.wing.point(null)
			await wait_process_frames(2)
			assert_false(v.wing._lines[id].lit.visible)
		# an order of ours can change what he'll do, and the lines go with it
		var u := b.side_units("A").filter(func(x: Unit) -> bool: return b.can_order(x) and not x.hero)[0] as Unit
		await v._select(u)
		var rg := b.move_range(u)
		var to: Cell = null
		for i: int in rg: if b.unit_at(rg[i].h) == null: to = rg[i].h
		await v._commit_move(u, to)
		await v._deselect()
		await _still(v)
		assert_true(is_same(v.wing._drawn, Rivals.plan(b)), "the lines are of the plan as it is now")
		v.hud.auto = true          # nobody has to click the talk away
		v._end_turn()
		await _still(v)
		v.hud.auto = false
		v._refresh()
		if b.over: break

func test_ptolemys_flag_stands_until_he_does() -> void:
	var v: BattleView = await _view("eryxB")
	var b := v.b
	v.hud.auto = true          # nobody has to click the talk away
	var c := b.map.cells[int(Rivals.of(b).flag)]
	assert_true(is_instance_valid(v.wing._flag))
	assert_eq(v.wing._flag.position, v.field.cell_pos(c))
	assert_string_contains(v.wing.hex_words(c), "turn 3")
	for i in 2:
		v._end_turn()
		await _still(v)
	assert_true(Rivals.of(b).came)
	await wait_process_frames(2)
	assert_false(is_instance_valid(v.wing._flag), "he's here, so the flag is down")
	assert_eq(v.wing.hex_words(c), "")
	assert_true(v.nodes.has(Rivals.men(b)[0].id))

func test_the_flag_and_the_count_are_there_after_a_save() -> void:
	var v: BattleView = await _view("landing")
	v.b.units.filter(func(u: Unit) -> bool: return Rivals.yours(u))[0].leaves = 2
	v.b.scenario.state.rival.log.append({"w": "mine", "id": v.b.units.filter(func(u: Unit) -> bool: return Rivals.yours(u))[0].id, "of": "Numidians", "n": 2})
	var d: Dictionary = JSON.parse_string(JSON.stringify(v.b.to_dict()))
	var camp := v.camp
	var again := Battle.from_dict(d, camp.data.roster, camp.data.hero)
	if again.scenario: again.scenario.camp = camp
	again.auto = true
	var w: BattleView = await _show(again, camp)
	assert_true(is_instance_valid(w.wing._flag))
	assert_eq(w.hud.army.rival, "ptolemy")
	assert_eq(w.hud.army.leaves, [0, 2])
	assert_string_contains(ArmyBar.leaf_words(w.b), "Numidians: +2")

# ------------------------------------------------------------------ the count

func test_a_leaf_changes_the_count_and_the_hover_says_what_for() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	assert_eq(v.hud.army.leaves, [0, 0])
	var m := Rivals.men(b)[0]
	Rivals._leaf(b, m, 1, "Libyan Spearmen")
	Rivals._leaf(b, b.hero_of("A"), 3, "Gisgo")
	await v.play(b.take_events())
	await wait_seconds(0.6)
	assert_eq(v.hud.army.leaves, [1, 3])
	assert_eq(v.hud.find_children("Leaf*", "TextureRect", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size(), 0, "no leaf is left hanging")
	v._refresh()
	var bar := v.hud.army
	var at := bar._pic.position + Vector2(30, 18)
	for x: String in ["Craterus has 1 and you have 3", "Libyan Spearmen: +1", "Gisgo: +3", "best company, " + b.called(b.hero_of("A"))]: assert_string_contains(bar._about(at), x)
	assert_false("Craterus has" in bar._about(bar._pic.position + Vector2(bar._pic.size.x * 0.5, 3)), "the bar itself still says what it said")
	assert_string_contains(bar._about(bar._pic.position + Vector2(bar._pic.size.x - 20, 18)), "momentum")

func test_a_leaf_lost_while_one_is_in_the_air_leaves_the_right_count() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var m := Rivals.men(b)[0]
	v.wing.v.hud.auto = false
	Rivals._leaf(b, m, 1, "Libyan Spearmen")
	Rivals._leaf(b, m, -1, "his men ran")
	for e: Dictionary in b.take_events(): v.wing.play(e)
	assert_eq(v.hud.army.leaves, Rivals.counts(b))
	await wait_seconds(2.0)
	assert_eq(v.hud.army.leaves, Rivals.counts(b), "the one in the air came down after the one that fell, and brought the old count with it")

func test_no_marshal_no_count() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 5)
	b.auto = true
	b.start()
	b.take_events()
	var v := await _show(b, c)
	assert_eq(v.hud.army.rival, "")
	assert_eq(v.hud.army._pic.custom_minimum_size.x, ArmyBar.WIDE)
	assert_false(v.hud.favour_btn.visible)
	assert_eq(v.wing._lines.size(), 0)

# ------------------------------------------------------------------ his card, and borrowing

func test_his_card_and_borrowing_with_the_mouse() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var m := Rivals.men(b)[0]
	await _click(v, await _on(v, m))
	assert_eq(v.info_unit, m, "a click on him opens his card")
	assert_null(v.sel)
	var said := _words(v.hud.card)
	assert_string_contains(said, WingShow.next_move(b, m))
	assert_string_contains(said, "You're square with Craterus")
	assert_false("Costs" in said, "he costs nothing, because he can't be ordered")
	var go := v.hud.card.find_child("Borrow", true, false) as Button
	assert_not_null(go)
	assert_false(go.disabled)
	await _click(v, _mid(go), 3)
	await _still(v)
	assert_eq(int(Rivals.of(b).borrowed), b.turn)
	assert_eq(Rivals.bone(b, "craterus"), -1)
	assert_eq(v.sel, m, "and he is picked up, ready for orders")
	assert_true(b.can_order(m))
	assert_string_contains(_words(v.hud.card), "You owe Craterus one")
	assert_null(v.hud.card.find_child("Borrow*", true, false) if v.hud.card.find_child("Borrow*", true, false) and not v.hud.card.find_child("Borrow*", true, false).is_queued_for_deletion() else null)
	assert_eq(v.wing._lines.size(), 0, "he goes where he's told now, so no line is drawn")

func test_borrowing_with_the_keyboard() -> void:
	var v: BattleView = await _view("lily", {"perdiccas": 1})
	await _press(v, KEY_B)
	await _still(v)
	assert_eq(int(Rivals.of(v.b).borrowed), 0, "nobody's card is up, so B does nothing")
	v.info_unit = Rivals.men(v.b)[1]
	v._refresh()
	await _press(v, KEY_B)
	await _still(v)
	assert_eq(int(Rivals.of(v.b).borrowed), v.b.turn)
	assert_eq(Rivals.bone(v.b, "perdiccas"), 0)

func test_he_cant_be_borrowed_twice_or_on_credit() -> void:
	var v: BattleView = await _view("halycus", {"craterus": -1})
	v.info_unit = Rivals.men(v.b)[0]
	v._refresh()
	await wait_process_frames(2)
	var go := v.hud.card.find_child("Borrow", true, false) as Button
	assert_true(go.disabled)
	assert_string_contains(go.tooltip_text, "You owe Craterus already")

func test_in_trouble_is_said_on_his_card() -> void:
	var v: BattleView = await _view("halycus")
	var m := Rivals.men(v.b)[0]
	m.hp = m.maxhp * 0.5
	v.info_unit = m
	v._refresh()
	await wait_process_frames(2)
	assert_string_contains(_words(v.hud.card), "In trouble.")
	assert_string_contains(v.wing.words(m), "In trouble")

func test_every_next_move_reads_as_a_sentence() -> void:
	var seen := {}
	for key: String in ["halycus", "lily", "tunis", "landing"]:
		var c := Campaign.create()
		c.data.ch = AT[key]
		var b := Chapters.make(key).build(c, 1.0, 9)
		b.auto = true
		b.start()
		var bot := Bot.new(b)
		while not b.over and b.turn < 7 and not Pursuit.on(b):
			for u in Rivals.men(b):
				if u.hid: continue
				var t := WingShow.next_move(b, u)
				seen[t] = true
				assert_true(t.ends_with(".") and t.begins_with("They"), t)
				assert_false("the the" in t or "—" in t or ";" in t, t)
				var x: Dictionary = Rivals.plan(b).get(u.id, {})
				if int(x.get("strike", -1)) >= 0: assert_string_contains(t, b.called(b.unit_by_id(x.strike)))
			bot.turn()
			if not b.over: await b.end_player_turn()
			b.take_events()
	assert_gt(seen.size(), 5)

# ------------------------------------------------------------------ calling in a favour

func test_a_favour_that_needs_a_company_is_given_on_the_field() -> void:
	var v: BattleView = await _view("halycus", {"perdiccas": 1})
	var b := v.b
	assert_true(v.hud.favour_btn.visible)
	await _click(v, _mid(v.hud.favour_btn))
	assert_true(v.wing.is_open())
	var row := v.wing._box.find_child("Favour_perdiccas", true, false) as UIKit.PickRow
	assert_false(row.live, "nobody has struck yet")
	assert_string_contains(_words(v.wing._panel), "Nobody can use it now")
	await _press(v, KEY_ESCAPE)
	assert_false(v.wing.is_open(), "Escape puts the list away")
	# one of ours has struck and has somebody beside him still
	var u := b.side_units("A").filter(func(x: Unit) -> bool: return Rivals.yours(x) and x.cls in Commands.FOOT and x.rng.y <= 1 and not x.hero)[0] as Unit
	var foe := b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "" and not x.unseen)[0] as Unit
	b.place_unit(u, b.free_near(b.hex_of(foe)))
	u.acted = true
	u.struck_t = b.turn
	v._refresh()
	await _click(v, _mid(v.hud.favour_btn))
	row = v.wing._box.find_child("Favour_perdiccas", true, false)
	assert_true(row.live)
	await _click(v, _mid(row), 3)
	assert_eq(v.aim_k, "favour")
	assert_true(v.hud.hint.visible)
	# a click on nobody lets go of it and spends nothing
	await _press(v, KEY_ESCAPE)
	assert_eq(v.aim_k, "")
	assert_eq(int(Rivals.of(b).calls), 0)
	await v.wing.call_on("perdiccas")
	await _click(v, await _on(v, u))
	await _still(v)
	assert_eq(int(Rivals.of(b).calls), 1)
	assert_eq(Rivals.bone(b, "perdiccas"), 0)
	assert_eq(v.sel, u, "and the company is in hand to strike again")
	assert_eq(v.aim_k, "")
	assert_true(v.hud.favour_btn.visible, "it works once more")

func test_ptolemys_favour_needs_nobody() -> void:
	var v: BattleView = await _view("halycus", {"ptolemy": 1})
	if not Plan.can_call(v.b): pending("no plan to name here"); return
	await _click(v, _mid(v.hud.favour_btn))
	await _click(v, _mid(v.wing._box.find_child("Favour_ptolemy", true, false)), 3)
	await _still(v)
	assert_eq(int(Rivals.of(v.b).calls), 1)
	assert_true(Plan.seen(v.b))
	assert_eq(v.aim_k, "")

func test_a_click_on_the_field_only_puts_the_list_away() -> void:
	var v: BattleView = await _view("halycus", {"craterus": 1})
	await _click(v, _mid(v.hud.favour_btn))
	assert_true(v.wing.is_open())
	await _click(v, await _on(v, v.b.hero_of("A")))
	assert_false(v.wing.is_open())
	assert_null(v.sel, "the click was spent on that")

# ------------------------------------------------------------------ the forecast

func test_the_forecast_and_the_hover_say_it() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var u := b.hero_of("A")
	var d := b.side_units("B").filter(func(x: Unit) -> bool: return v.wing.leads(x))[0] as Unit
	d.hp = 1.0
	d.his_t = b.turn
	b.place_unit(u, b.free_near(b.hex_of(d)))
	var says: Array = b.stakes(u, d, b.hex_of(u), b.forecast(u, d, b.hex_of(u))).says
	assert_eq(says.size(), 2)
	await v._select(u)
	v._plan_attack(u, d)
	await wait_process_frames(3)
	for x: String in says: assert_string_contains(_words(v.hud.fc_words), x)
	assert_true(Rivals.words(b, u, d, b.forecast(u, d, b.hex_of(u))) in says, "and what it costs with Craterus is one of them")
	v._drop_plan()
	await wait_process_frames(2)
	_move(v, await _on(v, d))
	await wait_process_frames(3)
	for x: String in says: assert_string_contains(v.hud.hov_l.text, x)

# ------------------------------------------------------------------ before End turn, and leaving

func test_end_turn_asks_when_seleucus_is_let_down() -> void:
	var v: BattleView = await _view("tunis", {"seleucus": -1}, {"id": "seleucus", "ans": 1})
	var b := v.b
	var u := b.unit_by_id(int(Rivals.of(b).tied))
	var e := Rivals.men(b)[0]
	assert_not_null(u)
	for c in b.map.cells:
		if HexMap.dist(c, e) in [4, 5] and c.cost() < 3 and b.unit_at(c) == null: b.place_unit(u, c); break
	assert_ne(Rivals.loose_words(b), "")
	v._refresh()
	await wait_process_frames(3)
	var turn := b.turn
	await _click(v, _mid(v.hud.end_btn))
	assert_eq(b.turn, turn, "it asks first")
	assert_true(v.hud.asking_end)
	assert_string_contains(v.hud.end_btn.text, "15 morale")
	assert_eq(v.hud.hint_l.text.replace("\n", " "), Rivals.loose_words(b))
	# anything else takes the question back
	await _press(v, KEY_ESCAPE)
	assert_false(v.hud.asking_end)
	assert_eq(v.hud.end_btn.text, "End turn")
	await _click(v, _mid(v.hud.end_btn))
	await _click(v, _mid(v.hud.end_btn))
	assert_eq(b.turn, turn, "a second click straight after the first isn't an answer")
	await wait_seconds(0.8)
	var was := Army.morale(b, "A")
	await _click(v, _mid(v.hud.end_btn))
	await _still(v)
	assert_gt(b.turn, turn, "the second press is the answer")
	assert_lt(Army.morale(b, "A"), was)

func test_the_retreat_is_offered_when_the_rules_offer_it() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	assert_false(v.hud.retreat_btn.visible)
	b.turn = Retreat.FROM
	b.army.A.ledger = 90.0
	assert_true(Retreat.offered(b))
	v._refresh()
	assert_false(v.hud.retreat_btn.visible, "no button that nobody answers")
	var asked := [0]
	v.retreat_asked.connect(func() -> void: asked[0] += 1)
	v._refresh()
	await wait_process_frames(3)
	assert_true(v.hud.retreat_btn.visible)
	assert_true(Rect2(0, 0, 1612, 906).encloses(v.hud.ord.get_global_rect()))
	await _click(v, _mid(v.hud.retreat_btn), 3)
	assert_eq(asked[0], 1)

func test_all_orders_given_doesnt_wait_for_him() -> void:
	var v: BattleView = await _view("halycus")
	for u in v.b.side_units("A"): if Rivals.obeys(v.b, u) and u != v.b.hero_of("A"): u.acted = true
	await v._select(v.b.hero_of("A"))
	v._simple(func() -> void: v.b.order_wait(v.b.hero_of("A")))
	await _still(v)
	assert_eq(v.hud.ban_t.text, "All orders given")

# ------------------------------------------------------------------ their captains

func test_a_captain_on_his_card_in_the_story_and_in_war() -> void:
	var v: BattleView = await _view("halycus")
	var d := v.b.side_units("B").filter(func(x: Unit) -> bool: return v.wing.leads(x))[0] as Unit
	d.trick = ["missile"]
	v.b.scenario.state.captain.tricks = ["missile"]
	v.b.scenario.state.captain.scar = 1
	v.info_unit = d
	v._refresh()
	await wait_process_frames(2)
	for x: String in [Captains.name_of(v.b, d), "You've met before", "half damage from missiles"]: assert_string_contains(_words(v.hud.card), x)
	v.b.scenario.state.captain.out = "away"
	v._refresh()
	await wait_process_frames(2)
	assert_eq((v.nodes[d.id] as UnitNode).crest, "", "he has left them")
	assert_false("You've met before" in _words(v.hud.card))

func test_his_return_goes_by_itself_and_sooner_for_a_click() -> void:
	for how: String in ["by itself", "click", "key"]:
		var x := CaptainBack.new({"name": "Himilco", "face": GamesTalk.face("himilco", ["missile"]), "met": true, "tricks": [Captains.TRICKS.missile]})
		add_child(x)
		await wait_process_frames(2)
		assert_true(Rect2(0, 0, 1612, 906).encloses(x._words.get_global_rect()), "his words are on the screen")
		x._t = CaptainBack.LASTS if how == "by itself" else 1.0
		if how == "click": await _click(self, Vector2(400, 300))
		elif how == "key": await _press(self, KEY_SPACE)
		await wait_seconds(0.6)
		assert_false(is_instance_valid(x), how)

func test_the_battle_opens_on_a_man_we_let_go_and_gives_everything_back() -> void:
	var v: BattleView = await _view("halycus")
	v.spd = 1.0
	v.wing.opening()
	await wait_process_frames(2)
	assert_false(v.hud.has_node("CaptainBack"), "a man we've never met is nothing to stop for")
	v.b.scenario.state.captain.scar = 1
	var was := v.rig._goal_dist
	for how: String in ["story", "war"]:
		var d := v.b.side_units("B").filter(func(x: Unit) -> bool: return v.wing.leads(x))[0] as Unit
		if how == "story": v.wing.opening()
		else: v.wing.returns(v.nodes[d.id], {"name": "Bodashtart", "face": "cap|punic|2|1|0|#eabd45|0", "met": true, "tricks": []})
		await wait_seconds(0.5)
		assert_true(v.hud.has_node("CaptainBack"), how)
		await _click(v, Vector2(700, 300))
		await wait_seconds(0.6)
		assert_false(v.hud.has_node("CaptainBack"), how)
		assert_true(v.rig.enabled)
		assert_eq(v.rig._goal_dist, was, "the view goes back to where it was")
		assert_true(v.hud.ord.visible and v.hud.ord.modulate.a == 1.0 and v.hud.army.visible)
		assert_null(v.sel, "the click picked nobody up")

# ------------------------------------------------------------------ spec test 11, and everything else that has to fit

func test_it_all_fits_at_1366_by_768() -> void:
	var screen := Rect2(0, 0, 1612, 906)
	for key: String in ["eryxA", "halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]:
		var v: BattleView = await _view(key, {"perdiccas": 1, "craterus": 1})
		var b := v.b
		var hud := v.hud
		hud.army.count(v.wing.who(), [12, 13])
		await wait_process_frames(3)
		assert_true(screen.encloses(hud.army.get_global_rect()), key + ": the bar and both counts")
		for c: Control in [hud.top, hud.tools]: assert_false(c.get_global_rect().intersects(hud.army.get_global_rect()), "%s: the bar is clear of the %s" % [key, c.name])
		# the counts keep clear of the signs that come and go in the middle, the widest there are
		assert_lt(hud.army._tally_wide(), hud.army._pic.size.x * 0.5 - 12.0 - 32.0 - 18.0, key)
		# the orders in one row, with the favours and the retreat up besides
		v.retreat_asked.connect(func() -> void: pass)
		hud.retreat_btn.visible = true
		for u in b.side_units("A"):
			if not b.can_order(u): continue
			await v._select(u)
			await wait_process_frames(3)
			hud.retreat_btn.visible = true
			await wait_process_frames(2)
			var y := {}
			for x: Control in hud.actions.get_children(): if not x.is_queued_for_deletion(): y[roundi(x.position.y)] = true
			assert_eq(y.size(), 1, "%s: %s has its orders on one row" % [key, u.name])
			assert_false(hud.actp.get_global_rect().intersects(hud.ord.get_global_rect()), "%s: %s" % [key, u.name])
			assert_false(hud.card.visible and hud.actp.get_global_rect().intersects(hud.card.get_global_rect()), "%s: %s" % [key, u.name])
		# the forecast with a line about the marshal in it, and one about the captain
		var u := b.hero_of("A")
		var ds := b.side_units("B").filter(func(x: Unit) -> bool: return v.wing.leads(x))
		var d: Unit = ds[0] if ds.size() else b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "" and not x.unseen)[0]
		d.hp = 1.0
		d.his_t = b.turn
		b.place_unit(u, b.free_near(b.hex_of(d)))
		await v._select(u)
		if d in b.targets_from(u, b.hex_of(u)):
			v._plan_attack(u, d)
			await wait_process_frames(6)
			assert_gt(b.stakes(u, d, b.hex_of(u), b.forecast(u, d, b.hex_of(u))).says.size(), 0, key)
			assert_true(screen.encloses(hud.forecast.get_global_rect()), key + ": the forecast")
			assert_false(hud.forecast.get_global_rect().intersects(hud.ord.get_global_rect()), key + ": the forecast is clear of End turn")
			assert_almost_eq(hud._fc_scroll.custom_minimum_size.y, hud.fc_words.get_combined_minimum_size().y, 1.0, key + ": without scrolling")
		v._clear_sel()
		# his card and the list of favours
		if not Rivals.men(b)[0].hid:
			v.info_unit = Rivals.men(b)[0]
			v.info_unit.hp = v.info_unit.maxhp * 0.5
			v._refresh()
			await wait_process_frames(4)
			assert_true(screen.encloses(hud.card.get_global_rect()), key + ": his card")
			assert_lte(hud.card.size.x, 373.0, key + ": and it's no wider than anybody's")
		v.wing.open()
		await wait_process_frames(4)
		assert_true(screen.encloses(v.wing._panel.get_global_rect()), key + ": the favours")
		assert_false(v.wing._panel.get_global_rect().intersects(hud.ord.get_global_rect()), key)
		v.queue_free()
		await wait_process_frames(2)

# ------------------------------------------------------------------ his men in trouble

## the order is there with the others when a company of yours stands beside them, it says what it brings, and it works
func test_his_men_in_trouble_can_be_relieved_from_the_orders() -> void:
	var pair := []
	var v: BattleView = await _view("halycus", {}, {}, func(b: Battle) -> void:
		var m := Rivals.men(b)[0]
		var d: Unit = b.side_units("B")[0]
		for h in b.map.cells:
			if h.cost() > 2 or h.edge or b.nearest_dist(h, b.units.filter(func(o: Unit) -> bool: return o.alive())) < 4: continue
			var l := b.map.neighbors(h)
			if l.size() < 6 or l.any(func(c: Cell) -> bool: return c.cost() > 2 or c.edge or b.unit_at(c) != null): continue
			var u: Unit = b.units.filter(func(o: Unit) -> bool: return Rivals.yours(o) and not o.hero)[0]
			b.place_unit(m, h); b.place_unit(d, l[0])
			for c in l: if HexMap.dist(c, l[0]) == 2: b.place_unit(u, c); break
			m.hp = m.maxhp * 0.5
			b.cp = 5
			pair.assign([u, m])
			return)
	assert_eq(pair.size(), 2)
	await v._select(pair[0])
	await wait_process_frames(2)
	var l := v._actions().filter(func(x: Array) -> bool: return str(x[0]).begins_with("Relieve ") and "Craterus" in str(x[0]))
	assert_eq(l.size(), 1, "once, with his name on it")
	assert_true(l[0][2])
	assert_string_contains(l[0][3], "Saves Craterus")
	(l[0][1] as Callable).call()
	await wait_seconds(0.6)
	assert_true(Rivals.of(v.b).saved)
	assert_eq(Rivals.bone(v.b, "craterus"), 1)

# ------------------------------------------------------------------ End turn is heard

func test_end_turn_pressed_during_a_blow_is_remembered() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var turn := b.turn
	v.busy = true                 # as while a blow is shown
	await _click(v, _mid(v.hud.end_btn))
	assert_eq(v.hud.end_btn.text, "Ending turn", "the button says it heard")
	await _click(v, _mid(v.hud.end_btn))
	assert_eq(v.hud.end_btn.text, "End turn", "a second press takes it back")
	v.busy = false
	await wait_process_frames(3)
	assert_eq(b.turn, turn, "so nothing ends")
	v.busy = true
	await _click(v, _mid(v.hud.end_btn))
	v.busy = false
	await wait_process_frames(2)
	await _still(v)
	assert_eq(b.turn, turn + 1, "and once the blow is done the turn ends, one time")
	assert_eq(v.hud.end_btn.text, "End turn")
	assert_false(v._ending)

func test_the_banner_when_both_his_companies_are_down() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	var men := Rivals.men(b)
	for u in b.side_units("A"):
		if u.wing != "": continue
		for c in b.map.cells:
			if HexMap.dist(c, men[0]) > 6 and HexMap.dist(c, men[1]) > 6 and c.cost() < 3 and b.unit_at(c) == null: b.place_unit(u, c); break
	b.take_events()
	for u in men: Rivals.broke(b, u, null)
	var down := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "wing" and e.what == "down")
	assert_eq(down.size(), 1, "said once, when the second one goes")
	assert_string_contains(down[0].says, "Craterus")
	await v.wing.play(down[0])
	assert_string_contains(_words(v.hud).to_lower(), "craterus' men are down")
