class_name Tablet
extends RefCounted
## Luceria. Lucius Papirius Cursor has written down how you win, and his army is drawn up against it.
##
## Every blow of ours does harm in one of four ways (kind). At any time he is ready for one of them: a blow of that kind does
## less, and a company of his that is broken in any other way costs his army more. When our turn ends he looks at which
## way has hurt him most over our last two turns, and gets ready for that one instead. So he can be taught, and in the turn after he
## has turned round the thing he was ready for before does more than it ever did.
##
## Behind his line stands a reserve. It goes once, to whichever end of the line has been hurt more.
##
## scenario.state.tab: {ready: the kind he's ready for, since: the turn he got ready, now and last: {kind: harm done this turn and the turn
## before}, ends: [harm done to the north end, and to the south], roles: {unit id: "spear" / "horse" / "reserve"}, sent: 0 while the
## reserve stands, or -1 north and 1 south, when: the turn it went, go: {k: what he gets ready for, end: where the reserve goes or 0} written
## down as our turn ends, moved: the turn of the last trumpet, was: what he was ready for before it, n: how many there have been, blow: the kind of the last blow}
##
## The tablet never lies: next() is what he would do if the turn ended now, and turn_ending writes that down. No dice.
##
## The campaign keeps how the last few battles were won: Campaign.data.ways: [{side, shot, charge, front: harm done, king: the turn he charged or 0}]

const KINDS := ["side", "shot", "charge", "front"]
const BLUNT := 0.5               ## what a blow he was ready for does
const BARE := 1.5                ## and one of the kind he has just stopped getting ready for, in the turn after the trumpet
const BACK := 1.4                ## how hard they strike back at the first
const SLOW := 0.5                ## and at the second
const PRICE := 3                 ## morale it costs them when a company is broken in a way he wasn't, on top of losing it
const KEEP := 2                  ## turns he stays with what he's ready for
const MORE := 1.2                ## how much worse than that something has to be before he turns to it
const LEAST := 25                ## harm in two turns that isn't worth a trumpet
const GOES := 5                  ## the turn the reserve goes, if none of his foot has run before that
const OPEN := 45                 ## the gates of Luceria open when their army has no more than this
const HUNGRY := 12               ## from this turn the town is starving
const HUNGER := 5                ## and what each turn of that costs us
const BATTLES := 4               ## how many he has read about
const FOUGHT := 400              ## and the harm it takes to make one worth reading about (at the Forks they mostly sat down)
const ROMANS := ["hastati", "principes", "triarii"]

# ------------------------------------------------------------------ the four ways

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("tab", {}) if b and b.scenario else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()
static func ready(b: Battle) -> String: return str(of(b).get("ready", ""))

## which of the four a blow is
static func kind(a: Unit, ranged: bool, flank: int) -> String:
	if ranged: return "shot"
	if a.king or a.cls in ["cav", "lcav", "ele", "chariot"]: return "charge"
	return "side" if flank > 0 else "front"

static func none() -> Dictionary: return {"side": 0, "shot": 0, "charge": 0, "front": 0}

## what a blow of ours does to somebody who was waiting for it
static func dulls(b: Battle, a: Unit, d: Unit, ranged: bool, flank: int, mods: Array) -> float:
	if not on(b) or a.side != "A" or d.side != "B" or d.routed or b.scenario.bot_how == "off": return 1.0
	var k := kind(a, ranged, flank)
	if k == ready(b): mods.append(["Papirius expected this", BLUNT]); return BLUNT
	if k == bare(b): mods.append(["He has just turned away from this", BARE]); return BARE
	return 1.0

## and what comes back from them
static func answers(b: Battle, a: Unit, d: Unit, ranged: bool, flank: int) -> Array:
	if not on(b) or a.side != "A" or d.side != "B" or d.routed or b.scenario.bot_how == "off": return []
	var k := kind(a, ranged, flank)
	return [BACK, "They were waiting for it"] if k == ready(b) else [SLOW, "They were looking the other way"] if k == bare(b) else []

## what he has turned his back on this turn, or "": the trumpet has gone, his men have only now moved, and what he was ready for
## before it is what they're worst placed for
static func bare(b: Battle) -> String:
	var t := of(b)
	return str(t.was) if t.size() and int(t.moved) > 0 and (b.turn == int(t.moved) + 1 and b.turn_side == "A" or b.turn == int(t.moved) and b.turn_side == "B") else ""

## what breaking this company in this way would cost them over and above
static func price(b: Battle, a: Unit, d: Unit, ranged: bool, flank: int) -> int:
	return PRICE if on(b) and a.side == "A" and d.side == "B" and not d.routed and d.boss == "" and not d.id in of(b).out and kind(a, ranged, flank) != ready(b) else 0

## a blow is about to land (every story battle keeps count, for Papirius to read about)
static func strikes(b: Battle, a: Unit, d: Unit, ranged: bool, flank: int, dmg: int) -> void:
	if b.mode != "story" or b.scenario == null or a.side != "A" or d.side != "B": return
	var k := kind(a, ranged, flank)
	var n := mini(dmg, ceili(d.hp))
	var st: Dictionary = b.scenario.state
	if not st.has("harm"): st.harm = none()
	st.harm[k] = int(st.harm[k]) + n
	if a.king and not st.harm.has("king"): st.harm.king = b.turn
	if not on(b): return
	var t := of(b)
	t.blow = k
	t.now[k] = int(t.now[k]) + n
	t.ends[0 if end_of(b, d) < 0 else 1] += n

## one of his has run, or been destroyed
static func broke(b: Battle, d: Unit, src: Unit) -> void:
	if not on(b) or d.side != "B" or d.boss != "" or src == null or src.side != "A": return
	var t := of(b)
	if d.id in t.out: return
	t.out.append(d.id)
	if t.blow == t.ready: return
	Army.hit(b, "B", PRICE, "unread", d.id)
	b.text(d, "He wasn't ready for that", "crit")

# ------------------------------------------------------------------ what he has read

## after a battle that was won: how it was done
static func keep(c: Campaign, b: Battle) -> void:
	if c == null or b == null or b.scenario == null or not b.scenario.state.has("harm"): return
	var h: Dictionary = b.scenario.state.harm
	if KINDS.reduce(func(n: int, k: String) -> int: return n + int(h.get(k, 0)), 0) < FOUGHT: return
	if not c.data.has("ways"): c.data.ways = []
	c.data.ways.append(h.duplicate())
	c.data.ways = c.data.ways.slice(-BATTLES)

## {n: battles he has read about, side, shot, charge, front: parts in a hundred, top: the greatest, king: the turn the king usually charges, or 0}
static func record(c: Campaign) -> Dictionary:
	var out := none()
	var sum := 0.0
	var kings := []
	var list: Array = c.data.get("ways", []) if c else []
	for w: Dictionary in list:
		var all := 0.0
		for k: String in KINDS: all += float(w.get(k, 0))
		if all <= 0.0: continue
		for k: String in KINDS: out[k] += float(w.get(k, 0)) / all
		sum += 1.0
		if int(w.get("king", 0)) > 0: kings.append(int(w.king))
	if sum == 0.0:
		# nothing written down: he has counted who marches with you
		for r: Dictionary in (c.data.roster if c else []):
			var d := DB.unit(r.t)
			var k := "shot" if int(d.r[1]) > 1 else "charge" if d.cls in ["cav", "lcav", "ele", "chariot"] else "front"
			out[k] += 1.0; sum += 1.0
		out.side += sum * 0.4; sum *= 1.4
	sum = maxf(sum, 1.0)
	var top := "side"
	for k: String in KINDS:
		if out[k] > out[top]: top = k
	var left := 100
	for k: String in KINDS:
		if k == top: continue
		out[k] = roundi(out[k] * 100.0 / sum)
		left -= out[k]
	out[top] = left
	kings.sort()
	out.top = top
	out.n = list.size()
	out.king = kings[kings.size() / 2] if kings.size() * 2 > list.size() else 0
	return out

# ------------------------------------------------------------------ the battle

static func join(b: Battle, roles: Dictionary) -> void:
	b.scenario.state.tab = {"ready": record(b.scenario.camp).top, "since": 0, "now": none(), "last": none(), "ends": [0, 0], "roles": roles, "sent": 0, "when": 0,
		"go": {}, "moved": 0, "was": "", "n": 0, "blow": "", "out": [], "said": {}}
	of(b).first = ready(b)
	for u in b.units: if roles.get(u.id, "") == "spear" and ready(b) == "charge": u.braced = true

## a save's numbers come back as fractions, and its keys as words
static func tidy(b: Battle) -> void:
	var t := of(b)
	if t.is_empty(): return
	for k: String in ["since", "sent", "when", "moved", "n"]: t[k] = int(t[k])
	for k: String in ["now", "last"]: for x: String in KINDS: t[k][x] = int(t[k].get(x, 0))
	t.ends = [int(t.ends[0]), int(t.ends[1])]
	var roles := {}
	for id: Variant in t.roles: roles[int(id)] = str(t.roles[id])
	t.roles = roles
	t.out = t.out.map(func(x: Variant) -> int: return int(x))
	if t.go.size(): t.go.end = int(t.go.end)
	for k: String in t.said: t.said[k] = 1

static func role(b: Battle, u: Unit) -> String: return str(of(b).get("roles", {}).get(u.id, ""))
static func _men(b: Battle, r: String) -> Array[Unit]: return b.side_units("B").filter(func(u: Unit) -> bool: return role(b, u) == r and not u.routed)

static func harm(b: Battle, k: String) -> int: return int(of(b).now[k]) + int(of(b).last[k])

## what he would be ready for on his next turn if ours ended now
static func next(b: Battle) -> String:
	var t := of(b)
	if t.is_empty(): return ""
	if b.turn_side == "B" and t.go.size(): return t.go.k
	if b.turn - int(t.since) < KEEP: return t.ready
	var best: String = t.ready
	for k: String in KINDS: if harm(b, k) > harm(b, best): best = k
	return best if best != t.ready and harm(b, best) >= LEAST and harm(b, best) > harm(b, t.ready) * MORE else str(t.ready)

## and what he would be ready for then if a blow of this kind did this much more harm first
static func after(b: Battle, k: String, dmg: int) -> String:
	var now: Dictionary = of(b).now
	now[k] = int(now[k]) + dmg
	var out := next(b)
	now[k] = int(now[k]) - dmg
	return out

## which end of the line the reserve would go to now: -1 north, 1 south
static func end(b: Battle) -> int:
	var t := of(b)
	if int(t.sent) != 0: return int(t.sent)
	if t.ends[0] != t.ends[1]: return -1 if t.ends[0] > t.ends[1] else 1
	# nobody has been hurt yet: where there are more of us
	var mid: float = line(b).c.y
	var n := 0
	for u in b.side_units("A"): if not u.routed: n += 1 if Plan._at(b.hex_of(u)).y > mid else -1
	return 1 if n > 0 else -1

## does it go when this turn ends
static func goes(b: Battle) -> bool:
	var t := of(b)
	return int(t.sent) == 0 and (b.turn >= GOES or t.out.any(func(id: int) -> bool: return b.unit_by_id(id).cls in ["heavy", "spear"])) and _men(b, "reserve").size() > 0

static func end_of(b: Battle, u: Unit) -> int: return -1 if Plan._at(b.hex_of(u)).y < line(b).c.y else 1

## his front line: {c: its middle, lo and hi: how far it reaches north and south, x: how far forward}. It faces west
static func line(b: Battle) -> Dictionary:
	var list: Array[Unit] = _men(b, "").filter(func(u: Unit) -> bool: return u.cls in ["heavy", "spear"] and u.boss == "" and not idle(b, u))
	if list.is_empty(): list = b.side_units("B").filter(func(u: Unit) -> bool: return not u.routed)
	if list.is_empty(): return {"c": Vector2.ZERO, "lo": 0.0, "hi": 0.0}
	var c := Vector2.ZERO
	var lo := 1e9
	var hi := -1e9
	for u in list:
		var p := Plan._at(b.hex_of(u))
		c += p; lo = minf(lo, p.y); hi = maxf(hi, p.y)
	return {"c": c / list.size(), "lo": lo, "hi": hi}

## a company that was let go at the Forks: it stands and watches until somebody strikes it
static func idle(b: Battle, u: Unit) -> bool: return u.id in b.scenario.state.get("owes", [])

## our last order has been given: he writes down what he's seen
static func turn_ending(b: Battle) -> void:
	var t := of(b)
	t.go = {"k": next(b), "end": end(b) if goes(b) else 0}

## his turn begins
static func turn(b: Battle, side: String) -> void:
	var t := of(b)
	if t.is_empty() or side != "B": return
	if t.go.is_empty(): turn_ending(b)
	if t.go.k != t.ready:
		t.was = t.ready; t.ready = t.go.k; t.since = b.turn; t.moved = b.turn; t.n = int(t.n) + 1
		b.emit("tablet", {"k": t.ready, "n": t.n})
	if int(t.go.end) != 0:
		t.sent = int(t.go.end); t.when = b.turn
		b.emit("reserve", {"end": t.sent, "ids": _men(b, "reserve").map(func(u: Unit) -> int: return u.id)})
	t.last = t.now; t.now = none(); t.go = {}

## his turn is over: the spears kneel, or turn outwards
static func done(b: Battle) -> void:
	var t := of(b)
	if t.is_empty(): return
	for u in _men(b, "spear"):
		if t.ready == "charge": u.braced = true; b.emit("brace", {"id": u.id})
		elif t.ready == "side" and not b.in_contact(u):
			var dir := 2 if end_of(b, u) < 0 else 4
			if u.facing != dir: u.facing = dir; b.emit("face", {"id": u.id, "facing": dir})

# ------------------------------------------------------------------ where they stand

## the places the spears have for each thing he can be ready for, the middle one last
static func _spears(b: Battle, k: String) -> Array:
	var l := line(b)
	var c: Vector2 = l.c
	match k:
		"side":
			var worse := -1 if int(of(b).ends[0]) >= int(of(b).ends[1]) else 1
			return [Vector2(c.x + 0.2, l.lo - 1.1), Vector2(c.x + 0.2, l.hi + 1.1), Vector2(c.x + 1.2, l.lo - 1.4 if worse < 0 else l.hi + 1.4)]
		"charge": return [Vector2(c.x - 1.6, c.y - 1.7), Vector2(c.x - 1.6, c.y + 1.7), Vector2(c.x - 1.6, c.y)]
		"shot": return [Vector2(c.x + 1.0, c.y - 1.0), Vector2(c.x + 1.0, c.y + 1.0), Vector2(c.x + 2.0, c.y)]
	return [Vector2(c.x + 1.0, c.y - 1.7), Vector2(c.x + 1.0, c.y + 1.7), Vector2(c.x + 1.0, c.y)]

static func _to(c: Cell, leash: int, quiet := false) -> Dictionary: return {"beh": "advance", "i": c.i, "leash": leash, "face": true, "quiet": quiet}

## what this company is sent to do, in the shape of Plan's orders, or {} when it thinks for itself
static func told(b: Battle, u: Unit) -> Dictionary:
	var t := of(b)
	if t.is_empty() or u.routed or u.boss != "": return {}
	var going: Dictionary = t.go if t.go.size() else {"k": next(b), "end": end(b) if goes(b) else 0}
	var his: bool = b.turn_side == "B"
	var k: String = t.ready if his else going.k
	var changes: bool = int(t.moved) == b.turn if his else k != t.ready
	match role(b, u):
		"spear":
			var men := _men(b, "spear")
			var at := _spears(b, k)
			var i := men.find(u)
			if i < 0 or i >= at.size(): return {}
			var c := Plan._spot(b, u, at[i], {}, Plan._parts(b))
			return _to(c, 0 if changes else 2, changes) if c else {}
		"horse":
			var foe: Unit = null
			if k == "shot":
				for o in b.side_units("A"):
					if o.routed or o.unseen or not (o.rng.y > 1 or o.cls == "siege"): continue
					if foe == null or HexMap.dist(u, o) < HexMap.dist(u, foe): foe = o
			if foe: return _to(b.hex_of(foe), 2)
			var l := line(b)
			var south := end_of(b, u) > 0
			var c := Plan._spot(b, u, Vector2(l.c.x + 1.2, l.hi + 1.6 if south else l.lo - 1.6), {}, Plan._parts(b))
			return _to(c, 3, changes and t.ready == "shot") if c else {}
		"reserve":
			var way: int = int(t.sent) if his else int(going.end) if int(t.sent) == 0 else int(t.sent)
			if way == 0: return {"beh": "hold", "i": b.hex_of(u).i, "leash": 0, "face": false, "quiet": false}
			if int(t.sent) != 0 and b.turn - int(t.when) >= 3: return {}
			var last: Unit = null
			for o in b.side_units("A"):
				if o.routed or o.unseen: continue
				if last == null or Plan._at(b.hex_of(o)).y * way > Plan._at(b.hex_of(last)).y * way: last = o
			return _to(b.hex_of(last), 2) if last else {}
	return _line_order(b, u)

## the line comes on together until it's close, and then every company fights for itself
static func _line_order(b: Battle, u: Unit) -> Dictionary:
	if not u.cls in ["heavy", "spear"]: return {}
	var near := 99
	for m in _men(b, ""):
		if not m.cls in ["heavy", "spear"]: continue
		for o in b.side_units("A"): if not o.routed and not o.unseen: near = mini(near, HexMap.dist(m, o))
	if near <= 3: return {}
	var p := Plan._at(b.hex_of(u))
	var c := Plan._spot(b, u, Vector2(line(b).c.x - 2.0, p.y), {}, Plan._parts(b))
	return _to(c, 1) if c else {}
