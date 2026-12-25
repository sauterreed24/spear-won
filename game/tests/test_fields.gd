extends GutTest
## Armies that break in War, a fight at a time (Fields): when one opens and who is in it, what takes it down, how two
## become one, who may leave, the break, the way home and the rally, and that a small fight goes as it always did.

const G := preload("res://tests/field_ground.gd")

## one blow, whatever it does, and nobody dies of it
func _blow(b: Battle, a: Unit, d: Unit) -> void:
	d.hp = d.maxhp; a.hp = a.maxhp
	b._attack(a, d, {})
	b.newly = {}
	d.hp = d.maxhp; a.hp = a.maxhp; d.mor = 100.0; a.mor = 100.0; d.routed = false; a.routed = false
	d.sides = 0; a.sides = 0

func _fight(n := 5, m := 5) -> Array:
	var b := G.war()
	var x := G.lines(b, n, m)
	_blow(b, x[0][n / 2], x[1][m / 2])
	return [b, x[0], x[1]]

# ------------------------------------------------------------------ opening

func test_three_a_side_open_a_field_and_two_do_not() -> void:
	for n in [[3, 2], [2, 3], [2, 2], [3, 3]]:
		var b := G.war()
		var x := G.lines(b, n[0], n[1])
		_blow(b, x[0][0], x[1][0])
		assert_eq(G.fields(b).size(), 1 if n == [3, 3] else 0, "%d against %d" % n)
		assert_eq(G.has(b, "field", "open"), n == [3, 3])
		assert_eq(Fields.of(b, x[0][0]).is_empty(), n != [3, 3])

func test_generals_engines_and_militia_do_not_make_up_the_three() -> void:
	for kind: String in ["militia", "hero", "lithobolos"]:
		var b := G.war()
		G.lines(b, 2, 4)
		var odd := G.put(b, "A", 1, 1, kind, {"hero": true, "name": "Menon"} if kind == "hero" else {})
		_blow(b, b.side_units("A")[0], b.side_units("B")[2])
		assert_eq(G.fields(b).size(), 0, kind)
		G.put(b, "A", 2, 1)
		_blow(b, b.side_units("A")[0], b.side_units("B")[2])
		assert_eq(G.fields(b).size(), 1)
		var f: Dictionary = G.fields(b)[0]
		assert_eq(f.A.ids.has(odd.id), kind != "militia", "%s is in it all the same" % kind)
		assert_eq(Fields.came(f, "A"), 3)

func test_nobody_opens_one_against_a_free_town() -> void:
	var b := G.war()
	var x := G.lines(b, 4, 0)
	for i in 4: G.put(b, "N", i - 2, 0, "militia")
	_blow(b, x[0][1], b.unit_at(b.map.hex_at(G.mid(b).q, G.mid(b).r)))
	assert_eq(G.fields(b).size(), 0)

func test_everybody_near_is_in_it_and_nobody_else() -> void:
	var b := G.war()
	G.lines(b, 3, 3)
	var far := G.put(b, "A", -1, 5)
	_blow(b, b.side_units("A")[0], b.side_units("B")[0])
	var f: Dictionary = G.fields(b)[0]
	assert_eq(Fields.came(f, "A"), 3)
	assert_eq(Fields.of(b, far), {})
	var close := G.put(b, "A", -1, 3)
	Fields.turn_over(b, "B")
	assert_eq(Fields.of(b, close), {}, "it joins when its own side's turn is over")
	Fields.turn_over(b, "A")
	assert_eq(Fields.of(b, close).id, f.id)
	assert_eq(Fields.of(b, far), {}, "a chain takes a turn for every link")
	Fields.turn_over(b, "A")
	assert_eq(Fields.of(b, far).id, f.id)

func test_a_hurt_company_counts_for_what_it_brought() -> void:
	var b := G.war()
	var x := G.lines(b, 4, 4)
	x[0][3].hp = 10.0
	_blow(b, x[0][1], x[1][1])
	var f: Dictionary = G.fields(b)[0]
	var all := Fields.joined(f, "A")
	G.kill(b, x[0][3])
	assert_almost_eq(Army.morale(b, "A", f), 100.0 - Fields.LOSS * 10.0 / all, 0.01)

# ------------------------------------------------------------------ what takes it down

func test_losses_routs_flanks_and_the_general() -> void:
	var a := _fight(6, 6)
	var b: Battle = a[0]
	var f: Dictionary = G.fields(b)[0]
	f.A.ledger = 0.0; f.B.ledger = 0.0; f.B.fn = 0; f.B.ft = 0
	assert_eq(Fields.bar(b, f), [100, 100])
	var all := Fields.joined(f, "B")
	var one: float = f.B.ids[a[2][0].id]
	G.kill(b, a[2][0])
	assert_almost_eq(Fields.morale(b, f, "B"), 100.0 - Fields.LOSS * one / all, 0.01)
	a[2][1].routed = true
	assert_almost_eq(Fields.morale(b, f, "B"), 100.0 - Fields.LOSS * one * 1.7 / all, 0.01)
	a[2][1].routed = false
	b.take_events()
	for i in 5: Army.flanked(b, a[2][2])
	assert_eq(float(f.B.ledger), 3.0, "three at most in a turn")
	assert_eq(b.events.filter(func(e: Dictionary) -> bool: return e.e == "ledger" and e.field == f.id).size(), 3)
	assert_eq(Fields.morale(b, f, "A"), 100.0)

func test_a_general_falls_in_a_field_and_is_carried_off() -> void:
	for side: String in ["A", "B"]:
		var b := G.war()
		G.lines(b, 5, 5)
		var g := G.put(b, side, 0, 2 if side == "A" else -1, "hero", {"hero": true, "name": "Menon"}) if side == "A" else G.put(b, side, 0, -1, "hoplite", {"boss": "hamilcar"})
		var away := G.far(b, side)
		_blow(b, b.side_units("A")[2], b.side_units("B")[2])
		var f: Dictionary = G.fields(b)[0]
		var was := Fields.morale(b, f, side)
		var near: Unit = b.side_units(side)[2]
		var heart := near.mor
		var calm := away.mor
		G.kill(b, g)
		assert_almost_eq(Fields.morale(b, f, side), was - Army.LORD, 0.01, side)
		assert_eq(near.mor, heart - Army.LORD_NEAR)
		assert_eq(away.mor, calm, "nobody hears of it across the island")
		assert_gt(int(b.scenario.state.generalDown[side]), 0)
		assert_false(b.over, "it doesn't end a war")

func test_his_general_is_back_after_three_turns() -> void:
	var b := G.war()
	b.auto = true
	G.lines(b, 3, 3, "hoplite", "hoplite")
	var g := G.put(b, "B", 0, -2, "hoplite", {"boss": "hamilcar"})
	G.kill(b, g)
	var t := b.turn
	# (War counts the days for both sides, so that nobody counts them twice)
	var w := b.scenario as War
	for i in 3:
		assert_null(Army.general(b, "B"), "turn %d" % b.turn)
		Fields.turn(b, "B")
		w._general_back("B")
		b.turn += 1
	assert_null(Army.general(b, "B"))
	w._general_back("B")
	assert_eq(b.turn - t, 3)
	var back := Army.general(b, "B")
	assert_not_null(back)
	assert_eq(back.boss, "hamilcar")
	assert_lt(HexMap.dist(back, (b.scenario as War).cap_cell("B")), 3)

func test_a_taken_general_never_comes_back() -> void:
	var b := G.war()
	b.scenario.state.generalDown.B = -1
	for i in 6: Fields.turn(b, "B"); (b.scenario as War)._general_back("B")
	assert_null(Army.general(b, "B"))
	assert_eq(b.scenario.state.generalDown.B, -1)

func test_the_forecast_says_when_a_blow_would_break_them() -> void:
	var a := _fight(4, 4)
	var b: Battle = a[0]
	var f: Dictionary = G.fields(b)[0]
	var t := Army.toll(b, a[1][2], a[2][2], b.forecast(a[1][2], a[2][2]))
	assert_false(t.breaks)
	f.B.ledger = 95.0
	a[2][2].hp = 1.0
	t = Army.toll(b, a[1][2], a[2][2], b.forecast(a[1][2], a[2][2]))
	assert_true(t.breaks)
	assert_eq(Army.toll_words(t), "This breaks their army.")
	var lone := G.war()
	var y := G.lines(lone, 1, 1)
	assert_eq(Army.toll_words(Army.toll(lone, y[0][0], y[1][0], lone.forecast(y[0][0], y[1][0]))), "", "no army there to break")

func test_what_a_blow_does_is_what_its_forecast_said() -> void:
	# the blow that opens a field, or brings a company into one, is still the blow that was forecast
	var b := G.war()
	var x := G.lines(b, 3, 3)
	var d: Unit = x[1][1]
	d.sides = 1 << posmod(HexMap.dir_to(b.hex_of(d), b.hex_of(x[0][1])) + 2, 6)
	assert_eq(b.pressed(d, b.hex_of(x[0][1])), 0, "no field, no second side")
	Fields.opened(b, x[0][1], d)
	assert_eq(G.fields(b).size(), 1)
	assert_eq(b.pressed(d, b.hex_of(x[0][1])), 0)
	b.newly = {}
	assert_eq(b.pressed(d, b.hex_of(x[0][1])), 1, "from the next one on it counts")

# ------------------------------------------------------------------ breath and bolting

func test_breath_and_bolting_only_in_a_field() -> void:
	for opened: bool in [false, true]:
		var b := G.war()
		G.lines(b, 4, 4)
		var tired := G.put(b, "A", 0, 4)
		var beast := G.put(b, "B", 0, -1, "elephant")
		if opened:
			_blow(b, b.side_units("A")[1], b.side_units("B")[1])
			if Fields.of(b, tired).is_empty(): Fields._join(b, G.fields(b)[0], tired)
		tired.hp = 20.0
		assert_eq(Breath.due(b, tired), opened)
		assert_eq(Bolting.can(b, beast), opened)

# ------------------------------------------------------------------ two fields

func test_two_that_touch_become_the_older_one() -> void:
	var b := G.war()
	var x := G.lines(b, 3, 3, "hoplite", "hoplite", -4)
	var y := G.lines(b, 3, 3, "hoplite", "hoplite", 4)
	_blow(b, x[0][0], x[1][0])
	_blow(b, y[0][2], y[1][2])
	assert_eq(G.fields(b).size(), 2)
	var f: Dictionary = G.fields(b)[0]
	var g: Dictionary = G.fields(b)[1]
	f.A.ledger = 4.0; g.A.ledger = 7.0; g.last = b.turn + 1
	Fields.turn_over(b, "A")
	assert_eq(G.fields(b).size(), 2, "too far apart")
	var link := G.put(b, "A", -1, 1)
	var gap := G.put(b, "A", 1, 1)
	Fields.turn_over(b, "A")
	Fields.turn_over(b, "A")
	assert_eq(G.fields(b).size(), 1)
	var one: Dictionary = G.fields(b)[0]
	assert_eq(one.id, f.id, "the older")
	assert_eq(float(one.A.ledger), 11.0, "with both ledgers")
	assert_eq(int(one.last), b.turn + 1)
	assert_eq(Fields.came(one, "A"), 8)
	assert_eq(Fields.came(one, "B"), 6)
	for u: Unit in [link, gap, x[0][0], y[0][0]]: assert_eq(Fields.of(b, u).id, f.id)
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "field" and e.what == "close" and e.how == "merged" and e.into == f.id))

func test_a_blow_from_one_into_another_joins_them() -> void:
	var b := G.war()
	var x := G.lines(b, 3, 3, "hoplite", "hoplite", -4)
	var y := G.lines(b, 3, 3, "hoplite", "hoplite", 5)
	_blow(b, x[0][0], x[1][0])
	_blow(b, y[0][2], y[1][2])
	Fields.opened(b, x[0][0], y[1][0])
	assert_eq(G.fields(b).size(), 1)
	assert_eq(G.fields(b)[0].id, 1)

# ------------------------------------------------------------------ leaving

func test_a_company_that_marches_off_has_left_and_isnt_lost() -> void:
	var a := _fight(5, 3)
	var b: Battle = a[0]
	var f: Dictionary = G.fields(b)[0]
	var u: Unit = a[1][0]
	b.place_unit(u, b.map.hex_at(G.mid(b).q - 1, G.mid(b).r + 3))
	Fields.turn_over(b, "A")
	assert_eq(Fields.of(b, u).id, f.id, "still near enough")
	b.place_unit(u, b.map.hex_at(G.mid(b).q - 2, G.mid(b).r + 6))
	Fields.turn_over(b, "A")
	assert_eq(Fields.of(b, u), {})
	assert_eq(Fields.came(f, "A"), 4)
	assert_eq(Fields.bar(b, f)[0], 100)

func test_an_army_that_gets_away_has_not_broken() -> void:
	var a := _fight(5, 5)
	var b: Battle = a[0]
	G.kill(b, a[1][0]); G.kill(b, a[1][1])
	for u: Unit in b.side_units("A"): b.occ.erase(b.hex_of(u).i)
	for i in 3:
		var u: Unit = a[1][2 + i]
		u.q = G.mid(b).q - 4 + i; u.r = G.mid(b).r + 7
		b.occ[b.hex_of(u).i] = u
	Fields.turn_over(b, "A")
	assert_eq(G.fields(b).size(), 0)
	assert_false(G.has(b, "break"))
	assert_false(a[1][3].routed)

func test_one_gone_to_sea_is_not_lost_and_one_gone_for_good_is() -> void:
	var a := _fight(5, 5)
	var b: Battle = a[0]
	var f: Dictionary = G.fields(b)[0]
	var u: Unit = a[1][0]
	b.occ.erase(b.hex_of(u).i); b.units.erase(u)
	assert_lt(Fields.bar(b, f)[0], 100, "nobody knows where it is, so it's gone")
	b.scenario.state.ships = [{"id": u.id, "side": "A", "unit": u.to_dict(), "path": [0], "turns": 1, "left": 1, "to": 0, "loss": 0.0, "towns": [], "late": false}]
	Fields.settle(b)
	assert_eq(Fields.bar(b, f)[0], 100, "it has taken ship")
	assert_eq(Fields.came(f, "A"), 4)

func test_a_quiet_field_closes() -> void:
	var a := _fight()
	var b: Battle = a[0]
	var last := b.turn
	for i in 3:
		b.turn = last + i
		Fields.turn(b, "A")
		assert_eq(G.fields(b).size(), 1, "%d turns after the last blow" % i)
	b.turn = last + 3
	Fields.turn(b, "B")
	assert_eq(G.fields(b).size(), 1, "not in the middle of a turn")
	Fields.turn(b, "A")
	assert_eq(G.fields(b).size(), 0)

# ------------------------------------------------------------------ the break

func test_down_to_the_last_it_breaks_and_the_war_goes_on() -> void:
	var a := _fight(5, 5)
	var b: Battle = a[0]
	var elsewhere := G.far(b, "B")
	for i in 4:
		G.kill(b, a[2][i])
		if G.fields(b)[0].broke == "": assert_false(b.check_end())
	assert_false(b.over)
	assert_eq(G.fields(b)[0].broke, "B")
	assert_true(G.has(b, "break"))
	assert_true(a[2][4].routed)
	assert_true(Fields.is_broken(b, a[2][4]))
	assert_false(elsewhere.routed, "only those who were there")
	assert_eq(T.invariants(b), [])

func test_five_of_seven_is_enough_and_four_with_the_general_and_a_few_flank_blows() -> void:
	for lord: bool in [false, true]:
		var a := _fight(7, 7)
		var b: Battle = a[0]
		var f: Dictionary = G.fields(b)[0]
		f.B.ledger = Army.LORD + 4.0 if lord else 0.0
		var n := 0
		while f.broke == "":
			G.kill(b, a[2][n]); n += 1
			b.check_end()
		assert_eq(n, 4 if lord else 5)

func test_next_to_nothing_left_at_the_end_of_a_turn_is_nothing() -> void:
	for side: String in ["A", "B"]:
		var a := _fight()
		var b: Battle = a[0]
		var f: Dictionary = G.fields(b)[0]
		f[side].ledger = 97.0
		assert_false(b.check_end())
		assert_eq(f.broke, "")
		Fields.turn_over(b, "A")
		b.check_end()
		assert_eq(f.broke, side)

func test_a_break_costs_will_and_is_told_to_his_council() -> void:
	# Will and Scheme are other people's: this only asks that nothing falls over and that the field is still there for them
	var a := _fight()
	var b: Battle = a[0]
	G.fields(b)[0].B.ledger = 200.0
	b.check_end()
	assert_eq(G.fields(b)[0].broke, "B")
	assert_eq(int(G.fields(b)[0].at) >= 0, true)

func test_broken_men_go_home_and_rally_there_in_three_turns() -> void:
	for x: Array in [["car", 3], ["rom", 2]]:
		var b := G.war(x[0])
		var w := b.scenario as War
		var l := G.lines(b, 5, 5)
		_blow(b, l[0][2], l[1][2])
		l[1][0].hp = 30.0
		G.fields(b)[0].B.ledger = 200.0
		var far: float = Fields.homeward(b, "B")[b.hex_of(l[1][1]).i]
		b.check_end()
		WarPursuit.choose(b, "go")
		assert_lt(Fields.homeward(b, "B")[b.hex_of(l[1][1]).i], far, "on the way already")
		var t0 := b.turn
		# nothing brings them round sooner: not Rome's own rally, not their morale
		for u in b.side_units("A"): b.occ.erase(b.hex_of(u).i); b.units.erase(u)
		w.bld(w.cap_town("A")).walls = 9          # nothing else of the war matters here
		b.mk_unit("hoplite", "A", w.cap_cell("A").q, w.cap_cell("A").r, {"fac": "mac"})
		for i in 9: if l[1][1].routed and not b.over: b.end_player_turn()
		assert_false(b.over, "%s %s" % [b.end_text, w.state.why])
		assert_eq(b.turn - t0 - 1, x[1], "back in %d turns for %s" % [x[1], x[0]])
		assert_false(Fields.is_broken(b, l[1][1]))
		assert_lt(Fields.homeward(b, "B")[b.hex_of(l[1][1]).i], far - 3.0, "nearer home by a march or more")
		assert_true(w.towns_of("B").size() > 0)
		assert_lte(l[1][0].hp, 60.0, "with what they had left")

func test_nobody_rallies_with_an_enemy_beside_him() -> void:
	var a := _fight()
	var b: Battle = a[0]
	G.fields(b)[0].B.ledger = 200.0
	b.check_end()
	WarPursuit.choose(b, "go")
	b.turn += 5
	var u: Unit = a[2][0]
	var c := b.free_near(b.hex_of(u))
	b.place_unit(a[1][0], c)
	a[1][0].routed = false
	Fields.turn(b, "B")
	assert_true(u.routed)
	b.place_unit(a[1][0], b.map.hex_at(G.mid(b).q, G.mid(b).r + 6))
	Fields.turn(b, "B")
	assert_false(u.routed)
	assert_eq(u.mor, Fields.HEART)

func test_a_side_with_no_town_loses_them() -> void:
	var a := _fight()
	var b: Battle = a[0]
	var w := b.scenario as War
	G.fields(b)[0].B.ledger = 200.0
	b.check_end()
	WarPursuit.choose(b, "go")
	for t in w.state.towns: if t.side == "B": t.side = "N"
	Fields.turn(b, "B")
	assert_eq(b.side_units("B").size(), 0)
	assert_eq(b.scenario.state.broken, {})
	assert_true(G.has(b, "leave"))

func test_both_break_and_whoever_is_acting_has_won() -> void:
	for side: String in ["A", "B"]:
		var a := _fight()
		var b: Battle = a[0]
		b.turn_side = side
		if side == "B": b.phase = "enemy"
		G.fields(b)[0].A.ledger = 200.0; G.fields(b)[0].B.ledger = 200.0
		Fields.settle(b)
		assert_eq(G.fields(b)[0].broke, Army.other(side))

func test_general_runs_with_them_and_is_himself_next_turn() -> void:
	var b := G.war()
	G.lines(b, 5, 5)
	var g := G.put(b, "A", 0, 2, "hero", {"hero": true, "name": "Menon"})
	var at := b.hex_of(g).i
	_blow(b, b.side_units("A")[2], b.side_units("B")[2])
	G.fields(b)[0].A.ledger = 200.0
	b.check_end()
	assert_eq(int(G.fields(b)[0].at), at, "the wagons stand where he stood")
	assert_true(g.routed)
	assert_false(b.can_order(g))
	b.turn += 1
	Fields.turn(b, "A")
	assert_false(g.routed)
	assert_true(b.side_units("A")[0].routed)

# ------------------------------------------------------------------ saves, and the danger display

func test_a_field_survives_a_save() -> void:
	var a := _fight(6, 6)
	var b: Battle = a[0]
	G.kill(b, a[1][0]); G.kill(b, a[2][0])
	b.check_end()
	var c := G.again(b)
	assert_eq(JSON.stringify(G.again(c).to_dict()), JSON.stringify(c.to_dict()))
	assert_eq(Fields.bar(c, G.fields(c)[0]), Fields.bar(b, G.fields(b)[0]))
	assert_eq(c.world_hash(), b.world_hash())
	assert_eq(Fields.of(c, c.unit_by_id(a[1][2].id)).id, 1)
	# and broken men still know when to come together
	G.fields(c)[0].B.ledger = 200.0
	c.check_end()
	WarPursuit.choose(c, "go")
	var d := G.again(c)
	assert_eq(d.scenario.state.broken, c.scenario.state.broken)
	assert_eq(d.unit_by_id(a[2][3].id).routed, true)

func test_a_field_changes_what_the_enemy_would_do() -> void:
	var a := _fight()
	var b: Battle = a[0]
	var h := b.world_hash()
	G.fields(b)[0].A.ledger = 50.0
	assert_ne(b.world_hash(), h)

func test_a_march_in_a_field_can_be_taken_back() -> void:
	var a := _fight()
	var b: Battle = a[0]
	var u: Unit = a[1][0]
	b.start_turn("A")
	u.acted = false
	var from := b.hex_of(u)
	var to: Cell = b.map.hex_at(u.q, u.r + 1)
	b.cp = 5
	var before := JSON.stringify(b.scenario.state)
	assert_true(b.order_move(u, to))
	b.order_undo(u, from)
	assert_eq(JSON.stringify(b.scenario.state), before)

func test_groups() -> void:
	var b := G.war()
	G.lines(b, 3, 0, "hoplite", "hoplite", -4)
	G.lines(b, 2, 0, "hoplite", "hoplite", 5)
	var g := Fields.groups(b, "A").map(func(x: Array) -> int: return x.size())
	g.sort()
	assert_eq(g, [2, 3])
	assert_eq(Fields.groups(b, "A", 20).size(), 1)

func test_the_story_has_none_of_it() -> void:
	var b := T.beach()
	Fields.opened(b, b.side_units("A")[0], b.side_units("B")[0])
	assert_false(Fields.any(b))
	assert_eq(Fields.of(b, b.side_units("A")[0]), {})
	assert_eq(b.newly, {})
	assert_false(WarPursuit.asking(b))
	assert_eq(WarPursuit.choices(b), [])
