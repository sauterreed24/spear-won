extends GutTest
## War on the battle screen: the bar of will at the top, the bar over each fight, an army breaking and running, the wagons
## it leaves, the cards and the free turn, and the broken companies until they are in order again.

const G := preload("res://tests/field_ground.gd")

func before_all() -> void: get_tree().root.content_scale_size = Vector2i(1366, 768)
func after_all() -> void: get_tree().root.content_scale_size = Vector2i.ZERO
func after_each() -> void: BreakShow.whole = false

func _view(b: Battle, quiet := false) -> BattleView:
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.hud.auto = quiet
	v.spd = 60.0
	return v

## five and a general a side, a hex apart, and the field between them open
func _field(foe := "car") -> Battle:
	var b := G.war(foe)
	b.scenario.state.landing = {}
	G.lines(b, 5, 5)
	G.put(b, "A", 0, 3, "hero", {"hero": true, "name": "Menon"})
	G.put(b, "B", 0, -2, "hoplite", {"boss": War.FAC[foe].boss})
	G.far(b, "A")
	b.cp = 5
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2])
	b.newly = {}
	b.events.clear()
	return b

func _break(b: Battle, side := "B") -> Array:
	G.fields(b)[-1][side].ledger = 200.0
	b.check_end()
	return b.take_events()

func _bare(n: UnitNode) -> int: return n.men.filter(func(m: Dictionary) -> bool: return m.alive and str(m.kit).ends_with(Crowd.EMPTY)).size()
func _live(n: UnitNode) -> int: return n.men.filter(func(m: Dictionary) -> bool: return m.alive).size()

# ------------------------------------------------------------------ the will

func test_the_will_of_the_two_powers_is_at_the_top() -> void:
	var b := _field()
	b.scenario.state.will = {"A": 80, "B": 64}
	var v := _view(b)
	await wait_process_frames(3)
	var bar := v.hud.army
	assert_true(bar.visible)
	assert_true(bar.war)
	assert_eq(bar._val, [80.0, 64.0])
	Will.add(b.scenario, "B", Will.LOST, "lost")
	Will.add(b.scenario, "B", Will.DEAD, "dead")
	Will.add(b.scenario, "B", Will.DEAD, "dead")
	assert_eq(bar._val[1], 64.0, "not before it's shown")
	await v.play(b.take_events())
	assert_eq(bar._val[1], 64.0 + Will.LOST + 2 * Will.DEAD)
	var t := bar._get_tooltip(Vector2(20, 5))
	assert_string_contains(t, "Town lost, turn %d: -5" % b.turn)
	assert_string_contains(t, "Company lost, turn %d: %d" % [b.turn, 2 * Will.DEAD], "the same thing twice in a turn is one line")
	assert_string_contains(t, str(64 + Will.LOST + 2 * Will.DEAD))
	assert_eq(bar._told, b.scenario.state.will_log, "the screen and the rules have the same story")
	bar.sync(b)
	assert_eq(bar._told, b.scenario.state.will_log)

func test_the_reasons_come_back_with_the_save_and_are_few() -> void:
	var b := _field()
	for i in 12:
		b.turn = i + 1
		Will.add(b.scenario, "A", -1, "dead")
	assert_eq(b.scenario.state.will_log.size(), Will.TOLD)
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(b2.scenario.state.will_log, b.scenario.state.will_log)
	assert_eq(ArmyBar.will_words(88, 100, "Carthage", b2.scenario.state.will_log).count("Company lost"), ArmyBar.LATELY)
	b.scenario.state.erase("will_log")
	var old := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(old.scenario.state.will_log, [], "a war saved before there was one")

func test_no_bar_covers_another_at_the_top() -> void:
	var v := _view(_field())
	for vs: Vector2i in [Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1024, 768)]:
		get_tree().root.content_scale_size = vs
		await wait_process_frames(6)
		var r := v.hud.army.get_global_rect()
		for c: Control in [v.hud.top, v.hud.tools, v.war_ui.bar]: assert_false(r.intersects(c.get_global_rect()), "%s at %s" % [c.name, vs])
	get_tree().root.content_scale_size = Vector2i(1366, 768)

# ------------------------------------------------------------------ the bar over a fight

func test_a_field_has_its_bar_and_its_numbers() -> void:
	var b := _field()
	var v := _view(b)
	await wait_process_frames(3)
	assert_eq(v.fields.bars.size(), 1)
	var f: Dictionary = G.fields(b)[0]
	var x: FieldBars.Bar = v.fields.bars[int(f.id)]
	assert_eq(x.ids[0].size(), 6)
	assert_eq(x.ids[1].size(), 6)
	x.mouse_entered.emit()
	assert_eq(v.field.marks.get_children().filter(func(m: Node) -> bool: return m.get_meta("layer") == FieldBars.LAYER).size(), 12)
	assert_string_contains(v.hud.hov_l.text, "of 100, 5 of 5 companies in order")
	x.mouse_exited.emit()
	assert_false(v.hud.hov.visible)
	v.fields.play({"e": "field", "id": f.id, "what": "bar", "A": 90, "B": 40, "was": [100, 100]})
	assert_eq(x.val, [90.0, 40.0])
	v.fields.play({"e": "field", "id": f.id, "what": "close", "how": "quiet"})
	assert_true(x.going)

func test_the_story_has_none_of_it() -> void:
	var c := Campaign.create()
	c.data.ch = 1
	var b := Chapters.make("halycus").build(c, 1.0, 7)
	b.start(); b.take_events()
	var v := _view(b)
	await wait_process_frames(2)
	assert_null(v.fields)
	assert_false(v.hud.army.war)

func test_a_blow_is_hatched_on_the_field_and_on_their_will_only_if_it_breaks_them() -> void:
	var b := _field()
	var v := _view(b)
	await wait_process_frames(3)
	var x: FieldBars.Bar = v.fields.bars.values()[0]
	v.plan = {"t": b.side_units("B")[2]}
	v.hud.army.threaten(12.0)
	assert_eq(x.threat, 12.0)
	assert_eq(v.hud.army._threat, 0.0)
	v.hud.army.threaten(100.0)
	assert_eq(v.hud.army._threat, float(-Will.BROKEN))
	v.hud.army.threaten(0.0)
	assert_eq(x.threat, 0.0)
	assert_eq(v.hud.army._threat, 0.0)
	v.plan = {}

# ------------------------------------------------------------------ the break

func test_only_those_who_broke_are_in_the_scene() -> void:
	var evs := [{"e": "break", "field": 1, "general": 5, "rings": [[6], [7]]}, {"e": "chron"}, {"e": "rally", "id": 2}, {"e": "move", "id": 6}, {"e": "move", "id": 5}, {"e": "move", "id": 40}, {"e": "move", "id": 7}]
	assert_eq(BreakShow.reach(evs, 1), 5, "the next man's march is his own turn")
	var one := BreakShow.one_run([{"e": "move", "id": 6, "path": [[1, 1], [1, 2]], "facing": 0}, {"e": "move", "id": 6, "path": [[1, 2], [1, 3]], "facing": 4}])
	assert_eq(one.size(), 1)
	assert_eq(one[0].path, [[1, 1], [1, 2], [1, 3]])
	assert_eq(one[0].facing, 4)

func test_the_whole_scene_in_a_war_and_the_music_after() -> void:
	for side: String in ["B", "A"]:
		var b := _field()
		var v := _view(b)
		await wait_process_frames(2)
		Audio.music("orders")
		var evs := _break(b, side)
		BreakShow.whole = true
		Engine.time_scale = 6.0
		v.play(evs)
		await wait_process_frames(3)
		assert_not_null(v.get_node_or_null("BreakShow"))
		await wait_until(func() -> bool: return v._playing == 0, 20)
		Engine.time_scale = 1.0
		assert_eq(v._playing, 0)
		assert_eq(str(Audio.get("_want")), "orders")
		assert_eq(v.war_ui.modulate.a, 1.0)
		for u in b.side_units(side):
			if not Fields.is_broken(b, u): continue
			assert_lt(v.nodes[u.id].position.distance_to(v.field.cell_pos(b.hex_of(u))), 0.1, u.name)
			if not u.hero and u.boss == "": assert_eq(_bare(v.nodes[u.id]), _live(v.nodes[u.id]), "every shield is down")
		assert_eq(v.fields.wagons.size(), 1, "and the wagons are still there")
		assert_eq(v.fields.wagons.values()[0].whose, side)
		BreakShow.whole = false
		v.queue_free()
		await wait_process_frames(2)

func test_those_who_rally_have_shields_again() -> void:
	var b := _field()
	var v := _view(b)
	await wait_process_frames(2)
	var u := b.side_units("B")[1]
	var n: UnitNode = v.nodes[u.id]
	var was := n.men.map(func(m: Dictionary) -> Array: return [m.kit, m.role])
	await v.play(_break(b))
	assert_eq(_bare(n), _live(n))
	assert_string_contains(FieldBars.about(b, u), "In order again in 3 turns")
	assert_true("broken3" in v._status(u, false))
	b.scenario.state.broken.erase(u.id)
	u.routed = false
	b.emit("rally", {"id": u.id})
	await v.play(b.take_events())
	assert_eq(_bare(n), 0)
	assert_eq(n.men.map(func(m: Dictionary) -> Array: return [m.kit, m.role]), was)
	assert_eq(FieldBars.about(b, u), "")
	await wait_process_frames(2)

# ------------------------------------------------------------------ the pursuit

func test_three_cards_with_the_prizes_of_war() -> void:
	var b := _field()
	_break(b)
	var l := PursuitCards.words(b)
	assert_eq(l.map(func(x: Dictionary) -> String: return x.k), ["ride", "baggage", "go"])
	assert_string_contains(l[1].gain, "1,500 drachmae")
	assert_string_contains(l[2].gain, "600 drachmae")
	for x: Dictionary in l:
		assert_true(PursuitCards.ICON.has(x.k))
		for k: String in ["gain", "cost", "foot"]: assert_ne(x[k], "", "%s says its %s" % [x.k, k])

func test_the_choice_the_turn_and_calling_them_in() -> void:
	var b := _field()
	var v := _view(b)
	await wait_process_frames(2)
	var turn := b.turn
	v.play(_break(b))
	await wait_until(func() -> bool: return v._playing == 0, 10)
	v._after()
	await wait_until(func() -> bool: return v.hud.has_node("PursuitCards"), 5)
	var c := v.hud.get_node("PursuitCards") as PursuitCards
	assert_not_null(c)
	c.pick(0 if c.list[0].ok else 1)
	await wait_until(func() -> bool: return not v.busy, 10)
	assert_true(PursuitView.running(b))
	assert_eq(v.hud.turn_l.text, "The pursuit")
	assert_eq(v.hud.end_btn.text, PursuitView.button(b))
	assert_true(v.hud.meters.visible, "the rest still have orders to be given, and they cost what they always do")
	await v._end_turn()
	assert_false(PursuitView.running(b))
	assert_eq(b.turn, turn, "the turn goes on")
	assert_eq(b.phase, "player")
	assert_eq(v.hud.end_btn.text, "End turn")
	assert_eq(v.fields.wagons.size(), 0, "and the wagons are gone with it")

func test_the_line_when_somebody_is_on_the_wagons() -> void:
	var b := _field()
	_break(b)
	G.beside(b, b.side_units("A")[0], WarPursuit.wagon(b))
	assert_true(WarPursuit.choose(b, "baggage"))
	assert_string_contains(PursuitView.line(b), "wagons")
	b.order_move(WarPursuit.near(b)[0], WarPursuit.wagon(b))
	assert_true(PursuitView.running(b), "he may still strike from there")
	assert_eq(PursuitView.line(b), "The baggage is ours")
	assert_eq(PursuitView.button(b), "Carry on")

func test_what_he_does_about_ours_is_said() -> void:
	var b := _field()
	var v := _view(b)
	await wait_process_frames(2)
	var id: int = G.fields(b)[0].id
	await v.play(_break(b, "A"))
	assert_true(v.fields.wagons.has(id))
	await v.play([{"e": "chase", "what": "start", "field": id, "side": "B", "k": "baggage", "i": 0}])
	assert_string_contains(v.general._herald_l.text, "baggage")
	await v.play([{"e": "chase", "what": "end", "field": id, "side": "B", "k": "baggage", "caught": 0, "got": true, "gold": 150}])
	assert_string_contains(v.general._herald_l.text, "1,500 drachmae")
	await wait_process_frames(2)

func test_a_war_saved_with_the_choice_open_asks_again() -> void:
	var b := _field()
	_break(b)
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	var v := _view(b2)
	await wait_process_frames(2)
	v.resume()
	await wait_until(func() -> bool: return v.hud.has_node("PursuitCards"), 5)
	assert_true(v.hud.has_node("PursuitCards"))
	assert_eq(v.fields.wagons.size(), 1)
	for u in b2.side_units("B"): if Fields.is_broken(b2, u) and u.boss == "": assert_gt(_bare(v.nodes[u.id]), 0)
	v.hud.get_node("PursuitCards").pick(2)
	await wait_until(func() -> bool: return not v.busy, 10)

func test_the_two_halves_of_a_bar_never_look_alike() -> void:
	for f: String in ["mac", "car", "rom", "syr"]:
		var c := ArmyBar.theirs(Color(DB.fac(f).css))
		assert_gt(absf(wrapf(c.h - ArmyBar.OURS.h, -0.5, 0.5)), 0.15, f)
