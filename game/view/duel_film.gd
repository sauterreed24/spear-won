class_name DuelFilm
extends RefCounted
## Two generals between two armies, seen from beside them: the camera looks for the side with no wall, tree or crowd in the way and stays on them till it's
## settled. BattleView._duel asks for it a piece at a time. The panel with the three choices is lifted out of the screen's own things, which are put
## away while a film is on.

const UP := Vector3.UP
const SECONDS := 9            ## of his men who come out with him

var v: BattleView
var f: PieceFilm
var h: UnitNode
var g: UnitNode
var _over: CanvasLayer
var _eye: Vector3
var _far: Vector3
var _was: Array = []       ## [node, where it stood, which way it faced] while the two of them are out between the lines

static func open(view: BattleView, him: UnitNode, his: UnitNode) -> DuelFilm:
	var d := DuelFilm.new()
	d.v = view; d.h = him; d.g = his
	return d

func _mid() -> Vector3: return (h.position + g.position) * 0.5 + UP * 1.7
## where the lens points: under them, so that they stand clear of the panel
func _look() -> Vector3: return _mid() - UP * 1.15

func begin() -> void:
	f = PieceFilm.open(v)
	f.set_process_input(false)       # a click is an answer here, and never means get on with it
	_walk_out()
	if _was.size(): _room(h, g); _room(g, h)
	_over = CanvasLayer.new()
	_over.layer = 5
	f.add_child(_over)
	v.hud.duel_lift(_over)
	var big := g.kit == "ele" or g.kit == "chariot"
	_eye = _find(9.5 if big else 7.5)
	_far = _mid() + (_eye - _mid()) * 1.25 + UP * 0.8
	f.cut(_far, _look(), 42.0)
	f._letterbox(1.0)
	f.move(_eye, _look(), 3.5)
	await f.rest(0.5)

func on() -> bool: return f != null and is_instance_valid(f) and f.on()

## The two of them come out to the nearest open ground with their guards behind them, and everybody else is left to watch. Only the picture moves: by the
## rules they're where they were, and close() puts them back
func _walk_out() -> void:
	var b := v.b
	var a := b.unit_by_id(h.id)
	var d := b.unit_by_id(g.id)
	var mid := b.hex_of(d)
	var best: Array = []
	var least := INF
	for c in b.map.within(mid, 5):
		if not _open(c): continue
		for n in b.map.neighbors(c):
			if not _open(n): continue
			var s := HexMap.dist(c, a) + HexMap.dist(n, d) * 1.0
			for x in b.map.neighbors(c) + b.map.neighbors(n):
				if x.t in ["town", "wall", "gate", "fort", "mount", "forest"]: s += 0.7
				if x.water(): s += 0.2
			for u in b.units: if u.alive() and u != a and u != d and mini(HexMap.dist(u, c), HexMap.dist(u, n)) <= 1: s += 0.6
			if absf(v.field.cell_pos(c).y - v.field.cell_pos(n).y) > 1.0: s += 2.0
			if s < least: least = s; best = [c, n]
	if best.is_empty(): return
	for x: Array in [[h, a, best[0], best[1]], [g, d, best[1], best[0]]]:
		var n: UnitNode = x[0]
		_was.append([n, n.position, x[1].facing])
		n.position = v.field.cell_pos(x[2])
		n.set_facing(HexMap.dir_to(x[2], x[3]), true)
		n.anim_settle()

## a general has forty men round him. A handful of them stay, well behind, and the ground between is his
func _room(n: UnitNode, other: UnitNode) -> void:
	if n.men.size() < 8 or n.beasts: return
	var to := other.position
	var far := func(m: Dictionary) -> float: return (n._stand_xf() * (m.off as Vector3)).distance_to(to)
	var L := n.men.slice(1).filter(func(m: Dictionary) -> bool: return m.alive)
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return far.call(x) > far.call(y))
	for m: Dictionary in L.slice(SECONDS): f._unseen.append([n, m])

func _open(c: Cell) -> bool:
	if c.t in ["town", "wall", "gate", "fort", "forest", "mount", "camp"] or c.water() or c.cost() >= 99 or c.edge or c.fire > 0: return false
	var u := v.b.unit_at(c)
	return u == null or u.id in [h.id, g.id]

func _walk_back() -> void:
	for x: Array in _was:
		if not is_instance_valid(x[0]): continue
		(x[0] as UnitNode).position = x[1]
		(x[0] as UnitNode).set_facing(x[2], true)
		(x[0] as UnitNode).anim_settle()
	_was.clear()

## all round them, nearly side on for choice, low, and with nobody and nothing between
func _find(near: float) -> Vector3:
	var mid := _mid()
	var out := (g.position - h.position) * Vector3(1, 0, 1)
	var stone := f._stone_near(mid)
	var best := f.ground(mid + out.normalized().rotated(UP, PI * 0.5) * near, 2.6)
	var least := INF
	for i in 24:
		var turn := i * TAU / 24.0
		var to := out.normalized().rotated(UP, turn)
		for r: float in [1.0, 1.25]:
			for high: float in [2.0, 3.2, 4.8, 6.6]:
				var p := f.ground(mid + to * near * r, high)
				var s := absf(to.dot(out.normalized())) * 1.4 + (high - 2.0) * 0.22 + (r - 1.0) + f._bad(p, mid, false) * 0.5
				if KingCharge._shut(stone, h.position + UP * 1.6, p): s += 3.0
				if KingCharge._shut(stone, g.position + UP * 1.6, p): s += 3.0
				for id: int in v.nodes:
					var n: UnitNode = v.nodes[id]
					if n == h or n == g or not is_instance_valid(n) or n.hp <= 0.0: continue
					var at := Geometry2D.get_closest_point_to_segment(Vector2(n.position.x, n.position.z), Vector2(p.x, p.z), Vector2(mid.x, mid.z))
					var gap := at.distance_to(Vector2(n.position.x, n.position.z))
					var k := at.distance_to(Vector2(p.x, p.z)) / (near * r)
					if gap < 2.6 and k < 0.85 and lerpf(p.y, mid.y, k) - n.position.y < 3.2: s += 1.6 * (1.0 - gap / 3.4)
				if s < least: least = s; best = p
	return best

## the blow: the lens goes in with them, and out again after it
func blow(hard: bool) -> void:
	if not on(): return
	f.move(_eye.lerp(_mid(), 0.22), _look() + UP * 0.3, 0.3)
	if hard: f.jolt(0.9)
	else: f.jolt(0.4)
## it's between the two of them, so nobody else falls down for it. When one of them dies his men are the rules' business again
func guards() -> void:
	for n: UnitNode in [h, g]:
		var u := v.b.unit_by_id(n.id)
		n.spared = n.men.size() if u and u.alive() else 0
func after() -> void: if on(): f.move(_eye, _look(), 1.1)

## who came off best: he gets the last of the picture, with his men behind him
func end(won: bool, lost: bool) -> void:
	if on() and (won or lost):
		var n := h if won else g
		n.anim_cheer()
		for id: int in v.nodes:
			var o: UnitNode = v.nodes[id]
			if is_instance_valid(o) and o != n and o.side == n.side and o.position.distance_to(n.position) < HexMap.HW * 2.6: o.anim_cheer()
		var to := n.position + UP * 2.0
		f.move(to + (_eye - _mid()) * 0.85, to, 0.8)
		await f.rest(1.9)
	close()

func close() -> void:
	v.hud.duel_lift(null)
	for n: UnitNode in [h, g]: if is_instance_valid(n): n.spared = 5 if n.info.get("king", false) else 0
	_walk_back()
	if on(): await f.close(0.8)
