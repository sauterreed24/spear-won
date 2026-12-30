class_name OnceFilms
extends RefCounted
## What is seen when a power does the thing it can do once in a war: the king riding up through his men, a consul pulling his
## cloak over his head, elephants coming up from the ships, the old engines shooting, and how each of them ends. The rides
## themselves are KingCharge's. OnceView asks for these one event at a time.

const UP := Vector3.UP

static func play(o: OnceView, e: Dictionary) -> void:
	var v := o.v
	var quick := KingCharge.quick(v) or v.crowd == null
	var ours: bool = e.side == "A"
	match str(e.what):
		"called":
			o.coming = not quick
			if quick: return
			v._no_marks()
			Audio.sfx("horn")
		"arrived":
			o.coming = false
			if not quick:
				match str(e.k):
					"king": await _king(o, e)
					"vow": await _vow(o, e)
					"beasts": await _beasts(o, e)
					"engines": await _engines(o, e)
			var t := said(o, e)
			v.hud.banner(t[0], t[1], "gold" if ours else "red")
			await v.wait(1.9)
			v._sync()
		"goes": await _goes(o, e, quick)
		"killed":
			if not quick:
				v._no_marks()
				if v.nodes.has(int(e.id)): await v._play_one({"e": "die", "id": int(e.id)}, false)
				await KingCharge.fallen(v, e)
			Audio.sfx("spear_lost" if ours else "spear_won")
			v.hud.banner("Alexander is dead", "%s loses %d will" % ["Macedon", -Once.KILLED], "red" if ours else "gold")
			await v.wait(2.0)
		"given": await _given(o, e, quick)
		"refused":
			_swap(o, int(e.id))
			v.hud.banner("The gods didn't take him", "%s found nobody to ride at. %s %d will" % [o.w.leader(e.side), "We lose" if ours else "Rome loses", -Once.REFUSED], "red" if ours else "gold")
			await v.wait(1.7)
		"mark":
			var at := v.field.cell_pos(v.b.map.cells[int(e.i)])
			o._place_engines()
			if not ours: await v._follow(at)
			v._ripple(at, HexMap.HW * 1.5)
			Audio.sfx("order")
			if not ours:
				v.hud.banner("His engines have their mark", "The stones come down there as his next turn begins", "red")
				await v.wait(1.2)
		"fall": await _fall(o, e, quick)
		"over": v._pop(v.field.cell_pos(v.b.map.cells[int(e.i)]) + UP * 3.0, "They're ordinary men again", UIKit.CREAM, 1.0)

static func said(o: OnceView, e: Dictionary) -> Array:
	var ours: bool = e.side == "A"
	match str(e.k):
		"king": return ["Alexander is here", "He can charge from your next turn, and he stays %d turns" % Once.STAYS] if ours else ["The dead king is here", "He charges next turn. Look for the red road and keep off it"]
		"vow": return ["You've given yourself to the dead", "Ride at them within %d turns" % Once.STAYS] if ours else ["%s has given himself to the dead" % o.him(), "He'll ride at us alone. Don't be in a straight line from him"]
		"beasts": return ["The elephants are here", "From next turn each can be let loose once"] if ours else ["He has brought up elephants", "They come straight over us next turn. Look for the red roads and keep off them"]
	return ["The engines are up", "Their stones fall as your next turn begins"] if ours else ["He has brought up the engines of Dionysius", "The red hexes are where the stones come down. Be somewhere else"]

# ------------------------------------------------------------------ how they come

## which way his enemies lie from here
static func _ahead(o: OnceView, at: Vector3, side: String) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for u in o.v.b.side_units("B" if side == "A" else "A"):
		var p := o.v.field.cell_pos(o.v.b.hex_of(u))
		if p.distance_to(at) < 30.0: sum += p; n += 1
	var way := (sum / n - at if n else o.v._centre("B" if side == "A" else "A") - at) * Vector3(1, 0, 1)
	return way.normalized() if way.length() > 0.5 else Vector3.FORWARD

static func _spawned(o: OnceView, id: int, from := Vector3.INF) -> UnitNode:
	var u := o.v.b.unit_by_id(id)
	if u == null: return null
	var n := o.v._spawn(o.v.b.unit_view(u), false)
	if from != Vector3.INF: n.position = from
	return n

## as many metres behind where they stop as there is dry, level ground for
static func _back(v: BattleView, to: Vector3, ahead: Vector3, far: float) -> Vector3:
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var way := (-ahead).rotated(UP, turn)
		var ok := true
		for k in range(1, 6):
			var p := to + way * far * k / 5.0
			var y := v.field.height_at(p.x, p.z)
			if y < Field.WATER_Y + 0.1 or absf(y - to.y) > 3.0: ok = false; break
		if ok: return to + way * far
	return to - ahead * 4.0

static func _come(f: PieceFilm, who: Array, mps: float) -> void:
	# who: [node, from, to]
	var v := f.view
	for x: Array in who:
		var n: UnitNode = x[0]
		n.pace = f.pace
		if n.beasts: n.anim_move(true, mps)
		else: n.march(mps)
	var gone := 0.0
	var hoof := 0.0
	var whole := 0.0
	for x: Array in who: whole = maxf(whole, (x[1] as Vector3).distance_to(x[2]))
	while gone < whole and f.on():
		await f._frame()
		if not f.on(): break
		var d := f.get_process_delta_time() * f.pace
		gone += mps * d * clampf((whole - gone) / 2.5 + 0.2, 0.2, 1.0)
		hoof += d
		for x: Array in who:
			var n: UnitNode = x[0]
			if not is_instance_valid(n): continue
			var long := (x[1] as Vector3).distance_to(x[2])
			var p := f.ground((x[1] as Vector3).lerp(x[2], clampf(gone / maxf(long, 0.01), 0.0, 1.0)))
			var way: Vector3 = x[2] - x[1]
			n.position = p
			n.body.rotation.y = atan2(way.x, way.z) + PI
			if hoof > 0.09: Fx.of(v).dust(p - way.normalized() * randf_range(0.5, 2.5), 2.6, 1.4, 1.7, 2.0); Fx.of(v).clods(p, 2.0, 3.0)
		if hoof > 0.09: hoof = 0.0
	for x: Array in who:
		var n: UnitNode = x[0]
		if not is_instance_valid(n): continue
		n.position = x[2]
		if n.beasts: n.anim_settle()
		else: n.march(0.0)

static func _cheers(o: OnceView, at: Vector3, side: String, far: float) -> void:
	for u in o.v.b.side_units(side):
		var n: UnitNode = o.v.nodes.get(u.id)
		if n and not u.routed and not n.out and n.position.distance_to(at) < far: n.anim_cheer(); o.v._settle_later(n, 2.4)

## A place to see `at` from with no company, wall or tree in the way: out in front of it if it can be, low rather than high, and as near as `near`.
## `mine` are the ones it's about, who may stand anywhere
static func _eye(f: PieceFilm, at: Vector3, ahead: Vector3, mine: Array, near: float) -> Vector3:
	var v := f.view
	var men: Array[Vector3] = []
	for id: int in v.nodes: if not id in mine and is_instance_valid(v.nodes[id]) and (v.nodes[id] as UnitNode).hp > 0.0: men.append((v.nodes[id] as UnitNode).position)
	var stone := f._stone_near(at)
	var best := f.ground(at + ahead * near, 3.0)
	var least := INF
	for i in 24:
		var turn := i * TAU / 24.0
		var out := ahead.rotated(UP, turn)
		var off := absf(wrapf(turn, -PI, PI))
		for r: float in [1.0, 1.3, 0.75]:
			for high: float in [1.7, 2.8, 4.2, 5.8]:
				var p := f.ground(at + out * near * r, high)
				# three quarters on is the best of him, straight on next, and the back of his head the worst
				var s := absf(off - 0.45) * 0.5 + (high - 1.7) * 0.28 + absf(r - 1.0) * 0.8 + f._bad(p, at, false) * 0.4
				if p.y > at.y + high + 2.0: s += 1.0
				for m in men:
					var side := Geometry2D.get_closest_point_to_segment(Vector2(m.x, m.z), Vector2(p.x, p.z), Vector2(at.x, at.z))
					var gap := side.distance_to(Vector2(m.x, m.z))
					if gap > 2.6: continue
					var k := side.distance_to(Vector2(p.x, p.z)) / maxf(near * r, 0.1)
					var over := lerpf(p.y, at.y + 1.6, k) - m.y
					# their spears stand up over their heads, and so nobody may be right under the lens
					if over < (3.4 if k < 0.3 else 2.3): s += (3.0 if k < 0.3 else 1.6) * (1.0 - gap / 3.2)
				if _walled(stone, at + UP * 1.8, p): s += 4.0
				if s < least: least = s; best = p
	return best

static func _walled(stone: Array, at: Vector3, p: Vector3) -> bool: return KingCharge._shut(stone, at, p)

## our own men stand aside for whoever is coming through them
static func _lane(v: BattleView, side: String, from: Vector3, to: Vector3, not_: Array) -> Array:
	var out := []
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	for id: int in v.nodes:
		var u: UnitNode = v.nodes[id]
		if id in not_ or not is_instance_valid(u) or u.info.side != side or u.out: continue
		var q := u.position - from
		if absf(q.dot(way.cross(UP))) < 2.8 and q.dot(way) > -2.0 and q.dot(way) < from.distance_to(to) + 2.0: u.open_lane(from, way, 2.6); out.append(u)
	return out

## he comes up from the rear at a canter, straight at the lens, and pulls the grey up on its hind legs
static func _king(o: OnceView, e: Dictionary) -> void:
	var v := o.v
	var id := int(e.ids[0])
	var to := v.field.cell_pos(v.b.hex_of(v.b.unit_by_id(id)))
	var ahead := _ahead(o, to, e.side)
	var from := _back(v, to, ahead, 17.0)
	var n := _spawned(o, id, from)
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	var f := PieceFilm.open(v)
	var eye := _eye(f, to, way, [id], 7.5)
	var aside := _lane(v, e.side, from, to, [id])
	Audio.sfx("gallop", Vector3.INF, 2.0)
	await f.go_in(eye, from.lerp(to, 0.4) + UP * 1.9, 0.9, 40.0)
	if not f.on(): return
	f.move(eye + UP * 0.25, to + UP * 1.95, 1.7)
	await _come(f, [[n, from, to]], 9.5)
	if not f.on(): return
	n.rear()
	Audio.sfx("rear", to, 1.0)
	f.slow(0.3)
	_cheers(o, to, e.side, 26.0)
	await f.rest(0.55)
	Audio.sfx("king_charge" if e.side == "A" else "fear_cry", to, -3.0)
	f.move(eye.lerp(to + UP * 1.9, 0.38), to + UP * 2.1, 1.3)
	await f.rest(1.35)
	if is_instance_valid(n) and n.men.size() and n.men[0].alive: n.crowd.play(n.men[0].h, "ride_cheer")
	await f.rest(0.9)
	n.set_facing(v.b.unit_by_id(id).facing)
	for u: UnitNode in aside: if is_instance_valid(u): u.close_lane()
	await f.close(0.9)
	n.anim_settle()

## he gets up on a horse, and somebody hands him his cloak to put over his head
static func _vow(o: OnceView, e: Dictionary) -> void:
	var v := o.v
	var id := int(e.id)
	var u := v.b.unit_by_id(id)
	var at := v.field.cell_pos(v.b.hex_of(u))
	var ahead := _ahead(o, at, e.side)
	var f := PieceFilm.open(v)
	var eye := _eye(f, at + ahead * 1.6, ahead, [id], 5.5)
	Audio.sfx("heartbeat")
	await f.go_in(eye, at + UP * 1.7, 1.0, 36.0)
	if not f.on(): return
	var n := _swap(o, id, true)
	if n == null: return
	f._plates[n] = [0.0, 0.0]
	f._clear_plates(1.0)
	n.body.rotation.y = atan2(ahead.x, ahead.z) + PI
	Fx.of(v).dust(at, 8.0, 1.8, 1.2, 1.5)
	Audio.sfx("rear", at, -6.0)
	var lead := at + ahead * 2.0
	f.move(lead + (eye - lead) * 0.62 + UP * 0.35, lead + UP * 1.95, 1.8)
	await f.rest(1.1)
	Audio.sfx("linen", at, 3.0)
	if is_instance_valid(n): n.veil()
	f.slow(0.3)
	await f.rest(1.0)
	Audio.sfx("heartbeat")
	await f.rest(0.9)
	await f.close(0.9)

static func _beasts(o: OnceView, e: Dictionary) -> void:
	var v := o.v
	var who := []
	var mid := Vector3.ZERO
	for id: int in e.ids: mid += v.field.cell_pos(v.b.hex_of(v.b.unit_by_id(id)))
	mid /= maxi(1, e.ids.size())
	var ahead := _ahead(o, mid, e.side)
	var back := _back(v, mid, ahead, 11.0) - mid
	for id: int in e.ids:
		var to := v.field.cell_pos(v.b.hex_of(v.b.unit_by_id(id)))
		who.append([_spawned(o, id, to + back), to + back, to])
	var way := (-back * Vector3(1, 0, 1)).normalized()
	var f := PieceFilm.open(v)
	var eye := _eye(f, mid, way, e.ids, 12.0)
	Audio.sfx("rear", Vector3.INF, 1.0)
	await f.go_in(eye, mid + back * 0.4 + UP * 2.4, 0.9, 42.0)
	if not f.on(): return
	f.move(eye + UP * 0.3, mid + UP * 2.4, 2.4)
	var step := func() -> void:
		for i in 7:
			await f.rest(0.42)
			if not f.on(): return
			f.jolt(0.32); Audio.sfx("thud", mid, -7.0)
	step.call()
	await _come(f, who, 4.0)
	if not f.on(): return
	for x: Array in who: if is_instance_valid(x[0]): (x[0] as UnitNode).rear()
	Audio.sfx("rear", mid, 3.0)
	f.jolt(0.5)
	_cheers(o, mid, e.side, 24.0)
	await f.rest(1.7)
	await f.close(0.9)
	for x: Array in who:
		if not is_instance_valid(x[0]): continue
		(x[0] as UnitNode).set_facing(v.b.unit_by_id((x[0] as UnitNode).id).facing)
		(x[0] as UnitNode).anim_settle()

static func _engines(o: OnceView, e: Dictionary) -> void:
	var v := o.v
	o._place_engines()
	var mine := o.engines.filter(func(x: Dictionary) -> bool: return x.side == e.side)
	if mine.is_empty(): return
	var at: Vector3 = (mine[0].at + mine[-1].at) * 0.5
	at.y = v._height.call(at.x, at.z)
	var ahead: Vector3 = ((mine[0].to - at) * Vector3(1, 0, 1)).normalized()
	var f := PieceFilm.open(v)
	var eye := _eye(f, at, ahead, [], 6.5)
	Audio.sfx("rope", at)
	await f.go_in(eye, at + ahead * 1.0 + UP * 1.4, 1.0, 44.0)
	if not f.on(): return
	Audio.sfx("wagon_roll", at, -4.0)
	f.move(eye.lerp(at + UP * 2.0, 0.2) + UP * 0.4, at + UP * 1.8, 1.9)
	await f.rest(1.9)
	await f.close(0.9)

# ------------------------------------------------------------------ how they go

## his company as the rules have it now, on foot or in the saddle
static func _swap(o: OnceView, id: int, bare := false) -> UnitNode:
	var u := o.v.b.unit_by_id(id)
	if u == null or not u.alive(): return null
	var at: Vector3 = (o.v.nodes[id] as UnitNode).position if o.v.nodes.has(id) else o.v.field.cell_pos(o.v.b.hex_of(u))
	o.v._lift(id)
	var x := o.v.b.unit_view(u)
	x.bare = bare
	var n := o.v._spawn(x, false)
	n.position = at
	return n

static func _goes(o: OnceView, e: Dictionary, quick: bool) -> void:
	var v := o.v
	var n: UnitNode = v.nodes.get(int(e.id))
	var ours: bool = e.side == "A"
	var away: bool = Once.of(o.w, e.side).end == "carried"
	v.hud.banner("The Companions get the king away" if away else "The king goes back to his ship" if ours else "The dead king rides away", "" if not away else "He had one ride in him and the field is lost" if ours else "His army has broken round him", "" if away == ours and away else "gold")
	if n == null: return
	if quick: v._lift(int(e.id)); return
	await v._follow(n.position)
	Audio.sfx("gallop", n.position)
	var to := _back(v, n.position, _ahead(o, n.position, e.side), 16.0)
	await BreakShow._go(v, n, to, 9.0 * v.spd)
	if v.nodes.get(int(e.id)) == n: v._lift(int(e.id))
	await v.wait(0.5)

## he has ridden through them, and he isn't coming back
static func _given(o: OnceView, e: Dictionary, quick: bool) -> void:
	var v := o.v
	var at := v.field.cell_pos(v.b.map.cells[int(e.i)])
	var who := v.b.unit_by_id(int(e.id)).name
	var ours: bool = e.side == "A"
	if o._names.has(int(e.id)) and is_instance_valid(o._names[int(e.id)]): o._names[int(e.id)].visible = false
	if not quick:
		v._no_marks()
		var n: UnitNode = v.nodes.get(int(e.id))
		if n: at = n.position
		var ahead := _ahead(o, at, e.side)
		var f := PieceFilm.open(v)
		var eye := _eye(f, at, ahead, [int(e.id)], 6.5)
		await f.go_in(eye, at + UP * 1.2, 0.7, 42.0)
		if f.on():
			f.slow(0.6)
			Audio.sfx("body", at, 2.0)
			if is_instance_valid(n) and n.men.size(): n.set_hp(0.0); n.fall_all()
			await f.rest(1.0)
			f.move(eye + UP * 3.2, at + UP * 0.6, 2.4)
			Audio.sfx("horn")
			_cheers(o, at, e.side, 26.0)
			await f.rest(1.8)
			await f.close(0.9)
	v.hud.banner("%s is dead" % who, "It's what he wanted. For %d turns %s near here don't run and hit %d%% harder" % [Once.GIVEN_FOR, "ours" if ours else "his men", roundi((Once.HARDER - 1.0) * 100)], "gold" if ours else "red")
	await v.wait(2.0)

# ------------------------------------------------------------------ the stones

static func _fall(o: OnceView, e: Dictionary, quick: bool) -> void:
	var v := o.v
	var c: Cell = v.b.map.cells[int(e.i)]
	var ours: bool = e.side == "A"
	var t := "Nobody was there" if e.ids.is_empty() else "They hit %s" % OnceView._n(e.ids.size(), "company", "companies")
	if quick: v.hud.banner("The stones come down", t, "gold" if ours else "red"); await v.wait(0.8); return
	var at := v.field.cell_pos(c)
	v.field.clear_marks(OnceView.LAYER)
	var mine := o.engines.filter(func(x: Dictionary) -> bool: return x.side == e.side)
	var gun: Vector3 = mine[0].at if mine.size() else at + Vector3(0, 0, 24)
	var in_from := ((at - gun) * Vector3(1, 0, 1)).normalized()
	if in_from.length() < 0.5: in_from = Vector3.FORWARD
	var side := in_from.cross(UP)
	var pace := maxf(v.spd, 0.1)
	var f: PieceFilm = null
	if e.ids.size() or not ours:
		# from beside whoever it is coming down on, looking back up at it
		f = PieceFilm.open(v)
		var eye := _eye(f, at, in_from, e.ids, 9.5)
		await f.go_in(eye, at + UP * 3.2, 0.9, 46.0)
		if not f.on(): return
		f.move(eye + UP * 0.3, at + UP * 1.0, 1.5)
	else: await v._follow(at)
	for i in mine.size():
		(mine[i].rig as BeastRig).attack(true)
		Audio.sfx("deck_shot", mine[i].at, -4.0)
	await v.get_tree().create_timer(0.45 / pace).timeout
	Audio.sfx("stone_fall", at, 1.0)
	var land := func(q: Vector3) -> void:
		Fx.of(v).dust(q, 16.0, 1.3, 2.0, 2.2, 0.0, UP * 1.6, 0.5)
		Fx.of(v).clods(q, 7.0, 6.0)
		if f and f.on(): f.jolt(0.8)
		else: Fx.shake(v, 0.35, q)
	var spots: Array[Vector3] = [at + side * 0.7, at - side * 0.9 + in_from * 0.6, at - in_from]
	for a: Cell in v.b.map.neighbors(c): if a.cost() < 99: spots.append(v.field.cell_pos(a) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	for i in spots.size():
		var to := spots[i]
		to.y = maxf(v.field.height_at(to.x, to.z), Field.WATER_Y) + 0.15
		PieceBFilms._stone(v.feats, to - in_from * 30.0 + UP * 22.0, to, 0.95 / pace, 5.0, (0.12 * i + randf() * 0.08) / pace, 1.4, land)
	await v.get_tree().create_timer(1.02 / pace).timeout
	if f and not f.on(): return
	Audio.sfx("collapse", at, 0.0)
	if f: f.slow(0.35)
	var hurt := {}
	for id: int in e.ids:
		var n: UnitNode = v.nodes.get(id)
		if n == null: continue
		var mid := v.field.cell_near(n.position.x, n.position.z) == c
		var dmg := Once.HIT if mid else Once.ROUND
		var left := maxf(0.0, n.hp - dmg)
		v._pop(n.position + UP * 3.4, "-%d" % mini(dmg, roundi(n.hp)), UIKit.GOLD if n.info.side == "B" else Color("#ff9060"), 1.3 if mid else 1.0)
		o.shown(id)
		if mid and not n.beasts: n.ride_down(n.position - in_from * 2.0, in_from, 9.0, left); hurt[id] = n
		else: n.anim_hurt(); n.set_hp(left)
	Audio.sfx("body", at, 0.0)
	await v.wait(1.3)
	if f and f.on(): await f.close(0.9)
	for id: int in hurt: if is_instance_valid(hurt[id]) and (hurt[id] as UnitNode).hp > 0.0: v._settle_later(hurt[id], 0.6)
	v.hud.banner("The stones come down", t + (". %d left" % int(e.left) if ours else ""), "gold" if ours else "red")
	await v.wait(0.8)
