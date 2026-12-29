extends GutTest
## What an army has left: what takes it down, what brings it back, the camps, the break, and that killing the general
## never decides a battle alone.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _battle(key := "beach", seed_v := 7) -> Battle:
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	var b := Chapters.make(key).build(c, 1.0, seed_v)
	b.auto = true
	b.start()
	# these are about the army and not what its general is up to, so nobody is in hiding and there is no plan to break
	Plan.end(b)
	b.events.clear()
	return b

func _field(field := "beach", end := 0, seed_v := 5, purse := 1000) -> Battle:
	return FieldBattle.create({"field": field, "end": end, "pfac": "mac", "foe": "car", "purse": purse, "tod": "day", "wx": "clear", "diff": 1.0, "seed": seed_v, "army": FieldBattle.buy("mac", purse, seed_v + 1)})

func _men(b: Battle, side: String) -> Array[Unit]: return b.side_units(side).filter(func(u: Unit) -> bool: return Army.counts(u))
func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

## the whole of `side` lined up where nobody touches it, so a test can beat it a company at a time
func _kill(b: Battle, u: Unit) -> void: b.apply_damage(u, u.hp + 1, null)

func test_losses_routs_and_rallies() -> void:
	var b := _battle()
	assert_eq(Army.bar(b), [100, 100])
	var foes := _men(b, "B")
	var all := 0.0
	for u in foes: all += u.maxhp
	for x in b.scenario.coming(): all += Army.strength(x[0], x[1])
	var u: Unit = foes[0]
	u.hp = 1.0
	assert_eq(Army.morale(b, "B"), 100.0, "a hurt company still counts in full")
	u.routed = true
	assert_almost_eq(Army.morale(b, "B"), 100.0 - Army.LOSS * u.maxhp * Army.ROUTED / all, 0.01)
	u.routed = false
	assert_eq(Army.morale(b, "B"), 100.0, "a company that rallies gives it back")
	_kill(b, u)
	assert_almost_eq(Army.morale(b, "B"), 100.0 - Army.LOSS * u.maxhp / all, 0.01)
	assert_eq(Army.morale(b, "A"), 100.0)
	assert_true(b.take_events().any(func(e: Dictionary) -> bool: return e.e == "army"), "the screen is told")

func test_new_companies_raise_it() -> void:
	var b := _battle()
	_kill(b, _men(b, "B")[0])
	var was := Army.morale(b, "B")
	b.scenario.reserves(b.scenario.boss)
	assert_gt(Army.morale(b, "B"), was)

func test_men_he_is_sure_of_are_counted_before_they_come() -> void:
	var b := _battle("eryxA")
	_kill(b, _men(b, "B")[0])
	var was := Army.morale(b, "B")
	assert_eq(b.scenario.coming().size(), 8)
	for t in [3, 5, 7]: b.scenario.on_turn(t, "B")
	assert_eq(b.scenario.coming().size(), 0)
	assert_almost_eq(Army.morale(b, "B"), was, 0.5)
	var f := _field()
	assert_gt(f.scenario.coming().size(), 0, "a single battle's second line")

func test_blows_from_the_side_cost_and_only_so_much_a_turn() -> void:
	var b := _battle()
	var d := _men(b, "A")[0]
	for i in 5: Army.flanked(b, d)
	assert_eq(b.army.A.ledger, float(Army.FLANK_MAX))
	b.turn += 1
	Army.flanked(b, d)
	assert_eq(b.army.A.ledger, float(Army.FLANK_MAX + Army.FLANK))

func test_a_real_flank_attack_is_noticed() -> void:
	var b := _battle()
	var a := _men(b, "A")[0]
	var d := _men(b, "B")[0]
	for n in b.map.neighbors(b.hex_of(d)):
		if b.unit_at(n) or n.cost() >= 99: continue
		b.place_unit(a, n)
		break
	d.facing = posmod(HexMap.dir_to(b.hex_of(d), b.hex_of(a)) + 3, 6)
	b.attack(a, d)
	assert_eq(b.army.B.ledger, float(Army.FLANK))

func test_the_spear_weighs_on_whoever_has_lost_it() -> void:
	var b := _battle()
	b.spear.own = "A"
	assert_eq(Army.bar(b), [100, 92])
	b.spear.own = "B"
	assert_eq(Army.bar(b), [92, 100])
	b.spear.own = ""
	assert_eq(Army.bar(b), [100, 100])

func test_the_generals_death_is_heavy_and_never_wins_by_itself() -> void:
	for key: String in KEYS:
		if key == "rome": continue
		if key == "vesuvius": continue          # Decius wants to die, and it costs them nothing (test_vow)
		var b := _battle(key)
		var g := Army.general(b, "B")
		var near: Unit = null
		var far: Unit = null
		for u in _men(b, "B"):
			u.mor = 60.0
			if HexMap.dist(u, g) <= 2: near = u
			else: far = u
		_kill(b, g)
		if near: assert_eq(near.mor, 40.0, key)
		if far: assert_eq(far.mor, 48.0, key)
		assert_almost_eq(float(b.army.B.ledger), 18.0, 0.01)
		assert_eq(b.scenario.check(), "")
		assert_false(b.check_end(), key + " goes on")
		assert_eq(b.phase, "player")
	var f := _field()
	f.start()
	_kill(f, f.scenario.boss)
	assert_false(f.check_end(), "a single battle goes on too")

func test_his_death_leaves_the_army_ten() -> void:
	var b := _battle()
	b.army.B.ledger = 85.0
	_kill(b, Army.general(b, "B"))
	assert_eq(Army.bar(b)[1], 10)
	b = _battle()
	b.army.B.ledger = 95.0
	_kill(b, Army.general(b, "B"))
	assert_eq(Army.bar(b)[1], 5, "and never gives any back")

func test_the_kings_death_costs_ours_the_same() -> void:
	var b := _battle()
	b.king.left = 1
	_kill(b, King.unit(b))
	assert_true(b.king.dead)
	assert_eq(Army.bar(b)[0], 82)

func test_menons_death_still_loses() -> void:
	var b := _battle()
	b.army.B.ledger = 200.0
	_kill(b, b.hero_of("A"))
	assert_true(b.check_end())
	assert_false(b.won)

func test_an_army_with_one_company_left_is_broken() -> void:
	for key: String in KEYS:
		var b := _battle(key)
		var ours := _men(b, "A")
		for u in ours.slice(1): u.hp = 0; b.remove_unit(u)
		for u in Rivals.men(b): u.hp = 0; u.hid = false      # Ptolemy still to come would keep them fighting
		assert_eq(Army.fighting(b, "A"), 1)
		assert_true(b.check_end(), key)
		assert_false(b.won, "one company never wins")
	# not even when his army breaks at the same blow and it is our turn
	var both := _battle()
	both.turn_side = "A"
	for u in _men(both, "A").slice(1): u.hp = 0; both.remove_unit(u)
	both.army.B.ledger = 200.0
	assert_true(both.check_end())
	assert_false(both.won)
	var b2 := _battle("tunis")
	# the Iberians are still on the road until turn 5, so he isn't down to one company before that
	b2.scenario.on_turn(5, "B")
	for u in _men(b2, "B").slice(1): u.routed = true
	assert_true(b2.check_end())
	assert_true(Pursuit.asking(b2))

func test_men_still_to_come_keep_the_last_company_fighting() -> void:
	var b := _battle()
	for u in _men(b, "B").slice(1): u.routed = true
	assert_false(Army.broken(b, "B"), "the riders haven't come yet")
	b.scenario.on_turn(3, "B")
	for u in _men(b, "B").slice(1): u.routed = true
	assert_true(Army.broken(b, "B"))

func test_a_very_small_army_fights_to_its_last_company() -> void:
	var f := _field("beach", 0, 5, 700)
	f.start()
	for u in _men(f, "A").slice(1): f.remove_unit(u)
	assert_eq(Army.fielded(f, "A"), 1)
	assert_false(Army.broken(f, "A"))

func test_when_both_break_whoever_is_acting_has_won() -> void:
	for side in ["A", "B"]:
		var b := _battle("byrsa")
		b.turn_side = side
		b.army.A.ledger = 200.0; b.army.B.ledger = 200.0
		assert_true(b.check_end())
		assert_eq(b.won, side == "A")

func test_a_break_runs_ring_by_ring_from_the_weakest_company_in_contact() -> void:
	var b := _battle("byrsa")
	var foes := _men(b, "B")
	var u := foes[3]
	for n in b.map.neighbors(b.hex_of(u)):
		if b.unit_at(n) or n.cost() >= 99: continue
		b.place_unit(b.hero_of("A"), n); break
	u.mor = 5.0
	foes[0].mor = 1.0
	var rings := Army.rings(b, "B")
	assert_eq(rings[0], [u.id])
	var seen := []
	for r: Array in rings: seen.append_array(r)
	assert_eq(seen.size(), foes.size(), "everyone, once")
	for id in seen: assert_eq(seen.count(id), 1)
	for i in range(1, rings.size() - 1):
		for id in rings[i]: assert_true(rings[i - 1].any(func(o: int) -> bool: return HexMap.dist(b.unit_by_id(id), b.unit_by_id(o)) == 1))

func test_the_break_ends_a_battle_with_nothing_to_chase() -> void:
	var b := _battle("byrsa")
	var g := Army.general(b, "B")
	var at := {}
	for u in _men(b, "B"): at[u.id] = b.hex_of(u)
	b.army.B.ledger = 200.0
	b.after_action()
	assert_true(b.over and b.won)
	assert_false(g.alive())
	assert_gt(g.hp, 0.0, "taken, not killed")
	var names := b.take_events().map(func(e: Dictionary) -> String: return e.e)
	assert_lt(names.find("break"), names.find("move"), "they break, and then they run")
	assert_lt(names.find("move"), names.find("general"))
	assert_eq(names.back(), "end")
	for u in b.side_units("B"): assert_true(u.routed)
	assert_true(b.side_units("B").any(func(u: Unit) -> bool: return b.hex_of(u) != at[u.id]))
	assert_eq(T.invariants(b), [])

func test_what_becomes_of_each_general() -> void:
	var want := {"beach": "taken", "eryxA": "away", "eryxB": "taken", "halycus": "taken", "lily": "taken", "landing": "taken", "tunis": "fell", "byrsa": "taken", "forks": "taken", "luceria": "taken", "vesuvius": "taken"}
	for key: String in KEYS:
		if key == "rome": continue       # an army that can't be broken, with no general (test_halt.gd)
		var b := _battle(key)
		b.army.B.ledger = 200.0
		b.check_end()
		assert_eq(b.scenario.state.general, want[key], key)
	var h := _battle("halycus")
	assert_string_contains(str(h.scenario.outro().lines[0].t), "Gisgo's dead")
	h.army.B.ledger = 200.0
	h.check_end()
	assert_string_contains(str(h.scenario.outro().lines[0].t), "tied to his own wheel")

func test_bomilcar_goes_home_when_hanno_breaks_and_his_wing_is_no_part_of_it() -> void:
	var b := _battle("tunis")
	var wing: Array[Unit] = (b.scenario as ChapterTunis).wing
	assert_eq(Army.morale(b, "B"), 100.0)
	for u in wing: assert_false(Army.counts(u))
	b.army.B.ledger = 200.0
	b.check_end()
	for u in wing: assert_false(u.alive())
	b.scenario.after_action()
	assert_false(b.scenario.state.has("provoked"), "leaving isn't being hurt")
	assert_eq(b.slain, 0)

func test_eryx_is_held_or_the_riders_are_broken() -> void:
	var b := _battle("eryxA")
	b.turn = ChapterEryxA.HOLD - 1
	assert_eq(b.scenario.turn_done(), "")
	b.turn = ChapterEryxA.HOLD
	assert_false(b.check_end(), "he still has his go")
	for u in b.side_units("B"): b.remove_unit(u) if u != b.side_units("B")[-1] else b.place_unit(u, b.map.at(0, 0))
	b.phase = "player"; b.turn_side = "A"
	b.take_events()
	await b.end_player_turn()
	assert_true(b.won)
	assert_eq(b.turn, ChapterEryxA.HOLD, "won in the turns it was held for, so by turn 8 can be done by holding")
	var ev := b.take_events()
	assert_eq(ev[-1].e, "end", "nobody moves once it's won")
	assert_false(Pursuit.on(b), "nobody has broken")

func test_every_quarter_of_carthage_costs_him_four() -> void:
	var b := _battle("byrsa")
	var u := _men(b, "A")[0]
	for q: Dictionary in b.scenario.state.quarters.duplicate(): b.scenario.take_quarter(u, b.map.cells[int(q.i)])
	assert_eq(b.army.B.ledger, 12.0)

# ------------------------------------------------------------------ camps

func test_each_camp_stands_where_someone_can_walk_to_it() -> void:
	var want := {"beach": [5, 2], "eryxA": [9, 11], "eryxB": [8, 1], "halycus": [9, 0], "lily": [3, 3], "landing": [9, 0], "tunis": [8, 0], "byrsa": [], "forks": [], "luceria": [14, 8], "vesuvius": [18, 8], "rome": []}
	for key: String in KEYS:
		var b := _battle(key)
		var c := Army.camp(b, "B")
		if want[key].is_empty(): assert_null(c, key)
		else:
			assert_eq([c.col, c.row], want[key], key)
			assert_lt(c.cost(), 99)
	for f: String in FieldBattle.FIELDS:
		for end in 2:
			var b := _field(f, end)
			for s: String in ["A", "B"]: assert_lt(Army.camp(b, s).cost(), 99, "%s %d" % [f, end])
			assert_ne(Army.camp(b, "A"), Army.camp(b, "B"))
			var lord := b.hex_of(b.hero_of("A"))
			assert_lt(HexMap.dist(lord, Army.camp(b, "A")), HexMap.dist(lord, Army.camp(b, "B")), "%s %d: ours is behind us" % [f, end])

func test_taking_his_camp_pays_and_shakes_him_once() -> void:
	var b := _battle("halycus")
	var c := Army.camp(b, "B")
	var u := _men(b, "A")[0]
	u.routed = true
	b.place_unit(u, c)
	b.arrived(u)
	assert_not_null(Army.camp(b, "B"), "men on the run take nothing")
	u.routed = false
	b.arrived(u)
	assert_eq(b.army.B.ledger, 12.0)
	assert_eq(int(b.army.purse), 50)
	assert_null(Army.camp(b, "B"))
	b.arrived(u)
	assert_eq(b.army.B.ledger, 12.0)
	assert_eq(int(_again(b).army.purse), 50)

func test_he_can_take_ours() -> void:
	var b := _battle("halycus")
	var c := Army.camp(b, "A")
	assert_eq([c.col, c.row], [10, 11])
	var e := _men(b, "B")[0]
	if b.unit_at(c): b.remove_unit(b.unit_at(c))
	b.place_unit(e, c)
	b.arrived(e)
	assert_eq(b.army.A.ledger, 12.0)
	assert_eq(int(b.army.purse), 0)

## both sides think with the same head, so each is tried at each end
func test_companies_go_back_to_a_camp_in_danger_and_walk_into_an_empty_one() -> void:
	for side: String in ["A", "B"]:
		var b := _field("halycus", 0)
		b.start()
		for u in b.units.duplicate(): if u.alive() and Army.counts(u): b.remove_unit(u)
		var far := Army.camp(b, Army.other(side))
		var mine := Army.camp(b, side)
		var lord := Army.general(b, Army.other(side))
		var add := func(s: String, near: Cell, d: int) -> Unit:
			for h in b.map.within(near, d + 2):
				if HexMap.dist(h, near) == d and h.cost() <= 2 and not b.unit_at(h) and not h.edge: return b.mk_unit("libyan", s, h.q, h.r)
			return null
		if b.unit_at(mine): b.place_unit(b.unit_at(mine), b.free_near(far))
		var thief: Unit = add.call(Army.other(side), mine, 4)
		var guard: Unit = add.call(side, mine, 5 if side == "A" else 6)
		assert_true(Army.alarm(b, side))
		assert_eq(Army.errand(b, guard, b.move_range(guard)), mine, side + " goes back to it")
		b.place_unit(guard, mine)
		assert_true(Army.holds(b, guard))
		b.remove_unit(guard)
		b.place_unit(thief, b.map.neighbors(mine)[0] if b.map.neighbors(mine)[0].cost() < 99 else b.free_near(mine))
		assert_eq(Army.errand(b, thief, b.move_range(thief)), mine, "and it's walked into when it's empty")
		if lord: assert_true(lord.alive())

func test_what_he_is_shown_to_do_is_what_he_does_beside_a_camp() -> void:
	var b := _battle("halycus")
	var c := Army.camp(b, "A")
	for u in b.units.duplicate(): if u.alive() and not u.hero and u != b.scenario.boss: b.remove_unit(u)
	b.scenario.boss.duped = true
	b.spear = {}          # the pull of the camps alone
	var h := b.hero_of("A")
	var near: Array[Cell] = []
	for n in b.map.neighbors(c): if n.cost() <= 2 and not b.unit_at(n): near.append(n)
	b.place_unit(h, near[0])
	var at := b.map.at(10, 9) if not b.unit_at(b.map.at(10, 9)) else b.map.at(11, 9)
	var e := b.mk_unit("libyan", "B", at.q, at.r)
	b.compute_intent()
	var said: Dictionary = b.intent.list.filter(func(x: Dictionary) -> bool: return x.e == e.id)[0]
	b.phase = "enemy"; b.turn_side = "B"
	b.ai_unit(e, "advance")
	var went: Array = b.take_events().filter(func(x: Dictionary) -> bool: return x.e == "move" and x.id == e.id)
	var stood: Array = went[0].path.back() if went.size() else [at.q, at.r]
	assert_eq(stood, [said.q, said.r])

# ------------------------------------------------------------------ saves

func test_it_all_survives_a_save() -> void:
	var b := _battle("halycus")
	b.spear.own = "B"
	_kill(b, _men(b, "B")[0])
	_kill(b, Army.general(b, "B"))
	Army.flanked(b, _men(b, "A")[0])
	Army.hit(b, "A", 8, "plan")
	var c := _again(b)
	c.scenario.camp = Campaign.create()
	c.scenario.camp.data.ch = 2
	assert_eq(c.army, b.army)
	assert_eq(Army.bar(c), Army.bar(b))

func test_battles_saved_before_this_open_and_play_on() -> void:
	for key: String in ["beach", "eryxA", "tunis", "field"]:
		var b := _field() if key == "field" else _battle(key)
		b.auto = true
		if key == "field": b.start()
		var bot := Bot.new(b)
		for i in 2: if not b.over and not Pursuit.on(b): bot.turn(); b.end_player_turn()
		if b.over or Pursuit.on(b): b = _field() if key == "field" else _battle(key)
		var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
		o.erase("army"); o.erase("pursuit")
		var old := Battle.from_dict(o)
		old.auto = true
		if key != "field":
			old.scenario.camp = Campaign.create()
			old.scenario.camp.data.erase("wake")
			old.scenario.camp.data.ch = KEYS[key]
		assert_true(Army.on(old), key)
		assert_false(old.check_end(), key + " isn't over for being opened")
		assert_false(Bot.new(old).play(30).stall, key)
		assert_eq(T.invariants(old), [])

func test_an_old_save_with_an_army_nearly_gone_has_something_left() -> void:
	var b := _battle()
	for u in _men(b, "A").slice(1): u.hp = 0; b.remove_unit(u)
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	o.erase("army"); o.erase("pursuit")
	var old := Battle.from_dict(o)
	assert_gte(Army.bar(old)[0], 25)
	assert_false(old.check_end(), "it was still a fight when it was saved")

func test_war_keeps_no_count() -> void:
	var b := War.create("mac", "car", "s", 1.0, 3)
	assert_false(Army.on(b))
	b.start()
	assert_false(b.take_events().any(func(e: Dictionary) -> bool: return e.e in ["army", "ledger", "camp"]))
	assert_false(Army.on(_again(b)))

# ------------------------------------------------------------------ an army with next to nothing left

func test_an_army_at_three_or_less_breaks_when_a_turn_ends() -> void:
	for side: String in ["A", "B"]:
		for left in [Army.FAINT, Army.FAINT + 1]:
			for whose: String in ["A", "B"]:
				var b := _battle("halycus")
				for u in b.units: u.duped = u.side == "B"; u.order = "hold"
				b.army[side].ledger = 100.0 - left
				assert_eq(Army.bar(b)[0 if side == "A" else 1], left)
				assert_eq("breaks when this turn ends" in Army.words_breaks(b), left <= Army.FAINT)
				assert_false(b.check_end(), "not before the turn is over")
				# (nobody has struck anybody since, so what's left is left)
				b.turn_side = whose
				Army.falter(b)
				assert_eq(Army.broken(b, side), left <= Army.FAINT)
	var b := _battle("halycus")
	b.army.B.ledger = 98.0
	for u in b.side_units("A"): u.acted = true
	b.end_player_turn()
	assert_eq(b.army.broke, "B", "ending our own turn is enough")
	b = _battle("halycus")
	b.army.A.ledger = 98.0
	for u in b.side_units("A"): u.acted = true
	b.end_player_turn()
	assert_true(b.over and not b.won)

func test_a_blow_that_will_end_it_with_the_turn_says_so() -> void:
	var b := _battle("halycus")
	b.army.B.ledger = 98.0
	var a := _men(b, "A")[0]
	var d := _men(b, "B")[0]
	var t := Army.toll(b, a, d, b.forecast(a, d))
	assert_true(t.ends or t.breaks)
	if not t.breaks: assert_eq(Army.toll_words(t), "Their army will break when this turn ends.")
	b.army.B.ledger = 0.0
	assert_false(Army.toll(b, a, d, b.forecast(a, d)).ends)
