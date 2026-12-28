class_name WarCaptains
extends RefCounted
## The captains who lead his strike forces in War (docs/r22-the-funeral-games.md, sections 6 and 8). Every force that marches
## on a scheme has one, in one of its companies. When that company breaks he gets away, unless he's shut in
## (Captains.shut_in) or caught on the run afterwards. Got away, he is back in BACK turns with a scar and a trick against
## what hurt him most. Taken, he sits in your camp until the peace, where handing him back buys Peace.HANDED more to spend.
## The two you know best lead his first forces in your next war against that power.
##
## War.state.captains: [{id: his name, which Unit.cap holds, name, face: for Portraits, scar: 0 to 2, tricks: [keys of
## TRICKS], met: how often his company has broken, by: {id: the unit that did it (0 in a later war), t: its kind, n: its
## name}, back: the turn he can lead again, at: "waits" / "leads" / "away" / "yours", on: the unit he leads, ran: the unit he
## ran with, freed: handed back at the peace}]
## War.state.old_captains: the ones the war began with, for starting it over

const BACK := 4                ## turns
const FULLER := [1.15, 1.15, 1.0]      ## his company's strength, on Recruit, Veteran and Companion
const KEPT := 2                ## captains a power brings to the next war
const MISSILES := 0.5
const GRUDGE := 1.15
const FIT := 0.5               ## he won't lead a company with less of its men than this if there's another
const WORN := 2                ## scars a face can carry

## what he learns, by what hurt him most
const TRICKS := {
	"flank": {"n": "Guarded sides", "d": "No bonus for striking his side or rear while a friend stands beside him."},
	"missile": {"n": "Hides on the shields", "d": "Missiles do half as much to his men."},
	"charge": {"n": "Set spears", "d": "His men brace every turn."},
	"grudge": {"n": "A grudge", "d": "His men strike %s 15%% harder. They broke him."}}

static func _all(w: War) -> Array: return w.state.captains
static func find(w: War, id: String) -> Dictionary:
	for c: Dictionary in _all(w): if c.id == id: return c
	return {}
## the captain who leads this company, or {}
static func of(b: Battle, u: Unit) -> Dictionary: return find(b.scenario as War, u.cap) if b.mode == "war" and u.cap != "" else {}
## the ones sitting in your camp
static func prisoners(w: War) -> Array: return _all(w).filter(func(c: Dictionary) -> bool: return c.at == "yours")
static func known(w: War, name_: String) -> bool: return _all(w).any(func(c: Dictionary) -> bool: return c.name == name_)

## a line for each thing he has learned, for his card
static func learned(c: Dictionary) -> Array:
	return c.tricks.map(func(k: String) -> String: return TRICKS[k].d % c.by.get("n", "them") if "%s" in TRICKS[k].d else TRICKS[k].d)

# ------------------------------------------------------------------ who leads

## names he has at hand, in order from a different place in each war
static func _names(w: War) -> Array:
	var foe: String = w.state.foe
	var L: Array = WarTale.CAPTAINS.get(foe, Company.FOLK["mac" if foe == "mac" else "sic"][0])
	var from := (War._i(w.state.towns[0].i) + War._i(w.state.capA)) % L.size()
	return (L.slice(from) + L.slice(0, from)).filter(func(n: String) -> bool: return not known(w, n) and n != str(w.state.officer) and n != War.SECOND[foe])

const HELMS := {"car": "punic", "rom": "monte", "mac": "boeot", "syr": "cor"}

static func _face(name_: String, foe: String, scar := 0) -> String:
	var s := absi(hash([name_, foe]))
	return "cap|%s|%d|%d|%d|%s|%d" % [HELMS[foe], 1 + s % 2, (s / 2) % 3, (s / 8) % 2, Company.CRESTS[(s / 16) % Company.CRESTS.size()], scar]

static func _new(w: War) -> Dictionary:
	var L := _names(w)
	if L.is_empty(): return {}
	var c := {"id": L[0], "name": L[0], "face": _face(L[0], w.state.foe),
		"scar": 0, "tricks": [], "met": 0, "by": {}, "back": 0, "at": "waits", "on": 0, "ran": 0, "freed": false}
	_all(w).append(c)
	return c

static func _strike(w: War) -> Array[Unit]: return Scheme.with_role(w, "strike")

## the force has somebody at its head: whoever is with it already, one who is due back, one who is idle elsewhere, or a new
## man. Scheme asks as it marches, and turn() after that. A new man only shows himself on the march
static func lead(w: War, fresh_man := true) -> void:
	var men := _strike(w)
	if men.is_empty() or men.any(func(u: Unit) -> bool: return u.cap != "") or _aboard(w): return
	var turn_ := w.battle.turn
	var c := {}
	for x: Dictionary in _all(w): if c.is_empty() and (x.at == "waits" or (x.at == "away" and turn_ >= War._i(x.back))): c = x
	if c.is_empty(): for x: Dictionary in _all(w): if c.is_empty() and x.at == "leads" and w.battle.unit_by_id(War._i(x.on)) != null: c = x
	if c.is_empty() and fresh_man: c = _new(w)
	if c.is_empty(): return
	men.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := [int(x.hp >= x.maxhp * FIT), int(not x.cls in ["missile", "skirm"]), x.lvl, x.maxhp, -x.id]
		return a > [int(y.hp >= y.maxhp * FIT), int(not y.cls in ["missile", "skirm"]), y.lvl, y.maxhp, -y.id])
	_seat(w, c, men[0])

## is there a captain at sea with the force
static func _aboard(w: War) -> bool: return Sea.ships(w, "B").any(func(s: Dictionary) -> bool: return str(s.unit.get("cap", "")) != "")

static func _seat(w: War, c: Dictionary, u: Unit) -> void:
	var b := w.battle
	var was: String = c.at
	var old := b.unit_by_id(War._i(c.on)) if was == "leads" else null
	if old: old.cap = ""; old.trick = []; old.hurt = {}
	c.at = "leads"; c.on = u.id; c.ran = 0
	u.cap = c.id; u.trick = c.tricks.duplicate(); u.hurt = {}
	if "charge" in u.trick: u.braced = true
	var more: float = FULLER[w._hard()]
	if more > 1.0 and not u.id in c.get_or_add("led", []):
		u.maxhp = Battle.jround(u.maxhp * more); u.hp = minf(u.maxhp, u.hp * more)
		c.led.append(u.id)
	b.emit("cap", {"what": "leads", "id": u.id, "who": c.id, "face": c.face, "n": c.name, "again": War._i(c.met) > 0})
	if was == "leads": return
	if War._i(c.met) == 0: b.log_chron("%s is leading them, with %s." % [c.name, u.name], "foe")
	else: b.log_chron("%s is back, with %s. %s" % [c.name, u.name, " ".join(learned(c))], "foe")
	WarTalk.captain(w, "cap_new" if War._i(c.met) == 0 else "cap_back_" + str(c.tricks[-1]) if c.tricks.size() else "cap_again", c, u)

## his turn, once everybody knows his part: whoever lost his company without being beaten is away, and one who is due back
## takes over a force that is out without a captain, or one that is still making ready
static func turn(w: War) -> void:
	var b := w.battle
	for c: Dictionary in _all(w):
		if War._i(c.ran):
			var r := b.unit_by_id(War._i(c.ran))
			if r == null or not r.alive() or not r.routed: c.ran = 0
		if c.at != "leads": continue
		var u := b.unit_by_id(War._i(c.on))
		var afloat := Sea.ships(w, "B").any(func(s: Dictionary) -> bool: return War._i(s.id) == War._i(c.on))
		if not afloat and (u == null or not u.alive()): c.at = "away"; c.on = 0; c.back = b.turn + BACK
	if Scheme.live(w): lead(w, false)

## his men stand ready for a charge while you have your turn
static func brace(w: War) -> void:
	for u in w.battle.side_units("B"): if "charge" in u.trick and u.cap != "" and not u.routed: u.braced = true

# ------------------------------------------------------------------ what happens to him

static func _kind(b: Battle, src: Unit, d: Unit, flank: int) -> String:
	if HexMap.dist(src, d) > 1: return "missile"
	return "flank" if flank else "charge" if src.charged and b.turn_side == src.side else "grudge"

## a blow has taken `n` off his company (Battle.apply_damage, before anybody runs)
static func hurt(b: Battle, d: Unit, n: float, src: Unit, flank: int) -> void:
	if src == null or src.side == d.side: return
	var k := _kind(b, src, d, flank)
	d.hurt[k] = float(d.hurt.get(k, 0.0)) + n
	d.hit_by = src.id

## his company has run or been destroyed (Battle.apply_damage and Battle.die), or his army has broken round him (Fields)
static func broke(b: Battle, d: Unit, src: Unit) -> void:
	var c := of(b, d)
	if c.is_empty(): return
	var w := b.scenario as War
	var by := src if src else b.unit_by_id(d.hit_by)
	var mine := by != null and by.side == "A"
	c.met = War._i(c.met) + 1
	c.on = 0
	d.cap = ""; d.trick = []
	if mine and Captains.shut_in(b, d): _taken(w, c, d); return
	c.at = "away"; c.back = b.turn + BACK; c.ran = d.id
	c.scar = mini(WORN, War._i(c.scar) + 1)
	c.face = "%s|%d" % ["|".join(str(c.face).split("|").slice(0, 6)), c.scar]
	if by: c.by = {"id": by.id, "t": by.t, "n": by.name}
	var kinds: Array = TRICKS.keys().filter(func(k: String) -> bool: return not k in c.tricks)
	kinds.sort_custom(func(x: String, y: String) -> bool:
		var p := float(d.hurt.get(x, 0.0))
		var q := float(d.hurt.get(y, 0.0))
		return p > q or (p == q and TRICKS.keys().find(x) > TRICKS.keys().find(y)))
	if kinds.size() and by: c.tricks.append(kinds[0])
	d.hurt = {}
	b.emit("cap", {"what": "away", "id": d.id, "who": c.id, "face": c.face, "n": c.name, "back": c.back})
	b.log_chron("%s got away. He'll be back in %d turns." % [c.name, BACK], "foe")
	if d.alive(): WarTalk.captain(w, "cap_away", c, d)

static func army_broke(b: Battle, run: Array[Unit]) -> void:
	for u in run: if u.cap != "": broke(b, u, null)

static func _taken(w: War, c: Dictionary, d: Unit) -> void:
	c.at = "yours"; c.on = 0; c.ran = 0; c.freed = false
	var b := w.battle
	b.emit("cap", {"what": "taken", "id": d.id, "who": c.id, "face": c.face, "n": c.name})
	b.emit("banner", {"text": "%s is taken" % c.name, "sub": "Worth %d more to spend at the peace" % Peace.HANDED, "kind": "gold"})
	b.log_chron("%s had nowhere to run and gave himself up. Hand him back at the peace for %d more to spend, or keep him out of the next war." % [c.name, Peace.HANDED], "gold")
	WarTalk.say(w, "cap_taken", {"cap": c.name})

## he ran with this company, and it has been ridden down (War.on_death)
static func caught(w: War, d: Unit) -> void:
	var x: Dictionary = w.state.chase
	if x.is_empty() or x.side != "A" or x.k != "ride" or x.stage != "run": return
	for c: Dictionary in _all(w): if c.at == "away" and War._i(c.ran) == d.id: _taken(w, c, d)

## the ones who are running from the army you are after, by name
static func among(b: Battle, run: Array[Unit]) -> Array:
	return _all(b.scenario as War).filter(func(c: Dictionary) -> bool: return c.at == "away" and run.any(func(u: Unit) -> bool: return u.id == War._i(c.ran))).map(func(c: Dictionary) -> String: return c.name)

# ------------------------------------------------------------------ in a fight

## what his tricks do to a blow by his men or at them. It puts its own lines in `mods` and gives back what to multiply by
static func hits(b: Battle, a: Unit, d: Unit, ranged: bool, counter: bool, flank: int, mods: Array) -> float:
	var k := 1.0
	if a.cap != "" and "grudge" in a.trick:
		var by: Dictionary = of(b, a).get("by", {})
		if War._i(by.get("id", 0)) == d.id or (War._i(by.get("id", 0)) == 0 and by.get("t", "") == d.t):
			k *= GRUDGE; mods.append(["%s has a grudge" % a.cap, GRUDGE])
	if d.cap == "" or counter: return k
	if ranged and "missile" in d.trick: k *= MISSILES; mods.append(["%s expected missiles" % d.cap, MISSILES])
	if flank and "flank" in d.trick and b.map.neighbors(b.hex_of(d)).any(func(n: Cell) -> bool:
			var o := b.unit_at(n)
			return o != null and o != d and o.side == d.side and not o.routed):
		var front: bool = d.d.has("front")
		var off := 1.0 / ((1.45 if front else 1.25) if flank == 1 else 1.8 if front else 1.5)
		k *= off; mods.append(["%s has a friend beside him" % d.cap, off])
	return k

## what the forecast says of him when the blow may break his company, or ""
static func words(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell) -> String:
	if a.side != "A": return ""
	if d.cap == "":
		return "This takes %s." % among(b, [d] as Array[Unit])[0] if Pursuit.catches(b, a, d) and among(b, [d] as Array[Unit]).size() else ""
	if not Rivals.may_break(b, a, d, f): return ""
	return Rivals.if_sure(b, a, d, f, ("Nowhere to run. This takes %s." if Captains.shut_in(b, d, a, from) else "%s gets away.") % of(b, d).get("name", d.cap))

# ------------------------------------------------------------------ from one war to the next

## beside the treaties
static func path() -> String:
	var f := Peace.path.get_file()
	return Peace.path.get_base_dir().path_join("captains.json" if f == "treaties.json" else "captains_of_" + f)

static func _file() -> Dictionary:
	if not FileAccess.file_exists(path()): return {}
	# (a file cut off half way is nobody, and nothing to complain about)
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path())) == OK and j.data is Dictionary else {}

## the war is over. Whoever is still his leads for him again, the ones you've met most first. A prisoner goes home if he is
## handed back, or if it's you who has to sign. (Peace._settle, which never asks for a bot's war)
static func keep(w: War, winner: String) -> void:
	var L: Array = _all(w).filter(func(c: Dictionary) -> bool: return c.at != "yours" or c.freed or winner == "B")
	var at := {}
	for i in L.size(): at[L[i].id] = i
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.met > y.met or (x.met == y.met and at[x.id] < at[y.id]))
	var o := _file()
	o[w.state.foe] = L.slice(0, KEPT).map(func(c: Dictionary) -> Dictionary:
		return {"id": c.id, "name": c.name, "face": c.face, "scar": c.scar, "tricks": c.tricks, "met": c.met, "by": {"id": 0, "t": c.by.t, "n": c.by.n} if c.by.size() else {}})
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(o))

## the captains this power still has from the last war, for War.create. They stay in the file until the next war is over
static func recall(foe: String) -> Array:
	var L: Variant = _file().get(foe, [])
	if not L is Array: return []
	var out := []
	for c: Variant in L:
		if out.size() < KEPT and c is Dictionary and c.get("name") is String and c.name != "" and not out.any(func(o: Dictionary) -> bool: return o.name == c.name): out.append(_mend(c, foe))
	return out

## the file may be half written, or an older game's, or somebody has been at it with an editor: only what a captain can be
static func _mend(c: Dictionary, foe: String) -> Dictionary:
	var by: Variant = c.get("by")
	var whole := func(k: String) -> int: return maxi(0, int(c[k])) if c.get(k) is float or c.get(k) is int else 0
	var tricks := []
	if c.get("tricks") is Array: for k: Variant in c.tricks: if k is String and TRICKS.has(k) and not k in tricks: tricks.append(k)
	var scar := mini(WORN, whole.call("scar"))
	var face: Variant = c.get("face")
	if not (face is String and face.begins_with("cap|") and face.split("|").size() == 7): face = _face(c.name, foe, scar)
	return {"id": c.name, "name": c.name, "face": face, "scar": scar, "tricks": tricks, "met": whole.call("met"),
		"by": {"id": 0, "t": by.t, "n": by.n} if by is Dictionary and by.get("t") is String and by.get("n") is String else {}}

## the men a new war begins with
static func enlist(w: War, old: Array) -> void:
	w.state.old_captains = old.duplicate(true)
	for x: Dictionary in old:
		var c: Dictionary = War.tidy(x.duplicate(true))
		c.merge({"id": x.name, "scar": 0, "tricks": [], "met": 0, "by": {}, "back": 0, "at": "waits", "on": 0, "ran": 0, "freed": false})
		c.tricks = c.tricks.filter(func(k: String) -> bool: return TRICKS.has(k))
		_all(w).append(c)

## the town the last peace took from him that his first scheme leans towards, while there's a captain to ask for it. {} for none
static func wants(w: War) -> Dictionary:
	var T: Dictionary = w.state.treaty
	if w.state.old_captains.is_empty() or str(T.get("of", "")) != str(w.state.foe) or War._i(w.state.scheme.n) > 0: return {}
	for n: Variant in T.get("towns", []): for t: Dictionary in w.state.towns: if t.name == str(n) and t.side != "B" and not t.cap: return t
	return {}

## what the first of them has to say to you as the war begins: {c, n, t} as WarTalk.line, or {} when there's nobody
static func greeting(w: War) -> Dictionary:
	if w.state.old_captains.is_empty(): return {}
	var t := wants(w)
	return WarTalk.captain_line(w, "cap_town" if t.size() else "cap_again", find(w, w.state.old_captains[0].name), {"town": t.get("name", "")})

## a line for the last page, or ""
static func told(w: War) -> String:
	var got := prisoners(w).filter(func(c: Dictionary) -> bool: return not c.freed)
	if got.size(): return "You took %s%s." % [Peace._list(got.map(func(c: Dictionary) -> String: return c.name)), ", and he sits out the next war" if got.size() == 1 and w.state.peace.by == "A" else ""]
	var best := {}
	for c: Dictionary in _all(w): if c.at != "yours" and War._i(c.met) > War._i(best.get("met", 0)): best = c
	if best.is_empty(): return ""
	return "%s got away from you%s. You'll see him in the next war." % [best.name, "" if War._i(best.met) == 1 else " twice" if War._i(best.met) == 2 else " %d times" % War._i(best.met)]
