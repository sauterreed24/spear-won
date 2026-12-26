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
## and companies as T.war_money builds (tools/godot/war_money_dump.gd and war_money_check.js). The towns are R21's deal.
## Wages are higher here by the pay of the companies the web build left out when there was no room beside a capital:
## velites and equites for Rome, horse for Syracuse
const WEB_MONEY := [
	["car", "rom", 1.0, {"incA": 244, "incB": 85, "paidB": 102, "upA": 88.95, "upB": 72.0, "netA": 155, "netB": 30}],
	["mac", "syr", 1.25, {"incA": 198, "incB": 102, "paidB": 141, "upA": 87.3, "upB": 73.0, "netA": 111, "netB": 68}],
	["rom", "mac", 0.8, {"incA": 199, "incB": 86, "paidB": 95, "upA": 54.0, "upB": 116.4, "netA": 145, "netB": -21}],
	["syr", "car", 1.0, {"incA": 217, "incB": 107, "paidB": 122, "upA": 54.75, "upB": 118.6, "netA": 162, "netB": 3}],
]

func test_income_and_upkeep_match_the_web_formulas() -> void:
	assert_gt(WEB_MONEY.size(), 0)
	for row in WEB_MONEY:
		var b := T.war_money(row[0], row[1], row[2])
		var w := b.scenario as War
		w.memo.on = {"A": {}, "B": {}}      # the web build's towns had no gifts, and Messana's is money
		var want: Dictionary = row[3].duplicate()
		var got := {"incA": w.income("A"), "incB": w.income("B"), "paidB": w.income_paid("B"), "upA": w.upkeep("A"), "upB": w.upkeep("B"), "netA": w.net_income("A"), "netB": w.net_income("B")}
		# (what he's paid isn't the web build's any more. Since R21 his people at home send him silver however many towns he
		# has, and each commander's share was set by playing whole wars, so the web's two numbers for it are replaced here)
		want.paidB = roundi(want.incB * [0.8, 1.0, 1.0][1 + signi(roundi((float(row[2]) - 1.0) * 10))] * 1.2 * float(War.PERS[row[1]].inc)) + roundi(War.HIS_SILVER[1 + signi(roundi((float(row[2]) - 1.0) * 10))] * float(War.PERS[row[1]].get("silver", [1.0, 1.0, 1.0])[1 + signi(roundi((float(row[2]) - 1.0) * 10))]))
		want.netB = want.paidB - Battle.jround(want.upB)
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
			# since R21 Macedon has no seat: its capital is the shore it landed on
			for x: Array in [["A", me], ["B", foe]]:
				if x[1] == "mac": if not Landing.shores(w).has(w.state.shore.key) or w.state.shore.side != x[0]: bad.append("%s/%s shore" % [me, foe])
				if x[1] != "mac" and w.cap_town(x[0]).name != War.SEAT[x[1]]: bad.append("%s/%s seats" % [me, foe])
			if w.cap_town("A").own != me or w.cap_town("B").own != foe: bad.append("%s/%s owners" % [me, foe])
			if not hero or hero.name != want or b.hero_name != want or hero.fac != me: bad.append("%s/%s general" % [me, foe])
			for u in b.side_units("A"): if not u.hero and u.fac != me: bad.append("%s/%s army" % [me, foe])
			if not boss or boss.boss != War.FAC[foe].boss: bad.append("%s/%s enemy general" % [me, foe])
			for u in b.side_units("B"): if u.fac != foe: bad.append("%s/%s enemy army" % [me, foe])
			var lon := {}
			for p in War.PLACES: lon[p[0]] = float(p[1])
			if me == "mac" or foe == "mac": continue
			if (lon[War.SEAT[me]] < lon[War.SEAT[foe]]) != (w.cap_cell("A").q < w.cap_cell("B").q): bad.append("%s/%s west and east" % [me, foe])
	assert_eq(bad, [])

## these replace R20's three endings on purpose. Three quarters of the towns and a capital cost will now (test_will.gd), and
## only an army that can't be replaced still ends a war by itself
func test_destroying_the_enemy_army_wins_once_they_cannot_raise_another() -> void:
	var b := _war("mac", "syr", 13)
	var w := b.scenario as War
	for u in b.side_units("B"): _kill(b, u)
	assert_eq(w.check(), "", "they still have the money to raise a new army")
	w.state.gold.B = 0
	w.state.generalDown.B = 2
	assert_eq(w.check(), "", "and a general who is only carried off comes back")
	w.state.generalDown.B = -1
	assert_eq(w.check(), "", "he is told, and has a turn to do something about it")
	assert_string_contains(Will.warning(w, "B"), "has no army")
	w.state.last.B.rose = true
	b.turn += 2
	assert_eq(w.check(), "win")
	assert_eq(str(w.state.why), "army")
	assert_eq(w.state.will.B, 0)
	assert_true(Peace.owed(w), "and you write the terms")

func test_it_cuts_both_ways() -> void:
	var b := _war("car", "mac", 14)
	var w := b.scenario as War
	w.cap_town("B").side = "A"
	assert_eq(w.check(), "win", "a side with no town left signs")
	assert_eq([w.state.why, w.state.will.B], ["signed", 0])
	b = _war("car", "mac", 14)
	w = b.scenario as War
	for u in b.side_units("A"): _kill(b, u)
	w.state.gold.A = 0
	w.state.generalDown.A = 3
	assert_eq(w.check(), "", "no war is lost while the general is coming back")
	w.state.generalDown.A = 0
	assert_eq(w.check(), "", "and none without a turn's warning")
	b.turn += 1
	assert_eq(w.check(), "", "which it has the whole of")
	b.turn_side = "B"
	assert_eq(w.check(), "lose"); assert_eq(str(w.state.why), "army")
	assert_false(Peace.owed(w))
	assert_true(w.state.peace.terms.oath, "Ptolemy writes the terms, and asks for the oath first")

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
					var want: Array = War.ARMY[pf if side == "A" else foe].duplicate()
					if (b.scenario as War).state.shore.get("key", "") == "leontini" and pf == "mac" and side == "A": want.append(Landing.EXILES[0])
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

# ------------------------------------------------------------------ roads, capitals and saves (R21)

## the towns make one network, and a town is cut off when the other side holds every way to its capital
func test_links_join_every_town_and_say_who_is_cut_off() -> void:
	for sd in 8:
		var w := War.create("mac", "rom", "l", 1.0, 60 + sd).scenario as War
		var seen := {int(w.state.towns[0].i): true}
		for k in w.state.towns.size(): for x: Array in w.state.links:
			if seen.has(x[0]) or seen.has(x[1]): seen[x[0]] = true; seen[x[1]] = true
		assert_eq(seen.size(), w.state.towns.size(), "one network")
	var b := War.create("car", "rom", "m", 1.0, 61)
	var w := b.scenario as War
	var home := int(w.state.capA)
	var beside: Array = w.state.links.filter(func(x: Array) -> bool: return home in x).map(func(x: Array) -> int: return x[1] if x[0] == home else x[0])
	var far: Dictionary = w.state.towns.filter(func(t: Dictionary) -> bool: return t.side == "N" and not int(t.i) in beside)[0]
	far.side = "A"
	assert_false(w.cut_off(far), "free towns let you through")
	for i: int in beside: w.town_at(b.map.cells[i]).side = "B"
	assert_true(w.cut_off(far), "his don't")
	assert_false(w.cut_off(w.cap_town("A")))
	for i: int in beside: w.town_at(b.map.cells[i]).side = "A"
	assert_false(w.cut_off(far), "until you take one of them")

func test_the_court_moves_to_the_best_town_left() -> void:
	var w := War.create("car", "rom", "m", 1.0, 62).scenario as War
	var old := w.cap_town("A")
	for t: Dictionary in w.state.towns: if t.name in ["Akragas", "Selinus", "Gela", "Hippana"]: t.side = "A"; t.own = "car"
	var best: Dictionary = {}
	for t: Dictionary in w.towns_of("A"): if t != old and (best.is_empty() or w.town_worth("A", t) > w.town_worth("A", best)): best = t
	w.move_court("A")
	assert_eq(w.cap_town("A"), best)
	assert_true(best.cap)
	assert_false(old.cap)
	for t: Dictionary in w.towns_of("A"): t.side = "B"
	w.move_court("A")
	assert_null(w.cap_cell("A"), "a side with no town has no court")

## the danger display works on a fingerprint of the field, so what only War knows has to be in it
func test_the_fingerprint_changes_with_the_war() -> void:
	var b := _war("mac", "rom", 63)
	var w := b.scenario as War
	var was := [b.world_hash()]
	var step := func(what: String) -> void:
		var now := b.world_hash()
		assert_false(now in was, what)
		was.append(now)
	w.state.scheme.kind = "cut"; step.call("a scheme")
	w.state.scheme.roles[12] = "strike"; step.call("a role")
	w.state.gifts.drained = true; step.call("a gift")
	w.state.chase = {"stage": "ask"}; step.call("a pursuit")
	w.state.fields.append({"id": 1, "A": {"ids": {3: 90}}, "B": {"ids": {}}, "broke": ""}); step.call("a field")
	w.state.towns[2].side = "A"; step.call("a town")
	w.state.towns[2].siege = {"side": "B", "left": 2}; step.call("a siege")
	w.state.peace.truce = 4; step.call("a truce")
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq((b2.scenario as War).fingerprint(), w.fingerprint(), "and it is the same after a save")
	assert_eq(T.beach().scenario.fingerprint(), 0, "the story says it all in its state")

## what comes out of a save is what went in: whole numbers, and ids that are numbers
func test_the_shared_state_survives_a_save() -> void:
	var b := _war("car", "mac", 64)
	var w := b.scenario as War
	w.state.broken = {17: 9}
	w.state.scheme.merge({"kind": "bleed", "targets": [40, 77], "roles": {8: "screen"}, "tried": {"cut": 0.5}}, true)
	w.state.fields = [{"id": 1, "A": {"ids": {3: 90}, "ledger": 4.5}, "B": {"ids": {}, "ledger": 0.0}, "broke": ""}]
	var w2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).scenario as War
	for k: String in War.TIDY: assert_eq(str(Battle._whole(w2.state[k])), str(Battle._whole(w.state[k])), k)
	assert_true(w2.state.broken.has(17), "ids are numbers again")
	assert_true(w2.state.links[0][0] is int)

## the dead stay out of the save, and so does what was said long ago
func test_a_save_leaves_out_the_dead_and_the_long_past() -> void:
	var b := _war("mac", "rom", 65)
	var w := b.scenario as War
	var gone: Unit = b.side_units("B")[1]
	var kept: Unit = b.side_units("B")[2]
	w.state.fields = [{"id": 1, "A": {"ids": {}}, "B": {"ids": {kept.id: 80}}, "broke": ""}]
	_kill(b, gone); _kill(b, kept)
	for i in 150: b.log_chron("Line %d." % i)
	var o := b.to_dict()
	var ids: Array = o.units.map(func(u: Dictionary) -> int: return u.id)
	assert_false(gone.id in ids)
	assert_true(kept.id in ids, "his field is still open")
	assert_eq(o.chron.size(), Battle.WAR_CHRON)
	assert_eq(o.chron.back().txt, "Line 149.")
	assert_eq(b.chron.size() >= 150, true, "the game itself remembers")
	var story := T.beach()
	_kill(story, story.side_units("B")[0])
	assert_eq(story.to_dict().units.size(), story.units.size(), "the story keeps everybody")

## two wars saved by R20: they open on the map they had, under the new rules, and play on
func test_a_war_saved_by_r20_opens_and_plays_ten_turns() -> void:
	for name: String in ["macedon", "rome"]:
		var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/war-r20-%s.json" % name)).battle
		assert_false(o.scenario_state.has("v"))
		var b := Battle.from_dict(o)
		var w := b.scenario as War
		b.auto = true
		assert_eq(w.state.v, War.VERSION)
		assert_eq([w.state.will, w.state.fields, w.state.scheme.kind, w.state.landing, w.state.gifts.got], [{"A": 100, "B": 100}, [], "", {}, {}])
		for k: String in ["raid", "sieging", "hold", "heroDown"]: assert_false(w.state.has(k), k)
		assert_eq(str(w.state.officer), "", "it used to be your general's name")
		assert_gte(w.state.links.size(), w.state.towns.size() - 1)
		assert_eq(b.map.cols, 26 if name == "macedon" else 20, "the map stays as it was")
		assert_eq(w.cap_town("A").name, "Heraclea" if name == "macedon" else "Messana")
		assert_eq(w.cap_town("B").name, "Messana" if name == "macedon" else "Syracuse")
		assert_eq(T.invariants(b), [])
		var from := b.turn
		var bot := WarBot.new(b)
		for i in 10:
			if b.over: break
			bot.turn(); b.end_player_turn(); b.events.clear()
		gut.p("%s: turn %d to %d%s" % [name, from, b.turn, ", over (%s)" % w.state.why if b.over else ""])
		assert_true(b.over or b.turn == from + 10)
		assert_eq(T.invariants(b), [])

## his council stops for breath, so the screen can draw. Nothing may be decided differently because of it
func test_his_council_takes_a_breath_between_towns() -> void:
	var a := _war("mac", "rom", 66)
	var z := _war("mac", "rom", 66)
	var tree := get_tree()
	var n := [0]
	z.breathe = func() -> void:
		n[0] += 1
		await tree.process_frame
	for i in 3:
		a.end_player_turn()
		await z.end_player_turn()
	assert_gt(n[0], 10)
	assert_eq(z.turn, a.turn)
	assert_eq(z.to_dict().units, a.to_dict().units, "the same war either way")
	assert_eq(JSON.stringify(z.scenario.state), JSON.stringify(a.scenario.state))
	z.breathe = Callable()

## Plan.order takes his scheme's word in War, though nobody has a plan there
class Told extends War:
	var word := {}
	func told(u: Unit) -> Dictionary: return word.get(u.id, {})

func test_a_scheme_can_send_a_company_where_it_wants_it() -> void:
	var b := War.create("mac", "car", "m", 1.0, 67)
	var w := Told.new()
	w.battle = b
	w.state = b.scenario.state
	w.relink()
	b.scenario = w
	var u: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	assert_eq(Plan.order(b, u), {})
	var to := w.cell(w.towns_of("N")[0])
	w.word[u.id] = {"beh": "advance", "i": to.i, "leash": 0, "face": false}
	assert_eq(int(Plan.order(b, u).i), to.i)
	var far := HexMap.dist(u, to)
	b.auto = true
	b.start(); b.end_player_turn()
	assert_lt(HexMap.dist(u, to), far, "and it goes")
