class_name Landing
extends RefCounted
## Where Macedon comes ashore. The coast is the same on every map of a size, so the shores are a fixed table for each size
## and enemy: far enough from his seat, touching open water, with room for the army. The map keeps the towns off them and
## levels them before anything else is placed, so the ground never changes after a landing.
## War.state.landing: {} once ashore, else {side, key, i, turn, army: [[kind, level], ...]}
## War.state.shore: {} or {side, key}, for the whole war

## what each shore gives. The key is what the state keeps
const SHORES := {
	"naxos": {"n": "Naxos", "gift": "Etna's timber. Buildings at the beach cost a third less"},
	"kale": {"n": "Kale Akte", "gift": "Settlers. Your first city is free. It starts as a town with a market, and a company to hold it"},
	"eknomos": {"n": "Eknomos", "gift": "Farmland. The capital pays 200 more a turn"},
	"kamarina": {"n": "Kamarina", "gift": "Marsh on two sides of the beach"},
	"pachynos": {"n": "Pachynos", "gift": "An early start. 1,000 more in the chest"},
	"leontini": {"n": "Leontini shore", "gift": "Exiles. One level 2 hoplite company joins"},
	"akragas": {"n": "Akragas's harbour", "gift": "Oil and wine. Two more wines and a kit"},
	"heraclea": {"n": "Heraclea", "gift": "Dion's welcome. The two nearest free towns start at 40 goodwill"},
	"selinus": {"n": "Selinus", "gift": "Stone lying cut. The beach starts with walls 2"},
	"drepana": {"n": "Drepana", "gift": "The Sickle. Ships from the capital sail free, storm or not"},
	"panormus": {"n": "Panormus bay", "gift": "Men looking for work. The capital hires Iberians and slingers"},
	"himera": {"n": "Himera", "gift": "Warm springs. Companies in or beside the beach heal 15 a turn"},
}
## [column, row] of each shore, by the size of the island and whose seat it has to be clear of
const AT := {
	"s": {
		"car": {"naxos": [19, 5], "kale": [15, 4], "eknomos": [11, 11], "kamarina": [14, 13], "pachynos": [18, 15], "leontini": [19, 10]},
		"rom": {"eknomos": [10, 11], "pachynos": [18, 15], "heraclea": [7, 9], "selinus": [4, 7], "drepana": [2, 4], "panormus": [6, 2]},
		"syr": {"heraclea": [7, 9], "selinus": [4, 7], "drepana": [2, 4], "panormus": [6, 2]}},
	"m": {
		"car": {"naxos": [21, 5], "kale": [16, 4], "eknomos": [12, 13], "pachynos": [19, 17], "leontini": [20, 11]},
		"rom": {"pachynos": [19, 17], "akragas": [11, 12], "heraclea": [8, 10], "selinus": [5, 8], "drepana": [2, 4], "panormus": [5, 3], "himera": [10, 4]},
		"syr": {"heraclea": [8, 10], "selinus": [5, 8], "drepana": [2, 4], "panormus": [5, 3], "himera": [10, 4]}},
	"l": {
		"car": {"naxos": [26, 7], "kale": [19, 5], "eknomos": [15, 15], "kamarina": [20, 18], "pachynos": [25, 20], "leontini": [25, 13]},
		"rom": {"eknomos": [15, 15], "kamarina": [20, 18], "pachynos": [25, 20], "heraclea": [10, 12], "selinus": [6, 10], "drepana": [2, 5], "panormus": [8, 3], "himera": [12, 5]},
		"syr": {"heraclea": [10, 12], "selinus": [6, 10], "drepana": [2, 5], "panormus": [8, 3], "himera": [12, 5]}},
}
## no shore on offer is nearer his seat than this
const FAR := {"s": 13, "m": 14, "l": 17}
const TOWN_GAP := 2              ## and no town is nearer a shore than this
const NEAR := 6                  ## a town this close counts as beside it
const LVL := 2                   ## the level of the companies aboard
const MARCH := 4                 ## hexes a turn, for "5 turns away"
const SAFE := 18                 ## the bot likes this much room, and takes TOO_NEAR off for every hex less
const TOO_NEAR := 5
const COMES := 2                 ## Macedon as the enemy lands as its own turn of this number begins
const LIKELY := [50, 30, 20]     ## how he picks among the shores with the most town beside them, best first
const SHAKEN := 20               ## morale lost by a company that lands beside yours

# what the shores give at the landing. The rest of it lasts all war and is in Gifts
const HEAD_START := 100          ## Pachynos, in tens of drachmae
const EXILES := ["hoplite", 2]   ## Leontini shore
const PRESS_WINE := 2            ## Akragas's harbour
const PRESS_KIT := 1
const WELCOME := 40              ## Heraclea: goodwill in the free towns nearest
const WELCOME_N := 2
const CUT_STONE := 2             ## Selinus: the level of the walls

## With this on, War.create puts Macedon ashore at once, whoever leads it, on the shore the bot likes best. The tests and
## the pictures behind the menus like it so. Off, your Macedon waits for you to choose a shore with nobody on the island and
## no capital, and theirs is seen off the coast on turn 1 and lands on turn COMES
static var by_itself := true

## the shores Macedon can choose from in this war: {key: cell index}. Empty when Macedon isn't in it
static func shores(w: War) -> Dictionary:
	var out := {}
	if not "mac" in [w.state.pfac, w.state.foe]: return out
	var his: String = w.state.foe if w.state.pfac == "mac" else w.state.pfac
	var table: Dictionary = AT[w.state.size][his]
	for k: String in table: out[k] = w.battle.map.at(table[k][0], table[k][1]).i
	return out

## the same as cells, for War._gen_map, before the towns are dealt
static func reserve(w: War) -> Array:
	return shores(w).values().map(func(i: int) -> Cell: return w.battle.map.cells[i])

## level the shores and the land beside them. Kamarina gets its marsh once the roads are in (Gifts.marsh)
static func prepare(w: War) -> void:
	for h: Cell in reserve(w):
		for c: Cell in [h] + w.battle.map.neighbors(h): if c.t in ["mount", "river", "marsh"]: c.t = "plain"

## the army at sea, for War.create
static func aboard(side: String) -> Dictionary:
	return {"side": side, "key": "", "i": -1, "turn": 0, "army": War.ARMY.mac.map(func(k: String) -> Array: return [k, LVL])}

## the other side's seat
static func _seat(w: War) -> Cell: return w.cap_cell("B" if w.fac_of("A") == "mac" else "A")

## [{key, i, n: its name, gift: what it gives, near: [towns within NEAR], turns: how far off his army is}]
static func offer(w: War) -> Array:
	var out := []
	var at := shores(w)
	var seat := _seat(w)
	for k: String in at:
		var h: Cell = w.battle.map.cells[at[k]]
		out.append({"key": k, "i": h.i, "n": SHORES[k].n, "gift": SHORES[k].gift, "near": w.state.towns.filter(func(t: Dictionary) -> bool: return HexMap.dist(w.cell(t), h) <= NEAR),
			"turns": ceili(HexMap.dist(h, seat) / float(MARCH)) if seat else 0})
	return out

## the ships run in: the hex becomes the capital and everyone aboard is ashore beside it
static func land(w: War, key: String) -> bool:
	var L: Dictionary = w.state.landing
	var at := shores(w)
	if L.is_empty() or not at.has(key): return false
	var h: Cell = w.battle.map.cells[at[key]]
	if w.battle.unit_at(h) or not w.town_at(h).is_empty():
		# somebody stands on the spot, or has built there: the nearest open ground
		var spots := w._spots(h, 1)
		if spots.is_empty(): return false
		var beach: Array = spots.filter(w.is_coast)
		h = beach[0] if beach.size() else spots[0]
	w.state.shore = {"side": L.side, "key": key}
	w.state.landing = {}
	w.plant_capital(L.side, h)
	w.put_ashore(L.side, L.army + ([EXILES] if key == "leontini" else []))
	_welcome(w, L.side, key, h)
	for u in w.battle.side_units(L.side):
		var foe := Sea.held_beach(w, w.battle.hex_of(u), u.side)
		if foe == null: continue
		u.mor = maxf(1, u.mor - SHAKEN)
		u.acted = true
		w.battle.text(u, "Landed under their spears", "warn")
	w.battle.emit("spear_in", {"i": h.i})
	# (not in a war that begins with everybody ashore)
	if not by_itself: WarTalk.say(w, "heads" if L.side == "A" else "ashore")
	return true

## what this shore gives once, as the spear goes in
static func _welcome(w: War, side: String, key: String, h: Cell) -> void:
	match key:
		"pachynos": w.state.gold[side] = w.gold(side) + HEAD_START
		"selinus": w.bld(w.town_at(h)).walls = CUT_STONE
		"heraclea":
			var free: Array = w._nearest_towns(h, w.state.towns.size()).map(w.town_at).filter(func(t: Dictionary) -> bool: return t.side == "N")
			for t: Dictionary in free.slice(0, WELCOME_N):
				t.fav[side] = maxi(WELCOME, War._i(t.fav.get(side, 0)))
				w.emit_town(t)
		"akragas":
			# he carries no baggage, so he sells it
			var sup: Dictionary = w.battle.sup
			if side == "A": sup.wine = War._i(sup.get("wine", 0)) + PRESS_WINE; sup.kit = War._i(sup.get("kit", 0)) + PRESS_KIT
			else: w.state.gold[side] = w.gold(side) + PRESS_WINE * War._i(DB.data().supplies.wine.cost) + PRESS_KIT * War._i(DB.data().supplies.kit.cost)

## the most town for the danger
static func bot_pick(w: War) -> String:
	var best := ""
	var bs := -1e9
	var seat := _seat(w)
	var side: String = w.state.landing.get("side", "A")
	for x: Dictionary in offer(w):
		var s := 0.0
		for t: Dictionary in x.near: s += w.town_worth(side, t)
		if seat: s -= TOO_NEAR * maxi(0, SAFE - HexMap.dist(w.battle.map.cells[x.i], seat))
		if s > bs: bs = s; best = x.key
	return best

## how much town there is beside each shore, the most first: [{key, i, n, gift, near, turns, worth}]
static func _by_worth(w: War, side: String) -> Array:
	var out := offer(w)
	for x: Dictionary in out:
		x.worth = 0
		for t: Dictionary in x.near: x.worth += w.town_worth(side, t)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.worth > y.worth)
	return out

## Macedon as the enemy settles on a shore before the war begins. War.create calls it
static func set_course(w: War) -> void:
	var L: Dictionary = w.state.landing
	if L.is_empty() or L.side != "B": return
	var best := _by_worth(w, "B").slice(0, LIKELY.size())
	var odds: Array = LIKELY.slice(0, best.size())
	var dice := w.battle.rng.randi_range(0, odds.reduce(func(a: int, x: int) -> int: return a + x) - 1)
	var k := 0
	while dice >= odds[k]: dice -= odds[k]; k += 1
	L.key = best[k].key; L.i = best[k].i; L.turn = COMES

## the start of your turn 1: the lookouts see where they're making for
static func sails(w: War) -> void:
	var L: Dictionary = w.state.landing
	if L.is_empty() or L.side != "B" or w.battle.turn != 1: return
	var place: String = SHORES[L.key].n
	w.battle.emit("sails", {"i": int(L.i), "what": "land"})
	w.battle.emit("banner", {"text": "Sails off %s" % place, "sub": "Six companies. They'll be ashore after your next turn", "kind": "red"})
	WarTalk.say(w, "sails")
	w.battle.log_chron("The lookouts count six sails making for %s. Macedon lands there after your next turn." % place, "bad")

## and the landing, as Macedon's turn COMES begins. War.ai_turn calls it
static func turn(w: War) -> void:
	var L: Dictionary = w.state.landing
	if L.is_empty() or L.side != "B" or L.key == "" or w.battle.turn < int(L.turn): return
	var place: String = SHORES[L.key].n
	if not land(w, L.key): return
	w.battle.emit("banner", {"text": "Macedon is ashore at %s" % place, "sub": "They've founded %s there" % w.cap_town("B").name, "kind": "red"})
	w.battle.log_chron("Macedon landed at %s and founded %s." % [place, w.cap_town("B").name], "bad")
