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
	"...r....,C......f..."]

const HOLD := 8
var boss: Unit

func id() -> String: return "eryxA"
func objective() -> String:
	var left := maxi(0, HOLD + 1 - battle.turn)
	return "Hold the sanctuary for %d more turn%s, or break Ailymas' army" % [left, "" if left == 1 else "s"]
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
	boss = E("numidian", 9, 11, {"boss": "ailymas"})
	for p in [[2, 9], [6, 11], [10, 10], [14, 11]]: E("numidian", p[0], p[1], {"lvl": Lv(2)})
	E("libyan", 7, 9, {"lvl": Lv(2)}); E("libyan", 11, 9, {"lvl": Lv(2)}); E("slinger", 9, 10, {"lvl": Lv(2)})
	state.boss = boss.id
	state.piece = SilentDrill.fresh()

func on_attack(a: Unit, _d: Unit) -> void: SilentDrill.struck(battle, a)
func pulls(u: Unit) -> Dictionary: return SilentDrill.pulls(battle, u)
func bot(me: Bot, last: bool) -> void: if not last: SilentDrill.bot(battle, me)

## he comes up the mountain behind the men you're holding
func wing_flag() -> Array: return [17, 7]
func camp_at() -> Array: return [9, 11]
func fate() -> String: return "away"
func plans() -> Array: return ["envelop", "retreat", "hammer"]
## the sanctuary stands right behind the line: look along it from the side instead
func view_turn() -> float: return 78.0
func commit_line(_b: Unit) -> Array: return [{"c": "ailymas", "t": "We have waited long enough for the priests to make up their minds. Up the mountain, all of you, with me!"}]

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	state.piece = SilentDrill.tidy(state.get("piece", {}))

func intro_lines() -> Array:
	return [
		{"c": "ailymas", "sub": "Master of the Numidian Horse", "t": "Elymians! The Dead King won't help you. Swear to Carthage before the sun goes down, or I burn every olive tree on this mountain and drive your herds to Utica."},
		{"c": "akestes", "t": "You came. Good. My temple guard holds the sanctuary door, but they're priests' men, not soldiers. If one Numidian gets inside, we've lost the mountain."},
		{"c": "akestes", "t": "He's a show-off, Ailymas. He sends a few men up close to throw and laugh at you, and you're supposed to watch them. Watch what he's watching."},
		{"c": "menon", "t": "%s up on the high ground. %s across the temple steps. Let them ride uphill. Horses hate it." % ["Javelins" if Story.yours(self, ["skirm"]) != "" else "Archers" if Story.yours(self, ["missile"]) != "" else "Somebody", Story.yours_first(self, Story.FOOT) if Story.yours(self, Story.FOOT) != "" else "The rest of you"]}]

func on_boss_phase(_b: Unit, ph: int) -> void:
	if ph == 1: say([{"c": "ailymas", "t": "Ha! You fight well, for men who walk."}])

## Ailymas sends his riders up in waves, round the flanks for the sanctuary door, while he waits below
const WAVES := {
	3: [[0, 11, "numidian"], [19, 11, "numidian"]],
	5: [[0, 6, "numidian"], [19, 6, "numidian"], [0, 11, "libyan"]],
	7: [[0, 8, "numidian"], [19, 8, "numidian"], [19, 11, "libyan"]]}
const WAVE_SAY := {
	3: [{"c": "scout", "t": "More riders coming up from the valley, both sides."}],
	5: [{"c": "akestes", "t": "They're going round you for the door! Watch the flanks!"}],
	7: [{"c": "scout", "t": "That's the last of them. He's throwing everything at the mountain."}]}

## the waves are Ailymas' army as much as the men in front
func coming() -> Array:
	var out := super()
	for t: int in WAVES: if not state.get("wave%d" % t): for w: Array in WAVES[t]: out.append([w[2], Lv(2)])
	return out

func on_turn(t: int, side: String) -> void:
	if side == "B": SilentDrill.note(battle)
	if side != "B" or not WAVES.has(t) or state.get("wave%d" % t): return
	state["wave%d" % t] = 1
	say(WAVE_SAY[t])
	var list := []
	for w in WAVES[t]: list.append([w[0], w[1], w[2], "B", {"lvl": Lv(2)}])
	for u in reinforce(list):
		u.goal_q = at(8, 1).q; u.goal_r = at(8, 1).r

func check() -> String:
	var t := battle.unit_at(at(8, 1))
	if t and t.side == "B": return "lose"
	return ""

## held to the end of the last turn. (The turn number doesn't go up for it: held for 8 turns is won in 8)
func turn_done() -> String: return "win" if battle.turn >= HOLD else ""

func outro() -> Dictionary:
	return {"lines": Story.heard(([{"c": "scout", "t": "Ailymas got away. He was the first one down the mountain."}] if state.get("general") == "away" else []) + Tale.after(self, "ailymas") + [
		{"c": "akestes", "t": "Eryx swears to Macedon. You can have our javelins, and our grain while the harvest lasts."},
		{"c": "alexander", "t": "Well done, {H}. We needed a friend on this mountain and now we have one. I'll make a general of you yet.",
			"dead": {"c": "ptolemy", "t": "Well done, {H}. We needed a friend on this mountain and now we have one. He'd have been pleased about it for a week."}}], Story.now(self)),
		"prompt": "", "options": []}

func choose(_i: int) -> Dictionary:
	camp.data.flags.elyAlly = 1
	camp.data.roster.append(Campaign.rec("elymian", 2, {"uid": "ely1", "name": "Javelins of Eryx"}))
	return {"lines": [], "talents": 200, "unlock": ["elymian", "companion"], "log": "Allied with Eryx"}
