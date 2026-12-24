extends GutTest
## What a player has to be able to see: the men behind a wall or a tree, their colours at every hour, and that a beaten
## army looks beaten.

func _view(ch: String) -> BattleView:
	seed(7)
	FieldPrompts.enabled = false
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if ch.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(ch).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	b.auto = true
	b.start()
	await v.play(b.take_events())
	v._refresh()
	v._sync()
	return v

func after_each() -> void: await wait_process_frames(2)

func _look(f: Field) -> void:
	f._sight_wait = 0.0
	f._see_men(0.01)

func test_the_view_opens_over_every_company_and_nowhere_else() -> void:
	var v: BattleView = await _view("lily")
	_look(v.field)
	var taken := {}
	for u in v.b.units:
		if not v.nodes.has(u.id): continue
		taken[v.b.hex_of(u).i] = true
		assert_almost_eq(v.field.opened_at(v.field.cell_pos(v.b.hex_of(u))), 1.0, 0.01, u.name)
	assert_gt(taken.size(), 10)
	v.field.clear_marks()
	await wait_process_frames(2)
	_look(v.field)
	for c in v.b.map.cells:
		if v.b.map.within(c, 1).any(func(o: Cell) -> bool: return taken.has(o.i)): continue
		assert_eq(v.field.opened_at(v.field.cell_pos(c)), 0.0, "nobody near %d, %d" % [c.col, c.row])

func test_men_in_hiding_are_not_given_away() -> void:
	var v: BattleView = await _view("lily")
	var u: Unit = v.b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "")[0]
	var n: UnitNode = v.nodes[u.id]
	var at := n.position
	for o: UnitNode in v.nodes.values(): if o != n and o.position.distance_to(at) < 9.0: o.position.x += 30.0
	n.visible = false
	_look(v.field)
	assert_eq(v.field.opened_at(at), 0.0)

func test_it_opens_over_a_hex_with_an_order_on_it() -> void:
	var v: BattleView = await _view("lily")
	var f := v.field
	var c: Cell = null
	_look(f)
	for o in v.b.map.cells: if f.opened_at(f.cell_pos(o)) == 0.0: c = o; break
	f.mark(c, "danger")
	await wait_process_frames(2)
	_look(f)
	assert_eq(f.opened_at(f.cell_pos(c)), 0.0, "a warning is no order")
	f.mark(c, "move")
	await wait_process_frames(2)
	_look(f)
	assert_eq(f.opened_at(f.cell_pos(c)), 1.0)

func test_the_map_of_the_men_is_written_only_when_somebody_moves() -> void:
	var v: BattleView = await _view("beach")
	var f := v.field
	_look(f)
	f._sight_k = 1.0
	_look(f)
	assert_eq(f._sight_k, 1.0, "nobody moved, so nothing was written")
	(v.nodes.values()[0] as UnitNode).position.x += 4.0
	_look(f)
	assert_lt(f._sight_k, 1.0)
	for i in 20: f._see_men(0.05)
	assert_eq(f._sight_k, 1.0, "and the change is soon complete")

func test_walls_are_whole_in_a_film() -> void:
	var v: BattleView = await _view("lily")
	_look(v.field)
	assert_gt(v.field._sight_spots.size(), 0)
	var f := PieceFilm.open(v)
	_look(v.field)
	assert_eq(v.field._sight_spots.size(), 0)
	assert_eq(float(Structures.material(true).get_shader_parameter("film")), 1.0)
	await f.close(0.05)
	await wait_process_frames(2)
	_look(v.field)
	assert_gt(v.field._sight_spots.size(), 0, "and open again after it")
	assert_eq(float(Structures.material(true).get_shader_parameter("film")), 0.0)

func test_men_are_lit_for_the_hour() -> void:
	var v: BattleView = await _view("halycus")
	assert_eq(v.field.tod, "dusk")
	assert_gt(Crowd.fill * Crowd.lit, 0.9, "the sun is behind them")
	var bt: Crowd.Batch = v.crowd.blist[0]
	assert_almost_eq(float(bt.mat_far.get_shader_parameter("fill")), Crowd.fill * Crowd.lit, 0.001)
	v.field.set_mood("day", "clear")
	assert_eq(Crowd.lit, 1.0, "at noon they need no help")

func test_beaten_men_turn_for_the_way_out_and_sink_down() -> void:
	var v: BattleView = await _view("beach")
	var u: Unit = v.b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "" and not o.mounted)[0]
	var n: UnitNode = v.nodes[u.id]
	n.set_routed(true)
	for i in 80: n._process(0.1)
	var way := -Basis(Vector3.UP, n.body.rotation.y + n.gaze).z
	var ours := v._centre("A") - n.position
	assert_lt(way.dot(ours.normalized()), 0.3, "not back into our arms")
	assert_almost_eq(absf(angle_difference(n.body.rotation.y + n.gaze, n.way_out())), 0.0, 0.05)
	var low := n.men.filter(func(m: Dictionary) -> bool: return m.alive and str(n.crowd.track[m.h][0]) in ["die", "knock"]).size()
	assert_between(float(low) / n.men.size(), 0.3, 0.95, "many of them are doubled up or down, but not all")
	assert_eq(n.info.facing, u.facing, "the rules' facing is left alone")
	n.set_routed(false)
	assert_eq(n.gaze, 0.0)
	for m in n.men: if m.alive: assert_false(str(n.crowd.track[m.h][0]) in ["die", "knock"], "back on their feet")
