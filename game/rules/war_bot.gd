class_name WarBot
extends RefCounted
## A player for War mode, for tests and balance runs: it spends the chest, courts free towns, founds a
## city now and then, sends every company at the nearest town it doesn't hold, and leaves the fighting
## to the battle bot (Bot), as test/bot.js did for the web build's war checks.

var b: Battle
var w: War
var tactics: Bot
var built := 0
var raised := 0
var envoys := 0
var sailed := 0

func _init(battle: Battle) -> void:
	b = battle
	w = battle.scenario
	tactics = Bot.new(battle)

func turn() -> void:
	if str(w.state.get("pending", "")) != "": w.resolve_event(w.bot_event_pick())
	_answer()
	_skills()
	_spend()
	_goals()
	_statecraft()
	if b.turn >= 6 and b.turn % 3 == 0 and not w.state.has("nosea") and Sea.ships(w, "A").is_empty():
		sailed += await Sea.raid(w, "A", b.side_units("A").filter(func(u): return not u.hero and b.can_order(u)), 2)
	tactics.turn()

## whatever is waiting for a word from the player before anybody can march
func _answer() -> void:
	if WarPursuit.asking(b): WarPursuit.choose(b, "go")
	if Peace.offers(w): Peace.sign(w, "A", {"towns": [], "tribute": false, "hostages": false, "oath": false})

## the general's skills: money first, then the command circle
func _skills() -> void:
	for k in ["t1", "v1", "t3", "c1", "t2", "t4", "v2", "c2", "t5"]:
		if b.sp <= 0: return
		if w.can_learn(k): w.learn(k)

## build and recruit as the web build's war bot did (test/bot.js botWarEconomy): a fixed building plan,
## then the best company it can afford, keeping the army mixed and no more than a third light troops
const PLAN := [["market", 1], ["barracks", 2], ["hall", 2], ["stables", 1], ["market", 2], ["hall", 3], ["barracks", 3], ["stables", 2], ["gymnasion", 1], ["walls", 1]]

func _spend() -> void:
	var fac: String = w.state.pfac
	for t in w.towns_of("A"):
		var bb := w.bld(t)
		for row in PLAN:
			var k: String = row[0]
			if not w.bld_allowed(k, fac, w.cell(t)): continue
			var lv := War._i(bb.get(k, 0))
			if lv >= int(row[1]): continue
			if lv >= w.bld_max(k, bb): continue
			if w.gold("A") >= w.bld_cost(k, lv + 1, fac, "A", t) + 120 and w.build_town("A", t, k): built += 1
			break
		var opts := w.recruitable(fac, bb, t, "A").filter(func(k): return DB.unit(k).cls != "siege")
		for made in 2:
			if b.side_units("A").size() >= 16 or w.net_income("A") < -10: break
			var army := b.side_units("A").filter(func(u): return not u.hero)
			var nl := army.filter(func(u): return u.cls in ["skirm", "missile"]).size()
			var best := ""
			var bv := -1e9
			for k in opts:
				var c := w.unit_cost(k, fac, bb, "A", t)
				if w.gold("A") < c + 60: continue
				if DB.unit(k).cls in ["skirm", "missile"] and nl >= (army.size() + 1) / 3.0: continue
				var same := army.filter(func(u): return u.t == k).size()
				var v := c * maxf(0.3, 1.0 - 0.12 * same)
				if v > bv: bv = v; best = k
			if best == "" or not w.recruit("A", t, best): break
			raised += 1

## every company marches on the nearest town it doesn't hold: free towns only until the army is seven
## strong; a company holding a siege stays put, and one stays home when the enemy is near the capital
func _goals() -> void:
	var cap := w.cap_cell("A")
	var army := b.side_units("A").filter(func(u): return not u.hero)
	var massed: bool = army.size() >= 7 or b.turn < 5
	var threat := false
	if cap: for e in b.side_units("B"):
		if HexMap.dist(e, cap) <= 5: threat = true
	var keeper: Unit = null
	if threat:
		var kd := 99
		for u in army:
			if HexMap.dist(u, cap) < kd: kd = HexMap.dist(u, cap); keeper = u
	for u in army:
		var t := w.town_at(b.hex_of(u))
		if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "A":
			u.order = "hold"; u.goal_q = -9999; u.goal_r = -9999
			if b.can_order(u): b.order_wait(u)
			continue
		u.order = "skirmish" if u.cls == "missile" else "advance"
		var best: Cell = cap if u == keeper else null
		var bd := 1e9
		if not best:
			for x in w.state.towns:
				if x.side == "A" or not (massed or x.side == "N"): continue
				var c := w.cell(x)
				var d := HexMap.dist(u, c) + (2 if x.cap else 0)
				if d < bd: bd = d; best = c
		if best: u.goal_q = best.q; u.goal_r = best.r
		else: u.goal_q = -9999; u.goal_r = -9999; u.order = "hold"

## gifts to a free town in reach, and a new city on good ground
func _statecraft() -> void:
	var h := b.hero_of("A")
	if not h or not b.can_order(h): return
	var hx := b.hex_of(h)
	if War._i(w.state.founded) < 2 and w.can_found_at(hx) and w.gold("A") > w.found_cost("A") + 400:
		if w.order_found(h): return
	for t in w.envoy_towns(h):
		if w.gold("A") > w.envoy_cost(t) + 150:
			if w.send_envoys(h, t):
				envoys += 1
				return

## play the war out. Returns {win, over, stall, turns, towns, units, gold}
func play(max_turns: int = 40) -> Dictionary:
	b.auto = true
	if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
	if b.phase == "idle" and not b.over: b.start()
	var stall := false
	while not b.over and b.turn <= max_turns:
		var t0 := b.turn
		turn()
		b.events.clear()
		if not b.over: b.end_player_turn()
		b.events.clear()
		if not b.over and (b.turn != t0 + 1 or b.phase != "player"): stall = true; break
	return {"win": b.won, "over": b.over, "stall": stall, "turns": b.turn, "towns": w.held("A"), "foe_towns": w.held("B"), "of": w.state.towns.size(),
		"units": b.side_units("A").size(), "foe_units": b.side_units("B").size(), "gold": w.gold("A"), "why": w.state.why, "text": b.end_text}
