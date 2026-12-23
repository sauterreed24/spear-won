class_name PieceFilm
extends KingCharge
## A few seconds of film out on the field for the set pieces (PieceB): the camera leaves the player's view, goes where
## it is sent, and comes back to it. Everything about holding the world still and putting it right again, the black bars,
## the click that hurries it along and the way home, is the king's charge's own.

var eye := Vector3.ZERO           ## where the camera is and what it looks at
var look := Vector3.ZERO
var pace := 1.0
var also := Callable()             ## what the men of the film do, every frame
var _jolt := 0.0
var _way: Tween

static func open(v: BattleView) -> PieceFilm:
	var f := PieceFilm.new()
	v.add_child(f)
	f._begin(v, null)
	f.name = "PieceFilm"
	f._own = true
	f.pace = maxf(v.spd, 0.1)
	v._no_marks()
	v.field.clear_marks()
	if v.feats: v.feats.quiet()
	f._each = f._aim
	return f

## is the player still watching? (the battle can be left in the middle of it)
func on() -> bool: return view != null and is_inside_tree()

func _process(d: float) -> void:
	super(d)
	# stone in front of the lens is cut away for a player looking down on his men. Down here a wall is a wall
	if on() and _w > 0.35: RenderingServer.global_shader_parameter_set("focus_pt", Vector3(0, -30000, 0))

func _aim() -> void:
	if also.is_valid(): also.call()
	_jolt = maxf(0.0, _jolt - get_process_delta_time() * 1.8)
	# a hand held camera is never quite still
	var drift := Vector3(sin(_t * 1.1), sin(_t * 1.7 + 1.0) * 0.6, cos(_t * 0.9)) * 0.035
	var knock := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 2.0), sin(_t * 67.0 + 4.0)) * 0.22 * _jolt * _jolt
	_at.origin = look
	_pose = _see(eye + drift + knock, look + knock * 0.5)

func jolt(k: float) -> void: _jolt = minf(1.0, maxf(_jolt, k))

## straight there, with no journey between
func cut(from: Vector3, to: Vector3, fov := 44.0) -> void:
	if not on(): return
	if _way: _way.kill()
	eye = from; look = to
	_w = 1.0
	cam.fov = fov; cam.v_offset = 0.0; cam.h_offset = 0.0
	cam.near = 0.2
	view.rig.dist = clampf(from.distance_to(to), 8.0, 40.0)
	_aim()

## down from the player's view to there
func go_in(from: Vector3, to: Vector3, sec: float, fov := 44.0) -> void:
	eye = from; look = to
	_aim()
	cam.near = 0.2
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_w", 1.0, sec / pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(view.rig, "dist", clampf(from.distance_to(to), 8.0, 40.0), sec / pace)
	tw.tween_property(cam, "fov", fov, sec / pace)
	tw.tween_property(cam, "v_offset", 0.0, sec * 0.8 / pace)
	await rest(sec)

## and from where it is to somewhere else
func move(from: Vector3, to: Vector3, sec: float) -> void:
	if not on(): return
	if _way: _way.kill()
	_way = create_tween().set_parallel()
	_way.tween_property(self, "eye", from, sec / pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_way.tween_property(self, "look", to, sec / pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func rest(sec: float) -> void: await _pause(sec / pace)

func slow(sec: float) -> void: _blow(sec)

## the player has his own view back, and then the film is gone
func close(sec := 0.9) -> void:
	if not on(): return
	if _way: _way.kill()
	await _go_home(sec / pace)
	_put_back()
	queue_free()

## the best of these places to see `at` from: nothing in the way, no tree in the lens
func clear_eye(from: Array[Vector3], at: Vector3) -> Vector3:
	_stone = _stone_near(at)
	var out := _best_eye(from, at)
	_stone = []
	return out

## a place to stand in a narrow street: all round `at`, near and far, low and up on the roofs, wherever the most of what
## has to be seen can be. With `side` it would sooner stand on that side of him
func pick(at: Vector3, seen: Array[Vector3], radii: Array, highs: Array, side := Vector3.ZERO) -> Vector3:
	_stone = _stone_near(at)
	var best := ground(at + Vector3(0, 0, 6), 6.0)
	var least := 1e9
	for a in 16:
		var out := Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0))
		for r: float in radii: for h: float in highs:
			var p := ground(at + out * r, h)
			var s := _bad(p, at, false) * 0.4 + (h - float(highs[0])) * 0.09
			if side != Vector3.ZERO: s += 0.8 * (1.0 - out.dot(side))
			for x in seen: if _shut(_stone, x, p): s += 1.5
			if s < least: least = s; best = p
	_stone = []
	return best

func ground(p: Vector3, up := 0.0) -> Vector3: return Vector3(p.x, _ground(p) + up, p.z)
