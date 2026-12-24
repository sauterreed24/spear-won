extends GutTest
## Every living company's men stand on the company's own hex, in sight, once a show is over: after a fight that killed,
## after a break, after the king's charge, and after any of them was hurried along. The turn after Menon had destroyed a
## company his ring and bar stood on empty ground, with his men a hex away on the line where the fight had been.

const OUT := 3.6        ## how far from the middle of the hex a man's place can be; a broken company keeps no ranks

func _view(key: String, spd := 60.0) -> BattleView:
	FieldPrompts.enabled = false
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = spd
	b.start()
	await v.play(b.take_events())
	return v

## how far his farthest man is from the middle of the company
func _off(n: UnitNode) -> float:
	var w := 0.0
	for m in n.men:
		if not m.alive: continue
		var p: Vector3 = n.crowd.transform_of(m.h).origin
		w = maxf(w, Vector2(p.x - n.position.x, p.z - n.position.z).length())
	return w

func _all_home(v: BattleView, what: String) -> void:
	for u in v.b.units:
		if not u.alive(): continue
		var n: UnitNode = v.nodes.get(u.id)
		assert_not_null(n, "%s: %s has its men" % [what, u.name])
		if n == null: continue
		assert_almost_eq(n.position.distance_to(v.field.cell_pos(v.b.hex_of(u))), 0.0, 0.1, "%s: %s on its hex" % [what, u.name])
		assert_true(n.is_visible_in_tree(), "%s: %s is in sight" % [what, u.name])
		assert_true(n.ring.visible, "%s: %s has its painted edge" % [what, u.name])
		assert_lt(_off(n), OUT + n.men.size() * 0.02 + (1.2 if n.routed else 0.0), "%s: %s's men are with it" % [what, u.name])
		assert_gt(n.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), 0)

## stand him beside it, with it about to fall
func _set_on(v: BattleView, h: Unit, t: Unit) -> bool:
	for c in v.b.map.neighbors(v.b.hex_of(t)):
		if c.cost() >= 4 or v.b.unit_at(c) or c.edge: continue
		v.b.place_unit(h, c)
		t.hp = 5
		h.acted = false; h.moved_now = false
		v.b.cp = 6; v.b.follow = {}
		v._sync()
		return true
	return false

func test_he_comes_back_to_his_hex_after_destroying_a_company() -> void:
	for spd: float in [4.0, 60.0]:
		var v: BattleView = await _view("lily", spd)
		var h := v.b.hero_of("A")
		var done := 0
		for t in v.b.side_units("B"):
			if done == 3: break
			if t.boss != "" or t.cls in ["ele", "chariot"] or t.unseen or not _set_on(v, h, t): continue
			await wait_seconds(0.3)
			v._waits.clear()
			await v._select(h)
			await v._do_attack(h, t, v.b.hex_of(h))
			if t.alive(): continue
			done += 1
			v.b.follow = {}
			await wait_seconds(2.2)
			assert_false(v.nodes[h.id].out, "nobody is still out on the line")
			_all_home(v, "killed %s at %dx" % [t.name, int(spd)])
		assert_eq(done, 3, "three of them fell")
		v.queue_free()
		await wait_process_frames(3)

func test_the_last_blow_is_shown_before_the_fall() -> void:
	var v: BattleView = await _view("beach")
	var id: int = v.b.side_units("B").filter(func(u: Unit) -> bool: return not u.king)[0].id
	var blow := {"e": "strike", "a": 1, "d": id, "killed": true}
	var die := {"e": "die", "id": id}
	var other := {"e": "die", "id": 9999}
	assert_eq(v._blow_first([other, die, {"e": "ledger"}, blow]), [other, {"e": "ledger"}, blow, die])
	assert_eq(v._blow_first([blow, die]), [blow, die])
	assert_eq(v._blow_first([die, {"e": "break"}, blow]), [die, {"e": "break"}, blow], "a break is a scene of its own")
	await wait_process_frames(2)

func test_after_a_break_and_after_one_cut_short() -> void:
	for cut: bool in [false, true]:
		var v: BattleView = await _view("halycus")
		v.hud.auto = true
		v.b.army.B.ledger = 200.0
		v.b.after_action()
		BreakShow.whole = true
		Engine.time_scale = 1.0 if cut else 8.0
		v.play(v.b.take_events())
		await wait_process_frames(3)
		if cut:
			var show := v.get_node("BreakShow") as BreakShow
			show.clock = 0.5
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			show._input(ev)
		await wait_until(func() -> bool: return v._playing == 0, 20)
		Engine.time_scale = 1.0
		BreakShow.whole = false
		await wait_seconds(3.0)
		_all_home(v, "broken, cut" if cut else "broken")
		v.queue_free()
		await wait_process_frames(3)

func test_after_the_kings_charge() -> void:
	var v: BattleView = await _view("beach")
	var k := King.unit(v.b)
	var foes := v.b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "").slice(0, 2)
	var line: Array[Cell] = []
	for c in v.b.map.cells:
		if line.size(): break
		if c.edge or c.cost() >= 4 or c.water() or v.b.unit_at(c): continue
		for dir in 6:
			var row: Array[Cell] = [c]
			var x := c
			for i in 5:
				x = King._next(v.b, x, dir)
				if x == null or x.edge or not DB.is_open(x.t) or v.b.unit_at(x): break
				row.append(x)
			if row.size() == 6: line = row; break
	assert_eq(line.size(), 6, "there's a run of open ground")
	v.b.place_unit(k, line[0])
	for i in 2: v.b.place_unit(foes[i], line[i + 1])
	(foes[0] as Unit).hp = 5
	v._sync()
	await v._select(k)
	await v.royal.start("charge")
	await v.royal.ride(line[3])
	await wait_seconds(2.0)
	assert_true(v.b.king.used)
	_all_home(v, "charged")

func test_through_whole_turns_hurried_along() -> void:
	for key: String in ["halycus", "beach"]:
		var v: BattleView = await _view(key, 30.0)
		v.hud.auto = true
		v.b.auto = true
		var bot := Bot.new(v.b)
		for turn in 3:
			if v.b.over: break
			bot._orders()
			await v.play(v.b.take_events())
			if not v.b.over and not Pursuit.on(v.b): v.b.end_player_turn()
			await v.play(v.b.take_events())
			await wait_seconds(1.5)
			_all_home(v, "%s, turn %d" % [key, v.b.turn])
		v.queue_free()
		await wait_process_frames(3)
