extends GutTest
## Papirius at Luceria (Tablet, ChapterLuceria): what he's ready for, that the tablet never lies, the reserve, and who the Forks left there.

func _camp(fate := "", ways := []) -> Campaign:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 8
	c.data.talents = 1200
	for r in c.data.roster: r.lvl = 8; r.hp += 40; r.atk += 8; r.def += 6
	if ways.size(): c.data.ways = ways
	if fate != "":
		c.data.flags[fate] = 1
		var sat := []
		for i in 9: sat.append({"n": "The %d. Maniple" % (i + 1), "t": Tablet.ROMANS[i % 3], "lvl": 9})
		c.data.flags.caudine = {"sat": sat, "out": []}
	c.bot_camp()
	return c

func _field(fate := "", s := 7, ways := []) -> Battle:
	var b := Chapters.make("luceria").build(_camp(fate, ways), 1.0, s)
	b.auto = true
	return b

const FRONTS := {"side": 10, "shot": 5, "charge": 10, "front": 200}
func _fight(fate := "") -> Battle:
	var b := _field(fate, 7, [{"side": 100, "shot": 50, "charge": 100, "front": 750, "king": 0}])
	b.start()
	b.take_events()
	return b
func _ours(b: Battle, cls: Array) -> Unit:
	for u in b.side_units("A"): if u.cls in cls and not u.hero and not u.king and u.wing == "": return u
	return null
func _line(b: Battle) -> Unit:
	for u in b.side_units("B"): if u.cls == "heavy" and u.boss == "" and Tablet.role(b, u) == "": return u
	return null
## `a` in front of `d`, with nobody else near to change the sums
func _meet(b: Battle, a: Unit, d: Unit, dir := -1) -> void:
	var way := d.facing if dir < 0 else dir
	b.place_unit(d, b.scenario.at(7, 4))
	for c in b.map.within(b.hex_of(d), 1):
		if b.unit_at(c) == null and c != b.hex_of(d) and b.map.dir_to(b.hex_of(d), c) == way: b.place_unit(a, c)
	a.acted = false
func _ready_for(b: Battle, k: String) -> void:
	var t := Tablet.of(b)
	t.was = t.ready; t.ready = k; t.since = b.turn; t.moved = 0
func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))

func test_he_has_read_how_you_win() -> void:
	assert_eq(Tablet.ready(_field("", 7, [{"side": 10, "shot": 700, "charge": 30, "front": 60, "king": 0}])), "shot")
	assert_eq(Tablet.ready(_field("", 7, [{"side": 10, "shot": 30, "charge": 700, "front": 60, "king": 3}])), "charge")
	var c := _camp("", [{"side": 100, "shot": 300, "charge": 400, "front": 200, "king": 3}, {"side": 200, "shot": 200, "charge": 500, "front": 100, "king": 5}])
	var r := Tablet.record(c)
	assert_eq(int(r.side) + int(r.shot) + int(r.charge) + int(r.front), 100, "parts in a hundred")
	assert_eq(r.top, "charge")
	assert_eq(int(r.n), 2)
	assert_eq(int(Tablet.record(_camp()).n), 0, "an old save with nothing written down")

func test_the_four_kinds() -> void:
	var b := _fight()
	var foot := _ours(b, ["heavy", "pike"])
	assert_eq(Tablet.kind(foot, true, 2), "shot")
	assert_eq(Tablet.kind(foot, false, 0), "front")
	assert_eq(Tablet.kind(foot, false, 1), "side")
	foot.king = true
	assert_eq(Tablet.kind(foot, false, 1), "charge", "the king is a charge from anywhere")

func test_the_forecast_says_it_and_the_blow_does_it() -> void:
	var b := _fight()
	var a := _ours(b, ["heavy", "pike"])
	var d := _line(b)
	_meet(b, a, d)
	var k := Tablet.kind(a, false, b.forecast(a, d).a.flank)
	b.turn = 3
	var other: String = Tablet.KINDS.filter(func(x: String) -> bool: return x != k)[0]
	_ready_for(b, other)
	var plain := b.forecast(a, d)
	_ready_for(b, k)
	var dull := b.forecast(a, d)
	assert_almost_eq(float(dull.a.dmg) / float(plain.a.dmg), Tablet.BLUNT, 0.06)
	assert_almost_eq(float(dull.c.dmg) / float(plain.c.dmg), Tablet.BACK, 0.12)
	_ready_for(b, other)
	Tablet.of(b).was = k
	Tablet.of(b).moved = 2
	assert_eq(Tablet.bare(b), k)
	var bare := b.forecast(a, d)
	assert_almost_eq(float(bare.a.dmg) / float(plain.a.dmg), Tablet.BARE, 0.12)
	assert_almost_eq(float(bare.c.dmg) / float(plain.c.dmg), Tablet.SLOW, 0.12)
	var was := d.hp
	b.attack(a, d)
	assert_between(was - d.hp, float(bare.lo) - 1.0, float(bare.hi) * 1.8 + 1.0, "what was forecast is what lands, or a critical blow")

func test_the_tablet_never_lies() -> void:
	for s: int in [3, 4, 5]:
		var b := _field("", s)
		b.start()
		var said := ""
		var reserve := 0
		var n := 0
		while not b.over and b.turn < 14:
			Bot.new(b).turn()
			if b.over: break
			said = Tablet.next(b)
			reserve = Tablet.end(b) if Tablet.goes(b) else 0
			var sent := int(Tablet.of(b).sent)
			b.end_player_turn()
			assert_eq(Tablet.ready(b), said, "turn %d" % b.turn)
			if sent == 0: assert_eq(int(Tablet.of(b).sent), reserve)
			n += 1
		assert_gt(n, 3)

func test_he_can_be_taught() -> void:
	var b := _fight()
	b.turn = 3
	var t := Tablet.of(b)
	assert_eq(Tablet.next(b), "front")
	assert_eq(Tablet.after(b, "shot", Tablet.LEAST - 1), "front", "a scratch isn't worth a trumpet")
	assert_eq(Tablet.after(b, "shot", Tablet.LEAST + 1), "shot")
	assert_eq(int(t.now.shot), 0, "and asking changes nothing")
	t.now.front = 100
	t.now.shot = 110
	assert_eq(Tablet.next(b), "front", "it has to be a good deal worse")
	t.now.shot = 130
	assert_eq(Tablet.next(b), "shot")
	t.since = 2
	assert_eq(Tablet.next(b), "front", "he has only just got ready for this")

func test_the_reserve_goes_once_to_the_end_that_hurts() -> void:
	var b := _fight()
	Tablet.of(b).ends = [40, 90]
	assert_eq(Tablet.end(b), 1)
	assert_false(Tablet.goes(b))
	b.turn = Tablet.GOES
	assert_true(Tablet.goes(b))
	b.end_player_turn()
	assert_eq(int(Tablet.of(b).sent), 1)
	Tablet.of(b).ends = [900, 90]
	assert_eq(Tablet.end(b), 1, "it doesn't come back")
	assert_false(Tablet.goes(b))

func test_breaking_them_another_way_costs_his_army_more() -> void:
	var b := _fight()
	var a := _ours(b, ["heavy", "pike"])
	var d := _line(b)
	_ready_for(b, "shot")
	assert_eq(Tablet.price(b, a, d, false, 0), Tablet.PRICE)
	assert_eq(Tablet.price(b, a, d, true, 0), 0)
	var was := Army.morale(b, "B")
	Tablet.of(b).blow = "front"
	Tablet.broke(b, d, a)
	assert_almost_eq(was - Army.morale(b, "B"), float(Tablet.PRICE), 0.01)
	Tablet.broke(b, d, a)
	assert_almost_eq(was - Army.morale(b, "B"), float(Tablet.PRICE), 0.01, "once for each company")

func test_who_the_forks_left_here() -> void:
	var plain := _field().side_units("B").size()
	var killed := _field("forksKilled")
	assert_eq(killed.side_units("B").size(), plain - ChapterLuceria.FEWER.killed)
	var freed := _field("forksFreed")
	assert_eq(freed.scenario.state.owes.size(), ChapterLuceria.OWES)
	assert_eq(freed.side_units("B").size(), plain - ChapterLuceria.FEWER.freed + ChapterLuceria.OWES)
	var yoke := _field("forksYoke")
	assert_eq(yoke.scenario.state.stands.size(), ChapterLuceria.STANDS)
	yoke.start()
	for id: int in yoke.scenario.state.stands: assert_true(yoke.unit_by_id(id).firm)

func test_the_men_you_let_go_watch_until_somebody_strikes_one() -> void:
	var b := _fight("forksFreed")
	var ids: Array = b.scenario.state.owes.duplicate()
	var at := ids.map(func(id: int) -> int: return b.hex_of(b.unit_by_id(id)).i)
	for i in 2: b.end_player_turn()
	assert_eq(ids.map(func(id: int) -> int: return b.hex_of(b.unit_by_id(id)).i), at, "they haven't stirred")
	b.scenario.on_attack(_ours(b, ["heavy", "pike"]), b.unit_by_id(ids[0]))
	assert_false(b.scenario.state.has("owes"))
	for id: int in ids: assert_ne(b.unit_by_id(id).ai, "watch")

func test_the_town() -> void:
	var b := _fight()
	b.turn = Tablet.HUNGRY - 1
	var was := Army.morale(b, "A")
	b.scenario.on_turn(Tablet.HUNGRY, "A")
	assert_almost_eq(was - Army.morale(b, "A"), float(Tablet.HUNGER), 0.01)
	Army.hit(b, "B", Army.morale(b, "B") - Tablet.OPEN + 1.0, "test")
	b.scenario.after_action()
	assert_true(b.scenario.state.has("open"))
	assert_eq(b.side_units("A").filter(func(u: Unit) -> bool: return u.name == "The Garrison of Luceria").size(), 2)

func test_a_save_goes_on_as_it_was() -> void:
	var b := _field("forksYoke")
	b.start()
	for i in 3: Bot.new(b).turn(); b.end_player_turn()
	var c := _again(b)
	assert_eq(JSON.stringify(Tablet.of(c)), JSON.stringify(Tablet.of(b)))
	assert_eq(Tablet.next(c), Tablet.next(b))
	for u in b.side_units("B"): assert_eq(Tablet.role(c, c.unit_by_id(u.id)), Tablet.role(b, u))
	for i in 2:
		for x: Battle in [b, c]: x.auto = true; if not x.over: Bot.new(x).turn(); x.end_player_turn()
	assert_eq(Tablet.ready(c), Tablet.ready(b))

func test_every_battle_is_written_down_and_only_the_last_few_kept() -> void:
	var c := _camp()
	var b := _field()
	for i in Tablet.BATTLES + 2:
		b.scenario.state.harm = {"side": 0, "shot": 500 + i, "charge": 0, "front": 0}
		Tablet.keep(c, b)
	assert_eq(c.data.ways.size(), Tablet.BATTLES)
	b.scenario.state.harm = {"side": 0, "shot": 10, "charge": 0, "front": 0}
	Tablet.keep(c, b)
	assert_eq(c.data.ways[-1].shot, 500 + Tablet.BATTLES + 1, "a battle nobody fought isn't worth reading about")

func test_elsewhere_there_is_no_tablet() -> void:
	var b := Chapters.make("beach").build(_camp(), 1.0, 7) if Chapters.make("beach") else null
	if b == null: pass_test("no beach"); return
	assert_false(Tablet.on(b))
	assert_eq(Tablet.ready(b), "")
	assert_eq(Tablet.price(b, b.side_units("A")[0], b.side_units("B")[0], false, 0), 0)

func test_what_he_owes_you() -> void:
	for i in 3:
		var b := _field()
		var c: Campaign = b.scenario.camp
		var r: Dictionary = b.scenario.choose(i)
		assert_gt(r.lines.size(), 0)
		assert_true(c.flag(ChapterLuceria.DID[i]))
		assert_ne(str(r.log), "")

func test_the_card() -> void:
	var b := _fight()
	b.turn = 3
	var card := TabletCard.new()
	add_child_autofree(card)
	card.sync(b)
	assert_string_contains(card.words(), "stays as he is")
	var a := _ours(b, ["heavy", "pike"])
	var d := _line(b)
	_ready_for(b, "shot"); Tablet.of(b).since = 0
	card.weigh(a, d, {"ranged": false, "a": {"flank": 1, "dmg": 60.0}})
	assert_eq(card.weighed, "side")
	assert_string_contains(card.words(), "After this blow he gets ready for blows from the side")
	card.weigh(null, null, {})
	assert_eq(card.weighed, "")
	for k: String in Tablet.KINDS: assert_true(Icons.tex(TabletCard.SIGN[k], 48) != null)
