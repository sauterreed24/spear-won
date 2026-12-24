class_name Bolting
extends RefCounted
## Elephants that have had enough. At the Hydaspes in 326 the wounded beasts of Porus ran wild and trampled his men as
## well as Alexander's.
##
## An elephant that is hurt by somebody and has less than half its strength left runs three hexes straight away from
## him, over whoever is in the way, ours or theirs. Each of them loses a fifth of their full strength. It does it once,
## and the turn after that its drivers can do nothing with it. A general's own beast has better drivers, and Drivers
## Hold (Foe) keeps the rest in hand.
##
## Unit.bolt: 0 never, 1 it has run and will lose its next turn, 2 it has run and that turn is behind it (or, for one of
## ours, is this one: Unit.wild says which turn that was). It takes no camp and no spear on the way. Battle.bolters: [[unit id, cell index of whoever hurt it]], for as long as a blow takes.
## In War they do it in a fight between armies (Fields) and nowhere else.

const RUN := 3
const UNDER := 0.5
const COST := 0.2

static func on(b: Battle) -> bool: return Army.on(b) or Fields.any(b)

static func can(b: Battle, u: Unit) -> bool:
	return u.cls == "ele" and u.boss == "" and u.bolt == 0 and not u.firm and not u.routed and u.alive() and (Army.on(b) or Fields.fights(b, u))

## somebody has hurt it (Battle.apply_damage). It runs when the blow is over
static func hurt(b: Battle, u: Unit, by: Unit) -> void:
	if by == null or not can(b, u) or u.hp >= u.maxhp * UNDER: return
	if not b.bolters.any(func(x: Array) -> bool: return x[0] == u.id): b.bolters.append([u.id, b.hex_of(by).i])

static func settle(b: Battle) -> void:
	while b.bolters.size():
		var x: Array = b.bolters.pop_front()
		var u := b.unit_by_id(x[0])
		if u and can(b, u) and not b.over: _run(b, u, b.map.cells[x[1]])

## where it would go: {dir, path: [Cell] it covers, hits: [Unit] it goes over}. With no free hex to end on it stays where
## it is and hurts whoever stands in front of it. `a` standing on `at` is somebody who hasn't marched there yet
static func route(b: Battle, u: Unit, from: Cell, a: Unit = null, at: Cell = null, stood: Cell = null) -> Dictionary:
	var here := stood if stood else b.hex_of(u)
	var dir := HexMap.dir_to(from, here)
	var way: Array[Cell] = []
	var there: Array = []
	var land := -1
	var c := here
	for i in RUN:
		c = King._next(b, c, dir)
		if c == null or c.edge or b.step_cost(u, c) >= 99: break
		var o := b.unit_at(c)
		if a: o = a if c == at else null if o == a else o
		if o == null and not (u.side == "B" and b.lair.has(c.i)): land = i
		way.append(c)
		there.append(o)
	var path: Array[Cell] = way.slice(0, land + 1)
	var hits: Array[Unit] = []
	for i in (land if land >= 0 else mini(1, way.size())): if there[i]: hits.append(there[i])
	return {"dir": dir, "path": path, "hits": hits}

static func cost(o: Unit) -> int: return maxi(1, Battle.jround(o.maxhp * COST))

static func _run(b: Battle, u: Unit, from: Cell) -> void:
	var r := route(b, u, from)
	var was := b.hex_of(u)
	u.bolt = 1
	u.acted = true; u.second = false
	var path := [[was.q, was.r]]
	for c: Cell in r.path: path.append([c.q, c.r])
	u.facing = r.dir
	b.emit("bolt", {"id": u.id, "path": path, "facing": u.facing, "hits": r.hits.map(func(o: Unit) -> int: return o.id)})
	b.log_chron("%s went mad with their wounds and bolted%s." % [b.chron_name(u), " over %s" % " and ".join(r.hits.map(func(o: Unit) -> String: return b.chron_name(o))) if r.hits.size() else ""], "good" if u.side == "B" else "bad")
	if r.path.size(): b.place_unit(u, r.path[-1])
	for o: Unit in r.hits:
		var n := cost(o)
		b.apply_damage(o, n, null)
		b.emit("hurt", {"id": o.id, "dmg": n, "hp": o.hp, "why": "bolt", "by": u.id})
	if r.path.size():
		if b.scenario: b.scenario.on_move(u, b.hex_of(u))
		b.arrived(u, false)
	b.check_boss_phases()

# ------------------------------------------------------------------ what a blow would start

## `a` strikes `d` from `from` and the forecast is `f`: every elephant that may bolt for it, usually none or one.
## [{id, p: how likely, path: [cell indexes], hits: [{id, dmg, dies}]}]
static func forecast(b: Battle, a: Unit, d: Unit, from: Cell, f: Dictionary) -> Array:
	var out := []
	if can(b, d):
		var p: float = _chance(d, f.a) - f.kill_p if not _routs(b, d, a, f.a) else 0.0
		if p > 0.005: out.append(_tell(route(b, d, from, a, from), d, p))
	if f.c and can(b, a):
		var p: float = (1.0 - f.kill_p) * _chance(a, f.c) - f.die_p if not _routs(b, a, d, f.c) else 0.0
		if p > 0.005: out.append(_tell(route(b, a, b.hex_of(d), a, from, from), a, p))
	return out

static func _tell(r: Dictionary, u: Unit, p: float) -> Dictionary:
	return {"id": u.id, "p": clampf(p, 0.0, 1.0), "path": r.path.map(func(c: Cell) -> int: return c.i),
		"hits": r.hits.map(func(o: Unit) -> Dictionary: return {"id": o.id, "dmg": cost(o), "dies": o.hp <= cost(o)})}

## how likely this blow is to take it under half
static func _chance(u: Unit, c: Dictionary) -> float: return Battle.kill_chance(c.dmg, c.crit, maxf(1.0, floorf(u.hp - u.maxhp * UNDER) + 1.0))

## a beast with no heart left runs with the rest and doesn't bolt
static func _routs(b: Battle, u: Unit, by: Unit, c: Dictionary) -> bool: return u.mor - b.dread(u, c.dmg, by, c.flank, c.press) <= 0.0

## has it gone mad, or is this the turn that costs it? Nobody can give it another
static func out_of_hand(b: Battle, u: Unit) -> bool: return u.bolt == 1 or (u.bolt == 2 and u.wild == b.turn)

## the plain words for it
static func words(b: Battle, x: Dictionary) -> String:
	var u := b.unit_by_id(x.id)
	var over: Array = x.hits.map(func(h: Dictionary) -> String: return "%s -%d" % [b.unit_by_id(h.id).name, h.dmg])
	return "%s %s and lose a turn%s" % [u.name, "will bolt" if x.p > 0.98 else "may bolt (%d%%)" % roundi(x.p * 100), ". In the way: " + ", ".join(over) if over.size() else ""]

## what that is worth to the company that is thinking of striking
static func worth(b: Battle, u: Unit, t: Unit, from: Cell, f: Dictionary) -> float:
	if u.cls != "ele" and t.cls != "ele": return 0.0
	var s := 0.0
	for x: Dictionary in forecast(b, u, t, from, f):
		s += x.p * (12.0 if x.id == t.id else -12.0)
		for h: Dictionary in x.hits:
			var o := b.unit_by_id(h.id)
			var v: float = h.dmg + (25.0 if h.dies else 0.0) + (15.0 if o.hero or o.king else 0.0)
			s += x.p * v * (1.0 if o.side != u.side else -1.0)
	return s

## add to what we know of his next turn the elephants it may set running, his and ours, and what they'd do to us
static func foresee(b: Battle, out: Dictionary) -> void:
	out.bolts = []
	if not on(b): return
	for x: Dictionary in out.list:
		var e := b.unit_by_id(x.e)
		var t := b.unit_by_id(x.t)
		if e.cls != "ele" and t.cls != "ele": continue
		var from := b.map.hex_at(x.q, x.r)
		for f: Dictionary in forecast(b, e, t, from, b.forecast(e, t, from)):
			out.bolts.append(f)
			for h: Dictionary in f.hits: if b.unit_by_id(h.id).side == "A": out.hits[h.id] = out.hits.get(h.id, 0) + h.dmg
