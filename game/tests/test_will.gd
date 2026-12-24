extends GutTest
## The will of the two powers in War (rules/will.gd): what takes it and gives it, the second wind, weariness, the court that
## moves, generals carried off or taken, and the war ending at 0.

func _war(pfac := "car", foe := "rom", seed_value := 21, size := "m") -> War:
	var b := War.create(pfac, foe, size, 1.0, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario as War

func _kill(b: Battle, u: Unit) -> void:
	u.hp = 0
	b.remove_unit(u)

func _again(w: War) -> War: return Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict()))).scenario as War

func _give(w: War, side: String, n: int) -> Array:
	var out: Array = w.towns_of("N").slice(0, n)
	for t: Dictionary in out: w.join_town(t, side)
	return out

func _coast(w: War, side: String) -> Dictionary:
	var t: Dictionary = w.towns_of("N").filter(func(x: Dictionary) -> bool: return w.is_coast(w.cell(x)))[0]
	w.join_town(t, side)
	return t

## a turn begins for a side with nothing in it but the will
func _turn(w: War, side: String, n := -1) -> void:
	if n > 0: w.battle.turn = n
	Will.turn(w, side)

func test_will_goes_up_and_down_and_says_so() -> void:
	var w := _war()
	Will.add(w, "A", 20, "taken")
	assert_eq(w.state.will, {"A": 100, "B": 100}, "never above 100")
	assert_eq(w.battle.events, [], "and nothing said when nothing changed")
	Will.add(w, "B", Will.BROKEN, "broken")
	assert_eq(w.state.will, {"A": 100, "B": 85})
	var e: Dictionary = w.battle.events[0]
	assert_eq([e.e, e.A, e.B, e.was, e.side, e.why], ["will", 100, 85, {"A": 100, "B": 100}, "B", "broken"])
	assert_eq(Will.words(e.why), "Army broken")
	Will.add(w, "B", -300, "lost")
	assert_eq(w.state.will.B, 0, "never under 0")
	assert_eq(_again(w).state.will, w.state.will)

func test_a_fallen_town_costs_him_and_pays_you() -> void:
	var w := _war()
	var b := w.battle
	var t: Dictionary = _give(w, "B", 1)[0]
	assert_eq(w.state.will, {"A": 100, "B": 100}, "a treaty costs nobody anything")
	Will.add(w, "A", -20, "lost")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	var o := b.unit_at(w.cell(t))
	if o: _kill(b, o)
	w._capture(u, t, "B", false)
	assert_eq(w.state.will, {"A": 83, "B": 95})
	assert_eq(t.of, "B", "it's his by right until he signs it away")
	var free: Dictionary = w.towns_of("N")[0]
	w._capture(u, free, "N", false)
	assert_eq(w.state.will, {"A": 86, "B": 95})
	assert_eq(free.of, "A")
	w._revolt(free, "x", "y")
	assert_eq(free.of, "N")

func test_a_fallen_capital_costs_thirty_and_the_court_moves() -> void:
	var w := _war()
	var b := w.battle
	_give(w, "B", 2)
	var cap := w.cap_town("B")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	w._capture(u, cap, "B", true)
	assert_eq(w.state.will.B, 70)
	assert_true(w.state.took)
	assert_false(cap.cap)
	assert_ne(w.cap_town("B"), cap)
	assert_eq(w.cap_town("B").side, "B")
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "court" and e.side == "B"))
	assert_eq(w.check(), "", "and the war goes on")
	b.auto = true
	b.end_player_turn(); b.events.clear()
	assert_false(b.over)
	assert_eq(T.invariants(b), [])

func test_three_quarters_of_the_towns_cost_will_each_turn() -> void:
	var w := _war()
	var n := w.need() - w.held("A")
	_give(w, "A", n - 1)
	_turn(w, "B")
	assert_eq(w.state.will.B, 100)
	_give(w, "A", 1)
	_turn(w, "A")
	assert_eq(w.state.will, {"A": 100, "B": 100}, "only at the start of the turn of the side it's held against")
	_turn(w, "B")
	assert_eq(w.state.will, {"A": 100, "B": 92})

# ------------------------------------------------------------------ weariness

func test_every_war_is_over_by_turn_35() -> void:
	var w := _war()
	_turn(w, "A", 21)
	assert_eq(w.state.will.A, 100)
	var at := []
	for n in range(22, 36):
		_turn(w, "A", n); _turn(w, "B")
		at.append(w.state.will.A)
		assert_eq(w.state.will.A, w.state.will.B)
	assert_eq(at.slice(0, 4), [99, 97, 94, 90])
	assert_eq(at[-1], 0)
	assert_gt(at[-2], 0)
	assert_ne(w.check(), "")

func test_nothing_gives_will_back_once_the_men_are_weary() -> void:
	var w := _war()
	Will.add(w, "A", -40, "lost")
	w.battle.turn = 22
	Will.add(w, "A", 3, "taken")
	assert_eq(w.state.will.A, 60)

func test_both_gone_together_goes_to_whoever_holds_more() -> void:
	for x: Array in [["A", "win"], ["B", "lose"]]:
		var w := _war()
		_give(w, x[0], 2)
		w.state.will = {"A": 0, "B": 0}
		assert_eq(w.check(), x[1], "more towns")
	var w := _war()
	w.state.will = {"A": 0, "B": 0}
	assert_eq(w.held("A"), w.held("B"))
	_kill(w.battle, w.battle.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)[0])
	assert_eq(w.check(), "lose", "then more companies")

# ------------------------------------------------------------------ the second wind

func test_the_second_wind_shows_a_turn_ahead_and_lands_at_the_capital() -> void:
	for foe: String in War.POWERS:
		var w := _war("car" if foe != "car" else "rom", foe)
		var b := w.battle
		Will.add(w, "B", -50, "lost")
		assert_false(w.state.wind.B.used, "under 50 and not at it")
		Will.add(w, "B", -1, "lost")
		assert_true(w.state.wind.B.used)
		assert_false(Will.sails(w, "B"), "nobody sees them yet")
		_turn(w, "B", 7)
		assert_eq(w.state.wind.B, {"used": true, "turn": 8, "port": int(w.state.capB)})
		var e: Dictionary = b.events.filter(func(x: Dictionary) -> bool: return x.e == "sails")[0]
		assert_eq([e.i, e.what, e.side], [int(w.state.capB), "wind", "B"])
		assert_string_contains(w.objective(), w.cap_town("B").name)
		w = _again(w); b = w.battle
		var n := b.side_units("B").size()
		var g := w.gold("B")
		_turn(w, "B", 8)
		assert_eq(b.side_units("B").size(), n + 3)
		assert_eq(w.gold("B"), g + 100)
		var kinds: Array = b.side_units("B").slice(-3).map(func(u: Unit) -> String: return u.t)
		assert_eq(kinds, Will.WIND[foe])
		for u: Unit in b.side_units("B").slice(-3): assert_lte(HexMap.dist(u, w.cap_cell("B")), 3)
		assert_eq(T.invariants(b), [])
		_turn(w, "B", 9)
		Will.add(w, "B", 30, "taken"); Will.add(w, "B", -30, "lost")
		_turn(w, "B", 10); _turn(w, "B", 11)
		assert_eq(b.side_units("B").size(), n + 3, "once a war")

func _stand_by(w: War, t: Dictionary, k := 0) -> void:
	T.put_beside(w.battle, w.battle.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[k], w.cell(t))

func test_the_second_wind_goes_round_a_shut_port_and_turns_back_from_the_last() -> void:
	var w := _war("car", "rom")
	var b := w.battle
	var other := _coast(w, "B")
	Will.add(w, "B", -51, "lost")
	_turn(w, "B", 7)
	_stand_by(w, w.cap_town("B"))
	var w2 := _again(w)
	_turn(w, "B", 8)
	for u: Unit in b.side_units("B").slice(-3): assert_lte(HexMap.dist(u, w.cell(other)), 3, "they put in at the next one")
	# the same again with both of them shut
	_stand_by(w2, w2.town_at(w2.battle.map.cells[int(other.i)]), 1)
	var n := w2.battle.side_units("B").size()
	var g := w2.gold("B")
	_turn(w2, "B", 8)
	assert_eq([w2.battle.side_units("B").size(), w2.gold("B")], [n, g], "lost, and the silver with them")
	assert_false(Will.sails(w2, "B"))
	# seeing the first port shut from the start, they make for the other
	var w3 := _war("car", "rom")
	other = _coast(w3, "B")
	_stand_by(w3, w3.cap_town("B"))
	Will.add(w3, "B", -51, "lost")
	_turn(w3, "B", 7)
	assert_eq(w3.state.wind.B.port, int(other.i))

func test_it_works_for_you_too() -> void:
	var w := _war("syr", "car")
	w.state.will.A = 52
	Will.add(w, "A", -5, "lost")
	var n := w.battle.side_units("A").size()
	_turn(w, "A", 5); _turn(w, "A", 6)
	assert_eq(w.battle.side_units("A").size(), n + 3)

# ------------------------------------------------------------------ the generals

func test_a_general_carried_off_is_back_in_three_turns_on_either_side() -> void:
	for side: String in ["A", "B"]:
		var w := _war("car", "rom", 23)
		var b := w.battle
		var g: Unit = b.side_units(side).filter(func(u: Unit) -> bool: return u.hero or u.boss != "")[0]
		g.hp = 0
		b.die(g, null)
		assert_eq(w.state.generalDown[side], 3)
		assert_eq(w.state.will[side], 90)
		var here := func() -> bool: return b.side_units(side).any(func(u: Unit) -> bool: return u.hero or u.boss != "")
		var gone := 0
		for i in 5:
			b.end_player_turn(); b.events.clear()
			if not here.call(): gone += 1
		assert_true(here.call(), "back")
		assert_between(gone, 2, 3)
		assert_eq(w.state.generalDown[side], 0)
		assert_eq(T.invariants(b), [])

func test_a_general_caught_in_a_rout_is_out_of_the_war() -> void:
	var w := _war("car", "rom", 23)
	var b := w.battle
	w.state.chase = {"field": 1, "side": "A", "stage": "run", "k": "ride", "caught": 0, "struck": [], "got": false}
	var g: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss != "")[0]
	g.hp = 0
	b.die(g, null)
	w.state.chase = {}
	assert_eq([w.state.generalDown.B, w.state.will.B], [-1, 90])
	for i in 5: w._general_back("B")
	assert_eq(w.state.generalDown.B, -1)
	assert_eq(Peace.price(w, "A", "oath"), Peace.OATH_HELD)

# ------------------------------------------------------------------ the end

func test_at_zero_the_war_is_over_and_the_winner_writes() -> void:
	var w := _war()
	Will.add(w, "B", -100, "broken")
	assert_eq(w.check(), "win")
	assert_true(w.battle.check_end())
	assert_true(w.battle.over and w.battle.won)
	assert_eq([w.state.why, Peace.budget(w, "A")], ["signed", 100])
	Will.add(w, "A", -100, "broken")
	assert_eq(w.state.will.A, 100, "nothing after the end counts")
	assert_eq(w.check(), "win")
	assert_ne(w.win_text(), "")
	w = _war()
	Will.add(w, "A", -100, "broken")
	assert_true(w.battle.check_end())
	assert_false(w.battle.won)
	assert_ne(w.battle.end_text, "")

func test_a_whole_war_never_outlasts_the_men() -> void:
	var b := War.create("rom", "syr", "s", 1.0, 5)
	b.auto = true
	b.start()
	while not b.over and b.turn < 40: b.end_player_turn(); b.events.clear()
	assert_true(b.over)
	assert_lte(b.turn, 35)
