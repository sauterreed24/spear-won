extends GutTest
## What each power can do once in a war (rules/once.gd): the king, the consul's vow, the elephants and the engines, for you and for him.

func _war(me := "mac", foe := "car", seed_v := 5) -> War:
	var b := War.create(me, foe, "m", 1.0, seed_v)
	b.start()
	b.phase = "player"
	b.turn = 6
	return b.scenario as War

func _again(w: War) -> War: return Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict()))).scenario as War

## the two armies on a bare plain in the middle of the map: his general at `at`, and nobody anywhere else
func _plain(w: War) -> Cell:
	var b := w.battle
	for u in b.units.duplicate(): if u.alive() and not u.hero and u.boss == "": b.remove_unit(u)
	var best: Cell = null
	for c in b.map.cells:
		if b.map.within(c, 7).size() < 169: continue
		if best == null or HexMap.dist(c, b.map.at(b.map.cols / 2, b.map.rows / 2)) < HexMap.dist(best, b.map.at(b.map.cols / 2, b.map.rows / 2)): best = c
	for c in b.map.within(best, 7): if c.t != "town": c.t = "plain"; c.fire = 0
	return best

func _at(b: Battle, c: Cell, dq: int, dr: int) -> Cell: return b.map.hex_at(c.q + dq, c.r + dr)
func _put(w: War, t: String, side: String, c: Cell, facing := 0) -> Unit:
	var u := w.battle.mk_unit(t, side, c.q, c.r, {"fac": w.fac_of(side)})
	u.facing = facing
	return u

## general of `side` at the middle with three companies behind him, and three of the other side's in a line to the east
func _meet(w: War, side: String) -> Dictionary:
	var b := w.battle
	var c := _plain(w)
	var g := Once.general(w, side)
	b.place_unit(g, c)
	var o := Once.general(w, "B" if side == "A" else "A")
	if o: b.place_unit(o, _at(b, c, 3, -6))
	for i in 3: _put(w, "hoplite", side, _at(b, c, -1, i - 1))
	var they: Array[Unit] = []
	for i in 3: they.append(_put(w, "slinger", "B" if side == "A" else "A", _at(b, c, 2 + i, 0), 0))
	b._look_again()
	return {"c": c, "g": g, "they": they}

func _next_turn(w: War) -> void:
	w.battle.turn += 1
	for u in w.battle.units: u.acted = false; u.moved_now = false

func _rider(w: War, side: String) -> Unit: return Once.riders(w, side)[0]

# ------------------------------------------------------------------ calling it

func test_it_needs_an_army_and_a_few_days() -> void:
	var w := _war()
	_meet(w, "A")
	assert_eq(Once.can_call(w), "")
	w.battle.turn = 2
	assert_ne(Once.can_call(w), "")
	w.battle.turn = 6
	var u: Unit = w.battle.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	w.battle.remove_unit(u)
	assert_ne(Once.can_call(w), "", "two companies are not enough")

func test_each_power_has_its_own_and_only_once() -> void:
	for me: String in War.POWERS:
		var w := _war(me, "rom" if me != "rom" else "car")
		var m := _meet(w, "A")
		assert_true(Once.call_it(w, "A", _at(w.battle, m.c, 3, 0)), me)
		assert_eq(Once.can_call(w), "You've done that once in this war")
		assert_false(Once.ready(w, "A"), "he has a turn to get out of the way")
		var says: Array = w.battle.events.filter(func(e: Dictionary) -> bool: return e.e == "say")
		assert_eq(says.size(), 1)
		var back := _again(w)
		assert_eq(back.state.once.A.stage, "here", "it's in the save")
		assert_eq(back.battle.falling, w.battle.falling)
		assert_eq(Once.riders(back, "A").size(), {"mac": 1, "rom": 1, "car": 3, "syr": 0}[me])

func test_the_king_puts_heart_into_ours_and_takes_it_out_of_theirs() -> void:
	var w := _war()
	var m := _meet(w, "A")
	var mine: Unit = w.battle.unit_at(_at(w.battle, m.c, -1, 0))
	mine.mor = 40; m.they[0].mor = 60
	Once.call_it(w)
	assert_eq(mine.mor, 55.0)
	assert_eq(m.they[0].mor, 45.0)
	assert_eq(w.upkeep_of(_rider(w, "A")), 0.0)

# ------------------------------------------------------------------ the ride

func test_he_goes_through_all_of_them_and_does_what_the_forecast_says() -> void:
	var w := _war()
	var m := _meet(w, "A")
	Once.call_it(w)
	var k := _rider(w, "A")
	w.battle.place_unit(k, _at(w.battle, m.c, 1, 0))
	assert_ne(Once.why_not(w.battle, k), "", "not the turn he comes")
	_next_turn(w)
	assert_eq(Once.why_not(w.battle, k), "")
	var L := Once.next(w, k)
	assert_eq(L.hits.size(), 3)
	var f := Once.forecast(w.battle, k, L)
	var was: Array = m.they.map(func(u: Unit) -> float: return u.hp)
	assert_true(Once.ride(w.battle, k, L.key))
	for i in 3: assert_eq(m.they[i].hp, maxf(0.0, was[i] - f[i].dmg))
	assert_eq(w.battle.hex_of(k), _at(w.battle, m.c, 5, 0))
	assert_eq(Once.riders(w, "A").size(), 0)
	assert_false(Once.ride(w.battle, k, L.key), "once")

func test_close_ranks_stops_him() -> void:
	var w := _war()
	var m := _meet(w, "A")
	Once.call_it(w)
	var k := _rider(w, "A")
	var b := w.battle
	b.place_unit(k, _at(b, m.c, 1, 0))
	b.remove_unit(m.they[0])
	b.remove_unit(m.they[1])
	var wall := _put(w, "libyan", "B", _at(b, m.c, 3, 0), 0)
	var east := HexMap.dir_to(b.hex_of(k), b.hex_of(wall))
	wall.facing = (east + 3) % 6
	_next_turn(w)
	b._look_again()
	assert_true(Once.closed(b, wall, east))
	var L: Dictionary = Once.lines(b, k)[b.hex_of(wall).i]
	assert_eq(L.held, wall)
	assert_eq(L.hits, [wall] as Array[Unit])
	var hp: float = m.they[2].hp
	assert_true(Once.ride(b, k, L.key))
	assert_eq(b.hex_of(k), _at(b, m.c, 2, 0), "he pulls up in front of them")
	assert_eq(m.they[2].hp, hp, "and nobody behind them is touched")
	wall.facing = east
	assert_false(Once.closed(b, wall, east), "not with their backs to him")

func test_he_goes_home_after_three_turns_and_dies_for_good() -> void:
	var w := _war()
	_meet(w, "A")
	Once.call_it(w)
	var k := _rider(w, "A")
	for i in 3: _next_turn(w); Once.turn(w, "A"); assert_true(k.alive())
	_next_turn(w); Once.turn(w, "A")
	assert_false(k.alive())
	assert_eq(w.state.once.A.end, "left")
	assert_eq(int(w.state.will.A), 100)
	w = _war()
	_meet(w, "A")
	Once.call_it(w)
	k = _rider(w, "A")
	w.battle.apply_damage(k, 999, w.battle.side_units("B")[0])
	assert_eq(w.state.once.A.end, "killed")
	assert_eq(int(w.state.will.A), 100 + Once.KILLED)

# ------------------------------------------------------------------ the vow

func test_the_consul_dies_of_it_and_his_men_stand() -> void:
	for side: String in ["A", "B"]:
		var w := _war("rom", "car") if side == "A" else _war("car", "rom")
		var m := _meet(w, side)
		var b := w.battle
		assert_true(Once.call_it(w, side))
		_next_turn(w)
		var L := Once.next(w, m.g)
		assert_gt(L.hits.size(), 0)
		assert_true(Once.ride(b, m.g, L.key))
		assert_false(m.g.alive())
		assert_eq(w.state.once[side].end, "given")
		assert_true(w.taken_general(side), "somebody else leads now")
		assert_true(Once.given(w, side))
		assert_eq(Peace.price(w, Once._foe(side), "oath"), Peace.OATH, "nobody is holding him to anything")
		if side == "A":
			for x: Dictionary in WarTale.page(w): assert_false("prisoner" in str(x.x), str(x.x))
		else:
			for i in 3:
				w.battle.turn += 1
				assert_false("You have " in WarTalk.line(w, "herald").t)
		assert_eq(int(w.state.will[side]), 100, "it costs his side no heart")
		var man := _put(w, "hastati", side, b.map.neighbors(b.map.cells[w.state.once[side].at])[0])
		assert_true(Once.fast(b, man))
		b.apply_damage(man, 5, null); man.mor = 1; b.apply_damage(man, 20, null)
		assert_false(man.routed)
		var mods := []
		assert_eq(Once.hit(w, man, mods), Once.HARDER)
		b.turn += Once.GIVEN_FOR + 1
		assert_false(Once.fast(b, man))

func test_with_nobody_to_ride_at_the_gods_refuse_him() -> void:
	var w := _war("car", "rom")
	var m := _meet(w, "B")
	Once.call_it(w, "B")
	for u: Unit in m.they: w.battle.remove_unit(u)
	for i in Once.STAYS:
		_next_turn(w)
		Once.turn(w, "B")
		Once.opens(w)
		assert_eq(w.state.once.B.stage, "here", "he has three turns to find somebody")
	_next_turn(w)
	Once.turn(w, "B")
	assert_true(m.g.alive())
	assert_eq(w.state.once.B.end, "refused")
	assert_eq(int(w.state.will.B), 100 + Once.REFUSED)

func test_killing_him_first_is_what_he_wants() -> void:
	var w := _war("car", "rom")
	var m := _meet(w, "B")
	Once.call_it(w, "B")
	w.battle.apply_damage(m.g, 999, m.they[0])
	assert_eq(w.state.once.B.end, "given")
	assert_eq(int(w.state.will.B), 100)

# ------------------------------------------------------------------ the beasts and the engines

func test_the_beasts_go_over_everybody_and_turn_when_they_are_stopped() -> void:
	var w := _war("car", "rom")
	var m := _meet(w, "A")
	var b := w.battle
	Once.call_it(w)
	var e := _rider(w, "A")
	b.place_unit(e, _at(b, m.c, 1, 0))
	b.remove_unit(m.they[0])
	var own := _put(w, "libyan", "A", _at(b, m.c, 2, 0), 0)
	_next_turn(w)
	b._look_again()
	var all := Once.lines(b, e)
	var way: Array = all.values().filter(func(L: Dictionary) -> bool: return own in L.hits)
	assert_gt(way.size(), 0)
	assert_lt(Once.worth(b, e, way[0]), 60.0)
	var hp := own.hp
	assert_true(Once.ride(b, e, way[0].key))
	assert_lt(own.hp, hp, "ours are under them too")
	assert_eq(w.state.once.A.stage, "here", "there are two more")

func test_the_stones_fall_a_turn_later_on_whoever_is_there() -> void:
	var w := _war("car", "syr")
	var m := _meet(w, "B")
	var b := w.battle
	var at := b.hex_of(m.they[1])
	assert_true(Once.call_it(w, "B", at))
	assert_eq(int(b.falling[at.i]), Once.HIT)
	b.place_unit(m.they[1], _at(b, m.c, 6, 2))
	var hp: Array = m.they.map(func(u: Unit) -> float: return u.hp)
	_next_turn(w)
	Once.turn(w, "B")
	assert_eq(m.they[1].hp, hp[1], "they had got out of the way")
	assert_eq(m.they[0].hp, hp[0] - Once.ROUND)
	assert_eq(int(w.state.once.B.salvos), Once.SALVOS - 1)
	assert_true(b.falling.is_empty())

func test_he_thinks_of_it_himself() -> void:
	for foe: String in ["mac", "car", "syr"]:
		var w := _war("rom", foe)
		var m := _meet(w, "B")
		w.battle.turn = 5
		Once.thinks(w)
		assert_eq(w.state.once.B.stage, "", "%s keeps it back till the war has got going" % foe)
		w.battle.turn = Once.HIS_FROM[1]
		if foe == "syr":
			Once.thinks(w)
			assert_eq(w.state.once.B.stage, "", "men who can walk away from it aren't worth a stone")
			_put(w, "hoplite", "B", _at(w.battle, m.c, 2, -1))
			w.battle._look_again()
		Once.thinks(w)
		assert_eq(w.state.once.B.stage, "here", foe)
	var w2 := _war("car", "rom")
	_meet(w2, "B")
	w2.battle.turn = Once.HIS_FROM[1]
	Once.thinks(w2)
	assert_eq(w2.state.once.B.stage, "", "a consul waits until it's going badly")
	w2.state.will.B = 40
	Once.thinks(w2)
	assert_eq(w2.state.once.B.stage, "here")

func test_a_war_saved_before_this_opens() -> void:
	var w := _war()
	var o := w.battle.to_dict()
	o.scenario_state = o.scenario_state.duplicate()
	o.scenario_state.erase("once")
	var back := Battle.from_dict(JSON.parse_string(JSON.stringify(o))).scenario as War
	assert_eq(back.state.once.A.stage, "")

func test_everybody_has_something_to_say() -> void:
	for me: String in War.POWERS: for foe: String in War.POWERS:
		if me == foe: continue
		var w := _war(me, foe)
		for m: String in ["call_" + Once.kind(w, "A"), "call_" + Once.kind(w, "B") + "_his"]:
			var l := OnceTalk.lines(w, m)
			assert_gte(l.size(), 2, "%s against %s: %s" % [me, foe, m])
			for x: Dictionary in l: assert_false("{" in x.t, x.t)

func test_a_consul_gets_a_horse_and_gives_it_back() -> void:
	var w := _war("rom", "car")
	var m := _meet(w, "A")
	var b := w.battle
	var walked: int = m.g.mv
	b.take_events()
	assert_true(Once.call_it(w, "A"))
	assert_true(b.unit_view(m.g).vow)
	assert_eq(int(m.g.mv), Once.RIDES)
	var ev := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "once").map(func(e: Dictionary) -> String: return e.what)
	assert_eq(ev, ["called", "arrived"], "the screen hears who came after it hears he was sent for")
	Once._refused(w, "A")
	assert_eq(Once.of(w, "A").end, "refused")
	assert_eq(int(m.g.mv), walked)
	assert_false(b.unit_view(m.g).vow)

## the film of a ride is skipped where there's no screen, so an elephant that has no horse under it stopped it dead and no test knew
func test_every_ride_plays_to_its_end() -> void:
	for x: Array in [["mac", "car"], ["rom", "car"], ["car", "rom"]]:
		var w := _war(x[0], x[1])
		var m := _meet(w, "A")
		var b := w.battle
		Once.call_it(w)
		var e := _rider(w, "A")
		b.place_unit(e, _at(b, m.c, 1, 0))
		_next_turn(w)
		b._look_again()
		b.take_events()
		var v := BattleView.new()
		add_child(v)
		v.setup(b, Campaign.create())
		v.spd = 3.0
		v.hud.auto = true          # nobody here to click through what they say
		await wait_frames(2)
		var way: Array = Once.lines(b, e).values()
		assert_gt(way.size(), 0, x[0])
		assert_true(Once.ride(b, e, way[0].key))
		var n: UnitNode = v.nodes[e.id]
		KingCharge.in_full = true
		var done := [false]
		var go := func() -> void: await v.play(b.take_events()); done[0] = true
		go.call()
		await wait_until(func() -> bool: return done[0], 25.0)
		KingCharge.in_full = false
		assert_true(done[0], "%s: the film came to an end" % x[0])
		assert_false(v.get_children().any(func(c: Node) -> bool: return c is KingCharge), "and put everything away")
		assert_eq(Engine.time_scale, 1.0)
		if is_instance_valid(n) and e.alive(): assert_lt(n.position.distance_to(v.field.cell_pos(b.hex_of(e))), 0.5, x[0])
		v.queue_free()
		await wait_frames(2)
