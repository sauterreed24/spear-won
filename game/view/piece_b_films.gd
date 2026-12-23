class_name PieceBFilms
extends RefCounted
## What is seen when the climbers go up, come over, wave their linen and open the gate, when the stones come in from the
## ships, when an elephant turns on its own side, and when the king jumps down inside Carthage. Each is a few seconds
## out on the field through PieceFilm, over the real ground and the real companies. PieceB calls play().

const UP := Vector3.UP
const CLIMB := 1.35             ## metres a second, on a rope

static func play(p: PieceB, e: Dictionary) -> bool:
	match "%s %s" % [e.e, e.get("what", "")]:
		"climb sent": await _sent(p, e)
		"climb up": await _up(p, e)
		"climb flags": await _flags(p, e)
		"climb gate": await _gate(p, e)
		"volley mark": _marked(p, e)
		"volley fall": await _volley(p, e)
		"bolt ": await _bolt(p, e)
		"leap in": await _leap(p, e)
		"leap reached": await _reached(p, e)
		_: return false
	return true

static func _smaller() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -30, 0))
static func _face(dir: Vector3, at: Vector3, s := 1.0) -> Transform3D:
	dir.y = 0
	if dir.length() < 0.01: dir = Vector3.FORWARD
	return Transform3D(Basis.looking_at(dir.normalized(), UP).scaled(Vector3.ONE * s), at)

# ------------------------------------------------------------------ the ropes

## a man of theirs without his shield, for as long as the film lasts
static func _man(p: PieceB, i: int) -> Dictionary:
	var kit := "crew_crew" if Crowd.has_kit("crew_crew") else "slinger"
	var h := p.v.crowd.add(kit, UnitNode.CLOTH.mac, fmod(0.13 + i * 0.27, 1.0), PieceB.PEOPLE)
	return {"h": h, "clip": "", "s": 0.95 + 0.04 * (i % 3), "dead": false}

static func _does(p: PieceB, m: Dictionary, clip: String, rate := 1.0, phase := 0.0) -> void:
	if m.clip == clip: return
	m.clip = clip
	p.v.crowd.play(m.h, clip, 0.0, phase, rate)

## arms out before him, one foot after the other: at a gate, up a rope, or bent low along a wall
static func _walk(p: PieceB, m: Dictionary) -> String: return "push" if Crowd._clips_of(p.v.crowd.kit_of(m.h)).has("push") else "march_free"

## hand over hand with his feet on the stones, leaning out from the wall
static func _hang(p: PieceB, m: Dictionary, r: Dictionary, y: float, sway := 0.0) -> void:
	var foot: Vector3 = r.foot; var top: Vector3 = r.top
	var out: Vector3 = r.out; var along: Vector3 = r.along
	var face: Vector3 = foot.lerp(top, clampf(y / maxf(top.y - foot.y, 1.0), 0.0, 1.0)) + out * 0.08
	var lean := (UP * 0.84 + out * 0.54 + along * sway * 0.12).normalized()
	var back := (out - lean * out.dot(lean)).normalized()          # his back is to the open air
	var x := lean.cross(back).normalized()
	p.v.crowd.place(m.h, Transform3D(Basis(x, lean, back).scaled(Vector3.ONE * float(m.s)), face + along * 0.08 * sway))

static func _sent(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	v._lift(int(e.id))
	p.hang_ropes()
	if p.ropes.is_empty(): return
	var r: Dictionary = p.ropes[p.ropes.size() / 2]
	var out: Vector3 = r.out; var along: Vector3 = r.along
	var foot: Vector3 = r.foot; var top: Vector3 = r.top
	var tall := top.y - foot.y
	p._ropes.scale = Vector3.ONE
	var f := PieceFilm.open(v)
	var away := _nobody_near(f, foot)
	var men: Array = []
	for i in 10:
		var m := _man(p, i)
		m.rope = p.ropes[i % p.ropes.size()]
		m.wait = 0.2 + (i / p.ropes.size()) * 1.5 + 0.35 * (i % 3)
		m.y = 0.0
		var a := i * 2.4
		m.from = f.ground((m.rope.foot as Vector3) + out * (1.9 + 0.6 * (i / 3)) - along * (0.7 * sin(a) + 0.12 * i))
		men.append(m)
	var clock := {"t": 0.0}
	var act := func() -> void:
		clock.t += f.get_process_delta_time() * f.pace
		var t: float = clock.t
		for m: Dictionary in men:
			var foot_at: Vector3 = m.rope.foot
			var gone := t - float(m.wait) - 0.5
			if gone < 0.0:
				# at the bottom, waiting for his turn, then the last steps to the wall
				var k := smoothstep(-0.9, 0.0, gone)
				var to: Vector3 = foot_at + (m.rope.out as Vector3) * 0.5
				_does(p, m, _walk(p, m) if k > 0.0 and k < 1.0 else "idle_free", 1.4)
				v.crowd.place(m.h, _face(foot_at - m.from, f.ground((m.from as Vector3).lerp(to, k)), m.s))
				continue
			_does(p, m, _walk(p, m), 1.5, randf())
			# in pulls, and not smoothly
			m.y = minf(gone * CLIMB + 0.16 * sin(gone * 5.0), tall + 0.1)
			if m.y >= tall: v.crowd.place(m.h, _smaller()); continue
			_hang(p, m, m.rope, m.y, sin(t * 1.7 + float(m.wait) * 3.0))
	f.also = act
	Audio.sfx("rope", foot, 2.0)
	var low := f.ground(foot + out * 8.0 + along * 6.6, 1.5)
	await f.go_in(low, foot + UP * 2.4, 1.3, 46.0)
	if not f.on(): return
	f.move(low + UP * 1.2 - along * 1.2 - out * 0.8, foot + UP * 4.6, 2.2)
	await f.rest(1.9)
	if not f.on(): return
	Audio.sfx("rope", top, 0.0)
	# from the parapet, down the face of it, with the dark town behind
	f.move(top + out * 3.6 + along * 3.4 + UP * 2.2, foot.lerp(top, 0.55) - out * 0.3, 1.5)
	await f.rest(1.7)
	await f.close(0.9)
	for n: UnitNode in away: if is_instance_valid(n): n.visible = true
	for m: Dictionary in men: v.crowd.remove(m.h)

## his men who stand under that stretch of wall by day are kept out of the picture: nobody saw them go up
static func _nobody_near(f: PieceFilm, at: Vector3) -> Array:
	var gone := []
	for n: UnitNode in f.view.nodes.values():
		if n.info.side != "B" or n.riders or n.beasts or n.position.distance_to(at) > 13.0: continue
		gone.append(n)
		n.visible = false
		for m: Dictionary in n.men: if m.alive and m.has("h"): f._unseen.append([n, m])
	return gone

static func _up(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var here := v.field.cell_pos(v.b.map.hex_at(int(e.q), int(e.r)))
	p.hang_ropes()
	var men: Array = []
	var f := PieceFilm.open(v)
	if p.ropes.size():
		var r: Dictionary = p.ropes[p.ropes.size() / 2]
		var out: Vector3 = r.out; var along: Vector3 = r.along
		var foot: Vector3 = r.foot; var top: Vector3 = r.top
		var tall := top.y - foot.y
		for i in 7:
			var m := _man(p, i)
			m.rope = p.ropes[i % p.ropes.size()]
			m.y = tall - 0.5 - (i / p.ropes.size()) * 1.9 - 0.45 * (i % 3)
			m.over = 0.0
			men.append(m)
		# the one who doesn't get there: on the middle rope, a little below the lip
		var loser: Dictionary = men[4]
		loser.rope = r; loser.y = tall - 2.6
		men[3].y = tall - 4.0          # room between them on one rope
		men[5].y = tall - 5.5
		var clock := {"t": 0.0, "down": 0.0}
		f.also = func() -> void:
			var d := f.get_process_delta_time() * f.pace
			clock.t += d
			for m: Dictionary in men:
				if m == loser and clock.t > 1.75:
					clock.down += d
					var t: float = clock.down
					_does(p, m, "die", 0.7)
					var q: Vector3 = foot.lerp(top, (tall - 2.6 + 0.8) / tall) + out * (0.5 + 1.5 * t) - UP * 4.9 * t * t
					var g := f.ground(q)
					if q.y <= g.y:
						q.y = g.y
						if not m.dead: m.dead = true; Audio.sfx("body", q, 0.0); Fx.of(v).dust(q, 8.0, 0.8, 1.3, 1.4); f.jolt(0.35)
					var tip := clampf(t * 1.2, 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.2, t))
					v.crowd.place(m.h, Transform3D(Basis(along, -1.4 * tip) * Basis.looking_at(-out, UP), q))
					continue
				_does(p, m, _walk(p, m), 1.5, randf())
				m.y += d * CLIMB * (0.8 + 0.3 * sin(clock.t * 5.0 + m.h))
				if m.y < tall: _hang(p, m, m.rope, m.y, sin(clock.t * 2.0 + m.h)); continue
				# over the edge and away along the walk, bent low
				m.over += d
				var lip: Vector3 = (m.rope.top as Vector3)
				var walk: Vector3 = m.rope.walk
				if m.over < 0.55: v.crowd.place(m.h, Transform3D(Basis(along, 0.35 * sin(m.over / 0.55 * PI)) * Basis.looking_at(-(m.rope.out as Vector3), UP), lip.lerp(walk, m.over / 0.55) + UP * 0.35 * sin(m.over / 0.55 * PI)))
				else:
					_does(p, m, _walk(p, m), 2.0)
					var on: Vector3 = along * (m.over - 0.55) * 2.6
					v.crowd.place(m.h, _face(along, walk + on, m.s) * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3.ZERO) if m.over < 2.4 else _smaller())
		Audio.sfx("rope", top, 0.0)
		await f.go_in(top + out * 6.4 + along * 4.8 + UP * 0.9, top - UP * 1.9, 1.2, 50.0)
		if not f.on(): v._spawn(e, false); return
		await f.rest(0.35)
		Audio.sfx("knock_loose", top, 0.0)
		f.move(top + out * 5.8 + along * 4.0 + UP * 1.5, top - UP * 1.0, 2.0)
		await f.rest(1.9)
	if not f.on(): v._spawn(e, false); return
	# and down among the houses, forming up in the dark
	var n := v._spawn(e, false)
	var bar: Array = [n.ring, n.bar_bg]
	for x: MeshInstance3D in bar: x.transparency = 1.0
	f._plates[n] = [0.0, 0.0]
	n.anim_settle()
	var eyes: Array[Vector3] = []
	for a in 8: eyes.append(f.ground(here + Vector3(sin(a * PI / 4.0), 0, cos(a * PI / 4.0)) * 6.5, 2.6))
	var eye := f.clear_eye(eyes, here)
	f.cut(eye + UP * 0.8, here + UP * 1.0, 48.0)
	f.move(eye, here + UP * 1.2, 1.8)
	await f.rest(1.7)
	await f.close(0.9)
	for m: Dictionary in men: v.crowd.remove(m.h)
	v.hud.banner("Over the wall", "%s lost %d on the ropes. Nobody has seen them" % [e.name, int(e.lost)], "gold")
	await v.wait(1.1)

static func _flags(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var c: Cell = v.b.map.cells[int(e.i)]
	var here := v.field.cell_pos(c)
	var n: UnitNode = v.nodes.get(int(e.id))
	p.raise_linen(c)
	var f := PieceFilm.open(v)
	var men: Array = []
	for i in p.roofs.size():
		var m := _man(p, i)
		v.crowd.place(m.h, _face(v._centre("B") - p.roofs[i], p.roofs[i] + Vector3(0.45, 0, 0.1)))
		_does(p, m, "cheer", 1.0, randf())
		men.append(m)
	var first: Vector3 = p.roofs[0]
	p.linen.scale = Vector3(1, 0.02, 1)
	var foe := v._centre("B") - here
	foe.y = 0
	foe = foe.normalized() if foe.length() > 1.0 else Vector3.BACK
	var side := foe.cross(UP)
	await f.go_in(first + side * 7.5 + foe * 3.0 + UP * 1.6, first + UP * 1.8, 1.1, 46.0)
	if not f.on(): return
	Audio.sfx("linen", first, 3.0)
	if n: n.anim_cheer()
	# up they go
	var base := first.y - 2.0
	var tw := f.create_tween()
	tw.tween_method(func(k: float) -> void:
		p.linen.scale = Vector3(1, k, 1)
		p.linen.position.y = base * (1.0 - k), 0.02, 1.0, 0.5 / f.pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await f.rest(0.9)
	if not f.on(): p.linen.scale = Vector3.ONE; p.linen.position.y = 0.0; return
	Audio.sfx("horn", first, -4.0)
	# back and up over the town, and every company of his turns round to look
	for u in v.b.side_units("B"):
		var x: UnitNode = v.nodes.get(u.id)
		if x and x.position.distance_to(here) < 60.0: _turn_to(v, x, here, 0.45 + randf() * 0.5)
	f.move(first - foe * 9.0 + side * 6.0 + UP * 9.5, first + foe * 7.0 - UP * 1.0, 1.9)
	await f.rest(1.0)
	if f.on(): Audio.sfx("linen", first, 0.0)
	await f.rest(1.7)
	p.linen.scale = Vector3.ONE; p.linen.position.y = 0.0
	await f.close(1.0)
	for m: Dictionary in men: v.crowd.remove(m.h)
	v.hud.banner("Linen on the roofs", "The whole garrison has seen it", "gold")
	await v.wait(1.1)

static func _turn_to(v: BattleView, n: UnitNode, to: Vector3, sec: float) -> void:
	var way := to - n.position
	if Vector2(way.x, way.z).length() < 0.5: return
	var ang := atan2(way.x, way.z) + PI
	n.create_tween().tween_property(n.body, "rotation:y", n.body.rotation.y + wrapf(ang - n.body.rotation.y, -PI, PI), sec / maxf(v.spd, 0.1)).set_trans(Tween.TRANS_SINE)

static func _gate(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	p.opened = int(e.i)
	var n: UnitNode = v.nodes.get(int(e.id))
	if v.field.built == null or not v.field.built.gates.has(p.opened): return
	var g: Dictionary = v.field.built.gates[p.opened]
	var node: Node3D = g.node
	var out := node.global_basis.z.normalized()
	var along := node.global_basis.x.normalized()
	var at := node.global_position
	var f := PieceFilm.open(v)
	var men: Array = []
	for i in 5:
		var m := _man(p, i)
		m.x = (i - 2) * 0.62 + 0.1 * sin(i * 5.0)
		men.append(m)
	var clock := {"k": 0.0}
	f.also = func() -> void:
		for i in men.size():
			var m: Dictionary = men[i]
			# two at each leaf put their shoulders to it as it goes; the one in the middle comes out through the arch
			var k: float = clock.k
			var z: float = lerpf(-1.0, -2.9, k) if i != 2 else lerpf(-3.2, 2.6, smoothstep(0.45, 1.0, k))
			var x: float = float(m.x) * (1.0 + (0.45 * k if i != 2 else 0.0))
			var q := f.ground(at + along * x + out * z)
			_does(p, m, _walk(p, m) if k > 0.0 and k < 1.0 else "cheer" if k >= 1.0 else "idle_free", 1.2)
			v.crowd.place(m.h, _face(out if i == 2 or k >= 1.0 else -out, q, m.s))
	await f.go_in(f.ground(at + out * 10.5 + along * 3.2, 1.9), at + UP * 2.0, 1.3, 42.0)
	if not f.on(): p.keep_open(); return
	Audio.sfx("bars", at, 4.0)
	await f.rest(0.75)
	if not f.on(): p.keep_open(); return
	Fx.of(v).dust(f.ground(at + out * 0.8), 10.0, 2.0, 1.2, 1.8)
	var tw := f.create_tween().set_parallel()
	tw.tween_method(func(k: float) -> void: p.swing(k); clock.k = k, 0.0, 1.0, 1.9 / f.pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	f.move(f.ground(at + out * 7.0 + along * 1.0, 1.8), at - out * 5.0 + UP * 1.7, 2.6)
	await f.rest(2.0)
	if f.on():
		Audio.sfx("horn", at, -3.0)
		if n: n.anim_cheer(); v._settle_later(n, 1.6)
		for u in v.b.side_units("A"):
			var x: UnitNode = v.nodes.get(u.id)
			if x and x != n and not u.routed: x.anim_cheer(); v._settle_later(x, 2.0)
	await f.rest(1.0)
	p.keep_open()
	await f.close(0.9)
	for m: Dictionary in men: v.crowd.remove(m.h)
	v.hud.banner("The bars are off", "%s opened the gate from inside" % v.b.unit_by_id(int(e.id)).name, "gold")
	await v.wait(0.9)

# ------------------------------------------------------------------ the ships

static func _marked(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var c: Cell = v.b.map.cells[int(e.i)]
	p.aim_engines()
	v._ripple(v.field.cell_pos(c), HexMap.HW * 1.5)
	Audio.sfx("order")

static func _stone(p: PieceB, from: Vector3, to: Vector3, sec: float, arc: float, wait: float, big: float, land: Callable) -> void:
	var v := p.v
	var rock := MeshInstance3D.new()
	if _ball == null: _ball = SphereMesh.new(); _ball.radius = 0.24; _ball.height = 0.42; _ball.radial_segments = 8; _ball.rings = 5
	rock.mesh = _ball
	rock.material_override = UnitNode.mat(Color("#8a8276"), false, 0.95)
	rock.visible = false
	v.add_child(rock)
	var tw := rock.create_tween()
	tw.tween_interval(maxf(0.001, wait))
	tw.tween_method(func(k: float) -> void:
		rock.visible = true
		rock.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * arc, 0)
		rock.transform.basis = Basis.from_euler(Vector3(k * 9.0, k * 4.0, 0)).scaled(Vector3.ONE * big), 0.0, 1.0, sec)
	tw.tween_callback(func() -> void:
		land.call(to)
		rock.queue_free())
static var _ball: SphereMesh

static func _volley(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var c: Cell = v.b.map.cells[int(e.i)]
	var at := v.field.cell_pos(c)
	var first := not p.volleyed
	p.volleyed = true
	v.field.clear_marks("feat")
	for x in p.engines: x.to = at
	var sea := (p.engines[0].rig as BeastRig).xf.origin if p.engines.size() else at + Vector3(0, 0, 40)
	var in_from := at - sea
	in_from.y = 0
	in_from = in_from.normalized()
	var side := in_from.cross(UP)
	# whoever is under it, and what it takes off each of them
	var under := []
	for id: int in e.ids:
		var n: UnitNode = v.nodes.get(id)
		if n == null: continue
		var mid := v.field.cell_near(n.position.x, n.position.z) == c
		under.append({"n": n, "id": id, "dmg": ShipVolley.HIT if mid else ShipVolley.ROUND, "mid": mid})
	var f: PieceFilm = null
	if first and p.engines.size():
		f = PieceFilm.open(v)
		var rig: BeastRig = p.engines[0].rig
		var ahead := -rig.xf.basis.z.normalized()
		var right := ahead.cross(UP)
		var o := rig.xf.origin
		await f.go_in(o - ahead * 4.6 + right * 3.0 + UP * 2.5, o + ahead * 4.0 + UP * 1.6, 1.3, 46.0)
		if not f.on(): return
	else: await v._follow(at)
	var pace := maxf(v.spd, 0.1)
	for i in p.engines.size():
		var x: Dictionary = p.engines[i]
		var go := func() -> void:
			(x.rig as BeastRig).attack(true)
			Audio.sfx("deck_shot", (x.rig as BeastRig).xf.origin if f else Vector3.INF, 0.0 if f else -8.0)
		if i == 0: go.call()
		else: v.get_tree().create_timer(0.22 * i / pace, false).timeout.connect(go)
		if f:
			var rg: BeastRig = x.rig
			var out := rg.xf * Vector3(0, 1.2, 0.1)
			_stone(p, out, out.lerp(at, 0.75) + UP * 4.0, 1.5 / pace, 13.0, (0.32 + 0.22 * i) / pace, 1.3, func(_q: Vector3) -> void: pass)
	if f:
		await f.rest(0.42)
		if f.on(): f.jolt(0.25)
		f.move(f.eye + UP * 0.6, f.look + UP * 3.4, 0.8)
		await f.rest(0.95)
		if not f.on(): return
		# from behind the men it is coming down on, looking back at the ships
		var eyes: Array[Vector3] = []
		for q: Array in [[9.5, 3.5], [9.5, -3.5], [7.0, 7.0], [7.0, -7.0], [0.0, 10.0], [0.0, -10.0]]: eyes.append(f.ground(at + in_from * float(q[0]) + side * float(q[1]), 2.3))
		var eye := f.clear_eye(eyes, at)
		f.cut(eye, at + UP * 1.7, 46.0)
		f.move(eye + UP * 0.5, at + UP * 1.0, 2.2)
	Audio.sfx("stone_fall", at, 0.0)
	var land := func(q: Vector3) -> void:
		Fx.of(v).dust(q, 16.0, 1.3, 2.0, 2.2, 0.0, UP * 1.6, 0.5)
		Fx.of(v).clods(q, 7.0, 6.0)
		if f and f.on(): f.jolt(0.8)
		else: Fx.shake(v, 0.35, q)
	var spots: Array[Vector3] = [at + side * 0.7, at - side * 0.9 + in_from * 0.6, at - in_from * 1.0]
	for a: Cell in v.b.map.neighbors(c): if a.cost() < 99: spots.append(v.field.cell_pos(a) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	for i in spots.size():
		var to := spots[i]
		to.y = maxf(v.field.height_at(to.x, to.z), Field.WATER_Y) + 0.15
		var wait := 0.12 * i + randf() * 0.08
		_stone(p, to - in_from * 34.0 + UP * 21.0, to, 0.95 / pace, 5.0, wait / pace, 1.35, land)
	await v.get_tree().create_timer(1.02 / pace).timeout
	if f and not f.on(): return
	Audio.sfx("collapse", at, 0.0)
	if f: f.slow(0.35)
	for x: Dictionary in under:
		var n: UnitNode = x.n
		if not is_instance_valid(n) or n.is_queued_for_deletion(): continue
		var left := maxf(0.0, n.hp - int(x.dmg))
		p.shown(x.id, "ships")
		var took := mini(int(x.dmg), roundi(n.hp))
		if x.mid: n.ride_down(n.position - in_from * 2.0, in_from, 9.0, left)
		else: n.anim_hurt(); n.set_hp(left)
		v._pop(n.position + UP * 3.4, "-%d" % took, UIKit.GOLD if n.info.side == "B" else Color("#ff9060"), 1.3 if x.mid else 1.0)
	Audio.sfx("body", at, 0.0)
	await v.wait(1.35)
	if f and f.on(): await f.close(0.9)
	for x: Dictionary in under: if x.mid and is_instance_valid(x.n) and (x.n as UnitNode).hp > 0.0: v._settle_later(x.n, 0.6)
	v.hud.banner("The ships", "%s. %d left" % ["Nobody was there" if under.is_empty() else "The stones hit %s" % PieceB._n(under.size(), "company", "companies"), int(e.left)], "gold" if under.any(func(x: Dictionary) -> bool: return is_instance_valid(x.n) and x.n.info.side == "B") else "")
	await v.wait(0.5)

# ------------------------------------------------------------------ the elephant

static func _bolt(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var n: UnitNode = v.nodes.get(int(e.id))
	if n == null or n.men.is_empty(): return
	var road: Array[Vector3] = []
	for q: Array in e.path: road.append(v.field.cell_pos(v.b.map.hex_at(int(q[0]), int(q[1]))))
	var from := n.position
	var ahead := Basis(UP, HexMap.DIRANG[int(e.facing)]) * Vector3.BACK
	if road.size() > 1: ahead = road[-1] - road[0]
	ahead.y = 0
	ahead = ahead.normalized()
	var side := ahead.cross(UP)
	var whole := from.distance_to(road[-1]) if road.size() > 1 else 0.0
	var hits := []
	for id: int in e.hits:
		var x: UnitNode = v.nodes.get(id)
		var u := v.b.unit_by_id(id)
		if x and u: hits.append({"n": x, "id": id, "at": (x.position - from).dot(ahead), "dmg": Bolting.cost(u), "done": false})
	n.set_meta("settle", int(n.get_meta("settle", 0)) + 1)
	if n.out: n.fighting = false; n.out = false; n._home = false
	var f := PieceFilm.open(v)
	var eyes: Array[Vector3] = []
	for q: Array in [[7.0, 6.5], [7.0, -6.5], [2.0, 9.0], [2.0, -9.0], [10.0, 2.5], [-6.0, 6.0], [-6.0, -6.0]]: eyes.append(f.ground(from + ahead * float(q[0]) + side * float(q[1]), 2.1))
	var eye := f.clear_eye(eyes, from)
	Audio.sfx("rear", from, 2.0)
	for m in n.men: if m.alive: (m.rig as BeastRig).play("rear", randf() * 0.15)
	await f.go_in(eye, from + UP * 2.6, 0.85, 46.0)
	if not f.on(): n.position = road[-1]; return
	f.jolt(0.45)
	# he comes round on his own people
	n.create_tween().tween_property(n.body, "rotation:y", n.body.rotation.y + wrapf(atan2(ahead.x, ahead.z) + PI - n.body.rotation.y, -PI, PI), 0.55 / f.pace).set_trans(Tween.TRANS_SINE)
	await f.rest(0.5)
	if not f.on(): n.position = road[-1]; return
	Audio.sfx("rear", from, 0.0)
	var strike := func(x: Dictionary, here: Vector3) -> void:
		x.done = true
		var d: UnitNode = x.n
		if not is_instance_valid(d): return
		var left := maxf(0.0, d.hp - int(x.dmg))
		v._pop(d.position + UP * 3.2, "-%d" % mini(int(x.dmg), roundi(d.hp)), UIKit.GOLD if d.info.side == "B" else Color("#ff9060"), 1.3)
		p.shown(x.id, "bolt")
		d.ride_down(here + ahead * 1.5, ahead, 8.0, left)
		Audio.sfx("body", d.position, 2.0); Audio.sfx("shield", d.position, 0.0)
		f.jolt(0.7)
		f.slow(0.22)
	if whole > 0.5:
		n.pace = f.pace
		n.anim_move(true, 8.0)
		Audio.sfx("gallop", from, 0.0)
		var gone := 0.0
		var hoof := 0.0
		var start_eye := f.eye
		var lateral := signf((start_eye - from).dot(side))
		if lateral == 0.0: lateral = 1.0
		while gone < whole - 0.05 and f.on() and is_instance_valid(n):
			await f._frame()
			if not f.on(): break
			var d := f.get_process_delta_time() * f.pace
			gone = minf(whole, gone + 8.5 * d * clampf(0.35 + gone * 0.4, 0.0, 1.0) * clampf((whole - gone) / 2.0, 0.25, 1.0))
			var here := from.lerp(road[-1], gone / whole)
			here = f.ground(here)
			n.position = here
			hoof += d
			if hoof > 0.09:
				hoof = 0.0
				Fx.of(v).dust(here - ahead * randf_range(0.5, 2.5) + side * randf_range(-1.6, 1.6), 3.0, 1.4, 1.9, 2.0)
				Fx.of(v).clods(here - ahead, 3.0, 3.4)
				f.jolt(0.22)
			# the camera gives ground before it
			var want := f.ground(here + ahead * 6.0 + side * lateral * 6.5, 2.0)
			f.eye = f.eye.lerp(want, 1.0 - exp(-d * 2.4))
			f.eye.y = maxf(f.eye.y, want.y)
			f.look = f.look.lerp(here + UP * 2.0 + ahead * 1.2, 1.0 - exp(-d * 7.0))
			for x: Dictionary in hits: if not x.done and gone + 2.2 >= float(x.at) - 1.6: strike.call(x, here)
	else:
		# nowhere to go: it breaks whatever is in front of it
		for m in n.men: if m.alive: (m.rig as BeastRig).play("attack")
		await f.rest(0.45)
	for x: Dictionary in hits: if not x.done and f.on(): strike.call(x, n.position)
	if is_instance_valid(n):
		n.position = road[-1]
		n.set_facing(int(e.facing), true)
		for m in n.men: if m.alive: (m.rig as BeastRig).play("rear")
	Audio.sfx("rear", road[-1], -3.0)
	await f.rest(0.95)
	if is_instance_valid(n): n.anim_settle()
	await f.close(0.8)
	if is_instance_valid(n): v._pop(n.position + UP * 5.0, "Out of hand. It loses a turn", UIKit.RED if n.info.side == "A" else UIKit.GOLD, 0.9)

# ------------------------------------------------------------------ over the wall

static func _leap(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var b := v.b
	var u := b.unit_by_id(int(e.id))
	var c: Cell = b.map.cells[int(e.i)]
	var land := v.field.cell_pos(c)
	var from := v.field.cell_pos(b.map.cells[int(e.from)])
	var n: UnitNode = v.nodes.get(u.id)
	if n == null: return
	var way := land - from
	way.y = 0
	way = way.normalized()
	# the piece of wall between the two, and the top of it
	var top := from.lerp(land, 0.5) + UP * 6.3
	var near := 1e9
	for w in p.pieces("wall_"):
		var t: Transform3D = w[1]
		var d := Vector2(t.origin.x - (from.x + land.x) * 0.5, t.origin.z - (from.z + land.z) * 0.5).length()
		if d < near: near = d; top = t * Vector3(0, 6.2, -0.9)
	var f := PieceFilm.open(v)
	var crowd := v.crowd
	n.set_meta("settle", int(n.get_meta("settle", 0)) + 1)
	var jump: Array = []
	for i in 4:
		var kit := ("foot_king" if Crowd.has_kit("foot_king") else "hero_mac") if u.king and i == 0 else "hoplite_mac" if u.king else crowd.kit_of(n.men[0].h)
		var h := crowd.add(kit, UnitNode.TYRIAN if u.king and i == 0 else UnitNode.CLOTH.mac, 0.31 if i == 0 else fmod(0.2 + i * 0.27, 1.0), PieceB.PEOPLE)
		if u.king and i == 0: crowd.wear(h, "king|mac|w_lance", UnitNode.TYRIAN, Regalia.seed_of(Regalia.OFFICER, 0.5), PieceB.PEOPLE)
		var off: Vector3 = way.cross(UP) * [0.0, 1.15, -1.1, 2.0][i]
		jump.append({"h": h, "s": 1.08 if i == 0 else 0.97, "from": top + off - way * (0.0 if i == 0 else 0.5), "to": f.ground(land + off * 0.95 + way * [0.4, -0.5, -0.4, -1.1][i]), "wait": [0.0, 0.42, 0.6, 0.95][i], "clip": "", "down": false})
	var clock := {"t": -99.0}
	f.also = func() -> void:
		if clock.t > -50.0: clock.t += f.get_process_delta_time() * f.pace
		for m: Dictionary in jump:
			var t: float = clock.t - float(m.wait)
			if t < 0.0:
				_does(p, m, "idle_free")
				crowd.place(m.h, _face(way, m.from, m.s))
				continue
			const FALL := 0.95
			if t < FALL:
				var k := t / FALL
				_does(p, m, "run", 0.6)          # in mid stride
				var q: Vector3 = (m.from as Vector3).lerp(m.to, k)
				q.y = lerpf((m.from as Vector3).y, (m.to as Vector3).y, k * k) + 1.1 * sin(k * PI) * (1.0 - k * 0.5)
				crowd.place(m.h, _face(way, q, m.s) * Transform3D(Basis(Vector3.RIGHT, -0.35 * sin(k * PI)), Vector3.ZERO))
				continue
			if not m.down:
				m.down = true
				Audio.sfx("body", m.to, 0.0); Audio.sfx("shield", m.to, -4.0)
				Fx.of(v).dust(m.to, 10.0, 0.9, 1.4, 1.6)
				f.jolt(0.55 if m == jump[0] else 0.25)
			_does(p, m, "ready")
			# a knee to the ground, and up
			var sink := 0.28 * (1.0 - smoothstep(0.0, 0.4, t - FALL))
			crowd.place(m.h, _face(way, (m.to as Vector3) - UP * sink, m.s))
	Audio.sfx("collapse", from, -2.0)          # the ladders
	# from the street, looking up at him against the sky
	var eye := f.pick(land, [land + UP * 0.5, land + UP * 1.6, land + UP * 4.0, top + UP * 1.4], [3.4, 4.6, 6.0, 7.5], [1.4, 2.4, 3.6, 5.0, 6.4], way)
	await f.go_in(eye, top + UP * 0.9, 1.5, 58.0)
	if not f.on(): _landed(p, u, land); return
	# his horse and the Companions stay on the other side
	Audio.sfx("king_breath" if u.king else "horn", Vector3.INF, -2.0)
	await f.rest(0.55)
	if not f.on(): _landed(p, u, land); return
	clock.t = 0.0
	f.slow(0.35)
	f.move(eye, land + UP * 1.3, 0.95)
	await f.rest(1.35)
	if not f.on(): _landed(p, u, land); return
	# and everyone in the street turns round
	Audio.sfx("horn", land + way * 12.0, 0.0)
	var foes: Array = []
	for id: int in e.ids:
		var x: UnitNode = v.nodes.get(id)
		if x: foes.append(x); _turn_to(v, x, land, 0.35 + randf() * 0.35)
	var at_him := way
	if foes.size():
		foes.sort_custom(func(a: UnitNode, z: UnitNode) -> bool: return a.position.distance_squared_to(land) < z.position.distance_squared_to(land))
		at_him = (foes[0].position - land)
		at_him.y = 0
		at_him = at_him.normalized()
	# over his shoulder at them
	var behind := f.pick(land, [land + UP * 0.6, land + UP * 1.6, land + at_him * 4.0 + UP * 1.4, land + at_him * 8.0 + UP * 1.6], [3.6, 5.0, 7.0], [2.4, 3.8, 5.4, 7.0], -at_him)
	f.move(behind, land + at_him * 4.5 + UP * 0.6, 1.1)
	await f.rest(0.6)
	for x: UnitNode in foes: if is_instance_valid(x) and not x.beasts: x.anim_cheer()
	await f.rest(1.5)
	_landed(p, u, land)
	for m: Dictionary in jump: m.wait = 1e9; crowd.remove(m.h)
	jump.clear()
	var nn: UnitNode = v.nodes.get(u.id)
	_bare(f, nn)
	await f.close(1.0)
	v.rig.look_at_point(land, minf(v.rig._goal_dist, 38.0))      # where he is now, and near enough for the wall to open
	for x: UnitNode in foes: if is_instance_valid(x): v._settle_later(x, 0.4)
	v.hud.banner("%s is over the wall" % ("The king" if u.king else u.name), "Get a company beside %s by the end of next turn" % ["him" if u.king else "them"], "red")
	await v.wait(1.2)

## a company that comes into the film late has its ring and its bar put away with the others'
static func _bare(f: PieceFilm, n: UnitNode) -> void:
	if n == null: return
	n.ring.transparency = 1.0
	n.bar_bg.transparency = 1.0
	f._plates[n] = [0.0, 0.0]

static func _landed(p: PieceB, u: Unit, land: Vector3) -> void:
	var n: UnitNode = p.v.nodes.get(u.id)
	if n == null: return
	n.position = land
	n.set_facing(u.facing, true)
	if u.king: p.on_foot(u)

static func _reached(p: PieceB, e: Dictionary) -> void:
	var v := p.v
	var u := v.b.unit_by_id(int(e.id))
	var by: UnitNode = v.nodes.get(int(e.by))
	var n: UnitNode = v.nodes.get(int(e.id))
	v.hud.set_warning("")
	if n and by:
		var f := PieceFilm.open(v)
		var way := by.position - n.position
		way.y = 0
		way = way.normalized()
		var mid := n.position.lerp(by.position, 0.35)
		var him := v.crowd.transform_of(n.men[0].h).origin if n.men.size() and n.men[0].has("h") else n.position
		var eye := f.pick(mid, [him + UP * 0.5, him + UP * 1.7, by.position + UP * 0.8, by.position + UP * 1.7], [4.4, 5.8, 7.5], [2.2, 3.4, 4.8, 6.4], way.cross(UP))
		_turn_to(v, by, n.position, 0.4)
		_turn_to(v, n, by.position, 0.4)
		by.anim_move(true, 2.4)
		await f.go_in(eye, mid + UP * 1.4, 1.1, 46.0)
		if not f.on(): return
		by.anim_cheer()
		n.anim_cheer()
		Audio.sfx("spear_won", mid)
		f.move(eye.lerp(mid, 0.12) + UP * 0.3, mid + UP * 1.5, 1.6)
		await f.rest(1.5)
		if not f.on(): return
		by.anim_settle(); n.anim_settle()
		if u.king: Audio.sfx("gallop", mid, -8.0)
		p.mount()
		_bare(f, v.nodes.get(u.id))
		await f.close(0.9)
	v.hud.banner("They've got to %s" % ("the king" if u.king else u.name), v.b.unit_by_id(int(e.by)).name, "gold")
	await v.wait(1.0)
