extends GutTest
## What is said about the Funeral Games: every key the rules can ask for has words behind it, every line keeps the house
## rules, nobody but the king speaks for the king, and what Seleucus did at Opis is kept back until it's told.

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6}
const THREE := ["wing", "saved", "robbed", "borrowed", "ran", "left", "asks", "agreed", "refused", "gives", "shouted", "gift", "passed", "fair", "minds", "rear", "credit"]
const ONCE := ["kept", "told"]

var _ban := RegEx.create_from_string("(?i)\\b(testament|tapestry|delv(e|es|ed|ing)|crucial(ly)?|strong(er|est|ly)?|unleash(es|ed|ing)?|forg(e|es|ed|ing)|echo(es|ed|ing)?|whisper(s|ed|ing)?|journey(s|ed)?|legacy|legacies|quietly|truly|sir)\\b")
var _marks := RegEx.create_from_string("[;:\u2014\u2013{}]")
var _notjust := RegEx.create_from_string("(?i)\\bnot (just|only|merely)\\b[^.!?]*\\bbut\\b")
## a hint of the man he left in the ranks
var _hint := RegEx.create_from_string("(?i)thirteen|fourteen|ringleader|mutin|one man short|one short|one more man")

func _camp(ch: int, dead := false) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	c.data.wears = "menon"
	if dead:
		c.data.flags.kingDead = true
		King.of(c).alive = false
	return c

func _battle(key: String, c: Campaign) -> Battle:
	var b := Chapters.make(key).build(c, 1.0, 5)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _good(where: String, l: Dictionary, dead := false) -> void:
	assert_true(l.has("c") and l.has("t"), "%s: nothing to say" % where)
	if not l.has("t"): return
	var face: String = l.c.get_slice("|", 0)
	assert_true(UIKit.CHARS.has(face), "%s: %s has a name" % [where, l.c])
	assert_true(face == "menon" or Portraits.LOOKS.has(face), "%s: %s has a face" % [where, l.c])
	assert_null(_marks.search(l.t.replace("{H}", "Menon")), "%s: \"%s\"" % [where, l.t])
	if dead: assert_ne(l.c, "alexander", where)

func test_the_house_voice() -> void:
	var said := {}
	for x: Array in GamesTalk.all():
		var t: String = x[2].replace("{H}", "Menon")
		assert_null(_marks.search(t), "%s: marks: %s" % [x[0], t])
		assert_null(_ban.search(t), "%s: a word we don't use: %s" % [x[0], t])
		assert_null(_notjust.search(t), "%s: %s" % [x[0], t])
		assert_false("Basileus" in t, "%s: he may be dead: %s" % [x[0], t])
		assert_false(said.has(t) and said[t] != x[0].trim_suffix(" dead"), "said twice: %s" % t)
		said[t] = x[0].trim_suffix(" dead")
	assert_gt(said.size(), 400)
	gut.p("%d different lines" % said.size())

func test_every_man_has_every_line() -> void:
	for id: String in Rivals.IDS:
		for m: String in THREE + ONCE:
			var l: Array = GamesTalk.MEN[id].get(m, [])
			assert_gte(l.size(), 1 if m in ONCE else 3, "%s %s" % [id, m])
		assert_gte(GamesTalk.SECRETS[id].size(), 3, id)
		assert_true(GamesTalk.ABOUT.has(id) and GamesTalk.TITLES.has(id) and GamesTalk.HEIR.has(id), id)
		for d: Dictionary in [GamesTalk.MEN[id]]: for m: String in d: assert_true(m in THREE + ONCE + ["came", "loose", "sold", "paid", "broke"], "%s is a moment somebody asks for" % m)
	assert_eq(GamesTalk.MEN.ptolemy.came.size(), 3)
	assert_eq(GamesTalk.MEN.seleucus.loose.size(), 3)
	assert_true(GamesTalk.HEIR.has("menon"))
	for key: String in AT:
		for side in ["his", "mine"]: assert_eq(GamesTalk.JUDGE[key][side].size(), 2, key)

## the marshal who has the wing twice doesn't say the same thing twice, and a second try has something new
func test_nobody_repeats_himself() -> void:
	for m: String in THREE:
		var seen := {}
		for ch in [1, 4, 6]: seen[GamesTalk.line(_same(ch), m, "ptolemy").t] = 1
		assert_eq(seen.size(), 3, "ptolemy " + m)
		for x: Array in [["craterus", [2, 6]], ["perdiccas", [3, 6]], ["seleucus", [5, 6]]]:
			var two := {}
			for ch: int in x[1]: two[GamesTalk.line(_same(ch), m, x[0]).t] = 1
			assert_eq(two.size(), 2, "%s %s" % [x[0], m])
	var c := _same(2)
	var first: String = GamesTalk.line(c, "wing", "craterus").t
	assert_eq(GamesTalk.line(c, "wing", "craterus").t, first, "asked again it's the same line")
	c.data.fails.halycus = 1
	assert_ne(GamesTalk.line(c, "wing", "craterus").t, first)

var _one: Campaign
func _same(ch: int) -> Campaign:
	if _one == null: _one = Campaign.create()
	_one.data.ch = ch
	return _one

func test_the_page_and_the_shout() -> void:
	var seen := {}
	for dead in [false, true]:
		for key: String in AT:
			for won in [0, 3]:
				var c := _camp(AT[key], dead)
				if won: c.data.menon_wreaths = [{"ch": 0, "why": ""}, {"ch": 1, "why": ""}]
				var b := _battle(key, c)
				var h := b.hero_of("A")
				h.leaves += won
				if won: Rivals.of(b).log.append({"w": "mine", "id": h.id, "of": "Gisgo", "n": 3})
				else: Rivals._leaf(b, Rivals.men(b)[0], 1, "Libyans")
				Rivals.of(b).left = true
				var page := Rivals.settle(c, b)
				assert_eq(page.earned == "menon", won > 0, key)
				var l := Story.heard(GamesTalk.judgement(c, b, page), Story.now(b.scenario))
				assert_eq(l[0].c, "perdiccas" if dead else "alexander", key)
				assert_eq(l.size(), 3 if key == "byrsa" else 2, "%s, with a word from the man you left to it" % key)
				if won: assert_string_contains(l[0].t, "You had Gisgo yourself.")
				if won: assert_false("My men" in l[0].t or "I had Gisgo" in l[0].t)
				for x in l: _good(key + " page", x, dead)
				seen[l[0].t] = 1
				for o: Dictionary in page.options:
					var s := Story.heard(GamesTalk.shouted(c, b, page, o.k), Story.now(b.scenario))
					assert_gte(s.size(), 2, "%s %s" % [key, o.k])
					assert_eq(s[0].c, "menon")
					for x in s: _good("%s shout %s" % [key, o.k], x, dead)
	assert_eq(seen.size(), 28, "a different one for every battle, winner and king")

func test_the_reason_is_what_happened() -> void:
	var c := _camp(2)
	var b := _battle("halycus", c)
	var r := Rivals.of(b)
	var u := Rivals.men(b)[0]
	assert_string_contains(GamesTalk.judgement(c, b, Rivals.settle(c, b))[0].t, "nothing down for" if GamesTalk._at(c, "none", 2) else "worth counting")
	for i in 3: Rivals._leaf(b, u, 1, "Libyan Spearmen")
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b)), "He broke three of them.")
	Rivals._leaf(b, u, 3, "Gisgo")
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b)), "He had Gisgo himself.")
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b), true), "I had Gisgo myself.")
	var mine: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return Rivals.yours(o) and not o.hero)[0]
	for i in 6: Rivals._leaf(b, mine, 1, "Chariots")
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b)), GamesTalk.REASONS.tie)
	Rivals._leaf(b, mine, 1, "Chariots")
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b)), "Your %s broke seven of them." % mine.name)
	# Ptolemy starts at one
	c = _camp(4)
	b = _battle("landing", c)
	assert_eq(GamesTalk.reason(b, Rivals.settle(c, b)), GamesTalk.REASONS.start)

func test_what_is_said_on_the_field() -> void:
	var c := _camp(3)
	var b := _battle("lily", c)
	assert_true(Rivals.borrow(b))
	var w := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "word")
	assert_eq(w.size(), 1)
	assert_eq(w[0].c, "perdiccas")
	assert_true(b.unit_by_id(w[0].id) in Rivals.men(b))
	assert_false(GamesTalk.say(b, "craterus", "saved"), "he isn't here")
	for u in Rivals.men(b): u.routed = true
	assert_false(GamesTalk.say(b, "perdiccas", "ran"), "nobody left to say it")

func test_the_bone_from_opis_is_kept_back() -> void:
	for x: Array in GamesTalk.all():
		if not x[0].begins_with("opis"): assert_null(_hint.search(x[2]), "%s gives it away: %s" % [x[0], x[2]])
	for ch in range(1, 4):
		var c := _camp(ch)
		assert_eq(GamesTalk.evening(c), [])
		assert_eq(GamesTalk.opis_card(c), GamesTalk.OPIS_CARD)
		assert_eq(GamesTalk.told(c), [])
	var c := _camp(4)
	assert_eq(GamesTalk.told(c), [], "not before he's said it")
	assert_eq(GamesTalk.evening(c), GamesTalk.OPIS)
	assert_true(GamesTalk.OPIS in [Tale.wake(c)])
	c.data.flags.int_landing = 1
	assert_eq(GamesTalk.told(c), ["opis"])
	assert_eq(GamesTalk.opis_card(c), GamesTalk.OPIS_CARD_TOLD)
	c.data.ch = 5
	c = Campaign.from_json(c.to_json())
	assert_eq(GamesTalk.ask(c), GamesTalk.OPIS_CALL)
	c.data.rivals.seleucus.since = 3
	assert_eq(GamesTalk.ask(c).size(), 1, "any other debt is only a debt")
	assert_eq(GamesTalk.opis_card(c), "")

func test_the_locked_pages() -> void:
	var c := _camp(3)
	c.data.rivals.perdiccas.told = 3
	assert_eq(GamesTalk.told(c), ["letter"])
	var locks := {}
	for e: Dictionary in LibraryScreen.data().entries: for m: Dictionary in e.get("more", []): locks[m.k] = e.id
	assert_eq(locks, {"letter": "perdiccas", "opis": "opis"})
	for id in ["craterus", "seleucus", "funeralgames", "knucklebone", "rearguard", "ransom"]: assert_false(LibraryScreen.entry(id).is_empty(), id)
	# what is on the open pages gives neither away
	for e: Dictionary in LibraryScreen.data().entries:
		if e.id == "opis" or not e.id in ["seleucus", "craterus", "knucklebone", "funeralgames", "menon", "hypaspists"]: continue
		assert_null(RegEx.create_from_string("(?i)one more man|one man short|sealed").search(e.b + e.h + e.a + e.pl), e.id)
	var lib := LibraryScreen.new("perdiccas")
	LibraryScreen.told = []
	add_child_autofree(lib)
	var shut := lib._article.get_child_count()
	LibraryScreen.told = ["letter"]
	lib._open("perdiccas")
	await wait_physics_frames(2)
	assert_eq(lib._article.get_child_count(), shut + 1)
	LibraryScreen.told = []

func test_the_enemy_captains() -> void:
	var c := _camp(3)
	for id: String in GamesTalk.CAPTAINS.keys() + ["Bodashtart"]:
		for k: String in GamesTalk.SCARS.keys():
			for tricks in [[k], ["flank", "missile"]]:
				var l := GamesTalk.captain(c, {"id": id, "name": id, "tricks": tricks, "last": k, "by": "craterus"}, "back")
				assert_gt(l.t.length(), 10, id)
				assert_true("|" in l.c, "with a scar to show for it")
		for m in ["meet", "away", "taken"]: assert_gt(GamesTalk.captain(c, {"id": id, "name": id, "tricks": []}, m).t.length(), 10)
	assert_eq(GamesTalk.captain(c, {"id": "x", "tricks": ["grudge"], "last": "grudge", "by": "menon"}, "back").t, GamesTalk.CAPTAIN_ANY.menon[0])
	assert_eq(GamesTalk.face("himilco", ["flank", "missile"]), "himilco|45")
	assert_ne(Portraits.svg("himilco"), Portraits.svg("himilco|4"))
	assert_ne(Portraits.svg("himilco|4"), Portraits.svg("himilco|45"))
	assert_eq(UIKit.char_name("himilco|45", ""), "Himilco")

func test_the_retreat() -> void:
	for dead in [false, true]:
		for key: String in AT:
			if key == "byrsa": continue
			var c := _camp(AT[key], dead)
			var w: String = Rivals.WING[Campaign.CHAPTERS[AT[key]].id]
			for l in GamesTalk.sounded(c) + GamesTalk.sounded(c, w) + Story.heard(GamesTalk.credit(c, w), c.data.flags): _good(key + " retreat", l, dead)
			for f: String in GamesTalk.FATES: _good(f, GamesTalk.rear(c, f, "The Pikes", "Nikias"))
		var c := _camp(3, dead)
		var sc := Chapters.make("lily")
		sc.build(c, 1.0, 5)
		var l := GamesTalk.kneel(sc)
		assert_eq(l.size(), 5)
		assert_string_contains(l[0].t, "kneel")
		assert_false(l.any(func(x: Dictionary) -> bool: return x.c == "hamilcar"))
	assert_eq(GamesTalk.price(""), "The war goes on. Perdiccas takes the credit.")

func test_the_supper_says_what_the_wreath_does() -> void:
	for dead in [false, true]:
		var c := _camp(1, dead)
		var l := Story.interlude("eryx", c.data.flags)
		var who := {}
		for x in l: who[x.c] = 1; _good("supper", x, dead)
		for id: String in Rivals.IDS: assert_true(who.has(id), "%s is at the table" % id)
		var all := " ".join(l.map(func(x: Dictionary) -> String: return x.t))
		for w in ["wreath", "the wing", "picks the road", "a place in the line", "half a knucklebone"]: assert_string_contains(all, w)

## you'd promised the day to Ptolemy and another man has the wing: Ptolemy thanks you, and the king names the man who earned it
func test_a_promise_kept_in_front_of_another_man() -> void:
	for earned: String in ["menon", "craterus"]:
		for dead in 2:
			var c := _camp(2, dead == 1)
			var b := _battle("halycus", c)
			var page := {"on": true, "who": "craterus", "earned": earned, "promised": true, "final": false, "his": 3, "mine": 3, "says": earned}
			var l := Story.heard(GamesTalk.shouted(c, b, page, "ptolemy"), Story.now(b.scenario))
			assert_eq(l[-1].c, "ptolemy")
			assert_true(l[-1].t in GamesTalk.MEN.ptolemy.paid)
			assert_eq(l.any(func(x: Dictionary) -> bool: return x.c == "craterus"), earned == "craterus")
			if earned == "craterus": assert_false(l.any(func(x: Dictionary) -> bool: return "yours, {H}" in x.t), "it wasn't yours to give")
			for x: Dictionary in l: _good("promise " + earned, x, dead == 1)

func test_an_ally_isnt_yours() -> void:
	var c := _camp(1)
	var b := _battle("eryxA", c)
	for u in b.units: u.leaves = 0
	var a: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return u.ally and u.wing == "" and not u.king)[0]
	a.leaves = 2
	Rivals.of(b).log = [{"n": 1, "id": a.id, "of": "Riders"}, {"n": 1, "id": a.id, "of": "Numidians"}]
	var r := GamesTalk.reason(b, {"on": true, "who": Rivals.of(b).who, "earned": "menon", "his": 0, "mine": 2})
	assert_eq(r, "%s broke two of them." % a.name)

# ------------------------------------------------------------------ a man you've wronged

func test_a_marshal_you_wronged_says_so_once_before_anything_else() -> void:
	for id: String in Rivals.IDS:
		for how: String in ["passed", "robbed", "left", "refused", "broke"]:
			assert_true(GamesTalk.SORE[id].has(how), "%s %s" % [id, how])
		var c := _camp(3)
		c.data.flags["sore_" + id] = {"how": "passed", "said": ""}
		c.data = JSON.parse_string(JSON.stringify(c.data))
		var l := GamesTalk.lines(c, "secret", id)
		assert_eq(l[0].t, GamesTalk.SORE[id].passed, id)
		assert_true(str(l[1].t).begins_with(GamesTalk.STILL[id][1]), "and what he came to tell you follows on from it: " + str(l[1].t))
		c.data.ch = 4
		assert_false(str(GamesTalk.lines(c, "secret", id)[0].t) == GamesTalk.SORE[id].passed, "once")

func test_what_he_has_against_you_is_what_you_did() -> void:
	var c := _camp(2)
	var b := _battle("halycus", c)
	var who: String = Rivals.of(b).who
	var page := {"on": true, "who": who, "earned": who, "says": who, "final": false, "promised": false}
	GamesTalk.remember(c, b, page, "menon")
	assert_eq(c.data.flags["sore_" + who].how, "passed")
	GamesTalk.remember(c, b, page, who)
	assert_false(c.data.flags.has("sore_" + who), "you shouted him, so it's forgotten")
	Rivals.of(b).left = true
	GamesTalk.remember(c, b, {})
	assert_eq(c.data.flags["sore_" + who].how, "left", "a retreat doesn't wipe it out")

func test_a_promise_broken_to_any_of_them() -> void:
	var c := _camp(2)
	var b := _battle("halycus", c)
	for to: String in Rivals.IDS:
		var page := {"on": true, "who": Rivals.of(b).who, "earned": "menon", "says": "menon", "final": false, "promised": to}
		var said := GamesTalk.shouted(c, b, page, "menon")
		assert_eq(said.size(), 3, to)
		assert_eq([said[1].c, said[2].c], ["alexander", to])
		assert_true(said[2].t in GamesTalk.MEN[to].broke)
		for l: Dictionary in said: _good("broke " + to, l)
		for l: Dictionary in Story.heard(said, {"kingDead": true}): _good("broke " + to, l, true)
		GamesTalk.remember(c, b, page, "menon")
		assert_eq(c.data.flags["sore_" + to].how, "broke")

# ------------------------------------------------------------------ the king is struck down

func test_the_king_struck_down_is_spoken_of_with_what_it_cost() -> void:
	for ch in [1, 2, 3, 5]:
		var c := _camp(ch)
		var b := _battle(["", "eryxB", "halycus", "lily", "landing", "tunis"][ch], c)
		assert_eq(Tale.struck(c), 0)
		b.king.out = true
		Tale.mark(c, b)
		c.data = JSON.parse_string(JSON.stringify(c.data))
		c.data.ch = ch + 1
		assert_eq(Tale.struck(c), King.HURT)
		var l := Tale.struck_lines(c)
		assert_gte(l.size(), 3)
		assert_true(" ".join(l.map(func(x: Dictionary) -> String: return x.t.to_lower())).contains("two of"), "the price is said")
		for x: Dictionary in l: assert_null(_marks.search(x.t.replace("{H}", "Menon").trim_suffix(".")), x.t)
		c.data.ch = ch + 2
		assert_eq(Tale.struck_lines(c), [], "not two evenings running")

func test_a_battle_in_which_he_stayed_up_says_nothing() -> void:
	var c := _camp(2)
	Tale.mark(c, _battle("halycus", c))
	c.data.ch = 3
	assert_eq(Tale.struck_lines(c), [])

# ------------------------------------------------------------------ orders are given to men who are there

func test_nobody_gives_an_order_to_a_company_you_havent_got() -> void:
	for key: String in ["eryxA", "halycus", "lily", "landing", "tunis", "byrsa"]:
		for foot: String in ["slinger", "hypaspist"]:
			if not DB.UNITS.has(foot): continue
			var c := _camp(AT[key])
			c.data.roster = [Campaign.rec(foot, 2), Campaign.rec(foot, 2)]
			c.muster()
			var b := _battle(key, c)
			var said := ""
			for l: Dictionary in Story.heard(b.scenario.intro_lines(), {}): if l.c == "menon": said += " " + str(l.t)
			for n: String in ["Silver Shields", "Pikes at", "Pikes for", "Pikes facing", "End files"]: assert_false(n in said, "%s with only %ss: %s" % [key, foot, said])
			if foot == "slinger": assert_false("Hypaspists" in said, "%s: %s" % [key, said])
			assert_false("  " in said or " ." in said, said)
