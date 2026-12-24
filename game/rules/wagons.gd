class_name Wagons
extends RefCounted
## Eryx, stormed: on turns 2, 4 and 6, until the gate falls, there's a loaded wagon outside it with its pole pointing down
## the slope at whichever straight row of hexes has most of our men in it. When our turn is over they let it go.
## Foot with their shields locked lose a twentieth and it goes over them. Anyone else in its way loses a third and stops
## it. If they step aside it runs on to whatever is behind them. His own men know to get out of the way.
## (The Thracians tried it on the Haemus pass. Nobody was killed.)
##
## The scenario's state.piece: {i: the hex it stands on, or -1, dir: the way it points, seen: has anyone said what it is}

const TURNS := [2, 4, 6]
const RUN := 7                 ## how many hexes it rolls
const OVER := 0.05             ## of their full strength
const CAUGHT := 0.35
const DOWN := [4, 5]           ## the two directions that lead away from the wall and downhill

static func fresh() -> Dictionary: return {"i": -1, "dir": 0, "seen": false}

static func tidy(o: Dictionary) -> Dictionary:
	return {"i": int(o.get("i", -1)), "dir": int(o.get("dir", 0)), "seen": bool(o.get("seen", false))}

static func of(b: Battle) -> Dictionary:
	if not b.scenario is ChapterEryxB: return {}
	if not b.scenario.state.has("piece"): b.scenario.state.piece = fresh()
	return b.scenario.state.piece

static func standing(b: Battle) -> bool: return int(of(b).get("i", -1)) >= 0

static func _gate(b: Battle) -> Cell:
	for c in b.map.cells: if c.has_gate() and c.gate_side == "B": return c
	return null

## the hexes a wagon let go from here would run over, its own first. Woods, heights and walls stop it
static func _run(b: Battle, from: Cell, dir: int) -> Array[Cell]:
	var out: Array[Cell] = [from]
	var c := from
	for i in RUN:
		c = King._next(b, c, dir)
		if c == null or c.edge or c.cost() >= 4: break
		out.append(c)
	return out

static func lane(b: Battle) -> Array[Cell]:
	if not standing(b): return []
	return _run(b, b.map.cells[int(of(b).i)], int(of(b).dir))

## our turn begins: is there one out there today
static func bring(b: Battle) -> void:
	var p := of(b)
	p.i = -1
	var g := _gate(b)
	if g == null or not b.turn in TURNS or Plan.general(b) == null: return
	var best := -1.0
	for n in b.map.neighbors(g):
		if n.row <= g.row or b.unit_at(n) or n.fire > 0 or n.cost() >= 4: continue
		for dir: int in DOWN:
			var s := 0.0
			var run := _run(b, n, dir)
			for c in run:
				var o := b.unit_at(c)
				if o and o.side == "A": s += 1.0 + (0.4 if o.cls == "siege" else 0.0)
			# with nobody in the way of any of them he points it at where the most of us are near
			for u in b.side_units("A"): if b.nearest_dist(u, run) <= 1: s += 0.05
			if s > best: best = s; p.i = n.i; p.dir = dir
	if int(p.i) < 0: return
	b.emit("wagon", {"what": "stands", "i": p.i, "dir": p.dir, "lane": lane(b).map(func(c: Cell) -> int: return c.i), "hits": []})
	b.log_chron("There's a loaded wagon outside the gate, pointing down the hill.", "bad")
	if not p.seen:
		p.seen = true
		b.scenario.say([{"c": "scout", "t": "They've rolled a wagon out in front of the gate, loaded with stone. It's pointing down the hill at us."},
			{"c": "ptolemy", "t": "The Thracians tried that on us once. Get out of its way, or get the foot under their shields and let it go over. And look what's behind you before you step aside."}])

## what it would do if they let it go now: [{id, dmg, over}], in the order it would meet them. The last is where it stops,
## unless it goes over everyone
static func forecast(b: Battle) -> Array:
	var out := []
	for c in lane(b):
		var o := b.unit_at(c)
		if o == null or o.side != "A": continue
		var over := o.wall
		out.append({"id": o.id, "dmg": maxi(1, Battle.jround(o.maxhp * (OVER if over else CAUGHT))), "over": over})
		if not over: break
	return out

## his turn begins, and they knock the chocks out
static func roll(b: Battle) -> void:
	if not standing(b): return
	var p := of(b)
	var run := lane(b)
	var hits := forecast(b)
	var stop := run[-1]
	if hits.size() and not hits[-1].over: stop = b.hex_of(b.unit_by_id(hits[-1].id))
	b.emit("wagon", {"what": "rolls", "i": stop.i, "dir": p.dir, "lane": run.map(func(c: Cell) -> int: return c.i), "hits": hits})
	p.i = -1
	if hits.is_empty(): b.log_chron("The wagon came down the hill and hit nobody.", "good")
	for x: Dictionary in hits:
		var u := b.unit_by_id(x.id)
		if not u.alive(): continue
		b.apply_damage(u, x.dmg, null)
		b.emit("hurt", {"id": u.id, "dmg": x.dmg, "hp": u.hp, "why": "wagon"})
		b.log_chron(("The wagon went over %s's shields for [b]%d[/b]." if x.over else "The wagon ran into %s for [b]%d[/b].") % [u.name, x.dmg], "bad")

## the gate is down and there's nobody left to let it go
static func gone(b: Battle) -> void:
	if not standing(b): return
	b.emit("wagon", {"what": "gone", "i": int(of(b).i), "dir": int(of(b).dir), "lane": [], "hits": []})
	of(b).i = -1

# ------------------------------------------------------------------ under their shields

## any foot in its way can lock shields for it, whether or not they've been taught the shield wall
static func why_not(b: Battle, u: Unit) -> String:
	if not standing(b): return "There's no wagon"
	if u == null or not u.cls in Battle.INF: return "Only foot with shields can do this"
	if not b.can_order(u) or u.away or Pursuit.on(b): return "They've had their turn"
	if u.moved_now: return "They have to stand still for this"
	if not b.hex_of(u) in lane(b): return "They aren't in its way"
	return ""

static func lock(b: Battle, u: Unit) -> bool:
	if why_not(b, u) != "" or not b.pay(u): return false
	u.wall = true
	b.text(u, "Shield wall", "warn")
	b.log_chron("%s got under their shields." % u.name)
	b.finish_unit(u)
	return true

## strength this company would lose by standing on each hex when his turn begins
static func perils(b: Battle, u: Unit) -> Dictionary:
	var out := {}
	var n := u.maxhp * (OVER if u.wall else CAUGHT) if u else 1.0
	for c in lane(b):
		out[c.i] = n
		# whoever is standing up in front stops it
		var o := b.unit_at(c)
		if u and o and o != u and o.side == "A" and o.acted and not o.wall: break
	return out

# ------------------------------------------------------------------ the bot

static func bot(b: Battle, last: bool) -> void:
	if not standing(b): return
	var way := lane(b)
	for u in b.side_units("A"):
		if b.over or not standing(b): return
		if not b.hex_of(u) in way or not b.can_order(u) or not forecast(b).any(func(x: Dictionary) -> bool: return x.id == u.id): continue
		if last:
			if why_not(b, u) == "" and b.cp >= b.cost(u): lock(b, u)
		elif u.cls == "siege" and b.cp >= b.cost(u):
			# one step to the side. It can shoot from there next turn
			var rg := b.move_range(u)
			var to: Cell = null
			for i: int in rg:
				var c: Cell = rg[i].h
				if c in way: continue
				if to == null or int(rg[i].c) < int(rg[to.i].c) or (int(rg[i].c) == int(rg[to.i].c) and b.threat_at(u, c) < b.threat_at(u, to)): to = c
			if to:
				b.order_move(u, to)
				b.finish_unit(u)
