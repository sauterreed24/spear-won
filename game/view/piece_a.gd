class_name PieceA
extends Node
## Four of the battles have one thing each that no other has, and here they are as the player gives and sees them: the
## boat off the beach (Feint), the silent drill on Eryx (SilentDrill), the wagon at its gate (Wagons) and the lanes at
## the Halycus (Lanes). BattleView owns one and asks it: what orders are there, what do they do, what has to be on the
## field, and how does it look when it happens.

const FOLLOWS := ["chron", "ground", "rout", "text", "hurt", "die", "word"]
const HUSH := 0.75                ## how long nobody breathes before they shout

var v: BattleView
var boat: BoatNode
var wagon: WagonNode
var _signs: Array[Node3D] = []       ## on the ground while it's the player's turn
var _asked: Array[GroundArrow] = []       ## and while the pointer is on an order
var _pull := 0                    ## the company on its way down to meet the boat, not seen marching yet
var _wreck := -1                  ## the turn the wagon at the bottom was still worth looking at

func _init(view: BattleView) -> void:
	v = view
	name = "PieceA"

## the battle can be left in the middle of a scene: the sound and the clock are put right whatever was going on
func _exit_tree() -> void:
	Audio.duck(false)
	if _filming: Engine.time_scale = 1.0

var _filming := false
var _began := 0                   ## when the scene did, in real milliseconds
const HURRY := 7.0                ## how much faster it goes once he has had enough of it, as in the king's charge

## a click or a key hurries one of these scenes along
func _input(ev: InputEvent) -> void:
	if not _filming or v.hud == null or v.hud.dialogue_open() or v.hud.modal: return
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] or ev is InputEventKey and ev.pressed and not ev.echo or ev is InputEventScreenTouch and ev.pressed): return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _began >= 400: Engine.time_scale = HURRY

# ------------------------------------------------------------------ the orders

## those of the chosen company: [label, callable, enabled, tooltip, icon, what to do when the pointer comes and goes]
func actions(u: Unit) -> Array:
	var b := v.b
	var out := []
	if not SilentDrill.of(b).is_empty() and SilentDrill.foot(u) and not u.id in SilentDrill.of(b).done:
		out.append(_order("Shout", func() -> void: SilentDrill.shout(b, u), SilentDrill.why_not(b, u) == "" and _pays(u), drill_words.bind(b, u), "shout", _show_drill.bind(u)))
	if under(u):
		out.append(_order("Lock shields", func() -> void: Wagons.lock(b, u), _pays(u), lock_words.bind(b, u), "wall", Callable()))
	if not Lanes.of(b).is_empty() and (u.cls in Battle.INF or b.scenario.opens(u)) and not Lanes.opened(b, u) and (not Vow.on(b) or Vow.riding(b)):
		out.append(_order("Let him by" if Vow.on(b) else "Open lanes", func() -> void: Lanes.open(b, u), Lanes.why_not(b, u) == "" and _pays(u), lanes_words.bind(b, u), "c_chariot", _show_lanes.bind(u)))
	return out

func _pays(u: Unit) -> bool: return v.b.cp >= v.b.cost(u) or u.paid >= 0

## is this company in the wagon's way with time to do something about it. Their own shield wall does no more
func under(u: Unit) -> bool: return Wagons.standing(v.b) and Wagons.why_not(v.b, u) == ""

## with no company chosen: the boat's. It answers to nobody on the field and costs no command
func orders() -> Array:
	var b := v.b
	if not Feint.afloat(b) or int(Feint.of(b).turn) == b.turn or b.phase != "player" or b.over or v.info_unit != null or v.aim_k != "" or Pursuit.on(b): return []
	var out := []
	# left and right as he's looking at it, or up and down when he's looking along it
	var across := cos(v.rig._goal_yaw)
	var along := absf(across) < 0.75
	var flip := signi(int(signf(sin(v.rig._goal_yaw) if along else across)))
	for side: int in [-1, 1]:
		var dir := side * flip
		out.append(_order("Row %s" % (["up the shore", "down the shore"] if along else ["to the left", "to the right"])[maxi(side, 0)], func() -> void: Feint.row(b, dir), Feint.why_not_row(b, dir) == "", row_words.bind(b, dir), "ship", _show_row.bind(dir)))
		if side < 0: out.append(_order("Land the men", func() -> void: Feint.land(b), Feint.why_not(b) == "" and Feint.room(b) != null, land_words.bind(b), "spear", _show_land))
	return out

## a finger can't rest on a button, so there the first press says what it would do and asks.
## `words` is asked for what it says when somebody wants to read it. Some of them take the rules a while
func _order(label: String, rule: Callable, on: bool, words: Callable, icon: String, look: Callable) -> Array:
	var go := func() -> void:
		_done_looking()
		v.hud.hide_forecast()
		v._simple(rule)
	var press := func() -> void:
		if not v.touch: go.call(); return
		_done_looking()
		if look.is_valid(): look.call()
		v.hud.show_order(label, words.call(), [label, go], func() -> void: v.hud.hide_forecast(); _done_looking())
	var over := func(in_: bool, button: Control) -> void:
		_done_looking()
		if not in_ or v.busy: return
		if look.is_valid(): look.call()
		v.hud.hover_tip("[b]%s[/b]\n%s" % [label, words.call()], button)
	return [label, press, on, "", icon, over]

func _done_looking() -> void:
	for a in _asked: if is_instance_valid(a): a.queue_free()
	_asked.clear()
	if v.field: v.field.clear_marks("piece")
	if v.hud: v.hud.hover_tip("")

# ------------------------------------------------------------------ what each would do, in words

const GOOD := "[color=#8fcf6a]%s[/color]"
const BAD := "[color=#e08a70]%s[/color]"
const NOTE := "[color=#eabd45]%s[/color]"

## a company does, and a general does it alone
static func _does(u: Unit, verb: String) -> String: return "%s %s%s" % [u.name, verb, "s" if u.hero or u.king or u.boss != "" else ""]

static func row_words(b: Battle, dir: int) -> String:
	var why := Feint.why_not_row(b, dir)
	if why != "": return why + "."
	var f := Feint.forecast(b, dir)
	if f.id == 0: return "Nobody will leave his post for it%s." % ("" if Feint.believed(b) else ". They've seen that boat before")
	var t := GOOD % ("%s leave their post and march down to meet it." % b.unit_by_id(f.id).name)
	return t + ("\nHe'll believe it once more after this." if int(Feint.of(b).rows) == 0 else "\nHe won't believe it a third time.")

static func land_words(b: Battle) -> String:
	var why := Feint.why_not(b)
	if why != "": return why + "."
	var l := Feint.landing(b)
	if l.is_empty(): return "There's no room on the sand."
	var n := int(l.near)
	return "Hypaspists come ashore at the marked hex. They take orders from next turn.\n" + (GOOD % "No enemy company can strike them there next turn." if n == 0 else BAD % ("%d enemy compan%s could strike them there next turn." % [n, "y" if n == 1 else "ies"]))

static func drill_words(b: Battle, u: Unit) -> String:
	var what := SilentDrill.effect(b, u)
	var t := "Once a battle, after standing a whole turn in silence.\nRiders within %d hexes lose %d morale, go back %d hexes and can't march far next turn." % [SilentDrill.REACH, SilentDrill.FEAR, SilentDrill.BACK]
	var why := SilentDrill.why_not(b, u)
	if why != "": t += "\n" + BAD % (why + ".")
	for x: Dictionary in what.slice(0, 4):
		var o := b.unit_by_id(x.id)
		t += "\n" + GOOD % ("%s and run" % _does(o, "break") if x.runs else "%s from %d morale to %d" % [_does(o, "drop"), roundi(o.mor), roundi(x.mor)])
	return t

static func lock_words(b: Battle, u: Unit) -> String:
	return "They get down under their shields and the wagon goes over them.\n%s, and it rolls on to whoever is behind." % [GOOD % ("They lose %d instead of %d" % [maxi(1, Battle.jround(u.maxhp * Wagons.OVER)), maxi(1, Battle.jround(u.maxhp * Wagons.CAUGHT))])]

static func wagon_words(b: Battle) -> String:
	if not Wagons.standing(b): return ""
	var t := "[b]A loaded wagon[/b]\nThey let it go when your turn is over."
	var hits := Wagons.forecast(b)
	if hits.is_empty(): return t + "\n" + GOOD % "Nobody is standing in its way."
	for x: Dictionary in hits:
		var u := b.unit_by_id(x.id)
		t += "\n" + (NOTE % ("It goes over %s for %d" % [u.name, x.dmg]) if x.over else BAD % ("It stops at %s for %d" % [u.name, x.dmg]))
	return t

static func lanes_words(b: Battle, u: Unit) -> String:
	if Lanes.why_not(b, u) != "": return Lanes.why_not(b, u) + "."
	if Vow.on(b): return vow_words(b, u)
	var them := Lanes.forecast(b, u)
	var t := ""
	for x: Dictionary in them:
		var o := b.unit_by_id(x.id)
		t += GOOD % ("%s to charge them for %d.\nThey'd run straight through%s." % [_does(o, "mean"), int(x.dmg), " and be stuck behind you for a turn" if int(x.to) >= 0 else ", with nowhere to pull up behind"]) + "\n"
	if them.is_empty(): t = "No chariot means to charge them next turn.\n"
	return t + BAD % ("Anyone else hits open ranks %d%% harder." % roundi((Lanes.LOOSE - 1.0) * 100)) + "\nThey close up when your next turn starts."

## the same where there's one man on one horse to let through
static func vow_words(b: Battle, u: Unit) -> String:
	var x := Vow.next(b, true)
	var t := BAD % "He doesn't mean to ride at them next, as things stand."
	if x.get("t") == u:
		t = GOOD % ("Decius means to ride at them. He'd go through, touch nobody and pull up behind." if Lanes.stop(b, Vow.man(b), u, x.from) else "Decius means to ride at them. He'd find nobody to strike, but there's no room for him to pull up behind.")
	return t + "\n" + BAD % ("Anyone else hits open ranks %d%% harder." % roundi((Lanes.LOOSE - 1.0) * 100)) + "\nThey close up when your next turn starts."

## more about a company under the pointer
func about(u: Unit) -> String:
	if u.side == "B" and Lanes.stuck(v.b, u): return "\n" + GOOD % "Can't turn round in time to do anything on their next turn"
	return ""

## more about a hex under it: the wagon and its road
func words(c: Cell) -> String:
	return wagon_words(v.b) if c != null and Wagons.standing(v.b) and c in Wagons.lane(v.b) else ""

## the pointer, or a finger, is on the boat
func at_boat(sp: Vector2) -> bool:
	if boat == null or not Feint.afloat(v.b) or v.b.phase != "player" or Pursuit.on(v.b): return false
	var hull := _hull_on_screen()
	if hull.is_empty(): return false
	if Geometry2D.is_point_in_polygon(sp, hull): return true
	# a little over the edge will do, and more for a finger: from high up it is small
	var most := 18.0 if v.touch else 7.0
	for i in hull.size():
		if Geometry2D.get_closest_point_to_segment(sp, hull[i], hull[(i + 1) % hull.size()]).distance_to(sp) < most: return true
	return false

## the outline of the hull and the men in it as they're drawn, or nothing when it isn't in the picture. With an end of it
## behind the camera there's no outline to be had, and nobody is looking at it either
func _hull_on_screen() -> PackedVector2Array:
	var cam := v.rig.cam
	var box := Structures.mesh("ship_cargo").get_aabb()
	box.size.y = minf(box.size.y, 4.2 - box.position.y)          # up to the men's heads
	var pts := PackedVector2Array()
	for i in 8:
		var p := boat._hull.global_transform * box.get_endpoint(i)
		if cam.is_position_behind(p): return PackedVector2Array()
		pts.append(cam.unproject_position(p))
	var hull := Geometry2D.convex_hull(pts)
	hull.resize(hull.size() - 1)          # the first corner comes again at the end
	var lo := pts[0]; var hi := pts[0]
	for p in pts: lo = lo.min(p); hi = hi.max(p)
	return hull if v.get_viewport().get_visible_rect().intersects(Rect2(lo, hi - lo)) else PackedVector2Array()

func boat_words() -> String:
	return "[b]The sixth company[/b]\nStill in the boat. " + (Feint.why_not(v.b) + "." if Feint.why_not(v.b) != "" else "Once a turn it can row along the shore or land. %s it for its orders." % ("Tap" if v.touch else "Click"))

## true when the tap was for the boat
func tap(sp: Vector2) -> bool:
	if not at_boat(sp): return false
	Audio.sfx("click")
	v.info_unit = null
	v._deselect()
	v.hud.say_hint("" if Feint.why_not(v.b) != "" else "Rest the pointer on an order to see what they'll do about it." if not v.touch else "")
	return true

# ------------------------------------------------------------------ on the field

## things as the rules have them. BattleView puts its companies right and then calls this
func sync() -> void:
	var b := v.b
	if v.preview: return
	var p := Feint.of(b)
	if p.is_empty():
		if boat: boat.queue_free(); boat = null
	else:
		if boat == null:
			boat = BoatNode.new(v)
			v.add_child(boat)
			boat.lie(int(p.col))
		if int(p.landed): _ashore(int(p.landed))
		elif absf(boat.position.x - BoatNode.column(int(p.col))) > 0.5: boat.lie(int(p.col))
	if Wagons.standing(b):
		if wagon == null or wagon.wrecked: _bring(b.map.cells[int(Wagons.of(b).i)], int(Wagons.of(b).dir))
	elif wagon and (not wagon.wrecked or b.turn > _wreck or b.unit_at(v.field.cell_at_world(wagon.position.x, wagon.position.z))): _clear_wagon()
	if not Lanes.of(b).is_empty():
		for u in b.units:
			var n: UnitNode = v.nodes.get(u.id)
			if n == null or not u.alive(): continue
			if Lanes.opened(b, u) != _is_open(n): _part(n, Lanes.opened(b, u))

func _ashore(id: int) -> void:
	boat.empty()
	if boat.position.z > BoatNode.wait_z() - 3.0:
		var n: UnitNode = v.nodes.get(id)
		boat.aground(boat.gap(n.position.x if n else BoatNode.column(int(Feint.of(v.b).col))))

func _bring(c: Cell, dir: int) -> void:
	_clear_wagon()
	wagon = WagonNode.new(v)
	v.add_child(wagon)
	wagon.stand(v.field.cell_pos(c), _way(dir))
	wagon.man_it()

func _clear_wagon() -> void:
	if wagon: wagon.queue_free()
	wagon = null

static func _way(dir: int) -> Vector3:
	var w := HexMap.axial_to_world(HexMap.DIRS[dir].x, HexMap.DIRS[dir].y).normalized()
	return Vector3(w.x, 0, w.y)

func _ground(x: float, z: float) -> float: return maxf(v.field.height_at(x, z), Field.WATER_Y)

func _arrow(cells: Array[Cell], col: Color, wide := 0.8, lines := true, from := 0.0) -> GroundArrow:
	var pts: Array[Vector3] = []
	for c in cells: pts.append(v.field.cell_pos(c))
	return _road(pts, col, wide, lines, from)

func _road(pts: Array[Vector3], col: Color, wide := 0.8, lines := true, from := 0.0) -> GroundArrow:
	if from > 0.0 and pts.size() > 1: pts[0] = pts[0] + (pts[1] - pts[0]).normalized() * from
	var a := GroundArrow.make(pts, _ground, col, wide, lines)
	v.add_child(a)
	return a

## what the opening view has to have in it besides our line: the boat off the beach
func first_view() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if boat and Feint.afloat(v.b): for s: float in [-1.0, 1.0]: out.append(boat.position + boat.basis.x * BoatNode.HALF * s)
	return out

## what lies on the ground all through the player's turn: the wagon's road and the guard's
func marks() -> void:
	_done_looking()
	_rub_out()
	var b := v.b
	if v.preview or b.phase != "player" or b.over or Pursuit.on(b): return
	if Wagons.standing(b):
		_signs.append(_lane())
		_name_it()
	var p := Feint.of(b)
	if p.size() and int(p.landed) == 0 and int(p.pull) and int(p.turn) == b.turn: _signs.append(_guard_road(b.unit_by_id(int(p.pull)), b.map.cells[int(p.to)]))

## one word over the wagon: against the wall it could be anybody's
func _name_it() -> void:
	if wagon == null: return
	var l := Label3D.new()
	l.text = "Wagon"
	l.font = UIKit.heavy_font
	l.font_size = 38
	l.pixel_size = 0.022
	l.modulate = Color("#ff7a5a")
	l.outline_size = 10
	l.outline_modulate = Color(0.1, 0.03, 0.02)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = wagon.position + Vector3(0, 3.4, 0)
	v.add_child(l)
	_signs.append(l)

func _rub_out() -> void:
	for a in _signs: if is_instance_valid(a): a.queue_free()
	_signs.clear()

## the wagon's road as far as whoever would stop it
func _lane() -> GroundArrow:
	var b := v.b
	var run := Wagons.lane(b)
	var hits := Wagons.forecast(b)
	if hits.size() and not hits[-1].over:
		var to := run.find(b.hex_of(b.unit_by_id(hits[-1].id)))
		run = run.slice(0, to + 1)
	if run.size() < 2: return GroundArrow.new()
	return _arrow(run, GroundArrow.RED, 1.05, true, 3.4)

func _guard_road(u: Unit, to: Cell) -> GroundArrow:
	var pts: Array[Vector3] = [v.field.cell_pos(v.b.hex_of(u)), v.field.cell_pos(to)]
	return _road(pts, GroundArrow.PALE, 0.7, false, 1.5)

# the same roads, for an order that is only being thought about

func _show_row(dir: int) -> void:
	var b := v.b
	if Feint.why_not_row(b, dir) != "": return
	var f := Feint.forecast(b, dir)
	var c: Cell = b.map.cells[f.i]
	var pts: Array[Vector3] = [boat.position, Vector3(BoatNode.column(c.col), 0, BoatNode.wait_z())]
	_asked.append(_road(pts, GroundArrow.GOLD, 0.9, false, 3.0))
	if f.id:
		_asked.append(_guard_road(b.unit_by_id(f.id), b.map.cells[f.to]))
		v.field.mark(b.hex_of(b.unit_by_id(f.id)), "target", "piece")

func _show_land() -> void:
	var l := Feint.landing(v.b)
	if Feint.why_not(v.b) != "" or l.is_empty(): return
	var c: Cell = v.b.map.cells[int(l.i)]
	var pts: Array[Vector3] = [boat.position, v.field.cell_pos(c)]
	_asked.append(_road(pts, GroundArrow.GOLD, 0.9, false, 4.5))
	v.field.mark(c, "dest", "piece")

func _show_drill(u: Unit) -> void:
	for x: Dictionary in SilentDrill.effect(v.b, u):
		var o := v.b.hex_of(v.b.unit_by_id(x.id))
		v.field.mark(o, "target", "piece")
		var run: Array[Cell] = [o]
		for i: int in x.path: run.append(v.b.map.cells[i])
		if run.size() > 1: _asked.append(_arrow(run, GroundArrow.GOLD, 0.8, false, 1.2))

func _show_lanes(u: Unit) -> void:
	if Lanes.why_not(v.b, u) != "": return
	for x: Dictionary in Lanes.forecast(v.b, u):
		var from: Cell = null
		for y: Dictionary in v.b.intent.list: if int(y.e) == int(x.id): from = v.b.map.hex_at(int(y.q), int(y.r))
		var run: Array[Cell] = [from, v.b.hex_of(u)]
		if int(x.to) >= 0: run.append(v.b.map.cells[int(x.to)])
		_asked.append(_arrow(run, GroundArrow.GOLD, 0.9, false))

## ask for the prompt that belongs to what's on the field
func teach(ask: Callable) -> void:
	var b := v.b
	var ours := b.side_units("A")
	# marching first: it's the first battle, and he has five companies ashore to think about
	if Feint.why_not(b) == "" and (b.turn >= 2 or ours.any(func(u: Unit) -> bool: return u.acted)): ask.call("boat")
	if not SilentDrill.of(b).is_empty(): ask.call("drill")
	if Wagons.standing(b): ask.call("wagon")
	if not Lanes.of(b).is_empty() and not Vow.on(b) and (b.turn >= 2 or v.sel != null and Lanes.forecast(b, v.sel).size()): ask.call("lanes")

## the wagon and the road on the ground, made and drawn behind the curtain
func warm(stage: Node3D, at: Vector3) -> void:
	if not Wagons.of(v.b).is_empty():
		for k in ["wagon_body", "wagon_wheel", "wagon_spill"]:
			var mi := MeshInstance3D.new()
			mi.mesh = WagonNode.part(k)
			mi.material_override = v.fleet._hull_mat
			stage.add_child(mi)
			mi.global_position = at
	var pts: Array[Vector3] = [at - Vector3(2, 0, 0), at + Vector3(2, 0, 0)]
	stage.add_child(GroundArrow.make(pts, func(_x: float, _z: float) -> float: return at.y, GroundArrow.RED))

# ------------------------------------------------------------------ the shows

## how many of the events from here belong to one of these scenes, or 0
func span(evs: Array, i: int) -> int:
	var e: Dictionary = evs[i]
	var k := i + 1
	match e.e:
		"boat":
			return 2 if e.what == "land" and k < evs.size() and evs[k].e == "spawn" else 1
		"drill":
			while k < evs.size() and evs[k].e in FOLLOWS: k += 1
			return k - i
		"wagon":
			if e.what == "rolls": while k < evs.size() and evs[k].e in FOLLOWS and not (evs[k].e == "hurt" and evs[k].get("why", "") != "wagon"): k += 1
			return k - i
		"lanes":
			if e.what == "through" and k < evs.size() and evs[k].e in ["move", "face"] and int(evs[k].id) == int(e.a): k += 1
			return k - i
		"move":
			if int(e.id) == _pull and _pull != 0: return 1
			# a chariot on its way to a company with its lanes open: all of the charge is one scene
			while k < evs.size() and evs[k].e in ["chron", "face"]: k += 1
			if k < evs.size() and evs[k].e == "lanes" and evs[k].what == "through" and int(evs[k].a) == int(e.id): return k - i + span(evs, k)
	return 0

func show(evs: Array) -> void:
	var e: Dictionary = evs[0]
	for x: Dictionary in evs: if x.e in ["boat", "drill", "wagon", "lanes"]: e = x; break
	_done_looking()
	if KingCharge.quick(v): await _plain(evs); return
	_rub_out()
	v._no_marks()
	v.field.clear_marks()          # the blue and the red come back with the next refresh
	if v.hud: v.hud.show_words("")
	v._pull_back()
	if v.prompts and v.b.phase == "player": v.prompts.did(e.e)
	_filming = true
	_began = Time.get_ticks_msec()
	match "%s %s" % [e.e, e.get("what", "")]:
		"boat row": await _film_row(e)
		"boat land": await _film_land(e, evs)
		"boat doubt": await _film_doubt(e)
		"drill ": await _film_drill(e, evs.slice(1))
		"wagon stands": await _film_stands(e)
		"wagon rolls": await _film_rolls(e, evs.slice(1))
		"wagon gone": _clear_wagon()
		"lanes open": await _film_open(e)
		"lanes through": await _film_through(e, evs)
		"move ": await _film_meet(e)
	_filming = false
	Engine.time_scale = 1.0
	Audio.duck(false)
	v._pull_back()
	v.rig.ease_k = 8.0

## no film: everything where it ends up
func _plain(evs: Array) -> void:
	for e: Dictionary in evs:
		match "%s %s" % [e.e, e.get("what", "")]:
			"boat row":
				_pull = int(e.id)
				if boat: boat.lie(v.b.map.cells[int(e.i)].col)
			"boat land", "boat doubt", "wagon stands", "wagon rolls", "wagon gone", "lanes through":
				if e.e == "wagon" and e.what != "stands": _clear_wagon()
				if e.e == "wagon" and e.what == "stands": _bring(v.b.map.cells[int(e.i)], int(e.dir))
			"drill ":
				var n: UnitNode = v.nodes.get(int(e.id))
				if n: v._ripple(n.position, HexMap.HW * SilentDrill.REACH); Audio.sfx("drill_shout", n.position)
			"lanes open":
				var n: UnitNode = v.nodes.get(int(e.id))
				if n: _part(n, true)
			_:
				if e.e == "move" and int(e.id) == _pull: _pull = 0
				await v._play_one(e)

## one picture further on: how many seconds of the scene went by
func _tick() -> float:
	await get_tree().process_frame
	v._step_t = 0.0
	return minf(get_process_delta_time(), 0.1 * maxf(1.0, Engine.time_scale)) * v.spd

func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec: t += await _tick()

## the camera down to `p`, seen from `yaw` round it; the player's own view is kept to go back to
func _aim(p: Vector3, dist: float, yaw: float, k := 5.0) -> void:
	var rig := v.rig
	if v._saved_view.is_empty(): v._saved_view = {"t": rig._goal_target, "d": rig._goal_dist, "y": rig._goal_yaw}
	v.hud.clear_for_fight(true)
	rig.ease_k = k
	rig._goal_yaw = rig._goal_yaw + wrapf(yaw - rig._goal_yaw, -PI, PI)
	rig.look_at_point(p, dist)

## of the two sides of a road going `d` past `p`, the one with fewer men and trees in front of the camera, or else the one
## nearer to where the player is looking from. `ahead`: 0 square on to the road, toward PI/2 from in front of it
func _beside(p: Vector3, d: Vector3, ahead: float, far: float, but: Array = []) -> float:
	var on := atan2(d.x, d.z)
	var best := 0.0
	var bs := 1e9
	for yaw: float in [on + PI * 0.5 - ahead, on - PI * 0.5 + ahead]:
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var s := absf(wrapf(yaw - v.rig._goal_yaw, -PI, PI)) * 0.4
		for id: int in v.nodes:
			var n: UnitNode = v.nodes[id]
			if n in but or not is_instance_valid(n): continue
			var q := n.position - p
			var near := q.dot(out)
			if near > 1.0 and near < far and (q - out * near).length() < 3.0 + near * 0.5: s += 1.0
		for i in 3:
			var c := v.field.cell_at_world(p.x + out.x * (i + 1) * far / 4.0, p.z + out.z * (i + 1) * far / 4.0)
			if c and c.t == "forest": s += 0.8
			if c and c.cost() >= 4: s += 1.5
		if s < bs: bs = s; best = yaw
	return best

# ---- the boat

func _film_row(e: Dictionary) -> void:
	_pull = int(e.id)
	var x0 := BoatNode.column(v.b.map.cells[int(e.from)].col)
	var x1 := BoatNode.column(v.b.map.cells[int(e.i)].col)
	var dir := signf(x1 - x0)
	var z := BoatNode.wait_z()
	# from out at sea behind it, the ships and the shore going by
	_aim(Vector3(x0 + dir * 1.0, 1.0, z - 2.0), 24.0, -dir * 1.2, 4.0)
	await _wait(0.45)
	Audio.sfx("boat_row", boat.position)
	var n: UnitNode = v.nodes.get(int(e.id))
	if n: _turn_to(n, Vector3(x1, 0, z) - n.position, 0.8)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + await _tick() / 3.2)
		var s := smoothstep(0.0, 1.0, k)
		var broad := smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.86, 1.0, k))
		boat.pulling = smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.88, 1.0, k))
		boat.set_out(Vector2(lerpf(x0, x1, s), z), PI * 0.5 - dir * 1.45 * broad)
		v.rig._goal_target = Vector3(boat.position.x + dir * 2.5, 1.0, z - 2.0 - 3.0 * k)
	boat.lie(v.b.map.cells[int(e.i)].col)
	if n == null: await _wait(0.3); return
	# and who saw it
	var to := v.field.cell_pos(v.b.map.cells[int(e.to)])
	var d := to - n.position
	_signs.append(_guard_road(v.b.unit_by_id(int(e.id)), v.b.map.cells[int(e.to)]))
	_aim(n.position + d.normalized() * 5.0, 24.0, atan2(-d.x, -d.z) + 0.3, 4.0)
	await _wait(0.7)
	n.anim("ready", 0.4)
	Audio.sfx("horn", n.position, -8.0)
	v._pop(n.position + Vector3(0, 4.4, 0), "They've seen the boat", UIKit.GOLD, 0.95)
	await _wait(1.2)
	n.anim_settle()

## the guard on his way down to it, from behind them, with the sea in front
func _film_meet(e: Dictionary) -> void:
	_pull = 0
	var n: UnitNode = v.nodes.get(int(e.id))
	var last: Array = e.path[-1]
	if n == null or e.path.size() < 2: await v._play_one(e, false); return
	var to := v.field.cell_pos(v.b.map.hex_at(int(last[0]), int(last[1])))
	var d := to - n.position
	d.y = 0
	d = d.normalized()
	_aim(n.position + d * 6.0, 20.0, atan2(-d.x, -d.z) + 0.35, 4.0)
	await _wait(0.5)
	var on := {"done": false}
	var run := func() -> void:
		await v._play_one(e, false)
		on.done = true
	run.call()
	while not on.done:
		await _tick()
		if is_instance_valid(n): v.rig._goal_target = n.position + d * 6.0
	await _wait(0.35)

func _film_land(e: Dictionary, evs: Array) -> void:
	_pull = 0
	var c: Cell = v.b.map.cells[int(e.i)]
	var there := v.field.cell_pos(c)
	var x := boat.gap(there.x)
	var from := Vector2(boat.position.x, boat.position.z)
	var to := Vector2(x, boat.beach_z(x))
	# from out at sea, looking straight up the gap between the ships
	_aim(Vector3((from.x + x) * 0.5, 1.0, from.y - 4.0), 23.0, 0.22, 4.0)
	await _wait(0.4)
	Audio.sfx("boat_row", boat.position)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + await _tick() / 3.0)
		# across to the gap first, clear of their prows, and then in at a run
		var over := smoothstep(0.0, 0.45, k)
		var run := maxf(0.0, (k - 0.3) / 0.7)
		run = run * run * (1.6 - 0.6 * run)
		boat.pulling = 1.0 - smoothstep(0.93, 1.0, k)
		var side := clampf((x - from.x) / 14.0, -0.6, 0.6)
		boat.set_out(Vector2(lerpf(from.x, x, over), lerpf(from.y, to.y, run)), PI * 0.5 - side * sin(PI * clampf(k / 0.45, 0.0, 1.0)))
		v.rig._goal_target = Vector3(boat.position.x, 1.2, maxf(there.z + 2.0, boat.position.z - 6.0))
	boat.aground(x)
	var bow := boat.bow()
	Audio.sfx("thud", bow)
	Fx.shake(v, 0.35, bow)
	Fx.of(v).dust(bow, 12.0, 1.6, 1.4, 1.5)
	var spawn: Array = evs.filter(func(q: Dictionary) -> bool: return q.e == "spawn")
	if spawn.is_empty(): boat.empty(); return
	# over the bow and up the sand to form
	var n := v._spawn(spawn[0], false)
	n.pace = v.spd
	n._step_out()
	n._home = true
	for i in n.men.size():
		var m: Dictionary = n.men[i]
		m.at = Vector3(bow.x + (i % 4 - 1.5) * 0.5, 0, bow.z + 0.6 + 0.35 * (i % 3))
		m.ang = 0.0
		m.late = 0.1 + i * 0.055
		m.v = 4.2
		n._go_clip(m, true, true)
	# over the boat's stern at them, between the ships on either side
	_aim(there.lerp(Vector3(bow.x, there.y, bow.z), 0.35), 18.0, clampf(atan2(bow.x - there.x, maxf(1.0, bow.z - there.z)), -0.4, 0.4), 4.0)
	Audio.sfx("march", bow)
	for i in BoatNode.MEN:
		await _wait(0.09)
		if boat.crew.size(): v.crowd.remove(int(boat.crew.pop_front().h))
	var t := 0.0
	while n.out and t < 3.0: t += await _tick()
	n.anim_cheer()
	Audio.sfx("shield", n.position)
	v._pop(n.position + Vector3(0, 4.4, 0), "Ashore", UIKit.GOLD, 1.1)
	await _wait(1.0)
	n.anim_settle()

func _film_doubt(e: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	if n == null: return
	await v._follow(n.position)
	v._pop(n.position + Vector3(0, 4.2, 0), "They've seen through it", UIKit.CREAM, 0.95)
	await _wait(0.7)

func _turn_to(n: UnitNode, d: Vector3, sec: float) -> void:
	var a := n.body.rotation.y
	n.create_tween().tween_property(n.body, "rotation:y", a + wrapf(atan2(d.x, d.z) + PI - a, -PI, PI), sec / v.spd).set_trans(Tween.TRANS_SINE)

# ---- the silent drill

## every man turns the same way at the same moment
func _wheel(n: UnitNode, base: Array, from: float, to: float, sec: float) -> void:
	var t := 0.0
	while t < sec and is_instance_valid(n):
		t += await _tick()
		var k := smoothstep(0.0, 1.0, t / sec)
		for i in base.size(): n.men[i].yaw = float(base[i]) * (1.0 - k if from == 0.0 else k if to == 0.0 else 0.0) + lerpf(from, to, k)
		n._last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

func _film_drill(e: Dictionary, after: Array) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	if n == null: await _plain(after); return
	var mid := Vector3.ZERO
	for x: Dictionary in e.hits: if v.nodes.has(int(x.id)): mid += v.nodes[int(x.id)].position / e.hits.size()
	var d := mid - n.position
	d.y = 0
	d = d.normalized()
	# low beside the company, with the horsemen beyond it, and the wind and the music gone
	_aim(n.position + d * 2.2, 13.5, atan2(-d.x, -d.z) + (0.62 if wrapf(atan2(-d.x, -d.z) - v.rig._goal_yaw, -PI, PI) < 0 else -0.62), 4.5)
	Audio.duck(true)
	_turn_to(n, d, 0.6)
	while n.out: await _tick()
	await _wait(0.75)
	var base := n.men.map(func(m: Dictionary) -> float: return m.yaw)
	for m in n.men: if m.alive: n._do(m, "ready")
	Audio.sfx("drill_turn", n.position)
	await _wait(0.45)
	for leg: Array in [[0.0, -0.85], [-0.85, 0.85], [0.85, 0.0]]:
		Audio.sfx("drill_turn", n.position, -2.0)
		await _wheel(n, base, leg[0], leg[1], 0.26 if leg[0] == 0.0 or leg[1] == 0.0 else 0.36)
		await _wait(0.22)
	await _wait(HUSH)
	# and then all of them
	Audio.sfx("drill_shout", n.position, 3.0)
	for m in n.men: if m.alive: n._do(m, "thrust" if int(m.rank) < 2 else "cheer", randf() * 0.05)
	Fx.shake(v, 0.55, n.position)
	v._ripple(n.position, HexMap.HW * (SilentDrill.REACH + 0.4))
	Fx.of(v).dust(n.position, 18.0, 2.6, 1.3, 1.4, 0.0, Vector3(0, 0.4, 0), 0.4)
	for x: Dictionary in e.hits:
		var o: UnitNode = v.nodes.get(int(x.id))
		if o == null: continue
		for m in o.men:
			if not m.alive or not m.has("hh"): continue
			var late := 0.12 + randf() * 0.18
			v.crowd.play(m.hh, "rear" if randf() < 0.7 else "hit", late)
			v.crowd.play(m.h, "ride_hit", late)
	await _wait(0.35)
	_aim(mid.lerp(n.position, 0.18), 21.0, v.rig._goal_yaw, 4.0)
	Audio.sfx("gallop", mid, -4.0)
	await _wait(0.75)
	for x: Dictionary in e.hits:
		var o: UnitNode = v.nodes.get(int(x.id))
		if o: v._pop(o.position + Vector3(0, 4.6, 0), "Morale -%d" % SilentDrill.FEAR, Color("#ffb070"), 0.95)
	Fx.of(v).dust(mid, 16.0, 4.0, 1.6, 1.8)
	for x: Dictionary in after:
		if x.e == "ground":
			var o: UnitNode = v.nodes.get(int(x.id))
			if o: o.pace = v.spd; o.shift(v.field.cell_pos(v.b.map.hex_at(int(x.q), int(x.r))), 0.8, true)
	await _wait(0.9)
	for x: Dictionary in after: if x.e != "ground" and x.e != "chron": await v._play_one(x)
	n.anim_cheer()
	await _wait(0.9)
	for i in base.size(): n.men[i].yaw = base[i]
	n.anim_settle()
	for x: Dictionary in e.hits:
		var o: UnitNode = v.nodes.get(int(x.id))
		if o and not o.out: o.anim_settle()
	Audio.duck(false)

# ---- the wagon

func _film_stands(e: Dictionary) -> void:
	var c: Cell = v.b.map.cells[int(e.i)]
	_bring(c, int(e.dir))
	var way := _way(int(e.dir))
	var at := v.field.cell_pos(c)
	# from down the hill, where our men are
	_aim(at + way * 7.0, 25.0, atan2(way.x, way.z) + 0.45, 4.0)
	Audio.sfx("wagon_roll", at, -12.0)
	var t := 0.0
	while t < 0.8:
		t += await _tick()
		wagon.stand(at - way * (1.0 - smoothstep(0.0, 0.8, t)) * 1.6, way)
	wagon.stand(at, way)
	Audio.sfx("shield", at, -6.0)
	# the road it will take, laid out hex by hex down to them
	var run: Array[Cell] = []
	for i in e.lane: run.append(v.b.map.cells[int(i)])
	for k in range(2, run.size() + 1):
		_rub_out()
		_signs.append(_arrow(run.slice(0, k), GroundArrow.RED, 1.05, true, 3.4))
		await _wait(0.09)
	await _wait(0.8)

func _film_rolls(e: Dictionary, after: Array) -> void:
	var b := v.b
	if wagon == null or wagon.wrecked: _bring(b.map.cells[int(e.lane[0])], int(e.dir))
	var way := _way(int(e.dir))
	var from := v.field.cell_pos(b.map.cells[int(e.lane[0])])
	var stops: Array[Dictionary] = []        # {s: how far down the road, n, x: the hit, hurt: the event}
	for x: Dictionary in e.hits:
		var n: UnitNode = v.nodes.get(int(x.id))
		if n == null: continue
		var hurt: Array = after.filter(func(q: Dictionary) -> bool: return q.e == "hurt" and int(q.id) == int(x.id))
		stops.append({"s": (n.position - from).dot(way), "n": n, "x": x, "hp": float(hurt[0].hp) if hurt.size() else 0.0, "met": false})
	var whole := (v.field.cell_pos(b.map.cells[int(e.lane[-1])]) - from).dot(way)
	var end := whole
	var last: Dictionary = stops[-1] if stops.size() and not stops[-1].x.over else {}
	if last.size(): end = float(last.s) - 3.0
	var yaw := _beside(from + way * end * 0.7, way, 0.75, 14.0, stops.map(func(st: Dictionary) -> UnitNode: return st.n))
	_aim(from + way * 4.0, 17.0, yaw, 4.0)
	await _wait(0.9)
	for h in wagon.hands: v.crowd.play(h, "slash", randf() * 0.12)
	Audio.sfx("shield", from)
	await _wait(0.45)
	Audio.sfx("wagon_roll", from, 2.0)
	var s := 0.0
	var speed := 0.6
	for st in stops: if st.x.over: st.n.anim("block", 0.25)
	while s < end:
		var dt := await _tick()
		speed = minf(speed + 8.5 * dt, 13.0)
		var step := minf(speed * dt, end - s + 0.001)
		s += step
		var p := from + way * s
		var up := 0.0
		for st in stops:
			if not is_instance_valid(st.n) or not st.x.over: continue
			var off: float = s - float(st.s)
			up = maxf(up, 0.95 * smoothstep(-3.4, -1.7, off) * (1.0 - smoothstep(1.9, 3.8, off)))
			# down on one knee with the shields over them
			st.n.body.position.y = -0.5 * smoothstep(-7.0, -4.0, off) * (1.0 - smoothstep(3.0, 6.0, off))
			if not st.met and off > -1.7:
				st.met = true
				_over(st)
		wagon.lift = up + absf(sin(s * 1.7)) * 0.05 * clampf(speed / 8.0, 0.0, 1.0)
		wagon.stand(p, way)
		wagon.rolled(step)
		if randf() < dt * 22.0: Fx.of(v).dust(p - way * 1.4, 1.6, 0.9, 1.1, 1.5, 0.0, Vector3.ZERO, 0.5)
		v.rig._goal_target = p + way * lerpf(3.0, 1.5, s / maxf(end, 1.0)) + Vector3(0, 0.4, 0)
		v.rig.ease_k = 6.0
	_wreck = b.turn
	wagon.lift = 0.0
	var at := from + way * end
	Audio.sfx("wagon_hit", at, 2.0)
	Fx.shake(v, 0.9, at)
	wagon.crash(at, way, 0.5 / v.spd)
	Fx.of(v).dust(at + way * 1.5, 26.0, 2.2, 1.7, 2.2)
	Fx.of(v).clods(at + way * 1.8 + Vector3(0, 0.6, 0), 16.0, 4.6, 0.0, Color(0.45, 0.42, 0.38))
	if last.size():
		var n: UnitNode = last.n
		v._pop(n.position + Vector3(0, 3.4, 0), "-%d" % int(last.x.dmg), UIKit.GOLD, 1.5)
		if float(last.hp) > 0.0: n.ride_down(at, way, 11.0, float(last.hp))
		v._slowmo(0.35, 0.45)
	await _wait(1.3)
	for st in stops: if is_instance_valid(st.n): st.n.body.position.y = 0.0; if st.x.over: st.n.anim_settle()
	for x: Dictionary in after: if not x.e in ["hurt", "chron"]: await v._play_one(x)
	wagon.leave()
	_wreck = b.turn
	await _wait(0.4)

## over their shields: the boards jump and the men under them grunt
func _over(st: Dictionary) -> void:
	var n: UnitNode = st.n
	for i in 3: get_tree().create_timer(i * 0.09 / v.spd).timeout.connect(func() -> void: Audio.sfx("shield", n.position, 1.0 - i * 2.0))
	Audio.sfx("body", n.position, -4.0)
	Fx.shake(v, 0.5, n.position)
	for i in 5: Fx.of(v).sparks(n.position + Vector3(randf_range(-1, 1), 1.5, randf_range(-1.2, 1.2)), 5.0, randf() * 0.3)
	v._pop(n.position + Vector3(0, 3.6, 0), "-%d" % int(st.x.dmg), UIKit.CREAM, 1.1)
	if float(st.hp) > 0.0: n.set_hp(float(st.hp))

# ---- the lanes

static func _is_open(n: UnitNode) -> bool: return n.get_meta("lanes", false)

## the files draw apart to either side of a lane a team can go down, or close up again. They walk to it
func _part(n: UnitNode, on: bool, at_once := false) -> void:
	n.set_meta("lanes", on)
	if n.men.is_empty() or n.beasts: return
	if not on:
		n._step_out()
		n._dress()
		return
	n._step_out()
	for m in n.men:
		if not m.alive: continue
		var o: Vector3 = m.off
		var side := signf(o.x) if absf(o.x) > 0.06 else (1.0 if int(m.rank) % 2 else -1.0)
		m.off = Vector3(side * (1.3 + absf(o.x) * 0.66), 0, o.z)
		m.v = 9.0 if at_once else maxf(1.1, absf(m.off.x - o.x) / 0.7)
		m.late = 0.0 if at_once else float(int(m.rank)) * 0.08
		n._go_clip(m, true, false)
	n._home = true

func _film_open(e: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	if n == null: return
	Audio.sfx("march", n.position, -2.0)
	Audio.sfx("drill_turn", n.position, -4.0)
	_aim(n.position, 19.0, v.rig._goal_yaw, 5.0)
	await _wait(0.35)
	_part(n, true)
	v._pop(n.position + Vector3(0, 4.4, 0), "Lanes open", UIKit.GOLD, 1.0)
	await _wait(1.0)

func _film_through(e: Dictionary, evs: Array) -> void:
	var b := v.b
	var n: UnitNode = v.nodes.get(int(e.id))
	var c: UnitNode = v.nodes.get(int(e.a))
	var cells: Array[Cell] = []
	var facing := 0
	for x: Dictionary in evs:
		if x.e == "move":
			for p: Array in x.path:
				var h := b.map.hex_at(int(p[0]), int(p[1]))
				if cells.is_empty() or cells[-1] != h: cells.append(h)
		if x.has("facing"): facing = int(x.facing)
	if n == null or c == null: await _plain(evs); return
	if int(e.to) < 0 or cells.size() < 3 or not (c.beasts or c.lone):
		# nowhere to go behind: he sees the lane too late and hauls them in at the mouth of it
		_aim(n.position, 18.0, _beside(n.position, n.position - c.position, 0.3, 15.0, [n, c]), 5.0)
		await _wait(0.5)
		c.set_facing(facing)
		c.anim("rear", 0.1)
		Audio.sfx("gallop", c.position)
		v._pop(c.position + Vector3(0, 4.4, 0), "No room behind them", UIKit.CREAM, 0.9)
		await _wait(1.2)
		c.anim_settle()
		return
	var u := b.unit_by_id(int(e.id))
	var here := n.position
	var road := Curve3D.new()
	road.bake_interval = 0.4
	road.up_vector_enabled = false
	var pts: Array[Vector3] = []
	for h in cells: pts.append(v.field.cell_pos(h))
	var mouth := pts.size() - 3               # the last hex before ours
	for i in pts.size():
		var h := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
		if i >= mouth: h = Vector3.ZERO
		road.add_point(pts[i], -h, h)
	var d := here - pts[mouth]
	d.y = 0
	d = d.normalized()
	var whole := road.get_baked_length()
	var s_here := road.get_closest_offset(here)
	# behind our own men, looking out over them at what's coming
	var yaw := atan2(d.x, d.z)
	var turn := signf(wrapf(_beside(here + d * 2.0, d, 0.42, 15.0, [n, c]) - yaw, -PI, PI))
	_aim(here - d * 1.5, 16.0, yaw + turn * 0.42, 4.0)
	if not _is_open(n): _part(n, true)
	# the lane has to point at them; whichever end of the company is nearer to it
	var way := -d if (-n.body.global_basis.z).dot(-d) >= 0.0 else d
	_turn_to(n, way, 0.5)
	await _wait(0.8)
	Audio.sfx("gallop", c.position, 2.0)
	c.pace = v.spd
	c.anim_move(true, 11.0)
	var live: Array = c.men.filter(func(m: Dictionary) -> bool: return m.alive)
	live.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.off.z < y.off.z)
	var wedge := live.map(func(m: Dictionary) -> Vector3: return m.off)
	var file := []
	for i in live.size(): file.append(Vector3(0, 0, -0.4 + 4.6 * i))
	var s := 0.0
	var t := 0.0
	var passed := false
	while s < whole:
		var dt := await _tick()
		t += dt
		var speed := 11.0 * clampf(minf(0.35 + t * 1.6, 0.25 + (whole - s) * 0.3), 0.0, 1.0)
		s = minf(whole, s + maxf(speed, 1.2) * dt)
		c.position = road.sample_baked(s, true)
		var ahead := road.sample_baked(minf(whole, s + 0.8)) - road.sample_baked(maxf(0.0, s - 0.5))
		if Vector2(ahead.x, ahead.z).length() > 0.05: c.body.rotation.y = lerp_angle(c.body.rotation.y, atan2(ahead.x, ahead.z) + PI, 1.0 - exp(-10.0 * dt))
		# into single file before they get to it
		var in_file := smoothstep(0.0, 1.0, minf(t / 0.6, 1.0))
		for i in live.size(): live[i].off = (wedge[i] as Vector3).lerp(file[i], in_file)
		if not passed and s > s_here - 1.5:
			passed = true
			v._slowmo(0.4, 0.8)
			Audio.sfx("gallop", here, 3.0)
			# round to the side of them as they come out behind, with our men and the horses both in it
			_aim(here + d * 3.0, 17.0, yaw + turn * 1.15, 2.6)
			for m in n.men: if m.alive: n._do(m, "block" if randf() < 0.4 else "ready", randf() * 0.2)
		if passed: v.rig._goal_target = here.lerp(c.position, 0.75)
	# hauled in at last, with their backs to everybody
	c.rear()
	Fx.of(v).dust(c.position, 20.0, 2.4, 1.7, 1.9)
	Fx.shake(v, 0.3, c.position)
	t = 0.0
	var were := live.map(func(m: Dictionary) -> Vector3: return m.off)
	var a0 := c.body.rotation.y
	var a1 := a0 + wrapf(HexMap.DIRANG[facing] + PI - a0, -PI, PI)
	n.anim_cheer()
	v._pop(c.position + Vector3(0, 4.6, 0), "Through, and touched nobody" if c.beasts else "Straight through", UIKit.GOLD, 0.95)
	while t < 0.9:
		t += await _tick()
		var k := smoothstep(0.0, 0.9, t)
		for i in live.size(): live[i].off = (were[i] as Vector3).lerp(wedge[i], k)
		c.body.rotation.y = lerpf(a0, a1, k)
	for i in live.size(): live[i].off = wedge[i]
	c.anim_settle()
	await _wait(0.7)
	n.anim_settle()
	if u and is_instance_valid(n): _turn_to(n, Vector3(sin(HexMap.DIRANG[u.facing]), 0, cos(HexMap.DIRANG[u.facing])), 0.4)
	await _wait(0.45)
