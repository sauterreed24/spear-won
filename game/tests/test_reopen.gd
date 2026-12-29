extends GutTest
## A battle saved in the middle of something and opened again shows the same screen: who stands where and how, the
## orders on offer, the general, the bar, and the signs of whatever is going on. And the parts of the screen that meet
## in one battle keep out of each other's way.

const CH := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func before_each() -> void: FieldPrompts.enabled = false
func after_each() -> void: await wait_process_frames(1)

func _view(key: String, before := Callable()) -> BattleView:
	seed(7)
	var c := Campaign.create()
	c.data.ch = CH[key]
	var b := Chapters.make(key).build(c, 1.0, 7)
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

func _again(v: BattleView) -> BattleView:
	var c := Campaign.from_json(v.b.scenario.camp.to_json())
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(v.b.to_dict())), c.data.roster, c.data.hero)
	b.scenario.camp = c
	b.auto = v.b.auto
	var w := BattleView.new()
	add_child_autofree(w)
	w.setup(b, c)
	w.hud.auto = true
	w.spd = 400.0
	w.resume()
	for i in 60:
		if not w.busy: break
		await get_tree().process_frame
	return w

func _labels(l: Array) -> Array: return l.map(func(x: Variant) -> String: return "%s" % [(x as Array).filter(func(p: Variant) -> bool: return p is String or p is bool)] if x is Array else str(x))

## everything on the screen that a player could tell apart
func _screen(v: BattleView) -> Dictionary:
	var b := v.b
	v._refresh()
	v._sync()
	var s := {}
	for u in b.units:
		var n: UnitNode = v.nodes.get(u.id)
		s["unit " + u.name + str(u.id)] = "gone" if n == null else "%s %s %s %s %s" % [b.hex_of(u).i, n.position.distance_to(v.field.cell_pos(b.hex_of(u))) < 1.0, n.visible, n.routed, n.riders]
		if u.side == "A" and u.alive(): s["orders " + u.name + str(u.id)] = [_labels(v.pieces.actions(u)), _labels(v.feats.actions(u))]
	s.turn = v.hud.turn_l.text
	s.goal = v.hud.obj_l.text
	s.end = v.hud.end_btn.text
	s.boat_orders = _labels(v.pieces.orders())
	s.boat = v.pieces.boat != null and v.pieces.boat.visible
	if s.boat: s.boat_at = v.pieces.boat.position.snapped(Vector3.ONE * 0.5)
	s.wagon = is_instance_valid(v.pieces.wagon) and v.pieces.wagon.visible
	s.ropes = v.feats._ropes != null and v.feats._ropes.visible
	s.linen = v.feats.linen != null
	s.gate = v.feats.opened
	s.afoot = v.feats._afoot
	s.press = v.feats._press.text if v.feats._press and v.feats._press.visible else ""
	s.warning = v.hud.warn_l.text if "warn_l" in v.hud else ""
	s.bar = [v.general.bar.visible, v.general.bar.mom, v.general.bar._val.map(func(x: float) -> int: return roundi(x)) if v.general.bar.visible else []]
	s.sign = v.general.signs._sign
	s.rings = v.general.signs._drawn
	s.camps = v.camps.flags.keys() if v.camps else []
	s.cards = v.hud.has_node("PursuitCards")
	return s

func _same(v: BattleView, what: String) -> BattleView:
	await wait_process_frames(2)
	var was := _screen(v)
	if OS.has_environment("SHOW"): print(what, " ", was.keys().filter(func(k: String) -> bool: return not k.begins_with("unit") and not k.begins_with("orders")).map(func(k: String) -> String: return "%s=%s" % [k, was[k]]))
	var w := await _again(v)
	await wait_process_frames(2)
	var now := _screen(w)
	for k: String in was: assert_eq(str(now[k]), str(was[k]), "%s: %s" % [what, k])
	return w

func test_in_the_middle_of_a_plan() -> void:
	for k: String in Plan.NAMES:
		var v: BattleView = await _view("halycus")
		var b := v.b
		Plan.end(b)
		b.plan.used = []
		var p := Plan.lay(b, k, b.turn)
		if p.is_empty(): continue
		Plan.take(b, p)
		await v.play(b.take_events())
		await _same(v, k)
		# and once he has been read
		if not Plan.can_call(b): continue
		Plan.say(b, k)
		await v.play(b.take_events())
		var w := await _same(v, k + ", read")
		assert_eq(w.general.takes(Plan.general(w.b)), v.general.takes(Plan.general(v.b)))

## one of their runners within reach of us, or there is nobody to ride down
func _caught_up(b: Battle) -> void:
	var t: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.routed)[0]
	for c in b.map.neighbors(b.hex_of(b.side_units("A")[0])): if c.cost() < 99 and not b.unit_at(c): b.place_unit(t, c); return

func test_in_the_middle_of_a_pursuit() -> void:
	for k: String in ["", "ride", "camp"]:
		var v: BattleView = await _view("halycus")
		var b := v.b
		if k == "camp":
			var at := Army.camp(b, "B")
			var o := b.unit_at(at)
			if o: b.place_unit(o, b.free_near(at))
			var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return Army.takes(x))[0]
			for c in b.map.neighbors(at): if c.cost() < 99 and not b.unit_at(c): b.place_unit(u, c); break
		b.army.B.ledger = 200.0
		b.after_action()
		await v.play(b.take_events())
		assert_true(Pursuit.asking(b))
		if k == "":
			var w := await _again(v)
			assert_true(Pursuit.asking(w.b) or Pursuit.running(w.b), "it asks again")
			continue
		if k == "ride": _caught_up(b); v._sync()
		assert_true(Pursuit.choose(b, k))
		await v.play(b.take_events())
		await _same(v, "pursuit " + k)

func test_in_the_middle_of_a_set_piece() -> void:
	var v: BattleView = await _view("beach")
	assert_true(Feint.row(v.b, 1))
	await v.play(v.b.take_events())
	await _same(v, "the boat")
	v = await _view("eryxB")
	v.b.turn = 2
	Wagons.bring(v.b)
	await v.play(v.b.take_events())
	await _same(v, "the wagon")
	v = await _view("halycus")
	v.b.cp = 6
	assert_true(Lanes.open(v.b, v.b.side_units("A").filter(func(o: Unit) -> bool: return o.t == "hypaspist")[0]))
	await v.play(v.b.take_events())
	await _same(v, "the lanes")

func test_in_the_middle_of_a_siege() -> void:
	var up := func(x: Battle) -> void: Climbers.send(x, Climbers.who(x)[0])
	var v: BattleView = await _view("lily", up)
	await _same(v, "on the ropes")
	v.b.turn = 4
	Climbers._arrive(v.b, 4)
	await v.play(v.b.take_events())
	Climbers.company(v.b).acted = false
	await _same(v, "inside the town")
	assert_true(Climbers.show_flags(v.b))
	await v.play(v.b.take_events())
	await _same(v, "the flags")
	v = await _view("landing")
	assert_true(ShipVolley.mark(v.b, v.b.map.cells[int(ShipVolley.zone(v.b).keys()[0])]))
	await v.play(v.b.take_events())
	await _same(v, "the ships")
	v = await _view("byrsa")
	var k := King.unit(v.b)
	for c in v.b.map.cells:
		if c.cost() < 99 and v.b.unit_at(c) == null and Leap.spots(v.b, c).size(): v.b.place_unit(k, c); break
	k.acted = false
	v._sync()
	assert_true(Leap.go(v.b, k, Leap.spots(v.b, v.b.hex_of(k))[0]))
	await v.play(v.b.take_events())
	await _same(v, "over the wall")

# ------------------------------------------------------------------ out of each other's way

func test_nobody_talks_over_a_break() -> void:
	var v: BattleView = await _view("halycus")
	v.general.say(v.b.side_units("A")[0].id, "menon", "Menon", "Hold there!")
	v.general.tablet.open()
	v.general.clear()
	assert_eq(v.general._words.size(), 0)
	assert_false(v.general.tablet.visible)
	v.hud.modulate.a = 0.0
	assert_true(v.general._filming(), "and a line that comes in the middle of a film waits")
	v.hud.modulate.a = 1.0

func test_the_set_pieces_are_put_away_for_the_pursuit() -> void:
	for key: String in ["beach", "landing"]:
		var v: BattleView = await _view(key)
		v.b.army.B.ledger = 200.0
		v.b.after_action()
		if not Pursuit.asking(v.b): pass_test("%s has no pursuit" % key); continue
		Pursuit.choose(v.b, "ride")
		await v.play(v.b.take_events())
		v._refresh()
		assert_eq(v.pieces.orders(), [], key)
		assert_true(v.feats._press == null or not v.feats._press.visible, key)

func test_a_lesson_stands_aside_with_the_other_panels() -> void:
	var v: BattleView = await _view("halycus")
	FieldPrompts.enabled = true
	v.prompts.visible = true
	v.hud.card.modulate.a = 0.0
	await wait_process_frames(2)
	assert_almost_eq(v.prompts.modulate.a, 0.0, 0.01)
	v.hud.card.modulate.a = 1.0
	await wait_process_frames(2)
	assert_almost_eq(v.prompts.modulate.a, 1.0, 0.01)
	FieldPrompts.enabled = false

func test_the_curtain_lifts_even_when_the_game_is_paused() -> void:
	var c := Curtain.raise(self, "Somewhere")
	c.lift()
	for x: Control in c._all.find_children("*", "Control", true, false): assert_eq(x.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(c.process_mode, Node.PROCESS_MODE_ALWAYS)
	await wait_seconds(0.7)
	assert_false(is_instance_valid(c))

func test_the_cards_come_up_on_a_clear_screen() -> void:
	var v: BattleView = await _view("halycus")
	var b := v.b
	b.auto = false
	v.hud.auto = false
	v.spd = 20.0
	BreakShow.whole = true
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return b.can_order(x) and not x.hero)[0]
	await v._select(u)
	# somebody to ride down: a company next to ours that can't get away
	var t: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	for c in b.map.neighbors(b.hex_of(u)): if c.cost() < 99 and not b.unit_at(c): b.place_unit(t, c); break
	t.pinned = true
	v._sync()
	b.army.B.ledger = 200.0
	v._simple(func() -> void: b.order_wait(u))
	for i in 3000:
		if v.hud.has_node("PursuitCards"): break
		await get_tree().process_frame
	BreakShow.whole = false
	assert_true(v.hud.has_node("PursuitCards"))
	await wait_process_frames(20)
	assert_null(v.sel)
	assert_eq(v.prompts.cur, "")
	for x: Control in [v.hud.card, v.hud.actp, v.hud.ord, v.hud.roll]: assert_true(not x.visible or x.modulate.a < 0.05, "%s is out of the way" % x)
	(v.hud.get_node("PursuitCards") as PursuitCards).pick(0)
	await wait_process_frames(20)
	for x: Control in [v.hud.actp, v.hud.roll]: assert_almost_eq(x.modulate.a, 1.0, 0.05)
	# and when it's over there is nothing left to press
	await v._end_turn()
	assert_true(b.over)
	await wait_process_frames(3)
	assert_false(v.hud.ord.visible)
	assert_eq(v.hud.turn_l.text, "The battle is won")

func test_a_deed_with_a_question_mark_has_no_full_stop() -> void:
	assert_eq(Deeds._stop("What are you looking at?"), "")
	assert_eq(Deeds._stop("Blooded"), ".")

func test_a_line_of_speech_keeps_clear_of_the_panels() -> void:
	var v: BattleView = await _view("halycus")
	v.prompts.visible = true
	v.prompts._body.text = "Click a blue hex to march there."
	await wait_process_frames(3)
	var o := v.prompts.get_global_rect()
	for at: Vector2 in [o.position + Vector2(20, 10), o.end - Vector2(30, 20)]:
		var p := v.hud.clear_of(Rect2(at, Vector2(200, 60)))
		assert_false(o.intersects(Rect2(p, Vector2(200, 60))), "%s" % p)

func test_leaving_in_a_slow_moment_does_not_leave_the_game_slow() -> void:
	var v: BattleView = await _view("beach")
	v.spd = 1.0
	v._slowmo(0.35, 0.45)
	assert_almost_eq(Engine.time_scale, 0.35, 0.01)
	v.queue_free()
	await wait_process_frames(2)
	assert_eq(Engine.time_scale, 1.0)
