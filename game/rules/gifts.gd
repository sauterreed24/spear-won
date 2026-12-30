class_name Gifts
extends RefCounted
## The one thing each town has, for whoever holds it, and the shore Macedon landed on, for the whole war.
## A town's gift sleeps while the town is besieged, restless or cut off, and a free town's helps nobody.
## War.state.gifts: {got: {town name: "A" / "B"} the one-off gifts and who had them, drained: is Kamarina's marsh gone,
## borrowed: is Segesta's silver not its own, counted: has your envoy looked, wine: the turn Morgantina last sent some,
## men: the unit id of Halicyae's own company, men_due: the turn it turns out again, struck: [turn, side, unit id] of the
## last blow into Motya}
##
## Which gifts are awake is worked out in refresh() and kept in War.memo, because a march asks for every kind of ground.
## Whoever changes who holds a town, its siege, its unrest or the roads calls refresh() afterwards.

## the hover words. The first eight are the great towns
const TOWNS := {
	"Akragas": "Horses. Riders cost half here and come a level up, with no stables. Each one you buy puts the price up for a while",
	"Henna": "Grain. None of your companies goes hungry anywhere",
	"Syracuse": "The arsenal. Stone-throwers at half price, with no workshop",
	"Panormus": "The harbour. Voyages from here take one turn and cost nothing",
	"Messana": "The strait. No enemy ship passes within 3 hexes, and it pays 100 more a turn",
	"Himera": "Hot springs. A company in or beside the town heals 40 a turn",
	"Segesta": "The treasury. 3,000 to the first who takes it, unless the silver is borrowed. An envoy can count it first",
	"Lilybaeum": "The great ditch. Sieges take 2 turns more, and engines don't shorten them",
	"Gela": "The congress of 424. 15 more to spend on terms at the peace table",
	"Selinus": "The quarries. Walls and buildings cost a third less in all your towns",
	"Katane": "Charondas's laws. Towns you take are never restless",
	"Leontini": "Gorgias's town. Envoys cost half",
	"Tauromenion": "The crag. Enemies must stop on any hex beside it",
	"Kamarina": "The marsh. Attackers standing in it hit 25% softer. Drain it and it pays 150 a turn, but you lose the marsh for good",
	"Morgantina": "Wine. One for your baggage every 3 turns",
	"Entella": "Campanians. Hire them here for 800, whoever you are",
	"Agyrion": "Agyris's ambushers. Enemies within 4 hexes go hungry",
	"Kentoripa": "The lookout. You see his base from 9 hexes. While he holds it you must be within 2",
	"Kale Akte": "Ducetius's Sicels. Free inland towns warm to you by 8 a turn",
	"Herbita": "Archonides the founder. Any company can found a city, at half price",
	"Hippana": "The high passes. Hills cost your companies nothing extra",
	"Makella": "Hard to storm. The first company to take it goes up a level",
	"Heraclea": "Dion's welcome. Your first gift to any free town counts double",
	"Solus": "The headland. Enemies who land within 6 hexes can't act that turn",
	"Thermae": "Agathocles's birthplace. Once, 500 opens the gate of an enemy town within 8 hexes that has no walls and nobody in it",
	"Halicyae": "Its own men turn out. A free garrison comes back 3 turns after it's lost",
	"Iaitas": "Sheer rock. Only foot can besiege it",
	"Motya": "The causeway. Only one company a turn can strike into it",
}
## the eight the rest of the island is measured against
const GREAT := ["Akragas", "Henna", "Syracuse", "Panormus", "Messana", "Himera", "Segesta", "Lilybaeum"]
# what a town is worth, besides what it pays, in tens of drachmae
const WORTH_GREAT := 60
const WORTH := 30
const WORTH_COAST := 20
const WORTH_CAPITAL := 30

# the towns' gifts. Money is in tens of drachmae
const RIDERS := ["cav", "lcav"]
const NOT_ON_FOOT := ["cav", "lcav", "chariot", "ele", "siege"]
const HORSES_K := 0.5              ## Akragas
const HORSES_LVL := 1
const HORSES_UP := 0.25            ## of a rider's full price, for each one bought lately
const HORSES_MOST := 1.25          ## and it never goes over this much of it
const HORSES_FALL := 2             ## turns it takes the price to come down again by one of them
const ENGINES_K := 0.5             ## Syracuse
const STRAIT := 3                  ## Messana: hexes of water shut to the other side
const STRAIT_PAY := 10
const SPRINGS := 40                ## Himera: strength got back in a turn, the town's own care counted in
const SILVER := 300                ## Segesta
const SILVER_BORROWED := 60
const BORROWED_ODDS := 1.0 / 3.0
const DITCH := 2                   ## Lilybaeum
const QUARRIES_K := 2.0 / 3.0      ## Selinus
const ENVOYS_K := 0.5              ## Leontini
const MARSH := 0.75                ## Kamarina
const MARSH_R := 2                 ## hexes from the town that still count as its marsh
const MARSH_SIDES := 2             ## hexes of it beside the town, and beside the beach of that name
const DRAINED_PAY := 15
const WINE_EVERY := 3              ## Morgantina
const WINE_HEART := 40             ## what it does for his company there, since he carries no supplies
const CAMPANIANS := 80             ## Entella: the price of a company
const AMBUSH_R := 4                ## Agyrion
const SICELS := 8                  ## Kale Akte: goodwill a turn
const FOUND_K := 0.5               ## Herbita
const DION := 2                    ## Heraclea
const HEADLAND := 6                ## Solus
const GATE_R := 8                  ## Thermae
const GATE_COST := 50
const MEN_BACK := 3                ## Halicyae
# the shores'
const TIMBER_K := 2.0 / 3.0        ## Naxos
const FARMLAND := 20               ## Eknomos
const WARM := 15                   ## Himera
const LOOKING_FOR_WORK := ["iberian", "slinger"]     ## Panormus bay

static func fresh() -> Dictionary: return {"got": {}, "drained": false, "borrowed": false, "counted": false, "wine": 0, "men": -1, "men_due": 0, "struck": []}

## a new war: is the silver of Segesta its own. Its own dice, so that the rest of the war falls as it would have
static func deal(w: War) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([w.battle.rng.seed, "the silver of Segesta"])
	w.state.gifts.borrowed = dice.randf() < BORROWED_ODDS

# ------------------------------------------------------------------ who has what

## why a town's gift helps nobody now, or "" when it's awake
static func asleep(w: War, t: Dictionary) -> String:
	if t.side == "N": return "" if t.has("friend") else "A free town's gift helps nobody"
	if Fall.burnt(w, t): return "Nothing left of it till the town is rebuilt"
	if not t.siege.is_empty(): return "Asleep while the town is besieged"
	if War._i(t.unrest) > 0: return "Asleep while the town is restless"
	if w.cut_off(t): return "Asleep while the town is cut off from the capital"
	return ""

## does this side hold the town, and is its gift awake
static func has(w: War, side: String, town: String) -> bool: return w.memo.get("on", {}).get(side, {}).has(town)
## did this side land on that shore (Landing.SHORES)
static func shore(w: War, side: String, key: String) -> bool: return w.state.shore.get("key", "") == key and w.state.shore.side == side
## is this the capital of a side that landed there. What a shore gives a place, it gives the capital, wherever the court is
static func _camp(w: War, side: String, t: Dictionary, key: String) -> bool: return shore(w, side, key) and t.get("cap", false) and t.side == side

static func _other(side: String) -> String: return "B" if side == "A" else "A"
## this town, for whoever holds it, by name and awake
static func _here(w: War, side: String, t: Dictionary, town: String) -> bool: return t.get("name", "") == town and has(w, side, town)

## the one price of a town: his schemes, the bot, the court and the peace all use it
static func worth(w: War, side: String, t: Dictionary) -> int:
	return w.town_income(t, side) + (WORTH_GREAT if t.name in GREAT else WORTH) + (WORTH_COAST if w.is_coast(w.cell(t)) else 0) + (WORTH_CAPITAL if t.cap else 0)

static func line(name: String) -> String: return TOWNS.get(name, "")
## its picture in data/icons.json. Icons.of_town says the same, but the rules don't reach into the view
static func icon(name: String) -> String: return "gift_" + name.to_lower().replace(" ", "_") if TOWNS.has(name) else ""

## what your envoys saw at Segesta, "" until they've looked or once the silver is gone
static func count(w: War) -> String:
	if not w.state.gifts.counted or w.state.gifts.got.has("Segesta"): return ""
	if w.state.gifts.borrowed: return "Your envoys counted it. Most of the plate is borrowed, and there's %s of their own." % War.dr(SILVER_BORROWED)
	return "Your envoys counted it. All %s of it is there." % War.dr(SILVER)

## after any change of side, siege, unrest or roads. It throws out what Sea keeps as well, since the water depends on the
## same things
static func refresh(w: War) -> void:
	var on := {"A": {}, "B": {}}
	for t: Dictionary in w.state.towns:
		if TOWNS.has(t.name) and asleep(w, t) == "": on[t.friend if t.side == "N" else t.side][t.name] = War._i(t.i)
	var stop := {"A": {}, "B": {}}
	for side: String in on:
		if on[side].has("Tauromenion"):
			for h in w.battle.map.neighbors(w.battle.map.cells[on[side].Tauromenion]): stop[_other(side)][h.i] = true
	w.memo = {"on": on, "stops": stop}
	w.battle.homes = {}      # and the way home for men who run (Fields)

## cells where this side's companies have to stop: {cell index: true}. Not to be changed by whoever asks
static func stops(w: War, side: String) -> Dictionary: return w.memo.get("stops", {}).get(side, {})

# ------------------------------------------------------------------ the start of a turn

static func turn(w: War, side: String) -> void:
	_wine(w, side)
	_sicels(w, side)
	_own_men(w, side)
	if side == "B":
		var open := gates(w, "B")
		if open.size() and w.gold("B") >= GATE_COST: buy_gate(w, "B", open[0])

static func _tell(w: War, town: String, side: String, s: String) -> void:
	w.battle.emit("gift", {"i": int(w.memo.on.get(side, {}).get(town, -1))})
	w.battle.log_chron(s, "good" if side == "A" else "bad")

static func _wine(w: War, side: String) -> void:
	var g: Dictionary = w.state.gifts
	var b := w.battle
	if not has(w, side, "Morgantina") or b.turn - int(g.wine) < WINE_EVERY: return
	if side == "A":
		var n := 0
		for k: String in b.sup: n += War._i(b.sup[k])
		if n >= Battle.SUP_MAX: return      # it waits until there's room in the baggage
		b.sup.wine = War._i(b.sup.get("wine", 0)) + 1
		_tell(w, "Morgantina", side, "Morgantina sent the army a cart of wine.")
	else:
		var u := b.unit_at(b.map.cells[w.memo.on.B.Morgantina])
		if not u or u.side != side: return
		u.mor = minf(u.mor_max, u.mor + WINE_HEART)
		_tell(w, "Morgantina", side, "%s are drinking Morgantina's wine." % b.chron_name(u))
	g.wine = b.turn

static func _sicels(w: War, side: String) -> void:
	if not has(w, side, "Kale Akte"): return
	for t: Dictionary in w.towns_of("N"):
		if w.is_coast(w.cell(t)) or Fall.friend(t, side): continue
		t.fav[side] = War._i(t.fav.get(side, 0)) + SICELS
		if t.fav[side] >= 100: w.join_town(t, side)
		else: w.emit_town(t)

## the town's own company turns out when nobody guards it. There is only ever one: while it's alive, wherever it has been
## marched to, there is no other
static func _own_men(w: War, side: String) -> void:
	if not has(w, side, "Halicyae"): return
	var g: Dictionary = w.state.gifts
	var b := w.battle
	var h: Cell = b.map.cells[w.memo.on[side].Halicyae]
	var men := b.unit_by_id(int(g.men))
	var about := (men != null and men.alive()) or Sea.ships(w, side).any(func(s: Dictionary) -> bool: return War._i(s.id) == int(g.men))
	if b.unit_at(h) or about: g.men_due = b.turn + MEN_BACK
	elif b.turn >= int(g.men_due):
		var u := b.mk_unit("militia", side, h.q, h.r, {"fac": w.fac_of(side), "order": "hold", "ai": "" if side == "A" else "hold", "guard": 0 if side == "A" else 1, "lvl": 2})
		g.men = u.id
		_tell(w, "Halicyae", side, "The men of Halicyae have turned out to guard their own walls.")

# ------------------------------------------------------------------ when a town changes hands

## `u` is the company that took it, null when it came over by treaty
static func taken(w: War, u: Unit, t: Dictionary, _was: String) -> void:
	var g: Dictionary = w.state.gifts
	var b := w.battle
	if t.name == "Morgantina": g.wine = b.turn
	if t.name == "Halicyae":
		var here := b.unit_at(w.cell(t))
		g.men = here.id if here and here.t == "militia" and here.side == t.side else -1
		g.men_due = b.turn + MEN_BACK
	if t.side == "A": WarTalk.say(w, "gift", {"town": t.name})
	if g.got.has(t.name): return
	if t.name == "Segesta":
		g.got.Segesta = t.side
		var n := SILVER_BORROWED if g.borrowed else SILVER
		w.state.gold[t.side] = w.gold(t.side) + n
		b.emit("gift", {"i": War._i(t.i)})
		b.emit("cell_text", {"i": War._i(t.i), "text": "+%s dr." % War.dr(n), "kind": "gold"})
		if t.side == "A": b.emit("treasury", {})
		b.log_chron(("Most of Segesta's silver was borrowed for show. %s of it was their own." if g.borrowed else "Segesta's treasury was full. %s drachmae in silver.") % War.dr(n), "gold" if t.side == "A" else "bad")
	elif t.name == "Makella" and u and u.lvl < 15:
		g.got.Makella = t.side
		b.emit("gift", {"i": War._i(t.i)})
		b.level_up(u)

## an embassy has arrived, whatever it was sent for
static func visited(w: War, side: String, t: Dictionary) -> void:
	if side != "A" or t.name != "Segesta" or w.state.gifts.counted: return
	w.state.gifts.counted = true
	w.battle.log_chron(count(w), "gold")

# ------------------------------------------------------------------ what a holder can order

## a town with Kamarina's marsh still beside it: "" when it can be drained, or why not
static func cant_drain(w: War, side: String) -> String:
	if w.state.gifts.drained: return "The marsh is gone"
	if not has(w, side, "Kamarina"): return "Kamarina has to be yours and at peace"
	return ""

## it pays from now on, whoever holds the town, and the marsh hinders nobody again. He never does it
static func drain(w: War, side: String) -> bool:
	if cant_drain(w, side) != "": return false
	w.state.gifts.drained = true
	_tell(w, "Kamarina", side, "Kamarina's marsh has been drained. It's good land now, and anybody can walk over it.")
	return true

## the enemy towns whose gate a man from Thermae could have opened, the best first. Empty once it has been done
static func gates(w: War, side: String) -> Array:
	if not has(w, side, "Thermae") or w.state.gifts.got.has("Thermae") or Peace.truce(w): return []
	var from: Cell = w.battle.map.cells[w.memo.on[side].Thermae]
	var out: Array = w.towns_of(_other(side)).filter(func(t: Dictionary) -> bool:
		return not t.cap and War._i(w.bld(t).get("walls", 0)) == 0 and w.battle.unit_at(w.cell(t)) == null and HexMap.dist(w.cell(t), from) <= GATE_R)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return worth(w, side, x) > worth(w, side, y))
	return out

static func buy_gate(w: War, side: String, t: Dictionary) -> bool:
	if w.gold(side) < GATE_COST or not t in gates(w, side): return false
	w.state.gold[side] = w.gold(side) - GATE_COST
	w.state.gifts.got.Thermae = side
	var was: String = t.side
	_tell(w, "Thermae", side, "A man from Thermae was paid %s and the gate of %s stood open in the morning." % [War.dr(GATE_COST), t.name])
	w.join_town(t, side, "%s woke up to %s in its streets." % [t.name, War.FAC[w.fac_of(side)].n])
	Will.add(w, was, Will.LOST, "lost")
	Will.add(w, side, Will.TAKEN, "taken")
	if side == "A": w.battle.emit("treasury", {})
	return true

# ------------------------------------------------------------------ where the rules ask

## what a company costs in this town, as a share of its price. t is {} when no town is meant
static func hire_k(w: War, side: String, t: Dictionary, kind: String) -> float:
	var d := DB.unit(kind)
	if d.cls in RIDERS and _here(w, side, t, "Akragas"): return minf(HORSES_MOST, HORSES_K + HORSES_UP * herd(w))
	if d.cls == "siege" and _here(w, side, t, "Syracuse"): return ENGINES_K
	if kind == "campanian" and _here(w, side, t, "Entella"): return float(CAMPANIANS) / float(d.cost)
	return 1.0

## how many riders Akragas has sold lately, to anybody. One is forgotten every HORSES_FALL turns
static func herd(w: War) -> int:
	var h: Array = w.state.gifts.get("herd", [0, 0])
	return maxi(0, War._i(h[0]) - (w.battle.turn - War._i(h[1])) / HORSES_FALL)

## a company has been raised here
static func hired(w: War, side: String, t: Dictionary, kind: String) -> void:
	if DB.unit(kind).cls in RIDERS and _here(w, side, t, "Akragas"):
		var n := herd(w)
		var h: Array = w.state.gifts.get("herd", [0, 0])
		# (the turns already waited for the next one to be forgotten aren't lost)
		var odd := (w.battle.turn - War._i(h[1])) % HORSES_FALL if n else 0
		w.state.gifts.herd = [n + 1, w.battle.turn - odd]

## kinds that can be raised here whatever has been built
static func hires(w: War, side: String, t: Dictionary) -> Array:
	var out := []
	if _here(w, side, t, "Akragas"): out = War.UNITS[w.fac_of(side)].map(func(row: Array) -> String: return row[0]).filter(func(k: String) -> bool: return DB.unit(k).cls in RIDERS)
	elif _here(w, side, t, "Syracuse"): out = ["lithobolos"]
	elif _here(w, side, t, "Entella"): out = ["campanian"]
	return out + LOOKING_FOR_WORK if _camp(w, side, t, "panormus") else out

## levels more than usual for a company raised here
static func hire_lvl(w: War, side: String, t: Dictionary, kind: String) -> int:
	return HORSES_LVL if DB.unit(kind).cls in RIDERS and _here(w, side, t, "Akragas") else 0

## what a building costs here, as a share of its price. Stone and timber together save no more than either
static func build_k(w: War, side: String, t: Dictionary, _bld: String) -> float:
	return minf(QUARRIES_K if has(w, side, "Selinus") else 1.0, TIMBER_K if _camp(w, side, t, "naxos") else 1.0)

## what an embassy costs this side, and what it brings
static func envoy_k(w: War, side: String) -> float: return ENVOYS_K if has(w, side, "Leontini") else 1.0
static func goodwill(w: War, side: String, t: Dictionary, n: int) -> int:
	n = Battle.jround(n * Fall.envoys_k(w, side))
	return n * DION if War._i(t.env.get(side, 0)) == 0 and has(w, side, "Heraclea") else n

## what a new city costs, and who may found one besides the general
static func found_k(w: War, side: String) -> float:
	if settles(w, side): return 0.0
	return FOUND_K if has(w, side, "Herbita") else 1.0
## has this side the settlers from Kale Akte still with it, waiting for their city
static func settles(w: War, side: String) -> bool: return shore(w, side, "kale") and War._i(w.state.get("founded" if side == "A" else "founded_b", 0)) == 0
static func founds(w: War, u: Unit) -> bool: return has(w, u.side, "Herbita")

## what a town pays besides, in tens of drachmae a turn. For a side that doesn't hold it, what it would pay once it's quiet
static func pays(w: War, side: String, t: Dictionary) -> int:
	var n := FARMLAND if _camp(w, side, t, "eknomos") else 0
	if t.side == side and not has(w, side, t.name): return n
	return n + (STRAIT_PAY if t.name == "Messana" else DRAINED_PAY if t.name == "Kamarina" and w.state.gifts.drained else 0)

## this company never goes hungry, and this one does however near its towns are
static func feeds(w: War, u: Unit) -> bool: return has(w, u.side, "Henna")
static func starves(w: War, u: Unit) -> bool:
	return has(w, _other(u.side), "Agyrion") and HexMap.dist(u, w.battle.map.cells[w.memo.on[_other(u.side)].Agyrion]) <= AMBUSH_R

## strength got back each turn on this hex, besides what the ground gives
static func heal(w: War, u: Unit, h: Cell) -> int:
	var n := 0
	if has(w, u.side, "Himera") and HexMap.dist(h, w.battle.map.cells[w.memo.on[u.side].Himera]) <= 1: n = maxi(0, SPRINGS - h.heal())
	var cap := w.cap_cell(u.side) if shore(w, u.side, "himera") else null
	if cap and HexMap.dist(h, cap) <= 1: n = maxi(n, WARM)
	return n

## the ground itself, which a siege doesn't put to sleep: the holder has the town and nothing else is wrong there
static func _stands(w: War, t: Dictionary, town: String) -> bool:
	return t.name == town and t.side != "N" and War._i(t.unrest) == 0 and not w.cut_off(t)
## turns more that a siege takes, whether engines shorten it, and whether this company can take or besiege the town at all
static func siege_more(w: War, t: Dictionary) -> int: return DITCH if _stands(w, t, "Lilybaeum") else 0
static func engines_count(w: War, t: Dictionary) -> bool: return not _stands(w, t, "Lilybaeum")
static func besieges(w: War, u: Unit, t: Dictionary) -> bool: return not u.cls in NOT_ON_FOOT or not _stands(w, t, "Iaitas")

## turns of unrest in a town this side has just taken
static func unrest(w: War, side: String, _t: Dictionary, n: int) -> int: return 0 if has(w, side, "Katane") else n

## what a step onto this ground costs. c is what it costs without. Asked once for each kind of ground in a march
static func step(w: War, u: Unit, h: Cell, c: int) -> int:
	if h.t == "hill" and c < 99 and has(w, u.side, "Hippana"): return c - h.cost() + int(DB.ter("plain").c)
	return c

## a blow struck from this hex, as a share of what it would do. The reason goes into `mods`
static func hit(w: War, _a: Unit, d: Unit, from: Cell, mods: Array) -> float:
	if from.t != "marsh" or w.state.gifts.drained or not has(w, d.side, "Kamarina") or HexMap.dist(from, w.battle.map.cells[w.memo.on[d.side].Kamarina]) > MARSH_R: return 1.0
	mods.append(["Kamarina's marsh", MARSH])
	return MARSH

## can this company strike into that hex from there. The danger display asks the same
static func strikes_into(w: War, u: Unit, _from: Cell, to: Cell) -> bool:
	var foe := _other(u.side)
	if u.side == "N" or not has(w, foe, "Motya") or int(w.memo.on[foe].Motya) != to.i: return true
	var s: Array = w.state.gifts.struck
	return s.is_empty() or int(s[0]) != w.battle.turn or s[1] != u.side or int(s[2]) == u.id

## a blow is on its way
static func struck(w: War, a: Unit, d: Unit) -> void:
	if a.side != "N" and has(w, d.side, "Motya") and w.battle.hex_of(d).i == int(w.memo.on[d.side].Motya): w.state.gifts.struck = [w.battle.turn, a.side, a.id]

# ------------------------------------------------------------------ on the map

## the marsh at Kamarina, beside the town and beside the beach, once the roads are in. It leaves them alone
static func marsh(w: War) -> void:
	var at: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.name == "Kamarina").map(w.cell)
	if Landing.shores(w).has("kamarina"): at.append(w.battle.map.cells[Landing.shores(w).kamarina])
	for h: Cell in at:
		var n := MARSH_SIDES
		for c in w.battle.map.neighbors(h):
			if n > 0 and c.cost() < 99 and not c.t in ["road", "town", "ford", "river"]: c.t = "marsh"; n -= 1
