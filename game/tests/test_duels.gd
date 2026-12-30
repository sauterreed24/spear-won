extends GutTest
## Duels: every general's habit, reading him with momentum, and what each outcome does (checks/duels.js).

func before_each() -> void:
	Duel.forget_all()

func _setup() -> Array:
	var b := T.beach(1.0, 31)
	var h := b.hero_of("A")
	var g: Unit = null
	for u in b.units: if u.boss == "bostar": g = u
	var free: Cell = null
	for n in b.map.neighbors(b.hex_of(g)):
		if not b.unit_at(n) and n.cost() < 99: free = n; break
	b.place_unit(h, free)
	return [b, h, g]

func test_every_general_has_a_habit_in_plain_words() -> void:
	for k in DB.data().bosses:
		assert_true(Duel.HABIT.has(k), "%s has a habit" % k)
		if not Duel.HABIT.has(k): continue
		var s: String = Duel.HABIT[k][1]
		# by his own name, or by his family's where the first is only a letter or two and a full stop
		var called := Array(str(DB.boss(k).n).split(" ")).filter(func(w: String) -> bool: return not w.ends_with("."))
		assert_true(s.contains(called[0]), "habit names %s" % k)
		assert_false(s.contains("—") or s.contains("–"), "no dashes")

func test_habits_shift_the_stance() -> void:
	var S := _setup()
	var b: Battle = S[0]
	var D := Duel.new(b, S[1], S[2])
	var n := 0
	D.m = {"round": 1, "last": "feint", "held": true, "hurt": false, "you": "", "low": false, "ahead": false}
	for i in 3000: if D.pick_stance() == "feint": n += 1
	var want := 0.7 + 0.3 * (0.67 / 3)
	assert_almost_eq(n / 3000.0, want, 0.04, "stubborn Bostar repeats a move that held")

func test_a_read_costs_momentum_and_shows_the_truth() -> void:
	var S := _setup()
	var b: Battle = S[0]
	b.mom = 2
	var D := Duel.new(b, S[1], S[2])
	assert_true(D.next_round())
	assert_true(D.read())
	assert_eq(b.mom, 1)
	assert_eq(D.tell, D.stance)
	assert_false(D.can_read(), "one read a round")
	var hp0: float = S[2].hp
	var r := D.resolve(Duel.BEATER[D.tell])
	assert_eq(r.kind, "hit")
	assert_almost_eq(hp0 - S[2].hp, float(r.boss_dmg), 0.01)

func test_a_whole_duel_ends_with_menon_standing_and_used_up() -> void:
	var S := _setup()
	var b: Battle = S[0]
	var h: Unit = S[1]
	var D := Duel.new(b, h, S[2])
	var rounds := 0
	while D.next_round():
		D.resolve(D.auto_pick()); rounds += 1
	var fin := D.finish()
	assert_lte(rounds, 3)
	assert_gte(h.hp, 1.0, "a duel never kills Menon outright")
	assert_true(h.acted)
	assert_true(fin.learned, "Bostar's habit is learned the first time")
	assert_true(Duel.known("bostar"))
	assert_null(Duel.can_start(b, h), "one duel per general per phase")
	assert_eq(T.invariants(b), [])

func test_a_duel_breaks_a_general_but_never_finishes_him() -> void:
	var S := _setup()
	var b: Battle = S[0]
	var g: Unit = S[2]
	S[1].atk = 400
	g.hp = g.maxhp * 0.5
	var D := Duel.new(b, S[1], g)
	for i in 3:
		D.next_round()
		D.stance = "strike"
		D.resolve(Duel.BEATER["strike"])
	assert_true(g.alive(), "the general is still standing")
	assert_almost_eq(g.hp, g.maxhp * Duel.SPARE, 1.0, "he gives ground at a fifth of his strength")

func test_beating_a_general_in_a_duel_shakes_his_whole_army() -> void:
	var b := T.beach(1.0, 77)
	var hero: Unit = b.hero_of("A")
	var boss: Unit = null
	for u in b.units: if u.boss != "": boss = u
	var before := {}
	for u in b.units: if u.side == boss.side and u != boss: before[u.id] = u.mor
	var D := Duel.new(b, hero, boss)
	boss.hp -= boss.maxhp * 0.3   # he lost the exchanges
	var out := D.finish()
	assert_true(out.broke, "Menon won the duel")
	for u in b.units:
		if before.has(u.id) and u.alive(): assert_lt(u.mor, before[u.id], "%s lost heart" % u.name)

func test_in_a_war_the_loser_loses_heart_and_has_something_to_say() -> void:
	var w := War.create("mac", "car", "m", 1.0, 7, "Menon", {}).scenario as War
	var b := w.battle
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	var h := b.hero_of("A")
	var g := Once.general(w, "B")
	for beat: bool in [true, false]:
		var D := Duel.new(b, h, g)
		var was := {"A": Will.of(w, "A"), "B": Will.of(w, "B")}
		if beat: g.hp = D.boss_hp0 - g.maxhp * 0.3
		else: g.hp = D.boss_hp0; h.hp = D.hero_hp0 - h.maxhp * 0.4
		assert_eq(D.won(), beat)
		assert_eq(D.lost(), not beat)
		D.finish()
		var side := "B" if beat else "A"
		assert_eq(Will.of(w, side), was[side] - Duel.SHAME)
		h.hp = h.maxhp; g.hp = g.maxhp
