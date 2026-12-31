class_name KingOrders
extends RefCounted
## The King's Spear and the king's charge as the player gives and sees them: the throw before turn 1, the spear on
## the field and what happens to it, throwing it on, and the line he rides. BattleView owns one and asks it.

const AIMS := ["spear", "charge"]        ## the two things aimed from here, as BattleView.aim_k

signal threw

var v: BattleView
var throwing := false          ## the line is drawn up and the spear isn't in the air yet
var zone: Dictionary = {}      ## where it can be thrown: cell index -> how far
var risk: Dictionary = {}      ## and how many enemy companies could be at each of those hexes next turn
var pick: Cell = null          ## the hex the button throws at
var at: Cell = null            ## the hex being looked at
var lines: Dictionary = {}     ## the charges he could make: landing cell index -> King.lines entry
var plan: Dictionary = {}      ## the one being weighed up
var node: SpearNode = null
var _shown := [-1, ""]
var _parted := false           ## what is said before his last ride has been said

func _init(view: BattleView) -> void: v = view

func name_of() -> String: return "The king's spear" if v.b.mode == "story" else "Your spear"

# ------------------------------------------------------------------ the throw before turn 1

func throw_step() -> void:
	var b := v.b
	if not KingSpear.on(b) or KingSpear.thrown(b): return
	zone = KingSpear.zone(b)
	if zone.is_empty(): return
	await v._breathe()
	await _count_risk(zone.keys())
	pick = _suggest()
	at = null
	throwing = true
	v.busy = false
	# both armies and the ground between them, which is where it is thrown (BattleView._open_view)
	v._first_look()
	v.rig.ease_k = 3.5
	v.hud.banner("Throw the spear", "Whoever gets to it first gains by it", "gold")
	aim(pick)
	v._refresh()
	await threw
	throwing = false
	v.busy = true
	if v.prompts: v.prompts.did("spear")
	_rest()
	v.info_unit = null
	v.field.clear_marks()
	v.hud.show_unit(null, b)
	v.hud.end_btn.disabled = true
	v.hud.obj_l.text = b.scenario.objective() if b.scenario else ""
	KingSpear.throw_at(b, pick)
	await v.play(b.take_events())
	v.hud.set_drawing(false)

## how many enemy companies could stand on each hex or next to it after their next turn. The same count as
## KingSpear.risk, made for all of them in one go
func _count_risk(cells: Array) -> void:
	var b := v.b
	var n := {}
	for i: int in cells: n[i] = 0
	for u in b.units:
		if not u.alive() or u.side != "B" or u.routed or u.ai == "watch" or u.guard: continue
		await v._breathe()
		var near := {}
		for k: int in b.move_range(u):
			for c in b.map.within(b.map.cells[k], 1): near[c.i] = true
		for i: int in n: if near.has(i): n[i] += 1
	risk = n

## what KingSpear.pick would choose, from the counts already made, but out of the trees, where it's easily lost sight of
func _suggest() -> Cell:
	var b := v.b
	var hero := b.hero_of("A")
	var runners := b.side_units("A").filter(func(u: Unit) -> bool: return KingSpear.fetches(u) and not u.ally)
	var best: Cell = null
	var top := -1e9
	for i: int in zone:
		var h: Cell = b.map.cells[i]
		var s: float = -absf(int(zone[i]) - 4) * 3.0 - risk[i] * 2.0 + b.terr_def(h, hero) * 6.0 - b.nearest_dist(h, runners) * 0.5 - (8.0 if h.t == "forest" else 0.0)
		if s > top: top = s; best = h
	return best

func refresh() -> void:
	var b := v.b
	v.hud.set_drawing(true, "%s inside the blue line to throw the spear there. A red dot means they could get to it next turn." % ("Tap" if v.touch else "Click"),
		"Throw the spear", "Throw it at the marked hex and start turn 1")
	v.field.clear_marks("range")
	v.field.clear_marks("threat")
	if v.show_threats:
		for i: int in b.danger_hexes(): if b.map.cells[i].cost() < 99: v.field.mark(b.map.cells[i], "danger", "threat")
	_mark_zone()
	v.hud.show_unit(v.info_unit, b)
	v._sync()
	if v.prompts:
		v.prompts.ask("spear")
		v.prompts.pump()

func _mark_zone() -> void:
	for i: int in zone:
		v.field.mark(v.b.map.cells[i], "throw", "range")
		if int(risk.get(i, 0)) > 0: v.field.mark(v.b.map.cells[i], "risk", "range")

## look at a hex: the ring on it, the arc to it and what it's worth
func aim(c: Cell, by_pointer := false) -> void:
	if c == null: return
	if c != at:
		at = c
		v.field.clear_marks("path")
		v.field.mark(c, "dest", "path")
		_draw_arc(_hand(), v.field.cell_pos(c))
	var t := throw_words(int(zone[c.i]), int(risk.get(c.i, 0)), v.aim_k == "spear")
	v.hud.hover_tip(t if by_pointer else "")
	if throwing: v.hud.show_words("" if by_pointer else t)

static func throw_words(d: int, foes: int, on := false) -> String:
	var t := "[b]%d hexes %s[/b]\n" % [d, "farther on" if on else "ahead"]
	t += "[color=#8fcf6a]Get there first: +%d morale for every company, +%d momentum[/color]\n" % [KingSpear.LIFT, KingSpear.momentum(d)]
	if foes == 0: t += "No enemy can get to it next turn"
	else: t += "[color=#e08a70]%s could be at it next turn[/color]" % ("1 enemy company" if foes == 1 else "%d enemy companies" % foes)
	return t

func hover(c: Cell) -> void:
	if c and zone.has(c.i): aim(c, true)
	else: aim(pick)

## off the field and onto a button: the arc goes back to the hex the button throws at
func watch() -> void:
	if throwing and at != pick and v.get_viewport().gui_get_hovered_control() != null: aim(pick)

func tap(o: Unit, h: Cell) -> void:
	if h == null or not zone.has(h.i):
		v.info_unit = o
		v.hud.show_unit(o, v.b)
		return
	# a finger covers what it points at, so the first tap only aims
	var sure := not v.touch or pick == h
	pick = h
	aim(h)
	if sure: threw.emit()

func go() -> void: threw.emit()

func _rest() -> void:
	at = null
	_draw_arc(Vector3.INF, Vector3.INF)
	v.hud.hover_tip("")
	v.hud.show_tip(null)

# ------------------------------------------------------------------ the arc it will fly

var _arc: MeshInstance3D
var _arc_mesh := ImmediateMesh.new()
var _arc_mat: StandardMaterial3D

func _hand() -> Vector3:
	var u: Unit = v.b.unit_at(KingSpear.cell(v.b)) if KingSpear.thrown(v.b) else King.unit(v.b)
	if u == null: u = v.b.hero_of("A")
	return v.field.cell_pos(v.b.hex_of(u)) + Vector3(0, 2.4, 0)

## how high it climbs on the way, as SpearNode.fly has it
static func rise(from: Vector3, to: Vector3) -> float: return clampf(from.distance_to(to) * 0.3, 2.5, 9.0)

func _draw_arc(from: Vector3, to: Vector3) -> void:
	if _arc == null:
		_arc_mat = StandardMaterial3D.new()
		_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_arc_mat.vertex_color_use_as_albedo = true
		_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_arc_mat.no_depth_test = true
		_arc = MeshInstance3D.new()
		_arc.mesh = _arc_mesh
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.add_child(_arc)
	_arc_mesh.clear_surfaces()
	_arc.visible = from != Vector3.INF
	if from == Vector3.INF: return
	# dashes that thicken toward the point, turned to the eye, each on a dark one a little wider
	var up := rise(from, to)
	var eye := v.rig.cam.global_position
	var dashes := clampi(roundi(from.distance_to(to) / 1.3), 5, 24)
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _arc_mat)
	for i in dashes:
		var a := (i + 0.12) / dashes
		var z := (i + 0.72) / dashes
		var p := from.lerp(to, a) + Vector3(0, 4.0 * a * (1.0 - a) * up, 0)
		var q := from.lerp(to, z) + Vector3(0, 4.0 * z * (1.0 - z) * up, 0)
		var side := (q - p).cross(eye - p).normalized() * lerpf(0.09, 0.2, a) * clampf(eye.distance_to(p) / 40.0, 0.7, 2.2)
		var end := (q - p).normalized() * side.length() * 0.6
		for dark in [true, false]:
			var w := side * (1.7 if dark else 1.0)
			var e := end if dark else Vector3.ZERO
			_arc_mesh.surface_set_color(Color(0.12, 0.07, 0.03, 0.55) if dark else Color(1.0, 0.88, 0.5, 0.6 + 0.4 * a))
			for x: Vector3 in [p - w - e, p + w - e, q + w + e, p - w - e, q + w + e, q - w + e]: _arc_mesh.surface_add_vertex(x)
	_arc_mesh.surface_end()

# ------------------------------------------------------------------ the spear on the field

## put it where the rules have it: after loading a battle and at the end of every show
func sync() -> void:
	var b := v.b
	if not KingSpear.thrown(b):
		if node: node.visible = false
		return
	if node and node.visible and _shown == [int(b.spear.i), str(b.spear.own)]: return
	_have()
	node.stand(v.field.cell_pos(KingSpear.cell(b)))
	node.set_own(str(b.spear.own))
	_shown = [int(b.spear.i), str(b.spear.own)]

func _have() -> void:
	if node == null:
		node = SpearNode.make()
		v.add_child(node)
	node.visible = true

## while it is ours, a thin line round the ground where our companies fight better
func marks() -> void:
	v.field.clear_marks("spear")
	if v.b.phase == "player" and KingSpear.ours(v.b):
		for c in v.b.map.within(KingSpear.cell(v.b), KingSpear.ROUND): v.field.mark(c, "held", "spear")

## what the spear's own hex says about itself, or ""
func words(c: Cell) -> String:
	var b := v.b
	if c == null or not KingSpear.thrown(b) or c.i != int(b.spear.i): return ""
	var mom := KingSpear.momentum(int(b.spear.d))
	var pay := "" if b.spear.won else " and brings you %d momentum" % mom
	match str(b.spear.own):
		"A": return "[color=#eabd45]%s, and it's ours.[/color]\nWithin %d hexes of it our companies do %d%% more damage.\nIf an enemy company ends its turn here, all of ours lose %d morale." % [name_of(), KingSpear.ROUND, roundi((KingSpear.HARD - 1.0) * 100), KingSpear.DROP]
		"B": return "[color=#e08a70]%s, and they have it.[/color]\nMarch a company here to take it back. That gives every company %d morale%s." % [name_of(), KingSpear.LIFT, pay]
	return "[color=#eabd45]%s.[/color]\nThe first company to march here gives all of them %d morale%s.\nIf an enemy company ends its turn here first, ours lose %d and their general gets the momentum." % [name_of(), KingSpear.LIFT, pay, KingSpear.DROP]

func show_event(e: Dictionary) -> void:
	if not v.b.map or v.preview: return
	var spot := v.field.cell_pos(v.b.map.cells[int(e.i)])
	match str(e.what):
		"thrown": await _fly(e, spot)
		"won":
			await v._follow(spot, 8.0)
			_have()
			node.set_own("A")
			_shown = [int(e.i), "A"]
			Audio.sfx("spear_won", spot)
			for u in v.b.side_units("A"):
				var n: UnitNode = v.nodes.get(u.id)
				if n and not u.routed: n.anim_cheer(); v._settle_later(n, 1.6)
			v.hud.set_top(v.b, v.b.scenario.objective() if v.b.scenario else "")
			v.hud.banner("We have it back" if e.get("back", false) else "The spear is ours",
				"Every company gains %d morale%s" % [KingSpear.LIFT, ". You gain %d momentum" % int(e.mom) if int(e.mom) > 0 else ""], "gold")
			await v.wait(1.5)
		"lost":
			await v._follow(spot, 8.0)
			_have()
			node.set_own("B")
			_shown = [int(e.i), "B"]
			Audio.sfx("spear_lost", spot)
			var n: UnitNode = v.nodes.get(int(e.by))
			if n: n.anim_cheer(); v._settle_later(n, 1.6)
			v.hud.set_top(v.b, v.b.scenario.objective() if v.b.scenario else "")
			v.hud.banner("They have the spear", "Every company of ours loses %d morale%s" % [KingSpear.DROP,
				". %s gains %d momentum" % [Hud.foe_general(v.b), int(e.mom)] if int(e.mom) > 0 else ""], "red")
			await v.wait(1.5)

func _fly(e: Dictionary, to: Vector3) -> void:
	var u := v.b.unit_by_id(int(e.by))
	if u and u.hero and King.unit(v.b): u = King.unit(v.b)
	var n: UnitNode = v.nodes.get(u.id) if u else null
	var from := (n.position if n else v._centre("A")) + Vector3(0, 2.4, 0)
	_have()
	node.set_own("")
	node.stand(from)
	_shown = [int(e.i), ""]
	if n: n.set_facing(HexMap.dir_to(v.b.hex_of(u), v.b.map.cells[int(e.i)]))
	var secs := clampf(from.distance_to(to) / 17.0, 0.8, 1.9)
	var near := clampf(v.rig._goal_dist, 26.0, 40.0)
	v.rig.ease_k = 3.4
	v.rig.look_at_point(from.lerp(to, 0.2), near)
	await v.wait(0.25)
	v.rig.look_at_point(to, near)
	await node.fly(from, to, secs / v.spd)
	await v.wait(0.7)
	v.rig.ease_k = 8.0

# ------------------------------------------------------------------ throwing it on, and the charge

## an order was pressed: show where it can go
func start(k: String) -> void:
	if v.busy or v.b.phase != "player" or v.b.over: return
	if v.aim_k == k: v.aim_stop(); return
	if v.sel == null: return
	v.plan = {}
	v.hud.hide_forecast()
	v.field.clear_marks("path")
	plan = {}
	at = null
	v.hover_cell = null
	if k == "charge":
		lines = King.lines(v.b)
		v.hud.say_hint("Pick a company in his way, or the hex he should come out on")
		_show_lines()
	else:
		var from := KingSpear.cell(v.b)
		zone = {}
		for c in KingSpear.again_cells(v.b): zone[c.i] = HexMap.dist(from, c)
		v.hud.say_hint("Throw it on. Pick a hex. You can do this once")
		await _count_risk(zone.keys())
		if v.sel == null or v.busy: return
	v.aim_k = k
	Audio.sfx("click")
	v._marks()

## the king, every company he can go through and where he would come out have to be on the screen to choose between them.
## The view stays as it is when they are already, and else goes no further off than it must
func _show_lines() -> void:
	var pts: Array[Vector3] = [v.nodes[v.sel.id].position]
	for i: int in lines:
		if lines[i].hits.is_empty(): continue
		pts.append(v.field.cell_pos(v.b.map.cells[i]))
		for o: Unit in lines[i].hits: if v.nodes.has(o.id): pts.append(v.nodes[o.id].position)
	if pts.size() < 2: return
	var vs := v.get_viewport().get_visible_rect().size
	var top := v.hud.under() + 60.0
	# clear of the card and the orders along the foot
	var foot := 230.0 if not v.hud.narrow else 300.0
	var room := Rect2(vs.x * 0.08, top, vs.x * 0.86, maxf(120.0, vs.y - top - foot))
	if pts.all(func(p: Vector3) -> bool: return not v.rig.cam.is_position_behind(p) and room.has_point(v.rig.cam.unproject_position(p))): return
	v.rig.fit(pts, room, minf(v.rig._goal_dist, 40.0), 80.0)

## the marks while one of the two is being aimed
func aim_marks() -> void:
	if v.aim_k == "spear": _mark_zone()
	else:
		for i: int in lines:
			v.field.mark(v.b.map.cells[i], "move", "range")
			for o: Unit in lines[i].hits: v.field.mark(v.b.hex_of(o), "target", "range")
	if v.sel: v.field.mark(v.b.hex_of(v.sel), "sel", "range")

func drop() -> void:
	lines = {}
	plan = {}
	if at: _rest()
	v.hud.hover_tip("")
	v.hud.hide_forecast()

func aim_hover(c: Cell) -> void:
	if v.aim_k == "spear":
		if c and zone.has(c.i): aim(c, true)
		elif at: _rest(); v.field.clear_marks("path")
		return
	if plan.size(): return
	var L := line_to(c)
	_show_line(L)
	v.hud.hover_tip("[b]%s[/b]\n%s" % [_through(L), _hits(L)] if L.size() else "")

func _show_line(L: Dictionary) -> void:
	v.field.clear_marks("path")
	if L.is_empty(): return
	for c: Cell in L.path: v.field.mark(c, "path", "path")
	v.field.mark(L.to, "dest", "path")

## the charge that comes out on this hex, or the shortest one that goes through it
func line_to(c: Cell) -> Dictionary:
	if c == null: return {}
	if lines.has(c.i): return lines[c.i]
	var best := {}
	for i: int in lines:
		var L: Dictionary = lines[i]
		if L.hits.any(func(o: Unit) -> bool: return v.b.hex_of(o) == c) and (best.is_empty() or L.path.size() < best.path.size()): best = L
	return best

static func _through(L: Dictionary) -> String:
	return "Straight through %s" % (L.hits[0].name if L.hits.size() == 1 else "%d companies" % L.hits.size())

func _hits(L: Dictionary) -> String:
	var out: Array[String] = []
	for f: Dictionary in King.forecast(v.b, L):
		var o := v.b.unit_by_id(int(f.id))
		var t := "%s  [color=#8fcf6a][b]-%d[/b][/color] of %d" % [o.name, mini(int(f.dmg), roundi(o.hp)), roundi(o.hp)]
		if f.kill_p > 0.01: t += "  [color=#eabd45]%d%% to destroy[/color]" % roundi(f.kill_p * 100)
		out.append(t)
	return "\n".join(out)

func aim_tap(h: Cell) -> void:
	if v.aim_k == "spear":
		if h == null or not zone.has(h.i): v.aim_stop(); return
		if v.touch and at != h: aim(h, true); return
		await _throw_on(h)
		return
	var L := line_to(h)
	if L.is_empty():
		if plan.is_empty(): v.aim_stop()
		else: _unplan()
		return
	if plan.size() and plan.to == L.to and not King.fatal(v.b): await ride(L.to); return
	plan = L
	v.hud.hover_tip("")
	_show_line(L)
	_panel(L)

func _unplan() -> void:
	plan = {}
	v.hud.hide_forecast()
	v.field.clear_marks("path")

func _panel(L: Dictionary) -> void:
	var t := _hits(L) + "\n%s %d morale as well, and nobody strikes back.\n" % ["They lose" if L.hits.size() == 1 else "Each of them loses", King.SHOCK]
	var to: Cell = L.to
	var near := 0
	for o in v.b.side_units("B"): if not o in L.hits and not o.routed and HexMap.dist(o, to) <= 2: near += 1
	if near: t += "[color=#e0a080]%s will be close to him where he comes out.[/color]\n" % ("1 other company" if near == 1 else "%d other companies" % near)
	if King.fatal(v.b):
		v.hud.show_order("His last charge", "[color=#ff9d86][b]He has no charges left. This one will kill him.[/b][/color]\n" + t,
			["Let him ride", func() -> void: ride(to)], v.aim_stop, "Hold him back")
		return
	var left := int(v.b.king.left) - 1
	t += "After this he has %s left in him." % ("no charges" if left == 0 else "1 charge" if left == 1 else "%d charges" % left)
	v.hud.show_order(_through(L), t, ["Charge", func() -> void: ride(to)], _unplan)

func ride(to: Cell) -> void:
	if v.busy: return
	v.busy = true
	var b := v.b
	var k := King.unit(b)
	var last := King.fatal(b)
	v._clear_sel()
	v.field.clear_marks()
	if v.prompts: v.prompts.did("king"); v.prompts.close()
	v.hud.show_unit(null, b)
	v.hud.set_actions([])
	if last and v.nodes.has(k.id) and not _parted:
		_parted = true
		await KingCharge.before(v, Story.eighth_before(b.hero_name))
	King.charge(b, to)
	await v.play(b.take_events())
	KingCharge.let_go()
	v.busy = false
	await v._after()
	# he met men in hiding before he had struck anybody: that was a march, and the charge is still his to give
	if not b.over and v.sel == null and not v.busy and k.alive() and not b.king.used and b.phase == "player" and b.can_order(k):
		await v._select(k)
		if v.sel == k: v.hud.say_hint("There were men in hiding ahead of him and he pulled up. He hasn't used his charge")

func _throw_on(h: Cell) -> void:
	if v.busy: return
	v.busy = true
	var u := v.sel
	v.aim_stop()
	v.undo_ok = false
	KingSpear.throw_again(v.b, u, h)
	v._did(["throwon"])
	await v.play(v.b.take_events())
	v.busy = false
	if v.b.over or u == null or not v.b.can_order(u): await v._after()
	else: v._refresh()

## the orders on the card that come from here
func actions(u: Unit) -> Array:
	var b := v.b
	var out := []
	if u.king:
		var used := bool(b.king.get("used", false))
		var left := maxi(0, int(b.king.get("left", 0)) - (1 if used else 0))
		var why := King.why_not(b)
		# when all he lacks is a line, say whether a march would give him one
		if why != "" and not used and b.can_order(u): why = King.short_why(b)
		out.append(["Charge · %s left" % (str(left) if left else "none"), start.bind("charge"), why == "",
			why + "." if why != "" else "Straight through every company in a line, up to %d hexes, before or after he marches. Once a battle, and he has %s left in him for the whole campaign." % [King.REACH, str(left) if left else "none"], "cavalry"])
	var no := KingSpear.why_not_again(b, u)
	if no != "no":
		out.append(["Throw it on", start.bind("spear"), no == "", no + "." if no != "" else
			"Pull the spear out and throw it %d to %d hexes farther. Once a battle. Reaching it pays again, and until then nobody fights harder for it." % [KingSpear.NEAR, KingSpear.FAR], "throw"])
	return out

# ------------------------------------------------------------------ the king's death, and who still hears him

## Alexander's lines go unsaid once he is dead, in this battle or before it
func heard(said: Array) -> Array:
	if v.b.king.get("out", false): return said.filter(func(l: Dictionary) -> bool: return l.get("c", "") != "alexander")
	var flags: Dictionary = v.camp.data.get("flags", {}) if v.camp else {}
	if v.b.mode != "story" or not (flags.get("kingDead", false) or v.b.king.get("dead", false)): return said
	var f := flags.duplicate()
	f.kingDead = true
	return Story.heard(said, f)

func show_death(e: Dictionary) -> void:
	if str(e.how) == "eighth":
		await v.say(Story.eighth_field(v.b.hero_name))
		return
	await KingCharge.fallen(v, e)
	await v.say(Story.cut_down(v.b.hero_name))

## struck down and carried off: they ride back past our own line with him
func show_out(e: Dictionary) -> void:
	await KingCharge.carried(v, e)
	v.hud.banner("The king is down", "The Companions got him away. It took %d of his charges, and he has %s left" % [int(e.cost), str(int(e.left)) if int(e.left) > 0 else "none"], "red")
	await v.say(Story.carried(v.b.hero_name))

## when it isn't bad enough for the red line, a quieter one: Menon may lose a good part of what he has, or the king is only
## safe because they have others to strike. warning() leaves it here, so that nobody works the figures out twice
var softer := ""

const RED := 0.3
## the red line at the top when the king, or Menon, or both may well be dead by the next turn
func warning() -> String:
	var b := v.b
	softer = ""
	if b.phase != "player": return ""
	var k := King.unit(b)
	var h := b.hero_of("A")
	# the same figure as over the hex he stands on (BattleView.most_on)
	var at_him := v.most_on(k, false) if k else {}
	# (it has to be likely enough to be worth red. A worst that never comes teaches people not to read it)
	var king_low: bool = k != null and at_him.fall and int(at_him.likely) >= k.hp * RED
	var at_h := v.most_on(h, false) if h else {}
	var low: bool = h != null and at_h.fall and int(at_h.likely) >= h.hp * RED
	if low and king_low: return "%s and the king could both fall this turn" % b.hero_name
	if low: return "%s could fall this turn. %s" % [b.hero_name, _figures(at_h)]
	if king_low: return "The king could %s this turn. %s" % ["be struck down" if King.now_left(b) >= King.HURT else "be killed", _figures(at_him)]
	if h and (at_h.hurt or at_h.fall): softer = "They can reach %s this turn. %s" % [b.hero_name, _figures(at_h)]
	elif k and (at_him.hurt or at_him.fall) and int(at_him.dmg) >= k.hp: softer = "They can reach the king this turn. %s" % _figures(at_him)
	return ""

static func _figures(d: Dictionary) -> String: return "About %d damage is likely, and %d at worst" % [int(d.likely), int(d.dmg)]

# ------------------------------------------------------------------ before the battle

## drawn once behind the loading card, so nothing here is met for the first time in a fight
func warm(on: Node3D, spot: Vector3) -> void:
	if not v.b.king.is_empty(): KingCharge.warm(on, spot)
	var s := SpearNode.make()
	on.add_child(s)
	s.stand(spot)
	for side in ["A", "B", ""]: s.set_own(side)
	_draw_arc(spot, spot + Vector3(2, 0, 0))
	for k in ["held", "throw", "risk"]: v.field.mark(v.b.map.cells[1], k, "warm")

func warmed() -> void: _draw_arc(Vector3.INF, Vector3.INF)
