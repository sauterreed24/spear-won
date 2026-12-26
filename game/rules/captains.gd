class_name Captains
extends RefCounted
## Enemy captains who get away and come back (docs/r22-the-funeral-games.md, section 6). The names and the places they are
## called from are settled. What they do is still to be written: until then nobody has one.
## Unit.cap holds his id, Campaign.data.captains the ones we've met.

static func is_one(u: Unit) -> bool: return u != null and u.cap != ""

## Scenario.build, once the road has had its say: one company of his gets a captain
static func join(_sc: Scenario) -> void: pass

## a blow has taken `n` off a captain's company (Battle.apply_damage, before anybody runs)
static func hurt(_b: Battle, _d: Unit, _n: float, _src: Unit, _flank: int) -> void: pass

## his company has run or been destroyed by this blow (Battle.apply_damage and Battle.die)
static func broke(_b: Battle, _d: Unit, _src: Unit) -> void: pass

## what his tricks do to a blow by him or at him. It puts its own lines in `mods` and gives back what to multiply by
static func hits(_b: Battle, _a: Unit, _d: Unit, _ranged: bool, _counter: bool, _flank: int, _mods: Array) -> float: return 1.0

## what the forecast says of him when the blow may break his company, or "": does he get away, or is he taken
static func words(_b: Battle, _a: Unit, _d: Unit, _f: Dictionary, _from: Cell) -> String: return ""

## the battle is over and the campaign moves on, won or got away from. Returns what the summary has to say
static func settle(_camp: Campaign, _b: Battle) -> Array: return []

## has he nowhere to run: every hex beside his company blocked, held, or touching a company of the other side. In the forecast
## `who` hasn't struck yet, and is counted as standing at `at`. Story and War both go by this
static func shut_in(b: Battle, u: Unit, who: Unit = null, at: Cell = null) -> bool:
	var side := "A" if u.side == "B" else "B"
	var stands := func(c: Cell) -> Unit:
		if who and at: if c == at: return who
		var o := b.unit_at(c)
		return null if o != null and at != null and o == who else o
	for c in b.map.neighbors(b.hex_of(u)):
		if c.edge or c.cost() >= 99 or stands.call(c) != null: continue
		if not b.map.neighbors(c).any(func(n: Cell) -> bool:
			var o: Unit = stands.call(n)
			return o != null and o.side == side and o.alive() and not o.routed): return false
	return true
