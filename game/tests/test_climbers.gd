extends GutTest
## Lilybaeum: one company up the wall before the first turn, unseen until it strikes, shows its flags or opens the gate.

func _lily(sent := true, to := 0) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 3
	var b := Chapters.make("lily").build(c, 1.0, 7)
	Plan.end(b)
	b.auto = true
	if sent: assert_true(Climbers.send(b, Climbers.who(b)[0]))
	if to:
		b.start()
		# the engines are left out of it, so the gate is still there to be opened
		for u in b.side_units("A"): u.order = "hold"
		while b.turn < to and not b.over: _wait(b)
	b.events.clear()
	return b

func _wait(b: Battle) -> void:
	for u in b.side_units("A"): u.acted = true; u.hp = u.maxhp
	b.end_player_turn()

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

func test_who_can_go_and_change_your_mind() -> void:
	var b := _lily(false)
	var men := Climbers.who(b)
	assert_gt(men.size(), 1)
	for u: Unit in men: assert_true(u.cls in Battle.FOOT and not u.hero and not u.king and not u.ally)
	var his: Array = b.side_units("A").filter(func(o: Unit) -> bool: return o.wing != "")
	assert_gt(his.size(), 0)
	for o: Unit in his: assert_false(o in men, "a marshal's men aren't yours to send")
	var u: Unit = men[0]
	var at := b.hex_of(u)
	assert_true(Climbers.words(u).contains(str(Climbers.fall_of(u))))
	assert_true(Climbers.send(b, u))
	assert_false(u.alive())
	assert_null(b.unit_at(at))
	assert_true(Climbers.send(b, men[1]), "somebody else instead")
	assert_eq(b.hex_of(u), at)
	assert_true(u.alive())
	assert_true(Climbers.call_back(b))
	assert_true(men[1].alive())
	assert_eq(T.invariants(b), [])
	b.start()
	assert_false(Climbers.can_send(b, u), "too late now")

func test_they_come_up_on_turn_four_a_tenth_short_and_nobody_sees_them() -> void:
	var b := _lily(true, 3)
	var u := Climbers.company(b)
	assert_true(u.hid)
	_wait(b)
	assert_eq(b.turn, 4)
	assert_true(u.alive() and u.unseen)
	assert_eq(u.hp, u.maxhp - Climbers.fall_of(u))
	assert_lte(HexMap.dist(u, b.map.at(5, 1)), 2)
	assert_eq(b.cost(u), 0)
	assert_true(b.can_order(u))
	for e in b.side_units("B"): assert_false(b.targets_from(e, b.hex_of(e)).has(u))
	b.compute_intent()
	assert_false(b.intent.hits.has(u.id))
	assert_eq(T.invariants(b), [])

func test_the_flags_shake_his_army() -> void:
	var b := _lily(true, 4)
	var u := Climbers.inside(b)
	var was := Army.morale(b, "B")
	var near: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "" and not o.routed and HexMap.dist(o, u) <= Climbers.SIGHT)[0]
	var heart := near.mor
	assert_true(Climbers.show_flags(b))
	assert_lt(near.mor, heart, "and whoever is standing under them most of all")
	assert_false(near.routed)
	assert_eq(Army.morale(b, "B"), was - Climbers.FLAGS)
	assert_false(u.unseen)
	assert_true(u.acted)
	assert_false(Climbers.show_flags(b))

func test_the_gate_opens_from_inside_on_the_second_turn() -> void:
	var b := _lily(true, 4)
	var u := Climbers.inside(b)
	var g := b.map.at(6, 4)
	assert_true(g.has_gate())
	var beside: Cell = b.map.neighbors(g).filter(func(c: Cell) -> bool: return c.col < 6 and c.cost() < 99)[0]
	if b.unit_at(beside): b.remove_unit(b.unit_at(beside))
	b.place_unit(u, beside)
	assert_ne(Climbers.open_why(b), "", "not yet")
	_wait(b)
	assert_true(u.unseen, "a turn beside his men and they've noticed nothing")
	g.gate_hp = 200
	assert_true(Climbers.open_gate(b), Climbers.open_why(b))
	assert_false(g.has_gate())
	assert_false(u.unseen)
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "gate" and e.broken))

func test_a_blow_gives_them_away_and_so_does_the_light() -> void:
	var b := _lily(true, 4)
	var u := Climbers.inside(b)
	var e: Unit = b.side_units("B")[0]
	for n in b.map.neighbors(b.hex_of(e)):
		if b.unit_at(n) == null and n.cost() < 99: b.place_unit(u, n); break
	b.attack(u, e)
	assert_false(u.unseen)
	var d := _lily(true, 4)
	d.turn = Climbers.LIGHT
	Climbers.turn(d, d.turn)
	assert_null(Climbers.inside(d))

func test_they_are_saved_on_the_ropes_and_in_the_town() -> void:
	for t in [2, 4]:
		var b := _lily(true, t)
		var d := _again(b)
		d.auto = true
		assert_eq(d.scenario.state.rope, b.scenario.state.rope)
		var u := Climbers.company(d)
		assert_eq([u.hid, u.unseen], [t < 4, t == 4])
		assert_false(d.lair.values().has(u))
		while d.turn < 5 and not d.over:
			for x: Battle in [b, d]: _wait(x)
		assert_eq(Climbers.company(d).hp, Climbers.company(b).hp)
		assert_eq(d.scenario.state.rope, b.scenario.state.rope)

func test_a_save_from_before_there_were_climbers_plays_on() -> void:
	var b := _lily(false)
	b.start()
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	o.scenario.state.erase("rope") if o.has("scenario") and o.scenario is Dictionary and o.scenario.has("state") else null
	var d := Battle.from_dict(o)
	d.scenario.state.erase("rope")
	assert_false(Climbers.on(d))
	d.auto = true
	Bot.new(d).turn()
	if not d.over: d.end_player_turn()
	assert_eq(T.invariants(d), [])

func test_a_company_on_the_ropes_when_it_ends_comes_home() -> void:
	var b := _lily(true, 2)
	var u := Climbers.company(b)
	assert_false(Company.battle_line(u).begins_with("Broken"))
	assert_true(u.hid and u.hp > 0)

func test_the_bot_sends_them_and_uses_them() -> void:
	var b := _lily(false)
	var bot := Bot.new(b)
	bot.before()
	assert_not_null(Climbers.company(b))
	b.start()
	while not b.over and b.turn < 9:
		bot.turn()
		if not b.over: b.end_player_turn()
		assert_eq(T.invariants(b), [])
	if b.turn > 7: assert_true(b.scenario.state.rope.stage in ["flags", "gate", "seen"], b.scenario.state.rope.stage)
