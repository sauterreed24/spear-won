class_name Campaign
extends RefCounted
## The story campaign between battles: Menon, the companies, money, flags from choices, supplies.
## Saved as JSON with the same field names as the web build's CAMP (key spearwon-tactics-v1), so an old
## save can be carried across. New fields get defaults; nothing is ever renamed.

const SAVE_PATH := "user://spearwon-tactics-v1.json"

var data: Dictionary = {}

const CHAPTERS := [
	{"id": "beach", "n": "The Beach at Lilybaeum", "date": "Summer 322 BC · dawn", "tod": "dawn", "slots": 5, "par": 8},
	{"id": "eryx", "n": "The Mountain of Eryx", "date": "Summer 322 BC · midday", "tod": "day", "slots": 6, "par": 8},
	{"id": "halycus", "n": "The River Halycus", "date": "Autumn 322 BC · dusk, river mist", "tod": "dusk", "slots": 7, "par": 9, "wx": "mist"},
	{"id": "lily", "n": "The Walls of Lilybaeum", "date": "Autumn 322 BC · night", "tod": "night", "slots": 9, "par": 12},
	{"id": "landing", "n": "The Landing at Cape Hermaeum", "date": "Spring 321 BC · dawn, sea mist", "tod": "dawn", "slots": 9, "par": 10, "act": 2, "wx": "mist"},
	{"id": "tunis", "n": "The White Tunis", "date": "Spring 321 BC · midday", "tod": "day", "slots": 10, "par": 11, "act": 2},
	{"id": "byrsa", "n": "The Walls of Carthage", "date": "Summer 321 BC · dusk, a storm off the sea", "tod": "dusk", "slots": 10, "par": 14, "act": 2, "wx": "storm"},
	{"id": "forks", "n": "The Caudine Forks", "date": "Autumn 321 BC · morning, mist on the hills", "tod": "day", "slots": 10, "par": 11, "act": 3, "wx": "mist"},
	{"id": "luceria", "n": "Luceria", "date": "Summer 320 BC · noon", "tod": "day", "slots": 10, "par": 11, "act": 3},
	{"id": "vesuvius", "n": "Under Vesuvius", "date": "Autumn 320 BC · late in the day", "tod": "dusk", "slots": 10, "par": 10, "act": 3},
	{"id": "rome", "n": "Rome", "date": "Late winter, 319 BC · first light", "tod": "dawn", "slots": 10, "par": 12, "act": 3},
]

static func rec(t: String, lvl: int, o: Dictionary = {}) -> Dictionary:
	var d := DB.unit(t)
	var L := lvl - 1
	var r := {"uid": _uid(), "t": t, "lvl": lvl, "xp": 0, "hp": Battle.jround(float(d.hp) + L * 6), "atk": Battle.jround(float(d.atk) + L * 1.2),
		"def": Battle.jround(float(d.def) + L * 0.8), "kills": 0, "dep": true}
	r.merge(o, true)
	return r

static func _uid() -> String:
	const A := "abcdefghijklmnopqrstuvwxyz0123456789"
	var s := ""
	for i in 6: s += A[randi() % A.length()]
	return s

static func create(hero_name: String = "Menon") -> Campaign:
	var c := Campaign.new()
	c.data = {"v": 1, "ch": 0, "flags": {}, "talents": 150, "unlocked": ["hypaspist", "phalanx", "agrianian", "archer"],
		"hero": {"lvl": 1, "xp": 0, "hp": 100, "atk": 26, "def": 18, "skills": [], "sp": 1},
		"roster": [rec("hypaspist", 2, {"name": "Hypaspists of the Line"}), rec("hypaspist", 1), rec("phalanx", 2), rec("agrianian", 1), rec("archer", 1)],
		"log": [], "name": hero_name, "sup": {"kit": 2, "wine": 1, "pitch": 0}, "fails": {}, "stars": {}, "dead": [], "king": King.fresh()}
	Rivals.join_campaign(c.data)
	_later(c.data)
	c.muster()
	return c

## every company has a captain
func muster() -> void: Company.muster(data.roster, data.get("dead", []) + Retreat.away(self), int(data.ch))

## what the captains and a retreat leave behind them (Captains, Retreat)
static func _later(d: Dictionary) -> void:
	Captains.tidy(d)
	Retreat.tidy(d)

## fill in fields that older saves don't have
func upgrade() -> void:
	var defaults := {"v": 1, "ch": 0, "flags": {}, "talents": 0, "unlocked": [], "roster": [], "log": [], "name": "Menon",
		"sup": {"kit": 2, "wine": 1, "pitch": 0}, "fails": {}, "stars": {}, "dead": [], "ask": {}}
	for k in defaults:
		if not data.has(k) or data[k] == null: data[k] = defaults[k]
	if not data.has("hero"): data.hero = {"lvl": 1, "xp": 0, "hp": 100, "atk": 26, "def": 18, "skills": [], "sp": 1}
	for k in ["skills"]:
		if not data.hero.has(k): data.hero[k] = []
	if not data.hero.has("sp"): data.hero.sp = 0
	for r in data.roster:
		if not r.has("uid"): r.uid = _uid()
		if not r.has("dep"): r.dep = true
		if not r.has("kills"): r.kills = 0
	# JSON gives floats; the rules want whole numbers
	data.ch = int(data.ch); data.talents = int(data.talents)
	for k in ["lvl", "xp", "hp", "atk", "def", "sp"]: data.hero[k] = int(data.hero[k])
	for r in data.roster:
		for k in ["lvl", "xp", "hp", "atk", "def", "kills", "short"]:
			if r.has(k): r[k] = int(r[k])
	for k in data.sup: data.sup[k] = int(data.sup[k])
	# a campaign that was over when Carthage was the end of it: they've had the crossing to mend in, like everybody else's
	if data.ch == 7 and int(data.get("mended", 0)) < 7: mend()
	King.of(self)
	Pursuit.wake(self)
	Rivals.join_campaign(data, true)
	_later(data)
	muster()

func to_json() -> String: return JSON.stringify(data)

static func from_json(s: String) -> Campaign:
	var parsed = JSON.parse_string(s)
	if not parsed is Dictionary: return null
	var c := Campaign.new()
	c.data = parsed
	c.upgrade()
	return c

func save(path: String = SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f: return false
	f.store_string(to_json())
	return true

static func load_from(path: String = SAVE_PATH) -> Campaign:
	if not FileAccess.file_exists(path): return null
	var f := FileAccess.open(path, FileAccess.READ)
	return from_json(f.get_as_text()) if f else null

func chapter_meta() -> Dictionary:
	return CHAPTERS[clampi(int(data.ch), 0, CHAPTERS.size() - 1)]

func fails_here() -> int:
	return int(data.fails.get(chapter_meta().id, 0))

func flag(k: String) -> bool: return bool(data.flags.get(k, false))

## write a battle's experience back into the roster (src/60-modes.js onBattleEnd)
func absorb(b: Battle) -> void:
	# companies that stayed in camp are back at full strength
	for r in data.roster: if not r.get("dep", true): r.short = 0
	for u in b.units:
		if u.hero and u.side == "A" and u.rec == data.hero:
			data.hero.lvl = u.lvl; data.hero.xp = u.xp; data.hero.hp = u.maxhp
			data.hero.atk = u.atk - (3 if b.has_skill("v1") else 0); data.hero.def = u.def - (3 if b.has_skill("v1") else 0)
			data.hero.sp = b.sp
		elif u.rec is Dictionary and not u.hero:
			var r: Dictionary = u.rec
			Company.note(r, b.chapter, Company.battle_line(u))
			if u.alive() or u.hid or (u.gone and u.hp > 0):      # (men still on the ropes at Lilybaeum when it was won, and any who were relieved and walked off)
				r.lvl = u.lvl; r.xp = u.xp; r.hp = u.maxhp; r.atk = u.atk; r.def = u.def; r.kills = u.kills
				r.short = roundi((u.maxhp - u.hp) * (1.0 - (0.75 if b.has_skill("t7") else Company.BACK)))
			else:
				r.lvl = maxi(1, u.lvl - 1); r.xp = 0; r.fallen = int(r.get("fallen", 0)) + 1
				r.short = roundi(int(r.hp) * Company.BROKEN)
				if u.cap_fell:
					data.dead.append({"n": r.cap.n, "from": r.cap.from, "s": r.cap.s, "t": r.t, "of": r.get("name", DB.unit(r.t).n), "ch": b.chapter})
					Company.note(r, b.chapter, "Captain %s was killed." % Company.title(r))
					r.erase("cap")
					muster()
					Company.note(r, b.chapter, "%s took over the company." % Company.title(r))

## you killed the prisoners at the Forks: no town in Italy will find you men or sell you anything while Rome stands
func shut_out() -> bool: return flag("forksKilled") and int(data.ch) >= 8

## what new men for this company cost, or 0 when it needs none or there are none to be had
func fill_cost(r: Dictionary) -> int: return 0 if shut_out() else Company.fill_cost(r)

## new men for every company that marches, best companies first, as far as the money goes. Returns what it cost
func fill_all() -> int:
	var spent := 0
	for r in data.roster:
		var c := fill_cost(r)
		if not r.get("dep", true) or c <= 0 or c > int(data.talents): continue
		data.talents = int(data.talents) - c
		spent += c
		Company.fill(r)
	return spent

func fill_all_cost() -> int:
	var n := 0
	for r in data.roster: if r.get("dep", true): n += fill_cost(r)
	return n

func gain_xp_hero(n: int) -> void:
	var H: Dictionary = data.hero
	H.xp += n
	while H.xp >= 100:
		H.xp -= 100; H.lvl += 1; H.hp += 6; H.atk += 2; H.def += 1; H.sp += 1

# ------------------------------------------------------------------ the camp between battles (src/60-modes.js openCamp)

const SUP_MAX := 8

## how many companies may march into the next battle
func slots() -> int:
	var meta: Dictionary = CHAPTERS[clampi(int(data.ch), 0, CHAPTERS.size() - 1)]
	return int(meta.slots) + (1 if "t5" in data.hero.skills else 0) - Rivals.takes(self)

func deployed() -> int:
	var n := 0
	for r in data.roster:
		if r.get("dep", true): n += 1
	return n

func recruit_cost(k: String) -> int:
	return roundi(float(DB.unit(k).get("cost", 100)) * (0.85 if "t3" in data.hero.skills else 1.0))

func can_recruit(k: String) -> bool:
	return k in data.unlocked and int(data.talents) >= recruit_cost(k)

func recruit(k: String) -> Dictionary:
	if not can_recruit(k): return {}
	data.talents = int(data.talents) - recruit_cost(k)
	var r := rec(k, 1, {"dep": deployed() < slots()})
	data.roster.append(r)
	muster()
	return r

## march or rest a company; returns false when the line is full
func toggle_dep(r: Dictionary) -> bool:
	if not r.get("dep", true) and deployed() >= slots(): return false
	r.dep = not r.get("dep", true)
	return true

func promotions(r: Dictionary) -> Array:
	var d := DB.unit(r.t)
	if int(r.lvl) < 5 or not d.get("promo"): return []
	return d.promo

func promote(r: Dictionary, p: String) -> void:
	var a := DB.unit(r.t)
	var b := DB.unit(p)
	r.t = p
	r.hp = int(r.hp) + int(b.hp) - int(a.hp); r.atk = int(r.atk) + int(b.atk) - int(a.atk); r.def = int(r.def) + int(b.def) - int(a.def)
	if r.get("name", a.n) == a.n: r.name = b.n

const RETRAIN := 60       ## in the war chest's units: 600 drachmae

## how many doctrines a company may know at its level, and whether it is owed one
static func drills_due(r: Dictionary) -> bool:
	var n := 0
	for lv in DB.data().trait_levels: if int(r.lvl) >= int(lv): n += 1
	return r.get("tr", []).size() < n

## teach a doctrine in camp: free when the level is there and the pair untouched, for a price when it replaces its rival
func teach(r: Dictionary, tier: int, k: String) -> bool:
	var pair: Array = DB.drills(DB.unit(r.t).cls)[tier]
	if not k in pair or int(r.lvl) < int(DB.data().trait_levels[tier]): return false
	if not r.has("tr"): r.tr = []
	if k in r.tr: return false
	for o in pair:
		if not o in r.tr: continue
		if int(data.talents) < RETRAIN: return false
		data.talents = int(data.talents) - RETRAIN
		r.tr[r.tr.find(o)] = k
		return true
	# a company that learned at random in an older save has no room for a third choice at this level
	if not drills_due(r): return false
	r.tr.append(k)
	return true

func sup_count() -> int:
	var n := 0
	for k in data.sup: n += int(data.sup[k])
	return n

func can_buy_sup(k: String) -> bool:
	return not shut_out() and sup_count() < SUP_MAX and int(data.talents) >= sup_cost(k)

func buy_sup(k: String) -> bool:
	if not can_buy_sup(k): return false
	data.talents = int(data.talents) - sup_cost(k)
	data.sup[k] = int(data.sup.get(k, 0)) + 1
	return true

func can_learn(k: String) -> bool: return int(data.hero.sp) > 0 and DB.skill_open(k, data.hero.skills)

func learn(k: String) -> bool:
	if not can_learn(k): return false
	data.hero.skills.append(k)
	data.hero.sp = int(data.hero.sp) - 1
	return true

## hand every point back, to be spent again: free in camp, so no choice is a trap
func unlearn_all() -> void:
	data.hero.sp = int(data.hero.sp) + data.hero.skills.size()
	data.hero.skills = []

func sup_cost(k: String) -> int:
	return roundi(int(DB.data().supplies[k].cost) * (0.67 if "t2" in data.hero.skills else 1.0))

## the companies we lost, for the page after a battle. Yours are told apart from the marshal's and the allies', because only yours
## count for bringing everybody home
static func losses(b: Battle) -> String:
	var theirs := b.lost - b.lost_own
	return "You lost [b]%s[/b] of your own companies%s." % [b.lost_own if b.lost_own else "none", "" if theirs <= 0 else " and [b]%d[/b] of your allies'" % theirs]

## after a won battle: pay, honours (a quick win and an army brought home whole), spoils, the next chapter.
## `res` is what the scenario's choose() returned. Returns a summary for the victory screen.
func win_battle(b: Battle, res: Dictionary, rng_pick: float = randf()) -> Dictionary:
	absorb(b)
	# a page to shout from comes before this (Rivals.settle and judge). Without one, whoever earned the day is shouted
	var judged := Rivals.close(self, b)
	King.settle(self, b)
	var after := Pursuit.settle(self, b)
	var meta := chapter_meta()
	Tablet.keep(self, b)
	var pay := roundi(float(res.get("talents", 0)) * (1.2 if "t1" in data.hero.skills else 1.0))
	data.talents = int(data.talents) + pay
	for k in res.get("unlock", []):
		if not k in data.unlocked: data.unlocked.append(k)
	if str(res.get("log", "")) != "": data.log.append(res.log)
	gain_xp_hero(40)
	var swift := b.turn <= int(meta.get("par", 99))
	var whole := b.lost_own <= 0
	data.talents = int(data.talents) + (50 if swift else 0) + (50 if whole else 0)
	data.stars[meta.id] = maxi(int(data.stars.get(meta.id, 0)), (1 if swift else 0) + (1 if whole else 0))
	var spoils := []
	var second := "" if rng_pick >= 0.55 else ("wine" if rng_pick < 0.275 else "pitch")
	for k in ["kit", second]:
		if k != "" and sup_count() < SUP_MAX:
			data.sup[k] = int(data.sup.get(k, 0)) + 1
			spoils.append(DB.data().supplies[k].n)
	var out := {"pay": pay, "swift": swift, "whole": whole, "par": int(meta.get("par", 99)), "turns": b.turn, "losses": losses(b), "spoils": spoils,
		"unlock": res.get("unlock", []), "log": res.get("log", ""), "act_end": res.get("act_end", false), "final": res.get("final", false), "id": meta.id, "act": int(meta.get("act", 1)), "chapter": meta.n, "ask": Asks.settle(self, b), "pursuit": after, "judged": judged, "captains": Captains.settle(self, b)}
	data.ch = int(data.ch) + 1
	Rivals.trim(self)
	Retreat.evening(self)
	# a winter in Sicily between the acts, or the crossing to Italy: everyone who can come back has
	if out.act_end: mend()
	return out

func mend() -> void:
	for r: Dictionary in data.roster: r.short = 0
	data.mended = int(data.ch)

## a sensible player's spending in camp, for the bot campaign (test/bot.js botCamp)
func bot_camp() -> void:
	var H: Dictionary = data.hero
	for k in ["c1", "v1", "c2", "c4", "v2", "s1", "c3", "c6", "s2", "v4", "c5", "v5", "s3", "s5", "t1", "t3", "t7", "t4", "t5"]:
		if int(H.sp) <= 0: break
		learn(k)
	for r in data.roster:
		var p := promotions(r)
		if p.size(): promote(r, p[0])
		for i in DB.drills(DB.unit(r.t).cls).size(): if drills_due(r): teach(r, i, DB.drills(DB.unit(r.t).cls)[i][0])
	var s := slots()
	for g in 6:
		if data.roster.size() >= s: break
		var pick := ""
		for k in ["companion", "hypaspist", "archer", "phalanx", "elymian", "prodromoi", "agrianian"]:
			if can_recruit(k): pick = k; break
		if pick == "": break
		recruit(pick)
	data.roster.sort_custom(func(a, b2): return int(a.lvl) > int(b2.lvl))
	for i in data.roster.size(): data.roster[i].dep = i < s
	Rivals.bot_evening(self)
	Asks.answer(self, true)
	fill_all()
	if Retreat.bot_evening(self): fill_all()
	for k in ["kit", "kit", "wine", "kit", "pitch", "kit"]:
		if sup_count() >= SUP_MAX or int(data.talents) < sup_cost(k) + 100: break
		buy_sup(k)
