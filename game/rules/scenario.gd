class_name Scenario
extends RefCounted
## One story battle: its map, armies, script and win condition. Chapters extend this.

var battle: Battle
var camp: Campaign
var state: Dictionary = {}

func id() -> String: return ""
func objective() -> String: return ""
func enemy_name() -> String: return "The enemy moves"
func lose_text() -> String: return "The army is broken."
func intro_lines() -> Array: return []
func setup() -> void: pass
## a side's turn has begun. Battle awaits it, so a side with much to think about can take a breath (Battle._breath)
func on_turn(_t: int, _side: String) -> void: pass
func on_move(_u: Unit, _h: Cell) -> void: pass
func on_death(_d: Unit) -> void: pass
func on_gate(_g: Cell) -> void: pass
func on_boss_phase(_b: Unit, _ph: int) -> void: pass
func reserves(_b: Unit) -> void: pass
func after_action() -> void: pass
## won or lost for this chapter's own reasons ("win", "lose"), or "" to leave it to the armies (Army.verdict). The
## general's death is never one of them
func check() -> String: return ""
## "win" when it's won because this turn is over, asked once both sides have had it, so the turn it ended in is the turn the player
## saw last
func turn_done() -> String: return ""
## after a win: {lines, prompt, options: [{t, s}]}
func outro() -> Dictionary: return {"lines": [], "prompt": "", "options": []}
## the player's choice: {lines, talents, unlock, log}
func choose(_i: int) -> Dictionary: return {"lines": [], "talents": 0, "unlock": [], "log": ""}
## after loading a saved battle, find units the script holds by id
func relink() -> void: pass
## hooks for modes that change the ground rules (War): extra defence on a hex, what a hex heals,
## a damage multiplier, a word before a blow, and what an enemy general says to a challenger
func def_bonus(_h: Cell, _u: Unit) -> float: return 0.0
## can this company get its breath here (Breath)
func rests(_u: Unit) -> bool: return true
func cell_heal(_u: Unit, h: Cell) -> int: return h.heal()
func dmg_mult(_a: Unit, _d: Unit, _ranged: bool, _mods: Array) -> float: return 1.0
## the same for the first blow of a fight alone, knowing where it comes from (Tablet). Not asked about the blow back
func blow_mult(_a: Unit, _d: Unit, _ranged: bool, _flank: int, _mods: Array) -> float: return 1.0
## and how hard they strike back at it: [how many times as hard, why], or []
func answer(_a: Unit, _d: Unit, _ranged: bool, _flank: int) -> Array: return []
## what breaking this company with this blow would cost his army besides the company
func break_price(_a: Unit, _d: Unit, _ranged: bool, _flank: int) -> int: return 0
## a company has run or been destroyed
func on_broke(_d: Unit, _src: Unit) -> void: pass
func on_attack(_a: Unit, _d: Unit) -> void: pass
func meet_line(_boss: String) -> String: return ""
## what is said when the general leaves his place and comes on (the banner says the rest)
func commit_line(_boss: Unit) -> Array: return []

## build a battle for this chapter
func build(c: Campaign, diff: float, seed_value: int = 0) -> Battle:
	camp = c
	battle = Battle.new()
	battle.scenario = self
	battle.diff = diff
	battle.chapter = int(c.data.ch) if c else 0
	battle.hero_name = c.data.name if c else "Menon"
	battle.sup = c.data.sup if c else {}
	battle.rng.seed = seed_value if seed_value else randi()
	var meta: Dictionary = Campaign.CHAPTERS[battle.chapter] if c else {}
	battle.weather = meta.get("wx", "clear")
	setup()
	King.join(battle, c)
	Roads.apply(self)
	Captains.join(self)
	battle.spear = KingSpear.fresh()
	battle.spear.on = spear_thrown()
	Army.join(battle, our_camp(), their_camp())
	Rivals.join(battle)
	Pursuit.arrive(self)
	Retreat.arrive(self)
	if squared_up(): square_up()
	var n := 0
	for u in battle.units: if u.side == "B" and not u.boss: n += 1
	state.foes0 = n
	Plan.join(battle)
	Retreat.presses(battle)
	Rivals.throws(battle)
	return battle

## do the two armies start out looking at each other? Not where one is all round the other
func squared_up() -> bool: return true

## every company that wasn't told which way to look turns to where the other army is
func square_up() -> void:
	var mid := {}
	for s: String in ["A", "B"]:
		var at := Vector2.ZERO
		for u in battle.side_units(s): at += HexMap.axial_to_world(u.q, u.r)
		mid[s] = at / maxi(1, battle.side_units(s).size())
	var way: Vector2 = mid.B - mid.A
	if way.length() < HexMap.HW * 3.0: return
	for u in battle.units:
		if u.facing != (2 if u.side == "A" else 5): continue
		u.facing = HexMap.dir_along(way if u.side == "A" else -way)

## degrees to turn the opening view away from straight behind our line (a temple in the way, say)
func view_turn() -> float: return 0.0
## the ships that brought the army: {kind: "war" or "cargo", at: [column, row], yaw: degrees (0 = bow east,
## -90 = bow south), rig: mast up}; columns and rows may lie past the edge of the map
func ships() -> Array: return []
## has the enemy general a reason of this chapter's own to leave his place behind the line?
func comes_down() -> bool: return false

## does the general stand his ground on his own hex until he comes on, instead of falling back out of reach?
func boss_holds() -> bool: return false

# the enemy general's plans and commands: see Plan and Foe

## the plans he might settle on here, the likeliest first. [] for any that the ground allows
func plans() -> Array: return []
## places this chapter has in mind for one of them, as [column, row]: at: killing grounds, run: where the bait goes
## back to, lair: where the men who strike wait, form: where the wings gather, deep: where the heavy end goes. over: the
## men who strike do it across a wall
func plan_ground(_kind: String) -> Dictionary: return {}
## does this one wait until there's a way in through his walls?
func plan_waits(_kind: String) -> bool: return false
## a number that changes whenever something only this mode knows about could change what the enemy means to do. The story
## says all of that in `state`, which Battle.world_hash looks at whole. War's is too big for that
func fingerprint() -> int: return 0
## a company that has no part in any plan
func plan_never(_u: Unit) -> bool: return false
## one of the general's commands brings men up: "libyans", "arm", "doors" or "send"
func called_up(_k: String) -> void: pass

# the one thing each story battle is remembered for (Feint, SilentDrill, Wagons, Lanes...). What it has to remember is in
# state.piece

## where this company of his is sent whatever his plan says, in the shape of Plan's orders, or {}
func told(_u: Unit) -> Dictionary: return {}
## can this company of his do nothing this turn
func stuck(_u: Unit) -> bool: return false
## a blow is about to land. True when it went some other way and there's nothing left of it to settle
func meets(_a: Unit, _d: Unit) -> bool: return false
## will a blow he means to strike come to nothing? He doesn't know it. The danger display does
func harmless(_a: Unit, _d: Unit, _from: Cell) -> bool: return false
## strength this company of ours would lose for standing on a hex when his turn begins: {cell index: n}. With nobody named,
## the hexes alone
func perils(_u: Unit) -> Dictionary: return {}
## strength each of ours will lose as his turn begins, as they stand: {unit id: n}
func opens_with() -> Dictionary: return {}
## what hexes are worth to a company that thinks for itself, on either side: {cell index: score}
func pulls(u: Unit) -> Dictionary:
	if u.side != "A": return {}
	var out := perils(u)
	for i: int in out: out[i] = -out[i]
	return out
## a hex no company of ours can march onto just now, or -1
func shut() -> int: return -1
## the bot's part in it, before its other orders and again after them
func bot(_me: Bot, _last: bool) -> void: pass

# a battle where the enemy goes where he was led to (Ring)

## our last order has been given and nobody has moved yet
func turn_ending() -> void: pass
## his companies in the order they are to move, or [] for the usual one
func his_order(_list: Array[Unit]) -> Array[Unit]: return []
## his companies have all moved
func his_done() -> void: pass
## hexes this company can't go into at all: {cell index: true}
func bars(_u: Unit) -> Dictionary: return {}
## hexes a company of ours that nobody has given an order keeps out of: {cell index: true}
func keeps_off(_u: Unit) -> Dictionary: return {}
## does this company of ours stay where it was put until it's told otherwise
func keeps_post(_u: Unit) -> bool: return false
## and does it do nothing there, not even strike
func keeps_still(_u: Unit) -> bool: return false
## does a blow this company strikes from there come out of nowhere
func surprises(_u: Unit, _from: Cell) -> bool: return false
## is the King's Spear thrown here
func spear_thrown() -> bool: return true
## his army is beaten and doesn't run. True when that has been seen to
func gives_up() -> bool: return false

# camps and the end of an army: see Army and Pursuit

## [column, row] of the enemy's camp, or [] when he has none
func camp_at() -> Array: return []
func their_camp() -> Cell:
	var c := camp_at()
	return at(c[0], c[1]) if c.size() else null
## our own tents, where the map has them
func our_camp() -> Cell:
	var his := their_camp()
	for c in battle.map.cells: if c.t == "camp" and c != his: return c
	return null
## [column, row] where Ptolemy's flag stands when he has the wing, or [] for the end of our line
func wing_flag() -> Array: return []
## enemy companies that are certain to come and aren't here yet: [[kind, level], ...]
func coming() -> Array: return state.get("late", []).map(func(l: Array) -> Array: return [l[0], int(l[1])])
## what becomes of the enemy general if his army breaks and he's alive: "taken", "away" (he escapes) or "fell"
func fate() -> String: return "taken"
## is there a turn to use the victory?
func pursued() -> bool: return true
## was this army raised by Carthage? The men who get away from one of those fight in the next
func of_carthage() -> bool: return true
## is there no breaking his army, whatever becomes of it (Halt)
func unbroken() -> bool: return false
## has it heard that you let beaten men go
func heard_of_us() -> bool: return true
## an army has broken, before anyone runs
func on_break(_side: String) -> void: pass

# set pieces: one to a battle, each in a file of its own

## somebody of ours this company of his can't leave alone
func draws(_u: Unit) -> Unit: return null
## the bot's part in this battle's set piece. when: "before" the first turn, "orders" as its turn opens, "after" it has moved
func bot_piece(_b: Bot, _when: String) -> void: pass
## can our foot open lanes here (Lanes)
func lanes() -> bool: return false
## and who else can besides foot
func opens(_u: Unit) -> bool: return false
## does this one of his go straight through them, as a chariot does
func runs_on(_a: Unit) -> bool: return false
## what any blow at all takes from this one, or 0 when he's like everybody else
func wound(_u: Unit) -> float: return 0.0
## would our own men sooner not hurt him? Nobody of ours strikes him unless you say so
func spares(_u: Unit) -> bool: return false
## does his death do his army good
func dies_well(_u: Unit) -> bool: return false
## a turn he takes for himself, when it isn't like anybody's: whom he means to strike and from where, {h, t}, or {} (own_blow), and the doing of it
func goes_alone(_u: Unit) -> bool: return false
func own_blow(_u: Unit) -> Dictionary: return {}
func own_turn(_u: Unit) -> void: pass
## what a marshal's company does here before it thinks of anything else, in the shape of RivalMind's plans, or {}
func wing_goes(_u: Unit) -> Dictionary: return {}
## has it given all the orders it means to by then
func bot_has_it() -> bool: return false

# quarters: places in a city that feed its defence until a company of ours marches in. state.quarters holds
# [{k, i: cell index, own: "B" or "A"}]; the names and what each does are the chapter's business

## add a quarter to the map (in setup)
func quarter(k: String, c: int, r: int, title: String) -> void:
	if not state.has("quarters"): state.quarters = []
	var h := at(c, r)
	h.name = title
	state.quarters.append({"k": k, "i": h.i, "n": title, "own": "B"})

## does the enemy still hold this quarter?
func holds(k: String) -> bool:
	for q in state.get("quarters", []): if q.k == k: return q.own == "B"
	return false

func quarters_held() -> Array:
	return state.get("quarters", []).filter(func(q: Dictionary) -> bool: return q.own == "B")

## what the hex card says about a place that matters in this chapter
func cell_note(_c: Cell) -> String: return ""

## call from on_move: a company of ours that ends its march in a quarter takes it for good
func take_quarter(u: Unit, h: Cell) -> String:
	if u.side != "A" or u.routed or not Rivals.obeys(battle, u): return ""
	for q in state.get("quarters", []):
		if int(q.i) != h.i or q.own != "B": continue
		q.own = "A"
		Army.hit(battle, "B", Army.QUARTER, "quarter", u.id)
		battle.emit("quarter", {"i": h.i})
		battle.log_chron("%s took the %s." % [battle.chron_name(u), str(q.n).to_lower() if not " of " in q.n else str(q.n)], "gold")
		return q.k
	return ""

# helpers ------------------------------------------------------------------

func at(c: int, r: int) -> Cell: return battle.map.at(c, r)

func E(t: String, c: int, r: int, o: Dictionary = {}) -> Unit:
	var h := at(c, r)
	return battle.mk_unit(t, "B", h.q, h.r, o)

func F(t: String, c: int, r: int, o: Dictionary = {}) -> Unit:
	var h := at(c, r)
	var oo := {"ally": true}
	oo.merge(o, true)
	return battle.mk_unit(t, "A", h.q, h.r, oo)

## enemy level for this chapter: lower after defeats, higher on Companion
func Lv(n: int) -> int:
	var ch := int(camp.data.ch) if camp else battle.chapter
	var f := camp.fails_here() if camp else 0
	return maxi(1, n - mini(3, f) + (1 if camp and camp.flag("bostarExecuted") and ch >= 3 else 0) + (-1 if battle.diff < 0.9 else 1 if ch >= 1 else 0))

func say(lines: Array) -> void:
	battle.emit("say", {"lines": Story.heard(lines, Story.now(self))})

func reinforce(list: Array) -> Array[Unit]:
	var made: Array[Unit] = []
	for row in list:
		var h := battle.free_near(at(row[0], row[1]))
		if not h: continue
		made.append(battle.mk_unit(row[2], row[3] if row.size() > 3 else "B", h.q, h.r, row[4] if row.size() > 4 else {}))
	for u in made: Rivals.stiffen(battle, u)
	if made.size(): battle.emit("focus", {"id": made[0].id})
	return made

func spawn_roster(spots: Array, n: int) -> Unit:
	var H: Dictionary = camp.data.hero
	battle.skills = H.skills; battle.sp = int(H.sp)
	var hs: Cell = spots[0]
	var hero := battle.mk_unit("hero", "A", hs.q, hs.r, {"hero": true, "name": camp.data.name, "rec": H})
	var dep := []
	camp.muster()
	for r in camp.data.roster:
		if r.get("dep", true): dep.append(r)
	dep = dep.slice(0, n + (1 if battle.has_skill("t5") else 0) - Rivals.takes(camp))
	for i in dep.size():
		var s: Cell = spots[i + 1] if i + 1 < spots.size() else battle.free_near(hs)
		if s and not battle.unit_at(s):
			Asks.muster_mood(camp, battle.mk_unit(dep[i].t, "A", s.q, s.r, {"rec": dep[i], "name": dep[i].get("name", DB.unit(dep[i].t).n)}))
	return hero

func spots(list: Array) -> Array:
	var out := []
	for p in list: out.append(at(p[0], p[1]))
	return out
