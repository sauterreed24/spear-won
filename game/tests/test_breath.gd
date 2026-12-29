extends GutTest
## A worn company pulls out of the line, and one that nobody is near gets its breath. And what else R20's tuning
## changed: neighbours who run shake a line less in these battles than they do in War, and calling a plan pays.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _battle(key := "beach", diff := 1.0, seed_v := 7) -> Battle:
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	var b := Chapters.make(key).build(c, diff, seed_v)
	b.auto = true
	b.start()
	Plan.end(b)
	b.events.clear()
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
func _men(b: Battle, side: String) -> Array: return b.side_units(side).filter(func(u: Unit) -> bool: return Army.counts(u) and not u.hero and u.cls != "siege" and u.ai != "watch")

## stands this company on the free hex furthest from everyone on the other side
func _alone(b: Battle, u: Unit) -> void:
	var best: Cell = null
	for c in b.map.cells:
		if b.unit_at(c) or b.lair.has(c.i) or b.step_cost(u, c) >= 99: continue
		if best == null or b.nearest_dist(c, Breath._foes(b, u.side)) > b.nearest_dist(best, Breath._foes(b, u.side)): best = c
	b.place_unit(u, best)

## stands `u` right beside `o`
func _beside(b: Battle, u: Unit, o: Unit) -> void:
	for c in b.map.neighbors(b.hex_of(o)):
		if b.unit_at(c) == null and b.step_cost(u, c) < 99: b.place_unit(u, c); return

func test_a_company_nobody_is_near_gets_its_breath_on_either_side() -> void:
	var b := _battle()
	for side: String in ["A", "B"]:
		var u: Unit = _men(b, side)[0]
		_alone(b, u)
		u.hp = floorf(u.maxhp * 0.3)
		u.mor = 20.0
		b.events.clear()
		assert_true(Breath.due(b, u), side)
		var was := u.hp
		var n := Breath.gain(u)
		Breath.take(b, u)
		assert_eq(u.hp, was + n)
		assert_gt(n, 0)
		assert_gt(u.mor, 20.0)
		var e: Array = b.events.filter(func(x: Dictionary) -> bool: return x.e == "heal")
		assert_eq(e.size(), 1, "the screen is told")
		assert_eq([int(e[0].id), int(e[0].v), e[0].why], [u.id, n, "Got their breath"])
		for i in 20: Breath.take(b, u)
		assert_lte(u.hp, float(ceili(u.maxhp * Breath.MOST)), "never as good as new")

func test_nobody_gets_it_with_the_enemy_near_or_while_they_run() -> void:
	var b := _battle()
	var u: Unit = _men(b, "A")[0]
	var o: Unit = _men(b, "B")[0]
	u.hp = u.maxhp * 0.3
	_beside(b, u, o)
	assert_false(Breath.due(b, u))
	_alone(b, u)
	assert_true(Breath.due(b, u))
	u.routed = true
	assert_false(Breath.due(b, u))

func test_his_worn_companies_pull_out_and_ours_with_the_bot() -> void:
	var b := _battle("eryxA")
	var u: Unit = _men(b, "B").filter(func(x: Unit) -> bool: return not x.guard and x.rng.y <= 1)[0]
	var o: Unit = _men(b, "A")[0]
	for x: Unit in _men(b, "A"): if x != o: _alone(b, x)
	_beside(b, o, u)
	assert_false(Breath.worn(b, u), "a sound company stays in the line")
	u.hp = u.maxhp * 0.3
	assert_true(Breath.worn(b, u))
	var from := b.hex_of(u)
	assert_true(Breath.pull_out(b, u, {"best": null, "rg": b.move_range(u), "my_hex": from, "foes": b.side_units("A")}))
	assert_gt(b.nearest_dist(b.hex_of(u), b.side_units("A")), 1, "out of reach of a spear")
	assert_eq(T.invariants(b), [])

func test_war_is_left_as_it_was() -> void:
	var b := T.beach()
	b.army.on = false
	b.plan.on = false
	var u: Unit = b.side_units("A")[0]
	u.hp = u.maxhp * 0.3
	assert_false(Breath.due(b, u))
	assert_false(Breath.worn(b, u))
	assert_eq(b.nerve(), 1.0)

func test_neighbours_who_run_shake_a_line_less_here() -> void:
	var lost := {}
	for plans: bool in [true, false]:
		var b := _battle()
		b.plan.on = plans
		var u: Unit = _men(b, "B")[0]
		u.mor = u.mor_max
		var was := u.mor
		b.apply_damage(u, 0.0, null, 2)
		lost[plans] = was - u.mor
	assert_almost_eq(float(lost[true]), float(lost[false]) * Battle.NERVE, 0.01)

func test_a_plan_we_called_costs_him_more_and_us_less() -> void:
	var b := _battle()
	b.plan.on = true
	b.plan.called = ""
	assert_false(Plan.read(b))
	assert_eq(Plan.hit(b), Plan.HIT)
	b.plan.called = "wrong"
	assert_false(Plan.read(b))
	b.plan.called = "right"
	assert_true(Plan.read(b))
	assert_eq(Plan.hit(b), Plan.HIT_READ)
	assert_true(Plan.read(_again(b)), "and a save remembers it")
	assert_lt(Plan.HIT_READ, Plan.HIT)
	assert_lt(Plan.SHOCK_READ, Plan.SHOCK)
	assert_gt(Plan.PRICE_READ, Plan.PRICE)

func test_a_save_with_men_getting_their_breath_plays_on_the_same() -> void:
	var b := _battle("halycus", 1.25)
	Bot.new(b).turn()
	b.end_player_turn()
	for u: Unit in _men(b, "A") + _men(b, "B"): u.hp = maxf(1.0, floorf(u.hp * 0.45))
	var d := _again(b)
	d.auto = true
	d.scenario.camp = b.scenario.camp   # as the game does when it opens a save
	for x: Battle in [b, d]:
		for i in 2:
			if x.over: break
			Bot.new(x).turn()
			if not x.over: x.end_player_turn()
	var one: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	var two: Dictionary = JSON.parse_string(JSON.stringify(d.to_dict()))
	for k: String in one: assert_eq(str(two[k]), str(one[k]), k)

func test_reinforcements_from_a_save_made_before_them_dont_come() -> void:
	for row: Array in [["landing", "hills"], ["tunis", "road"]]:
		var b := _battle(row[0])
		assert_eq(int(b.scenario.state[row[1]]), 0)
		var n: int = b.scenario.coming().size()
		var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
		o.scenario_state.erase(row[1])
		var d := Battle.from_dict(o)
		assert_eq(int(d.scenario.state[row[1]]), 1, row[0])
		assert_lt(d.scenario.coming().size(), n, "the army that save began with was already whole")

func test_a_city_with_its_gate_down_wants_it_over() -> void:
	var b := _battle("lily")
	var g := b.map.at(6, 4)
	b.scenario.on_turn(ChapterLily.LONG, "B")
	assert_eq(float(b.army.B.ledger), 0.0, "the walls still hold")
	g.gate_hp = 0
	b.scenario.on_gate(g)
	assert_eq(float(b.army.B.ledger), float(ChapterLily.GATE))
	b.scenario.on_turn(ChapterLily.LONG - 1, "B")
	assert_eq(float(b.army.B.ledger), float(ChapterLily.GATE))
	b.events.clear()
	for i in 2: b.scenario.on_turn(ChapterLily.LONG + i, "B")
	assert_eq(float(b.army.B.ledger), float(ChapterLily.GATE + 2 * ChapterLily.CITY))
	assert_eq(b.events.filter(func(e: Dictionary) -> bool: return e.e == "say").size(), 1, "and says so once")

# ------------------------------------------------------------------ Lilybaeum, once there's a hole in the wall

func test_the_garrison_comes_to_the_breach_and_gets_no_rest() -> void:
	var b := _battle("lily")
	var g := Plan.general(b)
	var foot := b.side_units("B").filter(func(u: Unit) -> bool: return Army.counts(u) and b.hex_of(u).t == "town")
	var u: Unit = foot[0]
	u.hp = roundi(u.maxhp * 0.4)
	for o in b.side_units("A"): if b.nearest_dist(u, [o]) < 6: b.remove_unit(o)
	assert_true(Breath.due(b, u))
	assert_gt(b.scenario.cell_heal(u, b.hex_of(u)), 0)
	assert_eq(b._why_out(g), "")
	assert_gt(foot.filter(func(o: Unit) -> bool: return o.guard > 0).size(), 3)
	var gates := b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate())
	assert_eq(gates.size(), 2, "two ways in, whoever was spared at the Beach")
	b.scenario.on_gate(gates[1])
	assert_eq(b._why_out(g), "own", "Hamilcar comes himself")
	assert_eq(b.side_units("B").filter(func(o: Unit) -> bool: return o.guard > 0).size(), 0)
	assert_false(Breath.due(b, u))
	assert_false(Breath.worn(b, u))
	assert_eq(b.scenario.cell_heal(u, b.hex_of(u)), 0)
	var was := float(b.army.B.ledger)
	b.scenario.on_gate(gates[0])
	assert_eq(float(b.army.B.ledger), was, "the second gate is no news")
	# our own men rest as they always did
	var o: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return Army.counts(x))[0]
	assert_true(b.scenario.rests(o))
	var mods := []
	assert_eq(b.scenario.dmg_mult(o, u, false, mods), ChapterLily.STREETS)
	assert_eq(b.scenario.dmg_mult(u, o, false, mods), ChapterLily.ALLEYS)
	assert_eq(b.scenario.dmg_mult(o, u, true, mods), 1.0)
	assert_eq(mods.size(), 2)
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(d._why_out(Plan.general(d)), "own")

func test_carthage_wants_it_over_too() -> void:
	var b := _battle("byrsa")
	b.scenario.on_turn(ChapterByrsa.LONG, "B")
	assert_eq(float(b.army.B.ledger), 0.0, "the walls still hold")
	b.scenario.on_gate(b.map.at(7, 3))
	b.scenario.on_turn(ChapterByrsa.LONG - 1, "B")
	assert_eq(float(b.army.B.ledger), 0.0)
	for i in 2: b.scenario.on_turn(ChapterByrsa.LONG + i, "B")
	assert_eq(float(b.army.B.ledger), 2.0 * ChapterByrsa.CITY)
