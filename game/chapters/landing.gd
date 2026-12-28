class_name ChapterLanding
extends Scenario
## Chapter V. The Landing at Cape Hermaeum, spring 321 BC, dawn and sea mist: Naravas' riders come down off
## the hills at the beachhead. Ported from src/74-act2.js BATTLES.landing.

const ROWS := [
	"hhhMMhhffC.hhhffMMhh",
	"hhf.hhh.f..,.hh.fhhM",
	"hf..,..r..ff..,..fhh",
	"f..ww.r..fff....,..h",
	"..www.r.....,.ww...f",
	".,....r..,....www.,.",
	"ff..,..r....ff.....,",
	"f,....r..,..fff..ff.",
	"..,..r....,......,..",
	"sss.rr..C....,..ssss",
	"ssssrsssssssssssssss",
	"SSSSSSSSSSSSSSSSSSSS"]

var boss: Unit

func id() -> String: return "landing"
func objective() -> String: return "Break Naravas' army"
func enemy_name() -> String: return "Naravas' riders"

func _flag(k: String) -> bool: return camp != null and camp.flag(k)

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "hermaeum")
	at(8, 9).own = "mac"
	spawn_roster(spots([[8, 9], [7, 8], [9, 8], [6, 9], [10, 9], [8, 8], [5, 8], [11, 8], [7, 9], [9, 9], [12, 9]]), 9)
	boss = E("numidian", 10, 1, {"boss": "naravas"})
	for row in [["numidian", 3, 2], ["numidian", 16, 2], ["numidian", 5, 4], ["numidian", 14, 4], ["libyan", 8, 2], ["libyan", 12, 2],
			["slinger", 9, 1], ["slinger", 12, 1], ["libyan", 6, 1], ["celt", 14, 1]]:
		E(row[0], row[1], row[2], {"lvl": Lv(7)})
	state.boss = boss.id
	state.ships = ShipVolley.fresh()
	state.hills = 0

## off his own ships, at the end of the beach
func wing_flag() -> Array: return [17, 9]
func camp_at() -> Array: return [9, 0]
func plans() -> Array: return ["retreat", "envelop", "hammer"]
func commit_line(_b: Unit) -> Array: return [{"c": "naravas", "t": "They won't come off the sand to us. So we go down to them."}]

## the catapults on the ships
func bot_piece(_b: Bot, when: String) -> void: if when == "after": ShipVolley.bot_marks(battle)

func relink() -> void:
	ShipVolley.settle(battle)
	# (saved when all his riders were on the field from the start)
	if not state.has("hills"): state.hills = 1
	boss = battle.unit_by_id(int(state.boss))

func intro_lines() -> Array:
	var out := [
		{"c": "scout", "t": "All two hundred ships are on the sand. Nobody met us but goatherds. Now there's horsemen on the hills, a lot of them."},
		{"c": "ptolemy", "t": "Numidians. Their prince is Naravas, and Carthage hires his spears by the season. They say he plays with people first, to see if they're worth fighting. Beat him and he might work for us instead."},
		{"c": "naravas", "sub": "Prince of the Numidians", "t": "Macedonians! My grandfather's grandfather saw a Persian army march into the desert to find the oracle of Ammon. Nobody ever saw it again. Go home, and take your Dead King with you.",
			"dead": {"c": "naravas", "sub": "Prince of the Numidians", "t": "Macedonians! My grandfather's grandfather saw a Persian army march into the desert to find the oracle of Ammon. Nobody ever saw it again. Your king is dead. Go home."}},
		{"c": "alexander", "t": "Tell him I went to Ammon too, and came back. The god called me his son.",
			"dead": {"c": "ptolemy", "t": "Alexander went to Ammon and came back. I was with him. Two snakes showed us the way, and I'll swear to that anywhere you like."}},
		{"c": "menon", "t": "He's been to Ammon! He came back!", "dead": {}}]
	if _flag("agaHired"):
		out.append({"c": "agathocles", "t": "Look at all this, {H}. Farms and olive presses, and not one decent wall. Carthage has spent a hundred years fighting in Sicily and never thought anyone would come here."})
	out.append({"c": "menon", "t": "%s facing the hills%s. Nobody chases anybody. I want to see what he's looking at first." % ["Pikes" if Story.yours(self, ["pike"]) != "" else Story.yours_first(self, Story.FOOT) if Story.yours(self, Story.FOOT) != "" else "Everybody",
		", archers on the dunes" if Story.yours(self, ["missile"]) != "" else ", javelins on the dunes" if Story.yours(self, ["skirm"]) != "" else ""]})
	return Story.heard(out, Story.now(self))

func coming() -> Array:
	var out := super()
	if not state.get("lev"): out.append_array([["libyan", Lv(4)], ["libyan", Lv(4)]])
	if not state.get("hills"): out.append_array([["numidian", Lv(6)], ["numidian", Lv(6)]])
	return out

func on_turn(t: int, side: String) -> void:
	if side == "A": ShipVolley.fall(battle)
	if t == 2 and side == "A" and _flag("elyAlly") and not state.get("ely"):
		state.ely = 1
		say([{"c": "akestes", "t": "The Lady's javelins, Macedonian. We came on the last ship."}])
		reinforce([[3, 9, "elymian", "A", {"ally": true, "fac": "ely", "lvl": 5}], [16, 9, "elymian", "A", {"ally": true, "fac": "ely", "lvl": 5}]])
	if t == 5 and side == "B" and not state.get("hills"):
		state.hills = 1
		say([{"c": "scout", "t": "Riders on both ends of the ridge. Naravas kept some back."}])
		reinforce([[0, 3, "numidian", "B", {"lvl": Lv(6)}], [19, 3, "numidian", "B", {"lvl": Lv(6)}]])
	if t == 3 and side == "B" and not state.get("lev"):
		state.lev = 1
		# the first order Menon gives that the king didn't. The king only remarks on it if he's near enough to be heard
		var k := King.unit(battle)
		var h := battle.hero_of("A")
		var lines := [{"c": "scout", "t": "Libyan levies coming over the hills. Two companies. They don't look keen."},
			{"c": "menon", "t": "End files, turn out! Let them walk onto the points!"}]
		if k and h and HexMap.dist(k, h) <= 3: lines.append_array([
			{"c": "alexander", "t": "I didn't say that, {H}."}, {"c": "menon", "t": "There wasn't time, Basileus.", "dead": {}}, {"c": "alexander", "t": "No. There wasn't."}])
		say(lines)
		reinforce([[2, 0, "libyan", "B", {"lvl": Lv(4)}], [18, 0, "libyan", "B", {"lvl": Lv(4)}]])

func outro() -> Dictionary:
	return {"lines": Story.heard(Tale.found(self, "naravas") + Tale.after(self, "naravas") + [
		{"c": "naravas", "t": "Enough! Enough. What do you want in Africa, Macedonian?"},
		{"c": "alexander", "t": "Carthage. Not you. Ride with me and your people keep their horses and their hills, and whatever you can carry off the Punic farms.",
			"dead": {"c": "menon", "t": "Carthage. Not you. Ride with us and your people keep their horses and their hills, and whatever you can carry off the Punic farms."}},
		{"c": "naravas", "t": "Nobody has made a Numidian an honest offer in my lifetime. All right. We ride with you."},
		{"c": "ptolemy", "t": "One more thing, {H}. The fleet. Two hundred ships sitting here eating our grain, ready to take us home if this goes badly. The king wants your opinion. The men listen to you.",
			"dead": {"c": "ptolemy", "t": "One more thing, {H}. The fleet. Two hundred ships sitting here eating our grain, ready to take us home if this goes badly. The marshals have been voting on it since noon and it keeps coming out even. The men listen to you."}},
		{"c": "menon", "t": "Agathocles keeps saying we should burn them." if _flag("agaHired") else "Half the men are already asking when we sail home."}], Story.now(self)),
		"who": "menon", "prompt": "The ships are pulled up on the sand for a mile either way.",
		"options": [{"t": "Burn the transports", "s": "No way home but through Carthage. Every company gains a level. No fleet later."},
			{"t": "Keep the fleet", "s": "+3,000 drachmae from the cargoes. The fleet joins the assault on Carthage."}]}

## a company that gains a level outside battle (the ships burn and the men know there's no going back)
static func level_up(r: Dictionary) -> void:
	r.lvl = int(r.lvl) + 1; r.hp = int(r.hp) + 6; r.atk = int(r.atk) + 1; r.def = int(r.def) + 1

func choose(i: int) -> Dictionary:
	camp.data.flags.numidAlly = 1
	var lines: Array
	if i == 0:
		camp.data.flags.burned = 1
		for r in camp.data.roster: level_up(r)
		lines = [{"c": "alexander", "t": "Burn them. Carthage will see the smoke and know we're staying.",
				"dead": {"c": "menon", "t": "Burn them. Carthage will see the smoke and know we're staying."}},
			{"c": "ptolemy", "t": "The men went silent when the first ship caught. Then they started cheering."}]
	else:
		camp.data.flags.fleetKept = 1
		lines = [{"c": "alexander", "t": "Keep them. Send them along the coast to close the harbour at Carthage. We march by land.",
			"dead": {"c": "ptolemy", "t": "We keep them, then. They can go along the coast and close the harbour at Carthage. We march by land."}}]
	return {"lines": Story.heard(lines, Story.now(self)), "talents": 300 if i else 0, "unlock": [], "fleet": "sail" if i else "burn", "log": ("Kept the fleet" if i else "Burned the ships") + " and won over Naravas"}

func ships() -> Array: return [
	{"at": [-1.5, 13.3], "yaw": -86}, {"at": [1.2, 13.4], "yaw": -92}, {"kind": "cargo", "at": [6.6, 12.4], "yaw": -95}, {"at": [8.9, 13.5], "yaw": -88},
	{"at": [11.4, 13.4], "yaw": -91}, {"kind": "cargo", "at": [13.7, 12.5], "yaw": -86}, {"kind": "cargo", "at": [15.7, 12.4], "yaw": -93}, {"at": [18.2, 13.4], "yaw": -89},
	{"at": [20.9, 13.4], "yaw": -92}, {"at": [23.6, 13.2], "yaw": -86}, {"kind": "cargo", "at": [3.0, 20.0], "yaw": 168}, {"at": [10.0, 22.0], "yaw": 175}, {"at": [17.0, 21.0], "yaw": 160}]
