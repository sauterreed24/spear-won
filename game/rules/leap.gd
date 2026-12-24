class_name Leap
extends RefCounted
## Carthage: over the wall. At the town of the Mallians, in the winter of 326 to 325, the ladders broke behind Alexander, and he jumped down
## inside with three men. They got to him with an arrow in his lung.
##
## Once, standing beside the wall, the king may jump down on the other side. For two turns he takes half of any blow,
## every company of his within four hexes leaves what it was doing and goes for him, and a quarter within four can do
## nothing. If no company of ours ends a turn beside him in that time he is struck down, which costs what it always does.
## When he is dead one of the companies can go, and it is lost if nobody gets to it.
##
## scenario.state.leap: {id, n: the turn he went, i: where he landed, got: somebody has reached him, over}

const TURNS := 2
const PULL := 4
const HALF := 0.5

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("leap", {}) if b.scenario else {}
static func gone(b: Battle) -> bool: return not of(b).is_empty()

static func tidy(s: Dictionary) -> void:
	if s.has("leap"): for k: String in ["id", "n", "i"]: s.leap[k] = int(s.leap[k])

## whoever is in there now, while it lasts
static func who(b: Battle) -> Unit:
	var s := of(b)
	if s.is_empty() or s.over or b.turn >= int(s.n) + TURNS: return null
	var u := b.unit_by_id(int(s.id))
	return u if u and u.alive() else null

# ------------------------------------------------------------------ who can go, and where

static func why_not(b: Battle, u: Unit) -> String:
	if gone(b): return "It has been done once today"
	if b.phase != "player" or Pursuit.on(b) or not b.can_order(u): return "Not now"
	if not u.king:
		if King.unit(b): return "The king won't let anybody else go first"
		if bool(b.king.get("out", false)): return "Nobody will follow another one over today"
		if not b._ours(u) or u.hero or not u.cls in Battle.FOOT or u.mounted: return "A company of foot has to do it"
	return "" if spots(b, b.hex_of(u)).size() else "He has to be beside the wall" if u.king else "They have to be beside the wall"

## where somebody standing here could land
static func spots(b: Battle, from: Cell) -> Array[Cell]:
	var out: Array[Cell] = []
	for w in b.map.neighbors(from):
		if w.t != "wall" or from.col >= w.col: continue
		for c in b.map.neighbors(w):
			if c.col > w.col and not c.edge and c.cost() < 99 and b.unit_at(c) == null and not c in out: out.append(c)
	return out

## what it costs if nobody gets there
static func price(b: Battle, u: Unit) -> String:
	if not u.king: return "the company is lost"
	var left := King.now_left(b)
	return "he is carried off and it costs him %d of the %d charges he has left" % [King.HURT, left] if left >= King.HURT else "it kills him"

static func _draws(b: Battle, at: Cell) -> Array: return b.side_units("B").filter(func(o: Unit) -> bool: return pulled(o) and HexMap.dist(o, at) <= PULL)
static func pulled(o: Unit) -> bool: return o.side == "B" and o.boss == "" and not o.routed and o.ai != "watch"

## what would come of it: {foes: [ids of the companies that would turn on him], quarters: [names], dmg: the most he could
## lose on their next turn, hp: what he has, near: [ids of ours that could be beside him this turn], price}
static func forecast(b: Battle, u: Unit, c: Cell) -> Dictionary:
	var from := b.hex_of(u)
	var was := b.intent
	var stood := [u.facing, u.acted, u.moved_now]
	b.place_unit(u, c)
	u.facing = HexMap.dir_to(from, c); u.acted = true; u.moved_now = true
	b.scenario.state.leap = {"id": u.id, "n": b.turn, "i": c.i, "got": false, "over": false}
	b.compute_intent()
	var out := {"foes": _draws(b, c).map(func(o: Unit) -> int: return o.id), "dmg": int(b.intent.hits.get(u.id, 0)), "hp": int(u.hp), "price": price(b, u),
		"quarters": b.scenario.quarters_held().filter(func(q: Dictionary) -> bool: return stops(b, q)).map(func(q: Dictionary) -> String: return q.n), "near": _near(b, u, c)}
	b.scenario.state.erase("leap")
	b.place_unit(u, from)
	u.facing = stood[0]; u.acted = stood[1]; u.moved_now = stood[2]
	b.intent = was
	return out

## ours who could end this turn beside that hex
static func _near(b: Battle, u: Unit, c: Cell) -> Array:
	var out := []
	for o in b.side_units("A"):
		if o == u or not helps(o) or not b.can_order(o): continue
		var rg := b.move_range(o)
		if b.map.neighbors(c).any(func(n: Cell) -> bool: return rg.has(n.i)): out.append(o.id)
	return out

static func helps(o: Unit) -> bool: return o.side == "A" and o.alive() and not o.routed and not o.king and o.cls != "siege"

static func words(b: Battle, u: Unit, c: Cell) -> String:
	var f := forecast(b, u, c)
	var t := "Once. For %d turns %s half of any blow and every enemy within %d hexes goes for %s (%d now)." % [TURNS, "he takes" if u.king else "they take", PULL, "him" if u.king else "them", f.foes.size()]
	if f.quarters.size(): t += " While it lasts nothing comes out of %s." % " or ".join(f.quarters)
	return t + " If none of ours is beside %s when you end this turn or the next, %s." % ["him" if u.king else "them", f.price]

# ------------------------------------------------------------------ going

static func go(b: Battle, u: Unit, c: Cell) -> bool:
	if why_not(b, u) != "" or not c in spots(b, b.hex_of(u)) or not b.pay(u): return false
	var from := b.hex_of(u)
	b.scenario.state.leap = {"id": u.id, "n": b.turn, "i": c.i, "got": false, "over": false}
	b.follow = {}
	b.place_unit(u, c)
	u.moved_now = true
	u.facing = HexMap.dir_to(from, c)
	b.emit("leap", {"what": "in", "id": u.id, "from": from.i, "i": c.i, "facing": u.facing, "ids": _draws(b, c).map(func(o: Unit) -> int: return o.id)})
	b.log_chron("%s jumped down inside the wall." % ("The king" if u.king else u.name), "gold")
	b.scenario.on_move(u, c)
	b.arrived(u)
	b.finish_unit(u)
	return true

## the man this company can't leave alone, or null
static func draws(b: Battle, o: Unit) -> Unit:
	var u := who(b)
	return u if u and pulled(o) and HexMap.dist(o, u) <= PULL else null

## is this quarter too busy with him to do anything
static func stops(b: Battle, q: Dictionary) -> bool:
	var u := who(b)
	return u != null and HexMap.dist(b.map.cells[int(q.i)], u) <= PULL

## a side's turn is about to begin. Ours has just ended when his does
static func turn(b: Battle, t: int, side: String) -> void:
	var s := of(b)
	if s.is_empty() or s.over: return
	var u := b.unit_by_id(int(s.id))
	if u == null or not u.alive(): s.over = true; return
	if side == "B":
		if s.got: return
		for n in b.map.neighbors(b.hex_of(u)):
			var o := b.unit_at(n)
			if o == null or not helps(o): continue
			s.got = true
			b.emit("leap", {"what": "reached", "id": u.id, "by": o.id})
			b.log_chron("%s got through to %s." % [o.name, "the king" if u.king else u.name], "gold")
			return
		return
	if t < int(s.n) + TURNS: return
	s.over = true
	b.emit("leap", {"what": "out" if s.got else "lost", "id": u.id})
	if s.got: return
	b.log_chron("Nobody got to %s in time." % ("the king" if u.king else u.name), "bad")
	u.hp = 0
	b.die(u, null)

# ------------------------------------------------------------------ the bot

## he goes when somebody can be beside him this turn, they won't have the better of him, and it shuts something down
static func bot_orders(b: Battle) -> void:
	if gone(b) or b.scenario.quarters_held().is_empty(): return
	var u := King.unit(b)
	if u == null:
		for o in b.side_units("A"): if why_not(b, o) == "" and o.hp > o.maxhp * 0.7: u = o; break
	if u == null or not b.can_order(u) or (u.king and King.now_left(b) < King.HURT): return
	var rg := b.move_range(u)
	var best := {}
	for i: int in rg:
		for c in spots(b, rg[i].h):
			if best.has(c.i) or b.nearest_dist(c, b.side_units("A").filter(func(o: Unit) -> bool: return o != u and helps(o))) > 5: continue
			best[c.i] = [rg[i].h, c]
	var pick := []
	var bs := 0.0
	for x: Array in best.values():
		var q: Array = b.scenario.quarters_held().filter(func(k: Dictionary) -> bool: return HexMap.dist(b.map.cells[int(k.i)], x[1]) <= PULL)
		if q.is_empty(): continue
		var f := forecast(b, u, x[1])
		if f.near.is_empty() or f.dmg > u.hp * 0.7: continue
		var s: float = 20.0 * q.size() + f.foes.size() * 4.0 - f.dmg * 0.4 + 5.0 * mini(3, f.near.size())
		if s > bs: bs = s; pick = [x[0], x[1], f.near]
	if pick.is_empty(): return
	if pick[0] != b.hex_of(u): b.order_move(u, pick[0])
	if not go(b, u, pick[1]) or b.over: return
	reach_him(b)

## somebody who can be beside him goes there, striking whoever is in reach
static func reach_him(b: Battle) -> void:
	var u := who(b)
	if u == null or of(b).got or b.map.neighbors(b.hex_of(u)).any(func(n: Cell) -> bool: return b.unit_at(n) != null and helps(b.unit_at(n))): return
	var best := []
	for o in b.side_units("A"):
		if not helps(o) or not b.can_order(o) or (b.cp < b.cost(o) and o.paid < 0): continue
		var rg := b.move_range(o)
		for n in b.map.neighbors(b.hex_of(u)):
			if not rg.has(n.i): continue
			var s := o.hp - b.threat_at(o, n) * 8.0 - (60.0 if o.hero else 0.0) - (40.0 if o.cls == "missile" else 0.0)
			if best.is_empty() or s > best[0]: best = [s, o, n]
	if best.is_empty(): return
	var o: Unit = best[1]
	b.order_move(o, best[2])
	if not b.can_order(o): return
	var tg := b.targets_from(o, b.hex_of(o))
	if tg.is_empty(): b.finish_unit(o)
	else:
		tg.sort_custom(func(x: Unit, y: Unit) -> bool: return b.forecast(o, x).a.dmg > b.forecast(o, y).a.dmg)
		b.order_attack(o, tg[0], b.hex_of(o))
