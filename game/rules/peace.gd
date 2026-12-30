class_name Peace
extends RefCounted
## How a war ends: who asks, what the winner can afford to ask for, what is kept for the next war between the same two
## powers, and the truce you can buy with a town.
##
## He sends a herald at the start of your turn when his will first reaches 40, and again at 20. You sign or refuse. You can
## ask him yourself when your will is under 60, and that is a loss. At 0 a side signs at once. What the winner has to spend
## is a share of everything on the table: a third when he's as worn out as the loser, more the more will he has left over
## him, and never enough for all of it.
##
## War.state.peace: {asked: the marks at which his herald still has to come, herald: is one waiting, refused: how many
## times, truce: turns left of one, gave: has a town been given up this war, terms: what was signed, {} until it is,
## by: the side that writes them, "" while the war goes on}
## War.state.why: "" while it goes on, then "peace" (he asked and you signed), "signed" (will at 0), "asked" (you asked),
## "army" (the last company)
## Once a war you have won is over and terms is still {}, the table is waiting for you (owed). The battle is over by then, so
## nothing moves behind it, and a save made there comes back to it.
##
## A treaty is {by, of: powers, towns: [names], tribute, hostages, oath}, and War.create takes it. The file keeps one for
## each pair of powers, and take() reads it and strikes it out, since it is used once.

static var path := "user://treaties.json"

const ASKS_AT := [40, 20]
const MAY_ASK := 60            ## you can ask when your will is under this
const NEARLY := 2              ## he won't talk with this many turns or fewer left of his scheme
const TOWN := 10
const SEAT := 40
const TRIBUTE := 15
const HOSTAGES := 20
const OATH := 25
const OATH_HELD := 10          ## when you're holding his general
const CHEST := 150             ## the tribute, in tens of drachmae
const GOODWILL := 60           ## where a town in the treaty starts the next war
const HANDED := 10             ## more to spend for each captain of his you hand back
const LATE := 4                ## the turn your general comes when the oath was yours
const RAISES := 2              ## companies he raises when you send his herald away
const TRUCE := 4               ## turns
const CONGRESS := 15           ## more to spend for whoever holds Gela

## what is on the table, for whoever writes the terms
const TERMS := {
	"town": {"n": "Town", "d": "It stays yours. In your next war with him it starts with 60 goodwill to you."},
	"seat": {"n": "His seat", "d": "It stays yours. He starts your next war with no wall round it."},
	"tribute": {"n": "Tribute", "d": "1,500 drachmae of his go into your chest when your next war starts."},
	"hostages": {"n": "Hostages", "d": "You know what his first scheme is in your next war."},
	"oath": {"n": "His general’s oath", "d": "He stays out of your next war, and his side starts it a company short."},
	"captain": {"n": "Hand back a captain", "d": "10 more to spend. He goes home and leads against you in the next war. Keep him and he doesn’t."},
}
## what each of them asks for first when he writes the terms. After that he takes towns
const WANTS := {"car": ["tribute"], "rom": ["hostages"], "mac": ["oath"], "syr": []}

static func fresh() -> Dictionary: return {"asked": ASKS_AT.duplicate(), "herald": false, "refused": 0, "truce": 0, "gave": false, "terms": {}, "by": ""}

static func _foe(side: String) -> String: return "B" if side == "A" else "A"
static func _name(w: War, side: String) -> String: return War.FAC[w.fac_of(side)].n
## who comes to talk: his general, or his second when you have him
static func _him(w: War) -> String: return w.leader("B")

# ------------------------------------------------------------------ the terms

const NARROW := 1.0 / 3.0      ## the share of everything on the table a winner can pay for when both sides are worn out alike
const CRUSHING := 0.8          ## and when he's as fresh as the day he landed
const MOST := 110              ## however much there is on the table
const STONE := 5               ## the terms are priced in fives

## everything he could ask for, added up
static func table(w: War, winner: String) -> int:
	var n := TRIBUTE + HOSTAGES + price(w, winner, "oath")
	for t: Dictionary in towns(w, winner): n += price(w, winner, "town", t)
	return n

## what the winner has to spend. The more will he has left over the loser's, the bigger his share of the table, and it is
## never the whole of it
static func budget(w: War, winner: String) -> int:
	var ahead := clampf((Will.of(w, winner) - Will.of(w, _foe(winner))) / float(Will.START), 0.0, 1.0)
	var all := table(w, winner)
	var n := int(all * lerpf(NARROW, CRUSHING, ahead)) + (CONGRESS if Gifts.has(w, winner, "Gela") else 0)
	var most := clampi(all - 2 * TOWN, TOWN, MOST)
	return mini(clampi(n / STONE * STONE, TOWN, most) + (HANDED * freed(w).size() if winner == "A" else 0), maxi(most, all - TOWN))

## his captains whom you mean to send home with the herald
static func freed(w: War) -> Array: return WarCaptains.prisoners(w).filter(func(c: Dictionary) -> bool: return c.freed)

## hand one of them back, or think better of it, while the terms are still yours to write. budget() counts him at once, so
## do it before the terms are chosen. Nobody asked is a captain kept
static func hand_back(w: War, id: String, yes := true) -> void:
	if not offers(w) and not owed(w): return
	for c: Dictionary in WarCaptains.prisoners(w): if c.id == id: c.freed = yes

## is this the town the loser would start his next war in
static func is_seat(w: War, side: String, t: Dictionary) -> bool:
	var fac := w.fac_of(side)
	return t.name == War.SEAT[fac] if War.SEAT.has(fac) else War._i(t.i) == War._i(w.state["cap" + side])

## term: "town" (with the town), "tribute", "hostages" or "oath"
static func price(w: War, winner: String, term: String, town := {}) -> int:
	match term:
		"town": return SEAT if is_seat(w, _foe(winner), town) else TOWN
		"tribute": return TRIBUTE
		"hostages": return HOSTAGES
		"oath": return OATH_HELD if War._i(w.state.generalDown[_foe(winner)]) < 0 and not Once.given(w, _foe(winner)) else OATH
	return 0

## the towns the winner can put on the list: the ones the loser holds, and the ones that were the loser's and have been
## taken from him, which go back if they are left off. Free towns the winner took are his already
static func towns(w: War, winner: String) -> Array:
	var loser := _foe(winner)
	var out: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.side == loser or (t.side == winner and t.of == loser))
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var p := w.town_worth(winner, x)
		var q := w.town_worth(winner, y)
		return p > q or (p == q and War._i(x.i) < War._i(y.i)))
	return out

static func cost(w: War, winner: String, terms: Dictionary) -> int:
	var n := 0
	for k: String in ["oath", "hostages", "tribute"]: if terms.get(k, false): n += price(w, winner, k)
	for i: int in terms.get("towns", []): n += price(w, winner, "town", w.town_at(w.battle.map.cells[i]))
	return n

## the terms as they can be signed: every key there, nothing the winner can't afford and no town that isn't on the table
static func _fair(w: War, winner: String, terms: Dictionary) -> Dictionary:
	var left := budget(w, winner)
	var out := {"towns": [], "tribute": false, "hostages": false, "oath": false}
	for k: String in ["oath", "hostages", "tribute"]:
		if terms.get(k, false) and price(w, winner, k) <= left:
			out[k] = true
			left -= price(w, winner, k)
	var open: Array = towns(w, winner).map(func(t: Dictionary) -> int: return War._i(t.i))
	for x: Variant in terms.get("towns", []):
		var i := int(x)
		if not i in open or i in out.towns: continue
		var p := price(w, winner, "town", w.town_at(w.battle.map.cells[i]))
		if p > left: continue
		out.towns.append(i)
		left -= p
	return out

## how he spends what he has: his own first want, then towns by what they're worth to him, and a seat only when there's
## enough left over
static func his_terms(w: War) -> Dictionary:
	var out := {"towns": [], "tribute": false, "hostages": false, "oath": false}
	for k: String in WANTS[w.state.foe]: out[k] = true
	var all := towns(w, "B")
	for seat: bool in [false, true]:
		for t: Dictionary in all: if is_seat(w, "A", t) == seat: out.towns.append(War._i(t.i))
	return _fair(w, "B", out)

# ------------------------------------------------------------------ signing

## the war is over and this side writes the terms. Yours wait for the table, his are written at once
static func close(w: War, winner: String, why: String) -> void:
	var S: Dictionary = w.state
	if S.why != "": return
	S.why = why
	S.peace.by = winner
	S.peace.herald = false
	S.end = {"A": w.held("A"), "B": w.held("B"), "of": S.towns.size(), "need": w.need(), "turn": w.battle.turn}
	if winner == "B": _settle(w, "B", his_terms(w))

## is the table waiting for you to write the terms of a war you've won
static func owed(w: War) -> bool: return w.state.why != "" and w.state.peace.by == "A" and w.state.peace.terms.is_empty()

## terms: {towns: [cell indexes], tribute, hostages, oath: bool}. You sign when his herald is waiting, or at the table once
## the war is won. Anything you can't afford is left off
static func sign(w: War, winner: String, terms: Dictionary) -> void:
	if winner == "A" and w.state.why == "" and offers(w): close(w, "A", "peace")
	if winner != "A" or not owed(w): return
	_settle(w, "A", terms)
	w.battle.check_end()

static func _settle(w: War, winner: String, terms: Dictionary) -> void:
	var S: Dictionary = w.state
	var t2 := _fair(w, winner, terms)
	S.peace.terms = t2
	var loser := _foe(winner)
	for t: Dictionary in S.towns:
		var to: String = winner if War._i(t.i) in t2.towns else loser if t.side == winner and t.of == loser else str(t.side)
		if to == t.side: continue
		t.side = to; t.own = w.fac_of(to); t.siege = {}; t.unrest = 0
		w.cell(t).own = t.own
		w.emit_town(t)
	w.battle.emit("peace", {"terms": t2, "winner": winner})
	w.battle.log_chron("%s signed. %s" % [_name(w, loser), " ".join(words(w))], "gold" if winner == "A" else "bad")
	if not w.battle.auto: _keep(w, winner); WarCaptains.keep(w, winner)

## what was signed, a sentence for each, for the chronicle and the last screen
static func words(w: War) -> Array:
	var T: Dictionary = w.state.peace.terms
	var out := []
	if T.is_empty(): return out
	var by: String = w.state.peace.by
	var mine := by == "A"
	var names: Array = T.towns.map(func(i: int) -> String: return w.town_at(w.battle.map.cells[i]).name)
	if names.size(): out.append("%s %s %s." % [_list(names), "go" if names.size() > 1 else "goes", "to you" if mine else "to " + _name(w, "B")])
	if T.tribute: out.append("%s 1,500 drachmae when the next war starts." % ("%s pays" % _name(w, "B") if mine else "You pay"))
	if T.hostages: out.append("%s sends hostages." % _name(w, "B") if mine else "You send hostages.")
	if T.oath: out.append("%s swears to stay out of the next war." % DB.boss(War.FAC[w.state.foe].boss).n if mine else "%s swears to come late to the next war." % w.battle.hero_name)
	if mine and freed(w).size(): out.append("You hand back %s." % _list(freed(w).map(func(c: Dictionary) -> String: return c.name)))
	if out.is_empty(): out.append("Nobody owes anybody anything.")
	return out

static func _list(names: Array) -> String:
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]

# ------------------------------------------------------------------ his herald

static func offers(w: War) -> bool: return w.state.why == "" and bool(w.state.peace.herald)

## is anybody still fighting, or running from it, or has an army broken that nobody has gone after yet. Nobody talks until
## that's over. A field stays in the list until it is
static func _fighting(w: War) -> bool:
	return not w.state.chase.is_empty() or not w.state.fields.is_empty()

## the start of your turn, once everything else has been settled
static func turn(w: War) -> void:
	var P: Dictionary = w.state.peace
	var b := w.battle
	if not w.state.landing.is_empty() or w.state.why != "": return
	if P.truce > 0:
		P.truce -= 1
		if P.truce == 0: b.log_chron("The truce with %s is over." % _name(w, "B"), "foe")
	var his := Will.of(w, "B")
	# (nobody asks for peace with everything he has on the road)
	if P.herald or his <= 0 or _fighting(w) or LastThrow.live(w, "B"): return
	var beaten := LastThrow.asks(w)
	var due: Array = P.asked.filter(func(n: Variant) -> bool: return his <= int(n))
	if due.is_empty() and not beaten: return
	# falling past both marks at once brings one herald and not two
	P.asked = P.asked.filter(func(n: Variant) -> bool: return his > int(n))
	P.herald = true
	b.emit("herald", {})
	b.emit("banner", {"text": "A herald from %s" % _name(w, "B"), "sub": "%s wants terms" % _him(w), "kind": "gold", "what": "herald"})
	b.log_chron("%s sent a herald to ask for peace. You have %d to spend on terms." % [_him(w), budget(w, "A")], "gold")

## what is said when he comes: [{c: who, t: the line}]
static func herald_lines(w: War) -> Array:
	return [WarTalk.line(w, "herald"), WarTalk.line(w, "had")].filter(func(l: Dictionary) -> bool: return l.size() > 0)

## what is said when you go to him
static func ask_lines(w: War) -> Array: return [WarTalk.line(w, "ask")]

## the town his scheme caught you at, if one came off and still holds
static func had(w: War) -> String:
	var at: Array = w.state.scheme.get("prize", {}).get("targets", [])
	return w.town_at(w.battle.map.cells[int(at[0])]).get("name", "") if at.size() else ""

static func refuse(w: War) -> void:
	if not offers(w): return
	var b := w.battle
	w.state.peace.herald = false
	for c: Dictionary in freed(w): c.freed = false
	w.state.peace.refused += 1
	var fac: String = w.state.foe
	var home := w._muster_cell("B")
	var at: Array = w._spots(home, RAISES).slice(0, RAISES) if home else []
	for h: Cell in at: b.mk_unit(War.ARMY[fac][0], "B", h.q, h.r, {"lvl": w.levy_lvl(), "fac": fac})
	b.log_chron("You sent his herald home. %s has raised %d more companies, and your men wanted that peace." % [_him(w), at.size()], "bad")
	Will.add(w, "A", Will.SENT_AWAY, "refused")
	b.check_end()

# ------------------------------------------------------------------ asking him

## "" or why not
static func can_ask(w: War) -> String:
	if w.state.why != "" or not w.state.landing.is_empty(): return "There's nothing to ask for yet"
	if w.battle.phase != "player": return "Wait for your turn"
	if offers(w): return "His herald is already here"
	if LastThrow.live(w, "B"): return "He has staked everything on %s. He won't talk now" % LastThrow.of(w, "B").name
	if Will.of(w, "A") >= MAY_ASK: return "Your men wouldn't stand for it. Your will has to be under %d" % MAY_ASK
	if _fighting(w): return "Nobody talks while the armies are at it"
	var S: Dictionary = w.state.scheme
	var left := War._i(S.get("due", 0)) - w.battle.turn
	if S.kind != "" and S.stage in ["march", "hold"] and left <= NEARLY: return "He's nearly got what he marched for. He won't see your herald now"
	return ""

## you ask, and the war is over on his terms. {} when you can't. his_terms() shows them beforehand
static func ask(w: War) -> Dictionary:
	if can_ask(w) != "": return {}
	close(w, "B", "asked")
	w.battle.check_end()
	return w.state.peace.terms

# ------------------------------------------------------------------ a town for a truce

static func truce(w: War) -> bool: return War._i(w.state.peace.truce) > 0

## "" or why not
static func can_give(w: War, t: Dictionary) -> String:
	if t.side != "A": return "Not your town"
	if w.state.why != "" or w.battle.phase != "player": return "Wait for your turn"
	if w.state.peace.gave: return "You've already given him a town in this war"
	if t.cap: return "He knows you'd never mean it. This is your capital"
	if w.cap_cell("B") == null: return "There's nobody to give it to"
	if _fighting(w): return "Nobody talks while the armies are at it"
	if offers(w): return "His herald is here. Answer him first"
	var after: Array = w.state.scheme.targets if w.state.scheme.stage in ["prepare", "march", "hold"] else []
	if after.any(func(i: Variant) -> bool: return int(i) == War._i(t.i)): return ""
	var worths: Array = w.towns_of("A").filter(func(x: Dictionary) -> bool: return not x.cap).map(func(x: Dictionary) -> int: return w.town_worth("A", x))
	worths.sort()
	if w.town_worth("A", t) < worths[worths.size() / 2]: return "He wants a better town than this one"
	return ""

## the town is his. He leaves you alone for TRUCE of his turns and lets his scheme go
static func give_up(w: War, t: Dictionary) -> void:
	if can_give(w, t) != "": return
	var b := w.battle
	var P: Dictionary = w.state.peace
	P.gave = true
	P.truce = TRUCE
	t.side = "B"; t.of = "B"; t.own = w.state.foe; t.fav = {"A": 0, "B": 0}; t.unrest = 0; t.siege = {}
	w.cell(t).own = t.own
	# whoever stands in a town that isn't his side's marches out, and the sieges are off
	for x: Dictionary in w.state.towns:
		var u := b.unit_at(w.cell(x))
		if u == null or u.side == "N" or x.side == "N" or u.side == x.side: continue
		x.siege = {}
		var out := w._spots(w.cell(x), 1)
		if out.is_empty(): continue
		var from := b.hex_of(u)
		b.place_unit(u, out[0])
		b.emit("move", {"id": u.id, "path": [[from.q, from.r], [out[0].q, out[0].r]], "facing": u.facing})
		if x != t: w._changed(x)
	Scheme.drop(w)
	Will.add(w, "B", Will.GIVEN, "given")
	w._changed(t)
	Gifts.taken(w, null, t, "A")
	WarTalk.say(w, "give", {"town": t.name})
	b.emit("banner", {"text": "%s goes to %s" % [t.name, _name(w, "B")], "sub": "A truce for %d turns" % TRUCE, "kind": ""})
	w._log("%s given to %s for a truce" % [t.name, _name(w, "B")])
	b.log_chron("You gave %s to %s. There's a truce for %d turns. Attack them or march into one of their towns and it's over." % [t.name, _name(w, "B"), TRUCE], "gold")

## you struck him, or walked into a town of his
static func broken(w: War) -> void:
	if not truce(w): return
	w.state.peace.truce = 0
	w.battle.emit("banner", {"text": "The truce is broken", "sub": "Your men had given their word too", "kind": "red"})
	w.battle.log_chron("You broke the truce with %s." % _name(w, "B"), "bad")
	Will.add(w, "A", Will.TRUCE, "truce")

## does this company keep the truce whatever it has been told
static func _keeps(w: War, u: Unit) -> bool:
	return truce(w) and u.side != "N" and (u.side == "B" or w.battle.phase != "player" or w.battle.auto)

## who can this company strike at. In a truce his men leave yours alone, and yours do the same unless you order it yourself
## (the bot never does: it gave a town for this).
## Battle.targets_from asks, so the danger display knows it too
static func in_reach(w: War, u: Unit, list: Variant) -> Variant:
	if not _keeps(w, u): return list
	return (list if list != null else w.battle.units).filter(func(o: Unit) -> bool: return o.side == "N")

## and the towns it can't march into: {cell index: true}
static func closed(w: War, u: Unit) -> Dictionary:
	var out := {}
	if not _keeps(w, u): return out
	for t: Dictionary in w.towns_of(_foe(u.side)): out[War._i(t.i)] = true
	return out

# ------------------------------------------------------------------ what is kept for the next war

static func _pair(a: String, b: String) -> String: return "%s-%s" % ([a, b] if a < b else [b, a])

static func _file() -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return o if o is Dictionary else {}

static func _write(o: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(o))

## the bot signs nothing that lasts: a probe must not change the next player's war
static func _keep(w: War, winner: String) -> void:
	var T: Dictionary = w.state.peace.terms
	var o := _file()
	o[_pair(w.state.pfac, w.state.foe)] = {"by": w.fac_of(winner), "of": w.fac_of(_foe(winner)), "tribute": T.tribute, "hostages": T.hostages, "oath": T.oath,
		"towns": T.towns.map(func(i: int) -> String: return w.town_at(w.battle.map.cells[i]).name)}
	_write(o)

## what was signed at the end of the last war between two powers, or {}. For showing on the setup screen
static func treaty(a: String, b: String) -> Dictionary:
	var o: Variant = _file().get(_pair(a, b), {})
	return o if o is Dictionary else {}

## the same, and it is used up. For starting the war with
static func take(a: String, b: String) -> Dictionary:
	var out := treaty(a, b)
	if out.is_empty(): return out
	var o := _file()
	o.erase(_pair(a, b))
	_write(o)
	return out

## which side of this war gains by a term of the last one: "A", "B" or "" when it wasn't signed
static func due(w: War, term: String) -> String:
	var T: Dictionary = w.state.treaty
	if not T.get(term, false): return ""
	return "A" if T.get("by", "") == w.state.pfac else "B"

## the opening: tribute out of one chest into the other, the towns that remember, and the seat with its wall down. The oath
## is kept in put_ashore, and the hostages are his scheme's business
static func honour(w: War) -> void:
	var S: Dictionary = w.state
	if S.treaty.is_empty(): return
	var by := "A" if S.treaty.get("by", "") == S.pfac else "B"
	var of := _foe(by)
	if due(w, "tribute") != "":
		var n := mini(CHEST, w.gold(of))
		S.gold[of] = w.gold(of) - n
		S.gold[by] = w.gold(by) + n
	for t: Dictionary in S.towns:
		if not t.name in S.treaty.get("towns", []): continue
		if t.side == "N": t.fav[by] = GOODWILL
		elif t.side == of: w.bld(t).walls = 0
