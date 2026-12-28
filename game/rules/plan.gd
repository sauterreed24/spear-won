class_name Plan
extends RefCounted
## The enemy general's plan. He settles on one of five, his companies carry it out together over three turns or more,
## and he can't help looking at the one thing it depends on: the hinge. Break the hinge and the plan is gone.
##
## Battle.plan: {on, kind: "" or one of KINDS, stage, n: the turn it began, at: the turn it was sprung, until: the last
## turn he fights without one after it was broken, f: [x, y] the way his army faces, roles: {unit id: role}, orders:
## {unit id: {beh, i: the hex to be at or -1, leash: how far from it he may strike from, or -1 for anywhere, face}},
## hinge: cell index or -1 while it can still move, who: the company it is instead, ground: the killing ground, wood: [cell indexes], hid: [unit ids],
## out: turns nobody has come to the killing ground, held: [ours standing on the hinge], called: "" / "right" / "wrong",
## used: [kinds], hold: once it is named, the first turn he may spring it on (see answer), look: what the screen was last told}
##
## Stages: "wait" (behind his walls until there's a way in), "form", "move", "poised", "sprung", "broken", "".
##
## What the plan will do next turn is worked out by _advance, which changes nothing. The enemy's turn uses it and so does
## the danger display, so the two can't disagree. The look is for the screen only and never touches Unit.facing.

const KINDS := ["envelop", "retreat", "refuse", "reserve", "hammer"]
const NAMES := {"envelop": "Round both ends", "retreat": "The false retreat", "refuse": "One heavy end", "reserve": "The hidden reserve", "hammer": "Out of the woods"}
const TELLS := {
	"envelop": "His fastest companies go wide and the middle stands.",
	"retreat": "A few come out, throw and run, and they run in good order.",
	"refuse": "One end is two deep. The other hangs back in steps.",
	"reserve": "Two companies are missing and there's a gap in his line.",
	"hammer": "His line stops short and keeps away from the trees."}
const WEIGHTS := [40.0, 35.0, 25.0, 20.0, 20.0]
const HIT := 1.75               ## what his strikers do on the turn it is sprung
const HIT_READ := 1.25          ## and when we have called it, since our men are waiting for it
const STEADY := 0.7           ## men who know what they're part of: what his companies take while a plan of his is under way
const STEADY_READ := 0.85       ## and when we have called it: half of that is gone
const SHOCK := 16                ## morale it costs our army then
const SHOCK_READ := 6            ## and when we have called it
const PRICE := 6                 ## and his, when it is broken
const PRICE_READ := 16           ## and when we have called it and then break it
const MOM := 2                  ## momentum he loses with it
const LAST := 5                 ## a plan not sprung by its fifth turn is given up
const WAITS := 3                ## turns after it was named that he may be kept from springing it, for us to get there
const NEVER := 99               ## as many turns as it takes when there's no way there at all
const HIDDEN := 2
const REACH := 2                ## a company of ours this near is met, whatever the plan
const FIGHTS := {"envelop": ["left", "right"], "retreat": ["bait", "strike"], "refuse": ["deep"], "reserve": ["hid"], "hammer": ["hid"]}

const SAY := {
	"bostar": ["You know your places. Go to them.", "He's seen it. Hold anyway.", "That was the only good idea I had. Give me a minute."],
	"ailymas": ["Ride how I showed you.", "Somebody up there keeps horses.", "Back! Leave it, we'll try the other side."],
	"entellos": ["Wait till you can see their teeth.", "They've got a shepherd with them.", "My grandfather's trick, and he lost with it too."],
	"gisgo": ["Walk the horses. Nobody runs yet.", "He's looking right at it, damn him.", "Turn them round before they foul the traces!"],
	"hamilcar": ["Do it without trumpets.", "So he can read. That's a pity.", "Send to every tower. We start again."],
	"naravas": ["Let them think we're bored.", "Good. I was afraid he'd be stupid.", "I liked that one. Bring me my other horse."],
	"hanno": ["Tell Bomilcar nothing.", "Who told him? Find out who told him.", "Then we do it the slow way."],
	"hasdrubal": ["Every street has its orders.", "He's had a map drawn.", "Close that street and open the next."],
	"sosistratus": ["As we talked about. Nobody shouts.", "Somebody over there has read his Xenophon.", "Well, that's spoiled. Back into line."],
	"ptolemy": ["You've all had it explained twice. Go on.", "He noticed. I'd hoped for another hour.", "I'll leave that one out of the book."],
	"postumius": ["You have your orders. Slowly.", "He has eyes. We go on.", "Re-form on the standards. We do it the old way."]}
const MENON := {
	"envelop": "He's watching that gap. So that's where we go.",
	"retreat": "Nobody runs that tidily.",
	"refuse": "He's worried about the man on the end.",
	"reserve": "There's nothing on that rise, and he won't stop looking at it.",
	"hammer": "He keeps looking at those trees."}
const MISTAKEN := "I'd have sworn to it."

# ------------------------------------------------------------------ setting it up

static func fresh() -> Dictionary:
	return {"on": true, "kind": "", "stage": "", "n": 0, "at": 0, "until": 0, "f": [0.0, 1.0], "roles": {}, "orders": {}, "hinge": -1, "who": 0, "ground": -1,
		"wood": [], "hid": [], "out": 0, "why": "", "held": [], "called": "", "used": [], "hold": 0, "look": -1}

static func on(b: Battle) -> bool: return bool(b.plan.get("on", false))

## is there one under way, for all the player knows
static func live(b: Battle) -> bool: return on(b) and b.plan.kind != "" and b.plan.stage in ["wait", "form", "move", "poised"]

static func _ints(a: Array) -> Array: return a.map(func(x) -> int: return int(x))

## a save's numbers come back as fractions, and its keys as words
static func tidy(o: Dictionary) -> Dictionary:
	if o.is_empty(): return {}
	var p := fresh()
	for k: String in p:
		if not o.has(k): continue
		var v = o[k]
		if p[k] is int: v = int(v)
		elif k in ["wood", "hid", "held"]: v = _ints(v)
		p[k] = v
	p.roles = {}
	for id in o.get("roles", {}): p.roles[int(id)] = str(o.roles[id])
	p.orders = {}
	for id in o.get("orders", {}):
		var x: Dictionary = o.orders[id]
		p.orders[int(id)] = {"beh": str(x.beh), "i": int(x.i), "leash": int(x.leash), "face": bool(x.face)}
	return p

## the last thing done when a battle is built, so the companies he hides are never seen drawn up
static func join(b: Battle) -> void:
	b.plan = fresh()
	b.foe = Foe.fresh()
	b.foe_mom = Foe.START
	var past := ""
	if b.scenario and b.scenario.camp: past = str(b.scenario.camp.data.get("opened", {}).get(b.scenario.id(), ""))
	_choose(b, 1, past)

## a battle saved before he had any plans: he thinks of one at the end of his next turn
static func adopt(b: Battle) -> void:
	if b.mode == "war" or b.scenario == null or b.over: return
	b.plan = fresh()
	b.foe = Foe.fresh()

## turn 1 is about to begin
static func start(b: Battle) -> void:
	if not on(b): return
	if b.scenario and b.scenario.camp and b.plan.kind != "":
		if not b.scenario.camp.data.get("opened") is Dictionary: b.scenario.camp.data.opened = {}
		b.scenario.camp.data.opened[b.scenario.id()] = b.plan.kind
	_tell(b)

static func general(b: Battle) -> Unit:
	for u in b.units: if u.side == "B" and u.boss != "" and u.alive(): return u
	return null

## settle on a plan he hasn't tried today that this ground and these companies allow
static func _choose(b: Battle, from: int, never := "") -> void:
	var used: Array = b.plan.used
	var was: int = b.plan.look
	b.plan = fresh()
	b.plan.used = used
	b.plan.look = was
	if general(b) == null: return
	var list: Array = b.scenario.plans() if b.scenario else []
	if list.is_empty(): list = KINDS
	var can := []
	var sum := 0.0
	for i in list.size():
		if list[i] in used: continue
		var p := lay(b, list[i], from)
		if p.is_empty(): continue
		can.append([p, WEIGHTS[i]])
	if can.size() > 1: can = can.filter(func(x: Array) -> bool: return x[0].kind != never)
	if can.is_empty(): return
	for x: Array in can: sum += x[1]
	var at := b.rng.randf() * sum
	var pick: Dictionary = can[0][0]
	for x: Array in can:
		at -= x[1]
		if at <= 0.0: pick = x[0]; break
	take(b, pick)

## make this his plan
static func take(b: Battle, p: Dictionary) -> void:
	var used: Array = b.plan.get("used", []).duplicate()
	if not p.kind in used: used.append(p.kind)
	var was: int = b.plan.get("look", -1)
	b.plan = p.duplicate(true)
	b.plan.used = used
	b.plan.look = was
	b.plan.erase("lairs")
	for i in p.hid.size():
		var u := b.unit_by_id(p.hid[i])
		b.occ.erase(b.hex_of(u).i)
		var c: Cell = b.map.cells[int(p.lairs[i])]
		u.q = c.q; u.r = c.r; u.hid = true
		b.lair[c.i] = u
	if p.hid.size() and b.turn_started: b.emit("hide", {"ids": p.hid.duplicate(), "i": int(p.lairs[0])})

# ------------------------------------------------------------------ the ground, seen the way his army faces

static func _at(c) -> Vector2: return HexMap.axial_to_world(c.q, c.r) / HexMap.HW
static func _f(p: Dictionary) -> Vector2: return Vector2(p.f[0], p.f[1])
static func _l(p: Dictionary) -> Vector2: return Vector2(-p.f[1], p.f[0])

static func _mid(list: Array) -> Vector2:
	var s := Vector2.ZERO
	for u in list: s += _at(u)
	return s / maxi(1, list.size())

## companies that can take part
static func _men(b: Battle) -> Array[Unit]:
	return b.side_units("B").filter(func(u: Unit) -> bool:
		return Army.counts(u) and not u.routed and u.goal_q <= -9999 and not (b.scenario and b.scenario.plan_never(u)))

static func _ours(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and u.cls != "siege" and not u.unseen)
## the line of ours that has ends
static func _line(b: Battle) -> Array[Unit]: return _ours(b).filter(func(u: Unit) -> bool: return Army.counts(u))

static var _known := {}       ## the last _parts, and which hexes could be walked on then

## which stretch of open ground each hex belongs to: walls and shut gates part them. It's asked for many times a turn and
## changes only when a gate does. Read it, never change it
static func _parts(b: Battle) -> Dictionary:
	var open := PackedByteArray()
	open.resize(b.map.cells.size())
	for c in b.map.cells: open[c.i] = int(_walk(c))
	if _known.get("map", 0) != b.map.get_instance_id() or _known.open != open: _known = {"map": b.map.get_instance_id(), "open": open, "parts": _part(b)}
	return _known.parts

static func _part(b: Battle) -> Dictionary:
	var out := {}
	var n := 0
	for c in b.map.cells:
		if out.has(c.i) or not _walk(c): continue
		n += 1
		out[c.i] = n
		var open: Array[Cell] = [c]
		while open.size():
			var x: Cell = open.pop_back()
			for m in b.map.neighbors(x):
				if out.has(m.i) or not _walk(m): continue
				out[m.i] = n
				open.append(m)
	return out

static func _walk(c: Cell) -> bool: return not c.edge and (c.cost() < 99 or (c.t == "gate" and c.gate_hp <= 0 and c.gate_side != ""))

## the nearest hex to a place on the ground where this company can stand and which it can walk to
static func _spot(b: Battle, u: Unit, at: Vector2, taken: Dictionary, parts: Dictionary, wary := 0.0) -> Cell:
	var best: Cell = null
	var bs := 1e9
	var mine: int = parts.get(b.hex_of(u).i, 0)
	var hot: Dictionary = b.threats(u) if wary > 0.0 else {}
	for c in b.map.cells:
		var far := _at(c).distance_squared_to(at)
		if far >= bs or taken.has(c.i) or parts.get(c.i, -1) != mine or b.lair.has(c.i) or b.step_cost(u, c) >= 99: continue
		var o := b.unit_at(c)
		if o and o.side != "B": continue
		var s := far + (2.0 if c.water() else 0.0) + (1.0 if c.fire > 0 else 0.0)
		if wary > 0.0 and s < bs: s += hot.get(c.i, 0) * wary
		if s < bs: bs = s; best = c
	return best

static func _near(b: Battle, c, list: Array) -> int: return b.nearest_dist(c, list)

## the hexes a chapter names for a plan: {at, run, lair, form, deep}
static func _named(b: Battle, kind: String) -> Dictionary: return b.scenario.plan_ground(kind) if b.scenario else {}

static func _cells(b: Battle, list: Array) -> Array: return list.map(func(x: Array) -> Cell: return b.map.at(x[0], x[1]))

# ------------------------------------------------------------------ laying a plan

## the plan as it would stand if he settled on it now, beginning on turn `from`, or {} when it can't be done
static func lay(b: Battle, kind: String, from: int) -> Dictionary:
	if not kind in KINDS: return {}
	var men := _men(b)
	var ours := _ours(b)
	if men.size() < 3 or ours.is_empty(): return {}
	var p := fresh()
	p.kind = kind
	p.n = from
	p.stage = "wait" if b.scenario and b.scenario.plan_waits(kind) and not _way_in(b) else "form"
	var f := (_mid(ours) - _mid(men)).normalized()
	if f == Vector2.ZERO: f = Vector2(0, 1)
	p.f = [f.x, f.y]
	match kind:
		"envelop": return _lay_envelop(b, p, men)
		"retreat": return _lay_retreat(b, p, men, ours)
		"refuse": return _lay_refuse(b, p, men)
		_: return _lay_hidden(b, p, men, ours)

static func _sorted(p: Dictionary, list: Array) -> Array:
	var l := _l(p)
	var out := list.duplicate()
	out.sort_custom(func(x: Unit, y: Unit) -> bool: return _at(x).dot(l) < _at(y).dot(l) or (_at(x).dot(l) == _at(y).dot(l) and x.id < y.id))
	return out

static func _lay_envelop(b: Battle, p: Dictionary, men: Array[Unit]) -> Dictionary:
	if men.size() + (b.scenario.coming().size() if b.scenario else 0) < 7 or men.size() < 6: return {}
	var fast := men.duplicate()
	fast.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := x.mv - (20 if x.cls in ["missile", "ele"] else 0)
		var z := y.mv - (20 if y.cls in ["missile", "ele"] else 0)
		return a > z or (a == z and x.id < y.id))
	var wings := _sorted(p, fast.slice(0, 4))
	for u in men: p.roles[u.id] = "centre"
	for i in 4: p.roles[wings[i].id] = "left" if i < 2 else "right"
	return p

static func _lay_retreat(b: Battle, p: Dictionary, men: Array[Unit], ours: Array[Unit]) -> Dictionary:
	var parts := _parts(b)
	var named := _named(b, "retreat")
	var over: bool = named.get("over", false)
	var front := -1e9
	var f := _f(p)
	for u in men: if u.cls in Battle.INF: front = maxf(front, _at(u).dot(f))
	var near := 1e9
	for u in ours: near = minf(near, _at(u).dot(f))
	var ground: Cell = null
	if named.has("at"):
		var mid := _mid(men)
		for c: Cell in _cells(b, named.at): if ground == null or _at(c).distance_to(mid) < _at(ground).distance_to(mid): ground = c
	else:
		if front < -1e8: return {}
		var want := f * (front + maxf(1.5, (near - front) * 0.45)) + _l(p) * lerpf(_mid(men).dot(_l(p)), _mid(ours).dot(_l(p)), 0.5)
		for c in b.map.cells:
			if not _walk(c) or c.water() or c.cost() > 4 or not parts.has(c.i): continue
			if ground == null or _at(c).distance_to(want) < _at(ground).distance_to(want): ground = c
	if ground == null: return {}
	p.ground = ground.i
	var part: int = parts.get(ground.i, 0)
	var out_there := func(u: Unit) -> bool: return not _walled(b, u, ground) if over else parts.get(b.hex_of(u).i, 0) == part
	var light := men.filter(func(u: Unit) -> bool: return out_there.call(u) and (u.rng.y >= 2 or over))
	light.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := x.mv + (6 if x.rng.y >= 2 else 0) - (4 if x.cls == "missile" else 0)
		var z := y.mv + (6 if y.rng.y >= 2 else 0) - (4 if y.cls == "missile" else 0)
		return a > z or (a == z and x.id < y.id))
	if light.size() < 2: return {}
	for u in men: p.roles[u.id] = "line" if out_there.call(u) else "post"
	for u in light.slice(0, 2): p.roles[u.id] = "bait"
	p.who = light[0].id if _near(b, light[0], ours) <= _near(b, light[1], ours) else light[1].id
	var foot := men.filter(func(u: Unit) -> bool:
		if p.roles[u.id] == "bait": return false
		return u.rng.y >= 2 and not out_there.call(u) if over else u.cls in Battle.INF and parts.get(b.hex_of(u).i, 0) == part)
	foot.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, ground) < HexMap.dist(y, ground))
	if foot.is_empty(): return {}
	for u in foot.slice(0, 2): p.roles[u.id] = "strike"
	return p

## is there a wall between this company and that hex, as the arrow flies
static func _walled(b: Battle, u: Unit, to: Cell) -> bool:
	var n := HexMap.dist(u, to) * 2
	for i in range(1, n):
		var at := _at(u).lerp(_at(to), float(i) / n)
		for c in b.map.within(b.hex_of(u), HexMap.dist(u, to)):
			if (c.t == "wall" or c.has_gate()) and _at(c).distance_to(at) < 0.55: return true
	return false

static func _lay_refuse(b: Battle, p: Dictionary, men: Array[Unit]) -> Dictionary:
	if men.size() < 4: return {}
	var parts := _parts(b)
	# only those who can get to one another
	var count := {}
	for u in men: count[parts.get(b.hex_of(u).i, 0)] = int(count.get(parts.get(b.hex_of(u).i, 0), 0)) + 1
	var part := 0
	for k: int in count: if part == 0 or count[k] > count[part]: part = k
	var row := _sorted(p, men.filter(func(u: Unit) -> bool: return parts.get(b.hex_of(u).i, 0) == part))
	if row.size() < 4: return {}
	# the thin end is the one farther from us, or either when there's nothing in it
	var ours := _ours(b)
	var near := _near(b, row[0], ours) - _near(b, row[-1], ours)
	if near > 1 or (near >= -1 and b.rng.randf() < 0.5): row.reverse()
	var deep := ceili(row.size() * 0.6)
	for i in row.size(): p.roles[row[i].id] = "deep" if i < deep else "thin"
	p.who = row[-1].id
	return p

## a wood in front of him, or ground he can stand behind and not be seen
static func _lay_hidden(b: Battle, p: Dictionary, men: Array[Unit], ours: Array[Unit]) -> Dictionary:
	if men.size() < 4: return {}
	var parts := _parts(b)
	var wood: bool = p.kind == "hammer"
	var our_part: int = parts.get(b.hex_of(ours[0]).i, 0)
	var his := {}
	for u in men: his[parts.get(b.hex_of(u).i, 0)] = true
	var mid_a := _mid(ours)
	var mid_b := _mid(men)
	# behind walls they wait near the way in, since that's where we'll be
	var doors := b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate() and c.gate_side == "B") if p.stage == "wait" else []
	var best: Array = []
	var bs := -1e9
	for c in b.map.cells:
		var part: int = parts.get(c.i, -1)
		if (part != our_part if wood else not his.has(part)) or b.unit_at(c) or c.fire > 0 or b.lair.has(c.i): continue
		if c.t != "forest" if wood else (c.water() or c.cost() > 4 or c.high() or not _covered(b, c, mid_a)): continue
		var d := _near(b, c, ours)
		# with the battle going on there's no sense in hiding men where nobody will come
		if d < (3 if wood else 4) or (b.turn_started and d > 6 and p.stage != "wait"): continue
		var two: Cell = null
		for n in b.map.neighbors(c):
			if b.unit_at(n) or n.fire > 0 or not parts.has(n.i) or parts[n.i] != part or n.water() or b.lair.has(n.i): continue
			if n.t != "forest" if wood else (n.cost() > 4 or n.high()): continue
			if _near(b, n, ours) < (3 if wood else 4): continue
			if two == null or (n.t == "forest" and two.t != "forest"): two = n
		if two == null: continue
		var at := _at(c)
		# a wood to one side of where the lines will meet, or a place not far behind his own line
		var from := at - (mid_a.lerp(mid_b, 0.5) if wood else mid_b - _f(p) * 3.0)
		var aside := absf(from.dot(_l(p)))
		var s := -maxf(0.0, (6.0 if wood else 8.0) - d) * 3.0 - absf(from.dot(_f(p))) - (absf(aside - 4.0) if wood else aside * 0.6)
		if doors.size(): s = -absf(_near(b, c, doors) - 4.0) * 3.0 - aside * 0.3
		# not beside a company we would come up to anyway
		s -= maxi(0, 4 - _near(b, c, men)) * 1.5
		if s > bs: bs = s; best = [c, two]
	if best.is_empty(): return {}
	# who goes in: men who can stand there, the ones with the hardest blow. Once the battle has begun they have to be
	# out of our sight already, and near it
	var can := men.filter(func(u: Unit) -> bool:
		if b.step_cost(u, best[0]) >= 99 or b.step_cost(u, best[1]) >= 99 or u.cls == "ele" or u.cap != "": return false
		return not b.turn_started or (_near(b, b.hex_of(u), ours) >= 5 and HexMap.dist(u, best[0]) <= 4 and parts.get(b.hex_of(u).i, 0) == parts[best[0].i]))
	can.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := _blow(x)
		var z := _blow(y)
		return a > z or (a == z and x.id < y.id))
	# men who are behind a wall stay there when there are enough on our side of it
	if wood:
		var near := can.filter(func(u: Unit) -> bool: return parts.get(b.hex_of(u).i, 0) == our_part)
		if near.size() >= HIDDEN: can = near
	if can.size() < HIDDEN or men.size() - HIDDEN < 2: return {}
	for u in men: p.roles[u.id] = "line" if parts.get(b.hex_of(u).i, 0) == (our_part if wood else parts[best[0].i]) else "post"
	p.hid = []
	for i in HIDDEN:
		p.roles[can[i].id] = "hid"
		p.hid.append(can[i].id)
	p.lairs = [best[0].i, best[1].i]
	p.hinge = best[0].i
	if wood: p.wood = p.lairs.duplicate()
	return p

static func _blow(u: Unit) -> float: return u.atk + (u.mv - 8) * 0.8 - (12.0 if u.cls == "missile" else 5.0 if u.cls == "skirm" else 0.0)

## could men stand here and not be seen from over there
static func _covered(b: Battle, c: Cell, from: Vector2) -> bool:
	if c.t in ["town", "forest", "temple", "ruin"]: return true
	var way := (from - _at(c)).normalized()
	for n in b.map.neighbors(c):
		if (_at(n) - _at(c)).normalized().dot(way) > 0.8 and (n.high() or n.t in ["forest", "mount", "town", "temple"]): return true
	return false

## is a gate down, or are any of ours inside with him
static func _way_in(b: Battle) -> bool:
	var g := general(b)
	if g == null: return true
	var parts := _parts(b)
	var his: int = parts.get(b.hex_of(g).i, 0)
	for u in _ours(b): if parts.get(b.hex_of(u).i, 0) == his: return true
	return false

# ------------------------------------------------------------------ what it means to do next

## the plan as it will stand when his turn comes, if nothing else changes. What the danger display goes by
static func ahead(b: Battle) -> Dictionary: return _advance(b, b.plan) if on(b) else b.plan

static func _advance(b: Battle, p0: Dictionary) -> Dictionary:
	var p := p0.duplicate(true)
	p.orders = {}
	if not live(b) or general(b) == null: return p
	if _stood_on(b, p): p.stage = "broken"; p.until = b.turn; return p
	if p.stage == "wait":
		if not _way_in(b): return p
		p.n = b.turn
	var age: int = b.turn - int(p.n) + 1
	if age < 1: return p
	p.stage = "form" if age == 1 else "move" if age == 2 else "poised"
	match p.kind:
		"envelop": _go_envelop(b, p, age)
		"retreat": _go_retreat(b, p, age)
		"refuse": _go_refuse(b, p, age)
		"reserve": _go_reserve(b, p, age)
		"hammer": _go_hammer(b, p, age)
	# men we have come up to fight back, wherever they were told to stand. The bait doesn't, and nor does the thin end
	# until it's caught
	for u in _men(b):
		if not p.orders.has(u.id) or p.roles[u.id] == "bait": continue
		if _near(b, u, _ours(b)) <= (1 if p.roles[u.id] == "thin" else REACH): _loose(p, [u])
	return p

## has somebody of ours ended his turn where the men are hidden, or set light to it
static func _stood_on(b: Battle, p: Dictionary) -> bool:
	if p.kind == "hammer":
		var close := _ours(b)
		for i: int in p.wood:
			var c: Cell = b.map.cells[i]
			if _near(b, c, close) <= 1: return true
	elif p.kind == "reserve":
		for id: int in p.hid: if _near(b, b.unit_by_id(id), _ours(b)) <= 2: return true
	return false

## the ground a company of ours can't end its turn on without that happening: {cell index: true}. The marshal on the wing keeps
## off it (RivalMind), so a plan is yours to break and he never does it by walking past
static func tender(b: Battle) -> Dictionary:
	var out := {}
	if not on(b) or not live(b): return out
	var p := b.plan
	if p.kind == "hammer": for i: int in p.wood: for c in b.map.cells: if HexMap.dist(c, b.map.cells[i]) <= 1: out[c.i] = true
	if p.kind == "reserve": for id: int in p.hid: for c in b.map.cells: if HexMap.dist(c, b.unit_by_id(id)) <= 2: out[c.i] = true
	return out

static func _with(b: Battle, p: Dictionary, roles: Array) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in b.units: if (u.alive() or u.hid) and not u.routed and p.roles.get(u.id, "") in roles: out.append(u)
	return out

static func _tell_to(p: Dictionary, u: Unit, c: Cell, leash := 0, face := true) -> void:
	if c == null: return
	p.orders[u.id] = {"beh": "skirmish" if u.cls in ["missile", "skirm"] else "advance", "i": c.i, "leash": leash, "face": face}

static func _loose(p: Dictionary, list: Array) -> void:
	for u: Unit in list: p.orders[u.id] = {"beh": "skirmish" if u.cls in ["missile", "skirm"] else "advance", "i": -1, "leash": -1, "face": false}

static func _spring(b: Battle, p: Dictionary, also: Array) -> void:
	p.stage = "sprung"
	p.at = b.turn
	p.orders = {}
	_loose(p, _with(b, p, FIGHTS[p.kind] + also))

## go to places on the ground, one company to a hex
static func _post(b: Battle, p: Dictionary, rows: Array, parts: Dictionary, leash := 0, wary := 0.0) -> void:
	var taken := {}
	for x: Array in rows:
		var c := _spot(b, x[0], x[1], taken, parts, wary if p.roles[x[0].id] in ["left", "right"] else 0.0)
		if c == null: continue
		taken[c.i] = true
		_tell_to(p, x[0], c, leash)

static func _stay(b: Battle, p: Dictionary, list: Array, leash := 1) -> void:
	for u: Unit in list: _tell_to(p, u, b.hex_of(u), leash, false)

static func _go_envelop(b: Battle, p: Dictionary, age: int) -> void:
	var line := _sorted(p, _line(b))
	if line.is_empty(): return
	var f := _f(p)
	var l := _l(p)
	var parts := _parts(b)
	var centre := _with(b, p, ["centre"])
	var ends := {"left": line[0], "right": line[-1]}
	if age >= 3:
		p.held = _ours(b).filter(func(u: Unit) -> bool: return p.hinge >= 0 and HexMap.dist(u, b.map.cells[p.hinge]) <= 1).map(func(u: Unit) -> int: return u.id)
		if free_to(b, p) and p.held.is_empty() and ["left", "right"].all(func(s: String) -> bool:
				return _with(b, p, [s]).any(func(u: Unit) -> bool: return _can_strike(b, u))):
			_spring(b, p, ["centre"])
			return
	var named: Array = _cells(b, _named(b, "envelop").get("form", []))
	var rows := []
	for s: String in ["left", "right"]:
		var out := -1.0 if s == "left" else 1.0
		var end := _at(ends[s])
		var pair := _with(b, p, [s])
		for i in pair.size():
			var u := pair[i]
			var at := end + l * out * 3.5 - f * (1.5 + i)
			if age == 1:
				at = end + l * out * 2.5 - f * maxf(4.5, (end - _at(u)).dot(f) * 0.65) - f * i
				if named.size():
					named.sort_custom(func(x: Cell, y: Cell) -> bool: return _at(x).dot(l) * out > _at(y).dot(l) * out)
					at = _at(named[0]) - f * i * 0.9
			rows.append([u, at])
	# riders going round the end of a line don't pass within its reach
	if age != 2: _post(b, p, rows, parts, 0, 4.0)
	var free := []
	if p.held.size():
		free = centre.duplicate()
		free.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, b.map.cells[p.hinge]) < HexMap.dist(y, b.map.cells[p.hinge]))
		free = free.slice(0, 3)
		_loose(p, free)
	var rest := centre.filter(func(u: Unit) -> bool: return not u in free)
	if age == 2: _post(b, p, rows + rest.map(func(u: Unit) -> Array: return [u, _at(u) - f]), parts, 0, 3.0)
	else: _stay(b, p, rest)

static func _go_retreat(b: Battle, p: Dictionary, age: int) -> void:
	var ground: Cell = b.map.cells[p.ground]
	var f := _f(p)
	var l := _l(p)
	var parts := _parts(b)
	var named := _named(b, "retreat")
	var bait := _with(b, p, ["bait"])
	var ours := _ours(b)
	if age >= 3:
		var in_it := ours.filter(func(u: Unit) -> bool: return HexMap.dist(u, ground) <= 2).size()
		if in_it >= 2 and free_to(b, p): _spring(b, p, ["line"]); return
		p.out = int(p.out) + 1 if in_it == 0 else 0
		if p.out >= 2: p.stage = "broken"; p.until = b.turn; p.orders = {}; return
	var rows := []
	for i in bait.size():
		var u := bait[i]
		if age == 1:
			# as near as it takes to throw and no nearer
			var best := b.hex_of(u)
			var bs := 1e9
			var hot := b.threats(u)
			var mine: int = parts.get(b.hex_of(u).i, 0)
			for c in b.map.cells:
				if parts.get(c.i, -1) != mine or b.step_cost(u, c) >= 99 or (b.unit_at(c) and c != best) or c.water(): continue
				var d := _near(b, c, ours)
				if d < 2: continue
				var s: float = (d - 2) * 3.0 + _at(c).distance_to(_at(u)) + hot.get(c.i, 0) * 4.0
				if s < bs and not rows.any(func(x: Array) -> bool: return x[1] == _at(c)): bs = s; best = c
			rows.append([u, _at(best)])
		else:
			var side := -0.6 if i == 0 else 0.6
			rows.append([u, _at(_cells(b, named.run)[i]) if named.has("run") else _at(ground) - f * 2.2 + l * side])
	var strike := _sorted(p, _with(b, p, ["strike"]))
	for i in strike.size():
		var side := -1.0 if i == 0 else 1.0
		rows.append([strike[i], _at(_cells(b, named.lair)[i]) if named.has("lair") else _at(ground) - f * 0.7 + l * side * 2.2])
	_post(b, p, rows, parts)
	_stay(b, p, _with(b, p, ["line"]))

static func _go_refuse(b: Battle, p: Dictionary, age: int) -> void:
	var deep := _with(b, p, ["deep"])
	var thin := _with(b, p, ["thin"])
	var ours := _ours(b)
	if deep.is_empty() or ours.is_empty(): return
	if age >= 3 and free_to(b, p) and deep.any(func(u: Unit) -> bool: return _can_strike(b, u)): _spring(b, p, []); return
	var f := _f(p)
	var l := _l(p)
	var parts := _parts(b)
	var mid := _mid(deep)
	var away := signf((_mid(thin) - mid).dot(l)) if thin.size() else 1.0
	if away == 0.0: away = 1.0
	var named: Array = _cells(b, _named(b, "refuse").get("deep", []))
	var side := mid.dot(l)
	if named.size():
		named.sort_custom(func(x: Cell, y: Cell) -> bool: return _at(x).dot(l) * away < _at(y).dot(l) * away)
		side = _at(named[0]).dot(l)
	var front := -1e9
	for u in deep: front = maxf(front, _at(u).dot(f))
	if named.size() and age == 1: front = _at(named[0]).dot(f)
	if age >= 2:
		# on together, and stop three short of the nearest of ours unless it's time
		var near := 1e9
		for u in ours: near = minf(near, _at(u).dot(f))
		front = maxf(front, minf(front + 3.0, near - 2.6))
		if age >= 3: front += 1.5
		# they lean to where our line is
		side = lerpf(side, clampf(_nearest_end(ours, l, side), side - 2.0, side + 2.0), 0.6)
	var rank := deep.duplicate()
	rank.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := x.cls in ["missile", "skirm"]
		var z := y.cls in ["missile", "skirm"]
		return (z and not a) if a != z else x.id < y.id)
	var wide := ceili(rank.size() / 2.0)
	var rows := []
	for i in rank.size():
		var row := 0 if i < wide else 1
		var n: int = wide if row == 0 else rank.size() - wide
		rows.append([rank[i], f * (front - row) + l * (side + ((i % wide) - (n - 1) / 2.0) * 1.05)])
	# the thin end keeps the places it took on the first turn
	if age == 1:
		var steps := _sorted(p, thin)
		if away < 0.0: steps.reverse()
		var edge := side + away * wide * 0.5
		for i in steps.size(): rows.append([steps[i], f * (front - 1.0 - 1.5 * (i + 1) / steps.size()) + l * (edge + away * (i + 1) * 1.15)])
	_post(b, p, rows, parts, 1)
	if age >= 2: _stay(b, p, thin)

static func _nearest_end(ours: Array[Unit], l: Vector2, side: float) -> float:
	var best := side
	var bd := 1e9
	for u in ours:
		var x := _at(u).dot(l)
		if absf(x - side) < bd: bd = absf(x - side); best = x
	return best

static func _can_strike(b: Battle, u: Unit) -> bool:
	var rg := b.move_range(u)
	for k: int in rg: if b.targets_from(u, rg[k].h).size(): return true
	return false

## the rest of the line comes on and halts three hexes short of us, a step to the side of `clear`
static func _close_up(b: Battle, p: Dictionary, clear: Vector2) -> void:
	var f := _f(p)
	var l := _l(p)
	var ours := _ours(b)
	var parts := _parts(b)
	var rows := []
	for u in _with(b, p, ["line"]):
		var at := _at(u)
		var near := _near(b, u, ours)
		if near > 3: at += f * minf(near - 3, 3.0)
		var side := (at - clear).dot(l)
		if absf(side) < 2.5: at += l * (1.0 if side >= 0.0 else -1.0)
		rows.append([u, at])
	_post(b, p, rows, parts, 1)

static func _go_reserve(b: Battle, p: Dictionary, age: int) -> void:
	# they come out on the fourth turn, or on the third if there's a hole to go through or men near enough to hit
	# (behind walls they always wait for the fourth: we have a gate to get through first)
	var walls: bool = b.scenario != null and b.scenario.plan_waits("reserve")
	if free_to(b, p) and (age >= 4 or age >= 3 and not walls and (_gap(b, p) or p.hid.any(func(id: int) -> bool: return _near(b, b.unit_by_id(id), _ours(b)) <= 4))): _spring(b, p, ["line"]); return
	_close_up(b, p, _at(b.map.cells[p.hinge]))

static func _go_hammer(b: Battle, p: Dictionary, age: int) -> void:
	if age >= 3 and free_to(b, p):
		for u in _ours(b):
			for i: int in p.wood: if HexMap.dist(u, b.map.cells[i]) <= 3: _spring(b, p, ["line"]); return
	_close_up(b, p, _at(b.map.cells[p.hinge]))

## is there room for three companies between two of ours that stand next to each other in the line
static func _gap(b: Battle, p: Dictionary) -> bool:
	var line := _sorted(p, _line(b))
	var l := _l(p)
	for i in range(1, line.size()): if (_at(line[i]) - _at(line[i - 1])).dot(l) >= 4.0: return true
	return false

# ------------------------------------------------------------------ his turn

## his turn begins: the plan moves on a step, or it is sprung, or it turns out we have broken it
static func turn(b: Battle) -> void:
	if not on(b): return
	if general(b) == null: end(b); return
	if not live(b): b.plan.orders = {}; return
	var was: String = b.plan.stage
	b.plan = _advance(b, b.plan)
	# there's a way in now, and he begins. Our men need as long to get there as they would have if we had named it today
	if was == "wait" and live(b) and b.plan.stage != "wait" and read(b): b.plan.hold = answer(b, b.turn + 1)
	if b.plan.stage == "broken":
		b.plan.stage = was
		_break(b, b.turn, "away" if b.plan.kind == "retreat" else "stood")
	elif b.plan.stage == "sprung":
		Tale.note(b, "sprung")
		b.emit("plan", {"what": "sprung", "k": b.plan.kind, "i": hinge(b), "ids": _with(b, b.plan, FIGHTS[b.plan.kind]).map(func(u: Unit) -> int: return u.id)})
		b.log_chron("%s sprang his plan. %s" % [general(b).name, TELLS[b.plan.kind]], "bad")
		_all_out(b, "sprung")
		Army.hit(b, "A", SHOCK_READ if read(b) else SHOCK, "plan")

## his turn is over: the hinge settles, a plan that came to nothing is dropped, and he thinks of the next one
static func finish(b: Battle) -> void:
	if not on(b) or b.over: return
	if general(b) == null: end(b); return
	var p := b.plan
	p.orders = {}
	if live(b) and p.stage != "wait":
		var age: int = b.turn - int(p.n) + 1
		if p.kind == "envelop":
			if age >= 2 and p.hinge < 0: p.hinge = _between(b, p).i
			if p.held.any(func(id: int) -> bool:
					var u := b.unit_by_id(id)
					return u.alive() and not u.routed and HexMap.dist(u, b.map.cells[p.hinge]) <= 1):
				_break(b, b.turn + 1, "stood")
		if live(b) and age >= LAST and free_to(b, p):
			b.emit("plan", {"what": "dropped", "k": p.kind, "i": -1, "ids": []})
			_all_out(b, "dropped")
			_next(b)
	elif p.stage == "sprung" or p.stage == "" or (p.stage == "broken" and b.turn >= int(p.until)): _next(b)
	_look(b)

static func _next(b: Battle) -> void:
	_choose(b, b.turn + 1)
	_tell(b)

## what everyone can see of a new plan: he has said something to his officers, and he is looking somewhere
static func _tell(b: Battle) -> void:
	if b.plan.kind == "":
		_look(b)
		return
	b.emit("plan", {"what": "made", "k": "", "i": -1, "ids": []})
	word(b, general(b), 0)
	_look(b)

## the general, or Menon, says one line over his own head and nothing waits for it
static func word(b: Battle, g: Unit, n: int) -> void:
	if g and SAY.has(g.boss): b.emit("word", {"id": g.id, "c": g.boss, "text": SAY[g.boss][n]})

static func _look(b: Battle) -> void:
	var i := hinge(b)
	if i == int(b.plan.look): return
	b.plan.look = i
	var g := general(b)
	b.emit("look", {"id": g.id if g else 0, "i": i})

# ------------------------------------------------------------------ the hinge

## the hex he can't stop looking at, or -1 when there's nothing on his mind
static func hinge(b: Battle) -> int:
	if not live(b): return -1
	var p := b.plan
	match p.kind:
		"envelop": return p.hinge if p.hinge >= 0 else _between(b, p).i
		"retreat", "refuse":
			var u := _key(b, p)
			return b.hex_of(u).i if u else -1
	return p.hinge

static func look(b: Battle) -> Cell:
	var i := hinge(b) if on(b) else -1
	return b.map.cells[i] if i >= 0 else null

## the company the plan hangs on, in the two that hang on a company
static func _key(b: Battle, p: Dictionary) -> Unit:
	var u := b.unit_by_id(int(p.who))
	return u if u and u.alive() and not u.routed else null

## halfway between his centre and whichever wing is nearer us
static func _between(b: Battle, p: Dictionary) -> Cell:
	var centre := _with(b, p, ["centre"])
	var ours := _mid(_ours(b))
	var near := Vector2.ZERO
	var bd := 1e9
	for s: String in ["left", "right"]:
		var w := _with(b, p, [s])
		if w.is_empty(): continue
		var m := _mid(w)
		if m.distance_to(ours) < bd: bd = m.distance_to(ours); near = m
	var want := (near + _mid(centre)) / 2.0 if centre.size() else near
	var best: Cell = null
	var bs := 1e9
	var g := general(b)
	var own := b.hex_of(g) if g else null      # he can't be seen to look at the ground he's standing on
	for c in b.map.cells:
		if not _walk(c) or c.cost() > 4 or c.t in ["forest", "town", "temple"] or c == own: continue
		var s := _at(c).distance_squared_to(want)
		if s < bs: bs = s; best = c
	return best

## a blow from the side or behind landed on one of his: does the plan hang on that company?
static func flanked(b: Battle, d: Unit) -> void:
	if not live(b) or d.side != "B" or b.plan.stage == "wait": return
	if b.plan.kind in ["retreat", "refuse"] and d == _key(b, b.plan) and b.plan.stage != "form": b.plan_hit = true

## after every order on either side: has something happened that the plan can't live through
static func watch(b: Battle) -> void:
	if not on(b): return
	if general(b) == null:
		if b.plan.kind != "" or b.plan.hid.size(): end(b)
		return
	var why := "side" if b.plan_hit else ""
	b.plan_hit = false
	if not live(b): return
	var p := b.plan
	match p.kind:
		"envelop": if _with(b, p, ["left"]).is_empty() or _with(b, p, ["right"]).is_empty(): why = "run"
		"retreat", "refuse": if _key(b, p) == null or _with(b, p, FIGHTS[p.kind]).is_empty(): why = "run"
		"hammer", "reserve":
			if p.hid.is_empty(): why = "run"
			elif p.kind == "hammer" and p.wood.any(func(i: int) -> bool: return b.map.cells[i].fire > 0): why = "fire"
	if why != "": _break(b, b.turn if b.turn_side == "A" else b.turn + 1, why)

## why: "stood" (one of ours on or beside it), "fire", "side" (hit from the side or behind), "run" (the company, or the wing,
## is gone) or "away" (nobody came to the killing ground)
static func _break(b: Battle, until: int, why: String) -> void:
	var i := hinge(b)
	var k: String = b.plan.kind
	Tale.note(b, "broken")
	b.plan.stage = "broken"
	b.plan.why = why
	b.plan.until = until
	b.plan.orders = {}
	b.foe.mute = until
	b.foe_mom = maxi(0, b.foe_mom - MOM)
	b.emit("plan", {"what": "broken", "k": k, "i": i, "ids": _with(b, b.plan, FIGHTS[k]).map(func(u: Unit) -> int: return u.id) if why != "run" else [], "why": why})
	b.log_chron("%s's plan is broken." % general(b).name, "gold")
	word(b, general(b), 2)
	_all_out(b, "found")
	Army.hit(b, "B", PRICE_READ if read(b) else PRICE, "plan")
	_look(b)

## no more plans: he is dead, or his army is running
static func end(b: Battle) -> void:
	if not on(b): return
	_all_out(b, "dropped")
	var used: Array = b.plan.used
	var was: int = b.plan.look
	b.plan = fresh()
	b.plan.used = used
	b.plan.look = was
	if was >= 0: _look(b)

# ------------------------------------------------------------------ calling it

static func can_call(b: Battle) -> bool: return live(b) and b.plan.called == "" and b.phase == "player" and not b.over and not Pursuit.on(b)

## the five drawings on the tablet: [{k, n, d}]
static func choices() -> Array: return KINDS.map(func(k: String) -> Dictionary: return {"k": k, "n": NAMES[k], "d": TELLS[k]})

## say what he is up to. One guess for each plan. Returns true when the guess was taken, right or wrong
static func say(b: Battle, k: String) -> bool:
	if not can_call(b) or not k in KINDS: return false
	var right: bool = k == b.plan.kind
	b.plan.called = "right" if right else "wrong"
	Tale.note(b, "read" if right else "wrong")
	if right:
		b.mom = mini(6, b.mom + 1)
		if b.plan.stage != "wait": b.plan.hold = answer(b, b.turn)
	else: b.foe_mom = mini(Foe.MAX, b.foe_mom + 1)
	b.emit("call", {"right": right, "k": k, "i": hinge(b) if right else -1, "rings": rings(b)})
	var h := b.hero_of("A")
	if h: b.emit("word", {"id": h.id, "c": "menon", "text": MENON[k] if right else MISTAKEN})
	if right: word(b, general(b), 1)
	b.log_chron("%s saw what %s was doing. %s" % [b.hero_name, general(b).name, NAMES[k]] if right else "%s guessed wrong about %s's plan." % [b.hero_name, general(b).name], "gold" if right else "bad")
	return true

static func seen(b: Battle) -> bool: return live(b) and b.plan.called == "right"

## did we call this one right, whatever has become of it since
static func read(b: Battle) -> bool: return on(b) and b.plan.called == "right"

## how much harder his strikers hit on the turn it is sprung
static func hit(b: Battle) -> float: return HIT_READ if read(b) else HIT

## what is ringed on the ground once he has been read: [{i, r: hexes round it, what: "hinge" or "ground"}]
static func rings(b: Battle) -> Array:
	if not seen(b): return []
	var out := [{"i": hinge(b), "r": {"envelop": 1, "hammer": 1, "reserve": 2}.get(b.plan.kind, 0), "what": "hinge"}]
	if b.plan.kind == "retreat": out.append({"i": int(b.plan.ground), "r": 2, "what": "ground"})
	return out

# a plan that has been named can be answered. He doesn't spring it before some company of ours could have got to where it
# is broken from, WAITS turns after it was named at most

## may he spring it this turn
static func free_to(b: Battle, p: Dictionary) -> bool: return b.turn >= int(p.hold)

## the first turn he may spring it on, if our companies set out on turn `from`. 0 when nobody could get there anyway
static func answer(b: Battle, from: int) -> int:
	var n := turns_there(b, _breakers(b, b.plan.stage in ["form", "wait"]), from > b.turn)
	return 0 if n >= NEVER else from + mini(n - 1, WAITS)

## the hexes it can be broken from: the ones to stand on, or the ones to strike the man it hangs on from the side
## (moving: he is still drawing up, so nobody can say yet which way that man will face)
static func _breakers(b: Battle, moving := false) -> Array:
	var p := b.plan
	var out := []
	if p.kind in ["retreat", "refuse"]:
		var u := _key(b, p)
		if u == null: return out
		var here := b.hex_of(u)
		for c in b.map.neighbors(here):
			if moving and _walk(c): out.append(c.i)
			elif _walk(c) and HexMap.dir_diff(HexMap.dir_to(here, c), u.facing) >= 2 and (b.unit_at(c) == null or b.unit_at(c).side == "A"): out.append(c.i)
		return out
	var i := hinge(b)
	if i < 0: return out
	for c in b.map.within(b.map.cells[i], {"envelop": 1, "hammer": 1, "reserve": 2}[p.kind]): if _walk(c): out.append(c.i)
	return out

## how many turns until the first company of ours can be on one of these hexes: 1 for this turn, NEVER when there's no
## way there. fresh: count as if everybody still had his orders to come
static func turns_there(b: Battle, cells: Array, fresh_men := false) -> int:
	var best := NEVER
	if cells.is_empty(): return best
	var goal := {}
	for i: int in cells: goal[i] = true
	var strike: bool = b.plan.kind in ["retreat", "refuse"]
	# nobody walks through a wall, and it's quicker to know that first
	var parts := _parts(b)
	var there := {}
	for i: int in cells: there[parts.get(i, -1)] = true
	var men := _ours(b).filter(func(u: Unit) -> bool: return there.has(parts.get(b.hex_of(u).i, 0)))
	var far := {}
	for u in men:
		far[u.id] = NEVER
		for i: int in cells: far[u.id] = mini(far[u.id], HexMap.dist(u, b.map.cells[i]))
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return far[x.id] < far[y.id] or (far[x.id] == far[y.id] and x.id < y.id))
	for u in men:
		if best == 1: break
		# a company that has had its orders can go nowhere until the next turn
		var able: bool = fresh_men or not u.acted
		if goal.has(b.hex_of(u).i) and (able or not strike): return 1
		var late := 0 if able and not u.moved_now else 1
		# no step costs less than 1, so whoever is farther off than he can go, as the crow flies, needn't be tried
		if late == 0 and far[u.id] <= maxi(4, u.mv + 4 + maxi(0, u.mv_buff)):
			var rg := b.move_range(u)
			if cells.any(func(i: int) -> bool: return rg.has(i)): return 1
		var a_turn := maxi(1, u.mv + (2 if u.has_tr("scouts") else 0))
		if ceili(float(far[u.id]) / a_turn) < best - late: best = mini(best, late + _march_turns(b, u, goal, best - late))
	return best

## how many turns this company would be on the road to the nearest of these hexes, if it's fewer than `under`
static func _march_turns(b: Battle, u: Unit, goal: Dictionary, under: int) -> int:
	var mv: int = maxi(1, u.mv + (2 if u.has_tr("scouts") else 0))
	var held := {}
	var stop := {}
	for i: int in b.occ:
		var o: Unit = b.occ[i]
		if o == null or o.side == u.side: continue
		held[i] = true
		if u.cls != "lcav" and not o.routed: for n in b.map.neighbors(b.map.cells[i]): stop[n.i] = true
	# rings of hexes by the movement spent, `mv` of it a turn. What is left over at night is lost
	var start := b.hex_of(u)
	var far := {start.i: 0}
	var most := mini(under - 1, WAITS + 3) * mv
	if most <= 0: return NEVER
	var rings := []
	rings.resize(most + 1)
	rings[0] = [start]
	var by_ter := {}       # what a step into each kind of ground costs him
	for at in rings.size():
		if rings[at] == null: continue
		for cur: Cell in rings[at]:
			if far[cur.i] != at: continue
			if goal.has(cur.i): return maxi(1, ceili(float(at) / mv))
			for n in b.map.neighbors(cur):
				if n.edge or held.has(n.i): continue
				var sc: int
				if n.fire > 0 or n.gate_side != "": sc = b.step_cost(u, n)
				elif by_ter.has(n.t): sc = by_ter[n.t]
				else:
					sc = b.step_cost(u, n)
					by_ter[n.t] = sc
				if sc > mv: continue
				var left := mv - at % mv
				var to := at + sc + (left if sc > left else 0)
				if stop.has(n.i): to = ceili(float(to) / mv) * mv      # beside one of his men a march is over
				if to > most or to >= int(far.get(n.i, 1 << 30)): continue
				far[n.i] = to
				if rings[to] == null: rings[to] = []
				rings[to].append(n)
	return NEVER

static var _told := {}        ## the last advice worked out, and for which moment: the screen asks many times over

static func _asked(b: Battle) -> int: return hash([b.get_instance_id(), b.world_hash(), b.side_units("A").map(func(u: Unit) -> bool: return u.acted)])
## is it worked out already for the field as it is
static func knows_advice(b: Battle) -> bool: return not seen(b) or _told.get("now", 0) == _asked(b)

## a plan we have named: how to break it from where things stand, for the screen. {} for any other. {k, text,
## cells: the hexes to stand on or to strike from, ids: the company to strike, turn: the turn he means to spring it
## or -1 while he is waiting for something, need: turns until somebody of ours could be there (1 is this turn, NEVER is
## never), late: nobody can be there in time, and the text says what to do instead}
static func advice(b: Battle) -> Dictionary:
	if not seen(b): return {}
	var now := _asked(b)
	if _told.get("now", 0) != now: _told = {"now": now, "a": _advise(b)}
	return _told.a.duplicate(true)

static func _advise(b: Battle) -> Dictionary:
	var p := b.plan
	var out := {"k": p.kind, "text": "", "cells": _breakers(b), "ids": [], "turn": due(b), "need": NEVER, "late": false}
	var key: Unit = null
	if p.kind in ["retreat", "refuse"]:
		key = _key(b, p)
		if key == null: return {}
		out.ids = [key.id]
	elif hinge(b) < 0: return {}
	out.need = turns_there(b, _breakers(b, p.stage in ["form", "wait"]))
	if p.stage == "wait" and out.need >= NEVER:
		out.late = true
		out.text = "There's no way in to %s yet, and he won't spring anything until there is one. Get a gate open first." % ("the marked %s" % key.name if key else "the ringed ground")
		return out
	out.late = p.stage != "wait" and b.turn + out.need - 1 > out.turn
	if out.late: out.text = _instead(b, key); return out
	if key:
		# a blow from the side means nothing to him until they have begun to move (flanked)
		var from := int(p.n) + 2 if p.stage == "form" else 0
		var when := "once his men come out " if p.stage == "wait" else "from turn %d on " % from if from > b.turn else ""
		var what := "strike the marked %s from the side or behind." % key.name
		if p.kind == "retreat": out.text = "Stay off the ringed ground, and %s%s" % [when, what]
		else:
			if when != "": what = when.strip_edges() + ", " + what
			out.text = what[0].to_upper() + what.substr(1)
		return out
	match p.kind:
		"envelop":
			var from := maxi(int(p.n) + 2, b.turn + out.need - 1)
			out.text = "Have a company on or beside the ringed hex %s, and keep it there through his turn." % ("when his men come out" if p.stage == "wait" else "now" if b.turn >= from else "by turn %d" % from)
		"hammer": out.text = "End a march beside the ringed trees%s." % ("" if b.wx_wet() else ", or set fire to them")
		"reserve": out.text = "End a march within 2 hexes of the ringed ground."
	return out

## the next best thing, when nobody can get there before he springs it
static func _instead(b: Battle, key: Unit) -> String:
	var last := maxi(maxi(int(b.plan.n) + LAST - 1, int(b.plan.hold)), b.turn)
	match b.plan.kind:
		"retreat": return "Nobody can get round the marked %s in time. Keep everyone off the ringed ground through turn %d and he gives it up." % [key.name, maxi(int(b.plan.n) + 3, b.turn + 1 - int(b.plan.out))]
		"refuse": return "Nobody can get round the marked %s in time. Keep out of reach of his heavy end through turn %d and he gives it up." % [key.name, last]
		"envelop": return "Nobody can get to the ringed hex in time. Keep out of reach of one of his wings through turn %d, or break that wing, and he can't do it." % last
		"hammer": return "Nobody can get to the ringed trees in time. Stay more than 3 hexes from them through turn %d and he gives it up." % last
	return "Nobody can get to the ringed ground before they come out. Have your foot facing it, close together, with shields locked if they can."

## the first turn he could spring it on, or -1 while he waits behind his walls or when there's nothing to spring
static func due(b: Battle) -> int:
	if not live(b) or b.plan.stage == "wait": return -1
	var p := b.plan
	var late: bool = p.kind == "reserve" and ((b.scenario != null and b.scenario.plan_waits("reserve")) or not _gap(b, p))
	return maxi(maxi(b.turn, int(p.hold)), int(p.n) + (3 if late else 2))

## what the army would lose, over and above the men, if a blow put paid to a plan we have named. gone: they are destroyed
## or run, side: it was struck from the side or behind
static func would_cost(b: Battle, d: Unit, gone: bool, side: bool) -> int:
	if not seen(b) or d.side != "B": return 0
	var p := b.plan
	var hit := false
	match p.kind:
		"envelop": hit = gone and ["left", "right"].any(func(s: String) -> bool: return _with(b, p, [s]) == [d])
		"retreat", "refuse":
			var key := d == _key(b, p)
			hit = (key and side and not p.stage in ["form", "wait"]) or (gone and (key or _with(b, p, FIGHTS[p.kind]) == [d]))
	return PRICE_READ if hit else 0

## what gives a hidden company away on the plan's first two turns: {k: "dust" or "birds", i}, or {}
static func sign_of(b: Battle) -> Dictionary:
	if not live(b) or not b.plan.kind in ["reserve", "hammer"] or b.plan.stage == "poised": return {}
	return {"k": "dust" if b.plan.kind == "reserve" else "birds", "i": int(b.plan.hinge)}

# ------------------------------------------------------------------ carrying it out

## what the plan wants of this company, or {} when it thinks for itself
static func order(b: Battle, u: Unit) -> Dictionary:
	# in War nobody has a plan, and his scheme (Scheme.order) tells his companies where to go
	if u.side != "B" or not (on(b) or b.mode == "war") or (b.scenario and b.scenario.draws(u)): return {}
	var own: Dictionary = b.scenario.told(u) if b.scenario else {}
	return own if own.size() or not on(b) else b.plan.orders.get(u.id, {})

## the hexes it may fight from
static func rein(b: Battle, o: Dictionary, rg: Dictionary) -> Dictionary:
	if o.is_empty() or int(o.leash) < 0: return rg
	var goal: Cell = b.map.cells[int(o.i)]
	var out := {}
	for k: int in rg: if HexMap.dist(rg[k].h, goal) <= int(o.leash): out[k] = rg[k]
	return out

## nobody to strike from there: go to the place, or as near as it can get this turn
static func march(b: Battle, u: Unit, o: Dictionary, rg: Dictionary) -> void:
	var goal: Cell = b.map.cells[int(o.i)]
	var here := b.hex_of(u)
	var walk := b.walk_field(u, goal)
	var best := here
	var bs := 1e9
	for k: int in rg:
		var h: Cell = rg[k].h
		var s: float = float(walk.get(h.i, 200.0)) * 4.0 + HexMap.dist(h, goal) + int(rg[k].c) * 0.01 + b.peril(u, h) * 0.5
		if s < bs: bs = s; best = h
	if best != here: b.move_unit(u, best, rg)

## in good order, faces to us, however they got there
static func turn_to_us(b: Battle, u: Unit, foes: Array) -> void:
	var near: Unit = null
	for f: Unit in foes: if near == null or HexMap.dist(u, f) < HexMap.dist(u, near): near = f
	if near == null: return
	var dir := HexMap.dir_to(b.hex_of(u), b.hex_of(near))
	if dir == u.facing: return
	u.facing = dir
	b.emit("face", {"id": u.id, "facing": dir})

## is this company one of those the plan strikes with, on the turn it strikes
static func strikes(b: Battle, a: Unit) -> bool:
	return a.side == "B" and on(b) and b.plan.stage == "sprung" and int(b.plan.at) == b.turn and b.plan.roles.get(a.id, "") in FIGHTS[b.plan.kind]

## an army that has been told what it's doing stands up to more. That goes when the plan does
static func steadies(b: Battle, u: Unit) -> bool: return u.side == "B" and u.boss == "" and live(b) and b.plan.roles.has(u.id)

static func steady(b: Battle) -> float: return STEADY_READ if read(b) else STEADY

## somebody read it, and the men it hung on are caught in the middle of it. (A plan that has only been worn away by
## killing catches nobody out.) They hold where they are on his next turn, and strike back if
## they're struck, but they do nothing else
static func caught(b: Battle, u: Unit) -> bool:
	if u.side == "B" and b.scenario and b.scenario.stuck(u): return true
	return u.side == "B" and on(b) and b.plan.stage == "broken" and b.plan.why != "run" and b.turn <= int(b.plan.until) and b.plan.roles.get(u.id, "") in FIGHTS[b.plan.kind]

# ------------------------------------------------------------------ companies nobody can see

static func _show(b: Battle, u: Unit, why: String) -> void:
	if u == null or not u.hid: return
	for i: int in b.lair.keys(): if b.lair[i] == u: b.lair.erase(i)
	u.hid = false
	var c := b.hex_of(u)
	if b.unit_at(c):
		# somebody has been put on top of them: they come out beside him
		var to := b.free_near(c)
		if to: c = to; u.q = c.q; u.r = c.r
	b.occ[c.i] = u
	# men who come out of hiding when they mean to strike as ours do out of a wood
	u.ambush = why == "sprung"
	turn_to_us(b, u, b._foes_of("B"))
	var v := b.unit_view(u)
	v.why = why
	b.emit("reveal", v)
	b.log_chron("%s %s." % [b.chron_name(u), {"sprung": "came out of hiding", "found": "were found", "dropped": "gave up waiting and came out"}[why]], "bad" if why == "sprung" else "")

static func _all_out(b: Battle, why: String) -> void:
	for id: int in b.plan.hid: _show(b, b.unit_by_id(id), why)
	b.plan.hid = []

## one of ours has walked into them, or been put down where they are
static func found(b: Battle) -> void:
	if live(b): _break(b, b.turn if b.turn_side == "A" else b.turn + 1, "stood")
	else: _all_out(b, "found")
