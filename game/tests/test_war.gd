extends GutTest
## War for Sicily: saves, the bot at the four powers, the money against the web build's formulas, the
## enemy power's turns, and the ways a war ends (checks/warwin.js).

const FOE := {"mac": "car", "car": "mac", "rom": "syr", "syr": "rom"}

func _war(pfac: String, foe: String, seed_value: int, size := "m", diff := 1.0) -> Battle:
	var b := War.create(pfac, foe, size, diff, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _kill(b: Battle, u: Unit) -> void:
	u.hp = 0
	b.remove_unit(u)

# ------------------------------------------------------------------ saves

func test_war_save_round_trips_and_plays_on_the_same() -> void:
	var b := _war("mac", "car", 77)
	var bot := WarBot.new(b)
	for i in 5:
		if b.over: break
		bot.turn(); b.end_player_turn()
	var snap := b.to_dict()
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(snap)))
	b2.auto = true
	var norm := func(d): return JSON.stringify(JSON.parse_string(JSON.stringify(d)))
	assert_eq(norm.call(b2.to_dict()), norm.call(snap), "the save round-trips")
	assert_true(b2.scenario is War)
	var w2 := b2.scenario as War
	assert_eq(w2.town_at(w2.cap_cell("A")).name, (b.scenario as War).cap_town("A").name, "towns relink by cell")
	# both play on with the same bot and must agree
	var bot2 := WarBot.new(b2)
	for i in 4:
		if b.over or b2.over: break
		bot.turn(); b.end_player_turn()
		bot2.turn(); b2.end_player_turn()
	assert_eq(b2.turn, b.turn)
	assert_eq(norm.call(b2.scenario.state), norm.call(b.scenario.state), "the war goes on the same after loading")
	assert_eq(T.invariants(b2), [])

# ------------------------------------------------------------------ the bot plays every power

func _bot_run(pfac: String) -> Dictionary:
	var b := War.create(pfac, FOE[pfac], "m", 1.0, 2024)
	var r := WarBot.new(b).play(40)
	r.bad = T.invariants(b)
	gut.p("War bot %s v %s: %s on turn %d (%s), towns %d to %d, companies %d to %d" % [pfac, FOE[pfac],
		"won" if r.win else "lost" if r.over else "still fighting", int(r.turns), str(r.why), int(r.towns), int(r.foe_towns), int(r.units), int(r.foe_units)])
	return r

func test_bot_plays_macedon_40_turns() -> void:
	var r := _bot_run("mac")
	assert_false(r.stall, "no stall"); assert_eq(r.bad, [])

func test_bot_plays_carthage_40_turns() -> void:
	var r := _bot_run("car")
	assert_false(r.stall, "no stall"); assert_eq(r.bad, [])

func test_bot_plays_rome_40_turns() -> void:
	var r := _bot_run("rom")
	assert_false(r.stall, "no stall"); assert_eq(r.bad, [])

func test_bot_plays_syracuse_40_turns() -> void:
	var r := _bot_run("syr")
	assert_false(r.stall, "no stall"); assert_eq(r.bad, [])

# ------------------------------------------------------------------ the money

## expected values from the web build's own functions (src/65-war.js wageOf, townIncome, aiIncK,
## netIncome, and the unrest and siege halving in src/66-wardepth.js), run in node on the same towns
## and companies as T.war_money builds. Wages are higher here by the pay of the companies the web build left
## out when there was no room beside a capital: velites and equites for Rome, archers for Macedon, horse for Syracuse
const WEB_MONEY := [
	["car", "rom", 1.0, {"incA": 239, "incB": 93, "paidB": 112, "upA": 88.95, "upB": 72.0, "netA": 150, "netB": 40}],
	["mac", "syr", 1.25, {"incA": 212, "incB": 102, "paidB": 141, "upA": 78.45, "upB": 73.0, "netA": 134, "netB": 68}],
	["rom", "mac", 0.8, {"incA": 195, "incB": 102, "paidB": 113, "upA": 54.0, "upB": 104.6, "netA": 141, "netB": 8}],
	["syr", "car", 1.0, {"incA": 212, "incB": 116, "paidB": 132, "upA": 54.75, "upB": 118.6, "netA": 157, "netB": 13}],
]

func test_income_and_upkeep_match_the_web_formulas() -> void:
	assert_gt(WEB_MONEY.size(), 0)
	for row in WEB_MONEY:
		var b := T.war_money(row[0], row[1], row[2])
		var w := b.scenario as War
		var want: Dictionary = row[3]
		var got := {"incA": w.income("A"), "incB": w.income("B"), "paidB": w.income_paid("B"), "upA": w.upkeep("A"), "upB": w.upkeep("B"), "netA": w.net_income("A"), "netB": w.net_income("B")}
		for k in want:
			assert_almost_eq(float(got[k]), float(want[k]), 0.0001, "%s v %s %s" % [row[0], row[1], k])

func test_a_turn_pays_income_less_wages() -> void:
	var b := War.create("car", "rom", "m", 1.0, 31)
	var w := b.scenario as War
	b.auto = true
	b.start()
	var g0 := w.gold("A")
	var net := w.net_income("A")
	b.end_player_turn()
	# nothing was spent and no event comes before turn 3, so the chest moved by exactly the net income
	assert_eq(w.gold("A"), g0 + net)

# ------------------------------------------------------------------ the enemy power

func test_the_enemy_power_acts_every_turn() -> void:
	for foe in ["car", "rom", "mac", "syr"]:
		var me: String = "syr" if foe != "syr" else "mac"
		var b := _war(me, foe, 505)
		var w := b.scenario as War
		var bot := WarBot.new(b)
		var moved_turns := 0
		var raised := 0
		var turns := 0
		for i in 15:
			if b.over: break
			var t := b.turn
			bot.turn()
			var before := {}
			for u in b.side_units("B"): before[u.id] = Vector2i(u.q, u.r)
			b.end_player_turn()
			b.events.clear()
			if b.over: break
			turns += 1
			var ai: Dictionary = w.state.ai
			assert_eq(int(ai.get("turn", -1)), t, "%s took its turn %d" % [foe, t])
			raised += int(ai.get("raised", 0))
			var did := int(ai.get("built", 0)) + int(ai.get("raised", 0)) + int(ai.get("envoys", 0)) + int(ai.get("founded", 0)) + int(ai.get("orders", 0))
			assert_gt(did, 0, "%s gave orders on turn %d" % [foe, t])
			for u in b.side_units("B"):
				if before.has(u.id) and before[u.id] != Vector2i(u.q, u.r): moved_turns += 1; break
		assert_gt(raised, 0, "%s raised companies" % foe)
		# a commander who masses his army first can sit still for a few turns, but not for the whole war
		assert_gt(moved_turns, 0, "%s marched (%d of %d turns)" % [foe, moved_turns, turns])
		gut.p("%s: raised %d companies in %d turns, marched in %d" % [foe, raised, turns, moved_turns])

# ------------------------------------------------------------------ how a war starts and ends (checks/warwin.js)

func test_every_pair_starts_from_its_own_seats_general_and_army() -> void:
	var bad := []
	for me in War.POWERS:
		for foe in War.POWERS:
			if me == foe: continue
			var b := War.create(me, foe, "s", 1.0, 9)
			var w := b.scenario as War
			var hero := b.hero_of("A")
			var boss: Unit = null
			for u in b.side_units("B"): if u.boss != "": boss = u
			var want: String = "Menon" if me == "mac" else DB.boss(War.LEAD[me]).n
			if w.cap_town("A").name != War.SEAT[me] or w.cap_town("B").name != War.SEAT[foe]: bad.append("%s/%s seats" % [me, foe])
			if w.cap_town("A").own != me or w.cap_town("B").own != foe: bad.append("%s/%s owners" % [me, foe])
			if not hero or hero.name != want or b.hero_name != want or hero.fac != me: bad.append("%s/%s general" % [me, foe])
			for u in b.side_units("A"): if not u.hero and u.fac != me: bad.append("%s/%s army" % [me, foe])
			if not boss or boss.boss != War.FAC[foe].boss: bad.append("%s/%s enemy general" % [me, foe])
			for u in b.side_units("B"): if u.fac != foe: bad.append("%s/%s enemy army" % [me, foe])
			var lon := {}
			for p in War.PLACES: lon[p[0]] = float(p[1])
			if (lon[War.SEAT[me]] < lon[War.SEAT[foe]]) != (w.cap_cell("A").q < w.cap_cell("B").q): bad.append("%s/%s west and east" % [me, foe])
	assert_eq(bad, [])

func test_three_turns_holding_three_quarters_wins_not_sooner() -> void:
	var b := _war("rom", "syr", 12)
	var w := b.scenario as War
	for u in b.side_units("B"):
		if u.boss == "": _kill(b, u)
		else: u.ai = "hold"
	w.state.gold.B = -1000000
	var need := w.need()
	var n := 0
	for t in w.state.towns:
		if t.side != "N" or n >= need - 1: continue
		var o := b.unit_at(w.cell(t))
		if o: _kill(b, o)
		t.side = "A"; t.own = "rom"; w.cell(t).own = "rom"
		n += 1
	assert_gte(w.held("A"), need)
	var seen := []
	for k in 4:
		if b.over: break
		b.end_player_turn()
		seen.append("over" if b.over else str(int(w.state.hold.A)))
	assert_eq(",".join(seen), "1,2,over")
	assert_eq(str(w.state.why), "towns")
	assert_true(b.won)

func test_destroying_the_enemy_army_wins_once_they_cannot_raise_another() -> void:
	var b := _war("mac", "syr", 13)
	var w := b.scenario as War
	for u in b.side_units("B"): _kill(b, u)
	assert_eq(w.check(), "", "they still have the money to raise a new army")
	w.state.gold.B = 0
	assert_eq(w.check(), "win")
	assert_eq(str(w.state.why), "army")

func test_capitals_towns_and_armies_cut_both_ways() -> void:
	var b := _war("car", "mac", 14)
	var w := b.scenario as War
	w.cap_town("B").side = "A"
	assert_eq(w.check(), "win"); assert_eq(str(w.state.why), "cap")
	w.cap_town("B").side = "B"
	w.cap_town("A").side = "B"
	assert_eq(w.check(), "lose"); assert_eq(str(w.state.why), "cap")
	w.cap_town("A").side = "A"
	w.state.hold.B = 3
	assert_eq(w.check(), "lose"); assert_eq(str(w.state.why), "towns")
	w.state.hold.B = 0
	for u in b.side_units("A"): _kill(b, u)
	w.state.heroDown = 3
	assert_eq(w.check(), "", "no war is lost while the general is coming back")
	w.state.heroDown = 0
	w.state.gold.A = 0
	assert_eq(w.check(), "lose"); assert_eq(str(w.state.why), "army")

func test_carthage_never_hears_it_is_macedonian() -> void:
	var b := _war("car", "mac", 15)
	var w := b.scenario as War
	var hero := b.hero_of("A")
	assert_eq(hero.m, "hamilcar", "Hamilcar keeps his own figure")
	assert_eq(hero.title, DB.boss("hamilcar").title)
	w.state.pending = "omen"
	var text := str(w.pending_event().b) + " " + w.meet_line("ptolemy")
	assert_false("Aristander" in text or "Macedonian" in text, text)
	w.state.pending = ""

# ------------------------------------------------------------------ the player's hand

func test_build_recruit_envoys_and_found_spend_the_chest() -> void:
	var b := _war("mac", "car", 16)
	var w := b.scenario as War
	w.state.gold.A = 5000
	var cap := w.cap_town("A")
	var g := w.gold("A")
	var cost := w.bld_cost("market", 1, "mac")
	assert_eq(w.can_build(cap, "market"), "")
	assert_true(w.build_town("A", cap, "market"))
	assert_eq(w.gold("A"), g - cost)
	assert_eq(int(w.bld(cap).market), 1)
	assert_ne(w.can_build(cap, "harbour"), "", "Macedon builds no harbours")
	g = w.gold("A")
	var u := w.recruit("A", cap, "phalanx")
	assert_not_null(u)
	assert_eq(w.gold("A"), g - w.unit_cost("phalanx", "mac", w.bld(cap)))
	assert_eq(w.unit_cost("phalanx", "mac", w.bld(cap)), Battle.jround(float(DB.unit("phalanx").cost) * 0.8), "pikes cost 20% less")
	# envoys from beside a free town
	var hero := b.hero_of("A")
	var free: Dictionary = {}
	for t in w.state.towns: if t.side == "N" and free.is_empty(): free = t
	var near := b.free_near(w.cell(free))
	b.place_unit(hero, near)
	hero.acted = false
	assert_true(free in w.envoy_towns(hero))
	g = w.gold("A")
	assert_true(w.send_envoys(hero, free))
	assert_eq(w.gold("A"), g - 50)
	assert_gt(int(free.fav.A), 30)
	# a city founded on open ground
	var spot: Cell = null
	for c in b.map.cells:
		if w.can_found_at(c) and not b.unit_at(c): spot = c; break
	assert_not_null(spot)
	var n: int = w.state.towns.size()
	assert_true(w.found_city("A", spot))
	assert_eq(w.state.towns.size(), n + 1)
	assert_eq(spot.t, "town")
	assert_eq(int(w.bld(w.town_at(spot)).walls), 1, "Macedonian colonies start walled")

func test_the_enemy_general_gathers_an_army_before_he_marches() -> void:
	var b := _war("mac", "car", 913)
	var w := b.scenario as War
	for i in 5:
		b.end_player_turn(); b.events.clear()
		var g: Array = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss != "")
		if g.size() and b.turn < War.MUSTER and b.side_units("B").size() < 8: assert_lte(HexMap.dist(g[0], w.cap_cell("B")), 4, "turn %d" % b.turn)
	assert_eq(w.cap_town("A").side, "A")

## every company of the first army is on the map, however little room there is round the capital
func test_the_whole_army_turns_up() -> void:
	for size in ["s", "m", "l"]:
		for sd in 6:
			for pf: String in War.POWERS:
				var foe := "car" if pf != "car" else "rom"
				var b := War.create(pf, foe, size, 1.0, 800 + sd)
				for side: String in ["A", "B"]:
					var want: Array = War.ARMY[pf if side == "A" else foe]
					var got := b.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "").size()
					if got != want.size(): fail_test("%s v %s, %s map %d: side %s has %d companies of %d" % [pf, foe, size, 800 + sd, side, got, want.size()]); return
	pass_test("nobody was left behind")

## one company in a gap must never be able to shut a capital away: two roads that share no ground run between them
func test_no_capital_hides_behind_one_hex() -> void:
	for size in ["s", "m", "l"]:
		for sd in 12:
			var b := War.create("mac", "rom", size, 1.0, 700 + sd)
			var w := b.scenario as War
			var a := w.cap_cell("A")
			var z := w.cap_cell("B")
			for gap: Cell in b.map.cells:
				if gap == a or gap == z or gap.edge or gap.cost() >= 99: continue
				if HexMap.dist(gap, z) > 6 and HexMap.dist(gap, a) > 6: continue
				var seen := {z.i: true, gap.i: true}
				var open: Array[Cell] = [z]
				while open.size() and not seen.has(a.i):
					var c: Cell = open.pop_back()
					for n in b.map.neighbors(c):
						if seen.has(n.i) or n.edge or n.cost() >= 99: continue
						seen[n.i] = true
						open.append(n)
				if not seen.has(a.i): fail_test("%s map %d: a company at %d,%d shuts %s away" % [size, 700 + sd, gap.q, gap.r, w.cap_town("B").name]); return
	pass_test("every capital has two ways in")
