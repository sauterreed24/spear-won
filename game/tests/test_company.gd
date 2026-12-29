extends GutTest
## Captains, the losses a company carries, and the king's wreath

func _won(seed0: int) -> Array:
	var c := Campaign.create()
	for t in 6:
		var b := Chapters.make("beach").build(c, 1.0, seed0 + t)
		if Bot.new(b).play(30).win: return [c, b]
	fail_test("the bot never won the beach")
	return []

func test_every_company_has_its_own_captain() -> void:
	var c := Campaign.create()
	c.data.talents = 2000
	for i in 5: c.recruit("hypaspist")
	var names := {}
	for r: Dictionary in c.data.roster:
		assert_true(Company.NATURES.has(r.cap.nat))
		names[r.cap.n] = 1
		assert_not_null(Portraits.texture(Company.face(r), 64))
	assert_eq(names.size(), c.data.roster.size(), "no two captains share a name")
	# a save from before captains gets them on loading, and a save round trip keeps the same men
	for r: Dictionary in c.data.roster: r.erase("cap")
	c.data.erase("dead")
	var d := Campaign.from_json(c.to_json())
	for r: Dictionary in d.data.roster: assert_true(r.get("cap") is Dictionary)
	var e := Campaign.from_json(d.to_json())
	for i in d.data.roster.size(): assert_eq(Company.face(e.data.roster[i]), Company.face(d.data.roster[i]))

func test_losses_carry_over_and_can_be_filled_or_rested() -> void:
	var got := _won(300)
	if got.is_empty(): return
	var c: Campaign = got[0]
	var b: Battle = got[1]
	var left := {}
	for u in b.units: if u.side == "A" and not u.hero and u.rec is Dictionary: left[u.rec.uid] = [u.alive(), u.maxhp - u.hp, u.cap_fell]
	var n_dead := 0
	c.absorb(b)
	for r: Dictionary in c.data.roster:
		if not left.has(r.uid): continue
		var l: Array = left[r.uid]
		if l[0]: assert_almost_eq(float(Company.short(r)), float(l[1]) * 0.5, 1.0, "half the lost are back")
		else: assert_almost_eq(float(Company.short(r)), int(r.hp) * Company.BROKEN, 1.0, "a broken company comes home weak")
		if l[2]: n_dead += 1
		assert_true(r.cap is Dictionary)
		assert_gt(r.hist.size(), 0)
	assert_eq(c.data.dead.size(), n_dead)
	var r0: Dictionary = c.data.roster[0]
	r0.short = 40; r0.xp = 50
	var nb := Chapters.make("eryxA").build(c, 1.0, 5)
	for u in nb.units: if u.rec is Dictionary and u.rec.get("uid", "") == r0.uid: assert_eq(int(u.maxhp - u.hp), 40, "marches 40 short")
	c.data.talents = 1000
	var cost := Company.fill_cost(r0)
	assert_gt(cost, 0)
	var all := c.fill_all_cost()
	assert_eq(c.fill_all(), all)
	assert_eq(int(c.data.talents), 1000 - all)
	assert_eq(Company.short(r0), 0)
	assert_lt(int(r0.xp), 50, "new men know less")
	r0.short = 30; r0.dep = false
	c.absorb(Chapters.make("eryxA").build(c, 1.0, 6))
	assert_eq(Company.short(r0), 0, "a battle in reserve brings everyone back")

func test_a_captain_shows_in_the_forecast() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 7)
	var a: Unit = null
	for u in b.side_units("A"): if u.rec is Dictionary and not u.hero and u.rng.x <= 1: a = u; break
	var d: Unit = null
	for u in b.side_units("B"): if u.boss == "": d = u; break
	a.atk *= 5        # big enough that rounding doesn't hide it
	a.rec.cap.nat = "teacher"
	var plain: float = b.calc(a, d, b.hex_of(a), false, false).dmg
	a.rec.cap.nat = "bold"
	var r := b.calc(a, d, b.hex_of(a), false, false)
	assert_almost_eq(float(r.dmg) / plain, 1.08, 0.06)
	assert_true(r.mods.any(func(m: Array) -> bool: return "bold" in m[0]), "and the forecast says why")

func test_the_wreath() -> void:
	var got := _won(320)
	if got.is_empty(): return
	var c: Campaign = got[0]
	var ns := Company.nominees(got[1])
	assert_between(ns.size(), 1, 3)
	var ids := {}
	for n: Dictionary in ns: ids[n.id] = 1
	assert_eq(ids.size(), ns.size(), "three different companies")
	c.win_battle(got[1], got[1].scenario.choose(0))
	var r: Dictionary = ns[0].rec
	var k: String = ns[0].gift.keys()[0]
	var was := int(r[k])
	Company.award(ns[0], 0)
	assert_eq(int(r[k]), was + int(ns[0].gift[k]))
	assert_true(c.data.roster.has(r), "the honour is in the campaign, not a copy")
	assert_eq(Campaign.from_json(c.to_json()).data.roster.filter(func(x: Dictionary) -> bool: return x.has("wr")).size(), 1)

func test_no_two_fates_the_same() -> void:
	var c := Campaign.create()
	c.data.talents = 5000
	for i in 8: c.recruit("hypaspist")
	for r: Dictionary in c.data.roster: r.fallen = 1
	var f := Company.fates(c.data.roster)
	for x: String in f: assert_eq(f.count(x), 1, x)

## a camp before Eryx with one request on the table
func _asked(k: String) -> Campaign:
	var c := Campaign.create()
	c.data.ch = 1
	c.data.ask = {"ch": 1, "uid": c.data.roster[0].uid, "k": k, "uid2": c.data.roster[1].uid if k == "bet" else "", "ans": 0, "s": 0, "was": "Sosis"}
	return c

func test_requests_make_sense() -> void:
	assert_true(Asks.today(Campaign.create()).is_empty(), "nobody asks before the first battle")
	var seen := {}
	for i in 150:
		var c := Campaign.create()
		c.data.ch = 1 + i % 6
		c.data.talents = i
		c.data.roster[0].short = 60
		var a := Asks.today(c)
		if a.is_empty(): continue
		seen[a.k] = 1
		assert_eq(Asks.today(c), a, "he doesn't change his mind")
		assert_ne(Asks.words(c, a), "")
		assert_ne(Asks.terms(a), "")
		assert_eq(Asks.today(Campaign.from_json(c.to_json())).k, a.k, "and it survives a save")
	for k in ["first", "general", "home", "bet", "rest"]: assert_true(seen.has(k), k)

func test_promises_kept_and_broken() -> void:
	for kept: bool in [true, false]:
		var c := _asked("revenge")
		Asks.answer(c, true)
		var b := Chapters.make("eryxA").build(c, 1.0, 3)
		var r: Dictionary = c.data.roster[0]
		assert_ne(Asks.goal(c, r), "", "the card shows the promise")
		var u := Asks._unit(b, r.uid)
		assert_eq(u.mor, float(u.d.mor))
		if kept: u.feats["kills"] = 2
		var atk := int(r.atk)
		var res := Asks.settle(c, b)
		assert_eq(res[2], kept)
		assert_eq(int(r.atk), atk + (2 if kept else 0))
		c.data.ch = 2
		c.data.ask = {}
		var b2 := Chapters.make("halycus").build(c, 1.0, 3)
		var u2 := Asks._unit(b2, r.uid)
		if not kept: assert_lte(u2.mor, float(u2.d.mor) - Asks.SOUR, "sour in the next battle")

func test_saying_no_and_resting() -> void:
	var c := _asked("rest")
	c.data.roster[0].short = 50
	var b := Chapters.make("eryxA").build(c, 1.0, 3)
	var u := Asks._unit(b, c.data.roster[0].uid)
	assert_eq(u.mor, float(u.d.mor) - Asks.NO, "no answer is a no")
	Asks.answer(c, true)
	assert_false(c.data.roster[0].dep)
	b = Chapters.make("eryxA").build(c, 1.0, 3)
	assert_true(Asks.settle(c, b)[2])

func test_the_first_blow_is_remembered() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 7)
	Bot.new(b).play(4)
	assert_eq(b.units.filter(func(u: Unit) -> bool: return u.feats.has("first")).size(), 1)
	assert_true(Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).first_blow)
