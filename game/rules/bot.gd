class_name Bot
extends RefCounted
## A player that plays the player's side, for tests and balance runs. Ported from test/bot.js.

var b: Battle
var smart := 0.85
var duels := true
var duels_fought := 0
## in a city with quarters: take them first ("city"), or go straight for the general ("hill")
var plan := "city"
## watch where their general looks and go and break what he's counting on. Off, it plays as if he had no plan
var hinges := true
## what it saw when their army broke (Pursuit.survey), for the probes
var chase := {}
## use the one thing each story battle is remembered for
var pieces := true
## in story battles its companies go for the enemy when it has given them no order. Off, they keep with the army like anybody's
var goes_on := true
## the companies the general keeps to, for War, where the rest may be anywhere on the island. Empty, he keeps to them all
var with: Array[Unit] = []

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
	var more: Dictionary = b.scenario.perils(h) if b.scenario else {}
	for i: int in more: M[i] = M.get(i, 0.0) + more[i]
	for i: int in b.falling: M[i] = M.get(i, 0.0) + b.falling[i]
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
		if o.alive() and o.side != "A" and o.ai != "watch" and not (b.scenario and b.scenario.spares(o)): foes.append(o)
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
		if o != h and not o.king and (with.is_empty() or o in with): front.append(o)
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
	if b.mode == "war": return      # WarBot has told everybody where to go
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

## what he is up to, from what anyone could see: where he is looking and what is there
func read_plan() -> String:
	var c := Plan.look(b)
	if c == null: return ""
	var u := b.unit_at(c)
	if u and u.side == "B":
		# light men no farther from us than half his army are there to be chased. Anybody else he watches is holding an end
		var front := b.nearest_dist(c, b.side_units("A"))
		var behind := b.side_units("B").filter(func(o: Unit) -> bool: return b.nearest_dist(o, b.side_units("A")) >= front).size()
		return "retreat" if u.cls in ["lcav", "skirm", "missile", "cav"] and behind * 2 >= b.side_units("B").size() else "refuse"
	if c.t == "forest": return "hammer"
	return "reserve" if Plan.sign_of(b).size() or b.plan.stage == "poised" and Plan._covered(b, c, Plan._mid(b.side_units("A"))) else "envelop"

const WORTH := 25.0          ## how much of a beating a broken plan is worth
const BOLD := 5              ## how many of his companies a man will let within reach of him for the sake of a hinge

## somebody goes and stands on it, or hits it from the side
func _break_plan() -> void:
	if b.mode != "war": b.shun = {}
	if not hinges or not Plan.live(b): return
	var k := read_plan()
	# he gives his companies one turn to show what they're about before he says it
	if Plan.can_call(b) and b.turn > int(b.plan.n):
		if rivals and Rivals.why_not_call(b, "ptolemy") == "": Rivals.call_in(b, "ptolemy")
		else: Plan.say(b, k)
	var at := Plan.look(b)
	if at == null: return
	for x: Dictionary in Plan.rings(b):
		# (when the killing ground is the only way through his wall there's nothing for it but to go in)
		if x.what == "ground" and not b.scenario.plan_waits("retreat"): for c in b.map.within(b.map.cells[int(x.i)], 2): b.shun[c.i] = true
	var men := b.side_units("A").filter(func(u: Unit) -> bool: return b.can_order(u) and not u.hero and not u.king and u.cls != "siege" and b.cp >= b.cost(u))
	if k in ["retreat", "refuse"]:
		# the hinge is a company: the best blow from the side anyone can give it
		var t := b.unit_at(at)
		var best := {}
		for u: Unit in men:
			var rg := b.move_range(u)
			for i: int in rg:
				if not t in b.targets_from(u, rg[i].h, [t]) or b.shun.has(i): continue
				var f := b.forecast(u, t, rg[i].h)
				if not f.a.flank and f.kill_p < 0.7: continue
				var s: float = f.a.dmg + f.kill_p * 40 - (f.c.dmg if f.c else 0.0) - b.threat_at(u, rg[i].h) * 2.0
				if best.is_empty() or s > best.s: best = {"s": s, "u": u, "h": rg[i].h}
		if best.size() and best.s > -WORTH: b.order_attack(best.u, t, best.h)
		elif k == "refuse": _lead(men, at, 1)
		return
	# the hinge is a place: whoever can stand near enough and be hurt least for it
	var near := {"hammer": 1, "envelop": 1, "reserve": 2}[k] as int
	if k == "envelop" and int(b.plan.hinge) < 0:
		# it isn't settled yet, but it won't be far from here
		_lead(men, at, 1)
		return
	if b.side_units("A").any(func(u: Unit) -> bool: return u.acted and HexMap.dist(u, at) <= near): return
	# there are three turns before anyone comes out of hiding, so nobody runs there alone on the first of them
	var bold := BOLD * 2 if k == "envelop" else 2 if b.turn <= int(b.plan.n) else BOLD
	var go := {}
	for u: Unit in men:
		var rg := b.move_range(u)
		for i: int in rg:
			var h: Cell = rg[i].h
			if HexMap.dist(h, at) > near or b.threat_at(u, h) > bold: continue
			var s: float = u.hp * 0.3 + b.terr_def(h, u) * 20 - b.threat_at(u, h) * 6.0 - HexMap.dist(h, at)
			var hit: Unit = null
			for t in b.targets_from(u, h): if hit == null or b.forecast(u, t, h).a.dmg > b.forecast(u, hit, h).a.dmg: hit = t
			if hit: s += b.forecast(u, hit, h).a.dmg * 0.6
			if go.is_empty() or s > go.s: go = {"s": s, "u": u, "h": h, "t": hit}
	if go.size():
		if go.t: b.order_attack(go.u, go.t, go.h)
		else:
			b.order_move(go.u, go.h)
			if b.can_order(go.u): b.finish_unit(go.u)
	elif k == "reserve": _lead(men, at, 1)

## too far for this turn: the quickest there make for it when they've nobody to strike
func _lead(men: Array, at: Cell, n: int) -> void:
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, at) * 10 - x.mv * 2 < HexMap.dist(y, at) * 10 - y.mv * 2)
	for u: Unit in men.slice(0, n): u.goal_q = at.q; u.goal_r = at.r

## what it does before the first turn
func before() -> void:
	if b.scenario and pieces and not b.turn_started: b.scenario.bot_piece(self, "before")

func turn() -> void:
	if not Pursuit.on(b): _orders()
	if b.scenario and pieces and not b.over and not Pursuit.on(b): b.scenario.bot_piece(self, "after")
	if Pursuit.on(b) and not b.over: _pursue()

## the enemy has broken: choose what the last turn goes on, and spend it
func _pursue() -> void:
	if Pursuit.asking(b): chase = Pursuit.survey(b)
	if Pursuit.asking(b): Pursuit.choose(b, Pursuit.best(b))
	if b.over: return
	if b.pursuit.k == "camp":
		var near := Pursuit.near_camp(b)
		if near.size(): b.order_move(near[0], Army.camp(b, "B")); b.finish_unit(near[0])
	else:
		for row in Pursuit.catch_list(b):
			if b.over: return
			if row[1].alive() and b.can_order(row[0]): b.order_attack(row[0], row[1], row[2])
	if not b.over: b.end_player_turn()

## the best a company could do with a blow of its own this turn, 0 when there's nobody to strike
func best_blow(u: Unit) -> float:
	var best := 0.0
	var rg := b.move_range(u)
	for i: int in rg:
		for t in b.targets_from(u, rg[i].h):
			var f := b.forecast(u, t, rg[i].h)
			best = maxf(best, f.a.dmg + f.kill_p * 40 - (f.c.dmg if f.c else 0.0))
	return best

func _orders() -> void:
	if b.scenario and pieces: b.scenario.bot(self, false)
	if b.over or Pursuit.on(b): return
	_quarters()
	var hero := b.hero_of("A")
	# (with "advance" whoever has nobody in reach goes on by himself, which no player can tell him to. Without it the bot would
	# have to spend its command on marching)
	if b.mode != "war": for u in b.side_units("A"):
		if u.hero or u.king or u.order == "hold": continue
		var usual := Battle.default_order(u.d)
		u.order = "advance" if goes_on and usual == "follow" else usual if goes_on else "with"
	if b.scenario and pieces: b.scenario.bot_piece(self, "orders")
	if b.over or Pursuit.on(b) or (b.scenario and pieces and b.scenario.bot_has_it()): return
	_commands(hero)
	_near_elephants()
	_break_plan()
	if b.over or Pursuit.on(b): return
	_borrow()
	_relieve()
	if b.over or Pursuit.on(b): return
	var list: Array[Unit] = []
	for u in b.side_units("A"):
		if b.can_order(u): list.append(u)
	var key := func(u: Unit) -> int: return (1 if u.hero or u.king else 0) * 2 + (0 if u.cls in ["missile", "siege", "skirm"] else 1)
	list.sort_custom(func(x, y): return key.call(x) < key.call(y))
	for i in list.size() + 1:
		if i == list.size() - 1: _spare(hero)
		# the line has moved and perhaps opened a way to it
		if i == list.size() / 2: _break_plan()
		if b.over or Pursuit.on(b): return
		var u: Unit = list[mini(i, list.size() - 1)] if list.size() else null
		if u == null or not u.alive() or u.acted: continue
		if u.hero or u.king: hero_turn(u); continue
		if rivals: Rivals.look(b)
		if watch.is_valid(): watch.call()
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
		if can and b.cp >= b.cost(u) and Breath.worn(b, u):
			var P = b.ai_pick(u, "advance")
			if P and Breath.pull_out(b, u, P): b.pay(u); u.acted = true; b.after_action(); continue
		if not can or b.cp < b.cost(u): continue
		b.pay(u); b.ai_unit(u, "advance"); b.after_action()
	# with everybody's blows struck there may be somebody his men could finish
	if not b.over and not Pursuit.on(b): _borrow()
	if not b.over and not Pursuit.on(b): _call_in()
	if b.scenario and pieces and not b.over and not Pursuit.on(b): b.scenario.bot(self, true)

# ------------------------------------------------------------------ the marshal on the wing (Rivals)

## called before each order, for a probe that wants to see what there was to choose from
var watch := Callable()
## favours and borrowed men, while they last. Off, it fights as if the marshal weren't there
var rivals := true
const WASTED := 25.0          ## the most a company's own blow may be worth for it to be sent to relieve his men instead
const SURE := 0.6             ## how likely a blow has to be to finish somebody before a favour goes on it

## the company it promised to Seleucus stays by his elephants, and strikes whoever it can from there
func _near_elephants() -> void:
	if not Rivals.on(b) or int(Rivals.of(b).tied) == 0 or b.turn >= Rivals.TIED: return
	var u := b.unit_by_id(int(Rivals.of(b).tied))
	var e := Rivals.men(b)[0]
	if not b.can_order(u) or not e.alive() or b.cp < b.cost(u): return
	var rg := b.move_range(u)
	var go: Cell = null
	var hit: Unit = null
	var bs := -1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		var off := HexMap.dist(h, e)
		var s := -20.0 * maxi(0, off - Rivals.KEEP) - b.nearest_dist(h, b.side_units("B")) * 0.5 - b.threat_at(u, h) * 2.0 + b.terr_def(h, u) * 10.0
		var t: Unit = null
		for o in b.targets_from(u, h):
			var f := b.forecast(u, o, h)
			if Standing.pays(u, o, f) and (t == null or f.a.dmg > b.forecast(u, t, h).a.dmg): t = o
		if t: s += b.forecast(u, t, h).a.dmg
		if s > bs: bs = s; go = h; hit = t
	if hit: b.order_attack(u, hit, go); return
	if go != b.hex_of(u): b.order_move(u, go)
	if b.can_order(u): b.finish_unit(u)

## his men, when one of them could finish somebody he isn't going for
func _borrow() -> void:
	if not rivals or Rivals.why_not_borrow(b) != "": return
	var going := Rivals.plan(b)
	var best := {}
	for u in Rivals.men(b):
		if not u.alive() or u.routed or u.acted: continue
		var rg := b.move_range(u)
		for i: int in rg:
			for t in b.targets_from(u, rg[i].h):
				if t.ai == "watch" or going.get(u.id, {}).get("strike", -1) == t.id: continue
				var f := b.forecast(u, t, rg[i].h)
				var p := RivalMind.breaks(b, u, t, f)
				if p >= SURE and (best.is_empty() or p > best.p): best = {"p": p, "u": u, "t": t, "h": rg[i].h}
	if best.is_empty() or not Rivals.borrow(b): return
	b.order_attack(best.u, best.t, best.h)

## [company of yours, the hex to stop on, his company]: every way there is to relieve one of the marshal's in trouble so that it's
## clear of the enemy, marching there first if need be
static func reliefs(b: Battle) -> Array:
	var out := []
	if not Rivals.on(b) or Rivals.of(b).saved or int(Rivals.of(b).borrowed) == b.turn: return out
	for o in Rivals.men(b):
		if not Rivals.in_trouble(o) or not b.in_contact(o): continue
		for h in b.map.neighbors(b.hex_of(o)):
			if not Rivals.clear(b, h): continue
			for u in b.side_units("A"):
				if not Rivals.yours(u) or u.hero or u.cls == "siege" or u.away or not b.can_order(u) or b.cp < b.cost(u): continue
				if (h == b.hex_of(u) or b.unit_at(h) == null and b.move_range(u).has(h.i)) and Rivals._can_swap(b, u, o, h): out.append([u, h, o])
	return out

## a fresh company goes in for his when it has nothing much to strike itself
func _relieve() -> void:
	if not rivals or b.over or Pursuit.on(b): return
	var best := []
	var least := WASTED
	for x: Array in reliefs(b):
		if x[0].rng.y > 1 or x[0].hp < x[0].maxhp * 0.6: continue
		var s := best_blow(x[0])
		if s < least: least = s; best = x
	if best.is_empty(): return
	if best[1] != b.hex_of(best[0]): b.order_move(best[0], best[1])
	if best[2] in Rivals.relief(b, best[0]): Rivals.relieve(b, best[0], best[2])

## what there is to decide about the marshal as our orders begin, for the probes: how many ways there are to
## {save: relieve his men, break the enemy on them or drive him off, leave: break somebody he's likely to break himself, theft: break
## somebody he has been at, set: strike somebody and make him likely to break them, or sure to, when he wasn't, borrow: have his men break somebody he isn't going for}
static func chances(b: Battle) -> Dictionary:
	var n := {"save": 0, "leave": 0, "theft": 0, "set": 0, "borrow": 0}
	if not Rivals.on(b) or not Rivals.of(b).came or Pursuit.on(b): return n
	n.save += reliefs(b).size()
	var going := Rivals.plan(b)
	for u in b.side_units("A"):
		if not Rivals.yours(u) or not b.can_order(u) or b.cp < b.cost(u): continue
		var rg := b.move_range(u)
		var hits := {}
		for i: int in rg: for t in b.targets_from(u, rg[i].h):
			var f := b.forecast(u, t, rg[i].h)
			if Rivals.drives_off(b, t, f, rg[i].h): n.save += 1
			if not hits.has(t) or f.a.dmg > hits[t][0].a.dmg: hits[t] = [f, rg[i].h]
		for t: Unit in hits:
			var f: Dictionary = hits[t][0]
			var his := Rivals.finisher(b, t)
			if Rivals.may_break(b, u, t, f):
				var k := Rivals.touches(b, t)
				if k == "save": n.save += 1
				elif k == "theft": n.theft += 1
				elif his > 0: n.leave += 1
			elif not t.counted and Rivals.after(b, u, t, f, hits[t][1]) > his: n.set += 1
	if Rivals.why_not_borrow(b) == "":
		for u in Rivals.men(b):
			if not u.alive() or u.routed or u.acted: continue
			var rg := b.move_range(u)
			for i: int in rg: for t in b.targets_from(u, rg[i].h):
				if going.get(u.id, {}).get("strike", -1) != t.id and RivalMind.breaks(b, u, t, b.forecast(u, t, rg[i].h)) >= SURE: n.borrow += 1
	return n

## what the marshals owe us, once everybody has had his orders
func _call_in() -> void:
	if not rivals: return
	if Rivals.why_not_call(b, "perdiccas") == "":
		for u in Rivals.call_on(b, "perdiccas"):
			for t in b.targets_from(u, b.hex_of(u)):
				if t.ai == "watch" or RivalMind.breaks(b, u, t, b.forecast(u, t)) < SURE: continue
				if Rivals.call_in(b, "perdiccas", u): b.order_attack(u, t, b.hex_of(u))
				return
	for x: Array in [["craterus", func(u: Unit) -> bool: return u.mor < 25.0 and u.hp > u.maxhp * 0.4], ["seleucus", func(u: Unit) -> bool: return u.hp < u.maxhp * 0.3]]:
		if Rivals.why_not_call(b, x[0]) != "": continue
		for u in Rivals.call_on(b, x[0]):
			if b.in_contact(u) and x[1].call(u): Rivals.call_in(b, x[0], u); return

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
	if b.phase == "idle" and not b.over: before(); b.start()
	while not b.over:
		if b.turn > max_turns: return {"win": false, "stall": true, "turns": b.turn}
		turn()
		b.events.clear()
		if not b.over: b.end_player_turn()
		b.events.clear()
	var h := b.hero_of("A")
	return {"win": b.won, "stall": false, "turns": b.turn, "lost": b.lost, "slain": b.slain, "hero_hp": h.hp if h else 0.0, "text": b.end_text}
