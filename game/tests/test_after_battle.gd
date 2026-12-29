extends GutTest
## A won story battle through the game's own screens: the wreath, the saves on the way, the victory page and
## the road to the next battle. And a single battle from its setup page to its result.

var _keep := {}

func before_each() -> void:
	for p in [Main.BATTLE_SAVE, Main.FIELD_SAVE, Campaign.SAVE_PATH]:
		_keep[p] = FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""

func after_each() -> void:
	for p: String in _keep:
		if _keep[p] == "": DirAccess.remove_absolute(p)
		else: FileAccess.open(p, FileAccess.WRITE).store_string(_keep[p])

func _find(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		var says: String = b.head if b is TitleScreen.Choice else b.text
		if says.begins_with(text) and b.is_visible_in_tree() and not b.is_queued_for_deletion(): return b
	return null

func _press(root: Node, text: String, frames := 400) -> bool:
	for i in frames:
		var b := _find(root, text)
		if b: b.pressed.emit(); return true
		await get_tree().process_frame
	return false

func _screen(root: Node, kind: Variant, frames := 400) -> Node:
	for i in frames:
		for n in root.find_children("*", "", true, false): if is_instance_of(n, kind) and not n.is_queued_for_deletion(): return n
		await get_tree().process_frame
	return null

func _main() -> Main:
	var m: Main = load("res://view/main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	return m

func test_the_victory_is_safe_until_the_campaign_has_it() -> void:
	var m := await _main()
	m._clear()
	m.camp = Campaign.create()
	m.camp.save()
	var b := Chapters.make("beach").build(m.camp, 1.0, 5)
	b.take_events()
	m.view = BattleView.new()
	m.add_child(m.view)
	m.view.setup(b, m.camp)
	m.view.hud.auto = true
	b.auto = true
	b.start()
	m.view._autosave()
	assert_true(FileAccess.file_exists(Main.BATTLE_SAVE))
	m._on_finished(true)
	var men: MenScreen = await _screen(m, MenScreen)
	assert_not_null(men, "the king has a wreath to give")
	if men == null: m.queue_free(); return
	assert_true(FileAccess.file_exists(Main.BATTLE_SAVE), "closing the game here doesn't lose the win")
	assert_eq(int(Campaign.load_from().data.ch), 0)
	men.picked.emit(0)
	await get_tree().process_frame
	assert_false(FileAccess.file_exists(Main.BATTLE_SAVE))
	var saved := Campaign.load_from()
	assert_eq(int(saved.data.ch), 1, "the campaign has the win before the thanks")
	assert_eq(saved.data.roster.filter(func(r: Dictionary) -> bool: return r.has("wr")).size(), 1)
	assert_true(await _press(m, "Good"))
	assert_true(await _press(m, "To camp"))
	assert_not_null(await _screen(m, RoadMap), "then the map")
	m.queue_free()
	await get_tree().process_frame

func test_a_single_battle_from_the_menu_to_the_result() -> void:
	var m := await _main()
	assert_true(await _press(m, "A single battle"))
	assert_true(await _press(m, "Large"))
	assert_true(await _press(m, "Your army"))
	assert_true(await _press(m, "To battle"))
	for i in 600:
		if m.view and not m.view.preview and m._curtain == null: break
		await get_tree().process_frame
	assert_eq(m.view.b.mode, "field")
	assert_eq(int(m.view.b.scenario.state.cfg.purse), 1350)
	m.view.hud.auto = true
	m.view.b.auto = true
	m.view.b.start()
	m.view._autosave()
	assert_true(FileAccess.file_exists(Main.FIELD_SAVE))
	m._on_field_finished(false)
	assert_true(await _press(m, "Another battle"))
	assert_not_null(await _screen(m, FieldSetup))
	assert_false(FileAccess.file_exists(Main.FIELD_SAVE))
	m.queue_free()
	await get_tree().process_frame

## a field with a battle on it that is about to be over
func _on_the_field(m: Main) -> BattleView:
	m._clear()
	m.camp = Campaign.create()
	m.camp.save()
	m.after = {}
	var b := Chapters.make("beach").build(m.camp, 1.0, 5)
	b.take_events()
	m.view = BattleView.new()
	m.add_child(m.view)
	m.view.setup(b, m.camp)
	m.view.finished.connect(m._on_finished)
	return m.view

func test_a_battle_that_was_left_has_no_ending() -> void:
	var m := await _main()
	var old := _on_the_field(m)
	m._clear()
	old.finished.emit(false)
	assert_eq(m.after, {}, "how it ended isn't written into the next one")
	assert_false(FileAccess.file_exists(Main.BATTLE_SAVE))
	# started over: the old field is still up for a moment while the curtain comes down
	old = _on_the_field(m)
	m._start(m.camp)
	assert_eq(m.view, old)
	old.finished.emit(false)
	assert_eq(m.after, {})
	m.queue_free()
	await get_tree().process_frame

func test_a_battle_doesnt_end_underneath_the_menu() -> void:
	var m := await _main()
	var v := _on_the_field(m)
	v.finished.disconnect(m._on_finished)
	var ended := [0]
	v.finished.connect(func(_w: bool) -> void: ended[0] += 1)
	v.spd = 20.0
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	v.play([{"e": "end", "win": false}])
	var till := Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < till: await get_tree().process_frame
	assert_eq(ended[0], 0, "it waits for the menu to close")
	get_tree().paused = false
	till = Time.get_ticks_msec() + 3000
	while ended[0] == 0 and Time.get_ticks_msec() < till: await get_tree().process_frame
	assert_eq(ended[0], 1)
	m.queue_free()
	await get_tree().process_frame
