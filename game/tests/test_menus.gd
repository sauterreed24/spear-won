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
