extends GutTest
## The peace table, the supper and what War's panels say about the man you're fighting (view/peace_view.gd, view/war_panel.gd).

func before_each() -> void:
	UIKit.init()
	Peace.path = "user://test_treaties.json"
	DirAccess.remove_absolute(Peace.path)

func after_all() -> void:
	DirAccess.remove_absolute(Peace.path)
	Peace.path = "user://treaties.json"

func _war(pfac := "car", foe := "rom") -> War:
	var b := War.create(pfac, foe, "m", 1.0, 31)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario as War

func _table(w: War, mode: String) -> PeaceView:
	var vp := SubViewport.new()
	vp.size = Vector2i(1366, 768)
	add_child_autofree(vp)
	var v := PeaceView.new()
	v.w = w
	v.mode = mode
	vp.add_child(v)
	return v

func test_the_pile_runs_down_and_comes_back() -> void:
	var w := _war()
	for t: Dictionary in w.towns_of("N").slice(0, 3): w.join_town(t, "B")
	w.state.will.B = 40
	Peace.turn(w)
	var v := _table(w, "herald")
	await wait_process_frames(12)
	var n := Peace.budget(w, "A") / Peace.STONE
	assert_eq(v.purse(), n, "a pebble for every five")
	assert_eq(v._pile.where.size(), n)
	v.pick("oath")
	assert_eq([v.left(), v.terms.oath], [n - 5, true])
	assert_eq(v._pile.where.count("oath"), 5, "five of them lie on the oath")
	var t: Dictionary = Peace.towns(w, "A").filter(func(x: Dictionary) -> bool: return not Peace.is_seat(w, "B", x))[0]
	v.pick_town(War._i(t.i))
	assert_eq(v.left(), n - 7)
	v.pick("hostages")
	assert_eq(v.left(), n - 11)
	v.pick("tribute")
	assert_eq(v.left(), n - 14)
	v.pick_town(War._i(w.state.capB))
	assert_false(War._i(w.state.capB) in v.terms.towns, "he won't stand for that as well")
	v.pick("tribute")
	v.pick("oath")
	assert_eq(v.left(), n - 6, "and it comes back when you take something off")
	assert_eq(Peace.cost(w, "A", v.terms), 30, "the table and the rules count alike")
	Peace.sign(w, "A", v.terms)
	assert_eq(w.state.peace.terms.towns, [War._i(t.i)])

func test_towns_you_sit_in_are_ticked_already() -> void:
	var w := _war()
	var t: Dictionary = w.towns_of("N")[0]
	w.join_town(t, "B"); t.of = "B"; t.side = "A"
	w.state.will.B = 40
	var v := _table(w, "herald")
	assert_eq(v.terms.towns, [War._i(t.i)])
	var free: Dictionary = w.towns_of("N")[0]
	v.pick_town(War._i(free.i))
	assert_eq(v.terms.towns.size(), 1, "a free town isn't his to give")

func test_his_terms_cannot_be_touched() -> void:
	var w := _war()
	w.state.will.A = 30
	var v := _table(w, "ask")
	await wait_process_frames(12)
	var was := str(v.terms)
	v.pick("tribute"); v.pick("oath")
	for t: Dictionary in w.state.towns: v.pick_town(War._i(t.i))
	assert_eq(str(v.terms), was)

func test_a_window_of_another_size() -> void:
	var w := _war()
	w.state.will.B = 20
	var v := _table(w, "win")
	await wait_process_frames(12)
	(v.get_parent() as SubViewport).size = Vector2i(1366, 640)
	await wait_process_frames(14)
	for b: Button in v._row.get_children(): assert_lte(b.get_global_rect().end.y, 640.0, "the button is on the screen")
	assert_eq(v._men.size(), 2)
	assert_not_null(v._map)

func test_a_war_won_and_not_signed_can_be_saved() -> void:
	var w := _war()
	w.state.will.B = 0
	w.battle.check_end()
	assert_true(w.battle.over and Peace.owed(w))
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	assert_true(b.over and Peace.owed(b.scenario as War), "the table is still waiting")
	var v := BattleView.new()
	v.b = b
	assert_false(v._closed(), "so it may be written down")
	Peace.sign(b.scenario as War, "A", {"tribute": true})
	assert_true(v._closed())
	v.free()

func test_the_last_page_tells_the_schemes_and_the_turning_point() -> void:
	var w := _war()
	var b := w.battle
	b.turn = 6
	WarTale.scheme(w, "cut", "met")
	b.turn = 9
	WarTale.scheme(w, "coast", "off")
	b.turn = 12
	b.log_chron("Their army broke and ran near Henna.")
	Will.add(w, "B", Will.BROKEN, "broken")
	b.turn = 14
	Will.add(w, "B", -3, "lost")
	w.state.will.B = 0
	b.check_end()
	Peace.sign(w, "A", {"hostages": true})
	var L := WarTale.lines(w)
	assert_eq(L.map(func(l: Dictionary) -> int: return l.t), [6, 9, 12])
	assert_string_contains(L[0].x, "cut the island in two. You broke the men he sent.")
	assert_string_contains(L[1].x, ", and did.")
	assert_string_contains(L[2].x, "near Henna")
	var page := "\n".join(Main.war_story(w))
	assert_string_contains(page, "hostages")
	assert_lt(page.split("\n").size(), 14, "a few lines")
	var again := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(WarTale.lines(again.scenario as War).size(), 3, "and a save keeps it")

func test_what_was_sworn_reads_from_either_side() -> void:
	var T := {"by": "car", "of": "rom", "towns": ["Henna"], "tribute": true, "hostages": true, "oath": true}
	assert_eq(WarPanel.sworn(T, "car")[0], "Henna remembers you kindly.")
	assert_eq(WarPanel.sworn(T, "rom")[1], "You pay Carthage 1,500 drachmae.")
	assert_eq(WarPanel.sworn({}, "car"), [])

func test_a_town_in_a_few_words() -> void:
	var w := _war()
	var v := BattleView.new()
	v.b = w.battle
	var p := WarPanel.new(v)
	for t: Dictionary in w.state.towns:
		var x := p.town_words(w.cell(t))
		assert_string_contains(x, t.name)
		if Gifts.line(t.name) != "": assert_string_contains(x.replace("\n", " "), Gifts.line(t.name))
	assert_eq(p.town_words(null), "")
	p.free()
	v.free()
