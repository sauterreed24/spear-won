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
	"kale": {"n": "Kale Akte", "gift": "Settlers. The first city you found is free"},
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

## Until there's a landing to play, War.create puts Macedon ashore itself, on the shore the bot likes best. Off, it is left
## at sea with nobody ashore and no capital, which is how a war will start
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

## level the shores and the land beside them. This is also the time for anything a shore's gift does to the ground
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
	if w.battle.unit_at(h):
		# somebody stands on the spot: the nearest open ground
		var spots := w._spots(h, 1)
		if spots.is_empty(): return false
		h = spots[0]
	w.state.shore = {"side": L.side, "key": key}
	w.state.landing = {}
	w.plant_capital(L.side, h)
	w.put_ashore(L.side, L.army)
	w.battle.emit("spear_in", {"i": h.i})
	return true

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

## Macedon as the enemy: the sails on turn 1, and the landing as its second turn begins. War.ai_turn calls it
static func turn(_w: War) -> void: pass
