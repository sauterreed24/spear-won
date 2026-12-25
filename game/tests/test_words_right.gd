extends GutTest
## Lines about one man read as if they were, the defeat sheet says what went wrong, and the panels at 1366x768 don't cut
## words in two, lose their feet or throw points away on one click.

func _battle(key := "beach") -> Battle:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _general(b: Battle) -> Unit: return Plan.general(b)
func _foes(b: Battle) -> Array[Unit]: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")

func test_the_chronicle_about_one_man() -> void:
	var b := _battle("halycus")
	var g := _general(b).name
	var foe := _foes(b)[0].name
	for x: Array in [
		["The enemy %s struck the Pikes for [b]9[/b]." % g, "%s struck the Pikes for [b]9[/b]." % g],
		["Alexander were patched up. +40 strength.", "Alexander was patched up. +40 strength."],
		["Menon struck the enemy %s for [b]9[/b]. They struck back for [b]4[/b]." % g, "Menon struck %s for [b]9[/b]. He struck back for [b]4[/b]." % g],
		["The enemy %s struck Menon for [b]9[/b], and they were [b]destroyed[/b]." % foe, "The enemy %s struck Menon for [b]9[/b], and he was [b]killed[/b]." % foe],
		["Menon struck the enemy %s for [b]9[/b]. They struck back for [b]4[/b]." % foe, "Menon struck the enemy %s for [b]9[/b]. They struck back for [b]4[/b]." % foe],
		["The enemy %s's Guard were waiting." % g, "The enemy %s's Guard were waiting." % g]]:
		assert_eq(Tale.plain(b, x[0]), x[1])

func test_what_went_wrong_when_menon_falls() -> void:
	var b := _battle("halycus")
	var h := b.hero_of("A")
	assert_eq(Tale.why(b), "", "nobody has fallen")
	var foes := _foes(b).slice(0, 2)
	h.hp = 60
	b.turn_side = "B"
	for f: Unit in foes: b.log_chron("%s struck %s for [b]%d[/b]." % [b.chron_name(f), h.name, 30], "bad")
	b.plan.kind = "refuse"; b.plan.stage = "sprung"; b.plan.called = "right"
	b.apply_damage(h, 999, foes[1])
	b.check_end()
	assert_true(b.over and not b.won)
	var t := Tale.why(b)
	assert_string_contains(t, "Two companies got to Menon on turn %d, and the last blow came from the %s." % [b.turn, foes[1].name])
	assert_string_contains(t, "%s had just sprung One heavy end, and you had read it." % _general(b).name)
	assert_eq(Tale.why(Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))), t, "and the same from a save")

func test_a_real_blow_is_found_in_the_chronicle() -> void:
	var b := _battle()
	var h := b.hero_of("A")
	var f := _foes(b).filter(func(u: Unit) -> bool: return u.rng.y <= 1)[0] as Unit
	b.place_unit(f, b.map.neighbors(b.hex_of(h)).filter(func(c: Cell) -> bool: return not b.unit_at(c) and c.cost() < 99)[0])
	h.hp = 1; h.wall = false
	b.turn_side = "B"
	b.attack(f, h)
	b.check_end()
	assert_string_contains(Tale.why(b), "Menon fell on turn %d, struck by the %s." % [b.turn, f.name])

func test_the_king_carried_off_is_on_the_sheet_too() -> void:
	var b := _battle("halycus")
	var k := King.unit(b)
	if k == null: pass_test("no king in this one"); return
	var f := _foes(b)[0]
	b.turn_side = "B"
	b.apply_damage(k, 9999, f)
	b.log_chron("%s struck %s for [b]50[/b]." % [b.chron_name(f), k.name], "bad")
	b._finish(false, "The army broke and ran.")
	assert_string_contains(Tale.why(b), "%s went down on turn %d, struck by the %s." % [k.name, b.turn, f.name])

func test_the_forecast_says_what_the_blow_does_beyond_the_two_of_them() -> void:
	assert_eq(Hud.beyond({}), [] as Array[String], "rules that don't say leave it out")
	assert_eq(Hud.beyond({"heart": 0.0, "breaks": false, "leaves_spear": false}), [] as Array[String])
	assert_string_contains(Hud.beyond({"heart": 4.4})[0], "[b]4[/b] off their army")
	assert_string_contains(Hud.beyond({"heart": 2.6})[0], "[b]3[/b]")
	assert_eq(Hud.beyond({"heart": 2.4}), [] as Array[String], "nearly every blow takes one or two, so it isn't worth a line")
	assert_eq(Hud.beyond({"heart": 0.3}), [] as Array[String])
	assert_string_contains(Hud.beyond({"heart": 9, "breaks": true})[0], "This breaks them.")
	assert_string_contains(Hud.beyond({"heart": 9, "may": 0.3})[0], "may break their army (30%)")
	assert_string_contains(Hud.beyond({"leaves_spear": true})[0], "This leaves the spear. They could take it.")

func test_no_name_on_an_order_is_cut_in_two() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	var list := []
	for n in ["Hold", "Open lanes", "Shout", "Brace", "Shield wall", "Face", "Surgeon (2)", "Relieve Campanian Swords", "Relieve Pezhetairoi", "Relieve Hypaspists", "Relieve Pezhetairoi"]:
		list.append([n, func(): pass, true, "", "hold"])
	hud.set_actions(list)
	# R21: names used to go onto short buttons in two rows when they didn't fit. Now there is one row at any width
	for room in [1400.0, 1100.0, 900.0, 760.0, 560.0]:
		hud._fit_actions(room)
		var wide := 0.0
		for b: Button in hud.actions.get_children():
			var f := b.get_theme_font("font")
			var px := b.get_theme_font_size("font_size")
			for w: String in b.text.split(" "):
				assert_lte(f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + b.get_theme_stylebox("normal").get_minimum_size().x, b.custom_minimum_size.x + 0.5, "%s in %s at %d" % [w, b.text, int(room)])
			wide += b.custom_minimum_size.x + 6.0
		assert_lte(wide - 6.0, room, "in one row at %d" % int(room))
	var last: Button = hud.actions.get_children().back()
	assert_eq(last.text, "", "at the narrowest it is a picture alone")
	last.mouse_entered.emit()
	assert_true(hud.hov.visible and "Relieve Pezhetairoi" in hud.hov_l.text, "and its name comes up over it")
	last.mouse_exited.emit()
	assert_false(hud.hov.visible)

func test_an_order_that_is_only_a_picture_still_says_what_it_costs() -> void:
	for x: Array in [["Take ship · 200", "200"], ["Found a city · 2,800", "2,800"], ["Envoys to Kale Akte · 600", "600"], ["Surgeon (2)", "2"], ["Charge · 7 left", "7"], ["Charge · none left", "none"], ["Hold", ""], ["Relieve Hypaspists", ""]]:
		assert_eq(Hud.cost_of(x[0]), x[1], x[0])
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.set_actions(["Hold", "Face", "Surgeon (2)", "Wine and bread (2)", "Take ship · 200", "Found a city · 2,800"].map(func(n: String) -> Array: return [n, func(): pass, true, "Why.", "hold"]))
	hud._fit_actions(390.0)
	assert_eq(hud.actions.get_children().map(func(b: Button) -> String: return b.text), ["", "", "2", "2", "200", "2,800"])
	hud._fit_actions(900.0)
	assert_eq((hud.actions.get_child(5) as Button).text, "Found a city · 2,800", "and with room again the names are back")
	assert_true("Why." in (hud.actions.get_child(5) as Button).tooltip_text)

func test_the_last_thing_asked_of_the_panels_is_what_they_do() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.clear_for_fight(true)
	await wait_seconds(0.4)
	assert_almost_eq(hud.card.modulate.a, 0.0, 0.01)
	hud.clear_for_fight(false)
	hud.clear_for_fight(true)
	await wait_seconds(0.4)
	assert_almost_eq(hud.card.modulate.a, 0.0, 0.01, "shown and hidden in one moment is hidden")
	hud.clear_for_fight(false)
	await wait_seconds(0.4)
	assert_almost_eq(hud.card.modulate.a, 1.0, 0.01)

func _buttons(n: Node) -> Array: return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion())
func _press(n: Node, t: String) -> bool:
	for b: Button in _buttons(n): if b.text == t: b.pressed.emit(); return true
	return false

func test_taking_the_points_back_asks_first() -> void:
	var kn := [["v1"]]
	var tree := SkillTree.new()
	tree.known = func() -> Array: return kn[0]
	tree.points = func() -> int: return 1
	tree.learn = func(_k: String) -> bool: return true
	tree.forget = func() -> void: kn[0] = []
	add_child_autofree(tree)
	assert_true(_press(tree._info, "Take back every point"))
	assert_eq(kn[0], ["v1"], "nothing has gone yet")
	assert_true(_press(tree._info, "Keep them"))
	assert_eq(kn[0], ["v1"])
	assert_true(_press(tree._info, "Take back every point"))
	assert_true(_press(tree._info, "Take them back"))
	assert_eq(kn[0], [])

func test_escape_closes_the_drills() -> void:
	var c := Campaign.create()
	var cs := CampScreen.new(c, "Eryx")
	add_child_autofree(cs)
	cs.show_drills(c.data.roster[0])
	assert_true(is_instance_valid(cs._drills))
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE; e.pressed = true
	cs._unhandled_key_input(e)
	assert_null(cs._drills)

func test_the_wreath_shows_the_whole_of_every_card() -> void:
	var c := Campaign.create()
	var m := MenScreen.new()
	add_child_autofree(m)
	var noms := []
	for i in 3: noms.append({"rec": c.data.roster[i], "gift": {}, "t": "They held the end of the line on their own from the second turn until everyone else had come up, and then went in again beside Menon."})
	for n: Dictionary in noms: n.gift = Company.nominees(_won())[0].gift
	m.wreath(noms, 0, "Menon")
	await wait_physics_frames(12)
	for x: Array in m._cards: assert_gte(x[0].size.y + 0.5, x[1].get_combined_minimum_size().y, "the card holds its words")
	var sc: ScrollContainer = m._box.get_parent()
	var room := m.get_viewport_rect().size.y - 24.0
	if m._panel.size.y < room - 1.0: assert_gte(sc.size.y + 0.5, m._box.get_combined_minimum_size().y, "nothing is cut off while there is room on the screen")
	m.picked.emit(0)

func _won() -> Battle:
	var b := _battle()
	for u in b.side_units("A"): u.feats.dealt = 10
	return b
