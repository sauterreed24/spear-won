class_name CamRig
extends Node3D
## The tactics camera: orbits a point on the ground. Mouse: drag to pan, right-drag to turn, wheel to zoom, right-click to cancel.
## Touch: one finger pans, two fingers pinch to zoom and twist to turn. Keys: WASD or arrows pan, Q/E turn.

signal tapped(pos: Vector2)
signal hovered(pos: Vector2)
signal backed_out         ## a right click that didn't turn the view

var cam: Camera3D
var target := Vector3.ZERO
var yaw := 0.0
var pitch := deg_to_rad(52)
var dist := 60.0
var min_dist := 9.0
var max_dist := 110.0
var bounds := Rect2(-10, -10, 100, 60)
var field: Field

var _goal_target := Vector3.ZERO
var _goal_dist := 60.0
var _goal_yaw := 0.0
var _drag := false
var _drag_btn := 0
var _press_pos := Vector2.ZERO
var _moved := 0.0
var _touches: Dictionary = {}
var _pinch_d := 0.0
var _pinch_a := 0.0
var _multi := false
var ease_k := 8.0          ## how fast the view follows its goal; lower for a slow sweep
var enabled := true
var shoulder := Transform3D()     ## somewhere else to look from for a moment (GeneralShow), and how far over there we are
var shoulder_k := 0.0

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 36
	cam.near = 0.5
	cam.far = 1100
	add_child(cam)
	_goal_target = target; _goal_dist = dist; _goal_yaw = yaw

## the whole field. `now` jumps there; otherwise the view draws back to it, keeping its heading
func frame_all(now := true) -> void:
	var c := bounds.get_center()
	_goal_target = Vector3(c.x, 1.0, c.y)
	if now: target = _goal_target
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	# on a tall phone screen, look along the field from the player's side so its long axis runs up the screen
	var across := bounds.size.x
	if aspect < 0.9 and now:
		_goal_yaw = PI / 2
		yaw = _goal_yaw
		across = bounds.size.y
	# far enough that the whole field fits across the screen
	var need := across / (2.0 * tan(deg_to_rad(cam.fov) / 2.0) * aspect) * 1.05
	_goal_dist = clampf(maxf(need, across * 0.6), min_dist, max_dist * (1.6 if aspect < 1 else 1.0))
	if not now: return
	dist = _goal_dist
	_apply()

## put the camera behind `own`, looking over them toward `foe`
func frame_lines(own: Vector3, foe: Vector3, zoom: float) -> void:
	var v := own - foe
	if Vector2(v.x, v.z).length() > 1.0: _goal_yaw = yaw + wrapf(atan2(v.x, v.z) - yaw, -PI, PI)
	look_at_point(own.lerp(foe, clampf(zoom * 0.18 / maxf(v.length(), 1.0), 0.0, 0.5)), zoom)

## go straight to the goal, without the glide
func snap() -> void:
	target = _goal_target; dist = _goal_dist; yaw = _goal_yaw
	_apply()

## the same while something else has the view (`shoulder_k`): only what it will come back to is set down
func snap_under() -> void:
	target = _goal_target; dist = _goal_dist; yaw = _goal_yaw

## find the view, from the side it is seen from now, that has every one of `pts` inside `room` (a part of the screen).
## It becomes the goal; the camera stays where it is. False when they wouldn't all go in, or as soon as it's plain that it
## would take more than `most` to do it
func fit(pts: Array[Vector3], room: Rect2, near := 24.0, far := 90.0, most := INF) -> bool:
	if pts.is_empty() or not cam.is_inside_tree(): return false
	var all_in := false
	var was := [target, dist, yaw, shoulder_k, cam.transform, cam.v_offset]
	shoulder_k = 0.0
	yaw = _goal_yaw
	target = Vector3.ZERO
	for p in pts: target += p / pts.size()
	dist = near
	for turn in 24:
		if dist >= most: all_in = false; break
		_apply()
		var box := Rect2()
		var behind := false
		for i in pts.size():
			if cam.is_position_behind(pts[i]): behind = true; break
			var q := cam.unproject_position(pts[i])
			box = Rect2(q, Vector2.ZERO) if i == 0 else box.expand(q)
		if behind: dist = minf(far, dist * 1.3); continue
		var over := maxf(box.size.x / maxf(room.size.x, 1.0), box.size.y / maxf(room.size.y, 1.0))
		var off := box.get_center() - room.get_center()
		all_in = over <= 1.0 and off.length() < 14.0
		if over <= 1.0 and off.length() < 6.0: break
		if over > 1.0 and dist < far: dist = minf(far, dist * clampf(over, 1.02, 1.5)); continue
		# the ground under the middle of them is moved to the middle of the room
		var a := _flat(box.get_center())
		var z := _flat(room.get_center())
		if a == Vector3.INF or z == Vector3.INF: break
		target += (a - z).limit_length(dist * 0.6)
	_goal_target = target; _goal_dist = dist
	if field: _goal_target.y = maxf(field.height_at(target.x, target.z), Field.WATER_Y)
	target = was[0]; dist = was[1]; yaw = was[2]; shoulder_k = was[3]
	cam.transform = was[4]; cam.v_offset = was[5]
	return all_in

## where on the screen these would be once the view has reached its goal
func seen_from_goal(pts: Array) -> Array[Vector2]:
	var was := [target, dist, yaw, shoulder_k, cam.transform, cam.v_offset]
	shoulder_k = 0.0
	target = _goal_target; dist = _goal_dist; yaw = _goal_yaw
	_apply()
	var out: Array[Vector2] = []
	for p: Vector3 in pts: out.append(cam.unproject_position(p) if not cam.is_position_behind(p) else Vector2(INF, INF))
	target = was[0]; dist = was[1]; yaw = was[2]; shoulder_k = was[3]
	cam.transform = was[4]; cam.v_offset = was[5]
	return out

## where a line from the eye through this spot of the screen meets level ground at the height of the target
func _flat(sp: Vector2) -> Vector3:
	var from := cam.project_ray_origin(sp)
	var dir := cam.project_ray_normal(sp)
	if dir.y > -0.02: return Vector3.INF
	return from + dir * ((target.y - from.y) / dir.y)

func look_at_point(p: Vector3, zoom := -1.0) -> void:
	_goal_target = Vector3(p.x, p.y, p.z)
	if zoom > 0: _goal_dist = zoom

func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * ease_k)
	if enabled:
		var mv := Vector2.ZERO
		if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A): mv.x -= 1
		if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D): mv.x += 1
		if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W): mv.y -= 1
		if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S): mv.y += 1
		if mv != Vector2.ZERO: _pan_world(mv * delta * dist * 0.9)
		if Input.is_key_pressed(KEY_Q): _goal_yaw += delta * 1.6
		if Input.is_key_pressed(KEY_E): _goal_yaw -= delta * 1.6
	target = target.lerp(_goal_target, k)
	dist = lerpf(dist, _goal_dist, k)
	yaw = lerp_angle(yaw, _goal_yaw, k)
	_apply()
	# trees thin out in front of a fight seen close; from the overview there is no one fight to clear. In War the middle of
	# the screen is as often an empty wood, and a wood without its crowns is a black hole: Field._see_men clears what hides men
	RenderingServer.global_shader_parameter_set("focus_pt", _clear_at if _clear_goal == [_goal_target, _goal_dist, _goal_yaw] else target if dist < (24.0 if field and field.war else 42.0) else Vector3(0, -9999, 0))

const STEEP := 16.0          ## degrees
var _clear_at := Vector3.ZERO
var _clear_goal := []
## thin the trees in front of this place instead, until the view is sent anywhere else
func clear_over(p: Vector3) -> void:
	_clear_at = p
	_clear_goal = [_goal_target, _goal_dist, _goal_yaw]

func _apply() -> void:
	# down among the men when close, leaning over the field from further off, and only steep when the whole
	# map is in view, so there is country and a horizon behind the fight at every zoom you play at
	var k := clampf((dist - 10.0) / 85.0, 0.0, 1.0)
	pitch = deg_to_rad(lerpf(19.0, 53.0, pow(k, 0.62)))
	# War is played over a whole island with a dozen companies in a heap, so there the orders are given from higher up:
	# men behind men, and men behind a hill, come out from each other
	if field and field.war: pitch += deg_to_rad(STEEP) * smoothstep(16.0, 32.0, dist) * (1.0 - 0.5 * smoothstep(60.0, 95.0, dist))
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = target + off
	# never dip into a hill
	if field:
		var g := field.height_at(cam.position.x, cam.position.z) + 3.0
		if cam.position.y < g: cam.position.y = g
		# nor look through one: if a shoulder of ground stands between, climb until the target is in sight
		for i in 6:
			var hid := 0.0
			for s in [0.25, 0.45, 0.65, 0.82]:
				var q := cam.position.lerp(target, s)
				hid = maxf(hid, (field.height_at(q.x, q.z) + 0.6 - q.y) / (1.0 - s))
			if hid <= 0.0: break
			cam.position.y += hid * 0.6 + 0.2
	cam.look_at(target + Vector3(0, 1.4 * (1.0 - k), 0), Vector3.UP)
	# the orders lie along the bottom of the screen: from the tactics view, set the fight a little above the middle
	cam.v_offset = -0.055 * dist * smoothstep(14.0, 30.0, dist)
	if shoulder_k > 0.0:
		cam.transform = cam.transform.interpolate_with(shoulder, shoulder_k)
		cam.v_offset *= 1.0 - shoulder_k
	if field: field.set_focus(dist if shoulder_k < 0.5 else 60.0)

func _pan_world(d: Vector2) -> void:
	ease_k = 8.0
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var p := _goal_target + right * d.x - fwd * d.y
	p.x = clampf(p.x, bounds.position.x, bounds.end.x)
	p.z = clampf(p.z, bounds.position.y, bounds.end.y)
	if field: p.y = maxf(field.height_at(p.x, p.z), Field.WATER_Y)
	_goal_target = p

## closer or further; with a screen point, the ground under it stays where it is
func zoom(f: float, at := Vector2.INF) -> void:
	ease_k = 8.0
	var was := _goal_dist
	_goal_dist = clampf(_goal_dist * f, min_dist, max_dist * 1.6)
	if at != Vector2.INF and field and _goal_dist < was:
		var g := ground_at(at)
		if g != Vector3.INF and g.distance_to(_goal_target) < dist * 1.5:
			var p := _goal_target.lerp(g, 1.0 - _goal_dist / was)
			p.x = clampf(p.x, bounds.position.x, bounds.end.x)
			p.z = clampf(p.z, bounds.position.y, bounds.end.y)
			_goal_target = p

func _unhandled_input(ev: InputEvent) -> void:
	if not enabled: return
	if ev is InputEventScreenTouch:
		if ev.pressed: _touches[ev.index] = ev.position
		else: _touches.erase(ev.index)
		if _touches.size() >= 2:
			_multi = true
			var ps: Array = _touches.values()
			_pinch_d = (ps[0] - ps[1]).length()
			_pinch_a = (ps[1] - ps[0]).angle()
		if _touches.is_empty():
			_multi = false
		return
	if ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var ps: Array = _touches.values()
			var dd: float = (ps[0] - ps[1]).length()
			var aa: float = (ps[1] - ps[0]).angle()
			if _pinch_d > 0: zoom(_pinch_d / maxf(dd, 1.0))
			_goal_yaw += wrapf(aa - _pinch_a, -PI, PI)
			_pinch_d = dd; _pinch_a = aa
			_moved = 999
		return
	if ev is InputEventMouseButton:
		# a wheel turned over a list or a page belongs to that, also once it has come to its end
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and _on_a_list(): return
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed: zoom(0.88, ev.position); return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed: zoom(1.13, ev.position); return
		if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if ev.pressed:
				_drag = true; _drag_btn = ev.button_index; _press_pos = ev.position; _moved = 0
			else:
				# a button that went down on a page and took the page away with it comes up out here, and nobody clicked the field
				var was := _drag_btn if _drag else 0
				_drag = false
				if was == MOUSE_BUTTON_LEFT and _moved < 12 and not _multi: tapped.emit(ev.position)
				elif was == MOUSE_BUTTON_RIGHT and _moved < 8 and not _multi: backed_out.emit()
				if _touches.is_empty(): _multi = false
	if ev is InputEventMouseMotion:
		hovered.emit(ev.position)
		if ev.button_mask == 0: _drag = false          # let go over something that kept it to itself
		if not _drag or _multi: return
		_moved += ev.relative.length()
		if _moved < 8: return
		var px := dist / maxf(get_viewport().get_visible_rect().size.y, 1.0) * 1.2
		if _drag_btn == MOUSE_BUTTON_LEFT or _drag_btn == MOUSE_BUTTON_MIDDLE:
			_pan_world(Vector2(-ev.relative.x, -ev.relative.y) * px)
		elif _drag_btn == MOUSE_BUTTON_RIGHT:
			_goal_yaw -= ev.relative.x * 0.008

## a list that has come to its end lets the wheel through, and the map isn't what the player was turning it for
func _on_a_list() -> bool: return get_viewport().gui_get_hovered_control() != null

## world point on the ground under a screen position
func ground_at(sp: Vector2) -> Vector3:
	var from := cam.project_ray_origin(sp)
	var dir := cam.project_ray_normal(sp)
	return field.ray_ground(from, dir)
