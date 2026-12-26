extends GutTest
## The ways into a free town, the horse market, a town that may revolt, naming a scheme, and a side down to its last company.

func _war(me := "mac", foe := "car", size := "m", seed_v := 11) -> War:
	var b := War.create(me, foe, size, 1.0, seed_v)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario

func _again(w: War) -> War:
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	z.auto = true
	return z.scenario

func _town(w: War) -> Dictionary:
	return w.towns_of("N").filter(func(t: Dictionary) -> bool: return w.battle.unit_at(w.cell(t)) != null and _beside(w, t).size() > 2)[0]

func _beside(w: War, t: Dictionary) -> Array:
	return w.battle.map.neighbors(w.cell(t)).filter(func(h: Cell) -> bool: return h.cost() < 99 and w.battle.unit_at(h) == null and not h.edge)

func _put(w: War, kind: String, c: Cell, side := "A") -> Unit:
	return w.battle.mk_unit(kind, side, c.q, c.r, {"fac": w.fac_of(side)})

func _his(w: War, side: String, name: String) -> Dictionary:
	var t: Dictionary = w.state.towns.filter(func(x: Dictionary) -> bool: return x.name == name)[0]
	var u := w.battle.unit_at(w.cell(t))
	if u: w.battle.remove_unit(u)
	t.side = side; t.own = w.fac_of(side); t.of = side; t.unrest = 0
	w.cell(t).own = t.own
	w.state.links = w._pair_up()
	Gifts.refresh(w)
	return t

# ------------------------------------------------------------------ into a free town

func test_it_takes_foot_to_storm_a_town() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var t := _town(w)
		var d := w.battle.unit_at(w.cell(t))
		var at: Array = _beside(w, t)
		var horse := _put(w, "companion", at[0], side)
		var foot := _put(w, "hypaspist", at[1], side)
		assert_eq(w.streets(horse, d, false), War.STREETS_HORSE)
		assert_eq(w.streets(foot, d, false), 1.0)
		assert_eq(w.streets(foot, d, true), War.STREETS_SHOT)
		assert_gt(w.battle.forecast(foot, d, w.battle.hex_of(foot)).a.dmg, w.battle.forecast(horse, d, w.battle.hex_of(horse)).a.dmg)

func test_two_companies_beside_it_starve_it_out_on_either_side() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var b := w.battle
		var t := _town(w)
		var men := b.unit_at(w.cell(t))
		var at: Array = _beside(w, t)
		_put(w, "libyan", at[0], side); _put(w, "libyan", at[1], side)
		for i in War.STARVE - 1: w._starving(side)
		assert_eq(t.side, "N")
		assert_eq(int(t.ring.n), War.STARVE - 1)
		if side == "A": assert_string_contains(w.ways_in(t)[1].d, "1 more turn.")
		w = _again(w)
		t = w.town_at(w.cell(t))
		w._starving(side)
		assert_eq(t.side, side, "and it survives a save")
		assert_false(t.has("ring"))
		assert_false(w.battle.unit_by_id(men.id) != null and w.battle.unit_by_id(men.id).alive() and not w.battle.unit_by_id(men.id).gone)
		assert_eq(T.invariants(w.battle), [])

func test_whoever_walks_off_has_to_start_again() -> void:
	var w := _war()
	var t := _town(w)
	var at: Array = _beside(w, t)
	var u := _put(w, "libyan", at[0]); _put(w, "libyan", at[1])
	w._starving("A")
	assert_true(t.has("ring"))
	w.battle.remove_unit(u)
	w._starving("A")
	assert_false(t.has("ring"))

func _town_but(w: War, t: Dictionary) -> Dictionary:
	return w.towns_of("N").filter(func(x: Dictionary) -> bool: return x != t)[0]

func test_silver_opens_the_gates_and_the_next_town_asks_more() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var t := _town(w)
		var u := _put(w, "libyan", _beside(w, t)[0], side)
		var u2 := _town_but(w, t)
		var w0 := w.pay_cost(side, u2)
		w.state.gold[side] = 10
		assert_ne(w.can_pay(u), "")
		var price := w.pay_cost(side, t)
		w.state.gold[side] = price
		assert_true(w.pay_gates(u))
		assert_eq(t.side, side)
		assert_eq(w.gold(side), 0)
		assert_eq(w.pay_cost(side, u2), w0 + War.PAY_MORE)
		assert_eq(_again(w).pay_cost(side, u2), w0 + War.PAY_MORE)

func test_a_card_lists_the_ways_in() -> void:
	var w := _war()
	assert_eq(w.ways_in(_town(w)).map(func(x: Dictionary) -> String: return x.k), ["storm", "starve", "court", "pay"])
	assert_eq(w.ways_in(w.cap_town("A")), [])

# ------------------------------------------------------------------ the horse market

func test_every_horse_bought_puts_the_price_up_for_a_while() -> void:
	var w: War = null
	for s in range(11, 30):
		w = _war("mac", "car", "m", s)
		if w.state.towns.any(func(t: Dictionary) -> bool: return t.name == "Akragas"): break
	var t := _his(w, "A", "Akragas")
	w.state.gold.A = 5000
	var full := float(DB.unit("companion").cost)
	var price := func() -> int: return w.unit_cost("companion", "mac", w.bld(t), "A", t)
	assert_almost_eq(float(price.call()), full * 0.5, 1.0)
	var was: int = price.call()
	for i in 2:
		assert_not_null(w.recruit("A", t, "companion"))
		assert_gt(price.call(), was)
		was = price.call()
	assert_almost_eq(float(was), full, 1.0, "the third is no bargain")
	var z := _again(w)
	assert_eq(Gifts.herd(z), 2)
	w.battle.turn += Gifts.HORSES_FALL
	assert_eq(Gifts.herd(w), 1)
	w.battle.turn += Gifts.HORSES_FALL
	assert_almost_eq(float(price.call()), full * 0.5, 1.0)

# ------------------------------------------------------------------ a town that may revolt

func test_a_town_left_empty_is_warned_of_before_it_revolts() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var b := w.battle
		var t := _town(w)
		b.remove_unit(b.unit_at(w.cell(t)))
		for h in b.map.within(w.cell(t), 1): if b.unit_at(h): b.remove_unit(b.unit_at(h))
		t.side = side; t.own = w.fac_of(side); t.unrest = 9; t.capT = 0
		Gifts.refresh(w)
		assert_string_contains(w.unrest_word(w.cell(t)), "may revolt")
		b.turn = 4
		await w.on_turn(4, side)
		assert_eq(t.side, side, "never on the turn he is told")
		assert_true(t.has("bare"))
		w = _again(w); b = w.battle; t = w.town_at(w.cell(t))
		var u := _put(w, "libyan", _beside(w, t)[0], side)
		assert_string_contains(w.unrest_word(w.cell(t)), "Restless for")
		if side == "A": assert_string_contains(w.leaving_word(u, w.cap_cell("A")), "may revolt")
		assert_eq(w.leaving_word(u, w.cell(t)), "")

# ------------------------------------------------------------------ naming

func _holding(called: String) -> War:
	var w := _war()
	var L: Array = w.towns_of("N").slice(0, 2)
	for t: Dictionary in L: t.side = "B"; t.own = w.fac_of("B")
	w.battle.turn = 9
	w.state.scheme.merge({"kind": "coast", "stage": "hold", "since": 8, "march": 5, "due": 15, "base": int(w.state.capB), "targets": L.map(func(t: Dictionary) -> int: return int(t.i)), "seen": true, "called": called, "n": 1}, true)
	for u in w.battle.side_units("B"): if u.boss == "": w.state.scheme.roles[u.id] = "strike"
	return w

func test_naming_him_while_he_holds_the_lot_buys_you_a_turn_and_half_the_loss() -> void:
	var w := _holding("")
	var S: Dictionary = w.state.scheme
	assert_true(Scheme.can_name(w))
	assert_true(Scheme.name_it(w, "coast"))
	assert_string_contains(Scheme.about(w), "He holds")
	Scheme._judge(w)
	assert_eq(S.stage, "hold", "not this turn")
	w.battle.turn += 1
	Scheme._judge(w)
	assert_eq(S.stage, "done")
	assert_eq(int(w.state.will.A), 100 + Will.HURT_NAMED)
	var x := _holding("")
	Scheme._judge(x)
	assert_eq(int(x.state.will.A), 100 + Will.HURT, "and unnamed it costs the lot")

func test_it_never_comes_off_on_the_turn_you_first_saw_it() -> void:
	var w := _holding("")
	w.state.scheme.seen_on = 9
	Scheme._judge(w)
	assert_eq(w.state.scheme.stage, "hold")

func test_the_words_say_whose_the_towns_are() -> void:
	var w := _holding("right")
	w.state.scheme.ringed = true
	w.state.scheme.stage = "march"
	w.town_at(w.battle.map.cells[w.state.scheme.targets[0]]).side = "N"
	assert_string_contains(Scheme.about(w), "(free)")

# ------------------------------------------------------------------ the last company

func test_the_last_company_is_told_of_and_the_capital_takes_up_arms() -> void:
	for side: String in ["A", "B"]:
		var w := _war("rom", "car")
		var b := w.battle
		var men := b.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "")
		for u: Unit in men.slice(1): b.remove_unit(u)
		assert_eq(w.check(), "")
		assert_string_contains(Will.warning(w, side), "One company left. If it goes")
		b.remove_unit(men[0])
		for u in b.side_units(side): b.remove_unit(u)
		w.state.generalDown[side] = -1
		w.state.gold[side] = 0
		assert_eq(w.check(), "", "the war doesn't stop there")
		w = _again(w); b = w.battle
		Will.rise(w, side)
		assert_eq(Will.army(w, side), Will.ROSE)
		assert_true(w.state.last[side].rose)
		for u in b.side_units(side): b.remove_unit(u)
		Will.rise(w, side)
		assert_eq(Will.army(w, side), 0, "once a war")
		b.turn += 2
		w.check()
		b.turn += 2
		assert_eq(w.check(), "lose" if side == "A" else "win")

## whoever's turn the last of them falls in, that side has the whole of its own next turn before the war can end
func test_the_side_with_no_army_gets_a_turn_of_its_own() -> void:
	for side: String in ["A", "B"]: for when: String in ["A", "B"]:
		var w := _war("rom", "car")
		var b := w.battle
		for u in b.units.duplicate(): if u.side == side: b.remove_unit(u)
		for t: Dictionary in w.towns_of(side): t.siege = {"side": Will._foe(side), "t": 0}
		w.state.generalDown[side] = -1
		w.state.gold[side] = 0
		w.state.last[side].rose = true
		b.turn = 9; b.turn_side = when
		assert_eq(w.check(), "", "%s falls in %s's turn" % [side, when])
		var had := 0
		while w.check() == "" and had < 3:
			if b.turn_side == "B": b.turn += 1
			b.turn_side = Will._foe(b.turn_side)
			if b.turn_side == side: had += 1; assert_eq(w.check(), "", "not while it is its turn")
		assert_eq(had, 1, "%s falls in %s's turn" % [side, when])

func test_a_prisoner_commands_nobody() -> void:
	var w := _war("rom", "mac")
	assert_eq(w.leader("B"), "Ptolemy")
	w.state.generalDown.B = -1
	assert_eq(w.leader("B"), War.SECOND.mac)
	assert_eq(WarTalk.line(w, "herald").n, War.SECOND.mac)
	for f: String in War.SECOND: assert_false(War.SECOND[f] in WarPursuit.OFFICERS[f])

# ------------------------------------------------------------------ his opening

func test_he_goes_for_towns_early() -> void:
	var got := 0
	for s in range(700, 708):
		var b := War.create("mac", "rom", "m", 1.0, s)
		b.auto = true
		var r := WarBot.new(b).play(7)
		got += r.foe_towns
	assert_gte(got, 16, "two towns or more by turn 7, one war with another")

## you've run ahead, so he comes for the towns you left with nobody in them, and never for one with an army by it
func test_he_answers_a_player_who_runs_ahead() -> void:
	var w := _war("mac", "rom")
	var b := w.battle
	for u in b.units.duplicate(): if u.side == "N": b.remove_unit(u)
	for t: Dictionary in w.towns_of("N"): t.side = "A"; t.own = w.fac_of("A")
	Gifts.refresh(w)
	var near: Array = w.towns_of("A").filter(func(t: Dictionary) -> bool: return not t.cap and HexMap.dist(w.cell(t), w.cap_cell("B")) <= Scheme.PARTY_FAR)
	assert_gt(near.size(), 0)
	var t := Scheme._next_door(w)
	assert_eq(t.get("side", ""), "A")
	assert_false(t.cap)
	for h: Cell in _beside(w, t).slice(0, 2): _put(w, "phalanx", h)
	assert_ne(Scheme._next_door(w), t)
	# level with you, he leaves yours to his schemes
	for x: Dictionary in w.towns_of("A").slice(0, w.held("A") / 2): if not x.cap: x.side = "B"
	assert_eq(Scheme._next_door(w), {})
