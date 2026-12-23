extends GutTest
## The battle screen shows something plain for the boat, the drill, the wagon and the lanes, and keeps up with them.

func _view(key: String, ch: int) -> BattleView:
	seed(7)   # the captains' names and natures come from here
	var c := Campaign.create()
	c.data.ch = ch
	var b := Chapters.make(key).build(c, 1.0, 303)
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	b.auto = true
	b.start()
	await v.play(b.take_events())
	return v

func _show(v: BattleView) -> Array:
	var ev := v.b.take_events()
	await v.play(ev)
	v._refresh()
	for u in v.b.units:
		assert_eq(v.nodes.has(u.id), u.alive(), u.name)
		if u.alive(): assert_lt(v.nodes[u.id].position.distance_to(v.field.cell_pos(v.b.hex_of(u))), 1.0, "%s stands where the rules say" % u.name)
	await wait_process_frames(1)
	return ev.map(func(e: Dictionary) -> String: return "%s %s" % [e.e, e.get("what", "")])

func test_the_boat() -> void:
	var v: BattleView = await _view("beach", 0)
	assert_true(Feint.row(v.b, 1))
	v.b.end_player_turn()
	assert_has(await _show(v), "boat row")
	assert_true(Feint.land(v.b))
	assert_has(await _show(v), "boat land")

func test_the_drill() -> void:
	var v: BattleView = await _view("eryxA", 1)
	var b := v.b
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return SilentDrill.foot(o))[0]
	var o: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return SilentDrill.rider(x) and x.boss == "")[0]
	for c in b.map.within(b.hex_of(u), 2): if not b.unit_at(c) and b.step_cost(o, c) < 99 and HexMap.dist(c, u) == 2: b.place_unit(o, c); break
	SilentDrill.of(b).quiet = [u.id]
	assert_true(SilentDrill.shout(b, u))
	assert_has(await _show(v), "drill ")

func test_the_wagon() -> void:
	var v: BattleView = await _view("eryxB", 1)
	var b := v.b
	b.turn = 2
	Wagons.bring(b)
	assert_has(await _show(v), "wagon stands")
	b.end_player_turn()
	assert_has(await _show(v), "wagon rolls")

func test_the_lanes() -> void:
	var v: BattleView = await _view("halycus", 2)
	var b := v.b
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o.t == "hypaspist")[0]
	var c: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.cls == "chariot" and o.boss == "")[0]
	b.place_unit(c, b.free_near(b.hex_of(u)))
	b.cp = 6
	assert_true(Lanes.open(b, u))
	b.attack(c, u)
	var seen: Array = await _show(v)
	assert_has(seen, "lanes open")
	assert_has(seen, "lanes through")
