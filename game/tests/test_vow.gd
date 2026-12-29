extends GutTest
## Decius Mus under Vesuvius (Vow, ChapterVesuvius): the line never lies, one blow is one wound, the lanes, the three who take him, and
## what his death does.

func _camp(flags := []) -> Campaign:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 9
	c.data.talents = 1200
	for r in c.data.roster: r.lvl = 9; r.hp += 45; r.atk += 9; r.def += 7
	for f: String in flags: c.data.flags[f] = 1
	c.bot_camp()
	return c

func _field(flags := [], s := 7, diff := 1.0) -> Battle:
	var b := Chapters.make("vesuvius").build(_camp(flags), diff, s)
	b.auto = true
	return b

## the vow has been made and it's our turn, with everybody of theirs but him out of the way
func _riding(diff := 1.0) -> Battle:
	var b := _field([], 7, diff)
	b.start()
	b.turn = 2
	Vow.of(b).stage = "riding"
	b.foe.mute = 999
	b.take_events()
	return b

func _foot(b: Battle, n := 0) -> Unit:
	return b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in Battle.INF and not u.hero and not u.king and u.wing == "")[n]
func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
## him on open ground, and `n` of ours beside him
func _round(b: Battle, n: int) -> Array[Unit]:
	var he := Vow.man(b)
	b.place_unit(he, b.scenario.at(8, 5))
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return not u.king and not u.hero and u.wing == "")
	for c in b.map.neighbors(b.hex_of(he)): if b.unit_at(c) and b.unit_at(c).side == "B": b.remove_unit(b.unit_at(c))
	var out: Array[Unit] = []
	for i in n: b.place_unit(ours[i], b.map.neighbors(b.hex_of(he))[i]); out.append(ours[i])
	return out

func test_he_says_it_when_his_first_turn_is_over() -> void:
	var b := _field()
	b.start()
	assert_true(Vow.on(b))
	assert_false(Vow.riding(b))
	assert_true(Vow.next(b).is_empty())
	var at := b.hex_of(Vow.man(b))
	assert_eq(at, Vow.spot(b), "he's standing on it")
	b.end_player_turn()
	assert_true(Vow.riding(b))
	assert_eq(b.hex_of(Vow.man(b)), at, "and he rides on his next turn")
	assert_not_null(Vow.next(b).from)
	assert_true(b.scenario.dies_well(Vow.man(b)))

func test_the_line_never_lies() -> void:
	var rode := 0
	for s: int in [3, 4, 5, 6]:
		var b := _field([], s)
		b.scenario.bot_how = "spare"
		b.start()
		while not b.over and b.turn < 9:
			Bot.new(b).turn()
			if b.over: break
			# (a bot's idle companies wander off by an older rule that has no lines on the screen)
			for u in b.side_units("A"): if u.wing == "": u.acted = true
			var x := Vow.next(b, true)
			b.take_events()
			b.end_player_turn()
			if x.is_empty(): continue
			for e: Dictionary in b.take_events():
				if e.e == "vow" and e.what == "ride":
					assert_eq(int(e.t), x.t.id if x.t else 0, "seed %d turn %d" % [s, b.turn])
					rode += 1
	assert_gt(rode, 5)

func test_asking_changes_nothing() -> void:
	var b := _riding()
	var was := JSON.stringify(b.to_dict())
	Vow.next(b, true)
	Vow.next(b)
	assert_eq(JSON.stringify(b.to_dict()), was)
	assert_eq(T.invariants(b), [])

func test_every_blow_is_one_wound() -> void:
	for diff: float in [1.0, 1.25]:
		var b := _riding(diff)
		var a := _round(b, 1)[0]
		var he := Vow.man(b)
		var n := Vow.WOUNDS
		assert_eq(Vow.left(b), n)
		for i in n:
			var f := b.forecast(a, he)
			assert_almost_eq(float(f.a.dmg), he.maxhp / float(n), 0.6)
			assert_almost_eq(float(f.kill_p), 1.0 if i == n - 1 else 0.0, 0.01, "the forecast says which blow kills him")
			a.acted = false
			b.attack(a, he)
			assert_eq(Vow.left(b), n - 1 - i)
			if he.alive(): b.place_unit(a, b.map.neighbors(b.hex_of(he))[0]) if b.unit_at(b.map.neighbors(b.hex_of(he))[0]) == null else null
		assert_false(he.alive())
		assert_eq(Vow.ended(b), "dead")

func test_his_death_and_they_never_run() -> void:
	var b := _riding()
	Army.hit(b, "B", 45.0, "test")
	var run: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return not Vow.is_he(b, u))[0]
	run.routed = true
	var a := _round(b, 1)[0]
	var he := Vow.man(b)
	he.hp = he.maxhp / 3.0
	a.acted = false
	b.attack(a, he)
	assert_eq(Vow.ended(b), "dead")
	assert_false(b.scenario.alive())
	assert_almost_eq(Army.morale(b, "B"), Vow.HEART, 0.5, "no lord's penalty, and everything before it is forgotten")
	assert_false(run.routed, "the ones who were running have come back")
	for u in b.side_units("B"): assert_true(u.firm)
	b.end_player_turn()
	for u in b.side_units("B"): assert_false(u.routed)

func test_three_beside_him_take_him_alive() -> void:
	var b := _riding()
	var men := _round(b, 2)
	assert_false(Vow.caught(b, men[1]))
	men = _round(b, 3)
	var was := Army.morale(b, "B")
	b.scenario.on_move(men[2], b.hex_of(men[2]))
	assert_eq(Vow.ended(b), "taken")
	assert_eq(int(Vow.of(b).by), men[2].id, "whoever made it three")
	assert_almost_eq(was - Army.morale(b, "B"), float(Vow.TAKEN), 0.5)
	assert_eq(str(b.scenario.state.general), "taken")
	assert_true(b.scenario.alive(), "he's a prisoner, and he can be asked about")
	assert_false(b.over, "his army is still there")
	for u in b.side_units("B"): assert_true(b.scenario.stuck(u), "and stands still this turn")
	b.turn += 1
	for u in b.side_units("B"): assert_false(b.scenario.stuck(u))

func test_he_goes_through_open_lanes() -> void:
	var b := _riding()
	var he := Vow.man(b)
	var u := _foot(b)
	b.place_unit(he, b.scenario.at(12, 5))
	b.place_unit(u, b.scenario.at(9, 5))
	for o in b.side_units("A"): if o != u: o.atk = 1.0
	for o in b.side_units("B"): if o != he and HexMap.dist(o, u) < 5: b.remove_unit(o)
	assert_eq(Vow.next(b).t, u)
	assert_true(b.scenario.meets(he, u) == false, "not when they're closed")
	u.acted = false
	assert_eq(Lanes.why_not(b, u), "")
	assert_true(Lanes.open(b, u))
	var x := Vow.next(b)
	assert_eq(x.t, u, "he can't see it until it's too late")
	assert_false(x.kills)
	var hp := [he.hp, u.hp]
	Vow.of(b).mark = u.id
	Vow.ride(b)
	assert_eq([he.hp, u.hp], hp, "nobody's touched")
	assert_eq(b.hex_of(he), x.to)
	assert_gt(b.hex_of(he).col, -1)
	assert_true(Vow.riding(b))
	assert_false(b.scenario.stuck(he), "he turns round quicker than a chariot")

func test_his_last_ride_shows() -> void:
	var b := _riding()
	var he := Vow.man(b)
	assert_false(Vow.next(b).kills)
	he.hp = he.maxhp / 3.0
	var x := Vow.next(b)
	if x.t: assert_eq(x.kills, b.can_counter(x.t, he, x.from))

func test_he_wont_stop_where_three_of_ours_are() -> void:
	var b := _riding()
	for s: int in [11, 12, 13]:
		var x := Vow.next(b)
		assert_lt(Vow.beside(b, x.from).size(), Vow.BESIDE)
		b.end_player_turn()
		if not Vow.riding(b): break

func test_nobody_strikes_him_unless_you_say_so() -> void:
	var b := _riding()
	var he := Vow.man(b)
	assert_true(b.scenario.spares(he))
	for o in b.side_units("A"):
		if o.wing == "": continue
		b.place_unit(he, b.scenario.at(8, 5))
		assert_false(b.can_counter(o, he, b.map.neighbors(b.hex_of(o))[0]), "Perdiccas' men take the blow")
	assert_false(RivalMind._foes(b).has(he))

func test_the_wing_can_be_the_third() -> void:
	var b := _riding()
	_round(b, 2)
	var w: Array = b.side_units("A").filter(func(u: Unit) -> bool: return u.wing != "")
	assert_gt(w.size(), 0)
	var free := Vow.ring(b)
	var u: Unit = w[0]
	b.place_unit(u, b.map.neighbors(free[1]).filter(func(c: Cell) -> bool: return b.unit_at(c) == null and HexMap.dist(c, Vow.man(b)) == 2)[0])
	u.acted = false
	var go := Vow.wing(b, u)
	assert_false(go.is_empty())
	assert_eq(HexMap.dist(go.go, Vow.man(b)), 1)
	b.place_unit(u, go.go)
	b.scenario.on_move(u, go.go)
	assert_eq(Vow.ended(b), "taken")
	assert_eq(int(Vow.of(b).by), u.id)

func test_the_spear_spoils_it() -> void:
	var b := _riding()
	var u := _foot(b)
	var at := Vow.spot(b)
	b.place_unit(Vow.man(b), b.scenario.at(8, 5))
	if b.unit_at(at): b.remove_unit(b.unit_at(at))
	b.place_unit(u, at)
	var was := Army.morale(b, "B")
	Vow.done(b)
	assert_eq(Vow.ended(b), "spoiled")
	assert_almost_eq(was - Army.morale(b, "B"), float(Vow.SPOILED), 0.5)
	assert_false(b.scenario.spares(Vow.man(b)))
	assert_false(b.scenario.dies_well(Vow.man(b)))
	assert_eq(Vow.wound(b, Vow.man(b)), 0.0, "a general like any other")
	assert_true(b.scenario.told(b.unit_by_id(int(Vow.of(b).guard[0]))).is_empty(), "and nobody needs to stand round it")

func test_none_of_his_stand_on_it() -> void:
	var b := _riding()
	var u: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return not Vow.is_he(b, o))[0]
	assert_true(b.scenario.bars(u).has(Vow.spot(b).i))
	assert_true(b.scenario.bars(_foot(b)).is_empty())

func test_what_you_did_before() -> void:
	var plain := _field()
	assert_eq(Vow.of(plain).escort.size(), 2, "Papirius wrote to him")
	assert_eq(Vow.of(plain).guard.size(), 2)
	var held := _field(["papiriusHeld"])
	assert_eq(Vow.of(held).escort.size(), 0)
	var fabius := _field(["fabiusJoined"])
	assert_eq(Vow.of(fabius).guard.size(), 4)
	assert_eq(fabius.side_units("A").filter(func(u: Unit) -> bool: return u.name == "Fabius' Horse").size(), 1)
	assert_eq(_field(["forksKilled"]).side_units("B").size(), plain.side_units("B").size() - 1)

func test_a_save_goes_on_as_it_was() -> void:
	var b := _field()
	b.start()
	for i in 2: Bot.new(b).turn(); b.end_player_turn()
	var c := _again(b)
	c.auto = true
	assert_eq(JSON.stringify(Vow.of(c)), JSON.stringify(Vow.of(b)))
	for i in 3:
		if b.over: break
		var x := Vow.next(b, true)
		var y := Vow.next(c, true)
		assert_eq(x.size(), y.size())
		if x.get("t") != null: assert_eq(x.t.id, y.t.id)
		for z: Battle in [b, c]: Bot.new(z).turn(); z.end_player_turn()
	assert_eq(Vow.of(c).stage, Vow.of(b).stage)

func test_whole_battles_end_and_break_no_rules() -> void:
	for how: String in ["good", "spare", "blind", "spear"]:
		var b := _field([], 21)
		b.scenario.bot_how = how
		b.start()
		while not b.over and b.turn < 31:
			Bot.new(b).turn()
			assert_eq(T.invariants(b), [], how)
			if not b.over: b.end_player_turn()
			assert_eq(T.invariants(b), [], how)
		assert_true(b.over, how)

func test_that_evening() -> void:
	for i in 3:
		var b := _field()
		b.start()
		Vow.of(b).end = "taken"
		b.scenario.state.general = "taken"
		var o: Dictionary = b.scenario.outro()
		assert_eq(o.options.size(), 3)
		var r: Dictionary = b.scenario.choose(i)
		assert_true(b.scenario.camp.flag(ChapterVesuvius.DID[1][i]))
		assert_gt(r.lines.size(), 0)
		assert_false(r.get("final", false), "Rome is still to come")
	for i in 2:
		var b := _field()
		b.scenario.state.general = "dead"
		assert_eq(b.scenario.outro().options.size(), 2)
		b.scenario.choose(i)
		assert_true(b.scenario.camp.flag(ChapterVesuvius.DID[0][i]))

func test_elsewhere_there_is_no_vow() -> void:
	var b := T.beach()
	assert_false(Vow.on(b))
	assert_false(Vow.riding(b))
	assert_true(Vow.next(b).is_empty())
	assert_eq(Vow.ended(b), "")

## (an outsider's five faults with it) nobody of ours strikes him without being told, whatever he'd get for it
func test_men_on_standing_orders_leave_him_alone() -> void:
	var b := _riding()
	var he := Vow.man(b)
	var three := _round(b, 2)
	for u in b.side_units("A"): u.acted = false; u.paid = -1
	var plan := Standing.plan(b)
	for id: int in plan: assert_ne(int(plan[id].strike), he.id, b.unit_by_id(id).name)
	# nor do they come and stand beside him
	for id: int in plan:
		if b.unit_by_id(id) in three: continue
		assert_gt(HexMap.dist(plan[id].go, he), 1, b.unit_by_id(id).name)

func test_he_pulls_up_where_there_is_still_something_to_do() -> void:
	for s: int in [3, 4, 5]:
		var b := _field([], s)
		b.scenario.bot_how = "good"
		b.start()
		while not b.over and b.turn < 10 and str(Vow.of(b).stage) != "over":
			Bot.new(b).turn()
			b.take_events()
			b.end_player_turn()
			var got := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "vow" and e.what == "taken")
			assert_eq(got.size(), 0, "seed %d turn %d: caught by riding into them" % [s, b.turn])

func test_the_line_is_true_with_companies_left_to_themselves() -> void:
	var rode := 0
	for s: int in [3, 4, 5, 6, 8, 9]:
		var b := _field([], s)
		b.scenario.bot_how = "good"
		b.start()
		for u in b.side_units("A"): u.order = "with"
		while not b.over and b.turn < 9:
			# (every other company is told nothing, and goes by its standing order)
			var by := b.side_units("A").filter(func(u: Unit) -> bool: return u.wing == "" and not u.king and not u.hero)
			for i in by.size(): if i % 2 == b.turn % 2 and b.cp > 1 and b.can_order(by[i]): b.finish_unit(by[i])
			var x := Vow.next(b, true)
			if x.get("t") != null and Lanes.why_not(b, x.t) == "": Lanes.open(b, x.t); x = Vow.next(b, true)
			b.take_events()
			b.end_player_turn()
			for u in b.side_units("A"): if u.order == "": u.order = "with"
			if x.is_empty(): continue
			var here := -1
			for e: Dictionary in b.take_events():
				if e.e == "vow" and e.what == "ride":
					assert_eq(int(e.t), x.t.id if x.t else 0, "seed %d turn %d" % [s, b.turn])
					rode += 1
				if e.e == "lanes" and e.what == "through": here = int(e.to)
			if here >= 0 and x.get("to") != null: assert_eq(here, x.to.i, "where he pulled up, seed %d turn %d" % [s, b.turn])
	assert_gt(rode, 6)
