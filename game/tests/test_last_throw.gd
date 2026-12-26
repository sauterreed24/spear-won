extends GutTest
## A war for Sicily has an end somebody decides: the last throw. With it the two rules that make the way there a fight, a
## general who won't be shut in behind his mountain and free towns that shut their gates once somebody starts taking them.

func _war(foe := "rom", size := "m", seed_v := 5) -> War:
	var b := War.create("mac", foe, size, 1.0, seed_v)
	b.start()
	b.phase = "player"
	return b.scenario as War

func _again(w: War) -> War: return Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict()))).scenario as War

func _give(w: War, side: String, n: int) -> void:
	var c := w.cap_cell(side)
	var L: Array = w.towns_of("N")
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(w.cell(x), c) < HexMap.dist(w.cell(y), c))
	for t: Dictionary in L.slice(0, n): _hand(w, t, side)

func _hand(w: War, t: Dictionary, side: String) -> void:
	t.side = side; t.own = w.fac_of(side) if side != "N" else "neu"; t.siege = {}
	w.cell(t).own = t.own
	var u := w.battle.unit_at(w.cell(t))
	if u and u.side != side: w.battle.remove_unit(u)

## one side has three quarters of the towns and the other has men enough to do something about it
func _behind(side: String, foe := "rom") -> War:
	var w := _war(foe)
	var other := "B" if side == "A" else "A"
	_give(w, other, w.need() - w.held(other))
	_raise(w, side, 5)
	return w

func _raise(w: War, side: String, n: int, at: Cell = null) -> Array[Unit]:
	var out: Array[Unit] = []
	for i in n:
		var h := T._free_cell_near(w.battle, at if at else w.cap_cell(side))
		out.append(w.battle.mk_unit("hoplite", side, h.q, h.r, {"fac": w.fac_of(side)}))
	return out

func _told(w: War, what: String) -> Array: return w.battle.events.filter(func(e: Dictionary) -> bool: return e.e == "throw" and e.what == what)

# ------------------------------------------------------------------ the last throw

func test_he_tells_you_a_turn_ahead_and_then_marches_with_everybody() -> void:
	for foe: String in ["rom", "car", "syr"]:
		var w := _behind("B", foe)
		Will.turn(w, "B")
		var x := LastThrow.of(w, "B")
		assert_eq(x.stage, "called", foe)
		assert_true(x.k in ["capital", "general", "town"])
		assert_eq(_told(w, "called").size(), 1)
		assert_eq(int(w.state.will.B), Will.START, "the towns wear nobody down while it's on")
		assert_eq(w.state.talk.due.m, "to_throw_" + str(x.k))
		assert_ne(LastThrow.about(w), "")
		w.battle.turn += 1
		Will.turn(w, "B")
		assert_eq(x.stage, "out")
		assert_gte(x.ids.size(), LastThrow.LEAST)
		assert_gte(int(x.due), w.battle.turn + LastThrow.DAYS_LEAST)

func test_a_side_that_cannot_march_is_worn_down_all_the_same() -> void:
	for side: String in ["A", "B"]:
		var w := _behind(side)
		for u in w.battle.side_units(side): if not u.hero and u.boss == "": w.battle.remove_unit(u)
		assert_ne(LastThrow.can_call(w, side), "")
		Will.turn(w, side)
		assert_eq(int(w.state.will[side]), Will.START + Will.QUARTERS)
		assert_eq(LastThrow.wears(w, side), Will.QUARTERS)

func test_you_call_yours_once_and_nobody_calls_it_for_you() -> void:
	var w := _behind("A")
	Will.turn(w, "A")
	assert_eq(LastThrow.of(w, "A").stage, "", "it's yours to call")
	assert_eq(int(w.state.will.A), Will.START + Will.QUARTERS)
	assert_eq(LastThrow.can_call(w), "")
	var ways := LastThrow.aims(w, "A").map(func(a: Dictionary) -> String: return a.k)
	assert_has(ways, "capital")
	assert_true(LastThrow.stake(w, "A", "capital"))
	assert_eq(LastThrow.of(w, "A").k, "capital")
	assert_false(LastThrow.stake(w, "A", "capital"))
	assert_eq(LastThrow.wears(w, "A"), 0)
	var low := _war()
	_raise(low, "A", 3)
	low.state.will.A = LastThrow.LOW
	assert_eq(LastThrow.can_call(low), "", "or your men have nearly had enough")
	assert_true(LastThrow.stake(low))
	Will.add(low, "A", -90, "lost")
	assert_eq(int(low.state.will.A), 1, "and nobody signs until it's settled")
	var fresh := _war()
	assert_ne(LastThrow.can_call(fresh), "", "nor before you have lost most of the island")
	assert_false(LastThrow.stake(fresh))

func _out(side: String, k: String) -> War:
	var w := _behind(side)
	w.state["throw"][side].stage = ""
	assert_true(LastThrow.stake(w, side, k))
	w.battle.turn += 1
	LastThrow.turn(w, side)
	assert_eq(LastThrow.of(w, side).stage, "out")
	return w

func test_taking_what_he_named_puts_him_back_in_the_war() -> void:
	for side: String in ["A", "B"]:
		var other := "B" if side == "A" else "A"
		var w := _out(side, "town")
		w.state.will = {"A": 50, "B": 50}
		LastThrow.took(w, w.town_at(LastThrow.at(w, side)), side)
		assert_eq(LastThrow.of(w, side).stage, "won")
		assert_eq(int(w.state.will[side]), 50 + LastThrow.WON)
		assert_eq(int(w.state.will[other]), 50 + LastThrow.WON_FROM)
		assert_eq(LastThrow.wears(w, side), 0, "and the towns let him be for a while")
		w.battle.turn += LastThrow.LIVES
		assert_eq(LastThrow.wears(w, side), Will.QUARTERS)
		assert_ne(LastThrow.can_call(w, side), "", "once a war")

func test_beating_him_costs_him_dear_and_he_asks_for_terms() -> void:
	var w := _out("B", "capital")
	var x := LastThrow.of(w, "B")
	LastThrow.broke(w, {"A": {"ids": []}, "B": {"ids": x.ids.slice(0, x.ids.size() / 2 + 1)}}, "B")
	assert_eq(x.stage, "lost")
	assert_eq(int(w.state.will.B), Will.START + LastThrow.LOST)
	assert_false(Peace.offers(w))
	Peace.turn(w)
	assert_true(Peace.offers(w), "his herald comes the next morning")
	Peace.refuse(w)
	w.battle.turn += 1
	Peace.turn(w)
	assert_false(Peace.offers(w), "once")
	assert_eq(WarTale._of(w).worst.B.why, "throw_lost")
	assert_string_contains(WarTale._turning(w, "B", WarTale._of(w).worst.B), str(x.name))

func test_losing_two_thirds_of_them_one_at_a_time_loses_it_too() -> void:
	for side: String in ["A", "B"]:
		var w := _out(side, "capital")
		var x := LastThrow.of(w, side)
		for id: int in x.ids.duplicate():
			if x.stage != "out": break
			var u := w.battle.unit_by_id(id)
			LastThrow.fell(w, u)
			w.battle.remove_unit(u)
		assert_eq(x.stage, "lost", side)

func test_running_out_of_days_costs_less_than_losing() -> void:
	var w := _out("B", "capital")
	w.battle.turn = int(LastThrow.of(w, "B").due) + 1
	LastThrow.turn(w, "B")
	assert_eq(LastThrow.of(w, "B").stage, "late")
	assert_eq(int(w.state.will.B), Will.START + LastThrow.LATE)
	assert_gt(LastThrow.LATE, LastThrow.LOST)
	assert_eq(LastThrow.wears(w, "B"), Will.QUARTERS)

func test_his_council_sends_them_all_the_same_way() -> void:
	var w := _out("B", "capital")
	await Scheme.turn(w)
	var S: Dictionary = w.state.scheme
	assert_eq(S.targets, [w.cap_cell("A").i])
	var strike := Scheme.with_role(w, "strike").size()
	assert_gte(strike, LastThrow._men(w, "B").size() - 2)
	assert_eq(S.stage, "march")

func test_a_last_throw_and_the_rest_survive_a_save_and_an_old_one_opens() -> void:
	var w := _out("B", "capital")
	w.state.arms.A = 3
	w.state.scheme.party = {"ids": [LastThrow.of(w, "B").ids[0]], "town": w.cap_cell("A").i}
	w.state.scheme.shut = 2
	var z := _again(w)
	assert_eq(JSON.stringify(z.state["throw"]), JSON.stringify(w.state["throw"]))
	assert_eq(JSON.stringify(z.state.arms), JSON.stringify(w.state.arms))
	assert_eq(Breakout.party_ids(z), Breakout.party_ids(w))
	assert_eq(Breakout.turns(z), 2)
	assert_true(LastThrow.of(z, "B").ids[0] in LastThrow._men(z, "B").map(func(u: Unit) -> int: return u.id))
	# and from before there was such a thing
	var o: Dictionary = JSON.parse_string(JSON.stringify(w.battle.to_dict()))
	var bare := JSON.stringify(o)
	assert_string_contains(bare, "\"throw\"")
	_strip(o)
	var old := Battle.from_dict(o)
	old.auto = true
	var ow := old.scenario as War
	assert_eq(LastThrow.of(ow, "B").stage, "")
	assert_eq(int(ow.state.arms.A), 0)
	old.end_player_turn()
	assert_eq(T.invariants(old), [])

func _strip(v: Variant) -> void:
	if v is Array: for x: Variant in v: _strip(x)
	elif v is Dictionary:
		if v.has("arms") and v.has("towns"): v.erase("throw"); v.erase("arms")
		for k: Variant in v: _strip(v[k])

# ------------------------------------------------------------------ the free towns

func test_the_third_free_town_has_shut_its_gates() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var u: Unit = LastThrow._men(w, side)[0]
		var L: Array = w._nearest_towns(w.cap_cell(side), 99).map(func(c: Cell) -> Dictionary: return w.town_at(c)).filter(func(t: Dictionary) -> bool: return t.side == "N")
		w._capture(u, L[0], "N", true)
		assert_false(w.state.towns.any(func(t: Dictionary) -> bool: return t.has("armed")), "the first two are to be had for the walk")
		var men := {}
		for t: Dictionary in w.towns_of("N"): if w.battle.unit_at(w.cell(t)): men[t.i] = w.battle.unit_at(w.cell(t)).maxhp
		w._capture(u, L[1], "N", true)
		var armed: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.has("armed"))
		assert_eq(armed.size(), FreeTowns.NEAREST, side)
		for t: Dictionary in armed:
			assert_eq(t.side, "N")
			assert_gte(int(w.bld(t).walls), 1)
			if men.has(t.i): assert_eq(w.battle.unit_at(w.cell(t)).maxhp, Battle.jround(men[t.i] * FreeTowns.MORE))
		assert_eq(T.invariants(w.battle), [])

func test_a_treaty_frightens_nobody() -> void:
	var w := _war()
	for t: Dictionary in w.towns_of("N").slice(0, 3): w.join_town(t, "A")
	assert_eq(int(w.state.arms.A), 0)

# ------------------------------------------------------------------ no general is shut in

## ways out of a seat to two different towns that never run within ROADS_APART of each other once they have left it
func test_every_seat_has_two_roads_out_a_company_apart() -> void:
	for foe: String in ["rom", "car", "syr"]:
		for size: String in ["s", "m", "l"]:
			for sd in 4:
				var w := War.create("mac", foe, size, 1.0, 640 + sd).scenario as War
				var m := w.battle.map
				var seat := w.cap_cell("B")
				# a company in any one hex, with the ground it bars on every side of it, still leaves a way out
				for gap in m.within(seat, War.NECK):
					if gap.edge or gap.cost() >= 99 or HexMap.dist(gap, seat) <= War.LEAVES + 1: continue
					var bar := {gap.i: true}
					for n in m.neighbors(gap): bar[n.i] = true
					var seen := {seat.i: true}
					var todo: Array[Cell] = [seat]
					var far := false
					while todo.size() and not far:
						var c: Cell = todo.pop_back()
						if HexMap.dist(c, seat) > War.NECK + 3: far = true
						for n in m.neighbors(c):
							if seen.has(n.i) or bar.has(n.i) or n.edge or n.cost() >= 99: continue
							seen[n.i] = true
							todo.append(n)
					if not far: fail_test("%s, %s map %d: one company at %d,%d shuts him in" % [foe, size, 640 + sd, gap.q, gap.r]); return
	pass_test("no")

## a wall of our men round his seat, two deep, and the rest of the island free
func _penned(size := "m") -> War:
	var w := _war("rom", size)
	var b := w.battle
	b.auto = true
	b.turn = 6
	var seat := w.cap_cell("B")
	for u in b.side_units("B"): if u.boss == "" and HexMap.dist(u, seat) > 4: b.place_unit(u, T._free_cell_near(b, seat))
	_raise(w, "B", 5)
	for t: Dictionary in w.state.towns: if t.side == "N" and HexMap.dist(w.cell(t), seat) <= 7: _hand(w, t, "B")
	for h in b.map.within(seat, 6):
		if HexMap.dist(h, seat) != 6 or h.edge or h.cost() >= 99 or h.t == "town" or b.unit_at(h): continue
		var u := b.mk_unit("phalanx", "A", h.q, h.r, {"fac": "mac"})
		u.order = "hold"; u.def *= 2.0; u.maxhp *= 2; u.hp = u.maxhp
	return w

func test_shut_in_he_puts_to_sea_with_a_real_force() -> void:
	for size: String in ["s", "m", "l"]:
		var w := _penned(size)
		var b := w.battle
		assert_false(Breakout.shut_in(w).is_empty(), size)
		var most := 0
		for i in 5:
			b.weather = "clear"      # (no captain puts out in a storm)
			b.end_player_turn()
			if b.over: break
			most = maxi(most, Breakout.party_ids(w).size())
		assert_gte(most, Breakout.SAIL_LEAST, size)
		assert_eq(T.invariants(b), [])

func test_with_a_road_open_he_is_not_shut_in() -> void:
	for foe: String in ["rom", "car", "syr"]:
		var w := _war(foe)
		w.battle.turn = 6
		_raise(w, "B", 3)
		assert_true(Breakout.shut_in(w).is_empty(), foe)

func test_you_hear_it_the_morning_after_his_last_day() -> void:
	var w := _again(_out("B", "capital"))
	var x := LastThrow.of(w, "B")
	assert_gt(LastThrow.road(w).size(), 1, "the way he's coming is there after a load")
	w.battle.turn = int(x.due)
	Will.turn(w, "A")
	assert_eq(x.stage, "out", "he has all of his last day")
	w.battle.turn += 1
	Will.turn(w, "A")
	assert_eq(x.stage, "late")
	assert_true(w.battle.events.any(func(e: Dictionary) -> bool: return e.e == "banner" and "never got to" in e.text))

func test_a_man_is_not_talked_about_like_a_town() -> void:
	for side: String in ["A", "B"]:
		var w := _behind(side)
		assert_true(LastThrow.stake(w, side, "general"))
		assert_true(w.state.talk.has("throw_ours_man" if side == "A" else "throw_his_man"), "Menon's words for a man")

func test_the_ships_wait_a_day_when_he_has_just_called_everybody_in() -> void:
	var w := _behind("B")
	w.state.will.B = 45
	w.state.wind.B.used = true
	Will.turn(w, "B")
	assert_eq(LastThrow.of(w, "B").stage, "called")
	assert_eq(int(w.state.wind.B.turn), -1, "one thing at a time")
	w = _again(w)
	w.battle.turn += 1
	Will.turn(w, "B")
	assert_eq(int(w.state.wind.B.turn), w.battle.turn + 1, "and then they're seen")

func test_the_last_page_tells_how_it_came_out() -> void:
	for how: Array in [["won", "got it"], ["lost", "were beaten"], ["late", "never got to it"]]:
		var w := _out("B", "capital")
		LastThrow._end(w, "B", how[0])
		var said := " ".join(WarTale.page(w).map(func(l: Dictionary) -> String: return l.x))
		assert_true(how[1] in said or "sent everybody" in said, said)
