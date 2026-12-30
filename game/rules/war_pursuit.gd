class_name WarPursuit
extends RefCounted
## After an army breaks in War the winner's companies in that field get one free turn, on one of three things: ride them
## down, take the baggage, or let them go. Pursuit does this for the story and ends the battle with it. Here the war goes
## on round it: everybody else has their turn as usual.
## War.state.chase: {} or {field: its id, side: who is after them, stage: "ask" / "run", k: "" / "ride" / "baggage" /
## "go", caught, struck: [unit ids that rode somebody down], got: was the baggage reached, spent: [unit ids that had had
## their turn before it began]}
##
## When his army breaks on our turn we choose there and then, and when it breaks on his we choose as ours begins. When ours
## breaks he goes after it as his turn ends (his). A field stays in War.state.fields until that is over.

const FAR := Pursuit.FAR       ## movement: two hexes of open ground more for horse and light foot
const BLOWN := 80              ## morale left to those who did the riding
const BAGGAGE := 150           ## in tens of drachmae, as in the war chest
const LET_GO := 60
const GOODWILL := 15           ## in every free town, for letting them go
const JOIN := 100              ## goodwill at which a free town comes over
const ENOUGH := 2              ## how many the bot wants to catch before it thinks riding is worth it
const RIDERS := ["postumius", "ptolemy"]       ## generals who ride. The others go for the baggage
## who is found with the wagons, for the king to ask one thing at supper
const OFFICERS := {
	"mac": ["Amyntas", "Attalos", "Polydamas", "Nikanor"],
	"car": ["Adherbal", "Himilco", "Bostar", "Maharbal"],
	"rom": ["Titus Numicius", "Gaius Genucius", "Spurius Oppius", "Marcus Duronius"],
	"syr": ["Nikon", "Deinon", "Herakleidas", "Philistos"]}

static func _w(b: Battle) -> War: return b.scenario as War if b.mode == "war" else null
static func _chase(b: Battle) -> Dictionary: return b.scenario.state.get("chase", {}) if b.mode == "war" and b.scenario else {}
## the field it is about
static func field(b: Battle) -> Dictionary:
	var c := _chase(b)
	return Fields.by_id(b, int(c.field)) if c.size() else {}

## is the choice waiting for the player
static func asking(b: Battle) -> bool: var c := _chase(b); return c.size() > 0 and c.stage == "ask" and c.side == "A" and not b.over
## has he chosen, and are his companies still at it
static func running(b: Battle) -> bool: var c := _chase(b); return c.size() > 0 and c.stage == "run" and c.side == "A" and not b.over

## who may go: everybody on the winning side who was in that field, but not a company sitting in a town it is besieging
static func hunters(b: Battle) -> Array[Unit]:
	var c := _chase(b)
	var f := field(b)
	if f.is_empty(): return [] as Array[Unit]
	var w := _w(b)
	return Fields.men(b, f, c.side).filter(func(u: Unit) -> bool:
		if Fields.is_broken(b, u): return false
		var t := w.town_at(b.hex_of(u))
		return u.side == "A" or t.is_empty() or t.siege.is_empty() or t.siege.side != u.side)

## can this company be ordered for nothing because of it. Battle.cost asks. (Not "free": every object has one of those)
static func is_free(b: Battle, u: Unit) -> bool: return running(b) and u.side == "A" and field(b).get("A", {"ids": {}}).ids.has(u.id)

## one of ours whose army has just broken his, and who has that turn coming. It doesn't go off on its standing orders
static func owed(b: Battle, u: Unit) -> bool:
	return Fields._all(b).any(func(f: Dictionary) -> bool: return f.broke != "" and f.broke != u.side and f[u.side].ids.has(u.id))

## those of theirs who are running from it
static func prey(b: Battle) -> Array[Unit]:
	var f := field(b)
	if f.is_empty(): return [] as Array[Unit]
	return Fields.men(b, f, f.broke).filter(func(u: Unit) -> bool: return u.routed and Fields.is_broken(b, u))

## the hex the wagons stand on, or null
static func wagon(b: Battle) -> Cell:
	var f := field(b)
	return b.map.cells[int(f.at)] if f.size() and int(f.at) >= 0 else null

# ------------------------------------------------------------------ the choice

## is there an army of his that we've broken and not yet gone after. Fields.settle asks after every order of ours
static func after(b: Battle) -> void:
	if b.over or b.phase != "player": return
	if running(b): _spent(b)
	if _chase(b).size(): return
	for f: Dictionary in Fields._all(b):
		if f.broke != "B": continue
		_open(b, f, "A")
		b.emit("chase", {"what": "ask", "field": f.id, "side": "A", "k": "", "i": f.at})
		if b.auto: play(b)
		return

static func _open(b: Battle, f: Dictionary, side: String) -> void:
	var c := {"field": f.id, "side": side, "stage": "ask", "k": "", "caught": 0, "struck": [], "got": false, "spent": []}
	b.scenario.state.chase = c
	c.spent = hunters(b).filter(func(u: Unit) -> bool: return u.acted).map(func(u: Unit) -> int: return u.id)

## the three, for the screen and the bot: [{k, n: name, d: what it pays and costs, ok, why: when it is closed}]
static func choices(b: Battle) -> Array:
	var c := _chase(b)
	if c.is_empty(): return []
	var w := _w(b)
	var f := field(b)
	var run := prey(b).size()
	var can := matches(b).size()
	var no_ride := "" if can else "Nobody running can be reached."
	var no_wagon := "" if near(b).size() else "They left nothing behind." if wagon(b) == null else "Nobody can reach it this turn."
	var turns := Fields.RALLY_ROME if w.fac_of(f.broke) == "rom" else Fields.RALLY
	var back := "They're back in %d turns." % turns if w.towns_of(f.broke).size() else "They have no town left to run to, so they won't be back."
	return [
		{"k": "ride", "n": "Ride them down", "ok": can > 0, "why": no_ride, "d": "Horse and light foot go 2 hexes farther, and whoever you strike is gone, their general too. You can reach %d of the %d running. %sThose who strike drop to %d morale." % [can, run, "".join(WarCaptains.among(b, prey(b)).map(func(n: String) -> String: return "%s is one of them. " % n)) if c.side == "A" else "", BLOWN]},
		{"k": "baggage", "n": "Take the baggage", "ok": no_wagon == "", "why": no_wagon, "d": "End a march on the wagon this turn. %s drachmae and one of their officers. The rest of them all get home." % War.dr(BAGGAGE)},
		{"k": "go", "n": "Let them go", "ok": true, "why": "", "d": "%s drachmae in ransom, and %d goodwill in every free town. %s" % [War.dr(LET_GO), GOODWILL, back]}]

static func choose(b: Battle, k: String) -> bool:
	if not asking(b) or not choices(b).any(func(x: Dictionary) -> bool: return x.k == k and x.ok): return false
	_start(b, k)
	b.log_chron({"ride": "%s sent everyone after them.", "baggage": "%s sent the men for the baggage.", "go": "%s let them go."}[k] % b.hero_name, "gold")
	if k == "go": done(b)
	return true

static func _start(b: Battle, k: String) -> void:
	var c := _chase(b)
	c.k = k
	c.stage = "run"
	b.emit("chase", {"what": "start", "field": c.field, "side": c.side, "k": k, "i": field(b).at})
	if k == "go": return
	for u in hunters(b):
		Pursuit.fresh(b, u)
		if k == "ride" and u.cls in Pursuit.LIGHT: u.mv_buff = FAR

## who can strike whom this turn if they ride: [[our unit, their unit, from: Cell]], as Pursuit.matches
static func matches(b: Battle) -> Array:
	var now := b.seen_now()
	if b.chase.is_empty() or b.chase[0] != now: b.chase = [now, Pursuit._match_up(b, Pursuit.reach_of(b, _can_go(b), prey(b)))]
	return b.chase[1]

## hunters who still have their go: all of them until it's chosen
static func _can_go(b: Battle) -> Array[Unit]:
	var ask: bool = _chase(b).stage == "ask"
	return hunters(b).filter(func(u: Unit) -> bool: return ask or not u.acted)

## who could end a march on the wagon this turn, the nearest first
static func near(b: Battle) -> Array[Unit]:
	if _chase(b).is_empty(): return [] as Array[Unit]
	var now := hash([b.seen_now(), _chase(b).stage, _chase(b).field])
	if b.by_wagon.is_empty() or b.by_wagon[0] != now: b.by_wagon = [now, _nearest(_how_near(b, _can_go(b)))]
	return b.by_wagon[1]

## company -> what the way to the wagons costs it, for those of these who can be there
static func _how_near(b: Battle, some: Array[Unit]) -> Dictionary:
	var c := wagon(b)
	var far := {}
	if c == null or b.unit_at(c) != null: return far
	for u in some:
		if u.cls == "siege" or u.unseen or HexMap.dist(b.hex_of(u), c) > u.mv + 2: continue
		var rg := b.move_range(u)
		if rg.has(c.i): far[u] = rg[c.i].c
	return far

static func _nearest(far: Dictionary) -> Array[Unit]:
	var out: Array[Unit] = []
	out.assign(far.keys())
	out.sort_custom(func(x: Unit, y: Unit) -> bool: return far[x] < far[y] or (far[x] == far[y] and x.id < y.id))
	return out

# ------------------------------------------------------------------ the turn

## a broken company that is struck by one of those after it is gone. Battle asks for either side
static func catches(b: Battle, a: Unit, d: Unit) -> bool:
	var c := _chase(b)
	if c.is_empty() or c.k != "ride" or c.stage != "run" or a.side != c.side or d.side == a.side or not d.routed: return false
	var f := field(b)
	return f.size() > 0 and f[a.side].ids.has(a.id) and f[d.side].ids.has(d.id) and Fields.is_broken(b, d)

static func caught(b: Battle, a: Unit, d: Unit) -> void:
	var c := _chase(b)
	c.caught = int(c.caught) + 1
	if not a.id in c.struck: c.struck.append(a.id)
	b.scenario.state.broken.erase(d.id)
	b.add_fat(a, 16)
	if Fields._lord(d): _taken(b, a, d)
	else:
		b.log_chron("%s caught %s." % [b.chron_name(a), b.chron_name(d)], "good" if a.side == "A" else "bad")
		d.hp = 0
		b.die(d, a)
	a.mor = minf(a.mor, BLOWN)

## a general taken on the run is out of the war. His power fights on without him
static func _taken(b: Battle, a: Unit, d: Unit) -> void:
	var w := _w(b)
	b.remove_unit(d)
	if d.side == "A": w.state.hero = w.hero_now(d)
	w.state.generalDown[d.side] = -1
	b.emit("general", {"id": d.id, "name": d.name, "fate": "taken"})
	b.log_chron(("%s took %s alive. He's out of the war." if d.side == "B" else "%s took %s alive. Break an army of theirs and you'll have him back.") % [b.chron_name(a), d.name], "gold" if a.side == "A" else "bad")
	WarTalk.say(w, "their_general_taken" if d.side == "B" else "our_general_taken")
	Will.add(w, d.side, Will.GENERAL, "general")

## a march ended here (Battle.arrived)
static func reached(b: Battle, u: Unit) -> void:
	var c := _chase(b)
	if c.is_empty() or c.stage != "run" or c.k != "baggage" or c.got or u.side != c.side: return
	var f := field(b)
	if f.is_empty() or b.hex_of(u).i != int(f.at) or not f[u.side].ids.has(u.id): return
	c.got = true
	var w := _w(b)
	var got := BAGGAGE
	if u.side == "A":
		if str(w.state.officer) == "":
			var names: Array = OFFICERS[w.state.foe].filter(func(n: String) -> bool: return not WarCaptains.known(w, n))
			if names.is_empty(): names = OFFICERS[w.state.foe]
			w.state.officer = names[int(f.id) % names.size()]
		b.log_chron("%s took their baggage. %s drachmae, and %s was asleep in a wagon." % [u.name, War.dr(got), w.state.officer], "gold")
	else:
		got = clampi(w.gold("A"), 0, BAGGAGE)
		w.state.gold.A = w.gold("A") - got
		# his next scheme goes for our weakest town (Scheme)
		w.state.looted = b.turn
		b.log_chron("%s took our baggage, with %s drachmae in it and the garrison lists." % [b.chron_name(u), War.dr(got)], "bad")
	w.state.gold[u.side] = w.gold(u.side) + got
	c.gold = got
	b.emit("treasury", {})

## is there nothing left to do it for? Then it's over without waiting to be told
static func _spent(b: Battle) -> void:
	var c := _chase(b)
	if c.got or (c.k == "ride" and prey(b).is_empty()) or _can_go(b).is_empty(): done(b)

## the pursuit is over. Those who had their turn before it have had it, and the rest who haven't stirred still may.
## End turn while it's running comes here too
static func done(b: Battle) -> void:
	var c := _chase(b)
	if c.is_empty(): return
	var w := _w(b)
	var f := field(b)
	if c.k == "go":
		w.state.gold[c.side] = w.gold(c.side) + LET_GO
		c.gold = LET_GO
		for t: Dictionary in w.towns_of("N"):
			t.fav[c.side] = int(t.fav.get(c.side, 0)) + GOODWILL
			if int(t.fav[c.side]) >= JOIN: w.join_town(t, c.side)
			else: w.emit_town(t)
		b.emit("treasury", {})
	else:
		for u in hunters(b):
			u.mv_buff = 0
			if u.id in c.spent: u.acted = true; u.away = false
	w.state.chase = {}
	b.emit("chase", {"what": "end", "field": f.get("id", 0), "side": c.side, "k": c.k, "caught": int(c.caught), "got": bool(c.got), "gold": int(c.get("gold", 0))})
	if f.size(): Fields._close(b, f, "broke")

# ------------------------------------------------------------------ when nobody is asked

## what a sensible player would do with it
static func best(b: Battle) -> String:
	var got := matches(b)
	if got.size() >= ENOUGH or got.any(func(x: Array) -> bool: return Fields._lord(x[1])): return "ride"
	return "baggage" if near(b).size() else "ride" if got.size() else "go"

## the whole of it for our side, for the bot: the choice and every order it gives them
static func play(b: Battle) -> void:
	if asking(b) and not choose(b, best(b)): return
	var id: int = _chase(b).get("field", 0)
	if not running(b): return
	if _chase(b).k == "baggage":
		var go := near(b)
		if go.size():
			b.order_move(go[0], wagon(b))
			if running(b): b.finish_unit(go[0])
	else:
		for x: Array in matches(b).duplicate():
			if b.over or not running(b) or int(_chase(b).field) != id: return
			if x[1].alive() and b.can_order(x[0]): b.order_attack(x[0], x[1], x[2])
	if running(b) and int(_chase(b).field) == id: done(b)

static func _near_slowly(b: Battle) -> Array[Unit]:
	var far := {}
	for u in _can_go(b):
		far.merge(_how_near(b, [u] as Array[Unit]))
		await b._breath()
	return _nearest(far)

## his pursuit of ours, a company at a time. Battle awaits it at the end of his turn
static func his(b: Battle) -> void:
	var w := _w(b)
	if w == null: return
	for f: Dictionary in Fields._all(b).duplicate():
		if f.broke != "A" or b.over: continue
		await b._breath()
		_open(b, f, "B")
		await b._breath()
		var rides: bool = War.FAC[w.state.foe].boss in RIDERS
		var go: Array[Unit] = []
		if not rides: go = await _near_slowly(b)
		var can := []
		if rides or go.is_empty():
			var run := prey(b)
			for u in hunters(b):
				can.append_array(Pursuit.reach_of(b, [u] as Array[Unit], run))
				await b._breath()
			can = Pursuit._match_up(b, can)
			await b._breath()
		if rides and can.is_empty(): go = await _near_slowly(b)
		var k := "ride" if can.size() else "baggage" if go.size() else "go"
		_start(b, k)
		b.log_chron({"ride": "They came after our men.", "baggage": "They let our men run and went for the baggage.", "go": "They let our men go."}[k], "bad")
		if k == "baggage": b.move_unit(go[0], wagon(b)); go[0].acted = true
		for x: Array in can if k == "ride" else []:
			await b._breath()
			var u: Unit = x[0]
			var rg := b.move_range(u)
			if b.over or not u.alive() or not x[1].alive() or not rg.has(x[2].i): continue
			if x[2] != b.hex_of(u): b.move_unit(u, x[2], rg)
			if u.alive() and x[1] in b.targets_from(u, b.hex_of(u)): b.attack(u, x[1])
			u.acted = true
		done(b)
