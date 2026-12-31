class_name Scheme
extends RefCounted
## What the enemy general is preparing, where, and what it is for. One scheme at a time.
##
## He prepares in one town, in the open. Then his strike force marches as one body, at the pace of its slowest company,
## takes two towns and holds them. It comes off when he has held both through a full turn. It is ruined when the force is
## broken (met), when he still lacks a town at the deadline (held), or when his stores are carried off from the town he left
## (robbed): as many of your companies within 2 hexes as he has beside it, and two at least, or the town itself taken. Whichever it
## was, he corrects that mistake next time.
##
## War.state.scheme: {kind: "" / "cut" / "starve" / "coast" / "bleed", stage: "rest" / "prepare" / "march" / "hold" /
## "done", since: the turn that stage began, march: the turn he marches, due: the deadline, base: cell index, targets:
## [cell indexes], roles: {unit id: "strike" / "screen" / "garrison"}, posts: {unit id: cell index}, lead: unit id, seen,
## spied, called: "" / "right" / "wrong", ringed, tried: {kind: how near it came, 0 to 1}, learn: {screen, engine, base},
## next: kind, prize: {kind, targets}, sprung: turn, until: he does nothing up to and with this turn, waited: turns put off,
## lost: companies of yours lost in the trap, n: schemes begun, weak: the next goes for your weakest town, need: turns he
## reckoned it would take}
## A march with no kind is an errand: nothing fitted, so the force takes a free town and the square is empty.

const KINDS := ["cut", "starve", "coast", "bleed"]
const NAMES := {"cut": "Cut the island in two", "starve": "Starve the capital", "coast": "Take the coast", "bleed": "Bleed your army"}
## what stands in the square for each, for the wax tablet
const TELLS := {
	"cut": "Mules with packs. He wants two inland towns that would cut your roads. Free ones count.",
	"starve": "Empty grain carts. He wants two of the towns nearest your capital, yours or free.",
	"coast": "Hulls drawn up on the shore. He wants two harbours, yours or free ones.",
	"bleed": "Nothing in the square, and the gate stands open. He wants you to come in."}
## what each of them likes best
const FAVOURITE := {"car": "coast", "rom": "starve", "mac": "cut", "syr": "bleed"}
const WEIGHT_FAVOURITE := 40.0
const WEIGHT := 20.0

const OPENS := 2                ## from this turn he sends his men after free towns
const FIRST := 3                ## and on this one he settles on his first scheme, once there's an army to do it with
const SETTLED := 3              ## and towns enough: he goes round the free towns in small parties until he holds this many
const SETTLED_BY := 5           ## or until this turn
const STILL_HOME := 2           ## or this many turns more, when he has nothing but his capital
const LOOSE := 3                ## companies in the biggest party he sends while he does
const FIRST_LANDED := 4         ## or on this one, if he has just come ashore
const PREPARE := 3              ## turns he prepares
const WAITS := 1                ## turns he puts the march off for want of men, before he drops it
const DEADLINE := {"s": 6, "m": 7, "l": 8}     ## turns he has, or as many as he reckons it takes when that's more
const LONGEST := {"s": 7, "m": 9, "l": 11}     ## and he won't start on anything he reckons takes longer than this
const SLACK := 1                ## he plans on being done this many turns inside it, since something always goes wrong
const PATIENCE := 3             ## and this long he lies in wait before he gives a trap up
const SHARE := 0.75             ## of the companies in the field that march
const LEAST := 3
const MOST := 10
const FACE := 2                 ## a company with one of yours this near is held in the fight it's in. Anybody else marches on out of it
const QUIET := 5                ## and he'd sooner have none of yours this near while he does it
const HOT := 2                  ## a town of his with this many of yours this near isn't one to prepare in
const FEW := 6                  ## with fewer than this in the field he has no screen
const PARTY := 2                ## companies he spares for the free town next door while the rest are busy with a scheme
const PARTY_FAR := 8            ## how far from a town of his it may be
const FARTHER := 4              ## and this much farther in the opening, when they have nothing else to do
const CLOSE := 2                ## everyone keeps this near the leader
const STRAGGLER := 8            ## whoever is farther behind than this isn't waited for
const SPENT := 0.3              ## a company with less of its men than this leaves the strike force
const WAIT := 2.0               ## how much the leader minds each hex the others are left behind by, shared out among them
const AT_BASE := 3              ## this near the base counts as there
const SCREEN := 2               ## companies in his screen, and how far ahead they ride
const AHEAD := 3
const SHY := 4                  ## the screen falls back when two of yours are this near
const THREAT := 5               ## a town of his with a company of yours this near wants a garrison
const RELIEF := 5               ## how far the force goes to save a town while it prepares
const CUT_FROM := 3             ## towns you must hold before there's anything to cut
const TOO_MANY := 1.5           ## he doesn't march at towns with more of your strength by them than this, as a share of what he'd send
const ROUND := 2                ## half steps he would go round to keep WATCHED hexes from a company of yours, and for all of them together
const ROUND_MOST := 8
const ACROSS := 30              ## and to keep off a hex they have shut to him
const STOOD := 2                ## turns without getting any nearer before he looks for another road
const WATCHED := 2              ## how near the way there, or the town at the end of it, your men count
const STARVES := 3              ## he shuts off two of this many towns, the ones nearest your capital
const OUT_OF_REACH := 4         ## turns to the first town. Men who march longer than that through country that isn't his starve on the way
const PAIRS := 4                ## pairs of towns he looks at closely before giving an aim up
const FIGHT := 1                ## turns he allows for a town with a company in it
const ERRAND := 6               ## turns he gives an errand
const BY_SEA := 2               ## companies that sail for each port
const WALKS := 2                ## a port this many turns off on foot needs no ships
const RIDES := 60               ## with less will than this his general goes with the strike force
# the trap
const BAIT_FAR := 8             ## how far from your army the bait may be
const BEHIND := 3               ## how far behind it the rest wait
const BITES := 1                ## a company of yours that ends its turn this near springs it
const TRAP := 3                 ## turns he has to make it pay
const TRAP_LOST := 2            ## companies of yours that make it so
const TRAP_NEAR := 4            ## how near the bait they must fall
const TRAP_HIT := 1.25          ## what his men do on the turn it springs
# finding out
const SCOUT := 4                ## end a turn this near the base and the canvas is off
const LOOKOUT := 9              ## Kentoripa in your hands
const LOOKED_OUT := 2           ## and in his
const SPY := 60                 ## in tens of drachmae
# what it is worth
const RUINED := Will.RUINED              ## his will
const RUINED_NAMED := Will.NAMED       ## when you had named it
const OFF_YOU := Will.HURT
const OFF_HIM := Will.CAME_OFF
const ROBBERS := 2              ## companies of yours by his base that can carry off the stores, if he hasn't more beside it
const ROB_NEAR := 2             ## and this near it is near enough to drive the carts away
const ROB_GOLD := 150           ## in tens of drachmae
const ROB_SUP := ["kit", "wine"]
# what it does to you, if it comes off, until you take one of the towns back
const CUT_PAY := 0.5            ## what a town beyond the cut pays
const COAST_PAY := 10           ## more from each of his ports, in tens of drachmae
const STARVE_NEAR := 6          ## companies this near your capital go hungry

const HOW := {"met": "You broke the men he sent", "held": "He ran out of days", "robbed": "You took his stores while he was out"}
const OFF := {"cut": "Your towns beyond the cut pay half and can't raise men", "starve": "Your capital pays nothing and the men near it go hungry",
	"coast": "Your ships can't put to sea", "bleed": "His men were waiting for you"}

static func fresh() -> Dictionary:
	return {"kind": "", "stage": "rest", "since": 0, "march": 0, "due": 0, "base": -1, "targets": [], "roles": {}, "posts": {}, "lead": -1,
		"seen": false, "spied": false, "called": "", "ringed": false, "tried": {}, "learn": {"screen": 0, "engine": 0, "base": 0}, "next": "", "prize": {}, "sprung": 0,
		"until": 0, "waited": 0, "lost": 0, "n": 0, "weak": false, "seen_on": -1, "shy": [], "shy_for": -1}

# ------------------------------------------------------------------ small questions

static func _s(w: War) -> Dictionary: return w.state.scheme
static func _c(w: War, i: int) -> Cell: return w.battle.map.cells[i]
static func longest(w: War) -> int: return LONGEST.get(w.state.size, LONGEST.m)
## mules and packs are ready a turn sooner than siege carts and hulls
static func prepares(kind: String) -> int: return PREPARE - int(kind == "cut")
static func deadline(w: War) -> int: return DEADLINE.get(w.state.size, DEADLINE.m)
## has he a scheme under way (an errand is none)
static func live(w: War) -> bool: return _s(w).kind != "" and _s(w).stage in ["prepare", "march", "hold"]
## and is his force out of its base with it
static func out(w: War) -> bool: return _s(w).kind != "" and _s(w).stage in ["march", "hold"]
static func _held(w: War, i: int) -> bool: return w.town_at(_c(w, i)).get("side", "") == "B"
static func _all_held(w: War) -> bool: return _s(w).targets.size() > 0 and _s(w).targets.all(func(i: int) -> bool: return _held(w, i))

## can this company be sent anywhere: a town's own militia can't, nor men who have broken
static func _able(w: War, u: Unit) -> bool: return u.boss == "" and not u.hero and not u.king and u.guard == 0 and not u.routed and not w.state.broken.has(u.id)
static func _field(w: War) -> Array[Unit]: return w.battle.side_units("B").filter(func(u: Unit) -> bool: return _able(w, u) and u.cls != "siege")
static func general(w: War) -> Unit:
	for u in w.battle.side_units("B"): if u.boss != "": return u
	return null
## his companies on the map with that part to play
static func with_role(w: War, role: String) -> Array[Unit]:
	return _field(w).filter(func(u: Unit) -> bool: return _s(w).roles.get(u.id, "") == role)
static func _afloat(w: War) -> int:
	return Sea.ships(w, "B").filter(func(s: Dictionary) -> bool: return _s(w).roles.get(War._i(s.id), "") == "strike").size()
## how many companies the strike force has left, at sea or on land
static func strength(w: War) -> int: return with_role(w, "strike").size() + _afloat(w)

static func _ours(w: War) -> Array[Unit]: return w.battle.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and not w.state.broken.has(u.id))
## is this company held where it is by a fight
static func _held_fast(w: War, u: Unit) -> bool: return Fields.of(w.battle, u).size() > 0 and _ours(w).any(func(o: Unit) -> bool: return HexMap.dist(u, o) <= FACE)
static func _near_us(w: War, c: Cell, n: int) -> int: return _ours(w).filter(func(u: Unit) -> bool: return HexMap.dist(u, c) <= n).size()

## companies of a side that stand within two hexes of the next, the biggest body first
static func packs(w: War, side: String) -> Array:
	var left: Array[Unit] = _ours(w) if side == "A" else _field(w)
	left = left.filter(func(u: Unit) -> bool: return not u.hero and u.guard == 0)
	var all := []
	while left.size():
		var pack: Array[Unit] = [left.pop_back()]
		var at := 0
		while at < pack.size():
			for k in range(left.size() - 1, -1, -1):
				if HexMap.dist(left[k], pack[at]) <= CLOSE: pack.append(left[k]); left.remove_at(k)
			at += 1
		all.append(pack)
	# equal bodies in the order of their men, or a loaded war would settle it another way
	for p: Array in all: p.sort_custom(func(x: Unit, y: Unit) -> bool: return x.id < y.id)
	all.sort_custom(func(x: Array, y: Array) -> bool: return x.size() > y.size() or (x.size() == y.size() and x[0].id < y[0].id))
	return all

## the hex nearest the middle of a body of men
static func middle(w: War, men: Array) -> Cell:
	var q := 0.0
	var r := 0.0
	for u: Unit in men: q += u.q; r += u.r
	return w.battle.map.hex_round(q / men.size(), r / men.size())

## what the screen may be told: the kind only when the player knows it
static func _tell(w: War, what: String, more := {}) -> void:
	var o := {"what": what, "kind": _s(w).kind if known(w) or what in ["ruined", "off"] else "", "how": "", "i": War._i(_s(w).base)}
	o.merge(more, true)
	w.battle.emit("scheme", o)

## the player knows what kind it is. (An officer who says where hasn't said why)
static func known(w: War) -> bool: return _s(w).seen or _s(w).called == "right"

# ------------------------------------------------------------------ his council

## where everybody goes: a coroutine, with Battle._breath() between one thing weighed and the next. War.ai_turn awaits it
static func turn(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	if not w.state.landing.is_empty() and w.state.landing.side == "B": return
	for u in b.side_units("B"):
		u.goal_q = -9999; u.goal_r = -9999
		if u.guard == 0: u.ai = ""
	if Peace.truce(w): drop(w)
	_forget_the_dead(w)
	if LastThrow.council(w):
		await _post(w)
		await b._breath()
		await Breakout.turn(w)
		return
	_judge(w)
	await b._breath()
	var from := first(w)
	if S.stage in ["rest", "done"] and b.turn > War._i(S.until) and b.turn >= OPENS: await _choose(w, b.turn < from)
	# the free town he went for in the meantime can wait
	elif S.stage == "march" and S.kind == "" and War._i(S.n) == 0 and b.turn >= from: await _choose(w)
	if S.stage == "prepare" and b.turn >= War._i(S.march): await _go(w)
	await b._breath()
	await _muster(w)
	WarCaptains.turn(w)
	await b._breath()
	await _post(w)
	await b._breath()
	await Breakout.turn(w)

## the turn he settles on his first scheme. Towns come first, unless he has been told what to try
static func first(w: War) -> int:
	var from := FIRST_LANDED if w.state.shore.get("side", "") == "B" else FIRST
	return from if War._i(_s(w).n) > 0 or str(_s(w).next) != "" or w.held("B") >= SETTLED or w.held("N") == 0 else maxi(from, SETTLED_BY + (STILL_HOME if w.held("B") <= 1 else 0))

## is he still going round the free towns
static func opening(w: War) -> bool: return War._i(_s(w).n) == 0 and _s(w).kind == "" and w.battle.turn < first(w) and w.held("N") > 0

static func _forget_the_dead(w: War) -> void:
	var S := _s(w)
	var alive := {}
	for u in w.battle.side_units("B"): alive[u.id] = true
	for s: Dictionary in Sea.ships(w, "B"): alive[War._i(s.id)] = true
	for id: int in S.roles.keys(): if not alive.has(id): S.roles.erase(id)
	S.posts = {}

## how it stands as his turn begins
static func _judge(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	if S.prize.size() and not prize_on(w): S.prize = {}
	if not S.stage in ["prepare", "march", "hold"]: return
	if S.kind == "":
		if S.stage == "march" and (_all_held(w) or b.turn >= War._i(S.due) or strength(w) == 0): _rest(w)
		return
	if S.stage == "prepare":
		if not _held(w, War._i(S.base)): _rest(w)      # his own people threw him out of it
		return
	if S.kind == "bleed":
		if War._i(S.sprung) > 0:
			if b.turn >= War._i(S.sprung) + TRAP: _ruin(w, "held")
		elif b.turn >= War._i(S.due) or not _held(w, War._i(S.base)): _ruin(w, "held")
	elif _all_held(w):
		if S.stage != "hold": S.stage = "hold"; S.since = b.turn
		# (not on the very turn your scouts first saw what it was)
		elif b.turn > War._i(S.since) and b.turn > War._i(S.get("seen_on", -1)): _comes_off(w)
	else:
		S.stage = "march"
		if b.turn >= War._i(S.due): _ruin(w, "held")
	if out(w) and strength(w) < 2: _ruin(w, "met")

static func _rest(w: War) -> void:
	var S := _s(w)
	S.merge({"kind": "", "stage": "rest", "since": w.battle.turn, "targets": [], "seen": false, "ringed": false, "called": "", "spied": false, "sprung": 0, "waited": 0}, true)

## he ran out of days. Did anybody keep him out: are your men in or beside a town he lacks, have you taken it since he
## marched, or did you walk into his trap and live
static func _kept_out(w: War) -> bool:
	var S := _s(w)
	if S.kind == "bleed": return War._i(S.sprung) > 0
	return S.targets.any(func(i: int) -> bool:
		var t := w.town_at(_c(w, i))
		return t.side != "B" and (_near_us(w, _c(w, i), 1) > 0 or (t.side == "A" and War._i(t.capT) >= War._i(S.march))))

static func _ruin(w: War, how: String) -> void:
	var b := w.battle
	var S := _s(w)
	var late := how == "held" and not _kept_out(w)
	var held: int = S.targets.filter(func(i: int) -> bool: return _held(w, i)).size()
	var near := 0.0 if S.stage == "prepare" else 0.1 + 0.9 * held / maxf(1.0, S.targets.size())
	if S.kind == "bleed": near = 0.4 + 0.2 * War._i(S.lost) if War._i(S.sprung) else 0.1
	S.tried[S.kind] = near
	S.learn = {"screen": int(how == "met"), "engine": int(how == "held"), "base": int(how == "robbed")}
	S.stage = "done"; S.since = b.turn; S.until = b.turn
	if how == "robbed":
		w.state.gold.A = w.gold("A") + ROB_GOLD
		for k: String in ROB_SUP:
			var n := 0
			for x in b.sup: n += War._i(b.sup[x])
			if n < Battle.SUP_MAX: b.sup[k] = War._i(b.sup.get(k, 0)) + 1
		b.emit("treasury", {})
	_tell(w, "ruined", {"how": how})
	WarTale.scheme(w, S.kind, how)
	b.emit("banner", {"text": "His scheme is ruined", "sub": HOW[how] if how != "held" or late else "You kept him out of the towns he wanted", "kind": "gold"})
	b.log_chron("%s meant to %s. %s." % [War.FAC[w.state.foe].n, _means(S.kind), {"met": "You broke the men he sent", "held": "He ran out of days",
		"robbed": "You got into his stores at %s while his men were out, and carried off %s drachmae" % [w.town_at(_c(w, War._i(S.base))).name, War.dr(ROB_GOLD)]}[how]], "good")
	# the bait is another matter: either nobody took it, or his men were beaten round it
	WarTalk.say(w, how if S.kind != "bleed" or how != "held" else "met" if War._i(S.sprung) else "untaken")
	# (what nobody had to stop costs him little, and a trap nobody walked into no more for having been guessed)
	var dear: bool = S.called == "right"
	if late: Will.add(w, "B", Will.LATE_NAMED if dear and S.kind != "bleed" else Will.LATE, "late")
	else: Will.add(w, "B", RUINED_NAMED if dear else RUINED, "named" if dear else "ruined")

static func _means(kind: String) -> String:
	return {"cut": "cut the island in two", "starve": "starve your capital", "coast": "take the coast", "bleed": "draw your army into a trap"}[kind]

static func _comes_off(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	S.tried[S.kind] = 1.0
	S.learn = {"screen": 0, "engine": 0, "base": 0}
	if S.kind != "bleed": S.prize = {"kind": S.kind, "targets": S.targets.duplicate()}
	S.stage = "done"; S.since = b.turn; S.until = b.turn + 1
	_tell(w, "off")
	WarTale.scheme(w, S.kind, "off")
	var sub: String = OFF[S.kind]
	if S.kind == "bleed": sub = "He destroyed two of your companies near %s" % w.town_at(_c(w, War._i(S.base))).name if War._i(S.lost) >= TRAP_LOST else "He broke your army near %s" % w.town_at(_c(w, War._i(S.base))).name
	b.emit("banner", {"text": "His scheme has come off", "sub": sub, "kind": "red"})
	b.log_chron("%s meant to %s, and did. %s." % [War.FAC[w.state.foe].n, _means(S.kind), sub], "bad")
	WarTalk.say(w, "off_trap" if S.kind == "bleed" else "off")
	Will.add(w, "A", Will.HURT_NAMED if S.called == "right" else OFF_YOU, "off")
	Will.add(w, "B", OFF_HIM, "off")

# ------------------------------------------------------------------ choosing

## what he will try, the likeliest first: something he hasn't tried yet, and after that whatever came closest
static func _order_of_choice(w: War) -> Array:
	var S := _s(w)
	var new: Array = KINDS.filter(func(k: String) -> bool: return not S.tried.has(k))
	var list := []
	if S.next in new: list.append(S.next); new.erase(S.next)
	while new.size():
		var sum := 0.0
		for k: String in new: sum += _weight(w, k)
		var x := w.battle.rng.randf() * sum
		var pick: String = new.back()
		for k: String in new:
			x -= _weight(w, k)
			if x < 0.0: pick = k; break
		list.append(pick); new.erase(pick)
	var old: Array = KINDS.filter(func(k: String) -> bool: return S.tried.has(k))
	old.sort_custom(func(x: String, y: String) -> bool: return float(S.tried[x]) > float(S.tried[y]) or (float(S.tried[x]) == float(S.tried[y]) and x < y))
	return list + old

static func _weight(w: War, k: String) -> float: return WEIGHT_FAVOURITE if FAVOURITE[w.state.foe] == k else WEIGHT

## early: it's too soon for a scheme, and he only looks for a free town to take
static func _choose(w: War, early := false) -> void:
	var b := w.battle
	var S := _s(w)
	_rest(w)
	var men := _field(w)
	if men.size() < LEAST or w.held("B") == 0: return
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return x.mv < y.mv or (x.mv == y.mv and x.id < y.id))
	# how far everything is from everywhere, for the slowest feet he has, worked out a town at a time as it's asked
	var far := {"u": men[0], "from": {}, "wary": {}}
	if Peace.truce(w):
		# he keeps his word, and uses the time on the free towns
		if w.held("N"): await _errand(w, far)
		return
	if early:
		await _errand(w, far)
		return
	S.weak = War._i(w.state.get("looted", 0)) > 0
	far.bases = []
	far.force = _force(men)
	far.wary = _wary(w)
	for t: Dictionary in w.towns_of("B"): if t.siege.is_empty() and _near_us(w, w.cell(t), HOT) < HOT and await _can_gather(w, far, men, t): far.bases.append(t)
	# he'd rather lay in his stores somewhere your army isn't
	far.quiet = far.bases.filter(func(t: Dictionary) -> bool: return _near_us(w, w.cell(t), QUIET) == 0)
	var shut := Breakout.turns(w) > 0
	for k: String in _order_of_choice(w):
		# there's no sense in a march with your army across every road
		if shut and k != "coast": continue
		await b._breath()
		var p: Dictionary = await _lay(w, k, far)
		if p.is_empty(): continue
		_settle(w, p)
		return
	if not shut: await _errand(w, far)

static func _settle(w: War, p: Dictionary) -> void:
	var b := w.battle
	var S := _s(w)
	w.state.erase("looted")      # he has used the garrison lists he took with your baggage (WarPursuit)
	var quick := 1 if War._i(S.n) == 0 and _hostages(w) == "B" else 0
	S.merge({"kind": p.kind, "stage": "prepare", "since": b.turn, "march": b.turn + prepares(p.kind) - quick, "due": 0, "base": p.base, "targets": p.targets, "seen": false, "spied": false,
		"called": "", "ringed": false, "next": "", "sprung": 0, "waited": 0, "lost": 0, "n": War._i(S.n) + 1, "weak": false, "need": int(p.get("need", 0))}, true)
	if War._i(S.learn.engine): _bring_an_engine(w)
	var town: String = w.town_at(_c(w, p.base)).name
	_tell(w, "prepare")
	if War._i(S.n) == 1 and _hostages(w) == "A":
		# his hostages talk
		b.log_chron("He's getting ready at %s. Your hostages say he means to %s." % [town, _means(S.kind)], "good")
		S.called = "right"; S.ringed = true; S.seen = true
		_tell(w, "named", {"right": true})
	else:
		b.log_chron("Carts are going into %s, and whatever is in them is under canvas." % town, "foe")
		WarTalk.say(w, "canvas", {"town": town})

## who took hostages at the end of the last war between the two, "" for nobody
static func _hostages(w: War) -> String:
	var T: Dictionary = w.state.treaty
	if not T.get("hostages", false): return ""
	return "A" if str(T.get("by", "")) == w.state.pfac else "B"

## he was kept out of a town last time, so he brings something for the wall
static func _bring_an_engine(w: War) -> void:
	var b := w.battle
	if b.side_units("B").any(func(u: Unit) -> bool: return u.cls == "siege"): return
	var t := w.town_at(_c(w, War._i(_s(w).base)))
	var cost := w.unit_cost("lithobolos", w.state.foe, w.bld(t), "B", t)
	var h := b.free_near(w.cell(t))
	if h == null or w.gold("B") < cost: return
	w.state.gold.B = w.gold("B") - cost
	b.mk_unit("lithobolos", "B", h.q, h.r, {"fac": w.state.foe, "lvl": 2}).acted = true

# -- does it fit

## turns the slowest of his companies takes on foot from one town to another. far: see _choose. A coroutine, since a town
## asked about for the first time takes a few milliseconds
static func _legs(w: War, far: Dictionary, a: int, z: int) -> int:
	if a == z: return 0
	if not far.from.has(z):
		await w.battle._breath()
		far.from[z] = _walk(w, far.u, _c(w, z), far.wary)
	var v: float = far.from[z].get(a, 999.0)
	# the last step is onto a town, which the field counts as nothing
	return ceili((v + 1.0) * 2.0 / maxf(1.0, far.u.mv))

## how much he'd give not to pass by each hex, in half steps, for your companies near it: {cell index: half steps}
static func _wary(w: War, at: Variant = null, across := false) -> Dictionary:
	var out := {}
	# a road he has found shut costs him so much that he takes any other there is
	if across: for i: int in at: for h in w.battle.map.within(_c(w, i), 1): out[h.i] = ACROSS
	for i: int in (at if at != null else _whereabouts(w)):
		for h in w.battle.map.within(_c(w, i), WATCHED): if out.get(h.i, 0) < ACROSS: out[h.i] = mini(ROUND_MOST, out.get(h.i, 0) + ROUND)
	return out

## the cells your companies stand on
static func _whereabouts(w: War) -> Array:
	return _ours(w).filter(func(u: Unit) -> bool: return not u.hero and u.guard == 0).map(func(u: Unit) -> int: return w.battle.hex_of(u).i)

## Battle.walk_field, but the way goes round your army where there's a way round
static func _walk(w: War, u: Unit, goal: Cell, wary: Dictionary) -> Dictionary:
	var b := w.battle
	var out := {goal.i: 0.0}
	var rings: Array = [[goal]]
	var at := 0
	while at < rings.size():
		for c: Cell in rings[at]:
			if out[c.i] * 2.0 < at: continue
			var sc := 0 if c == goal else b.step_cost(u, c)
			if sc >= 99: continue
			var to: int = at + sc + (0 if c == goal else wary.get(c.i, 0))
			while rings.size() <= to: rings.append([])
			for n in b.map.neighbors(c):
				if to / 2.0 < out.get(n.i, 1e9):
					out[n.i] = to / 2.0
					rings[to].append(n)
		at += 1
	return out

static func _siege(w: War, t: Dictionary) -> int:
	var walls := War._i(w.bld(t).get("walls", 0))
	return walls + (1 if t.cap else 0) + Gifts.siege_more(w, t) if walls > 0 else 0

## and what it takes him once he's there
static func _taking(w: War, t: Dictionary) -> int: return _siege(w, t) + (FIGHT if w.battle.unit_at(w.cell(t)) else 0)

## can enough of his men for a strike force be at this town by the time he means to march
static func _can_gather(w: War, far: Dictionary, men: Array, t: Dictionary) -> bool:
	var c := w.cell(t)
	var near := men.duplicate()
	near.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, c) < HexMap.dist(y, c) or (HexMap.dist(x, c) == HexMap.dist(y, c) and x.id < y.id))
	var last: Unit = near[LEAST - 1]
	return HexMap.dist(last, c) <= AT_BASE or await _legs(w, far, w.battle.hex_of(last).i, c.i) <= PREPARE

static func _nearest(w: War, list: Array, c: Cell) -> Dictionary:
	var best := {}
	for t: Dictionary in list: if best.is_empty() or HexMap.dist(w.cell(t), c) < HexMap.dist(w.cell(best), c): best = t
	return best

static func _might(men: Array) -> float:
	var s := 0.0
	for u: Unit in men: s += u.hp * (u.atk + u.def) * 0.01
	return s

## what he could send, for weighing against your army: his best companies, as many as would march
static func _force(men: Array) -> float:
	var L := men.duplicate()
	L.sort_custom(func(x: Unit, y: Unit) -> bool: return _might([x]) > _might([y]))
	return _might(L.slice(0, clampi(int(L.size() * SHARE), LEAST, MOST)))

## the way between two towns he has asked about, as cells (_legs has worked out how far everything is from z)
static func _way(w: War, far: Dictionary, a: int, z: int) -> Array:
	var walk: Dictionary = far.from.get(z, {})
	var at := _c(w, a)
	var out := [at]
	while at.i != z:
		var best: Cell = null
		for n in w.battle.map.neighbors(at): if walk.has(n.i) and (best == null or walk[n.i] < walk[best.i]): best = n
		if best == null or walk[best.i] >= walk.get(at.i, 1e9): break
		at = best
		out.append(at)
	# (the step into a town counts for nothing, so the search ends beside it)
	if at.i != z and HexMap.dist(at, _c(w, z)) == 1: out.append(_c(w, z))
	return out

## is there more of your army along this way than he would care to meet
static func _barred(w: War, far: Dictionary, way: Array) -> bool:
	return _might(_ours(w).filter(func(u: Unit) -> bool: return way.any(func(c: Cell) -> bool: return HexMap.dist(u, c) <= WATCHED))) > float(far.force) * TOO_MANY

## these two towns in the better order, with the base he'd start from, or {} when he can't have both inside the deadline.
## The deadline counts from the turn he marches, and the last of it is the turn he holds them through
static func _fits(w: War, far: Dictionary, x: Dictionary, y: Dictionary, bases: Array) -> Dictionary:
	var best := {}
	for pair: Array in [[x, y], [y, x]]:
		var base := _nearest(w, bases, w.cell(pair[0]))
		if base.is_empty(): return {}
		var a := War._i(pair[0].i)
		var z := War._i(pair[1].i)
		var one: int = await _legs(w, far, War._i(base.i), a)
		if one > OUT_OF_REACH: continue
		var quiet := _nearest(w, bases.filter(func(t: Dictionary) -> bool: return t in far.quiet), w.cell(pair[0]))
		if quiet.size() and quiet != base:
			var way: int = await _legs(w, far, War._i(quiet.i), a)
			if way <= OUT_OF_REACH and way + await _legs(w, far, a, z) + maxi(_taking(w, pair[0]), _taking(w, pair[1])) <= longest(w): base = quiet; one = way
		var two: int = one + await _legs(w, far, a, z)
		var need := maxi(one + _taking(w, pair[0]), two + _taking(w, pair[1]))
		if need <= longest(w) and (best.is_empty() or need < best.need) and not _barred(w, far, _way(w, far, War._i(base.i), a) + _way(w, far, a, z)): best = {"targets": [a, z], "base": War._i(base.i), "need": need}
	return best

static func _lay(w: War, kind: String, far: Dictionary) -> Dictionary:
	var p := {}
	match kind:
		"cut": p = await _lay_cut(w, far)
		"starve": p = await _lay_starve(w, far)
		"coast": p = await _lay_coast(w, far)
		"bleed": p = _lay_bleed(w, far)
	if p.size(): p.kind = kind
	return p

## towns he could go for: anybody's but his own, and not your capital
static func _prey(w: War) -> Array: return w.state.towns.filter(func(t: Dictionary) -> bool: return t.side != "B" and not t.cap)

## how many of your towns couldn't reach your capital by road if he held these two as well
static func _cuts(w: War, near: Dictionary, a: int, z: int) -> int:
	var home := War._i(w.state.capA)
	var seen := {home: true, a: true, z: true}
	var todo := [home]
	while todo.size():
		for n: int in near.get(todo.pop_back(), []):
			if seen.has(n) or w.town_at(_c(w, n)).side == "B": continue
			seen[n] = true
			todo.append(n)
	return w.towns_of("A").filter(func(t: Dictionary) -> bool: return not seen.has(War._i(t.i))).size()

static func _lay_cut(w: War, far: Dictionary) -> Dictionary:
	if w.held("A") < CUT_FROM or w.cap_cell("A") == null: return {}
	var near := {}
	for x: Array in w.state.links:
		near.get_or_add(x[0], []).append(x[1])
		near.get_or_add(x[1], []).append(x[0])
	var rows := []
	var want := WarCaptains.wants(w)
	var L := _prey(w)
	for i in L.size():
		if i % 4 == 3: await w.battle._breath()
		for j in range(i + 1, L.size()):
			var n := _cuts(w, near, War._i(L[i].i), War._i(L[j].i))
			if n == 0: continue
			# inland towns, unless only a town on the coast will do it (there are few inland on a small island)
			var inland := int(not w.is_coast(w.cell(L[i]))) + int(not w.is_coast(w.cell(L[j])))
			var base := _nearest(w, w.towns_of("B"), w.cell(L[i]))
			rows.append([n * 10 + inland * 12 - HexMap.dist(w.cell(L[i]), w.cell(L[j])) - 2 * maxi(HexMap.dist(w.cell(base), w.cell(L[i])), HexMap.dist(w.cell(base), w.cell(L[j]))) + (15 if _s(w).weak and _weakest(w) in [L[i], L[j]] else 0) + (LEANS if want in [L[i], L[j]] else 0), i, j])
	return await _first_that_fits(w, far, rows, L, far.bases)

static func _first_that_fits(w: War, far: Dictionary, rows: Array, L: Array, bases: Array) -> Dictionary:
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
	for r: Array in rows.slice(0, PAIRS):
		var p: Dictionary = await _fits(w, far, L[r[1]], L[r[2]], bases)
		if p.size(): return p
	return {}

static func _lay_starve(w: War, far: Dictionary) -> Dictionary:
	var cap := w.cap_cell("A")
	if cap == null: return {}
	var L := _prey(w)
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a := HexMap.dist(w.cell(x), cap)
		var z := HexMap.dist(w.cell(y), cap)
		return a < z or (a == z and War._i(x.i) < War._i(y.i)))
	# a town his captain wants back comes first, if it's one of them
	var k := L.slice(0, STARVES).find(WarCaptains.wants(w))
	for pair: Array in [[0, 1], [0, 2], [1, 2]] if k < 1 else [[0, 1], [1, 2], [0, 2]] if k == 1 else [[0, 2], [1, 2], [0, 1]]:
		if pair[1] >= mini(L.size(), STARVES): continue
		var p: Dictionary = await _fits(w, far, L[pair[0]], L[pair[1]], far.bases)
		if p.size(): return p
	return {}

static func _lay_coast(w: War, far: Dictionary) -> Dictionary:
	var bases: Array = far.bases.filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))
	var L: Array = _prey(w).filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))
	if bases.is_empty() or L.size() < 2: return {}
	var rows := []
	# one of them has to be a harbour you'd miss: yours, or a free one you could be at in time. Two at the far end of the
	# island he takes in the ordinary way of things
	var want := WarCaptains.wants(w)
	var ours := packs(w, "A")
	var near: Array = ([w.cap_cell("A")] if w.cap_cell("A") else []) + ([middle(w, ours[0])] if ours.size() else [])
	var missed := func(t: Dictionary) -> bool: return t.side == "A" or near.any(func(c: Cell) -> bool: return HexMap.dist(c, w.cell(t)) <= MISSED)
	for i in L.size():
		for j in range(i + 1, L.size()):
			if not missed.call(L[i]) and not missed.call(L[j]): continue
			var s := 0.0
			for t: Dictionary in [L[i], L[j]]:
				s += w.town_worth("B", t) + (WORTH_YOURS if t.side == "A" else 0) - DEAR * HexMap.dist(w.cell(t), w.cell(_nearest(w, bases, w.cell(t)))) + (60 if _s(w).weak and t == _weakest(w) else 0) + (60 if t == want else 0)
			rows.append([s, i, j])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
	for r: Array in rows.slice(0, PAIRS):
		var p: Dictionary = await _by_sea(w, far, L[r[1]], L[r[2]], bases)
		if p.is_empty() and Breakout.turns(w) == 0: p = await _fits(w, far, L[r[1]], L[r[2]], bases)
		if p.size(): return p
	return {}

const LEANS := 25               ## what a town his captain wants back adds to a pair that would cut the island
const WORTH_YOURS := 40         ## a harbour of yours is worth this much more to him than a free one
const MISSED := 8               ## a free harbour this near your army or your capital is one you could keep him out of
const DEAR := 6                 ## and every hex of the way takes this off

## the same with ships, which go to both at once
static func _by_sea(w: War, far: Dictionary, x: Dictionary, y: Dictionary, bases: Array) -> Dictionary:
	if w.state.has("nosea") or w.battle.weather == "storm": return {}
	var base := _nearest(w, bases, w.cell(x))
	var home := w.cell(base)
	var ways := await _voyages(w, home, [x, y])
	var need := 0
	for t: Dictionary in [x, y]:
		var on_foot: int = await _legs(w, far, home.i, War._i(t.i))
		var way: Dictionary = ways.get(War._i(t.i), {})
		if on_foot > WALKS and way.is_empty(): return {}
		need = maxi(need, (on_foot if on_foot <= WALKS else War._i(way.turns) + 1) + _taking(w, t))
	return {"targets": [War._i(x.i), War._i(y.i)], "base": home.i, "need": need} if need <= longest(w) else {}

## the shores near these towns that ships from `home` can reach: {town cell index: {turns, shores: {cell index: way}}}
static func _voyages(w: War, home: Cell, towns: Array) -> Dictionary:
	var b := w.battle
	var only := {}
	for t: Dictionary in towns: for h in b.map.within(w.cell(t), Sea.BESIDE): only[h.i] = h
	await b._breath()
	var water := Sea._water(w, "B", home)
	await b._breath()
	# anybody standing at the harbour will do: landings asks only where he sails from
	var clerk := Unit.new()
	clerk.side = "B"; clerk.q = home.q; clerk.r = home.r
	var ways := Sea.landings(w, clerk, only.values(), water)
	var got := {}
	for t: Dictionary in towns:
		var at := {}
		var quick := 99
		for i: int in ways: if HexMap.dist(_c(w, i), w.cell(t)) <= Sea.BESIDE: at[i] = ways[i]; quick = mini(quick, War._i(ways[i].turns))
		if at.size(): got[War._i(t.i)] = {"turns": quick, "shores": at}
	return got

static func _lay_bleed(w: War, far: Dictionary) -> Dictionary:
	var L := packs(w, "A")
	if L.is_empty() or L[0].size() < LEAST: return {}
	var at := middle(w, L[0])
	var weak: Array = far.bases.filter(func(t: Dictionary) -> bool: return not t.cap and HexMap.dist(w.cell(t), at) <= BAIT_FAR and HexMap.dist(w.cell(t), at) > BITES and _behind(w, w.cell(t), at) != null)
	if weak.is_empty(): return {}
	weak.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a := HexMap.dist(w.cell(x), at) + War._i(w.bld(x).get("walls", 0)) * 2
		var z := HexMap.dist(w.cell(y), at) + War._i(w.bld(y).get("walls", 0)) * 2
		return a < z or (a == z and War._i(x.i) < War._i(y.i)))
	return {"targets": [War._i(weak[0].i)], "base": War._i(weak[0].i)}

## where the men wait who mean to fall on whoever takes the bait: behind the town, away from your army
static func _behind(w: War, town: Cell, foe: Cell) -> Cell:
	var best: Cell = null
	for c in w.battle.map.within(town, BEHIND):
		if HexMap.dist(c, town) != BEHIND or c.edge or c.cost() >= 99 or c.t == "town": continue
		if best == null or HexMap.dist(c, foe) > HexMap.dist(best, foe): best = c
	return best

## your town that is easiest to take and worth something, for when he has taken your baggage and read your letters
static func _weakest(w: War) -> Dictionary:
	var best := {}
	var bs := 1e9
	for t: Dictionary in w.towns_of("A"):
		if t.cap: continue
		var s := War._i(w.bld(t).get("walls", 0)) * 40 + (30 if w.battle.unit_at(w.cell(t)) else 0) - w.town_worth("B", t) * 0.2
		if s < bs: bs = s; best = t
	return best

## nothing fits, so the force goes and takes the free town that is quickest and best to have. The square is empty
static func _errand(w: War, far: Dictionary) -> void:
	var b := w.battle
	var L: Array = w.towns_of("N")
	if L.is_empty(): L = _prey(w)
	if L.is_empty(): L = w.towns_of("A")
	var best := {}
	var bs := -1e9
	for t: Dictionary in L:
		var base := _nearest(w, w.towns_of("B"), w.cell(t))
		var s := w.town_worth("B", t) * 0.1 - HexMap.dist(w.cell(base), w.cell(t)) * 4.0 - _taking(w, t) * 4.0
		if s > bs: bs = s; best = t
	if best.is_empty(): return
	var base := _nearest(w, w.towns_of("B"), w.cell(best))
	var legs: int = await _legs(w, far, War._i(base.i), War._i(best.i))
	_s(w).merge({"kind": "", "stage": "march", "since": b.turn, "march": b.turn, "due": b.turn + maxi(ERRAND, legs + 3), "base": War._i(base.i), "targets": [War._i(best.i)]}, true)

# ------------------------------------------------------------------ the march begins

static func _go(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	var base := _c(w, War._i(S.base))
	var there := with_role(w, "strike").filter(func(u: Unit) -> bool: return HexMap.dist(u, base) <= AT_BASE + (BEHIND if S.kind == "bleed" else 0))
	var called := with_role(w, "strike").size()
	var short := there.size() < LEAST
	# while more than one of them is still on the way he puts it off, as long as he can
	if short or (there.size() < called - 1 and War._i(S.waited) < WAITS):
		S.waited = War._i(S.waited) + 1
		if S.waited > WAITS:
			b.log_chron("The carts at %s are being unloaded again. He hasn't the men." % w.town_at(base).name, "foe")
			_tell(w, "dropped")
			_rest(w)
		else: S.march = b.turn + 1
		return
	S.stage = "march"; S.since = b.turn; S.march = b.turn; S.due = b.turn + (PATIENCE if S.kind == "bleed" else maxi(deadline(w), War._i(S.get("need", 0)) + SLACK) + int(S.kind == "cut"))
	# whoever never turned up isn't part of it
	for u in with_role(w, "strike"): if not u in there: S.roles[u.id] = "garrison"
	_tell(w, "march", {"n": there.size()})
	if S.kind != "bleed": b.log_chron("%d companies marched out of %s." % [there.size(), w.town_at(base).name], "foe")
	WarCaptains.lead(w)
	if S.kind == "coast": await _sail(w, there)

## up to two companies to each port he can't walk to. In a storm, or with no way by sea, they march
static func _sail(w: War, men: Array) -> void:
	var b := w.battle
	var S := _s(w)
	if w.state.has("nosea") or b.weather == "storm": return
	var home := _c(w, War._i(S.base))
	var towns: Array = S.targets.map(func(i: int) -> Dictionary: return w.town_at(_c(w, i))).filter(func(t: Dictionary) -> bool: return t.side != "B")
	var ways := await _voyages(w, home, towns)
	var crews: Array = men.filter(func(u: Unit) -> bool: return Sea.why_not(w, u) == "" and Sea.port(w, u).i == w.town_at(home).i)
	var used := []
	var n := 0
	for t: Dictionary in towns:
		if not ways.has(War._i(t.i)) or HexMap.dist(home, w.cell(t)) <= Sea.NEAR + 1: continue
		var shores: Dictionary = ways[War._i(t.i)].shores
		for k in BY_SEA:
			if crews.is_empty(): break
			var to := Sea._shore(w, shores, w.cell(t), used, "B")
			if to < 0 or not Sea.embark(w, crews[0], to, shores[to]): break
			used.append(to)
			crews.pop_front()
			n += 1
	if w.state.get("ai") is Dictionary: w.state.ai.sailed = n
	if n: b.log_chron("The lookouts count the ships of %d compan%s leaving %s." % [n, "ies" if n > 1 else "y", w.town_at(home).name], "foe")

# ------------------------------------------------------------------ who does what

## parts for everybody: the strike force, the screen ahead of it and a company for each town that needs one. A coroutine:
## what has to be looked up is looked up first, and the parts are given out in one go
static func _muster(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	var men := _field(w)
	# (whoever has gone round by sea has business of his own)
	var gone := Breakout.party_ids(w)
	men = men.filter(func(u: Unit) -> bool: return not u.id in gone)
	var N := men.size()
	var free: Array[Unit] = men.duplicate()
	var base := War._i(S.base)
	if base < 0 or not _held(w, base): base = War._i(w.state.capB)
	if base < 0 and w.held("B"): base = War._i(w.towns_of("B")[0].i)
	var guards := _to_guard(w, base) if base >= 0 else []
	await b._breath()
	var loose := opening(w)
	var next_door := _next_door(w) if N >= FEW or loose else {}
	var foe := packs(w, "A")
	var before := _reserve(w, base, foe) if base >= 0 else -1
	await b._breath()
	var was: Dictionary = S.roles.duplicate()
	var was_at: Dictionary = S.get("sent", {})
	S.sent = {}
	S.roles = {}
	for s: Dictionary in Sea.ships(w, "B"): if was.has(War._i(s.id)): S.roles[War._i(s.id)] = was[War._i(s.id)]
	if base < 0: return
	var home := _c(w, base)
	# on the turn an errand is thought of the force is still to be picked
	var out_now: bool = S.stage in ["march", "hold"] and (S.kind != "" or War._i(S.march) < b.turn)
	# whoever was in it stands idle for a turn once it's over
	if S.stage == "done" and b.turn <= War._i(S.until): out_now = true
	if out_now:
		# (whoever has lost most of his men drops out of it and goes back)
		for u in men: if was.get(u.id, "") == "strike" and u.hp >= u.maxhp * SPENT: S.roles[u.id] = "strike"; free.erase(u)
	# the towns a scheme won stay in good hands
	if prize_on(w): for i: int in S.prize.targets:
		var u := b.unit_at(_c(w, i))
		if u in free: S.roles[u.id] = "garrison"; S.posts[u.id] = i; free.erase(u)
	# the two fastest ride ahead
	var screen := 0 if N < FEW or loose else SCREEN + War._i(S.learn.screen)
	var fast := free.filter(func(u: Unit) -> bool: return u.mv >= 10)
	fast.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := x.mv + (3 if was.get(x.id, "") == "screen" else 0)
		var z := y.mv + (3 if was.get(y.id, "") == "screen" else 0)
		return a > z or (a == z and x.id < y.id))
	var party := PARTY if next_door.size() and not out_now else 0
	var most := LOOSE if loose else clampi(int((N - party) * SHARE), LEAST, MOST)
	# nobody rides ahead of a force that would be too small for it
	if not out_now: screen = clampi(N - most - party - 2, 0, screen)
	for u: Unit in fast.slice(0, screen): S.roles[u.id] = "screen"; free.erase(u)
	if not out_now:
		# in the opening the men already on the road to the town go on to it, and nobody is called home to set out again
		var from := _c(w, War._i(S.targets[0])) if loose and S.targets.size() else home
		_by_nearness(free, from, func(u: Unit) -> int: return (-6 if was.get(u.id, "") == "strike" else 0) + (10 if u.hp < u.maxhp * 0.5 else 0) + (6 if _held_fast(w, u) else 0) - (6 if loose and S.targets.size() and War._i(was_at.get(u.id, -1)) == War._i(S.targets[0]) else 0))
		for u: Unit in free.slice(0, most): S.roles[u.id] = "strike"
		free = free.slice(most)
	# then the towns, the ones that matter most first
	var taken := {}
	for i: int in guards:
		if free.is_empty(): break
		if taken.has(i) and i != base: continue
		taken[i] = true
		var c := _c(w, i)
		_by_nearness(free, c, func(u: Unit) -> int: return -2 if was.get(u.id, "") == "garrison" else 0)
		S.roles[free[0].id] = "garrison"
		S.posts[free[0].id] = i
		free.remove_at(0)
	# two of whoever is left take the free town next door, and two more the next one
	var asked := []
	# (one is enough for a town with nobody in it. Foot goes to one that has to be stormed)
	while next_door.size() and free.size() >= (PARTY if b.unit_at(w.cell(next_door)) else 1):
		var held := b.unit_at(w.cell(next_door)) != null
		_by_nearness(free, w.cell(next_door), func(u: Unit) -> int: return (4 if held and not u.cls in Battle.INF else 0) - (4 if War._i(was_at.get(u.id, -1)) == War._i(next_door.i) else 0))
		for u: Unit in free.slice(0, PARTY): S.roles[u.id] = "garrison"; S.posts[u.id] = War._i(next_door.i); S.sent[u.id] = War._i(next_door.i)
		free = free.slice(PARTY)
		asked.append(War._i(next_door.i))
		next_door = _next_door(w, asked)
	# whoever is over goes with the force while it's still at home
	while not out_now and not loose and free.size() and with_role(w, "strike").size() < MOST: S.roles[free[0].id] = "strike"; free.remove_at(0)
	if free.is_empty(): return
	# and the rest are his reserve. It stands before the town of his your army is nearest to, out of the way of the others
	var at := _c(w, before)
	var spots := b.map.within(at, SPARE_OUT).filter(func(h: Cell) -> bool: return HexMap.dist(h, at) >= CLOSE and h.cost() < 99 and not h.edge and h.t != "town")
	var to: Cell = middle(w, foe[0]) if foe.size() else at
	spots.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(x, to) < HexMap.dist(y, to) or (HexMap.dist(x, to) == HexMap.dist(y, to) and x.i < y.i))
	_by_nearness(free, at, func(_u: Unit) -> int: return 0)
	for k in free.size(): S.roles[free[k].id] = "garrison"; S.posts[free[k].id] = spots[k].i if k < spots.size() else at.i

const SPARE_OUT := 4            ## how far from the town his reserve may stand

static func _reserve(w: War, base: int, foe: Array) -> int:
	var to: Cell = middle(w, foe[0]) if foe.size() else w.cap_cell("A")
	var L: Array = w.towns_of("B").filter(func(t: Dictionary) -> bool: return War._i(t.i) != base)
	return War._i(_nearest(w, L, to).i) if L.size() and to else base

## the free town near his own that is easiest to have and isn't part of the scheme, {} when there's none
static func _next_door(w: War, asked := []) -> Dictionary:
	var best := {}
	var bs := -1e9
	# behind in towns, he goes for the ones you've left with hardly anybody in them too
	var L: Array = w.towns_of("N")
	if w.held("A") - w.held("B") >= BEHIND_BY and not Peace.truce(w): L = L + w.towns_of("A").filter(func(t: Dictionary) -> bool: return not t.cap)
	for t: Dictionary in L:
		var i := War._i(t.i)
		if i in _s(w).targets or i in asked or (not t.siege.is_empty() and t.siege.side == "A") or _near_us(w, w.cell(t), CLOSE) > 1: continue
		var far := HexMap.dist(w.cell(_nearest(w, w.towns_of("B"), w.cell(t))), w.cell(t))
		var s := w.town_worth("B", t) * 0.1 - far * 4.0 - _taking(w, t) * 4.0
		if far <= PARTY_FAR + (FARTHER if opening(w) else 0) and s > bs: bs = s; best = t
	return best

const BEHIND_BY := 2            ## towns fewer than you

static func _by_nearness(list: Array[Unit], c: Cell, plus: Callable) -> void:
	var far := {}
	for u in list: far[u.id] = HexMap.dist(u, c) + int(plus.call(u))
	list.sort_custom(func(x: Unit, y: Unit) -> bool: return far[x.id] < far[y.id] or (far[x.id] == far[y.id] and x.id < y.id))

## his towns that want a company in them, the first first. The base comes twice when he has learned to leave two there
static func _to_guard(w: War, base: int) -> Array:
	var b := w.battle
	var S := _s(w)
	var L := []
	# you've said what you're coming for, so somebody is in it
	if LastThrow.live(w, "A"):
		var c := LastThrow.at(w, "A")
		if c and _held(w, c.i): L.append(c.i); L.append(c.i)
	# a town with its own militia in it looks after itself
	var bare := func(i: int) -> bool:
		var u := b.unit_at(_c(w, i))
		return u == null or u.side != "B" or u.guard == 0
	if S.kind == "" or bare.call(base): L.append(base)
	if War._i(S.learn.base) and S.kind != "" and S.kind != "bleed": L.append(base)
	var cap := War._i(w.state.capB)
	if cap >= 0 and cap != base: L.append(cap)
	if prize_on(w): for i: int in S.prize.targets: if bare.call(i) and b.unit_at(_c(w, i)) == null and not i in L: L.append(i)
	var others: Array = w.towns_of("B").filter(func(t: Dictionary) -> bool: return not War._i(t.i) in L and not War._i(t.i) in S.targets and bare.call(War._i(t.i)) and _near_us(w, w.cell(t), THREAT) > 0)
	var worth := {}
	for t: Dictionary in others: worth[War._i(t.i)] = w.town_worth("B", t)
	others.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a: int = worth[War._i(x.i)]
		var z: int = worth[War._i(y.i)]
		return a > z or (a == z and War._i(x.i) < War._i(y.i)))
	return L + others.map(func(t: Dictionary) -> int: return War._i(t.i))

# ------------------------------------------------------------------ where they stand

const CONSUL := [12, 10, 7]     ## (Recruit, Veteran, Companion) from this turn on a consul marches with his legions. The others leave that to their officers

static func _post(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	var men := with_role(w, "strike")
	var g := general(w)
	var rides: bool = g != null and (War._i(w.state.will.B) < RIDES or w.cap_cell("B") == null or LastThrow.live(w, "B") or w.state.foe == "rom" and b.turn >= CONSUL[w._hard()] and men.size() >= LEAST)
	if g and not rides: S.posts[g.id] = War._i(w.state.capB)
	var at: Cell = _c(w, War._i(S.base)) if War._i(S.base) >= 0 and _held(w, War._i(S.base)) else w.cap_cell("B")
	if men.size():
		if rides: men.append(g)
		if S.stage in ["march", "hold"] and S.kind != "bleed": at = await _march(w, men)
		elif S.kind == "bleed" and S.stage in ["prepare", "march"]: at = _lie_in_wait(w, men)
		elif at: at = _gather(w, men, at)
	elif rides and at: S.posts[g.id] = at.i
	await b._breath()
	if at: _ride_ahead(w, at)
	for u in b.side_units("B"):
		if u.cls != "siege" or at == null: continue
		# engines think for themselves how to get into range (Battle.ai_unit), so they get a place to go and no order
		var goal := at
		for i: int in S.targets: if S.stage == "march" and War._i(S.learn.engine) and not _held(w, i): goal = _c(w, i); break
		u.ai = "follow"; u.goal_q = goal.q; u.goal_r = goal.r

## a town of his near the base that is in trouble, or null. While he prepares he goes and helps. Once he's out he doesn't
static func _in_trouble(w: War, at: Cell) -> Cell:
	var best := {}
	for t: Dictionary in w.towns_of("B"):
		if HexMap.dist(w.cell(t), at) > RELIEF or (t.siege.is_empty() and _near_us(w, w.cell(t), 2) == 0): continue
		if best.is_empty() or w.town_worth("B", t) > w.town_worth("B", best): best = t
	return w.cell(best) if best.size() else null

## round the base while the goods come in
static func _gather(w: War, men: Array, at: Cell) -> Cell:
	# (nobody goes off to help on the eve of the march, or the men who are wanted aren't there)
	var help: Cell = _in_trouble(w, at) if w.battle.turn + 1 < War._i(_s(w).march) else null
	_stand_round(w, men, help if help else at, false)
	return at

static func _lie_in_wait(w: War, men: Array) -> Cell:
	var S := _s(w)
	var bait := _c(w, War._i(S.base))
	if War._i(S.sprung) > 0:
		# everybody at once, at whoever of yours is nearest the bait
		var near: Unit = null
		for u in _ours(w): if near == null or HexMap.dist(u, bait) < HexMap.dist(near, bait): near = u
		for u: Unit in men: S.posts[u.id] = w.battle.hex_of(near).i if near else bait.i
		return bait
	var L := packs(w, "A")
	var foe: Cell = middle(w, L[0]) if L.size() else w.cap_cell("A")
	var c := _behind(w, bait, foe if foe else bait)
	_stand_round(w, men, c if c else bait, false)
	return c if c else bait

## one of them in each town that's won or being besieged, and the rest on to the next as one body. Returns where that body
## is making for this turn
static func _march(w: War, men: Array) -> Cell:
	var b := w.battle
	var S := _s(w)
	var go := men.duplicate()
	var next: Cell = null
	for i: int in S.targets:
		var c := _c(w, i)
		var here := b.unit_at(c)
		var t := w.town_at(c)
		var ours: bool = t.size() > 0 and (t.side == "B" or (not t.siege.is_empty() and t.siege.side == "B"))
		if not ours:
			if next == null: next = c
			continue
		if here in go: S.posts[here.id] = i; go.erase(here); continue
		if here and here.side == "B": continue
		# nobody in it: the nearest goes back
		var near: Unit = null
		for u: Unit in go: if u.boss == "" and (near == null or HexMap.dist(u, c) < HexMap.dist(near, c)): near = u
		if near: S.posts[near.id] = i; go.erase(near)
	if go.is_empty(): return next if next else _c(w, War._i(S.targets[0]))
	if next == null:
		# he has them all: the rest stand by the one that's in most danger
		var worst := _c(w, War._i(S.targets[0]))
		for i: int in S.targets: if _near_us(w, _c(w, i), THREAT) > _near_us(w, worst, THREAT): worst = _c(w, i)
		_stand_round(w, go, worst, false)
		return worst
	await b._breath()
	# the same man leads as long as he's one of the slowest. Another might know another road, and they'd go back and forth
	var lead := slowest(go, next)
	for u: Unit in go: if u.id == War._i(S.lead) and u.mv == lead.mv: lead = u
	# he settles on a way round your army once for each town and keeps to it. Weighed afresh every turn, he'd go to and fro
	# between two roads for as long as you did
	# (unless he has got no nearer for a turn or two: then your men are across it, and he looks for the other road)
	if War._i(S.get("shy_for", -1)) != next.i or War._i(S.get("stood", 0)) >= STOOD: S.shy_for = next.i; S.shy = _whereabouts(w); S.nearest = 999; S.across = War._i(S.get("stood", 0)) >= STOOD; S.stood = 0
	var walk := _walk(w, lead, next, _wary(w, S.shy, S.get("across", false)))
	var left := roundi(float(walk.get(b.hex_of(lead).i, 200.0)))
	if left < War._i(S.get("nearest", 999)): S.nearest = left; S.stood = 0
	else: S.stood = War._i(S.get("stood", 0)) + 1
	S.lead = lead.id
	await b._breath()
	var at := step(w, go, lead, walk)
	# he can't get on from where he stands, though the others are up with him: for this turn they go by somebody else who is
	# near him, or the whole force would wait
	if at == b.hex_of(lead) and HexMap.dist(at, next) > CLOSE:
		var best := at
		for u: Unit in go:
			if u == lead or u.mv != lead.mv or HexMap.dist(u, lead) > CLOSE * 2: continue
			await b._breath()
			var h := step(w, go, u, walk)
			if walk.get(h.i, 200.0) < walk.get(best.i, 200.0): best = h
		at = best
	await b._breath()
	_stand_round(w, go, next if HexMap.dist(at, next) <= CLOSE else at, HexMap.dist(at, next) <= CLOSE, walk)
	return at

## who sets the pace: one of the slowest, and among those the one in the middle of them on the way to `goal`, not counting
## whoever is still coming up from behind. If it were the hindmost, an army would turn round for every company raised
static func slowest(men: Array, goal: Cell) -> Unit:
	var pace: int = men.reduce(func(n: int, u: Unit) -> int: return mini(n, u.mv), 99)
	var feet := men.filter(func(u: Unit) -> bool: return u.mv == pace)
	var front: int = feet.reduce(func(n: int, u: Unit) -> int: return mini(n, HexMap.dist(u, goal)), 99)
	feet = feet.filter(func(u: Unit) -> bool: return HexMap.dist(u, goal) <= front + STRAGGLER / 2)
	feet.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, goal) < HexMap.dist(y, goal) or (HexMap.dist(x, goal) == HexMap.dist(y, goal) and x.id < y.id))
	return feet[feet.size() / 2]

## the hex the leader gets to this turn: as far along as leaves half of them or more able to close up on him. He may wait for
## the rest, but he never turns back for them, or the whole force would go to and fro. Either side's body of men can ask
static func step(w: War, men: Array, lead: Unit, walk: Dictionary) -> Cell:
	var rg := w.battle.move_range(lead)
	var best := w.battle.hex_of(lead)
	var here: float = walk.get(best.i, 200.0)
	var bs := 1e9
	for k: int in rg:
		var h: Cell = rg[k].h
		if (h.t == "town" and walk.get(k, 1.0) != 0.0) or walk.get(k, 200.0) > here: continue
		var late := 0
		for u: Unit in men:
			var d := HexMap.dist(u, h)
			if u != lead and d <= STRAGGLER: late += maxi(0, d - CLOSE - u.mv / 2)
		var s: float = walk.get(k, 200.0) + late * WAIT / men.size()
		if s < bs: bs = s; best = h
	return best

## a place for each of them within two hexes of `c`: the heavy men in front, the bows behind. When they're taking a town
## the first place is the town itself
static func _stand_round(w: War, men: Array, c: Cell, taking: bool, walk := {}) -> void:
	var posts := places(w, men, c, taking, walk)
	_s(w).posts.merge(posts, true)

static func places(w: War, men: Array, c: Cell, taking: bool, walk := {}) -> Dictionary:
	var b := w.battle
	var spots: Array[Cell] = []
	for h in b.map.within(c, CLOSE):
		if h.edge or h.cost() >= 99 or (h.t == "town" and h != c): continue
		var o := b.unit_at(h)
		if o and not o in men and not (taking and h == c): continue
		spots.append(h)
	spots.sort_custom(func(x: Cell, y: Cell) -> bool:
		var a: float = (HexMap.dist(x, c) if taking or walk.is_empty() else 0) * 10.0 + float(walk.get(x.i, 0.0))
		var z: float = (HexMap.dist(y, c) if taking or walk.is_empty() else 0) * 10.0 + float(walk.get(y.i, 0.0))
		return a < z or (a == z and x.i < y.i))
	if not taking and c.t == "town": spots.erase(c)      # that place belongs to its garrison
	var line: Array = men.duplicate()
	line.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := _rank(x) * 4 + HexMap.dist(x, c)
		var z := _rank(y) * 4 + HexMap.dist(y, c)
		return a < z or (a == z and x.id < y.id))
	var out_ := {}
	for k in line.size(): out_[line[k].id] = spots[k].i if k < spots.size() else c.i
	return out_

## foot first, then horse, then whoever fights from a distance, and the general and the badly hurt last of all
static func _rank(u: Unit) -> int:
	if u.boss != "" or u.hero: return 4
	if u.hp < u.maxhp * 0.4: return 3
	return 0 if u.cls in Battle.INF else 1 if u.cls in ["cav", "ele", "chariot"] else 2

## his screen: three hexes ahead of the force, on the side your nearest army is
static func _ride_ahead(w: War, at: Cell) -> void:
	var b := w.battle
	var men := with_role(w, "screen")
	if men.is_empty(): return
	var foe: Unit = null
	for u in _ours(w): if foe == null or HexMap.dist(u, at) < HexMap.dist(foe, at): foe = u
	var to: Cell = b.hex_of(foe) if foe else _c(w, War._i(_s(w).targets[0])) if _s(w).targets.size() else at
	var spots: Array[Cell] = b.map.within(at, AHEAD).filter(func(h: Cell) -> bool: return HexMap.dist(h, at) == AHEAD and not h.edge and h.cost() < 99 and h.t != "town")
	spots.sort_custom(func(x: Cell, y: Cell) -> bool: return HexMap.dist(x, to) < HexMap.dist(y, to) or (HexMap.dist(x, to) == HexMap.dist(y, to) and x.i < y.i))
	for k in men.size():
		# it falls back from a fight
		var shy := _near_us(w, b.hex_of(men[k]), SHY) >= 2
		_s(w).posts[men[k].id] = at.i if shy or spots.is_empty() else spots[mini(k * 2, spots.size() - 1)].i

# ------------------------------------------------------------------ carrying it out

## where this company of his is sent: {beh, i, leash, face} as Plan's orders, {} to leave it to itself, as it is in an open
## field
static func order(w: War, u: Unit) -> Dictionary:
	if u.side != "B" or u.cls == "siege" or u.guard != 0 or u.routed: return {}
	var b := w.battle
	var S := _s(w)
	var here := b.hex_of(u)
	var t := w.town_at(here)
	var stay := {"beh": "hold", "i": here.i, "leash": 0, "face": true}
	# whoever is besieging a town sits on it until it falls
	if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "B": return stay
	var to: int = S.posts.get(u.id, -1)
	var role: String = S.roles.get(u.id, "")
	# shut in, everybody goes at the weakest place in your line together
	if Breakout.goes(w, u): return {"beh": "advance", "i": War._i(S.burst_at), "leash": -1, "face": true}
	if to == here.i and (role == "garrison" or not t.is_empty()): return stay
	if _held_fast(w, u): return {}
	if role == "strike" and S.stage == "done" and b.turn <= War._i(S.until): return stay
	if to < 0: return {}
	var goal := _c(w, to)
	if role == "party": return {"beh": "advance", "i": to, "leash": CLOSE, "face": true}
	if role == "screen": return {"beh": "skirmish", "i": to, "leash": 1, "face": true}
	if role != "strike": return {"beh": "advance", "i": to, "leash": 1, "face": true}
	if S.kind == "bleed" and War._i(S.sprung) > 0: return {"beh": "advance", "i": to, "leash": -1, "face": true}
	if S.stage == "march":
		# the gate is open: whoever was to take the town goes in, or the next man if he has had his turn already
		var town: Cell = goal if goal.t == "town" else null
		if town == null: for n in b.map.within(goal, CLOSE): if n.i in S.targets and not _held(w, n.i): town = n; break
		if town and not _held(w, town.i) and b.unit_at(town) == null and (to == town.i or _had_his_turn(w, town.i)): return {"beh": "advance", "i": town.i, "leash": 0, "face": true}
	return {"beh": "advance", "i": to, "leash": CLOSE, "face": true}

## whom can this company strike at. On the march his force leaves the militia of towns it hasn't come for alone.
## Battle.targets_from asks
static func in_reach(w: War, u: Unit, list: Variant) -> Variant:
	var S := _s(w)
	if u.side != "B" or S.stage != "march" or S.kind in ["", "bleed"] or S.roles.get(u.id, "") != "strike": return list
	return (list if list != null else w.battle.units).filter(func(o: Unit) -> bool: return o.side != "N" or w.battle.hex_of(o).i in S.targets)

static func _had_his_turn(w: War, town: int) -> bool:
	for id: int in _s(w).posts:
		if _s(w).posts[id] != town: continue
		var u := w.battle.unit_by_id(id)
		return u == null or not u.alive() or (u.acted and w.battle.turn_side == "B")
	return true

## men who fall on whoever took the bait do more on that turn
static func hit(w: War, a: Unit, mods: Array) -> float:
	var S := _s(w)
	if a.side != "B" or S.kind != "bleed" or War._i(S.sprung) != w.battle.turn or w.battle.turn_side != "B" or S.stage != "march" or S.roles.get(a.id, "") != "strike": return 1.0
	mods.append(["The trap", TRAP_HIT])
	return TRAP_HIT

# ------------------------------------------------------------------ what happens to it

## how near his base one of your companies has to end a turn to see what's in the square
static func sight(w: War) -> int: return LOOKOUT if Gifts.has(w, "A", "Kentoripa") else LOOKED_OUT if Gifts.has(w, "B", "Kentoripa") else SCOUT

## the player's turn is over: has any company of his ended it near enough to see the square, or in the trap
static func scout(w: War) -> void:
	var b := w.battle
	var S := _s(w)
	if not live(w): return
	var base := _c(w, War._i(S.base))
	var far := sight(w)
	if not S.seen and _near_us(w, base, far) > 0:
		S.seen = true; S.seen_on = b.turn
		_tell(w, "seen")
		b.log_chron("Your scouts got a look at %s. %s" % [w.town_at(base).name, TELLS[S.kind]], "gold")
		WarTalk.say(w, S.kind)
	if _open_to_robbers(w): _ruin(w, "robbed"); return
	if S.kind == "bleed" and War._i(S.sprung) == 0 and S.stage in ["prepare", "march"] and with_role(w, "strike").size() >= LEAST and _near_us(w, base, BITES) > 0:
		S.sprung = b.turn; S.lost = 0
		S.stage = "march"; S.since = b.turn
		if War._i(S.due) == 0: S.due = b.turn + deadline(w)
		_tell(w, "sprung")
		b.emit("banner", {"text": "It was a trap", "sub": "They were waiting behind %s" % w.town_at(base).name, "kind": "red"})
		b.log_chron("You came up to %s and his army was behind it. His men hit 25%% harder this turn." % w.town_at(base).name, "bad")

## what he needs from his trap, and by when. For whoever has seen what it is
static func trap_words(w: War) -> String:
	var S := _s(w)
	if War._i(S.sprung) == 0: return "End a turn beside the town and his army is on you. He wants two of your companies dead within %d hexes of it" % TRAP_NEAR
	var need := TRAP_LOST - War._i(S.lost)
	return "It works if he destroys %s of your companies within %d hexes of the town by turn %d. Beat his army or keep your men alive, and it has failed" % ["one more" if need == 1 else "two", TRAP_NEAR, War._i(S.sprung) + TRAP]

## he's out, and as many of your companies are at the town he left as he has there to stop them, two at the least. They needn't take the town.
## The stores are lying in the open
static func _open_to_robbers(w: War) -> bool:
	if not out(w) or _s(w).kind == "bleed": return false
	var base := _c(w, War._i(_s(w).base))
	return _ours(w).filter(func(u: Unit) -> bool: return not u.hero and u.cls != "siege" and HexMap.dist(u, base) <= ROB_NEAR).size() >= robbers(w)

## how many it takes
static func robbers(w: War) -> int:
	var base := _c(w, War._i(_s(w).base))
	return maxi(ROBBERS, w.battle.side_units("B").filter(func(u: Unit) -> bool: return not u.routed and u.boss == "" and HexMap.dist(u, base) <= 1).size())

## an army has broken in a field. Fields calls it
static func broke(w: War, f: Dictionary, side: String) -> void:
	LastThrow.broke(w, f, side)
	Counsel.broke(w, side)
	if side == "B": OurMan.freed(w)
	var S := _s(w)
	if not S.stage in ["prepare", "march", "hold"]: return
	var in_it := 0
	var all := 0
	for id: int in S.roles:
		if S.roles[id] != "strike": continue
		all += 1
		if f.B.ids.has(id): in_it += 1
	if side == "B" and all > 0 and in_it * 2 >= all:
		if S.kind != "": _ruin(w, "met")
		else: _rest(w); S.stage = "done"; S.until = w.battle.turn
	elif side == "A" and in_it > 0 and S.kind == "bleed" and War._i(S.sprung) > 0: _comes_off(w)

## a company has been destroyed, on either side. War.on_death calls it
static func fell(w: War, d: Unit) -> void:
	LastThrow.fell(w, d)
	var S := _s(w)
	if not live(w): return
	if d.side == "A" and not d.hero and S.kind == "bleed" and War._i(S.sprung) > 0 and HexMap.dist(d, _c(w, War._i(S.base))) <= TRAP_NEAR:
		S.lost = War._i(S.lost) + 1
		if S.lost >= TRAP_LOST: _comes_off(w)
	elif d.side == "B" and out(w) and S.roles.get(d.id, "") == "strike" and with_role(w, "strike").filter(func(u: Unit) -> bool: return u != d).size() + _afloat(w) < 2: _ruin(w, "met")

## a town has gone over to a side, by siege, storm or treaty. War calls it
static func took(w: War, t: Dictionary, side: String) -> void:
	LastThrow.took(w, t, side)
	var S := _s(w)
	var i := War._i(t.i)
	if side == "A" and S.prize.size() and i in S.prize.targets:
		w.battle.log_chron({"cut": "%s is yours again and the roads are open.", "starve": "%s is yours again and the carts are coming in.", "coast": "%s is yours again and your ships can sail."}[S.prize.kind] % t.name, "good")
		S.prize = {}
	if not live(w): return
	if side == "A" and i == War._i(S.base) and S.kind != "bleed": _ruin(w, "robbed")
	elif S.kind != "bleed" and out(w):
		if _all_held(w):
			if S.stage != "hold": S.stage = "hold"; S.since = w.battle.turn
		else: S.stage = "march"

## a truce, or a town given up: he lets it go
static func drop(w: War) -> void:
	if _s(w).stage in ["prepare", "march", "hold"]:
		if live(w): _tell(w, "dropped")
		_rest(w)

# ------------------------------------------------------------------ finding out

## what stands in the square of his base: {i: cell index, kind: "" / "canvas" / "cut" / "starve" / "coast" / "bleed"}
static func goods(w: War) -> Dictionary:
	if not live(w): return {"i": War._i(_s(w).base), "kind": ""}
	return {"i": War._i(_s(w).base), "kind": _s(w).kind if _s(w).seen else "canvas"}

## the four drawings on the wax tablet, in the shape of Plan.choices
static func choices() -> Array: return KINDS.map(func(k: String) -> Dictionary: return {"k": k, "n": NAMES[k], "d": TELLS[k]})

static func can_name(w: War) -> bool: return live(w) and _s(w).called == "" and w.battle.phase == "player" and not w.battle.over

## the player says what the scheme is. True when he is right. Wrong, he gives himself away: he marches a turn sooner, or has a
## turn longer if he's already out
static func name_it(w: War, kind: String) -> bool:
	if not can_name(w): return false
	var b := w.battle
	var S := _s(w)
	var right: bool = kind == S.kind
	S.called = "right" if right else "wrong"
	if right:
		S.ringed = true
		# he has them both already: your men know what to look for, and he has to hold them through one turn more
		if S.stage == "hold": S.since = b.turn
	elif S.stage == "prepare": S.march = maxi(b.turn, War._i(S.march) - 1)
	else: S.due = War._i(S.due) + 1
	_tell(w, "named", {"right": right, "said": kind})
	b.log_chron("You said he means to %s, and you were right. Ruin it and it costs him three times as much. If it comes off, it costs you half. %s" % [_means(kind), about(w)] if right else
		"You said he means to %s. He doesn't, and now he knows you're guessing. %s" % [_means(kind), "He marches a turn sooner." if S.stage == "prepare" else "He has a turn longer."], "good" if right else "bad")
	return right

## where the scheme stands, in a line, once you know which towns he's after. "" before that
static func about(w: War) -> String:
	var S := _s(w)
	if not live(w) or not S.ringed: return ""
	var names: Array = S.targets.map(func(i: int) -> String: return w.town_at(_c(w, i)).name)
	if S.kind == "bleed": return "Keep your men away from %s." % names[0]
	if _all_held(w): return "He holds %s. Take one back before he has held them for a turn." % " and ".join(names)
	var said: Array = S.targets.map(func(i: int) -> String:
		var t := w.town_at(_c(w, i))
		return "%s (%s)" % [t.name, {"A": "yours", "B": "his already", "N": "free"}[t.side]])
	return "He's after %s%s." % [" and ".join(said), " until turn %d" % War._i(S.due) if War._i(S.due) > 0 else ""]

## why no spy can be sent now, or ""
static func why_no_spy(w: War) -> String:
	if not live(w): return "He has nothing under way"
	if _s(w).spied: return "Your man is already in there"
	if w.gold("A") < SPY: return "Costs %s drachmae" % War.dr(SPY)
	return ""

## the player pays a spy: {turn: when he marches, n: how many go}, {} when he can't. Asked again it says the same for nothing
static func spy(w: War) -> Dictionary:
	var S := _s(w)
	if not S.spied:
		if why_no_spy(w) != "": return {}
		w.state.gold.A = w.gold("A") - SPY
		S.spied = true
		w.battle.emit("treasury", {})
	if not live(w): return {}
	return {"turn": War._i(S.march), "n": strength(w)}

## the king asks a captured officer one thing at supper. "where" rings the targets, "next" names the scheme after this one.
## {} when there's nobody to ask or he has nothing to tell, and then he keeps his seat
static func ask(w: War, what: String) -> Dictionary:
	var S := _s(w)
	if str(w.state.officer) == "": return {}
	if what == "where":
		if not live(w): return {}
		S.ringed = true
		w.state.officer = ""
		_tell(w, "ringed")
		return {"targets": S.targets.duplicate(), "names": S.targets.map(func(i: int) -> String: return w.town_at(_c(w, i)).name)}
	if what == "next":
		if str(S.next) == "":
			var L: Array = _order_of_choice(w).filter(func(k: String) -> bool: return k != S.kind)
			S.next = L[0]
		w.state.officer = ""
		return {"kind": S.next, "n": NAMES[S.next]}
	return {}

## the way his army will go, as cell indexes, [] unless the scheme has been named
static func road(w: War) -> Array:
	var S := _s(w)
	if not live(w) or S.called != "right" or S.kind == "bleed": return []
	var men := with_role(w, "strike")
	if men.is_empty(): return []
	return path(w, men, middle(w, men) if out(w) else _c(w, War._i(S.base)), S.targets.filter(func(i: int) -> bool: return not _held(w, i)))

## the hexes these men will march over from there to each of the places in turn
static func path(w: War, men: Array, from: Cell, places: Array) -> Array:
	var way: Array = [from.i]
	for i: int in places:
		var walk := w.battle.walk_field(slowest(men, _c(w, i)), _c(w, i))
		var at := _c(w, way.back())
		while at.i != i:
			var best: Cell = null
			for n in w.battle.map.neighbors(at): if walk.has(n.i) and (best == null or walk[n.i] < walk[best.i]): best = n
			if best == null or walk[best.i] >= walk.get(at.i, 1e9): break
			at = best
			way.append(at.i)
	return way

## the towns to ring on the map, [] until you know them
static func rings(w: War) -> Array: return _s(w).targets.duplicate() if live(w) and _s(w).ringed else []

# ------------------------------------------------------------------ what a scheme that came off does, until you take a town back

static func prize_on(w: War, kind := "") -> bool:
	var P: Dictionary = _s(w).prize
	return P.size() > 0 and (kind == "" or P.kind == kind) and P.targets.all(func(i: int) -> bool: return _held(w, i))

## a town of yours on the far side of the cut
static func beyond(w: War, t: Dictionary) -> bool: return t.get("side", "") == "A" and prize_on(w, "cut") and w.cut_off(t)

## what a town pays, as a share of what it would. War.town_income asks
static func income_k(w: War, t: Dictionary) -> float:
	if t.side != "A" or _s(w).prize.is_empty(): return 1.0
	if t.cap and prize_on(w, "starve"): return 0.0
	return CUT_PAY if beyond(w, t) else 1.0

## and what it pays besides
static func pays(w: War, side: String, t: Dictionary) -> int:
	return COAST_PAY if side == "B" and t.side == "B" and prize_on(w, "coast") and w.is_coast(w.cell(t)) else 0

## this company has nothing to eat, however near its towns are. War.supplied asks
static func starves(w: War, u: Unit) -> bool:
	if u.side != "A" or not prize_on(w, "starve"): return false
	var cap := w.cap_cell("A")
	return cap != null and HexMap.dist(u, cap) <= STARVE_NEAR

## no ship of this side can put to sea. Sea.why_not asks
static func shut_in(w: War, side: String) -> bool: return side == "A" and prize_on(w, "coast")
