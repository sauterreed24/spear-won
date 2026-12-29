extends GutTest
## Rome on the battle screen (PieceF, HaltCard), and the Pillars after it: the card, the plates over the ford and the gate, asking
## before he stops the battle, the men coming out of the gates, and a name being shouted.

func before_each() -> void: FieldPrompts.enabled = false
func after_each() -> void: await wait_process_frames(2)

func _camp() -> Campaign:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 10
	return c

func _battle() -> Battle:
	var b := Chapters.make("rome").build(_camp(), 1.0, 7)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _show(b: Battle) -> BattleView:
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.spd = 400.0
	v.hud.auto = true
	v.resume()
	await wait_until(func() -> bool: return not v.busy, 20.0)
	await wait_process_frames(3)
	return v

func test_the_card_says_what_there_is_and_the_button_waits() -> void:
	var v := await _show(_battle())
	assert_true(v.halt.card.visible)
	assert_true(v.halt.card.go.disabled)
	assert_string_contains(HaltCard.words(v.b), "from turn %d" % Halt.FROM)
	assert_true(v.halt.pins.visible)
	v.halt.pins.queue_redraw()
	await wait_process_frames(2)
	for r: Rect2 in v.halt.pins.boxes: assert_false(r.intersects(v.halt.card.get_global_rect()))
	assert_string_contains(v.hud.army.words(), "can't be broken")
	v.b.turn = Halt.FROM
	Halt.of(v.b).ford.n = 3; Halt.of(v.b).gate.n = 2
	v._refresh()
	assert_false(v.halt.card.go.disabled)
	assert_string_contains(v.halt.card._line.get_parsed_text(), "Stop now with")

func test_calling_them_off_ends_it() -> void:
	var b := _battle()
	b.turn = Halt.FROM
	Halt.of(b).ford.n = 3; Halt.of(b).gate.n = 2
	var v := await _show(b)
	watch_signals(v)
	v.halt.call_off()
	await wait_for_signal(v.finished, 30.0)
	assert_signal_emitted_with_parameters(v, "finished", [true])
	assert_false(v.halt.card.visible)

func test_more_of_them_come_out() -> void:
	var b := _battle()
	b.turn = 3
	for u in b.side_units("B"): b.remove_unit(u)
	var v := await _show(b)
	Halt.levy(b)
	await v.play(b.take_events())
	for u in b.side_units("B"): assert_true(v.nodes.has(u.id), u.name)
	var boy := b.side_units("B")[0]
	boy.name = Halt.BOYS
	assert_string_contains(v.halt.over(boy), "won't run")

func test_other_battles_have_none_of_it() -> void:
	var b := Chapters.make("halycus").build(Campaign.create(), 1.0, 7)
	b.auto = true
	b.start()
	b.take_events()
	var v := await _show(b)
	assert_null(v.halt.card)

func test_a_name_at_the_pillars() -> void:
	for dead in [false, true]:
		var c := _camp()
		c.data.ch = Campaign.CHAPTERS.size()
		if dead: King.of(c).alive = false
		var film := PillarsScene.new(c)
		film.size = Vector2(1366, 768)
		add_child_autofree(film)
		film.play()
		await wait_until(func() -> bool: return film.shots[0].ready_, 10.0)
		assert_eq(film.page.options.size(), 3)
		assert_eq(film.page.options[2].k, Pillars.NOBODY)
		film.shots[0].at(3.0)
		assert_eq(film.shots[0].king.is_empty(), dead)
