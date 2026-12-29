class_name ChapterHalycus
extends Scenario
## Chapter III. The River Halycus, autumn 322 BC, dusk and river mist: Gisgo's chariots across the old border.
## Ported from src/60-modes.js BATTLES.halycus.

const ROWS := [
	".....,...C.,......,.",
	"..r.......,....r....",
	"...r..,.......r...,.",
	",...r.......,.r.....",
	".....r.......r....,.",
	"~~~~~~=~~~~~~~=~~~~~",
	"~~~~~~=~~~~~~~=~~~~~",
	"ff.,hh.r..hh.r.,ffhh",
	"fff.hhh.r.hh.rr.fffh",
	"hff..,..r....,r..ffh",
	"hhf..ff..r..ff.r.fhh",
	"hhhff..,.rC..,..ffhh"]

var boss: Unit

func id() -> String: return "halycus"
func objective() -> String: return "Break Gisgo's army"
func enemy_name() -> String: return "Gisgo's chariots"

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "halycus")
	at(10, 11).own = "mac"
	spawn_roster(spots([[10, 10], [9, 9], [11, 9], [8, 10], [12, 10], [7, 9], [13, 9], [9, 11]]), 7)
	F("agathocles", 4, 9, {"hero": false, "name": "Agathocles", "fac": "syr", "lvl": 4})
	F("campanian", 5, 10, {"fac": "cam", "lvl": 3, "name": "Campanian Swords"})
	boss = E("chariot", 10, 1, {"boss": "gisgo"})
	for row in [["chariot", 5, 2], ["chariot", 14, 2], ["chariot", 8, 3], ["libyan", 6, 4], ["libyan", 10, 4], ["libyan", 13, 4], ["slinger", 9, 2], ["slinger", 12, 2], ["punicCav", 17, 3]]:
		E(row[0], row[1], row[2], {"lvl": Lv(3)})
	state.boss = boss.id
	state.piece = Lanes.fresh()

func lanes() -> bool: return true
func meets(a: Unit, d: Unit) -> bool: return Lanes.run_through(battle, a, d)
func harmless(a: Unit, d: Unit, from: Cell) -> bool: return Lanes.through(battle, a, d, from)
func stuck(u: Unit) -> bool: return Lanes.stuck(battle, u)
func dmg_mult(a: Unit, d: Unit, ranged: bool, mods: Array) -> float: return Lanes.dmg_mult(battle, a, d, ranged, mods)
func bot(me: Bot, last: bool) -> void: if last: Lanes.bot(battle, me)

func camp_at() -> Array: return [9, 0]
func plans() -> Array: return ["envelop", "refuse", "retreat"]
func plan_ground(kind: String) -> Dictionary: return {"envelop": {"form": [[6, 4], [14, 4]]}, "refuse": {"deep": [[6, 4], [14, 4]]}}.get(kind, {})
func commit_line(_b: Unit) -> Array: return [{"c": "gisgo", "t": "Wheels forward! Through the river, and I'll be in front of you!"}]

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	state.piece = Lanes.tidy(state.get("piece", {}))

func intro_lines() -> Array:
	return Story.heard([
		{"c": "agathocles", "sub": "Exile of Syracuse", "t": "Agathocles, son of Carcinus the potter. Syracuse threw me out and Carthage killed my friends, so here I am with three hundred Campanian swords. I'll fight today for nothing. We'll talk money after."},
		{"c": "ptolemy", "t": "A potter's son who wants a crown. Watch him, {H}. Watch his hands."},
		{"c": "agathocles", "t": "I heard that, Ptolemy. I'm standing right here. Watch Gisgo instead. I've seen him fight. He makes up his mind early and then he can't leave it alone. He'll be driving over every minute to see that nobody's touched it."},
		{"c": "gisgo", "sub": "Master of Chariots", "t": "The Halycus has been our border since Timoleon's peace. You'll have to get past my chariots first, Macedonian. They tell me your king died in Babylon and got up again. I haven't told the horses.",
			"dead": {"c": "gisgo", "sub": "Master of Chariots", "t": "The Halycus has been our border since Timoleon's peace. You'll have to get past my chariots first, Macedonian. They tell me your king is dead. They told me that last year as well."}},
		{"c": "alexander", "t": "Tell him Darius had chariots."},
		{"c": "menon", "t": "He says Darius had chariots!", "dead": {"c": "menon", "t": "Darius had chariots too!"}},
		{"c": "menon", "t": ("Pikes" if Story.yours(self, ["pike"]) != "" else Story.yours_first(self, Story.FOOT) if Story.yours(self, Story.FOOT) != "" else "Everybody") + " at the fords. If the chariots want us, they can come through the water."}], Story.now(self))

func coming() -> Array:
	var out := super()
	# nobody comes when there's nobody left to call them
	if not state.get("rf") and boss and boss.alive(): out.append_array([["libyan", Lv(3)], ["libyan", Lv(3)]])
	return out

func on_turn(t: int, side: String) -> void:
	if side == "A": Lanes.close(battle)
	if t == 2 and side == "A" and camp and camp.flag("elyAlly") and not state.get("ely"):
		state.ely = 1
		say([{"c": "akestes", "t": "Eryx keeps its word! Javelins, out of the trees!"}])
		reinforce([[18, 9, "elymian", "A", {"ally": true, "fac": "ely", "lvl": 3}]])
	if t == 2 and side == "A" and camp and camp.flag("looted") and not state.get("reb"):
		state.reb = 1
		say([{"c": "scout", "t": "Elymians in the woods to the east. Not ours. They want the Lady's gold back."}])
		reinforce([[19, 9, "elymian", "B", {"fac": "reb", "lvl": 3}], [19, 11, "elymian", "B", {"fac": "reb", "lvl": 3}]])

func called_up(k: String) -> void:
	if k != "libyans" or state.get("rf"): return
	state.rf = 1
	reinforce([[3, 0, "libyan", "B", {"lvl": Lv(3)}], [16, 0, "libyan", "B", {"lvl": Lv(3)}]])

func outro() -> Dictionary:
	return {"lines": Tale.after(self, "gisgo") + [
		{"c": "agathocles", "t": ("Gisgo's tied to his own wheel and the rest is firewood. So, my price. " if state.get("general") == "taken" else "Gisgo's dead and his chariots are firewood. So, my price. ") + "Wages for three hundred swords and a fair share of Lilybaeum. My head you get for free."},
		{"c": "syr", "sub": "Envoy of the Six Hundred of Syracuse", "t": "Don't trust him. He's turned on everyone who ever paid him. Hand him over to the Six Hundred and Syracuse will send you hoplites and ships for Lilybaeum."}],
		"prompt": "Agathocles waits. He's smiling.",
		"options": [{"t": "Hire Agathocles", "s": "Costs 1,500 drachmae. He knows Lilybaeum's harbour."},
			{"t": "Hand him to Syracuse", "s": "Syracusan hoplites and a fleet join you."}]}

func choose(i: int) -> Dictionary:
	var lines: Array
	if i == 0:
		camp.data.flags.agaHired = 1
		camp.data.talents = maxi(0, int(camp.data.talents) - 150)
		lines = [{"c": "agathocles", "t": "Good. You won't regret it. Well, not often."}]
	else:
		camp.data.flags.agaBetrayed = 1
		lines = [{"c": "syr", "t": "The Six Hundred thank you. Our hoplites march at dawn."},
			{"c": "scout", "t": "Sir! Agathocles is over the stockade and gone. He killed the guards."},
			{"c": "ptolemy", "t": "So now he's loose, and he remembers everything. I'll double the guard on the baggage."}]
		camp.data.roster.append(Campaign.rec("hoplite", 3, {"uid": "syr1", "name": "Hoplites of Syracuse"}))
	return {"lines": lines, "talents": 300, "unlock": ["lithobolos"], "log": "Handed Agathocles to Syracuse. He escaped" if i else "Hired Agathocles"}
