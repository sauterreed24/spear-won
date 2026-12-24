extends GutTest
## The Beach's boat: it draws his guards off their posts, twice, and then it has a company in it.

func _battle(seed_v := 7) -> Battle:
	seed(7)
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, seed_v)
	b.auto = true
	Plan.end(b)
	b.start()
	b.events.clear()
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

func test_a_guard_leaves_his_post_and_goes_where_the_forecast_says() -> void:
	for dir: int in [-1, 1]:
		var b := _battle()
		var f := Feint.forecast(b, dir)
		var u := b.unit_by_id(f.id)
		assert_not_null(u, "somebody would go")
		assert_gt(u.guard, 0, "one of the guards")
		var to: Cell = b.map.cells[f.to]
		assert_lte(to.row, Feint.MEET)
		var was := HexMap.dist(u, to)
		assert_true(Feint.row(b, dir))
		assert_eq(Feint.at(b).i, int(f.i))
		assert_false(Feint.row(b, dir), "one thing a turn")
		assert_false(Feint.land(b))
		b.end_player_turn()
		assert_lt(HexMap.dist(u, to), was, "and marches")

func test_a_guard_told_nothing_stays_where_he_is() -> void:
	var b := _battle()
	var u := b.unit_by_id(Feint.forecast(b, 1).id)
	var home := b.hex_of(u)
	b.hold_rest()
	b.end_player_turn()
	assert_eq(b.hex_of(u), home)

func test_twice_and_no_more_and_then_they_go_home() -> void:
	var b := _battle()
	for u in b.side_units("A"): if not u.hero: u.order = "hold"
	assert_true(Feint.row(b, 1))
	b.end_player_turn()
	assert_true(Feint.row(b, -1))
	var out: Array = Feint.of(b).pulled.duplicate()
	assert_gt(out.size(), 0)
	b.end_player_turn()
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "boat" and e.what == "doubt"))
	assert_eq(int(Feint.forecast(b, 1).id), 0, "nobody would go now")
	assert_true(Feint.row(b, 1), "it can still row")
	for t in 6:
		if b.over: break
		for id: int in out:
			var u := b.unit_by_id(id)
			var o := Feint.told(b, u)
			if o.size(): assert_eq(int(o.i), b.map.hex_at(u.home.x, u.home.y).i, "back to his post and nowhere else")
		b.end_player_turn()
	for id: int in out:
		var u := b.unit_by_id(id)
		if u.alive() and not u.routed and not Feint.busy(b, u) and not Plan.live(b): assert_lte(HexMap.dist(u, b.map.hex_at(u.home.x, u.home.y)), 1)

func test_men_with_ours_on_top_of_them_dont_go() -> void:
	var b := _battle()
	assert_true(Feint.row(b, 1))
	var u := b.unit_by_id(int(Feint.of(b).pull))
	assert_gt(Feint.told(b, u).size(), 0)
	b.place_unit(b.side_units("A")[2], b.free_near(b.hex_of(u)))
	assert_eq(Feint.told(b, u), {})

func test_the_sixth_company_lands_once_and_fights_next_turn() -> void:
	var b := _battle()
	var n := Army.fielded(b, "A")
	var l := Feint.landing(b)
	assert_true(Feint.land(b))
	assert_eq(Army.fielded(b, "A"), n + 1, "it counts for the army")
	var u := b.unit_by_id(int(Feint.of(b).landed))
	assert_eq(b.hex_of(u).i, int(l.i))
	assert_false(b.can_order(u))
	b.hold_rest()
	b.end_player_turn()
	if u.alive(): assert_true(b.can_order(u))
	assert_ne(Feint.why_not(b), "")
	assert_false(Feint.row(b, 1))
	assert_eq(T.invariants(b), [])

func test_the_shore_has_two_ends() -> void:
	var b := _battle()
	Feint.of(b).col = 0
	assert_ne(Feint.why_not_row(b, -1), "")
	assert_eq(Feint.why_not_row(b, 1), "")

func test_the_danger_display_knows_where_he_is_going() -> void:
	for s in 6:
		var b := _battle(20 + s)
		assert_true(Feint.row(b, [-1, 1][s % 2]))
		var u := b.unit_by_id(int(Feint.of(b).pull))
		var from := b.hex_of(u)
		var safe := b.danger_hexes()
		b.hold_rest()
		b.end_player_turn()
		for e in b.events: if e.e == "clash" and int(e.a) == u.id: assert_true(safe.has(b.hex_of(b.unit_by_id(int(e.d))).i))
		assert_ne(b.hex_of(u), from)

func test_a_save_in_the_middle_of_it() -> void:
	var b := _battle()
	assert_true(Feint.row(b, 1))
	var d := _again(b)
	assert_eq(d.scenario.state.piece, b.scenario.state.piece)
	assert_eq(d.world_hash(), b.world_hash())
	var u := b.unit_by_id(int(Feint.of(b).pull))
	assert_eq(Feint.told(d, d.unit_by_id(u.id)), Feint.told(b, u))
	b.end_player_turn()
	d.auto = true
	d.end_player_turn()
	assert_eq(d.hex_of(d.unit_by_id(u.id)).i, b.hex_of(u).i)

func test_a_landing_saved_before_there_was_a_boat() -> void:
	var o: Dictionary = JSON.parse_string(JSON.stringify(_battle().to_dict()))
	o.scenario_state.erase("piece")
	var d := Battle.from_dict(o)
	assert_false(Feint.afloat(d))
	assert_ne(Feint.why_not(d), "")
	d.auto = true
	Bot.new(d).turn()
	d.end_player_turn()
	assert_eq(T.invariants(d), [])

func test_the_bot_uses_it() -> void:
	var b := _battle()
	Bot.new(b).play()
	assert_ne(int(Feint.of(b).landed), 0)
