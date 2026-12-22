class_name BeastRig
extends RefCounted
## One elephant, chariot or stone-thrower with its crew, drawn by the Crowd. The beast or machine is
## one crowd instance; its crew are soldiers who ride the seats baked with it (crowd.mount), and a
## chariot's team are horses from the cavalry's own set. The company (UnitNode) moves `xf` and calls
## update() every frame; idle(), move(), attack(), hurt(), die() and cheer() pick the clips for
## beast, crew and team together.

var crowd: Crowd
var kit := ""
var h := -1                       ## the beast or machine
var crew: Array[Dictionary] = []  ## {h, seat or off, role, alive}
var team: Array[Dictionary] = []  ## a chariot's horses: {h, off}
var xf := Transform3D()           ## where the beast stands (ground under its centre)
var alive := true
var _clip := "idle"
var _thrown := false
var _moving := false
var _queue: Array = []            ## [time, crew index, clip]: crew work timed to the machine's clip

const ELEPHANTS := ["elephant_afr", "elephant_ind"]
const RIDE_LIFT := Vector3(0, 0.1, 0)

static func is_beast(k: String) -> bool:
	return k in ELEPHANTS or k == "chariot" or k == "engine"

## a rig for `kit`, or null when the kit isn't a beast or its data isn't there
static func make(c: Crowd, k: String, tint: Color, seed: float, group: int, fac: String) -> BeastRig:
	if not is_beast(k) or not Crowd.has_kit(k): return null
	var r := BeastRig.new()
	r.crowd = c
	r.kit = k
	r.h = c.add(k, tint, seed, group)
	var rr := RandomNumberGenerator.new()
	rr.seed = int(seed * 100000.0) + 17
	var mk := func(ck: String) -> int: return c.add(ck, tint, rr.randf(), group)
	match k:
		"elephant_afr", "elephant_ind":
			var man := crew_kit("driver", fac)
			r.crew.append({"h": mk.call(man), "seat": "neck", "role": "mahout", "alive": true})
			if k == "elephant_afr":
				r.crew.append({"h": mk.call(crew_kit("jav", fac)), "seat": "back", "role": "rider", "alive": true})
			else:
				r.crew.append({"h": mk.call(crew_kit("jav", fac)), "seat": "tower_l", "role": "tower", "alive": true})
				r.crew.append({"h": mk.call(crew_kit("pike", fac)), "seat": "tower_r", "role": "tower", "alive": true})
		"chariot":
			var tm: Dictionary = Crowd.sets.chariot.meta.get("team", {"f": 1.75, "x": 0.42})
			for s in [-1.0, 1.0]:
				var hh := c.add("horse_bare", tint, rr.randf(), group)
				r.team.append({"h": hh, "off": Vector3(s * float(tm.x), 0, -float(tm.f))})
			r.crew.append({"h": mk.call(crew_kit("driver", fac)), "seat": "driver", "role": "driver", "alive": true})
			r.crew.append({"h": mk.call(crew_kit("jav", fac)), "seat": "warrior", "role": "warrior", "alive": true})
		"engine":
			# two at the windlass handspikes, a loader by the trough, the aimer at the trigger
			var offs := [Vector3(-0.92, 0, 1.22), Vector3(0.92, 0, 1.22), Vector3(-0.8, 0, -0.05), Vector3(0.78, 0, 0.35)]
			var yaws := [-PI * 0.5, PI * 0.5, -PI * 0.5, PI * 0.5]
			var roles := ["winch", "winch", "loader", "aimer"]
			for i in 4:
				r.crew.append({"h": mk.call(crew_kit("crew", fac)), "off": offs[i], "role": roles[i], "alive": true, "yaw": yaws[i]})
	r.idle()
	return r

## which soldier kit works a beast: crew kits (tools/art/humans.py --crew) when they're built,
## otherwise the nearest soldier kit
static func crew_kit(role: String, fac: String) -> String:
	var want := "crew_%s_%s" % [role, fac]
	if Crowd.has_kit(want): return want
	if Crowd.has_kit("crew_" + role): return "crew_" + role
	match role:
		"jav": return "skirmisher"
		"pike": return "pikeman"
	return "slinger"

func clip_len(clip: String) -> float:
	return Crowd.clip_len(clip, kit)

func _has(k: String, clip: String) -> bool:
	return Crowd._clips_of(k).has(clip)

## the crew clip for a role in a moment of the beast's action
func _crew_clip(role: String, action: String, ck: String) -> String:
	var c := ""
	match role:
		"mahout", "rider":
			c = {"idle": "ride", "move": "ride", "attack": "ride_throw" if role == "rider" else "ride_strike", "hurt": "ride_hit", "cheer": "ride_cheer"}.get(action, "ride")
			if role == "mahout" and action == "attack": c = "ride_goad" if _has(ck, "ride_goad") else "ride"
		"tower":
			c = {"idle": "idle", "move": "idle", "attack": "throw", "hurt": "hit", "cheer": "cheer"}.get(action, "idle")
		"driver":
			c = {"idle": "drive", "move": "drive", "attack": "drive_whip", "hurt": "hit", "cheer": "cheer"}.get(action, "drive")
		"warrior":
			c = {"idle": "ready", "move": "ready", "attack": "throw", "hurt": "hit", "cheer": "cheer"}.get(action, "idle")
		"winch":
			c = {"idle": "crew_idle", "move": "push", "attack": "wind", "hurt": "hit", "cheer": "cheer"}.get(action, "idle")
		"loader":
			c = {"idle": "crew_idle", "move": "push", "attack": "load", "hurt": "hit", "cheer": "cheer"}.get(action, "idle")
		"aimer":
			c = {"idle": "crew_idle", "move": "push", "attack": "release", "hurt": "hit", "cheer": "cheer"}.get(action, "idle")
	if not _has(ck, c):
		# fall back to the soldiers' own clips when the crew set isn't built
		c = {"drive": "idle", "drive_whip": "thrust", "car_ready": "ready", "car_throw": "throw", "crew_idle": "idle_free",
			"push": "march_free", "wind": "idle_free", "load": "idle_free", "release": "idle_free", "ride_goad": "ride"}.get(c, c)
		if not _has(ck, c): c = "idle"
	return c

func _crew_play(action: String, spread := 0.2) -> void:
	_queue.clear()
	_moving = action == "move"
	if kit == "engine" and action == "attack":
		_engine_shot()
		return
	for m in crew:
		if not m.alive: continue
		crowd.play(m.h, _crew_clip(m.role, action, crowd.kit_of(m.h)), randf() * spread, randf() * 2.0 if action in ["idle", "move"] else 0.0)

## the stone-thrower's crew through one shot, timed to the engine's "shoot" clip: the aimer trips the
## trigger, the windlass men wind the slider back, the loader fetches a stone and sets it in the trough
func _engine_shot() -> void:
	var t0 := crowd.now()
	var rel: float = float(Crowd.sets.engine.meta.get("release", 0.32))
	for i in crew.size():
		var m: Dictionary = crew[i]
		if not m.alive: continue
		var ck := crowd.kit_of(m.h)
		match m.role:
			"aimer":
				# Interact reaches the lever about 0.8 s in: start part way so the pull meets the release
				crowd.play(m.h, _has_or(ck, "release", "idle_free"), 0.0, 0.75 - rel)
				_queue.append([t0 + 2.2, i, _has_or(ck, "crew_idle", "idle_free")])
			"winch":
				_queue.append([t0 + 1.2, i, _has_or(ck, "wind", "idle_free")])
				_queue.append([t0 + 2.75, i, _has_or(ck, "crew_idle", "idle_free")])
			"loader":
				_queue.append([t0 + 1.35, i, _has_or(ck, "load", "idle_free")])
				_queue.append([t0 + 3.9, i, _has_or(ck, "crew_idle", "idle_free")])
	_queue.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))

func _has_or(ck: String, clip: String, other: String) -> String:
	return clip if _has(ck, clip) else other

## play a clip of the beast's own by name (for captures); the crew follow with their part in it
func play(clip: String, delay := 0.0, rate := 1.0) -> void:
	if not _has(kit, clip): clip = "idle"
	_clip = clip
	crowd.play(h, clip, delay, 0.0, rate)
	var action: String = {"walk": "move", "charge": "move", "move": "move", "roll": "move", "gallop": "move", "attack": "attack",
		"rear": "attack", "shoot": "attack", "hit": "hurt", "die": "die"}.get(clip, "idle")
	for t in team:
		var hc: String = {"move": "gallop", "attack": "rear", "hurt": "hit", "die": "die"}.get(action, "idle")
		crowd.play(t.h, hc, delay, 0.0, rate if action == "move" else 1.0)
	if action == "die": _throw_crew(delay)
	else: _crew_play(action, 0.0)

func idle() -> void:
	_clip = "idle"
	crowd.play(h, "idle", randf() * 0.3, randf() * 3.0)
	for t in team: crowd.play(t.h, "idle", randf() * 0.3, randf() * 3.0)
	_crew_play("idle")

## speed: metres a second the company covers
func move(on: bool, speed := 0.0) -> void:
	if not on:
		idle()
		return
	var clip := "walk"
	match kit:
		"elephant_afr", "elephant_ind": clip = "charge" if speed > 2.6 else "walk"
		"chariot", "engine": clip = "roll"
	var base := Crowd.speed_of(kit, clip)
	var rate := clampf(speed / maxf(base, 0.1), 0.6, 1.8) if speed > 0.0 and base > 0.0 else 1.0
	if kit == "chariot" or kit == "engine": rate = maxf(speed, 0.2) / maxf(base, 0.1)
	_clip = clip
	crowd.play(h, clip, 0.0, randf() * 0.3, rate)
	if not team.is_empty():
		Crowd.load_saddle()
		var g := "gallop" if speed > 4.5 else ("trot" if speed > 1.9 else "walk")
		var hr := clampf(speed / maxf(float(Crowd.saddle_speed.get(g, 7.0)), 0.1), 0.7, 1.6)
		for t in team: crowd.play(t.h, g, 0.0, randf() * 0.2, hr)
	_crew_play("move", 0.1)

func attack(ranged: bool) -> void:
	var clip := "attack"
	# the African elephant rears and trumpets now and then; a tower elephant keeps its feet (and its crew)
	if kit == "elephant_afr" and randf() < 0.35: clip = "rear"
	if kit == "engine": clip = "shoot"
	_clip = clip
	crowd.play(h, clip, 0.0)
	for t in team: crowd.play(t.h, "rear" if randf() < 0.5 else "idle", randf() * 0.15)
	_crew_play("attack", 0.15)

func hurt() -> void:
	crowd.play(h, "hit", randf() * 0.1)
	for t in team: if randf() < 0.5: crowd.play(t.h, "hit", randf() * 0.15)
	_crew_play("hurt", 0.15)

func cheer() -> void:
	_crew_play("cheer", 0.3)

## the beast goes down; its crew are thrown clear and fall beside it
func die(delay := 0.0) -> void:
	alive = false
	_clip = "die"
	crowd.play(h, "die", delay)
	for t in team: crowd.play(t.h, "die", delay + randf() * 0.2)
	_throw_crew(delay)

func _throw_crew(delay: float) -> void:
	_thrown = true
	var i := 0
	for m in crew:
		if not m.alive: continue
		m.alive = false
		var side: Vector3 = xf.basis.x.normalized() * (-1.6 - 0.6 * i) if kit in ELEPHANTS else xf.basis.x.normalized() * (1.3 * (1 if i % 2 == 0 else -1))
		var p := xf.origin + side + xf.basis.z.normalized() * (0.6 * i - 0.4)
		if UnitNode.field_height.is_valid(): p.y = float(UnitNode.field_height.call(p.x, p.z))
		crowd.place(m.h, Transform3D(xf.basis.orthonormalized() * Basis(Vector3.UP, randf_range(-1.0, 1.0)), p))
		crowd.play(m.h, "die", delay + 0.15 + randf() * 0.3)
		i += 1

## handles to keep as corpses when the company is gone
func handles() -> Array[int]:
	var out: Array[int] = [h]
	for t in team: out.append(t.h)
	for m in crew: out.append(m.h)
	return out

## place the beast at xf and its crew on their seats (every frame: seats move with the gait)
func update(_d: float) -> void:
	while not _queue.is_empty() and crowd.now() >= float(_queue[0][0]):
		var q: Array = _queue.pop_front()
		var m: Dictionary = crew[int(q[1])]
		if m.alive: crowd.play(m.h, q[2])
	crowd.place(h, xf)
	for t in team:
		var p: Vector3 = xf * t.off
		if UnitNode.field_height.is_valid(): p.y = float(UnitNode.field_height.call(p.x, p.z)) + (xf.origin.y - _ground(xf.origin))
		crowd.place(t.h, Transform3D(xf.basis, p))
	if _thrown: return
	var lift := RIDE_LIFT - UnitNode._ride_pelvis()
	for m in crew:
		if not m.alive: continue
		if m.has("seat"):
			var s := crowd.mount(h, m.seat)
			if m.role in ["mahout", "rider"]: crowd.place(m.h, xf * s * Transform3D(Basis(), lift))
			else: crowd.place(m.h, xf * s)
		else:
			var p: Vector3 = xf * m.off
			if UnitNode.field_height.is_valid(): p.y = float(UnitNode.field_height.call(p.x, p.z)) + (xf.origin.y - _ground(xf.origin))
			# working the engine they face it; pushing it they face the way it goes
			var yaw := 0.0 if _moving else float(m.get("yaw", 0.0))
			crowd.place(m.h, Transform3D(xf.basis * Basis(Vector3.UP, yaw), p))

func _ground(p: Vector3) -> float:
	return float(UnitNode.field_height.call(p.x, p.z)) if UnitNode.field_height.is_valid() else p.y
