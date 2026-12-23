extends GutTest
## The film a new campaign opens with: every shot can be shown at any moment, the words fit their time, it waits for
## the beach, and nobody skips it by accident.

func _film() -> Opening:
	var f := Opening.new()
	f.size = Vector2(1366, 768)
	add_child_autofree(f)
	return f

func _paint(f: Opening) -> void:
	for v in f.shots: v.make()

func test_shots_run_in_order_and_fill_the_time() -> void:
	var last := -1.0
	for s: Array in Opening.SHOTS:
		assert_gt(float(s[0]), last); last = s[0]
	assert_eq(float(Opening.SHOTS[0][0]), 0.0)
	assert_eq(Opening.LONG, 92.0)
	assert_lt(Opening.TURN, Opening.LONG)

func test_every_moment_can_be_shown_in_any_order() -> void:
	var f := _film()
	f.lone = true
	var seen := {}
	for t: float in [91.9, 0.0, 60.0, 33.0, 3.3, 9.0, 17.9, 19.0, 26.0, 35.0, 44.0, 47.9, 51.5, 57.9, 59.0, 63.0, 67.9, 70.0, 75.0, 80.0, 82.0, 85.0, 88.0]:
		f.seek(t)
		var up := f.shots.filter(func(v: VaseShot) -> bool: return v.visible)
		assert_gt(up.size(), 0, "something is on the screen at %.1f" % t)
		seen[f._now] = true
	assert_eq(seen.size(), Opening.SHOTS.size())

func test_fourteen_men_file_past() -> void:
	assert_eq(VaseBed.File.PASS.size(), 14)

func test_words_are_up_long_enough_to_read_and_never_two_at_once() -> void:
	var end := -1.0
	for w: Array in Opening.WORDS:
		assert_gt(float(w[0]), end)
		end = w[1]
		assert_lte(end, Opening.LONG)
		# the king's last line is short and goes on into the battle's talk
		assert_gte(end - float(w[0]), str(w[2]).split(" ").size() / 5.0, str(w[2]))

func test_it_waits_for_the_beach() -> void:
	var f := _film()
	_paint(f)
	f.playing = true
	f.t = Opening.WAIT - 0.01
	for i in 5: f._process(0.05)
	assert_eq(f.t, Opening.WAIT)
	assert_true(f._bar.visible, "and says so")
	assert_true(f.still())
	f.beach = true
	var turned := [0]
	f.on_turn = func() -> void: turned[0] += 1
	for i in 12: f._process(0.05)
	assert_gt(f.t, Opening.TURN)
	assert_false(f._bar.visible)
	assert_eq(turned[0], 1)

func test_a_hitch_never_skips_a_picture() -> void:
	var f := _film()
	_paint(f)
	f.playing = true
	f.t = 20.0
	f._process(4.0)
	assert_lt(f.t, 20.2)

func test_a_stray_click_does_not_skip_it_but_the_button_and_keys_do() -> void:
	var f := _film()
	watch_signals(f)
	f.playing = true
	var c := InputEventMouseButton.new()
	c.button_index = MOUSE_BUTTON_LEFT; c.pressed = true
	f._gui_input(c)
	assert_signal_not_emitted(f, "finished")
	f._skip.pressed.emit()
	assert_signal_emitted_with_parameters(f, "finished", [true])
	for key in [KEY_ESCAPE, KEY_SPACE]:
		var g := _film()
		watch_signals(g)
		var k := InputEventKey.new()
		k.keycode = key; k.pressed = true
		g._unhandled_key_input(k)
		assert_signal_emitted(g, "finished")

func test_seen_from_the_title_it_ends_on_the_name() -> void:
	var f := _film()
	_paint(f)
	f.lone = true
	f.playing = true
	watch_signals(f)
	f.t = Opening.WAIT + 0.5
	for i in 4: f._process(0.05)
	assert_signal_emitted_with_parameters(f, "finished", [false])

func test_skipping_it_goes_on_to_the_battle() -> void:
	var had := FileAccess.file_exists(Campaign.SAVE_PATH)
	var m: Main = load("res://view/main.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(3)
	m._new_campaign(1.0)
	await wait_process_frames(3)
	var f: Opening = null
	for l in m.get_children(): for c in l.get_children(): if c is Opening: f = c
	assert_not_null(f)
	assert_null(m.view, "nothing heavy is built in its first moments")
	f._pressed_skip()
	for i in 3000:
		if m.view and m.view.hud and m.view.is_processing(): break
		await get_tree().process_frame
	assert_not_null(m.view)
	await wait_until(func() -> bool: return m.view.hud != null and not is_instance_valid(m._curtain), 60)
	assert_eq(m.view.b.chapter, 0)
	assert_false(is_instance_valid(f), "and the film is gone")
	assert_eq(m.view.process_mode, Node.PROCESS_MODE_INHERIT)
	if not had: DirAccess.remove_absolute(Campaign.SAVE_PATH)
