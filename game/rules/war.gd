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
		"plus": ["Legionaries are citizen levies. They cost 15% less to raise and 20% less to keep.", "Broken companies rally at the start of their turn if no enemy is next to them.", "The maniples. A line company can step through a tired one for no command and strike the same turn.", "The scutum. Hastati, principes and triarii take 15% less from missiles.", "New colonies cost 25% less to found."],
		"minus": ["Poor horse. Equites only, with no elephants or heavy cavalry.", "The legion is still new in 322 BC and has few veterans."],
		"hist": "A republic of farmers, deep in a long war with the Samnites. In 321 BC a whole Roman army will surrender at the Caudine Forks. In this story Rome crosses to Sicily nearly sixty years early."},
	"syr": {"n": "Syracuse", "motto": "City of Dionysius", "hall": "Bouleuterion", "temple": "Temple of Athena", "inc": 1.1, "found": 1.0, "unique": ["arsenal"], "boss": "sosistratus", "walls": 0.7,
		"plus": ["The Great Harbour and the best farmland in Sicily. Income is 10% higher.", "Walls cost 30% less. Dionysius walled in the whole plateau above the city.", "The Arsenal of Dionysius. Siege engines cost 30% less and start a level higher. His engineers built the first catapults here in 399 BC.", "Hoplites, peltasts and Syracusan horse."],
		"minus": ["The Six Hundred are hated. A town with no garrison can revolt any turn.", "No elephants and few elite troops."],
		"hist": "The biggest Greek city in the west. Timoleon threw out the tyrants. Now the Six Hundred rule, and Agathocles is in exile waiting for his chance."},
}

## each power's seat, first army and general
const SEAT := {"mac": "Heraclea", "car": "Lilybaeum", "rom": "Messana", "syr": "Syracuse"}
const ARMY := {"mac": ["hypaspist", "phalanx", "agrianian", "archer"], "car": ["libyan", "libyan", "slinger", "numidian"],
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
	"hall": {"n": "Council house", "cost": [0, 0, 300, 650], "d": "Village, then Town, then City. Each step pays more and lets the agora, barracks and stables go a level higher.", "lv": ["Village", "Town", "City"]},
	"market": {"n": "Agora", "cost": [0, 100, 220], "d": "+150 drachmae a turn per level. Sells supplies for the army.", "cap": 1},
	"barracks": {"n": "Barracks", "cost": [0, 100, 200, 350], "d": "Each level unlocks better infantry.", "cap": 1},
	"stables": {"n": "Stables", "cost": [0, 160, 300], "d": "Unlocks cavalry, then heavy horse and elephants.", "cap": 1},
	"workshop": {"n": "Siege workshop", "cost": [0, 250], "d": "Builds stone-throwers."},
	"walls": {"n": "Walls", "cost": [0, 120, 240], "d": "Troops in the town defend 12% better per level. Each level adds a turn to a siege."},
	"temple": {"n": "Temple", "cost": [0, 150], "d": "A company in the town heals 15 and regains 15 morale each turn."},
	"gymnasion": {"n": "Gymnasion", "fac": "mac", "cost": [0, 220], "d": "Recruits trained here start a level higher. With level 3 barracks it unlocks the Silver Shields."},
	"harbour": {"n": "Harbour", "fac": "car", "coast": 1, "cost": [0, 180, 320], "d": "+200 drachmae a turn per level. Coastal towns only."},
	"mercs": {"n": "Mercenary market", "fac": "car", "cost": [0, 200], "d": "Hire Iberians, Gauls and Balearic slingers here, no barracks needed."},
	"forum": {"n": "Forum", "fac": "rom", "cost": [0, 160], "d": "+200 drachmae a turn. A company in the town regains 20 morale each turn."},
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
	"car": {"sail": 4, "first": ["market", "harbour", "mercs"], "pref": {"lcav": 1.6, "cav": 1.3, "ele": 1.8, "missile": 1.0, "chariot": 1.1}, "resK": 1.1, "mass": 5, "guards": 2, "found_every": 5, "inc": 0.95, "court": 0.55},
	# Postumius, a stubborn consul: barracks first, floods the field with levies and never stops coming
	"rom": {"first": ["barracks", "forum"], "pref": {"heavy": 0.9, "spear": 0.9, "skirm": 0.6}, "resK": 0.95, "mass": 4, "guards": 1, "found_every": 4, "inc": 1.0, "court": 0.3},
	# Ptolemy, a careful Macedonian: barracks and market first, a phalanx with horse on the wings, new cities as he goes
	"mac": {"first": ["barracks", "market"], "pref": {"cav": 1.4, "pike": 1.2, "heavy": 1.0}, "resK": 1.0, "mass": 4, "guards": 1, "found_every": 4, "inc": 1.15, "court": 0.4},
	# Sosistratus, an oligarch with enemies at home: a citizen army first, then walls and engines
	"syr": {"first": ["barracks", "market", "walls"], "pref": {"cav": 1.3, "spear": 1.1, "siege": 0.6}, "resK": 0.9, "mass": 4, "guards": 1, "found_every": 6, "inc": 1.15, "court": 0.35},
}

## the war throws up choices between turns
const EVENTS := {
	"merc": {"t": "A Campanian captain at the gate", "b": "An Oscan captain has walked in from the hills with three hundred men. Their last employer stopped paying them. He wants 1,200 drachmae to sign on with you.",
		"o": ["Hire them · 1,200", "Send them away"]},
	"grain": {"t": "Grain ships from Egypt", "b": "Three merchantmen from Naucratis are in your harbour with wheat for the army. The town’s grain dealers offer 800 drachmae for the lot.",
		"o": ["Sell the cargo · +800", "Feed the army"]},
	"omen": {"t": "An eagle on the right", "b": "At dawn an eagle came down on the right of the camp and took a hare. %s Yours wants a bull sacrificed to be sure.",
		"o": ["Sacrifice a bull · 300", "Eagles eat hares"]},
	"plague": {"t": "Fever in the lower town", "b": "Fever has broken out in one of your towns. The physicians want 600 drachmae for herbs and to burn the bedding.",
		"o": ["Pay the physicians · 600", "Let it run its course"]},
	"deserters": {"t": "Deserters from the enemy", "b": "A company of enemy soldiers crossed the lines last night. They haven’t been paid in months and want to serve you instead.",
		"o": ["Take them in · 500", "Send them back in chains"]},
	"spy": {"t": "A spy in the enemy treasury", "b": "A clerk in the enemy treasury will open the strongroom for 400 drachmae. He says he can smuggle out a third of what’s inside.",
		"o": ["Pay him · 400", "Spies are bad luck"]},
	"storm": {"t": "Weather from the west", "b": "The fishermen are hauling their boats high up the beach. They say a storm is coming in off the sea and it will last for days.",
		"o": ["Batten down"]},
	"veteran": {"t": "A veteran asks to retire", "b": "An old file leader wants to retire on a plot of land. Twenty years in the ranks, every wound in front. The men want to see what you do.",
		"o": ["Give him land · 400", "Refuse"]},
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
## towns where they stood: [name, lon, lat, punic]. The four seats come first
const PLACES := [["Lilybaeum", 12.44, 37.80, 1], ["Heraclea", 13.28, 37.40, 0], ["Syracuse", 15.27, 37.08, 0], ["Messana", 15.54, 38.18, 0],
	["Akragas", 13.58, 37.30, 0], ["Panormus", 13.36, 38.11, 1], ["Gela", 14.25, 37.08, 0], ["Selinus", 12.83, 37.59, 1],
	["Himera", 13.82, 37.96, 0], ["Katane", 15.08, 37.50, 0], ["Henna", 14.28, 37.57, 0], ["Segesta", 12.84, 37.94, 0],
	["Leontini", 15.00, 37.28, 0], ["Tauromenion", 15.28, 37.85, 0], ["Kamarina", 14.45, 36.88, 0], ["Motya", 12.47, 37.87, 1],
	["Entella", 13.12, 37.77, 0], ["Morgantina", 14.48, 37.43, 0], ["Agyrion", 14.52, 37.66, 0], ["Solus", 13.53, 38.08, 1],
	["Kale Akte", 14.47, 38.02, 0], ["Herbita", 14.40, 37.80, 0], ["Kentoripa", 14.73, 37.62, 0], ["Halicyae", 12.90, 37.80, 0],
	["Thermae", 13.69, 37.97, 1], ["Hippana", 13.43, 37.70, 0], ["Iaitas", 13.17, 37.96, 0], ["Makella", 13.30, 37.80, 0]]
const SIZES := {"s": [20, 15, 6], "m": [26, 20, 9], "l": [32, 24, 12]}
const LEGEND_OUT := {"plain": ".", "meadow": ",", "forest": "f", "hill": "h", "mount": "M", "river": "~", "ford": "=", "sea": "S", "sand": "s",
	"marsh": "m", "road": "r", "town": "T", "fort": "F", "temple": "A", "camp": "C", "wall": "W", "gate": "G", "farm": "w", "ruin": "R"}

var _by_i: Dictionary = {}   ## cell index -> town dictionary (rebuilt on load)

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

## a new war: you play `pfac` against `foe` on an island of size s, m or l
static func create(pfac: String, foe: String, size: String, diff: float, seed_value: int, hero_name: String = "Menon") -> Battle:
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
	w.state = {"pfac": pfac, "foe": foe, "size": size, "lead": lead, "officer": hero_name, "gold": {"A": 0, "B": 0}, "bld": {}, "towns": [],
		"capA": -1, "capB": -1, "heroDown": 0, "founded": 0, "hold": {"A": 0, "B": 0}, "why": "", "hero": {"lvl": 4, "xp": 0, "hp": 124, "atk": 31, "def": 21},
		"log": [], "seen_ev": [], "last_ev": 0, "pending": "", "sieging": [], "ai": {}, "tod": ["day", "day", "dawn", "dusk"][b.rng.randi_range(0, 3)]}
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
	var A := w.cap_cell("A")
	var B := w.cap_cell("B")
	w._hero_at(A)
	var na := w._spots(A)
	for i in ARMY[pfac].size():
		if i < na.size(): b.mk_unit(ARMY[pfac][i], "A", na[i].q, na[i].r, {"lvl": 2, "fac": pfac})
	var boss_k: String = FAC[foe].boss
	b.mk_unit(DB.boss(boss_k).base, "B", B.q, B.r, {"boss": boss_k, "fac": foe})
	var nb := w._spots(B)
	for i in ARMY[foe].size():
		if i < nb.size(): b.mk_unit(ARMY[foe][i], "B", nb[i].q, nb[i].r, {"lvl": 2, "fac": foe})
	for t in S.towns:
		if t.side == "N":
			var c := w.cell(t)
			b.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 3 if t.seat else 2})
	w.relink()
	return b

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

## your general: the officer named on the title screen for Macedon, the power's own leader for the others
func _hero_at(h: Cell) -> Unit:
	var lead: String = state.lead
	var o := {"hero": true, "name": battle.hero_name, "rec": state.hero.duplicate(), "fac": state.pfac}
	if lead != "": o.m = DB.boss(lead).m
	var u := battle.mk_unit("hero", "A", h.q, h.r, o)
	if lead != "": u.title = DB.boss(lead).title
	return u

func objective() -> String:
	var N: int = state.towns.size()
	if _i(state.hold.A): return "%d of %d towns held, turn %d of 3" % [held("A"), N, _i(state.hold.A)]
	if _i(state.hold.B): return "%s holds %d of %d towns, turn %d of 3" % [FAC[state.foe].n, held("B"), N, _i(state.hold.B)]
	return "Take %s, or hold %d of %d towns" % [cap_town("B").name, need(), N]

func enemy_name() -> String: return FAC[state.foe].n + " moves"

func lose_text() -> String:
	match str(state.why):
		"towns": return "%s held three quarters of the towns for three turns." % FAC[state.foe].n
		"army": return "You have no companies left in the field, and no money to raise more."
	return "%s has fallen." % cap_town("A").name

func intro_text() -> String:
	var p: String = state.pfac
	return "You hold %s%s. To win, take %s, hold three quarters of the towns for three turns, or wipe out the enemy army when their treasury is too empty to raise another. Towns pay drachmae every turn and every company draws wages." % [
		SEAT[p], "" if SEAT[p] == FAC[p].n else " for " + FAC[p].n, cap_town("B").name]

func relink() -> void:
	_by_i = {}
	for t in state.towns: _by_i[_i(t.i)] = t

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
	_place_towns(int(dims[2]))
	_roads()
	_connect()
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

## the two powers at war hold their seats; the other two seats are free cities, walled and rich;
## then the biggest towns of the island, as many as the size allows, none too close to another
func _place_towns(count: int) -> void:
	var m := battle.map
	var pfac: String = state.pfac
	var foe: String = state.foe
	var chosen: Array = []
	var min_d := 3 if state.size == "s" else 4
	var seats := {}
	for k in POWERS: seats[SEAT[k]] = k
	var pool: Array = []
	for p in PLACES:
		if not seats.has(p[0]): pool.append(p)
	# a little variety from war to war: the big towns keep their order, the small ones are shuffled
	var head := pool.slice(0, 8)
	var tail := pool.slice(8)
	for i in range(tail.size() - 1, 0, -1):
		var j := battle.rng.randi_range(0, i)
		var tmp = tail[i]; tail[i] = tail[j]; tail[j] = tmp
	var order: Array = []
	for p in PLACES:
		if seats.has(p[0]): order.append(p)
	order.append_array(head)
	order.append_array(tail)
	for p in order:
		var is_seat := seats.has(p[0])
		if not is_seat and chosen.size() >= count: break
		var c := _cell_near_geo(p[1], p[2])
		if not c: continue
		var close := false
		for t in chosen:
			if HexMap.dist(m.cells[int(t.i)], c) < min_d: close = true
		if close and not is_seat: continue
		var side := "N"
		var own := "neu"
		if is_seat and seats[p[0]] == pfac: side = "A"; own = pfac
		elif is_seat and seats[p[0]] == foe: side = "B"; own = foe
		var t := {"i": c.i, "name": p[0], "side": side, "own": own, "cap": side != "N", "seat": is_seat and side == "N", "style": "punic" if p[3] else "greek",
			"unrest": 0, "capT": -1, "siege": {}, "fav": {"A": 0, "B": 0}, "env": {"A": 0, "B": 0}}
		chosen.append(t)
		if side == "A": state.capA = c.i
		if side == "B": state.capB = c.i
	state.towns = chosen
	relink()
	for t in chosen:
		var c := cell(t)
		c.t = "town"; c.name = t.name; c.own = t.own if t.side != "N" else ""; c.style = t.style
		for n in m.neighbors(c):
			if n.t in ["plain", "meadow"] and battle.rng.randf() < 0.5: n.t = "farm"
			if n.t == "mount": n.t = "hill"
		if t.cap:
			for n in m.neighbors(c):
				if n.t in ["mount", "river", "marsh"]: n.t = "plain"

## each town is joined by road to its two nearest neighbours, as in the web build
func _roads() -> void:
	var m := battle.map
	var towns: Array[Cell] = []
	for t in state.towns: towns.append(cell(t))
	var done := {}
	for a in towns:
		var others: Array = towns.filter(func(x): return x != a)
		others.sort_custom(func(x, y): return HexMap.dist(a, x) < HexMap.dist(a, y))
		for b in others.slice(0, 2):
			var key := "%d-%d" % [mini(a.i, b.i), maxi(a.i, b.i)]
			if done.has(key): continue
			done[key] = true
			var cur: Cell = a
			for k in 40:
				if cur == b: break
				var best: Cell = null
				var bd := 1e9
				for n in m.neighbors(cur):
					if n.t == "mount" or n.t == "sea": continue
					var d := HexMap.dist(n, b) + (3 if n.t == "river" else 0)
					if d < bd: bd = d; best = n
				if not best: break
				if best.t == "river": best.t = "ford"
				elif not best.t in ["mount", "river", "sea", "town", "ford"] and best != b: best.t = "road"
				cur = best

## every town can be reached on foot, and each capital by two roads that share no ground, so that one company in
## a gap can't shut a city away. Messana sits on a spit: on the small map it had a single hex beside it
func _connect() -> void:
	for t in state.towns: _way(cell(t), cap_cell("A"), {})
	var a := cap_cell("A")
	var z := cap_cell("B")
	var taken := {}
	for c in _way(z, a, {}): if c != a and c != z: taken[c.i] = true
	_way(z, a, taken)

## the easiest way on foot between two towns, keeping off `shut`. Open ground is free to cross, a mountain takes
## digging, and the sea is filled only when nothing else will do. Whatever was in the way is opened
func _way(from: Cell, to: Cell, shut: Dictionary) -> Array[Cell]:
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
		if at.cost() >= 99: at.t = "sand" if at.t == "sea" else "ford" if at.t == "river" else "hill"
		out.append(at)
		at = prev.get(at.i)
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
func cap_town(side: String) -> Dictionary: return town_at(battle.map.cells[_i(state.capA if side == "A" else state.capB)])
func cap_cell(side: String) -> Cell: return battle.map.cells[_i(state.capA if side == "A" else state.capB)]
func gold(side: String) -> int: return _i(state.gold[side])
func towns_of(side: String) -> Array:
	return state.towns.filter(func(t): return t.side == side)
func need() -> int: return ceili(state.towns.size() * 0.75)
func held(side: String) -> int: return towns_of(side).size()
func has_skill(side: String, k: String) -> bool: return side == "A" and battle.has_skill(k)

func bld_name(k: String, fac: String) -> String:
	if k == "hall": return FAC[fac].hall if FAC.has(fac) else BLD.hall.n
	if k == "temple": return FAC[fac].temple if FAC.has(fac) else BLD.temple.n
	return BLD[k].n

func bld_cost(k: String, lv: int, fac: String) -> int:
	var cs: Array = BLD[k].cost
	if lv >= cs.size(): return 0
	var c := float(cs[lv])
	if k == "walls" and FAC[fac].has("walls"): c *= float(FAC[fac].walls)
	return Battle.jround(c)

func is_coast(h: Cell) -> bool: return _touches(h, "sea")

func bld_allowed(k: String, fac: String, h: Cell) -> bool:
	var B: Dictionary = BLD[k]
	if B.has("fac") and B.fac != fac: return false
	if B.has("coast") and not is_coast(h): return false
	return true

func bld_max(k: String, b: Dictionary) -> int:
	var m: int = BLD[k].cost.size() - 1
	return mini(m, maxi(1, _i(b.get("hall", 1)))) if BLD[k].has("cap") else m

func unit_cost(k: String, fac: String, b: Dictionary, side := "A") -> int:
	var d := DB.unit(k)
	var c := float(d.get("cost", 100))
	if fac == "rom" and k in LEVY: c *= float(FAC.rom.levy)
	if fac == "mac" and k == "phalanx": c *= float(FAC.mac.pike)
	if d.cls == "siege" and _i(b.get("arsenal", 0)): c *= 0.7
	if has_skill(side, "t3"): c *= 0.85
	return Battle.jround(c)

func wage_of(k: String, fac: String, side: String) -> float:
	var c := float(ceili(float(DB.unit(k).get("cost", 100)) * 0.06))
	if fac == "car" and k in MERCS: c *= float(FAC.car.merc)
	if fac == "rom" and k in LEVY: c *= float(FAC.rom.levy_pay)
	if fac == "mac" and k == "phalanx": c *= float(FAC.mac.pike)
	if has_skill(side, "t4"): c *= 0.75
	return c

func upkeep_of(u: Unit) -> float:
	if u.hero or u.boss != "": return 0.0
	return wage_of(u.t, u.fac if u.fac != "" else fac_of(u.side), u.side)

func upkeep(side: String) -> float:
	var s := 0.0
	for u in battle.side_units(side): s += upkeep_of(u)
	for x in Sea.ships(self, side): s += upkeep_of(Unit.from_dict(x.unit))
	return s

func town_income(t: Dictionary) -> int:
	var b := bld(t)
	var fac := fac_of(t.side)
	if not FAC.has(fac): return 0
	var g := float([0, 15, 30, 50][clampi(_i(b.get("hall", 1)), 1, 3)]) + (25 if t.cap else 0) + 15 * _i(b.get("market", 0)) + 20 * _i(b.get("harbour", 0)) + 20 * _i(b.get("forum", 0))
	g *= float(FAC[fac].inc)
	if has_skill(t.side, "t1"): g *= 1.15
	if has_skill(t.side, "t5"): g += 10
	g = Battle.jround(g)
	# a restless or besieged town pays half
	if _i(t.unrest) > 0: g *= 0.5
	if not t.siege.is_empty(): g *= 0.5
	return Battle.jround(g)

func income(side: String) -> int:
	var g := 0
	for t in towns_of(side): g += town_income(t)
	return g

## the computer's treasury bonus: the difficulty, evened out between commanders whose armies cost more to field
func ai_inc_k() -> float:
	var d := battle.diff
	return (1.2 if d > 1 else d * 1.2) * float(PERS[state.foe].get("inc", 1.0))

func income_paid(side: String) -> int: return Battle.jround(income(side) * (ai_inc_k() if side == "B" else 1.0))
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
		for k in recruitable(fac, bld(t)):
			if unit_cost(k, fac, bld(t), side) <= gold(side): return true
	return false

func recruitable(fac: String, b: Dictionary) -> Array:
	var out := []
	for row in UNITS.get(fac, []):
		if req_met(row[1], b): out.append(row[0])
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
	return h.heal()

## the scutum: Roman levies take 15% less from missiles
func dmg_mult(_a: Unit, d: Unit, ranged: bool, mods: Array) -> float:
	if ranged and d.fac == "rom" and d.t in LEVY:
		mods.append(["Scutum", 0.85])
		return 0.85
	return 1.0

## gifts in one hand and a sword in the other: attacking a free town's militia ruins the goodwill bought there
func on_attack(a: Unit, d: Unit) -> void:
	if d.side != "N" or a.side == "N": return
	for t in state.towns:
		if t.side == "N" and HexMap.dist(cell(t), d) <= 1 and _i(t.fav.get(a.side, 0)) > 0:
			t.fav[a.side] = maxi(0, _i(t.fav[a.side]) - 60)
			battle.log_chron("%s saw %s attack its militia. Goodwill falls to %d." % [t.name, FAC[fac_of(a.side)].n, _i(t.fav[a.side])], "bad" if a.side == "A" else "")
			return

# ------------------------------------------------------------------ the end of the war

## a capital taken, three quarters of the towns held at the start of three turns running, or an army
## destroyed to the last company
func check() -> String:
	if cap_town("B").side == "A": state.why = "cap"; return "win"
	if cap_town("A").side == "B": state.why = "cap"; return "lose"
	# an army cut down only ends the war when there is no money or no town left to raise another
	if battle.side_units("B").is_empty() and Sea.ships(self, "B").is_empty() and not can_muster("B"): state.why = "army"; return "win"
	# a general carried off comes back, so that is not the end
	if battle.side_units("A").is_empty() and Sea.ships(self, "A").is_empty() and _i(state.heroDown) == 0 and not can_muster("A"): state.why = "army"; return "lose"
	if _i(state.hold.A) >= 3: state.why = "towns"; return "win"
	if _i(state.hold.B) >= 3: state.why = "towns"; return "lose"
	return ""

# ------------------------------------------------------------------ the turn

func _log(s: String) -> void:
	state.log.append("Turn %d: %s" % [battle.turn, s])
	if state.log.size() > 60: state.log = state.log.slice(state.log.size() - 60)

func on_turn(_t: int, side: String) -> void:
	if side == "N": return
	var b := battle
	# sieges run on the besieger's turn; a besieger who has left lifts the siege
	for t in state.towns:
		if t.siege.is_empty(): continue
		var u := b.unit_at(cell(t))
		if not u or u.side != t.siege.side:
			b.log_chron("The siege of %s was lifted." % t.name, "good" if t.side == "A" else "")
			t.siege = {}
			emit_town(t)
			continue
		if t.siege.side != side: continue
		var eng := 0
		for o in b.side_units(side):
			if o.cls == "siege" and HexMap.dist(o, cell(t)) <= 2: eng += 1
		# Diades' engineers: a Macedonian engine takes two turns off, anyone else's one
		t.siege.left = _i(t.siege.left) - 1 - ((2 if fac_of(side) == "mac" else 1) if eng else 0)
		if _i(t.siege.left) <= 0:
			var prev: String = t.side
			t.siege = {}
			_capture(u, t, prev, true)
		else:
			b.emit("cell_text", {"i": _i(t.i), "text": "Siege: %d more turn%s" % [_i(t.siege.left), "s" if _i(t.siege.left) > 1 else ""]})
			emit_town(t)
	# restless towns may throw out a garrison that is not there
	for t in state.towns:
		if t.side != side or _i(t.unrest) <= 0 or _i(t.capT) == b.turn: continue
		t.unrest = _i(t.unrest) - 1
		var c := cell(t)
		var here := b.unit_at(c)
		var near := false
		for n in b.map.neighbors(c):
			var o := b.unit_at(n)
			if o and o.side == side: near = true
		if not (here and here.side == side) and not near and not t.cap and b.rng.randf() < 0.12:
			_revolt(t, "%s revolts" % t.name, "%s threw out %s and declared itself free." % [t.name, FAC[fac_of(side)].n])
		emit_town(t)
	Sea.turn(self, side)
	# supply: armies far from their own towns go hungry
	var hungry := 0
	for u in b.side_units(side):
		if _nearest_own_town(u) <= SUPPLY_R or Sea.fed(self, u): continue
		var v := maxi(3, Battle.jround(u.maxhp * 0.06))
		u.hp = maxf(1, u.hp - v)
		u.mor -= 5
		b.emit("hurt", {"id": u.id, "dmg": v, "hp": u.hp, "why": "hunger"})
		hungry += 1
	if hungry and side == "A":
		b.log_chron("%d compan%s more than %d hexes from your towns. Hunger cost them strength and morale." % [hungry, "ies were" if hungry > 1 else "y was", SUPPLY_R], "bad")
	_turn_start(side)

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
	if side == "A":
		if _i(state.heroDown) > 0:
			state.heroDown = _i(state.heroDown) - 1
			if _i(state.heroDown) == 0:
				var h := b.free_near(cap_cell("A"))
				if h and cap_town("A").side == "A":
					_hero_at(h)
					b.emit("banner", {"text": b.hero_name + " returns", "kind": "gold"})
				else: state.heroDown = 1
		b.emit("cell_text", {"i": _i(state.capA), "text": "+%s  -%s dr." % [dr(inc), dr(up)], "kind": "gold"})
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
			if not u.routed or b.in_contact(u): continue
			u.routed = false
			u.mor = maxf(u.mor, 40)
			b.emit("rally", {"id": u.id})
	# Syracuse: the Six Hundred are hated, and an unguarded town can throw out its oligarchs
	if fac == "syr" and b.rng.randf() < 0.05:
		var ts: Array = towns_of(side).filter(func(t): return not t.cap and not b.unit_at(cell(t)))
		if ts.size():
			var t: Dictionary = ts[b.rng.randi_range(0, ts.size() - 1)]
			_revolt(t, "%s throws out its oligarchs" % t.name, "%s threw out the oligarchs of the Six Hundred." % t.name)
	# three quarters of the towns, counted after anything this turn start has changed
	var was := _i(state.hold[side])
	state.hold[side] = was + 1 if held(side) >= need() else 0
	var mine := side == "A"
	if _i(state.hold[side]) and not was:
		b.emit("banner", {"text": "Three quarters of the island is yours" if mine else "%s holds three quarters of the island" % FAC[state.foe].n, "kind": "gold" if mine else "red"})
		b.log_chron("You hold %d of %d towns. Keep them three turns to win the war." % [held("A"), state.towns.size()] if mine else "%s holds %d of %d towns. If it keeps them three turns, you lose." % [FAC[state.foe].n, held("B"), state.towns.size()], "good" if mine else "bad")
	elif not _i(state.hold[side]) and was:
		b.log_chron("You no longer hold three quarters of the towns." if mine else "%s no longer holds three quarters of the towns." % FAC[state.foe].n, "bad" if mine else "good")
	if side == "B": ai_turn()
	if side == "A": _maybe_event()

## the weather changes every third turn
func _weather_turn() -> void:
	var b := battle
	if b.turn % 3 != 1 or b.turn == 1: return
	var r := b.rng.randf()
	var k := "clear" if r < 0.55 else "mist" if r < 0.72 else "rain" if r < 0.92 else "storm"
	if k == b.weather: return
	b.weather = k
	var W := DB.weather(k)
	b.emit("banner", {"text": W.n, "sub": str(W.get("tip", "")).split(".")[0], "kind": "gold" if k == "clear" else ""})
	b.emit("weather", {"k": k})

# ------------------------------------------------------------------ towns changing hands

func emit_town(t: Dictionary) -> void:
	battle.emit("town", {"i": _i(t.i)})

## a company marches into a town that isn't its side's: an open town falls at once, a walled one is besieged
func on_move(u: Unit, h: Cell) -> void:
	if h.t != "town" or u.side == "N" or u.routed: return
	var t := town_at(h)
	if t.is_empty() or t.side == u.side: return
	var walls := _i(bld(t).get("walls", 0))
	if walls > 0:
		if not t.siege.is_empty() and t.siege.side == u.side: return
		t.siege = {"side": u.side, "left": walls + (1 if t.cap else 0)}
		var n := _i(t.siege.left)
		if u.side == "A" and not u.hero: u.order = "hold"
		battle.emit("banner", {"text": "Siege of %s" % t.name, "sub": "%d turn%s to go" % [n, "s" if n > 1 else ""], "kind": "gold" if u.side == "A" else "red"})
		battle.log_chron("%s laid siege to %s. The town falls in %d turn%s unless the besiegers are driven off." % [battle.chron_name(u), t.name, n, "s" if n > 1 else ""], "gold" if u.side == "A" else "bad")
		emit_town(t)
		return
	_capture(u, t, t.side, false)

func _capture(u: Unit, t: Dictionary, prev: String, stormed: bool) -> void:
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
	t.unrest = 2 if prev == "N" else 3
	t.capT = b.turn
	t.siege = {}
	t.fav = {"A": 0, "B": 0}
	b.emit("banner", {"text": "%s taken by %s" % [t.name, FAC[t.own].n], "kind": "gold" if u.side == "A" else "red"})
	_log("%s taken by %s" % [t.name, FAC[t.own].n])
	b.log_chron("%s fell to %s. For a few turns it pays half and may revolt." % [t.name, FAC[t.own].n], "good" if u.side == "A" else "bad")
	b.gain_xp(u, 25)
	emit_town(t)

func _revolt(t: Dictionary, head: String, line: String) -> void:
	var b := battle
	var was: String = t.side
	t.side = "N"; t.own = "neu"; t.unrest = 0; t.siege = {}
	cell(t).own = ""
	var c := cell(t)
	if not b.unit_at(c): b.mk_unit("militia", "N", c.q, c.r, {"fac": "neu", "guard": 1, "ai": "hold", "lvl": 2})
	b.emit("banner", {"text": head, "kind": "red" if was == "A" else "gold"})
	b.log_chron(line, "bad" if was == "A" else "good")
	_log(head)
	emit_town(t)

func join_town(t: Dictionary, side: String) -> void:
	var b := battle
	var c := cell(t)
	var o := b.unit_at(c)
	if o and o.side == "N":
		o.side = side; o.ai = "" if side == "A" else "hold"; o.guard = 0 if side == "A" else 1; o.acted = true; o.order = "hold"
		o.fac = fac_of(side)
		b.emit("turncoat", {"id": o.id})
	t.side = side; t.own = fac_of(side); t.fav = {"A": 0, "B": 0}; t.unrest = 0
	c.own = t.own
	b.emit("banner", {"text": "%s joins %s" % [t.name, FAC[t.own].n], "kind": "gold" if side == "A" else "red"})
	_log("%s joined %s by treaty" % [t.name, FAC[t.own].n])
	b.log_chron("%s swore an oath to %s and sent its militia." % [t.name, FAC[t.own].n], "good" if side == "A" else "bad")
	emit_town(t)

## your general carried from the field is back in three turns
func on_death(d: Unit) -> void:
	if d.hero and d.side == "A":
		state.heroDown = 3
		state.hero = {"lvl": d.lvl, "xp": d.xp, "hp": d.maxhp, "atk": d.atk, "def": d.def - (3 if battle.has_skill("v1") else 0)}
		battle.emit("banner", {"text": battle.hero_name + " is carried from the field", "sub": "He comes back in 3 turns", "kind": "red"})
		battle.log_chron("%s was carried off the field. He's back in 3 turns." % d.name, "bad")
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
	if lv >= bld_max(k, b): return "Needs a bigger town" if k == "hall" else "Raise the %s first" % bld_name("hall", fac)
	if gold("A") < bld_cost(k, lv + 1, fac): return "Not enough drachmae"
	return ""

func build_town(side: String, t: Dictionary, k: String) -> bool:
	var fac := fac_of(side)
	var b := bld(t)
	var lv := _i(b.get(k, 0))
	if lv >= BLD[k].cost.size() - 1 or lv >= bld_max(k, b) or not bld_allowed(k, fac, cell(t)): return false
	var c := bld_cost(k, lv + 1, fac)
	if gold(side) < c: return false
	state.gold[side] = gold(side) - c
	b[k] = lv + 1
	if side == "A": battle.log_chron("%s: %s raised to %s." % [t.name, bld_name(k, fac), BLD.hall.lv[lv] if k == "hall" else "level %d" % (lv + 1)], "gold")
	emit_town(t)
	return true

func can_recruit(t: Dictionary, k: String) -> String:
	if t.side != "A": return "Not your town"
	var b := bld(t)
	if not k in recruitable(fac_of("A"), b): return "Needs " + req_text(_reqs(fac_of("A"), k), fac_of("A"))
	if gold("A") < unit_cost(k, fac_of("A"), b): return "Not enough drachmae"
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
	var cost := unit_cost(k, fac, bb, side)
	if gold(side) < cost: return null
	var h := b.free_near(cell(t))
	if not h: return null
	state.gold[side] = gold(side) - cost
	var d := DB.unit(k)
	var lv := maxi(1, 1 + (1 if _i(bb.get("barracks", 0)) >= 3 else 0) + (1 if _i(bb.get("gymnasion", 0)) else 0) + (1 if d.cls == "siege" and _i(bb.get("arsenal", 0)) else 0) \
		+ ((mini(3, b.turn / 7) + (1 if b.diff > 1.1 else -1 if b.diff < 0.9 else 0)) if side == "B" else 0))
	var o := {"fac": fac, "lvl": lv}
	if side == "A": o.order = "skirmish" if d.cls in ["missile", "skirm"] else "follow"
	var u := b.mk_unit(k, side, h.q, h.r, o)
	u.acted = true
	if side == "A": b.log_chron("%s raised %s." % [t.name, u.name], "gold")
	return u

## gifts and promises: with the general within 3 hexes of a free town
func envoy_cost(t: Dictionary, side := "A") -> int: return 50 + 20 * _i(t.env.get(side, 0))

func envoy_towns(u: Unit) -> Array:
	if not u or not u.hero or u.side != "A": return []
	return state.towns.filter(func(t): return t.side == "N" and HexMap.dist(u, cell(t)) <= 3)

func send_envoys(u: Unit, t: Dictionary) -> bool:
	var b := battle
	var c := envoy_cost(t)
	if not b.can_order(u) or gold("A") < c or t.side != "N" or HexMap.dist(u, cell(t)) > 3: return false
	state.gold.A = gold("A") - c
	t.env.A = _i(t.env.get("A", 0)) + 1
	var gain := 34 + (8 if HexMap.dist(u, cell(t)) <= 1 else 0) + Battle.jround(maxf(0, u.lvl - 4) * 1.5)
	t.fav.A = _i(t.fav.get("A", 0)) + gain
	t.fav.B = maxi(0, _i(t.fav.get("B", 0)) - 12)
	b.emit("cell_text", {"i": _i(t.i), "text": "Goodwill +%d" % gain, "kind": "heal"})
	b.log_chron("%s sent envoys and silver to %s. Goodwill is %d of 100." % [u.name, t.name, mini(100, _i(t.fav.A))], "gold")
	if _i(t.fav.A) >= 100: join_town(t, "A")
	else: emit_town(t)
	b.finish_unit(u)
	return true

# ------------------------------------------------------------------ founding cities

func found_cost(side: String) -> int:
	return Battle.jround(FOUND_COST * float(FAC[fac_of(side)].found) * (0.7 if has_skill(side, "t2") else 1.0))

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
	var used := {}
	for t in state.towns: used[t.name] = true
	var nm := ""
	for n in NEWCITY[fac]:
		if not used.has(n): nm = n; break
	if nm == "":
		for p in PLACES:
			if not used.has(p[0]): nm = p[0]; break
	if nm == "": nm = "Nea Polis"
	h.t = "town"; h.name = nm; h.own = fac; h.style = "punic" if fac == "car" else "greek"
	var t := {"i": h.i, "name": nm, "side": side, "own": fac, "cap": false, "seat": false, "style": h.style, "unrest": 0, "capT": -1,
		"siege": {}, "fav": {"A": 0, "B": 0}, "env": {"A": 0, "B": 0}, "new": true}
	state.towns.append(t)
	_by_i[h.i] = t
	state.bld[str(h.i)] = {"hall": 2 if has_skill(side, "t2") else 1, "barracks": 0, "stables": 0, "workshop": 0, "walls": 1 if fac == "mac" else 0, "market": 0, "temple": 0}
	for n in b.map.neighbors(h):
		if n.t in ["plain", "meadow"] and b.rng.randf() < 0.6: n.t = "farm"
	sync_rows()
	if side == "A": state.founded = _i(state.founded) + 1
	else: state.founded_b = _i(state.get("founded_b", 0)) + 1
	b.emit("found", {"i": h.i})
	b.emit("banner", {"text": "%s is founded" % nm, "kind": "gold" if side == "A" else "red"})
	_log("%s founded %s" % [FAC[fac].n, nm])
	b.log_chron("%s founded %s." % [FAC[fac].n, nm], "gold" if side == "A" else "foe")
	return true

func order_found(u: Unit) -> bool:
	if not battle.can_order(u) or not u.hero: return false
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
	return true

# ------------------------------------------------------------------ the general's skills

func can_learn(k: String) -> bool:
	if battle.sp <= 0 or battle.has_skill(k): return false
	var S := DB.skill(k)
	for q in S.req:
		if not battle.has_skill(q): return false
	return true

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
	match k:
		"merc": return g >= 120
		"omen": return g >= 30
		"plague": return towns_of("A").any(func(t): return not t.cap)
		"deserters": return g >= 50
		"spy": return g >= 40
		"storm": return battle.weather != "storm"
		"veteran": return battle.side_units("A").any(func(u): return not u.hero and u.lvl >= 3)
	return true

## the event waiting for the player: {id, t, b, o}
func pending_event() -> Dictionary:
	var k: String = state.get("pending", "")
	if k == "": return {}
	var E: Dictionary = EVENTS[k]
	var body: String = E.b
	if k == "omen": body = body % ("The seer Aristander would have called it a sign." if state.pfac == "mac" else "Any seer would call it a sign.")
	return {"id": k, "t": E.t, "b": body, "o": E.o}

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
			var h := b.free_near(cap_cell("A"))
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
			var h := b.free_near(cap_cell("A"))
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

## the computer's turn at the treasury and the map: build, recruit, found, court, and give every company a goal
func ai_turn() -> void:
	var b := battle
	var fac: String = state.foe
	var P: Dictionary = PERS[fac]
	var rep := {"turn": b.turn, "built": 0, "raised": 0, "envoys": 0, "founded": 0, "orders": 0}
	var mine: Array = towns_of("B")
	for i in range(mine.size() - 1, 0, -1):
		var j := b.rng.randi_range(0, i)
		var tmp = mine[i]; mine[i] = mine[j]; mine[j] = tmp
	for t in mine:
		var bb := bld(t)
		for k in _wishlist(bb, P, fac):
			if not bld_allowed(k, fac, cell(t)): continue
			var lv := _i(bb.get(k, 0))
			if lv >= bld_max(k, bb) or lv >= BLD[k].cost.size() - 1: continue
			var c := bld_cost(k, lv + 1, fac)
			if gold("B") - c > _reserve(P) + 120 and b.rng.randf() < 0.55:
				state.gold.B = gold("B") - c
				bb[k] = lv + 1
				rep.built += 1
				emit_town(t)
			break
		var avail := recruitable(fac, bb)
		var cap := 7 + b.turn / 2 + mine.size() * 2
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
			var best := ""
			for k in avail:
				if unit_cost(k, fac, bb, "B") <= gold("B") - keep and (best == "" or score[k] > score[best]): best = k
			if best == "" or not recruit("B", t, best): break
			rep.raised += 1
	if b.turn >= 6 and b.turn % int(P.found_every) == 0 and gold("B") > found_cost("B") + 300:
		var spots := []
		var capA := cap_cell("A")
		for h in b.map.cells:
			if not can_found_at(h) or b.unit_at(h) or HexMap.dist(h, capA) <= 6: continue
			if mine.any(func(t): return HexMap.dist(cell(t), h) <= 6): spots.append(h)
		if spots.size() and found_city("B", spots[b.rng.randi_range(0, spots.size() - 1)]): rep.founded += 1
	_ai_goals(P)
	_ai_ships(P, rep)
	rep.orders = b.side_units("B").filter(func(u): return u.goal_q != -9999 or u.ai == "hold").size()
	# the enemy courts the free towns too; a merchant city does it most
	var neu: Array = towns_of("N")
	if neu.size() and b.rng.randf() < float(P.court):
		var capB := cap_cell("B")
		neu.sort_custom(func(x, y): return HexMap.dist(cell(x), capB) < HexMap.dist(cell(y), capB))
		var t: Dictionary = neu[0]
		var c := envoy_cost(t, "B")
		if gold("B") > c + upkeep("B") * 2 + 80:
			state.gold.B = gold("B") - c
			t.env.B = _i(t.env.get("B", 0)) + 1
			t.fav.B = _i(t.fav.get("B", 0)) + 30
			t.fav.A = maxi(0, _i(t.fav.get("A", 0)) - 10)
			rep.envoys += 1
			b.log_chron("Envoys from %s brought gifts to %s." % [FAC[fac].n, t.name], "foe")
			if _i(t.fav.B) >= 100: join_town(t, "B")
			else: emit_town(t)
	state.ai = rep

## every few turns the enemy picks two or three companies, marches them to a harbour and tries a town you
## left open. A trading city does it more often
func _ai_ships(P: Dictionary, rep: Dictionary) -> void:
	var b := battle
	rep.sailed = 0
	if state.has("nosea") or Sea.ships(self, "B").size(): return
	var rd: Dictionary = state.get("raid", {})
	if rd.has("ids"):
		var crew: Array = b.side_units("B").filter(func(u): return _i(u.id) in rd.ids.map(func(x): return _i(x)) and not u.routed)
		var ready: Array = crew.filter(func(u): return Sea.why_not(self, u) == "")
		if ready.size() < crew.size() and b.turn < _i(rd.by):
			for u in crew: _set_goal(u, b.map.cells[_i(rd.port)]); u.ai = ""
			return
		rep.sailed = Sea.raid(self, "B", ready, 3)
		state.raid = {"next": b.turn + (_i(P.get("sail", 6)) if rep.sailed else 3)}
		return
	if b.turn < _i(rd.get("next", 4)): return
	var field: Array = b.side_units("B").filter(func(u): return u.boss == "" and not u.routed and u.ai != "hold" and u.cls != "siege" and u.hp >= u.maxhp * 0.6)
	if field.size() < 3: return
	var best: Cell = null
	var bd := 1e9
	for t in towns_of("B"):
		var c := cell(t)
		if not is_coast(c) or not t.siege.is_empty(): continue
		var ds: Array = field.map(func(u): return HexMap.dist(u, c))
		ds.sort()
		if ds[0] + ds[1] < bd: bd = ds[0] + ds[1]; best = c
	if not best or bd > 14: return
	field.sort_custom(func(x, y): return HexMap.dist(x, best) < HexMap.dist(y, best))
	var ids: Array = field.slice(0, 3 if field.size() >= 8 else 2).map(func(u): return u.id)
	state.raid = {"ids": ids, "port": best.i, "by": b.turn + 4}
	for u in field:
		if u.id in ids: _set_goal(u, best)

func _set_goal(u: Unit, h: Cell) -> void:
	if h: u.goal_q = h.q; u.goal_r = h.r
	else: u.goal_q = -9999; u.goal_r = -9999

func _ai_goals(P: Dictionary) -> void:
	var b := battle
	var targets: Array = state.towns.filter(func(t): return t.side != "B")
	var capB := cap_cell("B")
	var units := b.side_units("B")
	for u in units:
		if u.boss != "": _set_goal(u, null); continue
		var best: Cell = null
		var bd := 1e9
		for t in targets:
			var c := cell(t)
			var d := HexMap.dist(u, c) + (-3 if t.cap else 0) + (-1 if t.side == "N" else 0)
			if d < bd: bd = d; best = c
		_set_goal(u, best)
	var rest: Array = units.filter(func(u): return u.boss == "")
	rest.sort_custom(func(x, y): return HexMap.dist(x, capB) < HexMap.dist(y, capB))
	var guards: Array = rest.slice(0, int(P.guards))
	for g in guards:
		# a guard far from home walks back to the capital
		var home := HexMap.dist(g, capB) <= 2
		_set_goal(g, null if home else capB)
		g.ai = "hold" if home else ""
	# a cautious commander keeps his field army near home until it is big enough, unless his own towns are threatened
	var field: Array = rest.filter(func(u): return not u in guards)
	var threat := false
	for t in towns_of("B"):
		for a in b.side_units("A"):
			if HexMap.dist(a, cell(t)) <= 3: threat = true
	# the general gathers an army at home before he marches. Until then he fights only whoever comes within his reach
	for u in units:
		if u.boss == "": continue
		if b.turn < MUSTER and field.size() < int(P.mass) + 2:
			var home := HexMap.dist(u, capB) <= 1
			_set_goal(u, null if home else capB)
			u.ai = "hold" if home else ""
		elif u.ai == "hold": u.ai = ""
	if int(P.mass) and field.size() < int(P.mass) and not threat and b.turn > 2:
		var neu: Array = towns_of("N")
		for u in field:
			var nt: Cell = null
			var nd := 1e9
			for t in neu:
				var d := HexMap.dist(u, cell(t))
				if d < nd: nd = d; nt = cell(t)
			_set_goal(u, nt)
			if not nt: u.ai = "hold"
	else:
		for u in field:
			if u.ai == "hold": u.ai = ""
	# a company sitting on a besieged town holds it until it falls
	var sieging: Array = state.get("sieging", [])
	var now := []
	for u in units:
		var h := b.hex_of(u)
		var t := town_at(h)
		if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "B":
			u.ai = "hold"; now.append(u.id)
		elif u.id in sieging or float(u.id) in sieging:
			u.ai = ""
	state.sieging = now
