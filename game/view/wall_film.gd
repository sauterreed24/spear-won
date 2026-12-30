class_name WallFilm
extends RefCounted
## A town's walls gone over with ladders (Fall.carry), seen from the ground outside: the ladders go up, men climb them, one of them doesn't get there,
## and the first man on top puts his side's standard where everybody can see it. A few seconds through PieceFilm.
##
## A town's wall on the map is low, so that a player can see over it. For the film the same ring stands as high as it would to the men under it.

const UP := Vector3.UP
const HIGH := 0.72              ## of a city's great wall. On the map it's 0.3 to 0.5
const THICK := 0.6
const CLEAR := 1.6             ## and out in front of the houses, which stand to the edge of the hex
const LONG := 3.4              ## metres of it to a length
const CLIMB := 2.1              ## metres a second up a ladder with somebody waiting at the top
const PEOPLE := 9900            ## the same group in the Crowd that the Rock's climbers belong to
const OAK := Color("#7a5a36")
const FALLS := 3                ## which of the climbers doesn't get there

static func play(v: BattleView, e: Dictionary) -> void:
	var w := v.b.scenario as War
	var c: Cell = v.b.map.cells[int(e.i)]
	var n: UnitNode = v.nodes.get(int(e.id))
	var side: String = e.get("side", "A")
	var f := PieceFilm.open(v)
	var set_ := Node3D.new()
	set_.name = "TheWall"
	v.add_child(set_)
	# the low wall steps aside for the high one
	var low: Array = v._town_marks.get(c.i, []).filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is Node3D and x.visible)
	for x: Node3D in low: x.visible = false
	var k := _side(v, f, c)
	var wall := _wall(v, c, set_, k)
	var out: Vector3 = wall.basis.z.normalized()
	var along: Vector3 = wall.basis.x.normalized()
	var foot0 := f.ground(wall.origin + out * 1.9)
	var gone := _clear(f, foot0, foot0 + out * 8.0)
	var ladders := _ladders(f, wall, set_)
	var crowd := v.crowd
	var cloth: Color = UnitNode.CLOTH.get(w.fac_of(side), Color("#8a7a5a"))
	var men: Array = []
	for i in 9:
		var m := _man(v, "crew_crew" if Crowd.has_kit("crew_crew") else "slinger", cloth, i)
		m.l = ladders[i % ladders.size()]
		m.y = -1.0 - 1.25 * (i / ladders.size()) - 0.4 * (i % ladders.size())          # how far up he is, and below nothing he's still waiting
		m.from = f.ground((m.l.foot as Vector3) + out * (0.9 + 0.8 * (i / ladders.size())) + along * (0.45 if i % 2 else -0.45))
		m.over = 0.0
		men.append(m)
	# his own kit, for the one who gets there first
	var first: Dictionary = men[0]
	if n and n.men.size() and n.men[0].has("h") and not n.riders and not n.beasts:
		crowd.remove(first.h)
		first.merge(_man(v, crowd.kit_of(n.men[0].h), cloth, 0), true)
	var theirs: Array = []
	for i in 5:
		var m := _man(v, "militia" if Crowd.has_kit("militia") else "hoplite", UnitNode.CLOTH.neu, i + 20)
		m.at = wall * Vector3(-1.8 + 0.9 * i, 6.2, -0.1)
		m.die = INF
		theirs.append(m)
	var clock := {"t": -99.0, "hit": false}
	var flag := {"node": null}
	f.also = func() -> void:
		var d := f.get_process_delta_time() * f.pace
		if clock.t > -50.0: clock.t += d
		var t: float = clock.t
		for l: Dictionary in ladders: _raise(f, l, t)
		for m: Dictionary in men: _climber(f, crowd, m, t, d, m == men[FALLS], out, along, theirs)
		for m: Dictionary in theirs:
			if m.die != INF and t > float(m.die):
				_does(crowd, m, "die", 0.9)
				var s := t - float(m.die)
				crowd.place(m.h, _face(out, (m.at as Vector3) - out * minf(s, 1.0) * 0.8 - UP * maxf(0.0, s - 0.6) * 1.5, m.s) if s < 2.2 else _nothing())
			else:
				_does(crowd, m, "throw" if int(m.i) % 2 == 0 else "thrust", 0.9 + 0.1 * (int(m.i) % 3))
				crowd.place(m.h, _face(out, m.at, m.s))
	f.also.call()
	var tall := (wall * Vector3(0, 6.98, 0)).y - foot0.y
	var hand := 1.0 if _bad_side(f, foot0, out, along) else -1.0
	var eye := f.ground(foot0 + out * 5.6 + along * hand * 3.8, 1.3)
	Audio.sfx("horn", foot0)
	await f.go_in(eye, foot0 + UP * tall * 0.5, 1.0, 54.0)
	if f.on():
		clock.t = 0.0
		f.move(f.ground(foot0 + out * 4.8 + along * hand * 3.2, 1.2), foot0 + UP * tall * 0.62, 2.4)
		await f.rest(0.55)
	if f.on():
		Audio.sfx("shield", foot0, 0.0); Audio.sfx("knock_loose", foot0, -2.0)
		f.jolt(0.35)
		await f.rest(1.55)
	var top := wall * Vector3(0, 6.98, 0)
	if f.on():
		# up with them, to look along the top of it
		Audio.sfx("clash1", top)
		f.move(top + out * 4.6 + along * hand * 2.6 + UP * 1.9, top + UP * 0.3, 1.6)
		await f.rest(0.9)
	if f.on():
		Audio.sfx("clash2", top)
		await f.rest(0.8)
	if f.on():
		var own := w.fac_of(side)
		flag.node = Structures.flag(v.field, first.get("stood", top - out * 1.2), own, 0.62, atan2(out.x, out.z))
		_does(crowd, first, "cheer")
		Audio.sfx("spear_won" if side == "A" else "horn", top)
		Audio.sfx("drill_shout", top, -2.0)
		f.slow(0.4)
		f.move(top + out * 3.7 + along * hand * 1.7 + UP * 1.0, top + UP * 0.95, 1.7)
		await f.rest(1.7)
	if f.on():
		# and it goes down to what it is on the map while the view goes home, once that is far enough off for nobody to see them step away
		var at := wall.origin.y
		var tw := f.create_tween()
		tw.tween_interval(0.52 / f.pace)
		tw.tween_callback(func() -> void:
			f.also = Callable()
			if is_instance_valid(flag.node): (flag.node as Node3D).visible = false
			for m: Dictionary in men + theirs: crowd.place(m.h, _nothing()))
		tw.tween_method(func(q: float) -> void:
			if is_instance_valid(set_): set_.scale.y = q; set_.position.y = at * (1.0 - q), 1.0, 0.3, 0.25 / f.pace)
		tw.tween_callback(func() -> void:
			if is_instance_valid(set_): set_.visible = false
			for x: Variant in low: if is_instance_valid(x): (x as Node3D).visible = true)
		await f.close(0.9)
	for m: Dictionary in men + theirs: crowd.remove(m.h)
	men.clear(); theirs.clear()
	set_.queue_free()
	if is_instance_valid(flag.node): (flag.node as Node).queue_free()
	for x: Variant in low: if is_instance_valid(x): (x as Node3D).visible = true
	for x: Variant in gone: if is_instance_valid(x): (x as UnitNode).visible = true

# ------------------------------------------------------------------ the men

static func _nothing() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -30, 0))
static func _face(dir: Vector3, at: Vector3, s: float) -> Transform3D: return Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), UP).scaled(Vector3.ONE * s), at)
static func _man(v: BattleView, kit: String, cloth: Color, i: int) -> Dictionary:
	return {"h": v.crowd.add(kit, cloth, fmod(0.13 + i * 0.27, 1.0), PEOPLE), "clip": "", "s": 0.95 + 0.04 * (i % 3), "i": i, "dead": false}
static func _does(crowd: Crowd, m: Dictionary, clip: String, rate := 1.0) -> void:
	if m.clip == clip: return
	m.clip = clip
	crowd.play(m.h, clip, 0.0, randf() if clip in ["throw", "thrust"] else 0.0, rate)
static func _hands(crowd: Crowd, m: Dictionary) -> String: return "push" if Crowd._clips_of(crowd.kit_of(m.h)).has("push") else "run"

static func _climber(f: PieceFilm, crowd: Crowd, m: Dictionary, t: float, d: float, falls: bool, out: Vector3, along: Vector3, theirs: Array) -> void:
	var l: Dictionary = m.l
	var foot: Vector3 = l.foot
	var top: Vector3 = l.top
	var long := foot.distance_to(top)
	if t < 0.55:
		# holding it, or waiting behind whoever does
		_does(crowd, m, "ready" if not Crowd._clips_of(crowd.kit_of(m.h)).has("push") else "push", 0.6)
		crowd.place(m.h, _face(-out, m.from, m.s))
		return
	if falls and m.has("fell"):
		m.fell += d
		var s: float = m.fell
		_does(crowd, m, "die", 0.7)
		var q: Vector3 = (m.off as Vector3) + out * (0.6 + 1.7 * s) - UP * 4.9 * s * s
		var g := f.ground(q)
		if q.y <= g.y:
			q.y = g.y
			if not m.dead: m.dead = true; Audio.sfx("body", q); Fx.of(f.view).dust(q, 8.0, 0.8, 1.3, 1.4); f.jolt(0.3)
		var tip := clampf(s * 1.2, 0.0, 1.0) * (1.0 - smoothstep(0.8, 1.1, s))
		crowd.place(m.h, Transform3D(Basis(along, -1.4 * tip) * Basis.looking_at(-out, UP).scaled(Vector3.ONE * float(m.s)), q))
		return
	m.y += d * CLIMB * (0.85 + 0.3 * sin(t * 6.0 + float(m.i)))
	if m.y <= 0.0:
		_does(crowd, m, "idle_free")
		crowd.place(m.h, _face(-out, (m.from as Vector3).lerp(f.ground(foot + out * 0.35), clampf(1.0 + float(m.y), 0.0, 1.0)), m.s))
		return
	if falls and m.y > long * 0.62:
		m.fell = 0.0
		m.off = foot.lerp(top, m.y / long)
		return
	if m.y < long:
		_does(crowd, m, _hands(crowd, m), 1.8)
		var lean := (top - foot).normalized()
		var x := lean.cross(out).normalized()
		var sway := sin(t * 5.0 + float(m.i)) * 0.05
		crowd.place(m.h, Transform3D(Basis(x, lean, x.cross(lean)).scaled(Vector3.ONE * float(m.s)), foot.lerp(top, m.y / long) + out * 0.3 + along * sway))
		return
	# over the edge. The first of them stands where he comes up, and the rest go past him into the town
	m.over += d
	var up_at: Vector3 = l.walk
	if m.over - d <= 0.0:
		for x: Dictionary in theirs: if x.die == INF and (x.at as Vector3).distance_to(up_at) < 1.3: x.die = t + 0.12; break
	if m.over < 0.45:
		var k: float = m.over / 0.45
		crowd.place(m.h, _face(-out, top.lerp(up_at, k) + UP * 0.45 * sin(k * PI), m.s))
		return
	if m.i == 0:
		m.stood = up_at
		if m.clip != "cheer": _does(crowd, m, "slash" if Crowd._clips_of(crowd.kit_of(m.h)).has("slash") else "thrust")
		crowd.place(m.h, _face(out.lerp(along, 0.35), up_at, m.s))
		return
	_does(crowd, m, "run" if Crowd._clips_of(crowd.kit_of(m.h)).has("run") else _hands(crowd, m), 1.2)
	var s: float = m.over - 0.45
	crowd.place(m.h, _face(-out, up_at - out * s * 2.6 - UP * 4.9 * maxf(0.0, s - 0.35) * maxf(0.0, s - 0.35), m.s) if s < 1.3 else _nothing())

# ------------------------------------------------------------------ the wall and the ladders

## which of the six sides to go over: dry ground in front of it, nothing growing there, and the camera has somewhere to stand
static func _side(v: BattleView, f: PieceFilm, c: Cell) -> int:
	var mid := v.field.cell_pos(c)
	var best := 0
	var least := INF
	for k in 6:
		var a := deg_to_rad(60 * k + 30)
		var out := Vector3(cos(a), 0, sin(a))
		var s := 0.0
		for r: float in [1.0, 1.9]:
			var h := v.field.cell_at_world(mid.x + out.x * HexMap.HW * r, mid.z + out.z * HexMap.HW * r)
			if h == null or h.t in ["sea", "river"]: s += 5.0 if r < 1.5 else 2.0
			elif h.t in ["mount", "town", "wall"]: s += 4.0
			elif h.t in ["wood", "forest"]: s += 2.0
			if h: s += absf(v.field.cell_pos(h).y - mid.y) * 0.8
		s += f._bad(f.ground(mid + out * 8.0, 1.4), mid + UP * 1.0, false)
		for t in f._trees: if Vector2(t.x - mid.x - out.x * 5.5, t.z - mid.z - out.z * 5.5).length() < 3.0: s += 0.7
		# with the light on it
		if v.field.sun: s -= 1.6 * out.dot(v.field.sun.global_basis.z)
		if s < least: least = s; best = k
	return best

static func _bad_side(f: PieceFilm, foot: Vector3, out: Vector3, along: Vector3) -> bool:
	return f._bad(f.ground(foot + out * 5.6 + along * 3.8, 1.3), foot + UP, false) <= f._bad(f.ground(foot + out * 5.6 - along * 3.8, 1.3), foot + UP, false)

## a stretch of a city's wall along that side, five lengths of it with a tower at each end. What comes back is the middle one, where the ladders go up
static func _wall(v: BattleView, c: Cell, root: Node3D, side: int) -> Transform3D:
	var batch := Structures.Batch.new()
	var style := Structures.style_of(c)
	var lo := "_lo" if Field.quality == 0 else ""
	var out := Vector2.from_angle(deg_to_rad(60 * side + 30))
	var on := Vector2(out.y, -out.x)          # so that the battlements face out
	var mid := v.field.map.world(c) + out * (HexMap.HW * 0.5 + CLEAR)
	var base := INF
	for k in [-1, 0, 1]: base = minf(base, v.field.height_at(mid.x + on.x * LONG * k, mid.y + on.y * LONG * k))
	var got := Transform3D()
	for k in range(-2, 3):
		var p := mid + on * LONG * k
		var x := Structures._xf(Vector3(p.x, base - 0.15, p.y), Structures._yaw_to(on), Vector3(LONG / 4.0 * 1.02, HIGH, THICK))
		batch.add("wall_%s%s" % [style, lo], x, Color(1.0, 0.99, 0.97, 0))
		if k == 0: got = x
	for k: float in [-2.5, 2.5]:
		var p := mid + on * LONG * k
		batch.add("tower_%s%s" % [style, lo], Structures._xf(Vector3(p.x, base - 0.15, p.y), Structures._yaw_to(on), Vector3(0.62, HIGH * 1.12, 0.62)), Color(1.0, 0.99, 0.97, 0))
	Structures._commit(v.field, batch, root)
	return got

## three of them against that stretch, each on a hinge at its foot
static func _ladders(f: PieceFilm, wall: Transform3D, root: Node3D) -> Array:
	var out := wall.basis.z.normalized()
	var along := wall.basis.x.normalized()
	var l := []
	var mat := StandardMaterial3D.new()
	mat.albedo_color = OAK
	mat.roughness = 0.9
	for i in 3:
		var x := (-1.25 + 1.25 * i)
		var top := wall * Vector3(x, 6.98, 1.2)
		var foot := f.ground(wall * Vector3(x, 0, 0) + out * (1.75 + 0.15 * (i % 2)))
		var long := foot.distance_to(top) + 0.55
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: float in [-0.2, 0.2]: PieceB._tube(st, Vector3(s, -0.1, 0), Vector3(s * 0.86, long, 0), 0.042)
		var y := 0.25
		while y < long - 0.1:
			PieceB._tube(st, Vector3(-0.23, y, 0), Vector3(0.23, y, 0), 0.026)
			y += 0.3
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		root.add_child(mi)
		l.append({"foot": foot, "top": top, "walk": wall * Vector3(x, 6.2, -0.2), "node": mi, "wait": 0.12 * i, "along": along, "out": out})
	return l

## up from the ground and against the stones, with a knock when it gets there
static func _raise(f: PieceFilm, l: Dictionary, t: float) -> void:
	var k := clampf((t + 0.55 - float(l.wait)) / 0.95, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var bounce := 0.05 * sin(maxf(0.0, t - 0.4 - float(l.wait)) * 22.0) * exp(-6.0 * maxf(0.0, t - 0.4 - float(l.wait)))
	var to := ((l.top as Vector3) - (l.foot as Vector3)).normalized()
	var from := ((l.out as Vector3) + UP * 0.35).normalized()
	var up := from.slerp(to, k) + (l.out as Vector3) * absf(bounce)
	up = up.normalized()
	var x: Vector3 = l.along
	(l.node as Node3D).transform = Transform3D(Basis(x, up, x.cross(up).normalized()), l.foot)

## the companies standing between the wall and the camera are left out of the picture
static func _clear(f: PieceFilm, a: Vector3, z: Vector3) -> Array:
	var gone := []
	for n: UnitNode in f.view.nodes.values():
		if not is_instance_valid(n): continue
		var at := Vector2(n.position.x, n.position.z)
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.z) - Vector2(z.x - a.x, z.z - a.z).normalized() * 3.0, Vector2(z.x, z.z))) > 4.2: continue
		gone.append(n)
		n.visible = false
		for m: Dictionary in n.men: if m.alive and m.has("h"): f._unseen.append([n, m])
	return gone
