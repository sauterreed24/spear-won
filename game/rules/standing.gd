class_name Standing
## STUB, written against the agreed contract so that the battle screen can be built and tested before the rules come in.
## The rules' own rules/standing.gd takes its place when the two are joined.
## What a company of ours does in War when it is left without an order: "with" (Stay with the army), "hold" (Hold here) or
## "advance" (Go at them).

const ALL := ["with", "hold", "advance"]

static func of(u: Unit) -> String: return u.order if u.order in ["hold", "advance"] else "with"

static func give(b: Battle, u: Unit, order: String) -> void:
	if u == null or u.side != "A" or not order in ALL or of(u) == order: return
	u.order = order
	b.log_chron("%s: %s." % [u.name, {"with": "stay with the army", "hold": "hold here", "advance": "go at them"}[order]])

## what it would do if the turn ended now: {go: Cell, strike: the id of the company it would strike, or -1}
static func will_do(b: Battle, u: Unit) -> Dictionary:
	var out := {"go": b.hex_of(u), "strike": -1}
	if u.acted or u.routed: return out
	var light := u.cls in ["missile", "skirm"]
	var r: Variant = b.ai_pick(u, "hold" if of(u) == "hold" else "skirmish" if light else "follow" if of(u) == "with" else "advance")
	if r != null and r.best != null:
		out.go = r.best.h
		if r.best.has("t"): out.strike = (r.best.t as Unit).id
	return out
