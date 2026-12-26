class_name FreeTowns
extends RefCounted
## The free towns watch who is taking them. From the second one a power takes, the two free towns nearest it shut their gates
## each time: they build a wall if they have none, and half as many men again turn out with the militia. So the first two
## towns are to be had for the walk, and the ones after that have to be stormed and besieged, starved, bought or talked round.
## A town that joins by treaty frightens nobody. It is the same for both sides.
##
## And they fight back (answer), as each side's turn ends. A free town's militia comes out and strikes a company beside its
## walls that is hurt or has none of its own next to it, once a turn, and is back inside before anybody can answer. A town
## that was struck this turn and still stands gets a company from the nearest free town within HELP_FAR. Each town sends one
## once a war. It goes home when the town has fallen or been left alone for QUIET turns. Neither touches a side with
## goodwill in the town.
## War.state.arms: {A: free towns taken, B: the same, told: has the player heard the rule, help: {unit id of a company that
## came to help: the town, as a cell index}, done: {A, B: the turn the towns last answered that side}}. A town that has armed keeps
## `armed`: the turn it did, one that was struck `storm`: {side, turn}, and one that has sent its company `sent`: the turn.

const AFTER := 2               ## towns a power takes before the others take fright
const NEAREST := 2             ## how many of them do, each time
const FAR := 8                 ## and none farther off than this
const MORE := 1.5

static func fresh() -> Dictionary: return {"A": 0, "B": 0, "told": false, "help": {}, "done": {}}

## War._capture: this side has just taken a free town
static func fell(w: War, side: String, t: Dictionary) -> void:
	var S: Dictionary = w.state.arms
	S[side] = War._i(S[side]) + 1
	t.erase("armed")
	if S[side] < AFTER: return
	var names := []
	for c: Cell in w._nearest_towns(w.cell(t), w.state.towns.size()):
		var o := w.town_at(c)
		if names.size() >= NEAREST or HexMap.dist(c, w.cell(t)) > FAR: break
		if o.side != "N" or o.has("armed") or not o.siege.is_empty(): continue
		_arm(w, o)
		names.append(o.name)
	if names.is_empty(): return
	var who: String = "You have" if side == "A" else War.FAC[w.fac_of(side)].n + " has"
	var line := "%s %s shut %s gates." % [" and ".join(names), "have" if names.size() > 1 else "has", "their" if names.size() > 1 else "its"]
	if not S.told:
		S.told = true
		line = "%s taken two free towns and the others have noticed. " % who + line + " From now on the two nearest any town that falls will build a wall and call out more men."
	w.battle.log_chron(line, "gold")

static func _arm(w: War, t: Dictionary) -> void:
	t.armed = w.battle.turn
	var b := w.bld(t)
	b.walls = maxi(1, War._i(b.get("walls", 0)))
	var u := w.battle.unit_at(w.cell(t))
	if u and u.side == "N":
		u.maxhp = Battle.jround(u.maxhp * MORE)
		u.N = Battle.jround(u.N * MORE)
		var was := u.hp
		u.hp = u.maxhp
		w.battle.emit("heal", {"id": u.id, "v": Battle.jround(u.hp - was), "hp": u.hp})
	w.battle.emit("cell_text", {"i": War._i(t.i), "text": "Gates shut"})
	w.emit_town(t)

# ------------------------------------------------------------------ they fight back

const HURT := 0.6              ## a company with less than this share of its men is one the militia will come out for
const COWED := 0.35            ## and a militia with less than this of its own stays inside
const HELP_FAR := 4            ## hexes between a town and the one that sends to it
const HELP_MEN := 0.7          ## what the company it sends has, of a militia's strength
const HELP_MARCH := 14         ## movement: they come the whole way in a night
const QUIET := 2

static func _militia(w: War, t: Dictionary) -> Unit:
	var m := w.battle.unit_at(w.cell(t))
	return m if m != null and m.side == "N" and t.side == "N" and not m.routed else null

## does the militia of a town mind this side at all
static func _friends(t: Dictionary, side: String) -> bool: return War._i(t.fav.get(side, 0)) > 0

## would the militia come out at this company if it ended its turn at `at` with `hp` strength left, and had done `blow` to them first: "" / "hurt" / "alone"
static func why_out(w: War, t: Dictionary, u: Unit, at: Cell, hp := -1.0, blow := 0.0) -> String:
	var m := _militia(w, t)
	if m == null or u.hero or u.boss != "" or u.routed or u.side == "N" or HexMap.dist(at, w.cell(t)) != 1 or m.hp - blow < m.maxhp * COWED or _friends(t, u.side): return ""
	if (u.hp if hp < 0.0 else hp) < u.maxhp * HURT: return "hurt"
	for h in w.battle.map.neighbors(at):
		var o := w.battle.unit_at(h)
		if o != null and o != u and o.side == u.side and not o.routed: return ""
	return "alone"

static func _dmg(w: War, m: Unit, u: Unit) -> float: return maxf(1.0, float(w.battle.calc(m, u, w.battle.hex_of(m), false).dmg))

## what to say before this company marches to `at`, or strikes the militia from there and is left with `hp`: a line each
static func beware(w: War, u: Unit, at: Cell, hp := -1.0, storms := {}, blow := 0.0) -> Array[String]:
	var out: Array[String] = []
	if u == null or at == null: return out
	for t: Dictionary in w.towns_of("N"):
		var fav: Variant = t.fav.get(u.side, 0)
		if storms.get("i", -1) == t.i: t.fav[u.side] = maxi(0, War._i(fav) - 60)       # the blow costs that much of it first
		var why := why_out(w, t, u, at, hp, blow if storms.get("i", -1) == t.i else 0.0)
		if why != "": out.append("%s, they'd be struck from %s as the turn ends, for about %d" % ["Hurt" if why == "hurt" else "With nobody next to them", t.name, roundi(_dmg(w, _militia(w, t), u))])
		if storms.get("i", -1) == t.i:
			var o := _helper(w, t)
			if o.size() and not _friends(t, u.side): out.append("If %s holds this turn, %s sends a company to help" % [t.name, o.name])
		t.fav[u.side] = fav
	return out

## the free town that would send a company to this one, {} when nobody near is left to
static func _helper(w: War, t: Dictionary) -> Dictionary:
	for c: Cell in w._nearest_towns(w.cell(t), w.state.towns.size()):
		if HexMap.dist(c, w.cell(t)) > HELP_FAR: break
		var o := w.town_at(c)
		if o.side == "N" and not o.has("sent") and not o.has("storm") and _militia(w, o) != null: return o
	return {}

## War.on_attack: a side has struck at a free town's militia
static func struck(w: War, t: Dictionary, side: String) -> void: t.storm = {"side": side, "turn": w.battle.turn}

## a side's turn is ending: the free towns have their say. Once a turn, though End turn may be pressed twice in one with a pursuit
static func answer(w: War, side: String) -> void:
	var S: Dictionary = w.state.arms
	var b := w.battle
	if b.over or not w.state.landing.is_empty() or War._i(S.get_or_add("done", {}).get(side, -1)) == b.turn: return
	S.done[side] = b.turn
	for t: Dictionary in w.state.towns:
		if t.side != "N": t.erase("storm"); continue
		_sally(w, t, side)
	for id: int in S.get_or_add("help", {}).keys(): _helps(w, id, side)
	for t: Dictionary in w.towns_of("N"):
		if not t.has("storm"): continue
		if b.turn - War._i(t.storm.turn) > QUIET: t.erase("storm"); continue
		if t.storm.side != side or War._i(t.storm.turn) != b.turn or _militia(w, t) == null or _friends(t, side): continue
		var o := _helper(w, t)
		if o.size(): _send(w, o, t, side)

static func _sally(w: War, t: Dictionary, side: String) -> void:
	var b := w.battle
	var best: Unit = null
	for h in b.map.neighbors(w.cell(t)):
		var u := b.unit_at(h)
		if u != null and u.side == side and why_out(w, t, u, h) != "" and (best == null or u.hp < best.hp): best = u
	if best == null: return
	var m := _militia(w, t)
	var why := why_out(w, t, best, b.hex_of(best))
	var dmg := maxi(1, Battle.jround(_dmg(w, m, best) * b.rng.randf_range(0.92, 1.08)))
	m.facing = HexMap.dir_to(b.hex_of(m), b.hex_of(best))
	b.emit("face", {"id": m.id, "facing": m.facing})
	b.emit("clash", {"a": m.id, "d": best.id, "ranged": false})
	b.apply_damage(best, dmg, m)
	b.emit("strike", {"a": m.id, "d": best.id, "dmg": dmg, "crit": false, "flank": 0, "ranged": false, "counter": false, "hp": best.hp, "killed": not best.alive()})
	b.log_chron("The militia of %s came out at %s, who were %s, for [b]%d[/b]%s." % [t.name, b.chron_name(best), "hurt" if why == "hurt" else "on their own", dmg, "" if best.alive() else ", and they were [b]destroyed[/b]"], "bad" if side == "A" else "")

static func _send(w: War, from: Dictionary, to: Dictionary, side: String) -> void:
	var b := w.battle
	var at := w._spots(w.cell(from), 1)
	if at.is_empty(): return
	from.sent = b.turn
	var u := b.mk_unit("militia", "N", at[0].q, at[0].r, {"fac": "neu", "ai": "hold", "lvl": 1})
	u.maxhp = Battle.jround(u.maxhp * HELP_MEN); u.hp = u.maxhp
	w.state.arms.help[u.id] = War._i(to.i)
	b.log_chron("%s has sent a company to help %s." % [from.name, to.name], "bad" if side == "A" else "")
	b.emit("cell_text", {"i": War._i(to.i), "text": "Help from %s" % from.name})
	_helps(w, u.id, side)

## one of those companies: to the walls of the town it came for, and at whoever stands there
static func _helps(w: War, id: int, side: String) -> void:
	var b := w.battle
	var help: Dictionary = w.state.arms.help
	var u := b.unit_by_id(id)
	if u == null or not u.alive() or u.side != "N": help.erase(id); return
	var t := w.town_at(b.map.cells[War._i(help[id])])
	if t.is_empty() or t.side != "N" or not t.has("storm") or b.turn - War._i(t.storm.turn) > QUIET:
		help.erase(id)
		b.withdraw([u], "The men who came to help %s went home." % t.get("name", ""))
		return
	if u.routed or t.storm.side != side: return
	var c := w.cell(t)
	u.moved_now = false
	var rg := b.move_range(u, HELP_MARCH)
	var foes := b.side_units(side).filter(func(o: Unit) -> bool: return not o.routed and HexMap.dist(o, c) <= 2)
	var best: Cell = null
	var bs := -1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		if h.t == "town": continue
		var s: float = -HexMap.dist(h, c) * 10.0 + (6.0 if foes.any(func(o: Unit) -> bool: return HexMap.dist(o, h) == 1) else 0.0) - rg[i].c * 0.1
		if s > bs: bs = s; best = h
	if best != null and best != b.hex_of(u): b.move_unit(u, best, rg)
	if not u.alive(): return
	var hit := b.targets_from(u, b.hex_of(u)).filter(func(o: Unit) -> bool: return o.side == side and HexMap.dist(o, c) <= 2)
	hit.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp or (x.hp == y.hp and x.id < y.id))
	if hit.size(): b.attack(u, hit[0])
