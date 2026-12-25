class_name Breath
extends RefCounted
## A company nobody is near gets its breath. If none of theirs is within NEAR hexes when its turn begins, stragglers come
## back to the ranks: BACK of its full strength, until it has MOST of it, and some heart. It works for both sides, in
## every story and single battle, and in War for the companies of a fight between armies (Fields). So a mauled company is worth pulling out of the line, and worth going after when it's his.
## Companies with nobody's orders to go by (his, and our allies) pull out by themselves once they're worn

const NEAR := 2
const BACK := 0.12
const MOST := 0.7
const HEART := 10
const WORN := 0.45   ## with less than this they look for a way out of it
const SURE := 0.5              ## unless they've a good chance to finish somebody first
const LEAVE := 3               ## and not when so few are left standing

static func on(b: Battle, u: Unit) -> bool: return Army.on(b) or Fields.fights(b, u)

## would this company get its breath if its turn began now
static func due(b: Battle, u: Unit) -> bool:
	return on(b, u) and BACK > 0.0 and Army.counts(u) and u.alive() and not u.routed and u.hp < u.maxhp * MOST and u.cls != "siege" and not u.unseen and (b.scenario == null or b.scenario.rests(u)) \
		and b.nearest_dist(u, _foes(b, u.side)) > NEAR

static func _foes(b: Battle, side: String) -> Array: return b._foes_of(side).filter(func(o: Unit) -> bool: return not o.routed and o.ai != "watch")

## strength it would get back
static func gain(u: Unit) -> int: return mini(Battle.jround(u.maxhp * BACK), ceili(u.maxhp * MOST - u.hp))

## called for each company as its side's turn begins
static func take(b: Battle, u: Unit) -> void:
	if not due(b, u): return
	var n := gain(u)
	u.hp += n
	u.lift(HEART)
	b.emit("heal", {"id": u.id, "v": n, "hp": u.hp, "why": "Got their breath"})

static func worn(b: Battle, u: Unit) -> bool:
	return on(b, u) and Army.counts(u) and not u.hero and not u.king and u.hp <= u.maxhp * WORN and not u.unseen and (b.scenario == null or b.scenario.rests(u)) \
		and Army.fighting(b, u.side, Fields.of(b, u)) > LEAVE and not Plan.strikes(b, u) and b.nearest_dist(u, _foes(b, u.side)) <= NEAR + 2

## the best hex to get its breath on this turn, or null when there's nowhere it wouldn't be followed to at once
static func way_out(b: Battle, u: Unit, rg: Dictionary) -> Cell:
	var foes := _foes(b, u.side)
	var best: Cell = null
	var bs := -1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		var d := b.nearest_dist(h, foes)
		if d <= 1 or (b.unit_at(h) and b.unit_at(h) != u): continue
		var s := mini(d, NEAR + 2) * 4.0 - b.threat_at(u, h) * 3.0 + b.terr_def(h, u) * 10.0 + (6.0 if h.heal() else 0.0) - b.peril(u, h)
		for n in b.map.neighbors(h):
			var o := b.unit_at(n)
			if o and o != u and o.side == u.side and not o.routed and o.hp > o.maxhp * WORN: s += 1.5
		if s > bs: bs = s; best = h
	return best

## a worn company goes back to get its breath. True when it did
static func pull_out(b: Battle, u: Unit, P: Dictionary) -> bool:
	if not worn(b, u): return false
	if P.best and P.best.has("t") and b.forecast(u, P.best.t, P.best.h).kill_p > SURE: return false
	var to := way_out(b, u, P.rg)
	if to == null or to == P.my_hex: return false
	b.move_unit(u, to, P.rg)
	if not u.alive(): return true
	Plan.turn_to_us(b, u, P.foes)
	b.text(u, "Falls back", "warn")
	b.log_chron("%s fell back, badly hurt." % b.chron_name(u), "foe" if u.side == "B" else "")
	return true
