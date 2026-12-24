class_name Fields
extends RefCounted
## The armies of a War that have met: each fight between three companies a side or more is a field of its own, and an army
## breaks in it as it does in a story battle, without ending the war.
## War.state.fields: [{id, opened, last: the turn of the last blow, A: SIDE, B: SIDE, broke: "" / "A" / "B", at: where the
## baggage stands}], SIDE: {ids: {unit id: strength on joining}, ledger, ft, fn, gen}
## War.state.broken: {unit id: the turn it rallies}
##
## Only the ground of it is laid: no field opens yet.

## a blow is about to land between these two. Called from Battle._attack, before anybody is hurt
static func opened(_b: Battle, _a: Unit, _d: Unit) -> void: pass
## the field a company is in, {} when in none
static func of(_b: Battle, _u: Unit) -> Dictionary: return {}
static func morale(_b: Battle, _f: Dictionary, _side: String) -> float: return 100.0
## [ours, theirs]
static func bar(_b: Battle, _f: Dictionary) -> Array: return [100.0, 100.0]
## who joins, which two become one, who breaks. Called from Battle.check_end, after every order
static func settle(_b: Battle) -> void: pass
## a side's turn begins: the quiet ones close, the broken rally
static func turn(_b: Battle, _side: String) -> void: pass
## companies that stand within `gap` hexes of the next, as arrays of Unit
static func groups(_b: Battle, _side: String, _gap := 2) -> Array: return []

## everybody who belongs to a field that is still open, the dead with them: {unit id: true}. The save leaves out the rest
## of the dead
static func members(b: Battle) -> Dictionary:
	var out := {}
	if b.scenario == null: return out
	for f: Dictionary in b.scenario.state.get("fields", []):
		for side: String in ["A", "B"]:
			for id: Variant in f[side].ids: out[int(id)] = true
	return out
