class_name WarTale
extends RefCounted
## What the last page of a War has to tell: his schemes and how each of them ended, and the blow that decided it. It is
## noted as it happens, because the chronicle forgets the beginning of a long war.
## War.state.tale: {schemes: [{t: turn, k: kind, how: "met" / "held" / "robbed" / "off"}], worst: {A, B: {t, n: will lost,
## why, at: where or who}}, fell: the best company you lost {t, n, lvl, kills, cap: its captain, at: the nearest town}}

const MOST := 4                ## schemes told on the page. The first of them are left out when there are more

static func _of(w: War) -> Dictionary:
	if not w.state.has("tale"): w.state.tale = {"schemes": [], "worst": {}}
	return w.state.tale

## Scheme says how one of his ended
static func scheme(w: War, kind: String, how: String) -> void:
	_of(w).schemes.append({"t": w.battle.turn, "k": kind, "how": how})

## Will says somebody has lost heart. Only the worst single blow to each side is kept
static func blow(w: War, side: String, n: int, why: String) -> void:
	if not why in ["capital", "broken", "general", "ruined", "named", "off", "lost", "throw_lost", "throw_theirs"]: return
	var worst: Dictionary = _of(w).worst
	if worst.has(side) and War._i(worst[side].n) > n: return
	worst[side] = {"t": w.battle.turn, "n": n, "why": why, "at": LastThrow.of(w, side if why == "throw_lost" else "B" if side == "A" else "A").name if why.begins_with("throw") else _where(w, why)}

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
		"throw_lost": return "The war turned when %s sent everybody for %s and lost." % ["he" if his else "you", x.at]
		"throw_theirs": return "The war turned when %s sent everybody for %s and got what %s came for." % ["you" if his else "he", x.at, "you" if his else "he"]
	return "The war turned when %s fell." % x.at if x.at != "" else "The war turned when a town fell."

# ------------------------------------------------------------------ the last page

const CAPTAINS := {"car": ["Himilco", "Adherbal", "Bodashtart", "Maharbal", "Carthalo", "Eshmunazar", "Abdmelqart"], "rom": ["Q. Caedicius", "L. Volumnius", "T. Sicinius", "M. Laetorius", "C. Oppius", "Sp. Furius"]}

## how a last throw came out, the later of the two if both sides made one. {} when nobody did, or the war ended first
static func _throw(w: War) -> Dictionary:
	var out := {}
	for side: String in ["A", "B"]:
		var t := LastThrow.of(w, side)
		if not t.stage in ["won", "lost", "late"] or (out.size() and War._i(t.turn) < int(out.t)): continue
		var it := "him" if t.k == "general" else "it"
		out = {"t": War._i(t.turn), "x": "%s sent everybody for %s and %s." % ["You" if side == "A" else War.FAC[w.state.foe].n, t.name,
			{"won": "got " + it, "lost": "they were beaten", "late": "never got to " + it}[t.stage]]}
	return out

## War.on_death says a company is gone. The best of yours is remembered, with the man who led it
static func fell(w: War, d: Unit) -> void:
	if d.side != "A" or d.hero or d.t == "militia": return
	var was: Dictionary = _of(w).get("fell", {})
	if was.size() and [War._i(was.kills), War._i(was.lvl)] > [d.kills, d.lvl]: return
	var names: Array = CAPTAINS.get(d.fac, Company.FOLK[Company.FOLK_OF.get(d.t, "mac" if d.fac == "mac" else "sic")][0])
	_of(w).fell = {"t": w.battle.turn, "n": d.name, "lvl": d.lvl, "kills": d.kills, "cap": names[d.id % names.size()], "at": _near(w, d)}

static func _near(w: War, d: Unit) -> String:
	var best := ""
	var far := 6
	for t: Dictionary in w.state.towns:
		var n := HexMap.dist(d, w.cell(t))
		if n < far: far = n; best = t.name
	return best

static func _num(n: int) -> String: return Company._num(n) if n <= 10 else "eleven" if n == 11 else "twelve" if n == 12 else str(n)

## how the war was settled, in a sentence
static func how(w: War) -> String:
	var won: bool = w.state.peace.by == "A"
	var foe: String = War.FAC[w.state.foe].n
	var him: String = w.leader("B")
	var end: Dictionary = w.state.end
	match str(w.state.why):
		"peace": return "%s asked for peace with %s of %s towns left, and you gave it." % [him, _num(War._i(end.get("B", 0))), _num(War._i(end.get("of", w.state.towns.size())))]
		"asked": return "You asked for peace and %s set the terms." % him
		"army":
			if won: return "You destroyed the last company %s had, and it couldn't pay for another." % foe
			return "Your last company is gone and there was no money to raise another."
	var last := ""
	for x: Array in w.state.will_log: if x[1] == ("B" if won else "A") and int(x[3]) < 0: last = str(x[2])
	var held := _num(War._i(end.get("A" if won else "B", 0)))
	var of := _num(War._i(end.get("of", w.state.towns.size())))
	if not last in ["capital", "nowhere"] and War._i(end.get("B" if won else "A", 1)) == 0: last = "nowhere"
	var why: String = {"capital": "when its capital fell" if won else "when your capital fell", "broken": "when its army broke" if won else "when your army broke", "lost": "when another town fell",
		"quarters": "with %s of the %s towns in %s hands" % [held, of, "your" if won else "his"], "dead": "with its companies going down one by one" if won else "with your companies going down one by one",
		"general": "when its general was carried off" if won else "when you were carried off the field", "ruined": "when his last scheme came to nothing", "named": "when you saw through his last scheme",
		"off": "when his scheme came off", "weary": "because everyone was tired of it", "nowhere": "with no town left"}.get(last, "")
	return ("%s gave up %s." % [foe, why] if won else "Your side gave up %s." % why) if why != "" else ("%s has had enough." % foe if won else "Your men have had enough.")

## the towns you marched into or won over, in the order they came: [[turn, name]]
static func taken(w: War) -> Array:
	var out := []
	var had := {}
	for s: String in w.state.log:
		var body := s.get_slice(": ", 1)
		var mine: String = War.FAC[w.state.pfac].n
		for mark: String in [" taken by " + mine, " joined " + mine]:
			if not mark in body: continue
			var n := body.get_slice(mark, 0)
			if had.has(n): continue
			had[n] = true
			out.append([int(s.trim_prefix("Turn ").get_slice(":", 0)), n])
	return out

## the company of yours that destroyed most, still in the field or not
static func best(w: War) -> Dictionary:
	var out := {}
	for u in w.battle.side_units("A"):
		if not u.hero and u.kills > 0 and (out.is_empty() or [u.kills, u.lvl] > [out.kills, out.lvl]): out = {"n": u.name, "kills": u.kills, "lvl": u.lvl, "alive": true}
	var f: Dictionary = _of(w).get("fell", {})
	if f.size() and War._i(f.kills) > War._i(out.get("kills", 0)): out = {"n": f.n, "kills": War._i(f.kills), "lvl": War._i(f.lvl), "alive": false}
	return out

## the war on one page: [{h: a word or two in front, x: the words, k: "turn" for the turning point}]
static func page(w: War) -> Array:
	var out := []
	var all := lines(w)
	var turned: Array = all.filter(func(l: Dictionary) -> bool: return l.get("turn", false))
	var plots: Array = all.filter(func(l: Dictionary) -> bool: return not l.get("turn", false))
	var lost: String = "B" if w.state.peace.by == "A" else "A"
	var x: Dictionary = _of(w).worst.get(lost, {})
	# the worst of it was one of his schemes, or your seeing through one
	if turned.is_empty() and x.size():
		var on: Array = plots.filter(func(l: Dictionary) -> bool: return War._i(l.t) == War._i(x.t))
		if x.why == "named": turned = [{"t": War._i(x.t), "x": "The war turned when you said what he was planning, and you were right."}]
		elif on.size():
			turned = [{"t": War._i(x.t), "x": on[0].x + " The war turned there."}]
			plots.erase(on[0])
	# a last throw is told before any scheme, if it isn't what turned the war
	var throw := _throw(w)
	if throw.size() and not str(x.get("why", "")).begins_with("throw"): plots.append(throw)
	if turned.size(): out.append({"h": "Turn %d" % turned[0].t, "x": turned[0].x, "k": "turn"})
	if plots.size(): out.append({"h": "Turn %d" % plots.back().t, "x": plots.back().x, "k": ""})
	if turned.size() and plots.size() and War._i(turned[0].t) > War._i(plots.back().t): out.reverse()
	var got := taken(w)
	if got.size() == 1: out.append({"h": "Towns", "x": "You took %s on turn %d." % [got[0][1], got[0][0]], "k": ""})
	elif got.size(): out.append({"h": "Towns", "x": "You took %s, %s first on turn %d and %s last on turn %d." % [_num(got.size()), got[0][1], got[0][0], got[-1][1], got[-1][0]], "k": ""})
	if Battles.told(w) != "": out.append({"h": "Battles", "x": Battles.told(w), "k": ""})
	if Fall.told(w) != "": out.append({"h": "Cities", "x": Fall.told(w), "k": ""})
	if Counsel.told(w) != "": out.append({"h": "Plan", "x": Counsel.told(w), "k": ""})
	var b := best(w)
	if b.size(): out.append({"h": "Best", "x": "The %s, level %d. They destroyed %s of his companies%s." % [b.n, b.lvl, _num(b.kills), "" if b.alive else " before they were lost themselves"], "k": ""})
	var f: Dictionary = _of(w).get("fell", {})
	if Once.given(w, "A"): out.append({"h": "Lost", "x": "%s, who gave himself to the dead on turn %d and took their line with him." % [w.battle.hero_name, War._i(Once.of(w, "A").until) - Once.GIVEN_FOR], "k": ""})
	elif War._i(w.state.generalDown.A) < 0 and Peace.due(w, "oath") != "B": out.append({"h": "Lost", "x": "%s was taken alive and is still their prisoner." % w.battle.hero_name, "k": ""})
	elif f.size(): out.append({"h": "Lost", "x": "%s, captain of the %s, killed with his men%s on turn %d." % [f.cap, f.n, " near " + f.at if f.at != "" else "", War._i(f.t)], "k": ""})
	if WarCaptains.told(w) != "" and out.size() < 6: out.append({"h": "Captain", "x": WarCaptains.told(w), "k": ""})
	if Peace.words(w).size(): out.append({"h": "Terms", "x": " ".join(Peace.words(w)), "k": ""})
	return out
