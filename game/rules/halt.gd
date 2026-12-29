class_name Halt
extends RefCounted
## Outside the walls of Rome. The city can't be broken: for every company of theirs that is cut down another comes out of a gate,
## older or younger than the last. There are two places worth having, the ford and the ground in front of the Colline Gate, and each
## is worth more for every turn we stand on it. Our own men tire a little more each turn. The battle ends well only when Menon tells
## the army to stop, and nobody has given him leave to.
##
## scenario.state.halt: {ford, gate: {i: cell index, n: 0 to MOST}, from: the first turn anybody comes out, out: how many come a turn,
## had: how many companies they mean to have on the field, sent: how many have come out, boys: how many of those lots we have killed,
## end: "" or "called", left: did the marshal stay behind, fetched: did somebody have to go and get him, said: {what has been said once}}

const FROM := 6                ## the first turn the army can be called off, and the first our own men lose heart
const MOST := 3
const TOLL := 6                ## what each turn after that costs our army
const PITY := 4                ## and what it costs it to cut down a company of boys
const LEAST := 4               ## and what they have to be worth between them before he can
const OUT := 3                 ## companies out of the gates in a turn, at most
const NEAR := 3                ## a marshal this close to the wall won't come away for a shout
const PLACES := ["ford", "gate"]
## who comes out, in this order, and the last of them for as long as it goes on: [kind, name, levels below the first army, do they never run]
const LOTS := [["hastati", "City Legion", 1, false], ["hastati", "City Legion", 1, false], ["triarii", "Men Past Fifty", 3, false], ["militia", "Boys of Seventeen", 5, true],
	["triarii", "Men Past Fifty", 3, false], ["militia", "Boys of Seventeen", 5, true], ["militia", "Men from the Debtors' Prison", 4, true], ["militia", "Boys of Seventeen", 6, true]]
const ABOUT := {"City Legion": "The garrison. They were meant to stay inside.", "Men Past Fifty": "They finished their service years ago and kept the kit.",
	"Boys of Seventeen": "Called up two years early, in their fathers' helmets.", "Men from the Debtors' Prison": "Let out this morning. Nobody will ask them for the money again."}
const BOYS := "Boys of Seventeen"
const AGAIN := 3               ## and then these over and over

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("halt", {}) if b and b.scenario else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()
static func called(b: Battle) -> bool: return str(of(b).get("end", "")) == "called"
static func cell(b: Battle, k: String) -> Cell: return b.map.cells[int(of(b)[k].i)]
static func held(b: Battle, k: String) -> int: return int(of(b)[k].n) if on(b) else 0
static func points(b: Battle) -> int: return held(b, "ford") + held(b, "gate")

static func join(b: Battle, ford: Cell, gate: Cell) -> void:
	b.scenario.state.halt = {"ford": {"i": ford.i, "n": 0}, "gate": {"i": gate.i, "n": 0}, "from": 2, "out": OUT, "had": 0, "sent": 0, "boys": 0, "end": "", "left": false, "fetched": false, "said": {}}

## a save's numbers come back as fractions
static func tidy(b: Battle) -> void:
	var h := of(b)
	if h.is_empty(): return
	for k: String in PLACES: h[k] = {"i": int(h[k].i), "n": int(h[k].n)}
	for k: String in ["from", "out", "had", "sent", "boys"]: h[k] = int(h[k])

# ------------------------------------------------------------------ the two places

## whose is it as things stand: "A", "B" or "" when nobody is on it
static func stands(b: Battle, k: String) -> String:
	var u := b.unit_at(cell(b, k))
	return u.side if u and u.alive() and not u.routed and u.side in ["A", "B"] else ""

## the turn is over: a place we're standing on is worth one more, and one they're standing on is worth nothing again
static func count(b: Battle) -> void:
	if not on(b) or called(b): return
	for k: String in PLACES:
		var p: Dictionary = of(b)[k]
		var who := stands(b, k)
		var to := mini(MOST, p.n + 1) if who == "A" else 0 if who == "B" else int(p.n)
		if to == p.n: continue
		var lost: bool = to < p.n
		p.n = to
		b.emit("halt", {"what": "place", "k": k, "i": p.i, "n": to, "lost": lost})

# ------------------------------------------------------------------ who comes out

static func _fighting(b: Battle) -> int:
	var n := 0
	for u in b.side_units("B"): if not u.routed: n += 1
	return n

static func lot(n: int) -> Array: return LOTS[n] if n < LOTS.size() else LOTS[LOTS.size() - AGAIN + (n - LOTS.size()) % AGAIN]

## the doors nobody of ours is standing in front of, the Colline Gate first
static func doors(b: Battle) -> Array[Cell]:
	var out: Array[Cell] = []
	var sc: ChapterRome = b.scenario
	for d: Array in sc.DOORS:
		var front := sc.at(d[2], d[3])
		var u := b.unit_at(front)
		var door := sc.at(d[0], d[1])
		if (u and u.side == "A") or b.unit_at(door) != null: continue
		out.append(door)
	return out

## his turn begins: as many come out as were lost, a few at a time
static func levy(b: Battle) -> void:
	var h := of(b)
	if h.is_empty() or called(b) or b.turn < h.from: return
	var sc: ChapterRome = b.scenario
	var by := doors(b)
	var ids := []
	for i in mini(mini(h.out, h.had - _fighting(b)), by.size()):
		var l := lot(h.sent)
		var u := b.mk_unit(l[0], "B", by[i].q, by[i].r, {"fac": "rom", "name": l[1], "lvl": maxi(1, sc.level() - int(l[2])), "facing": 3})
		u.firm = bool(l[3])
		Rivals.stiffen(b, u)
		h.sent += 1
		ids.append(u.id)
		if not h.said.has(l[1]): h.said[l[1]] = 1; sc.say(RomeTalk.once(l[1]))
	if ids.size(): b.emit("halt", {"what": "out", "ids": ids})

## boys and prisoners don't run. They've nowhere to go
static func stand_fast(b: Battle) -> void:
	for u in b.side_units("B"): if never_runs(b, u): u.firm = true
static func never_runs(b: Battle, u: Unit) -> bool: return u.side == "B" and (u.name == BOYS or u.name == LOTS[6][1] or (b.scenario as ChapterRome).grim)

## nobody cheers for that
static func fell(b: Battle, d: Unit) -> void:
	if not on(b) or d.side != "B" or d.name != BOYS or d.alive(): return
	of(b).boys = int(of(b).boys) + 1
	Army.hit(b, "A", PITY, "boys", d.id)
	if not of(b).said.has("boys"): of(b).said.boys = 1; b.scenario.say(RomeTalk.once("boys"))

# ------------------------------------------------------------------ stopping

## why he can't call them off now, or ""
static func why_not(b: Battle) -> String:
	if not on(b) or called(b) or b.over or b.phase != "player": return "Not now"
	if b.turn < FROM: return "They've only just started. From turn %d" % FROM
	if points(b) < LEAST: return "There's too little to show for it yet. The ford and the gate have to be worth %d between them, and they're worth %d" % [LEAST, points(b)]
	return ""

## the marshal's companies that are too close to the wall to hear anybody
static func deaf(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in b.side_units("A"): if u.wing != "" and not u.routed and Rivals.his(b, u) and by_wall(b, u): out.append(u)
	return out

static func by_wall(b: Battle, u: Unit) -> bool: return (b.scenario as ChapterRome).to_wall(b.hex_of(u)) <= NEAR

## has one of yours got to him
static func reached(b: Battle) -> bool:
	return deaf(b).any(func(d: Unit) -> bool: return b.side_units("A").any(func(u: Unit) -> bool: return u.wing == "" and not u.king and not u.routed and HexMap.dist(b.hex_of(u), b.hex_of(d)) == 1))

## "comes": he'll hear it like everybody else, "deaf": he won't, and "fetched": somebody is beside him to bring him away
static func marshal(b: Battle) -> String: return "comes" if deaf(b).is_empty() else "fetched" if reached(b) else "deaf"

static func call_off(b: Battle) -> bool:
	if why_not(b) != "": return false
	var h := of(b)
	var how := marshal(b)
	h.end = "called"
	h.left = how == "deaf"
	h.fetched = how == "fetched"
	if h.fetched: Rivals.obliged(b, str(Rivals.of(b).who))
	b.emit("halt", {"what": "called", "ford": h.ford.n, "gate": h.gate.n, "left": h.left})
	b.log_chron("%s told the army to stop, and it stopped." % b.hero_name, "gold")
	b.after_action()
	return true

# ------------------------------------------------------------------ the bot

## good: takes both places, stays while the army can stand it and stops. once: stops the first turn it can. never: doesn't stop
static func bot(b: Battle, me: Bot, how: String) -> void:
	if how == "never" or why_not(b) != "": return
	if how == "once" or points(b) >= MOST * 2 or Army.morale(b, "A") < stake(b): call_off(b)

## one company to each place: whoever can be there this turn goes and strikes from it, and if nobody can the nearest two make for it
static func bot_orders(b: Battle, _me: Bot) -> void:
	for k: String in ["gate", "ford"]:
		var at := cell(b, k)
		if stands(b, k) == "A":
			var on := b.unit_at(at)
			if on.wing != "" or not b.can_order(on): continue
			if b.cp >= b.cost(on): _strike(b, on, at)
			on.acted = true
			continue
		if b.unit_at(at) != null: continue
		var men: Array = b.side_units("A").filter(func(u: Unit) -> bool: return b.can_order(u) and not u.hero and not u.king and Rivals.obeys(b, u) and u.cls in Battle.INF and not keeps(b, u))
		men.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(b.hex_of(x), at) * 100 - x.def < HexMap.dist(b.hex_of(y), at) * 100 - y.def)
		var went := false
		for u: Unit in men:
			if b.cp < b.cost(u) or not b.move_range(u).has(at.i): continue
			_strike(b, u, at)
			went = true
			break
		if b.over: return
		if not went: for u: Unit in men.slice(0, 2): u.goal_q = at.q; u.goal_r = at.r

static func keeps(b: Battle, u: Unit) -> bool: return b.scenario.keeps_post(u)

static func _strike(b: Battle, u: Unit, at: Cell) -> void:
	var best: Unit = null
	var bs := 0.0
	for t in b.targets_from(u, at):
		var f := b.forecast(u, t, at)
		var s: float = f.a.dmg + f.kill_p * 40 - (f.c.dmg if f.c else 0.0)
		if best == null or s > bs: best = t; bs = s
	if best: b.order_attack(u, best, at)
	elif b.hex_of(u) != at: b.order_move(u, at); b.finish_unit(u)

## how much heart the army needs before one more turn is worth it
static func stake(b: Battle) -> float: return 34.0 + 3.0 * points(b)
