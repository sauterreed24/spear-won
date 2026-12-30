class_name KingCharge
extends Node
## Alexander's charge, shown. The world holds its breath, the camera comes down to his shoulder, the lances drop, and
## he goes through everyone in the line; then the view goes back to where the player was looking. The eighth one ends in
## his own eyes. KingCharge.play() is the whole of it, fallen() is what is seen when he is cut down instead. A click or a
## key hurries either along. Everything it changes (time, camera, plates, sound) is put back however it ends.

const HOLD := 1.75                ## seconds from the call to the first stride
const SLOW := 0.26                ## how slowly the world goes as he strikes
const BLACK := 5.0
const SOON := ["die", "rout", "hurt", "text"]

## The camera's stops, in the king's own frame: where it stands and what it looks at, each (to the side, up, ahead)
const STOPS := [
	[Vector3(1.1, 2.72, -1.85), Vector3(-0.45, 1.95, 9.0)],
	[Vector3(2.4, 2.9, -1.2), Vector3(-0.3, 1.75, 3.2)],
	[Vector3(2.9, 2.95, 3.3), Vector3(-0.3, 1.45, 0.3)],
	[Vector3(2.0, 0.95, 6.6), Vector3(0.0, 1.85, -1.0)],
	[Vector3(3.1, 1.15, 5.6), Vector3(0.0, 2.0, -0.2)]]

## and where it stands when he's coming at us: out in front of him, giving ground
const STOPS_AT := [
	[Vector3(-1.5, 1.25, 10.5), Vector3(0.1, 2.0, 0.0)],
	[Vector3(1.2, 1.0, 8.2), Vector3(0.0, 2.05, 0.0)],
	[Vector3(2.6, 1.3, 6.4), Vector3(0.0, 1.95, -0.2)],
	[Vector3(2.0, 0.95, 6.6), Vector3(0.0, 1.85, -1.0)],
	[Vector3(3.1, 1.15, 5.6), Vector3(0.0, 2.0, -0.2)]]

var view: BattleView
var _stops := STOPS
var _big := 1.0                  ## an elephant wants more room in the picture than a horse
var _rise := -1.0                ## how far it has gone up to see him over a hillside
var _dies := false                ## he won't be riding home from this one
var king: UnitNode
var cam: Camera3D
var _was := {}                    ## the rig as it was
var _home := Transform3D()        ## where the camera was
var _w := 0.0                     ## how far the camera has left the player's view for ours, 0 to 1
var _stop := 0.0                  ## which stop it is at
var _at := Transform3D()          ## the king's frame, a little behind the king
var _side := 1.0
var _own := false                 ## the pose is set by hand: _pose
var _pose := Transform3D()
var _blows := 0
var _slow := 1.0                  ## what the world's clock is wanted to be
var _skip := false
var _plates := {}                 ## node -> [ring, plate]: how clear each was
var _hud := []
var _words: Array = []            ## words standing in the field, put out while he rides
var _bars: CanvasLayer
var _band: Array[ColorRect] = []
var _tight := 1.0                 ## how near the line the camera keeps, and how much higher it goes, where there's no room
var _over := 0.0
var _stone: Array = []            ## the walls, stakes and tents round him, while a place is picked for a shot that stands still
var _veer := 0.0                  ## at the end of it: how far round him it swings, and how near, when what's ahead of him is a wall
var _draw := 1.0
var _lift := 0.0
var _short := 0.0                 ## how far short of the middle of his hex he pulls up, for the same reason
var _each := Callable()           ## done every frame after the men have moved
var _unseen: Array = []           ## [company, man]: hidden while someone else stands in for him
var _trees: Array[Vector3] = []   ## those near him
var _late: Array = []             ## events that wait until the camera is home
var _music := ""
var _t := 0.0

static var _held: KingCharge       ## the talk before the eighth, still on the screen until the charge takes over from it

static var in_full := false        ## a test wants the film itself, with nobody watching
static func quick(v: BattleView) -> bool:
	if in_full: return false
	return DisplayServer.get_name() == "headless" or v.preview or v._hurried or v.hud == null or v.hud.auto

## everything here that a battle doesn't draw from its first minute, drawn once behind the curtain: call it from the
## battle view's warm_up with its stage
static func warm(stage: Node3D, at: Vector3) -> void:
	var s := SpearNode.make()
	stage.add_child(s)
	s.global_position = at - Vector3(0, 3, 0)
	var l := Lids.new()
	stage.add_child(l)
	for w: String in Crowd.LODS: Crowd.mesh("king_carried" + w)
	Crowd.mesh("king|carried|w_lance")
	stage.add_child(reins(at, Vector3.FORWARD))
	l.openness = 1.0

## `charge` is the king_charge event and `after` everything from there to king_done
static func play(v: BattleView, charge: Dictionary, after: Array) -> void:
	var n: UnitNode = v.nodes.get(int(charge.id))
	var way := _road(v, charge)
	var ends: Vector3 = way[-1] if way.size() else Vector3.ZERO
	# in War there may be nobody's ground to come out on. He goes through them all the same and wheels round to where he pulls up
	var last_: UnitNode = v.nodes.get(int(charge.hits[-1])) if charge.has("kind") and charge.hits.size() and way.size() else null
	if last_:
		if int(charge.held): way.append(ends.lerp(last_.position, 0.3))
		elif way[0].distance_to(last_.position) > way[0].distance_to(ends): way.append(last_.position + (last_.position - way[0]).normalized() * 1.5)
	var over := way.size() > 0 and way[-1] != ends
	if n == null or way.size() < 2 or quick(v):
		if n: n.position = ends; n.set_facing(int(charge.facing), true)
		for e: Dictionary in after:
			if e.e == "king_hit": _struck(v, e, false)
			elif e.e != "king_done": await v._play_one(e)
		return
	var show: KingCharge = _held if is_instance_valid(_held) and _held.view == v else null
	_held = null
	if show == null:
		show = KingCharge.new()
		v.add_child(show)
	await show._run(v, n, charge, after, way)
	if is_instance_valid(show): show.queue_free()
	if over and is_instance_valid(n) and v.is_inside_tree():
		await BreakShow._go(v, n, ends, 6.5 * v.spd)
		if is_instance_valid(n): n.position = ends; n.set_facing(int(charge.facing))

static func _road(v: BattleView, charge: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Array in charge.path:
		var c := v.b.map.hex_at(int(p[0]), int(p[1]))
		if c: out.append(v.field.cell_pos(c))
	return out

## one company takes the blow: the number over it, and its strength
static func _struck(v: BattleView, e: Dictionary, shown := true, had := 9999) -> void:
	var d: UnitNode = v.nodes.get(int(e.id))
	if not d: return
	v._pop(d.position + Vector3(0, 2.3 if shown else 3.4, 0), "-%d" % mini(int(e.dmg), had if shown else maxi(1, roundi(d.hp))), UIKit.GOLD if d.info.side == "B" else Color("#ff9060"), 1.9 if shown else 1.3)
	if not shown: d.set_hp(float(e.hp))

# ------------------------------------------------------------------ setting up and putting back

func _begin(v: BattleView, n: UnitNode) -> void:
	name = "KingCharge"
	process_priority = 50          # after the men and the rig have moved
	view = v; king = n
	var rig := v.rig
	cam = rig.cam
	_was = {"on": rig.enabled, "dist": rig._goal_dist, "fov": cam.fov, "near": cam.near, "v": cam.v_offset, "h": cam.h_offset}
	_home = cam.global_transform
	rig.enabled = false
	rig.set_process(false)
	rig._drag = false
	for t in v.field.get_children():
		var nm := str(t.name).to_lower()
		if not t is MultiMeshInstance3D or not nm.begins_with("veg_") or nm.ends_with("_far") or "bush" in nm or "grass" in nm: continue
		var mm: MultiMesh = (t as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var at := mm.get_instance_transform(i).origin
			if n == null or at.distance_to(n.position) < 55.0: _trees.append(at)
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if is_instance_valid(u): _plates[u] = [u.ring.transparency, u.bar_bg.transparency]
	# the words that stand in the field: names of places, what a company means to do, ships due
	for l: Label3D in v.find_children("*", "Label3D", true, false): if l.visible: _words.append(l); l.visible = false
	_bars = CanvasLayer.new()
	_bars.layer = 0
	add_child(_bars)
	for k in 2:
		var r := ColorRect.new()
		r.color = Color(0.02, 0.015, 0.012)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bars.add_child(r)
		_band.append(r)
	_letterbox(0.0)
	var tw := create_tween().set_parallel()
	tw.tween_method(_letterbox, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_clear_plates, 0.0, 1.0, 0.35)
	tw.tween_property(v.hud, "modulate:a", 0.0, 0.3)
	if v.war_ui: tw.tween_property(v.war_ui, "modulate:a", 0.0, 0.3)
	v.field.clear_marks()
	_hush(true)

func _letterbox(k: float) -> void:
	var s := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1600, 900)
	var h := s.y * 0.095 * k
	_band[0].position = Vector2(-2, -2); _band[0].size = Vector2(s.x + 4, h + 2)
	_band[1].position = Vector2(-2, s.y - h); _band[1].size = Vector2(s.x + 4, h + 4)

func _clear_plates(k: float) -> void:
	for u in _plates:
		if not is_instance_valid(u) or view.nodes.get((u as UnitNode).id) != u: continue
		(u as UnitNode).ring.transparency = lerpf(_plates[u][0], 1.0, k)
		(u as UnitNode).bar_bg.transparency = lerpf(_plates[u][1], 1.0, k)

func _hush(on: bool) -> void:
	if on: _music = str(Audio.get("_want")); Audio.music("")
	elif _music != "": Audio.music(_music); _music = ""
	Audio.duck(on)          # and the wind with it, wherever it is played from

func _put_back() -> void:
	if view == null: return
	var v := view
	view = null
	_each = Callable()
	Engine.time_scale = 1.0
	_hush(false)
	if not is_instance_valid(v) or not v.is_inside_tree(): return
	v.rig.dist = _was.dist
	v.rig.enabled = _was.on
	v.rig.set_process(true)
	cam.fov = _was.fov; cam.near = _was.near; cam.v_offset = _was.v; cam.h_offset = _was.h
	v.hud.modulate.a = 1.0
	if v.war_ui: v.war_ui.modulate.a = 1.0
	_bare_hud(v, false)
	for x: Array in _unseen: if is_instance_valid(x[0]): (x[0] as UnitNode)._last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	_unseen.clear()
	for l in _words: if is_instance_valid(l): l.visible = true
	_words.clear()
	for u in _plates:
		if is_instance_valid(u) and v.nodes.get((u as UnitNode).id) == u:
			(u as UnitNode).ring.transparency = _plates[u][0]; (u as UnitNode).bar_bg.transparency = _plates[u][1]

func _exit_tree() -> void: _put_back()

## only the talk is left on the screen
func _bare_hud(v: BattleView, on: bool) -> void:
	if on:
		for c in v.hud.get_children():
			if c is CanvasItem and c != v.hud.dlg and c != v.hud.dlg_catch: _hud.append([c, (c as CanvasItem).modulate.a]); (c as CanvasItem).modulate.a = 0.0
		return
	for x: Array in _hud: if is_instance_valid(x[0]): (x[0] as CanvasItem).modulate.a = x[1]
	_hud.clear()

func _input(ev: InputEvent) -> void:
	if _t < 0.4 or view == null or view.hud.dialogue_open(): return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] or ev is InputEventKey and ev.pressed and not ev.echo \
			or ev is InputEventScreenTouch and ev.pressed:
		_skip = true
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ the camera

func _process(_d: float) -> void:
	if view == null: return
	var real := minf(_d / maxf(Engine.time_scale, 0.01), 0.1)
	_t += real
	# the battle view passes over any step that runs long; this one is meant to
	view._step_t = 0.0
	var fast := 7.0 if _skip else 1.0
	Engine.time_scale = lerpf(Engine.time_scale, _slow * fast, 1.0 - exp(-real * 16.0)) if _slow * fast > Engine.time_scale and not _skip else _slow * fast
	if not is_instance_valid(king) and not _own: return
	if _each.is_valid(): _each.call()
	for h: Array in _unseen: if is_instance_valid(h[0]): view.crowd.place(int(h[1].h), Transform3D(Basis.from_scale(Vector3.ZERO), (h[0] as UnitNode).position))
	if not _own:
		_pose = _stand(_stop)
	var x := _between(_home, _pose, _w)
	# over the ground, always, and it's where the lens really is that counts: v_offset slides it down from the origin
	var lens := x.origin + x.basis.y * cam.v_offset
	var under := float(view._height.call(lens.x, lens.z)) + 0.85 - lens.y
	if under > 1.0:
		# not a rise but a cliff: nearer to him instead of up on top of it
		var him := _at.origin + Vector3(0, 2.3, 0)
		for k in range(1, 9):
			var q := lens.lerp(him, k * 0.1)
			if float(view._height.call(q.x, q.z)) + 0.85 - q.y > 0.6: continue
			x.origin += q - lens
			under = float(view._height.call(q.x, q.z)) + 0.85 - q.y
			break
	x.origin.y += maxf(0.0, under)
	if not _own and _w > 0.6: x = _over_the_hill(x, real)
	cam.global_transform = x
	view.field.set_focus(view.rig.dist)
	RenderingServer.global_shader_parameter_set("focus_pt", _at.origin if view.rig.dist < 42.0 else Vector3(0, -9999, 0))

## how much stands on the bare ground there: boulders lie all over a mountain
func _stones(q: Vector3) -> float:
	var c := view.field.cell_at_world(q.x, q.z)
	return 2.2 if c and c.t == "mount" else 0.5

## a hillside between us and him: up until he can be seen over it, and still looking at him
func _over_the_hill(x: Transform3D, real: float) -> Transform3D:
	var him := _at.origin + Vector3(0, 1.9 * _big, 0)
	var up := 0.0
	for i in 9:
		var f := i * 0.1
		var q := x.origin.lerp(him, f)
		up = maxf(up, (float(view._height.call(q.x, q.z)) + _stones(q) - q.y) / (1.0 - f))
	up = minf(up, 12.0)
	_rise = up if _rise < 0.0 else lerpf(_rise, up, 1.0 - exp(-real * 7.0))
	if _rise < 0.05: return x
	var from := x.origin + Vector3(0, _rise, 0)
	return Transform3D(x.basis.slerp(Basis.looking_at(him - from, Vector3.UP), clampf(_rise * 0.7, 0.0, 1.0)), from)

## from the player's view to ours and back, looking at the king most of the way so that he is never out of the picture
func _between(home: Transform3D, pose: Transform3D, w: float) -> Transform3D:
	if w >= 1.0: return pose
	if w <= 0.0: return home
	var him := _at.origin + Vector3(0, 1.7, 0)
	# round him and in, the short way, rather than over his head: most of the turn is made while it's still far off
	var out := home.origin - him; var to := pose.origin - him
	var r := lerpf(Vector2(out.x, out.z).length(), Vector2(to.x, to.z).length(), w)
	var a := lerp_angle(atan2(out.x, out.z), atan2(to.x, to.z), smoothstep(0.0, 0.85, w))
	var p := him + Vector3(sin(a) * r, 0, cos(a) * r)
	# down late and up early, so that it goes over whatever stands between
	p.y = lerpf(home.origin.y, pose.origin.y, pow(w, 1.8))
	var far := home.origin - home.basis.z * maxf(8.0, home.origin.distance_to(him))
	var near := pose.origin - pose.basis.z * 9.0
	var at := far.lerp(him, smoothstep(0.0, 0.4, w)).lerp(near, smoothstep(0.7, 1.0, w))
	if p.distance_to(at) < 0.5: return home.interpolate_with(pose, w)
	return Transform3D(Basis.looking_at(at - p, Vector3.UP), p)

## the king himself: the first of his men
func _man() -> Dictionary: return king.men[0] if king.men.size() and king.men[0].alive else {}

func _follow_king(k := 1.0) -> void:
	var m := _man()
	var p: Vector3 = king.man_pos(m) if m.size() else king.position
	p.y = float(view._height.call(p.x, p.z))
	_at.origin = _at.origin.lerp(p, k)

func _stand(s: float) -> Transform3D:
	var i := clampi(int(s), 0, _stops.size() - 1)
	var f := clampf(s - i, 0.0, 1.0)
	var get_stop := func(j: int) -> Array: return _stops[clampi(j, 0, _stops.size() - 1)]
	var a: Array = get_stop.call(i); var b: Array = get_stop.call(i + 1)
	var pre: Array = get_stop.call(i - 1); var post: Array = get_stop.call(i + 2)
	var from: Vector3 = (a[0] as Vector3).cubic_interpolate(b[0], pre[0], post[0], f)
	var to: Vector3 = (a[1] as Vector3).cubic_interpolate(b[1], pre[1], post[1], f)
	from.x *= _side * _tight; to.x *= _side
	from *= _big; to = Vector3(to.x, to.y * _big, to.z)
	from.y += _over * clampf(s, 0.0, 1.0)
	var late := smoothstep(2.0, 3.0, s)
	from.x *= lerpf(1.0, _draw, late); from.z *= lerpf(1.0, _draw, late)
	from.y += _lift * late
	from = from.rotated(Vector3.UP, _veer * late); to = to.rotated(Vector3.UP, _veer * late)
	return _see(_world(from), _world(to))

func _world(p: Vector3) -> Vector3:
	return _at.origin + _at.basis.x * p.x + Vector3(0, p.y, 0) - _at.basis.z * p.z

## looking down at the hand on the reins and the ring on it, for a rider whose horse stands at `p`
const HAND_FOV := 31.0
static func hand_view(p: Vector3, ahead: Vector3) -> Transform3D:
	var left := Vector3.UP.cross(ahead).normalized()
	var hand := p + Vector3(0, 1.54, 0) + ahead * 0.45 + left * 0.37
	var from := hand + Vector3(0, 0.29, 0) + left * 0.3 + ahead * 0.08
	return Transform3D(Basis.looking_at(hand - from, ahead), from)

## the reins from that hand to his horse's neck
static func reins(p: Vector3, ahead: Vector3) -> MeshInstance3D:
	var left := Vector3.UP.cross(ahead).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 2:
		var a := p + Vector3(0, 1.545 - 0.02 * s, 0) + ahead * 0.36 + left * (0.35 - 0.025 * s)
		var b := p + Vector3(0, 1.62, 0) + ahead * 1.15 + left * (0.16 - 0.3 * s)
		for i in 8:
			var q: Array[Vector3] = []
			for t: float in [i / 8.0, (i + 1) / 8.0]:
				var at := a.lerp(b, t) - Vector3(0, 0.07 * sin(t * PI), 0)
				var w := (b - a).normalized().cross(Vector3.UP).normalized() * 0.009
				q.append(at - w); q.append(at + w)
			st.set_normal((Vector3.UP + left).normalized())
			for k: int in [0, 1, 2, 2, 1, 3]: st.add_vertex(q[k])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.085, 0.04)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	out.material_override = m
	return out

static func _see(from: Vector3, to: Vector3) -> Transform3D: return Transform3D(Basis.looking_at(to - from, Vector3.UP), from)

func _frame() -> void: await get_tree().process_frame

func _pause(t: float) -> void:
	await get_tree().create_timer(t, false, false, false).timeout

## the world slows for a blow and picks up again; `t` in seconds on the wall clock
func _blow(t: float) -> void:
	if view.spd > 1.5 or _skip: return
	_slow = SLOW
	Engine.time_scale = SLOW
	_blows += 1
	var mine := _blows
	await get_tree().create_timer(t, true, false, true).timeout
	if mine == _blows: _slow = 1.0

## is this point inside a hull, a wall or a house?
func _solid(p: Vector3) -> bool:
	for n: Node3D in view.fleet.ships:
		if n.global_position.distance_to(p) > 16.0: continue
		if Structures.mesh("ship_" + str(n.get_meta("kind"))).get_aabb().grow(0.4).has_point(n.global_transform.affine_inverse() * p): return true
	var up := p.y - view.field.height_at(p.x, p.z)
	for a in 5:       # a wall is thicker than the point it is asked about
		var q := p + (Vector3(cos(a * TAU / 4.0), 0, sin(a * TAU / 4.0)) * 0.7 if a < 4 else Vector3.ZERO)
		var c := view.field.cell_at_world(q.x, q.z)
		if c and c.t in ["wall", "gate", "town", "temple", "fort"] and up < 8.0: return true
	return false

## how bad a place this is to see him from: 0 for a clear view of him
func _bad(eye: Vector3, him: Vector3, walls := true) -> float:
	var out := 0.0
	out += clampf(float(view._height.call(eye.x, eye.z)) + 0.4 - eye.y, 0.0, 2.0)
	var mid := eye.lerp(him + Vector3(0, 2.0, 0), 0.5)
	out += clampf(float(view._height.call(mid.x, mid.z)) + 0.3 - mid.y, 0.0, 1.5)
	for k: float in [0.25, 0.75]:
		var q := eye.lerp(him + Vector3(0, 2.0, 0), k)
		out += clampf(float(view._height.call(q.x, q.z)) + _stones(q) - q.y, 0.0, 2.0) * 0.5
	for t in _trees:
		var d := Vector2(t.x - eye.x, t.z - eye.z).length()
		if d < 3.0 and eye.y < t.y + 7.0: out += 1.0 if d < 1.6 else 0.35
		elif Vector2(t.x - mid.x, t.z - mid.z).length() < 1.4: out += 0.35
	if walls and _solid(eye): out += 2.0
	var pales := view.field.cell_at_world(mid.x, mid.z)
	if pales and pales.t == "camp" and pales != view.field.cell_at_world(him.x, him.z): out += 0.4      # tents and stakes
	if walls:
		for k: float in [0.3, 0.6]: if _solid(eye.lerp(him + Vector3(0, 2.0, 0), k)): out += 0.8
	return out

## the best of several places to see him from; the first of them when they are as good as each other
func _best_eye(from: Array[Vector3], him: Vector3, now := Vector3.INF) -> Vector3:
	var best := from[0]
	var least := 1e9
	for i in from.size():
		var s := _bad(from[i], him) + i * 0.05
		for y: float in [1.1, 2.1]: if _shut(_stone, him + Vector3(0, y, 0), from[i]): s += 0.9
		# not from one side of him to the other and back again for the sake of a little
		if now != Vector3.INF:
			s += 0.9 * absf(angle_difference(atan2(now.x - him.x, now.z - him.z), atan2(from[i].x - him.x, from[i].z - him.z))) / PI
			for k: float in [0.25, 0.5, 0.75]: if _solid(_round(now, from[i], him, k)): s += 0.8
		var mid := from[i].lerp(him, 0.4)
		for u: UnitNode in view.nodes.values():
			if not is_instance_valid(u) or u == king or from[i].y > u.position.y + 5.4: continue
			if Vector2(u.position.x - from[i].x, u.position.z - from[i].z).length() < 3.4: s += 1.6
			elif Vector2(u.position.x - mid.x, u.position.z - mid.z).length() < 2.6: s += 0.6
		if s < least: least = s; best = from[i]
	return best

## the camera goes from where it is to `want` round him, never over him or nearer than an arm or two
func _round(eye: Vector3, want: Vector3, him: Vector3, k: float) -> Vector3:
	var is_at := eye - him; var to := want - him
	var a := lerp_angle(atan2(is_at.x, is_at.z), atan2(to.x, to.z), k)
	var r := maxf(3.8, lerpf(Vector2(is_at.x, is_at.z).length(), Vector2(to.x, to.z).length(), k))
	var p := him + Vector3(sin(a) * r, 0, cos(a) * r)
	p.y = maxf(lerpf(eye.y, want.y, k), _ground(p) + 1.2)
	return p

## one frame's worth of that. With a hull or a wall in the way it stays where it is, or goes over it
func _swing(eye: Vector3, want: Vector3, him: Vector3, k: float) -> Vector3:
	var p := _round(eye, want, him, k)
	if not _solid(p): return p
	var still := _round(eye, eye, him, 0.0)
	if not _solid(still): return still
	for up in 8:
		p.y += 0.5
		if not _solid(p): break
	return p

## which side of him the camera rides, and how near: where fewest companies, hulls and walls come between, and the
## player's own side when it makes no odds
func _pick_side(way: Array[Vector3], ahead: Vector3, hits: Array) -> void:
	var right := ahead.cross(Vector3.UP)
	var whole := way[0].distance_to(way[-1])
	var crowded := {1.0: 0.0, -1.0: 0.0}
	for id: int in view.nodes:
		var u: UnitNode = view.nodes[id]
		if u == king or id in hits or not is_instance_valid(u): continue
		var q := u.position - way[0]
		var along := q.dot(ahead); var lat := q.dot(right)
		if along < -3.0 or along > whole + 6.0 or absf(lat) > 5.5 or absf(lat) < 1.0: continue
		crowded[signf(lat)] += 1.0
	crowded[-1.0 if right.dot(_home.origin - way[0]) > 0.0 else 1.0] += 0.4
	var was := _at
	var least := 1e9
	var pick := [1.0, 1.0, 0.0]
	for how: Array in [[1.0, 0.0], [0.6, 0.4], [0.35, 1.5]]:
		for side: float in [1.0, -1.0]:
			_side = side; _tight = how[0]; _over = how[1]
			var s: float = crowded[side] + how[1] * 0.8
			for i in 13:
				var k := minf(i / 10.0, 1.0)
				_at.origin = way[0].lerp(way[-1], k)
				_at.origin.y = float(view._height.call(_at.origin.x, _at.origin.z))
				s += _bad(_stand(_stop_at(k) if i < 11 else 3.0 + (i - 10) * 0.5).origin, _at.origin)
			if s < least: least = s; pick = [side, how[0], how[1]]
	_at = was
	_side = pick[0]; _tight = pick[1]; _over = pick[2]
	_pick_end(way[-1], ahead)
	# men on horses, or on worse, ride as high as he does: it looks over them
	var tall := 0.0
	for id in hits:
		var u: UnitNode = view.nodes.get(int(id))
		if u: tall = maxf(tall, 1.5 if u.beasts else 0.75 if u.riders else 0.0)
	_over += tall

## where to stand when he pulls up at `p`: in front of him, unless there is stone between. He can end in a gate or a
## breach with the wall on both sides of him, so here it is the walls themselves that are asked and not the hexes
func _pick_end(p: Vector3, ahead: Vector3) -> void:
	var was := _at
	var stone := _stone_near(p)
	# he rides ahead of the middle of his men, and pulls up sooner if that would put his horse's head through a wall
	var lead: float = -king.men[0].off.z if king.men.size() else 0.0
	var chest := Vector3(p.x, float(view._height.call(p.x, p.z)) + 1.3, p.z)
	_short = 0.0
	while _short < 4.5 and _shut(stone, chest - ahead * 3.0, chest + ahead * (lead + 1.6 - _short)): _short += 0.3
	p += ahead * (lead - _short)
	_at.origin = Vector3(p.x, float(view._height.call(p.x, p.z)), p.z)
	var least := 1e9
	var pick := [0.0, 1.0, 0.0]
	for up: float in [0.0, 1.8]:
		for near: float in [1.0, 0.72, 0.5]:
			for i in 15:
				_veer = ceilf(i / 2.0) * 0.42 * (1.0 if i % 2 else -1.0)
				_draw = near; _lift = up
				var s := absf(_veer) * 0.12 + (1.0 - near) * 0.6 + up * 0.25
				for at: float in [3.0, 4.0]:
					var eye := _stand(at).origin
					s += _bad(eye, _at.origin, stone.is_empty())
					for y: float in [1.3, 2.3]: if _shut(stone, _at.origin + Vector3(0, y, 0), eye): s += 1.5
				if s < least - 0.01: least = s; pick = [_veer, _draw, _lift]
	_at = was
	_veer = pick[0]; _draw = pick[1]; _lift = pick[2]

## the pieces of wall and house round a point: [faces, from the world to the piece]
func _stone_near(p: Vector3) -> Array:
	var out := []
	for n in view.field.find_children("Arch_*", "MultiMeshInstance3D", true, false):
		if ["banner", "torch", "brazier", "standard", "gate_debris"].any(func(x: String) -> bool: return x in str(n.name)): continue
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		var box := mm.mesh.get_aabb()
		var faces: TriangleMesh = null
		for i in mm.instance_count:
			var x := (n as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i)
			if not (x * box).grow(9.0).has_point(p): continue
			if faces == null: faces = mm.mesh.generate_triangle_mesh()
			if faces: out.append([faces, x.affine_inverse()])
	return out

static func _shut(stone: Array, him: Vector3, eye: Vector3) -> bool:
	var past := eye + (eye - him).normalized() * 0.6        # nor is its back against a wall
	for x: Array in stone:
		if not (x[0] as TriangleMesh).intersect_segment((x[1] as Transform3D) * him, (x[1] as Transform3D) * past).is_empty(): return true
	return false

static func _stop_at(k: float) -> float: return smoothstep(0.0, 0.22, k) + smoothstep(0.2, 0.62, k) + smoothstep(0.6, 1.0, k)

# ------------------------------------------------------------------ the charge

func _run(v: BattleView, n: UnitNode, charge: Dictionary, after: Array, way: Array[Vector3]) -> void:
	var cut := view != null
	if not cut: _begin(v, n)
	_own = false
	_big = 1.75 if n.beasts else 1.0
	var side := str(charge.get("side", "A"))
	if side == "B": _stops = STOPS_AT
	_dies = charge.get("kind", "") == "vow"
	var last: bool = charge.get("last", false)
	var from := way[0]
	var to := way[-1]
	var ahead := to - from
	ahead.y = 0
	var whole := ahead.length()
	ahead = ahead.normalized()
	var pace := v.spd
	n.pace = 1.0
	_at = Transform3D(Basis.looking_at(ahead, Vector3.UP), from)
	_pick_side(way, ahead, charge.hits)
	whole = maxf(whole - _short, 1.0)
	n.set_facing(int(charge.facing))
	# what happens to whom: each company's own events go off as he reaches it, talk waits until he is through
	var hits: Array = []
	for id in charge.hits:
		var x := {"id": int(id), "evs": [], "hit": {}, "at": 0.0}
		var d: UnitNode = v.nodes.get(int(id))
		if d: x.at = (d.position - from).dot(ahead); x.node = d
		hits.append(x)
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	for e: Dictionary in after:
		if e.e == "king_done": continue
		var mine: Array = hits.filter(func(x: Dictionary) -> bool: return x.id == int(e.get("id", -1)))
		if e.e == "king_hit" and mine.size(): mine[0].hit = e
		elif e.e in SOON and mine.size(): mine[0].evs.append(e)
		else: _late.append(e)

	# ---- the breath
	Audio.sfx("king_breath")
	_follow_king()
	var tw := create_tween().set_parallel()
	if cut: _w = 1.0; cam.fov = 44.0
	else: tw.tween_property(self, "_w", 1.0, 1.3 / pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(v.rig, "dist", 11.0, 1.1 / pace)
	tw.tween_property(cam, "fov", 44.0, 1.3 / pace)
	tw.tween_property(cam, "v_offset", 0.0, 1.0 / pace)
	cam.near = 0.85
	# the wedge closes up behind him
	var spots: Array = n.men.map(func(m: Dictionary) -> Vector3: return m.off)
	tw.tween_method(func(k: float) -> void:
		for i in n.men.size():
			var o: Vector3 = spots[i]
			n.men[i].off = Vector3(o.x * lerpf(1.0, 0.84, k), 0, lerpf(o.z, spots[0].z + (o.z - spots[0].z) * 0.9, k))
		n._last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO), 0.0, 1.0, 1.0 / pace).set_trans(Tween.TRANS_SINE)
	for i in n.men.size():
		if not n.men[i].alive: continue
		if n.beasts: (n.men[i].rig as BeastRig).play("rear", i * 0.25)
		elif i > 0: n.crowd.play(n.men[i].hh, "walk", randf() * 0.3)
	await _pause(0.75 / pace)
	if view == null: return
	n.couch(true, 0.5)
	Audio.sfx("king_charge")
	await _pause((HOLD - 0.75) / pace)
	if view == null: return

	# ---- through them
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if u == n or not is_instance_valid(u) or u.info.side != side: continue
		var q := u.position - from
		if absf(q.dot(ahead.cross(Vector3.UP))) < 2.6 and q.dot(ahead) > 1.0 and q.dot(ahead) < whole: u.open_lane(from + ahead.cross(Vector3.UP) * _side * 0.95, ahead, 2.75)
	n.march(9.0)
	var top := clampf(whole / 2.0, 8.0, 12.5) * pace
	n.anim_move(true, minf(top, 11.0))
	# the last man of a wedge at a gallop is a length behind; his leader leads
	for m in n.men: m.lag = 14.0 if m.kit == "cav_king" else randf_range(7.0, 11.0)
	var gone := 0.0
	var speed := 0.0
	var hoof := 0.0
	var next := 0
	while gone < whole - 0.05 and view != null and is_instance_valid(n):
		await _frame()
		if view == null: return
		var d := get_process_delta_time()
		speed = minf(top, speed + d * top * 1.9)
		# he pulls up over the last few strides
		gone = minf(whole, gone + maxf(1.5, speed * clampf((whole - gone) / 4.5, 0.12, 1.0)) * d)
		var p := from + ahead * gone
		p.y = _ground(p)
		n.position = p
		_follow_king(1.0 - exp(-d * 11.0))
		var k := gone / whole
		_stop = move_toward(_stop, _stop_at(k), d * 5.0)
		hoof += d
		if hoof > 0.07:
			hoof = 0.0
			var fx := Fx.of(view)
			fx.clods(p - ahead * randf_range(0.0, 3.0), 2.5, 3.4)
			fx.dust(p - ahead * randf_range(2.0, 4.5), 2.6, 1.3, 1.8, 2.1, -0.25, ahead * -0.6 + Vector3(0, 0.5, 0), 0.5)
		# the point of the lance runs a good three metres ahead of the company's middle
		while next < hits.size() and gone + 3.6 >= float(hits[next].at) - 1.7:
			_through(hits[next], p, ahead, maxf(speed, 6.0), next)
			next += 1
	if view == null: return
	while next < hits.size(): _through(hits[next], n.position, ahead, 9.0, next); next += 1

	# ---- out the far side
	n.position = from + ahead * whole
	n.position.y = _ground(n.position)
	n.march(0.0)
	var stopped: UnitNode = v.nodes.get(int(charge.get("held", 0)))
	if stopped and stopped.hp > 0.0:
		stopped.anim_cheer()
		v._pop(stopped.position + Vector3(0, 4.2, 0), "They stopped him", UIKit.GOLD if stopped.info.side == "A" else UIKit.RED, 1.2)
	if not stopped and not _dies: n.anim_cheer()
	for m in n.men: if not stopped and not _dies and m.alive and not n.beasts and m.role != Regalia.STANDARD: n.crowd.play(m.h, "ride_cheer", randf() * 0.4)
	for u: UnitNode in v.nodes.values(): if is_instance_valid(u) and u.info.side == side and u != n: u.close_lane()
	if last:
		await _eighth(n, ahead)
		return
	var h := _man()
	if n.beasts:
		for m in n.men: if m.alive: (m.rig as BeastRig).play("rear", randf() * 0.3)
	elif h.size():
		n.crowd.play(h.hh, "rear")
		n.crowd.play(h.hh, "idle", Crowd.clip_len("rear", "horse"), 0.0)
	Fx.of(view).dust(to, 14.0, 2.2, 1.9, 2.4, 0.0, ahead * 0.8, 0.45)
	var end := create_tween().set_parallel()
	end.tween_property(self, "_stop", 4.0, 1.3 / pace).set_trans(Tween.TRANS_SINE)
	await _pause(1.35 / pace)
	if view == null: return
	n.couch(false)
	for i in n.men.size(): n.men[i].off = spots[i]
	n.close_lane()

	# ---- and home
	await _go_home(0.95 / pace)
	if view == null: return
	if is_instance_valid(n): n.position = to
	_put_back()
	for e: Dictionary in _late: await v._play_one(e)

func _ground(p: Vector3) -> float: return maxf(view.field.height_at(p.x, p.z), Field.WATER_Y)

## he reaches a company
func _through(x: Dictionary, p: Vector3, ahead: Vector3, mps: float, nth: int) -> void:
	var v := view
	var d: UnitNode = x.get("node")
	if d == null or not is_instance_valid(d): return
	var e: Dictionary = x.hit
	var had := maxi(1, roundi(d.hp))
	d.ride_down(p + ahead * 1.6, ahead, mps, float(e.get("hp", d.hp)))
	Audio.sfx("king_impact", Vector3.INF, -5.0 * nth)
	if nth > 0: Audio.sfx("critHit", d.position, -4.0)
	Audio.sfx("shield", d.position, -3.0)
	v._impact(d.position - ahead * 1.4, 1.5)
	Fx.shake(view, 0.85, d.position)
	# the dust of it is already up when the world slows: it is thrown a little in the past
	var fx := Fx.of(v)
	for s: float in [-1.0, 1.0]:
		var by: Vector3 = p + ahead * 2.6 + ahead.cross(Vector3.UP) * s * 1.5
		fx.dust(by, 9.0, 1.3, 1.9, 2.4, -0.42, ahead * 1.4 + Vector3(0, 0.9, 0), 0.5)
		fx.clods(by, 6.0, 5.0, -0.16)
	var h := _man()
	if h.size() and not king.beasts: king.crowd.play(h.h, "ride_strike", 0.0, 0.3, 1.1)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if view and is_instance_valid(king) and not king.beasts and h.size(): king.crowd.play(h.h, "ride_strike", 0.0, 0.47, 0.05))
	if e.size(): _struck(v, e, true, had)
	_blow((0.5 if nth == 0 else 0.3) / v.spd)
	for q: Dictionary in x.evs: v._play_one(q)

func _go_home(t: float) -> void:
	# the rig knows where the player's view is, from the distance it was at
	var keep: float = _was.dist
	view.rig._goal_dist = keep
	view.rig.snap()
	_home = cam.global_transform
	_was.v = cam.v_offset
	cam.v_offset = 0.0
	view.rig.dist = 11.0
	cam.global_transform = _pose
	_hush(false)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_w", 0.0, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(view.rig, "dist", keep, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "fov", _was.fov, t)
	tw.tween_property(cam, "v_offset", _was.v, t)
	tw.tween_method(_letterbox, 1.0, 0.0, t)
	tw.tween_method(_clear_plates, 1.0, 0.0, t).set_delay(t * 0.4)
	tw.tween_property(view.hud, "modulate:a", 1.0, t * 0.5).set_delay(t * 0.6)
	if view.war_ui: tw.tween_property(view.war_ui, "modulate:a", 1.0, t * 0.5).set_delay(t * 0.6)
	await tw.finished

# ------------------------------------------------------------------ the eighth

static var stand_in := {}            ## words for the picture-taking tools while the story has none
static func _lines(what: String, hero: String) -> Array:
	var s: GDScript = load("res://rules/story.gd")
	for m in s.get_script_method_list(): if m.name == what: return s.call(what, hero)
	return stand_in.get(what, [])

## Menon on a horse of his own, for as long as he and the king talk. If he is standing close by on foot he isn't seen
## there meanwhile. Returns [the horse, him]
func _mount_menon() -> Array:
	var c := view.crowd
	var red := Color("#8a2a3c")
	var out := [c.add("horse", red, 0.02, -8), c.add("hero_mac", red, 0.3, -8)]
	c.play(out[0], "idle"); c.play(out[1], "ride", 0.0, 0.0)
	var h := view.b.hero_of("A")
	var n: UnitNode = view.nodes.get(h.id) if h else null
	if n and n.men.size() and n.men[0].alive: _unseen.append([n, n.men[0]])
	return out

func _seat(who: Array, p: Vector3, way: Vector3, lean: float) -> void:
	var c := view.crowd
	var hx := Transform3D(Basis.looking_at(Vector3(way.x, 0, way.z), Vector3.UP), p)
	c.place(who[0], hx)
	c.place(who[1], hx * c.seat(who[0]) * Transform3D(Basis(Vector3.RIGHT, -0.2 * lean), Vector3(0, 0.0, -0.1 * lean)) * Transform3D(Basis(), Vector3(0, 0.1, 0) - UnitNode._ride_pelvis()))

## the talk before the eighth: the two of them side by side in the saddle, close, because he can't be heard any
## farther off than that. It is left on the screen for play() to cut from (or let_go() to end)
static func before(v: BattleView, said: Array) -> void:
	var u := King.unit(v.b)
	var n: UnitNode = v.nodes.get(u.id) if u else null
	if n == null or n.men.is_empty() or quick(v): await v.say(said); return
	var show := KingCharge.new()
	v.add_child(show)
	await show._talk(v, n, said)
	if is_instance_valid(show): _held = show

## the charge never came: put the player's view back
static func let_go() -> void:
	if is_instance_valid(_held): _held.queue_free()
	_held = null

func _talk(v: BattleView, n: UnitNode, said: Array) -> void:
	_begin(v, n)
	_own = true
	var ahead := -n.body.global_basis.z
	ahead.y = 0
	ahead = ahead.normalized()
	var left := Vector3.UP.cross(ahead).normalized()
	_at = Transform3D(Basis.looking_at(ahead, Vector3.UP), n.position)
	_follow_king()
	var p := _at.origin
	var by := p + left * 1.5 - ahead * 0.05
	by.y = _ground(by)
	var who := _mount_menon()
	_each = func() -> void: _seat(who, by, ahead - left * 0.12, 0.45)
	# in front of them, a little to his side of Menon so both faces show
	var mid := p + left * 0.62 + Vector3(0, 2.12, 0)
	var spots: Array[Vector3] = []
	for q: Array in [[3.1, 1.35], [3.1, -0.4], [2.6, 2.2], [2.5, -1.4], [1.7, 3.0]]:
		var e := p + ahead * float(q[0]) + left * float(q[1])
		spots.append(Vector3(e.x, maxf(p.y, _ground(e)) + 2.2, e.z))
	_stone = _stone_near(p)
	_pose = _see(_best_eye(spots, p), mid + Vector3(0, -0.28, 0))
	_stone = []
	cam.near = 0.3
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_w", 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(v.rig, "dist", 11.0, 0.9)
	tw.tween_property(cam, "fov", 42.0, 1.1)
	tw.tween_property(cam, "v_offset", 0.0, 0.8)
	await tw.finished
	if view == null: return
	_bare_hud(v, true)
	v.hud.modulate.a = 1.0
	await v.say(said)
	if view == null: return
	v.hud.modulate.a = 0.0
	_bare_hud(v, false)
	_each = func() -> void:
		_each = Callable()
		v.crowd.remove(who[1]); v.crowd.remove(who[0])

## the way nearest to `ahead` in which there is open, level ground to look out over
func _open_way(p: Vector3, ahead: Vector3) -> Vector3:
	var best := ahead
	var least := 1e9
	for i in 12:
		var a := ceilf(i / 2.0) * PI / 6.0 * (1.0 if i % 2 else -1.0)
		var way := ahead.rotated(Vector3.UP, a)
		var s := absf(a) * 0.35
		for k in range(1, 9):
			var q := p + way * k * 2.0
			var up := float(view._height.call(q.x, q.z)) - _ground(p)
			s += clampf(up - 0.9, 0.0, 3.0) * (1.0 if k < 6 else 0.4)
			if _solid(Vector3(q.x, _ground(q) + 1.5, q.z)): s += 0.8
			for t in _trees: if Vector2(t.x - q.x, t.z - q.z).length() < 1.6: s += 0.5; break
		if s < least - 0.01: least = s; best = way
	return best

func _eighth(n: UnitNode, ahead: Vector3) -> void:
	var v := view
	var king_m := _man()
	# the others pull up; his horse walks on with him upright in the saddle
	await _pause(0.5)
	if view == null: return
	n._step_out()
	n._home = false; n.fighting = false
	for m in n.men: m.to = m.at; m.look = m.ang; m.v = 0.0; m.late = 0.0; m.row = 9; m.next = 99.0
	if king_m.is_empty(): return
	n.crowd.play(king_m.h, "ride", 0.0, 0.0, 0.5)
	n.crowd.play(king_m.hh, "walk", 0.0, 0.0, 0.8)
	# he turns to where there's a field in front of him, if he has pulled up under a cliff or a wall
	var gaze := _open_way(king_m.at, ahead)
	var turned := gaze.dot(ahead) < 0.95
	ahead = gaze
	if turned: create_tween().tween_property(self, "_veer", 0.0, 1.2); create_tween().tween_property(self, "_draw", 1.0, 1.2); create_tween().tween_property(self, "_lift", 0.0, 1.2)
	king_m.to = (king_m.at as Vector3) + ahead * (1.6 if turned else 3.4)
	king_m.look = atan2(-ahead.x, -ahead.z)
	var faced := Basis.looking_at(ahead, Vector3.UP)
	king_m.v = 1.0
	king_m.run = true
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_stop", 4.0, 2.2).set_trans(Tween.TRANS_SINE)
	var t := 0.0
	while t < 2.3 and view != null:
		await _frame()
		if view == null: return
		t += get_process_delta_time()
		_follow_king(1.0 - exp(-get_process_delta_time() * 8.0))
		if turned: _at.basis = _at.basis.slerp(faced, 1.0 - exp(-get_process_delta_time() * 1.6)).orthonormalized()

	# into his eyes
	_skip = false
	_slow = 1.0
	var lids := Lids.new()
	lids.layer = 0
	add_child(lids)
	lids.level = 0.44
	lids.openness = 1.0
	Audio.sfx("op_breath")
	_own = true
	var side := Vector3.UP.cross(ahead).normalized()      # his left
	var was := _pose
	var k := {"in": 0.0, "down": 0.0}
	var eye := func() -> void:
		var m := _man()
		var p: Vector3 = n.man_pos(m) if m.size() else n.position
		p.y = _ground(p)
		var sway := sin(_t * 0.9) * 0.03
		# his brow is just behind the eye, so neither helmet nor plumes come into it
		var down: float = k.down
		var head := p + Vector3(0, 2.44 + sin(_t * 1.7) * 0.012, 0) + ahead * 0.66 + side * sway
		var look := head + ahead * 4.0 + side * (1.05 + sway * 3.0) + Vector3(0, -1.55, 0)
		_pose = was.interpolate_with(_see(head, look).interpolate_with(hand_view(p, ahead), down), k["in"])
		_at.origin = p
	var go := create_tween()
	go.tween_method(func(x: float) -> void: k["in"] = x, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	get_tree().process_frame.connect(eye)
	create_tween().tween_property(cam, "fov", 52.0, 1.1)
	cam.near = 0.12
	await _pause(0.75)
	if view == null: return
	await lids.to(0.16, 0.28)
	await _pause(0.15)
	await lids.to(0.8, 0.7)
	if view == null: return

	# Menon comes up on his left and leans in
	var c := n.crowd
	var m2 := _mount_menon()
	var hh: int = m2[0]; var rider: int = m2[1]
	c.play(hh, "walk", 0.0, 0.0, 1.5)
	var m0 := _man()
	var base: Vector3 = n.man_pos(m0)
	var far := base + side * 5.2 + ahead * 6.4
	var by := base + side * 1.3 + ahead * 2.2
	var ride := {"k": 0.0, "lean": 0.0}
	var seat := func() -> void:
		if not is_instance_valid(c) or not c.is_inside_tree(): return
		var p := far.lerp(by, ride.k)
		p.y = _ground(p)
		var way := (by - far).normalized().slerp((base + ahead * 0.9 - by).normalized(), smoothstep(0.55, 1.0, ride.k))
		_seat(m2, p, way, ride.lean)
	get_tree().process_frame.connect(seat)
	var come := create_tween()
	come.tween_method(func(x: float) -> void: ride.k = x, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	come.tween_callback(func() -> void: c.play(hh, "idle"))
	come.tween_method(func(x: float) -> void: ride.lean = x, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await _pause(2.6)
	if view == null: return
	create_tween().tween_property(lids, "openness", 0.6, 3.0)
	_bare_hud(v, true)
	v.hud.modulate.a = 1.0
	var talk := _lines("eighth_after", v.b.hero_name)
	if talk.size(): await v.hud.say(talk)
	if view == null: return
	v.hud.modulate.a = 0.0

	# his hand on the reins, and the ring on it, through the slit the player has seen before
	var drop := create_tween().set_parallel()
	var hold := _man()
	if hold.size():
		var foot: Vector3 = n.man_pos(hold)
		foot.y = _ground(foot)
		add_child(reins(foot, ahead))
	drop.tween_method(func(x: float) -> void: k.down = x, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	drop.tween_property(cam, "fov", HAND_FOV, 1.6)
	drop.tween_property(lids, "level", 0.5, 1.2)
	await lids.to(0.3, 1.9)
	await _pause(0.5)
	if view == null: return
	Audio.sfx("heartbeat")
	await _pause(1.3)
	lids.layer = 90
	await lids.to(0.0, 0.9)
	if view == null: return
	var dark := CanvasLayer.new()
	dark.layer = 91
	add_child(dark)
	var night := ColorRect.new()
	night.color = Color(0.055, 0.04, 0.035)
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.add_child(night)
	var t0 := Time.get_ticks_msec()
	# behind it he is taken off the field, and the view is set over the whole of it
	get_tree().process_frame.disconnect(eye)
	get_tree().process_frame.disconnect(seat)
	c.remove(rider); c.remove(hh)
	_plates.erase(n)
	v._lift(n.id)
	king = null
	_own = true
	_w = 0.0
	v.rig.frame_all(false)
	v.rig.snap()
	_was.dist = v.rig.dist
	_home = cam.global_transform
	_was.v = cam.v_offset
	_pose = _home
	_letterbox(0.0)
	lids.queue_free()
	while Time.get_ticks_msec() - t0 < BLACK * 1000.0 and view != null: await _frame()
	if view == null: return
	_put_back()
	var up := create_tween()
	up.tween_property(night, "color:a", 0.0, 1.4)
	await up.finished
	for e: Dictionary in _late: await v._play_one(e)

# ------------------------------------------------------------------ cut down

## nobody is on the king's horse: it comes out of the press and runs the whole length of our front, and every company
## it passes sees it. `ev` is the king_dead event
static func fallen(v: BattleView, ev: Dictionary) -> void:
	if quick(v) or v.crowd == null: return
	var show := KingCharge.new()
	v.add_child(show)
	await show._riderless(v, str(ev.get("side", "A")))
	if is_instance_valid(show): show.queue_free()

func _hull_near(v: BattleView, p: Vector3) -> bool:
	return v.fleet.ships.any(func(s: Node3D) -> bool: return Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length() < 7.0)

func _riderless(v: BattleView, side: String) -> void:
	var dead: Unit = null
	for u in v.b.units: if u.king: dead = u
	if dead == null: return
	# in War there are other armies than this one
	var near := func(u: Unit) -> bool: return v.b.mode != "war" or HexMap.dist(u, dead) <= 6
	var ours: Array = v.b.side_units(side).filter(func(u: Unit) -> bool: return v.nodes.has(u.id) and not u.king and near.call(u))
	var foes: Array = v.b.side_units("A" if side == "B" else "B").filter(near)
	if ours.is_empty(): return
	var from := v.field.cell_pos(v.b.hex_of(dead))
	var mine := Vector3.ZERO; var theirs := Vector3.ZERO
	for u: Unit in ours: mine += v.nodes[u.id].position
	mine /= ours.size()
	for u: Unit in foes: theirs += v.field.cell_pos(v.b.hex_of(u))
	var front := (theirs / foes.size() - mine if foes.size() else from - mine)
	front.y = 0
	front = front.normalized() if front.length() > 0.5 else Vector3.FORWARD
	var along := front.cross(Vector3.UP)
	# from the end of the line nearer to him to the other end of it
	ours.sort_custom(func(a: Unit, b: Unit) -> bool: return v.nodes[a.id].position.dot(along) < v.nodes[b.id].position.dot(along))
	if from.distance_to(v.nodes[ours[-1].id].position) < from.distance_to(v.nodes[ours[0].id].position): ours.reverse(); along = -along
	var road := Curve3D.new()
	road.bake_interval = 0.4
	road.up_vector_enabled = false
	var spots: Array[Vector3] = [from]
	# a line in front of all of them: out round a company that stands forward, and back in again gently after it
	var zero := v.nodes[ours[0].id].position as Vector3
	var whole_line := maxf((v.nodes[ours[-1].id].position - zero).dot(along), 1.0)
	var paces := maxi(1, ceili(whole_line / 5.0))
	for i in paces + 1:
		var at := whole_line * i / paces
		var out := -1e9
		for u: Unit in ours:
			var q: Vector3 = v.nodes[u.id].position - zero
			out = maxf(out, q.dot(front) + 3.8 - maxf(0.0, absf(q.dot(along) - at) - 4.5) * 1.1)
		var p := zero + along * at + front * out
		for k in 4:
			var c := v.field.cell_at_world(p.x, p.z)
			if c and not c.water() and c.cost() < 90 and not (v.b.unit_at(c) and v.b.unit_at(c).side != side): break
			p -= front * 1.5
		p.y = v.field.height_at(p.x, p.z)
		spots.append(p)
	# and off past the end of it, but not into the sea or up a cliff
	var end := spots[-1]
	for q: Array in [[13.0, -2.0], [11.0, 6.0], [9.0, 10.0], [11.0, -8.0], [6.0, 0.0], [3.0, 5.0]]:
		var to := end + along * float(q[0]) + front * float(q[1])
		var dry := true
		for k: float in [0.35, 0.7, 1.0]:
			var x := end.lerp(to, k)
			var y := v.field.height_at(x.x, x.z)
			if y < Field.WATER_Y + 0.12 or y > end.y + 3.0 or _hull_near(v, x): dry = false
		if dry: spots.append(to); break
	for i in spots.size():
		var h := (spots[mini(i + 1, spots.size() - 1)] - spots[maxi(i - 1, 0)]) / 5.0
		road.add_point(spots[i], -h, h)
	_begin(v, null)
	var c := v.crowd
	var hh := c.add("horse_king", UnitNode.TYRIAN, UnitNode.GREY, -9)
	c.play(hh, "gallop", 0.0, 0.0, 1.15)
	_own = true
	var whole := road.get_baked_length()
	var mps := clampf(whole / 5.2, 9.0, 15.0) * v.spd
	var gone := 0.0
	var seen := {}
	cam.near = 0.2
	var eye := Vector3.INF
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_w", 1.0, 1.0 / v.spd).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(v.rig, "dist", 14.0, 0.9 / v.spd)
	tw.tween_property(cam, "fov", 40.0, 1.0 / v.spd)
	tw.tween_property(cam, "v_offset", 0.0, 0.8 / v.spd)
	Audio.sfx("gallop", from)
	var beat := 0.0
	while gone < whole - 0.1 and view != null:
		await _frame()
		if view == null: return
		var d := get_process_delta_time()
		gone = minf(whole, gone + mps * d * clampf(0.25 + gone * 0.2, 0.0, 1.0))
		var p := road.sample_baked(gone, true)
		p.y = _ground(p)
		var on := road.sample_baked(minf(whole, gone + 0.6), true) - road.sample_baked(maxf(0.0, gone - 0.6), true)
		on.y = 0
		if on.length() > 0.05: c.place(hh, Transform3D(Basis.looking_at(on, Vector3.UP), p))
		_at.origin = p
		# in front of our men and a little ahead of him, so it is their faces behind him
		var want: Array[Vector3] = []
		for q: Array in [[6.6, 3.2, 1.9], [6.6, -2.5, 1.9], [4.6, 4.4, 2.6], [3.6, 3.0, 1.9], [1.6, 5.4, 1.9], [1.6, -5.4, 1.9], [-1.6, 5.4, 2.2], [6.6, 3.2, 6.6]]:
			var x := p + front * float(q[0]) + along * float(q[1])
			want.append(Vector3(x.x, maxf(p.y, _ground(x)) + float(q[2]), x.z))
		eye = _best_eye(want, p) if eye == Vector3.INF else _swing(eye, _best_eye(want, p, eye), p, 1.0 - exp(-d * 3.6))
		_pose = _see(eye, p + Vector3(0, 1.25, 0) - front * 0.6)
		beat += d
		if beat > 0.1: beat = 0.0; Fx.of(view).dust(p, 1.6, 0.4, 1.3, 1.6, 0.0, on.normalized() * -0.5, 0.45)
		for u: Unit in ours:
			var n: UnitNode = v.nodes.get(u.id)
			if seen.has(u.id) or n == null or (p - n.position).dot(along) < -1.0: continue
			seen[u.id] = true
			n.set_morale(u.mor / maxf(u.mor_max, 1.0))
			n.watch_go_by(along)
	if view == null: return
	await _go_home(1.0 / v.spd)
	c.remove(hh)
	_put_back()

# ------------------------------------------------------------------ carried off

## He is struck out of the saddle, one of the Companions gets him across his own horse, and they ride for the rear
## through our line with the king's horse running loose beside them. `ev` is the king_out event
static func carried(v: BattleView, ev: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(ev.id))
	if n == null: return
	if quick(v) or n.men.is_empty(): v._lift(n.id); return
	var show := KingCharge.new()
	v.add_child(show)
	await show._carry(v, n)
	if v.nodes.get(int(ev.id)) == n: v._lift(int(ev.id))
	if is_instance_valid(show): show.queue_free()

## open ground from here away from the enemy, as far as six hexes. He can ride through our own men, not theirs
func _way_out(v: BattleView, n: UnitNode) -> Array[Vector3]:
	var b := v.b
	var from := v.field.cell_near(n.position.x, n.position.z)
	var foes := b.side_units("B")
	var came := {from.i: null}
	var steps := {from.i: 0}
	var open: Array[Cell] = [from]
	var best := from
	var top := -1e9
	while open.size():
		var c: Cell = open.pop_front()
		var s := float(b.nearest_dist(c, foes)) * 1.6 + mini(int(steps[c.i]), 5) if foes.size() else float(steps[c.i])
		if s > top: top = s; best = c
		if int(steps[c.i]) >= 6: continue
		for x in b.map.neighbors(c):
			if came.has(x.i) or x.edge or x.cost() >= 4 or x.water() or x.t in ["forest", "gate", "wall", "marsh", "town", "temple"] or x.fire > 0: continue
			var o := b.unit_at(x)
			if o and o.side == "B": continue
			came[x.i] = c; steps[x.i] = int(steps[c.i]) + 1
			open.append(x)
	var out: Array[Vector3] = []
	while best != null:
		out.push_front(v.field.cell_pos(best))
		best = came[best.i]
	out[0] = n.position
	return out

func _carry(v: BattleView, n: UnitNode) -> void:
	var c := v.crowd
	var spots := _way_out(v, n)
	_begin(v, n)
	_own = true
	n.set_meta("settle", int(n.get_meta("settle", 0)) + 1)       # nothing left over from the fight settles them
	n.pace = v.spd
	n.fighting = false
	n.march(0.0)
	var m0: Dictionary = n.men[0]
	# there are always two of them left to do it, however hard it went with him
	var rr := RandomNumberGenerator.new()
	rr.seed = n.id
	while n.men.filter(func(m: Dictionary) -> bool: return m != m0 and m.alive and int(m.role) != Regalia.STANDARD).size() < 3:
		var left := n.men.size() % 2 == 0
		n._enlist("cav_mac", (m0.off as Vector3) + Vector3(-1.6 if left else 1.6, 0, 2.6 + rr.randf() + (n.men.size() % 3) * 0.9), 2, -1, UnitNode.TYRIAN, rr)
		var m: Dictionary = n.men.back()
		m.at = n.body.global_transform * (m.off as Vector3); m.ang = n.body.global_rotation.y; m.to = m.at; m.look = m.ang
		m.v = 0.0; m.late = 0.0; m.row = 9; m.next = 99.0; m.run = false
	var mate := {}
	for m: Dictionary in n.men: if m != m0 and m.alive and int(m.role) != Regalia.STANDARD: mate = m; break
	if mate.is_empty(): mate = m0
	var ahead := -n.body.global_basis.z
	ahead.y = 0
	ahead = ahead.normalized()
	var right := ahead.cross(Vector3.UP)
	_at = Transform3D(Basis.looking_at(ahead, Vector3.UP), n.position)
	_follow_king()
	var p := _at.origin

	# ---- out of the saddle
	var eyes: Array[Vector3] = []
	for q: Array in [[2.6, 3.4], [2.6, -3.4], [-1.2, 4.6], [-1.2, -4.6], [4.4, 0.8], [-3.2, 3.4], [-3.2, -3.4], [4.4, -0.8]]:
		var e := p + ahead * float(q[0]) + right * float(q[1])
		eyes.append(Vector3(e.x, maxf(p.y, _ground(e)) + 1.7, e.z))
	_stone = _stone_near(p)
	var eye := _best_eye(eyes, p)
	_stone = []
	_pose = _see(eye, p + Vector3(0, 1.75, 0))
	cam.near = 0.3
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_w", 1.0, 0.8 / v.spd).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(v.rig, "dist", 11.0, 0.7 / v.spd)
	tw.tween_property(cam, "fov", 42.0, 0.8 / v.spd)
	tw.tween_property(cam, "v_offset", 0.0, 0.6 / v.spd)
	await _pause(0.45 / v.spd)
	if view == null: return
	Audio.sfx("king_impact")
	c.play(m0.hh, "rear")
	c.play(m0.h, "ride_hit", 0.0, 0.0, 0.7)
	_blow(0.4)
	# one of them comes up on the near side for him
	if mate != m0:
		var was: Vector3 = mate.off
		var there: Vector3 = (m0.off as Vector3) + Vector3(1.35 if (eye - p).dot(right) > 0.0 else -1.35, 0, 0.35)
		create_tween().tween_method(func(k: float) -> void:
			mate.off = was.lerp(there, k)
			n._last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO), 0.0, 1.0, 0.75 / v.spd).set_trans(Tween.TRANS_SINE)
		c.play(mate.hh, "trot")
	await _pause(0.85 / v.spd)
	if view == null: return
	var lies := c.add("king_carried", UnitNode.TYRIAN, 0.3, n.id)
	c.wear(lies, "king|carried|w_lance", UnitNode.TYRIAN, Regalia.seed_of(Regalia.OFFICER, 0.5), n.id)
	c.play(lies, "die", 0.0, Crowd.clip_len("die"))
	var slide := {"k": 0.0}
	create_tween().tween_method(func(k: float) -> void: slide.k = k, 0.0, 1.0, 0.45 / v.spd).set_trans(Tween.TRANS_SINE)
	_each = func() -> void:
		var own := c.transform_of(m0.hh) * c.seat(m0.hh)
		var his := c.transform_of(mate.hh) * c.seat(mate.hh) * Transform3D(Basis(), Vector3(0, 0.1, -0.42))
		c.place(lies, (own * Transform3D(Basis(), Vector3(0, 0.35, -0.2))).interpolate_with(his, slide.k))
		c.place(m0.h, Transform3D(Basis.from_scale(Vector3.ZERO), own.origin))
	Audio.sfx("shield", p, -4.0)
	await _pause(0.6 / v.spd)
	if view == null: return

	# ---- and away
	if spots.size() > 1:
		var road := Curve3D.new()
		road.bake_interval = 0.4
		road.up_vector_enabled = false
		for i in spots.size():
			var h := (spots[mini(i + 1, spots.size() - 1)] - spots[maxi(i - 1, 0)]) / 6.0
			road.add_point(spots[i], -h, h)
		var whole := road.get_baked_length()
		var parted: Array[UnitNode] = []
		for u: UnitNode in v.nodes.values():
			if u == n or not is_instance_valid(u) or u.info.side != "A": continue
			var at := road.get_closest_offset(u.position)
			var near := road.sample_baked(at, true)
			if at < 1.0 or Vector2(near.x - u.position.x, near.z - u.position.z).length() > 2.6: continue
			u.open_lane(near, road.sample_baked(minf(whole, at + 0.5), true) - road.sample_baked(at - 0.5, true), 2.3)
			parted.append(u)
		n.march(9.0)
		n.anim_move(true, 11.0)
		for m in n.men: m.lag = 13.0 if m == m0 or m == mate else randf_range(8.0, 11.0)
		Audio.sfx("gallop", p)
		var gone := 0.0
		var side := 0.0
		var beat := 0.0
		while gone < whole - 0.1 and view != null and is_instance_valid(n):
			await _frame()
			if view == null: return
			var d := get_process_delta_time()
			gone = minf(whole, gone + 11.5 * v.spd * d * clampf(0.2 + gone * 0.16, 0.0, 1.0))
			var here := road.sample_baked(gone, true)
			here.y = _ground(here)
			var on := road.sample_baked(minf(whole, gone + 0.8), true) - road.sample_baked(maxf(0.0, gone - 0.4), true)
			on.y = 0
			on = on.normalized()
			n.position = here
			n.body.rotation.y = lerp_angle(n.body.rotation.y, atan2(on.x, on.z) + PI, 1.0 - exp(-8.0 * d * v.spd))
			_follow_king(1.0 - exp(-d * 14.0))
			var him := _at.origin
			# ahead of them and to one side, so it is his men's faces and the enemy behind them; then it stops and lets them by
			if gone < whole * 0.55:
				var out := on.cross(Vector3.UP)
				if side == 0.0: side = 1.0 if (eye - him).dot(out) > 0.0 else -1.0
				var want: Array[Vector3] = []
				for q: Array in [[6.2, 3.8, 2.0], [6.2, -3.8, 2.0], [5.6, 2.0, 3.6], [7.0, 3.0, 5.4]]:
					var e := him + on * float(q[0]) + out * side * float(q[1])
					want.append(Vector3(e.x, maxf(him.y, _ground(e)) + float(q[2]), e.z))
				eye = _swing(eye, _best_eye(want, him, eye), him, 1.0 - exp(-d * 4.2))
			# they go by it at arm's length, not under it
			var off_by := Vector3(eye.x - him.x, 0, eye.z - him.z)
			if off_by.length() < 3.8:
				var way := on.cross(Vector3.UP) * (side if side != 0.0 else 1.0)
				eye += way * ((sqrt(maxf(0.0, 3.8 * 3.8 - pow(off_by.dot(on), 2.0))) - off_by.dot(way)) * (1.0 - exp(-d * 9.0)))
				eye.y = maxf(eye.y, _ground(eye) + 1.2)
			_pose = _see(eye, him + Vector3(0, 1.35, 0))
			beat += d
			if beat > 0.09: beat = 0.0; Fx.of(view).dust(here - on * randf_range(1.0, 4.0), 2.2, 1.0, 1.6, 1.9, 0.0, on * -0.5, 0.45)
		if view == null: return
		for u in parted: if is_instance_valid(u): u.close_lane()
	# they are behind our line and gone by the time the player has his own view back
	var home := 0.95 / v.spd
	var off := func() -> void:
		_each = Callable()
		c.remove(lies)
		king = null
		_plates.erase(n)
		v._lift(n.id)
	get_tree().create_timer(home * 0.55, false).timeout.connect(off)
	await _go_home(home)
	_put_back()
