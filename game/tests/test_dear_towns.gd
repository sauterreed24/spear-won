extends GutTest
## What a player found in his own war: an order that was paid for and never carried out, a duel that couldn't be lost, a war
## that closed before the pursuit, gates sold at one price, and free towns that stood still while you took them.

const G := preload("res://tests/field_ground.gd")

func _war(foe := "car", seed_v := 11) -> War:
	var b := War.create("mac", foe, "m", 1.0, seed_v)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario

func _again(w: War) -> War:
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	z.auto = true
	return z.scenario

func _beside(w: War, t: Dictionary) -> Array:
	return w.battle.map.neighbors(w.cell(t)).filter(func(h: Cell) -> bool: return h.cost() < 99 and w.battle.unit_at(h) == null and not h.edge and h.t != "town")

func _town(w: War) -> Dictionary:
	return w.towns_of("N").filter(func(t: Dictionary) -> bool: return w.battle.unit_at(w.cell(t)) != null and _beside(w, t).size() > 3)[0]

func _put(w: War, kind: String, c: Cell, side := "A") -> Unit:
	return w.battle.mk_unit(kind, side, c.q, c.r, {"fac": w.fac_of(side)})

func _damage(b: Battle) -> int:
	return b.events.filter(func(e: Dictionary) -> bool: return e.e == "strike").size()

# ------------------------------------------------------------------ an order paid for is carried out

func _engine(side := "A") -> Array:
	var b := G.war()
	b.auto = false
	var e := G.put(b, side, 0, 3, "lithobolos")
	var t := G.put(b, "B" if side == "A" else "A", 0, 0)
	G.put(b, side, 1, 3)
	b.start_turn("A")
	b.cp = 6
	b.events.clear()
	return [b, e, t]

func test_an_engine_told_to_march_and_shoot_refuses_before_it_is_paid() -> void:
	var S := _engine()
	var b: Battle = S[0]; var e: Unit = S[1]; var t: Unit = S[2]
	var here := b.hex_of(e)
	var to: Cell = b.move_range(e).values().map(func(x: Dictionary) -> Cell: return x.h).filter(func(c: Cell) -> bool: return c != here)[0]
	assert_false(b.order_attack(e, t, to))
	assert_eq(b.cp, 6, "nothing was paid")
	assert_eq(b.hex_of(e), here, "and it didn't roll")
	assert_false(e.acted)
	assert_eq(b.strike_no(e, t, to), "Engines can't move and shoot in one turn")
	assert_true(b.events.any(func(x: Dictionary) -> bool: return x.e == "banner"), "it says why")
	assert_eq(b.attack_spot(e, t, false), here, "and it's offered the shot from where it stands")
	assert_true(b.order_attack(e, t, here))
	assert_lt(b.cp, 6)
	assert_eq(_damage(b), 1, "paid for and fired")

func test_no_spot_is_offered_to_an_engine_that_would_have_to_roll() -> void:
	var S := _engine()
	var b: Battle = S[0]; var e: Unit = S[1]; var t: Unit = S[2]
	b.place_unit(e, b.map.hex_at(e.q, e.r + 4))
	assert_true(b.targets_from(e, b.hex_of(e), [t]).is_empty())
	assert_null(b.attack_spot(e, t, false))

func test_every_blow_that_is_paid_for_lands() -> void:
	for sd in 6:
		var w := _war("rom", 60 + sd)
		var b := w.battle
		b.start_turn("A")
		for u in b.side_units("A"):
			for t in b.side_units("N"):
				var p := b.attack_spot(u, t, false)
				if p == null or not b.can_order(u) or b.cp < b.cost(u): continue
				var n := _damage(b)
				assert_true(b.order_attack(u, t, p))
				assert_gt(_damage(b), n)
				break

func test_men_who_are_stopped_on_the_way_keep_their_blow() -> void:
	var b := G.war()
	b.auto = false
	var u := G.put(b, "A", 0, 4, "hoplite")
	var t := G.put(b, "B", 0, 0)
	b.start_turn("A")
	b.cp = 6
	var to := b.attack_spot(u, t, false)
	if to == null: b.place_unit(t, b.map.hex_at(t.q, t.r + 1)); to = b.attack_spot(u, t, false)
	assert_not_null(to)
	# somebody lies in the grass on the way
	var way := b.path_to(b.move_range(u), to)
	if way.size() < 3: pending("no hex between them"); return
	var on: Cell = way[-2]
	var hid := b.mk_unit("hoplite", "B", on.q, on.r, {"fac": "car"})
	b.occ.erase(on.i); hid.hid = true          # as Plan puts them there
	b.lair[on.i] = hid
	b.plan.hid = [hid.id]
	assert_true(b.order_attack(u, t, to))
	assert_eq(_damage(b), 0, "they were stopped")
	assert_ne(b.hex_of(u), to)
	assert_false(u.acted, "and keep their blow")
	var cp := b.cp
	assert_true(hid in b.targets_from(u, b.hex_of(u)), "whoever stopped them is in reach")
	assert_true(b.order_attack(u, hid, b.hex_of(u)))
	assert_gt(_damage(b), 0)
	assert_eq(b.cp, cp, "it was paid for already")
	assert_true(u.acted)

# ------------------------------------------------------------------ the duel

func _duel(hp := 1.0) -> Array:
	Duel.forget_all()
	var b := T.beach(1.0, 31)
	var h := b.hero_of("A")
	var g: Unit = b.units.filter(func(u: Unit) -> bool: return u.boss == "bostar")[0]
	G.beside(b, h, b.hex_of(g))
	h.hp = h.maxhp * hp
	b.mom = 9
	return [b, h, g]

func test_only_the_first_read_is_certain() -> void:
	var right := [0, 0, 0]
	var n := 600
	for i in n:
		var S := _duel()
		S[0].rng.seed = i * 7919
		var D := Duel.new(S[0], S[1], S[2])
		D.war = true
		for r in 3:
			D.next_round()
			if r > 0: assert_true(D.read_before()); assert_string_contains(D.habit_text(), "knows you're reading him")
			assert_true(D.read())
			assert_eq(D.sure_text(), "You are sure of it." if r == 0 else "You're about %d%% sure." % roundi(Duel.READS[r] * 100))
			right[r] += int(D.tell == D.stance)
	assert_eq(right[0], n)
	for r in [1, 2]: assert_almost_eq(right[r] / float(n), float(Duel.READS[r]), 0.06)

func test_a_duel_takes_no_more_than_its_share_off_a_fresh_general() -> void:
	var S := _duel()
	S[1].atk = 400
	var g: Unit = S[2]
	var D := Duel.new(S[0], S[1], g)
	D.war = true
	for i in 3: D.next_round(); D.stance = "strike"; D.resolve(Duel.BEATER["strike"])
	assert_almost_eq(g.hp, g.maxhp * (1.0 - Duel.MOST), 1.0)
	assert_true(D.finish().broke, "and that's still a duel won")

func test_the_duel_ends_once_he_has_given_all_the_ground_he_will() -> void:
	for hp: float in [1.0, 0.4]:
		var S := _duel()
		S[1].atk = 400
		var g: Unit = S[2]
		g.hp = g.maxhp * hp
		var said := Duel.at_most(g)
		var was := g.hp
		var D := Duel.new(S[0], S[1], g)
		D.war = true
		var n := 0
		while D.next_round(): D.stance = "strike"; D.resolve(Duel.BEATER["strike"]); n += 1
		assert_eq(n, 1, "no round that could only hurt Menon")
		assert_almost_eq(was - g.hp, float(said), 1.01, "and the order's tip said how much")

func test_a_hurt_man_hits_softer_on_either_side() -> void:
	var out := {}
	for hp: float in [1.0, 0.3]:
		for who in ["A", "B"]:
			var S := _duel()
			var u: Unit = S[1] if who == "A" else S[2]
			u.hp = u.maxhp * hp
			S[0].rng.seed = 5
			var D := Duel.new(S[0], S[1], S[2])
			D.war = true
			D.next_round(); D.stance = "strike"
			var r := D.resolve(Duel.BEATER["strike"] if who == "A" else Duel.BEATER[Duel.BEATER["strike"]])
			out[who + str(hp)] = r.boss_dmg if who == "A" else r.hero_dmg
	assert_lt(out["A0.3"], out["A1.0"])
	assert_lt(out["B0.3"], out["B1.0"])

func test_the_story_keeps_its_own_duel() -> void:
	var S := _duel()
	assert_false(Duel.new(S[0], S[1], S[2]).war)
	var b := G.war()
	assert_true(Duel.new(b, G.put(b, "A", 0, 1, "hero", {"hero": true}), G.put(b, "B", 0, 0, "hoplite", {"boss": "bostar"})).war)

# ------------------------------------------------------------------ the pursuit comes before the peace table

func _last_army(auto: bool) -> Battle:
	var b := G.war()
	b.auto = auto
	G.lines(b, 5, 5)
	b.start_turn("A")
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2]); b.newly = {}
	G.fields(b)[0].B.ledger = 98.0
	b.scenario.state.will.B = 5
	for u in b.side_units("A"): u.acted = true
	return b

func test_an_army_that_breaks_at_the_end_of_our_turn_is_chased_before_peace() -> void:
	var b := _last_army(false)
	var w := b.scenario as War
	b.end_player_turn()
	assert_eq(Will.of(w, "B"), 0)
	assert_false(b.over, "the peace table waits")
	assert_true(WarPursuit.asking(b))
	assert_string_contains(PursuitCards.use_it(b), "sign a peace", "and the player is told what comes after")
	w.state.will.B = 30
	assert_eq(PursuitCards.use_it(b), "You have one free turn to use it")
	w.state.will.B = 0
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_true(WarPursuit.asking(z), "after a save too")
	assert_false(z.over)
	assert_true(WarPursuit.choose(b, "go"))
	b.check_end()
	assert_true(b.over)
	assert_eq(w.state.peace.by, "A")

func test_pressing_end_turn_again_lets_them_go_and_makes_peace() -> void:
	var b := _last_army(false)
	b.end_player_turn()
	b.end_player_turn()
	assert_true(b.over)

func test_an_army_that_breaks_on_his_turn_is_chased_before_peace() -> void:
	var b := G.war()
	b.auto = false
	G.lines(b, 5, 5)
	b.phase = "enemy"; b.turn_side = "B"
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2]); b.newly = {}
	G.fields(b)[0].B.ledger = 200.0
	b.scenario.state.will.B = 5
	b.check_end()
	Fields.run_off(b)
	b.check_end()
	assert_eq(Will.of(b.scenario as War, "B"), 0)
	assert_false(b.over)
	b.turn += 1
	b.start_turn("A")
	assert_true(WarPursuit.asking(b))

func test_the_last_page_counts_the_towns_he_had() -> void:
	var b := G.war()
	var w := b.scenario as War
	w.state.end = {"A": 4, "B": 2}
	w.state.why = "fields"
	for t: Dictionary in w.towns_of("B"): t.side = "A"
	b.over = true; b.won = true
	assert_false(str(WarTale.how(w)).contains("no town left"), str(WarTale.how(w)))

# ------------------------------------------------------------------ what gates cost, what towns pay

func test_a_walled_city_asks_a_citys_price() -> void:
	var w := _war("car")
	for t: Dictionary in w.towns_of("N"):
		var c := w.pay_cost("A", t)
		assert_gte(c, War.PAY + War.PAY_TURNS * w.town_income(t, "A"))
		var b: Dictionary = w.bld(t)
		var was := int(b.get("walls", 0))
		b.walls = was + 1
		assert_eq(w.pay_cost("A", t), c + War.PAY_WALL)
		b.walls = was

func test_syracuse_is_out_of_reach_of_the_opening_purse() -> void:
	var seen := 0
	for sd in range(11, 26):
		var w := _war("car", sd)
		for t: Dictionary in w.towns_of("N"):
			if t.name != "Syracuse": continue
			seen += 1
			assert_gte(w.pay_cost("A", t), Battle.jround(220 * float(War.FAC.mac.chest) * 0.85), "nearly all of it at least")
	assert_gt(seen, 0)

func test_a_building_says_what_the_town_then_pays() -> void:
	var w := _war()
	var t := w.cap_town("A")
	for k: String in ["hall", "market", "barracks"]:
		var b: Dictionary = w.bld(t).duplicate()
		var says := w.bld_earns(t, k)
		assert_eq(w.bld(t), b, "asking builds nothing")
		var was := w.town_income(t)
		w.bld(t)[k] = int(w.bld(t).get(k, 0)) + 1
		assert_eq(w.town_income(t) - was, says, k)
		if k == "barracks": assert_eq(says, 0)
		else: assert_gt(says, 0)

func test_every_free_town_pays_what_its_page_said() -> void:
	var seen := {}
	Fall.only = "spare"      # a burned town wouldn't
	for side: String in ["A", "B"]:
		var w := _war()
		for t: Dictionary in w.towns_of("N"):
			var says := w.would_pay(t, side)
			assert_eq(t.side, "N", "asking takes nothing")
			w._capture(_put(w, "hypaspist" if side == "A" else "libyan", _beside(w, t)[0], side), t, "N", false)
			t.unrest = 0; t.links = []
			Gifts.refresh(w)
			seen[t.name] = true
			assert_eq(w.town_income(t), says, "%s, %s" % [t.name, side])
	Fall.only = ""
	assert_true(seen.has("Messana"), "the strait's silver is in it")

# ------------------------------------------------------------------ the free towns fight back

func test_the_militia_comes_out_at_a_company_on_its_own() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		var t := _town(w)
		var at: Array = _beside(w, t)
		var u := _put(w, "libyan", at[0], side)
		assert_eq(FreeTowns.why_out(w, t, u, at[0]), "alone")
		assert_eq(FreeTowns.beware(w, u, at[0]).size(), 1, "and the player is told first")
		var hp := u.hp
		var man := w.battle.unit_at(w.cell(t))
		FreeTowns.answer(w, side)
		assert_lt(u.hp, hp, side)
		assert_eq(w.battle.unit_at(w.cell(t)), man, "and it's back inside")
		hp = u.hp
		w = _again(w)
		u = w.battle.unit_by_id(u.id)
		FreeTowns.answer(w, side)
		assert_eq(u.hp, hp, "once a turn, and the save knows it")
		assert_eq(T.invariants(w.battle), [])

func test_two_together_are_left_alone_until_one_is_hurt() -> void:
	var w := _war()
	var t := _town(w)
	var at: Array = _beside(w, t)
	var pair: Array = []
	for x: Cell in at: for y: Cell in at: if pair.is_empty() and HexMap.dist(x, y) == 1: pair = [x, y]
	assert_false(pair.is_empty())
	var u := _put(w, "libyan", pair[0]); var o := _put(w, "libyan", pair[1])
	FreeTowns.answer(w, "A")
	assert_eq(u.hp + o.hp, u.maxhp + o.maxhp)
	w.battle.turn += 1
	u.hp = u.maxhp * 0.4
	assert_string_contains(FreeTowns.beware(w, u, pair[0])[0], "Hurt")
	var hp := u.hp
	FreeTowns.answer(w, "A")
	assert_lt(u.hp, hp)
	assert_eq(o.hp, o.maxhp)

func test_a_militia_too_hurt_to_come_out_is_not_warned_of() -> void:
	var w := _war()
	var t := _town(w)
	var u := _put(w, "libyan", _beside(w, t)[0])
	var m := w.battle.unit_at(w.cell(t))
	assert_string_contains(" ".join(FreeTowns.beware(w, u, w.battle.hex_of(u), -1.0, t, m.hp * 0.2)), "they'd be struck")
	assert_false("they'd be struck" in " ".join(FreeTowns.beware(w, u, w.battle.hex_of(u), -1.0, t, m.hp * 0.8)), "this blow leaves too few of them")

func test_goodwill_and_generals_are_left_alone() -> void:
	var w := _war()
	var t := _town(w)
	var u := _put(w, "libyan", _beside(w, t)[0])
	t.fav.A = 20
	FreeTowns.answer(w, "A")
	assert_eq(u.hp, u.maxhp)

func test_a_neighbour_sends_help_to_a_town_that_holds() -> void:
	for side: String in ["A", "B"]:
		var w: War = null
		var t := {}
		for sd in range(11, 40):
			w = _war("rom", sd)
			for x: Dictionary in w.towns_of("N"): if w.battle.unit_at(w.cell(x)) and _beside(w, x).size() > 3 and not FreeTowns._helper(w, x).is_empty(): t = x; break
			if t.size(): break
		assert_false(t.is_empty(), "two free towns within four hexes")
		var from := FreeTowns._helper(w, t)
		assert_lte(HexMap.dist(w.cell(t), w.cell(from)), FreeTowns.HELP_FAR)
		var u := _put(w, "libyan", _beside(w, t)[0], side)
		assert_string_contains(" ".join(FreeTowns.beware(w, u, w.battle.hex_of(u), -1.0, t)), "%s sends a company" % from.name)
		var n := w.battle.side_units("N").size()
		w.battle.unit_at(w.cell(t)).maxhp = 400; w.battle.unit_at(w.cell(t)).hp = 400
		w.battle.attack(u, w.battle.unit_at(w.cell(t)))
		FreeTowns.answer(w, side)
		assert_eq(w.battle.side_units("N").size(), n + 1, side)
		assert_true(from.has("sent"))
		w = _again(w)
		t = w.town_at(w.cell(t))
		assert_eq(w.state.arms.help.size(), 1, "saved")
		var id: int = w.state.arms.help.keys()[0]
		assert_lte(HexMap.dist(w.battle.unit_by_id(id), w.cell(t)), 3, "it came")
		# left alone, it goes home
		w.battle.turn += FreeTowns.QUIET + 1
		FreeTowns.answer(w, side)
		assert_eq(w.state.arms.help.size(), 0)
		assert_eq(w.battle.side_units("N").size(), n)
		assert_eq(T.invariants(w.battle), [])

func test_a_general_with_no_capital_left_waits() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		w.cap_town(side).cap = false
		w.state["cap" + side] = -1
		w.state.generalDown[side] = 1
		if w.cap_cell(side) != null: pending("the seat is still found"); return
		w._general_back(side)
		assert_eq(int(w.state.generalDown[side]), 1, side)
