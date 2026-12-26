extends GutTest
## Where Macedon can come ashore, and the towns dealt round those shores.

const SEATS := ["car", "rom", "syr"]
const SEEDS := 20

func after_each() -> void: Landing.by_itself = true

func _at_sea(foe: String, size: String, seed_value: int) -> War:
	Landing.by_itself = false
	var b := War.create("mac", foe, size, 1.0, seed_value)
	Landing.by_itself = true
	return b.scenario as War

## far enough from his seat, on open water, on ground anybody can stand on, clear of towns, with room for everyone, and
## joined to his seat by two roads that share no hex
func test_every_shore_is_legal_on_every_map() -> void:
	for size: String in War.SIZES:
		for foe: String in SEATS:
			var least := 99
			for sd in SEEDS:
				var w := _at_sea(foe, size, 100 + sd)
				var seat := w.cap_cell("B")
				var where := "%s v %s map %d" % [size, foe, 100 + sd]
				var offer := Landing.offer(w)
				least = mini(least, offer.size())
				for x: Dictionary in offer:
					var h: Cell = w.battle.map.cells[x.i]
					if h.cost() >= 99 or not w.is_coast(h): fail_test("%s: %s is no beach" % [where, x.key]); return
					for c: Cell in [h] + w.battle.map.neighbors(h):
						if c.t in ["mount", "river"] or (c.t == "marsh" and x.key != "kamarina"): fail_test("%s: %s isn't level" % [where, x.key]); return
					if HexMap.dist(h, seat) < Landing.FAR[size]: fail_test("%s: %s is too near" % [where, x.key]); return
					for t: Dictionary in w.state.towns:
						if HexMap.dist(w.cell(t), h) < Landing.TOWN_GAP: fail_test("%s: %s crowds %s" % [where, t.name, x.key]); return
					if w._spots(h, War.ARMY.mac.size()).size() < War.ARMY.mac.size(): fail_test("%s: no room at %s" % [where, x.key]); return
					if sd < 4 and _shut(w, h, seat): fail_test("%s: one company shuts %s away" % [where, x.key]); return
			assert_gte(least, 4, "%s v %s: shores to choose from" % [size, foe])

## is there a hex that everybody has to cross between these two
func _shut(w: War, a: Cell, z: Cell) -> bool:
	for gap: Cell in w.battle.map.cells:
		if gap == a or gap == z or gap.cost() >= 99: continue
		var seen := {z.i: true, gap.i: true}
		var open: Array[Cell] = [z]
		while open.size() and not seen.has(a.i):
			for n in w.battle.map.neighbors(open.pop_back()):
				if seen.has(n.i) or n.cost() >= 99: continue
				seen[n.i] = true
				open.append(n)
		if not seen.has(a.i): return true
	return false

func test_towns_are_dealt_with_room_between_them() -> void:
	for size: String in War.SIZES:
		for x: Array in [["mac", "car"], ["mac", "rom"], ["syr", "mac"], ["car", "rom"], ["rom", "syr"]]:
			for sd in 8:
				Landing.by_itself = false
				var w := War.create(x[0], x[1], size, 1.0, 300 + sd).scenario as War
				Landing.by_itself = true
				var want: int = War.SIZES[size][2]
				var n: int = w.state.towns.size()
				if n > want or n < want - (1 if size == "l" else 0): fail_test("%s %s map %d has %d towns" % [size, x, 300 + sd, n]); return
				for a: Dictionary in w.state.towns: for z: Dictionary in w.state.towns:
					if a != z and HexMap.dist(w.cell(a), w.cell(z)) < War.TOWN_GAP: fail_test("%s and %s are on top of each other" % [a.name, z.name]); return
				# a great town is on the map, or the one that stands in for it is
				for great: String in War.FIRST:
					var names: Array = w.state.towns.map(func(t: Dictionary) -> String: return t.name)
					if size != "s" and not great in names and not War.STAND_INS.get(great, []).any(func(s: String) -> bool: return s in names): fail_test("%s %s map %d has no %s" % [size, x, 300 + sd, great]); return
	pass_test("dealt")

func test_a_neighbour_sometimes_stands_in_for_a_great_town_and_never_for_a_seat() -> void:
	var n := {"s": 0, "m": 0}
	for size: String in n:
		for sd in 60:
			var w := _at_sea("car", size, 500 + sd)
			var names: Array = w.state.towns.map(func(t: Dictionary) -> String: return t.name)
			assert_true("Lilybaeum" in names)
			var swapped := 0
			for great: String in War.STAND_INS: if not great in names: swapped += 1
			assert_lte(swapped, 1)
			n[size] += swapped
	gut.p("stand-ins in 60 wars: %s" % n)
	assert_between(n.s, 18, 42, "one war in two on Small")
	assert_between(n.m, 10, 30, "one in three on Medium")

## before the landing there's nobody ashore and no capital, and neither the rules nor his turn minds
func test_a_war_with_macedon_still_at_sea() -> void:
	for x: Array in [["mac", "car"], ["rom", "mac"]]:
		Landing.by_itself = false
		var b := War.create(x[0], x[1], "m", 1.0, 5)
		Landing.by_itself = true
		var w := b.scenario as War
		var side: String = "A" if x[0] == "mac" else "B"
		assert_eq(w.state.landing.side, side)
		assert_eq(b.side_units(side).size(), 0)
		assert_null(w.cap_cell(side), "cells[-1] is a corner of the sea")
		assert_eq(w.cap_town(side), {})
		assert_ne(w.objective() + w.intro_text() + w.lose_text(), "")
		assert_eq(w.check(), "", "the war hasn't been lost before it has begun")
		for i in w.battle.map.cells.size():
			var c: Cell = b.map.cells[i]
			if c.col == b.map.cols - 1 or c.row == b.map.rows - 1: assert_eq(c.t, "sea", "no road was dug to the last cell of the map")
		b.auto = true
		b.start()
		w.state.pending = "merc"
		w.resolve_event(0)
		for i in 4: b.end_player_turn(); b.events.clear()
		assert_eq(b.turn, 5)
		assert_false(b.over)
		assert_eq(T.invariants(b), [])

func test_landing_founds_the_capital_and_puts_everyone_ashore() -> void:
	for side: String in ["A", "B"]:
		Landing.by_itself = false
		var b := War.create("mac" if side == "A" else "syr", "syr" if side == "A" else "mac", "m", 1.0, 9)
		Landing.by_itself = true
		var w := b.scenario as War
		var n: int = w.state.towns.size()
		assert_false(Landing.land(w, "naxos"), "not open against Syracuse")
		assert_true(Landing.land(w, "heraclea"))
		assert_eq(w.state.shore, {"side": side, "key": "heraclea"})
		assert_eq(w.state.landing, {})
		var t := w.cap_town(side)
		assert_eq(w.state.towns.size(), n + 1)
		assert_true(t.cap and t.side == side)
		assert_eq([int(w.bld(t).hall), int(w.bld(t).walls), int(w.bld(t).barracks)], [1, 1, 1])
		assert_eq(b.side_units(side).size(), 1 + War.ARMY.mac.size())
		assert_false(w.cut_off(t))
		assert_eq(w.state.links.filter(func(l: Array) -> bool: return int(t.i) in l).size(), 2, "roads to the two nearest towns")
		assert_false(Landing.land(w, "heraclea"), "only once")
		assert_eq(T.invariants(b), [])

# ------------------------------------------------------------------ Macedon lands on you

func _hunted(pfac := "car", seed_value := 9, size := "m") -> Battle:
	Landing.by_itself = false
	var b := War.create(pfac, "mac", size, 1.0, seed_value)
	Landing.by_itself = true
	b.auto = true
	return b

## the sails are seen on turn 1 with the shore named, and the army is ashore as Macedon's second turn begins
func test_the_sails_are_seen_and_then_they_land() -> void:
	for pfac: String in SEATS:
		var b := _hunted(pfac)
		var w := b.scenario as War
		b.start()
		var L: Dictionary = w.state.landing.duplicate(true)
		var seen: Array = b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "sails")
		assert_eq(seen.size(), 1)
		assert_eq([seen[0].i, seen[0].what], [L.i, "land"])
		assert_true(b.chron.any(func(c: Dictionary) -> bool: return Landing.SHORES[L.key].n in c.txt), "named")
		assert_eq(L.i, Landing.shores(w)[L.key])
		b.end_player_turn()
		assert_eq([b.turn, b.side_units("B").size()], [2, 0], "a turn to meet them or to take a town")
		assert_eq(w.check(), "")
		# the wait survives a save
		var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
		assert_eq((b2.scenario as War).state.landing, L)
		for x: Battle in [b, b2]:
			x.auto = true
			x.events.clear()
			x.end_player_turn()
			var wx := x.scenario as War
			assert_eq(wx.state.landing, {})
			assert_eq(wx.state.shore, {"side": "B", "key": L.key})
			assert_eq(wx.cap_cell("B").i, L.i)
			assert_eq(wx.cap_town("B").side, "B")
			assert_gte(x.side_units("B").size(), 1 + War.ARMY.mac.size())
			assert_eq(x.take_events().filter(func(e: Dictionary) -> bool: return e.e == "spear_in").size(), 1)
			assert_eq(T.invariants(x), [])
			for i in 4: x.end_player_turn()
			assert_true(x.over or x.turn == 7)

func test_men_who_land_beside_yours_are_shaken() -> void:
	var b := _hunted()
	var w := b.scenario as War
	b.start()
	var at: Cell = b.map.cells[w.state.landing.i]
	# one of yours stands on the very spot
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	b.place_unit(u, at)
	b.turn = 2
	Landing.turn(w)
	assert_ne(w.cap_cell("B").i, at.i, "the spear goes in beside it")
	assert_eq(HexMap.dist(w.cap_cell("B"), at), 1)
	assert_true(w.is_coast(w.cap_cell("B")))
	var shaken := 0
	for x in b.side_units("B"):
		var beside := HexMap.dist(x, u) == 1
		assert_eq(x.acted, beside, x.name)
		assert_almost_eq(x.mor, x.mor_max - (Landing.SHAKEN if beside else 0), 0.01)
		shaken += int(beside)
	assert_gt(shaken, 0)
	assert_eq(T.invariants(b), [])

func test_he_picks_among_the_three_shores_with_most_beside_them() -> void:
	var n := [0, 0, 0]
	for sd in 80:
		var w := _hunted("rom", 700 + sd, "s").scenario as War
		var best := Landing._by_worth(w, "B").map(func(x: Dictionary) -> String: return x.key)
		var k := best.find(w.state.landing.key)
		assert_between(k, 0, 2)
		if k < 0 or k > 2: return
		n[k] += 1
	gut.p("first, second and third choice in 80 wars: %s" % [n])
	for i in 3: assert_almost_eq(float(n[i]), 80 * Landing.LIKELY[i] / 100.0, 13.0)

func test_the_bot_likes_room_and_towns() -> void:
	var w := _at_sea("car", "l", 3)
	var pick := Landing.bot_pick(w)
	assert_true(Landing.shores(w).has(pick))
	# rob every other shore of what is near it, and it goes where the towns are
	for x: Dictionary in Landing.offer(w):
		assert_eq(x.gift, Landing.SHORES[x.key].gift)
		assert_eq(x.turns, ceili(HexMap.dist(w.battle.map.cells[x.i], w.cap_cell("B")) / 4.0))
		for t: Dictionary in x.near: assert_lte(HexMap.dist(w.cell(t), w.battle.map.cells[x.i]), Landing.NEAR)

## the screen bears a war in which nobody has landed yet
func test_a_war_opens_on_the_screen_with_macedon_at_sea() -> void:
	var b := _hunted("syr", 11, "s")
	var v := BattleView.new()
	add_child(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	b.start()
	b.take_events()
	for i in 3:
		v._end_turn()
		await get_tree().process_frame
		while v.busy: await get_tree().process_frame
	assert_eq(b.turn, 4)
	for u in b.side_units("B"): assert_true(v.nodes.has(u.id), "%s is on the field" % u.name)
	assert_gt(b.side_units("B").size(), 0)
	v.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
