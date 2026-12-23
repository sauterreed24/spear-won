extends GutTest
## The spear, the king's company and his charge as they are shown: made without a picture to look at, but every
## number the player reads afterwards has to come out right.

var v: BattleView

func _view(last := false) -> Dictionary:
	var camp := Campaign.create()
	var b: Battle = Chapters.make("beach").build(camp, 1.0, 11)
	b.auto = true
	var k := King.unit(b)
	var foes: Array = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	var line: Array[Cell] = []
	for c in b.map.cells:
		if line.size() == 6: break
		if c.edge or c.cost() >= 4 or b.unit_at(c): continue
		for dir in 6:
			line = []
			var x := c
			for i in 6:
				x = King._next(b, x, dir)
				if x == null or x.edge or not DB.is_open(x.t) or b.unit_at(x): break
				line.append(x)
			if line.size() == 6: b.place_unit(k, c); break
	for i in 2: b.place_unit(foes[i], line[i + 1])
	b.start()
	if last: b.king.left = 0
	b.take_events()
	v = BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	assert_true(King.charge(b, line[4]))
	return {"b": b, "k": k, "foes": foes.slice(0, 2), "to": line[4], "evs": b.take_events()}

func test_the_king_is_marked_out() -> void:
	var s := _view()
	var n: UnitNode = v.nodes[s.k.id]
	assert_true(n.royal)
	assert_eq(n.kit, "cav_mac")
	assert_eq(n.men[0].kit, "cav_king")
	assert_eq(v.crowd.kit_of(n.men[0].hh), "horse_king")
	assert_eq(n.men.filter(func(m: Dictionary) -> bool: return m.kit == "cav_king").size(), 1)
	for m in n.men: if m.kit != "cav_king": assert_lt(float(n.men[0].off.z), float(m.off.z), "he rides at the point")
	# he is the last of them to fall
	n.set_hp(n.maxhp * 0.2)
	assert_true(n.men[0].alive)

func test_without_a_screen_the_charge_is_over_at_once_and_adds_up() -> void:
	var s := _view()
	var at: int = s.evs.find_custom(func(e: Dictionary) -> bool: return e.e == "king_charge")
	var done: int = s.evs.find_custom(func(e: Dictionary) -> bool: return e.e == "king_done")
	assert_gt(at, -1); assert_gt(done, at)
	await KingCharge.play(v, s.evs[at], s.evs.slice(at + 1, done + 1))
	var n: UnitNode = v.nodes[s.k.id]
	assert_lt(n.position.distance_to(v.field.cell_pos(s.to)), 0.1)
	assert_eq(Engine.time_scale, 1.0)
	assert_true(v.rig.is_processing())
	for f: Unit in s.foes:
		var d: UnitNode = v.nodes.get(f.id)
		if f.alive(): assert_almost_eq(d.hp, float(f.hp), 0.01)
		else: assert_null(d)

func test_men_ridden_down_match_the_strength_left() -> void:
	var s := _view()
	var d: UnitNode = v.nodes[s.foes[0].id]
	var all := d.men.size()
	d.ride_down(d.position - Vector3(4, 0, 0), Vector3.RIGHT, 10.0, d.maxhp * 0.4)
	assert_eq(d.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), ceili(all * 0.4))
	assert_gt(d._flung.size(), 0)
	d.ride_down(d.position, Vector3.RIGHT, 10.0, 0.0)
	assert_eq(d.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), 0)
	for i in 60: d._fly(0.05)
	assert_eq(d._flung.size(), 0, "everyone has landed")

func test_the_spear_changes_hands() -> void:
	UnitNode.field_height = Callable(); UnitNode.field_crowd = null
	var p := SpearNode.make()
	add_child_autofree(p)
	p.stand(Vector3(3, 0, 4))
	assert_eq(p.position, Vector3(3, 0, 4))
	assert_eq(p.own, "")
	await p.fly(Vector3.ZERO, Vector3(12, 0, 0), 0.1)
	assert_eq(p.position, Vector3(12, 0, 0))
	for side in ["A", "B", "", "A"]:
		p.set_own(side)
		assert_eq(p.own, side)
	assert_gt(SpearNode.size_at(110.0).z, 2.0, "its cloth is larger from the top of the sky")
	assert_lt(SpearNode.size_at(9.0).x, 1.0, "and close by it is short enough to stay in the picture")

func test_a_riderless_horse_needs_a_screen() -> void:
	var s := _view()
	await KingCharge.fallen(v, {"e": "king_dead", "how": "cut down", "by": ""})
	assert_true(v.rig.is_processing())
	assert_eq(s.b.over, false)

func test_struck_down_but_saved_he_has_men_left_to_carry_him() -> void:
	var s := _view()
	var b: Battle = s.b
	b.king.left = 5
	b.apply_damage(s.k, 999.0, s.foes[0])
	assert_true(b.king.get("out", false))
	var n: UnitNode = v.nodes[s.k.id]
	v._spare(n)
	n.set_hp(0)
	assert_true(n.men[0].alive, "he is one of those still in the saddle")
	assert_gt(n.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), 2)

func test_a_man_over_a_saddle_hangs_down_both_sides_of_it() -> void:
	Crowd.ready_data()
	var hang := Crowd.mesh("king_carried").surface_get_arrays(0)
	var pos: PackedVector3Array = hang[Mesh.ARRAY_VERTEX]
	var w: PackedFloat32Array = hang[Mesh.ARRAY_CUSTOM1]
	assert_gt(pos.size(), 100)
	for i in range(0, pos.size(), 50): assert_almost_eq(w[i * 4], 1.0, 0.001, "all of him on one bone")

func test_no_blow_is_said_to_be_more_than_there_was() -> void:
	var s := _view()
	var d: UnitNode = v.nodes[s.foes[0].id]
	d.hp = 31.0
	var said := []
	v.child_entered_tree.connect(func(x: Node) -> void: if x is Label3D: said.append((x as Label3D).text))
	KingCharge._struck(v, {"id": s.foes[0].id, "dmg": 222, "hp": 0.0}, true, 31)
	assert_does_not_have(said, "-222")
