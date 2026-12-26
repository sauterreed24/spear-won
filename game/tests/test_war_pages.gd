extends GutTest
## War's pages say what will happen: buildings keep their names and places and can be taken back, prices and wages are the
## ones paid, choices name the place and the price, his heralds come one a morning, and the last page tells the war
## (rules/war_works.gd, war_events.gd, war_tale.gd, war_talk.gd, view/war_panel.gd, war_page.gd).


func before_all() -> void: UIKit.init()
func before_each() -> void: Peace.path = "user://test_pages_treaties.json"; DirAccess.remove_absolute(Peace.path); WarTalk.from = 0
func after_all() -> void: DirAccess.remove_absolute(Peace.path); Peace.path = "user://treaties.json"

func _war(me := "mac", foe := "car") -> War:
	var b := War.create(me, foe, "m", 1.0, 11)
	b.start()
	b.events.clear()
	b.turn_side = "A"; b.phase = "player"
	return b.scenario as War

func _again(w: War) -> War: return Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict()))).scenario as War

func _panel(w: War) -> WarPanel:
	var v := BattleView.new()
	autofree(v)
	v.b = w.battle
	var p := WarPanel.new(v)
	autofree(p)
	return p

# ------------------------------------------------------------------ taking a building back

func test_a_building_can_be_taken_back_until_the_turn_is_out() -> void:
	var w := _war()
	var t := w.cap_town("A")
	w.state.gold.A = 500
	assert_eq(WarWorks.why_not(w, "A", t, "market"), "-")
	var price := w.bld_cost("market", 1, "mac", "A", t)
	assert_true(w.build_town("A", t, "market"))
	assert_eq(w.gold("A"), 500 - price)
	# a save in between changes nothing
	var w2 := _again(w)
	var t2 := w2.cap_town("A")
	assert_true(WarWorks.take_back(w2, "A", t2, "market"))
	assert_eq([w2.gold("A"), War._i(w2.bld(t2).market)], [500, 0])
	assert_false(WarWorks.take_back(w2, "A", t2, "market"), "once")
	# and the next turn is too late
	w.battle.turn += 1
	assert_eq(WarWorks.why_not(w, "A", t, "market"), "-")
	assert_false(WarWorks.take_back(w, "A", t, "market"))

func test_what_something_depends_on_stays() -> void:
	var w := _war()
	var t := w.cap_town("A")
	w.state.gold.A = 5000
	w.bld(t).hall = 1; w.bld(t).market = 1
	w.build_town("A", t, "hall")
	w.build_town("A", t, "market")
	assert_string_contains(WarWorks.why_not(w, "A", t, "hall"), "agora")
	assert_true(WarWorks.take_back(w, "A", t, "market"))
	assert_true(WarWorks.take_back(w, "A", t, "hall"))
	assert_eq(w.gold("A"), 5000)
	w.bld(t).barracks = 0
	w.bld(t).market = 0
	assert_true(w.build_town("A", t, "barracks"))
	w.build_town("A", t, "temple")
	assert_not_null(w.recruit("A", t, "phalanx"))
	assert_string_contains(WarWorks.why_not(w, "A", t, "barracks"), "raised")
	assert_eq(WarWorks.why_not(w, "A", t, "temple"), "", "nobody has used the temple")
	w.build_town("A", t, "market")
	assert_true(w.buy_sup(t, DB.data().supplies.keys()[0]))
	assert_string_contains(WarWorks.why_not(w, "A", t, "market"), "supplies")

func test_it_is_the_same_rule_for_him() -> void:
	var w := _war("rom", "car")
	var t := w.cap_town("B")
	w.state.gold.B = 900
	w.battle.turn_side = "B"
	assert_true(w.build_town("B", t, "temple"))
	assert_eq(WarWorks.why_not(w, "A", t, "temple"), "-")
	assert_true(WarWorks.take_back(w, "B", t, "temple"))
	assert_eq(w.gold("B"), 900)

func test_an_old_save_has_nothing_to_take_back() -> void:
	var o: Dictionary = JSON.parse_string(JSON.stringify(_war().battle.to_dict()))
	o.state.erase("bought") if o.has("state") else null
	var w := Battle.from_dict(o).scenario as War
	assert_eq(w.state.bought, [])
	assert_eq(WarWorks.why_not(w, "A", w.cap_town("A"), "walls"), "-")

# ------------------------------------------------------------------ names, places, prices

func test_one_building_has_one_name() -> void:
	for me: String in War.POWERS:
		var w := _war(me, "car" if me != "car" else "rom")
		assert_eq(w.bld_name("hall", me), "Council house")
		var t: Dictionary = w.towns_of("A")[0]
		w.state.gold.A = 9000
		w.bld(t).hall = 1; w.bld(t).market = 1
		assert_eq(w.can_build(t, "market"), "Raise the council house first")

func _titles(p: WarPanel) -> Array:
	return p._body.get_children().filter(func(x: Node) -> bool: return x is UIKit.PickRow).map(func(r: UIKit.PickRow) -> String:
		return (r.hbox.get_child(1).get_child(0).get_child(0) as Label).text)

func _view(w: War) -> BattleView:
	w.battle.auto = true
	w.battle.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(w.battle, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	return v

func test_the_build_list_never_moves_and_a_mistake_can_be_undone_in_its_row() -> void:
	var w := _war()
	var v: BattleView = await _view(w)
	var p := v.war_ui
	var t := w.cap_town("A")
	w.state.gold.A = 900
	p.open_town(t)
	var rich := _titles(p)
	w.state.gold.A = 30
	p.refresh()
	assert_eq(_titles(p), rich, "the same order with an empty chest")
	assert_eq(rich[0], "Council house")
	assert_eq(p._short(100), "700 drachmae short")
	w.state.gold.A = 900
	w.build_town("A", t, "market")
	p.refresh()
	assert_eq(_titles(p), rich, "and with something built")
	var b: Button = p._body.find_children("Back", "Button", true, false)[0]
	b.pressed.emit.call_deferred()
	await wait_process_frames(2)
	await wait_until(func() -> bool: return not v.busy, 10.0)
	await wait_physics_frames(6)
	assert_eq([w.gold("A"), War._i(w.bld(t).market)], [900, 0])

func test_what_costs_over_half_the_chest_is_asked_about_once() -> void:
	var w := _war()
	var v: BattleView = await _view(w)
	var p := v.war_ui
	w.state.gold.A = 100
	var n := [0]
	p.page = "list"
	p._twice("x", 40, func() -> void: n[0] += 1).call()
	assert_eq(n[0], 1, "less than half goes through")
	p._twice("x", 60, func() -> void: n[0] += 1).call()
	assert_eq(n[0], 1, "asked")
	p._twice("x", 60, func() -> void: n[0] += 1).call()
	assert_eq(n[0], 2, "and answered")

func test_the_wages_shown_are_the_wages_paid() -> void:
	for me: String in War.POWERS: for skilled: bool in [false, true]:
		var w := _war(me, "car" if me != "car" else "rom")
		if skilled: w.battle.skills.append_array(["t3", "t4"])
		var t := w.cap_town("A")
		w.state.gold.A = 9000
		for k: String in w.recruitable(me, w.bld(t), t, "A"):
			var before := w.upkeep("A")
			var gold := w.gold("A")
			var price := w.unit_cost(k, me, w.bld(t), "A", t)
			var u := w.recruit("A", t, k)
			if u == null: continue
			assert_almost_eq(w.upkeep("A") - before, w.wage_of(k, me, "A"), 0.001, "%s %s" % [me, k])
			assert_eq(gold - w.gold("A"), price)
			w.battle.remove_unit(u)

func test_choices_say_what_they_cost_and_what_you_get() -> void:
	for me: String in War.POWERS:
		var w := _war(me, "car" if me != "car" else "rom")
		w.state.gold.A = 500
		for k: String in War.EVENTS:
			if not WarEvents.fits(w, k): continue
			w.state.pending = k
			var e := w.pending_event()
			assert_eq(e.d.size(), e.o.size(), k)
			for d: String in e.d: assert_gt(d.length(), 15, k)
			assert_true(w.state.towns.any(func(t: Dictionary) -> bool: return t.name in e.b or t.name in "".join(e.d)), "%s names a place" % k)
			assert_eq(_again(w).pending_event(), e, "a save keeps the same place")
			# the price said is the price taken
			for i in e.o.size():
				var said := RegEx.create_from_string("^([\\d,]+) drachmae").search(e.d[i])
				if said == null or k == "spy": continue
				var x := _again(w)
				var was := x.gold("A")
				x.resolve_event(i)
				assert_eq(War.dr(was - x.gold("A")), said.get_string(1), "%s %d" % [k, i])
	# what he says you get is what comes
	var w := _war()
	w.state.gold.A = 500
	w.state.pending = "deserters"
	var up := w.upkeep("A")
	w.resolve_event(0)
	assert_almost_eq(w.upkeep("A") - up, w.wage_of(War.ARMY.car[0], "mac", "A"), 0.001)

func test_grain_ships_need_a_harbour() -> void:
	var w := _war()
	for t: Dictionary in w.towns_of("A"): t.side = "N"
	assert_false(WarEvents.fits(w, "grain"))

func test_a_restless_town_says_what_stops_it() -> void:
	var w := _war()
	var p := _panel(w)
	var t: Dictionary = w.towns_of("N")[0]
	for u in w.battle.units.duplicate(): if HexMap.dist(u, w.cell(t)) <= 2: w.battle.remove_unit(u)
	t.side = "A"; t.own = "mac"; t.unrest = 2
	assert_false(p._quiet(t))
	if not w.has_method("unrest_word"):
		assert_string_contains(p.unrest_words(t), "throw you out")
		assert_string_contains(p.unrest_words(t), "2 more turns")
	w.battle.mk_unit("phalanx", "A", w.cell(t).q, w.cell(t).r, {"fac": "mac"})
	assert_true(p._quiet(t))

# ------------------------------------------------------------------ his heralds

func _heralds(w: War) -> Array: return w.battle.events.filter(func(e: Dictionary) -> bool: return e.e == "word" and " sends word. " in e.text)

func test_he_sends_word_the_morning_after_and_once() -> void:
	for foe: String in War.POWERS:
		var w := _war("mac" if foe != "mac" else "rom", foe)
		w.state.scheme.merge({"kind": "cut", "stage": "march", "base": War._i(w.cap_town("B").get("i", w.state.towns[0].i)), "targets": [War._i(w.state.towns[1].i)]}, true)
		w.state.towns[1].side = "N"
		for m: String in WarTalk.SENDS:
			w.battle.events.clear()
			WarTalk.say(w, m, {"town": "Gela"})
			assert_eq(_heralds(w).size(), 0, "not on the day")
			w.battle.turn += 1
			var x := _again(w)
			for y: War in [w, x]:
				WarTalk.morning(y)
				WarTalk.morning(y)
				assert_eq(_heralds(y).size(), 1, "%s %s" % [foe, m])
				assert_eq(_heralds(y)[0].c, War.FAC[foe].boss)
				assert_false("{" in _heralds(y)[0].text or "?" in _heralds(y)[0].text and not WarTalk.WORD[War.FAC[foe].boss][WarTalk.SENDS[m]].any(func(s: String) -> bool: return "?" in s), _heralds(y)[0].text)

func test_no_herald_from_a_prisoner_or_beside_the_one_who_asks_for_peace() -> void:
	var w := _war()
	WarTalk.say(w, "canvas", {"town": "Gela"})
	w.battle.turn += 1
	w.state.peace.herald = true
	w.battle.events.clear()
	WarTalk.morning(w)
	assert_eq(_heralds(w).size(), 0)
	w.state.peace.herald = false
	WarTalk.say(w, "canvas", {"town": "Gela"})
	w.state.generalDown.B = -1
	w.battle.turn += 1
	WarTalk.morning(w)
	assert_eq(_heralds(w).size(), 0)

func test_with_him_a_prisoner_an_officer_does_the_talking() -> void:
	var w := _war()
	w.state.generalDown.B = -1
	for m: String in ["herald", "signed", "his_terms"]:
		var l := WarTalk.line(w, m)
		assert_eq([l.c, l.n], ["deputy", "Carthalo"])
		assert_false("{" in l.t)
	assert_eq(PeaceView.his_name(w), "Carthalo")
	var p := _panel(w)
	assert_true(p._caught())
	w.state.treaty = {"by": "mac", "of": "car", "oath": true}
	assert_false(p._caught(), "he swore to stay at home and was never here")
	for m: String in WarTalk.DEPUTY: assert_false("you took" in WarTalk.line(w, m).t or "You have Hamilcar" in WarTalk.line(w, m).t)

# ------------------------------------------------------------------ the last page, the tip and the rest

func test_the_last_page_tells_the_war() -> void:
	for won: bool in [true, false]:
		var w := _war()
		var b := w.battle
		b.turn = 2
		w._log("Akragas taken by Macedon")
		b.turn = 5
		w._log("Gela joined Macedon by treaty")
		w._log("Gela taken by Carthage")
		b.turn = 8
		b.log_chron(("Their" if won else "Your") + " army broke and ran near Henna.")
		Will.add(w, "B" if won else "A", Will.BROKEN, "broken")
		var men: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
		men[0].kills = 4
		men[1].kills = 2
		b.die(men[1], null)
		w.state.will["B" if won else "A"] = 0
		b.check_end()
		if won: Peace.sign(w, "A", {"tribute": true})
		var P := WarTale.page(w)
		var all := "\n".join(P.map(func(l: Dictionary) -> String: return l.x))
		assert_true(P.any(func(l: Dictionary) -> bool: return l.k == "turn" and l.h == "Turn 8"))
		assert_string_contains(all, "You took two, Akragas first on turn 2 and Gela last on turn 5.")
		assert_string_contains(all, "%s, level %d. They destroyed four" % [men[0].name, men[0].lvl])
		assert_string_contains(all, "captain of the %s, killed" % men[1].name)
		assert_true(WarTale.how(w).ends_with("."))
		assert_lte(P.size(), 6)
		var x := _again(w)
		assert_eq(WarTale.page(x), P, "and a save keeps it")
		var vp := SubViewport.new()
		vp.size = Vector2i(1366, 768)
		add_child_autofree(vp)
		var v := WarPage.new()
		v.w = w; v.mode = "end"; v.deeds = ["w_win"] if Deeds.LIST.any(func(d: Dictionary) -> bool: return d.get("id", "") == "w_win") else []
		vp.add_child(v)
		await wait_process_frames(12)
		var foot := v.p(0, PeaceView.TABLE).y
		for box: Node in v._stage.get_children():
			if box is VBoxContainer: assert_lte((box as Control).get_global_rect().end.y, foot, "the lines end above the table")

func test_the_tip_on_the_bar_says_what_is_moving_it() -> void:
	var w := _war()
	assert_string_contains(WarPanel.will_now(w), "loses 8 a turn")
	for t: Dictionary in w.state.towns: if not t.cap: t.side = "A"
	assert_string_contains(WarPanel.will_now(w), "You hold")
	for t: Dictionary in w.state.towns: if not t.cap: t.side = "B"
	assert_string_contains(WarPanel.will_now(w), "you lose 8 a turn")

func test_the_last_company() -> void:
	var w := _war()
	assert_false(WarPanel.lasts(w))
	var men: Array = w.battle.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	for u: Unit in men.slice(1): w.battle.remove_unit(u)
	assert_true(WarPanel.lasts(w))
	assert_string_contains(WarPanel.brief(w), "one company left")
	assert_string_contains(WarPanel.will_now(w), "last company")

func test_the_skills_dont_speak_of_the_campaign_in_war() -> void:
	for k: String in DB.data().skills:
		var d := SkillTree._in_war(DB.skill(k).d)
		assert_false("campaign" in d.to_lower() or "in camp" in d, d)
		assert_gt(d.length(), 8)
	assert_eq(SkillTree._in_war(DB.skill("t5").d), "Every town pays 100 drachmae more a turn.")

func test_the_setup_says_a_peace_is_left_out() -> void:
	assert_eq(WarSetup.waiting("mac", "rom"), "")
	Peace._write({Peace._pair("mac", "car"): {"by": "mac", "of": "car", "tribute": true, "hostages": false, "oath": false, "towns": []}})
	assert_string_contains(WarSetup.waiting("mac", "rom"), "Carthage doesn't count against Rome")
	assert_eq(WarSetup.waiting("mac", "car"), "")

func test_a_full_purse_stays_on_one_line() -> void:
	for wide: int in [1366, 1280]:
		var w := _war()
		var v: BattleView = await _view(w)
		get_tree().root.size = Vector2i(wide, 768)
		w.state.gold.A = 12345
		w.battle.sp = 2
		v._refresh()
		await wait_process_frames(6)
		var vs := v.war_ui.get_viewport_rect().size
		assert_almost_eq(v.war_ui.bar.position.y, v.hud.top.position.y, 1.0, "beside the turn at %s" % vs)
		assert_lt(v.war_ui.bar.size.y, 62.0)
		assert_lt(v.war_ui.bar.position.x + v.war_ui.bar.size.x, v.hud.tools.position.x)

func test_a_scheme_can_be_what_turned_the_war() -> void:
	var w := _war("rom", "mac")
	w.battle.turn = 7
	WarTale.scheme(w, "starve", "off")
	Will.add(w, "A", -18, "off")
	w.state.peace.by = "B"
	var P := WarTale.page(w)
	assert_eq([P[0].k, P[0].h], ["turn", "Turn 7"])
	assert_string_contains(P[0].x, "Macedon meant to starve your capital")
	assert_eq(P.filter(func(l: Dictionary) -> bool: return "starve" in l.x).size(), 1, "told once")

func test_the_wheel_over_a_page_leaves_the_map_alone() -> void:
	var w := _war()
	var v: BattleView = await _view(w)
	get_tree().root.size = Vector2i(1366, 768)
	v.war_ui.open_town(w.cap_town("A"))
	await wait_process_frames(4)
	v.rig.enabled = true
	var was: float = v.rig._goal_dist
	for at: Vector2 in [v.war_ui.side.get_global_rect().get_center(), v.war_ui.bar.get_global_rect().get_center(), Vector2(700, 380)]:
		if at.x == 700.0: assert_eq(v.rig._goal_dist, was)
		var mv := InputEventMouseMotion.new()
		mv.position = at
		mv.global_position = at
		get_viewport().push_input(mv, true)
		for i in 30:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
			ev.pressed = true
			ev.position = at
			ev.global_position = at
			get_viewport().push_input(ev)
	assert_ne(v.rig._goal_dist, was, "out on the map it still works")
