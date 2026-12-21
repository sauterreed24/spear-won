class_name Duel
extends RefCounted
## Menon against an enemy general, three rounds of strike, feint and guard (src/79-duels.js, src/80-input.js).
## Each stance beats one other: strike beats feint, feint beats guard, guard beats strike. The general shows a
## tell that is honest most of the time; a point of momentum buys a sure read. Every general also has a habit,
## and once you have fought him the game tells you what it is. What you have learned is kept across campaigns.

const STANCES := ["strike", "feint", "guard"]
const BEATS := {"strike": "feint", "feint": "guard", "guard": "strike"}     ## each stance beats the one it names
const BEATER := {"feint": "strike", "guard": "feint", "strike": "guard"}    ## the stance that beats the one named
const HABIT_K := 0.7                                                        ## how often a habit wins over the moment
const SAVE := "user://duels.json"

const HABIT := {
	"bostar": ["stubborn", "If a move works for Bostar, he does it again."],
	"ailymas": ["restless", "Ailymas never makes the same move twice in a row."],
	"entellos": ["cautious", "Entellos starts behind his shield and goes back to it when he's hurt."],
	"gisgo": ["bold", "Gisgo strikes first and keeps striking while he's the fresher man."],
	"hamilcar": ["vengeful", "Hurt Hamilcar and next round he picks the move that beats yours."],
	"hanno": ["bold", "Hanno attacks first and keeps attacking while he's ahead."],
	"bomilcar": ["restless", "Bomilcar won't make the same move twice in a row."],
	"naravas": ["restless", "Naravas rarely makes the same move twice in a row."],
	"hasdrubal": ["vengeful", "Hit Hasdrubal and he answers with the move that beats yours."],
	"sosistratus": ["cautious", "Sosistratus opens on guard. Hurt him and he goes back to it."],
	"ptolemy": ["vengeful", "Hurt Ptolemy and he uses the move that beats yours next round."],
	"postumius": ["stubborn", "Sp. Postumius fights by the drill book. If a move works, he repeats it."]}

const MEET := {
	"bostar": "A file leader, come to fight a captain of the Sacred Band. All right. Come on.",
	"ailymas": "You walked all the way up here to fight a man on a horse?",
	"entellos": "I was breaking jaws in the boxing ring before you were born, boy.",
	"gisgo": "Get off the road, Macedonian, or go under the wheels.",
	"hamilcar": "So you're the one who keeps taking my towns. I wanted a look at you.",
	"hanno": "Mind the tusks, Macedonian. This elephant has killed better men than you.",
	"bomilcar": "The Council wants your head. I'd like to keep mine, so here we are.",
	"naravas": "They told me Macedonians were slow. Let's see.",
	"hasdrubal": "I am Hasdrubal, and this is my city. Come and take it from me.",
	"sosistratus": "The Six Hundred run Syracuse. We don't take orders from a king's officer.",
	"postumius": "Rome doesn't bargain with invaders. Draw your sword."}

const CHALLENGE := ["{H} steps out of the line. \"You and me. Here.\"", "\"Let the armies watch, general.\"", "\"No more hiding behind your men.\""]

var b: Battle
var hero: Unit
var boss: Unit
var round := 0
var streak := 0
var stance := ""        ## the general's real stance this round
var tell := ""          ## the stance his tell shows
var sure := false       ## a read was bought this round
var boss_hp0 := 0.0     ## strength at the start of the duel, to judge who won it
var hero_hp0 := 0.0
var m := {"round": 0, "last": "", "held": false, "hurt": false, "you": "", "low": false, "ahead": false}

static var _seen: Dictionary = {}
static var _loaded := false

func _init(battle: Battle, h: Unit, g: Unit) -> void:
	b = battle; hero = h; boss = g
	boss_hp0 = g.hp; hero_hp0 = h.hp
	b.duel_used["%d:%d" % [g.id, g.ph]] = true

## Menon can call this general out: standing next to him, and not yet this phase of the fight
static func can_start(battle: Battle, h: Unit) -> Unit:
	if not h or not h.hero or h.side != "A" or h.acted: return null
	for n in battle.map.neighbors(battle.hex_of(h)):
		var o := battle.unit_at(n)
		if o and o.boss != "" and o.side != "A" and o.alive() and not battle.duel_used.has("%d:%d" % [o.id, o.ph]) and battle.boss_out(o): return o
	return null

## a general next to Menon who won't come out to him yet, because he is still commanding from behind his line
static func refused_by(battle: Battle, h: Unit) -> Unit:
	if not h or not h.hero or h.side != "A" or h.acted: return null
	for n in battle.map.neighbors(battle.hex_of(h)):
		var o := battle.unit_at(n)
		if o and o.boss != "" and o.side != "A" and o.alive() and not battle.boss_out(o): return o
	return null

# ------------------------------------------------------------------ what's learned, kept across campaigns

static func _load() -> void:
	if _loaded: return
	_loaded = true
	if FileAccess.file_exists(SAVE):
		var o = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if o is Dictionary and o.get("seen") is Dictionary: _seen = o.seen

static func known(k: String) -> bool:
	_load()
	return HABIT.has(k) and int(_seen.get(k, 0)) > 0

## returns true the first time this general is fought
static func learn(k: String) -> bool:
	_load()
	var first := int(_seen.get(k, 0)) == 0
	_seen[k] = int(_seen.get(k, 0)) + 1
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"seen": _seen}))
	return first

static func forget_all() -> void:
	_seen = {}; _loaded = true

func habit_text() -> String:
	if not HABIT.has(boss.boss): return ""
	return HABIT[boss.boss][1] if known(boss.boss) else "%s fights the same way every time. Duel him once and you'll see it." % boss.name

func meet_line() -> String:
	var w: String = b.scenario.meet_line(boss.boss) if b.scenario else ""
	return w if w != "" else MEET.get(boss.boss, "Come, then.")

# ------------------------------------------------------------------ a round

func _habit(m2: Dictionary) -> String:
	if not HABIT.has(boss.boss): return ""
	match HABIT[boss.boss][0]:
		"stubborn": return m2.last if m2.last != "" and m2.held else ""
		"restless":
			if m2.last == "": return ""
			var o := []
			for s in STANCES: if s != m2.last: o.append(s)
			return o[b.rng.randi() % o.size()]
		"vengeful": return BEATER[m2.you] if m2.hurt and m2.you != "" else ""
		"cautious": return "guard" if m2.round == 0 or m2.low else ""
		"bold": return "strike" if m2.round == 0 or m2.ahead else ""
	return ""

func pick_stance() -> String:
	var want := _habit(m)
	if want != "" and b.rng.randf() < HABIT_K: return want
	if b.rng.randf() < (0.45 if boss.hp / boss.maxhp < 0.4 else 0.33): return "guard"
	return STANCES[b.rng.randi() % 3]

func tell_text(s: String) -> String:
	return str(DB.boss(boss.boss).tells.get(s, ""))

## start a round: the general picks his stance and shows a tell. Returns false when the duel is over
func next_round() -> bool:
	if round >= 3 or not boss.alive() or hero.hp <= 1: return false
	m.round = round; m.low = boss.hp / boss.maxhp < 0.5; m.ahead = boss.hp / boss.maxhp > hero.hp / hero.maxhp
	stance = pick_stance()
	var acc := 0.9 if b.has_skill("v4") else 0.72 - float(DB.boss(boss.boss).get("deceive", 0.0)) * 0.4
	if b.rng.randf() < acc: tell = stance
	else:
		var o := []
		for s in STANCES: if s != stance: o.append(s)
		tell = o[b.rng.randi() % o.size()]
	sure = false
	return true

func can_read() -> bool: return b.mom >= 1 and not sure

## spend a point of momentum: the tell becomes the truth
func read() -> bool:
	if not can_read(): return false
	b.mom -= 1
	tell = stance
	sure = true
	return true

## Menon commits to a stance. Returns {kind: "hit"|"even"|"hurt", text, boss_dmg, hero_dmg}
## a duel can break a general but not finish him: below a fifth of his strength his guard closes the fight
## around him and he gives ground, so the battle still has to be won
const SPARE := 0.2

func _spare(d: int) -> int:
	return clampi(d, 0, maxi(0, int(floor(boss.hp - boss.maxhp * SPARE))))

func resolve(pick: String) -> Dictionary:
	m.last = stance; m.you = pick; m.held = BEATS[pick] != stance; m.hurt = BEATS[pick] == stance
	var out := {"boss_dmg": 0, "hero_dmg": 0, "you": pick, "him": stance}
	if BEATS[pick] == stance:
		streak += 1
		var d := Battle.jround(hero.atk * 1.5 * (1.3 if b.has_skill("v4") else 1.0) * (1.25 if streak > 1 else 1.0))
		out.kind = "hit"
		out.text = "Pressing the attack!" if streak > 1 else "Parried and struck!" if pick == "guard" else "Feint, then the blade!" if pick == "feint" else "Clean hit!"
		d = _spare(d)
		if d == 0: out.text = "He gives ground"
		out.boss_dmg = d
		b.apply_damage(boss, d, hero)
		b.gain_xp(hero, 20)
	elif pick == stance:
		streak = 0
		out.kind = "even"; out.text = "Steel on steel"
		out.boss_dmg = _spare(10); out.hero_dmg = 10
		b.apply_damage(boss, out.boss_dmg, hero)
		hero.hp = maxf(1.0, hero.hp - 10)
	else:
		streak = 0
		var d := Battle.jround(boss.atk * 1.1 * (0.6 + 0.4 * b.diff))
		out.kind = "hurt"; out.text = "You are wounded"
		out.hero_dmg = d
		hero.hp = maxf(1.0, hero.hp - d)
	round += 1
	return out

## the duel is done: Menon learns the general's habit, and if both stand, steps back to his own line
func finish() -> Dictionary:
	var learned := HABIT.has(boss.boss) and learn(boss.boss)
	if learned: b.log_chron("Learned in the duel. " + HABIT[boss.boss][1], "good")
	var broke := won()
	if broke: _waver()
	var back: Cell = null
	if boss.alive() and hero.alive():
		var bs := -1e9
		for n in b.map.neighbors(b.hex_of(hero)):
			if b.unit_at(n) or b.step_cost(hero, n) >= 99 or HexMap.dist(n, b.hex_of(boss)) <= 1: continue
			var s := HexMap.dist(n, b.hex_of(boss)) * 2.0
			for o in b.side_units("A"):
				if HexMap.dist(b.hex_of(o), n) <= 1: s += 1
			if s > bs: bs = s; back = n
		if back:
			var from := b.hex_of(hero)
			b.place_unit(hero, back)
			hero.facing = HexMap.dir_to(back, b.hex_of(boss))
			b.emit("move", {"id": hero.id, "path": [[from.q, from.r], [back.q, back.r]], "facing": hero.facing})
			b.text(hero, "Falls back", "warn")
	hero.acted = true
	b.check_boss_phases()
	b.after_action()
	return {"learned": learned, "fell_back": back != null, "broke": broke}

## Menon won the duel: the general lost a quarter of his strength, and more of it than Menon did
func won() -> bool:
	if not boss.alive() or not hero.alive(): return false
	var his := (boss_hp0 - boss.hp) / boss.maxhp
	return his >= 0.25 and his > (hero_hp0 - hero.hp) / hero.maxhp

## Beaten in front of his army: every company of his loses heart, most of all those around him
func _waver() -> void:
	var at := b.hex_of(boss)
	for o in b.units:
		if not o.alive() or o.side != boss.side or o == boss or o.routed: continue
		var near := HexMap.dist(b.hex_of(o), at) <= 2
		o.mor -= 30 if near else 15
		if o.mor <= 0 and not o.boss and not o.hero:
			o.mor = 0; o.routed = true
			b.emit("rout", {"id": o.id})
			b.log_chron("%s broke and ran" % o.name, "good")
	b.log_chron("%s gave ground to %s in front of his army. His line wavers." % [boss.name, hero.name], "gold")
	b.emit("banner", {"text": boss.name + " gives ground", "sub": "His army saw it. Their nerve is shaken.", "kind": "gold"})

## the bot's duel: trust the tell, buying a read when it can spare the momentum
func auto_pick() -> String:
	if b.mom >= 2: read()
	return BEATER[tell]
