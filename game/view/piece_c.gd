class_name PieceC
extends Node3D
## The Caudine Forks as the player sees and works them (rules: Ring): the two lines that say where each consul is going, the
## signs over the six ways, who is standing up and who is flat on his face, the trees, and the shields on the pile.
## BattleView owns one. In any other battle it does nothing at all. What is watched is in PieceCFilms.

const DYE := {"postumius": Color("#ffab24"), "veturius": Color("#8fe3ff")}
const GOOD := "#8fcf6a"
const BAD := "#e08a70"
const GOLD := "#eabd45"

var v: BattleView
var here := false                ## is this that battle
var props: RingProps = null
var pins: WayPins = null
var lines: Array[GroundLine] = []        ## one for each army, in the order Ring has them
var ghosts: Array[GroundLine] = []       ## where they would go, while the pointer asks
var eyes := {}                           ## Ring.eyes, as it was last drawn
var _asked := -1                         ## a way whose trees he has been asked about dropping on nobody
var _card := false
var _over := ""
var _cursor := false
var _laid_t := -1                        ## the turn a company was last seen laying down its shields
var _film := false                       ## a film has the trees and the men, and sync leaves them alone

func _init(view: BattleView) -> void:
	v = view
	name = "PieceC"
	here = Ring.on(v.b)
	if here: Poses.learn()

## once there is a field: the trees stand there behind the menus as well
func plant() -> void:
	if not here: return
	props = RingProps.new(v, Ring.ways(v.b))
	add_child(props)
	for k: String in DYE:
		lines.append(GroundLine.new(v.field, DYE[k]))
		ghosts.append(GroundLine.new(v.field, DYE[k]))
	for l in lines + ghosts: add_child(l)
	for g in ghosts: g.fade(0.6)
	for w: Dictionary in Ring.ways(v.b): _trees(w, true)

func _exit_tree() -> void: if _cursor: Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _cell(i: int) -> Cell: return v.b.map.cells[i]
func _pos(i: int) -> Vector3: return v.field.cell_pos(_cell(i))
static func low(n: String) -> String: return n.left(1).to_lower() + n.substr(1)
func _way(w: int) -> String: return low(Ring.ground(v.b).ways[w].n)

## may he change anything now
func ready() -> bool:
	return here and not v.busy and not v.b.over and (v.drawing or v.b.phase == "player") and not v.hud.dialogue_open() and not v.hud.modal and v.aim_k == ""

# ------------------------------------------------------------------ as the rules have it

func sync() -> void:
	if not here or v.preview or _film: return
	if pins == null:
		pins = WayPins.new()
		v.hud.add_child(pins)
		v.hud.move_child(pins, v._stems.get_index() + 1)
	if not _card and v.wing:
		_card = true
		var was := v.hud.card_fn
		v.hud.card_fn = func(u: Unit, box: VBoxContainer) -> void:
			if was.is_valid(): was.call(u, box)
			card(u, box)
	var b := v.b
	var ways := Ring.ways(b)
	for w: Dictionary in ways:
		_trees(w, false)
		if w.spent and props.heaped[w.k] == 0 and int(Ring.of(b).used[w.k]) > w.shut.size() and not w.open:
			for i in (int(Ring.of(b).used[w.k]) - w.shut.size()) * 12: props.heap(w.k)
	stand(ways)
	eyes = Ring.eyes(b)
	draw_lines()
	give_pins(ways)

func _trees(w: Dictionary, _first: bool) -> void:
	props.set_way(w.k, w.spent, float(_cell(w.trees).gate_hp) / Ring.TREES if w.spent else 1.0, w.open)

## who is on his feet along the rim and who isn't
func stand(ways: Array) -> void:
	for u in v.b.side_units("A"):
		var n: UnitNode = v.nodes.get(u.id)
		if n and not n.out: n.strike("lie" if Ring.lies(v.b, u) else "")
	for w: Dictionary in ways: props.band(w.k, w.band)

func give_pins(ways: Array) -> void:
	if pins == null: return
	var list := []
	for w: Dictionary in ways:
		var out := (_pos(w.rim) - _pos(w.top)) * Vector3(1, 0, 1)
		var who := []
		for id: int in eyes: if eyes[id].way == w.k: var a: String = Ring.of(v.b).armies[eyes[id].army].k; who.append([ForksTalk.NAMES[a], DYE[a]])
		var state := "open" if w.open else "shut" if w.spent and w.shut.size() else "spent" if w.spent else "up" if w.shown or w.shields > 0 else "low" if w.there else "none"
		list.append({"k": w.k, "at": _pos(w.rim) + out.normalized() * 2.7, "state": state, "shields": w.shields, "shut": w.shut.size(), "held": w.held, "would": Ring.would_shut(v.b, w.k).size() if not w.spent else 0, "cut": roundi(100.0 - 100.0 * float(_cell(w.trees).gate_hp) / Ring.TREES) if w.spent and not w.open else 0, "axe": not w.spent and v.b.turn_started, "who": who})
	pins.give(list)

## from a consul's feet past the trees he is making for and up to the neck of the path, or to the top once he is in it
func road(x: Dictionary, id: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var w: Dictionary = Ring.ground(v.b).ways[x.way]
	var n: UnitNode = v.nodes.get(id)
	if n: out.append(Vector2(n.position.x, n.position.z))
	var at: int = x.path.find(w.trees)
	for i in range(1 if n else 0, x.path.size() if at <= 0 else at + 3):
		var p := _pos(x.path[i])
		out.append(Vector2(p.x, p.z))
	return out

func draw_lines(now := false) -> void:
	var seen := here and not v.b.over and (v.drawing or v.b.phase == "player")
	for n in lines.size():
		var id := -1
		for k: int in eyes: if eyes[k].army == n: id = k
		if id < 0 or not seen: lines[n].visible = false; continue
		lines[n].aim(road(eyes[id], id), eyes[id].way, now)

## what they would do if this way stood up, or lay down
func peek(w: int) -> Dictionary:
	var r := Ring.of(v.b)
	var was: int = r.shown[w]
	r.shown[w] = 1 - was
	var out := Ring.eyes(v.b)
	r.shown[w] = was
	return out

# ------------------------------------------------------------------ the pointer

func _process(d: float) -> void:
	if not here or v.preview or pins == null or v.rig == null: return
	pins.visible = not v.b.over and (v.drawing or v.b.turn_started)
	pins.keys = v.sel == null
	if v.busy and _over != "": unpoint()
	if pins.visible:
		var under := v._under_panels()
		if v.prompts and v.prompts.visible: under.append(v.prompts.get_global_rect())
		pins.place(v.rig.cam, under)
		v.kept = pins.rects()
	elif v.kept.size(): v.kept = []
	var on := (v.b.phase == "player" or v.drawing) and not _film
	_show_tops(on and not v.busy)
	for l in lines: l.fade(move_toward(l.strong, (0.35 if _swayed else 1.0) if on else 0.0, d * 6.0))
	# each of them looks where he is going
	for id: int in eyes:
		var n: UnitNode = v.nodes.get(id)
		if n == null or not lines[eyes[id].army].visible: continue
		var p := lines[eyes[id].army].points
		var want := 0.0
		if p.size() > 12 and not n.routed and n._step <= 0.5 and not n.fighting: want = wrapf(atan2(p[12].x - n.position.x, p[12].y - n.position.z) + PI - n.body.rotation.y, -PI, PI)
		n.gaze = want if absf(angle_difference(n.gaze, want)) < 0.004 else lerp_angle(n.gaze, want, 1.0 - exp(-d * 9.0))

## where men have to stand to shut a way: the top in gold and the rim beside it paler, round the way whose sign he points at, or
## round all of them while he has a company of his in hand
var _tops: Array[MeshInstance3D] = []
var _tops_of := []
func _show_tops(on: bool) -> void:
	var want := []
	if on:
		if _over != "": want = [int(_over.get_slice("/", 0))]
		elif v.sel and v.sel.side == "A" and v.aim_k == "" and v.sel.wing == "": want = range(Ring.ground(v.b).ways.size())
	if want == _tops_of: return
	_tops_of = want
	for m in _tops: m.queue_free()
	_tops.clear()
	if want.is_empty(): return
	var tops := []
	var by := []
	for w: int in want: tops.append(Ring.ground(v.b).ways[w].top); by.append_array(Ring.ground(v.b).beside[w])
	_tops = [v.general.signs.hexes(by, Color("#fff0c8"), 0.3), v.general.signs.hexes(tops, Color("#ffc93a"), 0.8)]

## the view he had when he ended his turn, for the next one to begin with. If neither consul is making for anywhere in it, it goes
## to the nearer place they are making for
var _view := []
func leave_view() -> void: _view = [v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw]
func turn_view() -> void:
	if _view.is_empty(): open_view(); return
	v._aim_rig(_view)
	var vs := v.get_viewport().get_visible_rect().size
	var room := Rect2(70, v.hud.under(), vs.x - 140, vs.y - v.hud.under() - 90)
	var near := Vector3.INF
	var now := Ring.eyes(v.b)
	for id: int in now:
		var at := _pos(Ring.ground(v.b).ways[now[id].way].top)
		if room.has_point(v.rig.seen_from_goal([at] as Array[Vector3])[0]): return
		if near == Vector3.INF or at.distance_to(_view[0]) < near.distance_to(_view[0]): near = at
	if near != Vector3.INF: v.rig.look_at_point(near)

## it is over, and there is something to settle about them: down beside the men who sat, with the sun going
func evening() -> void:
	if not here: return
	pins.visible = false
	v.kept = []
	unpoint()
	_show_tops(false)
	for l in lines + ghosts: l.visible = false
	var sat: Array[UnitNode] = []
	for u in v.b.units: if u.side == "B" and v.nodes.has(u.id): sat.append(v.nodes[u.id])
	if sat.is_empty(): return
	# (taken up again from a save they are on their feet)
	for n in sat: if n.pose != "sit": n.pose = "sit"; BreakShow.empty_hands(n); n._stand()
	# nobody has to be told apart any more
	for id: int in v.nodes:
		var n: UnitNode = v.nodes[id]
		if n.bar_bg: n.bar_bg.visible = false
		if n.ring: n.ring.visible = false
	var mid := Vector3.ZERO
	for n in sat: mid += n.position / sat.size()
	# their officers are who we talk to, and failing them whoever is nearest the middle
	sat.sort_custom(func(x: UnitNode, y: UnitNode) -> bool: return x.position.distance_to(mid) - (30.0 if v.b.unit_by_id(x.id).boss != "" else 0.0) < y.position.distance_to(mid) - (30.0 if v.b.unit_by_id(y.id).boss != "" else 0.0))
	var at := sat[0].position
	var yaw := 0.0
	var least := INF
	for i in 12:
		var a := i * TAU / 12.0
		var way := Vector3(sin(a), 0, cos(a))
		# the others behind him, and nothing in front
		var cost := v._hides(at, a) + (way.dot((at - mid).normalized()) * -2.5 if at.distance_to(mid) > 1.0 else 0.0)
		# from the floor of the valley, and not off the side of a hill that would fill half the picture
		for far: float in [6.0, 12.0, 18.0]: cost += maxf(0.0, v.field.height_at(at.x + way.x * far, at.z + way.z * far) - at.y - 0.6) * 0.5
		for n in sat.slice(1): if (n.position - at).normalized().dot(way) > 0.75 and n.position.distance_to(at) < 14.0: cost += 1.0
		if cost < least: least = cost; yaw = a
	# the talk lies along the foot of the screen, so they stand in the upper half of it
	v.rig.look_at_point(at + Vector3(sin(yaw), 0, cos(yaw)) * 3.0, 21.0)
	v.rig._goal_yaw = v.rig.yaw + angle_difference(v.rig.yaw, yaw)
	v.field.evening()
	Audio.ambience(0.5, 0.0)
	await v.wait(1.0)

var _would := {}                 ## what the ghosts show
var _swayed := false             ## and is it anything else than now

func unpoint() -> void:
	_over = ""
	_would = {}
	_swayed = false
	if pins: pins.point(-1, false)
	for g in ghosts: g.visible = false
	if _cursor: Input.set_default_cursor_shape(Input.CURSOR_ARROW); _cursor = false

## the pointer has moved. True when it is on one of the signs
func hover(sp: Vector2) -> bool:
	if not here or pins == null: return false
	var at: Array = pins.at(sp) if ready() and not v.touch else [-1, false]
	if at[0] < 0:
		if _over != "": unpoint(); v.hud.hover_tip("")
		return false
	var key := "%d/%s" % at
	if key == _over: return true
	unpoint()
	_over = key
	pins.point(at[0], at[1])
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND); _cursor = true
	v.hud.hover_tip(axe_words(at[0]) if at[1] else way_words(at[0]))
	if at[1] or _would.is_empty(): return true
	for id: int in _would:
		if eyes.has(id) and eyes[id].way == _would[id].way: continue
		_swayed = true
		ghosts[_would[id].army].aim(road(_would[id], id), _would[id].way, true)
	return true

func _name(x: Dictionary) -> String: return ForksTalk.NAMES[Ring.of(v.b).armies[x.army].k]

## two short lines about a way: what a click does, and what they'd do about it
func way_words(w: int) -> String:
	var x: Dictionary = Ring.ways(v.b)[w]
	var t := "[b]%s[/b]\n" % x.n
	_would = {}
	if x.open: return t + "[color=%s]They've cut through the trees. This way stays open[/color]" % BAD
	if x.spent: return t + ("[color=%s]%s shut in. If they're still on the path when their turn ends they lay down their shields[/color]" % [GOLD, Company._num(x.shut.size()).capitalize() + (" company" if x.shut.size() == 1 else " companies")] if x.shut.size() else "The trees are down, and the Romans have to cut through them to get up here")
	var why := Ring.show_why(v.b, w)
	if why != "": return t + "[color=%s]%s[/color]" % [BAD, why]
	_would = peek(w)
	var act := ("%s to lie flat. " if x.shown else "%s to show shields here. " if x.there == 0 else "%s to stand up and show your shields. ") % ("Tap" if v.touch else "Click")
	if x.there > 0 and not x.held: act = "[color=%s]One company beside the top can't stop anybody. It takes two, or one on the gold hex.[/color] " % BAD + act
	if x.there == 0: act = "[color=%s]None of our companies is up here.[/color] " % (BAD if not x.band else GOLD) + act
	return t + act + _change(w)

func _change(w: int) -> String:
	var said := []
	for id: int in _would:
		if not eyes.has(id) or eyes[id].way == _would[id].way: continue
		said.append("%s would %s" % [_name(_would[id]), "come here" if _would[id].way == w else "turn to %s" % _way(_would[id].way)])
	if said.is_empty(): return "\nNeither consul would change his mind"
	return "\n[color=%s]%s[/color]" % [GOLD, " and ".join(said)]

func axe_words(w: int) -> String:
	_would = {}
	var b := v.b
	var t := "[b]The pines on %s[/b]\n" % _way(w)
	var why := Ring.fell_why(b, w)
	if why != "": return t + "[color=%s]%s[/color]" % [BAD, why]
	var ids := Ring.would_shut(b, w)
	if ids.is_empty(): return t + "Nobody is past them yet. They only come down once"
	t += "%s to bring them down behind [color=%s]%s[/color]" % ["Tap" if v.touch else "Click", GOLD, low(ForksTalk.listed(ids.map(func(id: int) -> String: return b.unit_by_id(id).name)))]
	if not Ring.held(b, w): t += "\n[color=%s]There aren't enough of ours at the top, so they'd walk out over it[/color]" % BAD
	return t

## what a company has to say about all this
func over(o: Unit) -> String:
	if not here or o == null: return ""
	var b := v.b
	if o.side == "A": return "\n[color=%s]Lying flat. The Romans don't know they're there[/color]" % GOLD if Ring.lies(b, o) else ""
	if Ring.shut(b, o): return "\n[color=%s]Shut in. They lay down their shields if they're still on this path when their turn ends[/color]" % GOLD
	if eyes.has(o.id): return "\n[color=#%s]Making for %s[/color]" % [(DYE[Ring.of(b).armies[eyes[o.id].army].k] as Color).to_html(false), _way(eyes[o.id].way)]
	return ""

## on a consul's card: what he believes now
func card(u: Unit, box: VBoxContainer) -> void:
	for id: int in eyes:
		if id != u.id: continue
		var dye: Color = DYE[Ring.of(v.b).armies[eyes[id].army].k]
		box.add_child(MenScreen.text(str(eyes[id].why) + ".", 16, UIKit.CREAM))
		box.add_child(MenScreen.text("Now he's making for %s." % _way(eyes[id].way), 15, dye))

# ------------------------------------------------------------------ the clicks

## a click on the field. True when it was for one of the signs
func tap(sp: Vector2) -> bool:
	if not here or pins == null: return false
	var at := pins.at(sp)
	if at[0] < 0:
		_asked = -1
		if v.sel or not ready(): return false
		# the top itself, when nobody is standing on it
		var c := v._pick_cell(sp)
		if v._pick_unit(sp) != null or c == null or v.b.unit_at(c) != null: return false
		for w: Dictionary in Ring.ground(v.b).ways: if w.top == c.i: await press(w.k); return true
		return false
	if not ready(): return true
	if at[1]: await axe(at[0])
	else: await press(at[0])
	return true

## a number was pressed, 0 to 5, with shift for the axe
func key(w: int, shift: bool) -> bool:
	if not ready() or v.royal.throwing or w >= Ring.ground(v.b).ways.size(): return false
	if shift: axe(w)
	else: press(w)
	return true

func _put_down() -> void:
	if v.sel and v.moved: await v._deselect()

## up if they were down and down if they were up
func press(w: int) -> void:
	var b := v.b
	var x: Dictionary = Ring.ways(b)[w]
	var why := "The trees are down there" if x.spent else Ring.show_why(b, w)
	if why != "":
		Audio.sfx("click", Vector3.INF, -6.0)
		v.hud.banner(x.n, why)
		return
	unpoint()
	v.hud.hover_tip("")
	await _put_down()
	if v.busy: return
	v.busy = true
	# the lines go first, on this very frame. The rules take a moment longer over what follows from it
	eyes = peek(w)
	draw_lines()
	Audio.sfx("shield" if not x.shown else "order", _pos(x.top))
	await get_tree().process_frame
	if not is_inside_tree(): return
	Ring.show(b, w, not x.shown)
	stand(Ring.ways(b))
	give_pins(Ring.ways(b))
	await v.play(b.take_events())
	_after(["ways"])

func axe(w: int) -> void:
	var b := v.b
	var why := Ring.fell_why(b, w)
	if why != "":
		Audio.sfx("click", Vector3.INF, -6.0)
		v.hud.banner(Ring.ground(b).ways[w].n, why)
		return
	if Ring.would_shut(b, w).is_empty() and _asked != w:
		_asked = w
		Audio.sfx("click", Vector3.INF, -6.0)
		v.hud.banner("Nobody is under them", "%s the axe again to bring them down all the same" % ("Tap" if v.touch else "Click"))
		return
	_asked = -1
	unpoint()
	v.hud.hover_tip("")
	await _put_down()
	if v.busy: return
	v.busy = true
	if v.sel: v._clear_sel()
	Ring.fell(b, w)
	await v.play(b.take_events())
	_after(["axe"])

func _after(done: Array) -> void:
	if not is_inside_tree(): return
	v.busy = false
	v._did(done)
	if v.b.over: await v._after()
	else: v._refresh()

# ------------------------------------------------------------------ what happens

func play(e: Dictionary) -> void:
	if not here: return
	var b := v.b
	match str(e.what):
		"show":
			stand(Ring.ways(b))
			for id: int in e.ids: if v.nodes.has(id) and not e.on: v.nodes[id].strike("lie" if Ring.lies(b, b.unit_by_id(id)) else "")
		"look":
			if b.phase == "player" or v.drawing: eyes = Ring.eyes(b); draw_lines()
		"learns":
			var a: Dictionary = Ring.of(b).armies[int(e.army)]
			await v.wait(0.2)
			v.hud.banner("%s has learned something" % ForksTalk.NAMES[a.k], str(e.text))
			await v.wait(1.5)
		"scouts":
			var n: UnitNode = v.nodes.get(int(e.id))
			if n:
				await v._follow(n.position)
				v._pop(n.position + Vector3(0, 4.4, 0), "Nobody up there" if e.clear else "They've seen us", UIKit.GOLD if e.clear else UIKit.RED, 1.0)
				await v.wait(0.8)
		"found":
			await v._follow(_pos(props.ways[int(e.way)].top))
			props.band(int(e.way), false, "run")
			Audio.sfx("men_running", _pos(props.ways[int(e.way)].top))
			v._pop(_pos(props.ways[int(e.way)].top) + Vector3(0, 4.6, 0), "Shepherds!", UIKit.RED, 1.1)
			await v.wait(1.0)
		"hunger":
			v.hud.banner("Nothing to eat", "The Romans lose %d morale a turn now" % int(e.n))
			await v.wait(0.8)
		"cut":
			props.chop(int(e.way), 0)
			Audio.sfx("collapse", _pos(int(e.i)))
			v._pop(_pos(int(e.i)) + Vector3(0, 3.6, 0), "They're through", UIKit.RED, 1.1)
			await v.wait(0.7)
		"fell", "laid", "out", "sit":
			_film = true
			await PieceCFilms.play(self, e)
			_film = false
			# somebody may have something to say about it before he can play on, and the signs shouldn't be behind the times meanwhile
			if is_inside_tree() and not b.over: eyes = Ring.eyes(b); give_pins(Ring.ways(b)); draw_lines()

## a blow of an axe at the trees. The battle has a word of its own for gates, and this isn't one
func hacked(e: Dictionary) -> bool:
	if not here: return false
	var w: int = Ring.ground(v.b).step.get(int(e.i), [-1, 0])[0]
	if w < 0: return false
	var at := _pos(int(e.i))
	Audio.sfx("thud", at)
	var n: UnitNode = v.nodes.get(int(e.get("by", -1)))
	if n: n.anim_attack(false); v._settle_later(n, 1.0)
	if props.down[w] > 0.0: props.chop(w, 0 if e.broken else ceili(RingProps.EACH * float(e.hp) / Ring.TREES))
	if not e.broken: v._pop(at + Vector3(0, 3, 0), "%d%% cut" % roundi(100.0 - 100.0 * float(e.hp) / Ring.TREES), UIKit.CREAM, 0.9)
	await v.wait(0.45)
	return true

# ------------------------------------------------------------------ the first look, the first time, and before it

## all six ways, clear of every panel. From the north, where the king stands, so that our line is at the foot of the picture
func open_view(now := false) -> void:
	var pts: Array[Vector3] = []
	for w: Dictionary in Ring.ground(v.b).ways:
		var out := (_pos(w.rim) - _pos(w.top)) * Vector3(1, 0, 1)
		pts.append(_pos(w.rim) + out.normalized() * 2.7)
	var vs := v.get_viewport().get_visible_rect().size
	var top := v.hud.under() + 18.0
	# the names over the signs at the top, and the orders at the foot, need their room
	top += 24.0
	var room := Rect2(130.0, top, vs.x - 260.0, vs.y - top - 158.0)
	if v.hud.narrow: room = Rect2(60.0, top, vs.x - 120.0, vs.y - top - 220.0)
	v.rig._goal_yaw = PI if vs.x > vs.y else PI / 2
	v.rig.fit(pts, room, 40.0, 128.0 if vs.x > vs.y else 150.0)
	if now: v.rig.snap()

func teach() -> void:
	if not here or v.prompts == null: return
	v.prompts.ask("ways")
	if v.b.turn >= 2: v.prompts.ask("eyes")
	for w: Dictionary in Ring.ways(v.b): if not w.spent and Ring.would_shut(v.b, w.k).size(): v.prompts.ask("axe")

func place_of(k: String) -> Vector3:
	if k == "axe": for w: Dictionary in Ring.ways(v.b): if not w.spent and Ring.would_shut(v.b, w.k).size(): return _pos(w.trees)
	return Vector3.INF

## the first use of anything here isn't in the middle of a film
func warm(stage: Node3D, spot: Vector3) -> void:
	if not here: return
	for l: String in Crowd.LODS: Crowd.mesh("militia" + l)
	var kits := {"militia": true}
	for u in v.b.side_units("B"):
		var n: UnitNode = v.nodes.get(u.id)
		if n: for m: Dictionary in n.men: var k := Crowd.emptied(str(m.kit)); if k != "": kits[k] = true
	for k: String in kits:
		for l: String in Crowd.LODS: Crowd.mesh(k + l)
		var h := v.crowd.add(k, UnitNode.CLOTH.rom, 0.3, RingProps.GROUP + 20)
		v.crowd.place(h, Transform3D(Basis(), spot))
		_guests.append(h)
	var mi := MeshInstance3D.new()
	mi.mesh = RingProps.scutum()
	mi.material_override = Fx.shield_paint()
	stage.add_child(mi)
	mi.global_position = spot
	ghosts[0].aim(PackedVector2Array([Vector2(spot.x, spot.z), Vector2(spot.x + 6, spot.z)]), 0, true)
var _guests: Array[int] = []
func warmed() -> void:
	if not here: return
	ghosts[0].visible = false
	for h in _guests: v.crowd.remove(h)
	_guests.clear()
