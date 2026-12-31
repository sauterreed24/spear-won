extends "res://addons/gut/test.gd"
## Holding the island after a war is won: what stays, what goes and who comes next (Reign)

func before_all() -> void: Fall.only = "spare"
func after_all() -> void: Fall.only = ""

func _won(me := "mac", foe := "car") -> War:
	var b := War.create(me, foe, "m", 1.0, 5, "Menon", {})
	var w := b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	var L: Array = w.towns_of("N")
	for i in 5: w.join_town(L[i], "A")
	var big: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and u.t != "militia")[0]
	big.kills = 7
	Will.add(w, "B", -200, "quarters")
	b.check_end()
	if w.state.why == "": Peace.close(w, "A", "will")
	if Peace.owed(w): Peace.sign(w, "A", {"towns": [], "tribute": false, "hostages": false, "oath": false})
	b.take_events()
	return w

func test_the_next_one_comes_to_the_same_island() -> void:
	var w := _won()
	assert_true(Reign.can_hold(w))
	assert_eq(Reign.next_foe(w), "syr")
	var mine: Array = w.towns_of("A").map(func(t: Dictionary) -> String: return t.name)
	var best: Unit = Reign.companies(w)[0]
	assert_eq(best.kills, 7)
	var b := Reign.next(w, Reign.bot_keep(w), ["walls", "train"], 9)
	var n := b.scenario as War
	assert_eq(b.map.cells.size(), w.battle.map.cells.size())
	assert_eq(n.state.towns.map(func(t: Dictionary) -> String: return t.name), w.state.towns.map(func(t: Dictionary) -> String: return t.name))
	assert_eq(n.cap_town("B").name, "Syracuse")
	assert_gt(HexMap.dist(n.cap_cell("A"), n.cap_cell("B")), Reign.CLEAR - 1)
	assert_eq(n.state.towns.filter(func(t: Dictionary) -> bool: return t.cap).size(), 2)
	assert_gt(n.towns_of("A").size(), mine.size() - 4)
	assert_eq(b.turn, 1)
	assert_eq(n.state.why, "")
	assert_eq(Will.of(n, "B"), Will.fresh().B)
	var five: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and u.t != "militia")
	assert_eq(five.size(), mini(Reign.KEEP, Reign.companies(w).size()))
	var same: Array = five.filter(func(u: Unit) -> bool: return u.name == best.name and u.kills == 7)
	assert_eq(same.size(), 1)
	assert_eq(same[0].lvl, best.lvl + 1)
	assert_not_null(b.hero_of("A"))
	for t: Dictionary in n.towns_of("N"): assert_not_null(b.unit_at(n.cell(t)), t.name)
	assert_eq(n.state.reign.n, 2)

func test_a_burned_town_is_still_black_and_a_friend_is_still_a_friend() -> void:
	var w := _won()
	var a: Dictionary = w.towns_of("A").filter(func(t: Dictionary) -> bool: return not t.cap and t.name != "Syracuse")[0]
	a.burnt = {"turn": w.battle.turn, "by": "A"}
	var n := Reign.next(w, [], ["walls", "ships"], 9).scenario as War
	var x: Dictionary = n.state.towns.filter(func(t: Dictionary) -> bool: return t.name == a.name)[0]
	assert_true(Fall.burnt(n, x))
	n.battle.turn = Reign.SMOKE + 1
	assert_false(Fall.burnt(n, x))
	n = Reign.next(w, [], ["rebuild", "ships"], 9).scenario as War
	assert_false(n.state.towns.any(func(t: Dictionary) -> bool: return t.has("burnt")))

func test_it_comes_through_a_save() -> void:
	var w := _won()
	var b := Reign.next(w, Reign.bot_keep(w), ["walls", "chest"], 9)
	var again := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	var n := again.scenario as War
	assert_eq(n.state.reign, (b.scenario as War).state.reign)
	assert_eq(Reign.number(n), 2)
	assert_true(Reign.on(n))

## the bot holds the island through all three, or loses it, and nothing stalls either way
func test_three_wars_can_be_played() -> void:
	var w := _won("mac", "car")
	var foes := []
	for i in 2:
		assert_true(Reign.can_hold(w))
		var b := Reign.next(w, Reign.bot_keep(w), Reign.bot_works(w), 30 + i)
		var n := b.scenario as War
		foes.append(n.state.foe)
		b.auto = true
		await b.start()
		var bot := WarBot.new(b)
		for k in 6:
			if b.over: break
			bot.turn()
			if not b.over: await b.end_player_turn()
		assert_gt(b.turn, 5 if not b.over else 0)
		Will.add(n, "B", -200, "quarters")
		if n.state.why == "": Peace.close(n, "A", "will")
		if Peace.owed(n): Peace.sign(n, "A", {"towns": [], "tribute": false, "hostages": false, "oath": false})
		w = n
	assert_eq(foes, ["syr", "rom"])
	assert_true(Reign.complete(w))
	assert_false(Reign.can_hold(w))
	assert_eq(Reign.told(w).size(), 3)

func test_what_is_told_at_the_end_is_what_happened() -> void:
	var x := {"foe": "car", "him": "Hamilcar", "won": true, "turns": 18, "battles": [{"n": "The Battle of Gela", "won": "A"}], "took_him": false, "sacked": ["Henna"], "freed": [], "best": "Hypaspists", "best_kills": 4}
	assert_eq(Reign._line(x), "It took 18 turns to beat Carthage. They broke at the Battle of Gela. Nobody at Henna says your name.")
	x.sacked = []
	assert_string_contains(Reign._line(x), "The Hypaspists destroyed 4 companies.")
	x.won = false
	assert_eq(Reign._line(x), "Carthage took the island from you in 18 turns.")

func test_the_winter_is_chosen_with_a_mouse() -> void:
	var w := _won()
	var pg := WinterPage.new()
	add_child_autofree(pg)
	pg.ask(w)
	await wait_process_frames(3)
	assert_eq(pg.keep.size(), pg.most())
	assert_true(pg._go.disabled)
	pg._jobs.walls.pressed.emit()
	pg._jobs.train.pressed.emit()
	assert_false(pg._go.disabled)
	# a third puts the first one back
	pg._jobs.chest.pressed.emit()
	assert_eq(pg.works, ["train", "chest"])
	# and nothing on the island is burned, so that one can't be picked
	assert_false(pg._jobs.rebuild.live)
	for x: Control in [pg._go]: assert_lt(x.get_global_rect().end.y, pg.get_viewport_rect().size.y + 1.0)

func test_the_painted_band_plays_to_its_end() -> void:
	var w := _won()
	for foe in ["syr", "rom"]:
		var n := Reign.next(w, Reign.bot_keep(w), ["walls", "train"], 9).scenario as War
		assert_eq(n.state.foe, foe)
		Peace.close(n, "A", "will")
		Peace.sign(n, "A", {"towns": [], "tribute": false, "hostages": false, "oath": false})
		w = n
	assert_true(Reign.complete(w))
	var film := Telling.new(ReignFilm.shots(w))
	add_child_autofree(film)
	assert_eq(film._mine.size(), 4)
	for s: VaseShot in film._mine:
		s.make()
		for t in [0.0, 1.0, 1.5, 2.0, 5.0, 9.0]: s.at(t)
	assert_true(true)

func test_every_trophy_wears_the_losers_armour() -> void:
	for k: String in TrophyNode.WEARS:
		var t := TrophyNode.make(k)
		add_child_autofree(t)
		var m := (t.get_child(0) as MeshInstance3D).mesh
		assert_eq(m.get_surface_count(), 2, k)
		assert_gt(m.get_aabb().size.y, 1.8, k)

func test_the_best_you_keep_take_the_name_of_a_field_they_won() -> void:
	var w := _won()
	var L := Reign.companies(w)
	L[1].kills = 3
	L[2].kills = 0
	w.state.battles = [{"id": 1, "n": "The Battle under the Walls of Henna", "t": 5, "at": 0, "A": 5, "B": 5, "won": "A", "end": 8}, {"id": 2, "n": "The Second Battle of Henna", "t": 9, "at": 0, "A": 5, "B": 5, "won": "A", "end": 9},
		{"id": 3, "n": "The Battle on the Halycus", "t": 9, "at": 0, "A": 5, "B": 5, "won": "B", "end": 9}, {"id": 4, "n": "The Battle on the Simeto", "t": 9, "at": 0, "A": 5, "B": 5, "won": "A", "end": 9}]
	var H := Reign.honours(w, L)
	assert_eq(H, {L[0].id: "Henna " + L[0].name, L[1].id: "Simeto " + L[1].name})
	var n := Reign.next(w, [L[0].id, L[1].id], ["walls", "chest"], 9).scenario as War
	assert_true(n.battle.side_units("A").any(func(u: Unit) -> bool: return u.name == "Henna " + L[0].name and u.kills == 7))
	# and they've got it for good
	var again: Unit = n.battle.side_units("A").filter(func(u: Unit) -> bool: return u.name == "Henna " + L[0].name)[0]
	n.state.battles = [{"id": 1, "n": "The Battle of Gela", "t": 5, "at": 0, "A": 5, "B": 5, "won": "A", "end": 8}]
	assert_false(Reign.honours(n, [again]).has(again.id))
	assert_string_contains(Reign.last_word(n), again.name)
	n.state.reign.kept = []
	assert_string_contains(Reign.last_word(n), "The vines")

func _next_with(kind: String, at: Cell) -> War:
	var w := _won()
	w.state.battles = [{"id": 1, "n": "The Battle of Henna", "t": 5, "at": at.i, "A": 5, "B": 5, "won": kind, "end": 8}]
	var L := Reign.companies(w)
	L[0].kills = 5
	return Reign.next(w, [L[0].id, L[1].id], ["train", "chest"], 9).scenario as War

func _clear_cell(w: War) -> Cell:
	for c: Cell in w.battle.map.cells:
		if DB.is_open(c.t) and w.town_at(c).is_empty() and w.battle.unit_at(c) == null and w.state.towns.all(func(t: Dictionary) -> bool: return HexMap.dist(c, w.cell(t)) > 2): return c
	return null

func test_men_fight_better_where_theyve_won_and_worse_where_they_ran() -> void:
	var c := _clear_cell(_won())
	var n := _next_with("A", c)
	var at: Cell = n.battle.map.cells[c.i]
	var ours: Unit = n.battle.side_units("A").filter(func(u: Unit) -> bool: return u.name.begins_with("Henna "))[0]
	var other: Unit = n.battle.side_units("A").filter(func(u: Unit) -> bool: return not u.name.begins_with("Henna "))[0]
	var mods := []
	assert_eq(OldField.hits(n, ours, at, mods), OldField.OURS)
	assert_eq(OldField.hits(n, other, at, mods), OldField.WON)
	assert_eq(OldField.hits(n, n.battle.side_units("B")[0], at, mods), 1.0)
	assert_eq(mods.size(), 2)
	var lost := _next_with("B", c)
	assert_eq(OldField.hits(lost, lost.battle.side_units("A")[0], at, []), OldField.LOST)
	# and the first war of all has no fields in it
	assert_eq(OldField.hits(_won(), other, at, []), 1.0)

func test_break_him_where_you_broke_and_the_armour_on_the_post_is_his() -> void:
	var c := _clear_cell(_won())
	var n := _next_with("B", c)
	assert_eq(ReignView.loser(n, Reign.of(n).trophies[0]), n.state.pfac)
	var was := Will.of(n, "A")
	OldField.broke(n, c.i)
	assert_eq(Will.of(n, "A"), was + OldField.BACK)
	assert_eq(ReignView.loser(n, Reign.of(n).trophies[0]), n.state.foe)
	assert_eq(OldField.hits(n, n.battle.side_units("A")[1], n.battle.map.cells[c.i], []), OldField.WON)
	# once
	OldField.broke(n, c.i)
	assert_eq(Will.of(n, "A"), was + OldField.BACK)
	assert_true(JSON.parse_string(JSON.stringify(n.battle.to_dict())).scenario_state.reign.trophies[0].back)

func test_they_have_something_to_say_where_it_happened_and_say_it_once() -> void:
	var c := _clear_cell(_won())
	var n := _next_with("A", c)
	var u: Unit = n.battle.side_units("A").filter(func(x: Unit) -> bool: return x.name.begins_with("Henna "))[0]
	u.q = c.q; u.r = c.r
	n.battle.take_events()
	var said := func() -> int: return n.battle.take_events().filter(func(e: Dictionary) -> bool: return e.e == "word").size()
	OldField.came(n, u)
	assert_eq(said.call(), 1)
	n.battle.turn += 1
	OldField.came(n, u)
	assert_eq(said.call(), 0)

func test_what_he_signed_holds_for_whoever_comes_next() -> void:
	var w := _won()
	var keep := Reign.bot_keep(w)
	var plain := Reign.next(w, keep, ["train", "home"], 9).scenario as War
	w.state.peace.terms.merge({"tribute": true, "hostages": true, "oath": true}, true)
	var n := Reign.next(w, keep, ["train", "home"], 9).scenario as War
	assert_eq(n.gold("A"), plain.gold("A") + Peace.CHEST)
	assert_eq(Scheme._hostages(n), "A")
	assert_eq(n.battle.side_units("B").filter(func(u: Unit) -> bool: return u.t != "militia").size(), plain.battle.side_units("B").filter(func(u: Unit) -> bool: return u.t != "militia").size() - 1)

func test_his_capital_stays_yours_if_you_took_it() -> void:
	var w := _won()
	var his: Dictionary = w.cap_town("B")
	his.side = "A"; his.own = "mac"
	w.cell(his).own = "mac"
	var n := Reign.next(w, Reign.bot_keep(w), ["train", "home"], 9).scenario as War
	var t: Dictionary = n.state.towns.filter(func(x: Dictionary) -> bool: return x.name == his.name)[0]
	assert_eq(t.side, "A")
	assert_eq(n.state.towns.filter(func(x: Dictionary) -> bool: return x.cap and x.side == "A").size(), 1)

func test_the_page_says_what_youll_have() -> void:
	var w := _won()
	var pg := WinterPage.new()
	add_child_autofree(pg)
	pg.ask(w)
	await wait_process_frames(3)
	var n := Reign.next(w, pg.keep, ["walls", "friends"], 9).scenario as War
	for t: Dictionary in n.towns_of("A"): assert_string_contains(pg.begins(), t.name)
	for x: String in Reign.of(n).walled: assert_string_contains(pg.job("walls"), x)
	for x: String in Reign.of(n).get("quarrel", []): assert_string_contains(pg.job("friends"), x)
	# and there's something to show him on the way round it
	var L := OldField.stops(n)
	assert_between(L.size(), 2, 4)
	for s: Dictionary in L: assert_false("{" in s.t, s.t)
	n.battle.take_events()
	n.battle.turn = 2
	assert_true(OldField.grudge(n))
	assert_string_contains(str(n.battle.take_events().filter(func(e: Dictionary) -> bool: return e.e == "word")[0].text), "sends word")

## the war's over and the menu is open. Leaving from there leaves its last page behind as well
func test_the_last_page_stays_with_its_war() -> void:
	# (as wide as a laptop's, or the page is a few plain words instead)
	var win := get_window()
	var was := [win.size, win.content_scale_mode, win.content_scale_size]
	win.size = Vector2i(1366, 768)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_size = Vector2i(1366, 768)
	var m: Main = load("res://view/main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	for how: String in ["menu", "page"]:
		m._clear()
		m.camp = Campaign.create()
		m.view = BattleView.new()
		m.add_child(m.view)
		m.view.setup(_won().battle, m.camp)
		if how == "menu": m._pause_menu()
		m._on_war_finished(true)
		if how == "menu":
			assert_true(get_tree().paused)
			await get_tree().create_timer(1.0).timeout
			assert_eq(m.find_children("*", "WarPage", true, false).size(), 0, "not while the menu is up")
			get_tree().paused = false
			m._paused = false
		else:
			var t0 := Time.get_ticks_msec()
			while m.find_children("*", "WarPage", true, false).is_empty() and Time.get_ticks_msec() - t0 < 15000: await get_tree().process_frame
			assert_eq(m.find_children("*", "WarPage", true, false).size(), 1)
		m._title()
		await wait_process_frames(20)
		assert_eq(m.find_children("*", "WarPage", true, false).size(), 0, how)
	m.queue_free()
	await get_tree().process_frame
	win.size = was[0]
	win.content_scale_mode = was[1]
	win.content_scale_size = was[2]

## what's left of them near the last blow lays its arms down, and ours don't
func test_the_last_day() -> void:
	var w := _won()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(w.battle, Campaign.create())
	v.spd = 40.0
	assert_false(LastDay.due(v), "not for a bot")
	BreakShow.whole = true
	assert_true(LastDay.due(v))
	var him: Unit = w.battle.side_units("B").filter(func(u: Unit) -> bool: return v.nodes.has(u.id) and Crowd.emptied(v.nodes[u.id].kit) != "" and u.cls != "hero")[0]
	v.last_at = v.nodes[him.id].position
	await LastDay.play(v)
	BreakShow.whole = false
	assert_true(v.nodes[him.id].men.any(func(m: Dictionary) -> bool: return m.has("had")))
	for u: Unit in w.battle.side_units("A"): if v.nodes.has(u.id): assert_false(v.nodes[u.id].men.any(func(m: Dictionary) -> bool: return m.has("had")))
	w.state.why = "asked"
	BreakShow.whole = true
	assert_false(LastDay.due(v), "a peace that was asked for is signed at the table")
	BreakShow.whole = false
