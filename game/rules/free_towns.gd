class_name FreeTowns
extends RefCounted
## The free towns watch who is taking them. From the second one a power takes, the two free towns nearest it shut their gates
## each time: they build a wall if they have none, and half as many men again turn out with the militia. So the first two
## towns are to be had for the walk, and the ones after that have to be stormed and besieged, starved, bought or talked round.
## A town that joins by treaty frightens nobody. It is the same for both sides.
## War.state.arms: {A: free towns taken, B: the same, told: has the player heard the rule}. A town that has armed keeps
## `armed`: the turn it did.

const AFTER := 2               ## towns a power takes before the others take fright
const NEAREST := 2             ## how many of them do, each time
const FAR := 8                 ## and none farther off than this
const MORE := 1.5

static func fresh() -> Dictionary: return {"A": 0, "B": 0, "told": false}

## War._capture: this side has just taken a free town
static func fell(w: War, side: String, t: Dictionary) -> void:
	var S: Dictionary = w.state.arms
	S[side] = War._i(S[side]) + 1
	t.erase("armed")
	if S[side] < AFTER: return
	var names := []
	for c: Cell in w._nearest_towns(w.cell(t), w.state.towns.size()):
		var o := w.town_at(c)
		if names.size() >= NEAREST or HexMap.dist(c, w.cell(t)) > FAR: break
		if o.side != "N" or o.has("armed") or not o.siege.is_empty(): continue
		_arm(w, o)
		names.append(o.name)
	if names.is_empty(): return
	var who: String = "You have" if side == "A" else War.FAC[w.fac_of(side)].n + " has"
	var line := "%s %s shut %s gates." % [" and ".join(names), "have" if names.size() > 1 else "has", "their" if names.size() > 1 else "its"]
	if not S.told:
		S.told = true
		line = "%s taken two free towns and the others have noticed. " % who + line + " From now on the two nearest any town that falls will build a wall and call out more men."
	w.battle.log_chron(line, "gold")

static func _arm(w: War, t: Dictionary) -> void:
	t.armed = w.battle.turn
	var b := w.bld(t)
	b.walls = maxi(1, War._i(b.get("walls", 0)))
	var u := w.battle.unit_at(w.cell(t))
	if u and u.side == "N":
		u.maxhp = Battle.jround(u.maxhp * MORE)
		u.N = Battle.jround(u.N * MORE)
		var was := u.hp
		u.hp = u.maxhp
		w.battle.emit("heal", {"id": u.id, "v": Battle.jround(u.hp - was), "hp": u.hp})
	w.battle.emit("cell_text", {"i": War._i(t.i), "text": "Gates shut"})
	w.emit_town(t)
