extends GutTest
## What people say in War (rules/war_talk.gd): everyone has something for his own moments, nobody repeats himself, the king
## talks only at his own table, and it all reads like the rest of the game.

const FIELD := ["canvas", "cut", "starve", "coast", "bleed", "their_army", "our_army", "their_general", "their_general_taken", "our_general", "our_general_taken",
	"wind_ours", "wind_his", "weary", "give", "seat", "court", "fall_spare", "fall_sack", "fall_free"]
const HIS := ["beaten", "beat", "burned", "burns", "met", "held", "robbed", "untaken", "off", "off_trap"]
const TABLE := ["herald", "sign", "signed", "refuse", "ask", "his_terms", "officer", "where", "next"]
const ARGS := {"town": "Henna", "towns": ["Henna", "Gela"], "kind": "cut"}

func before_each() -> void: WarTalk.from = 0
func after_each() -> void: WarTalk.from = 0; Landing.by_itself = true

func _war(pfac := "mac", foe := "car") -> War:
	var b := War.create(pfac, foe, "m", 1.0, 11)
	b.start()
	b.events.clear()
	return b.scenario as War

func _words(w: War) -> Array: return w.battle.events.filter(func(e: Dictionary) -> bool: return e.e == "word")

func test_every_moment_has_a_line_for_everybody() -> void:
	for me: String in War.POWERS: for foe: String in War.POWERS:
		if me == foe: continue
		var w := _war(me, foe)
		for m: String in FIELD + HIS + TABLE:
			var l := WarTalk.line(w, m, ARGS)
			assert_true(l.has("c") and l.has("t") and l.get("t", "") != "", "%s against %s: %s" % [me, foe, m])
			assert_false("{" in l.t or "%" in l.t, l.t)
		assert_eq(WarTalk.line(w, "gift", {"town": "Henna"}).c, WarTalk.lead(w))
		assert_eq(WarTalk.line(w, "spear").is_empty(), me != "mac")
		assert_eq(WarTalk.line(w, "heads").is_empty(), me != "mac")

func test_the_designs_own_lines_come_first() -> void:
	var w := _war()
	assert_eq(WarTalk.line(w, "canvas", {"town": "Gela"}).t, "He's got something under canvas at Gela. Send a rider and we'll know.")
	assert_eq(WarTalk.line(w, "met").t, "That was the Council's money lying out there.")
	assert_eq(WarTalk.line(w, "spear").t, "I did this at Troy, from the boat. Tell them to stand back.")
	assert_eq(WarTalk.line(w, "heads").t, "Mind your heads!")
	assert_eq(WarTalk.line(w, "ask").t, "I turned back once for a river. I can do it for you.")

func test_nobody_repeats_himself_and_the_next_war_starts_further_on() -> void:
	var w := _war()
	var heard := []
	for i in 3:
		heard.append(WarTalk.line(w, "cut").t)
		assert_eq(WarTalk.line(w, "cut").t, heard[-1], "asked twice on one turn it's the same line")
		w.battle.turn += 1
	assert_eq([heard[0] != heard[1], heard[1] != heard[2]], [true, true])
	WarTalk.from = 1
	assert_ne(WarTalk.line(_war(), "cut").t, heard[0])

func test_starting_a_war_is_counted() -> void:
	var was := WarTalk.path
	WarTalk.path = "user://war-talk-test.json"
	WarTalk.another_war()
	assert_eq(WarTalk.from, 0)
	WarTalk.another_war()
	assert_eq(WarTalk.from, 1)
	DirAccess.remove_absolute(WarTalk.path)
	WarTalk.path = was

func test_every_town_has_its_own_and_says_it_once() -> void:
	var names := {}
	for x: Array in [["mac", "car", "l"], ["rom", "syr", "l"], ["mac", "car", "m"], ["mac", "car", "s"]]:
		var w := War.create(x[0], x[1], x[2], 1.0, 5).scenario as War
		for t: Dictionary in w.state.towns: if t.name in War.SEAT.values() or not t.cap: names[t.name] = true
	for n: String in names: assert_true(WarTalk.GIFT.has(n), n)
	var w2 := _war()
	assert_true(WarTalk.say(w2, "gift", {"town": "Henna"}))
	w2.battle.turn += 1
	assert_false(WarTalk.say(w2, "gift", {"town": "Henna"}))

func test_two_lines_a_turn_from_each_side_and_a_gift_waits_its_turn() -> void:
	var w := _war()
	assert_true(WarTalk.say(w, "their_army"))
	assert_false(WarTalk.say(w, "gift", {"town": "Gela"}), "there was something better to say")
	assert_true(WarTalk.say(w, "their_general"))
	assert_false(WarTalk.say(w, "canvas", {"town": "Gela"}))
	assert_true(WarTalk.say(w, "met"), "he has his own")
	w.battle.turn += 1
	assert_true(WarTalk.say(w, "gift", {"town": "Gela"}))

func test_it_is_said_by_somebody_who_is_there() -> void:
	var w := _war()
	var b := w.battle
	WarTalk.say(w, "canvas", {"town": "Gela"})
	WarTalk.say(w, "met")
	for e: Dictionary in _words(w): assert_not_null(b.unit_by_id(e.id))
	assert_eq(_words(w).map(func(e: Dictionary) -> String: return e.c), ["menon", "hamilcar"])
	b.turn += 1
	b.remove_unit(b.hero_of("A"))
	b.events.clear()
	WarTalk.say(w, "cut")
	assert_eq(_words(w)[0].c, "captain", "with Menon away one of the captains says it")

func test_the_king_never_talks_on_the_field() -> void:
	var w := _war()
	for m: String in FIELD + HIS + ["heads", "sails"]: assert_ne(WarTalk.line(w, m, ARGS).get("c", ""), "alexander", m)
	for m: String in ["spear", "officer", "sign", "refuse", "ask"]: assert_eq(WarTalk.line(w, m).c, "alexander", m)
	assert_true(WarTalk.line(w, "had").is_empty(), "nothing of his came off")

func test_the_things_that_happen_are_spoken_of() -> void:
	var w := _war()
	var b := w.battle
	w.state.wind.B.used = true
	Will.turn(w, "B")
	b.turn = Will.WEARY
	Will.turn(w, "A")
	w._lost(w.cap_town("B"), "B")
	assert_eq(_words(w).size(), 3)
	b.turn += 1; b.events.clear()
	w.state.scheme.merge({"kind": "bleed", "stage": "march", "base": int(w.state.towns[0].i), "sprung": 0}, true)
	Scheme._ruin(w, "held")
	assert_true(_words(w)[0].text in WarTalk.HIS.hamilcar.untaken)
	b.turn += 1; b.events.clear()
	b.die(b.units.filter(func(u: Unit) -> bool: return u.boss != "" and u.side == "B")[0], null)
	assert_eq(b.events.filter(func(e: Dictionary) -> bool: return e.e == "banner").size(), 1, "carried off once")
	assert_eq(_words(w).size(), 1)

func test_a_save_keeps_what_has_been_said() -> void:
	var w := _war()
	WarTalk.from = 3
	WarTalk.line(w, "cut")
	WarTalk.say(w, "gift", {"town": "Gela"})
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	var w2 := b.scenario as War
	assert_eq(w2.state.talk, w.state.talk)
	b.turn += 1
	w.battle.turn += 1
	assert_eq(WarTalk.line(w2, "cut").t, WarTalk.line(w, "cut").t)

func test_they_read_like_speech() -> void:
	var seen := {}
	for x: Array in WarTalk.all():
		var t: String = x[2]
		assert_false(";" in t or ":" in t or "\u2014" in t or "\u2013" in t or "%" in t, t)
		assert_lte(t.length(), 100, t)
		assert_false(seen.has(t), "said twice: " + t)
		seen[t] = true
	for m: String in WarTalk.OURS: for who: String in WarTalk.OURS[m]: assert_gte(WarTalk.OURS[m][who].size(), 2, m)
	for who: String in WarTalk.HIS:
		for m: String in HIS + ["herald", "signed", "his_terms"]: assert_eq(WarTalk.HIS[who][m].size(), 3, who + " " + m)

func test_the_sounds_are_there() -> void:
	for n: String in WarSound.ALL: assert_true(ResourceLoader.exists(Audio.DIR + "sfx/%s.ogg" % n), n)

func test_the_first_days_bring_word_from_everybody_once() -> void:
	var w := _war()
	var b := w.battle
	WarTalk.morning(w)
	assert_eq(_words(w).size(), 0, "nobody writes on the first morning")
	var got := []
	for turn in range(2, 11):
		b.turn = turn
		if turn == 4:
			var t: Dictionary = w.state.towns.filter(func(x: Dictionary) -> bool: return x.side == "N")[0]
			t.side = "A"
		if turn == 6:
			w.state.scheme.merge({"kind": "cut", "stage": "prepare", "base": int(w.cap_town("B").i), "seen": false}, true)
			w.state.talk.canvas = [0, 5]
		if turn == 7:
			var mine := b.hero_of("A")
			var his: Unit = b.side_units("B")[0]
			var c := b.free_near(b.hex_of(mine))
			his.q = c.q; his.r = c.r
		b.events.clear()
		WarTalk.morning(w)
		var said := _words(w)
		assert_lte(said.size(), 1, "one a morning")
		for e: Dictionary in said:
			got.append([turn, e.c])
			assert_false("{" in e.text, e.text)
			assert_true(" sends word. " in e.text, e.text)
			assert_true(b.unit_by_id(e.id).side == "A", "it reaches you, nobody is on the field")
	assert_eq(got, [[2, "alexander"], [4, "ptolemy"], [6, "ptolemy"], [7, "hamilcar"], [8, "hamilcar"]])
	b = Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	b.turn = 11
	b.events.clear()
	WarTalk.morning(b.scenario)
	assert_eq(_words(b.scenario).size(), 0, "a save remembers what has been said")

func test_the_first_days_leave_a_busy_morning_alone() -> void:
	var w := _war()
	w.battle.turn = 2
	WarTalk.say(w, "their_army")
	w.battle.events.clear()
	WarTalk.morning(w)
	assert_eq(_words(w).size(), 0)
	w = _war("rom", "syr")
	w.battle.turn = 8
	WarTalk.morning(w)
	assert_eq(_words(w)[0].c, "sosistratus", "against anybody else it's the man you are fighting")
	w = _war()
	w.battle.turn = 30
	WarTalk.morning(w)
	assert_eq(_words(w).size(), 0, "an old war isn't introduced again")
