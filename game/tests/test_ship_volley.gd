extends GutTest
## Cape Hermaeum: the catapults on the ships. A hex is marked a turn ahead and both sides know it.

func _landing() -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 4
	var b := Chapters.make("landing").build(c, 1.0, 7)
	Plan.end(b)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _spot(b: Battle) -> Cell:
	for i: int in ShipVolley.zone(b):
		var c: Cell = b.map.cells[i]
		if b.map.within(c, 1).size() == 7 and b.map.within(c, 1).all(func(n: Cell) -> bool: return n.t != "sea" and n.cost() < 90): return c
	return null

func test_where_it_can_be_marked() -> void:
	var b := _landing()
	var far := 0
	for c in b.map.cells:
		var d := 99
		for w in b.map.cells: if w.t == "sea": d = mini(d, HexMap.dist(w, c))
		assert_eq(ShipVolley.zone(b).has(c.i), c.t != "sea" and d <= ShipVolley.REACH)
		if d > ShipVolley.REACH: far += 1; assert_false(ShipVolley.mark(b, c))
	assert_gt(far, 0)
	var c1 := _spot(b)
	assert_true(ShipVolley.mark(b, c1))
	assert_eq(b.falling.size(), 7)
	assert_eq(b.falling[c1.i], ShipVolley.HIT)
	assert_eq(ShipVolley.left(b), ShipVolley.VOLLEYS, "nothing is used until it falls")
	ShipVolley.unmark(b)
	assert_eq(b.falling, {})

func test_it_falls_on_both_sides_as_the_forecast_said() -> void:
	var b := _landing()
	var c := _spot(b)
	for n in b.map.within(c, 1): if b.unit_at(n): b.remove_unit(b.unit_at(n))
	var e := b.mk_unit("libyan", "B", c.q, c.r)
	var n1: Cell = b.map.neighbors(c)[0]
	var a := b.mk_unit("hypaspist", "A", n1.q, n1.r)
	assert_true(ShipVolley.mark(b, c))
	var said := ShipVolley.forecast(b, c)
	assert_eq(said.size(), 2)
	ShipVolley.fall(b)
	assert_eq([e.maxhp - e.hp, a.maxhp - a.hp], [float(ShipVolley.HIT), float(ShipVolley.ROUND)])
	assert_eq(ShipVolley.left(b), ShipVolley.VOLLEYS - 1)
	assert_null(ShipVolley.marked(b))
	var ev: Dictionary = b.events.filter(func(x: Dictionary) -> bool: return x.e == "volley" and x.what == "fall")[0]
	assert_eq(ev.ids.size(), 2)
	b.scenario.state.ships.left = 0
	assert_false(ShipVolley.mark(b, c))

func test_his_men_get_off_the_mark() -> void:
	var stayed := [0, 0]
	for with in [0, 1]:
		for s in 9:
			var b := _landing()
			b.rng.seed = s + 1
			# somebody of his on the beach, where they reach, with nobody to fight
			var c := _spot(b)
			for n in b.map.within(c, 6): if b.unit_at(n): b.remove_unit(b.unit_at(n))
			var u := b.mk_unit(["libyan", "iberian", "slinger"][s % 3], "B", c.q, c.r)
			if with: ShipVolley.mark(b, c)
			b.ai_unit(u, "hold" if s >= 6 else "advance")
			if ShipVolley.strength(b, c).has(b.hex_of(u).i): stayed[with] += 1
	gut.p("still under it: %s without a mark, %s with one" % stayed)
	assert_lt(stayed[1], 2)
	assert_gt(stayed[0], stayed[1])

func test_the_mark_is_saved_and_changes_what_he_means_to_do() -> void:
	var b := _landing()
	var was := b.world_hash()
	ShipVolley.mark(b, _spot(b))
	assert_ne(b.world_hash(), was)
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(d.falling, b.falling)
	assert_eq(d.scenario.state.ships, b.scenario.state.ships)
	d.auto = true
	d.end_player_turn()
	assert_eq(ShipVolley.left(d), ShipVolley.VOLLEYS - 1)

func test_a_save_from_before_the_ships_shot_plays_on() -> void:
	var b := _landing()
	b.scenario.state.erase("ships")
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_false(ShipVolley.on(d))
	d.auto = true
	Bot.new(d).turn()
	if not d.over: d.end_player_turn()
	assert_eq(T.invariants(d), [])

func test_the_bot_marks_his_men_and_not_ours() -> void:
	var b := _landing()
	var bot := Bot.new(b)
	var marks := 0
	while not b.over and b.turn < 8:
		bot.turn()
		var c := ShipVolley.marked(b)
		if c and not b.over:
			marks += 1
			var f := ShipVolley.forecast(b, c)
			var his := f.filter(func(x: Dictionary) -> bool: return b.unit_by_id(x.id).side == "B").size()
			assert_gte(his, f.size() - his)
		if not b.over: b.end_player_turn()
		assert_eq(T.invariants(b), [])
	assert_gt(marks, 0)
