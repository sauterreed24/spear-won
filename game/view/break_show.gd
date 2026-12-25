class_name BreakShow
extends Node
## An army breaking, shown. The music and the noise of the fight fall away to the wind, the camera draws up once and
## stays there, and the companies throw down their shields one ring after another, outward from where it went wrong.
## Their general turns round to look at them. Then they run, and what becomes of him is seen while they do.
## BreakShow.play() is all of it. A click or a key hurries it along. The shields stay where they fell.

const GAP := 0.4                  ## seconds from one ring to the next
const MOST := 6.0                 ## and the most all the rings may take
const LONG := 45.0                ## past this the battle view may give up on it, as it does on any step
const FOOT := 6.2                 ## metres a second, running
const HORSE := 9.5
const LITTER := 130               ## shields left lying by one broken army
const EACH := 14                  ## and by one company, or they pave the ground
const WITH := ["move", "face", "chron", "general"]      ## the events after "break" that are part of the scene

var view: BattleView
var side := "B"
var clock := 0.0
var _skip := false
var _was := {}
var _plates := {}                 ## company -> [ring, plate], how clear each was
var _words: Array = []
var _hud: Array = []
var _due: Array = []              ## [when, company, man]: still to throw his shield down
var _litter: Litter
var war := false
var _music := ""

static var whole := false         ## a test asks for the whole scene where there is no screen to show it on

static func quick(v: BattleView) -> bool:
	return v.preview or v.hud == null or not whole and (DisplayServer.get_name() == "headless" or v.hud.auto)

## how many of the events after "break" belong to it. In War everybody else's turn follows on, so only those who broke are
## in it, and those who had run from them and come back to look
static func reach(evs: Array, from: int) -> int:
	var k := from
	if from > 0 and evs[from - 1].has("field"):
		var who := {int(evs[from - 1].general): true}
		for ring: Array in evs[from - 1].rings: for id: Variant in ring: who[int(id)] = true
		while k < evs.size() and (evs[k].e in ["chron", "rally"] or evs[k].e in ["move", "face"] and who.has(int(evs[k].id))): k += 1
		return k
	while k < evs.size() and evs[k].e in WITH: k += 1
	return k

## whoever is told to run twice (the rules move him off the wagons) runs once, all the way
static func one_run(after: Array) -> Array:
	var out := []
	var had := {}
	for x: Dictionary in after:
		if x.e == "move" and had.has(int(x.id)):
			var m: Dictionary = had[int(x.id)]
			m.path = m.path + x.path.slice(1)
			m.facing = x.facing
			continue
		if x.e == "move": x = x.duplicate(); had[int(x.id)] = x
		out.append(x)
	return out

## seconds between one ring and the next, so that a big army doesn't take longer than a small one
static func gap(rings: int) -> float: return minf(GAP, MOST / maxi(1, rings))

## in War it happens more than once and there's a war waiting: the same scene, quicker
const WAR_GAP := 0.22
const WAR_MOST := 1.6

static func title(side_: String) -> String: return "Their army breaks" if side_ == "B" else "Our army breaks"

static func fate(e: Dictionary) -> Array:
	return {"taken": ["%s is taken" % e.name, "Your men bring him in"], "away": ["%s gets away" % e.name, "He was off the field before anyone could reach him"],
		"fell": ["%s is dead" % e.name, "He stood his ground when the others ran"]}[e.fate]

static func play(v: BattleView, e: Dictionary, after: Array) -> void:
	after = one_run(after)
	if v.fields: v.fields.broke(int(e.field))
	if quick(v):
		for ring: Array in e.rings:
			for id: Variant in ring: if v.nodes.has(int(id)): v.nodes[int(id)].set_routed(true); empty_hands(v.nodes[int(id)])
		var moves := after.filter(func(x: Dictionary) -> bool: return x.e == "move")
		if moves.size(): await v._play_together(moves)
		for x: Dictionary in after: if x.e != "move": await v._play_one(x)
		if v.fields and int(e.at) >= 0: v.fields.leave(int(e.field), str(e.side), int(e.at), false)
		return
	# after ours has run the view goes back to where it was. After theirs it stays, since what to do about it comes next
	var from := {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
	var show := BreakShow.new()
	show.war = v.b.mode == "war"
	v.add_child(show)
	await show._run(v, e, after)
	if is_instance_valid(show):
		show._put_back()          # now, and not at the end of the frame: the cards are about to clear the panels away
		show.queue_free()
	if v.fields and e.side == "A" and v.is_inside_tree(): v._saved_view = from

# ------------------------------------------------------------------ shields

## a company with nothing left in its hands. For one that broke before the battle was saved, and for a show passed over
static func empty_hands(n: UnitNode) -> void:
	for m: Dictionary in n.men: strip(n, m)

## he puts on the same kit without its shield and spear. Says whether there was anything to throw away
static func strip(n: UnitNode, m: Dictionary) -> bool:
	if not m.alive or m.has("gone") or n.beasts or n.crowd == null: return false
	if n.info.cls == "hero" and int(m.rank) == 0 and int(m.role) < 0 or m.kit == "cav_king": return false     # the general keeps his arms
	var k := Crowd.emptied(str(m.kit))
	if k == "": return false
	var c := n.crowd
	var h := int(m.h)
	var at := c.transform_of(h)
	var dye: Color = (c.blist[h >> 16] as Crowd.Batch).color[h & 0xffff]
	c.remove(h)
	m.h = c.add(k, dye, dye.a, int(n.info.id))
	m.had = [m.kit, m.role]
	m.kit = k
	m.role = -1
	c.place(m.h, at)
	c.play(m.h, "ride" if n.riders else "idle_free", 0.0, randf())
	return true

## In order again: whoever threw his shield and spear away has been given others
static func arm(n: UnitNode) -> void:
	if n.crowd == null or n.beasts: return
	for m: Dictionary in n.men:
		if not m.has("had") or not m.alive or m.has("gone"): continue
		var c := n.crowd
		var h := int(m.h)
		var at := c.transform_of(h)
		var dye: Color = (c.blist[h >> 16] as Crowd.Batch).color[h & 0xffff]
		c.remove(h)
		m.kit = m.had[0]
		m.role = m.had[1]
		m.erase("had")
		m.h = c.add(m.kit, dye, dye.a, int(n.info.id))
		c.place(m.h, at)
		n._do(m, n._rest(m), randf() * 0.3)

## The shields a broken army leaves on the ground: they fly from the arm, turn over once and lie where they fall
class Litter:
	extends MultiMeshInstance3D
	var n := 0
	var up: Array = []            ## [which, from, to, spin, seconds so far]
	func _init(most: int) -> void:
		name = "Shields"
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = Fx._shield_mesh()
		multimesh.instance_count = most
		multimesh.visible_instance_count = 0
		multimesh.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))
		var lit := StandardMaterial3D.new()
		lit.vertex_color_use_as_albedo = true
		lit.roughness = 0.7
		lit.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = lit
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func toss(from: Vector3, way: Vector3, dye: Color) -> void:
		if n >= multimesh.instance_count: return
		var a := randf() * TAU
		var to := Fx.ground(from + way * randf_range(0.5, 1.9) + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 1.5))
		to.y = maxf(to.y, Field.WATER_Y) + randf_range(0.04, 0.12)
		var c := Color.from_hsv(dye.h, dye.s, dye.v * randf_range(0.8, 1.15))
		if randf() < 0.25: c = Color(0.4, 0.3, 0.18)
		multimesh.set_instance_color(n, c)
		up.append([n, from + Vector3(0, 1.15, 0), to, Vector3(randf_range(-0.34, 0.34), randf() * TAU, randf_range(-0.34, 0.34)), 0.0])
		n += 1
		multimesh.visible_instance_count = n
		_lay(up[-1])
	func _lay(x: Array) -> void:
		var k := clampf(float(x[4]) / 0.5, 0.0, 1.0)
		var p: Vector3 = (x[1] as Vector3).lerp(x[2], k)
		p.y = lerpf(x[1].y, x[2].y, k * k) + sin(k * PI) * 0.3
		var bas := Basis.from_euler(x[3]) * Basis(Vector3.RIGHT, (1.0 - k) * 2.6) if k < 1.0 else Basis.from_euler(x[3])
		multimesh.set_instance_transform(x[0], Transform3D(bas.scaled(Vector3.ONE * UnitNode.grow), p))
	func _process(d: float) -> void:
		for x: Array in up.duplicate():
			x[4] = float(x[4]) + d
			_lay(x)
			if x[4] > 0.5:
				up.erase(x)
				if randf() < 0.3 and is_inside_tree(): Fx.of(self).dust(x[2], 1.0, 0.2, 0.6, 1.0, 0.0, Vector3.ZERO, 0.35)

## the men of one company throw everything down, each in his own time
func _throw_down(n: UnitNode) -> void:
	n.set_routed(true)
	Audio.sfx("shields_down", n.global_position, -2.0)
	var live: Array = n.men.filter(func(m: Dictionary) -> bool: return m.alive)
	var keep := minf(_share, float(EACH) / maxi(1, live.size()))
	for m: Dictionary in live: _due.append([clock + randf() * 0.55, n, m, randf() < keep])

func _drop_due() -> void:
	for x: Array in _due.duplicate():
		if x[0] > clock and not _skip: continue
		_due.erase(x)
		var n: UnitNode = x[1] if is_instance_valid(x[1]) else null
		if n == null: continue
		var m: Dictionary = x[2]
		var at := n.man_pos(m)
		var dye: Color = (n.crowd.blist[int(m.h) >> 16] as Crowd.Batch).color[int(m.h) & 0xffff]
		var had: bool = Crowd.meta.get("shields", {}).has(m.kit)
		if not strip(n, m): continue
		if not n.riders: n.crowd.play(m.h, "throw_free", 0.0, 0.25, 1.3)
		# the rest of the company's are under other men's feet
		if had and x[3]: _litter.toss(at, Vector3(sin(n.body.rotation.y), 0, cos(n.body.rotation.y)) * -1.0, dye)
var _share := 1.0

# ------------------------------------------------------------------ setting up and putting back

func _begin(v: BattleView, e: Dictionary) -> void:
	name = "BreakShow"
	view = v
	side = str(e.side)
	_was = {"on": v.rig.enabled}
	v.rig.enabled = false
	v.rig._drag = false
	v._saved_view = {}            # wherever the last blow was watched from, the view doesn't go back to it
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if is_instance_valid(u): _plates[u] = [u.ring.transparency, u.bar_bg.transparency]
	for l: Label3D in v.find_children("*", "Label3D", true, false): if l.visible: _words.append(l); l.visible = false
	for c in v.hud.get_children():
		if c is CanvasItem and not c in [v.hud.ban, v.hud.dlg, v.hud.dlg_catch]: _hud.append([c, (c as CanvasItem).modulate.a])
	var tw := create_tween().set_parallel()
	tw.tween_method(_fade_plates, 0.0, 1.0, 0.5)
	for x: Array in _hud: tw.tween_property(x[0], "modulate:a", 0.0, 0.4)
	if war and v.war_ui:
		_hud.append([v.war_ui, v.war_ui.modulate.a])
		tw.tween_property(v.war_ui, "modulate:a", 0.0, 0.4)
	_music = str(Audio.get("_want"))
	hush()
	var men := 0
	for ring: Array in e.rings:
		for id: Variant in ring:
			var n: UnitNode = v.nodes.get(int(id))
			if n: men += n.men.filter(func(m: Dictionary) -> bool: return m.alive and Crowd.meta.get("shields", {}).has(m.kit)).size()
	_share = clampf(float(LITTER) / maxi(1, men), 0.0, 1.0)
	_litter = Litter.new(mini(LITTER, men + 1))
	v.crowd.add_child(_litter)

## nothing to be heard but the wind
static func hush() -> void:
	Audio.music("")
	Audio.hush(0.9)
	Audio.ambience(1.0, 0.0)

func _fade_plates(k: float) -> void:
	for u: Variant in _plates:
		if not is_instance_valid(u): continue
		(u as UnitNode).ring.transparency = lerpf(_plates[u][0], 1.0, k)
		(u as UnitNode).bar_bg.transparency = lerpf(_plates[u][1], 1.0, k)

func _put_back() -> void:
	if view == null: return
	var v := view
	view = null
	for x: Array in _hud: if is_instance_valid(x[0]): (x[0] as CanvasItem).modulate.a = x[1]
	for l: Variant in _words: if is_instance_valid(l): l.visible = true
	for u: Variant in _plates:
		if is_instance_valid(u): (u as UnitNode).ring.transparency = _plates[u][0]; (u as UnitNode).bar_bg.transparency = _plates[u][1]
	if is_instance_valid(v) and v.is_inside_tree():
		v.rig.enabled = _was.on
		v.rig.ease_k = 5.0
		if war:
			Audio.music(_music)
			Audio.ambience(0.55, 0.45)

func _exit_tree() -> void: _put_back()

func _input(ev: InputEvent) -> void:
	if clock < 0.4 or view == null or view.hud.dialogue_open(): return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] or ev is InputEventKey and ev.pressed and not ev.echo \
			or ev is InputEventScreenTouch and ev.pressed:
		_skip = true
		get_viewport().set_input_as_handled()

func _process(d: float) -> void:
	if view == null: return
	clock += d
	if clock < LONG: view._step_t = 0.0
	_drop_due()

func _pause(t: float) -> void:
	var to := clock + t
	while clock < to and not _skip and is_inside_tree(): await get_tree().process_frame

# ------------------------------------------------------------------ the scene

func _run(v: BattleView, e: Dictionary, after: Array) -> void:
	_begin(v, e)
	var all: Array[UnitNode] = []
	for ring: Array in e.rings:
		for id: Variant in ring: if v.nodes.has(int(id)): all.append(v.nodes[int(id)])
	var chief: UnitNode = v.nodes.get(int(e.general))
	v.hud.banner(title(side), "They're throwing down their shields", "gold" if side == "B" else "red")
	Audio.sfx("wind_gust", Vector3.INF, -2.0)
	_draw_up(all, chief)
	await _pause(0.6 if war else 0.9)
	var each := minf(WAR_GAP, WAR_MOST / maxi(1, e.rings.size())) if war else gap(e.rings.size())
	for ring: Array in e.rings:
		for id: Variant in ring: if v.nodes.has(int(id)): _throw_down(v.nodes[int(id)])
		await _pause(each)
	await _pause(0.3 if war else 0.5)
	if chief: _turn_to(chief, all)
	await _pause((0.6 if war else 1.1) if chief else 0.3)
	var left := [0]
	if after.any(func(x: Dictionary) -> bool: return x.e == "move"): Audio.sfx("men_running", _middle(all), 2.0)
	for x: Dictionary in after:
		if x.e == "move": _flee(x, left)
		elif x.e == "chron": v.hud.chron_add(v.b.turn, x.txt, x.cls)
		elif x.e == "rally": v._play_one(x)
	await _pause(0.5 if war else 1.0)
	if war and int(e.at) >= 0: v.fields.leave(int(e.field), side, int(e.at))
	for x: Dictionary in after:
		if x.e != "general": continue
		await general(v, x)
		await _pause(1.4)
	while left[0] > 0 and is_inside_tree(): await get_tree().process_frame
	await _pause(0.3 if war else 0.6)
	_skip = true
	_drop_due()

static func _middle(all: Array[UnitNode]) -> Vector3:
	var p := Vector3.ZERO
	for n in all: p += n.position
	return p / maxi(1, all.size())

## up, once: far enough for the whole of the broken army and the ground it will run over
func _draw_up(all: Array[UnitNode], chief: UnitNode) -> void:
	var list := all.duplicate()
	if chief: list.append(chief)
	if list.is_empty(): return
	var mid := _middle(list)
	var wide := 0.0
	for n: UnitNode in list: wide = maxf(wide, Vector2(n.position.x - mid.x, n.position.z - mid.z).length())
	view.rig.ease_k = 1.5
	# an army drawn up across the whole field (Tunis) needs more than one that has closed in: go up until they're all in it
	var pts: Array[Vector3] = []
	for n: UnitNode in list: pts.append(n.position)
	var vs := view.get_viewport().get_visible_rect().size
	view.rig.fit(pts, Rect2(vs * 0.07, vs * Vector2(0.86, 0.8)), clampf(wide * 1.5 + 14.0, 34.0, 50.0), 92.0)

func _turn_to(n: UnitNode, all: Array[UnitNode]) -> void:
	var others: Array[UnitNode] = []
	for u in all: if u != n: others.append(u)
	if others.is_empty(): return
	var way := _middle(others) - n.position
	if Vector2(way.x, way.z).length() < 0.5: return
	var to := n.body.rotation.y + wrapf(atan2(way.x, way.z) + PI - n.body.rotation.y, -PI, PI)
	create_tween().tween_property(n.body, "rotation:y", to, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## a company runs, not in its ranks but as so many men, and closes up into something like a crowd where it stops
func _flee(e: Dictionary, left: Array) -> void:
	var n: UnitNode = view.nodes.get(int(e.id))
	var path: Array = e.path
	if n == null or path.size() < 2:
		if n: n.set_facing(int(e.facing))
		return
	left[0] += 1
	var road := Curve3D.new()
	road.bake_interval = 0.4
	road.up_vector_enabled = false
	var at: Array[Vector3] = [n.position]
	for i in range(1, path.size()):
		var next := view.field.cell_pos(view.b.map.hex_at(int(path[i][0]), int(path[i][1])))
		if next.distance_to(at[-1]) > 0.05: at.append(next)
	for i in at.size():
		var h := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]) / 6.0
		road.add_point(at[i], -h, h)
	var whole := road.get_baked_length()
	await _pause(randf() * 0.45)
	if is_instance_valid(n) and whole > 0.1:
		var mps := maxf(HORSE if n.riders else FOOT, whole / 5.0) * randf_range(0.92, 1.08)
		n.pace = 1.0
		n.march(mps)
		for m: Dictionary in n.men:
			if not n.beasts: m.off = (m.off as Vector3) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-1.1, 1.4))
			m.yaw = randf_range(-0.3, 0.3)
			m.lag = randf_range(1.8, 5.0)
		var gone := 0.0
		var t := 0.0
		while gone < whole - 0.02 and is_instance_valid(n) and is_inside_tree() and not _skip:
			await get_tree().process_frame
			if not is_instance_valid(n): break
			var d := get_process_delta_time()
			t += d
			gone = minf(whole, gone + mps * d * clampf(minf(0.3 + t * 2.0, 0.35 + (whole - gone) * 0.4), 0.0, 1.0))
			n.position = road.sample_baked(gone, true)
			var ahead := road.sample_baked(minf(whole, gone + 0.7), true) - road.sample_baked(maxf(0.0, gone - 0.3), true)
			if Vector2(ahead.x, ahead.z).length() > 0.05: n.body.rotation.y = lerp_angle(n.body.rotation.y, atan2(ahead.x, ahead.z) + PI, 1.0 - exp(-8.0 * d))
	if is_instance_valid(n):
		n.position = at[-1]
		n.march(0.0)
		n.set_facing(int(e.facing))
	left[0] -= 1

# ------------------------------------------------------------------ the general's end

## what becomes of him: brought in and left standing under guard by our line, gone over the edge of the field, or cut
## down where he stood. His company is no longer one the battle knows, so nothing that follows can move it
static func general(v: BattleView, e: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	var say := fate(e)
	var taker := "A"
	var lost := v.b.mode == "war" and v.b.unit_by_id(int(e.id)) != null and v.b.unit_by_id(int(e.id)).side == "A"
	if lost: say = ["%s is taken" % e.name, "They have him, and the war goes on without him"]; taker = "B"
	var tone := "red" if lost else "gold"
	if n == null or quick(v):
		if n and e.fate == "fell": n.fall_all()
		if n and e.fate != "fell": v._lift(int(e.id))
		elif n: v.nodes.erase(int(e.id)); n.queue_free()
		if v.hud: v.hud.banner(say[0], say[1], tone)
		return
	v.nodes.erase(int(e.id))
	n.hp = 0.0                 # nobody brings his spear down at the sight of him now
	n.ring.visible = false; n.bar_bg.visible = false; n.bar_fill.visible = false
	v.hud.banner(say[0], say[1], tone)
	match str(e.fate):
		"fell":
			Audio.sfx("body", n.position)
			n.fall_all()
		"away": _ride_off(v, n)
		"taken":
			empty_hands(n)
			Audio.sfx("shields_down", n.position, -4.0)
			if v.b.mode == "war": _lead_off(v, n, taker)
			else: _bring_in(v, n)

static func _go(v: BattleView, n: UnitNode, to: Vector3, mps: float) -> void:
	var from := n.position
	var far := Vector2(to.x - from.x, to.z - from.z).length()
	n.pace = 1.0
	n.march(mps)
	var gone := 0.0
	while gone < far and is_instance_valid(n) and v.is_inside_tree():
		await v.get_tree().process_frame
		if not is_instance_valid(n): return
		var d := v.get_process_delta_time()
		gone = minf(far, gone + mps * d)
		var p := from.lerp(to, gone / maxf(far, 0.01))
		p.y = maxf(v.field.height_at(p.x, p.z), Field.WATER_Y)
		n.position = p
		n.body.rotation.y = lerp_angle(n.body.rotation.y, atan2(to.x - from.x, to.z - from.z) + PI, 1.0 - exp(-7.0 * d))
	if is_instance_valid(n): n.march(0.0)

static func _ride_off(v: BattleView, n: UnitNode) -> void:
	# away from us, to the nearest edge that lies that way
	var r := v.rig.bounds
	var ours := v._centre("A")
	var best := n.position
	var bd := INF
	for q: Vector3 in [Vector3(r.position.x - 14.0, 0, n.position.z), Vector3(r.end.x + 14.0, 0, n.position.z), Vector3(n.position.x, 0, r.position.y - 14.0), Vector3(n.position.x, 0, r.end.y + 14.0)]:
		var far := Vector2(q.x - n.position.x, q.z - n.position.z).length()
		var away := (Vector2(q.x - ours.x, q.z - ours.z).length() - Vector2(n.position.x - ours.x, n.position.z - ours.z).length()) / maxf(far, 0.1)
		var s := far - away * 30.0
		if s < bd: bd = s; best = q
	if n.riders: Audio.sfx("gallop", n.position)
	await _go(v, n, best, 10.0 if n.riders else 7.0)
	if is_instance_valid(n): _strike_off(v, n)

static func _strike_off(v: BattleView, n: UnitNode) -> void:
	var id := int(n.info.id)
	v.nodes[id] = n
	v._lift(id)

## a war goes on over the same ground for thirty turns, so he is brought in and then he's gone
static func _lead_off(v: BattleView, n: UnitNode, by: String) -> void:
	await _bring_in(v, n, by)
	if not v.is_inside_tree(): return
	await v.wait(1.6)
	if is_instance_valid(n): _strike_off(v, n)

static func _bring_in(v: BattleView, n: UnitNode, whose := "A") -> void:
	var by: UnitNode = null
	for u in v.b.side_units(whose):
		var o: UnitNode = v.nodes.get(u.id)
		if o and (by == null or o.position.distance_to(n.position) < by.position.distance_to(n.position)): by = o
	if by == null: return
	var way := by.position - n.position
	way.y = 0
	var far := way.length()
	if far < HexMap.HW: return
	# short of them, between two hexes, where no company will come to stand
	await _go(v, n, n.position + way.normalized() * (far - HexMap.HW * 0.62), clampf(far / 7.0, 2.0, 5.0))

# ------------------------------------------------------------------ made ready before it's wanted

## the meshes of men without their shields, made while the curtain is down
static func warm(v: BattleView) -> void:
	var done := {}
	for u in v.b.units:
		var n: UnitNode = v.nodes.get(u.id)
		if n == null: continue
		for m: Dictionary in n.men:
			var k := Crowd.emptied(str(m.kit))
			if k == "" or done.has(k): continue
			done[k] = true
			for l: String in Crowd.LODS + ["@dot"]:
				Crowd.mesh(k + l)
				await v._breathe()
