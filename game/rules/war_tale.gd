class_name WarTale
extends RefCounted
## What the last page of a War has to tell: his schemes and how each of them ended, and the blow that decided it. It is
## noted as it happens, because the chronicle forgets the beginning of a long war.
## War.state.tale: {schemes: [{t: turn, k: kind, how: "met" / "held" / "robbed" / "off"}], worst: {A, B: {t, n: will lost,
## why, at: where or who}}}

const MOST := 4                ## schemes told on the page. The first of them are left out when there are more

static func _of(w: War) -> Dictionary:
	if not w.state.has("tale"): w.state.tale = {"schemes": [], "worst": {}}
	return w.state.tale

## Scheme says how one of his ended
static func scheme(w: War, kind: String, how: String) -> void:
	_of(w).schemes.append({"t": w.battle.turn, "k": kind, "how": how})

## Will says somebody has lost heart. Only the worst single blow to each side is kept
static func blow(w: War, side: String, n: int, why: String) -> void:
	if not why in ["capital", "broken", "general", "ruined", "named", "off", "lost"]: return
	var worst: Dictionary = _of(w).worst
	if worst.has(side) and War._i(worst[side].n) > n: return
	worst[side] = {"t": w.battle.turn, "n": n, "why": why, "at": _where(w, why)}

## the chronicle has only just said where it was
static func _where(w: War, why: String) -> String:
	var mark: String = {"capital": " fell to ", "lost": " fell to ", "broken": "army broke and ran near "}.get(why, "")
	if mark == "": return ""
	for i in range(w.battle.chron.size() - 1, maxi(-1, w.battle.chron.size() - 13), -1):
		var t: String = w.battle.chron[i].txt
		if not mark in t: continue
		return t.get_slice(mark, 1).trim_suffix(".") if why == "broken" else t.get_slice(mark, 0)
	return ""

## the war in a few lines, in the order they happened: [{t: turn, x: the words, good: was it good for you}]
static func lines(w: War) -> Array:
	var out := []
	var T := _of(w)
	var him: String = War.FAC[w.state.foe].n
	for s: Dictionary in T.schemes.slice(maxi(0, T.schemes.size() - MOST)):
		var did: bool = s.how == "off"
		out.append({"t": War._i(s.t), "good": not did, "x": "%s meant to %s%s. %s." % [him, Scheme._means(s.k), ", and did" if did else "", (Scheme.OFF if did else Scheme.HOW)[s.k if did else s.how]]})
	var lost: String = "B" if w.state.peace.by == "A" else "A"
	var x: Dictionary = T.worst.get(lost, {})
	if x.size() and not x.why in ["ruined", "named", "off"]:
		out.append({"t": War._i(x.t), "good": lost == "B", "turn": true, "x": _turning(w, lost, x)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	return out

static func _turning(w: War, lost: String, x: Dictionary) -> String:
	var his := lost == "B"
	var him: String = War.FAC[w.state.foe].n
	match str(x.why):
		"capital": return "The war turned at %s. %s lost %s capital there." % [x.at, him if his else "You", "its" if his else "your"] if x.at != "" else "The war turned when %s capital fell." % ("his" if his else "your")
		"broken": return "The war turned%s, when %s army broke and ran." % [" near " + x.at if x.at != "" else "", "his" if his else "your"]
		"general": return "The war turned when %s was taken off the field." % (DB.boss(War.FAC[w.state.foe].boss).n if his else w.battle.hero_name)
	return "The war turned when %s fell." % x.at if x.at != "" else "The war turned when a town fell."
