extends GutTest
## Nothing on the battle screen may leave the player with no way on: choices fit the screen with their buttons in
## reach, a button pressed during the enemy's turn breaks nothing, and a show that fails doesn't hold up the turn.

func _view(b: Battle, auto := false) -> BattleView:
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = auto
	v.spd = 200.0
	return v

func _hud(size: Vector2i) -> Hud:
	var vp := SubViewport.new()
	vp.size = size
	add_child_autofree(vp)
	var h := Hud.new()
	vp.add_child(h)
	return h

func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false)

func test_every_choice_fits_every_screen() -> void:
	var w := War.create("mac", "car", "m", 1.0, 5).scenario as War
	for size: Vector2i in [Vector2i(1676, 900), Vector2i(1366, 640), Vector2i(1024, 500), Vector2i(480, 860)]:
		var h := _hud(size)
		var all := []
		for k: String in War.EVENTS:
			var x := WarEvents.tell(w, k)
			all.append([War.EVENTS[k].t, x.b, range(x.d.size()).map(func(i: int) -> Array: return [War.EVENTS[k].o[i], x.d[i]])])
		var traits: Array = DB.data().traits.keys()
		for i in range(0, traits.size() - 1, 2):
			all.append(["Agrianian Javelins reached level 6", "Choose a doctrine for them. The other one stays closed unless you pay to drill them again in camp.",
				[traits[i], traits[i + 1]].map(func(k: String) -> Array: return [DB.trait_def(k).n, DB.trait_def(k).d, DB.trait_def(k).ic])])
		for x: Array in all:
			h.choose(x[0], x[1], x[2])
			await wait_process_frames(3)
			var screen := Rect2(Vector2.ZERO, size)
			assert_true(screen.encloses(h.modal.get_rect()), "%s at %s: %s" % [x[0], size, h.modal.get_rect()])
			for b: Button in _buttons(h.modal):
				assert_true(screen.encloses(b.get_global_rect()), "%s at %s: the button %s" % [x[0], size, b.text])
			_buttons(h.modal)[0].pressed.emit()
			await wait_process_frames(1)
			assert_null(h.modal)

func test_a_choice_taller_than_the_screen_scrolls() -> void:
	var h := _hud(Vector2i(700, 320))
	h.choose("A long talk", "Many words. ".repeat(120), [["Yes", ""], ["No", ""]])
	await wait_process_frames(4)
	assert_true(Rect2(0, 0, 700, 320).encloses(h.modal.get_rect()))
	assert_gt(h._modal_words.size.y, h._modal_scroll.size.y)
	h.choice_made.emit(0)

func test_a_waiting_choice_survives_a_save() -> void:
	var b := War.create("mac", "car", "s", 1.0, 99)
	b.take_events()
	b.start()
	b.take_events()
	(b.scenario as War).state.pending = "grain"
	var v := _view(Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))))
	v.resume()
	await wait_process_frames(6)
	assert_not_null(v.hud.modal, "the grain ships are still in the harbour")
	if v.hud.modal == null: return
	_buttons(v.hud.modal)[0].pressed.emit()
	await wait_until(func() -> bool: return not v.busy, 5)
	assert_false(v.busy)
	assert_true((v.b.scenario as War).pending_event().is_empty())

## the rules have already killed the company when its last volley is shown. Pressing Danger then used to take its men
## off the field in the middle of the volley, and the turn never came back
func test_buttons_during_a_killing_volley() -> void:
	var b := T.beach()
	var v := _view(b, true)
	v.spd = 2.0
	var a: Unit = b.side_units("B")[0]
	var d: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)[0]
	var done := [false]
	var evs := [{"e": "clash", "a": a.id, "d": d.id, "ranged": true}, {"e": "strike", "a": a.id, "d": d.id, "ranged": true, "crit": false, "flank": 0, "dmg": 30, "hp": 0}, {"e": "die", "id": d.id}]
	d.hp = 0
	b.occ.erase(b.hex_of(d).i)
	var run := func() -> void:
		await v.play(evs)
		done[0] = true
	run.call()
	# once the volley is on its way
	await wait_until(func() -> bool: return v._step == 2, 5)
	await wait_seconds(0.03)
	assert_eq(v._step_done, 1, "the arrows are in the air")
	v.hud.threat_btn.button_pressed = not v.hud.threat_btn.button_pressed
	await wait_until(func() -> bool: return done[0], 8)
	assert_true(done[0], "the show ends")
	assert_eq(v._step_done, v._step)
	assert_false(v.nodes.has(d.id))
	assert_engine_error_count(0)

func test_a_broken_step_is_passed_over() -> void:
	var v := _view(T.beach(), true)
	var done := [false]
	var never := Signal(self, "never")
	var run := func() -> void:
		await v._show_step(func() -> void: await never)
		done[0] = true
	run.call()
	await wait_process_frames(2)
	assert_false(done[0])
	v._watch_step(BattleView.STEP_MOST + 1.0)
	assert_true(done[0])

signal never
