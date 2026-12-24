extends GutTest
## Carthage's quarters: they feed the defence until they are taken, and the last one brings Hasdrubal down.

func _byrsa() -> Battle:
	var camp := Campaign.create()
	camp.data.ch = 6
	var b := Chapters.make("byrsa").build(camp, 1.0, 21)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _put(b: Battle, k: String) -> Unit:
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and x.cls != "siege")[0]
	for q in b.scenario.state.quarters:
		if q.k != k: continue
		var c: Cell = b.map.cells[int(q.i)]
		var was := b.unit_at(c)
		if was: b.place_unit(was, b.free_near(c))
		b.place_unit(u, c)
		b.scenario.on_move(u, c)
	return u

func _count(b: Battle, t: String, side := "B") -> int:
	return b.side_units(side).filter(func(u: Unit) -> bool: return u.t == t).size()

func test_the_stables_and_the_arsenal_feed_the_city_until_taken() -> void:
	var b := _byrsa()
	var e0 := _count(b, "elephant")
	b.turn = 4
	for k in ["doors", "arm"]:
		b.foe_mom = 6
		assert_gt(Foe.worth(b, k).size(), 0, k)
		var w := Foe.worth(b, k)
		w.k = k
		Foe.give(b, w)
	assert_eq(_count(b, "elephant"), e0 + 1, "an elephant from the stables")
	assert_eq(_count(b, "militia"), 1, "citizens from the arsenal")
	_put(b, "stables")
	_put(b, "arsenal")
	assert_eq(_count(b, "elephant", "A"), 1, "one of theirs changes sides")
	b.foe_mom = 6
	for k in ["doors", "arm"]: assert_eq(Foe.worth(b, k), {}, "he can't open what he hasn't got")
	for t in [6, 7, 8, 10]: b.scenario.on_turn(t, "B")
	assert_eq(_count(b, "elephant"), e0 + 1)
	assert_eq(_count(b, "militia"), 1)
	assert_eq(T.invariants(b), [])

func test_the_vow_holds_while_the_temple_does() -> void:
	var b := _byrsa()
	var g: Unit = b.scenario.boss
	var mods := []
	assert_almost_eq(b.scenario.dmg_mult(b.hero_of("A"), g, false, mods), 0.8, 0.001)
	assert_eq(mods.size(), 1, "the forecast names it")
	_put(b, "temple")
	assert_eq(b.scenario.dmg_mult(b.hero_of("A"), g, false, []), 1.0)

func test_he_holds_the_hill_until_the_last_quarter_falls() -> void:
	var b := _byrsa()
	var g: Unit = b.scenario.boss
	var home := b.hex_of(g)
	b.turn = 12
	assert_false(b.boss_commits(g), "still on the Byrsa on turn 12")
	assert_eq(b.hex_of(g), home)
	for k in ["stables", "arsenal", "temple"]: _put(b, k)
	b.scenario.on_turn(12, "B")
	assert_true(b.boss_commits(g), "nothing left to guard")
	assert_true(b.side_units("B").all(func(u: Unit) -> bool: return u.guard == 0), "everyone comes with him")

func test_quarters_survive_a_save() -> void:
	var b := _byrsa()
	_put(b, "arsenal")
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	var b2 := Battle.from_dict(d)
	assert_false(b2.scenario.holds("arsenal"))
	assert_true(b2.scenario.holds("temple"))
	assert_eq(b2.scenario.objective(), "Break Hasdrubal's army. He still has the stables and the temple")
