extends GutTest
## Eryx, stormed: the wagon outside the gate. It shows a turn ahead where it will go, and it goes there.

func _battle(seed_v := 7) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 1
	var b := Chapters.make("eryxB").build(c, 1.0, seed_v)
	b.auto = true
	Plan.end(b)
	b.start()
	b.events.clear()
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

## turn 2, with a wagon out and nobody of ours in its way
func _out() -> Battle:
	var b := _battle()
	b.turn = 2
	Wagons.bring(b)
	for u in b.side_units("A"): if b.hex_of(u) in Wagons.lane(b): b.place_unit(u, _aside(b, u))
	b.cp = 6
	return b

func _aside(b: Battle, u: Unit) -> Cell:
	for c in b.map.cells: if c.row >= 9 and not b.unit_at(c) and not c in Wagons.lane(b) and b.step_cost(u, c) < 99: return c
	return null

func _men(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in Battle.INF)

func test_it_comes_on_turns_two_four_and_six_until_the_gate_falls() -> void:
	var b := _battle()
	for t in range(1, 9):
		b.turn = t
		Wagons.bring(b)
		assert_eq(Wagons.standing(b), t in [2, 4, 6], "turn %d" % t)
	b.turn = 4
	Wagons.bring(b)
	var g := Wagons._gate(b)
	g.gate_hp = 0
	b.scenario.on_gate(g)
	assert_false(Wagons.standing(b), "nobody left to let it go")
	Wagons.bring(b)
	assert_false(Wagons.standing(b))

func test_it_points_at_most_of_us() -> void:
	var b := _battle()
	b.turn = 2
	Wagons.bring(b)
	var here := Wagons.lane(b).filter(func(c: Cell) -> bool: return b.unit_at(c) and b.unit_at(c).side == "A").size()
	for n in b.map.neighbors(Wagons._gate(b)):
		if n.row <= 4: continue
		for dir: int in Wagons.DOWN: assert_gte(here, Wagons._run(b, n, dir).filter(func(c: Cell) -> bool: return b.unit_at(c) and b.unit_at(c).side == "A" and b.unit_at(c).cls != "siege").size())

func test_men_on_their_feet_stop_it_and_shields_let_it_over() -> void:
	var b := _out()
	var lane := Wagons.lane(b)
	assert_gte(lane.size(), 4)
	var men := _men(b)
	b.place_unit(men[0], lane[1])
	b.place_unit(men[1], lane[2])
	b.place_unit(men[2], lane[3])
	men[0].acted = false
	assert_true(Wagons.lock(b, men[0]))
	assert_true(men[0].wall and men[0].acted)
	var f := Wagons.forecast(b)
	assert_eq(f.map(func(x: Dictionary) -> int: return x.id), [men[0].id, men[1].id], "over the first, stopped by the second")
	assert_eq(int(f[0].dmg), roundi(men[0].maxhp * 0.05))
	assert_eq(int(f[1].dmg), roundi(men[1].maxhp * 0.35))
	var hp := men.map(func(u: Unit) -> float: return u.hp)
	Wagons.roll(b)
	assert_eq(men[0].hp, hp[0] - f[0].dmg)
	assert_eq(men[1].hp, hp[1] - f[1].dmg)
	assert_eq(men[2].hp, hp[2], "it never got to them")
	assert_false(Wagons.standing(b))

func test_step_aside_and_it_finds_the_engine() -> void:
	var b := _out()
	var lane := Wagons.lane(b)
	var e: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return u.cls == "siege")[0]
	b.place_unit(e, lane[-1])
	var man := _men(b)[0]
	b.place_unit(man, lane[1])
	assert_eq(int(Wagons.forecast(b)[-1].id), man.id)
	b.place_unit(man, _aside(b, man))
	assert_eq(int(Wagons.forecast(b)[-1].id), e.id)

func test_his_own_men_get_out_of_the_way() -> void:
	var b := _out()
	var o := b.side_units("B")[1]
	b.place_unit(o, Wagons.lane(b)[1])
	assert_eq(Wagons.forecast(b), [])
	var hp := o.hp
	Wagons.roll(b)
	assert_eq(o.hp, hp)

func test_the_display_says_so_and_it_does_what_it_said() -> void:
	var b := _out()
	var man := _men(b)[0]
	b.place_unit(man, Wagons.lane(b)[2])
	var red := b.danger_hexes()
	for c in Wagons.lane(b): assert_true(red.has(c.i))
	b.compute_intent()
	assert_gte(int(b.intent.hits.get(man.id, 0)), int(Wagons.forecast(b)[0].dmg))
	assert_ne(b.scenario.cell_note(Wagons.lane(b)[1]), "")
	assert_false(b.move_range(man).has(int(Wagons.of(b).i)), "nobody walks onto the wagon")
	var f := Wagons.forecast(b)
	b.hold_rest()
	b.events.clear()
	b.end_player_turn()
	var hit := b.events.filter(func(e: Dictionary) -> bool: return e.e == "hurt" and e.get("why", "") == "wagon")
	assert_eq(hit.map(func(e: Dictionary) -> int: return e.dmg), f.map(func(x: Dictionary) -> int: return x.dmg))

func test_only_foot_that_stand_still_in_its_way() -> void:
	var b := _out()
	var man := _men(b)[0]
	assert_ne(Wagons.why_not(b, man), "", "they aren't in its way")
	b.place_unit(man, Wagons.lane(b)[2])
	assert_eq(Wagons.why_not(b, man), "")
	man.moved_now = true
	assert_ne(Wagons.why_not(b, man), "")
	var bow: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in ["missile", "skirm"])[0]
	b.place_unit(bow, Wagons.lane(b)[3])
	assert_ne(Wagons.why_not(b, bow), "")

func test_men_on_standing_orders_dont_stop_in_front_of_it() -> void:
	var b := _out()
	var man := _men(b)[0]
	man.order = "advance"
	b.place_unit(man, Wagons.lane(b)[-1])
	b.end_player_turn()
	assert_false(b.events.any(func(e: Dictionary) -> bool: return e.e == "hurt" and e.get("why", "") == "wagon" and int(e.id) == man.id))

func test_a_save_with_the_wagon_out() -> void:
	var b := _out()
	b.place_unit(_men(b)[0], Wagons.lane(b)[2])
	var d := _again(b)
	assert_eq(d.scenario.state.piece, b.scenario.state.piece)
	assert_eq(d.world_hash(), b.world_hash())
	assert_eq(Wagons.forecast(d), Wagons.forecast(b))
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	o.scenario_state.erase("piece")
	var old := Battle.from_dict(o)
	assert_false(Wagons.standing(old))
	old.auto = true
	old.end_player_turn()
	assert_eq(T.invariants(old), [])

func test_the_bot_keeps_most_of_us_out_of_its_way() -> void:
	var rolled := 0
	var caught := 0
	for s in 8:
		var b := _battle(400 + s)
		var bot := Bot.new(b)
		while not b.over and b.turn < 8:
			bot.turn()
			if not b.over: b.end_player_turn()
			for e in b.take_events():
				if e.e == "wagon" and e.what == "rolls":
					rolled += 1
					if e.hits.any(func(x: Dictionary) -> bool: return not x.over): caught += 1
			assert_eq(T.invariants(b), [])
	assert_gt(rolled, 4)
	assert_lt(caught, rolled)
