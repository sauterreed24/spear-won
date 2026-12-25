extends GutTest
## The bot that plays War for the tests and the probe: it plays by what a player can see, and never holds a war up.

func _war(pfac: String, foe: String, size := "m", seed_v := 11) -> Battle:
	var b := War.create(pfac, foe, size, 1.0, seed_v)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _turn(b: Battle, bot: WarBot) -> void:
	bot.turn()
	if not b.over: b.end_player_turn()

func _living(b: Battle) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(b.units.filter(func(u: Unit) -> bool: return u.alive()).map(func(u: Unit) -> Dictionary: return u.to_dict()))), "", true)

func _raise(b: Battle, kind: String, side: String, c: Cell, n: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for k in n:
		var h := T._free_cell_near(b, c)
		out.append(b.mk_unit(kind, side, h.q, h.r, {"fac": b.scenario.fac_of(side)}))
	return out

func test_it_plays_every_size_without_stalling_and_breaks_no_rule() -> void:
	for x: Array in [["mac", "car", "s"], ["rom", "syr", "m"], ["car", "mac", "l"]]:
		var b := War.create(x[0], x[1], x[2], 1.0, 31)
		var r := WarBot.new(b).play(8)
		assert_false(r.stall, str(x))
		assert_eq(T.invariants(b), [])
		assert_gt(r.towns, 0)

func test_it_takes_towns() -> void:
	var b := _war("mac", "syr")
	var w := b.scenario as War
	var had := w.held("A")
	WarBot.new(b).play(10)
	assert_gte(w.held("A"), had + 2)

func test_its_army_goes_as_one_body() -> void:
	var b := _war("mac", "rom")
	var w := b.scenario as War
	var bot := WarBot.new(b)
	for i in 5: _turn(b, bot)
	var L := Scheme.packs(w, "A")
	assert_gte(L[0].size(), WarBot.BODY, "after five turns most of it is still together")

func test_it_looks_before_it_names() -> void:
	var named := 0
	for seed_v in [3, 4, 5]:
		var b := _war("mac", "car", "m", seed_v)
		var S: Dictionary = b.scenario.state.scheme
		var bot := WarBot.new(b)
		for i in 9:
			if b.over: break
			_turn(b, bot)
			for e in b.events:
				if e.e == "scheme" and e.what == "named":
					named += 1
					assert_true(S.seen, "it has seen what is in the square")
					assert_true(e.right, "so it's never wrong")
			b.events.clear()
	assert_gt(named, 0)

func test_told_to_ignore_his_schemes_it_does() -> void:
	var b := _war("mac", "car", "m", 3)
	var bot := WarBot.new(b)
	bot.reads = false
	for i in 9:
		if b.over: break
		_turn(b, bot)
		assert_eq(b.scenario.state.scheme.called, "")
	assert_eq(bot.answers, {})

func test_whoever_is_besieging_a_town_sits_on_it() -> void:
	var b := _war("mac", "car")
	var w := b.scenario as War
	var t: Dictionary = w.towns_of("N")[0]
	var c := w.cell(t)
	if b.unit_at(c): b.remove_unit(b.unit_at(c))
	w.bld(t).walls = 2
	t.siege = {"side": "A", "left": 3}
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	b.place_unit(u, c)
	WarBot.new(b).turn()
	assert_eq(b.hex_of(u), c)

func test_it_puts_somebody_in_the_capital_when_he_is_near_it() -> void:
	var b := _war("car", "rom")
	var w := b.scenario as War
	var cap := w.cap_cell("A")
	if b.unit_at(cap): b.place_unit(b.unit_at(cap), T._free_cell_near(b, w.cell(w.towns_of("N")[0])))
	_raise(b, "hastati", "B", cap, 1)
	var his: Unit = b.side_units("B").back()
	var spot: Cell = b.map.within(cap, WarBot.NEAR_HOME).filter(func(h: Cell) -> bool: return HexMap.dist(h, cap) == WarBot.NEAR_HOME - 1 and h.cost() < 99 and b.unit_at(h) == null)[0]
	b.place_unit(his, spot)
	WarBot.new(b)._campaign()
	assert_true(b.side_units("A").any(func(u: Unit) -> bool: return b.hex_of(u) == cap or (u.goal_q == cap.q and u.goal_r == cap.r)))

func test_the_terms_it_writes_are_ones_it_can_pay_for() -> void:
	var b := _war("mac", "car")
	var w := b.scenario as War
	var two: Array = w.towns_of("N").slice(0, 3)
	for t: Dictionary in two: t.side = "B"; t.of = "B"
	for his: int in [90, 60, 40, 5]:
		w.state.will.B = his
		var terms := WarBot.new(b)._terms()
		var spent := 0
		for i: int in terms.towns: spent += Peace.price(w, "A", "town", w.town_at(b.map.cells[i]))
		if terms.tribute: spent += Peace.price(w, "A", "tribute")
		assert_lte(spent, Peace.budget(w, "A"))

func test_it_plays_on_the_same_from_a_save() -> void:
	var b := _war("rom", "car")
	var bot := WarBot.new(b)
	for i in 4: _turn(b, bot)
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	z.auto = true
	var other := WarBot.new(z)
	for i in 3:
		_turn(b, bot); _turn(z, other)
		assert_eq(_living(z), _living(b), "turn %d" % b.turn)

## his men are out of the town they prepared in and ours have seen what was in the square
func _he_is_out(kind: String, stage: String) -> Array:
	var b := _war("mac", "car")
	var w := b.scenario as War
	var base: Dictionary = w.towns_of("N").filter(func(t: Dictionary) -> bool: return HexMap.dist(w.cell(t), w.cap_cell("A")) > 5)[0]
	var c := w.cell(base)
	for u: Unit in b.side_units("N").duplicate(): if HexMap.dist(u, c) <= 3: b.remove_unit(u)
	base.side = "B"
	w.bld(base).walls = 0
	var at: Cell = b.map.within(c, 7).filter(func(h: Cell) -> bool: return HexMap.dist(h, c) == 7 and h.cost() < 99 and not h.edge and b.unit_at(h) == null)[0]
	_raise(b, "companion", "A", at, WarBot.BODY + WarBot.RAID)
	b.turn = 6
	w.state.scheme.merge({"kind": kind, "stage": stage, "since": 6, "march": 6, "due": 11, "base": c.i, "targets": [w.cap_cell("A").i], "seen": true, "called": "right"}, true)
	return [b, c]

func test_it_sends_some_round_to_rob_the_town_he_left() -> void:
	var x := _he_is_out("cut", "march")
	var b: Battle = x[0]
	var bot := WarBot.new(b)
	bot._campaign()
	assert_true(bot.answers.has("raid") or bot.answers.has("rob"), str(bot.answers))
	# either the army itself is on its way there, or a party is
	var sent := b.side_units("A").filter(func(u: Unit) -> bool: return u.goal_q != -9999 and HexMap.dist(b.map.hex_at(u.goal_q, u.goal_r), x[1]) < HexMap.dist(u, x[1])).size()
	assert_true(sent >= WarBot.RAID_LEAST or HexMap.dist(bot.lead, x[1]) < 7)

func test_it_stops_nowhere_near_an_open_gate() -> void:
	var x := _he_is_out("bleed", "prepare")
	var b: Battle = x[0]
	var bot := WarBot.new(b)
	# (his army is behind it. A gate with nobody behind it is only a town)
	_raise(b, "libyan", "B", b.map.within(x[1], 3).filter(func(h: Cell) -> bool: return HexMap.dist(h, x[1]) == 3 and h.cost() < 99 and not h.edge and b.unit_at(h) == null)[0], 14)
	bot.turn()
	assert_true(bot.off.has((x[1] as Cell).i))
	for u in b.side_units("A"): assert_gt(HexMap.dist(u, x[1]), Scheme.BITES, "%s stopped by the bait" % u.name)

func test_it_springs_a_trap_that_is_too_weak_for_it() -> void:
	var x := _he_is_out("bleed", "prepare")
	var b: Battle = x[0]
	var bot := WarBot.new(b)
	bot._campaign()
	assert_true(bot.answers.has("spring"), str(bot.answers))
	assert_false(bot.off.has((x[1] as Cell).i))
