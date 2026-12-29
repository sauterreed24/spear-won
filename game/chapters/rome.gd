class_name ChapterRome
extends Scenario
## Chapter XI. Rome, late winter, 319 BC, first light and smoke over the roofs: the flat ground outside the Colline Gate, where everybody
## who ever came for the city came, with the Tiber on the left and nobody over there in a hurry. Halt has the rules and RomeTalk the words.

const ROWS := [
	",.f.hh.,r.,.~~~,.WTTTT",
	"~~~~~~~~~=~~~,.,.WTATT",
	".,..,..,.r.,..,.,WTTTT",
	"..,hh..,.r...,.r.WTTTT",
	",.hh..,..rr.,rrrrGTTTT",
	".,.h.,...,.rr.,..WTTTT",
	"C.r.rr.rr.r.,..,.WTATT",
	".r.,..,..,.r..,..WTTTT",
	",..,.ww..,..r.,..WTTTT",
	".,...ww.,...,rrrrGTTTT",
	"..,f..,...,..,...WTTTT",
	",ff.,...f..,..r..WTTTT",
	".fff..,.ff..,.r.,WTTTT",
	"ffMf.,..f.,...r..WTTTT"]
const FORD := [9, 1]
const GATE := [16, 4]
const WALL := 17               ## the column it runs down
## [column, row] of each way out, and the ground in front of it. The last is the road round from the other side of the city
const DOORS := [[17, 4, 16, 4], [17, 9, 16, 9], [14, 13, 14, 12]]
const LINE := [["hastati", 9, 2], ["velites", 10, 2], ["triarii", 15, 4], ["principes", 15, 5], ["hastati", 13, 4], ["hastati", 12, 6], ["principes", 12, 7], ["equites", 13, 10], ["velites", 11, 7], ["hastati", 12, 8]]
const FABIUS := [2, 10]

var boss: Unit = null          ## there's nobody to kill
var bot_how := "good"          ## for tools/rome_probe.gd (Halt.bot)
var grim := false              ## they're here for their brothers

func id() -> String: return "rome"
func objective() -> String: return RomeTalk.objective(battle)
func enemy_name() -> String: return "Rome moves"
func intro_lines() -> Array: return RomeTalk.intro(Story.now(self))
func _flag(k: String) -> bool: return camp != null and camp.flag(k)
func level() -> int: return Lv(15)

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "rome")
	for c in battle.map.cells: if c.col >= WALL: c.own = "rom"
	at(0, 6).own = "mac"
	at(FORD[0], FORD[1]).name = "The ford"
	at(GATE[0], GATE[1]).name = "The Colline Gate"
	at(17, 9).name = "Viminal Gate"
	spawn_roster(spots([[2, 6], [4, 6], [4, 5], [4, 7], [4, 4], [4, 8], [3, 6], [3, 5], [3, 8], [4, 3], [4, 9]]), 10)
	grim = _flag("forksKilled") and not _flag("lost_forks")
	# the ones who were let go at Caudium, or who have had Decius home to supper, find something else to do today
	var fewer := int(grim or _flag("forksFreed") and not _flag("lost_forks")) + int(_flag("deciusHome"))
	for row: Array in LINE.slice(0, LINE.size() - fewer): E(row[0], row[1], row[2], {"lvl": level()})
	if _flag("fabiusJoined"): F("equites", FABIUS[0], FABIUS[1], {"lvl": 12, "name": "Fabius' Horse"})
	Halt.join(battle, at(FORD[0], FORD[1]), at(GATE[0], GATE[1]))
	var h := Halt.of(battle)
	# Papirius pays what he owes, or isn't there to tell anybody what to do
	if _flag("papiriusOwes"): h.from = 5
	elif _flag("papiriusHeld"): h.from = 4
	if _flag("fabiusJoined"): h.gate.n = 1

func build(c: Campaign, diff: float, seed_value: int = 0) -> Battle:
	var b := super(c, diff, seed_value)
	Halt.of(b).had = b.side_units("B").size()
	Halt.stand_fast(b)
	b.foe.on = false      # there's nobody to give commands, or to save up for them
	return b

func relink() -> void:
	grim = _flag("forksKilled") and not _flag("lost_forks")
	Halt.tidy(battle)

func plans() -> Array: return ["none"]
func of_carthage() -> bool: return false
func heard_of_us() -> bool: return false
func pursued() -> bool: return false
func unbroken() -> bool: return true

## how far it is to the wall
func to_wall(c: Cell) -> int: return HexMap.dist(c, at(WALL, c.row))

# ------------------------------------------------------------------ the field

## nobody of ours goes in under the wall, and the men in the gates have it full
func bars(u: Unit) -> Dictionary:
	if u.side != "A": return {}
	if _in.is_empty(): for c in battle.map.cells: if c.col >= WALL: _in[c.i] = true
	return _in
var _in := {}
func keeps_post(u: Unit) -> bool: return u.side == "A" and u.wing == "" and Halt.on(battle) and battle.hex_of(u) in [Halt.cell(battle, "ford"), Halt.cell(battle, "gate")]
func pulls(u: Unit) -> Dictionary:
	if not Halt.on(battle): return {}
	var out := {}
	for k: String in Halt.PLACES:
		var c := Halt.cell(battle, k)
		var on := battle.unit_at(c)
		if u.side == "B" and (on == null or on == u): out[c.i] = 9.0 + 5.0 * Halt.held(battle, k)
		elif u.wing != "" and k == "gate" and (on == null or on == u): out[c.i] = 20.0
	return out

func on_broke(d: Unit, _src: Unit) -> void: Halt.fell(battle, d)
func his_done() -> void: Halt.count(battle)
func check() -> String: return "win" if Halt.called(battle) else ""

func on_turn(t: int, side: String) -> void:
	if side == "B":
		Halt.levy(battle)
		Halt.stand_fast(battle)
		return
	if t < Halt.FROM: return
	if t > Halt.FROM: Army.hit(battle, "A", Halt.TOLL, "weary")
	say([RomeTalk.not_yet(t - Halt.FROM)])

func cell_note(c: Cell) -> String:
	if not Halt.on(battle): return ""
	for k: String in Halt.PLACES:
		if c == Halt.cell(battle, k): return RomeTalk.place(k, Halt.held(battle, k), Halt.stands(battle, k)) + (" Fabius knows which half of the gate drags, so this one started at 1." if k == "gate" and battle.turn < 3 and _flag("fabiusJoined") else "")
	for d: Array in DOORS:
		if c == at(d[0], d[1]) or c == at(d[2], d[3]): return "More of them come out here. Nobody can while a company of yours stands in front of it."
	return ""

func bot_piece(me: Bot, when: String) -> void:
	if when == "orders" and bot_how != "blind": Halt.bot_orders(battle, me)
	if when == "after": Halt.bot(battle, me, bot_how)

# ------------------------------------------------------------------ that evening

func outro() -> Dictionary:
	var l := RomeTalk.night(Story.now(self), Halt.of(battle))
	return {"lines": l, "tent": RomeTalk.outside(l), "who": "menon", "head": "Who gave the order?", "prompt": RomeTalk.prompt(Story.now(self)),
		"options": RomeTalk.options(Story.now(self)).map(func(o: Array) -> Dictionary: return {"t": o[0], "s": o[1]})}

const DID := ["haltBoys", "haltHim", "haltKing"]
func choose(i: int) -> Dictionary:
	var f: Dictionary = camp.data.flags
	if Retreat.sounded(battle): return {"lines": [], "talents": 0, "unlock": [], "log": "", "final": true}
	f[DID[i]] = 1
	f.romeFord = Halt.held(battle, "ford")
	f.romeGate = Halt.held(battle, "gate")
	if Halt.of(battle).left: f.leftHim = 1
	return {"lines": RomeTalk.after(i, Story.now(self)), "talents": 0, "unlock": [], "log": RomeTalk.log(Halt.points(battle)), "final": true}
