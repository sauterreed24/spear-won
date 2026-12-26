class_name Captains
extends RefCounted
## Enemy captains who get away and come back (docs/r22-the-funeral-games.md, section 6). A captain leads one ordinary
## company, with a name of his own on it. When it breaks he gets away unless he's shut in, and the man who got away is there
## again two battles later with a scar and a trick to stop whatever hurt him most.
##
## Unit.cap: his id. Unit.trick: what he has learned. Unit.hurt: what his company has suffered from today, by kind.
## Unit.hit_by: the last company of the other side to strike it, by unit id.
##
## The battle's own record of him is a man: {id, name, tricks, by, by_n, out: "" / "away" / "taken" / "dead", ...}. In the story
## it is scenario.state.captain, and in War one of scenario.state.captains (of() finds him in either). Everything from
## shut_in() down to words() goes by that and by the Unit, so it works in both.
##
## Campaign.data.captains: [{id, name, face, scar, tricks, met, by, by_n, back, fate: "free" / "taken" / "dead"}]. met is the
## chapter he was last seen in, back the first one he can be in again. A battle writes nothing here until it is over (settle).

## the new men, in the order they turn up. `rides` is the kind of company he'd sooner have. The names are real and the men aren't
const NEW := [
	{"id": "himilco", "name": "Himilco", "rides": ["libyan", "elymian"], "face": "punic|1|0|0|#e0475a"},
	{"id": "adherbal", "name": "Adherbal", "rides": ["libyan", "iberian"], "face": "attic|2|1|0|#eabd45"},
	{"id": "maharbal", "name": "Maharbal", "rides": ["punicCav", "numidian"], "face": "punic|1|1|1|#45c0e0"},
	{"id": "carthalo", "name": "Carthalo", "rides": ["iberian", "celt"], "face": "band|2|2|0|#e0475a"}]
## the general on the mountain, who becomes one when he gets off it
const AILYMAS := {"id": "ailymas", "name": "Ailymas", "rides": ["numidian", "punicCav"], "face": "wrap|1|0|0|#e0475a"}
const ANY := ["libyan", "iberian", "celt", "hoplite", "elymian", "militia", "sacred", "numidian", "punicCav"]

const FULLER := 1.15            ## his company, in the story. In War they're no fuller than the rest
const ROOM := 5                 ## hexes he can step to from where he starts
const AWAY := 2                 ## chapters until he's back
const FRONT := {1: 1.25, 2: 1.5}      ## what a blow from the side or the rear is worth (Battle.calc), and against pikes
const PIKES := {1: 1.45, 2: 1.8}
const HALF := 0.5
const GRUDGE := 1.15

## what he learns from each kind of hurt, for his card
const TRICKS := {
	"flank": "Blows from the side and rear do nothing extra to him while a friend stands beside him",
	"missile": "Takes half damage from missiles",
	"charge": "His men brace every turn",
	"grudge": "Hits %s 15%% harder"}

static func is_one(u: Unit) -> bool: return u != null and u.cap != ""

# ------------------------------------------------------------------ who he is

## the battle's record of a captain, or {}
static func of(b: Battle, id: String) -> Dictionary:
	if b.scenario == null or id == "": return {}
	var one: Dictionary = b.scenario.state.get("captain", {}) if b.mode == "story" else {}
	if one.get("id", "") == id: return one
	var all: Variant = b.scenario.state.get("captains", [])
	if all is Array: for m: Dictionary in all: if m.get("id", "") == id: return m
	return {}

static func name_of(b: Battle, u: Unit) -> String: return str(of(b, u.cap).get("name", u.cap.capitalize()))

static func taken(b: Battle, u: Unit) -> bool: return of(b, u.cap).get("out", "") in ["taken", "dead"]

## does he know this one, and is he still there to use it
static func _knows(b: Battle, u: Unit, k: String) -> bool: return u.cap != "" and k in u.trick and not taken(b, u)

## for his card: {name, face, tricks: [words], met: have we met him before}
static func card(b: Battle, u: Unit) -> Dictionary:
	var m := of(b, u.cap)
	return {"name": name_of(b, u), "face": face(m), "tricks": u.trick.map(func(k: String) -> String: return trick_words(m, k)), "met": int(m.get("scar", 0)) > 0}

static func trick_words(m: Dictionary, k: String) -> String: return TRICKS[k] % str(m.get("by_n", "you")) if k == "grudge" else TRICKS[k]

## his portrait, as an id Portraits can draw. The scar is what we gave him last time
static func face(m: Dictionary) -> String:
	return "cap|%s|%d" % [m.get("face", NEW[0].face), 1 if int(m.get("scar", 0)) > 0 else 0]

## who struck him, so that he'll know them another day: a company of yours by its own id, Menon, the king, a marshal's men by
## the marshal, and any other ally by name. A war is one battle, so there it's the unit
static func key_of(b: Battle, u: Unit) -> String:
	if u == null: return ""
	if b.mode == "war": return "#%d" % u.id
	if u.hero: return "menon"
	if u.king: return "king"
	if u.wing != "" and Rivals.his(b, u): return u.wing
	return str(u.rec.uid) if u.rec is Dictionary else u.name

static func _called(b: Battle, u: Unit) -> String: return Rivals.NAMES[u.wing] + "'s men" if u.wing != "" and Rivals.his(b, u) and b.mode == "story" else u.name

# ------------------------------------------------------------------ setting up a story battle

## Scenario.build, once the road has had its say: one company of his gets a captain. It writes nothing in the campaign
static func join(sc: Scenario) -> void:
	var b := sc.battle
	if sc.camp == null or b.chapter < 1 or not sc.camp.data.get("captains") is Array: return
	var boss := Plan.general(b)
	if boss and boss.boss == AILYMAS.id:
		boss.cap = AILYMAS.id
		sc.state.captain = _man(AILYMAS, {})
		sc.state.captain.unit = boss.id
		return
	var m := next(sc.camp)
	if m.is_empty(): return
	var u := _company(b, m)
	if u == null: return
	m.unit = u.id
	sc.state.captain = m
	u.cap = m.id
	u.trick = m.tricks.duplicate()
	u.name = "%s's %s" % [m.name, u.d.n]
	u.maxhp = roundi(u.maxhp * FULLER)
	u.hp = u.maxhp

static func _man(p: Dictionary, was: Dictionary) -> Dictionary:
	return {"id": p.id, "name": p.name, "rides": p.rides.duplicate(), "face": p.face, "scar": int(was.get("scar", 0)), "tricks": was.get("tricks", []).duplicate(),
		"by": str(was.get("by", "")), "by_n": str(was.get("by_n", "")), "last": str(was.get("last", "")), "out": "", "unit": 0}

static func _known(id: String) -> Dictionary:
	for p: Dictionary in [AILYMAS] + NEW: if p.id == id: return p
	return {}

static func record(camp: Campaign, id: String) -> Dictionary:
	for r: Dictionary in camp.data.captains: if r.id == id: return r
	return {}

## who leads a company in the battle to come: the man who beat us there last, then whoever is due back and has waited
## longest, then the next new one. With everybody else met, one who isn't due yet comes early. {} when we've taken them all
static func next(camp: Campaign) -> Dictionary:
	var ch := int(camp.data.ch)
	var free: Array = camp.data.captains.filter(func(r: Dictionary) -> bool: return r.fate == "free")
	free.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x.back) != int(y.back): return int(x.back) < int(y.back)
		return int(x.met) < int(y.met))
	if int(camp.data.get("last_retreat", -1)) == ch - 1: for r: Dictionary in free: if int(r.met) == ch - 1: return _man(_known(r.id), r)
	for r: Dictionary in free: if int(r.back) <= ch: return _man(_known(r.id), r)
	for p: Dictionary in NEW: if record(camp, p.id).is_empty(): return _man(p, {})
	return _man(_known(free[0].id), free[0]) if free.size() else {}

## the company he gets: one with room round it to get away in, of a kind he likes, and of those the nearest to us. (Plan never
## hides him. Men waiting in a wood come out into the middle of us, and nobody who led them ever got away)
static func _company(b: Battle, m: Dictionary) -> Unit:
	var ours := b.side_units("A")
	var can := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and u.ai != "watch" and u.name == str(u.d.n) and u.t in ANY)
	var open := can.filter(func(u: Unit) -> bool: return b.map.neighbors(b.hex_of(u)).filter(func(c: Cell) -> bool: return not c.edge and b.step_cost(u, c) < 99).size() >= ROOM)
	for from: Array in [open, can]:
		for kinds: Array in [m.rides, ANY]:
			var best: Unit = null
			for u: Unit in from: if u.t in kinds and (best == null or b.nearest_dist(u, ours) < b.nearest_dist(best, ours)): best = u
			if best: return best
	return null

# ------------------------------------------------------------------ shut in

## Is there no way out for this company? Every hex beside it is blocked, held by us, or touching a company of ours. Two of ours
## on opposite sides usually do it. His own men stand aside for him. `src` is about to strike, or has struck, from `from`:
## it counts from there and nowhere else. The one rule for getting away, in the story and in War
static func shut_in(b: Battle, d: Unit, src: Unit = null, from: Cell = null) -> bool:
	var at := {}
	for u in b.units:
		if u.side == d.side or u.side == "N" or u == src or not u.alive() or u.routed or u.unseen: continue
		if HexMap.dist(u, d) <= 2: at[b.hex_of(u).i] = true
	if src and src.side != d.side: at[(from if from else b.hex_of(src)).i] = true
	for c in b.map.neighbors(b.hex_of(d)):
		if c.edge or b.step_cost(d, c) >= 99 or at.has(c.i): continue
		var o := b.unit_at(c)
		if o and o != src and o.side != d.side: continue
		if b.map.neighbors(c).any(func(n: Cell) -> bool: return at.has(n.i)): continue
		return false
	return true

## our turn begins. One who was ridden down has his men brace every turn (they get out of it as his own turn opens)
static func turn(b: Battle) -> void:
	for u in b.units: if u.cap != "" and u.side == "B" and u.alive() and not u.routed and _knows(b, u, "charge"): u.braced = true

# ------------------------------------------------------------------ what happens to him

## a blow has taken `n` off a captain's company (Battle.apply_damage, before anybody runs)
static func hurt(b: Battle, d: Unit, n: float, src: Unit, flank: int) -> void:
	if src and src.side == d.side: return
	var k := "flank" if flank > 0 else "charge" if src and (src.charged or src.king) else "missile" if src and HexMap.dist(src, d) > 1 else "grudge"
	d.hurt[k] = float(d.hurt.get(k, 0.0)) + n
	if src: d.hit_by = src.id

## his company has run or been destroyed by this blow (Battle.apply_damage and Battle.die, so it can come twice for one
## company). Once he's taken he stays taken, and once he's away only the pursuit can catch him: his men are still running, but
## he has gone on ahead of them
static func broke(b: Battle, d: Unit, src: Unit) -> void:
	var m := of(b, d.cap)
	if m.is_empty() or taken(b, d): return
	if d.boss != "":
		# a general who is cut down doesn't come back
		m.out = "dead"
		return
	var was := str(m.get("out", ""))
	if was == "away" and not Pursuit.on(b): return
	m.out = "taken" if Pursuit.on(b) or shut_in(b, d, src) else "away"
	if m.out == "taken": m.how = "ride" if Pursuit.on(b) else "shut"
	b.emit("enemy_captain", {"id": d.id, "who": m.id, "n": m.name, "face": face(m), "fate": m.out})
	if m.out == "taken":
		b.emit("banner", {"text": "%s is taken" % m.name, "kind": "gold"})
		b.log_chron("%s had nowhere to run and gave up his sword." % m.name, "gold")
	else:
		b.text(d, "%s gets away" % m.name, "warn")
		b.log_chron("%s got away." % m.name, "bad")

## what his tricks do to a blow by him or at him. It puts its own lines in `mods` and gives back what to multiply by
static func hits(b: Battle, a: Unit, d: Unit, ranged: bool, _counter: bool, flank: int, mods: Array) -> float:
	var k := 1.0
	if flank > 0 and _knows(b, d, "flank") and b.map.neighbors(b.hex_of(d)).any(func(n: Cell) -> bool:
			var o := b.unit_at(n)
			return o != null and o != d and o.side == d.side and not o.routed):
		var x: float = 1.0 / (PIKES if d.d.has("front") else FRONT)[flank]
		k *= x; mods.append(["%s has a friend beside him" % name_of(b, d), x])
	if ranged and _knows(b, d, "missile"): k *= HALF; mods.append(["%s knows about missiles" % name_of(b, d), HALF])
	if _knows(b, a, "grudge") and str(of(b, a.cap).get("by", "")) == key_of(b, d): k *= GRUDGE; mods.append(["%s remembers them" % name_of(b, a), GRUDGE])
	return k

## what the forecast says of him when the blow may break his company, or "": does he get away, or is he taken
static func words(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell) -> String:
	if d.cap == "" or d.boss != "" or a.side == d.side or b.phase != "player" or of(b, d.cap).is_empty() or taken(b, d) or not Rivals.may_break(b, a, d, f): return ""
	var n := name_of(b, d)
	if Pursuit.on(b): return "This takes %s." % n
	if of(b, d.cap).get("out", "") == "away": return ""
	return "Nowhere to run. This takes %s." % n if shut_in(b, d, a, from) else "%s gets away." % n

# ------------------------------------------------------------------ after it

## what he learns from the day: {k: the trick, by, by_n: who he holds it against}, or {} when he knows it all. Whatever hurt
## him most, if he hasn't an answer to that already
static func learns(b: Battle, u: Unit) -> Dictionary:
	var kinds: Array = u.hurt.keys()
	kinds.sort_custom(func(x: String, y: String) -> bool: return float(u.hurt[x]) > float(u.hurt[y]) or (float(u.hurt[x]) == float(u.hurt[y]) and x < y))
	for k: String in kinds + ["grudge"]:
		if k in u.trick: continue
		var src := b.unit_by_id(u.hit_by)
		# nobody struck him: he has only heard who was shouting
		if src == null: src = b.hero_of("A")
		for o in b.units: if src == null and o.hero and o.side == "A": src = o
		return {"k": k, "by": key_of(b, src), "by_n": _called(b, src) if src else "you"}
	return {}

## the battle is over and the campaign moves on, won or got away from. Returns what the summary has to say: [{id, name, face,
## fate, trick, says}]
static func settle(camp: Campaign, b: Battle) -> Array:
	var m: Dictionary = b.scenario.state.get("captain", {}) if b.scenario else {}
	if m.is_empty() or m.get("done", false) or not camp.data.get("captains") is Array: return []
	m.done = true
	var u := b.unit_by_id(int(m.unit))
	# (Ailymas was killed, or taken with his army)
	if u.boss != "" and str(b.scenario.state.get("general", "away")) != "away": m.out = "dead"
	var ch := int(camp.data.ch)
	var r := record(camp, m.id)
	if r.is_empty():
		r = {"id": m.id, "scar": 0, "tricks": [], "by": "", "by_n": "", "last": ""}
		camp.data.captains.append(r)
	r.name = m.name; r.face = m.face; r.met = ch
	r.fate = m.out if m.out in ["taken", "dead"] else "free"
	r.back = ch + (AWAY if b.won else 1)
	if r.fate == "dead": return []
	var out := {"id": r.id, "name": r.name, "face": face(r), "fate": r.fate, "trick": "", "says": "%s is your prisoner." % r.name}
	if r.fate == "free":
		var x := learns(b, u)
		if x.size():
			r.tricks.append(x.k)
			r.last = x.k
			if x.k == "grudge": r.by = x.by; r.by_n = x.by_n
			out.trick = trick_words(r, x.k)
		r.scar = int(r.scar) + 1
		out.says = "%s got away.%s" % [r.name, "" if ch >= Campaign.CHAPTERS.size() - 1 else " You'll see him again."]
	return [out]

static func tidy(d: Dictionary) -> void:
	if not d.get("captains") is Array: d.captains = []
	for c: Dictionary in d.captains: for k: String in ["met", "back", "scar"]: c[k] = int(c.get(k, 0))

# ------------------------------------------------------------------ what he says when he's back

const SAYS := {
	"flank": ["You came round the side of me last time. My sister's sons are standing there today, and they know who to watch for.", "I've a scar where your horse came in. I've put a friend in front of it."],
	"missile": ["You stood off and shot at me all day. We've nailed hides on the shields since then, two deep.", "I pulled thirty arrows out of my shield afterwards. This one's thicker."],
	"charge": ["You rode straight over me last time. My men have slept with their spears planted ever since.", "Bring the horses again. We've been digging our heels in for a month."],
	"grudge": ["I asked a prisoner which company it was that broke mine. He was very helpful. I can see them from here.", "There's one company of yours I've been looking for. The rest of you can wait."],
	"menon": ["I asked who it was doing all the shouting. So that's you."]}
const FROM_ERYX := {"flank": "You came at me from the left last time. I sleep on that side now, so I've had a while to think about it.",
	"missile": "You stood on that mountain and threw things at me until I went away. I've bought some shields.",
	"charge": "I was knocked off my horse in front of my own cousins. Nobody rides in among us today, Macedonian. We've agreed on it.",
	"grudge": "I've told everyone I left that mountain because I was bored. There's one company over there that knows better."}

## a word about last time, as the battle opens
static func arrival(sc: Scenario) -> Array:
	var m: Dictionary = sc.state.get("captain", {})
	if m.is_empty() or int(m.scar) == 0 or m.last == "": return []
	var l: Array = SAYS["menon" if m.last == "grudge" and m.by == "menon" else str(m.last)]
	var i := 0
	for j in NEW.size(): if NEW[j].id == m.id: i = j
	return [{"c": m.id, "t": FROM_ERYX[m.last] if m.id == AILYMAS.id else l[i % l.size()], "face": face(m)}]
