class_name War
extends Scenario
## War mode: the struggle for Sicily, ported from src/65-war.js and src/66-wardepth.js.
##
## The whole war is one long battle on a map of Sicily. Towns pay drachmae every turn, every company
## draws wages, towns are built up, companies raised, cities founded, free towns courted with gifts,
## walled towns besieged. The computer's power builds, recruits, courts and marches on its own turn.
## Everything lives in `state` (plain JSON), so a war saves and resumes with the battle.
##
## Money is counted in tens of drachmae, as in the web build; dr() shows the real figure.

const POWERS := ["mac", "car", "rom", "syr"]

## the four powers, from what they were actually good and bad at
const FAC := {
	"mac": {"n": "Macedon", "motto": "Spear-won land", "hall": "Bouleuterion", "temple": "Temple of Heracles", "inc": 1.1, "chest": 1.5, "found": 0.7, "pike": 0.8, "unique": ["gymnasion"], "boss": "ptolemy",
		"plus": ["Persian gold. The war chest starts 50% fuller and income is 10% higher.", "Companion cavalry and the pike phalanx. Pikemen are Macedonian levies and cost 20% less to raise and to pay.", "New cities cost 30% less and start with a wall.", "A gymnasion. Recruits trained there start a level higher.", "Diades’ engineers. A stone-thrower near a siege takes two turns off it, not one."],
		"minus": ["Elite companies cost a lot to raise and to pay.", "Far from home. No harbours and no mercenary market."],
		"hist": "Philip II built the army and his son marched it to the Indus. By 322 BC the veterans are old and rich and a long way from Macedonia. The king wants the west next."},
	"car": {"n": "Carthage", "motto": "Queen of the sea", "hall": "Hall of the Suffetes", "temple": "Temple of Melqart", "inc": 1.25, "found": 1.0, "unique": ["harbour", "mercs"], "boss": "hamilcar", "merc": 1.4,
		"plus": ["The richest city in the west. Income is 25% higher.", "Coastal towns can build harbours, worth 200 drachmae a turn per level.", "The mercenary market hires Iberians, Gauls and Balearic slingers with no barracks.", "Chariots, and war elephants caught in the Atlas (in this telling)."],
		"minus": ["Mercenaries cost 40% more to keep and turn sour fastest when pay is late.", "Few citizens fight. The Sacred Band is small and slow to replace."],
		"hist": "A Phoenician colony that grew into a trading empire. Two suffetes and a council of rich families run it. It hires most of its soldiers and has the best fleet in the west."},
	"rom": {"n": "Rome", "motto": "Citizens in arms", "hall": "Curia", "temple": "Temple of Mars", "inc": 1.0, "found": 0.75, "unique": ["forum"], "boss": "postumius", "levy": 0.85, "levy_pay": 0.8,
		"plus": ["Legionaries are citizen levies. They cost 15% less to raise and 20% less to keep.", "Broken companies rally at the start of their turn if no enemy is next to them, and a broken army is in order again a turn sooner.", "The maniples. A line company can step through a tired one for no command and strike the same turn.", "The scutum. Hastati, principes and triarii take 15% less from missiles.", "New colonies cost 25% less to found."],
		"minus": ["Poor horse. Equites only, with no elephants or heavy cavalry.", "The legion is still new in 322 BC and has few veterans."],
		"hist": "A republic of farmers, four years into a long war with the Samnites. In this story Rome crosses to Sicily nearly sixty years early."},
	"syr": {"n": "Syracuse", "motto": "City of Dionysius", "hall": "Bouleuterion", "temple": "Temple of Athena", "inc": 1.1, "found": 1.0, "unique": ["arsenal"], "boss": "sosistratus", "walls": 0.7,
		"plus": ["The Great Harbour and the best farmland in Sicily. Income is 10% higher.", "Walls cost 30% less. Dionysius walled in the whole plateau above the city.", "The Arsenal of Dionysius. Siege engines cost 30% less and start a level higher. His engineers built the first catapults here in 399 BC.", "Hoplites, peltasts and Syracusan horse."],
		"minus": ["The Six Hundred are hated. A town with no garrison can revolt any turn.", "No elephants and few elite troops."],
		"hist": "The biggest Greek city in the west. Timoleon threw out the tyrants. Now the Six Hundred rule, and Agathocles is in exile waiting for his chance."},
}

## each power's seat, first army and general. Macedon has no seat: it lands with six companies (Landing)
const SEAT := {"car": "Lilybaeum", "rom": "Messana", "syr": "Syracuse"}
const ARMY := {"mac": ["phalanx", "phalanx", "hypaspist", "agrianian", "archer", "prodromoi"], "car": ["libyan", "libyan", "slinger", "numidian"],
	"rom": ["hastati", "hastati", "velites", "equites"], "syr": ["hoplite", "hoplite", "peltast", "syrcav"]}
## who leads you when you play a power other than Macedon (Macedon is led by the officer named on the title screen)
const LEAD := {"mac": "", "car": "hamilcar", "rom": "postumius", "syr": "sosistratus"}
const LEAD_DESC := {
	"car": "He governs the Punic towns of western Sicily for the Council. He wants the rest of the island as well.",
	"rom": "A consul. His army is his until his year in office runs out.",
	"syr": "First man of the Six Hundred, the rich families who run Syracuse. Half the city wants him gone."}
## what each commander says when your general comes for him, when you are not Macedon
const MEET := {"sosistratus": "Syracuse beat the Athenians and it has held off Carthage. Come on, then.",
	"postumius": "Rome doesn’t bargain with armies on its road. Draw your sword.",
	"ptolemy": "I followed the king from the Danube to the Indus. I did not come all that way to die in Sicily."}

const UNITS := {
	"mac": [["phalanx", [{"barracks": 1}]], ["agrianian", [{"barracks": 1}]], ["archer", [{"barracks": 2}]], ["hypaspist", [{"barracks": 2}]], ["argyraspid", [{"barracks": 3, "gymnasion": 1}]], ["prodromoi", [{"stables": 1}]], ["companion", [{"stables": 2}]], ["lithobolos", [{"workshop": 1}]], ["elephantM", [{"stables": 2, "barracks": 3}]]],
	"car": [["libyan", [{"barracks": 1}]], ["slinger", [{"barracks": 1}, {"mercs": 1}]], ["numidian", [{"stables": 1}]], ["iberian", [{"barracks": 2}, {"mercs": 1}]], ["celt", [{"barracks": 2}, {"mercs": 1}]], ["punicCav", [{"stables": 2}]], ["chariot", [{"stables": 2}]], ["sacred", [{"barracks": 3}]], ["elephant", [{"stables": 2, "barracks": 3}]]],
	"rom": [["hastati", [{"barracks": 1}]], ["velites", [{"barracks": 1}]], ["principes", [{"barracks": 2}]], ["campanian", [{"barracks": 2}]], ["triarii", [{"barracks": 3}]], ["equites", [{"stables": 1}]], ["lithobolos", [{"workshop": 1}]]],
	"syr": [["hoplite", [{"barracks": 1}]], ["peltast", [{"barracks": 1}]], ["archer", [{"barracks": 2}]], ["campanian", [{"barracks": 2}]], ["syrcav", [{"stables": 1}]], ["lithobolos", [{"workshop": 1}, {"arsenal": 1}]]],
}
const MERCS := ["iberian", "celt", "slinger", "numidian", "campanian", "archer"]
const LEVY := ["hastati", "velites", "principes", "triarii"]

## buildings: cost of each level (index 0 unused); `cap` buildings can't outgrow the council house
const BLD := {
	"hall": {"n": "Council house", "cost": [0, 0, 300, 650], "d": "Village, then Town, then City. Each step lets the agora, barracks and stables go a level higher.", "lv": ["Village", "Town", "City"]},
	"market": {"n": "Agora", "cost": [0, 100, 220], "d": "Sells supplies for the army.", "cap": 1},
	"barracks": {"n": "Barracks", "cost": [0, 100, 200, 350], "d": "Each level unlocks better infantry.", "cap": 1},
	"stables": {"n": "Stables", "cost": [0, 160, 300], "d": "Unlocks cavalry, then heavy horse and elephants.", "cap": 1},
	"workshop": {"n": "Siege workshop", "cost": [0, 250], "d": "Builds stone-throwers."},
	"walls": {"n": "Walls", "cost": [0, 120, 240], "d": "Troops in the town defend 12% better per level. Each level adds a turn to a siege."},
	"temple": {"n": "Temple", "cost": [0, 150], "d": "A company in the town heals 15 and regains 15 morale each turn."},
	"gymnasion": {"n": "Gymnasion", "fac": "mac", "cost": [0, 220], "d": "Recruits trained here start a level higher. With level 3 barracks it unlocks the Silver Shields."},
	"harbour": {"n": "Harbour", "fac": "car", "coast": 1, "cost": [0, 180, 320], "d": "Coastal towns only."},
	"mercs": {"n": "Mercenary market", "fac": "car", "cost": [0, 200], "d": "Hire Iberians, Gauls and Balearic slingers here, no barracks needed."},
	"forum": {"n": "Forum", "fac": "rom", "cost": [0, 160], "d": "A company in the town regains 20 morale each turn."},
	"arsenal": {"n": "Arsenal of Dionysius", "fac": "syr", "cost": [0, 200], "d": "Siege engines cost 30% less here and start a level higher."},
}
## the town screen's four columns
const TREE := [["Civic", ["hall", "market", "harbour", "forum"]], ["Army", ["barracks", "stables", "gymnasion", "mercs"]], ["Defence", ["walls", "workshop", "arsenal"]], ["Gods", ["temple"]]]
const FOUND_COST := 400
const SUPPLY_R := 6
const MUSTER := 9          ## the enemy general stays home until this turn, or until his army is big enough
const NEWCITY := {"mac": ["Alexandreia Sikelike", "Philippoi", "Nikaia", "Eurydikeia", "Pella Nea", "Aigai Sikelike", "Hephaisteia", "Kassandreia"],
	"car": ["Qart-Hadasht Sikelit", "Rus-Melqart", "Ziz Hadasht", "Mahanet", "Bet-Tanit"],
	"rom": ["Colonia Fregellana", "Latina Nova", "Castra Sicula", "Forum Siculum"], "syr": ["Dionysias", "Timoleonteion", "Neapolis", "Akrai Nea"]}

## Each enemy commander plays to his own character and his city's habits.
const PERS := {
	# Hamilcar, a merchant-politician: builds wealth first, buys mercenaries and horse, gathers a big army before he strikes
	"car": {"sail": 4, "first": ["market", "harbour", "mercs"], "pref": {"lcav": 1.6, "cav": 1.3, "ele": 1.8, "missile": 1.0, "chariot": 1.1}, "resK": 1.1, "mass": 5, "guards": 2, "found_every": 5, "inc": 0.6, "silver": [0.85, 0.95, 0.75], "more": [0, 1, 1], "court": 0.55},
	# Postumius, a stubborn consul: barracks first, floods the field with levies and never stops coming
	"rom": {"first": ["barracks", "forum"], "pref": {"heavy": 0.9, "spear": 0.9, "skirm": 0.6}, "resK": 0.95, "mass": 4, "guards": 1, "found_every": 4, "inc": 1.15, "silver": [1.1, 0.9, 0.1], "more": [2, 2, 1], "court": 0.3},
	# Ptolemy, a careful Macedonian: barracks and market first, a phalanx with horse on the wings, new cities as he goes
	"mac": {"first": ["barracks", "market"], "pref": {"cav": 1.4, "pike": 1.2, "heavy": 1.0}, "resK": 1.0, "mass": 4, "guards": 1, "found_every": 4, "inc": 0.7, "court": 0.4},
	# Sosistratus, an oligarch with enemies at home: a citizen army first, then walls and engines
	"syr": {"first": ["barracks", "market", "walls"], "pref": {"cav": 1.3, "spear": 1.1, "siege": 0.6}, "resK": 0.9, "mass": 4, "guards": 1, "silver": [1.0, 2.0, 2.5], "more": [0, 2, 3], "found_every": 6, "inc": 1.05, "court": 0.35},
}

## the war throws up choices between turns. WarEvents has the words that go with each, resolve_event what comes of them
const EVENTS := {
	"merc": {"t": "A Campanian captain at the gate", "o": ["Hire them · 1,200", "Send them away"]},
	"grain": {"t": "Grain ships from Egypt", "o": ["Sell the cargo · +800", "Feed the army"]},
	"omen": {"t": "An eagle on the right", "o": ["Sacrifice a bull · 300", "Eagles eat hares"]},
	"plague": {"t": "Fever in the lower town", "o": ["Pay the physicians · 600", "Let it run its course"]},
	"deserters": {"t": "Deserters from the enemy", "o": ["Take them in · 500", "Send them back in chains"]},
	"spy": {"t": "A spy in the enemy treasury", "o": ["Pay him · 400", "Spies are bad luck"]},
	"storm": {"t": "Weather from the west", "o": ["Batten down"]},
	"veteran": {"t": "A veteran asks to retire", "o": ["Give him land · 400", "Refuse"]},
}

# ------------------------------------------------------------------ the island

## world map bounds in degrees: the grid is laid over this box, so the island keeps its shape
const LON0 := 12.25
const LON1 := 15.80
const LAT0 := 36.50
const LAT1 := 38.40
## the coast of Sicily, clockwise from Cape Peloro
const COAST := [[15.65, 38.27], [15.50, 38.27], [15.24, 38.25], [15.05, 38.15], [14.75, 38.16], [14.40, 38.03], [14.02, 38.04],
	[13.70, 37.97], [13.50, 38.10], [13.36, 38.20], [13.10, 38.18], [12.95, 38.06], [12.73, 38.19], [12.50, 38.02],
	[12.42, 37.80], [12.55, 37.64], [12.85, 37.57], [13.10, 37.48], [13.40, 37.36], [13.58, 37.25], [13.95, 37.10],
	[14.25, 37.05], [14.50, 36.82], [14.80, 36.72], [15.10, 36.66], [15.20, 36.85], [15.30, 37.05], [15.22, 37.25],
	[15.10, 37.40], [15.10, 37.50], [15.22, 37.70], [15.29, 37.85], [15.45, 38.02], [15.56, 38.19]]
## high ground: [lon, lat, spread, height]
const HIGH := [[14.99, 37.75, 0.13, 1.25], [15.30, 38.05, 0.12, 0.8], [15.45, 38.15, 0.10, 0.6], [14.55, 37.93, 0.18, 0.75],
	[14.85, 37.95, 0.15, 0.7], [14.05, 37.85, 0.14, 0.95], [13.35, 37.65, 0.18, 0.6], [14.30, 37.55, 0.20, 0.55],
	[14.85, 37.10, 0.17, 0.55], [12.85, 37.95, 0.15, 0.55], [12.59, 38.04, 0.05, 0.9]]
## the plains of Catania and Gela, flat and farmed
const LOW := [[15.0, 37.42, 0.12], [14.25, 37.12, 0.10]]
## rivers from source to mouth: the Simeto, the southern Himera, the Halycus and the Belice
const RIVERS := [[[14.78, 37.85], [14.85, 37.62], [15.05, 37.45], [15.11, 37.40]], [[14.10, 37.75], [14.05, 37.45], [13.95, 37.10]],
	[[13.62, 37.70], [13.45, 37.50], [13.32, 37.37]], [[13.15, 37.90], [12.95, 37.70], [12.88, 37.57]]]
## towns where they stood: [name, lon, lat, punic]
const PLACES := [["Lilybaeum", 12.44, 37.80, 1], ["Heraclea", 13.28, 37.40, 0], ["Syracuse", 15.27, 37.08, 0], ["Messana", 15.54, 38.18, 0],
	["Akragas", 13.58, 37.30, 0], ["Panormus", 13.36, 38.11, 1], ["Gela", 14.25, 37.08, 0], ["Selinus", 12.83, 37.59, 1],
	["Himera", 13.82, 37.96, 0], ["Katane", 15.08, 37.50, 0], ["Henna", 14.28, 37.57, 0], ["Segesta", 12.84, 37.94, 0],
	["Leontini", 15.00, 37.28, 0], ["Tauromenion", 15.28, 37.85, 0], ["Kamarina", 14.45, 36.88, 0], ["Motya", 12.47, 37.87, 1],
	["Entella", 13.12, 37.77, 0], ["Morgantina", 14.48, 37.43, 0], ["Agyrion", 14.52, 37.66, 0], ["Solus", 13.53, 38.08, 1],
	["Kale Akte", 14.47, 38.02, 0], ["Herbita", 14.40, 37.80, 0], ["Kentoripa", 14.73, 37.62, 0], ["Halicyae", 12.90, 37.80, 0],
	["Thermae", 13.69, 37.97, 1], ["Hippana", 13.43, 37.70, 0], ["Iaitas", 13.17, 37.96, 0], ["Makella", 13.30, 37.80, 0]]
## columns, rows, and how many towns are dealt (Large is sometimes a town short, for want of room)
const SIZES := {"s": [24, 18, 8], "m": [26, 20, 11], "l": [32, 24, 15]}
const TOWN_GAP := 3        ## no two towns are nearer than this
## the towns that are dealt before the shuffled rest, after the seats of the powers at war
const FIRST := ["Syracuse", "Messana", "Lilybaeum", "Akragas", "Panormus", "Henna", "Himera", "Segesta"]
## some towns lie too near one of those ever to be dealt, so now and then one of them takes its place
const STAND_INS := {"Himera": ["Thermae"], "Panormus": ["Solus"], "Akragas": ["Heraclea"], "Segesta": ["Halicyae", "Iaitas"], "Lilybaeum": ["Motya"]}
const STAND_IN_ODDS := {"s": 0.5, "m": 1.0 / 3.0, "l": 1.0 / 3.0}
## the rules this war is played by. A save without it, or with a lower one, is brought up to date by relink()
const VERSION := 2
const DOWN := 3            ## turns before a general who was carried off is back
const LEGEND_OUT := {"plain": ".", "meadow": ",", "forest": "f", "hill": "h", "mount": "M", "river": "~", "ford": "=", "sea": "S", "sand": "s",
	"marsh": "m", "road": "r", "town": "T", "fort": "F", "temple": "A", "camp": "C", "wall": "W", "gate": "G", "farm": "w", "ruin": "R"}

var _by_i: Dictionary = {}   ## cell index -> town dictionary (rebuilt on load)
var memo: Dictionary = {}    ## what Gifts and Sea have worked out since a town last changed. Gifts.refresh() starts it afresh. Never saved

func id() -> String: return "war"

static func dr(n: float) -> String:
	var neg := n < 0
	var s := str(absi(Battle.jround(n)) * 10)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out

static func _i(v) -> int: return int(v) if v != null else 0

# ------------------------------------------------------------------ setting up a war

## what every war keeps besides its towns and its money, as it stands before anything has happened. took: have you ever
## taken his capital. end: {A, B: towns held, of, need, turn} as the war ended, before the terms moved anything
static func fresh() -> Dictionary:
	return {"v": VERSION, "capA": -1, "capB": -1, "links": [], "landing": {}, "shore": {}, "gifts": Gifts.fresh(), "scheme": Scheme.fresh(), "fields": [], "chase": {},
		"broken": {}, "officer": "", "will": Will.fresh(), "will_log": [], "wind": Will.fresh_wind(), "peace": Peace.fresh(), "generalDown": {"A": 0, "B": 0}, "treaty": {}, "why": "",
		"took": false, "end": {}, "talk": WarTalk.fresh(), "orders": 1, "paid": {"A": 0, "B": 0}, "throw": LastThrow.fresh(), "once": Once.fresh(), "arms": FreeTowns.fresh(), "last": Will.fresh_last(), "bought": [], "captains": [], "old_captains": [], "fall": Fall.fresh(), "counsel": Counsel.fresh(), "reign": {}}

## a new war: you play `pfac` against `foe` on an island of size s, m or l. `treaty` is what the last war between the two
## was settled on (Peace.treaty), {} for none, and `captains` the men that power still has from it (WarCaptains.recall)
static func create(pfac: String, foe: String, size: String, diff: float, seed_value: int, hero_name: String = "Menon", treaty: Dictionary = {}, captains: Array = []) -> Battle:
	if pfac == foe:
		for k in POWERS:
			if k != pfac: foe = k; break
	var w := War.new()
	var b := Battle.new()
	w.battle = b
	b.scenario = w
	b.mode = "war"
	b.diff = diff
	b.rng.seed = seed_value if seed_value else randi()
	b.weather = "clear"
	var lead: String = LEAD[pfac]
	b.hero_name = DB.boss(lead).n if lead != "" else hero_name
	w.state = {"pfac": pfac, "foe": foe, "size": size, "lead": lead, "gold": {"A": 0, "B": 0}, "bld": {}, "towns": [],
		"founded": 0, "hero": {"lvl": 4, "xp": 0, "hp": 124, "atk": 31, "def": 21},
		"log": [], "seen_ev": [], "last_ev": 0, "pending": "", "ai": {}, "tod": ["day", "day", "dawn", "dusk"][b.rng.randi_range(0, 3)]}
	w.state.merge(fresh())
	w.state.treaty = treaty
	WarCaptains.enlist(w, captains)
	w._gen_map()
	var S: Dictionary = w.state
	S.gold.A = Battle.jround(220 * float(FAC[pfac].get("chest", 1.0)))
	S.gold.B = Battle.jround(330 * diff * float(FAC[foe].get("chest", 1.0)))
	for t in S.towns:
		var seat: bool = t.seat
		S.bld[str(t.i)] = {"hall": 2 if (t.cap or seat) else 1 + (1 if b.rng.randf() < 0.35 else 0), "barracks": 0 if t.side == "N" else 1, "stables": 0,
			"workshop": 0, "walls": 1 if (t.cap or seat) else 0, "market": 0, "temple": 0}
	b.skills = []; b.sp = 3
	b.sup = {"kit": 1, "wine": 1, "pitch": 0}
	for side: String in ["A", "B"]:
		# a side whose general swore off this war starts a company short of the first kind it has. Yours only comes late
		var sworn: bool = Peace.due(w, "oath") == ("B" if side == "A" else "A")
		if sworn: S.generalDown[side] = Peace.LATE if side == "A" else -1
		var army: Array = ARMY[w.fac_of(side)].map(func(k: String) -> Array: return [k, 2])
		if sworn and side == "B": army.pop_front()
		if w.cap_cell(side): w.put_ashore(side, army)
		else:
			S.landing = Landing.aboard(side)
			S.landing.army = army
	Peace.honour(w)
	for t in S.towns:
		if t.side == "N":
			var c := w.cell(t)
			b.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 3 if t.seat else 2})
	w.relink()
	Gifts.deal(w)
	if Landing.by_itself and not S.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	Landing.set_course(w)
	var word := WarCaptains.greeting(w)
	if word.size(): b.log_chron("%s leads for them again. “%s”" % [word.n, word.t], "foe")
	return b

## a side's general at its capital and its first companies round it. army: [[kind, level], ...]
func put_ashore(side: String, army: Array) -> void:
	var h := cap_cell(side)
	var fac := fac_of(side)
	if _i(state.generalDown[side]) == 0: _general_at(side, h)
	var at := _spots(h, army.size())
	for i in mini(army.size(), at.size()): battle.mk_unit(str(army[i][0]), side, at[i].q, at[i].r, {"lvl": _i(army[i][1]), "fac": fac})

## where a power's first companies stand: beside the capital, then further out until everyone has a place.
## Only the hexes next to it used to count, and on a spit like Messana's the rest of the army never turned up
func _spots(h: Cell, need_n := 4) -> Array[Cell]:
	var out: Array[Cell] = []
	var seen := {h.i: true}
	var ring: Array[Cell] = [h]
	while ring.size() and out.size() < need_n:
		var next: Array[Cell] = []
		for c in ring:
			for n in battle.map.neighbors(c):
				if seen.has(n.i) or n.edge or n.cost() >= 99: continue
				seen[n.i] = true
				next.append(n)
				if not battle.unit_at(n) and town_at(n).is_empty(): out.append(n)
		ring = next
	return out

func _general_at(side: String, h: Cell) -> Unit:
	if side == "A": return _hero_at(h)
	var boss_k: String = FAC[state.foe].boss
	return battle.mk_unit(DB.boss(boss_k).base, "B", h.q, h.r, {"boss": boss_k, "fac": state.foe})

## how good the men are who turn up without being trained in a town: a second wind, or the ones he raises in a hurry
func levy_lvl() -> int: return mini(4, 2 + battle.turn / 10)

## your general: the officer named on the title screen for Macedon, the power's own leader for the others
func _hero_at(h: Cell) -> Unit:
	var lead: String = state.lead
	var o := {"hero": true, "name": battle.hero_name, "rec": state.hero.duplicate(), "fac": state.pfac}
	if lead != "": o.m = DB.boss(lead).m
	var u := battle.mk_unit("hero", "A", h.q, h.r, o)
	if lead != "": u.title = DB.boss(lead).title
	return u

func objective() -> String:
	if not state.landing.is_empty() and state.landing.side == "A": return "Choose where to land"
	if Peace.offers(self): return "A herald is waiting for your answer"
	if Peace.truce(self): return "Truce for %d more turn%s" % [_i(state.peace.truce), "s" if _i(state.peace.truce) > 1 else ""]
	for side: String in ["B", "A"]:
		if Will.sails(self, side): return "%s ships are making for %s" % ["Enemy" if side == "B" else "Your", town_at(battle.map.cells[_i(state.wind[side].port)]).name]
	if LastThrow.about(self) != "": return LastThrow.about(self)
	if cap_cell("B") == null: return "Break the enemy's will to fight"
	return "Break their will to fight. Their capital is %s" % cap_town("B").name

func enemy_name() -> String: return FAC[state.foe].n + " moves"

## who takes over when a general has been taken prisoner. None of them is anybody the baggage carts turn up (WarPursuit.OFFICERS)
const SECOND := {"mac": "Antigenes", "car": "Carthalo", "rom": "Marcus Fulvius", "syr": "Echekrates"}

## has this side's general been taken for the rest of the war
func taken_general(side: String) -> bool: return _i(state.generalDown[side]) < 0
## who commands this side now, by name
func leader(side: String) -> String:
	if taken_general(side): return SECOND[fac_of(side)]
	return battle.hero_name if side == "A" else str(DB.boss(FAC[state.foe].boss).n)

## how it ended, for the last screen. win_text is for a war you won, lose_text for the other kind
func win_text() -> String:
	var him: String = leader("B")
	match str(state.why):
		"peace": return "%s asked for peace and you gave it to him." % him
		"army": return "%s has nobody left in the field and no way to raise anyone." % FAC[state.foe].n
	return "%s has had enough. %s will sign whatever you put in front of him." % [FAC[state.foe].n, him]

func lose_text() -> String:
	var how := "Your men have had enough of this war, and so has everyone who pays for it."
	match str(state.why):
		"army": how = "You have no companies left in the field, and no money to raise more."
		"asked": how = "You asked for peace, and %s set the terms." % leader("B")
	return " ".join([how] + Peace.words(self))

func intro_text() -> String:
	var p: String = state.pfac
	var him: String = FAC[state.foe].n
	var here := "The ships are off the coast. Where do we go ashore?"
	if SEAT.has(p): here = "We hold %s%s." % [SEAT[p], "" if SEAT[p] == FAC[p].n else " for " + FAC[p].n]
	elif cap_cell("A"): here = "We're ashore at %s, and %s is our capital." % [Landing.SHORES[state.shore.key].n, cap_town("A").name]
	return here + " We wear %s down until they ask for peace. Take their towns, break their armies in the field and spoil whatever they're planning. Everything we lose wears us down the same way." % him

func relink() -> void:
	if _i(state.get("v", 0)) < VERSION: _bring_up_to_date()
	if not state.has("orders"):
		# saved before companies had one of Standing's three orders
		for u in battle.units: if u.side == "A" and not u.hero and u.order != "hold": u.order = "with"
	state.merge(fresh())
	# a save comes back with its whole numbers as fractions and its unit ids as words
	for k: String in TIDY: state[k] = tidy(state[k])
	_by_i = {}
	for t in state.towns:
		_by_i[_i(t.i)] = t
		if not t.has("of"): t.of = t.side
	# a war saved at the peace table is over, and only the terms are left to write
	if state.why != "":
		battle.over = true
		battle.won = state.peace.by == "A"
		battle.end_text = "" if battle.won else lose_text()
	Gifts.refresh(self)
	Once.settle(self)

const TIDY := ["links", "landing", "shore", "gifts", "scheme", "fields", "chase", "broken", "will", "will_log", "wind", "peace", "generalDown", "treaty", "end", "talk", "paid", "last", "bought", "throw", "arms", "captains", "old_captains", "once", "fall", "counsel", "reign"]

## whole numbers whole again, and the names of things that are numbers back to numbers, all the way down
static func tidy(v: Variant) -> Variant:
	if v is float: return int(v) if v == floorf(v) and absf(v) < 1e15 else v
	if v is Array: return v.map(tidy)
	if v is Dictionary:
		var out := {}
		for k in v: out[int(k) if k is String and k.is_valid_int() else k] = tidy(v[k])
		return out
	return v

## a war saved before the schemes, the fields and the will goes on under the new rules. The map, the towns and the
## capitals stay as they are, and he thinks of a scheme on his next turn
func _bring_up_to_date() -> void:
	state.erase("officer")          # it was the name of your general, which the battle keeps
	state.merge(fresh())
	state.v = VERSION
	state.generalDown = {"A": _i(state.get("heroDown", 0)), "B": 0}
	for k: String in ["heroDown", "raid", "sieging", "hold"]: state.erase(k)
	state.links = _pair_up()

## what of all this could change what he means to do (Battle.world_hash). Asked all the time, so it stays short
func fingerprint() -> int:
	var h := hash([Battle._whole(state.scheme), Battle._whole(state.fields), Battle._whole(state.chase), Battle._whole(state.gifts), _i(state.peace.truce), Battle._whole(state["throw"]), Battle._whole(state.captains), Battle._whole(state.once), Battle._whole(state.fall), Battle._whole(state.counsel)])
	for t: Dictionary in state.towns: h = h * 31 + hash(t.side) + (0 if t.siege.is_empty() else 7 + _i(t.siege.left) * 2 + int(t.siege.side == "A"))
	return h

## what of all this changes how far anybody can go or strike: who has which gift, and a truce
func going() -> int: return hash([memo.get("on", {}), Peace.truce(self)])

## his scheme says where his companies go. Plan.order asks
func told(u: Unit) -> Dictionary: return Scheme.order(self, u)
func goes_alone(u: Unit) -> bool: return Once.alone(self, u)
func own_turn(u: Unit) -> void: Once.own_turn(self, u)
func his_done() -> void: Once.thinks(self); Fall.thinks(self)
## a consul who has given himself to the gods doesn't dishearten anybody by dying
func dies_well(u: Unit) -> bool: return Once.well(self, u)

func meet_line(boss_k: String) -> String:
	if str(state.get("lead", "")) == "": return ""
	return MEET.get(boss_k, "")

# ------------------------------------------------------------------ the map of Sicily

static func _in_island(lon: float, lat: float) -> bool:
	var inside := false
	var n := COAST.size()
	var j := n - 1
	for i in n:
		var a: Array = COAST[i]
		var c: Array = COAST[j]
		if ((a[1] > lat) != (c[1] > lat)) and lon < (c[0] - a[0]) * (lat - a[1]) / (c[1] - a[1]) + a[0]: inside = not inside
		j = i
	return inside

func _span() -> Vector2:
	var m := battle.map
	return Vector2((m.cols - 0.5) * HexMap.HW, (m.rows - 1) * 1.5 * HexMap.HR)

func geo(c: Cell) -> Vector2:
	var w := battle.map.world(c)
	var s := _span()
	return Vector2(LON0 + w.x / s.x * (LON1 - LON0), LAT1 - w.y / s.y * (LAT1 - LAT0))

func _cell_near_geo(lon: float, lat: float, land := true) -> Cell:
	var s := _span()
	var p := Vector2((lon - LON0) / (LON1 - LON0) * s.x, (LAT1 - lat) / (LAT1 - LAT0) * s.y)
	var best: Cell = null
	var bd := 1e18
	for c in battle.map.cells:
		if land and (c.t == "sea" or c.edge): continue
		var d := battle.map.world(c).distance_squared_to(p)
		if d < bd: bd = d; best = c
	return best

func _gen_map() -> void:
	var size: String = state.size
	var dims: Array = SIZES.get(size, SIZES.m)
	var C: int = dims[0]
	var R: int = dims[1]
	var rows := PackedStringArray()
	for r in R: rows.append(".".repeat(C))
	battle.map = HexMap.parse(rows, "war")
	var m := battle.map
	var rng := battle.rng
	var n1 := FastNoiseLite.new()
	n1.seed = rng.randi(); n1.frequency = 0.18; n1.fractal_octaves = 3
	var n2 := FastNoiseLite.new()
	n2.seed = rng.randi(); n2.frequency = 0.3; n2.fractal_octaves = 2
	var k := 26.0 / C   # keep the noise the same size on the island whatever the grid
	for c in m.cells:
		var g := geo(c)
		if c.col == 0 or c.row == 0 or c.col == C - 1 or c.row == R - 1 or not _in_island(g.x, g.y):
			c.t = "sea"; continue
		var e := n1.get_noise_2d(c.col * k, c.row * k) * 0.28
		for hh in HIGH:
			var dx: float = (g.x - hh[0]) * 0.79
			var dy: float = g.y - hh[1]
			e += float(hh[3]) * exp(-(dx * dx + dy * dy) / (2.0 * hh[2] * hh[2]))
		var flat := false
		for lo in LOW:
			if Vector2((g.x - lo[0]) * 0.79, g.y - lo[1]).length() < lo[2]: flat = true
		var mo := n2.get_noise_2d(c.col * k + 40, c.row * k + 40)
		if flat: c.t = "farm" if mo > 0.0 else "plain"
		elif e > 0.95: c.t = "mount"
		elif e > 0.55: c.t = "hill" if mo < 0.3 else "forest"
		elif mo > 0.2: c.t = "forest"
		elif mo < -0.25: c.t = "meadow"
		else: c.t = "plain"
	# beaches where the lowland meets the sea
	for c in m.cells:
		if c.t in ["plain", "meadow"] and _touches(c, "sea") and rng.randf() < 0.45: c.t = "sand"
	# rivers from the hills to the sea, each with two fords
	for river in RIVERS:
		var path: Array[Cell] = []
		for i in river.size() - 1:
			var a := _cell_near_geo(river[i][0], river[i][1], false)
			var bb := _cell_near_geo(river[i + 1][0], river[i + 1][1], false)
			for h in _line(a, bb):
				if path.is_empty() or path[path.size() - 1] != h: path.append(h)
		var land: Array[Cell] = []
		for h in path:
			if h.t != "sea": land.append(h)
		for h in land: h.t = "river"
		if land.size() >= 3:
			land[int(land.size() * 0.3)].t = "ford"
			land[int(land.size() * 0.7)].t = "ford"
	# wet ground along the rivers and old ruins in the open: ground worth fighting over
	for c in m.cells:
		if not c.t in ["plain", "meadow"]: continue
		if _touches(c, "river") and n2.get_noise_2d(c.col * 1.7, c.row * 1.7) > 0.0 and rng.randf() < 0.45: c.t = "marsh"
	var ruins: int = {"s": 2, "m": 3, "l": 5}.get(size, 3)
	var tries := 0
	while ruins > 0 and tries < 300:
		tries += 1
		var c := m.cells[rng.randi_range(0, m.cells.size() - 1)]
		if c.t in ["plain", "meadow"]: c.t = "ruin"; ruins -= 1
	# the shores first: they are kept clear of towns, and nothing on the ground changes once somebody has landed
	Landing.prepare(self)
	_place_towns(int(dims[2]))
	_roads()
	_connect()
	Gifts.marsh(self)
	sync_rows()

func _touches(c: Cell, t: String) -> bool:
	for n in battle.map.neighbors(c):
		if n.t == t: return true
	return false

## the hexes on a straight line from a to b
func _line(a: Cell, b: Cell) -> Array[Cell]:
	var out: Array[Cell] = []
	var n := maxi(1, HexMap.dist(a, b)) * 3
	for i in n + 1:
		var t := float(i) / n
		var h := battle.map.hex_round(lerpf(a.q, b.q, t) + 1e-6, lerpf(a.r, b.r, t) + 1e-6)
		if h and (out.is_empty() or out[out.size() - 1] != h): out.append(h)
	return out

## the powers at war hold their seats, and Macedon has none until it lands. The seats nobody holds are free cities, walled
## and rich. Then the great towns of the island and the rest of them shuffled, as many as the size allows, none too close
## to another or to a shore Macedon can land on
func _place_towns(count: int) -> void:
	var m := battle.map
	var shores := Landing.reserve(self)
	var places := {}
	for p in PLACES: places[p[0]] = p
	var seats := {}
	for side: String in ["A", "B"]:
		if SEAT.has(fac_of(side)): seats[SEAT[fac_of(side)]] = side
	var order: Array = seats.keys()
	for n: String in FIRST: if not n in order: order.append(n)
	var rest: Array = places.keys().filter(func(n: String) -> bool: return not n in order)
	for i in range(rest.size() - 1, 0, -1):
		var j := battle.rng.randi_range(0, i)
		var tmp = rest[i]; rest[i] = rest[j]; rest[j] = tmp
	_stand_in(order, rest, seats, places, shores)
	order.append_array(rest)
	var chosen: Array = []
	for n: String in order:
		if chosen.size() >= count: break
		var p: Array = places[n]
		var c := _cell_near_geo(p[1], p[2])
		if not c or not (seats.has(n) or _has_room(c, chosen.map(cell), shores)): continue
		var side: String = seats.get(n, "N")
		var t := _new_town(c, n, side, "punic" if p[3] else "greek")
		t.cap = side != "N"
		t.seat = side == "N" and n in SEAT.values()
		chosen.append(t)
		if side == "A": state.capA = c.i
		if side == "B": state.capB = c.i
	state.towns = chosen
	relink()
	for t in chosen:
		var c := cell(t)
		_raise_town(t)
		for n in m.neighbors(c):
			if n.t in ["plain", "meadow"] and battle.rng.randf() < 0.5: n.t = "farm"
			if n.t == "mount": n.t = "hill"
		if t.cap:
			for n in m.neighbors(c):
				if n.t in ["mount", "river", "marsh"]: n.t = "plain"

## far enough from every town so far and every shore kept for a landing
func _has_room(c: Cell, towns: Array, shores: Array) -> bool:
	for t: Cell in towns: if HexMap.dist(t, c) < TOWN_GAP: return false
	for h: Cell in shores: if HexMap.dist(h, c) < Landing.TOWN_GAP: return false
	return true

## in some wars one of the great towns gives its place to a neighbour that would never be dealt beside it. Never a seat
## that is held, and never where the neighbour wouldn't fit among the others
func _stand_in(order: Array, rest: Array, seats: Dictionary, places: Dictionary, shores: Array) -> void:
	var fits := []
	for was: String in STAND_INS:
		if seats.has(was): continue
		var others: Array = order.filter(func(n: String) -> bool: return n != was).map(func(n: String) -> Cell: return _cell_near_geo(places[n][1], places[n][2]))
		for n: String in STAND_INS[was]:
			if _has_room(_cell_near_geo(places[n][1], places[n][2]), others, shores): fits.append([was, n])
	if battle.rng.randf() >= float(STAND_IN_ODDS[state.size]) or fits.is_empty(): return
	var swap: Array = fits[battle.rng.randi_range(0, fits.size() - 1)]
	order[order.find(swap[0])] = swap[1]
	rest.erase(swap[1])

## a town as the state keeps it. of: whose it is by right, the side that first held it. A town taken from an enemy stays
## his until a peace says otherwise (Peace.towns). Whoever calls puts it in state.towns and gives it its buildings
func _new_town(h: Cell, nm: String, side: String, style: String) -> Dictionary:
	return {"i": h.i, "name": nm, "side": side, "own": fac_of(side), "cap": false, "seat": false, "style": style,
		"unrest": 0, "capT": -1, "siege": {}, "fav": {"A": 0, "B": 0}, "env": {"A": 0, "B": 0}, "of": side}

## and on the map
func _raise_town(t: Dictionary) -> void:
	var c := cell(t)
	c.t = "town"; c.name = t.name; c.own = t.own if t.side != "N" else ""; c.style = t.style

## which towns are joined by road: each to its two nearest neighbours, and then the shortest roads that make one network
## of them all. Pairs of cell indexes
func _pair_up() -> Array:
	var towns: Array = state.towns.map(cell)
	var out := []
	var group := {}          # cell index -> which network it is in so far
	for a: Cell in towns: group[a.i] = a.i
	var join := func(a: Cell, z: Cell) -> void:
		var pair := [mini(a.i, z.i), maxi(a.i, z.i)]
		if pair in out: return
		out.append(pair)
		var old: int = group[z.i]
		for i: int in group: if group[i] == old: group[i] = group[a.i]
	for a: Cell in towns: for z: Cell in _nearest_towns(a, 2): join.call(a, z)
	for k in towns.size():
		var best := []
		for a: Cell in towns: for z: Cell in towns:
			if group[a.i] != group[z.i] and (best.is_empty() or HexMap.dist(a, z) < HexMap.dist(best[0], best[1])): best = [a, z]
		if best.is_empty(): break
		join.call(best[0], best[1])
	return out

## the n towns nearest a hex, itself left out
func _nearest_towns(h: Cell, n: int) -> Array:
	var others: Array = state.towns.map(cell).filter(func(x: Cell) -> bool: return x != h)
	others.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(h, x) < HexMap.dist(h, y) or (HexMap.dist(h, x) == HexMap.dist(h, y) and x.i < y.i))
	return others.slice(0, n)

## the roads between the towns, and a track from each shore Macedon can land on to the town nearest it
func _roads() -> void:
	state.links = _pair_up()
	for x: Array in state.links: _pave(battle.map.cells[x[0]], battle.map.cells[x[1]])
	for h: Cell in Landing.reserve(self): _pave(h, _nearest_towns(h, 1)[0])

func _pave(a: Cell, b: Cell) -> void:
	var cur: Cell = a
	for k in 40:
		if cur == b: break
		var best: Cell = null
		var bd := 1e9
		for n in battle.map.neighbors(cur):
			if n.t == "mount" or n.t == "sea": continue
			var d := HexMap.dist(n, b) + (3 if n.t == "river" else 0)
			if d < bd: bd = d; best = n
		if not best: break
		if best.t == "river": best.t = "ford"
		elif not best.t in ["mount", "river", "sea", "town", "ford"] and best != b: best.t = "road"
		cur = best

## a town that wasn't there when the roads were made is joined to its two nearest
func _link_up(t: Dictionary) -> void:
	for z: Cell in _nearest_towns(cell(t), 2):
		var pair := [mini(_i(t.i), z.i), maxi(_i(t.i), z.i)]
		if not pair in state.links: state.links.append(pair)

## every town can be reached on foot, and each capital by two roads that share no ground, so that one company in
## a gap can't shut a city away. Messana sits on a spit: on the small map it had a single hex beside it.
## Every shore Macedon can choose is joined to the enemy's seat in the same way, except that a second road isn't worth
## more than SHORE_FILL hexes of sea
func _connect() -> void:
	var a := cap_cell("A")
	var z := cap_cell("B")
	for t in state.towns: _way(cell(t), a if a else z, {})
	if a and z:
		_two_ways(z, a)
		for h: Cell in [a, z]: _open_out(h)
		return
	# Macedon is still at sea: his seat has its two roads as far as the next town inland
	var seat := a if a else z
	var inland: Array = _nearest_towns(seat, 99).filter(func(c: Cell) -> bool: return HexMap.dist(c, seat) >= INLAND)
	_two_ways(seat, inland[0])
	for h: Cell in Landing.reserve(self): _two_ways(seat, h, SHORE_FILL)
	_open_out(seat)

## Rome used to sit behind the mountain at Messana for a whole war, with one gap in front of it that three companies could
## stop. A seat has two roads to different towns, never nearer each other than ROADS_APART once they have left it, and no
## mountain beside either, so that a line has room to form
func _open_out(seat: Cell) -> void:
	var L: Array = _nearest_towns(seat, 99).filter(func(c: Cell) -> bool: return HexMap.dist(c, seat) >= INLAND)
	if L.is_empty(): return
	var near := _way(seat, L[0], {})
	var ways: Array = [near]
	for apart in [ROADS_APART, 1]:
		var shut := {}
		for c in near: if HexMap.dist(c, seat) > LEAVES: for n in battle.map.within(c, apart - 1): shut[n.i] = true
		for t: Cell in L.slice(1, 6):
			if shut.has(t.i): continue
			var other := _way(seat, t, shut, SHORE_FILL)
			if other.size(): ways.append(other); break
		if ways.size() > 1: break
	for way: Array[Cell] in ways:
		for c in way:
			if HexMap.dist(c, seat) > NECK: continue
			for n in battle.map.neighbors(c): if n.t == "mount": n.t = "hill"
			if c.t in ["plain", "meadow", "farm", "sand", "hill", "forest", "marsh"]: c.t = "road"

const ROADS_APART := 3     ## hexes between the coast road and the inland one, counted from one to the other
const LEAVES := 3          ## how far from the seat they may still run side by side
const NECK := 8            ## and how far out it matters

const INLAND := 6
const SHORE_FILL := 1      ## the river mouths at Selinus and Heraclea have one hex beside them on the smaller maps

func _two_ways(a: Cell, z: Cell, most_sea := 999) -> void:
	var taken := {}
	for c in _way(a, z, {}): if c != a and c != z: taken[c.i] = true
	_way(a, z, taken, most_sea)

## the easiest way on foot between two towns, keeping off `shut`. Open ground is free to cross, a mountain takes
## digging, and the sea is filled only when nothing else will do. Whatever was in the way is opened. When it would take more
## than `most_sea` hexes of sea there is no way, and nothing is changed
func _way(from: Cell, to: Cell, shut: Dictionary, most_sea := 999) -> Array[Cell]:
	var m := battle.map
	var best := {from.i: 0}
	var prev := {}
	var done := {}
	var todo: Array[Cell] = [from]
	while todo.size():
		var k := 0
		for x in todo.size(): if best[todo[x].i] < best[todo[k].i]: k = x
		var cur: Cell = todo[k]
		todo.remove_at(k)
		if cur == to: break
		done[cur.i] = true
		for n in m.neighbors(cur):
			if n.edge or done.has(n.i) or shut.has(n.i): continue
			var d: int = best[cur.i] + (1 if n.cost() < 99 else 160 if n.t == "sea" else 40)
			if best.has(n.i) and best[n.i] <= d: continue
			best[n.i] = d
			prev[n.i] = cur
			if not n in todo: todo.append(n)
	var out: Array[Cell] = []
	if not prev.has(to.i) and from != to: return out
	var at: Cell = to
	while at:
		out.append(at)
		at = prev.get(at.i)
	if out.filter(func(c: Cell) -> bool: return c.t == "sea").size() > most_sea: return [] as Array[Cell]
	for c in out: if c.cost() >= 99: c.t = "sand" if c.t == "sea" else "ford" if c.t == "river" else "hill"
	return out

## keep the saved map rows in step with the cells, so a founded city or a new road survives a save
func sync_rows() -> void:
	var m := battle.map
	var rows := PackedStringArray()
	for r in m.rows:
		var line := ""
		for c in m.cols: line += LEGEND_OUT.get(m.at(c, r).t, ".")
		rows.append(line)
	m.rows_src = rows

# ------------------------------------------------------------------ lookups

func fac_of(side: String) -> String: return state.pfac if side == "A" else state.foe if side == "B" else "neu"
func cell(t: Dictionary) -> Cell: return battle.map.cells[_i(t.i)]
func town_at(h: Cell) -> Dictionary: return _by_i.get(h.i, {}) if h else {}
func bld(t: Dictionary) -> Dictionary: return state.bld[str(_i(t.i))]
## a side's capital, {} and null while it's at sea or has no town left to hold court in. Always ask: cells[-1] is no error,
## it is a corner of the sea
func cap_town(side: String) -> Dictionary: return town_at(cap_cell(side))
func cap_cell(side: String) -> Cell:
	var i := _i(state.capA if side == "A" else state.capB)
	return battle.map.cells[i] if i >= 0 else null
## where men who turn up to serve a side gather: the capital, or any town it has
func _muster_cell(side: String) -> Cell:
	if cap_cell(side): return cap_cell(side)
	var mine := towns_of(side)
	return cell(mine[0]) if mine.size() else null

## does every chain of roads from this town to its capital pass through a town the other side holds
func cut_off(t: Dictionary) -> bool:
	var home := cap_cell(t.side) if t.side != "N" else null
	if home == null or home.i == _i(t.i): return false
	var seen := {_i(t.i): true}
	var todo := [_i(t.i)]
	while todo.size():
		var at: int = todo.pop_back()
		if at == home.i: return false
		for x: Array in state.links:
			if not at in x: continue
			var n: int = x[1] if x[0] == at else x[0]
			if seen.has(n) or not _by_i[n].side in ["N", t.side]: continue
			seen[n] = true
			todo.append(n)
	return true

func town_worth(side: String, t: Dictionary) -> int: return Gifts.worth(self, side, t)
func gold(side: String) -> int: return _i(state.gold[side])
func towns_of(side: String) -> Array:
	return state.towns.filter(func(t): return t.side == side)
func need() -> int: return ceili(state.towns.size() * 0.75)
func held(side: String) -> int: return towns_of(side).size()
func has_skill(side: String, k: String) -> bool: return side == "A" and battle.has_skill(k)

func bld_name(k: String, fac: String) -> String:
	if k == "temple": return FAC[fac].temple if FAC.has(fac) else BLD.temple.n
	return BLD[k].n

## pass the side and the town for what it costs there, since some towns build cheaper
func bld_cost(k: String, lv: int, fac: String, side := "", t := {}) -> int:
	var cs: Array = BLD[k].cost
	if lv >= cs.size(): return 0
	var c := float(cs[lv])
	if k == "walls" and FAC[fac].has("walls"): c *= float(FAC[fac].walls)
	if side != "": c *= Gifts.build_k(self, side, t, k)
	return Battle.jround(c)

func is_coast(h: Cell) -> bool: return _touches(h, "sea")

## what a town would pay this side a turn once it has settled down: without its unrest, a siege, its court, and whatever
## of the last holder's the new one would pull down
func would_pay(t: Dictionary, side: String) -> int:
	var had := bld(t)
	var b := had.duplicate()
	if t.side != side: for k: String in b: if BLD.has(k) and BLD[k].get("fac", fac_of(side)) != fac_of(side): b[k] = 0
	var x := t.duplicate()
	x.unrest = 0; x.siege = {}
	# (nobody's, so that what it gives is counted as awake: it isn't yet, in a town that hasn't been taken)
	if t.side != side: x.cap = false; x.side = "N"
	state.bld[str(_i(t.i))] = b
	var n := town_income(x, side)
	state.bld[str(_i(t.i))] = had
	return n

## what the next level of this building adds to what the town pays a turn, in tens of drachmae, 0 for one that earns nothing.
## It's worked out by building it in the air, so it can't differ from what the town then pays
func bld_earns(t: Dictionary, k: String) -> int:
	var b := bld(t)
	var had: Variant = b.get(k)
	var was := would_pay(t, t.side)
	b[k] = _i(had) + 1
	var out := would_pay(t, t.side) - was
	if had == null: b.erase(k)
	else: b[k] = had
	return out

func bld_allowed(k: String, fac: String, h: Cell) -> bool:
	var B: Dictionary = BLD[k]
	if B.has("fac") and B.fac != fac: return false
	if B.has("coast") and not is_coast(h): return false
	return true

func bld_max(k: String, b: Dictionary) -> int:
	var m: int = BLD[k].cost.size() - 1
	return mini(m, maxi(1, _i(b.get("hall", 1)))) if BLD[k].has("cap") else m

## b is what the town has built, t the town itself, since some hire cheaper than others
func unit_cost(k: String, fac: String, b: Dictionary, side := "A", t := {}) -> int:
	var d := DB.unit(k)
	var c := float(d.get("cost", 100))
	if fac == "rom" and k in LEVY: c *= float(FAC.rom.levy)
	if fac == "mac" and k == "phalanx": c *= float(FAC.mac.pike)
	if d.cls == "siege" and _i(b.get("arsenal", 0)): c *= 0.7
	if has_skill(side, "t3"): c *= 0.85
	c *= Gifts.hire_k(self, side, t, k)
	return Battle.jround(c)

func wage_of(k: String, fac: String, side: String) -> float:
	var c := float(ceili(float(DB.unit(k).get("cost", 100)) * 0.06))
	if fac == "car" and k in MERCS: c *= float(FAC.car.merc)
	if fac == "rom" and k in LEVY: c *= float(FAC.rom.levy_pay)
	if fac == "mac" and k == "phalanx": c *= float(FAC.mac.pike)
	if has_skill(side, "t4"): c *= 0.75
	return c

func upkeep_of(u: Unit) -> float:
	if u.hero or u.boss != "" or Once.guest(self, u): return 0.0
	return wage_of(u.t, u.fac if u.fac != "" else fac_of(u.side), u.side)

func upkeep(side: String) -> float:
	var s := 0.0
	for u in battle.side_units(side): s += upkeep_of(u)
	for x in Sea.ships(self, side): s += upkeep_of(Unit.from_dict(x.unit))
	return s

## what a town pays whoever holds it, or what it would pay `side`
func town_income(t: Dictionary, side := "") -> int:
	if side == "": side = t.side
	var b := bld(t)
	var fac := fac_of(side)
	if not FAC.has(fac): return 0
	var g := float([0, 15, 30, 50][clampi(_i(b.get("hall", 1)), 1, 3)]) + (25 if t.cap else 0) + 15 * _i(b.get("market", 0)) + 20 * _i(b.get("harbour", 0)) + 20 * _i(b.get("forum", 0))
	g *= float(FAC[fac].inc)
	if has_skill(side, "t1"): g *= 1.15
	if has_skill(side, "t5"): g += 10
	g = (Battle.jround(g) + Gifts.pays(self, side, t) + Scheme.pays(self, side, t)) * Scheme.income_k(self, t) * Fall.pays_k(self, t)
	# a restless or besieged town pays half
	if _i(t.unrest) > 0: g *= 0.5
	if not t.siege.is_empty(): g *= 0.5
	return Battle.jround(g)

func income(side: String) -> int:
	var g := 0
	for t in towns_of(side): g += town_income(t)
	return g + Fall.from_friends(self, side)

## what his people at home send him each turn on Recruit, Veteran and Companion, in tens of drachmae. It's the same however
## many towns he has, so a war that goes his way doesn't run away with you. Set by playing whole wars (war_probe.sh)
const HIS_SILVER := [20, 78, 230]

## the most companies he keeps in the field, by the size of the island. Rome keeps a few more (PERS)
const HIS_MOST := {"s": 14, "m": 14, "l": 15}

const HIS_LIGHT := 1.0 / 3.0   ## and the share of them that throw or shoot, at most

## the computer's treasury bonus: the difficulty, evened out between commanders whose armies cost more to field
func ai_inc_k() -> float:
	var d := battle.diff
	return (1.2 if d > 1 else d * 1.2) * float(PERS[state.foe].get("inc", 1.0))

## 0 on Recruit, 1 on Veteran, 2 on Companion
func _hard() -> int: return 1 + signi(roundi((battle.diff - 1.0) * 10))

## what comes from home, more for some than for others, again by what their armies cost
func his_silver() -> int:
	var k := _hard()
	return Battle.jround(HIS_SILVER[k] * float(PERS[state.foe].get("silver", [1.0, 1.0, 1.0])[k]))

func income_paid(side: String) -> int: return Battle.jround(income(side) * ai_inc_k()) + his_silver() + Reign.sent(self) if side == "B" else income(side)
func net_income(side: String) -> int: return income_paid(side) - Battle.jround(upkeep(side))

func req_met(reqs: Array, b: Dictionary) -> bool:
	for r in reqs:
		var ok := true
		for bk in r:
			if _i(b.get(bk, 0)) < _i(r[bk]): ok = false
		if ok: return true
	return false

## can this side still pay for a company in a town it holds?
func can_muster(side: String) -> bool:
	var fac := fac_of(side)
	for t in towns_of(side):
		if not t.siege.is_empty(): continue
		for k in recruitable(fac, bld(t), t, side):
			if unit_cost(k, fac, bld(t), side, t) <= gold(side): return true
	return false

func recruitable(fac: String, b: Dictionary, t := {}, side := "") -> Array:
	var out := []
	if Scheme.beyond(self, t): return out
	for row in UNITS.get(fac, []):
		if req_met(row[1], b): out.append(row[0])
	if side != "": for k: String in Gifts.hires(self, side, t): if not k in out: out.append(k)
	return out

func locked(fac: String, b: Dictionary) -> Array:
	var out := []
	for row in UNITS.get(fac, []):
		if not req_met(row[1], b): out.append(row)
	return out

func req_text(reqs: Array, fac: String) -> String:
	var parts := []
	for r in reqs:
		var p := []
		for k in r: p.append("%s %d" % [bld_name(k, fac), _i(r[k])])
		parts.append(" + ".join(p))
	return " or ".join(parts)

# ------------------------------------------------------------------ hooks the battle rules call

## walls: troops in their own town defend 12% better per level
func def_bonus(h: Cell, u: Unit) -> float:
	if h.t != "town": return 0.0
	var t := town_at(h)
	if t.is_empty() or t.side != u.side: return 0.0
	return 0.12 * _i(bld(t).get("walls", 0))

## a town heals only the side that holds it
func cell_heal(u: Unit, h: Cell) -> int:
	if h.t == "town":
		var t := town_at(h)
		if not t.is_empty() and t.side != u.side: return 0
	return h.heal() + Gifts.heal(self, u, h)

## the scutum: Roman levies take 15% less from missiles
func dmg_mult(a: Unit, d: Unit, ranged: bool, mods: Array) -> float:
	var k := Scheme.hit(self, a, mods) * Once.hit(self, a, mods) * Fall.desperate(self, a, d) * Counsel.hit(self, a, d, mods)
	var soft := streets(a, d, ranged)
	if soft < 1.0:
		mods.append(["In the streets", soft])
		k *= soft
	if ranged and d.fac == "rom" and d.t in LEVY:
		mods.append(["Scutum", 0.85])
		return k * 0.85
	return k

const STREETS_HORSE := 0.5      ## what is left of a rider's blow at a militia in its own streets
const STREETS_SHOT := 0.65      ## and of a volley

## a militia fights from its own streets and roofs. Horse can't ride there and shots don't carry, so it takes foot
func streets(a: Unit, d: Unit, ranged: bool) -> float:
	if d.side != "N" or d.t != "militia" or a.cls == "siege" or battle.hex_of(d).t != "town": return 1.0
	return STREETS_SHOT if ranged else STREETS_HORSE if a.cls in ["cav", "lcav", "chariot"] else 1.0

## striking at him ends a truce. And gifts in one hand and a sword in the other: attacking a free town's militia ruins the goodwill bought there
func on_attack(a: Unit, d: Unit) -> void:
	if a.side == "A" and d.side == "B": Peace.broken(self)
	Gifts.struck(self, a, d)
	if d.side != "N" or a.side == "N": return
	var at := Standing.town_of(self, d)
	if at.size(): FreeTowns.struck(self, at, a.side); Fall.broken(self, at, a.side)
	# your own blow at a town's militia is what lets the rest of your men join in (Standing)
	if a.side == "A" and battle.phase == "player": var x := Standing.town_of(self, d); if x.size(): x.hit = battle.turn
	for t in state.towns:
		if t.side == "N" and HexMap.dist(cell(t), d) <= 1 and _i(t.fav.get(a.side, 0)) > 0:
			t.fav[a.side] = maxi(0, _i(t.fav[a.side]) - 60)
			battle.log_chron("%s saw %s attack its militia. Goodwill falls to %d." % [t.name, FAC[fac_of(a.side)].n, _i(t.fav[a.side])], "bad" if a.side == "A" else "")
			return

# ------------------------------------------------------------------ the end of the war

## a war ends when a side has no will left, and by nothing else (Will.verdict). Taking a capital costs him most of a third
## of it. Nothing ends while Macedon is still at sea
func check() -> String: return "" if not state.landing.is_empty() else Will.verdict(self)

# ------------------------------------------------------------------ the turn

func _log(s: String) -> void:
	state.log.append("Turn %d: %s" % [battle.turn, s])
	if state.log.size() > 60: state.log = state.log.slice(state.log.size() - 60)

## a coroutine, like everything his council does: Battle awaits it, and it gives the screen a chance to draw between one
## town and the next
func on_turn(_t: int, side: String) -> void:
	if side == "N": return
	var b := battle
	if side == "B":      # the player's turn has just ended
		Peace.refuse(self)      # a herald nobody answered goes home
		Scheme.scout(self)
	else: Landing.sails(self); WarCaptains.brace(self)
	# sieges run on the besieger's turn; a besieger who has left lifts the siege
	for t in state.towns:
		if t.siege.is_empty(): continue
		var u := b.unit_at(cell(t))
		if not u or u.side != t.siege.side:
			b.log_chron("The siege of %s was lifted." % t.name, "good" if t.side == "A" else "")
			t.siege = {}
			_changed(t)
			continue
		if t.siege.side != side: continue
		var eng := 0
		if Gifts.engines_count(self, t):
			for o in b.side_units(side):
				if o.cls == "siege" and HexMap.dist(o, cell(t)) <= 2: eng += 1
		# Diades' engineers: a Macedonian engine takes two turns off, anyone else's one
		t.siege.left = _i(t.siege.left) - 1 - ((2 if fac_of(side) == "mac" else 1) if eng else 0)
		if _i(t.siege.left) <= 0:
			var prev: String = t.side
			t.siege = {}
			_capture(u, t, prev, true, "siege")
		else:
			b.emit("cell_text", {"i": _i(t.i), "text": "Siege: %d more turn%s" % [_i(t.siege.left), "s" if _i(t.siege.left) > 1 else ""]})
			emit_town(t)
	# restless towns may throw out a garrison that is not there. The first turn nobody is there is the warning
	for t in state.towns:
		if t.side != side or _i(t.unrest) <= 0 or _i(t.capT) == b.turn: continue
		var bare: bool = not watched(t) and not t.cap
		var warned: bool = t.has("bare")
		t.unrest = _i(t.unrest) - 1
		if not bare or _i(t.unrest) <= 0 and not warned: t.erase("bare")
		elif not warned:
			t.bare = b.turn
			if side == "A": b.log_chron("Nobody is keeping an eye on %s. It may revolt next turn." % t.name, "bad")
		elif b.rng.randf() < REVOLT: _revolt(t, "%s revolts" % t.name, "%s threw out %s and declared itself free." % [t.name, FAC[fac_of(side)].n])
		if _i(t.unrest) <= 0: t.erase("bare")
		_changed(t)
	_starving(side)
	Sea.turn(self, side)
	# supply: armies far from their own towns go hungry
	var hungry := 0
	for u in b.side_units(side):
		if supplied(u): continue
		var v := maxi(3, Battle.jround(u.maxhp * 0.06))
		u.hp = maxf(1, u.hp - v)
		u.mor -= 5
		b.emit("hurt", {"id": u.id, "dmg": v, "hp": u.hp, "why": "hunger"})
		hungry += 1
	if hungry and side == "A":
		b.log_chron("%d compan%s more than %d hexes from your towns. Hunger cost them strength and morale." % [hungry, "ies were" if hungry > 1 else "y was", SUPPLY_R], "bad")
	await _turn_start(side)

const REVOLT := 0.25            ## the odds, each turn after the warning

## is there a company of its own side in this town or beside it
func watched(t: Dictionary, but: Unit = null) -> bool:
	return battle.map.within(cell(t), 1).any(func(h: Cell) -> bool: var o := battle.unit_at(h); return o != null and o != but and o.side == t.side)

## what a screen says of a town that may revolt, "" for any other
func unrest_word(h: Cell) -> String:
	var t := town_at(h)
	if t.is_empty() or t.side == "N" or t.cap or _i(t.unrest) <= 0: return ""
	var n := _i(t.unrest)
	if not watched(t): return "Nobody is watching %s. It may revolt %s" % [t.name, "next turn" if t.has("bare") else "in 2 turns"]
	return "Restless for %d more turn%s. Keep a company in it or beside it" % [n, "s" if n > 1 else ""]

## what to say before this company marches there: the town it would leave with nobody to watch it. "" when there's none
func leaving_word(u: Unit, to: Cell) -> String:
	if u == null or to == null: return ""
	for t: Dictionary in state.towns:
		if t.side != u.side or t.cap or _i(t.unrest) <= 0 or HexMap.dist(u, cell(t)) > 1 or HexMap.dist(to, cell(t)) <= 1: continue
		if not watched(t, u): return "%s is restless. With nobody there it may revolt" % t.name
	return ""

# ------------------------------------------------------------------ ways into a free town

const STARVE := 3               ## turns two companies have to sit beside a free town before it opens its gates
const STARVE_MEN := 2
const PAY := 100                ## what the gates of the poorest village cost, in tens of drachmae
const PAY_TURNS := 4            ## and on top of it this many turns of what the town will pay you,
const PAY_WALL := 90            ## this for each level of its walls,
const PAY_GIFT := 20            ## this for what it gives, or this if it's one of the great towns,
const PAY_GREAT := 60
const PAY_MORE := 60            ## and this for each time you've paid before

func _beside(side: String, c: Cell) -> Array[Unit]:
	return battle.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "" and not u.routed and u.cls != "siege" and HexMap.dist(u, c) <= 1)

## the start of a side's turn: the free towns it has shut in eat what they have left
func _starving(side: String) -> void:
	for t: Dictionary in state.towns:
		if t.side != "N":
			t.erase("ring")
			continue
		var c := cell(t)
		var men := _beside(side, c)
		var here := battle.unit_at(c)
		var mine: bool = t.has("ring") and t.ring.side == side
		if men.size() < STARVE_MEN or here == null or here.side != "N":
			if mine: t.erase("ring")
			continue
		if t.has("ring") and not mine and _beside(t.ring.side, c).size() >= STARVE_MEN: continue
		t.ring = {"side": side, "n": (_i(t.ring.n) if mine else 0) + 1}
		var left := STARVE - _i(t.ring.n)
		if left > 0:
			battle.emit("cell_text", {"i": _i(t.i), "text": "Food for %d more turn%s" % [left, "s" if left > 1 else ""]})
			if left == STARVE - 1 and side == "A": battle.log_chron("%s is shut in. It has food for %d more turns." % [t.name, left], "gold")
			continue
		_open_up(men[0], t, "%s ran out of bread and opened its gates." % t.name, "bread")

## the militia goes home and the town is `u`'s side's, taken without a blow
func _open_up(u: Unit, t: Dictionary, why: String, how := "paid") -> void:
	var men := battle.unit_at(cell(t))
	if men and men.side == "N":
		battle.withdraw([men])
	t.erase("ring")
	battle.log_chron(why, "good" if u.side == "A" else "bad")
	_capture(u, t, "N", false, how)

func pay_cost(side: String, t: Dictionary) -> int:
	return PAY + PAY_TURNS * would_pay(t, side) + PAY_WALL * _i(bld(t).get("walls", 0)) + (PAY_GREAT if t.name in Gifts.GREAT else PAY_GIFT if Gifts.line(t.name) != "" else 0) + PAY_MORE * _i(state.paid.get(side, 0))

## the free town this company could buy the gates of, {} when it's beside none
func pay_town(u: Unit) -> Dictionary:
	if u == null or u.routed or u.side == "N": return {}
	for t: Dictionary in state.towns: if t.side == "N" and not Fall.friend(t, u.side) and HexMap.dist(u, cell(t)) <= 1: return t
	return {}

## "" or why the gates can't be bought
func can_pay(u: Unit) -> String:
	if pay_town(u).is_empty(): return "Stand beside a free town first"
	var c := pay_cost(u.side, pay_town(u))
	if gold(u.side) < c: return "Costs %s drachmae" % dr(c)
	return ""

## somebody inside is paid, the gates open and the militia goes home. The next town has heard, and asks for more
func pay_gates(u: Unit) -> bool:
	if can_pay(u) != "" or u.side == "A" and not battle.can_order(u): return false
	var t := pay_town(u)
	state.gold[u.side] = gold(u.side) - pay_cost(u.side, t)
	state.paid[u.side] = _i(state.paid.get(u.side, 0)) + 1
	_open_up(u, t, "Somebody in %s took the silver, and the gates were open by morning." % t.name)
	if u.side == "A":
		battle.emit("treasury", {})
		if not battle.over: battle.finish_unit(u)
	else: u.acted = true
	return true

## the ways into a free town, for its card: [{k, n, d}]
func ways_in(t: Dictionary) -> Array:
	if t.get("side", "") != "N": return []
	var held := battle.unit_at(cell(t)) != null
	var out := []
	var walls := _i(bld(t).get("walls", 0))
	if held:
		out.append({"k": "storm", "n": "Storm it", "d": "Use foot. Horse hits half as hard in the streets, and shots a third less"})
		var n := _i(t.ring.n) if t.has("ring") and t.ring.side == "A" else 0
		out.append({"k": "starve", "n": "Starve it", "d": "Food for %d more turn%s. Keep two companies beside it" % [STARVE - n, "s" if STARVE - n > 1 else ""] if n else "Two companies beside it for %d turns and it opens its gates" % STARVE})
	elif walls: out.append({"k": "siege", "n": "Besiege it", "d": "Nobody guards it. Its walls hold for %d turn%s, or a company on foot can go over them the same day and lose men doing it" % [walls, "s" if walls > 1 else ""]})
	else: out.append({"k": "walk", "n": "March in", "d": "Nobody guards it and it has no walls"})
	out.append({"k": "court", "n": "Court it", "d": "Envoys cost %s from within 3 hexes. At 100 goodwill it joins you, militia and all" % dr(envoy_cost(t))})
	out.append({"k": "pay", "n": "Buy the gates", "d": "%s from a company beside it%s. Every town after it asks %s more" % [dr(pay_cost("A", t)), ", its walls counted in" if walls else "", dr(PAY_MORE)]})
	return out

## does this company eat tonight? Every rule about hunger is here
func supplied(u: Unit) -> bool:
	if Gifts.feeds(self, u) or Sea.fed(self, u) or LastThrow.feeds(self, u): return true
	if Scheme.starves(self, u): return false
	return _nearest_own_town(u) <= SUPPLY_R and not Gifts.starves(self, u)

func _nearest_own_town(u: Unit) -> int:
	var m := 99
	for t in towns_of(u.side): m = mini(m, HexMap.dist(u, cell(t)))
	return m

func _turn_start(side: String) -> void:
	var b := battle
	var fac := fac_of(side)
	if side == "A": _weather_turn()
	var inc := income_paid(side)
	var up := Battle.jround(upkeep(side))
	state.gold[side] = gold(side) + inc - up
	_general_back(side)
	if side == "A":
		if cap_cell("A"): b.emit("cell_text", {"i": _i(state.capA), "text": "+%s  -%s dr." % [dr(inc), dr(up)], "kind": "gold"})
		b.emit("treasury", {})
	# late pay: an empty chest costs morale, and hired men sour fastest
	if gold(side) < 0:
		for u in b.side_units(side):
			if not u.hero and u.boss == "": u.mor -= 12 + (10 if fac == "car" and u.t in MERCS else 0)
		if side == "A":
			b.emit("banner", {"text": "The pay chest is empty", "sub": "Every company loses morale until the men are paid", "kind": "red"})
			b.log_chron("The pay chest is empty. Every company lost morale.", "bad")
	for t in towns_of(side):
		var bb := bld(t)
		var u := b.unit_at(cell(t))
		if not u or u.side != side: continue
		var hp0 := u.hp
		if _i(bb.get("temple", 0)): u.hp = minf(u.maxhp, u.hp + 15); u.mor = minf(u.mor_max, u.mor + 15)
		if _i(bb.get("forum", 0)): u.mor = minf(u.mor_max, u.mor + 20)
		if _i(bb.get("gymnasion", 0)): u.hp = minf(u.maxhp, u.hp + 10)
		if u.hp > hp0: b.emit("heal", {"id": u.id, "v": Battle.jround(u.hp - hp0), "hp": u.hp})
	# Rome: broken companies rally if no enemy is next to them
	if fac == "rom":
		for u in b.side_units(side):
			if not u.routed or b.in_contact(u) or Fields.is_broken(b, u): continue
			u.routed = false
			u.mor = maxf(u.mor, 40)
			b.emit("rally", {"id": u.id})
	# Syracuse: the Six Hundred are hated, and an unguarded town can throw out its oligarchs
	if fac == "syr" and b.rng.randf() < 0.05:
		var ts: Array = towns_of(side).filter(func(t): return not t.cap and not b.unit_at(cell(t)))
		if ts.size():
			var t: Dictionary = ts[b.rng.randi_range(0, ts.size() - 1)]
			_revolt(t, "%s throws out its oligarchs" % t.name, "%s threw out the oligarchs of the Six Hundred." % t.name)
	Gifts.turn(self, side)
	Once.turn(self, side)
	Fall.turn(self, side)
	Will.turn(self, side)
	Will.rise(self, side)
	if side == "A": Peace.turn(self); WarTalk.morning(self); Counsel.turn(self, side)
	if side == "B": await ai_turn()
	if side == "A": _maybe_event()

## a general who was carried off is back at his capital when his days are up, as soon as there's room for him there
func _general_back(side: String) -> void:
	var n := _i(state.generalDown[side])
	if n <= 0: return
	state.generalDown[side] = n - 1
	if n > 1: return
	# beside it, or as near as his own men leave room
	var at: Array[Cell] = []
	if cap_cell(side) != null: at.assign(_spots(cap_cell(side), 1))
	if at.is_empty(): state.generalDown[side] = 1; return
	var u := _general_at(side, at[0])
	battle.emit("banner", {"text": "%s is back" % u.name, "sub": "", "kind": "gold" if side == "A" else "red"})
	if side == "B": battle.log_chron("%s is on his feet again and back with his army." % u.name, "foe")

## the weather changes every third turn
func _weather_turn() -> void:
	var b := battle
	if b.turn % 3 != 1 or b.turn == 1: return
	var r := b.rng.randf()
	var k := "clear" if r < 0.55 else "mist" if r < 0.72 else "rain" if r < 0.92 else "storm"
	if k == b.weather: return
	b.weather = k
	var W := DB.weather(k)
	b.emit("banner", {"text": W.n, "sub": str(W.get("tip", "")).split(".")[0], "kind": "gold" if k == "clear" else "", "what": "weather"})
	b.emit("weather", {"k": k})

# ------------------------------------------------------------------ towns changing hands

func emit_town(t: Dictionary) -> void:
	battle.emit("town", {"i": _i(t.i)})

## a town has changed hands, been besieged or relieved, or settled down: what it gives may have changed with it
func _changed(t: Dictionary) -> void:
	Gifts.refresh(self)
	emit_town(t)

## a company marches into a town that isn't its side's: an open town falls at once, a walled one is besieged
func on_move(u: Unit, h: Cell) -> void:
	if h.t != "town" or u.side == "N" or u.routed: return
	var t := town_at(h)
	if t.is_empty() or t.side == u.side: return
	if u.side == "A" and t.side == "B": Peace.broken(self)
	if not Gifts.besieges(self, u, t): return
	var walls := _i(bld(t).get("walls", 0))
	if walls > 0:
		if not t.siege.is_empty() and t.siege.side == u.side: return
		t.siege = {"side": u.side, "left": walls + (1 if t.cap else 0) + Gifts.siege_more(self, t)}
		t.siege.left = maxi(1, _i(t.siege.left) - Fall.siege_less(self, u.side, t))
		var n := _i(t.siege.left)
		battle.emit("banner", {"text": "Siege of %s" % t.name, "sub": "They can hold out %d turn%s" % [n, "s" if n > 1 else ""] + ("" if u.side == "B" or Fall.cant_carry(self, u) != "" else ", or you can go over the walls"), "kind": "gold" if u.side == "A" else "red"})
		battle.log_chron("%s laid siege to %s. The town falls in %d turn%s unless the besiegers are driven off." % [battle.chron_name(u), t.name, n, "s" if n > 1 else ""], "gold" if u.side == "A" else "bad")
		_changed(t)
		return
	_capture(u, t, t.side, false)

func _capture(u: Unit, t: Dictionary, prev: String, stormed: bool, how := "streets") -> void:
	var b := battle
	t.side = u.side
	t.own = fac_of(u.side)
	var c := cell(t)
	c.own = t.own
	var bb := bld(t)
	# the conquerors pull down what they cannot use
	for k in bb.keys():
		if BLD.has(k) and BLD[k].has("fac") and BLD[k].fac != t.own: bb[k] = 0
	if stormed and _i(bb.get("walls", 0)) > 0: bb.walls = _i(bb.walls) - 1
	t.unrest = Gifts.unrest(self, u.side, t, 2 if prev == "N" else 3)
	t.capT = b.turn
	t.erase("bare"); t.erase("hit"); t.erase("ring"); t.erase("storm")
	t.siege = {}
	t.fav = {"A": 0, "B": 0}
	b.emit("banner", {"text": "%s taken by %s" % [t.name, FAC[t.own].n], "kind": "gold" if u.side == "A" else "red"})
	_log("%s taken by %s" % [t.name, FAC[t.own].n])
	b.log_chron("%s fell to %s. For a few turns it pays half and may revolt." % [t.name, FAC[t.own].n], "good" if u.side == "A" else "bad")
	b.gain_xp(u, 25)
	_lost(t, prev)
	if prev == "N": FreeTowns.fell(self, u.side, t)
	Will.add(self, u.side, Will.TAKEN, "taken")
	_changed(t)
	Gifts.taken(self, u, t, prev)
	Scheme.took(self, t, u.side)
	Fall.took(self, u, t, prev, how)
	Counsel.took(self, t, u.side, how)

## a town has gone from one side to the other: what it costs the side that had it. Its capital costs most, and the court moves
func _lost(t: Dictionary, was: String) -> void:
	if was == "N": t.of = t.side; return
	if not t.cap: Will.add(self, was, Will.LOST, "lost"); return
	if was == "B": state.took = true; OurMan.freed(self)
	Will.add(self, was, Will.CAPITAL, "capital")
	move_court(was)
	WarTalk.say(self, "seat" if was == "B" else "court", {"town": t.name})
	var to := cap_town(was)
	if to.is_empty(): return
	battle.emit("banner", {"text": "%s has fallen" % t.name, "sub": "%s now holds its court at %s" % [FAC[fac_of(was)].n, to.name], "big": true, "kind": "red" if was == "A" else "gold"})
	battle.log_chron("%s was the capital of %s. The court has moved to %s." % [t.name, FAC[fac_of(was)].n, to.name], "bad" if was == "A" else "good")

## the court moves to the town of most worth it still holds. A side with none has no capital
func move_court(side: String) -> void:
	var old := cap_town(side)
	var best := {}
	for t: Dictionary in towns_of(side):
		if t != old and (best.is_empty() or town_worth(side, t) > town_worth(side, best)): best = t
	if old.size(): old.cap = false
	if best.size(): best.cap = true
	state["cap" + side] = _i(best.get("i", -1))
	Gifts.refresh(self)
	battle.emit("court", {"side": side, "i": _i(best.get("i", -1))})
	for t: Dictionary in [old, best]: if t.size(): emit_town(t)

func _revolt(t: Dictionary, head: String, line: String) -> void:
	var b := battle
	var was: String = t.side
	t.side = "N"; t.own = "neu"; t.of = "N"; t.unrest = 0; t.siege = {}
	cell(t).own = ""
	var c := cell(t)
	if not b.unit_at(c): b.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 2})
	b.emit("banner", {"text": head, "kind": "red" if was == "A" else "gold"})
	b.log_chron(line, "bad" if was == "A" else "good")
	_log(head)
	_changed(t)

func join_town(t: Dictionary, side: String, how := "") -> void:
	var b := battle
	var c := cell(t)
	var o := b.unit_at(c)
	if o and o.side == "N":
		o.side = side; o.ai = "" if side == "A" else "hold"; o.guard = 0 if side == "A" else 1; o.acted = true; o.order = "with" if side == "A" else "hold"
		o.fac = fac_of(side)
		b.emit("turncoat", {"id": o.id})
	if t.side == "N": t.of = side
	t.side = side; t.own = fac_of(side); t.fav = {"A": 0, "B": 0}; t.unrest = 0
	c.own = t.own
	b.emit("banner", {"text": "%s joins %s" % [t.name, FAC[t.own].n], "kind": "gold" if side == "A" else "red"})
	_log("%s joined %s by treaty" % [t.name, FAC[t.own].n])
	b.log_chron(how if how != "" else "%s swore an oath to %s and sent its militia." % [t.name, FAC[t.own].n], "good" if side == "A" else "bad")
	_changed(t)
	Gifts.taken(self, null, t, "N")
	Scheme.took(self, t, side)
	Counsel.took(self, t, side, "paid")

## a general cut down in a fight is carried off for three turns of his own side. One caught while his army is being ridden
## down is taken, which is WarPursuit's business, and that is the last of him in this war (generalDown -1)
func hero_now(d: Unit) -> Dictionary: return {"lvl": d.lvl, "xp": d.xp, "hp": d.maxhp, "atk": d.atk, "def": d.def - (3 if battle.has_skill("v1") else 0)}
func on_death(d: Unit) -> void:
	if Once.fell(self, d): pass
	elif d.hero or d.boss != "":
		var mine := d.side == "A"
		if mine: state.hero = hero_now(d)
		# struck down on the other side's turn, the first of his own is about to begin
		state.generalDown[d.side] = DOWN + (0 if battle.turn_side == d.side else 1)
		battle.emit("banner", {"text": "%s is carried from the field" % d.name, "sub": "He comes back in %d turns" % DOWN, "kind": "red" if mine else "gold"})
		battle.log_chron("%s was carried off the field. He's back in %d turns." % [d.name, DOWN], "bad" if mine else "good")
		WarTalk.say(self, "our_general" if mine else "their_general")
		Will.add(self, d.side, Will.GENERAL, "general")
	elif d.t != "militia": Will.add(self, d.side, Will.DEAD, "dead")
	WarCaptains.caught(self, d)
	WarTale.fell(self, d)
	Scheme.fell(self, d)
	Counsel.fell(self, d)
	if d.side == "N":
		var t := town_at(battle.hex_of(d))
		if not t.is_empty(): emit_town(t)

# ------------------------------------------------------------------ the player's hand on the treasury

func can_build(t: Dictionary, k: String) -> String:
	if t.side != "A": return "Not your town"
	var fac := fac_of("A")
	var b := bld(t)
	if not bld_allowed(k, fac, cell(t)): return "Not here"
	var lv := _i(b.get(k, 0))
	if lv >= BLD[k].cost.size() - 1: return "Complete"
	if lv >= bld_max(k, b): return "Needs a bigger town" if k == "hall" else "Raise the council house first"
	if gold("A") < bld_cost(k, lv + 1, fac, "A", t): return "Not enough drachmae"
	return ""

func build_town(side: String, t: Dictionary, k: String) -> bool:
	var fac := fac_of(side)
	var b := bld(t)
	var lv := _i(b.get(k, 0))
	if lv >= BLD[k].cost.size() - 1 or lv >= bld_max(k, b) or not bld_allowed(k, fac, cell(t)): return false
	var c := bld_cost(k, lv + 1, fac, side, t)
	if gold(side) < c: return false
	state.gold[side] = gold(side) - c
	b[k] = lv + 1
	WarWorks.note(self, side, t, k, c)
	if side == "A": battle.log_chron("%s: %s raised to %s." % [t.name, bld_name(k, fac), BLD.hall.lv[lv] if k == "hall" else "level %d" % (lv + 1)], "gold")
	emit_town(t)
	return true

func can_recruit(t: Dictionary, k: String) -> String:
	if t.side != "A": return "Not your town"
	var b := bld(t)
	if Scheme.beyond(self, t): return "Cut off from your capital"
	if not k in recruitable(fac_of("A"), b, t, "A"): return "Needs " + req_text(_reqs(fac_of("A"), k), fac_of("A"))
	if gold("A") < unit_cost(k, fac_of("A"), b, "A", t): return "Not enough drachmae"
	if not battle.free_near(cell(t)): return "No room by the town"
	return ""

func _reqs(fac: String, k: String) -> Array:
	for row in UNITS.get(fac, []):
		if row[0] == k: return row[1]
	return []

func recruit(side: String, t: Dictionary, k: String) -> Unit:
	var b := battle
	var fac := fac_of(side)
	var bb := bld(t)
	var cost := unit_cost(k, fac, bb, side, t)
	if gold(side) < cost: return null
	var h := b.free_near(cell(t))
	# (his own men crowd round Messana on its spit of land, and he can't think to move them out of the way first)
	if not h and side == "B" and _spots(cell(t), 1).size(): h = _spots(cell(t), 1)[0]
	if not h: return null
	state.gold[side] = gold(side) - cost
	Gifts.hired(self, side, t, k)
	var d := DB.unit(k)
	var lv := maxi(1, 1 + (1 if _i(bb.get("barracks", 0)) >= 3 else 0) + (1 if _i(bb.get("gymnasion", 0)) else 0) + (1 if d.cls == "siege" and _i(bb.get("arsenal", 0)) else 0) \
		+ Gifts.hire_lvl(self, side, t, k) + ((mini(3, b.turn / 7) + (1 if b.diff > 1.1 else -1 if b.diff < 0.9 else 0)) if side == "B" else 0))
	var o := {"fac": fac, "lvl": lv}
	var u := b.mk_unit(k, side, h.q, h.r, o)
	u.acted = true
	WarWorks.used(self, t, "raise")
	WarWorks.raised(self, side, t, k, cost, u)
	if side == "A": b.log_chron("%s raised %s." % [t.name, u.name], "gold")
	return u

## gifts and promises: with the general within 3 hexes of a free town
func envoy_cost(t: Dictionary, side := "A") -> int: return Battle.jround((50 + 20 * _i(t.env.get(side, 0))) * Gifts.envoy_k(self, side))

func envoy_towns(u: Unit) -> Array:
	if not u or not u.hero or u.side != "A": return []
	return state.towns.filter(func(t): return t.side == "N" and not Fall.friend(t, "A") and HexMap.dist(u, cell(t)) <= 3)

func send_envoys(u: Unit, t: Dictionary) -> bool:
	var b := battle
	var c := envoy_cost(t)
	if not b.can_order(u) or gold("A") < c or t.side != "N" or Fall.friend(t, "A") or HexMap.dist(u, cell(t)) > 3: return false
	state.gold.A = gold("A") - c
	Gifts.visited(self, "A", t)
	var gain := Gifts.goodwill(self, "A", t, 34 + (8 if HexMap.dist(u, cell(t)) <= 1 else 0) + Battle.jround(maxf(0, u.lvl - 4) * 1.5))
	t.env.A = _i(t.env.get("A", 0)) + 1
	t.fav.A = _i(t.fav.get("A", 0)) + gain
	t.erase("hit")      # it's forgiven, and your men leave the town alone again (Standing.courted)
	t.fav.B = maxi(0, _i(t.fav.get("B", 0)) - 12)
	b.emit("cell_text", {"i": _i(t.i), "text": "Goodwill +%d" % gain, "kind": "heal"})
	b.log_chron("%s sent envoys and silver to %s. Goodwill is %d of 100." % [u.name, t.name, mini(100, _i(t.fav.A))], "gold")
	if _i(t.fav.A) >= 100: join_town(t, "A")
	else: emit_town(t)
	b.finish_unit(u)
	return true

# ------------------------------------------------------------------ founding cities

func found_cost(side: String) -> int:
	return Battle.jround(FOUND_COST * float(FAC[fac_of(side)].found) * (0.7 if has_skill(side, "t2") else 1.0) * Gifts.found_k(self, side))

func can_found_at(h: Cell) -> bool:
	if not h or not h.t in ["plain", "meadow", "farm", "sand", "road", "hill"]: return false
	for t in state.towns:
		if HexMap.dist(cell(t), h) < 3: return false
	var land := 0
	for n in battle.map.neighbors(h):
		if n.t != "sea": land += 1
	return land >= 5

func found_city(side: String, h: Cell) -> bool:
	var b := battle
	var fac := fac_of(side)
	var cost := found_cost(side)
	if gold(side) < cost or not can_found_at(h): return false
	state.gold[side] = gold(side) - cost
	var t := _found(side, h)
	var nm: String = t.name
	state.bld[str(h.i)] = {"hall": 2 if has_skill(side, "t2") else 1, "barracks": 0, "stables": 0, "workshop": 0, "walls": 1 if fac == "mac" else 0, "market": 0, "temple": 0}
	var settlers: bool = Gifts.settles(self, side)
	if settlers: state.bld[str(h.i)].merge({"hall": 2, "market": 1, "barracks": 1, "walls": 1}, true)
	for n in b.map.neighbors(h):
		if n.t in ["plain", "meadow"] and b.rng.randf() < 0.6: n.t = "farm"
	sync_rows()
	Gifts.refresh(self)
	if side == "A": state.founded = _i(state.founded) + 1
	else: state.founded_b = _i(state.get("founded_b", 0)) + 1
	if settlers:
		var at := b.free_near(h)
		if at: b.mk_unit(ARMY[fac][0], side, at.q, at.r, {"fac": fac, "lvl": 2}).acted = true
	b.emit("found", {"i": h.i})
	b.emit("banner", {"text": "%s is founded" % nm, "kind": "gold" if side == "A" else "red"})
	_log("%s founded %s" % [FAC[fac].n, nm])
	b.log_chron("%s founded %s." % [FAC[fac].n, nm], "gold" if side == "A" else "foe")
	return true

## a new town on the map with a name of its own, joined to the two nearest. Whoever calls gives it its buildings
func _found(side: String, h: Cell) -> Dictionary:
	var fac := fac_of(side)
	var used := {}
	for t in state.towns: used[t.name] = true
	var nm := ""
	for n in NEWCITY[fac]:
		if not used.has(n): nm = n; break
	if nm == "":
		for p in PLACES:
			if not used.has(p[0]): nm = p[0]; break
	if nm == "": nm = "Nea Polis"
	var t := _new_town(h, nm, side, "punic" if fac == "car" else "greek")
	t.new = true
	state.towns.append(t)
	_by_i[h.i] = t
	_raise_town(t)
	_link_up(t)
	return t

## the camp where Macedon came ashore: a village with a wall and a drill ground, and the court in it
func plant_capital(side: String, h: Cell) -> void:
	var t := _found(side, h)
	t.cap = true
	state["cap" + side] = h.i
	state.bld[str(h.i)] = {"hall": 1, "barracks": 1, "stables": 0, "workshop": 0, "walls": 1, "market": 0, "temple": 0}
	sync_rows()
	_changed(t)

func order_found(u: Unit) -> bool:
	if not battle.can_order(u) or not (u.hero or Gifts.founds(self, u)): return false
	if not found_city("A", battle.hex_of(u)): return false
	battle.finish_unit(u)
	return true

# ------------------------------------------------------------------ supplies from an agora

func can_buy_sup(t: Dictionary, k: String) -> bool:
	var S: Dictionary = DB.data().supplies
	if t.side != "A" or _i(bld(t).get("market", 0)) <= 0 or not S.has(k): return false
	var n := 0
	for x in battle.sup: n += _i(battle.sup[x])
	return n < Battle.SUP_MAX and gold("A") >= _i(S[k].cost)

func buy_sup(t: Dictionary, k: String) -> bool:
	if not can_buy_sup(t, k): return false
	state.gold.A = gold("A") - _i(DB.data().supplies[k].cost)
	battle.sup[k] = _i(battle.sup.get(k, 0)) + 1
	WarWorks.used(self, t, "buy")
	return true

# ------------------------------------------------------------------ the general's skills

func can_learn(k: String) -> bool: return battle.sp > 0 and DB.skill_open(k, battle.skills)

func learn(k: String) -> bool:
	if not can_learn(k): return false
	battle.skills.append(k)
	battle.sp -= 1
	if k == "v1":
		var h := battle.hero_of("A")
		if h: h.def += 3
	return true

# ------------------------------------------------------------------ events

func _maybe_event() -> void:
	var b := battle
	if b.turn < 3 or (_i(state.last_ev) and b.turn - _i(state.last_ev) < 3) or b.rng.randf() > 0.35: return
	var L := []
	for k in EVENTS:
		if not k in state.seen_ev and _event_ok(k): L.append(k)
	if L.is_empty(): return
	var k: String = L[b.rng.randi_range(0, L.size() - 1)]
	state.seen_ev.append(k)
	state.last_ev = b.turn
	state.pending = k
	if b.auto: resolve_event(bot_event_pick())

func _event_ok(k: String) -> bool:
	var g := gold("A")
	if not WarEvents.fits(self, k): return false
	match k:
		"merc": return g >= 120
		"omen": return g >= 30
		"plague": return towns_of("A").any(func(t): return not t.cap)
		"deserters": return g >= 50
		"spy": return g >= 40
		"storm": return battle.weather != "storm"
		"veteran": return battle.side_units("A").any(func(u): return not u.hero and u.lvl >= 3)
	return true

## the event waiting for the player: {id, t, b, o, d: what each answer comes to}
func pending_event() -> Dictionary:
	var k: String = state.get("pending", "")
	if k == "": return {}
	var E: Dictionary = EVENTS[k]
	var x := WarEvents.tell(self, k)
	return {"id": k, "t": E.t, "b": x.b, "o": E.o, "d": x.d}

func bot_event_pick() -> int:
	match str(state.pending):
		"merc", "grain", "omen", "plague", "deserters", "veteran": return 0
		"spy": return 0 if gold("A") > 120 else 1
	return 0

## the player chose option i; returns what happened
func resolve_event(i: int) -> String:
	var k: String = state.get("pending", "")
	state.pending = ""
	if k == "": return ""
	var b := battle
	var A := b.side_units("A")
	var out := ""
	match [k, i]:
		["merc", 0]:
			state.gold.A = gold("A") - 120
			var at := _muster_cell("A")
			var h := b.free_near(at) if at else null
			if h: b.mk_unit("campanian", "A", h.q, h.r, {"fac": "cam", "lvl": 3, "name": "Campanian Swords"})
			out = "The Campanians sign on. Keep paying them."
		["merc", 1]: out = "They shrug and head back into the hills."
		["grain", 0]:
			state.gold.A = gold("A") + 80
			out = "The dealers pay in Attic silver."
		["grain", 1]:
			for u in A:
				u.mor = minf(u.mor_max, u.mor + 25)
				u.hp = minf(u.maxhp, u.hp + Battle.jround(u.maxhp * 0.15))
				b.emit("heal", {"id": u.id, "v": 0, "hp": u.hp})
			out = "Fresh bread in every tent. Every company gets back some strength and morale."
		["omen", 0]:
			state.gold.A = gold("A") - 30
			for u in A: u.mor = u.mor_max; u.cd = {}
			out = "The omens are good. Every company is at full morale and every special order is ready again."
		["omen", 1]: out = "The seer sulks. Nobody else minds."
		["plague", 0]:
			state.gold.A = maxi(0, gold("A") - 60)
			out = "The fever is gone within the week."
		["plague", 1]:
			for u in A:
				if b.rng.randf() < 0.35:
					u.hp = maxf(1, Battle.jround(u.hp * 0.75))
					b.emit("hurt", {"id": u.id, "dmg": 0, "hp": u.hp, "why": "fever"})
			out = "The fever gets into the camps. Some companies lose a quarter of their men."
		["deserters", 0]:
			state.gold.A = gold("A") - 50
			var at := _muster_cell("A")
			var h := b.free_near(at) if at else null
			if h: b.mk_unit(ARMY[state.foe][0], "A", h.q, h.r, {"fac": state.pfac, "lvl": 3, "name": "Turncoats"})
			out = "They swear the oath and take your pay."
		["deserters", 1]:
			var paid := mini(40, maxi(0, gold("B")))
			state.gold.B = gold("B") - paid
			state.gold.A = gold("A") + paid
			out = "Their old commander pays %s drachmae to get them back." % dr(paid)
		["spy", 0]:
			state.gold.A = gold("A") - 40
			if b.rng.randf() < 0.7:
				var g := Battle.jround(maxi(0, gold("B")) * 0.35)
				state.gold.B = gold("B") - g
				state.gold.A = gold("A") + g
				out = "It works. %s drachmae come over the wall in grain sacks." % dr(g)
			else: out = "The clerk is caught and crucified. The 400 drachmae are gone."
		["spy", 1]: out = "The clerk sells the same offer to someone else."
		["storm", 0]:
			b.weather = "storm"
			b.emit("weather", {"k": "storm"})
			out = "The storm breaks before nightfall. Missiles do 30% less damage while it lasts."
		["veteran", 0]:
			state.gold.A = maxi(0, gold("A") - 40)
			for u in A: u.mor = minf(u.mor_max, u.mor + 15)
			out = "The men cheer him out of the gate. Every company gains morale."
		["veteran", 1]:
			var vets: Array = A.filter(func(u): return not u.hero and u.lvl >= 3)
			if vets.size(): b.gain_xp(vets[b.rng.randi_range(0, vets.size() - 1)], 60)
			out = "He stays, grumbling, and drills his company harder than ever."
	b.emit("treasury", {})
	if out != "": b.log_chron(out, "gold")
	return out

# ------------------------------------------------------------------ the enemy power

const SPARE := 150              ## in tens of drachmae, over and above what he keeps for wages, before he buys anybody's gates

func _reserve(P: Dictionary) -> float: return maxf(0, upkeep("B") * 2 * float(P.resK))

func _wishlist(b: Dictionary, P: Dictionary, fac: String) -> Array:
	var L := []
	if battle.turn <= 10: L.append_array(P.first)
	if _i(b.get("hall", 1)) < 3: L.append("hall")
	if _i(b.get("market", 0)) < bld_max("market", b): L.append("market")
	if _i(b.get("barracks", 0)) < bld_max("barracks", b): L.append("barracks")
	L.append_array(FAC[fac].unique)
	L.append_array(["stables", "walls", "temple", "workshop"])
	return L

## the computer's turn at the treasury and the map: build, recruit, found, court, and see where everybody goes. A coroutine:
## no piece of it between two breaths may take more than about 8 ms
func ai_turn() -> void:
	var b := battle
	var fac: String = state.foe
	var P: Dictionary = PERS[fac]
	var rep := {"turn": b.turn, "built": 0, "raised": 0, "envoys": 0, "founded": 0, "orders": 0}
	state.ai = rep
	Landing.turn(self)
	var ships := Breakout.purse(self)      # silver put by for his ships when he's shut in
	var mine: Array = towns_of("B")
	for i in range(mine.size() - 1, 0, -1):
		var j := b.rng.randi_range(0, i)
		var tmp = mine[i]; mine[i] = mine[j]; mine[j] = tmp
	for t in mine:
		await b._breath()
		var bb := bld(t)
		for k in _wishlist(bb, P, fac):
			if not bld_allowed(k, fac, cell(t)): continue
			var lv := _i(bb.get(k, 0))
			if lv >= bld_max(k, bb) or lv >= BLD[k].cost.size() - 1: continue
			var c := bld_cost(k, lv + 1, fac, "B", t)
			if gold("B") - c > _reserve(P) + 120 + ships and b.rng.randf() < 0.55:
				state.gold.B = gold("B") - c
				bb[k] = lv + 1
				rep.built += 1
				emit_town(t)
			break
		# (his scheme buys the engines, when it has learned it wants one)
		var avail := recruitable(fac, bb, t, "B").filter(func(k: String) -> bool: return DB.unit(k).cls != "siege")
		var cap := mini(int(HIS_MOST[state.size]) + int(P.get("more", [0, 0, 0])[_hard()]), 7 + b.turn / 2 + mine.size() * 2)
		if avail.is_empty() or b.side_units("B").size() >= cap: continue
		if net_income("B") < -25 and gold("B") < 300: continue
		# weigh what the enemy fields: horse against archers, spears against horse
		var foes := b.side_units("A")
		var cav: int = foes.filter(func(u): return u.cls == "cav" or u.cls == "lcav").size()
		var foot := foes.size() - cav
		var score := {}
		for k in avail:
			var d := DB.unit(k)
			var s := float(d.cost) * 0.01 + b.rng.randf() * 2 + float(P.pref.get(d.cls, 0))
			if cav > foot / 2.0 and d.cls in ["spear", "pike"]: s += 2
			if d.cls == "ele": s += 1.2
			score[k] = s
		# a full chest buys a second company in the same town, as long as the reserve for wages stays
		for n in 2:
			if b.side_units("B").size() >= cap: break
			var few := b.side_units("B").size() < 6 + b.turn / 4
			var keep := _reserve(P) if n else 0.0 if few else _reserve(P) * 0.5
			keep += ships
			var best := ""
			# he'd sooner save up than send out an army of slingers
			var men := b.side_units("B")
			var light := men.filter(func(u: Unit) -> bool: return u.cls in ["missile", "skirm"]).size() >= (men.size() + 1) * HIS_LIGHT
			for k in avail:
				if light and DB.unit(k).cls in ["missile", "skirm"]: continue
				if unit_cost(k, fac, bb, "B", t) <= gold("B") - keep and (best == "" or score[k] > score[best]): best = k
			if best == "" or not recruit("B", t, best): break
			rep.raised += 1
			for k in avail: score[k] -= 0.6 if k == best else 0.0
	if b.turn >= 6 and b.turn % int(P.found_every) == 0 and gold("B") > found_cost("B") + 300:
		await b._breath()
		var spots := []
		var capA := cap_cell("A")
		for h in b.map.cells:
			if not can_found_at(h) or b.unit_at(h) or (capA and HexMap.dist(h, capA) <= 6): continue
			if mine.any(func(t): return HexMap.dist(cell(t), h) <= 6): spots.append(h)
		if spots.size() and found_city("B", spots[b.rng.randi_range(0, spots.size() - 1)]): rep.founded += 1
	# with silver to spare he buys a gate his men are standing at
	for t: Dictionary in towns_of("N"):
		if gold("B") - pay_cost("B", t) < _reserve(P) + SPARE or b.unit_at(cell(t)) == null: continue
		var men := _beside("B", cell(t))
		if men.size(): pay_gates(men[0]); break
	await b._breath()
	await Scheme.turn(self)
	rep.orders = state.scheme.posts.size()
	# the enemy courts the free towns too; a merchant city does it most
	# (but not one his own men have been sent to take)
	var neu: Array = towns_of("N").filter(func(x: Dictionary) -> bool: return not _i(x.i) in state.scheme.targets and not _i(x.i) in state.scheme.posts.values())
	if neu.size() and b.rng.randf() < float(P.court):
		var capB := cap_cell("B")
		if capB: neu.sort_custom(func(x, y): return HexMap.dist(cell(x), capB) < HexMap.dist(cell(y), capB))
		var t: Dictionary = neu[0]
		var c := envoy_cost(t, "B")
		if gold("B") > c + upkeep("B") * 2 + 80:
			state.gold.B = gold("B") - c
			t.fav.B = _i(t.fav.get("B", 0)) + Gifts.goodwill(self, "B", t, 30)
			t.env.B = _i(t.env.get("B", 0)) + 1
			t.fav.A = maxi(0, _i(t.fav.get("A", 0)) - 10)
			rep.envoys += 1
			b.log_chron("Envoys from %s brought gifts to %s." % [FAC[fac].n, t.name], "foe")
			if _i(t.fav.B) >= 100: join_town(t, "B")
			else: emit_town(t)
