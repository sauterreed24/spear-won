class_name PieceB
extends Node3D
## The set pieces of Lilybaeum, Cape Hermaeum, the White Tunis and Carthage as the player gives and sees them: the
## climbers and their ropes (Climbers), the catapults on the ships (ShipVolley), the elephants that bolt (Bolting) and the
## king over the wall (Leap). BattleView owns one and asks it for orders, marks and words. What moves is in PieceBFilms.

const AIMS := ["ships", "leap"]          ## the two things aimed from here, as BattleView.aim_k
const FLAX := Color("#b79d6b")
const LINEN := Color(0.96, 0.93, 0.84, 0)
const PEOPLE := 9900                     ## the group in the Crowd that these men belong to
const GOOD := "#8fcf6a"
const BAD := "#e08a70"
const GOLD := "#eabd45"

var v: BattleView
var at: Cell = null                      ## the hex being looked at while something is aimed
var plan: Dictionary = {}                ## a jump waiting to be confirmed: {u, to}
var opened := -1                         ## the gate that was opened from inside, its doors hanging whole
var ropes: Array[Dictionary] = []        ## {foot, top, walk, out, along}: where each hangs, once they are up
var linen: Node3D = null                 ## the flags on the roofs, once they have been shown
var engines: Array[Dictionary] = []      ## {ship, rig, at}: the stone-throwers on the decks
var volleyed := false                    ## the whole film of the ships has been seen once
var _spots: Array = []                   ## where he could land, while a jump is aimed
var _reach := {}                         ## what the ships can reach, while they are aimed
var _felt := {}                          ## unit id -> why: blows a film has shown already
var _ropes: Node3D = null
var _press: Button = null
var _sum := {}                           ## landing hex -> what would come of it, worked out once a turn
var _sum_for := ""
var _kept: Array = []                    ## where an elephant would run, for the attack that is planned
var _afoot := -1                         ## the king's id while he is drawn on foot inside the wall
var _ribbon: MeshInstance3D
var _ribbon_mesh := ImmediateMesh.new()
var _ribbon_mat: StandardMaterial3D

func _init(view: BattleView) -> void:
	v = view
	name = "PieceB"

static func over_the_wall(b: Battle) -> bool: return b.scenario is ChapterByrsa

# ------------------------------------------------------------------ the climbers' orders

## before the first turn, with a company chosen or nobody
func draw_actions(u: Unit) -> Array:
	var b := v.b
	if not Climbers.on(b): return []
	var up := Climbers.company(b)
	if u and Climbers.can_send(b, u):
		return [["Up the wall", send.bind(u), true, Climbers.words(u) + (" %s come back down." % up.name if up else ""), "wall"]]
	if up: return [["Call %s back" % up.name, call_back, true, "They come down off the ropes and take their place in the line again", "undo"]]
	return []

## said at the top while the line is drawn up
func draw_words() -> String:
	if not Climbers.on(v.b): return ""
	var up := Climbers.company(v.b)
	return " %s are going up the wall." % up.name if up else " One company of foot can go up the wall tonight."

func send(u: Unit) -> void:
	await _in_the_line(func() -> void: Climbers.send(v.b, u))

func call_back() -> void:
	await _in_the_line(func() -> void: Climbers.call_back(v.b))

func _in_the_line(what: Callable) -> void:
	if v.busy or not v.drawing: return
	v._clear_sel()
	v.busy = true
	Audio.sfx("order")
	what.call()
	await v.play(v.b.take_events())
	v.busy = false
	sync()
	if v.drawing: v._refresh()

# ------------------------------------------------------------------ the orders on a company's card

func actions(u: Unit) -> Array:
	var b := v.b
	var out := []
	if Climbers.on(b) and u == Climbers.inside(b):
		var no := Climbers.flags_why(b)
		out.append(["Show the flags", v._simple.bind(func() -> void: Climbers.show_flags(b)), no == "",
			no + "." if no != "" else "They wave linen from the roofs and his whole army loses %d morale at once. Everyone sees them after that." % Climbers.FLAGS, "flag"])
		no = Climbers.open_why(b)
		out.append(["Open the gate", v._simple.bind(func() -> void: Climbers.open_gate(b)), no == "",
			no + "." if no != "" else "They lift the bars and the gate is open for good. Everyone sees them after that.", "lock"])
	if over_the_wall(b) and (u.king or King.unit(b) == null and Leap.why_not(b, u) == "" and Leap.spots(b, b.hex_of(u)).size()):
		var no := Leap.why_not(b, u)
		out.append(["Over the wall", start.bind("leap"), no == "",
			no + "." if no != "" else "Jump down inside. Once. For %d turns every enemy within %d hexes goes for %s." % [Leap.TURNS, Leap.PULL, "him" if u.king else "them"], "wall"])
	return out

# ------------------------------------------------------------------ choosing a hex

func start(k: String) -> void:
	var b := v.b
	if v.busy or b.phase != "player" or b.over or v.hud.dialogue_open(): return
	if v.aim_k == k: v.aim_stop(); return
	if v.aim_k != "": v.aim_stop()
	if k == "ships":
		if ShipVolley.why_not(b) != "": return
		if v.sel and v.moved: await v._deselect()
		v._clear_sel()
		_reach = ShipVolley.zone(b)
		v.hud.say_hint("%s the hex where the stones should land. They come down as your next turn begins" % ("Tap" if v.touch else "Click"))
	else:
		if v.sel == null or Leap.why_not(b, v.sel) != "": return
		v.plan = {}
		_spots = Leap.spots(b, b.hex_of(v.sel))
		v.hud.say_hint("Pick where %s" % ("he jumps down" if v.sel.king else "they jump down"))
	v.hud.hide_forecast()
	v.field.clear_marks("path")
	at = null
	plan = {}
	v.hover_cell = null
	v.aim_k = k
	Audio.sfx("click")
	v._refresh()
	if k == "ships": _look_over()
	else: v.rig.look_at_point(v.field.cell_pos(_spots[0]), minf(v.rig._goal_dist, 38.0))      # near enough for the wall to open

## far enough out to see what they can reach
func _look_over() -> void:
	if _reach.is_empty(): return
	var mid := Vector3.ZERO
	for i: int in _reach: mid += v.field.cell_pos(v.b.map.cells[i])
	v.rig.look_at_point((mid / _reach.size()).lerp(v.rig._goal_target, 0.4), maxf(v.rig._goal_dist, 58.0))

func drop() -> void:
	at = null
	plan = {}
	_spots = []
	_reach = {}
	v.hud.hover_tip("")
	v.hud.hide_forecast()
	v.hud.say_hint("")

func aim_marks() -> void:
	if v.aim_k == "ships":
		for i: int in _reach: v.field.mark(v.b.map.cells[i], "throw", "range")
	else:
		for c: Cell in _spots: v.field.mark(c, "move", "range")
		if v.sel: v.field.mark(v.b.hex_of(v.sel), "sel", "range")

func aim_hover(c: Cell) -> void:
	if plan.size(): return
	at = c
	v.field.clear_marks("path")
	if v.aim_k == "ships":
		if c == null or not _reach.has(c.i): v.hud.hover_tip(""); return
		_stones_on(c, "path")
		v.hud.hover_tip(ship_words(c))
		return
	if c == null or not c in _spots: v.hud.hover_tip(""); return
	var f := sum(v.sel, c)
	_circle(f, c)
	v.hud.hover_tip("[b]Jump down here[/b]\n[color=%s]%s of theirs would turn on %s[/color]\n%s" % [BAD, _n(f.foes.size(), "company", "companies"), "him" if v.sel.king else "them", _help(f)])

static func _n(n: int, one: String, many: String) -> String: return "%d %s" % [n, one if n == 1 else many]

func _stones_on(c: Cell, layer: String) -> void:
	for n in v.b.map.within(c, 1): v.field.mark(n, "target" if n == c else "danger", layer)

## who the stones would hit if they came down there now
func ship_words(c: Cell) -> String:
	var hits := ShipVolley.forecast(v.b, c)
	var t := "[b]%s[/b]" % ("Already marked. Press again to call it off" if ShipVolley.marked(v.b) == c else "The stones land here")
	if hits.is_empty(): return t + "\nNobody is standing there. He'll keep off it if he can"
	for x: Dictionary in hits:
		var u := v.b.unit_by_id(int(x.id))
		t += "\n[color=%s]%s  [b]-%d[/b] of %d%s[/color]" % [BAD if u.side == "A" else GOOD, u.name + (", ours" if u.side == "A" else ""), mini(int(x.dmg), roundi(u.hp)), roundi(u.hp), ", destroyed" if x.dies else ""]
	return t + "\nIf they're still there next turn"

## everything a jump would start, counted once for a hex and a turn: it means reading his whole next move
func sum(u: Unit, c: Cell) -> Dictionary:
	var key := "%d/%d" % [v.b.turn, v.b.world_hash()]
	if key != _sum_for: _sum_for = key; _sum = {}
	if not _sum.has(c.i): _sum[c.i] = Leap.forecast(v.b, u, c)
	return _sum[c.i]

func _help(f: Dictionary) -> String:
	if f.near.is_empty(): return "[color=%s]None of ours could be beside him this turn[/color]" % BAD if v.sel == null or v.sel.king else "[color=%s]Nobody could be beside them this turn[/color]" % BAD
	var who: Array = f.near.map(func(i: int) -> String: return v.b.unit_by_id(i).name)
	return "[color=%s]%s could get there this turn[/color]" % [GOOD, who[0] if who.size() == 1 else "%d of our companies" % who.size()]

func _circle(f: Dictionary, c: Cell) -> void:
	v.field.mark(c, "dest", "path")
	for i: int in f.foes: v.field.mark(v.b.hex_of(v.b.unit_by_id(i)), "target", "path")
	for i: int in f.near: v.field.mark(v.b.hex_of(v.b.unit_by_id(i)), "held", "path")

func aim_tap(h: Cell) -> void:
	if v.aim_k == "ships":
		if h == null or not _reach.has(h.i):
			# a miss says so and he goes on aiming. Escape, a right click or the button again puts it down
			v.hud.banner("Out of reach", "The ships can't throw that far")
			return
		# a finger covers what it points at, so the first tap only shows it
		if v.touch and at != h: aim_hover(h); return
		var off := ShipVolley.marked(v.b) == h
		v.aim_stop()
		await _shoot_at(null if off else h)
		return
	if h == null or not h in _spots:
		if plan.is_empty(): v.aim_stop()
		else: _unplan()
		return
	if plan.get("to") == h: return
	plan = {}
	aim_hover(h)
	plan = {"u": v.sel, "to": h}
	v.hud.hover_tip("")
	_panel(v.sel, h)

func _shoot_at(c: Cell) -> void:
	if v.busy: return
	v.busy = true
	if c: ShipVolley.mark(v.b, c)
	else: ShipVolley.unmark(v.b)
	await v.play(v.b.take_events())
	v.busy = false
	v._refresh()

func _unplan() -> void:
	plan = {}
	v.hud.hide_forecast()
	v.field.clear_marks("path")

func _panel(u: Unit, c: Cell) -> void:
	var f := sum(u, c)
	var t := Leap.words(v.b, u, c) + "\n"
	t += "[color=%s]Up to [b]%d[/b] damage could come at %s next turn, and %s [b]%d[/b] left.[/color]\n" % [BAD if f.dmg >= f.hp * 0.6 else "#f6ead0", f.dmg, "him" if u.king else "them", "he has" if u.king else "they have", f.hp]
	t += _help(f) + "."
	v.hud.show_order("Over the wall", t, ["Jump", func() -> void: leap(u, c)], _unplan, "Not yet")

func leap(u: Unit, c: Cell) -> void:
	if v.busy: return
	v.aim_stop()
	v._did(["overwall"])
	v._simple(func() -> void: Leap.go(v.b, u, c))

# ------------------------------------------------------------------ marks, words and warnings

func marks() -> void:
	v.field.clear_marks("feat")
	var b := v.b
	if b.phase != "player" or Pursuit.on(b): return
	var c := ShipVolley.marked(b) if ShipVolley.on(b) else null
	if c and v.aim_k != "ships": _stones_on(c, "feat")
	elif c: v.field.mark(c, "dest", "feat")
	if v.show_threats:
		for x: Dictionary in b.intent.get("bolts", []): for i: int in x.path: v.field.mark(b.map.cells[i], "danger", "feat")
	if alone():
		for n in b.map.neighbors(b.hex_of(Leap.who(b))):
			if n.cost() < 99 and not n.edge: v.field.mark(n, "held", "feat")

## he is in there and nobody of ours stands beside him
func alone() -> bool:
	if not over_the_wall(v.b): return false
	var u := Leap.who(v.b)
	if u == null or Leap.of(v.b).got: return false
	return not v.b.map.neighbors(v.b.hex_of(u)).any(func(n: Cell) -> bool: return v.b.unit_at(n) != null and Leap.helps(v.b.unit_at(n)))

func warning(other: String) -> String:
	if v.b.phase != "player" or not alone(): return other
	var u := Leap.who(v.b)
	var who := "The king is alone" if u.king else "%s are alone" % u.name
	return "%s inside the wall. Get a company beside %s %s" % [who, "him" if u.king else "them", "this turn or the next" if v.b.turn == int(Leap.of(v.b).n) else "before you end this turn"]

## what a hex has to say about all this
func words(c: Cell) -> String:
	if c == null: return ""
	var b := v.b
	var m := ShipVolley.marked(b) if ShipVolley.on(b) else null
	if m and HexMap.dist(m, c) <= 1:
		return "[color=%s]Stones from the ships land here as your next turn begins.[/color]\n%d strength from whoever is on it, ours or his." % [GOLD, ShipVolley.HIT if c == m else ShipVolley.ROUND]
	return ""

## the pointer is over a company: a line more about it, and where an elephant would run if it were struck
func over(o: Unit, from: Cell = null, f := {}) -> String:
	var b := v.b
	v.field.clear_marks("bolt")
	_draw_ribbon([])
	var t := ""
	if from == null and v.plan.is_empty():
		for x: Dictionary in b.intent.get("bolts", []):
			if int(x.id) == o.id: show_bolt(x); return "\n[color=%s]If he strikes as he means to, %s[/color]" % [BAD, Bolting.words(b, x)]
	if o.unseen and o.side == "A": t += "\n[color=%s]Nobody in the town has seen them[/color]" % GOLD
	var stones := words(b.hex_of(o))
	if stones != "": t += "\n[color=%s]Under the stones from the ships[/color]" % (BAD if o.side == "A" else GOOD)
	if from:
		for x: Dictionary in Bolting.forecast(b, v.sel, o, from, f):
			show_bolt(x)
			t += "\n[color=%s]%s[/color]" % [GOLD if int(x.id) == o.id else BAD, Bolting.words(b, x)]
	elif Bolting.can(b, o): t += "\n[color=%s]Under %d strength it bolts, straight away from whoever hurt it[/color]" % [GOLD, floori(o.maxhp * Bolting.UNDER)]
	return t

func hover_off() -> void:
	if _kept.size() and v.plan.has("t"): _show_kept(); return
	_kept = []
	if _ribbon and _ribbon.visible: v.field.clear_marks("bolt"); _draw_ribbon([])

## nothing drawn on the ground while something is being shown
func quiet() -> void:
	_kept = []
	hover_off()

## the attack is chosen and waiting for his word, so the arrow stays while the pointer goes to the button
func keep(bolts: Array) -> void:
	_kept = bolts.duplicate()
	hover_off()

func _show_kept() -> void:
	if _ribbon and _ribbon.visible: return
	v.field.clear_marks("bolt")
	for x: Dictionary in _kept: show_bolt(x)

## the way it would run, and whoever is under its feet
func show_bolt(x: Dictionary) -> void:
	var b := v.b
	var u := b.unit_by_id(int(x.id))
	var road: Array[Vector3] = [v.field.cell_pos(b.hex_of(u))]
	for i: int in x.path:
		v.field.mark(b.map.cells[i], "danger", "bolt")
		road.append(v.field.cell_pos(b.map.cells[i]))
	for h: Dictionary in x.hits: v.field.mark(b.hex_of(b.unit_by_id(int(h.id))), "target", "bolt")
	_draw_ribbon(road)

func _draw_ribbon(road: Array[Vector3]) -> void:
	if _ribbon == null:
		if road.size() < 2: return
		_ribbon_mat = StandardMaterial3D.new()
		_ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ribbon_mat.vertex_color_use_as_albedo = true
		_ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ribbon_mat.no_depth_test = true
		_ribbon = MeshInstance3D.new()
		_ribbon.mesh = _ribbon_mesh
		_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ribbon)
	_ribbon_mesh.clear_surfaces()
	_ribbon.visible = road.size() > 1
	if road.size() < 2: return
	var from := road[0]; var to := road[-1]
	var way := to - from
	way.y = 0
	var side := way.normalized().cross(Vector3.UP)
	var long := way.length()
	var head := 2.4
	_ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ribbon_mat)
	for pass_i in 2:
		var dark := pass_i == 0
		var grow := 0.16 if dark else 0.0
		var n := 18
		for i in n:
			var row: Array[Vector3] = []
			for k in 2:
				var d := lerpf(1.6, long + grow, float(i + k) / n)
				var w := (0.3 + 0.45 * d / long if d < long - head else maxf(0.0, (long - d) / head) * 1.5) + grow
				if k == 0 and i and d >= long - head and lerpf(1.6, long + grow, float(i - 1) / n) < long - head: w = 1.5 + grow
				var p := from + way.normalized() * d
				p.y = v.field.height_at(p.x, p.z) + 0.35
				row.append(p - side * w); row.append(p + side * w)
			_ribbon_mesh.surface_set_color(Color(0.12, 0.04, 0.02, 0.5) if dark else Color(1.0, 0.42, 0.16, 0.45 + 0.5 * i / n))
			for x: int in [0, 1, 3, 0, 3, 2]: _ribbon_mesh.surface_add_vertex(row[x])
	_ribbon_mesh.surface_end()

# ------------------------------------------------------------------ the ships' button, over End turn

func panels() -> void:
	var b := v.b
	if not ShipVolley.on(b): return
	if _press == null:
		_press = UIKit.button("", start.bind("ships"), 16)
		_press.icon = Icons.tex("catapult", 60)
		_press.add_theme_constant_override("icon_max_width", 30)
		_press.add_theme_color_override("icon_normal_color", Color("#f3c98a"))
		_press.add_theme_color_override("icon_disabled_color", Color(UIKit.MUTED, 0.35))
		v.hud._ord_box.add_child(_press)
		v.hud._ord_box.move_child(_press, 0)
	var why := ShipVolley.why_not(b)
	var on := v.aim_k == "ships"
	_press.visible = b.phase == "player" and not Pursuit.on(b) and not v.drawing and not v.royal.throwing
	_press.text = "The ships have nothing left" if ShipVolley.left(b) <= 0 else "The ships are aimed. Move it" if ShipVolley.marked(b) and not on else "Aim the ships · %d left" % ShipVolley.left(b)
	_press.disabled = why != ""
	_press.add_theme_stylebox_override("normal", UIKit.box(Color("#7a4a1c") if on else Color("#3b2415"), Color.WHITE if on else UIKit.GOLD, 2, 8, 8))
	_press.tooltip_text = UIKit.tip("The catapults on the ships. " + (why + "." if why != "" else ShipVolley.words(b)))

# ------------------------------------------------------------------ what stands on the field

## after loading, and at the end of every show
func sync() -> void:
	var b := v.b
	if v.preview: return
	if Climbers.on(b):
		var stage: String = Climbers.of(b).stage
		if stage != "": hang_ropes()
		elif _ropes: _ropes.visible = false
		if stage == "flags" and linen == null: raise_linen(b.hex_of(Climbers.company(b)))
		if stage == "gate": keep_open()
	if ShipVolley.on(b) and engines.is_empty(): man_the_ships()
	var u := Leap.who(b) if over_the_wall(b) else null
	on_foot(u if u and u.king and not Leap.of(b).got else null)

## Alexander inside the wall has no horse under him: three men and a borrowed shield's worth of room
func on_foot(u: Unit) -> void:
	if u == null: mount(); return
	if _afoot == u.id and v.nodes.has(u.id) and not v.nodes[u.id].riders: return
	if v.crowd == null or not v.nodes.has(u.id): return
	var info := v.b.unit_view(u)
	info.cls = "hero"; info.mounted = false
	_swap(u, info)
	_afoot = u.id
	var n: UnitNode = v.nodes[u.id]
	if n.men.size(): v.crowd.wear(n.men[0].h, "king|mac|w_lance", UnitNode.TYRIAN, Regalia.seed_of(Regalia.OFFICER, 0.5), u.id)

## and back in the saddle
func mount() -> void:
	if _afoot < 0: return
	var u := v.b.unit_by_id(_afoot)
	_afoot = -1
	if u and v.nodes.has(u.id): _swap(u, v.b.unit_view(u))

func _swap(u: Unit, info: Dictionary) -> void:
	var was: UnitNode = v.nodes[u.id]
	var p := was.position
	var strength := was.hp
	v._lift(u.id)
	var n := v._spawn(info, false)
	n.position = p
	n.hp = maxf(strength, 1.0)
	n.set_hp(maxf(u.hp, 1.0))
	n.set_facing(u.facing, true)
	n.set_morale(u.mor / maxf(u.mor_max, 1.0))

## every standing piece whose name begins so, as [name, where it is]
func pieces(begins: String) -> Array:
	var out := []
	if v.field.built == null: return out
	for k: String in v.field.built.placed:
		if k.begins_with(begins): for x: Transform3D in v.field.built.placed[k]: out.append([k, x])
	return out

# ---- the ropes

## two or three ropes over the notches of the wall nearest the houses where they come up
func hang_ropes() -> void:
	if _ropes: _ropes.visible = true; return
	var want := v.field.cell_pos(v.b.map.at(Climbers.AT[0] + 1, Climbers.AT[1]))
	# the notches between the battlements, two metres apart, but none that has a tower standing in it
	var all: Array[Transform3D] = []
	var towers := pieces("tower_").map(func(x: Array) -> Vector3: return x[1].origin)
	for w in pieces("wall_"):
		for k in 2:
			var x: Transform3D = (w[1] as Transform3D) * Transform3D(Basis(), Vector3(-2.0 * k, 0, 0))
			if towers.any(func(t: Vector3) -> bool: return Vector2(t.x - x.origin.x, t.z - x.origin.z).length() < 3.4): continue
			all.append(x)
	if all.is_empty(): return
	all.sort_custom(func(x: Transform3D, y: Transform3D) -> bool: return x.origin.distance_squared_to(want) < y.origin.distance_squared_to(want))
	all = all.filter(func(x: Transform3D) -> bool: return x.origin.distance_to(all[0].origin) < 5.0)
	_ropes = Node3D.new()
	add_child(_ropes)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in mini(3, all.size()):
		var x := all[i]
		var out := x.basis.z.normalized()
		var r := {"out": out, "along": x.basis.x.normalized(), "top": x * Vector3(0, 6.98, 1.44), "walk": x * Vector3(0, 6.2, -0.4)}
		var foot := x * Vector3(0, 0, 1.75)
		foot.y = v.field.height_at(foot.x, foot.z)
		r.foot = foot
		ropes.append(r)
		_twist(st, r, x)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = UnitNode.mat(FLAX, false, 0.95)
	_ropes.add_child(mi)
	ropes.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return (a.foot as Vector3).z < (c.foot as Vector3).z)

## one rope: over the edge, down the face, a knot every few feet, and the slack lying on the ground
func _twist(st: SurfaceTool, r: Dictionary, x: Transform3D) -> void:
	var pts: Array[Vector3] = [x * Vector3(0.1, 6.3, -0.7), x * Vector3(0.05, 7.0, 0.7), r.top]
	var foot: Vector3 = r.foot
	var top: Vector3 = r.top
	for i in range(1, 25):
		var k := i / 24.0
		pts.append(top.lerp(foot, k) + (r.out as Vector3) * (0.16 + 0.05 * sin(k * 9.0)) + (r.along as Vector3) * 0.05 * sin(k * 7.0))
	for i in 7:
		var p := foot + (r.out as Vector3) * (0.35 + 0.28 * sin(i * 1.3)) + (r.along as Vector3) * (0.3 * cos(i * 1.3))
		p.y = v.field.height_at(p.x, p.z) + 0.05
		pts.append(p)
	for i in pts.size() - 1:
		_tube(st, pts[i], pts[i + 1], 0.045)
		if i > 2 and i < 26 and i % 3 == 0: _tube(st, pts[i] - Vector3(0, 0.09, 0), pts[i] + Vector3(0, 0.09, 0), 0.1)
	# the tent peg it is made fast to
	_tube(st, x * Vector3(0.1, 6.1, -0.72), x * Vector3(0.1, 6.62, -0.62), 0.05)

static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var y := (b - a).normalized()
	var s := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	var t := y.cross(s)
	for k in 5:
		var d0 := s * cos(TAU * k / 5.0) + t * sin(TAU * k / 5.0)
		var d1 := s * cos(TAU * (k + 1) / 5.0) + t * sin(TAU * (k + 1) / 5.0)
		for q: Array in [[a, d0], [b, d0], [b, d1], [a, d0], [b, d1], [a, d1]]:
			st.set_normal(q[1]); st.set_uv(Vector2.ZERO)
			st.add_vertex((q[0] as Vector3) + (q[1] as Vector3) * r)

# ---- the linen

var roofs: Array[Vector3] = []

## the roofs round a hex that a man could stand on, the nearest first
func find_roofs(c: Cell) -> Array[Vector3]:
	var mid := v.field.cell_pos(c)
	var stone: Array = []
	for h in pieces("house_"):
		var x: Transform3D = h[1]
		var d := Vector2(x.origin.x - mid.x, x.origin.z - mid.z).length()
		if d < 1.5 or d > 9.0: continue
		var faces := Structures.mesh(h[0]).generate_triangle_mesh()
		if faces: stone.append([d, x.origin, faces, x.affine_inverse()])
	stone.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[Vector3] = []
	for s: Array in stone:
		if out.any(func(p: Vector3) -> bool: return Vector2(p.x - s[1].x, p.z - s[1].z).length() < 2.2): continue
		var inv: Transform3D = s[3]
		var hit := (s[2] as TriangleMesh).intersect_ray(inv * ((s[1] as Vector3) + Vector3(0.15, 20, 0.15)), Vector3.DOWN)
		if hit.is_empty(): continue
		out.append(inv.affine_inverse() * (hit.position as Vector3))
		if out.size() >= 6: break
	return out

func raise_linen(c: Cell) -> void:
	roofs = find_roofs(c)
	if roofs.is_empty(): roofs = [v.field.cell_pos(c)]
	var batch := Structures.Batch.new()
	for i in roofs.size():
		var s := 1.1 + 0.16 * (i % 3)          # tall enough to stand clear of the wall from where the player looks
		var yaw := 0.5 + i * 0.35
		var foot := roofs[i] - Vector3(0, 0.05, 0)
		batch.add("standard", Structures._xf(foot, yaw, Vector3.ONE * s))
		batch.add("banner", Structures._xf(foot + Vector3(0, 3.88 * s, 0), yaw, Vector3(1.25, 1.0, 1.0) * s), LINEN)
	linen = Node3D.new()
	add_child(linen)
	Structures._commit(v.field, batch, linen)

# ---- the gate

## a gate opened from inside has its doors whole, swung back against the arch
func keep_open() -> void:
	var b := v.b
	if opened < 0:
		for c in b.map.cells: if c.has_gate() == false and c.t == "gate" and c.gate_side != "" and c.gate_hp <= 0: opened = c.i; break
	if opened >= 0: swing(1.0)

func swing(k: float) -> void:
	if v.field.built == null or not v.field.built.gates.has(opened): return
	var g: Dictionary = v.field.built.gates[opened]
	var whole := Structures.mesh("door_intact")
	g.left.mesh = whole; g.right.mesh = whole
	g.left.visible = true; g.right.visible = true
	if g.get("debris"): g.debris.visible = false
	g.left.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(104) * k), Vector3(-1.88, 0, 0.7))
	g.right.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-98) * k) * Basis().scaled(Vector3(-1, 1, 1)), Vector3(1.88, 0, 0.7))

## a gate event for a gate that nobody broke: the film has shown it
func opens(e: Dictionary) -> bool:
	if not Climbers.on(v.b) or int(e.i) != opened or Climbers.of(v.b).stage != "gate": return false
	keep_open()
	return true

# ---- the engines on the decks

## one stone-thrower on each of the nearest ships of war, turned to the shore
func man_the_ships() -> void:
	if v.fleet == null or v.crowd == null or not Crowd.has_kit("engine"): return
	var mid := v._centre("A")
	var war: Array = v.fleet.ships.filter(func(s: Node3D) -> bool: return str(s.get_meta("kind")) == "war")
	war.sort_custom(func(a: Node3D, c: Node3D) -> bool: return a.position.distance_squared_to(mid) < c.position.distance_squared_to(mid))
	for s: Node3D in war.slice(0, 3):
		var ahead := s.global_transform * Vector3(-6.2, 2.54, 0)
		var astern := s.global_transform * Vector3(6.2, 2.54, 0)
		var near := -6.2 if ahead.distance_to(mid) < astern.distance_to(mid) else 6.2
		var rig := BeastRig.make(v.crowd, "engine", UnitNode.CLOTH.mac, 0.2 + 0.2 * engines.size(), PEOPLE + engines.size(), "mac")
		if rig: engines.append({"ship": s, "rig": rig, "at": Vector3(near, 2.54, 0), "to": mid})
	aim_engines()

func aim_engines() -> void:
	var c := ShipVolley.marked(v.b)
	for e in engines: e.to = v.field.cell_pos(c) if c else v._centre("B") if v.b.side_units("B").size() else e.to

func _process(_d: float) -> void:
	if v.busy: quiet()
	for e in engines:
		var rig: BeastRig = e.rig
		var s: Node3D = e.ship
		if not is_instance_valid(s) or not is_instance_valid(v.crowd): engines.clear(); return
		var p: Vector3 = s.global_transform * (e.at as Vector3)
		var way: Vector3 = (e.to as Vector3) - p
		way.y = 0
		if way.length() < 1.0: way = Vector3.FORWARD
		rig.xf = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP), p)
		rig.update(_d)
		# the deck is flat whatever the ground under the keel is like
		for m in rig.crew: if m.alive: v.crowd.place(m.h, rig.xf * Transform3D(Basis(Vector3.UP, float(m.get("yaw", 0.0))), m.off))

# ------------------------------------------------------------------ what happens

## show an event of ours. False when there is no film for it, or nobody watching one: then PieceShow says it plainly
func film(e: Dictionary) -> bool:
	if KingCharge.quick(v) or v.crowd == null:
		if e.e == "climb" and e.what == "gate": opened = int(e.i)
		return false
	return await PieceBFilms.play(self, e)

## a blow the film has shown isn't shown again
func shown(id: int, why: String) -> void: _felt[id] = why
func felt(e: Dictionary) -> bool:
	if _felt.get(int(e.id), "-") != str(e.get("why", "")): return false
	_felt.erase(int(e.id))
	var n: UnitNode = v.nodes.get(int(e.id))
	if n and absf(n.hp - float(e.hp)) > 0.5: n.set_hp(float(e.hp))
	return true

# ------------------------------------------------------------------ the first time

func teach() -> void:
	var b := v.b
	if v.prompts == null or b.mode == "war": return
	if ShipVolley.on(b): v.prompts.ask("volley")
	if Bolting.on(b) and _beast_near(): v.prompts.ask("bolting")
	if over_the_wall(b) and not Leap.gone(b) and King.unit(b) and _by_the_wall(King.unit(b)): v.prompts.ask("overwall")

func _beast_near() -> bool:
	for e in v.b.units:
		if e.alive() and e.side == "B" and Bolting.can(v.b, e) and v.b.nearest_dist(v.b.hex_of(e), v.b.side_units("A")) <= 5: return true
	return false

func _by_the_wall(u: Unit) -> bool:
	return v.b.map.within(v.b.hex_of(u), 4).any(func(c: Cell) -> bool: return c.t == "wall")

# ------------------------------------------------------------------ before the battle

## drawn once behind the loading card, so nothing here is met for the first time in the middle of a turn
func warm(stage: Node3D, spot: Vector3) -> void:
	_draw_ribbon([spot, spot + Vector3(3, 0, 0)])
	var kits: Array[String] = []
	if Climbers.on(v.b): kits.append("crew_crew")
	if ShipVolley.on(v.b): kits.append_array(["engine", "crew_crew"])
	if over_the_wall(v.b): kits.append_array(["foot_king", "cav_king", "king|mac|w_lance", "hoplite_mac"])
	for k in kits:
		for l: String in (Crowd.LODS + ["@dot"] if "|" not in k else [""]): Crowd.mesh(k + l)
		var h := v.crowd.add(k, UnitNode.CLOTH.mac, 0.3, PEOPLE)
		v.crowd.place(h, Transform3D(Basis(), spot))
		_guests.append(h)
	if Climbers.on(v.b):
		var x := MeshInstance3D.new()
		var ball := SphereMesh.new(); ball.radius = 0.1; ball.height = 0.2
		x.mesh = ball
		x.material_override = UnitNode.mat(FLAX, false, 0.95)
		stage.add_child(x)
		x.global_position = spot

var _guests: Array[int] = []
func warmed() -> void:
	_draw_ribbon([])
	for h in _guests: v.crowd.remove(h)
	_guests.clear()
