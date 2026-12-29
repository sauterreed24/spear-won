class_name Company
## The people in a company: its captain, the losses it carries from one battle to the next, what it did in
## each, and the wreaths it was given. Kept in the company's campaign record:
##   cap {n, from, nat, s, since, dead}   the captain; `s` seeds his face
##   short    strength missing when it marches, filled with new men, by a rest, or by the winter
##   wr       [[chapter, what for]]   wreaths
##   hist     [[chapter, line]]       its record

## what a captain is like. Each is one plain effect, lost with him
const NATURES := {
	"bold": {"n": "Bold", "d": "+8% damage when they attack first."},
	"dogged": {"n": "Dogged", "d": "Take 14% less damage below half strength."},
	"watchful": {"n": "Watchful", "d": "Take 14% less damage from the flank and rear."},
	"tireless": {"n": "Tireless", "d": "Tire a quarter slower."},
	"loved": {"n": "Loved", "d": "Get back 5 morale every turn."},
	"grim": {"n": "Grim", "d": "Counter-attacks do 14% more damage."},
	"grudge": {"n": "Bears a grudge", "d": "+14% damage once one of your companies has been broken."},
	"horsemen": {"n": "Hates cavalry", "d": "+14% damage against anything mounted."},
	"teacher": {"n": "Good teacher", "d": "The company learns a quarter faster."}}

## names and home towns by where a company was raised
const FOLK := {
	"mac": [["Derdas", "Amyntas", "Nikanor", "Polemon", "Asandros", "Pausanias", "Theodoros", "Sirras", "Lagoras", "Simmias", "Krateuas", "Harpalion", "Balakros", "Machatas", "Timanthes", "Iolaos", "Menandros", "Koinos", "Philoxenos", "Demetrios"],
		["Pella", "Aigai", "Beroia", "Edessa", "Mieza", "Dion", "Elimeia", "Orestis", "Lynkos", "Amphipolis"]],
	"thr": [["Langaros", "Bithys", "Kotys", "Teres", "Sitas", "Dizas", "Mokas", "Skorylos", "Brasos", "Dentes"], ["the Strymon", "the Haimos", "the Nestos", "Paionia"]],
	"cre": [["Eurybotas", "Ombrion", "Brotachos", "Lasthenes", "Sosos", "Kydas", "Androkles", "Praxos", "Melanthios", "Tauron"], ["Gortyn", "Knossos", "Lyttos", "Kydonia", "Phaistos", "Polyrrhenia"]],
	"sic": [["Herakleidas", "Nikeratos", "Sosis", "Kallias", "Archias", "Hermon", "Philistos", "Xenias", "Artimon", "Phalakros"], ["Syracuse", "Gela", "Akragas", "Segesta", "Entella", "Leontini"]],
	"sam": [["Ovius", "Pacius", "Statius", "Novius", "Trebius", "Herius", "Minatus", "Gellius", "Staius", "Numerius"], ["Caudium", "Maleventum", "Bovianum", "Aesernia", "Saepinum", "Telesia"]],
	"ind": [["Chandaka", "Nandin", "Kapila", "Vasu", "Devadatta"], ["Taxila", "the Hydaspes", "Gandhara"]],
	"eng": [["Charias", "Aristion", "Kallikles", "Agesistratos", "Zopyros"], ["Pherai", "Larissa", "Krannon"]]}
const FOLK_OF := {"agrianian": "thr", "agrhunter": "thr", "prodromoi": "thr", "archer": "cre", "cretanmaster": "cre", "peltast": "sic", "syrcav": "sic", "hoplite": "sic",
	"elymian": "sic", "campanian": "sic", "samnite": "sam", "elephantM": "ind", "lithobolos": "eng"}
const HELM_OF := {"hypaspist": "phryg", "argyraspid": "phryg", "agema": "phryg", "phalanx": "cor", "asthetairoi": "cor", "companion": "boeot", "royalile": "boeot", "prodromoi": "boeot",
	"hoplite": "cor", "syrcav": "boeot", "elymian": "band", "campanian": "monte", "samnite": "monte", "elephantM": "wrap"}
const CRESTS := ["#9a74ff", "#eabd45", "#45c0e0", "#a6c450", "#e0475a", "#efe2c6"]

## half the wounded are back with their company by the next battle
const BACK := 0.5
## a broken company comes home with this much of its strength missing
const BROKEN := 0.55
const CAP_DIES := 0.34

# ------------------------------------------------------------------ captains

static func captain(r: Dictionary, taken: Array, since: int) -> Dictionary:
	var g := RandomNumberGenerator.new()
	g.seed = hash("%s/%d" % [r.get("uid", ""), r.get("hist", []).size()])
	var folk: Array = FOLK[FOLK_OF.get(r.t, "mac")]
	var names: Array = folk[0].filter(func(n: String) -> bool: return not n in taken)
	if names.is_empty(): names = folk[0]
	return {"n": names[g.randi() % names.size()], "from": folk[1][g.randi() % folk[1].size()],
		"nat": NATURES.keys()[g.randi() % NATURES.size()], "s": g.randi() % 100000, "since": since}

## see that every company has a captain and no two share a name
static func muster(roster: Array, dead: Array, ch: int) -> void:
	var taken := dead.map(func(d: Dictionary) -> String: return d.n)
	for r: Dictionary in roster: if r.get("cap") is Dictionary: taken.append(r.cap.n)
	for r: Dictionary in roster:
		if r.get("cap") is Dictionary: continue
		r.cap = captain(r, taken, ch)
		taken.append(r.cap.n)

static func title(r: Dictionary) -> String: return "%s of %s" % [r.cap.n, r.cap.from]

## the captain's portrait, as an id Portraits can draw
static func face(r: Dictionary) -> String: return face_of(r.cap, r.t)

static func face_of(cap: Dictionary, t: String) -> String:
	var s := int(cap.s)
	var age := [0, 1, 1, 2][s % 4] as int
	var beard := [0, 0, 1, 2][(s / 4) % 4] as int if age == 0 else [0, 1, 2, 2][(s / 4) % 4] as int
	return "cap|%s|%d|%d|%d|%s|%d" % [HELM_OF.get(t, "cap"), beard, age, (s / 16) % 2, CRESTS[(s / 32) % CRESTS.size()], (s / 200) % 3]

# ------------------------------------------------------------------ strength carried between battles

static func short(r: Dictionary) -> int: return int(r.get("short", 0))

## the price of new men to fill a company, in the war chest's own units
static func fill_cost(r: Dictionary) -> int:
	if short(r) <= 0: return 0
	var c := float(DB.unit(r.t).get("cost", 0))
	if c <= 0: c = 170.0
	return maxi(1, ceili(c * 0.4 * short(r) / float(r.hp)))

## experience a company loses by taking new men in
static func fill_xp(r: Dictionary) -> int:
	return mini(int(r.get("xp", 0)), roundi(60.0 * short(r) / float(r.hp)))

static func fill(r: Dictionary) -> void:
	r.xp = int(r.get("xp", 0)) - fill_xp(r)
	r.short = 0

# ------------------------------------------------------------------ what a company did

static func feat(u: Unit, k: String, n := 1.0) -> void:
	if u and u.side == "A" and not u.hero and u.rec is Dictionary: u.feats[k] = float(u.feats.get(k, 0)) + n

static func _num(n: int) -> String: return ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"][n] if n <= 10 else str(n)

## everything a company could be praised for: [[score, kind, words, gift]]
static func feats_of(u: Unit) -> Array:
	var f := u.feats
	var out := []
	var kills := int(f.get("kills", 0))
	var stood := int(f.get("stood", 0))
	var flank := int(f.get("flank", 0))
	if u.st_boss != "": out.append([100.0, "boss", "Brought down %s." % u.st_boss, {"atk": 3}])
	if f.has("gate"): out.append([60.0, "gate", "Broke open the gate.", {"atk": 2}])
	if kills: out.append([25.0 * kills, "kills", "Broke %s enemy compan%s." % [_num(kills), "y" if kills == 1 else "ies"], {"atk": 2}])
	if stood >= 3: out.append([9.0 * stood, "stood", "Took %s attacks and held." % _num(stood), {"def": 2}])
	if u.hp < u.maxhp * 0.35: out.append([46.0, "few", "Fought on with %d men in every hundred still standing." % maxi(1, roundi(100.0 * u.hp / u.maxhp)), {"hp": 12}])
	if flank >= 2: out.append([14.0 * flank, "flank", "Hit them from the side or behind %s." % ("twice" if flank == 2 else _num(flank) + " times"), {"atk": 2}])
	out.append([1.0 + float(f.get("dealt", 0)) * 0.05, "line", "Kept their place in the line all day.", {"def": 1}])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out

## up to three companies who earned the wreath today, each for something different where it can be
static func nominees(b: Battle) -> Array:
	var all := []
	for u in b.side_units("A"):
		if u.hero or u.ally or not u.rec is Dictionary: continue
		for f: Array in feats_of(u): all.append({"id": u.id, "rec": u.rec, "score": f[0], "kind": f[1], "t": f[2], "gift": f[3]})
	all.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.score > c.score or (a.score == c.score and a.id < c.id))
	var out := []
	for strict in [true, false]:
		for n: Dictionary in all:
			if out.size() >= 3: break
			if out.any(func(o: Dictionary) -> bool: return o.id == n.id or (strict and o.kind == n.kind)): continue
			out.append(n)
	return out

static func gift_text(g: Dictionary) -> String:
	var k: String = g.keys()[0]
	return "%s +%d for good" % [{"atk": "Attack", "def": "Defence", "hp": "Strength"}[k], int(g[k])]

static func award(n: Dictionary, ch: int) -> void:
	var r: Dictionary = n.rec
	for k: String in n.gift: r[k] = int(r[k]) + int(n.gift[k])
	if not r.has("wr"): r.wr = []
	r.wr.append([ch, n.t])
	note(r, ch, "Given the company's wreath.")

static func note(r: Dictionary, ch: int, line: String) -> void:
	if not r.has("hist"): r.hist = []
	r.hist.append([ch, line])

## one line in a company's record for a battle it fought
static func battle_line(u: Unit) -> String:
	if u.hid: return "Went up the wall in the dark. It was over before they got to the top."
	if not u.alive(): return "Broken. The men who got away came back to camp in ones and twos."
	var f: Array = feats_of(u)[0]
	var left := u.hp / maxf(1.0, u.maxhp)
	var end := "Hardly a scratch." if left > 0.85 else "" if left > 0.5 else "Heavy losses."
	return ("%s %s" % [f[2], end]).strip_edges()

# ------------------------------------------------------------------ what captains shout

const SHOUTS := {
	"kill": ["That's them done. Who's next?", "They're running. Leave the baggage and keep your ranks!", "Broken! Dress the line before they send more.", "Somebody pick up that standard."],
	"thin": ["We've lost more than half. Close up!", "There aren't many of us left over here.", "Close the gaps. Step over them if you have to.", "We can hold a bit longer. Only a bit."],
	"rear": ["Behind us! Turn and face them!", "They're round the back. Who was watching that side?", "Where did they come from? Turn round!"],
	"waver": ["Stand still, all of you. The first man to run fights me.", "The men want to go home. So do I. Stand!", "Hold them, hold them. Look at me and not at them."],
	"friend": ["That was our own people. Make them pay for it.", "They've broken the company next to us. We're next, so get ready.", "Did you see that? Those were good men."]}

static func shout(kind: String, i: int) -> String:
	var l: Array = SHOUTS[kind]
	return l[i % l.size()]

# ------------------------------------------------------------------ after the war

## what became of each captain, for the end of the story: one line per company, no line used twice
static func fates(roster: Array) -> Array:
	var used := []
	var out := []
	for r: Dictionary in roster:
		var wr: int = r.get("wr", []).size()
		var l: Array = FATES.both if wr >= 2 else FATES.wreath if wr == 1 else FATES.broken if int(r.get("fallen", 0)) else FATES.plain
		var left := l.filter(func(x: String) -> bool: return not x in used)
		if left.is_empty(): left = FATES.plain.filter(func(x: String) -> bool: return not x in used)
		if left.is_empty(): left = l
		var x: String = left[int(r.cap.s) % left.size()]
		used.append(x)
		out.append(x)
	return out

const FATES := {
	"both": ["wears all his wreaths at once when he's drunk", "has been offered a town to govern and would sooner have a farm", "has sent a wreath to each of his sons so they'll stop fighting over them"],
	"wreath": ["has bought half a wine shop in Syracuse, and his wreath is over the door until he gets there", "sent his wreath home to his mother", "keeps his wreath in a cooking pot so it won't get crushed",
		"sold his wreath, regretted it and paid double to get it back", "wears his wreath under his helmet and says it doesn't itch"],
	"broken": ["can still name every man he lost", "has paid a mason in Tunis to put stones on the graves", "drills new men and doesn't tell them why he's so hard on them",
		"is writing to the families himself. He does two a night", "asked for no reward and was given one anyway", "says his company was the best in the army and won't hear about the other kind"],
	"plain": ["has bought olive trees near Neapolis and asks everybody who comes from there how they're doing", "walked home from the Pillars because he doesn't trust ships", "married a baker's daughter in Tunis and says the bread was the reason",
		"is still arguing about whose turn it was to carry the tent poles", "bought a share in a grain ship and gets seasick just looking at it", "owes money to four other captains and has volunteered for the next march",
		"is teaching the king's grooms to swear in Punic", "sleeps until noon and nobody has dared to wake him"]}
