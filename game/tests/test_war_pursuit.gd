extends GutTest
## The free turn after an army breaks in War (WarPursuit): when it is asked for, what each of the three gives and costs,
## who may go and what an order costs him, his pursuit of ours, and that the war goes on round all of it.

const G := preload("res://tests/field_ground.gd")

## our five and a general against his five and a general, and his army has just broken on our turn, some way off
func _broken(side := "B", foe := "car", our_general := true) -> Battle:
	var b := G.war(foe)
	G.lines(b, 5, 5)
	if our_general: G.put(b, "A", 0, 3, "hero", {"hero": true, "name": "Menon"})
	G.put(b, "B", 0, -2, "hoplite", {"boss": War.FAC[foe].boss})
	b.cp = 5
	_break(b, side)
	return b

func _break(b: Battle, side: String) -> void:
	if G.fields(b).is_empty(): Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2]); b.newly = {}
	G.fields(b)[-1][side].ledger = 200.0
	b.check_end()

func _men(b: Battle, side: String) -> Array[Unit]: return b.side_units(side).filter(func(u: Unit) -> bool: return Army.counts(u))
func _gold(b: Battle, side := "A") -> int: return (b.scenario as War).gold(side)
## round one of the runners, so that it can be reached whatever way it ran
func _beside(b: Battle, u: Unit, t: Unit) -> void: G.beside(b, u, b.hex_of(t))

# ------------------------------------------------------------------ the choice

func test_it_is_asked_at_once_on_our_turn() -> void:
	var b := _broken()
	assert_true(WarPursuit.asking(b))
	assert_false(WarPursuit.running(b))
	assert_true(G.has(b, "chase", "ask"))
	assert_eq(b.phase, "player")
	assert_false(b.over)
	for u in b.side_units("A"): assert_false(b.can_order(u), "nobody goes until it's settled where")
	assert_eq(WarPursuit.choices(b).map(func(x: Dictionary) -> String: return x.k), ["ride", "baggage", "go"])
	assert_false(WarPursuit.choose(b, "camp"))

func test_an_order_that_breaks_them_asks() -> void:
	var b := G.war()
	var x := G.lines(b, 4, 4)
	b.start_turn("A")
	b.cp = 5
	Fields.opened(b, x[0][1], x[1][1]); b.newly = {}
	G.fields(b)[0].B.ledger = 99.5
	x[1][1].facing = HexMap.dir_to(b.hex_of(x[0][1]), b.hex_of(x[1][1]))       # his back is turned
	assert_true(Army.toll(b, x[0][1], x[1][1], b.forecast(x[0][1], x[1][1])).breaks)
	b.order_attack(x[0][1], x[1][1], b.hex_of(x[0][1]))
	assert_true(WarPursuit.asking(b))

func test_when_he_breaks_on_his_own_turn_we_choose_as_ours_begins() -> void:
	var b := G.war()
	G.lines(b, 5, 5)
	b.phase = "enemy"; b.turn_side = "B"
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2]); b.newly = {}
	G.fields(b)[0].B.ledger = 200.0
	b.check_end()
	assert_eq(G.fields(b)[0].broke, "B")
	assert_eq(b.fleeing.size(), 1, "they run one at a time on his turn")
	assert_false(WarPursuit.asking(b))
	Fields.run_off(b)
	assert_eq(b.fleeing, [])
	b.turn += 1
	b.start_turn("A")
	assert_true(WarPursuit.asking(b))
	var here := WarPursuit.wagon(b)
	assert_not_null(here)
	assert_null(b.unit_at(here), "nobody of theirs is left by the wagons")

func test_a_break_at_the_end_of_our_turn_is_ours_before_he_moves() -> void:
	var b := G.war()
	b.auto = false
	G.lines(b, 5, 5)
	b.start_turn("A")
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2]); b.newly = {}
	G.fields(b)[0].B.ledger = 98.0
	for u in b.side_units("A"): u.acted = true
	var t := b.turn
	b.end_player_turn()
	assert_true(WarPursuit.asking(b))
	assert_eq(b.turn, t)
	b.end_player_turn()
	assert_false(WarPursuit.asking(b), "End turn lets them go")
	assert_eq(b.turn, t + 1)

func test_a_bot_is_never_asked_and_never_stalls() -> void:
	var b := G.war()
	b.auto = true
	G.lines(b, 5, 5)
	b.start_turn("A")
	_break(b, "B")
	assert_false(WarPursuit.asking(b))
	assert_eq(b.scenario.state.chase, {})
	assert_eq(G.fields(b).size(), 0)
	assert_true(G.has(b, "chase", "end"))
	var t := b.turn
	b.end_player_turn()
	assert_eq(b.turn, t + 1)

# ------------------------------------------------------------------ riding

func test_ride_them_down() -> void:
	var b := _broken()
	var ours := _men(b, "A")
	var theirs := WarPursuit.prey(b)
	var stranger := G.far(b, "A")
	_beside(b, ours[0], theirs[1])
	_beside(b, ours[1], theirs[1])
	assert_true(WarPursuit.choose(b, "ride"))
	assert_true(WarPursuit.running(b))
	for u in ours: assert_true(WarPursuit.is_free(b, u)); assert_eq(b.cost(u), 0); assert_true(b.can_order(u))
	assert_false(WarPursuit.is_free(b, stranger))
	assert_gt(b.cost(stranger), 0)
	b.cp = 0
	var fc := b.forecast(ours[0], theirs[1])
	assert_eq(fc.kill_p, 1.0)
	assert_true(b.order_attack(ours[0], theirs[1], b.hex_of(ours[0])))
	assert_false(theirs[1].alive())
	assert_eq(ours[0].mor, minf(ours[0].mor, 80.0))
	assert_true(ours[0].acted)
	assert_false(b.can_order(ours[0]), "one go each")
	assert_false(b.scenario.state.broken.has(theirs[1].id))
	assert_eq(int(b.scenario.state.chase.caught), 1)
	assert_true(WarPursuit.running(b), "there are more of them")
	WarPursuit.done(b)
	assert_eq(b.scenario.state.chase, {})
	assert_eq(G.fields(b).size(), 0)
	assert_true(theirs[0].routed, "the rest go home")
	assert_true(b.can_order(ours[1]), "who hadn't stirred may still have his ordinary turn")
	assert_gt(b.cost(ours[1]), 0)

func test_only_those_who_were_there_catch_anybody() -> void:
	var b := _broken()
	var stranger := G.far(b, "A")
	var t := WarPursuit.prey(b)[0]
	_beside(b, stranger, t)
	WarPursuit.choose(b, "ride")
	assert_false(WarPursuit.catches(b, stranger, t))
	assert_lt(b.forecast(stranger, t).kill_p, 1.0)

func test_horse_and_light_foot_go_farther_and_lose_it_after() -> void:
	var b := G.war()
	G.lines(b, 5, 5)
	var horse := G.put(b, "A", 0, 2, "prodromoi")
	_break(b, "B")
	var was := b.move_range(horse).size()
	WarPursuit.choose(b, "ride")
	assert_eq(horse.mv_buff, WarPursuit.FAR)
	assert_gt(b.move_range(horse).size(), was)
	assert_eq(_men(b, "A")[0].mv_buff, 0)
	WarPursuit.done(b)
	assert_eq(horse.mv_buff, 0)

func test_whoever_had_his_turn_before_has_had_it() -> void:
	var b := G.war()
	var x := G.lines(b, 5, 5)
	x[0][0].acted = true
	_break(b, "B")
	_beside(b, x[0][2], x[1][2])
	WarPursuit.choose(b, "ride")
	assert_true(b.can_order(x[0][0]), "a free turn is a free turn")
	WarPursuit.done(b)
	assert_false(b.can_order(x[0][0]))
	assert_true(b.can_order(x[0][1]))

func test_his_general_is_taken_if_he_is_struck() -> void:
	var b := _broken()
	var g := Army.general(b, "B")
	assert_true(g.routed)
	_beside(b, _men(b, "A")[0], g)
	WarPursuit.choose(b, "ride")
	b.order_attack(_men(b, "A")[0], g, b.hex_of(_men(b, "A")[0]))
	assert_null(Army.general(b, "B"))
	assert_eq(int(b.scenario.state.generalDown.B), -1)
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "general" and e.fate == "taken"))
	assert_false(b.over)
	b.turn += 6
	Fields.turn(b, "B")
	assert_null(Army.general(b, "B"))

func test_it_is_over_when_nobody_is_left_to_catch() -> void:
	var b := _broken()
	var run := WarPursuit.prey(b)
	for t in run.slice(1): t.hp = 0; b.remove_unit(t)
	_beside(b, _men(b, "A")[0], run[0])
	WarPursuit.choose(b, "ride")
	b.order_attack(_men(b, "A")[0], run[0], b.hex_of(_men(b, "A")[0]))
	assert_eq(b.scenario.state.chase, {})
	assert_eq(b.phase, "player")

func test_a_march_in_the_pursuit_can_be_taken_back() -> void:
	var b := _broken()
	var u := _men(b, "A")[0]
	_beside(b, u, WarPursuit.prey(b)[0])
	assert_true(WarPursuit.choose(b, "ride"))
	var from := b.hex_of(u)
	var rg := b.move_range(u)
	var to: Cell = null
	for i: int in rg: if rg[i].h != from: to = rg[i].h
	var cp := b.cp
	assert_true(b.order_move(u, to))
	assert_eq(b.cp, cp)
	b.order_undo(u, from)
	assert_eq(b.cp, cp)
	assert_eq(b.hex_of(u), from)
	assert_true(b.can_order(u))

# ------------------------------------------------------------------ the baggage, and letting them go

func test_take_the_baggage() -> void:
	var b := _broken()
	var c := WarPursuit.wagon(b)
	var u := _men(b, "A")[2]
	G.beside(b, u, c)
	assert_true(WarPursuit.near(b).has(u))
	assert_true(WarPursuit.choose(b, "baggage"))
	var had := _gold(b)
	var t := WarPursuit.prey(b)[0]
	assert_lt(b.forecast(u, t).kill_p if HexMap.dist(u, t) == 1 else 0.0, 1.0, "nobody is ridden down")
	assert_false(b.order_move(u, c), "that can't be taken back")
	assert_eq(_gold(b), had + WarPursuit.BAGGAGE)
	assert_ne(b.scenario.state.officer, "")
	b.finish_unit(u)
	assert_eq(b.scenario.state.chase, {}, "and that's the end of it")
	assert_eq(WarPursuit.wagon(b), null)
	assert_true(t.alive())

func test_let_them_go() -> void:
	var b := _broken()
	var w := b.scenario as War
	var free: Array = w.towns_of("N")
	free[0].fav.A = 90
	var was := int(free[1].fav.get("A", 0))
	var had := _gold(b)
	for u in _men(b, "A"): u.acted = false
	assert_true(WarPursuit.choose(b, "go"))
	assert_eq(_gold(b), had + WarPursuit.LET_GO)
	assert_eq(free[0].side, "A", "a town that was nearly ours comes over")
	assert_eq(int(free[1].fav.A), was + WarPursuit.GOODWILL)
	assert_eq(b.scenario.state.chase, {})
	assert_true(b.can_order(_men(b, "A")[0]), "they have their ordinary turn")

func test_the_choices_say_what_is_closed() -> void:
	var b := _broken()
	for u in b.side_units("A"): b.occ.erase(b.hex_of(u).i); b.units.erase(u)
	G.far(b, "A")
	var o := {}
	for x: Dictionary in WarPursuit.choices(b): o[x.k] = x
	assert_false(o.ride.ok)
	assert_false(o.baggage.ok)
	assert_ne(o.baggage.why, "")
	assert_true(o.go.ok)
	for x: Dictionary in WarPursuit.choices(b): assert_false("—" in x.d or ";" in x.d)

func test_two_armies_that_break_are_two_pursuits() -> void:
	var b := G.war()
	G.lines(b, 3, 3, "hoplite", "hoplite", -5)
	var y := G.lines(b, 3, 3, "hoplite", "hoplite", 5)
	Fields.opened(b, b.side_units("A")[0], b.side_units("B")[0])
	Fields.opened(b, y[0][2], y[1][2]); b.newly = {}
	assert_eq(G.fields(b).size(), 2)
	for f: Dictionary in G.fields(b): f.B.ledger = 200.0
	b.check_end()
	assert_true(WarPursuit.asking(b))
	assert_eq(int(b.scenario.state.chase.field), 1)
	WarPursuit.choose(b, "go")
	b.check_end()
	assert_true(WarPursuit.asking(b))
	assert_eq(int(b.scenario.state.chase.field), 2)
	b.end_player_turn()
	assert_eq(b.scenario.state.chase, {})
	assert_eq(G.fields(b).size(), 0)

# ------------------------------------------------------------------ his pursuit of ours

func test_when_ours_break_he_chooses_by_character() -> void:
	for x: Array in [["rom", "ride"], ["car", "baggage"], ["syr", "baggage"]]:
		var b := _broken("A", x[0])
		assert_false(WarPursuit.asking(b), "we don't choose for him")
		b.take_events()
		var had := _gold(b)
		var n := b.side_units("A").size()
		# he is close behind them, and close to our wagons
		var his := _men(b, "B")
		_beside(b, his[0], b.side_units("A")[0])
		G.beside(b, his[1], b.map.cells[int(G.fields(b)[0].at)])
		b.phase = "enemy"; b.turn_side = "B"
		WarPursuit.his(b)
		assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "chase" and e.what == "start" and e.k == x[1] and e.side == "B"), "%s goes for the %s" % x)
		assert_eq(b.scenario.state.chase, {})
		assert_eq(G.fields(b).size(), 0)
		if x[1] == "ride": assert_lt(b.side_units("A").size(), n); assert_eq(_gold(b), had)
		else:
			assert_eq(b.side_units("A").size(), n)
			assert_eq(_gold(b), had - WarPursuit.BAGGAGE)
			assert_eq(int(b.scenario.state.looted), b.turn)
		assert_eq(T.invariants(b), [])

func test_our_general_can_be_taken() -> void:
	var b := _broken("A", "rom")
	var h := b.hero_of("A")
	for u in _men(b, "A"): b.occ.erase(b.hex_of(u).i); b.units.erase(u)
	_beside(b, _men(b, "B")[0], h)
	b.phase = "enemy"; b.turn_side = "B"
	WarPursuit.his(b)
	assert_null(b.hero_of("A"))
	assert_eq(int(b.scenario.state.generalDown.A), -1)
	b.phase = "player"; b.turn_side = "A"
	G.far(b, "A")
	assert_false(b.check_end(), "and the war goes on without him")

func test_he_goes_after_ours_at_the_end_of_his_turn() -> void:
	var b := G.war("rom")
	G.lines(b, 5, 5)
	(b.scenario as War).bld((b.scenario as War).cap_town("A")).walls = 9
	b.start_turn("A")
	_break(b, "A")
	for u in b.side_units("A"): u.acted = true
	var n := b.side_units("A").size()
	b.end_player_turn()
	assert_eq(b.phase, "player")
	assert_true(G.has(b, "chase", "end"))
	assert_eq(G.fields(b).size(), 0)
	gut.p("%d of %d got away" % [b.side_units("A").size(), n])
	assert_eq(T.invariants(b), [])

func test_his_pursuit_takes_a_breath_between_companies() -> void:
	var b := _broken("A", "rom")
	for i in 3: _beside(b, _men(b, "B")[i], _men(b, "A")[i])
	b.phase = "enemy"; b.turn_side = "B"
	var n := [0]
	b.breathe = func() -> void: n[0] += 1
	await WarPursuit.his(b)
	assert_gt(n[0], 6)

# ------------------------------------------------------------------ saves

func test_saves_in_the_middle_of_it() -> void:
	var b := _broken()
	_beside(b, _men(b, "A")[0], WarPursuit.prey(b)[0])
	_beside(b, _men(b, "A")[1], WarPursuit.prey(b)[1])
	var c := G.again(b)
	assert_true(WarPursuit.asking(c))
	assert_eq(c.world_hash(), b.world_hash())
	assert_eq(JSON.stringify(WarPursuit.choices(c)), JSON.stringify(WarPursuit.choices(b)))
	assert_eq(WarPursuit.wagon(c).i, WarPursuit.wagon(b).i)
	WarPursuit.choose(c, "ride")
	var u := c.unit_by_id(_men(b, "A")[0].id)
	var t := c.unit_by_id(WarPursuit.prey(b)[0].id)
	c.order_attack(u, t, c.hex_of(u))
	var d := G.again(c)
	assert_true(WarPursuit.running(d))
	assert_false(d.can_order(d.unit_by_id(u.id)))
	assert_true(d.can_order(d.unit_by_id(_men(b, "A")[1].id)))
	assert_eq(d.cost(d.unit_by_id(_men(b, "A")[1].id)), 0)
	assert_eq(int(d.scenario.state.chase.caught), 1)
	assert_eq(JSON.stringify(G.again(d).to_dict()), JSON.stringify(d.to_dict()))
	var t0 := d.turn
	d.end_player_turn()
	assert_eq(d.turn, t0 + 1)
	assert_eq(d.scenario.state.chase, {})
	assert_eq(T.invariants(d), [])

# ------------------------------------------------------------------ and the screen can be shown all of it

func test_the_screen_takes_every_event_of_it() -> void:
	for side: String in ["B", "A"]:
		var b := G.war("rom")
		G.lines(b, 5, 5)
		G.put(b, side, 0, 3 if side == "A" else -2, "hoplite" if side == "B" else "hero", {"boss": "postumius"} if side == "B" else {"hero": true, "name": "Menon"})
		b.take_events()
		FieldPrompts.enabled = false
		var v := BattleView.new()
		add_child_autofree(v)
		v.setup(b, b.scenario.camp)
		v.hud.auto = true
		v.spd = 60.0
		b.auto = false
		_blow(b)
		_break(b, side)
		var evs := b.take_events()
		assert_true(evs.any(func(e: Dictionary) -> bool: return e.e == "break"))
		await v.play(evs)
		if side == "B":
			_beside(b, _men(b, "A")[0], Army.general(b, "B"))
			WarPursuit.choose(b, "ride")
			b.order_attack(_men(b, "A")[0], Army.general(b, "B"), b.hex_of(_men(b, "A")[0]))
			WarPursuit.done(b)
		else:
			b.phase = "enemy"; b.turn_side = "B"
			WarPursuit.his(b)
		await v.play(b.take_events())
		assert_eq(b.scenario.state.chase, {})

func _blow(b: Battle) -> void:
	b.phase = "player"
	b._attack(b.side_units("A")[2], b.side_units("B")[2], {})
	b.newly = {}
