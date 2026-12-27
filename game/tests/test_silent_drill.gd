extends GutTest
## Eryx, defended: foot who have stood a whole turn in silence shout, once, and the horses won't stay for it.

func _battle(seed_v := 7) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 1
	var b := Chapters.make("eryxA").build(c, 1.0, seed_v)
	b.auto = true
	Plan.end(b)
	b.start()
	b.events.clear()
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
func _foot(b: Battle) -> Unit: return b.side_units("A").filter(func(u: Unit) -> bool: return SilentDrill.foot(u) and u.t == "hypaspist")[0]

## a foot company out in the open that has stood still, and `n` riders `d` hexes from it
func _faced(n := 2, d := 2) -> Array:
	var b := _battle()
	var u := _foot(b)
	b.place_unit(u, b.map.at(9, 7))
	# the foot he has brought with him would stand in the way of whoever goes back
	for o in b.side_units("B"):
		if SilentDrill.rider(o) or o.boss != "": continue
		for c in b.map.cells: if HexMap.dist(c, u) > 7 and c.cost() < 3 and not b.unit_at(c): b.place_unit(o, c); break
	var riders := b.side_units("B").filter(func(o: Unit) -> bool: return SilentDrill.rider(o) and o.boss == "")
	var k := 0
	for c in b.map.within(b.map.at(9, 7), d):
		if k < n and HexMap.dist(c, u) == d and c.row >= 7 and not b.unit_at(c): b.place_unit(riders[k], c); k += 1
	SilentDrill.of(b).quiet = [u.id]
	b.cp = 6
	return [b, u, riders.slice(0, n)]

func test_nobody_can_on_the_first_turn_and_only_those_who_stood_can_on_the_second() -> void:
	var b := _battle()
	var foot := b.side_units("A").filter(func(u: Unit) -> bool: return SilentDrill.foot(u))
	assert_gte(foot.size(), 3)
	for u: Unit in foot: assert_ne(SilentDrill.why_not(b, u), "")
	b.cp = 6
	var went: Unit = foot[0]
	for i: int in b.move_range(went):
		if i != b.hex_of(went).i: b.order_move(went, b.map.cells[i]); b.finish_unit(went); break
	SilentDrill.struck(b, foot[1])
	b.hold_rest()
	b.end_player_turn()
	var q: Array = SilentDrill.of(b).quiet
	assert_false(went.id in q, "they marched")
	assert_false(foot[1].id in q, "they struck")
	assert_true(foot[2].id in q, "they stood")

func test_riders_lose_heart_and_go_back_two() -> void:
	var x := _faced()
	var b: Battle = x[0]
	var u: Unit = x[1]
	assert_eq(SilentDrill.why_not(b, u), "")
	var f := SilentDrill.effect(b, u)
	assert_gte(f.size(), 2)
	var hp := {}
	for o in b.units: hp[o.id] = o.hp
	assert_true(SilentDrill.shout(b, u))
	for h: Dictionary in f:
		var o := b.unit_by_id(h.id)
		assert_eq(b.hex_of(o).i, int(h.to), "where the forecast said")
		assert_eq(o.mor, float(h.mor), "with what the forecast said")
		assert_eq(HexMap.dist(o, u), 4, "two hexes farther off")
	for o in b.units: assert_eq(o.hp, hp[o.id], "nobody is hurt")
	assert_true(u.acted, "it was their turn")
	assert_ne(SilentDrill.why_not(b, u), "", "once")
	assert_eq(T.invariants(b), [])

func test_men_who_had_little_left_run() -> void:
	var x := _faced(1)
	var b: Battle = x[0]
	var o: Unit = x[2][0]
	o.mor = 15.0
	assert_true(SilentDrill.effect(b, x[1]).filter(func(h: Dictionary) -> bool: return h.id == o.id)[0].runs)
	assert_true(SilentDrill.shout(b, x[1]))
	assert_true(o.routed)
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "rout" and int(e.id) == o.id))

func test_foot_dont_mind_it_and_nor_do_riders_too_far_off() -> void:
	var x := _faced(1, 3)
	var b: Battle = x[0]
	var far: Unit = x[2][0]
	b.place_unit(far, b.free_near(b.map.at(1, 10)))
	var on := b.side_units("B").filter(func(o: Unit) -> bool: return not SilentDrill.rider(o))[0] as Unit
	b.place_unit(on, b.free_near(b.map.at(9, 8)))
	var ids := SilentDrill.effect(b, x[1]).map(func(h: Dictionary) -> int: return h.id)
	assert_false(far.id in ids or on.id in ids)

func test_it_is_gone_once_they_march() -> void:
	var x := _faced()
	x[1].moved_now = true
	assert_ne(SilentDrill.why_not(x[0], x[1]), "")

func test_after_the_first_time_riders_are_wary_of_silence() -> void:
	var x := _faced()
	var b: Battle = x[0]
	var rider: Unit = x[2][0]
	assert_eq(SilentDrill.pulls(b, rider), {}, "they don't know yet")
	SilentDrill.of(b).done = [_foot(b).id + 999]
	assert_gt(SilentDrill.pulls(b, rider).size(), 0)
	x[1].moved_now = true
	assert_false(SilentDrill.pulls(b, rider).has(b.hex_of(x[1]).i), "men who march aren't silent")

func test_a_save_remembers_who_stood_and_who_shouted() -> void:
	var x := _faced()
	var b: Battle = x[0]
	SilentDrill.struck(b, b.side_units("A")[3])
	var d := _again(b)
	assert_eq(d.scenario.state.piece, b.scenario.state.piece)
	assert_eq(SilentDrill.why_not(d, d.unit_by_id(x[1].id)), "")
	assert_true(SilentDrill.shout(d, d.unit_by_id(x[1].id)))
	assert_ne(SilentDrill.why_not(_again(d), _again(d).unit_by_id(x[1].id)), "")
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	o.scenario_state.erase("piece")
	var old := Battle.from_dict(o)
	old.auto = true
	old.end_player_turn()
	assert_eq(T.invariants(old), [], "a battle saved before it plays on")

func test_the_bot_uses_it() -> void:
	var shouts := 0
	for s in 6:
		var b := _battle(300 + s)
		Bot.new(b).play()
		shouts += SilentDrill.of(b).done.size()
	assert_gt(shouts, 0)
