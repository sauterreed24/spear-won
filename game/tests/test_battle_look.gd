extends GutTest
## What the battle looks like when the lines have met, and how it takes a stray click: plates that don't cover each other,
## the dead thinning out, his standard at the edge of the screen, and panels that wait before they listen.

func _view(ch := "beach") -> BattleView:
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
	b.start()
	await v.play(b.take_events())
	v._refresh()
	return v

## a view is let go of a picture after its last coroutine, not in the middle of it
func after_each() -> void: await wait_process_frames(2)

func test_a_crowd_of_plates_is_spread_until_none_covers_another() -> void:
	var v: BattleView = await _view()
	var down: Array[Rect2] = []
	for i in 8:
		var r := Rect2(500 + (i % 3) * 18, 400 + (i / 3) * 9, 108, 26)
		var at := v._spot_for(r, down, 1.0, Vector2.ZERO)
		var q := Rect2(r.position + Vector2(at.x, -at.y), r.size)
		for o in down: assert_false(q.intersects(o), "plate %d is clear" % i)
		down.append(q)
	assert_eq(v._spot_for(Rect2(10, 10, 108, 26), down, 1.0, Vector2(56, 0)), Vector2.ZERO, "with room at home it goes home")

func test_a_company_that_is_done_goes_dim_and_wears_no_sign() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A")[1]
	var n: UnitNode = v.nodes[u.id]
	u.acted = true
	v._sync()
	assert_eq(int(n._plate.get_shader_parameter("chip_n")), 0)
	assert_almost_eq(n.ring.transparency, 0.0, 0.01, "their outline keeps its colour")
	await wait_process_frames(3)
	assert_lt(float(n._plate.get_shader_parameter("fade")), 0.6)

func test_the_dead_are_gone_after_three_turns() -> void:
	var v: BattleView = await _view()
	var c := v.crowd
	var had := c.corpses.size()
	for i in 60:
		var h := c.add("hoplite_mac", Color.RED, 0.5)
		c.place(h, Transform3D(Basis(), Vector3(i, 0, 0)))
		c.corpses.append(h)
	c.thin_dead()
	var one := c.corpses.size() - had
	assert_between(one, 15, 45, "about half are left after a turn")
	c.thin_dead()
	assert_lt(c.corpses.size(), one)
	c.thin_dead()
	assert_eq(c.corpses.size(), 0)
	for i in 40: c._sink(0.2)
	assert_eq(c._sinking.size(), 0, "and they are all under the ground")

func test_his_standard_stands_at_the_edge_when_he_is_out_of_sight() -> void:
	var v: BattleView = await _view()
	var g: Unit = Plan.general(v.b)
	var n: UnitNode = v.nodes[g.id]
	var m := v.general.marker
	v.hud.auto = false
	v.rig.look_at_point(n.position, 40.0)
	v.rig.snap()
	m.place()
	assert_false(m.visible, "he can be seen")
	var way := n.position - v._centre("A")
	v.rig.look_at_point(n.position - way.normalized() * 70.0, 30.0)
	v.rig.snap()
	m.place()
	assert_true(m.visible, "he can't, so his standard is at the edge")
	assert_true(v.get_viewport().get_visible_rect().has_point(m.position))
	v.general.go_to_him()
	v.rig.snap()
	m.place()
	assert_false(m.visible, "a click goes to him")

func test_the_view_can_be_fitted_to_a_part_of_the_screen() -> void:
	var v: BattleView = await _view("tunis")
	var pts: Array[Vector3] = []
	for u in v.b.side_units("B"): if v.nodes.has(u.id): pts.append(v.nodes[u.id].position)
	var vs := v.get_viewport().get_visible_rect().size
	var room := Rect2(vs.x * 0.04, vs.y * 0.12, vs.x * 0.8, vs.y * 0.7)
	v.rig.fit(pts, room, 34.0, 110.0)
	v.rig.snap()
	for p in pts: assert_true(room.grow(12.0).has_point(v.rig.cam.unproject_position(p)), "%s is in it" % v.rig.cam.unproject_position(p))

func test_panels_ignore_a_click_that_was_on_its_way() -> void:
	var p := PressGuard.new()
	add_child_autofree(p)
	p.begin()
	p.pressed()
	assert_false(p.meant(), "not while it is coming up")
	await wait_seconds(0.35)
	p.pressed()
	assert_false(p.meant(), "nor straight after another press")
	await wait_seconds(0.6)
	p.pressed()
	assert_true(p.meant(), "a press on its own is meant")

func test_the_cards_take_no_early_pick_and_hidden_panels_take_no_pointer() -> void:
	var v: BattleView = await _view()
	var c := PursuitCards.new()
	c.view = v
	c.list = [{"k": "go", "n": "Let them go", "ok": true, "gain": "a", "cost": "b", "foot": "c"}]
	var got: Array = []
	c.picked.connect(func(i: int) -> void: got.append(i))
	var before: int = v.hud.end_btn.mouse_filter
	v.hud.add_child(c)
	c.cards[0].pressed.emit()
	assert_eq(got, [], "a click from the break before it doesn't choose")
	assert_eq(v.hud.end_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(v.hud.log_btn.disabled, "the chronicle can't be opened behind them")
	await wait_seconds(0.7)
	c.cards[0].pressed.emit()
	assert_eq(got, [], "nor one from a mouse that hasn't been moved since they came up")
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(9, 3)
	c._input(ev)
	c.cards[0].pressed.emit()
	assert_eq(got, [0])
	c.close()
	assert_eq(v.hud.end_btn.mouse_filter, before)
	assert_false(v.hud.log_btn.disabled)

func test_leaving_in_the_middle_of_a_scene_puts_the_sound_back() -> void:
	var v: BattleView = await _view()
	Audio.duck(true)
	v.pieces._filming = true
	Engine.time_scale = 5.0
	v.pieces._exit_tree()
	assert_false(Audio._ducked)
	assert_eq(Engine.time_scale, 1.0)

func test_how_to_break_his_plan_is_one_sentence_and_a_turn() -> void:
	var a := {"k": "envelop", "text": "Have a company on or beside the ringed hex by turn 3.", "cells": [], "ids": [], "turn": 4}
	var t := GeneralShow.advice_words(a, 2)
	assert_string_contains(t, "ringed hex")
	assert_string_contains(t, "on turn 4")
	assert_string_contains(GeneralShow.advice_words(a, 4), "this turn")
	assert_eq(GeneralShow.advice_words({}, 1), "")

func test_the_figure_for_a_hex_is_for_menon_and_the_king_alone() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and not x.king)[0]
	assert_eq(v.could_fall(u, v.b.hex_of(u)), "")
	var h := v.b.hero_of("A")
	assert_ne(v.could_fall(h, v.b.hex_of(h)), "")
	v.b.intent.hits[h.id] = 9999
	assert_string_contains(v.could_fall(h, v.b.hex_of(h)), "He could fall here", "never less than the warning at the top says")
	v.b.intent.hits.erase(h.id)

func test_the_blow_weighed_up_carries_what_the_rules_say_of_the_army() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var a: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return x.cls in Battle.INF)[0]
	var d: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return Army.counts(x))[0]
	d.hp = 1
	var f := b.forecast(a, d)
	v._stakes(f, a, d, b.hex_of(a))
	var s := b.stakes(a, d, b.hex_of(a), f)
	assert_eq(f.heart, float(s.army.n))
	assert_eq(f.breaks, s.army.breaks)
	assert_true(f.has("may") and f.has("leaves_spear"))
	assert_gt(Hud.beyond(f).size(), 0, "and the panel says so")

func test_the_charge_order_and_the_hexes_come_from_the_rules() -> void:
	var v: BattleView = await _view()
	var k := King.unit(v.b)
	await v._select(k)
	var got: Dictionary = King.runs(v.b)
	assert_eq(v._runs.keys(), got.keys())
	var why := King.short_why(v.b)
	var row: Array = v.royal.actions(k)[0]
	assert_eq(row[2], why == "")
	if why != "": assert_string_contains(str(row[3]), why)

func test_the_view_comes_back_after_a_catch() -> void:
	var v: BattleView = await _view()
	v.rig.look_at_point(v._centre("A"), 44.0)
	var t := v.rig._goal_target
	v._saved_view = {"t": t, "d": 44.0, "y": v.rig._goal_yaw}       # as PursuitView.caught leaves it
	v.rig.look_at_point(v._centre("B"), 22.0)
	await v.play([{"e": "banner", "text": "x"}])
	assert_eq(v.rig._goal_target, t)
	assert_eq(v.rig._goal_dist, 44.0)
