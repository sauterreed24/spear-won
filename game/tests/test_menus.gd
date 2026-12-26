extends GutTest
## The title, the camp and the town panel: every line does what it says, and the army on the field follows the camp.

func _title(has := {}, saved: Campaign = null) -> TitleScreen:
	var t := TitleScreen.new()
	t.has = has
	t.saved = saved
	add_child_autofree(t)
	return t

func _press(t: TitleScreen, head: String) -> void:
	for c: TitleScreen.Choice in t._list.get_children():
		if c.head == head: c.pressed.emit(); return
	fail_test("no line says " + head)

func test_title_leads_where_it_says() -> void:
	var t := _title()
	var got := []
	t.act.connect(func(what: String, arg: Variant) -> void: got.append([what, arg]))
	_press(t, "New campaign")
	assert_eq(t.page, "new")
	for x: Array in [["Recruit", 0.8], ["Veteran", 1.0], ["Companion", 1.25]]:
		_press(t, x[0])
		assert_eq(got.back(), ["new", x[1]])
	_press(t, "Back")
	_press(t, "War for Sicily")
	assert_eq(got.back()[0], "war_new", "with nothing saved it goes straight to a new war")
	_press(t, "A single battle")
	assert_eq(got.back()[0], "field_new")

func test_title_offers_saved_games_first() -> void:
	var c := Campaign.create()
	c.data.ch = 1
	var t := _title({"war": true, "field": true}, c)
	assert_eq((t._list.get_child(0) as TitleScreen.Choice).head, "Continue the campaign")
	var got := []
	t.act.connect(func(what: String, _a: Variant) -> void: got.append(what))
	_press(t, "Continue the campaign")
	_press(t, "War for Sicily"); _press(t, "Continue the war")
	t.show_page("main")
	_press(t, "A single battle"); _press(t, "Continue the battle")
	assert_eq(got, ["campaign", "war_go", "field_go"])
	t.show_page("new")
	assert_string_contains(t._words.text, "replaces")

func _build(c: Campaign) -> Battle:
	var b := Chapters.make("eryxA").build(c, 1.0, 1)
	b.take_events()
	return b

func test_army_on_the_field_follows_the_camp() -> void:
	var c := Campaign.create()
	c.data.ch = 1
	c.data.talents = 900
	c.data.flags = {"eryxPath": "eryxA"}
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(_build(c), c, true)
	v.title_view()
	var cs := CampScreen.new(c, "Eryx")
	cs.view = v
	cs.remake = func() -> Battle: return _build(c)
	add_child_autofree(cs)
	var ours := func() -> int: return v.b.side_units("A").filter(func(u: Unit) -> bool: return not u.ally).size()
	var n: int = ours.call()
	var r: Dictionary = c.data.roster[1]
	cs._pick_company(r.uid)
	var u: Unit = v.b.side_units("A").filter(func(x: Unit) -> bool: return x.rec is Dictionary and x.rec.get("uid", "") == r.uid)[0]
	assert_almost_eq(v.rig._goal_target, v.nodes[u.id].position, Vector3.ONE * 0.01, "the camera goes to the company picked")
	assert_true(c.toggle_dep(r))
	cs.refresh(); cs._settle()
	assert_eq(ours.call(), n - 1, "a resting company leaves the line")
	# a company for hire stands with the army only while you look at it, and costs nothing to look at
	var gold := int(c.data.talents)
	cs._go_tab("recruit")
	assert_not_null(v._guest)
	assert_eq(v.nodes.size(), v.b.units.filter(func(x: Unit) -> bool: return x.alive()).size())
	assert_eq(int(c.data.talents), gold)
	cs._go_tab("stores")
	assert_null(v._guest)
	assert_eq(ours.call(), n - 1)
	for t in ["hero", "army", "recruit"]: cs._go_tab(t)
	assert_eq(c.data.roster.filter(func(x: Dictionary) -> bool: return x.get("dep", true)).size(), c.deployed())
	cs._scout(true)
	assert_null(v._guest, "nobody for hire stands on the field while you look it over")
	cs._scout(false)

func test_town_rows_can_be_ordered_only_when_they_should() -> void:
	var b := War.create("mac", "car", "s", 1.0, 99)
	b.take_events()
	b.auto = true
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	var w := b.scenario as War
	var cap := w.cap_town("A")
	var rows := func() -> Array: return v.war_ui._body.get_children().filter(func(x: Node) -> bool: return x is UIKit.PickRow)
	w.state.gold.A = 0
	v.war_ui.open_town(cap)
	assert_eq(rows.call().filter(func(x: UIKit.PickRow) -> bool: return x.live).size(), 0, "an empty chest buys nothing")
	w.state.gold.A = 5000
	v.war_ui.refresh()
	var live: Array = rows.call().filter(func(x: UIKit.PickRow) -> bool: return x.live)
	assert_gt(live.size(), 3)
	var before := str(w.bld(cap))
	live[0].pressed.emit()
	await wait_frames(6)
	assert_ne(str(w.bld(cap)), before, "the first row was built")
	for p in ["raise", "agora"]:
		v.war_ui.tab = p; v.war_ui.refresh()
		assert_gt(rows.call().size(), 0)

# ------------------------------------------------------------------ the war's setup page

func _setup(size := Vector2i(1366, 768)) -> WarSetup:
	UIKit.init()
	var vp := SubViewport.new()
	vp.size = size
	add_child_autofree(vp)
	var ws := WarSetup.new()
	vp.add_child(ws)
	return ws

func _within(outer: Rect2, c: Control) -> bool: return outer.grow(1.0).encloses(c.get_global_rect())

func test_the_war_setup_fits_the_window_without_scrolling() -> void:
	# the second is what a browser leaves of a 1366 by 768 screen
	for size: Vector2i in [Vector2i(1366, 768), Vector2i(1366, 640), Vector2i(1536, 730), Vector2i(1600, 900), Vector2i(1920, 1031)]:
		var ws := _setup(size)
		for p: String in War.POWERS:
			ws.play_as(p)
			await wait_process_frames(3)
			assert_lte(ws._body.get_combined_minimum_size().y, ws._scroll.size.y, "%s as %s" % [size, p])
			assert_lte(ws._body.get_combined_minimum_size().x, ws._scroll.size.x, "%s as %s" % [size, p])
			var page := Rect2(Vector2.ZERO, size)
			assert_true(_within(page, ws._panel), str(size))
			assert_eq(ws.cards.size(), 7, "four to lead and three to fight")
			for k: String in ws.cards:
				var card: Button = ws.cards[k]
				assert_true(_within(ws._panel.get_global_rect(), card), "%s on the page at %s" % [k, size])
				for c in card.find_children("*", "Label", true, false): assert_true(_within(card.get_global_rect(), c), "%s: '%s' is inside its card at %s" % [k, (c as Label).text, size])

func test_the_war_setup_says_who_is_who() -> void:
	var ws := _setup()
	var said := func(k: String, t: String) -> bool: return ws.cards[k].find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == t)
	(ws.cards["mine car"] as Button).pressed.emit()
	assert_eq([ws.pfac, ws.foe], ["car", "mac"], "take the side you were to fight and you change places")
	assert_true(said.call("mine car", "You") and said.call("his mac", "Your enemy"))
	assert_false(said.call("mine mac", "You") or said.call("his rom", "Your enemy"))
	(ws.cards["his syr"] as Button).pressed.emit()
	assert_eq([ws.pfac, ws.foe], ["car", "syr"])
	assert_false(ws.cards.has("his car"), "nobody fights himself")
	var got := []
	ws.begin.connect(func(c: Dictionary) -> void: got.append(c))
	for b in ws.find_children("*", "Button", true, false): if (b as Button).text in ["Large", "Begin the war"] and not b.is_queued_for_deletion(): (b as Button).pressed.emit()
	ws.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Begin the war" and not b.is_queued_for_deletion())[0].pressed.emit()
	assert_eq(got.back(), {"pfac": "car", "foe": "syr", "size": "l", "diff": 1.0})

func test_the_rest_about_a_power_comes_up_under_the_pointer() -> void:
	var ws := _setup()
	assert_false(ws._more.visible)
	ws.cards["his car"].mouse_entered.emit()
	await wait_seconds(0.5)
	assert_true(ws._more.visible)
	for x: String in War.FAC.car.plus + War.FAC.car.minus: assert_true(x in ws._more_l.text, x)
	assert_true(_within(Rect2(0, 0, 1366, 768), ws._more))
	ws.cards["his car"].mouse_exited.emit()
	assert_false(ws._more.visible)

func test_every_gift_has_a_picture_of_its_own() -> void:
	var seen := {}
	for t: Array in War.PLACES:
		var id := Icons.of_town(t[0])
		assert_true(Icons.has(id), id)
		seen[Icons._d.get(id)] = 1
	for k: String in Landing.SHORES:
		var id := Icons.of_shore(k)
		assert_true(Icons.has(id), id)
		seen[Icons._d.get(id)] = 1
	assert_eq(seen.size(), 40, "28 towns and 12 shores, no two alike")
	assert_gt(Icons.tex("gift_himera", 48).get_image().get_used_rect().get_area(), 400, "and it draws")
