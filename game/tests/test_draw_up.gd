extends GutTest
## Drawing up the line before turn 1: who may stand where, what a swap does, and the screen that asks for it.

func _battle(key := "beach", ch := 0) -> Battle:
	var camp := Campaign.create()
	for i in ch:
		camp.data.ch = i
		camp.bot_camp()
	camp.data.ch = ch
	var b := Chapters.make(key).build(camp, 1.0, 9)
	b.take_events()
	return b

func _ours(b: Battle) -> Array:
	return b.side_units("A").filter(func(u: Unit) -> bool: return b._ours(u))

func test_companies_change_places_and_nobody_is_lost() -> void:
	var b := _battle()
	var o := _ours(b)
	var x: Unit = o[0]
	var y: Unit = o[1]
	var hx := b.hex_of(x)
	var hy := b.hex_of(y)
	assert_true(b.draw_up(x, hy))
	assert_eq(b.hex_of(x), hy)
	assert_eq(b.hex_of(y), hx)
	assert_eq(b.unit_at(hy), x)
	assert_eq(b.unit_at(hx), y)
	assert_eq(b.occ.size(), b.units.filter(func(u: Unit) -> bool: return u.alive()).size(), "every company still holds one hex")

func test_the_zone_keeps_clear_of_the_enemy_in_every_chapter() -> void:
	var order := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}
	for key: String in order:
		var b := _battle(key, order[key])
		var own := {}
		for u in _ours(b): own[b.hex_of(u).i] = true
		var spare := 0
		for i in b.draw_zone():
			if own.has(i): continue
			spare += 1
			for e in b.side_units("B"):
				assert_gte(HexMap.dist(b.map.cells[i], e), Battle.DRAW_CLEAR, "%s: zone hex too near %s" % [key, e.name])
		assert_gt(spare, 4, "%s: there is a real choice of ground" % key)

func test_the_zone_does_not_creep_and_closes_with_turn_one() -> void:
	var b := _battle()
	var zone := b.draw_zone().duplicate()
	var x: Unit = _ours(b)[1]
	for i in zone:
		if b.can_draw_up(x, b.map.cells[i]) and not b.unit_at(b.map.cells[i]):
			assert_true(b.draw_up(x, b.map.cells[i]))
			break
	assert_eq(b.draw_zone(), zone)
	b.start()
	for i in zone: assert_false(b.can_draw_up(x, b.map.cells[i]))
	var again := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), b.scenario.camp.data.roster, b.scenario.camp.data.hero)
	assert_true(again.turn_started, "a saved battle has already begun")

func test_the_screen_waits_for_the_line_then_begins() -> void:
	var b := _battle()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.spd = 400.0
	v.begin([])
	await get_tree().process_frame
	assert_true(v.drawing)
	assert_eq(v.hud.end_btn.text, "Begin battle")
	var o := _ours(b)
	var x: Unit = o[1]
	var y: Unit = o[2]
	var hy := b.hex_of(y)
	await v._draw_tap(x, b.hex_of(x))
	assert_eq(v.sel, x)
	await v._draw_tap(y, hy)
	assert_eq(b.hex_of(x), hy, "they changed places")
	assert_lt(v.nodes[x.id].position.distance_to(v.field.cell_pos(hy)), 0.05, "and the figures stand there")
	await v._draw_back()
	assert_eq(b.hex_of(y), hy, "Put them back restores the line")
	await v._end_turn()
	await wait_until(func() -> bool: return v.royal.throwing, 5)
	assert_false(v.drawing, "the line is drawn up and the spear is next")
	await v._end_turn()
	await wait_until(func() -> bool: return b.phase == "player" and not v.busy, 5)
	assert_eq(b.phase, "player")
	assert_eq(b.turn, 1)
	assert_eq(v.hud.end_btn.text, "End turn")
