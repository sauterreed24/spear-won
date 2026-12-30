class_name Reign
extends RefCounted
## Keeping the island you won. When a war is won you can hold Sicily, and the next war is fought on the same one: the towns that are yours, the walls
## on them, the ones you burned and the ones you gave back, and a trophy on every field where an army broke. You keep KEEP companies. The next of the
## other powers comes for it, turns up in the town where its people have always been, and has heard about you. Three wars and the island is yours.
##
## War.state.reign: {} for a war that is only itself, else {n: which war this is, from 1, beaten: [powers], wars: [_note() of each one that is over],
## trophies: [{i: cell, n: the battle, won, war}], kept: [names of the companies you kept], did: [keys of WORKS]}

const WARS := 3
const KEEP := 5
const TIME_FOR := 2            ## how many of the winter's works there's time for
const CLEAR := 10              ## a court nearer to his seat than this packs up and goes to the town of yours farthest from him
const SETTLED := 3             ## companies you didn't keep whose men took land, and stand on the wall of the town they live in
const OPENS := [0, 0, 2, 4]    ## towns near his own that go over to him before he has struck a blow, by which war it is
const HARDER := [0.0, 0.0, 0.15, 0.3]   ## and how much harder than the war it began with. He has heard how you fight
const LVL := [2, 2, 3, 4]       ## the level of the companies he brings. Nobody sends boys to take an island off somebody who has it
const BRINGS := [0, 0, 2, 3]   ## companies he has past what he'd bring to a war for an island nobody holds
const TIRED := [100, 100, 85, 75]   ## the will your side starts with. Nobody who has held an island for years is as keen as the man who wants it
const REST := 15
const SMOKE := 5               ## turns of the next war that a town burned in this one stays black
const SENT := 0.9              ## of what your towns pay as the war begins, sent to him from home every turn
const MORE := 3                ## towns of yours past START_TOWNS for each company more he brings
const START_TOWNS := 3
const MOST_MORE := 4
const WALLED := 3
const FRIENDS := 2
const CHEST := 150
## the powers from the one a holder of Sicily fears least to the one he fears most
const DREAD := ["syr", "car", "rom", "mac"]
const SEAT := {"syr": "Syracuse", "car": "Lilybaeum", "rom": "Messana"}

const WORKS := {
	"walls": {"n": "Build walls", "d": "The three towns nearest to where he'll come get a level of wall each."},
	"train": {"n": "Drill the five", "d": "Each company you keep goes up a level."},
	"ships": {"n": "Keep ships at sea", "d": "Two of his companies never get across."},
	"friends": {"n": "Settle a quarrel", "d": "Two free towns stop fighting over a field, and both of them are your friends."},
	"rebuild": {"n": "Rebuild what was burned", "d": "Every town that was sacked has its roofs on again, and people say so."},
	"home": {"n": "Send them home for the harvest", "d": "They've been at this for years. They come back rested, and you start with 15 more will."},
	"chest": {"n": "Collect what you're owed", "d": "1,500 drachmae more to begin with."}}

static func of(w: War) -> Dictionary: return w.state.reign
static func on(w: War) -> bool: return of(w).size() > 0
static func level(w: War) -> float: return float(of(w).get("level", w.battle.diff))
static func number(w: War) -> int: return War._i(of(w).get("n", 1))

# ------------------------------------------------------------------ after a war

## the war is won and signed, and there's somebody left to come
static func can_hold(w: War) -> bool: return w.state.why != "" and w.state.peace.by == "A" and number(w) < WARS and next_foe(w) != ""
## the third is won
static func complete(w: War) -> bool: return on(w) and w.state.why != "" and w.state.peace.by == "A" and number(w) >= WARS

static func beaten(w: War) -> Array: return of(w).get("beaten", []) + [w.state.foe]
static func next_foe(w: War) -> String:
	var L := DREAD.filter(func(k: String) -> bool: return k != w.state.pfac and not k in beaten(w))
	return L[0] if L.size() else ""

## the companies that can be kept, the best first
static func companies(w: War) -> Array:
	var L := w.battle.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.t != "militia")
	L.sort_custom(func(x: Unit, y: Unit) -> bool: return [x.kills * 3 + x.lvl, x.lvl, -x.id] > [y.kills * 3 + y.lvl, y.lvl, -y.id])
	return L

## a company takes the name of a field it helped to win and carries it from then on. There's one name for each battle won, the best of those you keep
## come first, and whoever has a name already keeps the one they've got: {id: the new name}
static func honours(w: War, kept: Array) -> Dictionary:
	var out := {}
	var had: Array = w.battle.units.map(func(u: Unit) -> String: return u.name)
	var men := kept.filter(func(u: Unit) -> bool: return u.kills > 0 and u.name == str(DB.unit(u.t).n))
	men.sort_custom(func(a: Unit, b: Unit) -> bool: return [a.kills, a.lvl, -a.id] > [b.kills, b.lvl, -b.id])
	for x: Dictionary in Battles.all(w):
		if x.won != "A" or men.is_empty(): continue
		var at := field_of(w, str(x.n))
		if at == "" or had.any(func(n: String) -> bool: return n.begins_with(at + " ")): continue
		var u: Unit = men.pop_front()
		out[u.id] = "%s %s" % [at, u.name]
		had.append(out[u.id])
	return out
## "The Second Battle under the Walls of Henna" is Henna
static func field_of(w: War, n: String) -> String:
	for t: Dictionary in w.state.towns: if n.contains(t.name): return t.name if str(t.name).length() < 13 else str(t.name).get_slice(" ", 0)
	return n.get_slice(" on the ", 1) if n.contains(" on the ") else ""

## where the next one will turn up. Macedon can come ashore anywhere
static func seat(w: War, foe: String) -> Dictionary:
	if foe == "mac": return {}
	for t: Dictionary in w.state.towns: if t.name == SEAT[foe]: return t
	var far := {}
	for t: Dictionary in w.state.towns:
		if not w.is_coast(w.cell(t)) or t.cap and t.side == "A": continue
		if far.is_empty() or HexMap.dist(w.cell(t), w.cap_cell("A")) > HexMap.dist(w.cell(far), w.cap_cell("A")): far = t
	return far

## what the man you've just beaten signed, which holds for whoever comes next: the money, somebody of his who hears things, and nobody of his
## in the next one's army
static func won_terms(w: War) -> Dictionary:
	var T: Dictionary = w.state.peace.terms if w.state.peace.by == "A" else {}
	return {"tribute": T.get("tribute", false), "hostages": T.get("hostages", false), "oath": T.get("oath", false)}

## "" or why there's no point in it this winter
static func cant(w: War, k: String) -> String:
	match k:
		"friends": if _quarrel(w).is_empty(): return "There's no free town that isn't a friend already"
		"rebuild": if not w.state.towns.any(func(t: Dictionary) -> bool: return Fall.burnt(w, t)): return "Nothing on the island is burned"
	return ""
## two free towns that could be your friends. Of the war that is coming, once he has taken what is his
static func _quarrel(w: War) -> Array: return w.state.towns.filter(func(t: Dictionary) -> bool: return t.side == "N" and not Fall.friend(t, "A")).slice(0, FRIENDS)

## what is remembered of a war that is over
static func _note(w: War) -> Dictionary:
	var b := w.battle
	var best := WarTale.best(w)
	return {"foe": w.state.foe, "him": w.leader("B"), "turns": b.turn, "why": w.state.why, "won": w.state.peace.by == "A", "slain": b.slain, "lost": b.lost, "best": best.get("n", ""), "best_kills": War._i(best.get("kills", 0)),
		"battles": Battles.all(w).filter(func(x: Dictionary) -> bool: return x.won in ["A", "B"]).map(func(x: Dictionary) -> Dictionary: return {"n": x.n, "won": x.won, "A": x.A, "B": x.B}),
		"sacked": _did(w, "A", "sack"), "freed": _did(w, "A", "free"), "he_burned": _did(w, "B", "sack"), "once": Once.of(w, "A").get("stage", "") if w.state.once.has("A") else "",
		"shore": w.state.shore.get("key", "") if w.state.shore.get("side", "") == "A" else "", "plan": Counsel.told(w), "took_him": War._i(w.state.generalDown.B) < 0, "held": War._i(w.state.end.get("A", w.held("A"))), "of": w.state.towns.size()}
static func _did(w: War, side: String, what: String) -> Array:
	var D: Dictionary = Fall.of(w).get("did", {}).get(side, {})
	return D.keys().filter(func(n: String) -> bool: return D[n].w == what)

# ------------------------------------------------------------------ the next war

## two years later. `keep` are the ids of the companies you keep, `works` the winter's
static func next(w: War, keep: Array, works: Array, seed_value := 0) -> Battle:
	var foe := next_foe(w)
	var old := w.battle
	var S: Dictionary = w.state
	var kept := companies(w).filter(func(u: Unit) -> bool: return u.id in keep).slice(0, KEEP)
	var rest := companies(w).filter(func(u: Unit) -> bool: return not u in kept)
	var burned: Array = S.towns.filter(func(t: Dictionary) -> bool: return Fall.burnt(w, t)).map(func(t: Dictionary) -> int: return War._i(t.i))
	var hero := old.hero_of("A")
	var note := _note(w)
	var called := honours(w, kept)
	var home := seat(w, foe)

	# the ground, and nobody on it
	var o := old.to_dict()
	for k: String in ["units", "chron", "duel_used"]: o[k] = [] if o[k] is Array else {}
	o.merge({"turn": 1, "turn_side": "A", "phase": "player", "cp": old.cp_max, "mom": 0, "weather": "clear", "next_uid": 1, "lost": 0, "lost_own": 0, "slain": 0, "first_blow": false, "cmd_used": {}, "flank_mom": 0,
		"spear": {}, "king": {}, "foe_mom": 0, "plan": {}, "foe": {}, "army": {}, "pursuit": {}, "sp": old.sp + 1, "diff": level(w) + HARDER[number(w) + 1],
		"rng_seed": str(seed_value if seed_value else randi()), "scenario": "", "scenario_state": {}}, true)
	o.rng_state = o.rng_seed
	for c: Dictionary in o.cells: c.fire = 0
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(o)))
	b.rng = RandomNumberGenerator.new()
	b.rng.seed = int(o.rng_seed)
	b.turn_started = false
	var n := War.new()
	n.battle = b
	b.scenario = n
	var T: Dictionary = {"pfac": S.pfac, "foe": foe, "size": S.size, "lead": S.lead, "gold": {"A": 0, "B": 0}, "bld": S.bld.duplicate(true), "towns": S.towns.duplicate(true), "founded": S.founded,
		"hero": hero.rec.duplicate(true) if hero and hero.rec is Dictionary else S.hero.duplicate(true), "log": [], "seen_ev": [], "last_ev": 0, "pending": "", "ai": {}, "tod": ["day", "dawn", "dusk"][b.rng.randi_range(0, 2)], "battles": []}
	if hero: T.hero.merge({"lvl": hero.lvl, "xp": hero.xp, "hp": hero.maxhp, "atk": hero.atk, "def": hero.def}, true)
	T.merge(War.fresh())
	T.capA = S.capA
	T.gifts = S.gifts.duplicate(true)
	T.links = S.links.duplicate(true)
	T.fall.name.A = clampi(Fall.name_of(w, "A"), -Fall.KNOWN - 1, Fall.KNOWN + 1)
	T.fall.first.A = Fall.of(w).first.A
	T.reign = {"n": number(w) + 1, "level": level(w), "beaten": beaten(w), "wars": of(w).get("wars", []) + [note], "kept": kept.map(func(u: Unit) -> String: return called.get(u.id, u.name)), "did": works.duplicate(),
		"trophies": of(w).get("trophies", []) + Battles.all(w).filter(func(x: Dictionary) -> bool: return x.won in ["A", "B"]).map(func(x: Dictionary) -> Dictionary: return {"i": War._i(x.at), "n": x.n, "won": x.won, "war": number(w)})}
	n.state = T
	# whoever gave himself to the gods stays given
	if Once.given(w, "A"): b.hero_name = War.SECOND[S.pfac]

	for t: Dictionary in T.towns:
		t.siege = {}; t.unrest = 0; t.fav = {"A": 0, "B": 0}
		t.erase("hit"); t.erase("armed"); t.erase("bare")
		if War._i(t.i) in burned: t.burnt = {"turn": 1 - Fall.BURNS + SMOKE, "by": t.burnt.by, "n": t.burnt.get("n", "You" if t.burnt.by == "A" else War.FAC[S.foe].n)}
		else: t.erase("burnt")
		if t.side == "B": _let_go(n, t)
		elif t.cap and War._i(t.i) != War._i(T.capA): t.cap = false      # his capital is one more town of yours now
		t.of = t.side
	n.relink()
	var got := won_terms(w)
	if got.hostages: T.treaty = {"by": S.pfac, "of": S.foe, "hostages": true}
	_he_comes(n, home, foe, 1 if got.oath else 0)
	_winter(n, works, home)

	# your general, the five and the men who settled
	var cap := n.cap_cell("A")
	n._general_at("A", cap)
	var at := n._spots(cap, kept.size())
	for i in mini(at.size(), kept.size()):
		var u: Unit = kept[i]
		var m := b.mk_unit(u.t, "A", at[i].q, at[i].r, {"fac": u.fac, "lvl": u.lvl + (1 if "train" in works else 0), "name": called.get(u.id, u.name)})
		m.kills = u.kills
		m.doct = u.doct.duplicate()
	var walls: Array = T.towns.filter(func(t: Dictionary) -> bool: return t.side == "A" and not t.cap)
	var to := n.cap_cell("B")
	if to: walls.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(n.cell(x), to) < HexMap.dist(n.cell(y), to))
	for i in mini(SETTLED, mini(walls.size(), rest.size())):
		var c := n.cell(walls[i])
		var m := b.mk_unit("militia", "A", c.q, c.r, {"fac": S.pfac, "lvl": 3, "name": "Old %s" % rest[i].name, "order": "hold"})
		m.order = "hold"
	for t: Dictionary in T.towns:
		var c := n.cell(t)
		if t.side == "N" and b.unit_at(c) == null:
			if Fall.friend(t, "A"): Fall._guard(n, c)
			else: b.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 3 if t.seat else 2})
	T.will.A = mini(Will.START, TIRED[Reign.number(n)] + (REST if "home" in works else 0))
	T.gold.A = Battle.jround(maxf(120.0, w.gold("A") * 0.4)) + (CHEST if "chest" in works else 0) + (Peace.CHEST if got.tribute else 0)
	T.gold.B = Battle.jround(330 * b.diff * float(War.FAC[foe].get("chest", 1.0)))
	T.reign.sent = Battle.jround(n.income("A") * SENT)
	n.relink()
	Landing.set_course(n)
	b.log_chron("Two years later. %s" % news(n), "gold")
	return b

## a town that goes its own way now that the war is over
static func _let_go(w: War, t: Dictionary) -> void:
	t.side = "N"; t.own = "neu"; t.cap = false
	w.cell(t).own = ""

## he turns up where his people have always been, and a town or two beside it goes over to him. Macedon comes by sea
static func _he_comes(w: War, home: Dictionary, foe: String, short := 0) -> void:
	var b := w.battle
	var more: int = BRINGS[Reign.number(w)] + clampi((w.towns_of("A").size() - START_TOWNS) / MORE, 0, MOST_MORE)
	var army: Array = War.ARMY[foe].map(func(k: String) -> Array: return [k, LVL[Reign.number(w)]])
	for i in more: army.append([War.ARMY[foe][i % War.ARMY[foe].size()], LVL[Reign.number(w)]])
	if "ships" in Reign.of(w).did: short += 2
	army = army.slice(0, maxi(2, army.size() - short))
	if home.is_empty():
		w.state.landing = Landing.aboard("B")
		w.state.landing.army = army
		return
	var t: Dictionary = w.town_at(b.map.cells[War._i(home.i)])
	_court(w, t)
	t.side = "B"; t.own = foe; t.of = "B"; t.cap = true
	t.erase("friend"); t.erase("burnt")
	w.cell(t).own = foe
	w.state.capB = War._i(t.i)
	w.bld(t).walls = maxi(1, War._i(w.bld(t).get("walls", 0)))
	w.bld(t).hall = maxi(2, War._i(w.bld(t).get("hall", 1)))
	w.bld(t).barracks = maxi(1, War._i(w.bld(t).get("barracks", 0)))
	var near: Array = w.state.towns.filter(func(x: Dictionary) -> bool: return x != t and not x.cap and not Fall.friend(x, "A"))
	near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(w.cell(x), w.cell(t)) < HexMap.dist(w.cell(y), w.cell(t)))
	for x: Dictionary in near.slice(0, OPENS[Reign.number(w)]):
		x.side = "B"; x.own = foe; x.of = "B"
		w.cell(x).own = foe
	w.relink()
	w.put_ashore("B", army)

## your court doesn't sit under his walls. (It can only go to a town you hold, so with one town it stays, unless it's the very one)
static func _court(w: War, seat_: Dictionary) -> void:
	var from := w.cell(seat_)
	var was := w.cap_town("A")
	if was.size() and was != seat_ and HexMap.dist(w.cell(was), from) >= CLEAR: return
	var best := {}
	for t: Dictionary in w.towns_of("A"):
		if t != seat_ and (best.is_empty() or HexMap.dist(w.cell(t), from) > HexMap.dist(w.cell(best), from)): best = t
	if best.is_empty():      # everything you had is his now, so a free town takes you in
		for t: Dictionary in w.state.towns:
			if t.side == "N" and t != seat_ and (best.is_empty() or HexMap.dist(w.cell(t), from) > HexMap.dist(w.cell(best), from)): best = t
		best.side = "A"; best.own = w.state.pfac; best.of = "A"
		w.cell(best).own = w.state.pfac
	if was.size(): was.cap = false
	best.cap = true
	w.state.capA = War._i(best.i)
	of(w).court = best.name

static func _winter(w: War, works: Array, home: Dictionary) -> void:
	for k: String in works:
		match k:
			"walls":
				var from := w.cell(home) if home.size() else w.cap_cell("A")
				var L := w.towns_of("A")
				L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(w.cell(x), from) < HexMap.dist(w.cell(y), from))
				for t: Dictionary in L.slice(0, WALLED): w.bld(t).walls = mini(2, War._i(w.bld(t).get("walls", 0)) + 1)
				of(w).walled = L.slice(0, WALLED).map(func(t: Dictionary) -> String: return t.name)
			"friends":
				for t: Dictionary in _quarrel(w): t.friend = "A"; t.fav = {"A": 60, "B": 0}; of(w).get_or_add("quarrel", []).append(t.name)
			"rebuild":
				for t: Dictionary in w.state.towns: t.erase("burnt")
				w.state.fall.name.A = mini(Fall.KNOWN + 1, War._i(w.state.fall.name.A) + 2)

# ------------------------------------------------------------------ while it runs

## what his city sends him every turn, since you have the island and he hasn't (War.income_paid)
static func sent(w: War) -> int: return War._i(of(w).get("sent", 0))

## the trophy that stands here, or {}
static func trophy(w: War, c: Cell) -> Dictionary:
	for x: Dictionary in of(w).get("trophies", []): if War._i(x.i) == c.i: return x
	return {}

# ------------------------------------------------------------------ in words

## who has come, for the first line of the war
static func news(w: War) -> String:
	var foe: String = w.state.foe
	var him: String = DB.boss(War.FAC[foe].boss).n
	if foe == "mac": return "There are sails off the coast, and the man at the front of them was dead once already."
	var t := w.cap_town("B")
	var off := " We've moved the court to %s, out of his way." % of(w).court if of(w).has("court") else ""
	return {"syr": "%s has shut its gates and hung our governor's cloak over them. %s says Sicily is for Sicilians.", "car": "%s let a fleet in by night. %s has come to get back what was his city's.",
		"rom": "%s asked Rome for help, and Rome sent an army. %s says he's only visiting."}[foe] % [t.name, him] + off

const TITLES := ["The first war", "The second war", "The last war"]
static func title(w: War) -> String: return TITLES[clampi(number(w) - 1, 0, WARS - 1)]

## every war of the reign, this one too
static func wars(w: War) -> Array: return of(w).get("wars", []) + [_note(w)]

## how it all came out, a line for each war
static func told(w: War) -> Array:
	return wars(w).map(func(x: Dictionary) -> String: return _line(x))
## the last thing said: who got the land on the mountain. The men with a field for a name, if any of them lived to see it
static func last_word(w: War) -> String:
	var L := companies(w).filter(func(u: Unit) -> bool: return u.name != str(DB.unit(u.t).n) and u.name in of(w).get("kept", []) and u.name.ends_with(" " + str(DB.unit(u.t).n)))
	if L.is_empty(): return "Nobody came the year after that. The vines on the mountain did well."
	return "Nobody came the year after that. The %s have vines on the mountain now." % L[0].name
static func _line(x: Dictionary) -> String:
	var foe: String = War.FAC[x.foe].n
	if not x.won: return "%s took the island from you in %d turns." % [foe, War._i(x.turns)]
	var big := ""
	var lost := ""
	for y: Dictionary in x.battles:
		if y.won == "A": big = y.n
		else: lost = y.n
	var out := "It took %d turns to beat %s." % [War._i(x.turns), foe]
	if big != "": out += " They broke at %s%s." % [_the(big), ", and you'd broken at %s" % _the(lost) if lost != "" else ""]
	# the one thing people would still bring up
	if x.took_him: out += " %s was led past you on foot." % x.him
	elif x.sacked.size(): out += " Nobody at %s says your name." % x.sacked[-1]
	elif x.freed.size(): out += " %s still pours you a cup on feast days." % x.freed[-1]
	elif War._i(x.best_kills) > 1: out += " The %s destroyed %d companies." % [x.best, War._i(x.best_kills)]
	return out
static func _the(n: String) -> String: return n.trim_prefix("The ").insert(0, "the ") if n.begins_with("The ") else n

# ------------------------------------------------------------------ the bot

static func bot_keep(w: War) -> Array: return companies(w).slice(0, KEEP).map(func(u: Unit) -> int: return u.id)
static func bot_works(w: War) -> Array: return ["home", "ships", "walls", "train"].filter(func(k: String) -> bool: return cant(w, k) == "").slice(0, TIME_FOR)
