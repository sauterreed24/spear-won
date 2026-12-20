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
	{"id": "landing", "n": "The Landing at Cape Hermaeum", "date": "Spring 321 BC · dawn, sea mist", "tod": "dawn", "slots": 9, "par": 12},
	{"id": "tunis", "n": "The White Tunis", "date": "Spring 321 BC · midday", "tod": "day", "slots": 10, "par": 12},
	{"id": "byrsa", "n": "The Walls of Carthage", "date": "Summer 321 BC · dusk, storm", "tod": "dusk", "slots": 11, "par": 14, "wx": "storm"},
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
		"log": [], "name": hero_name, "sup": {"kit": 2, "wine": 1, "pitch": 0}, "fails": {}, "stars": {}}
	return c

## fill in fields that older saves don't have
func upgrade() -> void:
	var defaults := {"v": 1, "ch": 0, "flags": {}, "talents": 0, "unlocked": [], "roster": [], "log": [], "name": "Menon",
		"sup": {"kit": 2, "wine": 1, "pitch": 0}, "fails": {}, "stars": {}}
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
		for k in ["lvl", "xp", "hp", "atk", "def", "kills"]:
			if r.has(k): r[k] = int(r[k])
	for k in data.sup: data.sup[k] = int(data.sup[k])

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
	for u in b.units:
		if u.hero and u.side == "A" and u.rec == data.hero:
			data.hero.lvl = u.lvl; data.hero.xp = u.xp; data.hero.hp = u.maxhp
			data.hero.atk = u.atk - (3 if b.has_skill("v1") else 0); data.hero.def = u.def - (3 if b.has_skill("v1") else 0)
			data.hero.sp = b.sp
		elif u.rec is Dictionary and not u.hero:
			var r: Dictionary = u.rec
			if u.alive():
				r.lvl = u.lvl; r.xp = u.xp; r.hp = u.maxhp; r.atk = u.atk; r.def = u.def; r.kills = u.kills
			else:
				r.lvl = maxi(1, u.lvl - 1); r.xp = 0; r.fallen = int(r.get("fallen", 0)) + 1

func gain_xp_hero(n: int) -> void:
	var H: Dictionary = data.hero
	H.xp += n
	while H.xp >= 100:
		H.xp -= 100; H.lvl += 1; H.hp += 6; H.atk += 2; H.def += 1; H.sp += 1
