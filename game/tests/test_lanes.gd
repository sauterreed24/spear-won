extends GutTest
## The Halycus: chariots go through open ranks and out the other side, and everyone else hits them harder.

func _battle(seed_v := 7) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 2
	var b := Chapters.make("halycus").build(c, 1.0, seed_v)
	b.auto = true
	Plan.end(b)
	b.start()
	b.events.clear()
	b.cp = 6
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

## foot of ours in the open with a chariot next to it: [battle, foot, chariot]
func _met() -> Array:
	var b := _battle()
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o.t == "hypaspist")[0]
	var c: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.cls == "chariot" and o.boss == "")[0]
	b.place_unit(u, b.map.at(8, 2))
	u.facing = 0
	for o in b.side_units("B"): if o != c and HexMap.dist(o, u) <= 4: b.place_unit(o, b.free_near(b.map.at(18, 3)))
	b.place_unit(c, b.map.at(9, 2))
	return [b, u, c]

func test_a_chariot_goes_straight_through() -> void:
	var x := _met()
	var b: Battle = x[0]
	var u: Unit = x[1]
	var c: Unit = x[2]
	assert_true(Lanes.open(b, u))
	assert_true(u.acted, "it takes their turn")
	var hp := u.hp
	var to := Lanes.stop(b, c, u, b.hex_of(c))
	assert_eq(to, b.map.at(7, 2), "straight behind them")
	b.attack(c, u)
	assert_eq(u.hp, hp, "no harm done")
	assert_eq(c.hp, float(c.maxhp))
	assert_eq(b.hex_of(c), to)
	assert_eq(HexMap.dir_diff(HexMap.dir_to(b.hex_of(c), b.hex_of(u)), c.facing), 3, "with its back to them")
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "lanes" and e.what == "through" and int(e.to) == to.i))
	assert_eq(T.invariants(b), [])

func test_it_stops_farther_back_when_somebody_waits_there() -> void:
	var x := _met()
	var b: Battle = x[0]
	var two: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o != x[1] and o.cls in Battle.INF)[0]
	b.place_unit(two, b.map.at(7, 2))
	var to := Lanes.stop(b, x[2], x[1], b.hex_of(x[2]))
	assert_ne(to, b.map.at(7, 2))
	assert_not_null(to)

func test_it_can_do_nothing_on_its_next_turn_and_then_it_can() -> void:
	var x := _met()
	var b: Battle = x[0]
	var c: Unit = x[2]
	Lanes.open(b, x[1])
	b.attack(c, x[1])
	b.turn += 1
	Lanes.close(b)
	assert_true(Lanes.stuck(b, c))
	assert_eq(b._will(c), "", "the display knows")
	var at := b.hex_of(c)
	c.acted = false
	b.phase = "enemy"
	b.run_ai("B")
	assert_eq(b.hex_of(c), at)
	b.turn += 1
	assert_false(Lanes.stuck(b, c))

func test_he_charges_as_if_the_ranks_were_closed() -> void:
	var x := _met()
	var b: Battle = x[0]
	var closed := b.forecast(x[2], x[1])
	Lanes.open(b, x[1])
	assert_eq(b.forecast(x[2], x[1]).a.dmg, closed.a.dmg, "that's what the driver thinks")
	b.compute_intent()
	for e: Dictionary in b.intent.list:
		if e.t == x[1].id and b.unit_by_id(e.e).cls == "chariot": assert_eq(int(e.hi), 0, "and the player is told what will come of it")

func test_everyone_else_hits_open_ranks_harder() -> void:
	var x := _met()
	var b: Battle = x[0]
	var f: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.t == "libyan")[0]
	b.place_unit(f, b.free_near(b.map.at(8, 3)))
	assert_eq(HexMap.dist(f, x[1]), 1)
	var was: int = b.calc(f, x[1], null, false).dmg
	Lanes.open(b, x[1])
	assert_almost_eq(float(b.calc(f, x[1], null, false).dmg) / was, Lanes.LOOSE, 0.08)

func test_the_ranks_close_when_our_turn_begins() -> void:
	var x := _met()
	Lanes.open(x[0], x[1])
	x[0].scenario.on_turn(2, "A")
	assert_false(Lanes.opened(x[0], x[1]))
	var hp: float = x[1].hp
	x[0].attack(x[2], x[1])
	assert_lt(x[1].hp, hp)

func test_braced_men_stop_it_and_pay_for_it() -> void:
	var x := _met()
	var b: Battle = x[0]
	var at := b.hex_of(x[2])
	x[1].braced = true
	x[1].facing = HexMap.dir_to(b.hex_of(x[1]), at)
	var hp: float = x[1].hp
	b.attack(x[2], x[1])
	assert_lt(x[1].hp, hp)
	assert_lt(x[2].hp, float(x[2].maxhp))
	assert_eq(b.hex_of(x[2]), at, "it got no farther")

func test_only_foot() -> void:
	var b := _battle()
	for u in b.side_units("A"): assert_eq(Lanes.why_not(b, u) == "", u.cls in Battle.INF and u.wing == "", u.name)

func test_a_save_with_the_lanes_open_and_a_chariot_stranded() -> void:
	var x := _met()
	var b: Battle = x[0]
	Lanes.open(b, x[1])
	b.attack(x[2], x[1])
	var d := _again(b)
	assert_eq(d.scenario.state.piece, b.scenario.state.piece)
	assert_eq(d.world_hash(), b.world_hash())
	assert_true(Lanes.opened(d, d.unit_by_id(x[1].id)))
	assert_true(Lanes.stuck(d, d.unit_by_id(x[2].id)))
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	o.scenario_state.erase("piece")
	var old := Battle.from_dict(o)
	old.auto = true
	old.end_player_turn()
	assert_eq(T.invariants(old), [])

func test_the_bot_uses_it_and_the_board_holds() -> void:
	var seen := {}
	for s in 8:
		var b := _battle(500 + s)
		var bot := Bot.new(b)
		while not b.over and b.turn < 12:
			bot.turn()
			if not b.over: b.end_player_turn()
			for e in b.take_events(): if e.e == "lanes": seen[e.what] = true
			assert_eq(T.invariants(b), [])
	assert_true(seen.has("open") and seen.has("through"), str(seen))
