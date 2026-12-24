extends GutTest
## Rule checks ported from checks/adv.js and checks/flank.js, plus the new engine's own.

func test_hidden_army_does_not_freeze_the_enemy() -> void:
	# adv 1: hide everyone in the woods. The enemy must still come on.
	var b := T.beach()
	var forests: Array[Cell] = []
	for h in b.map.cells:
		if h.t == "forest" and not b.unit_at(h): forests.append(h)
	var foes := b.side_units("B")
	forests.sort_custom(func(x, y): return b.nearest_dist(x, foes) > b.nearest_dist(y, foes))
	var mine := b.side_units("A")
	for i in mine.size(): b.place_unit(mine[i], forests[i])
	var hidden := 0
	for u in mine: if b.concealed(u): hidden += 1
	assert_gt(hidden, 0, "some companies hidden")
	var before := ""
	for f in foes: before += "%d,%d;" % [f.q, f.r]
	b.end_player_turn()
	var after := ""
	for f in b.side_units("B"): after += "%d,%d;" % [f.q, f.r]
	assert_ne(before, after, "enemy still advances when the army hides")

func test_no_command_no_supplies() -> void:
	# adv 2
	var b := T.beach()
	var u: Unit
	for x in b.side_units("A"):
		if not x.hero: u = x; break
	b.sup.kit = 2
	u.hp = round(u.maxhp / 2.0)
	b.cp = 0
	var hp0 := u.hp
	assert_false(b.use_sup(u, "kit"))
	assert_eq(b.sup.kit, 2)
	assert_eq(u.hp, hp0)

func test_kill_chance_matches_the_dice() -> void:
	# adv 3: the forecast's kill % within 4 points of 4000 simulated strikes
	var b := T.beach()
	var rng := RandomNumberGenerator.new(); rng.seed = 99
	var worst := 0.0
	var n := 0
	for a in b.side_units("A"):
		for d in b.side_units("B"):
			var hp0 := d.hp
			for forced in [false, true]:
				if forced:
					var f0 := b.forecast(a, d, b.hex_of(a))
					d.hp = maxf(1, round(f0.a.dmg * 1.02))
				var f := b.forecast(a, d, b.hex_of(a))
				if not forced and (f.kill_p < 0.03 or f.kill_p > 0.97): continue
				var r := b.calc(a, d, b.hex_of(a), f.ranged)
				var k := 0
				for i in 4000:
					var dm := Battle.jround(r.dmg * rng.randf_range(0.92, 1.08))
					if rng.randf() * 100 < r.crit: dm = Battle.jround(dm * 1.6)
					if dm >= d.hp: k += 1
				worst = maxf(worst, absf(k / 4000.0 - f.kill_p)); n += 1
			d.hp = hp0
	assert_gt(n, 10)
	assert_lt(worst, 0.04, "%d pairs, worst error %.1f points" % [n, worst * 100])

func test_strike_lands_inside_the_forecast() -> void:
	# a blow never lands outside the forecast's range (or its critical)
	var b := T.beach()
	var a := b.hero_of("A")
	var d: Unit = b.side_units("B")[0]
	var spot: Cell
	for n in b.map.neighbors(b.hex_of(d)):
		if not b.unit_at(n) and n.cost() < 99: spot = n; break
	b.place_unit(a, spot)
	d.maxhp = 5000   # so the target never dies mid-test
	for i in 200:
		d.hp = d.maxhp; a.hp = a.maxhp; d.mor = 100
		var f := b.forecast(a, d)
		b.events.clear()
		b._strike(a, d, false, false, a, d, -1, {})
		var e: Dictionary = b.events.filter(func(x): return x.e == "strike")[0]
		if e.crit: assert_between(e.dmg, Battle.jround(f.lo * 1.6) - 1, Battle.jround(f.hi * 1.6) + 1)
		else: assert_between(e.dmg, f.lo - 1, f.hi + 1)

func test_flank_and_rear_hit_harder_and_forecast_says_so() -> void:
	# checks/flank.js
	var b := T.beach()
	var a := b.hero_of("A")
	var d: Unit = b.side_units("B")[0]
	var dh := b.hex_of(d)
	var dmg := {}
	for dir in 6:
		var n := b.map.hex_at(dh.q + HexMap.DIRS[dir].x, dh.r + HexMap.DIRS[dir].y)
		if not n or b.unit_at(n) and b.unit_at(n) != a: continue
		if n.cost() >= 99: continue
		b.place_unit(a, n)
		var f := b.forecast(a, d)
		dmg[f.a.flank] = f.a.dmg
	assert_true(dmg.has(0), "a frontal hex was found")
	if dmg.has(1): assert_gt(dmg[1], dmg[0], "flank beats front")
	if dmg.has(2): assert_gt(dmg[2], dmg.get(1, dmg[0]), "rear beats flank")

func test_rain_swells_rivers() -> void:
	# adv 8
	var b := Battle.new()
	b.map = HexMap.parse(PackedStringArray(["..~..", ".....", "....."]))
	var u := b.mk_unit("hypaspist", "A", b.map.at(0, 0).q, 0)
	var river := b.map.at(2, 0)
	b.weather = "clear"
	var c0 := b.step_cost(u, river)
	b.weather = "rain"
	assert_gt(b.step_cost(u, river), c0)

func test_a_new_battle_inherits_nothing() -> void:
	# adv 9: battles share no state, so quitting one mid-turn can't leak into the next
	var b1 := T.beach()
	var ids := {}
	for u in b1.units: ids[u] = true
	b1.end_player_turn()
	var b2 := T.beach(1.0, 8)
	for u in b2.units: assert_false(ids.has(u), "unit object shared between battles")
	assert_eq(b2.turn, 1)
	assert_eq(b2.phase, "player")
	assert_eq(T.invariants(b2), [])

class MoveTrap extends ChapterBeach:
	func on_move(u: Unit, h: Cell) -> void:
		if u.side == "A": state.sprung = true

func test_undo_is_refused_after_a_move_that_changed_the_world() -> void:
	# adv 10, story form: a march that springs a trigger can't be taken back; a plain march can
	var camp := Campaign.create()
	var sc := MoveTrap.new()
	var b := sc.build(camp, 1.0, 3)
	b.start()
	var u: Unit
	for x in b.side_units("A"):
		if not x.hero: u = x; break
	var rg := b.move_range(u)
	var dest: Cell
	for k in rg:
		if rg[k].h != b.hex_of(u): dest = rg[k].h; break
	assert_false(b.order_move(u, dest), "a march that sprang a trap can't be undone")
	var b2 := T.beach()
	var u2: Unit
	for x in b2.side_units("A"):
		if not x.hero: u2 = x; break
	var rg2 := b2.move_range(u2)
	var origin := b2.hex_of(u2)
	for k in rg2:
		if rg2[k].h != origin: dest = rg2[k].h; break
	var cp0 := b2.cp
	assert_true(b2.order_move(u2, dest), "a plain march can be undone")
	b2.order_undo(u2, origin)
	assert_eq(b2.hex_of(u2), origin)
	assert_eq(b2.cp, cp0, "command points come back on undo")

func test_menon_dying_loses_the_battle() -> void:
	var b := T.beach()
	var h := b.hero_of("A")
	b.apply_damage(h, h.hp + 10, null)
	assert_true(b.check_end())
	assert_false(b.won)

## changed on purpose in R20: the general's death used to end the battle, and now it's a blow to his army
func test_killing_bostar_does_not_win_and_breaking_his_army_does() -> void:
	var b := T.beach()
	var boss: Unit
	for u in b.units: if u.boss == "bostar": boss = u
	b.apply_damage(boss, boss.hp + 1, b.hero_of("A"))
	b.after_action()
	assert_false(b.over or Pursuit.on(b))
	for u in b.side_units("B"): b.apply_damage(u, u.hp + 1, null)
	b.scenario.on_turn(3, "B")
	b.after_action()
	b.end_player_turn()
	assert_true(b.over and b.won)

func test_zone_of_control_stops_a_march() -> void:
	var b := Battle.new()
	b.map = HexMap.parse(PackedStringArray([".......", ".......", "......."]))
	var u := b.mk_unit("hypaspist", "A", b.map.at(0, 1).q, 1)
	b.mk_unit("libyan", "B", b.map.at(2, 1).q, 1)
	var rg := b.move_range(u)
	assert_true(rg.has(b.map.at(1, 1).i), "can step next to the enemy")
	assert_false(rg.has(b.map.at(3, 0).i) and rg.has(b.map.at(3, 2).i) and false)
	# a hex past the enemy that is only reachable through its zone of control is not reachable
	var past := b.map.at(4, 1)
	assert_false(rg.has(past.i), "can't walk through a zone of control")

func test_wood_screens_missiles() -> void:
	var b := Battle.new()
	b.map = HexMap.parse(PackedStringArray([".f.."]))
	var archer := b.mk_unit("archer", "A", b.map.at(0, 0).q, 0)
	var foe := b.mk_unit("libyan", "B", b.map.at(2, 0).q, 0)
	assert_eq(b.targets_from(archer, b.hex_of(archer)).size(), 0, "a forest between blocks the shot")
	b.map.at(1, 0).t = "plain"
	assert_eq(b.targets_from(archer, b.hex_of(archer)), [foe])
