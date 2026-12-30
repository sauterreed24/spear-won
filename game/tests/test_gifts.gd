extends GutTest
## The one thing each town has: it works for whoever holds the town, him included, and sleeps while the town is besieged,
## restless, cut off or free. And what each shore gives Macedon.

func before_all() -> void: Fall.only = "spare"      # nobody burns a town here or gives it back
func after_all() -> void: Fall.only = ""
func after_each() -> void: Landing.by_itself = true

func _war(pfac := "syr", foe := "car", size := "m", seed_value := 21) -> Battle:
	var b := War.create(pfac, foe, size, 1.0, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	var w := b.scenario as War
	w.state.gold.A = 900
	w.state.gold.B = 900
	b.weather = "clear"
	return b

## this side holds a town of that name. If it wasn't dealt, another takes the name, on the coast or inland as asked
func _give(w: War, town: String, side: String, coast: Variant = null) -> Dictionary:
	var t := {}
	for x: Dictionary in w.state.towns: if x.name == town: t = x
	if t.is_empty():
		for x: Dictionary in w.state.towns:
			if x.side == "N" and not x.name in Gifts.GREAT and (coast == null or w.is_coast(w.cell(x)) == coast): t = x; break
		if t.is_empty():
			for x: Dictionary in w.state.towns: if x.side == "N" and (coast == null or w.is_coast(w.cell(x)) == coast): t = x; break
		assert_false(t.is_empty(), "a town to call " + town)
		t.name = town
	t.side = side; t.own = w.fac_of(side); t.unrest = 0; t.siege = {}
	var u := w.battle.unit_at(w.cell(t))
	if u and u.side == "N": w.battle.remove_unit(u)
	Gifts.refresh(w)
	return t

## a company of this side at that distance from a hex, on ground that is levelled for it
func _put(w: War, side: String, from: Cell, d: int, kind := "libyan") -> Unit:
	for h in w.battle.map.cells:
		if HexMap.dist(h, from) != d or h.t in ["town", "sea"] or w.battle.unit_at(h): continue
		h.t = "plain"
		return w.battle.mk_unit(kind, side, h.q, h.r, {"fac": w.fac_of(side)})
	return null

## `works` is true while the town is awake and false in every state that puts a gift to sleep
func _sleeps(w: War, t: Dictionary, works: Callable, stands_in_a_siege := false) -> void:
	var side: String = t.side
	var foe := "B" if side == "A" else "A"
	assert_true(works.call(), "%s works for %s" % [t.name, side])
	t.unrest = 1; Gifts.refresh(w)
	assert_false(works.call(), "%s sleeps while restless" % t.name)
	assert_ne(Gifts.asleep(w, t), "")
	t.unrest = 0; t.siege = {"side": foe, "left": 2}; Gifts.refresh(w)
	assert_eq(works.call(), stands_in_a_siege, "%s in a siege" % t.name)
	t.siege = {}
	var links: Array = w.state.links
	if not t.cap:
		w.state.links = []; Gifts.refresh(w)
		assert_false(works.call(), "%s sleeps while cut off" % t.name)
		w.state.links = links
	t.side = "N"; Gifts.refresh(w)
	assert_false(works.call(), "a free %s helps nobody" % t.name)
	t.side = side; Gifts.refresh(w)
	assert_true(works.call(), "%s wakes" % t.name)
	assert_eq(Gifts.asleep(w, t), "")

func test_every_town_has_words_and_a_picture_of_its_own() -> void:
	var icons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	var seen := {}
	for p: Array in War.PLACES:
		assert_ne(Gifts.line(p[0]), "", p[0])
		assert_eq(Gifts.icon(p[0]), Icons.of_town(p[0]))
		assert_true(icons.has(Gifts.icon(p[0])), "%s: no picture %s" % [p[0], Gifts.icon(p[0])])
		assert_false(seen.has(Gifts.icon(p[0])), "%s: the same picture as %s" % [p[0], seen.get(Gifts.icon(p[0]))])
		seen[Gifts.icon(p[0])] = p[0]
	assert_eq(seen.size(), Gifts.TOWNS.size())
	assert_eq(Gifts.line("Pella Nea") + Gifts.icon("Pella Nea"), "", "a new city has none")

## Gela's is Peace's to use and Kentoripa's is Scheme's. They ask has() like everybody
func test_has_says_who_holds_it_awake() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		for town: String in ["Gela", "Kentoripa"]:
			var t := _give(w, town, side)
			_sleeps(w, t, func() -> bool: return Gifts.has(w, side, town))
			assert_false(Gifts.has(w, "B" if side == "A" else "A", town))
		assert_false(Gifts.has(w, "N", "Gela"))

func test_worth_puts_a_price_on_a_town() -> void:
	var w := _war().scenario as War
	var t := _give(w, "Henna", "A")
	var small := Gifts.worth(w, "A", t)
	t.name = "Herbita"; Gifts.refresh(w)
	assert_eq(small - Gifts.worth(w, "A", t), Gifts.WORTH_GREAT - Gifts.WORTH)
	assert_eq(Gifts.worth(w, "A", t), w.town_income(t, "A") + Gifts.WORTH + (Gifts.WORTH_COAST if w.is_coast(w.cell(t)) else 0))

# ------------------------------------------------------------------ the great eight

func test_akragas_raises_riders() -> void:
	for x: Array in [["mac", ["prodromoi", "companion"]], ["car", ["numidian", "punicCav"]], ["rom", ["equites"]], ["syr", ["syrcav"]]]:
		for side: String in ["A", "B"]:
			var other := "car" if x[0] != "car" else "rom"
			var b := _war(x[0] if side == "A" else other, other if side == "A" else x[0])
			var w := b.scenario as War
			var t := _give(w, "Akragas", side)
			w.bld(t).stables = 0
			var can := func() -> bool: return x[1].all(func(k: String) -> bool: return k in w.recruitable(x[0], w.bld(t), t, side))
			_sleeps(w, t, can)
			var k: String = x[1][0]
			assert_eq(w.unit_cost(k, x[0], w.bld(t), side, t), Battle.jround(float(DB.unit(k).cost) * Gifts.HORSES_K))
			var foot: String = War.UNITS[x[0]][0][0]
			assert_eq(w.unit_cost(foot, x[0], w.bld(t), side, t), w.unit_cost(foot, x[0], w.bld(t), side), "foot costs what it did")
			var u := w.recruit(side, t, k)
			var elsewhere := w.recruit(side, t, foot)
			assert_eq(u.lvl - elsewhere.lvl, Gifts.HORSES_LVL)
			assert_eq(w.recruitable(x[0], w.bld(w.cap_town(side)), w.cap_town(side), side).has(x[1].back()), false, "only there")

func test_henna_feeds_everybody() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var t := _give(w, "Henna", side)
		var far: Unit = null
		for h in w.battle.map.cells:
			if h.cost() < 99 and h.t != "town" and not w.battle.unit_at(h) and w.towns_of(side).all(func(x: Dictionary) -> bool: return HexMap.dist(w.cell(x), h) > War.SUPPLY_R): far = w.battle.mk_unit("libyan", side, h.q, h.r); break
		assert_not_null(far)
		_sleeps(w, t, func() -> bool: return w.supplied(far))

func test_syracuse_builds_engines() -> void:
	for x: Array in [["mac", "car"], ["car", "rom"]]:
		var w := _war(x[0], x[1]).scenario as War
		var t := _give(w, "Syracuse", "A")
		w.bld(t).workshop = 0
		_sleeps(w, t, func() -> bool: return "lithobolos" in w.recruitable(x[0], w.bld(t), t, "A"))
		assert_eq(w.unit_cost("lithobolos", x[0], w.bld(t), "A", t), Battle.jround(DB.unit("lithobolos").cost * Gifts.ENGINES_K))
		assert_eq(w.can_recruit(t, "lithobolos"), "")
		assert_eq(w.recruit("A", t, "lithobolos").t, "lithobolos")

func test_panormus_sends_ships_quickly_and_for_nothing() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Panormus", "A", true)
	var c := w.cell(t)
	var u := b.mk_unit("hoplite", "A", c.q, c.r)
	_sleeps(w, t, func() -> bool: return Sea.fare(u, w) == 0)
	var far := -1
	var ways := Sea.landings(w, u)
	for i: int in ways:
		assert_eq(ways[i].turns, 1)
		if ways[i].path.size() > Sea.SPEED: far = i
	assert_gt(far, -1, "even the far shores")
	w.state.gold.A = 0
	assert_true(Sea.embark(w, u, far))
	assert_eq(w.gold("A"), 0)

func test_messana_shuts_the_strait_and_takes_tolls() -> void:
	for side: String in ["A", "B"]:
		var b := _war("syr" if side == "B" else "mac", "car" if side == "B" else "car", "l")
		var w := b.scenario as War
		var foe := "B" if side == "A" else "A"
		var t := _give(w, "Messana", side)
		var c := w.cell(t)
		# a port of the other side that sees the strait
		var port := {}
		for x: Dictionary in w.state.towns:
			if x.name != "Messana" and w.is_coast(w.cell(x)) and not x.cap and (port.is_empty() or HexMap.dist(w.cell(x), c) < HexMap.dist(w.cell(port), c)): port = x
		port.side = foe
		Gifts.refresh(w)
		var h := w.cell(port)
		var u := b.unit_at(h)
		if u: b.remove_unit(u)
		u = b.mk_unit("libyan", foe, h.q, h.r)
		var through := func() -> bool: return Sea.landings(w, u).values().any(func(y: Dictionary) -> bool: return y.path.any(func(i: int) -> bool: return HexMap.dist(b.map.cells[i], c) <= Gifts.STRAIT))
		_sleeps(w, t, func() -> bool: return not through.call())
		var mine := b.mk_unit("libyan", side, w._spots(c)[0].q, w._spots(c)[0].r)
		assert_true(Sea.landings(w, mine).values().any(func(y: Dictionary) -> bool: return HexMap.dist(b.map.cells[y.path[0]], c) <= Gifts.STRAIT), "his own ships come and go")
		var paid := w.town_income(t)
		t.name = "Zankle"; Gifts.refresh(w)
		assert_eq(paid - w.town_income(t), Gifts.STRAIT_PAY)
		assert_eq(Gifts.worth(w, foe, port) > 0, true)

func test_a_port_inside_the_strait_is_shut_in() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Messana", "B")
	# the nearest coast town of ours is put a hex from it, for the test
	var near: Cell = w._spots(w.cell(t), 6).filter(w.is_coast)[0]
	var u := b.mk_unit("hoplite", "A", near.q, near.r)
	var port := w._new_town(near, "Test", "A", "greek")
	w.state.towns.append(port); w._by_i[near.i] = port; w.state.bld[str(near.i)] = {}
	Gifts.refresh(w)
	assert_eq(Sea.why_not(w, u), "Messana has shut the strait")
	assert_eq(Sea.landings(w, u), {})
	t.unrest = 1; Gifts.refresh(w)
	assert_ne(Sea.why_not(w, u), "Messana has shut the strait")

func test_himera_heals() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var t := _give(w, "Himera", side)
		var c := w.cell(t)
		var u := _put(w, side, c, 1)
		_sleeps(w, t, func() -> bool: return w.cell_heal(u, w.battle.hex_of(u)) == Gifts.SPRINGS)
		assert_eq(w.cell_heal(u, c), Gifts.SPRINGS, "and in the town the same")
		var foe := _put(w, "B" if side == "A" else "A", c, 1)
		assert_eq(w.cell_heal(foe, w.battle.hex_of(foe)), w.battle.hex_of(foe).heal(), "not theirs")

func test_segesta_pays_the_first_who_takes_it() -> void:
	for x: Array in [["A", false], ["A", true], ["B", false]]:
		var b := _war()
		var w := b.scenario as War
		var t := _give(w, "Segesta", "N")
		var c := w.cell(t)
		w.state.gifts.borrowed = x[1]
		w.bld(t).walls = 0
		var had := w.gold(x[0])
		var u := b.mk_unit("libyan", x[0], c.q, c.r)
		w.on_move(u, c)
		assert_eq(t.side, x[0])
		assert_eq(w.gold(x[0]) - had, Gifts.SILVER_BORROWED if x[1] else Gifts.SILVER)
		assert_eq(w.state.gifts.got, {"Segesta": x[0]})
		had = w.gold(x[0])
		t.side = "N"
		w.join_town(t, x[0])
		assert_eq(w.gold(x[0]), had, "once")

func test_an_envoy_counts_the_silver_first() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Segesta", "N")
	assert_eq(Gifts.count(w), "")
	var h := b.hero_of("A")
	b.place_unit(h, w._spots(w.cell(t))[0])
	assert_true(w.send_envoys(h, t))
	assert_true("600" in Gifts.count(w) if w.state.gifts.borrowed else "3,000" in Gifts.count(w))
	w.join_town(t, "A")
	assert_eq(Gifts.count(w), "", "nothing left to count")

func test_the_silver_is_borrowed_one_war_in_three() -> void:
	var n := 0
	for s in 90: if (War.create("mac", "car", "s", 1.0, 1 + s * 7).scenario as War).state.gifts.borrowed: n += 1
	gut.p("borrowed in %d wars of 90" % n)
	assert_between(n, 18, 42)

func test_lilybaeum_takes_longer_to_starve_out() -> void:
	var b := _war("syr", "car")
	var w := b.scenario as War
	var t := w.cap_town("B")
	assert_eq(t.name, "Lilybaeum")
	var c := w.cell(t)
	for u in b.side_units("B"): b.remove_unit(u)
	var u := b.mk_unit("hoplite", "A", c.q, c.r)
	b.mk_unit("lithobolos", "A", w._spots(c)[0].q, w._spots(c)[0].r)
	w.on_move(u, c)
	assert_eq(t.siege.left, w.bld(t).walls + 1 + Gifts.DITCH)
	var left: int = t.siege.left
	await w.on_turn(2, "A")
	assert_eq(t.siege.left, left - 1, "the engine is no help")
	t.siege = {}; t.unrest = 1; Gifts.refresh(w)
	w.on_move(u, c)
	assert_eq(t.siege.left, w.bld(t).walls + 1, "not while it's restless")
	assert_true(Gifts.engines_count(w, t))

# ------------------------------------------------------------------ the rest of the table

func test_selinus_builds_cheaper_everywhere() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var t := _give(w, "Selinus", side)
		var cap := w.cap_town(side)
		var full := w.bld_cost("market", 1, w.fac_of(side))
		_sleeps(w, t, func() -> bool: return w.bld_cost("market", 1, w.fac_of(side), side, cap) == Battle.jround(full * Gifts.QUARRIES_K))

func test_katane_keeps_towns_quiet() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Katane", "A")
	_sleeps(w, t, func() -> bool: return Gifts.unrest(w, "A", w.cap_town("B"), 3) == 0)
	var free: Dictionary = w.towns_of("N").filter(func(x: Dictionary) -> bool: return War._i(w.bld(x).walls) == 0)[0]
	var c := w.cell(free)
	b.remove_unit(b.unit_at(c))
	w.on_move(b.mk_unit("hoplite", "A", c.q, c.r), c)
	assert_eq([free.side, free.unrest], ["A", 0])

func test_leontini_halves_the_envoys() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var t := _give(w, "Leontini", side)
		var free: Dictionary = w.towns_of("N")[0]
		_sleeps(w, t, func() -> bool: return w.envoy_cost(free, side) == 25)
		assert_eq(w.envoy_cost(free, "B" if side == "A" else "A"), 50)

func test_tauromenion_stops_everybody_beside_it() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Tauromenion", "B")
	var c := w.cell(t)
	for u in b.units.duplicate(): if not u.hero: b.remove_unit(u)
	# light horse, whom nothing else stops
	var u := _put(w, "A", c, 2, "numidian")
	var beside: Array = b.map.neighbors(c).map(func(h: Cell) -> int: return h.i)
	var past := func() -> bool: return b.move_range(u).values().any(func(e: Dictionary) -> bool: return e.prev != null and e.prev.i in beside and e.prev != b.hex_of(u))
	_sleeps(w, t, func() -> bool: return not past.call())
	assert_true(b.move_range(u).keys().any(func(i: int) -> bool: return i in beside), "he can still get there")
	assert_eq(Gifts.stops(w, "B"), {}, "his own men walk past")

func test_kamarinas_marsh() -> void:
	for side: String in ["A", "B"]:
		var b := _war()
		var w := b.scenario as War
		var foe := "B" if side == "A" else "A"
		var t := _give(w, "Kamarina", side)
		var c := w.cell(t)
		var wet: Cell = w._spots(c)[0]
		wet.t = "marsh"
		var a := b.mk_unit("libyan", foe, wet.q, wet.r)
		if b.unit_at(c): b.remove_unit(b.unit_at(c))
		var d := b.mk_unit("libyan", side, c.q, c.r)
		var soft := func() -> bool: return b.calc(a, d, wet, false, false).mods.any(func(m: Array) -> bool: return m[0] == "Kamarina's marsh")
		_sleeps(w, t, soft)
		assert_false(b.calc(d, a, c, false, false).mods.any(func(m: Array) -> bool: return m[0] == "Kamarina's marsh"), "only going in")
		var paid := w.town_income(t)
		assert_false(Gifts.drain(w, foe))
		assert_true(Gifts.drain(w, side))
		assert_eq(w.town_income(t) - paid, Gifts.DRAINED_PAY)
		assert_false(soft.call(), "it's gone for good")
		assert_ne(Gifts.cant_drain(w, side), "")
		assert_false(Gifts.drain(w, side))

func test_the_marsh_is_on_the_map_wherever_kamarina_is() -> void:
	var seen := 0
	for s in 40:
		var w := War.create("car", "rom", "l", 1.0, 900 + s).scenario as War
		for t: Dictionary in w.state.towns:
			if t.name != "Kamarina": continue
			seen += 1
			assert_gt(w.battle.map.neighbors(w.cell(t)).filter(func(h: Cell) -> bool: return h.t == "marsh").size(), 0, "map %d" % (900 + s))
	assert_gt(seen, 0)

func test_morgantina_sends_wine() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Morgantina", "A")
	b.turn = 10
	var come := func() -> bool:
		w.state.gifts.wine = 0
		b.sup = {"kit": 0, "wine": 0, "pitch": 0}
		Gifts.turn(w, "A")
		return b.sup.wine == 1
	_sleeps(w, t, come)
	b.turn += Gifts.WINE_EVERY - 1; Gifts.turn(w, "A")
	assert_eq(b.sup.wine, 1, "not yet")
	b.turn += 1; Gifts.turn(w, "A")
	assert_eq(b.sup.wine, 2)
	b.sup.kit = Battle.SUP_MAX; b.turn += 9; Gifts.turn(w, "A")
	assert_eq(b.sup.wine, 2, "no room")
	b.sup.kit = 0; Gifts.turn(w, "A")
	assert_eq(b.sup.wine, 3, "it waited")
	# in his hands
	t.side = "B"; Gifts.refresh(w)
	var c := w.cell(t)
	var u := b.mk_unit("libyan", "B", c.q, c.r)
	u.mor = 20
	b.turn += 9; Gifts.turn(w, "B")
	assert_eq(u.mor, 20.0 + Gifts.WINE_HEART)
	assert_eq(b.sup.wine, 3)

func test_entella_hires_campanians_to_anybody() -> void:
	for x: Array in [["mac", "car"], ["car", "rom"], ["rom", "syr"], ["syr", "car"]]:
		var w := _war(x[0], x[1]).scenario as War
		var t := _give(w, "Entella", "A")
		w.bld(t).barracks = 0
		_sleeps(w, t, func() -> bool: return "campanian" in w.recruitable(x[0], w.bld(t), t, "A"))
		assert_eq(w.unit_cost("campanian", x[0], w.bld(t), "A", t), Gifts.CAMPANIANS)
		assert_eq(w.recruit("A", t, "campanian").t, "campanian")

func test_agyrion_starves_whoever_comes_near() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var foe := "B" if side == "A" else "A"
		var t := _give(w, "Agyrion", side)
		# his own town is right behind him
		var home := w._nearest_towns(w.cell(t), 1)[0] as Cell
		w.town_at(home).side = foe
		w.state.links.append([mini(t.i, w.cap_cell(side).i), maxi(t.i, w.cap_cell(side).i)])
		Gifts.refresh(w)
		var u := _put(w, foe, w.cell(t), 2)
		_sleeps(w, t, func() -> bool: return not w.supplied(u))
		assert_true(w.supplied(_put(w, side, w.cell(t), 1)))
		w.state.fed = {str(u.id): w.battle.turn + 1}
		assert_true(w.supplied(u), "bread from the ships")

func test_kale_akte_warms_the_inland_towns() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Kale Akte", "A")
	var inland: Dictionary = w.towns_of("N").filter(func(x: Dictionary) -> bool: return not w.is_coast(w.cell(x)))[0]
	var warm := func() -> bool:
		inland.fav.A = 0
		Gifts.turn(w, "A")
		return inland.fav.A == Gifts.SICELS
	_sleeps(w, t, warm)
	for x: Dictionary in w.towns_of("N"): if w.is_coast(w.cell(x)): assert_eq(int(x.fav.A), 0, x.name)
	inland.fav.A = 95
	Gifts.turn(w, "A")
	assert_eq(inland.side, "A", "it comes over")

func test_herbita_lets_any_company_found() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Herbita", "A")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	t.unrest = 1; Gifts.refresh(w)
	var full := w.found_cost("A")
	t.unrest = 0; Gifts.refresh(w)
	_sleeps(w, t, func() -> bool: return Gifts.founds(w, u) and w.found_cost("A") == Battle.jround(full * Gifts.FOUND_K))
	for h in b.map.cells: if w.can_found_at(h) and not b.unit_at(h): b.place_unit(u, h); break
	var n := w.held("A")
	assert_true(w.order_found(u))
	assert_eq(w.held("A"), n + 1)

func test_hippana_makes_hills_easy() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Hippana", "A")
	var hill: Cell = b.map.cells.filter(func(h: Cell) -> bool: return h.t == "hill")[0]
	var u := b.mk_unit("hoplite", "A", hill.q, hill.r)
	_sleeps(w, t, func() -> bool: return b.step_cost(u, hill) == DB.ter("plain").c)
	var cart := b.mk_unit("chariot", "A", hill.q, hill.r)
	assert_eq(b.step_cost(cart, hill), 99, "a chariot still can't")

func test_makella_raises_whoever_takes_it() -> void:
	for side: String in ["A", "B"]:
		var b := _war()
		var w := b.scenario as War
		var t := _give(w, "Makella", "N")
		w.bld(t).walls = 0
		var c := w.cell(t)
		var u := b.mk_unit("libyan", side, c.q, c.r, {"lvl": 2})
		w.on_move(u, c)
		assert_eq(u.lvl, 3)
		t.side = "N"; w.on_move(u, c)
		assert_eq(u.lvl, 3, "the first time only")

func test_heraclea_doubles_the_first_gift() -> void:
	for side: String in ["A", "B"]:
		var w := _war().scenario as War
		var t := _give(w, "Heraclea", side)
		var free: Dictionary = w.towns_of("N")[0]
		_sleeps(w, t, func() -> bool: return Gifts.goodwill(w, side, free, 30) == 60)
		free.env[side] = 1
		assert_eq(Gifts.goodwill(w, side, free, 30), 30, "only the first")

func test_solus_sees_landings() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Solus", "B", true)
	for u in b.side_units("B"): b.remove_unit(u)
	var to: Cell = b.map.cells.filter(func(h: Cell) -> bool: return w.is_coast(h) and h.cost() < 99 and h.t != "town" and not b.unit_at(h) and HexMap.dist(h, w.cell(t)) in [2, 3, 4])[0]
	var caught := func() -> bool:
		var u := b.mk_unit("hoplite", "A", to.q, to.r)
		b.units.erase(u); b.occ.erase(to.i)
		w.state.ships = [{"id": u.id, "side": "A", "unit": u.to_dict(), "path": [0], "turns": 1, "left": 1, "to": to.i, "loss": 0.0, "towns": [], "late": false}]
		Sea.turn(w, "A")
		var x := b.unit_by_id(u.id)
		b.remove_unit(x)
		return x.acted
	_sleeps(w, t, caught)

func test_thermae_opens_a_gate_once() -> void:
	for side: String in ["A", "B"]:
		var b := _war()
		var w := b.scenario as War
		var foe := "B" if side == "A" else "A"
		var t := _give(w, "Thermae", side)
		assert_eq(Gifts.gates(w, side), [], "nothing of his within reach")
		var near: Array = w._nearest_towns(w.cell(t), 3).map(w.town_at).filter(func(x: Dictionary) -> bool: return not x.cap)
		for x: Dictionary in near:
			x.side = foe
			w.bld(x).walls = 0
			if b.unit_at(w.cell(x)): b.remove_unit(b.unit_at(w.cell(x)))
		near[0].name = "Henna"
		Gifts.refresh(w)
		# with his towns all round it Thermae is cut off, and the roads are not what is being tried here
		w.state.links.append([mini(t.i, w.cap_cell(side).i), maxi(t.i, w.cap_cell(side).i)])
		Gifts.refresh(w)
		_sleeps(w, t, func() -> bool: return Gifts.gates(w, side).size() > 0)
		var best: Dictionary = Gifts.gates(w, side)[0]
		w.bld(best).walls = 1
		assert_false(best in Gifts.gates(w, side), "walls")
		w.bld(best).walls = 0
		var c := w.cell(best)
		var guard := b.mk_unit("libyan", foe, c.q, c.r)
		assert_false(best in Gifts.gates(w, side), "a guard")
		b.remove_unit(guard)
		var had := w.gold(side)
		if side == "A": assert_true(Gifts.buy_gate(w, "A", best))
		else: Gifts.turn(w, "B")
		assert_eq(best.side, side)
		assert_eq(had - w.gold(side), Gifts.GATE_COST)
		assert_eq(Gifts.gates(w, side), [], "once")

func test_halicyae_guards_itself() -> void:
	for side: String in ["A", "B"]:
		var b := _war()
		var w := b.scenario as War
		var t := _give(w, "Halicyae", "N")
		var c := w.cell(t)
		w.bld(t).walls = 0
		var u := b.mk_unit("libyan", side, c.q, c.r)
		w.on_move(u, c)
		t.unrest = 0; Gifts.refresh(w)
		b.place_unit(u, w._spots(c)[0])
		var from := b.turn
		for i in Gifts.MEN_BACK:
			assert_null(b.unit_at(c), "turn %d" % b.turn)
			b.turn += 1
			Gifts.turn(w, side)
		assert_eq(b.turn, from + Gifts.MEN_BACK)
		var men := b.unit_at(c)
		assert_not_null(men)
		assert_eq([men.t, men.side], ["militia", side])
		# marched away, they are still the town's only company
		b.place_unit(men, w._spots(c)[0])
		for i in 8: b.turn += 1; Gifts.turn(w, side)
		assert_null(b.unit_at(c))
		b.remove_unit(men)
		t.unrest = 1; Gifts.refresh(w)
		for i in 5: b.turn += 1; Gifts.turn(w, side)
		assert_null(b.unit_at(c), "asleep")
		t.unrest = 0; Gifts.refresh(w)
		Gifts.turn(w, side)
		assert_not_null(b.unit_at(c), "and awake again")
		assert_eq(T.invariants(b), [])

func test_only_foot_takes_iaitas() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Iaitas", "B", false)
	var c := w.cell(t)
	var horse := _put(w, "A", c, 1, "numidian")
	var foot := _put(w, "A", c, 1, "hoplite")
	var light := _put(w, "A", c, 2, "peltast")
	_sleeps(w, t, func() -> bool: return not Gifts.besieges(w, horse, t), true)
	assert_true(Gifts.besieges(w, foot, t) and Gifts.besieges(w, light, t))
	for walls in [0, 1]:
		w.bld(t).walls = walls
		w.on_move(horse, c)
		assert_eq([t.side, t.siege], ["B", {}])
	w.on_move(foot, c)
	assert_false(t.siege.is_empty())

func test_one_company_a_turn_down_the_causeway() -> void:
	for side: String in ["A", "B"]:
		var b := _war()
		var w := b.scenario as War
		var foe := "B" if side == "A" else "A"
		var t := _give(w, "Motya", side, false)
		var c := w.cell(t)
		if b.unit_at(c): b.remove_unit(b.unit_at(c))
		var d := b.mk_unit("libyan", side, c.q, c.r, {"lvl": 9})
		var first := _put(w, foe, c, 1)
		var second := _put(w, foe, c, 1)
		var can := func(u: Unit) -> bool: return d in b.targets_from(u, b.hex_of(u))
		assert_true(can.call(first) and can.call(second))
		b.attack(first, d)
		assert_true(can.call(first))
		_sleeps(w, t, func() -> bool: return not can.call(second))
		b.turn += 1
		assert_true(can.call(second), "until the next turn")

# ------------------------------------------------------------------ the shores

## Macedon ashore on that shore, on whichever size and against whichever enemy it's open
func _ashore(key: String, side := "A") -> War:
	for size: String in Landing.AT: for foe: String in Landing.AT[size]:
		if not Landing.AT[size][foe].has(key): continue
		Landing.by_itself = false
		var b := War.create("mac" if side == "A" else foe, foe if side == "A" else "mac", size, 1.0, 12)
		Landing.by_itself = true
		var w := b.scenario as War
		b.auto = true
		assert_true(Landing.land(w, key), key)
		return w
	return null

func test_what_the_shores_give_at_once() -> void:
	var plain := _ashore("kale")
	assert_eq(plain.gold("A"), 330)
	assert_eq(_ashore("pachynos").gold("A"), 430)
	assert_eq(int(plain.bld(plain.cap_town("A")).walls), 1)
	assert_eq(int(_ashore("selinus").bld(_ashore("selinus").cap_town("A")).walls), 2)
	var exiles := _ashore("leontini").battle.side_units("A").filter(func(u: Unit) -> bool: return u.t == "hoplite")
	assert_eq(exiles.size(), 1)
	assert_eq(exiles[0].lvl, 2)
	var w := _ashore("akragas")
	assert_eq([w.battle.sup.wine, w.battle.sup.kit], [3, 2])
	assert_eq(_ashore("akragas", "B").gold("B") - plain.gold("A"), Battle.jround(330 * 1.5) - 330 + 105, "he sells his")
	for side: String in ["A", "B"]:
		w = _ashore("heraclea", side)
		var warm: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return int(t.fav[side]) == Landing.WELCOME)
		assert_eq(warm.size(), Landing.WELCOME_N)
		var reach: int = warm.map(func(t: Dictionary) -> int: return HexMap.dist(w.cell(t), w.cap_cell(side))).max()
		for t: Dictionary in w.towns_of("N"): if not t in warm: assert_gte(HexMap.dist(w.cell(t), w.cap_cell(side)), reach)
	w = _ashore("kamarina")
	assert_eq(w.battle.map.neighbors(w.cap_cell("A")).filter(func(h: Cell) -> bool: return h.t == "marsh").size(), Gifts.MARSH_SIDES)

## those that last all war go with the court, and stop when there isn't one
func _moves(w: War, works: Callable) -> void:
	assert_true(works.call(), w.state.shore.key)
	assert_false(Gifts.shore(w, "B", w.state.shore.key))
	var old := w.cap_town("A")
	var free: Dictionary = w.towns_of("N").filter(func(t: Dictionary) -> bool: return not t.name in ["Messana", "Himera"])[0]
	free.side = "A"; free.own = "mac"
	var guard := w.battle.unit_at(w.cell(free))
	if guard: w.battle.remove_unit(guard)
	old.side = "B"
	w.move_court("A")
	assert_true(works.call(), "%s in the new capital" % w.state.shore.key)
	free.side = "B"
	w.move_court("A")
	assert_false(works.call(), "%s with no court" % w.state.shore.key)

func test_the_shores_that_last_all_war() -> void:
	var w := _ashore("naxos")
	_moves(w, func() -> bool: return w.cap_town("A").size() > 0 and w.bld_cost("market", 1, "mac", "A", w.cap_town("A")) == 67)
	var w2 := _ashore("eknomos")
	_moves(w2, func() -> bool: return w2.cap_town("A").size() > 0 and Gifts.pays(w2, "A", w2.cap_town("A")) == Gifts.FARMLAND)
	var w3 := _ashore("panormus")
	_moves(w3, func() -> bool: return w3.cap_town("A").size() > 0 and "iberian" in w3.recruitable("mac", {}, w3.cap_town("A"), "A") and "slinger" in w3.recruitable("mac", {}, w3.cap_town("A"), "A"))
	var w4 := _ashore("himera")
	_moves(w4, func() -> bool: return w4.cap_cell("A") != null and w4.cell_heal(w4.battle.hero_of("A"), w4.battle.map.neighbors(w4.cap_cell("A")).filter(func(h: Cell) -> bool: return h.cost() < 99 and h.heal() == 0)[0]) == Gifts.WARM)

func test_the_first_city_is_free_after_kale_akte() -> void:
	for side: String in ["A", "B"]:
		var w := _ashore("kale", side)
		assert_eq(w.found_cost(side), 0)
		assert_gt(w.found_cost("B" if side == "A" else "A"), 0)
		for h in w.battle.map.cells: if w.can_found_at(h) and not w.battle.unit_at(h): assert_true(w.found_city(side, h)); break
		assert_gt(w.found_cost(side), 0, "the first")

func test_ships_put_out_from_the_sickle_in_any_weather() -> void:
	var w := _ashore("drepana")
	var b := w.battle
	b.start()
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and Sea.port(w, x).get("cap", false) and not b.in_contact(x))[0]
	b.weather = "storm"
	w.state.gold.A = 0
	assert_eq(Sea.why_not(w, u), "")
	assert_eq(Sea.fare(u, w), 0)
	var ways := Sea.landings(w, u)
	var to: int = ways.keys().filter(func(i: int) -> bool: return ways[i].turns == 1)[0]
	assert_true(Sea.embark(w, u, to))
	Sea.turn(w, "A")
	assert_eq(Sea.ships(w), [], "the storm didn't hold them up")
	w.state.shore.side = "B"
	var v: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and Sea.port(w, x).get("cap", false))[0]
	assert_ne(Sea.why_not(w, v), "")

# ------------------------------------------------------------------ together

func test_gifts_come_through_a_save() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Kamarina", "A")
	Gifts.drain(w, "A")
	w.state.gifts.merge({"got": {"Segesta": "B"}, "counted": true, "wine": 7, "men": 12, "men_due": 9, "struck": [3, "B", 5]}, true)
	var w2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).scenario as War
	assert_eq(w2.state.gifts, w.state.gifts)
	assert_true(w2.state.gifts.wine is int)
	assert_true(Gifts.has(w2, "A", "Kamarina"), "worked out again on loading")
	assert_eq(w2.town_income(w2.town_at(w2.cell(t))), w.town_income(t))
	assert_false("memo" in JSON.stringify(b.to_dict()))

func test_gifts_change_as_the_war_does() -> void:
	var b := _war()
	var w := b.scenario as War
	var t := _give(w, "Henna", "N")
	var c := w.cell(t)
	w.bld(t).walls = 0
	w.on_move(b.mk_unit("hoplite", "A", c.q, c.r), c)
	assert_false(Gifts.has(w, "A", "Henna"), "restless at first")
	t.unrest = 1; t.capT = -1
	b.turn = 5
	await w.on_turn(5, "A")
	assert_true(Gifts.has(w, "A", "Henna"), "and then it settles")

func test_the_library_has_every_town_and_the_landing() -> void:
	var all: Array = LibraryScreen.data().entries
	for p: Array in War.PLACES:
		var about: Array = all.filter(func(e: Dictionary) -> bool: return e.cat == "places" and p[0] in e.t)
		assert_gt(about.size(), 0, p[0])
		if about.size(): assert_true("War mode" in about[0].pl, "%s says what it gives" % p[0])
	# what never happened is marked as made up
	for id: String in ["himera", "motya", "messana", "solus", "hippana", "thermae", "kentoripa", "landing", "postumius"]: assert_ne(LibraryScreen.entry(id).a, "", id)
	assert_false("hold Heraclea" in LibraryScreen.entry("macedon").pl, "Macedon has to choose a shore")
