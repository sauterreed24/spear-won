class_name Bot
extends RefCounted
## A player that plays the player's side, for tests and balance runs. Ported from test/bot.js.

var b: Battle
var smart := 0.85
var duels := true
var duels_fought := 0
## in a city with quarters: take them first ("city"), or go straight for the general ("hill")
var plan := "city"

func _init(battle: Battle) -> void:
	b = battle

## damage each hex could take next turn, from every enemy that can reach it
func threat_map(h: Unit) -> Dictionary:
	var M := {}
	for o in b.units:
		if not o.alive() or o.side == "A" or o.routed: continue
		var rg := b.move_range(o)
		var seen := {}
		for k in rg:
			var vh: Cell = rg[k].h
			var r := b.range_of(o, vh)
			for x in b.map.cells:
				var d := HexMap.dist(vh, x)
				if d >= r.x and d <= r.y: seen[x.i] = true
		# a melee blow can come from the flank or the rear, which the straight calculation doesn't see
		var dmg: float = b.calc(o, h, null, o.rng.y > 1, false).dmg * (1.3 if o.boss else 1.0) * (1.0 if o.rng.y > 1 else 1.3)
		for i in seen: M[i] = M.get(i, 0.0) + dmg
	return M

## hit a gate from where the company stands, or from the nearest hex it can reach that touches one
func _batter(u: Unit, rg: Dictionary) -> bool:
	var here := b.hex_of(u)
	var gs := b.struct_targets(u, here)
	if gs.size(): return b.order_gate(u, gs[0])
	var best: Cell = null
	var bc := 1 << 30
	var bg: Cell = null
	for k in rg:
		var vh: Cell = rg[k].h
		var g2 := b.struct_targets(u, vh)
		if g2.size() and int(rg[k].c) < bc: bc = int(rg[k].c); best = vh; bg = g2[0]
	if best: return b.order_gate(u, bg, best)
	return false

func _duel(h: Unit, g: Unit) -> void:
	var D := Duel.new(b, h, g)
	while D.next_round(): D.resolve(D.auto_pick())
	D.finish()
	duels_fought += 1

func hero_turn(h: Unit) -> void:
	# call the general out when Menon is fresh enough to take a bad round
	if h.king:
		var L := King.best_line(b)
		if L.size() and King.charge(b, L.to): return
	var g := Duel.can_start(b, h) if duels else null
	if g and h.hp > h.maxhp * 0.5:
		_duel(h, g)
		return
	if not h.king and h.hp < h.maxhp * 0.45 and b.sup.get("kit", 0) > 0 and not h.acted:
		b.use_sup(h, "kit")
		if h.acted: return
	var foes: Array[Unit] = []
	for o in b.units:
		if o.alive() and o.side != "A" and o.ai != "watch": foes.append(o)
	var TM := threat_map(h)
	var risk := func(x: Cell) -> float: return TM.get(x.i, 0.0)
	var safe := func(x: Cell, extra: float) -> bool: return h.hp - extra - risk.call(x) > h.maxhp * (0.42 if h.king else 0.3)
	var rg := b.move_range(h)
	# a fresh Menon walks up to the general and calls him out, as the web build's bot did (test/bot.js botHero)
	if duels and not h.king and h.hp > h.maxhp * 0.7:
		for o in foes:
			if o.boss == "" or b.duel_used.has("%d:%d" % [o.id, o.ph]) or not b.boss_out(o): continue
			for n in b.map.neighbors(b.hex_of(o)):
				if rg.has(n.i) and not b.unit_at(n) and safe.call(n, 35.0):
					var moved := n != b.hex_of(h)
					if moved: b.move_unit(h, n, rg)
					var g2 := Duel.can_start(b, h)
					if g2:
						_duel(h, g2)
						return
					if moved:   # walked up but can't call him out after all: that was the move
						h.acted = true
						b.after_action()
						return
					break
			break
	if h.acted: return
	rg = b.move_range(h)
	var best = null
	var bs := 5.0
	for k in rg:
		var vh: Cell = rg[k].h
		if not safe.call(vh, 0.0): continue
		for t in b.targets_from(h, vh, foes):
			var f := b.forecast(h, t, vh)
			if not safe.call(vh, f.c.dmg if f.c else 0.0): continue
			var s: float = f.a.dmg + (60 if f.d_hp <= 0 else 0) - (f.c.dmg if f.c else 0) + (10 if t.boss else 0) - risk.call(vh) * 0.2
			if s > bs: bs = s; best = {"h": vh, "t": t}
	if best:
		if best.h != b.hex_of(h): b.move_unit(h, best.h, rg)
		b.attack(h, best.t)
		h.acted = true
		b.after_action()
		return
	var front: Array[Unit] = []
	for o in b.side_units("A"):
		if o != h and not o.king: front.append(o)
	var goal = null
	var gd := 1e9
	for o in front:
		var d := b.nearest_dist(b.hex_of(o), foes)
		if d < gd: gd = d; goal = o
	if front.is_empty():
		for f in foes:
			var d := HexMap.dist(h, f)
			if d < gd: gd = d; goal = f
	var bh := b.hex_of(h)
	var bd := 1e9
	for k in rg:
		var vh: Cell = rg[k].h
		var d: float = (absf(HexMap.dist(vh, goal) - 1.5) if goal else 0.0) + risk.call(vh) / 12.0 - b.terr_def(vh, h) * 2 - (3 if vh.heal() and h.hp < h.maxhp * 0.7 else 0)
		if d < bd: bd = d; bh = vh
	if bh != b.hex_of(h): b.move_unit(h, bh, rg)
	h.acted = true
	b.after_action()

## send the two nearest companies toward each quarter the enemy still holds; a company that can march in does
func _quarters() -> void:
	for u in b.side_units("A"): u.goal_q = -9999
	if b.scenario == null or plan != "city": return
	var sent := {}
	for q in b.scenario.quarters_held():
		var c: Cell = b.map.cells[int(q.i)]
		var near: Array[Unit] = []
		for u in b.side_units("A"):
			if not u.hero and not u.ally and not u.routed and not sent.has(u.id) and u.cls != "siege": near.append(u)
		near.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(c, x) < HexMap.dist(c, y))
		for u in near.slice(0, 2):
			sent[u.id] = true
			u.goal_q = c.q
			u.goal_r = c.r
			if b.can_order(u) and not u.acted and not b.unit_at(c) and b.move_range(u).has(c.i) and b.cp >= b.cost(u):
				b.order_move(u, c)
				b.finish_unit(u)
				break

func turn() -> void:
	if not Pursuit.on(b): _orders()
	if Pursuit.on(b) and not b.over: _pursue()

## the enemy has broken: choose what the last turn goes on, and spend it
func _pursue() -> void:
	if Pursuit.asking(b): Pursuit.choose(b, Pursuit.best(b))
	if b.over: return
	if b.pursuit.k == "camp":
		var near := Pursuit.near_camp(b)
		if near.size(): b.order_move(near[0], Army.camp(b, "B")); b.finish_unit(near[0])
	else:
		# in pairs, since an odd one pays nothing and tires the men who caught him
		var had := int(Pursuit.wake(b.scenario.camp).fewer)
		var most := maxi(0, Pursuit.FEWER - had) * Pursuit.PAIR
		var list := Pursuit.matches(b)
		for row in list.slice(0, mini(most, list.size() - list.size() % Pursuit.PAIR)):
			if b.over: return
			if row[1].alive() and b.can_order(row[0]): b.order_attack(row[0], row[1], row[2])
	if not b.over: b.end_player_turn()

func _orders() -> void:
	_quarters()
	var hero := b.hero_of("A")
	for u in b.side_units("A"):
		if not u.hero and not u.king and u.order == "follow": u.order = "advance"
	_commands(hero)
	var list: Array[Unit] = []
	for u in b.side_units("A"):
		if b.can_order(u): list.append(u)
	var key := func(u: Unit) -> int: return (1 if u.hero or u.king else 0) * 2 + (0 if u.cls in ["missile", "siege", "skirm"] else 1)
	list.sort_custom(func(x, y): return key.call(x) < key.call(y))
	for i in list.size() + 1:
		if i == list.size() - 1: _spare(hero)
		if b.over or Pursuit.on(b): return
		var u: Unit = list[mini(i, list.size() - 1)] if list.size() else null
		if u == null or not u.alive() or u.acted: continue
		if u.hero or u.king: hero_turn(u); continue
		if u.hp < u.maxhp * 0.35 and b.sup.get("kit", 0) > 1 and b.cp >= b.cost(u) and u.lvl >= 5:
			b.use_sup(u, "kit"); continue
		var rg := b.move_range(u)
		var can := false
		for k in rg:
			var vh: Cell = rg[k].h
			if b.targets_from(u, vh).filter(func(o: Unit) -> bool: return o.ai != "watch").size() or ((u.cls == "siege" or u.d.has("struct")) and b.struct_targets(u, vh).size()): can = true; break
		if KingSpear.party(b, u) and rg.has(int(b.spear.i)): can = true
		if not can and Army.errand(b, u, rg) != null: can = true
		if not can and u.cls == "siege" and b.cp >= b.cost(u):
			b.pay(u); b.ai_unit(u, "advance"); b.after_action(); continue
		# nothing to fight in reach but a gate: batter it, as a player stuck under the walls would
		if not can and b.cp >= b.cost(u) and _batter(u, rg): continue
		if not can or b.cp < b.cost(u): continue
		b.pay(u); b.ai_unit(u, "advance"); b.after_action()

## what the general's momentum goes on: one more order when somebody is still waiting, the paean before a fight,
## and a second go for a company that can use it
func _commands(hero: Unit) -> void:
	if not hero or b.phase != "player": return
	var near := b.side_units("B").filter(func(o: Unit) -> bool: return HexMap.dist(o, hero) <= 4)
	if near.size():
		for k in ["c2", "c7", "t8"]: if b.mom >= 2 and Commands.why_not(b, k) == "" and (k != "c7" or near.size() >= 4): Commands.use(b, k)
	for k in ["t6", "s7", "s8"]:
		if Commands.why_not(b, k) != "": continue
		var best: Cell = null
		var bv := 0.0
		for c in Commands.targets(b, k):
			var o := b.unit_at(c)
			var v := 0.0
			if k == "s8": for n in Commands.sky_hits(b, c).values(): v += n
			elif o: v = o.hp
			if v > bv: bv = v; best = c
		if best and (k != "s8" or bv >= 30): Commands.use(b, k, best)

## after the first round of orders
func _spare(hero: Unit) -> void:
	if not hero or not hero.alive() or b.over or Pursuit.on(b): return
	if Commands.why_not(b, "c6") == "":
		for c in Commands.targets(b, "c6"):
			var u := b.unit_at(c)
			var tg := b.targets_from(u, c)
			if tg.size() and u.cls != "siege": Commands.use(b, "c6", c); b.ai_unit(u, "advance"); b.after_action(); return
	if b.mom >= 3 and b.cp < 2 and Commands.why_not(b, "press") == "": Commands.use(b, "press")

## play the battle out. Returns {win, turns, lost, slain, hero_hp, stall}
func play(max_turns: int = 30) -> Dictionary:
	b.auto = true
	if b.phase == "idle" and not b.over: b.start()
	while not b.over:
		if b.turn > max_turns: return {"win": false, "stall": true, "turns": b.turn}
		turn()
		b.events.clear()
		if not b.over: b.end_player_turn()
		b.events.clear()
	var h := b.hero_of("A")
	return {"win": b.won, "stall": false, "turns": b.turn, "lost": b.lost, "slain": b.slain, "hero_hp": h.hp if h else 0.0, "text": b.end_text}
