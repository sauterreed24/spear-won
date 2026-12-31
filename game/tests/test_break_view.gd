extends GutTest
## An army breaking and the turn after it, on the battle screen: the show and how it is cut short, the three cards, the
## words on the button and the top line, riding a company down, both camps' banners, a saved battle, and the report.

func after_each() -> void: BreakShow.whole = false

func _battle(key := "halycus") -> Battle:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.start()
	b.take_events()
	return b

func _view(b: Battle, quiet := true) -> BattleView:
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.hud.auto = quiet
	v.spd = 60.0
	return v

func _break(b: Battle, side := "B") -> Array:
	b.army[side].ledger = 200.0
	if side == "B": b.after_action()
	else: b.check_end()
	return b.take_events()

## one of their runners within reach of us, since nobody can be ridden down from across the field
func _caught_up(b: Battle) -> void:
	var t: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.routed)[0]
	for c in b.map.neighbors(b.hex_of(b.side_units("A")[0])): if c.cost() < 99 and not b.unit_at(c): b.place_unit(t, c); return

func _armed(n: UnitNode) -> int:
	return n.men.filter(func(m: Dictionary) -> bool: return m.alive and Crowd.emptied(str(m.kit)) != "").size()

# ------------------------------------------------------------------ the break

func test_the_kits_without_shields() -> void:
	Crowd.ready_data()
	for k: String in ["hoplite", "pikeman", "iberian", "cav", "numidian"]:
		var bare := Crowd.emptied(k)
		assert_ne(bare, "", k)
		assert_true(Crowd.has_kit(bare))
		var a: int = Crowd.mesh(k).surface_get_array_index_len(0)
		var z: int = Crowd.mesh(bare).surface_get_array_index_len(0)
		assert_lt(z, a - 60, "%s has put his shield down" % k)
		assert_gt(z, a / 2, "and is still all there")
	assert_eq(Crowd.emptied("archer"), "", "an archer has no shield")
	assert_eq(Crowd.emptied("hoplite" + Crowd.EMPTY), "")

func test_the_rings_never_take_more_than_six_seconds() -> void:
	assert_eq(BreakShow.gap(3), BreakShow.GAP)
	for n in range(1, 40): assert_true(BreakShow.gap(n) * n <= BreakShow.MOST + 0.01)

func test_the_whole_scene_and_everyone_where_the_rules_have_them() -> void:
	for side: String in ["B", "A"]:
		var b := _battle()
		var v := _view(b)
		await wait_process_frames(2)
		var evs := _break(b, side)
		var gone: int = evs.filter(func(e: Dictionary) -> bool: return e.e == "break")[0].general
		BreakShow.whole = true
		Engine.time_scale = 8.0
		var at := v.rig.enabled
		v.play(evs)
		await wait_process_frames(3)
		var show := v.get_node_or_null("BreakShow") as BreakShow
		assert_not_null(show)
		assert_false(v.rig.enabled, "the camera is ours while it lasts")
		await wait_until(func() -> bool: return v._playing == 0, 20)
		Engine.time_scale = 1.0
		assert_eq(v._playing, 0)
		assert_eq(v.rig.enabled, at)
		assert_almost_eq(v.hud.ord.modulate.a, 1.0, 0.01)
		var litter := v.crowd.get_node("Shields") as BreakShow.Litter
		assert_gt(litter.n, 20, "there are shields on the ground")
		for u in b.side_units(side):
			if not u.routed: continue
			var n: UnitNode = v.nodes[u.id]
			assert_true(n.routed)
			if u.cls != "hero": assert_eq(_armed(n), 0, u.name)
			assert_almost_eq(n.position.distance_to(v.field.cell_pos(b.hex_of(u))), 0.0, 0.1)
		if side == "B": assert_false(v.nodes.has(gone), "their general is out of it")
		v.queue_free()
		await wait_process_frames(2)

func test_a_click_cuts_it_short() -> void:
	var b := _battle()
	var v := _view(b)
	await wait_process_frames(2)
	BreakShow.whole = true
	v.play(_break(b))
	await wait_process_frames(2)
	var show := v.get_node("BreakShow") as BreakShow
	show.clock = 0.5
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	show._input(ev)
	await wait_until(func() -> bool: return v._playing == 0, 3)
	assert_eq(v._playing, 0)
	for u in b.side_units("B"): if u.routed: assert_eq(_armed(v.nodes[u.id]), 0)
	assert_true(v.rig.enabled)

func test_what_becomes_of_a_general() -> void:
	for f: String in ["taken", "away", "fell"]:
		var w := BreakShow.fate({"name": "Gisgo", "fate": f})
		assert_string_starts_with(w[0], "Gisgo")
		assert_ne(w[1], "")

# ------------------------------------------------------------------ the choice

func test_three_cards_with_their_price() -> void:
	var b := _battle()
	for u in Rivals.men(b): u.hp = 0; b.remove_unit(u)      # Craterus' men start near enough to catch somebody
	_break(b)
	var far: Dictionary = PursuitCards.words(b)[0]
	assert_false(far.ok, "nobody has moved, so nobody can be ridden down")
	assert_eq([far.gain, far.foot], ["", "Nobody running can be reached."])
	_caught_up(b)
	var l := PursuitCards.words(b)
	assert_eq(l[0].gain, Pursuit.offer(b).gain, "it asks for what can be had")
	assert_eq(l.map(func(x: Dictionary) -> String: return x.k), ["ride", "camp", "go"])
	for x: Dictionary in l:
		for k: String in ["n", "gain", "cost", "foot"]: assert_ne(str(x[k]), "", "%s %s" % [x.k, k])
		assert_lt((str(x.gain) + str(x.cost)).length(), 170, "read in five seconds")
	assert_string_contains(l[0].cost, str(Pursuit.BLOWN))
	b.army.camps.B.lost = true
	var shut: Dictionary = PursuitCards.words(b)[1]
	assert_false(shut.ok)
	assert_eq(shut.foot, "You took it during the battle.")

func test_picking_a_card_by_hand() -> void:
	var b := _battle()
	var v := _view(b)
	await wait_process_frames(2)
	_break(b)
	_caught_up(b)
	v._sync()
	v.hud.auto = false
	b.army.camps.B.lost = true
	v._after()
	await wait_process_frames(3)
	var c := v.hud.get_node("PursuitCards") as PursuitCards
	assert_not_null(c)
	assert_true(v.busy, "nothing on the field answers until it's settled")
	var vs := v.get_viewport().get_visible_rect().size
	for x in c.cards: assert_true(Rect2(Vector2.ZERO, vs).encloses(x.get_global_rect()), "every card is on the screen")
	c.cards[0].mouse_entered.emit()
	assert_gt(v.field.marks.get_children().filter(func(m: Node) -> bool: return m.get_meta("layer") == PursuitView.LAYER).size(), 0)
	c.pick(1)
	await wait_process_frames(2)
	assert_true(Pursuit.asking(b), "the camp is gone, so that card does nothing")
	c.pick(0)
	await wait_until(func() -> bool: return not v.busy, 5)
	assert_true(Pursuit.riding(b))
	assert_almost_eq(v.hud.ord.modulate.a, 1.0, 0.01)

# ------------------------------------------------------------------ the turn

## a company of ours next to their camp, with nobody standing in it
func _near(b: Battle) -> void:
	var at := Army.camp(b, "B")
	var o := b.unit_at(at)
	if o: var c := b.free_near(at); b.place_unit(o, c)
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return Army.takes(x))[0]
	for c in b.map.neighbors(at): if c.cost() < 99 and not b.unit_at(c): b.place_unit(u, c); return

func _running(k: String, key := "halycus") -> BattleView:
	var b := _battle(key)
	_break(b)
	if k == "camp": _near(b)
	if k == "ride": _caught_up(b)
	assert_true(Pursuit.choose(b, k))
	b.take_events()
	var v := _view(b)
	await wait_process_frames(2)
	v.resume()
	await wait_process_frames(2)
	return v

func test_the_words_on_the_screen() -> void:
	var v: BattleView = await _running("ride")
	assert_eq(v.hud.end_btn.text, "Call them in")
	assert_eq(v.hud.turn_l.text, "The pursuit")
	assert_string_contains(v.hud.obj_l.text, "Nobody caught yet")
	assert_false(v.hud.end_btn.disabled)
	assert_false(v.hud.meters.visible)
	assert_false(v.hud.cmds.visible)
	v._refresh_field()
	assert_eq(v.hud.turn_l.text, "The pursuit", "and it stays so")
	for u in v.b.side_units("B"): assert_eq(_armed(v.nodes[u.id]), 0, "a battle opened again shows them without shields")

func test_one_press_rides_them_down() -> void:
	var v: BattleView = await _running("ride")
	var b := v.b
	var l := Pursuit.matches(b)
	assert_gt(l.size(), 0)
	await v._select(l[0][0])
	assert_eq(v._actions().size(), 1, "stand still, and nothing else to press")
	var who: Unit = l[0][1]
	v._plan_attack(l[0][0], who)
	assert_false(v.hud.forecast.visible, "no forecast for a thing that's certain")
	await wait_until(func() -> bool: return not v.busy, 8)
	assert_false(who.alive())
	assert_eq(int(b.pursuit.caught), 1)
	if not b.over: assert_string_contains(v.hud.obj_l.text, "1 caught")

func test_the_end_button_ends_it() -> void:
	var v: BattleView = await _running("camp")
	assert_eq(v.hud.end_btn.text, "Turn back")
	v._end_turn()
	await wait_until(func() -> bool: return v.b.over, 5)
	assert_true(v.b.won)

func test_the_whole_ride() -> void:
	# the horsemen go through and come back to the hex the rules have them in
	var v: BattleView = await _running("ride")
	var b := v.b
	var spot: Cell = b.free_near(b.hex_of(b.hero_of("A")))
	var a := b.mk_unit("companion", "A", spot.q, spot.r)
	v._sync()
	var d: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.routed)[0]
	for c in b.map.neighbors(b.hex_of(a)): if c.cost() < 99 and not b.unit_at(c): b.place_unit(d, c); break
	v._sync()
	BreakShow.whole = true
	v.spd = 8.0
	v._do_attack(a, d, b.hex_of(a))
	await wait_until(func() -> bool: return v._playing == 0 and not v.busy, 10)
	assert_false(d.alive())
	assert_almost_eq(v.nodes[a.id].position.distance_to(v.field.cell_pos(b.hex_of(a))), 0.0, 0.1)

# ------------------------------------------------------------------ the camps

func test_every_camp_flies_its_own_colours() -> void:
	for key: String in ["beach", "eryxA", "eryxB", "halycus", "landing", "lily", "tunis"]:
		var b := _battle(key)
		var v := _view(b)
		assert_not_null(v.camps, key)
		for side: String in b.army.camps:
			assert_eq(str(v.camps.flags[side].get_meta("own")) == "mac", side == "A", "%s %s" % [key, side])
			assert_true(int(b.army.camps[side].i) in Structures.own_flag)
		v.free()
	var last := _view(_battle("byrsa"))
	assert_false(last.camps.flags.has("B"), "the citadel is his camp, and there's no taking it by a march")

func test_a_camp_taken_changes_its_banner() -> void:
	for whole: bool in [false, true]:
		var b := _battle()
		var v := _view(b)
		BreakShow.whole = whole
		var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return Army.takes(x))[0]
		b.army.camps.B.lost = true
		await v.camps.taken({"i": b.army.camps.B.i, "side": "B", "by": u.id, "gold": 50})
		assert_eq(v.camps.flags.B.get_meta("own"), "mac")
		b.army.camps.A.lost = true
		await v.camps.taken({"i": b.army.camps.A.i, "side": "A", "by": b.side_units("B")[0].id, "gold": 0})
		assert_ne(v.camps.flags.A.get_meta("own"), "mac")
		assert_true(v.rig.enabled)
		v.free()

# ------------------------------------------------------------------ afterwards

func test_the_report_says_how_it_ended() -> void:
	for k: String in ["ride", "camp", "go"]:
		var b := _battle()
		_break(b)
		assert_string_contains(AfterBreak.how(b), "broke on turn")
		if k == "camp": _near(b)
		if k == "ride": _caught_up(b)
		assert_true(Pursuit.choose(b, k))
		if k == "camp": b.order_move(Pursuit.near_camp(b)[0], Army.camp(b, "B"))
		if k == "ride": b.pursuit.caught = 4; b.pursuit.quarters = 8; b.pursuit.struck = [b.scenario.camp.data.roster[0].uid]
		if not b.over: b.end_player_turn()
		var r := Pursuit.settle(b.scenario.camp, b)
		var l := AfterBreak.brought(r, b)
		assert_gt(l.size(), 0)
		assert_string_contains(l[0], {"ride": "4 companies", "camp": War.dr(Pursuit.CAMP_GOLD), "go": War.dr(Pursuit.RANSOM)}[k])
		b.scenario.camp.data.ch = 3
		var next := Chapters.make("lily").build(b.scenario.camp, 1.0, 9)
		var notes := AfterBreak.camp_notes(next.scenario)
		assert_eq(notes.size(), {"ride": 2, "camp": 0, "go": 1}[k], k)

func test_a_battle_that_didnt_break_says_nothing() -> void:
	assert_eq(AfterBreak.how(_battle()), "")

## their officer and their standard are two men more than the ranks have places for, once they carry nothing
func test_men_without_arms_close_up_after_being_ridden_down() -> void:
	var b := _battle()
	var v := _view(b)
	await wait_process_frames(2)
	var n: UnitNode = null
	for u: Unit in b.side_units("B"):
		var x: UnitNode = v.nodes.get(u.id)
		if x and not x.riders and not x.beasts and Crowd.emptied(x.kit) != "" and u.cls != "hero": n = x; break
	assert_not_null(n)
	for m: Dictionary in n.men: BreakShow.strip(n, m)
	assert_gt(n.men.filter(func(m: Dictionary) -> bool: return m.alive and int(m.role) < 0).size(), n._spots.size())
	n._step_out()
	n._dress()
	assert_true(n._home, "it got to the end of it")
	assert_eq(n.men.size(), n._spots.size() + n.men.filter(func(m: Dictionary) -> bool: return m.has("had") and int(m.had[1]) >= 0).size())
