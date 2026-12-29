extends GutTest
## Where the view goes when something has to be decided, on a 1366 by 768 screen: the turn after a break, a plan that has
## just been named, throwing the spear, and a new turn with words at the top. And the general's marker off the name bars.

const W := 1366
const H := 768

var _was_size: Vector2i
var _was_mode: int

func before_all() -> void:
	_was_size = get_window().size
	_was_mode = get_window().content_scale_mode
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(W, H)
	FieldPrompts.path = "user://test-looking-prompts.json"

func after_all() -> void:
	get_window().size = _was_size
	get_window().content_scale_mode = _was_mode
	FieldPrompts.forget()
	FieldPrompts.path = "user://field-prompts.json"
	FieldPrompts.enabled = false

func _view(key := "beach", started := true, teach := false) -> BattleView:
	FieldPrompts.forget()
	FieldPrompts.enabled = teach
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 400.0
	if started:
		b.start()
		await v.play(b.take_events())
	await wait_process_frames(2)
	return v

func _at(v: BattleView, u: Unit) -> Vector2: return v.rig.cam.unproject_position(v.nodes[u.id].position)
func _room(v: BattleView, foot := 90.0) -> Rect2: return Rect2(20, v.hud.under(), W - 40, H - v.hud.under() - foot)

func _broken(v: BattleView, k: String) -> void:
	v.hud.auto = true
	v.b.army.B.ledger = 200.0
	v.b.after_action()
	v.b.take_events()
	# somebody to catch, and their camp within a march
	var ours := v.b.side_units("A").filter(func(u: Unit) -> bool: return Army.takes(u))
	var runs := v.b.side_units("B").filter(func(u: Unit) -> bool: return u.routed)
	for i in 2:
		for c in v.b.map.neighbors(v.b.hex_of(ours[i])): if c.cost() < 99 and not v.b.unit_at(c): v.b.place_unit(runs[i], c); break
	var camp := Army.camp(v.b, "B")
	for c in v.b.map.within(camp, 2): if c.i != camp.i and c.cost() < 4 and not v.b.unit_at(c): v.b.place_unit(ours[0] if k == "camp" else ours[2], c); break
	v._sync()
	v.hud.auto = false
	v.rig.look_at_point(v.nodes[ours[0].id].position + Vector3(70, 0, 50), 24.0)
	v.rig.snap()
	Pursuit.choose(v.b, k)
	await v.play(v.b.take_events())
	v.rig.snap()
	await wait_process_frames(2)

func test_the_pursuit_opens_on_those_who_can_be_caught() -> void:
	var v: BattleView = await _view("halycus")
	await _broken(v, "ride")
	var m := Pursuit.matches(v.b)
	assert_gt(m.size(), 0)
	for x: Array in m: for u: Unit in [x[0], x[1]]: assert_true(_room(v).has_point(_at(v, u)), "%s at %s" % [u.name, _at(v, u)])

func test_the_camp_and_whoever_can_reach_it() -> void:
	var v: BattleView = await _view("halycus")
	await _broken(v, "camp")
	var near := Pursuit.near_camp(v.b)
	assert_gt(near.size(), 0)
	for u: Unit in near: assert_true(_room(v).has_point(_at(v, u)), "%s at %s" % [u.name, _at(v, u)])
	var p := v.rig.cam.unproject_position(v.field.cell_pos(Army.camp(v.b, "B")))
	assert_true(_room(v).has_point(p), "the camp at %s" % p)

func test_a_named_plan_is_shown_and_the_words_go_back_to_it() -> void:
	for key: String in ["beach", "halycus"]:
		var v: BattleView = await _view(key)
		var tries := 0
		while not Plan.can_call(v.b) and tries < 3:
			v.b.end_player_turn()
			await v.play(v.b.take_events())
			tries += 1
		if not Plan.can_call(v.b): fail_test("%s: no plan to name" % key); return
		v.general.guess(v.b.plan.kind)
		await wait_until(func() -> bool: return not v.busy and Plan.seen(v.b), 10)
		await wait_process_frames(2)
		assert_true(Plan.seen(v.b), key)
		await wait_process_frames(2)
		var a := v.general.advice()
		var pts: Array[Vector3] = []
		for id in a.ids: pts.append(v.nodes[int(id)].position)
		if pts.is_empty(): for r: Dictionary in Plan.rings(v.b): pts.append(v.field.cell_pos(v.b.map.cells[int(r.i)]))
		var mid := pts[0]
		var ours := v.b.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and u.cls != "siege")
		ours.sort_custom(func(x: Unit, y: Unit) -> bool: return v.nodes[x.id].position.distance_squared_to(mid) < v.nodes[y.id].position.distance_squared_to(mid))
		pts.append(v.nodes[ours[0].id].position)
		for click: bool in [false, true]:
			if click:
				v.rig.look_at_point(mid + Vector3(80, 0, 60), 26.0)
				v.rig.snap()
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				v.general._note.gui_input.emit(ev)
			v.rig.snap()
			for p in pts:
				var at := v.rig.cam.unproject_position(p)
				assert_true(_room(v, 40.0).has_point(at), "%s%s: %s" % [key, " clicked" if click else "", at])
				assert_false(v.general._note.get_global_rect().has_point(at), "and not under the words: %s" % at)
		assert_eq(v.general._note.mouse_filter, Control.MOUSE_FILTER_STOP, "it can be clicked")
		v.queue_free()
		await wait_process_frames(3)

func test_the_spear_is_thrown_with_both_armies_in_the_picture() -> void:
	for key: String in ["beach", "halycus"]:
		var v: BattleView = await _view(key, false, true)
		v.begin([])
		await wait_until(func() -> bool: return v.drawing, 15)
		await wait_process_frames(3)
		v.rig.snap()
		var g := v.general.general()
		var words := v.prompts.get_global_rect()
		assert_true(v.prompts.visible, "the lesson is up")
		assert_true(v.general.marker.seen(v.nodes[g.id]), "%s and his standard are in the first picture" % g.name)
		assert_false(words.grow(6.0).has_point(_at(v, g)), "%s: %s at %s isn't under %s" % [key, g.name, _at(v, g), words])
		v._end_turn()
		await wait_until(func() -> bool: return v.royal.throwing, 15)
		await wait_process_frames(3)
		v.rig.snap()
		for u in v.b.side_units("A"): assert_true(_room(v, 20.0).has_point(_at(v, u)), "%s: %s at %s" % [key, u.name, _at(v, u)])
		assert_true(_room(v).has_point(_at(v, g)), "%s: %s at %s" % [key, g.name, _at(v, g)])
		var p := v.rig.cam.unproject_position(v.field.cell_pos(v.royal.pick))
		assert_true(_room(v).has_point(p), "%s: the hex the button throws at: %s" % [key, p])
		v.queue_free()
		await wait_process_frames(3)

func test_a_new_turn_keeps_his_front_line_out_from_under_the_words() -> void:
	for key: String in ["beach", "halycus", "lily", "tunis"]:
		var v: BattleView = await _view(key)
		if Plan.can_call(v.b): await v.general.guess(v.b.plan.kind); await wait_process_frames(2)
		for turn in 2:
			if v.b.over: break
			v.b.end_player_turn()
			await v.play(v.b.take_events())
			await wait_process_frames(2)
			v.rig.snap()
			var h := v.b.hero_of("A")
			# once they've met it is the fight that has to be in the picture, wherever Menon is
			var thick := v._thick(v.nodes[h.id].position)
			if thick.is_empty(): assert_true(_room(v, 40.0).has_point(_at(v, h)), "%s: Menon at %s" % [key, _at(v, h)])
			for p in thick: assert_true(_room(v, 20.0).has_point(v.rig.cam.unproject_position(p)), "%s: the fight at %s" % [key, v.rig.cam.unproject_position(p)])
			if not v.general.advising(): continue
			var note := v.general._note.get_global_rect()
			var foes := v.b.side_units("B").filter(func(u: Unit) -> bool: return not u.unseen and not u.routed)
			foes.sort_custom(func(x: Unit, y: Unit) -> bool: return v.nodes[x.id].position.distance_squared_to(v.nodes[h.id].position) < v.nodes[y.id].position.distance_squared_to(v.nodes[h.id].position))
			for u: Unit in foes.slice(0, 2):
				if v.nodes[u.id].position.distance_to(v.nodes[h.id].position) < HexMap.HW * 9.0: assert_false(note.has_point(_at(v, u)), "%s: %s under the advice at %s" % [key, u.name, _at(v, u)])
		v.queue_free()
		await wait_process_frames(3)

func test_the_generals_marker_keeps_off_the_name_bars() -> void:
	var v: BattleView = await _view()
	var g: UnitNode = v.nodes[v.general.general().id]
	var ours: UnitNode = v.nodes[v.b.hero_of("A").id]
	# from many sides, with him out of the picture and our men about the edge of it
	for i in 12:
		v.rig._goal_yaw = TAU * i / 12.0
		v.rig.look_at_point(ours.position, 40.0)
		v.rig.snap()
		for k in 6: v._plates_in = 0; v._spread_plates(0.1)
		v.general._place()
		if not v.general.marker.visible: continue
		var m := v.general.marker.get_global_rect().grow(-3.0)
		for r in v.plates: assert_false(r.intersects(m), "from %d: %s on a bar at %s" % [i * 30, m, r])
	assert_not_null(g)

func test_no_loose_slabs_of_land_stand_on_the_far_sea() -> void:
	var v: BattleView = await _view("lily")
	var f := v.field
	# one tall corner of the far country with sea all round it goes under, and a whole coast of them stays
	var nx := 12
	var isle := PackedVector3Array(); isle.resize(nx * nx)
	for j in nx: for i in nx: isle[j * nx + i] = Vector3(f.max_x + 60.0 + i * 30.0, 20.0 if i == 5 and j == 5 or i > 9 else -8.0, f.max_z + 60.0 + j * 30.0)
	f._drown(isle, nx, nx)
	assert_lt(isle[5 * nx + 5].y, Field.DEEP)
	assert_eq(isle[5 * nx + 11].y, 20.0)
	var vs: PackedVector3Array = v.field.terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vs.size() == f._axes[0].size() * f._axes[1].size():
		var was := vs.duplicate()
		f._drown(vs, f._axes[0].size(), f._axes[1].size())
		assert_eq(vs, was, "there's none left at Lilybaeum")

func test_a_captains_words_keep_off_the_advice() -> void:
	var v: BattleView = await _view()
	v.hud.auto = false
	v.general._note_l.text = "Strike the marked cavalry from the side or behind."
	v.general._note.visible = true
	v.general._note.size = Vector2(290, 70)
	v.general._note.position = Vector2(60, 60)
	assert_false(Rect2(v.hud.clear_of(Rect2(200, 70, 220, 60)), Vector2(220, 60)).intersects(v.general._note.get_global_rect()))
	await wait_process_frames(2)

## the shader does the rest: the side of a man turned from the sun keeps this much light of its own at any distance
func test_men_against_the_light_keep_some_of_their_own() -> void:
	for key: String in ["halycus", "eryxA", "lily"]:
		var v: BattleView = await _view(key)
		assert_gt(Crowd.shade, 0.3, key)
		assert_gt(Crowd.sunward.y, 0.1, "%s: and the sun is up" % key)
		v.queue_free()
		await wait_process_frames(2)
