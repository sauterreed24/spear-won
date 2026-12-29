extends GutTest
## The story with the king alive and with him dead: who speaks, what is never left empty, and what is kept
## back until Lilybaeum. Every spoken line is put together as the player would see it and read for the house rules.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}
const FLAGS := [{}, {"bostarSpared": 1, "elyAlly": 1, "agaHired": 1, "mercy": 1, "numidAlly": 1, "burned": 1, "bomilcarDeal": 1, "carthSpared": 1, "road_landing": 1},
	{"bostarExecuted": 1, "looted": 1, "agaBetrayed": 1, "sacked": 1, "numidAlly": 1, "fleetKept": 1, "bomilcarExposed": 1, "carthBurned": 1}]
const DEAD := {"kingDead": true}

var _bad := RegEx.create_from_string("[;:\u2014\u2013]")
var _fourteen := RegEx.create_from_string("(?i)fourteen|14th")

func _camp(ch: int, f: Dictionary, dead: bool) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	c.data.flags = f.duplicate()
	if dead:
		c.data.flags.kingDead = true
		King.of(c).alive = false
	return c

func _read(where: String, lines: Array, dead: bool) -> void:
	assert_gt(lines.size(), 0, where + " has something to say")
	for l: Dictionary in lines:
		assert_true(UIKit.CHARS.has(l.c), "%s: %s has a name" % [where, l.c])
		assert_true(l.c == "menon" or Portraits.LOOKS.has(l.c), "%s: %s has a face" % [where, l.c])
		assert_gt(str(l.t).length(), 2, where)
		assert_null(_bad.search(l.t), "%s: punctuation in \"%s\"" % [where, l.t])
		if dead:
			assert_ne(l.c, "alexander", "%s: \"%s\"" % [where, l.t])
			assert_false("Basileus" in l.t, "%s: nobody to call that: \"%s\"" % [where, l.t])

## every talk of the campaign in order, [[where, lines]]
func _all(f: Dictionary, dead: bool) -> Array:
	var out := []
	for key: String in KEYS:
		var ch: int = KEYS[key]
		if ch == 0 and dead: continue
		var c := _camp(ch, f, dead)
		if key == "eryxA": out.append(["eryx road", Story.eryx_lines(c.data.flags)])
		if key != "eryxB" and ch > 0: out.append([key + " evening", Story.interlude(Campaign.CHAPTERS[ch].id, c.data.flags)])
		out.append_array(_battle(key, c))
	return out

func _battle(key: String, c: Campaign, dies := false) -> Array:
	var out := []
	var sc := Chapters.make(key)
	var b := sc.build(c, 1.0, 5)
	b.auto = true
	out.append([key + " before", sc.intro_lines()])
	b.take_events()
	if dies: b.king.dead = true
	for t in range(1, 11):
		for side in ["A", "B"]: sc.on_turn(t, side)
	for ph in [1, 2]: sc.on_boss_phase(sc.boss, ph)
	for e: Dictionary in b.take_events(): if e.e == "say": out.append([key + " battle", e.lines])
	if sc.commit_line(sc.boss).size(): out.append([key + " commit", sc.commit_line(sc.boss)])
	var o := sc.outro()
	out.append([key + " after", o.lines])
	for i in maxi(1, o.options.size()):
		var res := sc.choose(i)
		if key != "eryxA" and key != "lily": out.append(["%s choice %d" % [key, i], res.lines])
	return out

func test_every_talk_with_the_king_alive() -> void:
	for f in FLAGS:
		var king := 0
		for x in _all(f, false):
			_read(x[0], x[1], false)
			for l in x[1]: if l.c == "alexander": king += 1
		assert_gt(king, 25, "he has plenty to say")

func test_every_talk_with_the_king_dead() -> void:
	for f in FLAGS:
		for x in _all(f, true): _read(x[0], x[1], true)

func test_he_dies_in_this_very_battle() -> void:
	for key: String in KEYS:
		var c := _camp(KEYS[key], FLAGS[1], false)
		for x in _battle(key, c, true).slice(1): _read(x[0], x[1], true)
		assert_false(c.data.flags.has("kingDead"), "the campaign hears of it when the battle is won")

## all the ways a battle can have gone, and the general on his feet or not when it was over
func test_what_is_said_about_how_it_went() -> void:
	const WHO := {"beach": "bostar", "eryxA": "ailymas", "eryxB": "entellos", "halycus": "gisgo", "lily": "hamilcar", "landing": "naravas", "tunis": "hanno", "byrsa": "hasdrubal"}
	for dead in [false, true]:
		for key: String in WHO:
			var c := _camp(KEYS[key], FLAGS[1], dead and KEYS[key] > 0)
			var sc := Chapters.make(key)
			sc.build(c, 1.0, 5)
			sc.battle.king.dead = dead
			var plain: int = sc.outro().lines.size()
			var said := {}
			for t in [{"broken": 1}, {"sprung": 2, "broken": 1}]:
				for g in ["taken", "away", "fell", "dead"]:
					sc.state.tale = Tale.fresh()
					sc.state.tale.merge(t, true)
					sc.state.general = g
					var l: Array = sc.outro().lines
					_read(key + " told", l, dead)
					assert_gt(l.size(), plain, key)
					if g == "dead" and Tale.FOUND.has(WHO[key]): assert_eq(l[0], Tale.FOUND[WHO[key]], key)
				said[Tale.after(sc, WHO[key])[0].t] = 1
			assert_eq(said.size(), 2, key)

func test_losing_to_a_plan_and_trying_again() -> void:
	for k: String in Plan.KINDS + [""]:
		_read("again " + k, Tale.AGAIN[k], true)
		if k != "": _read("lost " + k, Tale.LOST[k], true)
	var c := Campaign.create()
	var sc := Chapters.make("beach")
	var b := sc.build(c, 1.0, 5)
	var whole := sc.intro_lines()
	assert_eq(Tale.before(sc), whole, "the whole talk the first time")
	assert_eq(Tale.lost(b), [], "no plan went off, so nobody blames one")
	b.plan.kind = "hammer"
	Tale.note(b, "sprung")
	assert_eq(Tale.lost(b), Tale.LOST.hammer)
	Tale.remember(c, "beach", b)
	c.data.fails.beach = 1
	c = Campaign.from_json(c.to_json())
	var again := Chapters.make("beach")
	again.build(c, 1.0, 6)
	assert_eq(Tale.before(again), Tale.AGAIN.hammer)
	c.data.erase("beaten")
	assert_eq(Tale.before(again), Tale.AGAIN[""])
	for k: String in ["eryxA", "tunis"]:
		var w := Chapters.make(k)
		w.build(_camp(KEYS[k], {}, false), 1.0, 5)
		assert_eq(Tale.before(w).back().c, Rivals.WING[Campaign.CHAPTERS[KEYS[k]].id], "the marshal on the wing has the last word")

func test_the_marshals_on_the_last_beaten_army() -> void:
	for k: String in Tale.WAKE:
		for l in Tale.WAKE[k]: _read("wake " + k, l, true)
	var c := _camp(2, FLAGS[1], false)
	assert_eq(Tale.wake(c), [])
	Tale.keep(c, "go", 0, false)
	assert_eq(Tale.wake(c), [], "not until the next evening")
	c.data.ch = 3
	c = Campaign.from_json(c.to_json())
	assert_eq(Tale.wake(c), Tale.WAKE.go[0])
	var talk := Story.interlude("lily", c.data.flags, Tale.wake(c))
	assert_eq(talk[0], Tale.WAKE.go[0][0])
	Tale.keep(c, "go", 0, false)
	c.data.ch = 4
	assert_eq(Tale.wake(c), Tale.WAKE.go[1] + GamesTalk.OPIS, "the second time they say something else, and Seleucus has something to explain")
	Tale.keep(c, "ride", 0, false)
	c.data.ch = 5
	assert_eq(Tale.wake(c), Tale.WAKE.none[0])
	Tale.keep(c, "", 0, false)
	c.data.ch = 6
	assert_eq(Tale.wake(c), [], "nobody ran")

func test_the_fourteenth_man_is_kept_for_lilybaeum() -> void:
	for dead in [false, true]:
		for f in FLAGS:
			var told := false
			for x in _all(f, dead):
				for l in x[1]:
					if _fourteen.search(l.t):
						assert_true(told or x[0] == "lily after", "%s gives it away: %s" % [x[0], l.t])
						told = true
			assert_true(told, "and it is told there")
			for l in Story.act_one_end(f) + Story.act_two_end(f): assert_null(_fourteen.search(l))
	for page in Story.prologue("Menon"): for p in page.p: assert_null(_fourteen.search(p))
	for i in 8: assert_null(_fourteen.search(Story.coin_line(i, true)))
	assert_null(_fourteen.search(JSON.stringify(LibraryScreen.data())), "nor does the Library say it")
	for id in Story.NEWS_DEAD: assert_null(_fourteen.search(Story.news(id, DEAD)))
	# and nobody has written it into a chapter or a screen where it doesn't belong
	for dir in ["res://chapters", "res://view", "res://rules"]:
		for f in DirAccess.get_files_at(dir):
			# (what Seleucus says of it, on the crossing to Africa and after: test_games_talk.gd)
			if not f.ends_with(".gd") or f in ["lily.gd", "games_talk.gd"]: continue
			for line in FileAccess.get_file_as_string(dir + "/" + f).split("\n"):
				if line.strip_edges().begins_with("#") or not "\"" in line: continue
				assert_null(_fourteen.search(line.split("#")[0]), f + ": " + line.strip_edges())

## the Forks (ForksTalk): every scene with every choice, the king alive and dead, and whichever consul was taken
func test_what_is_said_at_the_forks() -> void:
	for dead in [false, true]:
		var f := DEAD.duplicate() if dead else {}
		for x in ForksTalk.all(f): _read("forks " + x[0], x[1], dead)
		_read("forks evening", Story.interlude("forks", {"kingDead": true, "kingMourned": 1} if dead else {}), dead)
		assert_between(ForksTalk.intro(f).size(), 6, 9)
		var kings := ForksTalk.all(f).filter(func(x: Array) -> bool: return x[1].any(func(l: Dictionary) -> bool: return l.c == "alexander"))
		assert_eq(kings.size() > 5, not dead)
		for i in 3:
			for l in ForksTalk.after(i, f, ["veturius"]): assert_false(l.c == "postumius" or "Spurius" in l.t or "Postumius" in l.t, "he got away: " + l.t)
			for l in ForksTalk.after(i, f, []): assert_false(l.c in ForksTalk.NAMES or "Consuls first" in l.t, l.t)
			assert_gt(ForksTalk.after(i, f, []).filter(func(l: Dictionary) -> bool: return l.c == "captain").size(), 0, "a tribune speaks for them")
		assert_eq(ForksTalk.after(0, {"lost_forks": 1}), [], "Craterus saw to it")
		# both of the old man's answers are heard before you choose, and what he thinks of the third
		var said := " ".join(ForksTalk.night(f).map(func(l: Dictionary) -> String: return l.t))
		for w: String in ["with their swords", "kill every one", "third way", "won't get you a friend"]: assert_string_contains(said, w)
	assert_eq(ForksTalk.options().size(), 3)
	assert_eq(ForksTalk.listed(["The Hastati", "Principes", "Principes", "The Triarii"]), "The Hastati, two companies of Principes and the Triarii")
	assert_eq(ForksTalk.listed(["A", "B", "C", "D", "E", "F", "G"]), "The A, the B, the C, the D, the E and two more")
	assert_eq(ForksTalk.listed(["Hastati", "Sp. Postumius"]), "The Hastati and Sp. Postumius")
	assert_eq(ForksTalk.listed([]), "")
	assert_eq(ForksTalk.stage_words(5), ForksTalk.STAGES[2])
	for n in 5: assert_string_contains(ForksTalk.objective(n), str(n) if n else "5")

## the map says what each choice has left waiting at Luceria
func test_what_the_forks_leave_waiting() -> void:
	var seen := {}
	for k in ["forksFreed", "forksKilled", "forksYoke", "lost_forks"]:
		var f := {k: 1}
		if k == "lost_forks": f.forksFreed = 1
		var t := Story.news("luceria", f)
		assert_string_contains(t, "Papirius")
		assert_null(_bad.search(t), t)
		seen[t] = 1
	assert_eq(seen.size(), 4)

## Luceria (LuceriaTalk): every scene with every choice, the king alive and dead, and whatever the Forks left
func test_what_is_said_at_luceria() -> void:
	for dead in [false, true]:
		for k in ["", "forksFreed", "forksKilled", "forksYoke", "lost_forks"]:
			var f := DEAD.duplicate() if dead else {}
			if k != "": f[k] = 1
			for x in LuceriaTalk.all(f): _read("luceria " + x[0], x[1], dead)
			_read("luceria evening", Story.interlude("luceria", f), dead)
			assert_between(LuceriaTalk.intro(f).size(), 6, 9)
			assert_eq(LuceriaTalk.intro(f).any(func(l: Dictionary) -> bool: return l.c == "alexander"), not dead)

## under Vesuvius (VesuviusTalk): the same, with whatever Luceria left
func test_what_is_said_under_vesuvius() -> void:
	for dead in [false, true]:
		for k in ["", "forksFreed", "forksKilled", "forksYoke", "papiriusOwes", "papiriusHeld", "fabiusJoined", "lost_luceria"]:
			var f := DEAD.duplicate() if dead else {}
			if k != "": f[k] = 1
			for x in VesuviusTalk.all(f): _read("vesuvius " + x[0], x[1], dead)
			_read("vesuvius evening", Story.interlude("vesuvius", f), dead)
			assert_between(VesuviusTalk.intro(f).size(), 4, 9)

## outside Rome (RomeTalk): the same, with whatever the road there left
func test_what_is_said_outside_rome() -> void:
	for dead in [false, true]:
		for k in ["", "forksFreed", "forksKilled", "forksYoke", "papiriusOwes", "papiriusHeld", "fabiusJoined", "deciusHome", "deciusKept", "lost_vesuvius"]:
			var f := DEAD.duplicate() if dead else {}
			if k != "": f[k] = 1
			for x in RomeTalk.all(f): _read("rome " + x[0], x[1], dead)
			_read("rome evening", Story.interlude("rome", f), dead)
			assert_between(RomeTalk.intro(f).size(), 6, 11)

## the Pillars: whoever is named there's an ending for him, and it knows about the king, Rome and Carthage
func test_how_it_ends() -> void:
	var seen := {}
	for dead in [false, true]:
		_read("pillars", Pillars.lines(DEAD if dead else {}), dead)
		for best: String in Rivals.IDS:
			var c := Campaign.create()
			c.data.ch = Campaign.CHAPTERS.size()
			for i in 3: c.data.rivals[best].wreaths.append({"ch": i, "why": ""})
			if dead: King.of(c).alive = false
			c.data.flags = {"romeFord": 3, "romeGate": 2, "carthSpared": 1, "haltBoys": 1}
			assert_eq(Pillars.names(c), [best, "menon", Pillars.NOBODY])
			assert_eq(Pillars.options(c).size(), 3)
			for k: String in Pillars.names(c):
				var l := Pillars.ending(c, k)
				assert_between(l.size(), 5, 7)
				seen[l[0]] = 1
				var t := "\n".join(l)
				assert_string_contains(t, "Rome has kept the treaty")
				assert_string_contains(t, "Carthage still sends")
				assert_eq("The king took one ship" in t, not dead)
				assert_null(_bad.search(t.replace("\n", " ")), t)
	assert_eq(seen.size(), 6, "four marshals, Menon with fewer wreaths, and nobody")
	var beaten := Campaign.create()
	beaten.data.flags = {"lost_rome": 1}
	assert_false("halts outside Rome" in "\n".join(Pillars.ending(beaten, Pillars.NOBODY)), "nobody halted anything")

func test_heard_swaps_and_drops() -> void:
	var l := [{"c": "alexander", "t": "a"}, {"c": "alexander", "t": "b", "dead": {"c": "ptolemy", "t": "c"}}, {"c": "menon", "t": "d", "dead": {}}, {"c": "menon", "t": "e"}]
	assert_eq(Story.heard(l, {}).size(), 4)
	var h := Story.heard(l, DEAD)
	assert_eq(h.map(func(x: Dictionary) -> String: return x.t), ["c", "e"])
	assert_eq(Story.heard(h, DEAD), h)

func test_the_marshals_stop_pretending_once() -> void:
	var f := DEAD.duplicate()
	var a := Story.eryx_lines(f)
	assert_true(a.any(func(l: Dictionary) -> bool: return l.c == "perdiccas"))
	assert_true(f.has("kingMourned"))
	assert_eq(Story.eryx_lines(f).size(), 3)
	assert_false(Story.interlude("eryx", f).any(func(l: Dictionary) -> bool: return "I'm talking" in l.t))
	assert_eq(Story.interlude("beach", DEAD.duplicate()), [], "nothing to say, so the talk waits")

func test_the_words_at_his_death() -> void:
	for x in [Story.eighth_before("Nikias"), Story.eighth_after("Nikias"), Story.eighth_field("Nikias"), Story.cut_down("Nikias"), Story.the_hour("Nikias", true), Story.the_hour("Nikias", false)]:
		_read("his death", x, false)
		for l in x: assert_false("{H}" in l.t)
	assert_eq(Story.eighth_before("Nikias")[0].t, "How many is this, Nikias?")
	assert_eq(Story.the_hour("x", true).filter(func(l: Dictionary) -> bool: return l.has("hour")).size(), 1)

func test_the_coins() -> void:
	var seen := {}
	for i in 8:
		seen[Story.coin_line(i, true)] = 1
		assert_gt(Story.coin_line(i, false).length(), 10)
	assert_eq(seen.size(), 8)
	assert_true(Story.coin_line(6, true).begins_with("Six."))
	assert_true(Story.coin_line(7, true).begins_with("The doctor"))

func test_the_endings_change() -> void:
	for f: Dictionary in FLAGS:
		var g := f.duplicate(); g.kingDead = true
		assert_ne(Story.act_one_end(f)[0], Story.act_one_end(g)[0])
		var a := "\n".join(Story.act_two_end(f)); var d := "\n".join(Story.act_two_end(g))
		assert_true("name his heir" in a)
		assert_true("Arrhidaeus" in d)
		assert_true("Ptolemy has the king" in d, "he hasn't left with him")
		for t in [a, d]: assert_true("sails for Italy" in t and "Pillars of Heracles" in t)
		assert_false("Arrhidaeus" in a)
		assert_ne(Story.news("eryx", g), Story.news("eryx", f))
