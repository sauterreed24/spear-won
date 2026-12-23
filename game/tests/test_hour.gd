extends GutTest
## The hour, the king's death scene: owed only by a battle won in which he died, shown once, still owed after a save in
## between, and as easy to skip as the opening.

func _film(won := true) -> VaseHour:
	var f := VaseHour.new("Nikias", won, 3)
	f.size = Vector2(1366, 768)
	add_child_autofree(f)
	return f

## a battle on the beach, won, and written into the campaign
func _won(king: Dictionary) -> Campaign:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	b.king.merge(king, true)
	c.win_battle(b, {})
	return c

func test_only_a_won_battle_he_died_in_owes_it() -> void:
	assert_false(King.hour_due(Campaign.create()))
	assert_false(King.hour_due(null))
	assert_false(King.hour_due(_won({})), "he came through it")
	assert_false(King.hour_due(_won({"used": true})))
	assert_false(King.hour_due(_won({"out": true})), "carried off, and alive")
	assert_true(King.hour_due(_won({"dead": true, "how": "cut down"})))
	assert_true(King.hour_due(_won({"dead": true, "used": true, "how": "eighth"})))

func test_a_lost_battle_he_died_in_never_happened() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	King.fell(b, null)
	assert_true(b.king.dead)
	assert_false(King.hour_due(c), "nothing is written down until the battle is won")
	assert_true(King.lives(c))

func test_a_save_in_between_still_owes_it_and_once_seen_it_is_over() -> void:
	var c := Campaign.from_json(_won({"dead": true, "how": "cut down"}).to_json())
	assert_true(King.hour_due(c))
	King.hour_seen(c)
	c = Campaign.from_json(c.to_json())
	assert_false(King.hour_due(c))
	assert_false(King.lives(c))
	# the battles after it owe nothing
	var b := Chapters.make("eryxA").build(c, 1.0, 7)
	c.win_battle(b, {})
	assert_false(King.hour_due(c))

func test_a_campaign_saved_before_there_was_an_hour_owes_none() -> void:
	var c := Campaign.create()
	c.data.king = {"charges": 0, "alive": false, "spent": [], "fell": "beach"}
	assert_false(King.hour_due(Campaign.from_json(c.to_json())))

func test_its_length_its_order_and_time_to_read_it() -> void:
	var f := _film()
	assert_between(f.last(), 35.0, 60.0)
	var end := -1.0
	for s: Array in f.plan: assert_gt(float(s[0]), end); end = s[0]
	assert_lt(end, f.last())
	var said := Story.the_hour("Nikias", true)
	assert_eq(f.words.size(), said.size())
	end = -1.0
	for i in said.size():
		var w: Array = f.words[i]
		assert_eq(w[2], said[i].t, "Story's own words")
		assert_gt(float(w[0]), end); end = w[1]
		assert_gte(end - float(w[0]), str(w[2]).split(" ").size() / 4.0, str(w[2]))
	assert_lt(end, f.last())
	assert_eq(f.words[4][3], "Nikias")

func test_his_eyes_are_shut_before_the_hour_is_called_and_stay_shut() -> void:
	var f := _film()
	f.seek(26.0 + VaseHour.Fare.CUT)
	var fare: VaseHour.Fare = f.shots[2]
	assert_almost_eq(float(fare.f.o), VaseHour.HALF, 0.01)
	for t: float in [f.words[3][0] + 0.5, 37.0, 39.9]:
		f.seek(t)
		assert_almost_eq(float(fare.f.o), 0.0, 0.01, "at %.1f" % t)

func test_every_moment_can_be_shown_in_any_order() -> void:
	var f := _film()
	for t: float in [57.9, 0.0, 30.0, 12.0, 26.0, 44.0, 24.0, 5.0, 36.0, 53.0, 8.0]:
		f.seek(t)
		assert_true(f.shots[f._now].visible)
	assert_false(f._wait.visible)

func test_it_ends_by_itself_and_the_same_keys_skip_it() -> void:
	var f := _film()
	for v in f.shots: v.make()
	f.playing = true
	watch_signals(f)
	f.t = f.last() - 0.03
	f._process(0.05)
	assert_signal_emitted_with_parameters(f, "finished", [false])
	for key in [KEY_ESCAPE, KEY_SPACE]:
		var g := _film()
		watch_signals(g)
		var k := InputEventKey.new()
		k.keycode = key; k.pressed = true
		g._unhandled_key_input(k)
		assert_signal_emitted_with_parameters(g, "finished", [true])

func test_every_sound_of_both_films_is_there() -> void:
	for s: Array in Opening.SOUNDS + VaseHour.HEARD:
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % s[1]), str(s[1]))
	for i in 3: assert_true(ResourceLoader.exists("res://assets/audio/sfx/op_feet%d.ogg" % (i + 1)))

func test_skipping_silences_what_is_playing() -> void:
	var was := Audio.sfx_on
	Audio.sfx_on = true
	for f: Opening in [_film(), Opening.new()]:
		if not f.is_inside_tree(): add_child_autofree(f)
		for q: Array in f.sounds: f._fetch(q[1])
		f.playing = true
		f._sound(0.0, 5.0)
		assert_gt(f.heard().size(), 0)
		f._pressed_skip()
		f.leave(0.2)
		await wait_seconds(0.5)
		assert_false(is_instance_valid(f), "gone, and its players with it")
	Audio.sfx_on = was

func _hour_in(m: Main) -> VaseHour:
	for l in m.get_children(): for c in l.get_children(): if c is VaseHour and not c.over(): return c
	return null

func test_the_game_shows_it_once_on_the_way_to_camp() -> void:
	var had := FileAccess.get_file_as_string(Campaign.SAVE_PATH) if FileAccess.file_exists(Campaign.SAVE_PATH) else ""
	var m: Main = load("res://view/main.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	m.camp = _won({"dead": true, "how": "cut down"})
	m.camp.save()
	# the game is closed here and the campaign carried on another day
	m.camp = Campaign.load_from()
	m._open_camp()
	await wait_process_frames(3)
	var f := _hour_in(m)
	assert_not_null(f)
	assert_null(m.view, "the camp waits")
	assert_true(King.hour_due(Campaign.load_from()), "still owed while it runs")
	f._pressed_skip()
	await wait_process_frames(2)
	assert_false(King.hour_due(Campaign.load_from()), "and saved as seen")
	await m._the_hour()
	assert_null(_hour_in(m), "asked again, it isn't shown again")
	if had != "": FileAccess.open(Campaign.SAVE_PATH, FileAccess.WRITE).store_string(had)
	else: DirAccess.remove_absolute(Campaign.SAVE_PATH)
	await wait_until(func() -> bool: return m.ui != null, 20)
	assert_not_null(m.ui, "and the road to the next battle comes after it")
