extends GutTest
## The King's Spear and the king's charge on the battle screen: the throw before turn 1, throwing it on, the line he
## rides, the warning before the eighth, a saved battle, and the row of orders that must never grow into the field.

func _view(b: Battle, camp: Campaign, quiet := true) -> BattleView:
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = quiet
	v.spd = 400.0
	return v

func _beach(charges := 7) -> BattleView:
	var c := Campaign.create()
	King.of(c).charges = charges
	var v := _view(Chapters.make("beach").build(c, 1.0, 7), c)
	v.b.start()
	await v.play(v.b.take_events())
	v._refresh()
	await wait_process_frames(1)
	return v

## clear the field and stand `n` enemy companies in a row in front of the king. Returns the hexes of the row
func _row(v: BattleView, n: int) -> Array[Cell]:
	var b := v.b
	var k := King.unit(b)
	var foes: Array = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "").slice(0, n)
	for u in b.units: if u.side == "B" and u.boss == "" and not u in foes: b.remove_unit(u); u.hp = 0
	for c in b.map.cells:
		if c.edge or c.cost() >= 4 or b.unit_at(c): continue
		for dir in 6:
			var line: Array[Cell] = []
			var x := c
			for i in 6:
				x = King._next(b, x, dir)
				if x == null or x.edge or not DB.is_open(x.t) or b.unit_at(x): break
				line.append(x)
			if line.size() < 6: continue
			b.place_unit(k, c)
			for i in n: b.place_unit(foes[i], line[i + 1])
			v._sync()
			return line
	return []

func _order(v: BattleView, start: String) -> Array:
	for a: Array in v._actions(): if str(a[0]).begins_with(start): return a
	return []

func _idle(v: BattleView) -> void:
	await wait_until(func() -> bool: return not v.busy, 8)

# ------------------------------------------------------------------ the throw

func test_the_throw_comes_after_the_line_is_drawn_up() -> void:
	var c := Campaign.create()
	var v := _view(Chapters.make("beach").build(c, 1.0, 9), c, false)
	var b := v.b
	v.begin([])
	await wait_process_frames(2)
	assert_true(v.drawing)
	v._end_turn()
	await wait_until(func() -> bool: return v.royal.throwing, 5)
	assert_eq(v.hud.end_btn.text, "Throw the spear")
	assert_false(v.hud.end_btn.disabled)
	assert_eq(v.royal.zone, KingSpear.zone(b), "every hex it can go to is lit")
	assert_true(v.royal.zone.has(v.royal.pick.i), "one is already chosen")
	assert_ne(v.royal.pick.t, "forest", "out of the trees")
	for i: int in v.royal.risk: assert_eq(v.royal.risk[i], KingSpear.risk(b, b.map.cells[i]))
	assert_true(v.hud.tip.visible, "and what it is worth is on the screen")
	var far: Cell = null
	for i: int in v.royal.zone: if v.royal.zone[i] == 6: far = b.map.cells[i]
	v.royal.hover(far)
	assert_true(v.hud.hov_l.text.contains("6 hexes ahead") and v.hud.hov_l.text.contains("+3 momentum"), v.hud.hov_l.text)
	assert_eq(v.royal.at, far)
	v.royal.hover(b.map.cells[0])
	assert_eq(v.royal.at, v.royal.pick, "off the lit ground it goes back to the chosen hex")
	v.royal.tap(null, b.map.cells[0])
	assert_true(v.royal.throwing, "a click anywhere else throws nothing")
	v.royal.tap(null, far)
	await _idle(v)
	assert_eq(int(b.spear.i), far.i)
	assert_eq(int(b.spear.d), 6)
	assert_eq(b.turn, 1)
	assert_eq(b.phase, "player")
	assert_eq(v.hud.end_btn.text, "End turn")
	assert_false(v.hud.tip.visible)
	assert_true(v.royal.node.visible)
	assert_lt(v.royal.node.position.distance_to(v.field.cell_pos(far)), 0.05, "and it stands where it fell")

func test_going_straight_on_throws_at_the_chosen_hex() -> void:
	var b := FieldBattle.create(FieldBattle.tidy(FieldSetup.fresh()))
	var c := Campaign.create()

	var v := _view(b, c, false)
	v.begin([])
	await wait_process_frames(2)
	v._end_turn()
	await wait_until(func() -> bool: return v.royal.throwing, 5)
	var want := v.royal.pick
	v._end_turn()
	await _idle(v)
	assert_eq(int(b.spear.i), want.i)
	assert_eq(b.turn, 1)

func test_the_first_tap_of_a_finger_only_aims() -> void:
	var c := Campaign.create()
	var v := _view(Chapters.make("beach").build(c, 1.0, 9), c, false)
	v.touch = true
	v.begin([])
	await wait_process_frames(2)
	v._end_turn()
	await wait_until(func() -> bool: return v.royal.throwing, 5)
	var other: Cell = null
	for i: int in v.royal.zone: if v.b.map.cells[i] != v.royal.pick: other = v.b.map.cells[i]
	v.royal.tap(null, other)
	assert_true(v.royal.throwing)
	assert_eq(v.royal.pick, other)
	v.royal.tap(null, other)
	await _idle(v)
	assert_eq(int(v.b.spear.i), other.i)

func test_war_has_no_throw() -> void:
	var b := War.create("mac", "car", "s", 1.0, 3)
	var v := _view(b, Campaign.create(), false)
	v.begin([])
	await _idle(v)
	assert_false(v.royal.throwing)
	assert_null(v.royal.node)
	assert_eq(b.turn, 1)

# ------------------------------------------------------------------ the spear on the field

func test_reaching_it_lights_the_ground_and_offers_the_second_throw() -> void:
	var v: BattleView = await _beach()
	var b := v.b
	assert_true(v.royal.words(KingSpear.cell(b)).contains("20 morale"))
	assert_eq(v.royal.words(b.map.cells[0]), "")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return KingSpear.fetches(x))[0]
	b.place_unit(u, KingSpear.cell(b))
	KingSpear.on_move(b, u)
	await v.play(b.take_events())
	v._refresh()
	assert_eq(v.royal._shown[1], "A")
	assert_true(v.royal.words(KingSpear.cell(b)).contains("it's ours"))
	var held := v.field.marks.get_children().filter(func(n: Node) -> bool: return n.get_meta("kind") == "held")
	assert_eq(held.size(), b.map.within(KingSpear.cell(b), 2).size())
	await v._select(u)
	var a := _order(v, "Throw it on")
	assert_eq(a.size(), 5, "the order is on the card")
	assert_true(a[2])
	await a[1].call()
	assert_eq(v.aim_k, "spear")
	v._back_out()
	assert_eq(v.aim_k, "", "a right click takes the aim back")
	await a[1].call()
	var to: Cell = KingSpear.again_cells(b)[0]
	v.royal.aim_hover(to)
	assert_true(v.hud.hov_l.text.contains("farther on"), v.hud.hov_l.text)
	await v.royal.aim_tap(to)
	assert_eq(int(b.spear.i), to.i)
	assert_eq(v.aim_k, "")
	assert_eq(v.sel, u, "they keep their orders")
	assert_eq(_order(v, "Throw it on"), [], "once a battle")
	assert_lt(v.royal.node.position.distance_to(v.field.cell_pos(to)), 0.05)

func test_losing_it_shows_their_momentum() -> void:
	var v: BattleView = await _beach()
	var b := v.b
	b.foe_mom = 0
	v._refresh()
	assert_eq(v.hud.army.mom, 0)
	assert_false(v.hud.foe_l.visible, "his momentum is on the army bar in the story")
	var o: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	b.place_unit(o, KingSpear.cell(b))
	KingSpear.foe_holds(b)
	await v.play(b.take_events())
	v._refresh()
	assert_gt(v.hud.army.mom, 0)
	assert_true(ArmyBar.his_hand(b).begins_with("Bostar"))
	b.foe_mom = 0
	v._refresh()
	assert_eq(v.hud.army.mom, 0, "and only while he has any")

func test_a_saved_battle_comes_back_with_the_spear_and_the_king() -> void:
	var v: BattleView = await _beach(5)
	var b := v.b
	b.spear.own = "A"
	var again := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), v.camp.data.roster, v.camp.data.hero)
	again.scenario.camp = v.camp
	var camp := v.camp
	v.queue_free()
	await wait_process_frames(2)
	var w := _view(again, camp)
	w.resume()
	assert_false(w.royal.throwing)
	assert_true(w.royal.node.visible)
	assert_lt(w.royal.node.position.distance_to(w.field.cell_pos(KingSpear.cell(again))), 0.05)
	assert_eq(w.royal._shown[1], "A")
	await w._select(King.unit(again))
	assert_eq(_order(w, "Charge")[0], "Charge · 5 left")

# ------------------------------------------------------------------ the charge

func test_the_charge_from_the_card() -> void:
	var v: BattleView = await _beach()
	var b := v.b
	var line := _row(v, 2)
	var k := King.unit(b)
	await v._select(k)
	var a := _order(v, "Charge")
	assert_eq(a[0], "Charge · 7 left")
	assert_true(a[2], str(a))
	await a[1].call()
	assert_eq(v.aim_k, "charge")
	var first := b.unit_at(line[1])
	var second := b.unit_at(line[2])
	v.royal.aim_hover(line[1])
	assert_true(v.hud.hov_l.text.contains("2 companies"), "the nearest way out is beyond both of them")
	await v.royal.aim_tap(line[1])
	assert_true(v.hud.forecast.visible, "the blow is weighed up first")
	assert_eq(v.royal.plan.to, line[3])
	assert_false(b.king.used)
	var hp := [first.hp, second.hp]
	await v.royal.aim_tap(line[1])
	assert_true(b.king.used)
	assert_eq(b.hex_of(k), line[3])
	assert_lt(first.hp, hp[0])
	assert_lt(second.hp, hp[1])
	assert_false(v.busy)
	assert_eq(v.aim_k, "")
	assert_lt(v.nodes[k.id].position.distance_to(v.field.cell_pos(line[3])), 0.05)
	k.acted = false
	await v._select(k)
	a = _order(v, "Charge")
	assert_eq(a[0], "Charge · 6 left")
	assert_false(a[2])
	assert_true(str(a[3]).begins_with("He has charged once today"))
	for u in b.units: assert_eq(v.nodes.has(u.id), u.alive(), u.name)

func test_men_in_hiding_ahead_of_him_cost_him_a_march_and_no_charge() -> void:
	var v: BattleView = await _beach()
	var b := v.b
	var line := _row(v, 2)
	var k := King.unit(b)
	var hid := b.unit_at(line[2])
	b.occ.erase(line[2].i)
	hid.q = line[0].q; hid.r = line[0].r; hid.hid = true
	b.lair[line[0].i] = hid
	b.plan.hid = [hid.id]
	v._sync()
	await v._select(k)
	await v.royal.start("charge")
	await v.royal.aim_tap(line[1])
	assert_true(v.hud.forecast.visible)
	await v.royal.aim_tap(line[1])
	await _idle(v)
	assert_false(hid.hid, "they're found")
	assert_false(b.king.used)
	assert_false(k.acted)
	assert_eq(v.sel, k, "and he is still in hand")
	assert_eq(v.mode, "act", "with his march behind him")
	assert_eq(_order(v, "Charge")[0], "Charge · 7 left")
	assert_true(v.nodes.has(hid.id), "and they stand on the field")

func test_the_eighth_is_asked_about_first() -> void:
	var v: BattleView = await _beach(0)
	var b := v.b
	var line := _row(v, 1)
	var k := King.unit(b)
	await v._select(k)
	assert_eq(_order(v, "Charge")[0], "Charge · none left")
	await v.royal.start("charge")
	await v.royal.aim_tap(line[1])
	var words := _all_text(v.hud.fc_box)
	assert_true(words.contains("He has no charges left. This one will kill him."), words)
	assert_true(words.contains("Let him ride") and words.contains("Hold him back"))
	await v.royal.aim_tap(line[1])
	assert_true(k.alive(), "a second click is not an answer")
	v.aim_stop()
	assert_false(v.hud.forecast.visible)
	assert_true(k.alive())
	await v.royal.start("charge")
	await v.royal.aim_tap(line[2])
	await v.royal.ride(v.royal.plan.to)
	assert_false(k.alive())
	assert_eq(b.king.how, "eighth")
	assert_false(v.nodes.has(k.id))
	assert_eq(b.phase, "player", "and the turn is still ours")
	assert_false(v.busy)

func _all_text(n: Node) -> String:
	var t := ""
	if not n.is_queued_for_deletion():
		if n is RichTextLabel: t += (n as RichTextLabel).get_parsed_text() + "\n"
		elif n is Label or n is Button: t += str(n.get("text")) + "\n"
		for c in n.get_children(): t += _all_text(c)
	return t

func test_nobody_hears_him_once_he_is_dead() -> void:
	var v: BattleView = await _beach()
	var lines := [{"c": "alexander", "t": "Go on."}, {"c": "menon", "t": "Yes, Basileus."}]
	assert_eq(v.royal.heard(lines).size(), 2)
	v.b.king.left = 1
	v.b.apply_damage(King.unit(v.b), 999, v.b.side_units("B")[0])
	await v.play(v.b.take_events())
	v._refresh()
	assert_eq(v.royal.heard(lines).filter(func(l: Dictionary) -> bool: return l.c == "alexander"), [])
	assert_false(v.busy)

func test_struck_down_with_some_left_he_is_carried_off() -> void:
	var v: BattleView = await _beach()
	var id := King.unit(v.b).id
	v.b.apply_damage(King.unit(v.b), 999, v.b.side_units("B")[0])
	await v.play(v.b.take_events())
	v._refresh()
	assert_false(v.nodes.has(id))
	assert_eq(v.royal.heard([{"c": "alexander", "t": "Go on."}]), [], "he can't talk today")
	assert_false(v.b.king.dead)
	assert_false(v.busy)

func test_the_warning_names_the_king() -> void:
	var v: BattleView = await _beach()
	var k := King.unit(v.b)
	v.b.intent = Battle._no_intent()
	assert_eq(v.royal.warning(), "")
	v.b.intent.hits[k.id] = ceili(k.hp) + 5
	assert_true(v.royal.warning().begins_with("The king could be struck down"))
	var h := v.b.hero_of("A")
	v.b.intent.hits[h.id] = ceili(h.hp)
	assert_eq(v.royal.warning(), "%s and the king could both fall this turn" % v.b.hero_name)

# ------------------------------------------------------------------ a scene inside a step, and the row of orders

func test_a_scene_that_shows_its_own_events_is_waited_for() -> void:
	var v: BattleView = await _beach()
	var done := [false, false]
	var run := func() -> void:
		await v._show_step(func() -> void:
			await v.play([{"e": "chron", "txt": "One.", "cls": ""}])
			await get_tree().create_timer(1.0).timeout
			done[0] = true)
		done[1] = true
	run.call()
	await wait_process_frames(3)
	assert_false(done[1], "the event inside it doesn't end it")
	await wait_until(func() -> bool: return done[1], 3)
	assert_true(done[0] and done[1])

func test_escape_does_not_open_the_menu_under_a_dialogue() -> void:
	var v: BattleView = await _beach()
	v.hud.auto = false
	v.hud.say([{"c": "menon", "t": "One."}])
	var under := Node.new()          # stands where the game's own Escape does
	var s := GDScript.new()
	s.source_code = "extends Node\nvar got := false\nfunc _unhandled_key_input(e: InputEvent) -> void:\n\tif e.is_pressed(): got = true\n"
	s.reload()
	under.set_script(s)
	add_child_autofree(under)
	move_child(under, 0)
	for open in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE; e.pressed = true
		get_viewport().push_input(e)
		assert_eq(under.get("got"), not open, "talk open: %s" % open)
		v.hud._next_line()
		await wait_process_frames(1)

func test_the_orders_stay_in_one_row() -> void:
	var v: BattleView = await _beach()
	var room := 600.0
	v.hud.set_process(false)
	for n in [3, 4, 5, 6]:
		var names := ["Hold", "Undo march", "Throw it on", "Charge · 7 left", "Relieve Hypaspists", "Wound kit (2)"].slice(0, n)
		v.hud.set_actions(names.map(func(t: String) -> Array: return [t, func() -> void: pass, true, "", "hold"]))
		v.hud._fit_actions(room)
		await wait_process_frames(2)
		var l := v.hud.actions.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
		assert_eq(l.size(), n)
		assert_lte(v.hud.actions.custom_minimum_size.x, room)
		for b: Control in l: assert_eq(b.position.y, (l[0] as Control).position.y, "%d orders: %s is in the row" % [n, b.text])

## a test that ends inside one of the view's own signals couldn't put the view away
func after_each() -> void: await wait_process_frames(2)

func test_charging_on_through_the_gap_leaves_him_able_to_strike() -> void:
	var v: BattleView = await _beach()
	var line := _row(v, 2)
	assert_eq(line.size() > 0, true)
	var b := v.b
	var k := King.unit(b)
	var first := b.unit_at(line[1])
	var second := b.unit_at(line[2])
	b.place_unit(k, line[0])
	b.mom = 4
	b.phase = "player"
	first.hp = 1
	assert_true(b.order_attack(k, first, null))
	await v.play(b.take_events())
	assert_true(Ground.beyond(b).has(second), "there is somebody beyond the gap")
	var mom := b.mom
	await v._charge_on()
	assert_eq(b.mom, mom - Ground.ON_MOM)
	assert_eq(v.sel, k)
	var had := second.hp
	var spot := v.rig.cam.unproject_position(v.field.cell_pos(b.hex_of(second)))
	assert_true(second in b.targets_from(k, b.hex_of(k)))
	await v._on_tap(spot)
	if v._pick_unit(spot) == second or v._pick_cell(spot) == b.hex_of(second):
		assert_eq(v.plan.get("t"), second, "the click plans the blow")
		assert_eq(v.sel, k, "and he isn't sent away")
		await v._on_tap(spot)
		await _idle(v)
		assert_lt(second.hp, had)
	else: fail_test("the click missed the company")
