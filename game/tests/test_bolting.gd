extends GutTest
## Elephants under half strength run straight away from whoever hurt them, over anybody, and the forecast says so first.

func _tunis(diff := 1.0) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 5
	var b := Chapters.make("tunis").build(c, diff, 7)
	Plan.end(b)
	b.auto = true
	return b

## one elephant on open ground with nobody near it, and one of our companies beside it to the west
func _alone(b: Battle, side := "B") -> Array:
	var spot: Cell = null
	for c in b.map.cells:
		if b.map.within(c, 4).size() < 61: continue
		if b.map.within(c, 4).all(func(n: Cell) -> bool: return not n.edge and n.cost() < 90 and b.unit_at(n) == null): spot = c; break
	if spot == null:      # clear one
		spot = b.map.at(9, 6)
		for n in b.map.within(spot, 4):
			if b.unit_at(n): b.remove_unit(b.unit_at(n))
			b.lair.erase(n.i)
	for n in b.map.within(spot, 4): n.t = "plain"
	var e := b.mk_unit("elephant", side, spot.q, spot.r)
	var w := King._next(b, spot, 3)
	var a := b.mk_unit("phalanx" if side == "B" else "libyan", "A" if side == "B" else "B", w.q, w.r)
	return [e, a, spot]

func _hurt(b: Battle, e: Unit, by: Unit) -> void:
	e.hp = e.maxhp * 0.5
	b.apply_damage(e, 5, by)
	Bolting.settle(b)

func test_every_difficulty_has_two_besides_hannos_and_iberians_on_the_road() -> void:
	for d in [1.0, 1.25]:
		var b := _tunis(d)
		assert_eq(b.side_units("B").filter(func(u: Unit) -> bool: return u.cls == "ele" and u.boss == "").size(), 2)
		var ib := func() -> int: return b.side_units("B").filter(func(u: Unit) -> bool: return u.t == "iberian").size()
		assert_eq(ib.call(), 0, "none are here yet")
		b.scenario.on_turn(5, "B")
		assert_eq(ib.call(), 4, "three, and one more because a marshal is with us")
		b.scenario.on_turn(5, "B")
		assert_eq(ib.call(), 4, "and only once")

func test_it_runs_three_hexes_straight_away_over_whoever_is_there() -> void:
	var b := _tunis()
	var x := _alone(b)
	var e: Unit = x[0]
	var first := King._next(b, x[2], 0)
	var o := b.mk_unit("libyan", "B", first.q, first.r)
	var second := King._next(b, first, 0)
	var p := b.mk_unit("hypaspist", "A", second.q, second.r)
	var end := King._next(b, second, 0)
	var was := [o.hp, p.hp]
	b.events.clear()
	_hurt(b, e, x[1])
	assert_eq(b.hex_of(e), end)
	assert_eq([was[0] - o.hp, was[1] - p.hp], [float(Bolting.cost(o)), float(Bolting.cost(p))], "a fifth of their full strength, his as well as ours")
	var ev: Dictionary = b.events.filter(func(v: Dictionary) -> bool: return v.e == "bolt")[0]
	assert_eq(ev.path.size(), 4)
	assert_eq(ev.hits, [o.id, p.id])
	assert_eq(e.bolt, 1)
	b.apply_damage(e, 1, x[1])
	Bolting.settle(b)
	assert_eq(b.hex_of(e), end, "once")
	assert_eq(T.invariants(b), [])

func test_it_stops_short_of_somebody_on_its_last_hex_and_stays_when_it_is_penned_in() -> void:
	var b := _tunis()
	var x := _alone(b)
	var c: Cell = x[2]
	var men: Array[Unit] = []
	for i in 3:
		c = King._next(b, c, 0)
		if i: men.append(b.mk_unit("libyan", "B", c.q, c.r))
	var r := Bolting.route(b, x[0], b.hex_of(x[1]))
	assert_eq(r.path.size(), 1)
	assert_eq(r.hits, [])
	c = King._next(b, x[2], 0)
	men.append(b.mk_unit("libyan", "B", c.q, c.r))
	_hurt(b, x[0], x[1])
	assert_eq(b.hex_of(x[0]), x[2])
	assert_eq(men[2].hp, men[2].maxhp - Bolting.cost(men[2]))
	assert_eq(men[0].hp, men[0].maxhp)

func test_who_never_bolts() -> void:
	var b := _tunis()
	var hanno: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.cls == "ele" and u.boss != "")[0]
	var e: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.cls == "ele" and u.boss == "")[0]
	assert_false(Bolting.can(b, hanno))
	assert_true(Bolting.can(b, e))
	e.firm = true
	assert_false(Bolting.can(b, e), "the drivers have hold of it")
	e.firm = false
	e.hp = e.maxhp * 0.4
	b.apply_damage(e, 1, null)
	assert_eq(b.bolters, [], "fire and stones have nobody behind them to run from")
	var w := War.create("mac", "car", "m", 1.0, 12)
	var u := w.mk_unit("elephant", "B", 5, 5)
	assert_false(Bolting.can(w, u))

func test_it_loses_its_next_turn_on_either_side() -> void:
	var b := _tunis()
	b.start()
	var x := _alone(b)
	_hurt(b, x[0], x[1])
	b.compute_intent()
	assert_false(b.intent.list.any(func(i: Dictionary) -> bool: return i.e == x[0].id))
	var at := b.hex_of(x[0])
	b.end_player_turn()
	if x[0].alive(): assert_eq([b.hex_of(x[0]), x[0].bolt], [at, 2])
	var d := _tunis()
	d.start()
	var y := _alone(d, "A")
	_hurt(d, y[0], y[1])
	d.phase = "enemy"
	d.start_turn("A")
	assert_true(y[0].acted)
	assert_eq(y[0].bolt, 2)
	d.start_turn("A")
	assert_false(y[0].acted, "and then it is itself again")

func test_the_forecast_is_what_happens() -> void:
	var said := 0.0
	var n := 0
	var ran := 0
	var b0 := _tunis()
	b0.start()
	var ids := _alone(b0)
	var kept := JSON.stringify(b0.to_dict())
	for s in 120:
		var b := Battle.from_dict(JSON.parse_string(kept))
		b.rng.seed = s + 1
		var x := [b.unit_by_id(ids[0].id), b.unit_by_id(ids[1].id), b.map.cells[ids[2].i]]
		var e: Unit = x[0]
		var first := King._next(b, x[2], 0)
		var o := b.mk_unit("libyan", "B", first.q, first.r)
		e.hp = e.maxhp * 0.5 + 60
		e.hp = floorf(e.maxhp * 0.5 + b.forecast(x[1], e).a.dmg)
		e.mor = 90
		x[1].acted = false
		b.follow = {}
		var f := Bolting.forecast(b, x[1], e, b.hex_of(x[1]), b.forecast(x[1], e))
		if n == 0 and f.is_empty(): fail_test("it says nothing"); return
		n += 1
		var tell: Dictionary = f[0]
		said += tell.p
		assert_eq(tell.hits, [{"id": o.id, "dmg": Bolting.cost(o), "dies": false}])
		b.attack(x[1], e)
		if e.bolt == 1:
			ran += 1
			assert_eq(b.hex_of(e).i, tell.path[-1])
			assert_eq(o.hp, o.maxhp - Bolting.cost(o))
	gut.p("said %.1f of %d, ran %d" % [said, n, ran])
	assert_almost_eq(ran / float(n), said / n, 0.12)

func test_ours_are_warned_of_a_beast_that_may_run_them_down() -> void:
	var b := _tunis()
	b.start()
	var x := _alone(b)
	var e: Unit = x[0]
	e.hp = e.maxhp * 0.5 + 1
	var c := King._next(b, x[2], 0)
	var o := b.mk_unit("hypaspist", "A", c.q, c.r)
	var h := b.hex_of(e)
	var out := {"list": [{"e": e.id, "t": x[1].id, "q": h.q, "r": h.r}], "hits": {}}
	Bolting.foresee(b, out)
	assert_eq(int(out.hits.get(o.id, 0)), Bolting.cost(o))
	assert_eq(out.bolts.size(), 1)
	assert_true(Bolting.words(b, out.bolts[0]).contains(o.name))

func test_a_bolted_beast_is_saved_and_an_old_save_has_calm_ones() -> void:
	var b := _tunis()
	b.start()
	var x := _alone(b)
	_hurt(b, x[0], x[1])
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	assert_eq(Battle.from_dict(o).unit_by_id(x[0].id).bolt, 1)
	for u: Dictionary in o.units: u.erase("bolt"); u.erase("unseen")
	var d := Battle.from_dict(o)
	assert_eq(d.unit_by_id(x[0].id).bolt, 0)
	d.auto = true
	Bot.new(d).turn()
	if not d.over: d.end_player_turn()
	assert_eq(T.invariants(d), [])
