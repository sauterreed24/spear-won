class_name ChapterEryxA
extends Scenario
## Chapter II, first road. The Mountain of Eryx, defended: hold the sanctuary against Ailymas' Numidians.
## Ported from src/60-modes.js BATTLES.eryxA.

const ROWS := [
	"MMMMhhhMMMMhhhMMMMMM",
	"MMhhfhhTATThhfhhMMMM",
	"Mhhf.hhh.r.hhf..hhMM",
	"hhf..,..rr.,..ff.hhM",
	"hf..,...r..,..fff.hh",
	"f..ff..r...,ww....hh",
	"..fff.r..,.ww..f..,h",
	".,...r..ff.....ff...",
	"..,.r..fff..,......f",
	".,..r.......,..ff...",
	",...r..,...ww...,..f",
	"...r....,.......f..."]

const HOLD := 8
var boss: Unit

func id() -> String: return "eryxA"
func objective() -> String:
	var left := maxi(0, HOLD + 1 - battle.turn)
	return "Hold the sanctuary for %d more turn%s, or defeat Ailymas" % [left, "" if left == 1 else "s"]
func enemy_name() -> String: return "Ailymas' riders"
func lose_text() -> String: return "The Numidians hold the sanctuary."

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "eryx")
	for p in [[7, 1], [9, 1], [10, 1], [8, 1]]: at(p[0], p[1]).own = "ely"
	at(8, 1).big = "eryx"; at(8, 1).big_s = 0.4
	spawn_roster(spots([[9, 3], [8, 3], [10, 3], [7, 4], [11, 4], [9, 4], [8, 5]]), 6)
	F("militia", 8, 1, {"fac": "ely", "lvl": 3, "name": "Temple Guard", "order": "hold"})
	F("elymian", 6, 3, {"fac": "ely", "lvl": 2, "name": "Elymian Javelins"})
	F("elymian", 12, 3, {"fac": "ely", "lvl": 2, "name": "Elymian Javelins"})
	boss = E("numidian", 4, 10, {"boss": "ailymas"})
	for p in [[2, 9], [6, 11], [10, 10], [14, 11]]: E("numidian", p[0], p[1], {"lvl": Lv(2)})
	E("libyan", 7, 9, {"lvl": Lv(2)}); E("libyan", 11, 9, {"lvl": Lv(2)}); E("slinger", 9, 10, {"lvl": Lv(2)})
	state.boss = boss.id

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))

func intro_lines() -> Array:
	return [
		{"c": "ailymas", "sub": "Master of the Numidian Horse", "t": "Elymians! Swear to Carthage before the sun goes down, or I burn every olive tree on this mountain and drive your herds to Utica."},
		{"c": "akestes", "t": "You came. Good. My temple guard holds the sanctuary door, but they're priests' men, not soldiers. If one Numidian gets inside, we've lost the mountain. Keep them off the slopes."},
		{"c": "menon", "t": "Javelins up on the high ground. Hypaspists across the temple steps. Let them ride uphill. Horses hate it."}]

func on_boss_phase(_b: Unit, ph: int) -> void:
	if ph == 1: say([{"c": "ailymas", "t": "Ha! You fight well, for men who walk. Riders, wheel round!"}])
	if ph == 2: say([{"c": "ailymas", "t": "To me! Every rider to me! We go through them!"}])

func reserves(_b: Unit) -> void:
	reinforce([[0, 11, "numidian", "B", {"lvl": Lv(2)}], [19, 11, "numidian", "B", {"lvl": Lv(2)}]])

func check() -> String:
	if not boss.alive(): return "win"
	if battle.turn > HOLD and battle.turn_side == "A": return "win"
	var t := battle.unit_at(at(8, 1))
	if t and t.side == "B": return "lose"
	return ""

func outro() -> Dictionary:
	return {"lines": [
		{"c": "akestes", "t": "Eryx swears to Macedon. You can have our javelins, and our grain while the harvest lasts."},
		{"c": "alexander", "t": "Well done, {H}. We needed a friend on this mountain and now we have one. I'll make a general of you yet."}],
		"prompt": "", "options": []}

func choose(_i: int) -> Dictionary:
	camp.data.flags.elyAlly = 1
	camp.data.roster.append(Campaign.rec("elymian", 2, {"uid": "ely1", "name": "Javelins of Eryx"}))
	return {"lines": [], "talents": 200, "unlock": ["elymian", "companion"], "log": "Allied with Eryx"}
