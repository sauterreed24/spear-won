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

var view: BattleView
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
var _bars: CanvasLayer
var _band: Array[ColorRect] = []
var _late: Array = []             ## events that wait until the camera is home
var _music := ""
var _t := 0.0

static func quick(v: BattleView) -> bool:
	return DisplayServer.get_name() == "headless" or v.preview or v._hurried or v.hud == null or v.hud.auto

## everything here that a battle doesn't draw from its first minute, drawn once behind the curtain: call it from the
## battle view's warm_up with its stage
static func warm(stage: Node3D, at: Vector3) -> void:
	var s := SpearNode.make()
	stage.add_child(s)
	s.global_position = at - Vector3(0, 3, 0)
	var l := Lids.new()
	stage.add_child(l)
	stage.add_child(reins(at, Vector3.FORWARD))
	l.openness = 1.0

## `charge` is the king_charge event and `after` everything from there to king_done
static func play(v: BattleView, charge: Dictionary, after: Array) -> void:
	var n: UnitNode = v.nodes.get(int(charge.id))
	var way := _road(v, charge)
	if n == null or way.size() < 2 or quick(v):
		if n: n.position = way[-1]; n.set_facing(int(charge.facing), true)
		for e: Dictionary in after:
			if e.e == "king_hit": _struck(v, e, false)
			elif e.e != "king_done": await v._play_one(e)
		return
	var show := KingCharge.new()
	v.add_child(show)
	await show._run(v, n, charge, after, way)
	if is_instance_valid(show): show.queue_free()

static func _road(v: BattleView, charge: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Array in charge.path:
		var c := v.b.map.hex_at(int(p[0]), int(p[1]))
		if c: out.append(v.field.cell_pos(c))
	return out

## one company takes the blow: the number over it, and its strength
static func _struck(v: BattleView, e: Dictionary, shown := true) -> void:
	var d: UnitNode = v.nodes.get(int(e.id))
	if not d: return
	v._pop(d.position + Vector3(0, 2.3 if shown else 3.4, 0), "-%d" % int(e.dmg), UIKit.GOLD, 1.9 if shown else 1.3)
	if not shown: d.set_hp(float(e.hp))

# ------------------------------------------------------------------ setting up and putting back

func _begin(v: BattleView, n: UnitNode) -> void:
	name = "KingCharge"
	process_priority = 50          # after the men and the rig have moved
	view = v; king = n
	var rig := v.rig
	cam = rig.cam
	_was = {"on": rig.enabled, "dist": rig.dist, "fov": cam.fov, "near": cam.near, "v": cam.v_offset, "h": cam.h_offset}
	_home = cam.global_transform
	rig.enabled = false
	rig.set_process(false)
	rig._drag = false
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if is_instance_valid(u): _plates[u] = [u.ring.transparency, u.bar_bg.transparency]
	for l in v._badges: if is_instance_valid(l): l.visible = false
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
	for bus in ["Ambience", "Music"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0: AudioServer.set_bus_volume_db(i, -30.0 if on and bus == "Ambience" else 0.0)

func _put_back() -> void:
	if view == null: return
	var v := view
	view = null
	Engine.time_scale = 1.0
	_hush(false)
	if not is_instance_valid(v) or not v.is_inside_tree(): return
	v.rig.dist = _was.dist
	v.rig.enabled = _was.on
	v.rig.set_process(true)
	cam.fov = _was.fov; cam.near = _was.near; cam.v_offset = _was.v; cam.h_offset = _was.h
	v.hud.modulate.a = 1.0
	_bare_hud(v, false)
	for l in v._badges: if is_instance_valid(l): l.visible = true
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
	if not _own:
		_pose = _stand(_stop)
	var x := _home.interpolate_with(_pose, _w)
	if _w >= 1.0: x = _pose
	# over the ground, always, and it's where the lens really is that counts: v_offset slides it down from the origin
	var lens := x.origin + x.basis.y * cam.v_offset
	x.origin.y += maxf(0.0, float(view._height.call(lens.x, lens.z)) + 0.85 - lens.y)
	cam.global_transform = x
	view.field.set_focus(view.rig.dist)
	RenderingServer.global_shader_parameter_set("focus_pt", _at.origin if view.rig.dist < 42.0 else Vector3(0, -9999, 0))

## the king himself: the first of his men
func _man() -> Dictionary: return king.men[0] if king.men.size() and king.men[0].alive else {}

func _follow_king(k := 1.0) -> void:
	var m := _man()
	var p: Vector3 = king.man_pos(m) if m.size() else king.position
	p.y = float(view._height.call(p.x, p.z))
	_at.origin = _at.origin.lerp(p, k)

func _stand(s: float) -> Transform3D:
	var i := clampi(int(s), 0, STOPS.size() - 1)
	var f := clampf(s - i, 0.0, 1.0)
	var get_stop := func(j: int) -> Array: return STOPS[clampi(j, 0, STOPS.size() - 1)]
	var a: Array = get_stop.call(i); var b: Array = get_stop.call(i + 1)
	var pre: Array = get_stop.call(i - 1); var post: Array = get_stop.call(i + 2)
	var from: Vector3 = (a[0] as Vector3).cubic_interpolate(b[0], pre[0], post[0], f)
	var to: Vector3 = (a[1] as Vector3).cubic_interpolate(b[1], pre[1], post[1], f)
	from.x *= _side; to.x *= _side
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

## the side with fewer companies in the camera's way, the player's own side when it makes no odds
func _pick_side(way: Array[Vector3], ahead: Vector3, hits: Array) -> float:
	var right := ahead.cross(Vector3.UP)
	var bias := 0.4 if right.dot(_home.origin - way[0]) > 0.0 else -0.4
	for id: int in view.nodes:
		var u: UnitNode = view.nodes[id]
		if u == king or id in hits or not is_instance_valid(u): continue
		var q := u.position - way[0]
		var along := q.dot(ahead); var lat := q.dot(right)
		if along < -3.0 or along > way[0].distance_to(way[-1]) + 6.0 or absf(lat) > 5.5 or absf(lat) < 1.0: continue
		bias -= signf(lat)
	return 1.0 if bias >= 0.0 else -1.0

# ------------------------------------------------------------------ the charge

func _run(v: BattleView, n: UnitNode, charge: Dictionary, after: Array, way: Array[Vector3]) -> void:
	_begin(v, n)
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
	_side = _pick_side(way, ahead, charge.hits)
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
	tw.tween_property(self, "_w", 1.0, 1.3 / pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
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
		if i > 0 and n.men[i].alive: n.crowd.play(n.men[i].hh, "walk", randf() * 0.3)
	await _pause(0.75 / pace)
	if view == null: return
	n.couch(true, 0.5)
	Audio.sfx("king_charge")
	await _pause((HOLD - 0.75) / pace)
	if view == null: return

	# ---- through them
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if u == n or not is_instance_valid(u) or u.info.side != "A": continue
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
		_stop = move_toward(_stop, 1.0 * smoothstep(0.0, 0.22, k) + smoothstep(0.2, 0.62, k) + smoothstep(0.6, 1.0, k), d * 5.0)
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
	n.position = to
	n.march(0.0)
	n.anim_cheer()
	for m in n.men: if m.alive and m.role != Regalia.STANDARD: n.crowd.play(m.h, "ride_cheer", randf() * 0.4)
	for u: UnitNode in v.nodes.values(): if is_instance_valid(u) and u.info.side == "A" and u != n: u.close_lane()
	if last:
		await _eighth(n, ahead)
		return
	var h := _man()
	if h.size():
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
	_put_back()
	for e: Dictionary in _late: await v._play_one(e)

func _ground(p: Vector3) -> float: return maxf(view.field.height_at(p.x, p.z), Field.WATER_Y)

## he reaches a company
func _through(x: Dictionary, p: Vector3, ahead: Vector3, mps: float, nth: int) -> void:
	var v := view
	var d: UnitNode = x.get("node")
	if d == null or not is_instance_valid(d): return
	var e: Dictionary = x.hit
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
	if h.size(): king.crowd.play(h.h, "ride_strike", 0.0, 0.3, 1.1)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if view and is_instance_valid(king) and h.size(): king.crowd.play(h.h, "ride_strike", 0.0, 0.47, 0.05))
	if e.size(): _struck(v, e)
	_blow((0.5 if nth == 0 else 0.3) / v.spd)
	for q: Dictionary in x.evs: v._play_one(q)

func _go_home(t: float) -> void:
	# the rig knows where the player's view is, from the distance it was at
	var keep: float = _was.dist
	view.rig.dist = keep
	view.rig._apply()
	_home = cam.global_transform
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
	await tw.finished

# ------------------------------------------------------------------ the eighth

static var stand_in := {}            ## words for the picture-taking tools while the story has none
static func _lines(what: String, hero: String) -> Array:
	var s: GDScript = load("res://rules/story.gd")
	for m in s.get_script_method_list(): if m.name == what: return s.call(what, hero)
	return stand_in.get(what, [])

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
	king_m.to = (king_m.at as Vector3) + ahead * 3.4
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
	var red := Color("#8a2a3c")
	var hh := c.add("horse", red, 0.02, -8)
	var rider := c.add("hero_mac", red, 0.3, -8)
	c.play(hh, "walk", 0.0, 0.0, 1.5)
	c.play(rider, "ride", 0.0, 0.0)
	var m0 := _man()
	var base: Vector3 = n.man_pos(m0)
	var far := base + side * 5.2 + ahead * 6.4
	var by := base + side * 1.3 + ahead * 2.2
	var lift := Vector3(0, 0.1, 0) - UnitNode._ride_pelvis()
	var ride := {"k": 0.0, "lean": 0.0}
	var seat := func() -> void:
		if not is_instance_valid(c) or not c.is_inside_tree(): return
		var p := far.lerp(by, ride.k)
		p.y = _ground(p)
		var way := (by - far).normalized().slerp((base + ahead * 0.9 - by).normalized(), smoothstep(0.55, 1.0, ride.k))
		var hx := Transform3D(Basis.looking_at(Vector3(way.x, 0, way.z), Vector3.UP), p)
		c.place(hh, hx)
		var sit := hx * c.seat(hh)
		c.place(rider, sit * Transform3D(Basis(Vector3.RIGHT, -0.2 * float(ride.lean)), Vector3(0, 0.0, -0.1 * float(ride.lean))) * Transform3D(Basis(), lift))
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
static func fallen(v: BattleView, _ev: Dictionary) -> void:
	if quick(v) or v.crowd == null: return
	var show := KingCharge.new()
	v.add_child(show)
	await show._riderless(v)
	if is_instance_valid(show): show.queue_free()

func _riderless(v: BattleView) -> void:
	var dead: Unit = null
	for u in v.b.units: if u.king: dead = u
	var ours: Array = v.b.side_units("A").filter(func(u: Unit) -> bool: return v.nodes.has(u.id) and not u.king)
	var foes: Array = v.b.side_units("B")
	if dead == null or ours.is_empty(): return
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
	for u: Unit in ours:
		var p: Vector3 = v.nodes[u.id].position + front * 3.6
		# companies behind the first line see it over the shoulders of those in front
		if spots.size() > 1 and (p - spots[-1]).dot(along) < 2.5:
			if p.dot(front) > spots[-1].dot(front): spots[-1] = p
			continue
		spots.append(p)
	spots.append(spots[-1] + along * 13.0 - front * 2.0)
	for i in spots.size():
		var h := (spots[mini(i + 1, spots.size() - 1)] - spots[maxi(i - 1, 0)]) / 5.0
		road.add_point(spots[i], -h, h)
	_begin(v, null)
	# their plates stay: the bars are part of what it does to them
	_plates.clear()
	var c := v.crowd
	var hh := c.add("horse_king", UnitNode.TYRIAN, UnitNode.GREY, -9)
	c.play(hh, "gallop", 0.0, 0.0, 1.15)
	_own = true
	var whole := road.get_baked_length()
	var mps := clampf(whole / 5.2, 9.0, 15.0) * v.spd
	var gone := 0.0
	var seen := {}
	cam.near = 0.2
	var eye := from + front * 9.0 + Vector3(0, 5, 0)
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
		eye = eye.lerp(p + front * 6.6 + along * 3.2 + Vector3(0, 1.9, 0), 1.0 - exp(-d * 5.0))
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
