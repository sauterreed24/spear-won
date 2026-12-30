class_name Army
extends RefCounted
## What an army has left in it. Both sides have a morale out of 100 that falls with the strength they lose and with
## what is done to them. At nothing, or with one company still fighting, the army breaks and the battle is decided.
## Killing the general is a heavy blow and never decides it alone.
##
## morale = 100 - LOSS x (strength lost / strength fielded) - ledger - SPEAR while the other side holds the spear
##
## Strength is worked out from the companies on the field each time it's asked, so it can't drift from them.
## Battle.army: {on, A and B: {ledger, ft, fn: the last turn it was struck from the side and how often, gen: the turn
## its general fell, thin: fights to its last company}, camps: {side: {i: cell index, lost}}, purse: drachmae taken
## in the battle (in tens, as in the war chest), broke: the side that broke, how, shown: [A, B] as last announced}
##
## In War there are many fights at once and each keeps count for itself (Fields). Whatever here takes `f` asks about that
## fight alone when it's given one, and about everybody on the field when it isn't.

const LOSS := 60.0           ## what losing the whole army would cost
const ROUTED := 0.7            ## a company that has run counts for this much of its strength, until it rallies
const FLANK := 1               ## each blow from the side or behind
const FLANK_MAX := 2           ## and the most of that in one turn
const FLANK_WAR := 3           ## and in War, where a field has no plan or camp to lose heart over
const CAMP := 12
const SPEAR := 8
const QUARTER := 4
const LORD := 18               ## the general, or the king
const LORD_FLOOR := 10         ## his death leaves the army at least this
const LORD_NEAR := 20          ## morale his own companies lose when he falls: within two hexes, and everywhere else
const LORD_FAR := 12
const PURSE := 50              ## what is lying about in a camp taken while the fight goes on
const FAINT := 3               ## an army with no more than this left at the end of either side's turn breaks by itself
const THIN := 3                ## an army of fewer companies than this fights until the last of them is gone
const ALARM := 4               ## an enemy this close to a camp is a threat to it
const OLD := 25                ## a battle saved before there was any of this opens with at least so much on each side

# ------------------------------------------------------------------ setting it up

static func fresh(ours := -1, theirs := -1) -> Dictionary:
	var o := {"on": true, "A": _side(), "B": _side(), "camps": {}, "purse": 0, "broke": "", "how": "", "shown": [100, 100]}
	if ours >= 0: o.camps.A = {"i": ours, "lost": false}
	if theirs >= 0: o.camps.B = {"i": theirs, "lost": false}
	return o

static func _side() -> Dictionary: return {"ledger": 0.0, "ft": 0, "fn": 0, "gen": 0, "thin": false}

static func join(b: Battle, ours: Cell, theirs: Cell) -> void:
	b.army = fresh(ours.i if ours else -1, theirs.i if theirs else -1)

## a save's numbers come back as fractions
static func tidy(o: Dictionary) -> Dictionary:
	if o.is_empty(): return {}
	var out := fresh()
	out.on = bool(o.get("on", true)); out.purse = int(o.get("purse", 0)); out.broke = str(o.get("broke", "")); out.how = str(o.get("how", ""))
	var sh: Array = o.get("shown", [100, 100])
	out.shown = [int(sh[0]), int(sh[1])]
	for s: String in ["A", "B"]:
		var x: Dictionary = o.get(s, {})
		out[s] = {"ledger": float(x.get("ledger", 0.0)), "ft": int(x.get("ft", 0)), "fn": int(x.get("fn", 0)), "gen": int(x.get("gen", 0)), "thin": bool(x.get("thin", false))}
	var cs: Dictionary = o.get("camps", {})
	for s: String in cs: out.camps[s] = {"i": int(cs[s].i), "lost": bool(cs[s].lost)}
	return out

## a story or single battle saved before R20 is given its two armies as they stand, and nobody breaks on opening it
static func adopt(b: Battle) -> void:
	if b.mode == "war" or b.scenario == null or b.over: return
	join(b, b.scenario.our_camp(), b.scenario.their_camp())
	for s: String in ["A", "B"]:
		b.army[s].ledger = minf(0.0, _raw(b, s) - OLD)
		b.army[s].thin = fighting(b, s) <= 1
	b.army.shown = bar(b)

static func on(b: Battle) -> bool: return bool(b.army.get("on", false))
## is this an army that can't be broken
static func stands(b: Battle, side: String) -> bool: return side == "B" and b.scenario != null and b.scenario.unbroken()
static func other(side: String) -> String: return "B" if side == "A" else "A"

# ------------------------------------------------------------------ how much it has left

## generals, the king and engines aren't counted, nor a wing that has only come to watch, nor men who marched off unhurt
static func counts(u: Unit) -> bool:
	return u.boss == "" and not u.hero and not u.king and u.cls != "siege" and u.ai != "watch" and not (u.gone and u.hp > 0)

## all the strength it has had on this field. Companies certain to come are part of his army, so losing the first of
## them can't break it before they're here
static func _whole(b: Battle, side: String, f := {}) -> float:
	if f.size(): return Fields.joined(f, side)
	var all := 0.0
	for u in b.units: if u.side == side and counts(u): all += u.maxhp
	if side == "B" and b.scenario: for x: Array in b.scenario.coming(): all += strength(x[0], x[1]) * Rivals.stiff(b)
	return all

static func _raw(b: Battle, side: String, f := {}) -> float:
	if f.size(): return Fields.raw(b, f, side)
	if stands(b, side): return 100.0
	var lost := 0.0
	for u in b.units:
		if u.side != side or not counts(u): continue
		if not u.alive() and not u.hid: lost += u.maxhp
		elif u.routed: lost += u.maxhp * ROUTED
	var all := _whole(b, side)
	var m := 100.0 - float(b.army[side].ledger)
	if all > 0.0: m -= LOSS * lost / all
	if b.spear.get("own", "") == other(side) and KingSpear.thrown(b): m -= SPEAR
	return m

## what a company of this kind counts for before it has taken the field
static func strength(t: String, lvl: int) -> float:
	var d := DB.unit(t)
	return float(d.hp) + (lvl - 1) * (4.0 + float(d.gr[0]) / 25.0)

static func morale(b: Battle, side: String, f := {}) -> float: return clampf(_raw(b, side, f), 0.0, 100.0) if on(b) or f.size() else 100.0

## what is written down about a side: its ledger, and when it was last struck from the side
static func _book(b: Battle, side: String, f: Dictionary) -> Dictionary: return f[side] if f.size() else b.army[side]
## what losing the whole of an army costs it
static func _loss(f: Dictionary) -> float: return Fields.LOSS if f.size() else LOSS
## does this company count for anything in the fight
static func _in(u: Unit, f: Dictionary) -> bool: return float(f[u.side].ids.get(u.id, 0.0)) > 0.0 if f.size() else counts(u)


## [ours, theirs] in whole numbers. It reads 0 only when that army is broken
static func bar(b: Battle, f := {}) -> Array: return [ceili(morale(b, "A", f)), ceili(morale(b, "B", f))]

static func fielded(b: Battle, side: String, f := {}) -> int:
	if f.size(): return Fields.came(f, side)
	var n := 0
	for u in b.units: if u.side == side and counts(u): n += 1
	return n

static func fighting(b: Battle, side: String, f := {}) -> int:
	if f.size(): return Fields.standing(b, f, side)
	var n := 0
	for u in b.units: if u.side == side and (u.alive() or u.hid) and not u.routed and counts(u): n += 1
	return n

static func general(b: Battle, side: String, f := {}) -> Unit:
	for u in b.units: if u.side == side and u.alive() and (u.boss != "" or u.hero) and (f.is_empty() or f[side].ids.has(u.id)): return u
	return null

static func broken(b: Battle, side: String, f := {}) -> bool:
	if f.size(): return fielded(b, side, f) > 0 and (_raw(b, side, f) <= 0.0 or _spent(b, side, f))
	if not on(b) or stands(b, side): return false
	var all := fielded(b, side)
	if all == 0: return side == "A" or general(b, side) == null
	if _raw(b, side) <= 0.0: return true
	# men he is still waiting for keep the last of them in the fight
	if side == "B" and b.scenario and b.scenario.coming().size(): return false
	return _spent(b, side)

## down to the last company it had, or the last but one for an army of any size
static func _spent(b: Battle, side: String, f := {}) -> bool: return fighting(b, side, f) <= (0 if _book(b, side, f).get("thin", false) or fielded(b, side, f) < THIN else 1)

## tell the screen when either number has changed
static func note(b: Battle, f := {}) -> void:
	if f.size(): Fields.note(b, f); return
	if not on(b): return
	var now := bar(b)
	if now == b.army.shown: return
	var was: Array = b.army.shown
	b.army.shown = now
	b.emit("army", {"A": now[0], "B": now[1], "was": was})

## the end of either side's turn: an army with next to nothing left doesn't stand about waiting for the last blow
static func falter(b: Battle, f := {}) -> void:
	if f.is_empty() and (not on(b) or Pursuit.on(b)): return
	for s: String in ["A", "B"]:
		var left := _raw(b, s, f)
		if left > 0.0 and left <= FAINT and fielded(b, s, f) > 0: hit(b, s, left + 0.5, "faint", 0, f)

## for the bar: what an army breaks at, and when that is about to happen to one of them
static func words_breaks(b: Battle) -> String:
	var out := "An army breaks at 0, when it has %d or less at the end of either side's turn, or when it's down to its last company." % FAINT
	var n := bar(b)
	for i in 2: if n[i] > 0 and n[i] <= FAINT: out += " %s breaks when this turn ends." % ["Ours", "Theirs"][i]
	return out

# ------------------------------------------------------------------ what is done to it

## something other than losses that costs an army morale (or gives it some, below nothing)
static func hit(b: Battle, side: String, n: float, why: String, id := 0, f := {}) -> void:
	if n == 0.0 or (f.is_empty() and (not on(b) or stands(b, side))): return
	var book := _book(b, side, f)
	book.ledger = float(book.ledger) + n
	var e := {"side": side, "n": n, "why": why, "id": id}
	if f.size(): e.field = f.id
	b.emit("ledger", e)
	note(b, f)

static func flank_most(f: Dictionary) -> int: return FLANK_WAR if f.size() else FLANK_MAX

## a blow from the side or from behind, seen by the whole line
static func flanked(b: Battle, d: Unit) -> void:
	var f := Fields.of(b, d)
	if f.is_empty() and (not on(b) or not b.army.has(d.side)): return
	var s := _book(b, d.side, f)
	if int(s.ft) != b.turn: s.ft = b.turn; s.fn = 0
	if int(s.fn) * FLANK >= flank_most(f): return
	s.fn = int(s.fn) + 1
	hit(b, d.side, FLANK, "flank", d.id, f)

## what this blow is likely to take off the other army's bar, by its forecast: {n: points to be expected, most: points if
## it destroys them, p: how likely it is to break that army, breaks: it all but certainly does, may: it might, ends: whatever else it does, they'll break when this turn is over}.
## What breaking his plan would add is counted only when we have named the plan
static func toll(b: Battle, a: Unit, d: Unit, f: Dictionary) -> Dictionary:
	var out := {"n": 0, "most": 0, "p": 0.0, "breaks": false, "may": false, "ends": false}
	if b.scenario and b.scenario.dies_well(d) or stands(b, d.side): return out      # it costs them nothing
	var fld := Fields.of(b, d)
	if fld.is_empty() and (not on(b) or not b.army.has(d.side) or Pursuit.on(b)): return out
	var s := _book(b, d.side, fld)
	var was := _raw(b, d.side, fld)
	var many := fielded(b, d.side, fld)
	var side := FLANK if f.a.flank and (int(s.ft) != b.turn or int(s.fn) * FLANK < flank_most(fld)) else 0
	var part := _loss(fld) * (float(fld[d.side].ids[d.id]) if fld.size() else float(d.maxhp)) / maxf(1.0, _whole(b, d.side, fld)) if _in(d, fld) else 0.0
	var runs: bool = not d.routed and not d.firm and not Once.fast(b, d) and d.boss == "" and not d.hero and not d.king and d.mor - b.dread(d, f.a.dmg, a, f.a.flank, f.a.press) <= 0.0
	# [what it costs, are they out of the fight] if the blow destroys them, and if it doesn't
	var dead := side + part * (1.0 - ROUTED if d.routed else 1.0) + Plan.would_cost(b, d, true, f.a.flank > 0)
	if d.boss != "" or (d.hero and fld.size()): dead += clampf(was - dead - LORD_FLOOR, 0.0, LORD)
	var hurt := side + (part * ROUTED if runs else 0.0) + Plan.would_cost(b, d, runs, f.a.flank > 0)
	var least := 0 if s.get("thin", false) or many < THIN else 1
	var last: bool = _in(d, fld) and not d.routed and fighting(b, d.side, fld) - 1 <= least and not (fld.is_empty() and d.side == "B" and b.scenario and b.scenario.coming().size())
	if b.scenario and not d.routed:
		var worse: int = b.scenario.break_price(a, d, bool(f.ranged), f.a.flank)
		dead += worse
		if runs: hurt += worse
	var p := 0.0
	if was - dead <= 0.0 or last: p += f.kill_p
	if was - hurt <= 0.0 or (last and runs): p += 1.0 - f.kill_p
	var top := clampf(was, 0.0, 100.0)
	out.n = roundi(minf(top, dead) * f.kill_p + minf(top, hurt) * (1.0 - f.kill_p))
	out.most = roundi(minf(top, dead))
	out.p = p; out.breaks = p >= 0.98; out.may = p > 0.02
	out.ends = not out.breaks and was - hurt <= FAINT
	return out

## the plain words for it, or "" when there's nothing to say
static func toll_words(t: Dictionary) -> String:
	if t.breaks: return "This breaks their army."
	if t.get("ends", false): return "Their army will break when this turn ends."
	if t.may: return "This may break their army (%d%%)." % roundi(t.p * 100)
	return "About %d off their army." % t.n if t.n > 0 else ""

## what the general's death would cost his army now
static func lord_price(b: Battle, side: String, f := {}) -> float: return clampf(_raw(b, side, f) - LORD_FLOOR, 0.0, LORD)

static func lord_fell(b: Battle, d: Unit) -> void:
	var f := Fields.of(b, d)
	if f.is_empty() and not on(b): return
	_book(b, d.side, f).gen = b.turn
	hit(b, d.side, lord_price(b, d.side, f), "king" if d.king else "general", d.id, f)

# ------------------------------------------------------------------ camps

## the hex of a side's camp while it is still its own, or null
static func camp(b: Battle, side: String) -> Cell:
	if not on(b) or not b.army.camps.has(side) or b.army.camps[side].lost: return null
	return b.map.cells[int(b.army.camps[side].i)]

static func takes(u: Unit) -> bool: return u.alive() and not u.routed and u.cls != "siege" and u.side != "N"

## a march ended here. A camp is taken once and stays taken
static func on_move(b: Battle, u: Unit) -> void:
	if not Rivals.obeys(b, u): return      # a marshal's men leave the tents to you
	if not on(b) or not takes(u) or not b.army.camps.has(other(u.side)): return
	var whose := other(u.side)
	var c := camp(b, whose)
	if c == null or b.hex_of(u) != c: return
	if Pursuit.on(b): Pursuit.reached_camp(b, u); return
	b.army.camps[whose].lost = true
	var got := 0
	if whose == "B" and b.mode == "story": got = PURSE; b.army.purse = int(b.army.purse) + got
	b.emit("camp", {"i": c.i, "side": whose, "by": u.id, "gold": got})
	b.log_chron("%s took %s camp%s." % [b.chron_name(u), "his" if whose == "B" else "our", " and %s drachmae with it" % War.dr(got) if got else ""], "gold" if whose == "B" else "bad")
	hit(b, whose, CAMP, "camp", u.id)

## a side's turn is over. A company that was driven into the other's camp, and has had a turn to go somewhere else and
## hasn't, has taken it. (KingSpear.foe_holds does the same for his men at the spear)
static func stood(b: Battle, side: String) -> void:
	if not on(b) or Pursuit.on(b): return
	var c := camp(b, other(side))
	for h: Cell in [c, KingSpear.cell(b) if side == "A" else null]:
		var u := b.unit_at(h)
		if u == null or u.side != side or u.unseen or u.duped or Bolting.out_of_hand(b, u) or Plan.caught(b, u): continue
		if h == c: on_move(b, u)
		elif KingSpear.fetches(u): KingSpear.on_move(b, u)

## is somebody close enough to a side's camp to have it next, with none of its own standing in it
static func alarm(b: Battle, side: String) -> bool:
	var c := camp(b, side)
	if c == null: return false
	for u in b.units: if u.side == other(side) and takes(u) and not u.unseen and HexMap.dist(b.hex_of(u), c) <= ALARM: return true
	return false

## does a company with no orders stay where it is because it is all that stands between them and the tents
static func holds(b: Battle, u: Unit) -> bool: return camp(b, u.side) == b.hex_of(u) and alarm(b, u.side)

# ------------------------------------------------------------------ both sides think about it

## what hexes are worth to this company for the camps' sake: cell index -> score
static func pulls(b: Battle, u: Unit) -> Dictionary:
	var out := {}
	if not on(b) or not takes(u) or u.boss != "" or u.hero or u.king: return out
	var theirs := camp(b, other(u.side))
	if theirs and b.unit_at(theirs) == null: out[theirs.i] = 28.0
	var mine := camp(b, u.side)
	if mine and alarm(b, u.side):
		for n in b.map.neighbors(mine): out[n.i] = float(out.get(n.i, 0.0)) + 5.0
		out[mine.i] = 22.0
	return out

## a blow is worth more when it takes the heart out of an army: a company that will run, or one struck from the side
static func worth(b: Battle, u: Unit, t: Unit, fc: Dictionary) -> float:
	var f := Fields.of(b, t)
	if f.is_empty() and not on(b) or not _in(t, f): return 0.0
	if t.routed: return -12.0
	var s := 0.0
	if fc.kill_p < 0.5 and t.mor - (fc.a.dmg * 0.45 + [0, 8, 16][fc.a.flank] * b.nerve() + fc.a.press * b.PRESS_HEART) * (0.65 if t.has_tr("steady") else 1.0) <= 0.0: s += 20.0 + b.scenario.break_price(u, t, fc.ranged, fc.a.flank) * 5.0
	elif fc.kill_p >= 0.5: s += b.scenario.break_price(u, t, fc.ranged, fc.a.flank) * 5.0
	var book := _book(b, t.side, f)
	if fc.a.flank and (int(book.ft) != b.turn or int(book.fn) * FLANK < flank_most(f)): s += 4.0
	var home := camp(b, u.side)
	if home and HexMap.dist(b.hex_of(t), home) <= 2: s += 10.0
	return s

## where a company with nobody to strike should go for the camps' sake: theirs, when it can be there this turn, or
## back to its own when that is in danger and it is one of the two nearest. Null when there's no call for it
static func errand(b: Battle, u: Unit, rg: Dictionary) -> Cell:
	if not on(b) or not takes(u) or u.boss != "" or u.hero or u.king: return null
	var theirs := camp(b, other(u.side))
	if theirs and rg.has(theirs.i) and b.unit_at(theirs) == null: return theirs
	var mine := camp(b, u.side)
	if mine == null or u.cls == "missile" or not alarm(b, u.side): return null
	var there := b.unit_at(mine)
	if there != null and there.side == u.side and there != u: return null
	var d := HexMap.dist(b.hex_of(u), mine)
	var nearer := 0
	for o in b.side_units(u.side):
		if o != u and o.wing == "" and takes(o) and o.boss == "" and not o.hero and not o.king and o.cls != "missile" and HexMap.dist(b.hex_of(o), mine) < d: nearer += 1
	return mine if nearer < 2 else null

# ------------------------------------------------------------------ the break

## the order in which an army goes: the company with the least heart among those in contact, then its neighbours, ring
## by ring, and last whoever is touching nobody. [[unit ids], ...]
static func rings(b: Battle, side: String, f := {}) -> Array:
	var left: Array[Unit] = []
	for u in b.side_units(side): if u.boss == "" and not u.hero and not u.king and (f.is_empty() or f[side].ids.has(u.id)): left.append(u)
	if left.is_empty(): return []
	var first: Unit = null
	for u in left:
		if first == null: first = u; continue
		var a := b.in_contact(u)
		var z := b.in_contact(first)
		if (a and not z) or (a == z and u.mor < first.mor): first = u
	var out := []
	var ring: Array[Unit] = [first]
	while ring.size():
		out.append(ring.map(func(u: Unit) -> int: return u.id))
		for u in ring: left.erase(u)
		var next: Array[Unit] = []
		for u in left:
			if ring.any(func(o: Unit) -> bool: return HexMap.dist(b.hex_of(o), b.hex_of(u)) == 1): next.append(u)
		ring = next
	if left.size(): out.append(left.map(func(u: Unit) -> int: return u.id))
	return out

## has either army broken? "" / "win" / "lose". When both have, the side that is acting has won, but not with one company
static func verdict(b: Battle) -> String:
	if not on(b): return ""
	var ours := broken(b, "A")
	var theirs := broken(b, "B")
	if theirs and (not ours or b.turn_side == "A" and not _spent(b, "A")): return "win"
	return "lose" if ours else ""

## they throw down their shields and run. Then the battle is over, or there is one more turn to use it
static func break_up(b: Battle, side: String) -> void:
	Plan.end(b)
	note(b)
	b.army.broke = side
	b.army.how = "spirit" if _raw(b, side) <= 0.0 else "last"
	b.boss_queue.clear()
	b.follow = {}
	if b.scenario:
		b.scenario.on_break(side)
		b.scenario.state.how = "boss" if int(b.army[side].gen) == b.turn else "broke"
		if side == "B" and b.scenario.gives_up(): b._finish(true, ""); return
	var g := general(b, side)
	Rivals.fell_with(b, g)
	b.emit("break", {"side": side, "general": g.id if g else 0, "rings": rings(b, side), "name": g.name if g else ""})
	b.log_chron("The enemy army broke and ran." if side == "B" else "Our army broke and ran.", "gold" if side == "B" else "bad")
	for u in b.side_units(side):
		if u.boss == "" and not u.hero and not u.king: u.routed = true; u.mor = 0
	scatter(b, side)
	if side == "A":
		b._finish(false, "The army broke and ran. %s couldn't hold them." % b.hero_name)
		return
	_general(b, g)
	if Pursuit.due(b): Pursuit.ask(b)
	else: b._finish(true, "")

const LIGHTER := 6             ## movement: how much farther men in good order get without their shields
const APART := 4               ## how far from one another they'd like to be

## a broken army runs every way there is. Those nearest the other side go first, each to the farthest ground it can reach
## that nobody else is making for. Worn companies don't get far, so the ones worth most are the ones hardest to catch
static func scatter(b: Battle, side: String) -> void:
	var foes := b._foes_of(side)
	var list: Array[Unit] = b.side_units(side).filter(func(u: Unit) -> bool: return u.routed)
	list.sort_custom(func(x: Unit, y: Unit) -> bool:
		var dx := b.nearest_dist(x, foes)
		var dy := b.nearest_dist(y, foes)
		return dx < dy or (dx == dy and x.id < y.id))
	var gone: Array[Unit] = []
	for u in list:
		if not u.alive(): continue
		var rg := b.move_range(u, u.mv + LIGHTER if Pursuit.quarters(u) > 1 else maxi(2, u.mv / 2))
		var best: Cell = null
		var bs := -1e9
		for i: int in rg:
			var h: Cell = rg[i].h
			var s: float = b.nearest_dist(h, foes) + minf(APART, b.nearest_dist(h, gone)) * 0.8 - rg[i].c * 0.01
			if s > bs: bs = s; best = h
		if best and best != b.hex_of(u): b.move_unit(u, best, rg)
		u.acted = true
		gone.append(u)

## what becomes of a general who outlived his army
static func _general(b: Battle, g: Unit) -> void:
	var fate := "dead" if g == null else str(b.scenario.fate()) if b.scenario else "taken"
	if g == null and b.scenario and b.scenario.state.get("general") == "taken": return      # he was theirs before his army broke
	if b.scenario: b.scenario.state.general = fate
	if g == null: return
	# he is theirs who were the last to strike him. If he got away, only theirs whose blow at him broke his army
	var by := b.unit_by_id(g.struck_by)
	if by and by.rec is Dictionary and not by.hero and (fate != "away" or (by.id in b.blow and g.id in b.blow)): by.took = g.name
	if fate == "fell": g.hp = 0
	b.remove_unit(g)
	b.emit("general", {"id": g.id, "name": g.name, "fate": fate})
	b.log_chron({"taken": "%s was taken alive.", "away": "%s got away.", "fell": "%s wouldn't leave the field and died there."}[fate] % g.name, "gold")

## the plain words for it until there's a bar
static func words(b: Battle) -> String:
	if not on(b): return ""
	var n := bar(b)
	return "Our army %d, theirs %d" % n

## what the hex card says of a camp
static func cell_note(b: Battle, c: Cell) -> String:
	if not on(b): return ""
	for s: String in b.army.camps:
		if int(b.army.camps[s].i) != c.i: continue
		if b.army.camps[s].lost: return "[color=#eabd45]Their camp. You've taken it.[/color]" if s == "B" else "[color=#ff9d86]Our camp. They've taken it.[/color]"
		if s == "B": return "[color=#ff9d86]Their camp.[/color] End a march here and their army loses %d morale.%s" % [CAMP, " There's %s drachmae in it." % War.dr(PURSE) if b.mode == "story" else ""]
		return "[color=#eabd45]Our camp.[/color] If one of theirs ends a march here our army loses %d morale." % CAMP
	return ""
