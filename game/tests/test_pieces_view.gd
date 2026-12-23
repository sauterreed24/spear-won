extends GutTest
## The battle screen shows something plain for the climbers, the ships, bolting elephants and the king over the wall.

func _view(key: String, ch: int, before := Callable()) -> BattleView:
	seed(7)
	var c := Campaign.create()
	c.data.ch = ch
	var b := Chapters.make(key).build(c, 1.0, 7)
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	b.auto = true
	if before.is_valid(): before.call(b); await v.play(b.take_events())
	b.start()
	await v.play(b.take_events())
	v._refresh()
	return v

func _in_step(v: BattleView) -> void:
	for u in v.b.units: assert_eq(v.nodes.has(u.id), u.alive(), u.name)

func test_the_climbers_go_and_come_back_into_sight() -> void:
	var v: BattleView = await _view("lily", 3, func(b: Battle) -> void: Climbers.send(b, Climbers.who(b)[0]))
	var b := v.b
	var u := Climbers.company(b)
	assert_false(v.nodes.has(u.id))
	Climbers._arrive(b, 4)
	await v.play(b.take_events())
	assert_true(v.nodes.has(u.id))
	u.acted = false
	assert_true(Climbers.show_flags(b))
	await v.play(b.take_events())
	_in_step(v)

func test_the_stones_and_the_elephants() -> void:
	var v: BattleView = await _view("landing", 4)
	var b := v.b
	assert_true(ShipVolley.mark(b, b.hex_of(b.side_units("A")[0])))
	ShipVolley.fall(b)
	await v.play(b.take_events())
	v._refresh()
	_in_step(v)
	var w: BattleView = await _view("tunis", 5)
	var t := w.b
	var x: Unit = t.side_units("B").filter(func(u: Unit) -> bool: return u.cls == "ele" and u.boss == "")[0]
	x.hp = x.maxhp * 0.5
	var by: Unit = t.side_units("A")[0]
	by.acted = false
	w._plan_attack(by, x)
	t.apply_damage(x, 3, by)
	Bolting.settle(t)
	assert_eq(x.bolt, 1)
	await w.play(t.take_events())
	w._refresh()
	_in_step(w)
	assert_almost_eq(w.nodes[x.id].position, w.field.cell_pos(t.hex_of(x)), Vector3.ONE * 0.2)

func test_the_king_goes_over() -> void:
	var v: BattleView = await _view("byrsa", 6)
	var b := v.b
	var k := King.unit(b)
	for c in b.map.cells:
		if c.col < 7 and c.cost() < 99 and b.unit_at(c) == null and Leap.spots(b, c).size(): b.place_unit(k, c); break
	k.acted = false
	var to := Leap.spots(b, b.hex_of(k))[0]
	assert_true(Leap.go(b, k, to))
	await v.play(b.take_events())
	assert_almost_eq(v.nodes[k.id].position, v.field.cell_pos(to), Vector3.ONE * 0.2)
	b.turn += 2
	Leap.turn(b, b.turn, "A")
	await v.play(b.take_events())
	v._refresh()
	_in_step(v)
