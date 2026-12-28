extends GutTest
## The Caudine Forks on the screen: the six signs and what a click on one does, the consuls' lines, who is standing and who is flat,
## the trees and the shields, each film from end to end, the quiet end, and a battle put down and taken up again.

func _view(start := true, before := Callable()) -> BattleView:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 7
	var b := Chapters.make("forks").build(c, 1.0, 7)
	return await _show(b, c, start, before)

func _show(b: Battle, c: Campaign, start := true, before := Callable()) -> BattleView:
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 400.0
	if start and not b.turn_started:
		v.hud.auto = true
		b.auto = true
		b.start()
		await v.play(b.take_events())
		v.hud.auto = false
		b.auto = false
	if before.is_valid(): before.call(b); b.take_events()
	v.busy = false
	v._refresh()
	if v.forks.here: v.forks.open_view(true)
	await get_tree().process_frame
	await get_tree().process_frame
	return v

func after_each() -> void: await get_tree().process_frame

func _no_film(v: BattleView) -> bool: return not v.get_children().any(func(n: Node) -> bool: return n is PieceFilm and not n.is_queued_for_deletion())

func _pin(v: BattleView, w: int, axe := false) -> Vector2:
	for i in v.forks.pins.pins.size(): if v.forks.pins.pins[i].k == w: return (v.forks.pins.boxes[i][1 if axe else 0] as Rect2).get_center()
	return Vector2.ZERO

## until he may play again, clicking away what anybody says meanwhile
func _till(v: BattleView) -> void:
	for i in 3000:
		if not v.busy: return
		if v.hud.dialogue_open(): v.hud._next_line()
		await get_tree().process_frame
	fail_test("it never ended")

func _watch(v: BattleView, evs: Array) -> void:
	v.busy = true
	v.play(evs)
	await get_tree().process_frame
	for i in 4000:
		if v._playing == 0: break
		if v.hud.dialogue_open(): v.hud._next_line()
		await get_tree().process_frame
	assert_eq(v._playing, 0)
	v.busy = false
	if not v.b.over: v._refresh()

## these many of the consuls' foot up a path, the first of them highest
static func climb(b: Battle, w: int, steps: Array) -> Array:
	var ids := []
	var x: Dictionary = Ring.ground(b).ways[w]
	for u in b.side_units("B"):
		if ids.size() >= steps.size(): break
		if u.boss != "" or u.cls in ["cav", "skirm"] or Ring.stands(b, u)[1] >= 0: continue
		b.place_unit(u, b.map.cells[x[steps[ids.size()]]])
		ids.append(u.id)
	return ids

func test_nothing_of_it_in_another_battle() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	var v := await _show(b, c)
	assert_false(v.forks.here)
	assert_null(v.forks.pins)
	assert_null(v.forks.props)
	assert_false(v.forks.hover(Vector2(300, 300)))

func test_all_six_signs_are_on_the_first_view_and_clear_of_everything() -> void:
	var v := await _view()
	var p := v.forks.pins
	assert_eq(p.pins.size(), 6)
	var under := v._under_panels()
	for i in 6:
		assert_false(p.boxes[i].is_empty(), "sign %d is on the screen" % (i + 1))
		var r: Rect2 = p.boxes[i][2]
		assert_true(Rect2(Vector2.ZERO, p.size).encloses(r))
		for u in under: assert_false(u.intersects(r), "sign %d is under a panel" % (i + 1))
		for j in i: assert_false((p.boxes[j][2] as Rect2).intersects(r))
	assert_eq(v.kept.size(), 6, "no plate lies over them")

func test_a_click_swings_the_line_at_once() -> void:
	var v := await _view()
	var b := v.b
	var w := -1
	for k in 6:                              # one that changes somebody's mind
		if Ring.show_why(b, k) != "": continue
		var now := Ring.eyes(b)
		var then := v.forks.peek(k)
		for id: int in now: if now[id].way != then[id].way: w = k
	assert_gt(w, -1, "some way changes a consul's mind at the start")
	var was: Array = Ring.of(b).shown.duplicate()
	assert_eq(v.forks.peek(w).size(), 2)
	assert_eq(Ring.of(b).shown, was, "asking changes nothing")
	assert_true(v.forks.hover(_pin(v, w)))
	assert_true(v.forks.ghosts.any(func(g: GroundLine) -> bool: return g.visible), "the pointer shows where they'd go")
	assert_string_contains(v.forks.way_words(w), " would ")
	var t := Time.get_ticks_usec()
	v._on_tap(_pin(v, w))
	assert_true(v.forks.lines.any(func(l: GroundLine) -> bool: return l.swinging()), "in the same frame")
	assert_lt(Time.get_ticks_usec() - t, 100000)
	await _till(v)
	assert_eq(int(Ring.of(b).shown[w]), 1 - int(was[w]))
	var eyes := Ring.eyes(b)
	for id: int in eyes: assert_eq(v.forks.lines[eyes[id].army].ends, eyes[id].way)
	assert_false(v.forks.ghosts.any(func(g: GroundLine) -> bool: return g.visible))

func test_the_number_keys_do_the_same() -> void:
	var v := await _view()
	var was: int = Ring.of(v.b).shown[0]
	assert_true(v.forks.key(0, false))
	await _till(v)
	assert_ne(int(Ring.of(v.b).shown[0]), was)
	assert_false(v.forks.key(7, false))

func test_men_lie_down_and_get_up() -> void:
	var v := await _view()
	var b := v.b
	for up: bool in [true, false]:
		if bool(Ring.of(b).shown[4]) != up: v.forks.press(4); await _till(v)
		for u in b.side_units("A"): assert_eq(v.nodes[u.id].pose, "lie" if Ring.lies(b, u) else "", u.name)
	assert_true(b.side_units("A").any(func(u: Unit) -> bool: return Ring.lies(b, u)))
	for w: Dictionary in Ring.ways(b): assert_eq(v.forks.props._bands.has(w.k), bool(w.band), "shepherds at %s" % w.n)

func test_the_axe_asks_when_nobody_is_under_the_trees() -> void:
	var v := await _view()
	v.forks.axe(3)
	await _till(v)
	assert_eq(int(Ring.of(v.b).fell[3]), 0)
	v.forks.axe(3)
	await _till(v)
	assert_gt(int(Ring.of(v.b).fell[3]), 0)
	assert_eq(v.forks.props.down[3], 1.0)
	assert_true(_no_film(v))

func test_the_trees_come_down_behind_them_and_the_film_ends() -> void:
	var v := await _view(true, func(b: Battle) -> void: climb(b, 3, ["neck", "mouth"]))
	assert_eq(Ring.would_shut(v.b, 3).size(), 2)
	assert_eq(v.forks.pins.pins[3].would, 2)
	assert_string_contains(v.forks.axe_words(3), "bring them down behind")
	v._on_tap(_pin(v, 3, true))
	await get_tree().process_frame
	await _till(v)
	assert_true(_no_film(v))
	assert_eq(v.forks.props.down[3], 1.0)
	assert_eq(v.forks.pins.pins[3].state, "shut")
	# and they're cut to pieces, bit by bit
	var c: Cell = v.b.map.cells[Ring.ground(v.b).ways[3].trees]
	assert_eq(c.t, "gate")
	c.gate_hp = roundi(Ring.TREES * 0.4)
	assert_true(await v.forks.hacked({"i": c.i, "hp": c.gate_hp, "by": -1, "broken": false}))
	assert_eq(v.forks.props.left[3], 3)

func test_shields_on_the_pile() -> void:
	var v := await _view(true, func(b: Battle) -> void: climb(b, 3, ["neck", "mouth"]); Ring.fell(b, 3))
	Ring._lay_down(v.b, 3)
	var evs := v.b.take_events()
	assert_true(evs.any(func(e: Dictionary) -> bool: return e.e == "ring" and e.what == "laid"))
	await _watch(v, evs)
	assert_gt(v.forks.props.heaped[3], 10)
	assert_true(_no_film(v))
	for id: int in Ring.of(v.b).laid.map(func(x: Dictionary) -> int: return int(x.id)): assert_false(v.nodes.has(id))

func test_one_that_gets_out() -> void:
	var v := await _view(true, func(b: Battle) -> void: climb(b, 1, ["top"]))
	var u: Unit = v.b.unit_at(v.b.map.cells[Ring.ground(v.b).ways[1].top])
	Ring._out(v.b, u)
	await _watch(v, v.b.take_events())
	assert_false(v.nodes.has(u.id))
	assert_string_contains(v.b.scenario.objective(), "1 of 5 are out")

func test_nobody_runs_at_the_end() -> void:
	var v := await _view()
	Army.hit(v.b, "B", 500.0, "hunger")
	v.b.check_end()
	var evs := v.b.take_events()
	assert_true(evs.any(func(e: Dictionary) -> bool: return e.e == "ring" and e.what == "sit"), str(evs.map(func(e: Dictionary) -> String: return e.e)))
	assert_true(v.b.over)
	await _watch(v, evs)
	for u in v.b.side_units("B"): if v.nodes.has(u.id): assert_false(v.nodes[u.id].routed); assert_eq(v.nodes[u.id].pose, "sit")

func test_put_down_and_taken_up_again() -> void:
	var v := await _view(true, func(b: Battle) -> void: climb(b, 3, ["neck", "mouth"]); Ring.fell(b, 3))
	Ring._lay_down(v.b, 3)
	v.b.take_events()
	var c := v.camp
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(v.b.to_dict())))
	b.scenario.camp = c
	var w := await _show(b, c)
	assert_eq(w.forks.props.down[3], 1.0)
	assert_gt(w.forks.props.heaped[3], 10, "the pile is still there")
	assert_eq(w.forks.pins.pins[3].state, "spent")
	assert_eq(w.forks.eyes.size(), 2)
