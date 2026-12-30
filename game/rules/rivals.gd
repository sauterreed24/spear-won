class_name Rivals
extends RefCounted
## The Funeral Games. Four marshals want what Menon wants: to be the man the king names. From Eryx on one of them has
## the wing: two companies of his own at one end of our line, who go by his habits and not by your orders (RivalMind). After a
## win the day belongs to the company that broke most of the enemy, his or yours, and you shout his name to the army or your own.
##
## A debt is half a knucklebone with a man's name on it. bone 1: he owes you. -1: you owe him. 0: you're square.
##
## What a battle does to the four of them is kept in scenario.state.rival until it is won (settle), so a battle lost and
## fought again never happened: {who, ids: [his two companies], flag: the hex he comes on at or -1, came, start, woke,
## bones: {id: bone}, done: [men who are finished with favours], borrowed: the turn, saved, stolen, left, broken: how many of
## his have run, his_x and my_x: leaves counted outside the companies, spear: has the leaf for it gone, called: whose
## favour you called, calls, favour: {id, ok} he called of yours, opened: {t: the turn, ids: whom yours have struck in it},
## idle: {id: turns running a company of his could have struck somebody and didn't}, lent, tied: company ids, promise: must you shout Ptolemy,
## wears: who had the wreath when it began, settled: [men who were paid today], kept: whose secret you kept, log: [{w: "his" / "mine", id, of, n, boss: was it the general}], closed, judged}
##
## Campaign.data: rivals {id: {wreaths: [{ch, why}], bone, since, told, secret, done}}, menon_wreaths, wears, favour {ch, id,
## ans}, wing: who you chose for Carthage, heir_said. secret: "" / "due" / "kept" / "king". word {ch, id, promise}: the last time you
## shouted your own name over a debt or a promise, and the battle (its chapter) your army goes into with that behind it. Each
## marshal keeps his own list of those as well, broke: [chapters]

const IDS := ["perdiccas", "craterus", "seleucus", "ptolemy"]
const NAMES := {"perdiccas": "Perdiccas", "craterus": "Craterus", "seleucus": "Seleucus", "ptolemy": "Ptolemy", "menon": "Menon"}
const WING := {"eryx": "ptolemy", "halycus": "craterus", "lily": "perdiccas", "landing": "ptolemy", "tunis": "seleucus", "forks": "craterus", "luceria": "seleucus", "vesuvius": "perdiccas", "rome": "perdiccas"}
const MEN := {
	"perdiccas": [["companion", "Perdiccas' Companions"], ["hypaspist", "Perdiccas' Hypaspists"]],
	"craterus": [["phalanx", "Craterus' Veterans"], ["phalanx", "Craterus' Second File"]],
	"seleucus": [["elephantM", "Seleucus' Elephants"], ["hypaspist", "Seleucus' Hypaspists"]],
	"ptolemy": [["prodromoi", "Ptolemy's Scouts"], ["agrianian", "Ptolemy's Agrianians"]]}
## what all four of them do, for the card
const TOGETHER := "Strike an enemy and he hits that one 50% harder this turn"
const HABIT := {
	"perdiccas": "Goes for the nearest enemy, or one he can break now. Hits 25% harder when nobody has struck them this turn. Under half strength he takes more care",
	"craterus": "Walks up behind your line. From turn 3, or once he's struck, he goes for anybody you've struck this turn or who is under half, and hits those under half 50% harder",
	"seleucus": "His elephants go forward only with a company of yours within 2 hexes, or once they've stood idle for 2 turns",
	"ptolemy": "Comes on turn 3, where the flag is. Strikes sides and rears 30% harder, then steps back 2 hexes"}

## how much fuller the enemy's companies are when a marshal's two are with us, on top of King.STIFF: [chapter][difficulty],
## for Story, Veteran and Companion
const STIFF := [[1.0, 1.0, 1.0], [1.1, 1.1, 1.1], [1.1, 1.1, 1.1], [1.1, 1.1, 1.1], [1.3, 1.3, 1.3], [1.25, 1.25, 1.25], [1.25, 1.25, 1.25], [1.0, 1.0, 1.0], [1.35, 1.35, 1.35], [1.35, 1.35, 1.35], [1.35, 1.35, 1.35]]
## and how much more of a beating those companies stand before they run. In Africa their numbers alone made a battle no longer
const HEART := [[1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [1.25, 1.25, 1.25], [1.45, 1.45, 1.45], [1.1, 1.1, 1.1], [1.2, 1.2, 1.2], [1.8, 1.8, 1.8], [1.8, 1.8, 1.8], [1.6, 1.6, 1.6]]
## and how many companies more he has brought. A battle is as long as the enemy has companies to lose, and one more that a good
## blow can break beats making all of them too big to dent
const BROUGHT := [[0, 0, 0], [1, 1, 1], [1, 1, 1], [1, 1, 1], [2, 2, 2], [3, 3, 3], [2, 2, 2], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]
const LEAN := 0.55               ## how much of all that is left when the marshal's friends have taken a place of yours (takes): his two are one more then, and not two
const HILL := {"eryxB": 1.3}      ## the men on the walls of Eryx town, who had it easier than the ones who come up at the temple
const LVL := [1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12]      ## the least his men have been through by each chapter
const PICKED := [4, 4, 4]             ## and how many levels above the rest of the army they are, by difficulty. A marshal brings his best
const FULLER := 1.4                   ## and fuller
const COMES := 3               ## the turn Ptolemy is there
const FRESH := 1.25             ## Perdiccas, on a company nobody has struck this turn
const FINISH := 1.5             ## Craterus, on one under half
const ROUND := 1.3             ## Ptolemy, from the side or behind. (His two are light, and come late)
const OPENED := 1.5            ## any of them, on an enemy one of yours has struck this turn
const DEBTS := 2               ## debts from the marshals you can hold at once
const ALONE := 3               ## how near one of yours has to be for him not to have been left to it
const COST := 15               ## what your army starts down when you refuse a favour, break one to Seleucus, or shout your own name over a debt or a promise
const KEEP := 2                ## how near Seleucus' elephants the company he named has to stay
const HURT := 2.0 / 3.0        ## strength under which a company of his is in trouble
const WAVERS := 30.0          ## morale under which a company is wavering, as Battle.calc has it
const TIED := 5                ## until this turn
const WORN := 0.6             ## a company with less than this may be relieved by Seleucus' men
const WHY_LONG := ["craterus", "ptolemy"]      ## who takes the long road
const SHORT := {"halycus": 1, "lily": 0, "landing": 0, "tunis": 1, "byrsa": 1, "forks": 1, "luceria": 1, "vesuvius": 1, "rome": 1}      ## which of a chapter's roads is the short one

# the two dials, if one way of shouting wins too often (docs/r22-the-funeral-games.md, section 4)
const CALLS := 2               ## how many times a favour you call works in its battle. Shouting your own name every time won 6 more of the next battles in 100 than giving it away, and this is what a gift buys
const NOT_BEFORE := 0          ## the first turn one can be called

# ------------------------------------------------------------------ between battles

static func fresh() -> Dictionary:
	var out := {}
	for id: String in IDS: out[id] = {"wreaths": [], "bone": 0, "since": 0, "told": -1, "secret": "", "done": false, "broke": []}
	# from the river. He hasn't said what for
	out.seleucus.bone = -1
	out.seleucus.since = -1
	return out

## what the games add to a campaign, for a new one and for one saved before them
static func join_campaign(data: Dictionary, old := false) -> void:
	if not data.get("rivals") is Dictionary:
		data.rivals = fresh()
		data.menon_wreaths = []
		data.wears = ""
		if old and int(data.get("ch", 0)) > 0:
			for ch in int(data.ch): data.menon_wreaths.append({"ch": ch, "why": _why("menon", ch, 0)})
			data.wears = "menon"
			if int(data.ch) > 5: data.rivals.seleucus.bone = 0
	for x: Array in [["menon_wreaths", []], ["wears", ""], ["favour", {}], ["heir_said", ""], ["wing", ""], ["word", {}]]:
		if not data.has(x[0]) or data[x[0]] == null: data[x[0]] = x[1]
	# a save's numbers come back as fractions
	for id: String in IDS:
		var r: Dictionary = data.rivals.get(id, {})
		data.rivals[id] = {"wreaths": _wreaths(r.get("wreaths", [])), "bone": clampi(int(r.get("bone", 0)), -1, 1), "since": int(r.get("since", 0)),
			"told": int(r.get("told", -1)), "secret": str(r.get("secret", "")), "done": bool(r.get("done", false)),
			"broke": r.get("broke", []).map(func(c: Variant) -> int: return int(c))}
	data.menon_wreaths = _wreaths(data.menon_wreaths)
	if data.favour.size(): data.favour = {"ch": int(data.favour.ch), "id": str(data.favour.id), "ans": int(data.favour.ans)}
	if data.word.size(): data.word = {"ch": int(data.word.ch), "id": str(data.word.id), "promise": bool(data.word.get("promise", false))}

static func _wreaths(l: Array) -> Array: return l.map(func(w: Dictionary) -> Dictionary: return {"ch": int(w.ch), "why": str(w.why)})

## whose it is, as it is written on his companies
static func whose(id: String) -> String: return NAMES[id] + ("'" if NAMES[id].ends_with("s") else "'s")

static func in_games(camp: Campaign) -> bool: return camp != null and camp.data.get("rivals") is Dictionary

## who has the wing in the battle to come, or ""
static func wing_of(camp: Campaign) -> String:
	if not in_games(camp) or int(camp.data.ch) >= Campaign.CHAPTERS.size(): return ""
	var id := str(camp.chapter_meta().id)
	if id != "byrsa": return WING.get(id, "")
	var said := str(camp.data.get("wing", ""))
	return said if said in IDS else first_marshal(camp)

## you pick the man for the wing at Carthage. Left alone, it is whoever of them has most wreaths
static func choose_wing(camp: Campaign, id: String) -> bool:
	if not in_games(camp) or str(camp.chapter_meta().id) != "byrsa" or not id in IDS: return false
	camp.data.wing = id
	camp.data.favour = {}
	return true

static func wreaths(camp: Campaign, id: String) -> int: return camp.data.menon_wreaths.size() if id == "menon" else camp.data.rivals[id].wreaths.size()

## the marshal with most wreaths, the one who wears it now if there are two
static func first_marshal(camp: Campaign, but := "") -> String:
	var best := ""
	for id: String in IDS:
		if id == but: continue
		if best == "" or wreaths(camp, id) > wreaths(camp, best) or (wreaths(camp, id) == wreaths(camp, best) and camp.data.wears == id): best = id
	return best

## the one passed over for the wing at Carthage who minds it: whichever of the others has most wreaths, if he has any
static func passed_over(camp: Campaign, chosen: String) -> String:
	var id := first_marshal(camp, chosen)
	return id if wreaths(camp, id) > 0 else ""

## places in line his friends take from you
static func takes(camp: Campaign) -> int: return 1 if in_games(camp) and str(camp.data.wears) in IDS and wing_of(camp) != "" else 0

## the road a marshal has picked for the army, or -1 when it's yours to pick
static func road(camp: Campaign, id: String) -> int:
	if not in_games(camp) or not SHORT.has(id) or not str(camp.data.wears) in IDS: return -1
	return 1 - int(SHORT[id]) if camp.data.wears in WHY_LONG else int(SHORT[id])

## fewer places than companies told to march: the ones with least behind them stay in camp
static func trim(camp: Campaign) -> void:
	while camp.deployed() > camp.slots():
		var out := {}
		for r: Dictionary in camp.data.roster:
			if r.get("dep", true) and (out.is_empty() or int(r.lvl) <= int(out.lvl)): out = r
		out.dep = false

## the standing: [{id, n: wreaths, bone, why: the last reason, wears, broke: when you last broke your word to him, or ""}], most
## wreaths first
static func standing(camp: Campaign) -> Array:
	var out := []
	for id: String in ["menon"] + IDS:
		var l: Array = camp.data.menon_wreaths if id == "menon" else camp.data.rivals[id].wreaths
		out.append({"id": id, "n": l.size(), "bone": 0 if id == "menon" else int(camp.data.rivals[id].bone), "why": l[-1].why if l.size() else "", "wears": camp.data.wears == id,
			"broke": "" if id == "menon" or camp.data.rivals[id].broke.is_empty() else "You shouted your own name over his %s" % PLACES[int(camp.data.rivals[id].broke[-1])]})
	var at := out.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.n > y.n or (x.n == y.n and at.find(x) < at.find(y)))
	return out

## what is said of a bone, on his card and in the standing
static func bone_words(id: String, bone: int) -> String:
	return "%s owes you one" % NAMES[id] if bone > 0 else "You owe %s one" % NAMES[id] if bone < 0 else "You're square with %s" % NAMES[id]

# ------------------------------------------------------------------ the favour he calls, the evening before

const ASKS := {
	"perdiccas": "Perdiccas throws the spear tomorrow, as far as it will go.",
	"craterus": "Your most experienced company fights under Craterus tomorrow. What it breaks isn't yours.",
	"seleucus": "The company he names ends each turn within 2 hexes of his elephants, until turn 5.",
	"ptolemy": "You shout Ptolemy's name tomorrow if it's won, whoever earned it."}

static func can_ask(camp: Campaign, id: String) -> bool:
	var ch := str(camp.chapter_meta().id)
	if int(camp.data.rivals[id].bone) >= 0 or camp.data.rivals[id].done: return false
	# Seleucus wants a company for his elephants, so they have to be there. At Carthage there is only the one name left to shout
	return wing_of(camp) == id if id == "seleucus" else ch != "byrsa" if id == "ptolemy" else true

## tonight's, the oldest debt first: {ch, id, ans: 1 yes, -1 no, 0 not answered}, or {}. A captain with something to ask waits
static func today(camp: Campaign) -> Dictionary:
	if not in_games(camp) or wing_of(camp) == "": return {}
	var ch := int(camp.data.ch)
	var f: Dictionary = camp.data.favour
	if f.size() and int(f.ch) == ch: return f if f.id != "" else {}
	var best := ""
	for id: String in IDS:
		if can_ask(camp, id) and (best == "" or int(camp.data.rivals[id].since) < int(camp.data.rivals[best].since)): best = id
	# (written down even when it's nobody, so what the battle does to the bones can't make it somebody)
	camp.data.favour = {"ch": ch, "id": best, "ans": 0}
	return camp.data.favour if best != "" else {}

static func terms(id: String) -> String: return "%s Say yes and you're square. Say no and you're square too, but your army starts %d morale down." % [ASKS[id], COST]

static func answer(camp: Campaign, yes: bool) -> void:
	var f := today(camp)
	if f.size(): f.ans = 1 if yes else -1

# ------------------------------------------------------------------ secrets

## the man with something to tell you tonight, or ""
static func secret(camp: Campaign) -> String:
	if in_games(camp): for id: String in IDS: if camp.data.rivals[id].secret == "due": return id
	return ""

## can it be told to the king? Not when he's dead
static func can_tell(camp: Campaign) -> bool: return King.lives(camp)

## you keep it and he owes you one, or you tell the king: he loses his latest wreath and is done with favours
static func hear(camp: Campaign, id: String, keep: bool) -> void:
	var r: Dictionary = camp.data.rivals[id]
	if r.secret != "due" or not keep and not can_tell(camp): return
	r.told = int(camp.data.ch)
	r.secret = "kept" if keep else "king"
	if keep: _campaign_step(camp, id, 1); return
	r.done = true
	r.bone = mini(0, int(r.bone))
	if r.wreaths.size(): r.wreaths.pop_back()
	# the king has had it off his head, and the place and the road that went with it
	if camp.data.wears == id: camp.data.wears = ""

static func _bones(camp: Campaign) -> Dictionary:
	var out := {}
	for id: String in IDS: out[id] = int(camp.data.rivals[id].bone)
	return out

static func _done(camp: Campaign) -> Array: return IDS.filter(func(id: String) -> bool: return camp.data.rivals[id].done)

static func _campaign_step(camp: Campaign, id: String, by: int) -> bool:
	var bones := _bones(camp)
	if not _step(bones, _done(camp), id, by): return false
	camp.data.rivals[id].bone = bones[id]
	camp.data.rivals[id].since = int(camp.data.ch)
	if bones[id] == 0 and camp.data.rivals[id].secret == "": camp.data.rivals[id].secret = "due"
	return true

## one half bone changes hands. False when it can't: one for each man either way, and no more than two of theirs in your hand
static func _step(bones: Dictionary, done: Array, id: String, by: int) -> bool:
	var to := clampi(int(bones[id]) + by, -1, 1)
	if to == int(bones[id]) or (to == 1 and (id in done or _held(bones) >= DEBTS)): return false
	bones[id] = to
	return true

static func _held(bones: Dictionary) -> int: return IDS.filter(func(id: String) -> bool: return int(bones[id]) > 0).size()

# ------------------------------------------------------------------ setting up a battle

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("rival", {}) if b.scenario else {}
static func on(b: Battle) -> bool: return b.mode == "story" and of(b).size() > 0

## Scenario.build, when both armies are on the field. It writes nothing in the campaign: a battle is built to look at as well
static func join(b: Battle) -> void:
	var camp: Campaign = b.scenario.camp
	var who := wing_of(camp)
	if who == "": return
	var r := {"who": who, "ids": [], "flag": -1, "came": true, "start": 0, "wears": str(camp.data.wears), "woke": false, "bones": _bones(camp), "done": _done(camp), "borrowed": 0,
		"saved": false, "stolen": false, "left": false, "broken": 0, "opened": {"t": 0, "ids": []}, "idle": {}, "his_x": 0, "my_x": 0, "spear": false, "called": "", "calls": 0, "favour": {}, "lent": 0, "tied": 0,
		"promise": false, "settled": [], "kept": "", "log": [], "closed": false, "judged": ""}
	b.scenario.state.rival = r
	# nobody answered him last night: a secret is kept unless you say otherwise
	var s := secret(camp)
	if s != "":
		r.kept = s
		_move(b, s, 1)
	if str(camp.chapter_meta().id) == "byrsa":
		var minds := passed_over(camp, who)
		if minds != "": _move(b, minds, -1)
	_field(b, who)
	var more := LEAN if takes(camp) else 1.0
	r.stiff = 1.0 + (float(STIFF[b.chapter][_hard(b)]) - 1.0) * more
	r.heart = 1.0 + (float(HEART[b.chapter][_hard(b)]) * float(HILL.get(b.scenario.id(), 1.0)) - 1.0) * more
	for i in int(BROUGHT[b.chapter][_hard(b)]): Retreat.one_more(b.scenario)
	for u in b.units: if u.side == "B": stiffen(b, u)
	_favour(b, camp)
	_word(b, camp)
	b.army.shown = Army.bar(b)

## the enemy has brought more men because a marshal is with you, and so have the ones who come up later (Scenario.reinforce)
static func stiffen(b: Battle, u: Unit) -> void:
	if not on(b) or u.side != "B": return
	var k := stiff(b)
	if k != 1.0: u.maxhp = roundi(u.maxhp * k); u.hp = roundi(u.hp * k)
	u.heart = float(of(b).get("heart", 1.0))

static func _hard(b: Battle) -> int: return 0 if b.diff < 0.9 else 2 if b.diff > 1.1 else 1

static func stiff(b: Battle) -> float: return float(of(b).get("stiff", 1.0)) if on(b) else 1.0

static func _field(b: Battle, who: String) -> void:
	var r := of(b)
	var lvls := b.side_units("A").filter(func(u: Unit) -> bool: return u.rec is Dictionary and not u.hero).map(func(u: Unit) -> int: return u.lvl)
	var lvl: int = LVL[b.chapter]
	if lvls.size(): lvl = maxi(lvl, roundi(lvls.reduce(func(x: int, y: int) -> int: return x + y, 0) / float(lvls.size())))
	lvl = mini(15, lvl + int(PICKED[_hard(b)]))
	var spots: Array[Cell] = []
	if who == "ptolemy":
		var at: Array = b.scenario.wing_flag()
		var f := b.map.at(at[0], at[1]) if at.size() else line_end(b)[0]
		r.flag = f.i
		r.came = false
		spots = [f, f]
	else: spots = line_end(b)
	var h := b.hero_of("A")
	for i in 2:
		var u := b.mk_unit(MEN[who][i][0], "A", spots[i].q, spots[i].r, {"ally": true, "fac": "mac", "lvl": lvl, "scale": FULLER, "name": MEN[who][i][1], "facing": h.facing if h else 2})
		u.wing = who
		r.ids.append(u.id)
		if not r.came:
			u.hid = true
			b.occ.erase(spots[i].i)

## two hexes on one end of our line, level with it and clear of the enemy. The end with more room, and the right when both have
static func line_end(b: Battle) -> Array[Cell]:
	var ours: Array[Unit] = []
	for u in b.side_units("A"): if u.cls != "siege" and not u.king: ours.append(u)
	var foes := b.side_units("B")
	var mid := Vector2.ZERO
	var his := Vector2.ZERO
	for u in ours: mid += HexMap.axial_to_world(u.q, u.r) / ours.size()
	for u in foes: his += HexMap.axial_to_world(u.q, u.r) / foes.size()
	var fwd := (his - mid).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	var best: Array[Cell] = []
	var bs := 1e9
	for s: float in [1.0, -1.0]:
		var ext := -1e9
		for u in ours: ext = maxf(ext, (HexMap.axial_to_world(u.q, u.r) - mid).dot(side) * s)
		var got: Array[Cell] = []
		var sum := 0.0 if s > 0.0 else 1.0
		for i in 2:
			var c: Cell = null
			var cs := 1e9
			for h in b.map.cells:
				if h in got or h.edge or h.water() or h.cost() >= 99 or h.t in ["gate", "wall", "camp", "marsh"] or b.unit_at(h) or b.lair.has(h.i): continue
				if b.nearest_dist(h, ours) > 3 or b.nearest_dist(h, foes) < Battle.DRAW_CLEAR: continue
				var p := b.map.world(h) - mid
				var v := absf(p.dot(side) * s - ext - HexMap.HW * (i + 1)) + absf(p.dot(fwd)) * 0.8
				if v < cs: cs = v; c = h
			if c == null: c = b.free_near(b.hex_of(ours[0])); cs = 99.0
			got.append(c)
			sum += cs
		if sum < bs: bs = sum; best = got
	return best

## the favour he called last night. Nobody answered him: that's a yes
static func _favour(b: Battle, camp: Campaign) -> void:
	var f := today(camp)
	if f.is_empty(): return
	var r := of(b)
	r.favour = {"id": f.id, "ok": int(f.ans) >= 0}
	_move(b, f.id, 1)
	if not r.favour.ok:
		b.army.A.ledger = float(b.army.A.ledger) + COST
		b.log_chron("You turned %s down, and the army has heard about it. It starts %d morale down." % [NAMES[f.id], COST], "bad")
		return
	match f.id:
		"craterus":
			var best: Unit = null
			for u in _yours(b): if u.cls != "siege" and (best == null or u.lvl > best.lvl or (u.lvl == best.lvl and u.xp > best.xp)): best = u
			if best:
				best.wing = "craterus"; r.lent = best.id
				b.log_chron("%s fight under Craterus today. That was the favour." % b.called(best), "warn")
		"seleucus":
			var e := b.unit_by_id(r.ids[0])
			var best: Unit = null
			for u in _yours(b): if u.rng.y <= 1 and u.cls != "siege" and (best == null or HexMap.dist(u, e) < HexMap.dist(best, e)): best = u
			if best:
				r.tied = best.id
				b.log_chron("Seleucus named %s. They end each turn within %d hexes of his elephants until turn %d, or your army loses %d morale." % [b.called(best), KEEP, TIED, COST], "warn")
		"ptolemy": r.promise = true

## you shouted your own name over a debt or a promise after the last one, and the army hasn't forgotten it
static func _word(b: Battle, camp: Campaign) -> void:
	var w: Dictionary = camp.data.get("word", {})
	if w.is_empty() or int(w.ch) != int(camp.data.ch): return
	b.army.A.ledger = float(b.army.A.ledger) + COST
	b.log_chron("You %s, and the army has heard about it. It starts %d morale down." % ["broke your promise to Ptolemy" if w.promise else "shouted your own name when you owed %s" % NAMES[w.id], COST], "bad")

## the last thing Scenario.build does: Perdiccas throws the spear, now that everybody stands where he stands
static func throws(b: Battle) -> void:
	if not on(b) or of(b).favour.get("id", "") != "perdiccas" or not of(b).favour.ok: return
	var z := KingSpear.zone(b)
	var best := -1
	for i: int in z:
		if best < 0 or z[i] > z[best] or (z[i] == z[best] and KingSpear.risk(b, b.map.cells[i]) < KingSpear.risk(b, b.map.cells[best])): best = i
	if best < 0: return
	KingSpear._land(b, b.map.cells[best], int(z[best]), null)
	b.log_chron("Perdiccas threw the spear, %d hexes ahead of the line. He said that was the favour." % int(z[best]), "gold")

## your own companies, not lent to anybody
static func _yours(b: Battle) -> Array[Unit]:
	return b.side_units("A").filter(func(u: Unit) -> bool: return u.rec is Dictionary and not u.hero and not u.king and u.wing == "")

## a save's numbers come back as fractions
static func tidy(b: Battle) -> void:
	var r := of(b)
	if r.is_empty(): return
	for k: String in ["flag", "start", "borrowed", "broken", "his_x", "my_x", "calls", "lent", "tied"]: r[k] = int(r[k])
	for k: String in ["came", "woke", "saved", "stolen", "left", "spear", "promise", "closed"]: r[k] = bool(r[k])
	if not r.has("opened"): r.opened = {"t": 0, "ids": []}
	if not r.has("idle"): r.idle = {}
	if not r.has("wears"): r.wears = str(b.scenario.camp.data.wears) if in_games(b.scenario.camp) else ""
	r.opened = {"t": int(r.opened.t), "ids": r.opened.ids.map(func(i: Variant) -> int: return int(i))}
	for k: String in r.idle: r.idle[k] = int(r.idle[k])
	r.ids = r.ids.map(func(i: Variant) -> int: return int(i))
	for id: String in IDS: r.bones[id] = int(r.bones[id])
	for x: Dictionary in r.log: x.id = int(x.id); x.n = int(x.n)

# ------------------------------------------------------------------ whose company is it

## is this one of the marshal's own two
static func his(b: Battle, u: Unit) -> bool: return u != null and u.wing != "" and on(b) and u.id in of(b).ids

## does this company count as yours: Menon, his own men, and any ally who takes his orders
static func yours(u: Unit) -> bool: return u != null and u.side == "A" and not u.king and u.wing == ""

## does this company of ours do what Menon tells it just now
static func obeys(b: Battle, u: Unit) -> bool:
	if b.mode == "war": return u.wing == ""
	return u.wing == "" or Pursuit.on(b) or not on(b) or (int(of(b).borrowed) == b.turn and u.id in of(b).ids)

static func men(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	if on(b): for id: int in of(b).ids: out.append(b.unit_by_id(id))
	return out

static func bone(b: Battle, id: String) -> int: return int(of(b).bones.get(id, 0)) if on(b) else 0

static func _move(b: Battle, id: String, by: int) -> bool:
	var r := of(b)
	if not _step(r.bones, r.done, id, by): return false
	if int(r.bones[id]) == 0 and not id in r.settled: r.settled.append(id)
	b.emit("bone", {"who": id, "bone": int(r.bones[id])})
	return true

# ------------------------------------------------------------------ his turn, and yours over his men

## our turn begins: Ptolemy is here
static func turn(b: Battle, side: String) -> void:
	if not on(b) or side != "A" or of(b).came or b.turn < COMES: return
	var r := of(b)
	var first := true
	for u in men(b):
		var c := b.free_near(b.map.cells[int(r.flag)])
		if c == null: continue
		u.q = c.q; u.r = c.r; u.hid = false
		b.occ[c.i] = u
		u.facing = HexMap.dir_to(c, _nearest(b, u, b._foes_of("A"))) if b._foes_of("A").size() else u.facing
		b.emit("spawn", b.unit_view(u))
		if first: b.emit("focus", {"id": u.id})
		first = false
	r.came = true
	GamesTalk.say(b, "ptolemy", "came")
	b.log_chron("Ptolemy came up where his flag was.", "good")

static func _nearest(b: Battle, u: Unit, foes: Array) -> Unit:
	var best: Unit = null
	for o: Unit in foes: if best == null or HexMap.dist(u, o) < HexMap.dist(best, u): best = o
	return best

## where each of them will go and whom he'll strike if you end the turn now: {unit id: {go: Cell, strike: unit id or -1, gate:
## cell index or -1, back: the Cell he steps back to, or null}}
static func plan(b: Battle) -> Dictionary: return RivalMind.plan(b)

## End turn. His men go first, then your standing orders, then the enemy. True when that has ended the battle
static func move(b: Battle) -> bool:
	if not on(b): return false
	# (what he does is what he drew. Worked out again once the phase has changed, a near tie can fall the other way)
	var going := RivalMind.plan(b)
	var u := loose(b)
	if u:
		of(b).tied = 0
		GamesTalk.say(b, "seleucus", "loose")
		b.log_chron("%s left Seleucus' elephants on their own. That was the favour, and the army saw it broken." % b.called(u), "bad")
		Army.hit(b, "A", COST, "word", u.id)
	var list := RivalMind.pending(b)
	if list.size():
		var could := list.filter(func(o: Unit) -> bool: return RivalMind.in_reach(b, o))
		b.phase = "drill"
		b.emit("wing", {"what": "moves", "who": of(b).who, "ids": list.map(func(o: Unit) -> int: return o.id)})
		for o in list:
			if b.over or Pursuit.on(b): break
			await b._breath()
			RivalMind.act(b, o, going.get(o.id, {}))
			if b.check_end(): return true
		for o in list: of(b).idle[str(o.id)] = idle(b, o) + 1 if o in could and o.struck_t != b.turn else 0
		b.phase = "player"
	return b.over or b.check_end()

## how many turns running this company of his has had somebody in reach and let him be
static func idle(b: Battle, u: Unit) -> int: return int(of(b).get("idle", {}).get(str(u.id), 0))

## the company Seleucus named, when it's too far from his elephants to end the turn. Null when all's well
static func loose(b: Battle) -> Unit:
	if not on(b) or int(of(b).tied) == 0 or b.turn >= TIED: return null
	var u := b.unit_by_id(int(of(b).tied))
	var e := men(b)[0]
	return u if u and u.alive() and not u.routed and e.alive() and not e.routed and HexMap.dist(u, e) > KEEP else null

## what the game says before you end the turn with it, or ""
static func loose_words(b: Battle) -> String:
	var u := loose(b)
	return "" if u == null else "You told Seleucus %s would stay within %d hexes of his elephants. End the turn now and your army loses %d morale." % [b.called(u), KEEP, COST]

# ---- borrowing

## why his men can't be borrowed, or ""
static func why_not_borrow(b: Battle) -> String:
	if not on(b): return "Nobody has the wing"
	var r := of(b)
	var who: String = NAMES[r.who]
	if b.phase != "player" or b.over or Pursuit.on(b): return "Not now"
	if int(r.borrowed) > 0: return "You've had them once today"
	if not r.came: return "He isn't here yet"
	if bone(b, r.who) < 0: return "You owe %s already" % who
	return "" if men(b).any(func(u: Unit) -> bool: return u.alive() and not u.routed and not u.acted) else "He has nobody left to lend"

## both his companies are yours for this turn and cost no command. What they break is still his
static func borrow(b: Battle) -> bool:
	if why_not_borrow(b) != "": return false
	var r := of(b)
	_move(b, r.who, -1)
	r.borrowed = b.turn
	b.emit("wing", {"what": "borrowed", "who": r.who, "ids": r.ids.duplicate()})
	GamesTalk.say(b, r.who, "borrowed")
	b.log_chron("%s lent you his men for the turn. %s." % [NAMES[r.who], bone_words(r.who, bone(b, r.who))], "gold")
	b.after_action()
	return true

# ------------------------------------------------------------------ the count

## The company that broke most wins the day for its man, his or yours, and one that has run doesn't count until it rallies.
## Level, and the man who wears the wreath keeps it. The same for both, so it can be said in a breath: his best against your best.

## his best company still on its feet, or yours ("menon"). Null when none of them has broken anybody
static func best_of(b: Battle, id: String) -> Unit:
	var best: Unit = null
	for u in b.units:
		if u.leaves < 1 or not (u.alive() or u.hid) or u.routed or not (yours(u) if id == "menon" else his(b, u)): continue
		if best == null or u.leaves > best.leaves: best = u
	return best

## the two counts: [his, yours]
static func counts(b: Battle) -> Array:
	if not on(b): return [0, 0]
	var r := of(b)
	var h := best_of(b, r.who)
	var m := best_of(b, "menon")
	return [maxi(0, int(r.start) + int(r.his_x) + (h.leaves if h else 0)), maxi(0, int(r.my_x) + (m.leaves if m else 0))]

## who has earned it as things stand: his id or "menon"
static func leads(b: Battle) -> String:
	var n := counts(b)
	return "menon" if n[1] > n[0] or (n[1] == n[0] and of(b).get("wears", "") == "menon") else str(of(b).who)

## the rule and where it stands, for whoever points at the count
static func count_words(b: Battle) -> String:
	if not on(b): return ""
	var r := of(b)
	var who: String = NAMES[r.who]
	var n := counts(b)
	var out := "The company that breaks the most of them wins the day, his or yours. One that has run doesn't count. %s has %d and you have %d. " % [who, n[0], n[1]]
	out += "If it's level it's yours, because you wear the wreath." if r.get("wears", "") == "menon" else "If it's level it's his, because you don't wear the wreath."
	if r.promise: out += "\nYou promised to shout Ptolemy, whoever earned it."
	for id: String in [r.who, "menon"]:
		var best := best_of(b, id)
		var w := "mine" if id == "menon" else "his"
		var got: Array = r.log.filter(func(x: Dictionary) -> bool: return x.w == w and (int(x.id) == 0 or best and int(x.id) == best.id))
		if got.is_empty(): continue
		var head: String = "You" if w == "mine" else who
		if best: head = "%s best company, %s" % ["Your" if w == "mine" else "His", b.called(best)]
		out += "\n\n" + head
		for x: Dictionary in got: out += "\n%s: %+d" % [str(x.of).left(1).to_upper() + str(x.of).substr(1), int(x.n)]
	return out

static func _leaf(b: Battle, u: Unit, n: int, what: String) -> void:
	if u == null or u.king or u.side != "A": return
	u.leaves += n
	if u.wing == "" or his(b, u):
		of(b).log.append({"w": "his" if u.wing != "" else "mine", "id": u.id, "of": what, "n": n})
		_told(b, u, n, what)

static func _extra(b: Battle, k: String, n: int, what: String) -> void:
	of(b)[k] = int(of(b)[k]) + n
	of(b).log.append({"w": "his" if k == "his_x" else "mine", "id": 0, "of": what, "n": n})
	b.emit("leaf", {"id": 0, "w": "his" if k == "his_x" else "mine", "n": n, "of": what, "count": counts(b)})

## the screen is told, with what it was for: whom they broke, "ran" or "rallied"
static func _told(b: Battle, u: Unit, n: int, what: String) -> void:
	b.emit("leaf", {"id": u.id, "w": "his" if u.wing != "" else "mine", "n": n, "of": what, "count": counts(b)})

## a company of ours has its feet under it again, and what it had broken counts once more
static func rallied(b: Battle, u: Unit) -> void:
	if on(b) and u.leaves > 0 and (yours(u) or his(b, u)): _told(b, u, u.leaves, "rallied")

## one of theirs is one leaf to whoever breaks it, the general and the captains like anybody. (They used to be three and two, which
## nobody could have guessed, and three for the general was most of what kept the marshals from ever winning a day.) The general is
## marked in the log, so the king can say his name
static func _broke_one(b: Battle, u: Unit, d: Unit) -> void:
	var was: int = of(b).log.size()
	_leaf(b, u, 1, d.name)
	if d.boss != "" and of(b).log.size() > was: of(b).log[-1].boss = true

## a blow has made a company run or destroyed it. `src` is null when it wasn't a man's blow
static func broke(b: Battle, d: Unit, src: Unit) -> void:
	if d.counted or not on(b): return
	if d.side == "A":
		# what it had broken leaves the count with it, and the screen is told
		if d.leaves > 0 and (yours(d) or his(b, d)): _told(b, d, -d.leaves, "ran")
		if his(b, d): d.counted = true; _his_ran(b, d)
		return
	if src == null or src.side != "A" or Pursuit.on(b) or str(b.army.get("broke", "")) != "": return
	var what := touches(b, d) if _chosen(b, src, d) else ""
	d.counted = true
	if src.king: return
	_broke_one(b, src, d)
	if what != "": _touch(b, what)

## the general outlived his army: whoever struck him last has him
static func fell_with(b: Battle, g: Unit) -> void:
	if not on(b) or g == null or g.side != "B" or g.counted or g.struck_by == 0: return
	g.counted = true
	_broke_one(b, b.unit_by_id(g.struck_by), g)

## you have done one of them a good turn he can't get out of (Halt)
static func obliged(b: Battle, id: String) -> void:
	if on(b): _step(of(b).bones, of(b).get("done", []), id, 1)

## somebody worth more alive has been taken without a blow (Vow)
static func took(b: Battle, u: Unit, n: int, what: String) -> void:
	if on(b): _leaf(b, u, n, what)

static func reached_spear(b: Battle, u: Unit) -> void:
	if not on(b) or of(b).spear: return
	of(b).spear = true
	_leaf(b, u, 1, "the spear")

## only a blow you ordered yourself moves a bone: the forecast told you what it would do. An answer to one of his, or a
## company going by its standing orders, doesn't
static func _chosen(b: Battle, src: Unit, d: Unit) -> bool: return b.phase == "player" and b.blow == [src.id, d.id] and yours(src)

## is this company of his in trouble: under two thirds of its men, or wavering (as its card says)
static func in_trouble(u: Unit) -> bool: return u.alive() and not u.routed and not u.hid and (u.hp < u.maxhp * HURT or u.mor < WAVERS)

## one of them that is, beside this enemy
static func _in_trouble(b: Battle, d: Unit) -> bool: return men(b).any(func(u: Unit) -> bool: return in_trouble(u) and HexMap.dist(u, d) == 1)

static func _touch(b: Battle, what: String) -> void:
	var r := of(b)
	var who: String = NAMES[r.who]
	match what:
		"save":
			r.saved = true
			GamesTalk.say(b, r.who, "saved")
			if _move(b, r.who, 1): b.log_chron("You got %s men out of trouble. %s." % [whose(r.who), bone_words(r.who, bone(b, r.who))], "gold")
			else: _extra(b, "my_x", 1, "Saved %s" % who)
		"theft":
			r.stolen = true
			GamesTalk.say(b, r.who, "robbed")
			if _move(b, r.who, -1): b.log_chron("%s men had done the work on that one. %s." % [whose(r.who), bone_words(r.who, bone(b, r.who))], "bad")
			else: _extra(b, "his_x", 1, "You took his kill")

## your blow has driven an enemy back from `was`. If he was on a company of the marshal's in trouble and isn't now, that saves it
static func drove(b: Battle, a: Unit, d: Unit, was: Cell) -> void:
	if on(b) and not of(b).saved and not Pursuit.on(b) and _chosen(b, a, d) and d.alive() and not d.routed and _frees(b, was, b.hex_of(d)): _touch(b, "save")

static func _frees(b: Battle, was: Cell, to: Cell) -> bool:
	return men(b).any(func(u: Unit) -> bool: return in_trouble(u) and HexMap.dist(was, u) == 1 and HexMap.dist(to, u) > 1)

## would this blow, as forecast, drive them off a company of his in trouble
static func drives_off(b: Battle, d: Unit, f: Dictionary, from: Cell) -> bool:
	if not on(b) or of(b).saved or f.ground != "back": return false
	var to := Ground.way_out(b, d, from)
	return to != null and _frees(b, b.hex_of(d), to)

## the marshal's companies this one of yours could relieve: in trouble, with an enemy beside them, and next to it. It may have
## marched this turn. On the turn you borrow them they are yours, and Battle.relief_targets has them
static func relief(b: Battle, u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	if not on(b) or not yours(u) or not b.can_order(u) or u.hero or u.cls == "siege" or u.away or Pursuit.on(b) or int(of(b).borrowed) == b.turn: return out
	for o in men(b): if in_trouble(o) and HexMap.dist(o, u) == 1 and _can_swap(b, u, o, b.hex_of(u)): out.append(o)
	return out

static func _can_swap(b: Battle, u: Unit, o: Unit, from: Cell) -> bool: return b.in_contact(o) and b.step_cost(u, b.hex_of(o)) < 99 and b.step_cost(o, from) < 99

## yours take their place in the line and his step back to where yours stood. It costs what any relief costs, and it saves them
## if no enemy is beside them there
static func relieve(b: Battle, u: Unit, o: Unit) -> bool:
	if not o in relief(b, u) or not b.pay(u): return false
	var saves: bool = not of(b).saved and clear(b, b.hex_of(u))
	b._change_places(u, o)
	if saves: _touch(b, "save")
	b.finish_unit(u)
	return true

## has this hex no enemy in good order beside it
static func clear(b: Battle, h: Cell) -> bool:
	return not b.map.neighbors(h).any(func(n: Cell) -> bool:
		var o := b.unit_at(n)
		return o != null and o.alive() and o.side != "A" and not o.routed)

## what relieving them does, for the button
static func relief_words(b: Battle, u: Unit, o: Unit) -> String:
	var out := "Take their place in the line. They have %d of %d strength and step back to where these men stand." % [ceili(o.hp), o.maxhp]
	if of(b).saved: return out
	return out + (" " + save_words(b) if clear(b, b.hex_of(u)) else " There's an enemy beside them there too, so it won't count as saving them.")

static func save_words(b: Battle) -> String:
	var r := of(b)
	var can := _step(r.bones.duplicate(), r.done, r.who, 1)
	return "Saves %s. %s" % [NAMES[r.who], "One more leaf for you." if not can else "He'll owe you one." if bone(b, r.who) == 0 else "Then you're square."]

## what breaking this enemy now would be to the marshal: "save", "theft" or "". A blow that is both is a save
static func touches(b: Battle, d: Unit) -> String:
	if not on(b) or d.counted or d.side != "B": return ""
	var r := of(b)
	if not r.saved and _in_trouble(b, d): return "save"
	if not r.stolen and d.his_t > 0 and d.his_t >= b.turn - 1: return "theft"
	return ""

## a company of his has run or gone down. When it's both of them and nobody of yours is near, you left him to it
static func _his_ran(b: Battle, u: Unit) -> void:
	var r := of(b)
	r.broken = int(r.broken) + 1
	GamesTalk.say(b, r.who, "ran")
	if int(r.broken) < 2 or r.left: return
	var near: bool = b.units.any(func(o: Unit) -> bool: return yours(o) and o.alive() and not o.routed and HexMap.dist(o, u) <= ALONE)
	var says := ""
	if not near:
		r.left = true
		if _move(b, r.who, -1):
			says = "Nobody of yours was near. %s" % bone_words(r.who, bone(b, r.who))
			b.log_chron("Both of %s companies went down and nobody of yours was near them. %s." % [whose(r.who), bone_words(r.who, bone(b, r.who))], "bad")
		else:
			says = "Nobody of yours was near. One more leaf for %s" % NAMES[r.who]
			_extra(b, "his_x", 1, "You left him to it")
	b.emit("wing", {"what": "down", "who": r.who, "ids": [u.id], "says": says})

## a blow has landed: who struck whom, for the thefts and for Perdiccas and Craterus
static func struck(b: Battle, x: Unit, y: Unit, is_counter: bool) -> void:
	y.hit_t = b.turn
	if not is_counter: x.struck_t = b.turn
	if not on(b): return
	if y.wing == "craterus" and x.side == "B": of(b).woke = true
	if not is_counter and his(b, x): y.his_t = b.turn
	if not is_counter and yours(x) and b.phase == "player": _open(b, y)

static func _open(b: Battle, d: Unit) -> void:
	var r := of(b)
	if int(r.opened.t) != b.turn: r.opened = {"t": b.turn, "ids": []}
	if not d.id in r.opened.ids: r.opened.ids.append(d.id)

## has one of yours struck them this turn
static func opened(b: Battle, d: Unit) -> bool: return on(b) and int(of(b).opened.t) == b.turn and d.id in of(b).opened.ids

## the marshals' own ways of fighting, among the forecast's reasons
static func hits(b: Battle, a: Unit, d: Unit, counter: bool, mods: Array, flank := 0) -> float:
	if a.wing == "" or counter or not on(b): return 1.0
	var k := 1.0
	if a.wing == "perdiccas" and d.hit_t != b.turn: k *= FRESH; mods.append(["Perdiccas goes in first", FRESH])
	if a.wing == "craterus" and d.hp < d.maxhp * 0.5: k *= FINISH; mods.append(["Craterus finishes it", FINISH])
	if a.wing == "ptolemy" and flank > 0: k *= ROUND; mods.append(["Ptolemy came round them", ROUND])
	if opened(b, d): k *= OPENED; mods.append(["Your men struck them first", OPENED])
	return k

## what the forecast says about the marshal and this blow from `from`, or "". The bone comes first, then whose kill it will be
static func words(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell = null) -> String:
	if not on(b) or not yours(a) or b.phase != "player" or Pursuit.on(b) or d.side != "B": return ""
	if from == null: from = b.hex_of(a)
	var r := of(b)
	var who: String = NAMES[r.who]
	var had := bone(b, r.who)
	if may_break(b, a, d, f):
		var it := touches(b, d)
		var says := save_words(b) if it == "save" else "Takes his kill. %s" % ("One more leaf for %s." % who if had < 0 else "You'll owe him one." if had == 0 else "Then you're square.") if it == "theft" else ""
		# only on a good day of the dice, and the forecast says so
		if says != "": return says if it == "save" and drives_off(b, d, f, from) else if_sure(b, a, d, f, says)
	if drives_off(b, d, f, from): return save_words(b)
	if finisher(b, d) == 2: return "%s breaks them this turn if you leave them." % who
	if may_break(b, a, d, f) or d.counted: return ""
	match after(b, a, d, f, from):
		2: return "%s finishes them." % who
		1: return "%s may finish them." % who
	return ""

## what comes of breaking them, said as an if when the blow only might
static func if_sure(b: Battle, a: Unit, d: Unit, f: Dictionary, says: String) -> String:
	return says if RivalMind.sure(b, a, d, f) else "If they break: " + (says if says.begins_with(name_first(b, d)) else says[0].to_lower() + says.substr(1))

## his captain's name, which keeps its capital wherever it's put
static func name_first(b: Battle, d: Unit) -> String: return "\n" if d.cap == "" else str(WarCaptains.of(b, d).get("name", d.cap)) if b.mode == "war" else Captains.name_of(b, d)

## will he break this enemy if you end the turn now, with one of his companies or with the two of them: 2 for sure, at the bottom
## of his dice, 1 more likely than not, 0 no
static func finisher(b: Battle, d: Unit) -> int:
	var p := RivalMind.plan(b)
	var who := p.keys().filter(func(id: int) -> bool: return p[id].strike == d.id)
	if who.is_empty(): return 0
	return 2 if _fells(b, d, p, who, 0.92) else 1 if _fells(b, d, p, who, 1.0) else 0

## his companies strike them one after another, each blow this much of its forecast
static func _fells(b: Battle, d: Unit, p: Dictionary, who: Array, part: float) -> bool:
	var was := [d.hp, d.mor, d.hit_t, d.sides, d.facing]
	var out := false
	for id: int in who:
		var u := b.unit_by_id(id)
		var f := b.forecast(u, d, p[id].go)
		out = RivalMind.sure(b, u, d, f) if part < 1.0 else RivalMind.breaks(b, u, d, f) >= 0.5
		if out or f.vantage or f.ground == "back": break      # driven back, they aren't where the second of them was going to strike
		_bruise(b, u, d, f, p[id].go, part)
		if d.hp <= 0.0 or d.mor <= 0.0: break
	d.hp = was[0]; d.mor = was[1]; d.hit_t = was[2]; d.sides = was[3]; d.facing = was[4]
	return out

## what a blow leaves behind it, for a sum nobody rolls dice for
static func _bruise(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell, part: float) -> void:
	var dmg := floorf(f.a.dmg * part)
	d.mor -= b.dread(d, dmg, a, f.a.flank, f.a.press) + (Ground.PINNED if f.ground == "pinned" else 0)
	d.hp -= dmg
	d.hit_t = b.turn
	if f.ranged: return
	d.facing = HexMap.dir_to(b.hex_of(d), from)
	d.sides |= 1 << d.facing

## the same if you strike this blow first: 2 is at the bottom of your dice too. Everything is put back as it was
static func after(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell) -> int:
	return 0 if _after(b, a, d, f, from, 1.0) == 0 else maxi(1, _after(b, a, d, f, from, 0.92))

static func _after(b: Battle, a: Unit, d: Unit, f: Dictionary, from: Cell, part: float) -> int:
	var r := of(b)
	var was := [d.hp, d.mor, d.hit_t, d.sides, d.facing, b.hex_of(d), b.hex_of(a), a.facing, r.opened, b.wing_plan]
	_bruise(b, a, d, f, from, part)
	if from != was[6]: b.place_unit(a, from)
	r.opened = r.opened.duplicate(true)
	_open(b, d)
	if f.ground == "back": b.place_unit(d, Ground.way_out(b, d, from))
	var out := finisher(b, d) if d.hp > 0.0 and d.mor > 0.0 else 0
	if b.hex_of(d) != was[5]: b.place_unit(d, was[5])
	if from != was[6]: b.place_unit(a, was[6])
	d.hp = was[0]; d.mor = was[1]; d.hit_t = was[2]; d.sides = was[3]; d.facing = was[4]; a.facing = was[7]; r.opened = was[8]; b.wing_plan = was[9]
	b._threat_key = ""
	return out

## could the blow make them run or destroy them, at the top of its dice
static func may_break(b: Battle, a: Unit, d: Unit, f: Dictionary) -> bool:
	if d.routed or f.kill_p > 0.0: return f.kill_p > 0.0
	if d.boss != "" or d.firm: return false
	return d.mor - b.dread(d, ceilf(f.a.dmg * 1.08 * (1.6 if f.a.crit > 0 else 1.0)), a, f.a.flank, f.a.press) <= 0.0

# ------------------------------------------------------------------ the favour you call, in the battle

const GIVES := {
	"perdiccas": "A company of yours that has struck strikes again",
	"craterus": "One company can't be made to run this turn",
	"seleucus": "Fresh hypaspists take a worn company's place in the line, and it walks off alive",
	"ptolemy": "He names the enemy's plan, and it counts as your call"}

## the same for his card, with how often
static func gives(id: String) -> String: return GIVES[id] + (". It works twice in the battle" if CALLS == 2 else "")

## why this man's favour can't be called, or ""
static func why_not_call(b: Battle, id: String) -> String:
	if not on(b): return "Not in this battle"
	var r := of(b)
	if b.phase != "player" or b.over or Pursuit.on(b): return "Not now"
	if b.turn < NOT_BEFORE: return "Not before turn %d" % NOT_BEFORE
	var again: bool = r.called == id and int(r.calls) < CALLS
	if r.called != "" and not again: return "One favour a battle"
	if not again and bone(b, id) < 1: return "%s doesn't owe you anything" % NAMES[id]
	if id == "ptolemy": return "" if Plan.can_call(b) else "There's no plan to name"
	return "" if call_on(b, id).size() else "Nobody can use it now"

## the companies a favour can be spent on
static func call_on(b: Battle, id: String) -> Array[Unit]:
	return b.side_units("A").filter(func(u: Unit) -> bool:
		if u.hero or u.king or u.wing != "" or u.routed or Bolting.out_of_hand(b, u): return false
		match id:
			"perdiccas": return u.acted and u.struck_t == b.turn and b.targets_from(u, b.hex_of(u)).size() > 0
			"craterus": return not u.firm
			"seleucus": return u.hp < u.maxhp * WORN and u.cls != "siege" and not u.unseen and b.step_cost(men(b)[0], b.hex_of(u)) < 99
		return false)

static func call_in(b: Battle, id: String, u: Unit = null) -> bool:
	if why_not_call(b, id) != "" or (id != "ptolemy" and not u in call_on(b, id)): return false
	var r := of(b)
	if r.called == "": _move(b, id, -1)
	r.called = id
	r.calls = int(r.calls) + 1
	b.emit("wing", {"what": "favour", "who": id, "id": u.id if u else 0})
	GamesTalk.say(b, id, "gives")
	b.log_chron(("%s paid what he owed. %s." if r.calls == 1 else "%s did it a second time. %s.") % [NAMES[id], GIVES[id]], "gold")
	match id:
		"perdiccas": Commands._fresh(b, u); u.charging = b.turn
		"craterus": u.firm = true; b.text(u, "Standing firm", "warn")
		"seleucus": _relieve(b, u)
		"ptolemy": Plan.say(b, b.plan.kind)
	b.after_action()
	return true

static func _relieve(b: Battle, u: Unit) -> void:
	var h := b.hex_of(u)
	var face := u.facing
	var lvl := maxi(u.lvl, LVL[b.chapter])
	b.withdraw([u], "%s walked off the field. Seleucus' men took their place." % b.called(u))
	b.mk_unit("hypaspist", "A", h.q, h.r, {"ally": true, "fac": "mac", "lvl": lvl, "name": "Seleucus' Reserve", "facing": face})

# ------------------------------------------------------------------ after the battle: who earned it

## the battle is won. What it did to the bones is written down, once, and the page to shout from comes back:
## {on, who: the marshal, his, mine, earned: his id or "menon", reader, final, says: the name the king gives, promised,
## options: [{k: a name, ok, d: what it does, cost: the morale your army starts the next battle down for it, or 0}]}. Every name
## can be shouted (ok is always true): breaking your word has a price, and it's yours to pay. A battle with nobody on the wing has no page ({on: false})
static func settle(camp: Campaign, b: Battle) -> Dictionary:
	if not on(b) or not in_games(camp): return {"on": false}
	var r := of(b)
	if not r.closed: _write(camp, r)
	var n := counts(b)
	var earned := leads(b)
	# at Carthage the king says whom he'd name if he had to say it tonight
	var last := str(camp.chapter_meta().id) == "byrsa"
	var out := {"on": true, "who": r.who, "his": n[0], "mine": n[1], "earned": earned, "reader": "perdiccas" if b.king.get("dead", false) or not King.lives(camp) else "alexander",
		"final": last, "says": heir(camp, earned) if last else earned, "promised": r.promise, "options": []}
	var names: Array = ["ptolemy", "menon"] if r.promise else [out.says, "menon"] if out.says != "menon" else [r.who, "menon"] if not last else ["menon"]
	for k: String in names:
		out.options.append({"k": k, "ok": true, "d": shout_words(camp, r.who, earned, k, r.promise, last), "cost": COST if not last and breaks_word(camp, r.who, earned, k, r.promise) else 0})
	return out

static func _write(camp: Campaign, r: Dictionary) -> void:
	r.closed = true
	var ch := int(camp.data.ch)
	for id: String in IDS:
		var x: Dictionary = camp.data.rivals[id]
		if int(x.bone) != int(r.bones[id]): x.bone = int(r.bones[id]); x.since = ch
		if id == r.kept and x.secret == "due": x.secret = "kept"; x.told = ch
		elif id in r.settled and x.secret == "" and not x.done: x.secret = "due"

## what shouting a name does to the bone between you and the man on the wing
static func shout_bone(camp: Campaign, who: String, earned: String, k: String) -> int:
	if earned == who: return 0 if k == who or int(camp.data.rivals[who].bone) < 0 else -1
	return 1 if k != "menon" and _step(_bones(camp), _done(camp), who, 1) else 0

## your own name over his day when you owe him already, or over a promise. Nobody stops you. The debt stands (or comes back), and
## the army goes into the next battle COST morale down for it
static func breaks_word(camp: Campaign, who: String, earned: String, k: String, promised := false) -> bool:
	return k == "menon" and (promised or earned == who and int(camp.data.rivals[who].bone) < 0)

static func shout_words(camp: Campaign, who: String, earned: String, k: String, promised := false, last := false) -> String:
	if last: return "It settles nothing yet. Everybody here will remember it."
	var more := int(camp.data.ch) + 1 < Campaign.CHAPTERS.size()
	var full := int(Campaign.CHAPTERS[int(camp.data.ch) + 1].slots) + (1 if "t5" in camp.data.hero.skills else 0) if more else 0
	var out := ""
	if not more: out = "The wreath goes to you." if k == "menon" else "The wreath goes to him."
	elif k == "menon": out = "You pick the road and march with %d companies in place of %d." % [full, full - 1]
	else: out = "He picks the %s road, and his friends take one of your places." % ("long" if k in WHY_LONG else "short")
	if breaks_word(camp, who, earned, k, promised):
		return out + (" You promised Ptolemy, so you'll owe him one" if promised else " You'll still owe %s" % NAMES[who]) + ", and your army starts the next battle %d morale down." % COST
	if promised: return out + " You gave him your word."
	var s := shout_bone(camp, who, earned, k)
	var had := int(camp.data.rivals[who].bone)
	var n: String = NAMES[who]
	if s < 0: out += " You'll owe %s one." % n if had == 0 else " Then you and %s are square." % n
	elif s > 0: out += " He'll owe you one." if had == 0 else " Then you and %s are square." % n
	elif earned == "menon" and k != "menon": out += " He owes you one already." if had > 0 else " He's done with favours, so it buys nothing." if camp.data.rivals[who].done else " You hold %d debts, so it buys nothing." % DEBTS
	return out

## you shout a name. It puts the wreath on him until the next time. Returns {who, earned, his, mine, says}
static func judge(camp: Campaign, b: Battle, k: String) -> Dictionary:
	var page := settle(camp, b)
	if not page.on: return {}
	var r := of(b)
	if r.judged != "": return r.get("out", {})
	if not page.options.any(func(o: Dictionary) -> bool: return o.k == k): k = page.options[0].k
	r.judged = k
	if page.final:
		# the wreath for the day goes to whoever earned it. The one name left to shout is the other one
		_wreath(camp, page.earned, _best(b, page.earned))
		camp.data.heir_said = k
	else:
		if breaks_word(camp, r.who, page.earned, k, page.promised): _break_word(camp, "ptolemy" if page.promised else r.who, page.promised)
		elif not page.promised: _campaign_step(camp, r.who, shout_bone(camp, r.who, page.earned, k))
		_wreath(camp, k, _best(b, k))
	r.out = {"who": k, "earned": page.earned, "his": page.his, "mine": page.mine, "says": page.says}
	return r.out

static func _break_word(camp: Campaign, id: String, promise: bool) -> void:
	var x: Dictionary = camp.data.rivals[id]
	x.broke.append(int(camp.data.ch))
	if int(x.bone) >= 0: x.since = int(camp.data.ch)
	x.bone = -1
	camp.data.word = {"ch": int(camp.data.ch) + 1, "id": id, "promise": promise}

## how many companies he broke today, for the reason in the standing
static func _best(b: Battle, id: String) -> int:
	if not on(b) or (id != "menon" and id != of(b).who): return 0
	return b.units.filter(func(u: Unit) -> bool: return u.side == "A" and (u.wing == "" and not u.king if id == "menon" else his(b, u))).reduce(func(n: int, u: Unit) -> int: return n + u.kills, 0)

static func _wreath(camp: Campaign, id: String, n: int) -> void:
	var l: Array = camp.data.menon_wreaths if id == "menon" else camp.data.rivals[id].wreaths
	l.append({"ch": int(camp.data.ch), "why": _why(id, int(camp.data.ch), n)})
	camp.data.wears = id

const PLACES := ["on the beach", "at Eryx", "at the Halycus", "at Lilybaeum", "at Cape Hermaeum", "at the White Tunis", "at Carthage", "at the Caudine Forks", "at Luceria", "under Vesuvius", "outside Rome"]

static func _why(_id: String, ch: int, n: int) -> String:
	var where: String = PLACES[clampi(ch, 0, PLACES.size() - 1)]
	return "Broke %s %s" % [Company._num(n), where] if n > 0 else "His name was shouted %s" % where

## the name the king would give at the end: most wreaths, and the man wearing it when there are two. `plus` has just earned one
static func heir(camp: Campaign, plus := "") -> String:
	var wears: String = plus if plus != "" else camp.data.wears
	var best := ""
	var bn := -1
	for id: String in ["menon"] + IDS:
		var n := wreaths(camp, id) + (1 if id == plus else 0)
		if n > bn or (n == bn and id == wears): bn = n; best = id
	return best

## a battle is over and won, whoever was asked about it. If nobody shouted, it's the man you promised or the man who earned it. A battle
## with no marshal in it is Menon's
static func close(camp: Campaign, b: Battle) -> Dictionary:
	if not in_games(camp): return {}
	if on(b): return judge(camp, b, of(b).judged if of(b).judged != "" else "ptolemy" if of(b).promise else settle(camp, b).says)
	_wreath(camp, "menon", b.units.filter(func(u: Unit) -> bool: return yours(u)).reduce(func(n: int, u: Unit) -> int: return n + u.kills, 0))
	return {"who": "menon", "earned": "menon", "his": 0, "mine": 0, "says": "menon"}

## for the summary
static func report(j: Dictionary) -> String:
	if j.is_empty() or (j.his == 0 and j.mine == 0): return ""
	var h: String = "You" if j.earned == "menon" else NAMES[j.earned]
	var top := maxi(j.his, j.mine)
	var out := "%s earned the day, %d %s to %d." % [h, top, "leaf" if top == 1 else "leaves", mini(j.his, j.mine)]
	if j.his == j.mine: out = "It was level at %d, and %s because %s the wreath." % [top, "the day is yours" if j.earned == "menon" else "the day is %s" % whose(j.earned), "you wore" if j.earned == "menon" else "you didn't wear"]
	return out + (" They shouted his name." if j.who == j.earned and j.who != "menon" else " They shouted your name." if j.who == "menon" else " They shouted %s name." % whose(j.who))

## the army got away from a lost field: the man on the wing took it off, and the credit with it (Retreat)
static func retreat(camp: Campaign, b: Battle) -> String:
	if not in_games(camp): return ""
	var who := "perdiccas"
	if on(b):
		if not of(b).closed: _write(camp, of(b))
		who = of(b).who
		of(b).judged = who
	camp.data.rivals[who].wreaths.append({"ch": int(camp.data.ch), "why": "Got the army away %s" % PLACES[int(camp.data.ch)]})
	camp.data.wears = who
	return who

# ------------------------------------------------------------------ the bot's part

## the evening: agree to every favour, keep every secret
static func bot_evening(camp: Campaign) -> void:
	var s := secret(camp)
	if s != "": hear(camp, s, true)
	answer(camp, true)

## whose name the bot shouts. "mine" is always your own, whatever it costs. way: "" (whoever earned it, but it gives its own day away when no road comes next, they're
## square and it holds fewer than two debts), "mine", "his"
static func bot_shout(camp: Campaign, b: Battle, way := "") -> String:
	var p := settle(camp, b)
	if not p.on or p.final: return p.get("says", "menon")
	if way == "mine": return "menon"
	if p.promised: return "ptolemy"
	if way == "his": return p.who
	var next: String = Campaign.CHAPTERS[int(camp.data.ch) + 1].id if int(camp.data.ch) + 1 < Campaign.CHAPTERS.size() else ""
	if p.earned == "menon" and not Roads.asks(next) and int(camp.data.rivals[p.who].bone) == 0 and _held(_bones(camp)) < DEBTS: return p.who
	return p.earned

const SAVES := 45.0
const HELPS := 25.0           ## and a blow that only softens somebody who is killing his men
const STEALS := 40.0
const LEAVES := 20.0          ## one he is likely to break by himself
const SETS := 12.0            ## and one he is going for, struck first
static var _aims := []        ## [the battle, the turn, {unit id: will he break them}]: what he was going for when the bot last looked

## the bot looks where his lines point before each order it gives (Bot)
static func look(b: Battle) -> void:
	var out := {}
	if on(b): for x: Dictionary in RivalMind.plan(b).values(): if x.strike >= 0: out[x.strike] = finisher(b, b.unit_by_id(x.strike)) > 0
	_aims = [b.get_instance_id(), b.turn, out]

## what the marshal's part in it is worth to a bot choosing a blow
static func worth(b: Battle, u: Unit, t: Unit, f: Dictionary) -> float:
	if not on(b) or not yours(u) or b.phase != "player": return 0.0
	var proud: bool = t.boss == "" and Army.bar(b)[0] >= 50
	var aims: Dictionary = _aims[2] if _aims.size() and _aims[0] == b.get_instance_id() and _aims[1] == b.turn else {}
	var his_kill := -LEAVES if proud and aims.get(t.id, false) else 0.0
	if f.ground == "back" and touches(b, t) == "save": return SAVES
	if f.kill_p < 0.3 and not may_break(b, u, t, f): return HELPS if touches(b, t) == "save" else his_kill if his_kill < 0.0 else SETS if aims.has(t.id) else 0.0
	match touches(b, t):
		"save": return SAVES
		"theft": return -STEALS if proud else 0.0
	return his_kill
