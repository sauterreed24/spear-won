class_name Standing
extends RefCounted
## What each of your companies does when you give it no order of its own. In War Unit.order is one of three, and in a story
## or single battle, where nobody is asked, everybody goes by the first:
## "with" (every company starts so): it keeps within KEEP hexes of the general, or stays by the fight it is in, and
## strikes only when it comes off better. Shooters shoot from the safest hex in range. It leaves the militia of a free town
## alone until you have struck them, and never walks out of a town of yours that would be left empty.
## Whoever keeps with the army is also bound by this, in every kind of battle: it starts no fight the forecast says it loses,
## nor any with nobody of ours near it. A company under WEAK of its men doesn't march off to fight hand to hand. Shooters
## go nowhere the enemy could get at them unless there's a line in front of them. Nobody wades a river unless there are
## friends on the other side or the army has gone on without him, and nobody walks under falling stones (_ground, _fair,
## _exposed).
## In a story battle the army is wherever the general is and wherever a company has had its orders, whichever is nearer (anchor).
## "hold": it stands. It strikes back, and strikes whoever is beside it (or in range from where it stands) when it comes
## off better.
## "advance": it goes for the nearest enemy, as every company did before R21. Even so it leaves a town alone while you are
## courting it with envoys.
## will_do() is what the company would do if the turn ended now, and act() does exactly that. Nobody rolls a die to
## find out. The companies go one after another, so each is told where those before it will be standing.

const ORDERS := ["with", "hold", "advance"]
const NAMES := {"with": "Stay with the army", "hold": "Hold here", "advance": "Go at them"}
const DESC := {
	"with": "Keeps within 2 hexes of your general, or stays in the fight it's in. Strikes when it comes off better. Leaves free towns alone unless you strike first",
	"hold": "Stands where it is. Strikes what's beside it when it comes off better",
	"advance": "Goes for the nearest enemy, whatever it costs. Leaves a town alone while your envoys are talking to it"}
const KEEP := 2               ## hexes from the general, or from where it's fighting
const BETTER := 1.15          ## it has to deal this many times what it takes
const DEAR := 0.45            ## and never lose more than this share of the men it has left to one answering blow
const KILL := 25.0            ## what finishing somebody off is worth, in strength
const WATCHED := 0.6          ## how much a hex is minded for each enemy who could strike there, by a company that fights hand to hand
const EXPOSED := 12.0         ## and by one that doesn't
const FRESH := 1              ## turns after your own blow at a town's militia that the rest may join in
const WEAK := 0.55            ## a company with less than this share of its men looks to itself first
const SCREEN := 2             ## how near a shooter one of our line has to stand to be in front of him
const EXPECT := 0.85          ## what a blow is likely to come to, of what it would do from the front
const COMES := 10             ## hexes it will come from to a fight its friends are in
const NOBODY := {"go": null, "strike": -1}
const SURE := 0.5             ## a blow this likely to finish them is worth striking at a bad match

## can the three orders be given here
static func on(b: Battle) -> bool: return b.mode == "war" and b.scenario != null

## does this company go by them. (The bot tells its companies "advance" in a story battle, which no player can)
static func rules(b: Battle, u: Unit) -> bool: return b.mode == "war" or u.order in ["with", "hold"]

static func of(u: Unit) -> String: return u.order if u.order in ORDERS else "with"

## the player's word to one company. It lasts until he gives it another
static func give(b: Battle, u: Unit, order: String) -> void:
	if not on(b) or u == null or u.side != "A" or u.hero or not order in ORDERS: return
	var was := of(u)
	u.order = order
	if was != order: b.emit("order", {"id": u.id, "order": order, "was": was})

## what this company would do if the turn ended now: {go: Cell, strike: the unit it would strike, or -1}
static func will_do(b: Battle, u: Unit) -> Dictionary:
	if not u.alive(): return NOBODY.duplicate()
	var all := plan(b)
	return all.get(u.id, {"go": b.hex_of(u), "strike": -1})

## the same for everybody who will move by himself, in the order they go: {unit id: {go, strike}}. Kept until something changes
static func plan(b: Battle) -> Dictionary:
	var who := pending(b)
	var key := _key(b, who)
	if _knows(b, key): return b.standing[1]
	var out := {}
	var wing := _wing_goes(b)
	var men := who + _keys(wing)
	var was := _spots(b, men)
	for u: Unit in wing: b.place_unit(u, wing[u])
	for u in who: _next(b, u, was, out)
	_back(b, men, was)
	b._look_again()
	b.standing = [key, out]
	return out

## the same answer, a company at a time with room for the screen to draw between them. Between two of them everybody stands
## where he really does. False when the field has changed meanwhile, or `stale` says nobody wants it any more
static func plan_slowly(b: Battle, stale := Callable()) -> bool:
	if not b.breathe.is_valid(): plan(b); return true
	var who := pending(b)
	var key := _key(b, who)
	if _knows(b, key): return true
	var out := {}
	var wing := _wing_goes(b)
	var men := who + _keys(wing)
	var was := _spots(b, men)
	var seen := [b._threat_key, b._threat_map]      # what they all go by, and nobody else in between
	for u in who:
		var his := [b._threat_key, b._threat_map]
		b._threat_key = seen[0]; b._threat_map = seen[1]
		for o: Unit in wing: b.place_unit(o, wing[o])
		for o in who: if out.has(o.id) and out[o.id].go != was[o]: b.place_unit(o, out[o.id].go)
		_next(b, u, was, out)
		_back(b, men, was)
		seen = [b._threat_key, b._threat_map]
		b._threat_key = his[0]; b._threat_map = his[1]
		await b._breath()
		if (stale.is_valid() and stale.call()) or _key(b, pending(b)) != key: return false
	b._look_again()
	b.standing = [key, out]
	return true

## the marshal's companies go before ours do, so they are thought of as standing where his lines say they'll stop: {Unit: Cell}
static func _wing_goes(b: Battle) -> Dictionary:
	var out := {}
	if not Rivals.on(b) or b.phase != "player" or pending(b).is_empty(): return out
	var going := RivalMind.plan(b)
	for id: int in going: out[b.unit_by_id(id)] = going[id].back if going[id].back else going[id].go
	return out

static func _keys(d: Dictionary) -> Array[Unit]: return Array(d.keys(), TYPE_OBJECT, &"RefCounted", Unit)

static func _key(b: Battle, who: Array[Unit]) -> int: return hash([b.seen_now(), who.map(func(u: Unit) -> Array: return [u.id, u.order, u.goal_q, u.goal_r])])
static func ready(b: Battle) -> bool: return _knows(b, _key(b, pending(b)))
static func _knows(b: Battle, key: int) -> bool: return b.standing.size() > 0 and b.standing[0] == key

static func _spots(b: Battle, who: Array[Unit]) -> Dictionary:
	var was := {}
	for u in who: was[u] = b.hex_of(u)
	return was

static func _next(b: Battle, u: Unit, was: Dictionary, out: Dictionary) -> void:
	out[u.id] = think(b, u)
	if out[u.id].go != was[u]: b.place_unit(u, out[u.id].go)

## everybody back where he stands. (All off the map first, since some now stand where others were)
static func _back(b: Battle, who: Array[Unit], was: Dictionary) -> void:
	for u in who: b.occ.erase(b.hex_of(u).i)
	for u in who: u.q = was[u].q; u.r = was[u].r; b.occ[was[u].i] = u

static func pending(b: Battle) -> Array[Unit]:
	var L := b.side_units("A").filter(func(u: Unit) -> bool: return not u.acted and u.paid < 0 and not u.hero and not u.king and not u.routed and not u.unseen and u.wing == "" and rules(b, u) and not (on(b) and WarPursuit.owed(b, u)))
	# the line first and the shooters after it, so they know whom they're standing behind
	var out: Array[Unit] = []
	for far in [false, true]: for u: Unit in L: if _far(u) == far: out.append(u)
	return out

static func think(b: Battle, u: Unit) -> Dictionary:
	if of(u) == "advance" and not _besieging(b, u): return b.would_do(u, _manner(u))
	return _weigh(b, u)

## it stays where it is, whatever comes: told to, besieging, in a town of ours, or guarding the spear or the camp
static func _stays(b: Battle, u: Unit) -> bool:
	return of(u) != "with" or (b.scenario and b.scenario.keeps_post(u)) or keeps_town(b, u) or (not on(b) and (KingSpear.holds(b, u) or Army.holds(b, u)))

## skirmishers who go at them still keep out of reach
static func _manner(u: Unit) -> String: return "skirmish" if u.cls == "missile" or u.cls == "skirm" else "advance"

## the company has its turn: what `what` says, if that can still be done, and if not it thinks again. A coroutine when `slow`
static func act(b: Battle, u: Unit, what := {}, slow := false) -> void:
	if not u.alive() or u.routed or b.over: return
	if of(u) == "advance" and not _besieging(b, u):
		b.going_alone = true
		await b.ai_unit(u, _manner(u), -1, slow)
		b.going_alone = false
		return
	var here := b.hex_of(u)
	var rg := b.move_range(u)
	if what.is_empty() or (what.go != here and (not rg.has(what.go.i) or b.unit_at(what.go) != null)) or (what.strike >= 0 and _gone(b, what.strike)):
		what = _weigh(b, u)
	u.acted = true
	if what.go != here:
		b.move_unit(u, what.go, rg)
		if slow: await b._breath()
	elif what.strike < 0 and b.falling.has(here.i): ShipVolley.step_off(b, u)
	if not u.alive() or b.over: return
	if what.has("gate"):
		b.attack_gate(u, b.map.cells[int(what.gate)])
		return
	var t := b.unit_by_id(what.strike) if what.strike >= 0 else null
	if t == null or not t.alive() or not t in b.targets_from(u, b.hex_of(u)):
		b._stand(u, b._foes_of("A"))
		return
	b.attack(u, t)
	b.follow = {}      # (it doesn't step into the ground it has won: it keeps with the army)
	if b.over or not u.alive(): return
	if not u.second:
		if not on(b) and u.has_tr("away") and not u.routed: b._fall_back(u, b._foes_of("A"))
		return
	u.second = false; u.again = b.turn
	if slow: await b._breath()
	await act(b, u, {}, slow)

static func _gone(b: Battle, id: int) -> bool:
	var t := b.unit_by_id(id)
	return t == null or not t.alive()

# ------------------------------------------------------------------ whom it may strike

## a free town you have sent envoys to, whose goodwill you haven't thrown away since by striking at it
static func courted(w: War, t: Dictionary) -> bool:
	return t.side == "N" and War._i(t.env.get("A", 0)) > 0 and War._i(t.fav.get("A", 0)) > 0 and not t.has("hit")

## the free town this company of militia stands for, {} for anybody else
static func town_of(w: War, d: Unit) -> Dictionary:
	if d.side != "N": return {}
	for t: Dictionary in w.state.towns: if t.side == "N" and HexMap.dist(w.cell(t), d) <= 1: return t
	return {}

## may a company with that order go for this one without being told
static func may_strike(b: Battle, order: String, d: Unit) -> bool:
	if d.side != "N": return true
	var w := b.scenario as War
	var t := town_of(w, d)
	if order == "his": return t.size() > 0 and War._i(t.i) in Counsel.of(w).own.get("plan", {}).get("targets", [])      # he's after one thing, and starts no other war on the way (Counsel)
	if t.is_empty(): return order == "advance"
	if courted(w, t): return false
	return order == "advance" or (t.has("hit") and b.turn - War._i(t.hit) <= FRESH)

## does this blow pay: it deals more than it takes, and the answer doesn't cost too much of what's left
static func pays(u: Unit, d: Unit, f: Dictionary) -> bool:
	if f.c == null: return true
	return gain(d, f) >= f.c.dmg * BETTER and f.c.dmg <= u.hp * DEAR

static func gain(d: Unit, f: Dictionary) -> float: return minf(f.a.dmg, d.hp) + f.kill_p * KILL

# ------------------------------------------------------------------ keeping with the army, and holding

## has it a town under siege, which it won't leave for anybody
static func _besieging(b: Battle, u: Unit) -> bool:
	if not on(b): return false
	var t := (b.scenario as War).town_at(b.hex_of(u))
	return not t.is_empty() and not t.siege.is_empty() and t.siege.side == u.side

## it stays in the town it's in: it is besieging it, or the town is ours and there's nobody else in it (there never is room for two)
static func keeps_town(b: Battle, u: Unit) -> bool:
	if not on(b): return false
	var t := (b.scenario as War).town_at(b.hex_of(u))
	return not t.is_empty() and (t.side == u.side or _besieging(b, u))

## has it somebody beside it that it means to fight. A free town's militia who are only standing at their gate aren't a fight, and it goes on past them
static func _fighting(b: Battle, u: Unit) -> bool:
	for n in b.map.neighbors(b.hex_of(u)):
		var o := b.unit_at(n)
		if o and o.alive() and o.side != u.side and not o.routed and not o.unseen and may_strike(b, of(u), o): return true
	return false

## the hex it keeps to
static func anchor(b: Battle, u: Unit) -> Cell:
	var here := b.hex_of(u)
	if not on(b): return _line(b, u)
	if _fighting(b, u) or (Fields.of(b, u).size() and b.nearest_dist(u, b.side_units("B")) <= KEEP + 1): return here
	var h := b.hero_of("A")
	if h: return b.hex_of(h)
	# with the general carried off they keep to the biggest body of our men
	var L := Scheme.packs(b.scenario, "A")
	return Scheme.middle(b.scenario, L[0]) if L.size() and L[0].size() > 1 and not u in L[0] else here

## the same in a story battle: where it is while it's in the fight with friends near. Otherwise the general or whoever has had
## his orders (the king and the marshal's companies among them, who have theirs from somebody else): the nearest of those in
## the fight if there are any within COMES, and if not the nearest
static func _line(b: Battle, u: Unit) -> Cell:
	var here := b.hex_of(u)
	var foes := b.side_units("B").filter(func(o: Unit) -> bool: return not o.routed and o.ai != "watch")
	if b.in_contact(u) or (_near(b, u, here) > 0 and b.nearest_dist(u, foes) <= KEEP + 1): return here
	if Rivals.on(b) and int(Rivals.of(b).tied) == u.id and b.turn < Rivals.TIED: return b.hex_of(Rivals.men(b)[0])
	var best := here
	var bd := 99
	for o in b.side_units("A"):
		if o == u or o.routed or _far(o) or not (o.hero or o.king or o.wing != "" or o.acted or o.paid >= 0): continue
		var d := HexMap.dist(o, u)
		if d <= COMES and b.nearest_dist(o, foes) <= KEEP + 1: d -= COMES
		if d < bd: bd = d; best = b.hex_of(o)
	return best

## how many of ours who fight hand to hand stand within KEEP of that hex
static func _near(b: Battle, u: Unit, h: Cell) -> int:
	var n := 0
	for o in b.side_units("A"): if o != u and not _far(o) and not o.routed and not o.unseen and HexMap.dist(o, h) <= KEEP: n += 1
	return n

## every hex within KEEP dry steps of a friend: the ground the army stands on
static func _dry(b: Battle, u: Unit) -> Dictionary:
	var out := {}
	for o in b.side_units("A"):
		if o == u or o.routed or o.unseen: continue
		var rim: Array[Cell] = [b.hex_of(o)]
		if rim[0].water(): continue
		out[rim[0].i] = true
		for step in KEEP:
			var next: Array[Cell] = []
			for c in rim: for n in b.map.neighbors(c): if not n.water() and n.cost() < 99: next.append(n); out[n.i] = true
			rim = next
	return out

## where it may go without being told: {cell index: as in move_range}. Not under falling stones or through fire, and not into
## water or over it unless there are friends where it comes out. `behind`: the army has gone on without it, and then it may
## wade after it where nobody can strike it
static func _ground(b: Battle, u: Unit, rg: Dictionary, hot: Dictionary, behind: bool) -> Dictionary:
	var here := b.hex_of(u)
	var out := {}
	var dry := {}
	var no: Dictionary = b.scenario.keeps_off(u) if b.scenario else {}
	for i: int in rg:
		if no.has(i) and i != here.i: continue
		var h: Cell = rg[i].h
		if h == here: out[i] = rg[i]; continue
		if b.falling.has(i) or h.fire > 0: continue
		if _wades(rg, i):
			if dry.is_empty(): dry = _dry(b, u); dry[-1] = true
			if not dry.has(i) and not (here.water() and not h.water()) and not (behind and hot.get(i, 0) == 0): continue
		out[i] = rg[i]
	return out

static func _wades(rg: Dictionary, i: int) -> bool:
	var c: Cell = rg[i].h
	while c != null:
		var from: Cell = rg[c.i].prev if rg.has(c.i) else null
		if c.water() and (from != null or not rg.has(c.i)): return true
		c = from
	return false

static func _far(u: Unit) -> bool: return u.cls in ["missile", "skirm", "siege"]

## ground this company has no business on: a shooter who two or more of them could get at with none of our line in front of
## him, and anybody already cut up who would be finished there next turn. `blows` is what each of theirs would do to him,
## the hardest first (_blows)
static func _exposed(b: Battle, u: Unit, h: Cell, n: int, blows: Array) -> bool:
	if n == 0: return false
	var goes := h != b.hex_of(u)
	if _far(u) and n >= (1 if goes else 2) and not _behind(b, u, h): return true
	if u.hp >= u.maxhp * WEAK:
		if not goes: return false
		# a whole company goes nowhere it could be cut down in a turn, with its friends there to take their share of the blows
		n = ceili(float(n) / (1 + _near(b, u, h)))
	if blows.is_empty(): blows.append_array(_blows(b, u))
	var sum := 0.0
	for i in mini(n, blows.size()): sum += blows[i]
	return sum >= u.hp

## may it strike this blow without being told: it comes off better, it isn't the wrong arm coming at their front, and if it
## has to march for it there are friends near and it's fit to go
static func _fair(b: Battle, u: Unit, d: Unit, h: Cell, f: Dictionary) -> bool:
	if not pays(u, d, f) and (on(b) or RivalMind.breaks(b, u, d, f) < SURE): return false
	if f.ranged or f.kill_p >= SURE and h == b.hex_of(u): return true
	if DB.counter(u.cls, d.cls) < 1.0 and f.a.flank == 0 and not d.routed and f.kill_p < SURE: return false
	return h == b.hex_of(u) or (u.hp >= u.maxhp * WEAK and _near(b, u, h) > 0)

static func _behind(b: Battle, u: Unit, h: Cell) -> bool:
	var foe: Unit = null
	for o in b.side_units("B"): if not o.routed and (foe == null or HexMap.dist(o, h) < HexMap.dist(foe, h)): foe = o
	if foe == null: return true
	var d := HexMap.dist(foe, h)
	return b.side_units("A").any(func(o: Unit) -> bool: return o != u and not _far(o) and not o.hero and not o.routed and HexMap.dist(o, h) <= SCREEN and HexMap.dist(o, foe) < d)

static func _blows(b: Battle, u: Unit) -> Array:
	var here := b.hex_of(u)
	var L := []
	for o in b.side_units("B"):
		if o.routed or HexMap.dist(o, here) > 12: continue
		L.append(b.calc(o, u, b.hex_of(o), o.rng.y > 1).dmg * EXPECT)
	L.sort(); L.reverse()
	return L

static func _weigh(b: Battle, u: Unit) -> Dictionary:
	var here := b.hex_of(u)
	if b.scenario and b.scenario.keeps_still(u): return {"go": here, "strike": -1}
	var order := "hold" if of(u) == "advance" else of(u)
	var stay := _stays(b, u)
	var foes: Array[Unit] = b._foes_of("A").filter(func(o: Unit) -> bool: return o.ai != "watch" and may_strike(b, order, o) and not (b.scenario and b.scenario.spares(o)))
	var at := here if stay else anchor(b, u)
	var hot := b.threats(u)
	var rg: Dictionary = {here.i: {"c": 0, "prev": null, "h": here}} if stay else _ground(b, u, b.move_range(u), hot, HexMap.dist(here, at) > KEEP)
	var blows := []           # worked out by whoever wants them first (_exposed)
	var last := {}            # what it could do from here if there's nowhere better to be
	var best := {}
	var ls := -1e9
	var bs := -1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		if h != here and (h.t == "town" and on(b) or HexMap.dist(h, at) > KEEP and (on(b) or _near(b, u, h) == 0)): continue
		var tight := not stay and _exposed(b, u, h, hot.get(i, 0), blows)
		if tight and h != here: continue
		for d in b.targets_from(u, h, foes):
			if u.cls == "siege" and h != here: continue      # an engine that has moved can't shoot
			var f := b.forecast(u, d, h)
			if not _fair(b, u, d, h, f): continue
			var n: int = hot.get(i, 0)
			var beside := b.map.neighbors(h).any(func(c: Cell) -> bool: var o := b.unit_at(c); return o != null and o.side != u.side and not o.routed and o.side != "N")
			var s: float = gain(d, f) - (f.c.dmg if f.c else 0.0) + b.terr_def(h, u) * 25.0 + f.a.flank * 8.0
			s -= n * EXPOSED + (30.0 if beside else 0.0) if _far(u) else n * WATCHED * 5.0
			if h != here: s -= 0.5
			if tight:
				if s > ls: ls = s; last = {"go": h, "strike": d.id}
			elif s > bs: bs = s; best = {"go": h, "strike": d.id}
	if best.size(): return best
	if u.cls == "siege" or u.cls == "missile" or u.d.has("struct"): for g in b.struct_targets(u, here): return {"go": here, "strike": -1, "gate": g.i}
	if stay: return {"go": here, "strike": -1}
	var to := _errand(b, u, rg, hot, blows)
	if to == null: to = _come_up(b, u, at, rg, hot, blows)
	return last if to == here and last.size() else {"go": to, "strike": -1}

## what lies within reach for the taking in a story battle, when it can be had without going out in front: the king's spear,
## their empty camp, or our own when it's in danger. Null when there's nothing
static func _errand(b: Battle, u: Unit, rg: Dictionary, hot: Dictionary, blows: Array) -> Cell:
	if on(b) or u.hp < u.maxhp * WEAK or b.in_contact(u): return null
	for c: Cell in [KingSpear.cell(b) if KingSpear.party(b, u) else null, Army.errand(b, u, rg)]:
		if c == null or not rg.has(c.i) or b.unit_at(c) != null: continue
		var n: int = hot.get(c.i, 0)
		if n == 0 or _near(b, u, c) > 0 and not _exposed(b, u, c, n, blows): return c
	return null

## with nobody to strike it closes up on the army, the foot on the side the enemy is and whoever shoots on the other
static func _come_up(b: Battle, u: Unit, at: Cell, rg: Dictionary, hot: Dictionary, blows: Array) -> Cell:
	var here := b.hex_of(u)
	var beside := b.in_contact(u)
	var bad := _exposed(b, u, here, hot.get(here.i, 0), blows) or b.falling.has(here.i)
	var weak := u.hp < u.maxhp * WEAK
	if at == here and not bad and not (_far(u) and beside): return here
	if HexMap.dist(here, at) <= KEEP and not bad and not (_far(u) and (beside or hot.get(here.i, 0) > 1)): return here
	var walk := {} if HexMap.dist(here, at) <= KEEP + 1 else b.walk_field(u, at)
	var foe: Unit = null
	for o in b.side_units("B"): if not o.routed and (foe == null or HexMap.dist(o, at) < HexMap.dist(foe, at)): foe = o
	if foe and HexMap.dist(foe, at) > KEEP * 5: foe = null
	var best := here
	var bs := 1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		if h.t == "town" and h != here: continue
		var d := HexMap.dist(h, at)
		var s: float = maxf(0.0, (walk.get(i, 60.0) if walk.size() else float(d)) - KEEP) * 4.0 + (1.5 if d < 1 else 0.0)
		if foe: s += HexMap.dist(h, foe) * (-0.6 if _far(u) or weak else 0.3)
		s += hot.get(i, 0) * (2.0 if _far(u) else 0.4) - b.terr_def(h, u) * 1.5 + rg[i].c * 0.02
		# (it would sooner leave the army for a turn than be cut down with it)
		if s < bs and _exposed(b, u, h, hot.get(i, 0), blows): s += 15.0 + 9.0 * hot.get(i, 0)
		# nor does it stand out in front of everybody, or anywhere they can get at it with nobody beside it
		if s < bs and h != here and hot.get(i, 0) > 0 and hot.get(i, 0) >= hot.get(here.i, 0) and _near(b, u, h) == 0: s += 12.0
		# and cut up as it is it goes no nearer to anybody who could be on it next turn, not even behind the general
		if weak and foe and hot.get(i, 0) > 0 and HexMap.dist(h, foe) < HexMap.dist(here, foe): s += 30.0
		if h == here and b.falling.has(i): s += 40.0
		if s < bs: bs = s; best = h
	return best
