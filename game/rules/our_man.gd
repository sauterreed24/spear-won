class_name OurMan
extends RefCounted
## Your general in their hands. An army of yours has broken with him in it, and he was ridden down (WarPursuit._taken). They keep him with the
## baggage, so an army of theirs broken in the field gives him back, and so does their capital. Or you pay for him. He's with you a turn later.
## It's you alone who can get him back this way: theirs is the prize for riding theirs down, and a war without yours is no war to play.
##
## Nothing of its own is kept: he's a captive while War.state.generalDown.A is under nothing and he didn't give himself (Once.given)
## Event "captive": {what: "won" / "paid"}

const PRICE := 250             ## tens of drachmae
const SEEN := 4                ## and what it does for them to see you pay

static func held(w: War) -> bool: return War._i(w.state.generalDown.A) < 0 and not Once.given(w, "A")
static func can_pay(w: War) -> bool: return held(w) and not w.battle.over and w.battle.phase == "player" and w.gold("A") >= PRICE

static func pay(w: War) -> bool:
	if not can_pay(w): return false
	w.state.gold.A = w.gold("A") - PRICE
	Will.add(w, "B", SEEN, "ransom")
	w.battle.emit("treasury", {})
	_back(w, "paid")
	return true

## an army of theirs has broken, or their capital has gone
static func freed(w: War) -> void: if held(w): _back(w, "won")

static func _back(w: War, how: String) -> void:
	w.state.generalDown.A = 1
	var b := w.battle
	b.log_chron(("%s drachmae for %s, and he's on his way." % [War.dr(PRICE), b.hero_name]) if how == "paid" else "%s was with their baggage when they ran. He's on his way." % b.hero_name, "gold")
	b.emit("captive", {"what": how})

## a company more and this army of yours has had enough: {f: the field, him: your general is in it}. {} when nobody's as near as that
static func edge(b: Battle) -> Dictionary:
	if b.mode != "war" or b.over: return {}
	var out := {}
	for f: Dictionary in Fields.open(b):
		var L := Fields.men(b, f, "A").filter(func(u: Unit) -> bool: return u.alive() and not u.routed and float(f.A.ids[u.id]) > 0.0)
		if L.is_empty() or Fields.standing(b, f, "B") == 0 or Once.stands(b, f, "A"): continue
		# whoever would go first
		L.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp or (x.hp == y.hp and x.id < y.id))
		var one := float(f.A.ids[L[0].id])
		if Fields.raw(b, f, "A") - Fields.LOSS * one / Fields.joined(f, "A") > 0.0 and L.size() - 1 > (1 if Fields.came(f, "A") >= Army.THIN else 0): continue
		var h := b.hero_of("A")
		var him: bool = h != null and f.A.ids.has(h.id)
		if out.is_empty() or him: out = {"f": f, "him": him}
	return out
