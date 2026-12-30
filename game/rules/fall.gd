class_name Fall
extends RefCounted
## What is done with a town that had to be taken (docs/r28-the-fall-of-a-city.md): spare it, sack it, or give it back to the people in it. And the
## name a side gets for it, from feared to trusted, which goes ahead of it to the next town.
##
## A company besieging a town can carry the walls at once and pay for it in men (carry). Men who have been over a wall sack the place unless their
## general is near enough to stop them.
##
## War.state.fall: {name: {A, B}: -MOST feared .. MOST trusted, ask: [{i: town as a cell index, id: who took it, was: whose it was, how}], n: {spare, sack, free: how often you did it},
## drunk: {unit id: the turn they're no use to anybody}, first: {A, B: the first town that side burned}}
## A town sacked has `burnt`: {turn, by}. One given back has `friend`: the side it's free on account of, and is "N" like any other.
## how: "walls" carried, "siege" sat out, "streets" fought for, "bread" starved. Bought and courted towns came over by themselves and aren't asked about.
## Event "fall": {what: "ask" / "spare" / "sack" / "free" / "out" / "feared" / "trusted", i, side, ...}

const MOST := 6
const KNOWN := 3               ## a name this far either way does something
const PAYS := 3                ## turns of what a town would pay, for sacking it,
const PAYS_GREAT := 60         ## and this on top for one of the great towns, in tens of drachmae
const BURNS := 8               ## turns before a burnt town is anything again
const ASHES := 0.25            ## what it pays till then
const HEART := 25              ## morale the men who sack it get
const HORROR := -6             ## will, for the side whose town it was
const SHARE := 0.5             ## what a friend pays of what it would
const GUARD := 1.25            ## a friend's militia, against any other
const FEAR_OPENS := 0.5        ## odds that a town without walls opens to a side that is feared
const FEAR_FIGHTS := 0.75      ## what's left of a blow at a town with walls, when they've nothing to lose
const TRUST_TURNS := 1.0 / 3.0 ## odds that a restless town of his comes over to a side that is trusted
const WALL := 0.26             ## of a full company, for each level of wall it goes over
const LADDERS := 0.65          ## what's left of that with another company beside the town, and again with an engine near
const NEAR := 3                ## how near a general has to be to stop them
const JOINS := ["peltast", "hoplite"]      ## who marches with the side that gave a town back: a small place, a bigger one
const OUT := "hoplite"         ## what gets out of a town of yours he burned, if there are enough of them

static func fresh() -> Dictionary: return {"name": {"A": 0, "B": 0}, "ask": [], "n": {"spare": 0, "sack": 0, "free": 0}, "drunk": {}, "first": {"A": "", "B": ""}, "did": {"A": {}, "B": {}}}
static func of(w: War) -> Dictionary: return w.state.fall
static func _foe(side: String) -> String: return "B" if side == "A" else "A"

# ------------------------------------------------------------------ the name

static func name_of(w: War, side: String) -> int: return War._i(of(w).name.get(side, 0)) if side in ["A", "B"] else 0
static func feared(w: War, side: String) -> bool: return name_of(w, side) <= -KNOWN
static func trusted(w: War, side: String) -> bool: return name_of(w, side) >= KNOWN
## your name in a line, and how far it is to the one people act on
static func standing(w: War) -> String:
	var n := name_of(w, "A")
	var out := "You're %s on this island" % word(w, "A").to_lower()
	if n >= KNOWN or n <= -KNOWN: return out
	if n == 0: return out + ". Be kind and they'll come to trust you, or cruel and they'll fear you"
	return out + ". Your name is %d of %d on the way to being %s" % [absi(n), KNOWN, "trusted" if n > 0 else "feared"]

static func word(w: War, side: String) -> String: return _word(name_of(w, side))
static func _word(n: int) -> String:
	return "Hated" if n <= -5 else "Feared" if n <= -KNOWN else "Spoken of" if n < 0 else "Unknown" if n == 0 else "Well spoken of" if n < KNOWN else "Trusted" if n < 5 else "Loved"
## what the name does, in one sentence, "" while it does nothing
static func does(w: War, side: String) -> String:
	if feared(w, side): return "Towns without walls may open their gates when your company comes up beside them. Towns with walls fight a third harder, and envoys get half as far."
	if trusted(w, side): return "Envoys get twice as far. His restless towns may come over when your company stands beside them, and his towns hold out a turn less."
	return ""

static func _name(w: War, side: String, n: int) -> void:
	var was := name_of(w, side)
	of(w).name[side] = clampi(was + n, -MOST, MOST)
	if feared(w, side) and was > -KNOWN: w.battle.emit("fall", {"what": "feared", "side": side})
	elif trusted(w, side) and was < KNOWN: w.battle.emit("fall", {"what": "trusted", "side": side})
	elif side == "A" and _word(was) != word(w, side): w.battle.emit("fall", {"what": "name", "side": side, "was": _word(was), "now": word(w, side)})

# ------------------------------------------------------------------ a town has fallen

static func burnt(w: War, t: Dictionary) -> bool: return t.has("burnt") and w.battle.turn < War._i(t.burnt.turn) + BURNS
static func friend(t: Dictionary, side: String) -> bool: return t.side == "N" and t.get("friend", "") == side
## men still drunk from the night before
static func is_drunk(w: War, u: Unit) -> bool: return War._i(of(w).drunk.get(u.id, of(w).drunk.get(str(u.id), -1))) == w.battle.turn
static func friends(w: War, side: String) -> Array: return w.state.towns.filter(func(t: Dictionary) -> bool: return friend(t, side))

## War._capture, last thing: this company has just taken this town
static func took(w: War, u: Unit, t: Dictionary, was: String, how: String) -> void:
	t.erase("friend")
	if u == null or how == "paid" or w.battle.over: return
	if burnt(w, t): return      # there's nothing left to spare or sack
	var x := {"i": War._i(t.i), "id": u.id, "was": was, "how": how}
	if how == "walls" and not held_back(w, u): do_it(w, x, "sack"); return
	if u.side == "B" or w.battle.auto: do_it(w, x, _pick(w, x) if u.side == "B" else bot_pick(w, x)); return
	of(w).ask.append(x)
	w.battle.emit("fall", {"what": "ask", "i": x.i, "side": u.side})

## is the general near enough to be heard
static func held_back(w: War, u: Unit) -> bool:
	if u.hero or u.king or u.boss != "": return true
	return w.battle.side_units(u.side).any(func(o: Unit) -> bool: return (o.hero or o.king or o.boss != "") and not o.routed and HexMap.dist(o, u) <= NEAR)

static func asking(w: War) -> Dictionary: return of(w).ask[0] if of(w).ask.size() else {}
## the player has answered
static func answer(w: War, what: String) -> bool:
	var x := asking(w)
	if x.is_empty() or not what in ["spare", "sack", "free"] or what == "free" and cant_free(w, x) != "": return false
	of(w).ask.erase(x)
	do_it(w, x, what)
	return true
## he ended his turn without saying
static func let_be(w: War) -> void: while not asking(w).is_empty(): answer(w, "spare")

## "" or why it can't be given back
static func cant_free(w: War, x: Dictionary) -> String:
	var t := w.town_at(w.battle.map.cells[int(x.i)])
	if t.cap: return "It's your capital"
	if w.towns_of(t.side).size() < 2: return "It's the only town you have"
	return ""

static func loot(w: War, side: String, t: Dictionary) -> int:
	var rest := War._i(t.unrest)
	t.unrest = 0
	var n := PAYS * w.town_income(t, side) + (PAYS_GREAT if t.name in Gifts.GREAT else 0)
	t.unrest = rest
	return n

static func do_it(w: War, x: Dictionary, what: String) -> void:
	var b := w.battle
	var t := w.town_at(b.map.cells[int(x.i)])
	var u := b.unit_by_id(int(x.id))
	var side: String = u.side if u else t.side
	if t.side != side: return
	if side == "A": of(w).n[what] += 1
	if what != "spare":
		var did: Dictionary = of(w).get_or_add("did", {}).get_or_add(side, {}).get_or_add(t.name, {})
		did.w = what
	var ours := side == "A"
	var who: String = "You" if ours else War.FAC[w.fac_of(side)].n
	match what:
		"spare":
			if x.how != "bread": _name(w, side, 1)
			b.emit("fall", {"what": what, "i": x.i, "side": side})
			b.log_chron("%s spared %s." % [who, t.name], "good" if ours else "")
		"sack":
			var n := loot(w, side, t)
			w.state.gold[side] = w.gold(side) + n
			t.burnt = {"turn": b.turn, "by": side}
			t.unrest = 0
			t.erase("bare"); t.erase("armed")
			w.bld(t).walls = 0
			if u and u.alive():
				u.mor = mini(100, int(u.mor) + HEART)
				of(w).drunk[u.id] = b.turn + 1
			_name(w, side, -2)
			if of(w).first[side] == "": of(w).first[side] = t.name
			b.emit("fall", {"what": what, "i": x.i, "side": side, "gold": n, "id": x.id, "how": x.how, "was": x.was})
			if ours: b.emit("treasury", {})
			b.log_chron("%s sacked %s for %s drachmae and burned it." % [who, t.name, War.dr(n)], "gold" if ours else "bad")
			w._log("%s sacked" % t.name)
			if x.was == _foe(side): Will.add(w, x.was, HORROR, "sacked"); _get_out(w, x.was, t)
			w._changed(t)
		"free":
			t.side = "N"; t.own = "neu"; t.of = "N"; t.unrest = 0; t.siege = {}
			t.friend = side
			t.fav = {side: 60, _foe(side): 0}
			t.erase("bare"); t.erase("armed")
			var c := w.cell(t)
			c.own = ""
			_name(w, side, 2)
			if u and b.hex_of(u) == c: _step_out(w, u, c)
			if b.unit_at(c) == null: _guard(w, c)
			b.emit("fall", {"what": what, "i": x.i, "side": side})
			b.log_chron("%s gave %s back to its own people. They'll fight for it." % [who, t.name], "good" if ours else "bad")
			w._log("%s given back" % t.name)
			w._changed(t)
			_march(w, side, t)
	if ours: WarTalk.say(w, "fall_" + what, {"town": t.name})
	if what == "sack" and x.was in ["A", "B"]: WarTalk.say(w, "burned" if ours else "burns", {"town": t.name})

static func _guard(w: War, c: Cell) -> void:
	var m := w.battle.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 3})
	m.maxhp = Battle.jround(m.maxhp * GUARD); m.hp = m.maxhp

## the company in the streets marches out, so the people have it to themselves
static func _step_out(w: War, u: Unit, c: Cell) -> void:
	var b := w.battle
	var to: Cell = null
	for r in [1, 2, 3]:
		for h in b.map.within(c, r):
			if to == null and h != c and b.unit_at(h) == null and not h.t in ["sea", "river", "mount", "town", "wall"]: to = h
		if to: break
	if to == null: return
	b.occ.erase(c.i)
	u.q = to.q; u.r = to.r; b.occ[to.i] = u
	b.emit("place", {"id": u.id, "i": to.i})

## some of the men of a town you gave back come along. One company of them at a time
static func _march(w: War, side: String, t: Dictionary) -> void:
	var b := w.battle
	var n := "Men of " + str(t.name)
	if b.side_units(side).any(func(o: Unit) -> bool: return o.name == n): return
	for h: Cell in b.map.within(w.cell(t), 1) + b.map.within(w.cell(t), 2):
		if b.unit_at(h) or h.t in ["sea", "river", "mount", "town", "wall"]: continue
		var m := b.mk_unit(JOINS[mini(1, War._i(w.bld(t).get("hall", 1)) - 1)], side, h.q, h.r, {"fac": w.fac_of(side), "lvl": 2, "name": n})
		m.acted = true
		b.emit("fall", {"what": "join", "i": War._i(t.i), "side": side, "id": m.id})
		b.log_chron("Some of the men of %s are coming with %s." % [t.name, "you" if side == "A" else War.FAC[w.fac_of(side)].n], "good" if side == "A" else "bad")
		return

## some of the people of a town he burned got away, and they come to you
static func _get_out(w: War, side: String, t: Dictionary) -> void:
	var b := w.battle
	var home := w._nearest_towns(w.cell(t), w.state.towns.size()).filter(func(c: Cell) -> bool: return w.town_at(c).side == side)
	if home.is_empty() or War._i(w.bld(t).get("hall", 1)) < 2: return
	for h: Cell in b.map.within(home[0], 1) + b.map.within(home[0], 2):
		if b.unit_at(h) or h.t in ["sea", "river", "mount"]: continue
		var m := b.mk_unit(OUT, side, h.q, h.r, {"fac": w.fac_of(side), "lvl": 3, "name": "Men of " + str(t.name)})
		m.hp = Battle.jround(m.maxhp * 0.7)
		b.emit("fall", {"what": "out", "i": War._i(t.i), "side": side, "id": m.id})
		b.log_chron("Some of the men of %s got out. They've come to %s and they'd like to go back." % [t.name, w.town_at(home[0]).name], "good" if side == "A" else "bad")
		return

## for the last page of the war: whose towns went up in smoke, and who was let go. "" when nobody did either
static func told(w: War) -> String:
	var out := []
	for side: String in ["A", "B"]:
		var did: Dictionary = of(w).get("did", {}).get(side, {})
		var burned: Array = did.keys().filter(func(n: String) -> bool: return did[n].w == "sack")
		var freed: Array = did.keys().filter(func(n: String) -> bool: return did[n].w == "free")
		var say := []
		if burned.size(): say.append("burned " + _names(burned))
		if freed.size(): say.append("gave %s back to %s own people" % [_names(freed), "its" if freed.size() == 1 else "their"])
		if say.size(): out.append("%s %s." % ["You" if side == "A" else War.FAC[w.fac_of(side)].n, " and ".join(say)])
	return " ".join(out)

static func _names(L: Array) -> String:
	if L.size() == 1: return L[0]
	if L.size() == 2: return "%s and %s" % L
	return "%s towns, %s first" % [WarTale._num(L.size()), L[0]]

# ------------------------------------------------------------------ over the walls

## what it would cost this company to go over the walls now
static func toll(w: War, u: Unit, into := {}) -> int:
	var t: Dictionary = into if into.size() else w.town_at(w.battle.hex_of(u))
	if t.is_empty(): return 0
	var k := WALL * War._i(w.bld(t).get("walls", 0))
	var c := w.cell(t)
	if w.battle.map.neighbors(c).any(func(h: Cell) -> bool: var o := w.battle.unit_at(h); return o != null and o != u and o.side == u.side and not o.routed): k *= LADDERS
	if Gifts.engines_count(w, t) and w.battle.side_units(u.side).any(func(o: Unit) -> bool: return o.cls == "siege" and HexMap.dist(o, c) <= 2): k *= LADDERS
	return Battle.jround(u.maxhp * k)

## `into`: a town they're about to step into, with nobody left on its wall
static func cant_carry(w: War, u: Unit, into := {}) -> String:
	if u == null: return "Nobody there"
	var t: Dictionary = into if into.size() else w.town_at(w.battle.hex_of(u))
	if into.is_empty() and (t.is_empty() or t.siege.is_empty() or t.siege.side != u.side): return "They aren't besieging anything"
	if u.cls in Gifts.NOT_ON_FOOT: return "Only men on foot can go up a ladder"
	if u.hp <= toll(w, u, into) + u.maxhp * 0.1: return "There aren't enough of them left to do it"
	return ""

## `rush`: they broke the men outside it a moment ago and go straight on, on the same order
static func carry(w: War, u: Unit, rush := false) -> bool:
	if cant_carry(w, u) != "" or u.side == "A" and not rush and not w.battle.can_order(u): return false
	var t := w.town_at(w.battle.hex_of(u))
	var n := toll(w, u)
	var was: String = t.side
	w.battle.emit("fall", {"what": "walls", "i": War._i(t.i), "side": u.side, "id": u.id, "dmg": n})
	u.hp -= n
	w.battle.emit("hurt", {"id": u.id, "dmg": n, "hp": u.hp, "why": "walls"})
	w.battle.log_chron("%s went over the walls of %s and lost %d doing it." % [w.battle.chron_name(u), t.name, n], "gold" if u.side == "A" else "bad")
	t.siege = {}
	w._capture(u, t, was, true, "walls")
	if u.side == "A":
		if rush: u.acted = true
		elif not w.battle.over: w.battle.finish_unit(u)
	else: u.acted = true
	return true

## for either of the bots: fit men, a price that leaves most of them, and more than a turn saved
static func worth_it(w: War, u: Unit) -> bool:
	return cant_carry(w, u) == "" and u.hp >= u.maxhp * 0.7 and toll(w, u) <= u.maxhp * 0.35
## his turn is over (War.his_done)
static func thinks(w: War) -> void:
	for t: Dictionary in w.state.towns:
		if w.battle.over: return
		if t.siege.is_empty() or t.siege.side != "B" or War._i(t.siege.left) < 2: continue
		var u := w.battle.unit_at(w.cell(t))
		# he doesn't wait when somebody is coming to stop him
		if u and worth_it(w, u) and w.battle.side_units("A").any(func(o: Unit) -> bool: return not o.routed and HexMap.dist(o, u) <= 4): carry(w, u)

# ------------------------------------------------------------------ what it does afterwards

## a side's turn is starting (War.on_turn)
static func turn(w: War, side: String) -> void:
	var b := w.battle
	if b.over or not w.state.landing.is_empty(): return
	for id: int in of(w).drunk.keys():
		var u := b.unit_by_id(id)
		if u == null or War._i(of(w).drunk[id]) < b.turn: of(w).drunk.erase(id)
		elif u.side == side: u.acted = true; b.emit("fall", {"what": "drunk", "id": id, "side": side})
	for t: Dictionary in w.state.towns:
		if t.has("burnt") and not burnt(w, t):
			t.erase("burnt")
			b.emit("fall", {"what": "again", "i": War._i(t.i), "side": t.side})
			w._changed(t)
	if feared(w, side):
		for t: Dictionary in w.towns_of("N"):
			if friend(t, side) or War._i(w.bld(t).get("walls", 0)) > 0: continue
			var u := _beside(w, side, t)
			if u and b.rng.randf() < FEAR_OPENS: w._open_up(u, t, "%s had heard about %s. The gates were open when you came up." % [t.name, of(w).first[side]] if side == "A" else "%s had heard about %s and opened its gates to %s." % [t.name, of(w).first[side], War.FAC[w.fac_of(side)].n], "paid")
	if trusted(w, side):
		for t: Dictionary in w.towns_of(_foe(side)):
			if t.cap or War._i(t.unrest) <= 0 or b.unit_at(w.cell(t)) != null: continue
			var u := _beside(w, side, t)
			if u and b.rng.randf() < TRUST_TURNS:
				b.log_chron("%s has thrown out its officers and sent for %s." % [t.name, "you" if side == "A" else War.FAC[w.fac_of(side)].n], "good" if side == "A" else "bad")
				w._capture(u, t, t.side, false, "paid")

static func _beside(w: War, side: String, t: Dictionary) -> Unit:
	for h in w.battle.map.neighbors(w.cell(t)):
		var o := w.battle.unit_at(h)
		if o != null and o.side == side and not o.routed: return o
	return null

## what has been done to this town, for the pointer over it and its own page. "" when nothing has
static func about(w: War, t: Dictionary) -> String:
	if burnt(w, t):
		if t.burnt.has("n"): return "%s burned it in the last war. It pays a quarter and gives nothing until turn %d." % [t.burnt.n, War._i(t.burnt.turn) + BURNS]
		var by: String = "You" if t.burnt.by == "A" else War.FAC[w.fac_of(t.burnt.by)].n
		return "%s burned it on turn %d. It pays a quarter and gives nothing until turn %d." % [by, War._i(t.burnt.turn), War._i(t.burnt.turn) + BURNS]
	if friend(t, "A"): return "Free because you gave it back. It pays you %s a turn and works for you as if you held it. You gave your word, so your envoys have nothing to ask for there. Strike it and nobody will take your word again soon." % War.dr(Battle.jround(w.town_income(t, "A") * SHARE))
	if friend(t, "B"): return "%s gave it back to its people, and it pays them half." % War.FAC[w.fac_of("B")].n
	return ""

## a town's share for a side: ashes, or a friend's half
static func pays_k(w: War, t: Dictionary) -> float: return ASHES if burnt(w, t) else 1.0
static func from_friends(w: War, side: String) -> int:
	var n := 0
	for t: Dictionary in friends(w, side): n += Battle.jround(w.town_income(t, side) * SHARE)
	return n
## War.on_attack: it was free because of you, and you've struck it
static func broken(w: War, t: Dictionary, side: String) -> void:
	if not friend(t, side): return
	t.erase("friend")
	_name(w, side, -2)
	w.battle.log_chron("%s was free on %s word. It isn't a word anybody will take again soon." % [t.name, "your" if side == "A" else War.FAC[w.fac_of(side)].n + "'s"], "bad")
	Gifts.refresh(w)
static func envoys_k(w: War, side: String) -> float: return 0.5 if feared(w, side) else 2.0 if trusted(w, side) else 1.0
static func siege_less(w: War, side: String, t: Dictionary) -> int: return 1 if trusted(w, side) and t.side == _foe(side) else 0
## a town with walls that has heard about you
static func desperate(w: War, a: Unit, d: Unit) -> float:
	if d.side != "N" or d.t != "militia" or not feared(w, a.side): return 1.0
	var t := w.town_at(w.battle.hex_of(d))
	return FEAR_FIGHTS if t.size() and War._i(w.bld(t).get("walls", 0)) > 0 else 1.0

# ------------------------------------------------------------------ what the two of them would do

## each of his leaders in his own way
static func _pick(w: War, x: Dictionary) -> String:
	var t := w.town_at(w.battle.map.cells[int(x.i)])
	var ours: bool = x.was == "A"
	match w.fac_of("B"):
		"rom": return "sack" if x.how in ["walls", "siege"] and ours and War._i(w.bld(t).get("hall", 1)) < 3 else "spare"
		"syr": return "sack" if w.gold("B") < 90 or feared(w, "B") else "spare"
		"mac":
			if of(w).first.B == "" and ours and x.how != "bread" and t.name in Gifts.GREAT: return "sack"
			return "free" if not t.cap and cant_free(w, x) == "" and not t.name in Gifts.GREAT and (War._i(t.i) + w.battle.turn) % 3 == 0 else "spare"
	return "sack" if ours and name_of(w, "B") > -2 and War._i(w.bld(t).get("hall", 1)) < 2 else "spare"

## the player's bot: keep what can be held, burn what can't, and let go what would only be taken back
static var only := ""            ## for the probe: a bot that always gives the same answer, to see what the answer is worth
static func bot_pick(w: War, x: Dictionary) -> String:
	if only != "": return only if only != "free" or cant_free(w, x) == "" else "spare"
	var b := w.battle
	var t := w.town_at(b.map.cells[int(x.i)])
	var c := w.cell(t)
	var his := b.side_units("B").filter(func(o: Unit) -> bool: return not o.routed and HexMap.dist(o, c) <= 4).size()
	var mine := b.side_units("A").filter(func(o: Unit) -> bool: return not o.routed and HexMap.dist(o, c) <= 4).size()
	if his > mine: return "sack"
	# with enough towns to live on, a company now is worth more than a small town to watch
	if cant_free(w, x) == "" and w.towns_of("A").size() > 3 and friends(w, "A").size() * 2 < w.towns_of("A").size() and not feared(w, "A") and not t.name in Gifts.GREAT: return "free"
	return "sack" if x.was == "B" and Will.of(w, "B") <= 45 else "spare"
