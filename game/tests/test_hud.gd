extends GutTest
## The battle interface answers the player: while someone is talking, a click anywhere moves the
## conversation on. (Headless runs don't route mouse clicks to the interface, so the test checks the
## click layer covers the screen and sends its clicks on.)

func _click() -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	return ev

func test_click_anywhere_advances_dialogue() -> void:
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	var hud := Hud.new()
	layer.add_child(hud)
	await get_tree().process_frame
	var done := [false]
	var lines := [{"c": "scout", "t": "One."}, {"c": "ptolemy", "t": "Two."}]
	var run := func(): await hud.say(lines); done[0] = true
	run.call()
	await get_tree().process_frame
	assert_true(hud.dialogue_open(), "the conversation is showing")
	var vs := hud.get_viewport_rect().size
	assert_true(hud.dlg_catch.is_visible_in_tree(), "the click layer is up")
	assert_eq(hud.dlg_catch.get_global_rect(), Rect2(Vector2.ZERO, vs), "and covers the whole screen")
	assert_eq(hud.dlg_catch.mouse_filter, Control.MOUSE_FILTER_STOP)
	hud.dlg_catch.gui_input.emit(_click())
	assert_eq(hud._li, 1, "a click away from the box moves to the next line")
	hud.dlg.gui_input.emit(_click())
	assert_true(done[0], "a click on the box closes the last line")
	assert_false(hud.dlg_catch.is_visible_in_tree(), "and the click layer goes away")
