extends GutTest
## Carthage: the king jumps down inside the wall. Somebody gets to him in two turns or he is struck down.

func _byrsa(used := 1) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 6
	c.data.charges = used if c.data.has("charges") else 0
	var b := Chapters.make("byrsa").build(c, 1.0, 7)
	Plan.end(b)
	b.auto = true
	b.start()
	b.events.clear()
	return b

## him beside the wall with somewhere to land: [where he stands, where he lands]
func _stand(b: Battle, u: Unit) -> Cell:
	for c in b.map.cells:
		if c.col >= 7 or c.cost() >= 99 or c.edge or (b.unit_at(c) and b.unit_at(c) != u): continue
		var s := Leap.spots(b, c)
		for t in s:
			if HexMap.dist(t, b.map.at(9, 5)) <= Leap.PULL: b.place_unit(u, c); u.acted = false; return t
	return null

func _guard(b: Battle, u: Unit) -> void: u.hp = u.maxhp

func test_he_has_to_be_beside_the_wall_and_it_is_done_once() -> void:
	var b := _byrsa()
	var k := King.unit(b)
	b.place_unit(k, b.free_near(b.map.at(1, 5)))
	assert_ne(Leap.why_not(b, k), "")
	var t := _stand(b, k)
	assert_eq(Leap.why_not(b, k), "")
	assert_ne(Leap.why_not(b, b.side_units("A").filter(func(u: Unit) -> bool: return Climbers.on(b) or (u.cls == "heavy" and not u.hero))[0]), "", "not while he's alive")
	assert_true(Leap.go(b, k, t))
	assert_gt(b.hex_of(k).col, 7)
	assert_true(k.acted)
	assert_eq(Leap.who(b), k)
	k.acted = false
	assert_ne(Leap.why_not(b, k), "")
	assert_eq(T.invariants(b), [])

func test_the_forecast_changes_nothing_and_tells_the_price() -> void:
	var b := _byrsa()
	var k := King.unit(b)
	var t := _stand(b, k)
	b.compute_intent()
	var was := JSON.stringify(b.to_dict())
	var f := Leap.forecast(b, k, t)
	var w := Leap.words(b, k, t)
	assert_eq(JSON.stringify(b.to_dict()), was)
	assert_true(f.quarters.size() > 0)
	assert_true(w.contains("costs him 2"), w)
	Leap.go(b, k, t)
	var ev: Dictionary = b.events.filter(func(e: Dictionary) -> bool: return e.e == "leap")[0]
	assert_eq(ev.ids, f.foes)
	b.compute_intent()
	assert_eq(int(b.intent.hits.get(k.id, 0)), f.dmg)

func test_half_the_blow_everyone_near_wants_him_and_the_quarter_stops() -> void:
	var b := _byrsa()
	var k := King.unit(b)
	var t := _stand(b, k)
	assert_true(b.scenario.holds("stables"))
	var e: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return Leap.pulled(u))[0]
	var full: float = b.calc(e, k, null, false, false).dmg
	Leap.go(b, k, t)
	var half: float = b.calc(e, k, null, false, false).dmg
	assert_lt(half, full * 0.8, "%s %s" % [half, full])
	assert_false(b.scenario.holds("stables"))
	var near := b.side_units("B").filter(func(u: Unit) -> bool: return Leap.draws(b, u) == k)
	assert_gt(near.size(), 0)
	for u: Unit in near:
		var pick = b.ai_pick(u, "hold")
		if pick is Dictionary and pick.get("t"): assert_eq(pick.t, k)

func test_reached_he_lives_and_nobody_he_is_struck_down() -> void:
	for got in [true, false]:
		var b := _byrsa()
		var k := King.unit(b)
		var left := King.now_left(b)
		Leap.go(b, k, _stand(b, k))
		var pal: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return Leap.helps(u) and not u.hero)[0]
		var n: Cell = b.map.neighbors(b.hex_of(k)).filter(func(c: Cell) -> bool: return c.cost() < 99)[0]
		if got:
			if b.unit_at(n): b.remove_unit(b.unit_at(n))
			b.place_unit(pal, n)
		b.turn = b.turn
		Leap.turn(b, b.turn, "B")
		assert_eq(bool(b.scenario.state.leap.got), got)
		b.turn += 1
		if not got:
			assert_not_null(Leap.who(b), "a second turn to get there")
			Leap.turn(b, b.turn, "B")
		b.turn += 1
		Leap.turn(b, b.turn, "A")
		assert_eq(k.alive(), got)
		assert_true(b.scenario.state.leap.over)
		assert_eq(bool(b.king.get("out", false)), not got)
		if not got: assert_eq(b.events.filter(func(e: Dictionary) -> bool: return e.e == "king_out")[0].left, left - King.HURT)
		assert_true(b.scenario.holds("stables") or b.over)

func test_when_he_is_dead_a_company_of_foot_can_go_and_is_lost() -> void:
	var b := _byrsa()
	var k := King.unit(b)
	b.remove_unit(k)
	b.king.dead = true
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o.cls in Battle.FOOT and not o.hero and b._ours(o))[0]
	var t := _stand(b, u)
	b.cp = 9
	assert_eq(Leap.why_not(b, u), "")
	assert_true(Leap.words(b, u, t).contains("the company is lost"))
	assert_true(Leap.go(b, u, t))
	b.turn += 2
	Leap.turn(b, b.turn, "A")
	assert_false(u.alive())
	var d := _byrsa()
	d.remove_unit(King.unit(d))
	d.king.out = true
	var o: Unit = d.side_units("A").filter(func(x: Unit) -> bool: return x.cls in Battle.FOOT and not x.hero)[0]
	_stand(d, o)
	assert_ne(Leap.why_not(d, o), "", "only carried off today")

func test_saved_while_he_is_in_there() -> void:
	var b := _byrsa()
	var k := King.unit(b)
	Leap.go(b, k, _stand(b, k))
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(d.scenario.state.leap, b.scenario.state.leap)
	assert_eq(Leap.who(d).id, k.id)
	b.compute_intent()
	d.compute_intent()
	assert_eq(d.intent.hits, b.intent.hits)
	for x: Battle in [b, d]:
		x.auto = true
		x.end_player_turn()
	assert_eq(d.unit_by_id(k.id).hp, k.hp)
	assert_eq(T.invariants(d), [])

func test_the_bot_plays_it_out() -> void:
	for s in 3:
		seed(7)
		var c := Campaign.create()
		c.data.ch = 6
		var b := Chapters.make("byrsa").build(c, 1.0, 40 + s)
		var r := Bot.new(b).play(20)
		assert_false(r.get("stall", false) and b.turn < 20)
		assert_eq(T.invariants(b), [])
