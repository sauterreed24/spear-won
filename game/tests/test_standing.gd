extends GutTest
## Standing orders: what a company does in War when it is given no order of its own, and that the game says so beforehand.

func _war(size := "m", seed_v := 11) -> Battle:
	var b := War.create("mac", "car", size, 1.0, seed_v)
	b.auto = true
	b.start()
	for u in b.units.duplicate(): if not u.hero and u.boss == "" and u.side != "N": b.remove_unit(u)
	b.scenario.state.will = Will.fresh()
	b.events.clear()
	return b

func _w(b: Battle) -> War: return b.scenario

## a free town with militia in it, and open ground round it
func _town(b: Battle) -> Dictionary:
	return _w(b).towns_of("N").filter(func(t: Dictionary) -> bool: return b.unit_at(_w(b).cell(t)) != null and _round(b, _w(b).cell(t), 2).size() > 3)[0]

func _round(b: Battle, c: Cell, n: int) -> Array:
	return b.map.within(c, n).filter(func(h: Cell) -> bool: return HexMap.dist(h, c) == n and h.cost() < 99 and not h.edge and h.t != "town" and b.unit_at(h) == null)

func _put(b: Battle, kind: String, c: Cell, side := "A", o := {}) -> Unit:
	return b.mk_unit(kind, side, c.q, c.r, o.merged({"fac": _w(b).fac_of(side)}))

func _hero_at(b: Battle, c: Cell) -> void: b.place_unit(b.hero_of("A"), c)

func test_everybody_starts_with_the_army() -> void:
	var b := War.create("mac", "car", "m", 1.0, 3)
	for u in b.side_units("A"): if not u.hero: assert_eq(Standing.of(u), "with")
	var w := _w(b)
	w.state.gold.A = 5000
	var before := b.side_units("A").map(func(u: Unit) -> int: return u.id)
	var t := w.cap_town("A")
	w.recruit("A", t, w.recruitable("mac", w.bld(t), t, "A")[0])
	for u in b.side_units("A"): if not u.id in before: assert_eq(u.order, "with", "and so does whoever is raised")

func test_horse_never_charges_a_militia_by_itself() -> void:
	var b := _war()
	var t := _town(b)
	var c := _w(b).cell(t)
	var spots := _round(b, c, 2)
	_hero_at(b, spots[0])
	var u := _put(b, "companion", spots[1])
	var militia := b.unit_at(c)
	assert_eq(Standing.will_do(b, u).strike, -1)
	b.end_player_turn()
	assert_eq(militia.hp, militia.maxhp)
	# once you have struck them yourself it joins in, if that pays
	assert_false(Standing.may_strike(b, "with", militia))
	t.hit = b.turn
	assert_true(Standing.may_strike(b, "with", militia))
	b.turn += Standing.FRESH + 1
	assert_false(Standing.may_strike(b, "with", militia), "and forgets it after a while")

func test_your_own_blow_is_what_opens_it() -> void:
	var b := _war()
	var t := _town(b)
	var c := _w(b).cell(t)
	var u := _put(b, "phalanx", _round(b, c, 1)[0])
	assert_eq(b.phase, "player")
	assert_true(b.order_attack(u, b.unit_at(c), b.hex_of(u)))
	assert_true(t.has("hit"))

func test_a_courted_town_is_left_alone_by_everybody() -> void:
	var b := _war()
	var t := _town(b)
	var c := _w(b).cell(t)
	t.env.A = 1; t.fav.A = 30
	var spots := _round(b, c, 2)
	_hero_at(b, spots[0])
	var u := _put(b, "companion", spots[1])
	var militia := b.unit_at(c)
	Standing.give(b, u, "advance")
	assert_ne(Standing.will_do(b, u).strike, militia.id)
	b.end_player_turn()
	assert_eq(militia.hp, militia.maxhp)
	assert_eq(int(t.fav.A) >= 30, true, "and the goodwill is still there")

func test_go_at_them_goes_at_them() -> void:
	var b := _war()
	var t := _town(b)
	var c := _w(b).cell(t)
	var spots := _round(b, c, 2)
	var u := _put(b, "hypaspist", spots[1])
	Standing.give(b, u, "advance")
	var say := Standing.will_do(b, u)
	assert_ne(say.strike, -1)
	assert_eq(b.unit_by_id(say.strike).side, "N")

func test_stone_throwers_never_roll_out_alone() -> void:
	var b := _war()
	var cap := _w(b).cap_cell("A")
	_hero_at(b, _round(b, cap, 1)[0])
	var u := _put(b, "lithobolos", _round(b, cap, 1)[0])
	_put(b, "libyan", _round(b, cap, 8)[0], "B")
	for i in 3:
		b.end_player_turn()
		if not u.alive(): break
		assert_lte(HexMap.dist(u, b.hero_of("A")), Standing.KEEP + 1)

func test_nobody_leaves_a_town_of_ours_empty() -> void:
	var b := _war()
	var w := _w(b)
	var cap := w.cap_cell("A")
	if b.unit_at(cap): b.place_unit(b.unit_at(cap), T._free_cell_near(b, w.cap_cell("B")))
	var u := _put(b, "hypaspist", cap)
	_hero_at(b, _round(b, cap, 6)[0])
	b.end_player_turn()
	assert_eq(b.hex_of(u), cap)

func test_they_close_up_on_the_general() -> void:
	var b := _war()
	var cap := _w(b).cap_cell("A")
	_hero_at(b, _round(b, cap, 6)[0])
	var u := _put(b, "phalanx", _round(b, cap, 1)[0])
	var d := HexMap.dist(u, b.hero_of("A"))
	b.end_player_turn()
	assert_lt(HexMap.dist(u, b.hero_of("A")), d)

func test_hold_stands_and_strikes_only_when_it_pays() -> void:
	var b := _war()
	var cap := _w(b).cap_cell("A")
	var at: Cell = _round(b, cap, 5)[0]
	var u := _put(b, "hypaspist", at)
	Standing.give(b, u, "hold")
	var next: Array = b.map.neighbors(at).filter(func(h: Cell) -> bool: return h.cost() < 99 and b.unit_at(h) == null)
	var foe := _put(b, "agrianian", next[0], "B")
	var say := Standing.will_do(b, u)
	assert_eq(say.go, at)
	assert_eq(say.strike, foe.id)
	u.hp = 6.0
	b.remove_unit(foe)
	var hard := _put(b, "libyan", next[0], "B")
	assert_eq(Standing.will_do(b, u), {"go": at, "strike": -1}, "it won't throw its last men away on %s" % hard.name)

func test_it_draws_no_die_to_say_what_it_will_do() -> void:
	var b := War.create("rom", "car", "m", 1.0, 5)
	b.auto = true
	b.start()
	var before: Variant = b.rng.state
	var was := b.side_units("A").map(func(u: Unit) -> Array: return [u.id, u.q, u.r])
	for u in b.side_units("A"): Standing.will_do(b, u)
	assert_eq(b.rng.state, before)
	assert_eq(b.side_units("A").map(func(u: Unit) -> Array: return [u.id, u.q, u.r]), was)
	assert_eq(T.invariants(b), [])

## the promise: where it says it will go is where it goes, and whom it says it will strike it strikes
func test_what_it_says_is_what_it_does() -> void:
	var said := 0
	var struck := 0
	var told := 0
	for seed_v in [3, 7, 12]:
		var b := War.create("mac", "rom", "m", 1.0, seed_v)
		b.auto = true
		b.start()
		var bot := WarBot.new(b)
		for i in 9:
			bot.turn()
			if b.over: break
			for u in b.side_units("A"): if u.id % 5 == 0 and not u.hero and Standing.of(u) == "with": Standing.give(b, u, "hold" if u.id % 2 else "advance")
			var plan := Standing.plan(b).duplicate(true)
			b.events.clear()
			b.end_player_turn()
			var hit := {}
			for e: Dictionary in b.events: if e.e == "strike" and not e.counter and not hit.has(e.a): hit[e.a] = e.d
			for id: int in plan:
				said += 1
				if plan[id].strike < 0: continue
				told += 1
				if hit.get(id, -1) == plan[id].strike: struck += 1
			if b.over: break
	assert_gt(said, 60)
	assert_gt(told, 3)
	# (a blow before it can kill its man first or open a better one, and then it thinks again)
	assert_gte(struck, int(told * 0.7), "%d of %d blows as told" % [struck, told])
	gut.p("%d told of, %d blows, %d as told" % [said, told, struck])

## the general has gone ahead to four hexes from a town of his with one company of foot in it, and our only archers are behind him
func test_the_only_archers_do_not_walk_up_to_a_wall_alone() -> void:
	var towns := 0
	for seed_v in range(1, 9):
		var b := War.create("mac", ["car", "rom", "syr"][seed_v % 3], "m", 1.0, seed_v)
		b.auto = true
		b.start()
		var w := b.scenario as War
		for t: Dictionary in w.state.towns:
			var c := w.cell(t)
			var fit := func(x: Cell, d: int) -> bool: return HexMap.dist(x, c) == d and x.cost() <= 2 and not x.edge and not x.water() and x.t != "town"
			var gs := b.map.within(c, 4).filter(func(x: Cell) -> bool: return fit.call(x, 4))
			if t.side != "B" or gs.is_empty(): continue
			var at := b.map.within(gs[0], 2).filter(func(x: Cell) -> bool: return fit.call(x, 6))
			if at.is_empty(): continue
			for u in b.units.duplicate(): if not u.hero and HexMap.dist(u, c) <= 14 or u.side == "A" and not u.hero: b.remove_unit(u)
			b.place_unit(b.hero_of("A"), gs[0])
			var u := b.mk_unit("archer", "A", at[0].q, at[0].r)
			b.mk_unit("libyan", "B", c.q, c.r)
			b._look_again()
			towns += 1
			var what := Standing.will_do(b, u)
			assert_eq(what.strike, -1)
			assert_gte(HexMap.dist(what.go, c), 4, "seed %d: not into bowshot of the wall" % seed_v)
			break
	assert_gt(towns, 4)

## on the screen they are asked one at a time, with pictures drawn in between. It has to come to the same thing
func test_asked_slowly_they_say_the_same() -> void:
	var many := 0
	var pauses := [0]
	for seed_v in [4, 9]:
		var b := War.create("mac", "car", "m", 1.0, seed_v)
		b.auto = true
		b.start()
		var bot := WarBot.new(b)
		for i in 10:
			for u in b.side_units("A"): if u.id % 4 == 0 and not u.hero: Standing.give(b, u, "advance")
			b.standing = []
			b._look_again()
			var fast: Dictionary = Standing.plan(b).duplicate(true)
			var stood := JSON.stringify(b.to_dict())
			b.standing = []
			b.breathe = func() -> void:
				pauses[0] += 1
				assert_eq(JSON.stringify(b.to_dict()), stood, "between two of them everybody stands where he does")
				b.threats(b.side_units("A")[0])      # somebody else thinks in the meantime
			assert_true(await Standing.plan_slowly(b))
			b.breathe = Callable()
			assert_eq(b.standing[1], fast)
			many += fast.size()
			b.standing = []
			b.breathe = func() -> void: pass
			if fast.size(): assert_false(await Standing.plan_slowly(b, func() -> bool: return true), "nobody wants it any more")
			assert_eq(JSON.stringify(b.to_dict()), stood)
			b.breathe = Callable()
			bot.turn()
			if not b.over: b.end_player_turn()
			if b.over: break
	assert_gt(many, 40)
	assert_eq(pauses[0], many)

func test_the_order_is_kept_and_undone_with_a_save() -> void:
	var b := _war()
	var u := _put(b, "hypaspist", _round(b, _w(b).cap_cell("A"), 2)[0])
	Standing.give(b, u, "hold")
	assert_eq(b.events.back().e, "order")
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(Standing.of(z.unit_by_id(u.id)), "hold")
	assert_eq(Standing.will_do(z, z.unit_by_id(u.id)).go.i, Standing.will_do(b, u).go.i)

func test_an_old_save_gets_the_new_orders() -> void:
	var b := _war()
	var c := _w(b).cap_cell("A")
	var x := _put(b, "hypaspist", _round(b, c, 2)[0])
	var y := _put(b, "agrianian", _round(b, c, 2)[0])
	x.order = "follow"; y.order = "hold"
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	d.scenario_state.erase("orders")
	var z := Battle.from_dict(d)
	assert_eq(z.unit_by_id(x.id).order, "with")
	assert_eq(z.unit_by_id(y.id).order, "hold")

func test_story_battles_have_nothing_to_do_with_it() -> void:
	var b := T.beach()
	assert_false(Standing.on(b))
	var was := b.side_units("A")[1].order
	Standing.give(b, b.side_units("A")[1], "hold")
	assert_eq(b.side_units("A")[1].order, was)

# ------------------------------------------------------------------ staying alive

## six of his four hexes off, coming on
func _advancing(b: Battle, c: Cell) -> void:
	for u in b.side_units("B"): b.remove_unit(u)
	var spots := _round(b, c, 4)
	for i in 6: _put(b, "hoplite", spots[0] if i == 0 else b.free_near(spots[0]) if b.free_near(spots[0]) else T._free_cell_near(b, spots[0]), "B")

func test_a_shooter_keeps_behind_the_line_and_goes_nowhere_without_one() -> void:
	for lined in [false, true]:
		var b := _war()
		for u in b.side_units("A"): if not u.hero: b.remove_unit(u)
		var c := b.hex_of(b.hero_of("A"))
		_advancing(b, c)
		var u := _put(b, "slinger", _round(b, c, 1)[0])
		if lined: for h: Cell in _round(b, c, 2).slice(0, 4): _put(b, "phalanx", h)
		var what := Standing.will_do(b, u)
		var there: Cell = what.go
		var n: int = b.threats(u).get(there.i, 0)
		var safest := 99
		for x: Dictionary in b.move_range(u).values(): safest = mini(safest, b.threats(u).get(x.h.i, 0))
		if n >= 2 and not lined: assert_eq(n, safest, "only if there's nowhere better to run to")
		if not lined: assert_eq(what.strike, -1 if n >= 2 else what.strike)
		if lined and what.strike >= 0 and n >= 2: assert_true(Standing._behind(b, u, there))
	pass_test("")

func test_a_company_cut_to_pieces_falls_back_and_does_what_it_said() -> void:
	var b := _war()
	for u in b.side_units("A"): if not u.hero: b.remove_unit(u)
	var c := b.hex_of(b.hero_of("A"))
	_advancing(b, c)
	var u := _put(b, "phalanx", _round(b, c, 1)[0])
	u.hp = 8
	var before: int = b.threats(u).get(b.hex_of(u).i, 0)
	var what := Standing.will_do(b, u)
	assert_lte(int(b.threats(u).get(what.go.i, 0)), before)
	if what.strike < 0: assert_eq(what.go, Standing.will_do(b, u).go)
	Standing.act(b, u, what)
	assert_eq(b.hex_of(u), what.go)

func test_a_free_towns_militia_is_not_the_fight_he_is_in() -> void:
	var b := _war()
	var w := b.scenario as War
	for u in b.side_units("A"): if not u.hero: b.remove_unit(u)
	var t: Dictionary = w.towns_of("N").filter(func(x: Dictionary) -> bool: return b.unit_at(w.cell(x)) != null)[0]
	var u := _put(b, "phalanx", _round(b, w.cell(t), 1).filter(func(h: Cell) -> bool: return b.unit_at(h) == null and h.cost() < 99)[0])
	assert_false(Standing._fighting(b, u))
	var foe := b.side_units("B")[0]
	for h: Cell in _round(b, b.hex_of(u), 1):
		if b.unit_at(h) or h.cost() >= 99: continue
		b.place_unit(foe, h)
		break
	assert_true(Standing._fighting(b, u))
