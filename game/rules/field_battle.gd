class_name FieldBattle
extends Scenario
## A single battle outside the story and the war: any open field from the story, fought from either end by
## any two of the four powers. Both sides buy an army with the same purse. The enemy buys first and your
## scouts count what he bought.
## state.cfg: {field, end: 0 the story's own side or 1 the other, pfac, foe, purse, tod, wx, diff, seed, army: [[kind, veteran]]}

const FIELDS := {
	"beach": {"n": "The beach at Lilybaeum", "ch": 0, "ends": ["The sea", "The fort"], "d": "Sand and scrub, with a small fort above it on the rise."},
	"eryxA": {"n": "The slope of Eryx", "ch": 1, "ends": ["The height", "The plain"], "d": "One side starts on the hill below the temple. The other has to climb."},
	"halycus": {"n": "The fords of the Halycus", "ch": 2, "ends": ["South bank", "North bank"], "d": "A river with two fords. Whoever crosses first gets wet and gets shot at."},
	"landing": {"n": "Cape Hermaeum", "ch": 4, "ends": ["The shore", "The hills"], "d": "Woods and marsh pools between the sand and the hills."},
	"tunis": {"n": "The plain of Tunis", "ch": 5, "ends": ["South-west", "North"], "d": "Open wheat country beside the lagoon. Good ground for horses and elephants."}}
## the camp at each end: [the story's own side, the other]. On the mountain the first is the sanctuary itself
const CAMPS := {"beach": [[13, 9], [5, 2]], "eryxA": [[8, 1], [9, 11]], "halycus": [[10, 11], [9, 0]], "landing": [[8, 9], [9, 0]], "tunis": [[2, 11], [8, 0]]}
const PURSES := [[700, "Small"], [1000, "Middling"], [1350, "Large"]]
const HOURS := [["dawn", "Dawn"], ["day", "Midday"], ["dusk", "Dusk"], ["night", "Night"]]
const SKIES := [["clear", "Clear"], ["mist", "Mist"], ["rain", "Rain"], ["storm", "Storm"]]
const LVL := 3
const VET := 2                ## levels a veteran company has on a plain one
const VET_COST := 1.4
const MAX := 12
const FOE_MAX := 15
const SECOND := 0.34         ## the share of his army the enemy keeps in hand

## ends of a field that are hard to win from: the enemy there has a smaller purse
const EASE := {"beach1": 0.93, "halycus1": 0.9, "tunis0": 0.95, "tunis1": 0.95}

const MEET := {
	"hamilcar": "I have governed this coast for eleven years. You've been here an afternoon.",
	"postumius": "Rome doesn't bargain with armies on its road. Draw your swords.",
	"sosistratus": "Syracuse beat the Athenians and it has held off Carthage. Come on, then.",
	"ptolemy": "I was hoping you'd send someone to talk. No? A pity. I'd put wine out."}
const READY := {
	"": "Same as always, then. They stand there and we go and move them.",
	"hamilcar": "The Council wants this done cheaply. I told them it would be done.",
	"postumius": "Triarii to the rear. If I have to use them, something has gone wrong.",
	"sosistratus": "Shields together and nobody runs ahead. We're not Spartans. We'd like to go home."}

var boss: Unit

func id() -> String: return "field"
func cfg() -> Dictionary: return state.cfg
func objective() -> String: return "Break %s's army" % DB.boss(boss_of(cfg().foe)).n
func enemy_name() -> String: return War.FAC[cfg().foe].n + " moves"
func lose_text() -> String: return "The army is broken."
func relink() -> void: boss = battle.unit_by_id(int(state.boss))
func coming() -> Array: return state.get("second", []).map(func(l: Array) -> Array: return [l[0], int(l[1])])
func pursued() -> bool: return false

func our_camp() -> Cell: return _camp_of(int(cfg().end))
func their_camp() -> Cell: return _camp_of(1 - int(cfg().end))
func _camp_of(at_end: int) -> Cell:
	var c: Array = CAMPS[cfg().field][at_end]
	return at(c[0], c[1])

static func boss_of(fac: String) -> String: return War.FAC[fac].get("boss", "ptolemy") if fac != "mac" else "ptolemy"

## what a power can put on a field, cheapest first
static func kinds(fac: String) -> Array:
	var out: Array = War.UNITS[fac].map(func(r: Array) -> String: return r[0])
	out.sort_custom(func(a: String, b: String) -> bool: return int(DB.unit(a).cost) < int(DB.unit(b).cost))
	return out

static func cost(t: String, vet := false) -> int:
	return roundi(int(DB.unit(t).cost) * (VET_COST if vet else 1.0) / 5.0) * 5

static func total(army: Array) -> int:
	var n := 0
	for a: Array in army: n += cost(a[0], a[1])
	return n

## an army for a power: a line of foot first, then what this general fancies. The same seed buys the same army
static func buy(fac: String, purse: int, seed_v: int, most := MAX) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = hash("%s/%d/%d" % [fac, purse, seed_v])
	var w := {}
	for t: String in kinds(fac):
		var cls: String = DB.unit(t).cls
		w[t] = {"heavy": 3.0, "pike": 3.0, "spear": 3.0, "skirm": 2.0, "missile": 2.0, "cav": 2.0, "lcav": 1.5, "chariot": 1.2, "ele": 1.0, "siege": 0.3}.get(cls, 1.0) * g.randf_range(0.4, 1.6)
	var army := []
	var left := purse
	while army.size() < most:
		var can := []
		var sum := 0.0
		var foot := army.filter(func(a: Array) -> bool: return DB.unit(a[0]).cls in ["heavy", "pike", "spear"]).size()
		for t: String in w:
			var d := DB.unit(t)
			if cost(t) > left: continue
			if foot * 2 < army.size() + 1 and not d.cls in ["heavy", "pike", "spear"]: continue
			if d.cls in ["siege", "ele"] and army.filter(func(a: Array) -> bool: return a[0] == t).size() >= 2: continue
			can.append(t); sum += w[t]
		if can.is_empty(): break
		var x := g.randf() * sum
		var pick: String = can[0]
		for t: String in can:
			x -= w[t]
			if x <= 0.0: pick = t; break
		army.append([pick, false])
		left -= cost(pick)
	# what's left over buys experience
	for a: Array in army:
		var more := cost(a[0], true) - cost(a[0])
		if more <= left: a[1] = true; left -= more
	army.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return army

## the enemy's purse for each drachma of yours, on Recruit, Veteran and Companion: more, since he spends it blind and you
## know what he bought. The bot wins about nine in ten, two in three and two in five of them (tools/field_probe.gd)
const MORE := [1.1, 1.18, 1.21]
static func foe_purse(c: Dictionary) -> int: return roundi(int(c.purse) * MORE[2 if float(c.diff) > 1.1 else 0 if float(c.diff) < 0.9 else 1] * float(EASE.get("%s%d" % [c.field, int(c.end)], 1.0)) / 10.0) * 10

## will he stand on his ground and let you come? On a height, by a fort or behind a river he mostly does
static func waits(c: Dictionary) -> bool:
	var good := {"eryxA0": 0.8, "beach1": 0.7, "halycus0": 0.6, "halycus1": 0.6}
	var g := RandomNumberGenerator.new()
	g.seed = hash("%s wait %d" % [c.foe, int(c.seed)])
	return g.randf() < float(good.get("%s%d" % [c.field, 1 - int(c.end)], 0.25))
static func foe_army(c: Dictionary) -> Array: return buy(c.foe, foe_purse(c), int(c.seed), FOE_MAX)

## "Libyan Spearmen ×3 (1 veteran), War Elephants"
static func count_up(army: Array) -> String:
	var n := {}
	var v := {}
	for a: Array in army:
		n[a[0]] = int(n.get(a[0], 0)) + 1
		if a[1]: v[a[0]] = int(v.get(a[0], 0)) + 1
	var out := []
	for t: String in n: out.append("%s%s%s" % [DB.unit(t).n, " ×%d" % n[t] if n[t] > 1 else "", (" (veteran)" if n[t] == 1 else " (%d veteran)" % v[t]) if v.has(t) else ""])
	return ", ".join(out)

## a setup read back from a save: whole numbers come back as fractions
static func tidy(c: Dictionary) -> Dictionary:
	var o := c.duplicate(true)
	for k in ["end", "purse", "seed"]: o[k] = int(o[k])
	return o

static func create(c: Dictionary, hero_name := "Menon") -> Battle:
	var s := FieldBattle.new()
	var b := Battle.new()
	s.battle = b
	b.scenario = s
	b.mode = "field"
	b.diff = float(c.diff)
	b.rng.seed = int(c.seed)
	b.weather = c.wx
	b.chapter = int(FIELDS[c.field].ch)
	var lead: String = War.LEAD[c.pfac]
	b.hero_name = DB.boss(lead).n if lead != "" else hero_name
	b.sup = {"kit": 1, "wine": 1, "pitch": 0}
	b.sp = 0
	s.state = {"cfg": c, "tod": c.tod, "lead": lead}
	# the story's battle on this ground gives the map and where the two armies stand
	var story := Chapters.make(c.field)
	var camp0 := Campaign.create()
	camp0.data.erase("rivals")      # nobody has the wing in a single battle
	camp0.data.ch = b.chapter
	var sb := story.build(camp0, 1.0, 1)
	b.map = sb.map
	var ends := [[], []]
	var lords: Array = [null, null]
	for u in sb.units:
		var i := 0 if u.side == "A" else 1
		if u.king: continue
		# where they were first put: the story's general may have hidden a company or two since
		var h := sb.map.hex_at(u.home.x, u.home.y)
		if u.hero or u.boss != "": lords[i] = h
		else: ends[i].append(h)
	var mine: int = int(c.end)
	for cell in b.map.cells:
		if cell.own == "mac": cell.own = c.pfac if mine == 0 else c.foe
		elif cell.own == "car": cell.own = c.foe if mine == 0 else c.pfac
	for side in 2:
		var at_end := mine if side == 0 else 1 - mine
		var o := {"facing": 2 if at_end == 0 else 5}
		var h: Cell = lords[at_end]
		if side == 0:
			o.merge({"hero": true, "name": b.hero_name, "rec": {"lvl": 5, "xp": 0, "hp": 132, "atk": 32, "def": 22}, "fac": c.pfac})
			if lead != "": o.m = DB.boss(lead).m
			var u := b.mk_unit("hero", "A", h.q, h.r, o)
			if lead != "": u.title = DB.boss(lead).title
		else:
			var k := boss_of(c.foe)
			o.merge({"boss": k, "fac": c.foe})
			s.boss = b.mk_unit(DB.boss(k).base, "B", h.q, h.r, o)
			s.state.boss = s.boss.id
		s._line(c.army if side == 0 else foe_army(c), "A" if side == 0 else "B", c.pfac if side == 0 else c.foe, ends[at_end], h, lords[1 - at_end], int(o.facing))
	# his second line stays out of sight until the first is in trouble, or the third turn
	var foes := b.units.filter(func(u: Unit) -> bool: return u.side == "B" and u.boss == "")
	s.state.foes_all = foes.size()
	foes.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(b.hex_of(x), lords[mine]) > HexMap.dist(b.hex_of(y), lords[mine]))
	s.state.second = []
	for i in roundi(foes.size() * SECOND):
		var u: Unit = foes[i]
		s.state.second.append([u.t, u.lvl, u.q, u.r, u.facing])
		b.remove_unit(u)
		b.units.erase(u)
	if waits(c): for u in b.units: if u.side == "B" and u.boss == "": u.guard = 4
	s.state.foes0 = s.state.foes_all
	b.spear = KingSpear.fresh()
	Army.join(b, s.our_camp(), s.their_camp())
	Plan.join(b)
	b.take_events()
	return b

## draw an army up: foot in front, horse on the wings, missiles behind
func _line(army: Array, side: String, fac: String, ground: Array, lord: Cell, far: Cell, face: int) -> void:
	var b := battle
	var cells: Array[Cell] = []
	for h: Cell in ground: if not b.unit_at(h) and h.cost() < 99: cells.append(h)
	# not enough places in the story's line: widen it, nearest the general first
	var more := b.map.cells.filter(func(h: Cell) -> bool: return not h.edge and h.cost() < 4 and not b.unit_at(h) and not h in cells and h.t != "ford")
	more.sort_custom(func(x: Cell, y: Cell) -> bool: return _far(x, lord, far) < _far(y, lord, far))
	while cells.size() < army.size() and more.size(): cells.append(more.pop_front())
	cells.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(x, far) < HexMap.dist(y, far))
	var rank := {"heavy": 0, "pike": 0, "spear": 0, "ele": 0, "chariot": 1, "cav": 1, "lcav": 1, "skirm": 2, "missile": 3, "siege": 3}
	var list := army.duplicate()
	list.sort_custom(func(x: Array, y: Array) -> bool: return rank[DB.unit(x[0]).cls] < rank[DB.unit(y[0]).cls])
	cells = cells.slice(0, list.size())
	for a: Array in list:
		if cells.is_empty(): break
		var h := cells[0]
		if rank[DB.unit(a[0]).cls] == 1:
			for x in cells: if absi(x.col - lord.col) > absi(h.col - lord.col): h = x
		cells.erase(h)
		b.mk_unit(a[0], side, h.q, h.r, {"lvl": LVL + (VET if a[1] else 0), "fac": fac, "facing": face})

func _far(h: Cell, lord: Cell, far: Cell) -> float:
	return HexMap.dist(h, lord) + maxi(0, HexMap.dist(h, far) - HexMap.dist(lord, far)) * 1.5 + maxi(0, HexMap.dist(lord, far) - 4 - HexMap.dist(h, far)) * 3.0

func on_turn(t: int, side: String) -> void:
	var gone := battle.slain * 4 >= int(state.foes_all)
	if side == "A" and not state.second.is_empty() and (t >= 3 or gone):
		var made := []
		for x: Array in state.second:
			var h := battle.free_near(battle.map.hex_at(int(x[2]), int(x[3])))
			if h: made.append(battle.mk_unit(x[0], "B", h.q, h.r, {"lvl": int(x[1]), "fac": cfg().foe, "facing": int(x[4])}))
		state.second = []
		if made.size():
			battle.emit("focus", {"id": made[0].id})
			battle.emit("banner", {"text": "Their second line", "sub": "%d more companies come up" % made.size(), "kind": "red"})
			battle.log_chron("%s sent in his second line." % boss.name, "bad")
	if side == "B" and (t >= 6 or gone) and not state.get("loose"):
		state.loose = 1
		var held := false
		for u in battle.side_units("B"): if u.guard: u.guard = 0; held = true
		if held: battle.emit("banner", {"text": "They're done waiting", "sub": "The whole line comes on", "kind": "red"})

func intro_lines() -> Array:
	var lead: String = state.lead
	var k := boss_of(cfg().foe)
	return [{"c": k, "sub": DB.boss(k).title, "t": MEET[k]}, {"c": lead if lead != "" else "menon", "t": READY[lead]}]

func commit_line(b: Unit) -> Array: return [{"c": b.boss, "t": "Enough waiting. With me."}]
