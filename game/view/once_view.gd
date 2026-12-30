class_name OnceView
extends Node3D
## What a power can do once in a war (rules: Once), as the player gives it and sees it coming: the order on the general's card,
## the lines the king, a consul or an elephant could ride, the hex the engines are told to hit, and, on our turn, the road his
## rider means to take next in red. What it looks like when it happens is in OnceFilms. BattleView owns one in War.

const AIMS := ["ride", "stones"]         ## the two things aimed from here, as BattleView.aim_k
const LAYER := "once"
const GOOD := "#8fcf6a"
const BAD := "#e08a70"
const GOLD := "#eabd45"
const PEOPLE := 9950                     ## the group in the Crowd that the engines and their crews belong to
const ICON := {"king": "crown", "vow": "temple", "beasts": "c_ele", "engines": "c_siege"}
const RIDE := {"king": "Charge", "vow": "Ride at them", "beasts": "Let them loose"}

var v: BattleView
var w: War
var lines := {}                          ## the rides the chosen one could make: Once.lines
var plan := {}                           ## the one being weighed up
var at: Cell = null
var calling := false                     ## the first hex for the engines is being picked, and picking it calls them up
var coming := false                      ## companies that appear now are arriving, and the film brings them on
var engines: Array[Dictionary] = []      ## {side, rig, at, to}
var _reach := {}
var _felt := {}                          ## unit ids whose loss a film has shown
var _roads := {}                         ## unit id -> {key, node}: where his riders go next
var _names := {}                         ## unit id -> the word standing over it
var _grave: Label3D = null
var _guests: Array[int] = []

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "OnceView"

static func _n(n: int, one: String, many: String) -> String: return "%d %s" % [n, one if n == 1 else many]
func him() -> String: return w.leader("B")

# ------------------------------------------------------------------ the orders on the card

func actions(u: Unit) -> Array:
	var out := []
	var k := Once.kind(w, "A")
	var x := Once.of(w, "A")
	if u.hero and u.side == "A":
		if x.stage == "":
			var no := Once.can_call(w)
			out.append([Once.NAME[k], ask, no == "", (no + ". " if no != "" else "Once in this war. ") + short(k), ICON[k]])
		elif k == "engines" and x.stage == "here":
			var no := Once.why_no_mark(w)
			out.append(["Aim the engines · %d left" % War._i(x.salvos), start.bind("stones"), no == "", no + "." if no != "" else "Mark a hex within %d. The stones come down on it as your next turn begins." % Once.RANGE, ICON[k]])
	if Once.can_ride(w, u):
		var no := Once.why_not(v.b, u)
		if no != "" and Once.ready(w, "A") and v.b.can_order(u) and not v.moved and _after_march(u): no = "Nobody of theirs is in a straight line from here. March first"
		out.append([RIDE[k], start.bind("ride"), no == "", no + "." if no != "" else "Straight through everyone in a line, up to %d hexes, before or after the march. Once, and nobody strikes back." % Once.REACH[k], "trample" if k == "beasts" else "wedge"])
	return out

func _after_march(u: Unit) -> bool:
	var rg := v.b.move_range(u)
	for i: int in rg: if Once.lines(v.b, u, v.b.map.cells[i]).size(): return true
	return false

static func short(k: String) -> String:
	return {"king": "Alexander comes himself, and he can charge once.", "vow": "Your consul gives himself and their army to the gods, and rides at them alone.",
		"beasts": "Three companies of elephants come up from the ships.", "engines": "The stone-throwers of Dionysius come up behind you, with three loads."}[k]

func about(k: String) -> String:
	var me := v.b.hero_name
	match k:
		"king": return "Alexander joins %s here with his Companions and stays %d turns. Ours within %d hexes gain %d morale and theirs lose %d.\n[color=%s]From next turn he can charge once: straight through everyone in a line, up to %d hexes, and nobody strikes back.[/color]\n[color=%s]If they cut him down you lose %d will.[/color]" % [me, Once.STAYS, Once.CHEER_AT, Once.CHEER, Once.CHEER, GOOD, Once.REACH.king, BAD, -Once.KILLED]
		"vow": return "%s covers his head and says the words.\n[color=%s]From next turn he can ride at them alone, straight through everyone in a line, up to %d hexes.[/color] It kills him, and for %d turns ours within %d hexes of the place don't run and hit %d%% harder.\n[color=%s]If he finds nobody to ride at in %d turns you lose %d will.[/color]" % [me, GOOD, Once.REACH.vow, Once.GIVEN_FOR, Once.GIVEN, roundi((Once.HARDER - 1.0) * 100), BAD, Once.STAYS, -Once.REFUSED]
		"beasts": return "Three companies of elephants come up beside %s. Nobody has to pay them.\n[color=%s]From next turn each of them can be let loose once: straight over everyone in a line, up to %d hexes.[/color]\n[color=%s]That means ours as well. Spears that stop them send them back the way they came.[/color]" % [me, GOOD, Once.REACH.beasts, BAD]
	return "The old engines come up behind %s with stones for %d throws.\n[color=%s]Mark a hex within %d of him. As your next turn begins the stones do %d damage there and %d to everyone beside it, and they knock down walls.[/color]\n[color=%s]Everybody can see where they're aimed. They hit ours too.[/color]" % [me, Once.SALVOS, GOOD, Once.RANGE, Once.HIT, Once.ROUND, BAD]

func ask() -> void:
	if v.busy or Once.can_call(w) != "": return
	if v.aim_k != "": v.aim_stop()
	v.plan = {}
	Audio.sfx("click")
	var k := Once.kind(w, "A")
	var t := about(k) + "\nYou can do this once in the whole war."
	v.hud.show_order(Once.NAME[k], t, ["Pick the first hex", _first_hex] if k == "engines" else [{"king": "Send for him", "vow": "Say the words", "beasts": "Bring them up"}[k], call_it.bind(null)],
		func() -> void: v.hud.hide_forecast(), "Not yet")

func _first_hex() -> void:
	calling = true
	start("stones")

func call_it(c: Cell) -> void:
	if v.busy: return
	v.busy = true
	v._clear_sel()
	v.field.clear_marks()
	v.hud.hide_forecast()
	v.hud.show_unit(null, v.b)
	v.hud.set_actions([])
	v._did(["once"])
	Once.call_it(w, "A", c)
	await v.play(v.b.take_events())
	v.busy = false
	await v._after()

# ------------------------------------------------------------------ choosing

func start(k: String) -> void:
	var b := v.b
	if v.busy or b.phase != "player" or b.over or v.hud.dialogue_open(): return
	if v.aim_k == k: v.aim_stop(); return
	var first := calling
	if v.aim_k != "": v.aim_stop()
	calling = first
	if k == "ride":
		if v.sel == null or Once.why_not(b, v.sel) != "": return
		lines = Once.lines(b, v.sel)
		v.hud.say_hint("Pick a company in the way, or the hex to come out on")
	else:
		if not calling and Once.why_no_mark(w) != "": return
		_reach = Once.zone(w, "A")
		v.hud.say_hint("%s the hex where the stones should land. They come down as your next turn begins" % ("Tap" if v.touch else "Click"))
	v.plan = {}
	plan = {}
	at = null
	v.hud.hide_forecast()
	v.field.clear_marks("path")
	v.hover_cell = null
	v.aim_k = k
	Audio.sfx("click")
	_look_over()
	v._marks()

## everything there is to choose between has to be on the screen
func _look_over() -> void:
	var pts: Array[Vector3] = []
	if v.aim_k == "ride":
		pts.append(v.nodes[v.sel.id].position)
		for i: int in lines: for o: Unit in lines[i].hits: if v.nodes.has(o.id): pts.append(v.nodes[o.id].position)
	else:
		for u in v.b.side_units("B"): if v.nodes.has(u.id) and _reach.has(v.b.hex_of(u).i): pts.append(v.nodes[u.id].position)
		var g := v.b.hero_of("A")
		if g and v.nodes.has(g.id): pts.append(v.nodes[g.id].position)
	if pts.size() < 2: return
	v.show_all(pts, 34.0, 230.0)

func drop() -> void:
	lines = {}
	plan = {}
	at = null
	calling = false
	_reach = {}
	v.hud.hover_tip("")
	v.hud.hide_forecast()

func aim_marks() -> void:
	if v.aim_k == "stones":
		for i: int in _reach: v.field.mark(v.b.map.cells[i], "throw", "range")
		return
	for i: int in lines:
		var L: Dictionary = lines[i]
		v.field.mark(L.to, "move", "range")
		for o: Unit in L.hits: v.field.mark(v.b.hex_of(o), "danger" if o.side == "A" else "held" if o == L.held else "target", "range")
	if v.sel: v.field.mark(v.b.hex_of(v.sel), "sel", "range")

func aim_hover(c: Cell) -> void:
	if plan.size(): return
	at = c
	v.field.clear_marks("path")
	if v.aim_k == "stones":
		if c == null or not _reach.has(c.i): v.hud.hover_tip(""); return
		_stones_on(c, "path")
		v.hud.hover_tip(stone_words(c))
		return
	var L := line_to(c)
	_show_line(L)
	v.hud.hover_tip("[b]%s[/b]\n%s" % [title(v.sel, L), hits(v.sel, L)] if L.size() else "")

func _stones_on(c: Cell, layer: String) -> void:
	for n in v.b.map.within(c, 1): v.field.mark(n, "target" if n == c else "danger", layer)

func stone_words(c: Cell) -> String:
	var on := Once.under(v.b, c)
	var t := "[b]The stones land here[/b]"
	var town := w.town_at(c)
	if town.size() and town.side != "A" and War._i(w.bld(town).get("walls", 0)) > 0: t += "\n[color=%s]They bring a wall down at %s[/color]" % [GOOD, town.name]
	if on.is_empty(): return t + "\nNobody is standing there now"
	for f: Dictionary in on:
		var u := v.b.unit_by_id(int(f.id))
		t += "\n[color=%s]%s%s  [b]-%d[/b] of %d%s[/color]" % [BAD if u.side == "A" else GOOD, u.name, ", ours" if u.side == "A" else "", mini(int(f.dmg), roundi(u.hp)), roundi(u.hp), ", destroyed" if f.dies else ""]
	return t + "\nIf they're still there next turn"

func _show_line(L: Dictionary) -> void:
	v.field.clear_marks("path")
	if L.is_empty(): return
	for c: Cell in L.path: v.field.mark(c, "path", "path")
	v.field.mark(L.to, "dest", "path")

## the ride that comes out on this hex, or the one that stops there, or the shortest that goes through it
func line_to(c: Cell) -> Dictionary:
	if c == null: return {}
	if lines.has(c.i): return lines[c.i]
	var best := {}
	for i: int in lines:
		var L: Dictionary = lines[i]
		if L.hits.any(func(o: Unit) -> bool: return v.b.hex_of(o) == c) and (best.is_empty() or L.path.size() < best.path.size()): best = L
	return best

func title(u: Unit, L: Dictionary) -> String:
	if L.held: return ("%s stop him" if u.cls != "ele" else "%s stop them") % L.held.name if L.hits.size() == 1 else "Through %s, and then stopped" % (L.hits[0].name if L.hits.size() == 2 else "%d companies" % (L.hits.size() - 1))
	return "Straight %s %s" % ["over" if u.cls == "ele" else "through", L.hits[0].name if L.hits.size() == 1 else "%d companies" % L.hits.size()]

func hits(u: Unit, L: Dictionary) -> String:
	var out: Array[String] = []
	for f: Dictionary in Once.forecast(v.b, u, L):
		var o := v.b.unit_by_id(int(f.id))
		var ours := o.side == "A"
		out.append("%s%s  [color=%s][b]-%d[/b][/color] of %d%s%s" % [o.name, ", ours" if ours else "", BAD if ours else GOOD, mini(int(f.dmg), roundi(o.hp)), roundi(o.hp),
			"  [color=%s]destroyed[/color]" % (BAD if ours else GOLD) if f.dies else "", "  [color=%s]they stand and stop %s[/color]" % [BAD, "him" if u.cls != "ele" else "them"] if f.held else ""])
	return "\n".join(out)

func aim_tap(h: Cell) -> void:
	if v.aim_k == "stones":
		if h == null or not _reach.has(h.i): v.hud.banner("Out of reach", "The engines throw %d hexes from %s" % [Once.RANGE, v.b.hero_name]); return
		if v.touch and at != h: aim_hover(h); return
		if calling: calling = false; v.aim_stop(); await call_it(h); return
		v.aim_stop()
		if v.busy: return
		v.busy = true
		Once.mark(w, "A", h)
		await v.play(v.b.take_events())
		v.busy = false
		v._refresh()
		return
	var L := line_to(h)
	if L.is_empty():
		if plan.is_empty(): v.aim_stop()
		else: _unplan()
		return
	if plan.size() and plan.key == L.key: await ride(L.key); return
	plan = L
	v.hud.hover_tip("")
	_show_line(L)
	_panel(v.sel, L)

func _unplan() -> void:
	plan = {}
	v.hud.hide_forecast()
	v.field.clear_marks("path")

func _panel(u: Unit, L: Dictionary) -> void:
	var k := Once.kind(w, "A")
	var t := hits(u, L) + "\n%s %d morale as well, and nobody strikes back.\n" % ["They lose" if L.hits.size() == 1 else "Each of them loses", Once.SHOCK]
	if L.held: t += "[color=%s]%s are facing it with friends right behind them. It goes no farther, and does them half the harm.[/color]\n" % [BAD, L.held.name]
	if k == "vow": t += "[color=%s]He won't come back from it.[/color]" % GOLD
	else:
		var near := 0
		for o in v.b.side_units("B"): if not o in L.hits and not o.routed and HexMap.dist(o, L.to) <= 2: near += 1
		if near and k == "king": t += "[color=%s]%s will be close to him where he comes out.[/color]" % [BAD, _n(near, "other company", "other companies")]
	v.hud.show_order(title(u, L), t, [RIDE[k], func() -> void: ride(int(L.key))], _unplan)

func ride(key: int) -> void:
	if v.busy or v.sel == null: return
	v.busy = true
	var u := v.sel
	v._clear_sel()
	v.field.clear_marks()
	if v.prompts: v.prompts.did("ride"); v.prompts.close()
	v.hud.show_unit(null, v.b)
	v.hud.set_actions([])
	Once.ride(v.b, u, key)
	await v.play(v.b.take_events())
	v.busy = false
	await v._after()

# ------------------------------------------------------------------ what is on the ground

## where his rider goes next, what the stones are aimed at, and who is standing over a consul's body
func marks() -> void:
	v.field.clear_marks(LAYER)
	var b := v.b
	var on := b.phase == "player" and not b.over
	var going := {}
	if on:
		for u in Once.riders(w, "B"):
			var L := next(u)
			if L.is_empty(): continue
			going[u.id] = L
			for o: Unit in L.hits: v.field.mark(b.hex_of(o), "held" if o == L.held else "target", LAYER)
		for side: String in ["A", "B"]:
			var x := Once.of(w, side)
			if x.stage == "here" and War._i(x.mark) >= 0 and v.aim_k != "stones": _stones_on(b.map.cells[War._i(x.mark)], LAYER)
			if Once._held(w, side):
				for u in b.side_units(side): if not u.routed and Once.fast(b, u): v.field.mark(b.hex_of(u), "held", LAYER)
	for id: int in _roads.keys(): if not going.has(id): _roads[id].node.queue_free(); _roads.erase(id)
	for id: int in going: _road(id, going[id])

## the ride his man would make as things stand, {} when he hasn't one
func next(u: Unit) -> Dictionary: return {} if v.b.phase != "player" else Once.next(w, u)

func _road(id: int, L: Dictionary) -> void:
	var u := v.b.unit_by_id(id)
	var pts: Array[Vector3] = [v.field.cell_pos(v.b.hex_of(u))]
	for c: Cell in L.path: pts.append(v.field.cell_pos(c))
	if L.held: pts.append(pts[-1].lerp(v.field.cell_pos(v.b.hex_of(L.held)), 0.55))
	elif L.hits.size():
		# nobody's ground to come out on: he goes through the last of them all the same
		var end := v.field.cell_pos(v.b.hex_of(L.hits[-1]))
		if end.distance_to(pts[0]) > pts[-1].distance_to(pts[0]): pts.append(end)
	if pts.size() < 2: return
	var key := str(pts)
	if _roads.has(id):
		if _roads[id].key == key: return
		_roads[id].node.queue_free()
	# over the heads of the men it goes through, or nobody would see it for them
	var a := GroundArrow.make(pts, func(x: float, z: float) -> float: return float(v._height.call(x, z)) + 3.1, Color(1.0, 0.24, 0.12, 1.0), 1.3)
	add_child(a)
	_roads[id] = {"key": key, "node": a}

func sync() -> void:
	coming = false
	_felt.clear()
	var want := {}
	for side: String in ["A", "B"]:
		for u in Once.riders(w, side):
			var ele := u.cls == "ele"
			if ele: continue
			var x := Once.of(w, side)
			var left := maxi(0, War._i(x.until) - maxi(v.b.turn, War._i(x.turn) + 1) + 1)
			want[u.id] = ["The dead king" if side == "B" and u.king else "Alexander" if u.king else "Vowed to the dead", "" if left == 0 or side == "B" else _n(left, "turn", "turns"), side]
	for id: int in _names.keys():
		if not want.has(id) or not v.nodes.has(id) or not is_instance_valid(_names[id]):
			if is_instance_valid(_names[id]): _names[id].queue_free()
			_names.erase(id)
	for id: int in want:
		if not v.nodes.has(id): continue
		if not _names.has(id):
			var l := v._place_name("", Color("#ff9d86") if want[id][2] == "B" else Color("#ffd98a"), 54)
			l.reparent(v.nodes[id], false)
			l.position = Vector3(0, 7.4, 0)
			_names[id] = l
		(_names[id] as Label3D).text = want[id][0] + ("" if want[id][1] == "" else " · " + want[id][1])
	_mourn()
	_place_engines()

## where the consul fell, for as long as it matters
func _mourn() -> void:
	for side: String in ["A", "B"]:
		if not Once._held(w, side): continue
		if _grave == null: _grave = v._place_name("", Color("#fffaf0"), 34); _grave.reparent(self)
		var left := War._i(Once.of(w, side).until) - v.b.turn + 1
		_grave.text = "%s died here · %s" % [w.leader(side), _n(left, "turn", "turns")]
		_grave.position = v.field.cell_pos(Once._at(w, side)) + Vector3(0, 1.2, 0)
		_grave.visible = true
		return
	if _grave: _grave.visible = false

# ------------------------------------------------------------------ the engines behind him

func _place_engines() -> void:
	for side: String in ["A", "B"]:
		var on := Once.here(w, side) and Once.kind(w, side) == "engines"
		var mine := engines.filter(func(e: Dictionary) -> bool: return e.side == side)
		if not on:
			for e: Dictionary in mine: _pack(e)
			continue
		var g := Once.host(w, side)
		if g == null or v.crowd == null or not Crowd.has_kit("engine"): continue
		if mine.is_empty():
			for i in 2:
				var rig := BeastRig.make(v.crowd, "engine", UnitNode.CLOTH.syr, 0.2 + 0.3 * i, PEOPLE + engines.size(), "syr")
				if rig: mine.append({"side": side, "rig": rig, "at": Vector3.ZERO, "to": Vector3.ZERO, "home": null}); engines.append(mine[-1])
		var foes := v._centre("B" if side == "A" else "A")
		var x := Once.of(w, side)
		var to := v.field.cell_pos(v.b.map.cells[War._i(x.mark)]) if War._i(x.mark) >= 0 else foes
		var c: Cell = mine[0].home if mine.size() else null
		if c == null or v.b.unit_at(c) or HexMap.dist(c, g) > 2:
			var free := Once._beside(w, g, 1)
			if free.size(): c = free[0]
		if c == null: continue
		var mid := v.field.cell_pos(c)
		var way := (to - mid) * Vector3(1, 0, 1)
		var side_ := way.normalized().cross(Vector3.UP) if way.length() > 1.0 else Vector3.RIGHT
		for i in mine.size():
			mine[i].home = c
			mine[i].at = mid + side_ * (1.35 if i else -1.35)
			mine[i].to = to

func _pack(e: Dictionary) -> void:
	for h: int in (e.rig as BeastRig).handles(): v.crowd.remove(h)
	engines.erase(e)

func _process(d: float) -> void:
	for e in engines:
		var p: Vector3 = e.at
		p.y = float(v._height.call(p.x, p.z))
		var way: Vector3 = (e.to - p) * Vector3(1, 0, 1)
		if way.length() < 1.0: way = Vector3.FORWARD
		e.rig.xf = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP), p)
		e.rig.update(d)
	var show := v.b.phase == "player" and not v.busy
	for id: int in _roads: _roads[id].node.visible = show

# ------------------------------------------------------------------ words

## what a hex, or whoever stands on it, has to do with any of this
func words(c: Cell) -> String:
	if c == null or v.b.phase != "player": return ""
	var out := ""
	var u := v.b.unit_at(c)
	if u and u.side == "B" and Once.can_ride(w, u):
		var L := next(u)
		if u.king: out = "[color=%s]Alexander, and he's alive.[/color] He charges once, in a straight line, and goes home. Cut him down and Macedon loses %d will." % [BAD, -Once.KILLED]
		elif Once.veiled(w, u): out = "[color=%s]He has given himself to the dead.[/color] He'll ride at us alone and it will kill him, and then nobody near the place runs for %d turns. If nobody is in a straight line from him for %d turns, it comes to nothing." % [BAD, Once.GIVEN_FOR, Once.STAYS]
		else: out = "[color=%s]They'll be let loose once,[/color] straight over whoever is in the way. If they're stopped they turn on their own people." % BAD
		if L.size(): out += "\nAs we stand now: %s." % title(u, L)
		else: out += "\nAs we stand now he has nobody to ride at." if u.cls != "ele" else "\nAs we stand now there's nobody in their way."
		return out
	for id: int in _roads:
		var r := v.b.unit_by_id(id)
		if r == null: continue
		var L := next(r)
		if L.is_empty() or not (c in L.path or u and u in L.hits): continue
		var who := "The dead king means to ride" if r.king else "%s means to ride" % r.name if r.cls != "ele" else "The elephants mean to come"
		out = "[color=%s]%s through here next turn.[/color]" % [BAD, who]
		if u and u == L.held: return "[color=%s]%s stop here.[/color] They're facing it with friends right behind them." % [GOOD, "He'd" if r.cls != "ele" else "They'd"]
		if u and u.side == "A":
			for f: Dictionary in Once.forecast(v.b, r, L): if f.id == u.id: out += " [b]-%d[/b]%s." % [int(f.dmg), " and they're destroyed" if f.dies else ""]
		return out + "\nMove off the line, or meet it with spears, pikes or heavy foot facing it and a friend right behind them."
	for side: String in ["A", "B"]:
		var x := Once.of(w, side)
		if x.stage == "here" and War._i(x.mark) >= 0 and HexMap.dist(c, v.b.map.cells[War._i(x.mark)]) <= 1:
			return "[color=%s]%s stones come down here as %s turn begins. %d damage to anyone on it.[/color]" % [BAD if side == "B" else GOLD, "His" if side == "B" else "Our", "his next" if side == "B" else "our next", Once.HIT if c.i == War._i(x.mark) else Once.ROUND]
		if Once._held(w, side) and u and u.side == side and Once.fast(v.b, u): out = "[color=%s]They saw their consul die. They don't run and they hit %d%% harder.[/color]" % [BAD if side == "B" else GOOD, roundi((Once.HARDER - 1.0) * 100)]
	return out

func teach() -> void:
	if v.prompts == null: return
	if Once.can_call(w) == "": v.prompts.ask("once")
	if Once.ready(w, "A") and Once.kind(w, "A") != "engines": v.prompts.ask("ride")
	if _roads.size(): v.prompts.ask("hisride")
	if War._i(Once.of(w, "B").mark) >= 0: v.prompts.ask("hisstones")

# ------------------------------------------------------------------ what happens

## true when there's nothing more to show about it
func play(e: Dictionary) -> bool:
	match str(e.e):
		"once": await OnceFilms.play(self, e); return true
		"spawn":
			if not coming or KingCharge.quick(v): return false
			return true              # the film brings them on
		"hurt":
			if str(e.get("why", "")) != "engines" or not _felt.erase(int(e.id)): return false
			var n: UnitNode = v.nodes.get(int(e.id))
			if n and absf(n.hp - float(e.hp)) > 0.5: n.set_hp(float(e.hp))
			return true
	return false

func shown(id: int) -> void: _felt[id] = true

# ------------------------------------------------------------------ before the war

## drawn once behind the loading card
func warm(stage: Node3D, spot: Vector3) -> void:
	var kits: Array[String] = []
	for side: String in ["A", "B"]:
		match Once.kind(w, side):
			"king": kits.append_array(["cav_king", "horse_king", "cav_mac", "horse", "king|mac|w_lance", "std|royal|w_lance"]); KingCharge.warm(stage, spot)
			"vow": kits.append_array(["cav", "horse", "veil|rom|w_lance", "std|rom|w_lance"])
			"beasts": kits.append("elephant_afr")
			"engines": kits.append("engine")
	for k in kits:
		if "|" not in k and not Crowd.has_kit(k): continue
		for l: String in (Crowd.LODS + ["@dot"] if "|" not in k else [""]): Crowd.mesh(k + l)
		var h := v.crowd.add(k, UnitNode.CLOTH.mac, 0.3, PEOPLE)
		v.crowd.place(h, Transform3D(Basis(), spot))
		_guests.append(h)
	stage.add_child(GroundArrow.make([spot, spot + Vector3(3, 0, 0)] as Array[Vector3], v._height, GroundArrow.RED))

func warmed() -> void:
	for h in _guests: v.crowd.remove(h)
	_guests.clear()
