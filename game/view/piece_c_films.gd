class_name PieceCFilms
extends RefCounted
## What is watched at the Caudine Forks: the pines coming down behind a company, a company laying down its shields, one that
## gets away over the rim, and two armies sitting down in the grass. A few seconds each, through PieceFilm. Without a film
## (headless, hurried, by itself) the same things are simply done.

const UP := Vector3.UP

static func play(p: PieceC, e: Dictionary) -> void:
	# a consul's whole army stands behind each of these, and it needn't be drawn man by man
	var crowd := p.v.crowd
	if crowd: crowd.close = 0.3 if str(e.what) == "sit" else 0.5
	await _play(p, e)
	if is_instance_valid(crowd): crowd.close = 1.0

static func _play(p: PieceC, e: Dictionary) -> void:
	match str(e.what):
		"fell": await _fell(p, e)
		"laid": await _laid(p, e)
		"out": await _out(p, e)
		"sit": await _sit(p, e)

static func _quick(p: PieceC) -> bool: return KingCharge.quick(p.v)

# ------------------------------------------------------------------ the trees

static func _crash(p: PieceC, w: Dictionary, sec: float) -> void:
	var v := p.v
	var at: Vector3 = w.at
	Audio.sfx("knock_loose", at)
	Audio.sfx("rope", at, -4.0)
	await v.wait(sec * 0.62)
	if not v.is_inside_tree(): return
	Audio.sfx("collapse", at, 3.0)
	Audio.sfx("wagon_hit", at)
	for i in 3:
		v._stone_dust(at + w.side * (i - 1.0) * 1.6 + Vector3(0, 0.4, 0), 9, Color(0.62, 0.53, 0.38, 0.5), 1.7, 1.5, 2.2, -0.5, 1.0, 70.0)
	v._stone_dust(at + Vector3(0, 1.0, 0), 22, Color(0.24, 0.27, 0.1), 0.17, 1.2, 4.2, -7.0, 1.4, 80.0)
	await v.wait(sec * 0.2)
	Audio.sfx("stone_fall", at, -3.0)

static func _fell(p: PieceC, e: Dictionary) -> void:
	var v := p.v
	var w: Dictionary = p.props.ways[int(e.way)]
	var at: Vector3 = w.at
	var caught := []
	for id: int in e.ids: if v.nodes.has(id): caught.append(v.nodes[id])
	if _quick(p):
		await p.props.fall(w.k, 0.3 / v.spd)
		return
	if caught.is_empty():
		# dropped on nobody. That is seen from where he is
		await v._follow(at)
		_crash(p, w, 0.9)
		await p.props.fall(w.k, 0.9 / v.spd)
		Fx.shake(v, 0.4, at)
		for u in v.b.side_units("B"): if v.nodes.has(u.id): v.nodes[u.id].anim_cheer(); v._settle_later(v.nodes[u.id], 1.6)
		Audio.sfx("drill_shout", v._centre("B"))
		await v.wait(1.2)
		return
	var f := PieceFilm.open(v)
	var eye := f.clear_eye([f.ground(at + w.up * 9.0 + w.side * 3.4, 6.4), f.ground(at + w.up * 9.0 - w.side * 3.4, 6.4), f.ground(at + w.up * 9.8, 7.0), f.ground(at + w.up * 7.0 + w.side * 5.0, 6.4), f.ground(at + w.up * 7.0 - w.side * 5.0, 6.4)], at + UP * 1.4)
	await f.go_in(eye, at + UP * 1.2, 0.5, 50.0)
	if not f.on(): return
	_crash(p, w, 0.85)
	p.props.fall(w.k, 0.85 / f.pace)
	await f.rest(0.56)
	if not f.on(): return
	f.jolt(0.9)
	f.move(eye.lerp(at, 0.06) + UP * 0.8, at + UP * 0.6, 1.2)
	# they turn round and look at it
	for n: UnitNode in caught:
		var to := wrapf(atan2(at.x - n.position.x, at.z - n.position.z) + PI - n.body.rotation.y, -PI, PI)
		var tw := n.create_tween()
		tw.tween_property(n, "gaze", to, 0.45 / f.pace).set_delay(0.12)
		n.anim("block", 0.2, 2)
	Audio.sfx("fear_cry", caught[0].position, -5.0)
	await f.rest(1.0)
	for n: UnitNode in caught:
		if not is_instance_valid(n): continue
		var tw := n.create_tween()
		tw.tween_property(n, "gaze", 0.0, 0.5 / f.pace).set_delay(0.4 / f.pace)
		v._settle_later(n, 0.5)
	await f.close(0.6)

# ------------------------------------------------------------------ the shields

## every man of it puts his shield on the pile and sits
static func _give_up(p: PieceC, n: UnitNode, w: int, sec: float) -> void:
	var v := p.v
	n.beckon(false)
	n.strike("")
	for m: Dictionary in n.men:
		if not m.alive: continue
		var at := n.man_pos(m) + UP * 1.1
		var wait := randf() * sec
		if Crowd.meta.shields.has(m.kit): p.props.heap(w, at, wait)
	Audio.sfx("shields_down", n.position)
	await v.wait(sec * 0.5)
	if not is_instance_valid(n) or n.crowd == null: return
	BreakShow.empty_hands(n)
	n.pose = "sit"
	for m: Dictionary in n.men: if m.alive and not n.riders: n.crowd.play(m.h, "sit_down", 0.25 / v.spd + randf() * 0.5 / v.spd)

static func _laid(p: PieceC, e: Dictionary) -> void:
	var v := p.v
	var w: Dictionary = p.props.ways[int(e.way)]
	var men: Array[UnitNode] = []
	for id: int in e.ids:
		if not v.nodes.has(id): continue
		men.append(v.nodes[id])
		v.nodes.erase(id)
	if men.is_empty(): return
	if _quick(p):
		for n in men:
			for i in 12: p.props.heap(w.k)
			n.queue_free()
		return
	var pile := p.props.pile_at(w.k)
	var mid := Vector3.ZERO
	for n in men: mid += n.position / men.size()
	# once a turn it is worth going down there for. After that it is seen from where he is
	if p._laid_t == v.b.turn:
		await v._follow(mid)
		for n in men:
			n.bar_bg.transparency = 1.0
			_give_up(p, n, w.k, 0.7)
		await v.wait(1.1)
		for i in men.size(): if is_instance_valid(men[i]): _led_off(p, men[i], w, i * 0.4)
		return
	p._laid_t = v.b.turn
	var f := PieceFilm.open(v)
	for n in men: n.bar_bg.transparency = 1.0
	var look := mid.lerp(pile, 0.65) + UP * 0.5
	var eye := f.clear_eye([f.ground(look + w.up * 6.6 + w.side * 3.4, 4.6), f.ground(look + w.up * 7.4 + w.side * 1.6, 5.0), f.ground(look + w.up * 7.6 - w.side * 1.0, 5.4), f.ground(look + w.up * 7.6 - w.side * 3.0, 5.4), f.ground(look - w.side * 7.0 + w.up * 2.0, 5.0)], look)
	await f.go_in(eye, look, 0.6, 46.0)
	if not f.on(): return
	f.move(eye.lerp(look, 0.12), look, 2.6)
	for n in men:
		_give_up(p, n, w.k, 0.9)
		await f.rest(0.35)
	await f.rest(1.7)
	if not f.on(): return
	# and then they are taken up over the top and away
	for i in men.size(): _led_off(p, men[i], w, i * 0.5)
	await f.rest(0.35)
	await f.close(0.8)

static func _led_off(p: PieceC, n: UnitNode, w: Dictionary, wait: float) -> void:
	var v := p.v
	var top := p._pos(w.top); var rim := p._pos(w.rim)
	var out := (rim - top) * Vector3(1, 0, 1)
	var road: Array[Vector3] = []
	for k: String in ["mouth", "neck", "top", "rim"]:
		var c := p._pos(w[k])
		if (c - n.position).dot(w.up) > 1.0 or k == "rim": road.append(c)
	road.append(rim + out.normalized() * 9.0)
	n.ring.transparency = 1.0
	n.bar_bg.transparency = 1.0
	var tw := n.create_tween()
	tw.tween_interval((wait + 0.1) / v.spd)
	tw.tween_callback(func() -> void: n.pose = ""; n.pace = v.spd; n.make_way(true); n.anim_move(true, 2.4))
	var was := n.position
	for q in road:
		q.y = v.field.height_at(q.x, q.z)
		var go := q
		var way := (go - was) * Vector3(1, 0, 1)
		tw.tween_callback(func() -> void: n.body.rotation.y = atan2(way.x, way.z) + PI)
		tw.tween_property(n, "position", go, maxf(0.05, way.length() / 3.4 / v.spd))
		was = go
	tw.tween_callback(n.queue_free)

# ------------------------------------------------------------------ one that got away

static func _out(p: PieceC, e: Dictionary) -> void:
	var v := p.v
	var w: Dictionary = p.props.ways[int(e.way)]
	var n: UnitNode = v.nodes.get(int(e.id))
	v.hud.set_top(v.b, v.b.scenario.objective())
	if n == null: return
	v.nodes.erase(n.id)
	if _quick(p): n.queue_free(); return
	var top := p._pos(w.top); var rim := p._pos(w.rim)
	var out := ((rim - top) * Vector3(1, 0, 1)).normalized()
	await v._follow(n.position)
	Audio.sfx("men_running", n.position)
	Audio.sfx("spear_lost", Vector3.INF, -4.0)
	v._pop(n.position + Vector3(0, 5.0, 0), "%d of %d out" % [int(e.n), Ring.LOSE], UIKit.RED, 1.5)
	_beat(v)
	n.ring.transparency = 1.0
	n.pace = v.spd
	n.anim_move(true, 6.0)
	var tw := n.create_tween()
	var was := n.position
	for go: Vector3 in [rim, rim + out * 6.0, rim + out * 15.0]:
		go.y = v.field.height_at(go.x, go.z)
		var way := (go - was) * Vector3(1, 0, 1)
		tw.tween_callback(func() -> void: n.body.rotation.y = atan2(way.x, way.z) + PI)
		tw.tween_property(n, "position", go, maxf(0.05, way.length() / 7.0 / v.spd))
		was = go
	tw.parallel().tween_property(n.bar_bg, "transparency", 1.0, 0.5 / v.spd)
	tw.tween_callback(n.queue_free)
	await v.wait(1.5)

## the count at the top goes red, twice
static func _beat(v: BattleView) -> void:
	var l := v.hud.obj_l
	if l == null: return
	var tw := l.create_tween()
	for i in 2:
		tw.tween_property(l, "self_modulate", Color(1.6, 0.35, 0.3), 0.12)
		tw.tween_property(l, "self_modulate", Color.WHITE, 0.45)

# ------------------------------------------------------------------ the end of it

## Nobody runs. They sit down in the grass, the ones nearest us first, and nothing is heard but the wind
static func _sit(p: PieceC, e: Dictionary) -> void:
	var v := p.v
	var all: Array[UnitNode] = []
	for ring: Array in e.rings: for id: Variant in ring: if v.nodes.has(int(id)): all.append(v.nodes[int(id)])
	for u in v.b.side_units("B"): if v.nodes.has(u.id) and not v.nodes[u.id] in all: all.append(v.nodes[u.id])
	for u in v.b.side_units("A"): if v.nodes.has(u.id): v.nodes[u.id].strike("")
	for l in p.lines + p.ghosts: l.visible = false
	if _quick(p):
		for n in all: n.pose = "sit"; BreakShow.empty_hands(n); n._stand()
		return
	var us := v._centre("A")
	var h := v.b.hero_of("A")
	if h and v.nodes.has(h.id): us = v.nodes[h.id].position
	var last: Array = e.consuls
	all.sort_custom(func(x: UnitNode, y: UnitNode) -> bool:
		if (x.id in last) != (y.id in last): return y.id in last
		return x.position.distance_squared_to(us) < y.position.distance_squared_to(us))
	var mid := Vector3.ZERO
	for n in all: mid += n.position / maxi(1, all.size())
	if all.is_empty(): return
	var f := PieceFilm.open(v)
	var from := (us - mid) * Vector3(1, 0, 1)
	from = from.normalized() if from.length() > 6.0 else Vector3(0, 0, -1)
	var side := Vector3(-from.z, 0, from.x)
	var far := 15.0
	for n in all: far = maxf(far, (n.position - mid).length() + 8.0)
	far = minf(far, 28.0)
	var look := mid + from * 1.5 + UP * 0.5
	var eye := _over_the_trees(f, all, mid, from, far)
	side = Vector3(-(eye - mid).z, 0, (eye - mid).x).normalized()
	look = mid + (eye - mid) * Vector3(1, 0, 1) * 0.06 + UP * 0.5
	await f.go_in(eye, look, 1.1, 46.0)
	if not f.on(): return
	f.move(eye - side * 9.0 + UP * 1.5, look, 8.5)
	var litter := BreakShow.Litter.new(320)
	litter.multimesh.mesh = RingProps.scutum()
	v.add_child(litter)
	var gap := clampf(4.2 / all.size(), 0.22, 0.7)
	for n in all:
		if not f.on(): break
		if not is_instance_valid(n): continue
		_sits(v, n, litter)
		await f.rest(gap * (2.6 if n.id in last else 1.0))
	# quiet, for a breath
	await f.rest(1.9)
	if f.on(): await f.close(1.4)

## a place up in the air on our side of them, or as near to that as will do, with the fewest treetops between it and the men
static func _over_the_trees(f: PieceFilm, all: Array[UnitNode], mid: Vector3, from: Vector3, far: float) -> Vector3:
	var best := mid + from * far + UP * far * 0.7
	var least := INF
	for a in 16: for high: float in [0.7, 0.95]:
		var out := from.rotated(UP, a * TAU / 16.0)
		var eye := mid + out * far + UP * far * high
		var cost := (1.0 - out.dot(from)) * 1.5 + (high - 0.7) * 6.0
		for n in all:
			var to := n.position - eye
			var long := Vector2(to.x, to.z).length()
			for t in f._trees:
				var k := Vector2(t.x - eye.x, t.z - eye.z).dot(Vector2(to.x, to.z)) / maxf(long * long, 1.0)
				if k <= 0.0 or k >= 1.0: continue
				var at := eye + to * k
				if at.y < t.y + 9.0 and Vector2(t.x - at.x, t.z - at.z).length() < 2.6: cost += 1.0; break
		if cost < least: least = cost; best = eye
	return best

static func _sits(v: BattleView, n: UnitNode, litter: BreakShow.Litter) -> void:
	Audio.sfx("shields_down", n.position, -7.0)
	n.bar_bg.transparency = 1.0
	n.fall_in()
	n.pose = "sit"
	for m: Dictionary in n.men:
		if not m.alive or n.crowd == null: continue
		var at := n.man_pos(m)
		var had: bool = Crowd.meta.shields.has(m.kit)
		if not BreakShow.strip(n, m) and m.kit in ["cav_king"]: continue
		if n.riders: continue
		if had: litter.toss(at, Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.6, UnitNode.CLOTH.rom); litter.multimesh.set_instance_color(litter.n - 1, RingProps.paint())
		n.crowd.play(m.h, "sit_down", randf() * 0.7 / v.spd)
