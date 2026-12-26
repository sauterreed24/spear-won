extends GutTest
## A real click is a press in one picture and a release in a later one, and a slow machine has whole pictures in between.
## Whatever is pressed may be gone or drawn again by the time the button comes up, and nothing on the field may take that for a click.

func after_each() -> void: Landing.by_itself = true

func _view() -> BattleView:
	seed(7)
	Landing.by_itself = true
	var b := War.create("car", "mac", "s", 1.0, 7, "Hamilcar", {})
	b.start()
	b.take_events()
	b.scenario.state.pending = ""
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.spd = 60.0
	v.resume()
	await wait_until(func() -> bool: return not v.busy, 20.0)
	await wait_process_frames(4)
	return v

func _at(v: Node, p: Vector2) -> Vector2: return v.get_viewport().get_screen_transform() * p

func _mouse(v: Node, p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = _at(v, p)
	e.global_position = e.position
	v.get_viewport().push_input(e)

func _move(v: Node, p: Vector2, held := false) -> void:
	var m := InputEventMouseMotion.new()
	m.position = _at(v, p)
	m.global_position = m.position
	m.relative = Vector2(1, 0)
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	v.get_viewport().push_input(m)

func _click(v: Node, p: Vector2, pictures := 1) -> void:
	_move(v, p)
	await wait_process_frames(1)
	_mouse(v, p, true)
	await wait_process_frames(pictures)
	_mouse(v, p, false)
	await wait_process_frames(6)

func _button(v: BattleView, says: String) -> Control:
	for x: Button in v.war_ui.side.find_children("*", "Button", true, false):
		if x.text == says and not x.is_queued_for_deletion(): return x
	return null

func test_every_tab_and_row_of_a_town_page_leaves_it_open() -> void:
	var v: BattleView = await _view()
	var w := v.b.scenario as War
	var t := w.cap_town("A")
	w.bld(t).market = 1
	# a click out on the field first: the page came after it, and so did the trouble
	await _click(v, Vector2(700, 420))
	v._clear_sel()
	v.info_unit = null
	v.war_ui.open_town(t)
	await wait_process_frames(3)
	for pictures: int in [1, 3, 12]:
		for says: String in ["Raise", "Agora", "Build"]:
			var x := _button(v, says)
			assert_not_null(x, says)
			await _click(v, x.get_global_rect().get_center(), pictures)
			assert_true(v.war_ui.is_open(), "%s, held for %d pictures, leaves the page open" % [says, pictures])
			assert_eq(v.war_ui.tab, says.to_lower())
			assert_null(v.sel)
			if not v.war_ui.is_open(): v.war_ui.open_town(t); await wait_process_frames(3)
	v.war_ui._toggle("list")
	await wait_process_frames(3)
	var row: Control = null
	for x: Node in v.war_ui._body.get_children(): if x is UIKit.PickRow and row == null: row = x
	await _click(v, row.get_global_rect().get_center(), 3)
	assert_eq(v.war_ui.page, "town", "a town picked off the list is opened")
	assert_true(v.war_ui.is_open())

func test_a_page_drawn_again_under_a_held_button_still_takes_the_click() -> void:
	var v: BattleView = await _view()
	v.war_ui.open_town((v.b.scenario as War).cap_town("A"))
	await wait_process_frames(3)
	var at := _button(v, "Raise").get_global_rect().get_center()
	_move(v, at)
	_mouse(v, at, true)
	await wait_process_frames(2)
	v.war_ui.refresh()       # what an order given a moment ago brings, late on a slow machine
	await wait_process_frames(2)
	_mouse(v, at, false)
	await wait_process_frames(3)
	assert_true(v.war_ui.is_open())
	assert_eq(v.war_ui.tab, "raise")

func test_a_button_that_comes_up_with_no_press_on_the_field_is_no_click() -> void:
	var v: BattleView = await _view()
	var n := [0]
	v.rig.tapped.connect(func(_p: Vector2) -> void: n[0] += 1)
	await _click(v, Vector2(700, 420), 3)
	assert_eq(n[0], 1, "press and release out on the field")
	_mouse(v, Vector2(700, 420), false)
	assert_eq(n[0], 1, "a release by itself")
	_mouse(v, Vector2(700, 420), true)
	var was := v.rig._goal_target
	_move(v, Vector2(760, 420))        # let go over a panel: the field never heard of it
	for i in 20: _move(v, Vector2(760 + i, 420))
	assert_eq(v.rig._goal_target, was, "and the map isn't dragged about by a button nobody holds")
