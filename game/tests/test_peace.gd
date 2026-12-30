extends GutTest
## Peace in War (rules/peace.gd): his heralds, the prices, signing and refusing, asking him, a town given up for a truce, and
## the treaty that waits for the next war between the same two powers.

func before_each() -> void:
	Fall.only = "spare"      # these are about what is signed for, so nobody burns a town or gives it back first
	Peace.path = "user://test_treaties.json"
	DirAccess.remove_absolute(Peace.path)

func after_all() -> void:
	Fall.only = ""
	DirAccess.remove_absolute(Peace.path)
	Peace.path = "user://treaties.json"

func _war(pfac := "car", foe := "rom", seed_value := 31, treaty := {}) -> War:
	var b := War.create(pfac, foe, "m", 1.0, seed_value, "Menon", treaty)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario as War

func _again(w: War) -> War:
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	b.auto = w.battle.auto
	return b.scenario as War

func _give(w: War, side: String, n: int) -> Array:
	var out: Array = w.towns_of("N").slice(0, n)
	for t: Dictionary in out: w.join_town(t, side)
	return out

func _take(w: War, t: Dictionary) -> void:
	var o := w.battle.unit_at(w.cell(t))
	if o: w.battle.remove_unit(o)
	w._capture(w.battle.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0], t, t.side, false)

func _herald(w: War, will := 40) -> void:
	w.state.will.B = will
	Peace.turn(w)

# ------------------------------------------------------------------ his herald

func test_he_asks_at_forty_and_again_at_twenty() -> void:
	var w := _war()
	_herald(w, 41)
	assert_false(Peace.offers(w))
	w.state.fields = [{"id": 1, "A": {"ids": {}}, "B": {"ids": {}}, "broke": ""}]
	_herald(w, 40)
	assert_false(Peace.offers(w), "never while a field is open")
	w.state.fields = []
	Peace.turn(w)
	assert_true(Peace.offers(w))
	assert_true(w.battle.events.any(func(e: Dictionary) -> bool: return e.e == "herald"))
	assert_true(Peace.offers(_again(w)), "he's still there after a save")
	assert_eq(Peace.budget(w, "A"), 60)
	assert_ne(Peace.can_ask(w), "")
	# you send him home
	var n := w.battle.side_units("B").size()
	Peace.refuse(w)
	assert_false(Peace.offers(w))
	assert_eq([w.battle.side_units("B").size(), w.state.will.A, w.state.peace.refused], [n + 2, 95, 1])
	_herald(w, 21)
	assert_false(Peace.offers(w), "not again before 20")
	_herald(w, 20)
	assert_true(Peace.offers(w))
	Peace.refuse(w)
	_herald(w, 5)
	assert_false(Peace.offers(w), "twice and no more")

func test_one_herald_when_he_falls_past_both_marks() -> void:
	var w := _war()
	_herald(w, 15)
	assert_true(Peace.offers(w))
	Peace.refuse(w)
	_herald(w, 14)
	assert_false(Peace.offers(w))

func test_a_herald_nobody_answers_goes_home() -> void:
	var w := _war()
	_herald(w)
	w.battle.end_player_turn()
	assert_eq(w.state.peace.refused, 1)
	assert_lte(w.state.will.A, 95)

# ------------------------------------------------------------------ prices and signing

func test_what_the_terms_cost() -> void:
	var w := _war("car", "rom")
	var his: Array = _give(w, "B", 2)
	assert_eq(Peace.price(w, "A", "town", his[0]), 10)
	assert_eq(Peace.price(w, "A", "town", w.cap_town("B")), 40, "Messana is Rome's seat")
	assert_eq([Peace.price(w, "A", "tribute"), Peace.price(w, "A", "hostages"), Peace.price(w, "A", "oath")], [15, 20, 25])
	w.state.generalDown.B = -1
	assert_eq(Peace.price(w, "A", "oath"), 10, "cheaper when you're holding him")
	assert_eq(Peace.cost(w, "A", {"towns": [int(his[0].i), int(w.state.capB)], "tribute": true, "hostages": false, "oath": true}), 75)
	# his seat is still his seat when the court has moved, and Macedon's is wherever its court sits
	var seat := w.cap_town("B")
	w.move_court("B")
	assert_true(Peace.is_seat(w, "B", seat))
	assert_false(Peace.is_seat(w, "B", w.cap_town("B")))
	var m := _war("car", "mac")
	assert_true(Peace.is_seat(m, "B", m.cap_town("B")))

func test_towns_not_paid_for_go_back() -> void:
	var w := _war()
	var his: Array = _give(w, "B", 3)
	var mine: Dictionary = _give(w, "A", 1)[0]
	_take(w, his[0]); _take(w, his[1])
	var open: Array = Peace.towns(w, "A")
	for t: Dictionary in his: assert_true(t in open)
	assert_false(mine in open, "a free town you won is yours without paying")
	_herald(w)
	Peace.sign(w, "A", {"towns": [int(his[0].i), int(his[2].i)], "tribute": true, "hostages": true, "oath": false})
	assert_eq([his[0].side, his[1].side, his[2].side, mine.side], ["A", "B", "A", "A"])
	assert_eq(w.state.why, "peace")
	assert_true(w.battle.over and w.battle.won)
	assert_eq(w.state.peace.terms, {"towns": [int(his[0].i), int(his[2].i)], "tribute": true, "hostages": true, "oath": false})
	assert_eq(w.state.end.A, 4, "counted before anything went back")
	assert_eq(Peace.words(w).size(), 3)
	Peace.sign(w, "A", {"towns": [], "oath": true})
	assert_false(w.state.peace.terms.oath, "signed once")

func test_nobody_signs_for_more_than_he_has() -> void:
	var w := _war()
	_give(w, "B", 4)
	_herald(w)
	Peace.sign(w, "A", {"towns": Peace.towns(w, "A").map(func(t: Dictionary) -> int: return int(t.i)) + [int(w.state.capA)], "tribute": true, "hostages": true, "oath": true})
	assert_lte(Peace.cost(w, "A", w.state.peace.terms), Peace.budget(w, "A"))
	assert_false(int(w.state.capA) in w.state.peace.terms.towns)
	assert_eq(w.cap_town("A").side, "A")

## a crushing win still leaves something you want on the table, and a narrow one pays for about a third of it
func test_the_table_always_holds_more_than_you_can_pay_for() -> void:
	for side: String in ["A", "B"]:
		var w := _war()
		_give(w, "B" if side == "A" else "A", 4)
		var loser := "B" if side == "A" else "A"
		for x: Array in [[100, 0], [60, 0], [12, 0], [90, 40]]:
			w.state.will[side] = x[0]; w.state.will[loser] = x[1]
			var all := Peace.table(w, side)
			var n := Peace.budget(w, side)
			assert_lte(n, all - 2 * Peace.TOWN, str(x))
			assert_eq(n % 5, 0)
			if x[0] == 100: assert_gte(n, all * 0.7)
			if x[0] == 12: assert_between(float(n), all * 0.25, all * 0.45)
		assert_gt(Peace.table(w, side), 0)

func test_nothing_is_signed_that_nobody_offered() -> void:
	var w := _war()
	Peace.sign(w, "A", {"towns": [], "tribute": true})
	Peace.refuse(w)
	assert_eq([w.state.why, w.state.peace.refused, w.battle.over], ["", 0, false])

## at 0 the war is over at once and the table waits for you. A save made there comes back to it
func test_the_table_waits_through_a_save() -> void:
	var w := _war()
	_give(w, "B", 4)
	assert_false(Peace.owed(w))
	w.state.will.B = 0
	w.battle.check_end()
	assert_true(w.battle.over)
	assert_true(Peace.owed(w))
	w = _again(w)
	assert_true(w.battle.over and w.battle.won)
	assert_true(Peace.owed(w))
	Peace.sign(w, "A", {"towns": [int(w.state.capB)], "tribute": true, "hostages": true})
	assert_false(Peace.owed(w))
	assert_eq(w.state.peace.terms, {"towns": [int(w.state.capB)], "tribute": true, "hostages": true, "oath": false})
	assert_eq(w.state.why, "signed")

# ------------------------------------------------------------------ asking him

func test_you_can_ask_when_you_are_losing() -> void:
	var w := _war("rom", "car")
	assert_ne(Peace.can_ask(w), "")
	w.state.will.A = 60
	assert_ne(Peace.can_ask(w), "", "under 60 and not at it")
	w.state.will.A = 40
	assert_eq(Peace.can_ask(w), "")
	w.state.scheme.merge({"kind": "cut", "stage": "march", "due": w.battle.turn + 2}, true)
	assert_ne(Peace.can_ask(w), "", "he's nearly there")
	assert_eq(Peace.ask(w), {})
	w.state.scheme.due = w.battle.turn + 3
	assert_eq(Peace.can_ask(w), "")
	var mine: Array = _give(w, "A", 5)
	var worths: Array = mine.map(func(t: Dictionary) -> int: return w.town_worth("B", t))
	worths.sort()
	var terms := Peace.ask(w)
	assert_true(terms.tribute, "Hamilcar takes his silver first")
	assert_eq(terms.towns.size(), mini(5, (Peace.budget(w, "B") - Peace.TRIBUTE) / Peace.TOWN), "and then the best towns the rest will buy")
	assert_gte(w.town_worth("B", w.town_at(w.battle.map.cells[terms.towns[0]])), worths[-1] - 30)
	assert_eq([w.state.why, w.battle.over, w.battle.won], ["asked", true, false])
	assert_false(Peace.owed(w))
	assert_string_contains(w.battle.end_text, "You asked for peace")

func test_each_of_them_wants_something_else() -> void:
	for x: Array in [["car", "tribute"], ["rom", "hostages"], ["mac", "oath"], ["syr", ""]]:
		var w := _war("car" if x[0] != "car" else "rom", x[0])
		_give(w, "A", 2)
		w.state.will.A = 50
		var t := Peace.his_terms(w)
		for k: String in ["tribute", "hostages", "oath"]: assert_eq(t[k], k == x[1], "%s %s" % [x[0], k])
		assert_gte(t.towns.size(), 2)
		assert_lte(Peace.cost(w, "B", t), Peace.budget(w, "B"))

func test_everybody_has_something_to_say() -> void:
	for me: String in War.POWERS: for foe: String in War.POWERS:
		if me == foe: continue
		var w := _war(me, foe)
		var L := Peace.herald_lines(w)
		assert_eq([L.size(), L[0].c], [1, War.FAC[foe].boss])
		assert_ne(L[0].t, "")
		assert_eq(Peace.ask_lines(w)[0].c, "alexander" if me == "mac" else War.LEAD[me])
		if me != "mac": assert_false("story" in L[0].t, "only the king was a sailors' story")
	var w := _war("mac", "car")
	w.state.scheme.prize = {"kind": "starve", "targets": [int(w.state.towns[1].i)]}
	assert_string_contains(Peace.herald_lines(w)[1].t, w.state.towns[1].name)

# ------------------------------------------------------------------ a town for a truce

func test_which_towns_he_will_take() -> void:
	var w := _war()
	var mine: Array = _give(w, "A", 5)
	mine.sort_custom(func(a: Dictionary, z: Dictionary) -> bool: return w.town_worth("A", a) < w.town_worth("A", z))
	assert_ne(Peace.can_give(w, w.cap_town("A")), "")
	assert_ne(Peace.can_give(w, w.cap_town("B")), "")
	assert_ne(Peace.can_give(w, mine[0]), "", "not your worst")
	assert_eq(Peace.can_give(w, mine[-1]), "")
	w.state.scheme.merge({"kind": "cut", "stage": "prepare", "targets": [int(mine[0].i)]}, true)
	assert_eq(Peace.can_give(w, mine[0]), "", "unless it's the one he's after")

func test_a_truce_keeps_him_off_for_four_turns() -> void:
	var w := _war("car", "rom", 33)
	var b := w.battle
	var t: Dictionary = _give(w, "A", 1)[0]
	# their men and yours are nose to nose, one of his is in a town of yours and one of yours in the town you give him
	var mine: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
	var his: Array = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	var o := b.unit_at(w.cell(t))
	if o: b.remove_unit(o)
	b.place_unit(mine[0], w.cell(t))
	b.place_unit(his[0], w._spots(w.cell(t), 1)[0])
	var other: Dictionary = _give(w, "A", 1)[0]
	o = b.unit_at(w.cell(other))
	if o: b.remove_unit(o)
	other.siege = {"side": "B", "left": 2}
	b.place_unit(his[1], w.cell(other))
	w.state.will.B = 80
	assert_eq(Peace.can_give(w, t), "")
	Peace.give_up(w, t)
	assert_eq([t.side, t.of, w.state.will.B, w.state.peace.truce, w.state.peace.gave], ["B", "B", 85, 4, true])
	assert_eq(other.siege, {})
	assert_ne(b.hex_of(his[1]), w.cell(other))
	assert_ne(b.hex_of(mine[0]), w.cell(t), "your garrison marched out")
	assert_eq(T.invariants(b), [])
	assert_ne(Peace.can_give(w, other), "", "once a war")
	assert_true(Peace.truce(_again(w)))
	for i in 4:
		assert_true(Peace.truce(w), "turn %d" % i)
		var towns := w.towns_of("A").size()
		b.events.clear()
		b.end_player_turn()
		for e: Dictionary in b.events:
			if e.e != "clash": continue
			var x := b.unit_by_id(int(e.a))
			var y := b.unit_by_id(int(e.d))
			assert_true(x.side == "N" or y.side == "N", "nobody of his struck one of yours")
		assert_gte(w.towns_of("A").size(), towns)
	assert_false(Peace.truce(w), "and then it's over")
	assert_eq(w.state.will.A, 100, "nobody broke it, your men with standing orders included")

func test_you_break_it_by_striking_him_or_walking_in() -> void:
	for how: String in ["strike", "enter"]:
		var w := _war()
		var b := w.battle
		var t: Dictionary = _give(w, "A", 1)[0]
		Peace.give_up(w, t)
		b.auto = false      # a player may. The bot keeps its word (test_whole_war)
		var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and x.rng.y == 1)[0]
		if how == "strike":
			var e: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
			T.put_beside(b, u, b.hex_of(e))
			assert_true(e in b.targets_from(u, b.hex_of(u)), "you still can")
			b.attack(u, e)
		else:
			b.place_unit(u, w.cell(t))
			w.on_move(u, w.cell(t))
		assert_false(Peace.truce(w), how)
		assert_eq(w.state.will.A, 90, how)

# ------------------------------------------------------------------ the next war

func test_a_treaty_is_kept_and_used_once() -> void:
	assert_eq(Peace.treaty("car", "rom"), {})
	var w := _war("car", "rom")
	w.battle.auto = false       # the bot signs nothing that lasts
	var his: Array = _give(w, "B", 2)
	_herald(w)
	Peace.sign(w, "A", {"towns": [int(his[0].i)], "tribute": true, "hostages": true, "oath": false})
	var want := {"by": "car", "of": "rom", "towns": [his[0].name], "tribute": true, "hostages": true, "oath": false}
	assert_eq(Peace.treaty("rom", "car"), want, "whichever way round you ask")
	assert_eq(Peace.treaty("car", "syr"), {})
	assert_eq(Peace.take("car", "rom"), want)
	assert_eq(Peace.treaty("car", "rom"), {}, "used")
	var bot := _war("car", "rom")
	_herald(bot)
	Peace.sign(bot, "A", {"towns": [], "tribute": true})
	assert_eq(Peace.treaty("car", "rom"), {}, "a probe leaves nothing behind")

func test_the_next_war_opens_on_the_terms() -> void:
	var T1 := {"by": "car", "of": "rom", "towns": ["Akragas", "Messana"], "tribute": true, "hostages": true, "oath": true}
	var plain := War.create("car", "rom", "m", 1.0, 40).scenario as War
	var w := War.create("car", "rom", "m", 1.0, 40, "Menon", T1).scenario as War
	var paid := mini(150, plain.gold("B"))
	assert_eq([w.gold("A"), w.gold("B")], [plain.gold("A") + paid, plain.gold("B") - paid])
	var ak: Dictionary = w.state.towns.filter(func(t: Dictionary) -> bool: return t.name == "Akragas")[0]
	assert_eq(ak.fav, {"A": 60, "B": 0})
	assert_eq(int(w.bld(w.cap_town("B")).walls), 0, "his seat has its wall down")
	assert_eq(w.battle.side_units("B").size(), plain.battle.side_units("B").size() - 2, "no general and a company short")
	assert_eq(w.state.generalDown.B, -1)
	assert_eq(Peace.due(w, "hostages"), "A")
	assert_eq(Peace.due(plain, "hostages"), "")
	# the same treaty from the other side
	var o := War.create("rom", "car", "m", 1.0, 40, "Menon", T1).scenario as War
	assert_eq(Peace.due(o, "hostages"), "B")
	var b := o.battle
	b.auto = true
	assert_null(b.hero_of("A"))
	b.start()
	for n in [2, 3, 4]:
		assert_null(b.hero_of("A"), "turn %d" % b.turn)
		b.end_player_turn()
		assert_eq(b.turn, n)
	assert_not_null(b.hero_of("A"), "your general comes on turn 4")
	assert_eq(T.invariants(b), [])

func test_macedon_lands_without_its_general_if_he_swore() -> void:
	var w := War.create("syr", "mac", "m", 1.0, 41, "Menon", {"by": "syr", "of": "mac", "towns": [], "tribute": false, "hostages": false, "oath": true}).scenario as War
	assert_eq(w.battle.side_units("B").size(), War.ARMY.mac.size() - 1)
	assert_false(w.battle.side_units("B").any(func(u: Unit) -> bool: return u.boss != ""))
