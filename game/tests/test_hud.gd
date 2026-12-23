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

func test_the_library_opens_every_entry_and_every_link_leads_somewhere() -> void:
	var d := LibraryScreen.data()
	assert_gt(d.entries.size(), 50, "the Library has its shelves")
	var ids := {}
	for e in d.entries: ids[e.id] = true
	var cats := {}
	for c in d.cats: cats[c.k] = true
	for e in d.entries:
		assert_true(cats.has(e.cat), "%s sits on a shelf" % e.id)
		assert_gt(str(e.b).length(), 80, "%s has a body" % e.id)
		for r in e.rel: assert_true(ids.has(r), "%s links to %s, which exists" % [e.id, r])
	var lib := LibraryScreen.new("carthage")
	add_child_autofree(lib)
	await wait_physics_frames(2)
	for e in d.entries: lib._open(e.id)
	assert_eq(lib.current, d.entries[d.entries.size() - 1].id)
	lib.query = "elephant"
	lib._fill_list()
	assert_lt(lib._buttons.size(), d.entries.size(), "search narrows the list")
	assert_gt(lib._buttons.size(), 0, "search finds the elephants")

## the Library says what the game does
func test_the_library_has_the_plans_and_their_numbers_right() -> void:
	var p: String = LibraryScreen.entry("planread").pl
	for n in [Plan.PRICE_READ, Plan.PRICE, Plan.SHOCK, Plan.SHOCK_READ]: assert_true(str(n) in p, str(n))
	var shelf: Array = LibraryScreen.data().entries.filter(func(e: Dictionary) -> bool: return e.cat == "plans")
	for k: String in Plan.NAMES:
		assert_true(shelf.any(func(e: Dictionary) -> bool: return e.t.to_lower() == Plan.NAMES[k].to_lower()), k)

func test_the_duel_is_on_the_screen_from_its_first_moment() -> void:
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	var hud := Hud.new()
	layer.add_child(hud)
	await get_tree().process_frame
	hud.duel_show("Menon  80          Bostar  70", "Round 1", "He shifts his weight back.", "He has struck first in most of his fights, and he guards when he is tired or when the sun is in his eyes.", "Read him", true)
	var vs := hud.get_viewport_rect()
	for i in 4:
		await get_tree().process_frame
		if i > 0: assert_true(vs.encloses(hud.duel.get_global_rect()), "frame %d: %s" % [i, hud.duel.get_global_rect()])
	hud.duel_pick.emit("strike")
