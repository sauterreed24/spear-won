class_name Vow
extends RefCounted
## Under Vesuvius. Publius Decius Mus gives himself and our army to the gods of the dead and rides at us alone, looking for
## somebody to kill him (docs/r25-vesuvius.md).
##
## Every turn of his he rides at the strongest company of ours he can reach. Every blow that lands on him is one wound, whoever strikes it
## and however hard, and he has only a few. If he dies his army takes heart again and never runs. Three companies beside him
## pull him down alive. Foot can open lanes and let him through (Lanes). The spear he stood on lies where he made the vow, and when we take
## it the vow is off and he's a general like any other.
##
## scenario.state.vow: {who: his unit id, stage: "before" / "riding" / "over", end: "" / "taken" / "dead" / "spoiled", at: the cell of the
## spear, rides: how many so far, stop: the last turn his army stands still, by: who pulled him down or killed him,
## escort: [ids of the horse that go with him], guard: [ids of the spears round the spear], said: {}}
##
## next() is where he goes if the turn ended now, and ride() does just that. No dice.

const SAYS := 1                 ## he makes the vow when this turn of his is over
const WOUNDS := 3               ## blows it takes to kill him
const BESIDE := 3               ## companies of ours beside him, and he's taken
const TAKEN := 30               ## what that costs his army
const SPOILED := 15             ## and what losing the spear does
const LEAVES := 3               ## what he's worth alive to whoever takes him (Rivals)
const HEART := 100.0            ## his army's morale when he has died for it
const GUARD := 1                ## how near the spear its guards stay
const LINE := 3                 ## legions this near fight for themselves

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("vow", {}) if b and b.scenario else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()
static func riding(b: Battle) -> bool: return str(of(b).get("stage", "")) == "riding"
static func man(b: Battle) -> Unit: return b.unit_by_id(int(of(b).who)) if on(b) else null
static func is_he(b: Battle, u: Unit) -> bool: return u != null and on(b) and u.id == int(of(b).who)
## whether his head is covered yet, in what the screen knows of him
static func man_veiled(info: Dictionary) -> bool: return bool(info.get("veiled", false))
static func ended(b: Battle) -> String: return str(of(b).get("end", ""))
static func spot(b: Battle) -> Cell: return b.map.cells[int(of(b).at)] if on(b) else null

static func join(b: Battle, who: Unit, at: Cell, escort: Array, guard: Array) -> void:
	b.scenario.state.vow = {"who": who.id, "stage": "before", "end": "", "at": at.i, "rides": 0, "stop": 0, "by": 0, "mark": 0, "escort": escort, "guard": guard, "said": {}}

## a save's numbers come back as fractions
static func tidy(b: Battle) -> void:
	var v := of(b)
	if v.is_empty(): return
	for k: String in ["who", "at", "rides", "stop", "by", "mark"]: v[k] = int(v.get(k, 0))
	if v.has("way"): v.way = v.way.map(func(x: Variant) -> int: return int(x))
	for k: String in ["escort", "guard"]: v[k] = v[k].map(func(x: Variant) -> int: return int(x))
	for k: String in v.said: v.said[k] = 1

# ------------------------------------------------------------------ his wounds

static func wounds(_b: Battle) -> int: return WOUNDS

## the strength one blow takes from this company whatever the blow is, or 0 when it's like anybody else
static func wound(b: Battle, u: Unit) -> float: return u.maxhp / float(wounds(b)) if is_he(b, u) and str(of(b).stage) != "over" else 0.0

## how many more blows kill him
static func left(b: Battle) -> int:
	var u := man(b)
	return 0 if u == null or not u.alive() else maxi(1, ceili(u.hp / (u.maxhp / float(wounds(b))) - 0.01))

## what a blow at him would mean, for the forecast
static func words(b: Battle, d: Unit, f: Dictionary) -> String:
	if not is_he(b, d) or str(of(b).stage) == "over": return ""
	if f.kill_p > 0.0 and riding(b): return "This kills him, and then his army never runs."
	return "One wound, and %d more kill%s him." % [left(b) - 1, "s" if left(b) == 2 else ""] if left(b) > 1 else ""

# ------------------------------------------------------------------ who he rides at

static func strength(u: Unit) -> float: return u.atk * (0.55 + 0.45 * u.hp / u.maxhp)

## who of ours could be ridden at: he takes no notice of engines, or of men who are running. The marshal's men have been told to keep out of
## his way, and they do
static func _marks(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and not u.unseen and u.wing == "" and u.cls != "siege")

static func beside(b: Battle, c: Cell = null) -> Array[Unit]:
	var u := man(b)
	var here := c if c else b.hex_of(u)
	var out: Array[Unit] = []
	for n in b.map.neighbors(here):
		var o := b.unit_at(n)
		if o and o.side == "A" and o.alive() and not o.routed and not o.unseen: out.append(o)
	return out

## {t: who he rides at or null, from: the hex he does it from, to: where he pulls up when they open their ranks, or null, kills: is it his
## last}. As the field stands, or with `ahead` as it will stand when the wing has done what its lines say
static func next(b: Battle, ahead := false) -> Dictionary:
	if not riding(b) or man(b) == null or not man(b).alive(): return {}
	if ahead and b.phase == "player": return _ahead(b)
	var u := man(b)
	var here := b.hex_of(u)
	var rg := b.move_range(u)
	var best: Unit = null
	var from: Cell = null
	var bs := -1.0
	for t in _marks(b):
		# whoever the line pointed at when our turn ended is still the one he wants, whatever the marshal's men have done since
		var s := strength(t) + (1000.0 if b.phase != "player" and t.id == int(of(b).get("mark", 0)) else 0.0)
		if s < bs or (s == bs and best and t.id > best.id): continue
		var c := _from(b, t, rg)
		if c: best = t; from = c; bs = s
	if best == null: return {"t": null, "from": _nearer(b, u, rg), "to": null, "kills": false}
	var goes := Lanes.opened(b, best)
	# and he goes the way the line went, if that way is still open
	var way := _way(b, best, 0)
	if way != null and rg.has(way.i) and HexMap.dist(way, best) == 1 and beside(b, way).size() < BESIDE: from = way
	return {"t": best, "from": from, "to": Lanes.stop(b, u, best, from) if goes else null, "kills": not goes and left(b) == 1 and from != null and b.can_counter(best, u, from), "here": here}

## the hex the line showed him striking from (0) or pulling up on (1), once our turn is over and as long as it's still them he wants
static func _way(b: Battle, t: Unit, n: int) -> Cell:
	if b.phase == "player" or t.id != int(of(b).get("mark", 0)): return null
	var i := int(of(b).get("way", [-1, -1])[n])
	return b.map.cells[i] if i >= 0 else null

## the nearest hex he can strike them from. He won't stop where three of ours could lay hands on him: he wants to be killed
static func _from(b: Battle, t: Unit, rg: Dictionary) -> Cell:
	var best: Cell = null
	for n in b.map.neighbors(b.hex_of(t)):
		if not rg.has(n.i) or beside(b, n).size() >= BESIDE: continue
		if best == null or rg[n.i].c < rg[best.i].c or (rg[n.i].c == rg[best.i].c and n.i < best.i): best = n
	return best

static func _nearer(b: Battle, u: Unit, rg: Dictionary) -> Cell:
	var marks := _marks(b)
	var here := b.hex_of(u)
	if marks.is_empty(): return here
	marks.sort_custom(func(x: Unit, y: Unit) -> bool: return strength(x) > strength(y) or (strength(x) == strength(y) and x.id < y.id))
	var walk := b.walk_field(u, b.hex_of(marks[0]))
	var best := here
	var bs := 1e9
	var at := rg.keys()
	at.sort()
	for i: int in at:
		if beside(b, rg[i].h).size() >= BESIDE: continue
		var s: float = walk.get(i, 200.0) * 10.0 + rg[i].c * 0.01
		if s < bs: bs = s; best = rg[i].h
	return best

static func _ahead(b: Battle) -> Dictionary:
	var was := {}
	var goes := RivalMind.plan(b) if Rivals.on(b) else {}
	# and those on standing orders, once that has been worked out (on the screen it is, a company at a time)
	var ours: Dictionary = Standing.plan(b) if not b.breathe.is_valid() or Standing.ready(b) else {}
	for plan: Dictionary in [goes, ours]:
		for id: int in plan:
			var o := b.unit_by_id(id)
			var to: Cell = plan[id].back if plan[id].get("back") else plan[id].go
			if to == b.hex_of(o) or b.unit_at(to) != null: continue
			was[o] = b.hex_of(o)
			b.place_unit(o, to)
	var out := next(b)
	var list := was.keys()
	list.reverse()
	for o: Unit in list: b.place_unit(o, was[o])
	b._look_again()
	return out

## our turn is ending: he has picked his man
static func mark(b: Battle) -> void:
	if not riding(b): return
	var x := next(b, true)
	of(b).mark = x.t.id if x.get("t") != null else 0
	of(b).way = [x.from.i if x.get("from") != null else -1, x.to.i if x.get("to") != null else -1]

# ------------------------------------------------------------------ the ride

## his own turn, first of all his army
static func ride(b: Battle) -> void:
	var u := man(b)
	u.acted = true
	if not riding(b) or not u.alive(): return
	if caught(b): return
	var x := next(b)
	var v := of(b)
	v.rides = int(v.rides) + 1
	b.emit("vow", {"what": "ride", "id": u.id, "t": x.t.id if x.t else 0, "n": int(v.rides)})
	if x.from != b.hex_of(u): b.move_unit(u, x.from, b.move_range(u))
	if not u.alive() or x.t == null or HexMap.dist(u, x.t) != 1: return
	b.attack(u, x.t)
	caught(b)

## enough of ours are beside him: he's pulled off his horse
static func caught(b: Battle, by: Unit = null) -> bool:
	var u := man(b)
	if not riding(b) or u == null or not u.alive(): return false
	var men := beside(b)
	if men.size() < BESIDE: return false
	if by == null or not by in men: by = _best(b, men)
	var v := of(b)
	v.stage = "over"; v.end = "taken"; v.by = by.id
	# his army has nobody to give it orders until somebody works out who that is
	v.stop = b.turn
	b.scenario.state.general = "taken"
	b.emit("vow", {"what": "taken", "id": u.id, "by": by.id, "men": men.map(func(o: Unit) -> int: return o.id)})
	b.log_chron("%s pulled Decius off his horse. He's alive." % by.name, "gold")
	if by.rec is Dictionary and not by.hero: by.took = u.name
	u.counted = true
	b.remove_unit(u)
	_loose(b)
	Rivals.took(b, by, LEAVES, "Decius")
	Army.hit(b, "B", TAKEN, "vow", u.id)
	return true

## with nobody just come up, it's whoever of them is yours and strongest
static func _best(b: Battle, men: Array[Unit]) -> Unit:
	var out: Unit = men[0]
	for o in men: if (Rivals.yours(o) and not Rivals.yours(out)) or (Rivals.yours(o) == Rivals.yours(out) and strength(o) > strength(out)): out = o
	return out

## he has got what he wanted. Those who were running come back, and none of them will run again
static func died(b: Battle, src: Unit) -> void:
	var v := of(b)
	var had := str(v.stage) == "riding"
	v.stage = "over"
	v.by = src.id if src else 0
	if v.end == "": v.end = "dead" if had else "fell"
	if not had: return
	for u in b.side_units("B"):
		if u.routed: u.routed = false; b.emit("rally", {"id": u.id})
		u.mor = u.mor_max
	stand_fast(b)
	b.army.B.ledger = float(b.army.B.ledger) + Army._raw(b, "B") - HEART
	b.emit("vow", {"what": "dead", "id": int(v.who), "by": int(v.by)})
	b.log_chron("Decius is dead, and his army has seen it. They won't run now.", "bad")
	Army.note(b)

## nobody in his army runs while he's riding, and nobody ever does once he has died for them
static func stand_fast(b: Battle) -> void:
	if riding(b) or ended(b) == "dead": for u in b.side_units("B"): u.firm = true

# ------------------------------------------------------------------ the vow, and the spear he stood on

## his turn is over: he says the words, or our men are standing on his spear
static func done(b: Battle) -> void:
	var v := of(b)
	if v.is_empty(): return
	if str(v.stage) == "before" and b.turn >= SAYS and man(b).alive():
		v.stage = "riding"
		b.foe.mute = 999          # nobody has any orders from him after this
		b.scenario.state["out_%d" % int(v.who)] = true
		stand_fast(b)
		b.emit("vow", {"what": "said", "id": int(v.who), "at": int(v.at)})
		b.log_chron("Decius veiled his head, stood on a spear and gave himself and our army to the gods of the dead.", "bad")
		return
	if str(v.stage) != "riding": return
	var u := b.unit_at(spot(b))
	if u == null or u.side != "A" or u.routed: return
	v.stage = "over"; v.end = "spoiled"; v.by = u.id
	_loose(b)
	b.emit("vow", {"what": "spoiled", "id": int(v.who), "by": u.id, "at": int(v.at)})
	b.log_chron("%s have the spear he stood on. The vow is no good now." % u.name, "gold")
	Army.hit(b, "B", SPOILED, "spear", u.id)

## and once there's no vow, or no Decius, they're men like any others again
static func _loose(b: Battle) -> void: for u in b.side_units("B"): u.firm = false

## nobody of his has any orders to go by
static func stuck(b: Battle, u: Unit) -> bool: return u.side == "B" and b.turn <= int(of(b).get("stop", 0)) and ended(b) == "taken"

## where a company of his is sent, in the shape of Plan's orders, or {} when it thinks for itself
static func told(b: Battle, u: Unit) -> Dictionary:
	var v := of(b)
	if v.is_empty() or u.routed or u.boss != "": return {}
	if u.id in v.guard:
		# they stay by the spear for as long as it matters
		return {"beh": "advance", "i": int(v.at), "leash": GUARD, "face": true, "quiet": false} if str(v.stage) != "over" else {}
	if str(v.stage) == "before":
		return {"beh": "advance", "i": _step(b, u).i, "leash": 0, "face": true, "quiet": true} if u.cls in ["heavy", "spear"] else {}
	if u.id in v.escort and riding(b):
		return {"beh": "advance", "i": b.hex_of(man(b)).i, "leash": 1, "face": true, "quiet": false}
	return {}

## they come on a hex or two in their line while they wait for him to say it
static func _step(b: Battle, u: Unit) -> Cell:
	var here := b.hex_of(u)
	var to := b.map.at(maxi(here.col - 1, 0), here.row)
	return to if to and to.cost() < 99 and b.unit_at(to) == null else here

# ------------------------------------------------------------------ our side of it

## the hexes a company could stand on to be beside him
static func ring(b: Battle) -> Array[Cell]:
	var out: Array[Cell] = []
	if riding(b) and man(b).alive(): for n in b.map.neighbors(b.hex_of(man(b))): if not n.edge and n.cost() < 99 and b.unit_at(n) == null: out.append(n)
	return out

## a marshal's men want him alive as much as you do: they come and stand beside him, and if they are the third he's theirs
static func wing(b: Battle, u: Unit) -> Dictionary:
	if not riding(b) or not man(b).alive(): return {}
	if HexMap.dist(u, man(b)) == 1: return RivalMind._does(b.hex_of(u))
	var rg := b.move_range(u)
	var best: Cell = null
	for c in ring(b): if rg.has(c.i) and (best == null or rg[c.i].c < rg[best.i].c or (rg[c.i].c == rg[best.i].c and c.i < best.i)): best = c
	return RivalMind._does(best) if best else {}

## the road he means to take, and the hexes round him. A company nobody has given an order to doesn't stop on any of them: letting him
## by and getting hold of him are for Menon to say, and the white line has to be true
static func keeps_off(b: Battle, u: Unit) -> Dictionary:
	if u.side != "A" or u.wing != "" or not riding(b) or not man(b).alive(): return {}
	var out := {}
	for c in ring(b): out[c.i] = true
	var x := next(b)
	if x.is_empty() or x.from == null: return out
	# one more company beside where he means to stop and he'd think better of it, and ride at somebody else
	if beside(b, x.from).size() >= BESIDE - 1: for n in b.map.neighbors(x.from): out[n.i] = true
	var rg := b.move_range(man(b))
	var c: Cell = x.from
	while c != null and rg.has(c.i):
		out[c.i] = true
		c = rg[c.i].prev
	if x.to != null:
		out[x.to.i] = true
	return out

# ------------------------------------------------------------------ the bot

## how: "good" lets him through and catches him, "spare" only leaves him alone, "blind" treats him like anybody else, "spear" goes for the spear
static func bot(b: Battle, me: Bot, how: String) -> void:
	if not riding(b) or b.over or how in ["spare", "blind"]: return
	if _close(b, me): return
	if how == "spear": _to_spear(b)
	_open(b)

## can three of ours be beside him this turn? The ones it costs least go
static func _close(b: Battle, _me: Bot) -> bool:
	var need := BESIDE - beside(b).size()
	if need <= 0: return caught(b)
	var free := ring(b)
	if free.size() < need: return false
	var can := []
	var men := b.side_units("A").filter(func(o: Unit) -> bool: return b.can_order(o) and not o.king and HexMap.dist(o, man(b)) > 1 and o.cls != "siege")
	for o: Unit in men:
		var rg := b.move_range(o)
		for c in free: if rg.has(c.i): can.append([(20.0 if o.hero else 0.0) + strength(o) * 0.1 + float(rg[c.i].c) * 0.1, o, c])
	can.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var pick := _match(can, need, [], [])
	if pick.is_empty() or pick.reduce(func(n: int, x: Array) -> int: return n + b.cost(x[1]), 0) > b.cp: return false
	for x: Array in pick:
		if b.over or not riding(b): break
		b.order_move(x[1], x[2])
		if x[1].alive() and riding(b): b.finish_unit(x[1])
	return not riding(b)

static func _match(can: Array, need: int, who: Array, where: Array) -> Array:
	if need == 0: return []
	for i in can.size():
		var x: Array = can[i]
		if x[1] in who or x[2] in where: continue
		if need == 1: return [x]
		var rest := _match(can.slice(i + 1), need - 1, who + [x[1]], where + [x[2]])
		if rest.size(): return [x] + rest
	return []

## whoever he means to ride at opens up, if they can and there's room behind them for him to pull up in
static func _open(b: Battle) -> void:
	var x := next(b, true)
	if x.is_empty() or x.t == null or Lanes.why_not(b, x.t) != "" or b.cp < b.cost(x.t): return
	if Lanes.stop(b, man(b), x.t, x.from): Lanes.open(b, x.t)

static func _to_spear(b: Battle) -> void:
	var at := spot(b)
	if b.unit_at(at) != null: return
	for o in b.side_units("A"):
		if b.can_order(o) and not o.hero and not o.king and Rivals.obeys(b, o) and b.cp >= b.cost(o) and b.move_range(o).has(at.i):
			b.order_move(o, at); b.finish_unit(o)
			return
