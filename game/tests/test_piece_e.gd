extends GutTest
## Decius on the battle screen (PieceE, VowCard): the line to whoever he rides at, the card, stepping aside for him, the cloak that
## stays on after a reload, and each of the ways it ends played to the end.

func before_each() -> void: FieldPrompts.enabled = false
func after_each() -> void: await wait_process_frames(2)

func _battle() -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 9
	var b := Chapters.make("vesuvius").build(c, 1.0, 7)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _show(b: Battle) -> BattleView:
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.spd = 400.0
	v.hud.auto = true
	v.resume()
	await wait_until(func() -> bool: return not v.busy, 20.0)
	await wait_process_frames(3)
	return v

## he has made the vow, it's our turn and he stands in the open in front of one of our companies
func _riding() -> Battle:
	var b := _battle()
	Vow.of(b).stage = "riding"
	b.turn = 3
	var he := Vow.man(b)
	for u in b.side_units("B"): if u != he and b.hex_of(u).col < 13: b.place_unit(u, b.free_near(b.scenario.at(17, 2)))
	b.place_unit(he, b.free_near(b.scenario.at(9, 6)))
	b.take_events()
	return b

func test_before_the_vow_he_is_a_man_on_a_horse() -> void:
	var v: BattleView = await _show(_battle())
	var n: UnitNode = v.nodes[Vow.man(v.b).id]
	assert_true(n.lone)
	assert_eq(n.men.size(), 1)
	assert_false(n.men[0].has("veiled"))
	assert_false(v.vow.card.visible)
	for u in v.b.side_units("A"): assert_false(v.pieces.actions(u).any(func(a: Array) -> bool: return a[0] == "Let him by"), u.name)
	assert_string_contains(v.vow.over(Vow.man(v.b)), "When this turn is over")

func test_the_line_and_the_card_say_who_he_rides_at() -> void:
	var v: BattleView = await _show(_riding())
	var t: Unit = Vow.next(v.b, true).t
	assert_not_null(t)
	assert_eq(v.vow.going.t, t)
	assert_true(v.vow.card.visible)
	assert_string_contains(v.vow.card._line.get_parsed_text(), t.name)
	assert_string_contains(v.vow.over(t), "rides at them next")
	assert_true(v.nodes[Vow.man(v.b).id].men[0].has("veiled"), "and he has his cloak over his head after a reload")
	# and once they stand aside it says so
	Lanes.open(v.b, t)
	v.b.take_events()
	v._refresh()
	await wait_until(func() -> bool: return Standing.ready(v.b), 10.0)
	await wait_process_frames(2)
	assert_string_contains(v.vow.card._line.get_parsed_text(), "They let him")

func test_any_company_can_be_told_to_let_him_by() -> void:
	var v: BattleView = await _show(_riding())
	var n := 0
	for u in v.b.side_units("A"):
		if u.wing != "" or not v.b.scenario.opens(u): continue
		n += 1
		assert_true(v.pieces.actions(u).any(func(a: Array) -> bool: return a[0] == "Let him by"), u.name)
		assert_string_contains(PieceA.vow_words(v.b, u), "Anyone else hits open ranks")
	assert_gt(n, 4)

func test_each_way_it_ends_plays_to_the_end() -> void:
	for how: String in ["taken", "dead", "spoiled"]:
		var b := _riding()
		var v: BattleView = await _show(b)
		var he := Vow.man(b)
		var ours := b.side_units("A").filter(func(u: Unit) -> bool: return u.wing == "" and not u.hero and not u.king)
		match how:
			"taken":
				var near := b.map.neighbors(b.hex_of(he)).filter(func(c: Cell) -> bool: return not c.edge and c.cost() < 99)
				for i in 3: b.place_unit(ours[i], near[i])
				Vow.caught(b, ours[2])
			"dead": for i in Vow.WOUNDS: b.apply_damage(he, he.hp + 1, ours[0])
			"spoiled":
				var at := Vow.spot(b)
				if b.unit_at(at): b.place_unit(b.unit_at(at), b.free_near(b.scenario.at(17, 2)))
				b.place_unit(ours[0], at)
				b.phase = "enemy"
				Vow.done(b)
				b.phase = "player"
		assert_eq(Vow.ended(b), how)
		var did := b.take_events()
		assert_true(did.any(func(e: Dictionary) -> bool: return e.e == "vow" and e.what == how), how)
		await v.play(did)
		v._refresh()
		await wait_process_frames(3)
		assert_false(v.vow.card.visible, how)
		assert_false(v.vow.line.visible, how)
		assert_eq(v.vow.spear.visible, how != "spoiled", how)
		assert_eq(v.nodes.has(he.id), how == "spoiled", how)
