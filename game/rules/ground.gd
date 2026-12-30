class_name Ground
extends RefCounted
## Giving ground. A company that takes the worse of a hand-to-hand fight by a wide margin is driven back one hex,
## and the winner may step into the ground it left. It is settled by the forecast, never by a die, so a player who
## reads the panel knows it will happen.

const HARD := 0.30           ## of full strength, in one blow
const PINNED := 12           ## morale lost by men with nowhere to go
const STEP_FAT := 4
const ON_MOM := 2            ## charging on through a broken company costs this much momentum
const ON_FAT := 14
const FIRM := ["fort", "gate", "town"]

## what will happen to `d` if `a` strikes it from `from` and the forecast is `f`: "" (nothing), "back" (driven back),
## "held" (it would be, but friends stand behind it) or "pinned" (it would be, and there is nowhere to go)
static func outcome(b: Battle, a: Unit, d: Unit, from: Cell, f: Dictionary) -> String:
	if f.ranged or float(f.d_hp) <= 0: return ""
	if a.cls in ["siege", "missile"] or d.cls in ["ele", "siege", "chariot"]: return ""
	# officers stand where they are, and so do braced men and men behind walls
	if d.hero or d.boss != "" or d.braced or d.wall or d.routed or b.hex_of(d).t in FIRM: return ""
	if not a.shove_now and float(f.a.dmg) < d.maxhp * HARD: return ""
	if not a.shove_now and f.c and float(f.c.dmg) >= float(f.a.dmg): return ""
	if backed(b, d, from): return "held"
	return "back" if way_out(b, d, from) else "pinned"

static func _behind(b: Battle, d: Unit, from: Cell, turn: int) -> Cell:
	var here := b.hex_of(d)
	var want := posmod(HexMap.dir_to(from, here) + turn, 6)
	for n in b.map.neighbors(here): if HexMap.dir_to(here, n) == want: return n
	return null

## friends in good order right behind hold the line up
static func backed(b: Battle, d: Unit, from: Cell) -> bool:
	var c := _behind(b, d, from, 0)
	var o := b.unit_at(c) if c else null
	return o != null and o.side == d.side and not o.routed

## straight back if there's room, else to either side of that
static func way_out(b: Battle, d: Unit, from: Cell) -> Cell:
	for turn: int in [0, 1, -1]:
		var c := _behind(b, d, from, turn)
		if c and open_to(b, d, c): return c
	return null

## `won`: the company that stood there is dead, and then even a town that isn't his is open to him
static func open_to(b: Battle, u: Unit, c: Cell, won := false) -> bool:
	if b.unit_at(c) or c.fire > 0 or b.step_cost(u, c) >= 99: return false
	if c.has_gate() and c.gate_side != u.side: return false
	return won or c.t != "town" or b.scenario == null or not b.scenario is War or (b.scenario as War).town_at(c).get("side", "") == u.side

## carry it out after the blows; `was` is the hex the beaten company stood on
static func settle(b: Battle, a: Unit, d: Unit, what: String) -> void:
	b.follow = {}
	if not a.alive(): return
	var was := b.hex_of(d)
	if d.alive() and not d.routed:
		if what == "pinned":
			d.mor -= PINNED
			b.text(d, "Nowhere to go", "warn")
			return
		if what == "held": b.text(d, "The line holds", "warn")
		if what != "back": return
		var to := way_out(b, d, b.hex_of(a))
		if to == null: return
		b.place_unit(d, to)
		b.emit("ground", {"id": d.id, "q": to.q, "r": to.r, "back": true})
		if b.scenario: b.scenario.on_move(d, to)
		b.arrived(d, false)
	elif d.alive(): return
	if b.scenario and b.scenario.bars(a).has(was.i): return      # there are places he can't go, won or not
	if a.cls not in ["siege", "missile", "skirm"] and not a.routed and HexMap.dist(a, was) == 1 and open_to(b, a, was, not d.alive()): b.follow = {"id": a.id, "i": was.i, "gap": not d.alive()}

## the company that may step forward now, if there is one
static func who(b: Battle) -> Unit:
	if b.follow.is_empty() or b.over: return null
	var u := b.unit_by_id(int(b.follow.id))
	if u == null or not u.alive() or not open_to(b, u, b.map.cells[int(b.follow.i)], b.follow.get("gap", false)): return null
	return u

static func step_up(b: Battle) -> bool:
	var u := who(b)
	if u == null: b.follow = {}; return false
	var to: Cell = b.map.cells[int(b.follow.i)]
	b.follow = {}
	var face := u.facing
	b.place_unit(u, to)
	u.facing = face
	b.add_fat(u, STEP_FAT)
	b.emit("ground", {"id": u.id, "q": to.q, "r": to.r, "back": false})
	b.log_chron("%s stepped into the ground they'd won" % b.chron_name(u), "" if u.side == "A" else "foe")
	if b.scenario: b.scenario.on_move(u, to)
	b.arrived(u)
	return true

## a company that has destroyed the one in front of it may charge on through the gap and strike once more: whom it
## could reach from there, or nobody. Once a turn for each company, and Menon's momentum pays for it
static func beyond(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	var u := who(b)
	if u == null or not b.follow.get("gap", false) or u.side != "A" or b.phase != "player": return out
	if u.again == b.turn or u.charging == b.turn or not u.acted: return out
	for t in b.targets_from(u, b.map.cells[int(b.follow.i)]): out.append(t)
	return out

static func charge_on(b: Battle) -> bool:
	if b.mom < ON_MOM or beyond(b).is_empty(): return false
	var u := who(b)
	if not step_up(b) or not u.alive(): return false
	b.mom -= ON_MOM
	b.add_fat(u, ON_FAT)
	u.charging = b.turn
	u.acted = false
	b.text(u, "Charge on!", "crit")
	b.log_chron("%s charged on through the gap." % u.name, "good")
	return true

## the same choice for a company that thinks for itself: go forward unless it means leaving better ground or
## walking into three of them
static func think(b: Battle, u: Unit, beh: String) -> void:
	if who(b) != u: return
	var to: Cell = b.map.cells[int(b.follow.i)]
	var here := b.hex_of(u)
	var foes := 0
	for n in b.map.neighbors(to):
		var o := b.unit_at(n)
		if o and o.side != u.side and not o.routed: foes += 1
	if beh in ["hold", "watch", "skirmish"] or here.t in FIRM or foes > 2 or b.terr_def(to, u) + 0.05 < b.terr_def(here, u): b.follow = {}
	else: step_up(b)
