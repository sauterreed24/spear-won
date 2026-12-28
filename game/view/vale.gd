class_name Vale
extends RefCounted
## The land of a battle fought round a bowl (Ring): a green floor, wooded slopes climbing from it to a path along the rim, a
## gully for each way out, and the hills falling away outside into mist. On the other maps mountains are bare peaks taller than
## anything near them. Here they would hide the paths, so Field asks this instead for its heights, tracks, soil and trees.
## Everything is worked out once, when the field is built.

const CLIMB := [0.95, 2.1, 3.9, 5.6]          ## how high a way's four hexes lie: the trees, the mouth, the neck, the top
const RIM := 6.5
const SLOPE := [0.0, 2.6, 5.0, 6.6, 7.0]      ## and the woods between the ways, by hexes from the bowl
const PATH := 2.05                            ## the tracks here, against a cart track on the other maps
const PINES := 0.62                           ## of the trees are pines, and the rest have turned

var ways: Array = []           ## Ring's: {k, n, trees, mouth, neck, top, rim}
var step := {}                 ## cell index -> [way, step]
var rim := {}
var bowl := {}
var mid := Vector2.ZERO        ## the middle of the bowl
var _in := PackedInt32Array()  ## hexes to the bowl, for every cell
var _by := PackedInt32Array()  ## and to the rim
var _out := PackedByteArray()  ## 1 outside the rim

## null for any other battle
static func of(b: Battle) -> Vale:
	if b == null or not Ring.on(b): return null
	var g := Ring.ground(b)
	var v := Vale.new()
	v.ways = g.ways; v.step = g.step; v.rim = g.rim; v.bowl = g.bowl
	var n := b.map.cells.size()
	for i: int in v.bowl: v.mid += b.map.world(b.map.cells[i]) / v.bowl.size()
	v._in = _steps(b.map, v.bowl, {})
	v._by = _steps(b.map, v.rim, {})
	# what can be reached from the bowl without crossing the rim is inside
	var within := _steps(b.map, v.bowl, v.rim)
	v._out.resize(n)
	for i in n: v._out[i] = 1 if within[i] < 0 and not v.rim.has(i) else 0
	return v

static func _steps(m: HexMap, from: Dictionary, wall: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(m.cells.size()); out.fill(-1)
	var line: Array[Cell] = []
	for i: int in from: out[i] = 0; line.append(m.cells[i])
	while line.size():
		var next: Array[Cell] = []
		for c in line:
			for o in m.neighbors(c):
				if out[o.i] >= 0 or wall.has(o.i): continue
				out[o.i] = out[c.i] + 1
				next.append(o)
		line = next
	return out

func outside(c: Cell) -> bool: return _out[c.i] == 1

## instead of the peaks and the high country they stand in
func shape(f: Field) -> void:
	f._peak.resize(f.map.cells.size()); f._peak.fill(0.0)
	f._lift.resize(f.map.cells.size()); f._lift.fill(0.0)
	for c in f.map.cells:
		var r := RandomNumberGenerator.new()
		r.seed = c.i * 92821 + 5
		if step.has(c.i): f.heights[c.i] = CLIMB[step[c.i][1]]
		elif rim.has(c.i): f.heights[c.i] = RIM
		elif outside(c): f.heights[c.i] = maxf(3.0, RIM - 0.4 - 1.3 * _by[c.i]) + r.randf_range(-0.5, 0.6)
		elif not bowl.has(c.i): f.heights[c.i] = SLOPE[mini(_in[c.i], 4)] + r.randf_range(0.0, 0.9)

func rough(c: Cell) -> float: return 0.12 if bowl.has(c.i) or rim.has(c.i) or step.has(c.i) else 0.35

const WOODED := [0.0, 0.3, 0.42, 0.04, 0.03, 0.0, 0.3, 0.3, 0.8]
const TRODDEN := [0.0, 0.5, 0.25, 0.3, 0.0, 0.0, 0.1, 0.0, 0.5]
const FLOOR := [0.0, 0.1, 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]
func soil(c: Cell) -> Array:
	if c.water(): return Field.LAYER_W[c.t]
	return FLOOR if bowl.has(c.i) else TRODDEN if rim.has(c.i) or step.has(c.i) else WOODED

## the path along the rim, all the way round, and the six that come up to it from the bowl
func tracks(f: Field) -> Array:
	var out := []
	var loop: Array[Vector2] = []
	for k in 40:
		# in every direction from the middle, where the rim is
		var a := TAU * k / 40.0
		var d := Vector2(cos(a), sin(a))
		var at := Vector2.ZERO
		var w := 0.0
		for i: int in rim:
			var p: Vector2 = f._ctr[i] - mid
			var g := maxf(0.0, 1.0 - absf(d.angle_to(p)) / 0.3)
			g *= g
			at += p.length() * d * g
			w += g
		if w > 0.0: loop.append(mid + at / w)
	for i in loop.size(): _bend(f, out, loop[i - 1].lerp(loop[i], 0.5), loop[i], loop[i].lerp(loop[(i + 1) % loop.size()], 0.5))
	for w: Dictionary in ways:
		var p: Array[Vector2] = []
		for s: String in ["trees", "mouth", "neck", "top", "rim"]: p.append(f._ctr[w[s]])
		var foot := p[0] + (p[0] - p[1]).normalized() * 5.0
		_bend(f, out, foot, p[0].lerp(foot, 0.4), p[0], 0.6)
		_bend(f, out, p[0], p[1], p[2])
		_bend(f, out, p[2], p[3], p[4])
	return out

func _bend(f: Field, out: Array, a: Vector2, m: Vector2, b: Vector2, from := 1.0) -> void:
	var was := a
	for s in range(1, 5):
		var t := s / 4.0
		var q := a.lerp(m, t).lerp(m.lerp(b, t), t)
		q += Vector2(f.warp.get_noise_2d(q.x * 1.3, q.y * 1.3), f.warp.get_noise_2d(q.y * 1.3 + 40.0, q.x * 1.3)) * 0.8 * sin(PI * t)
		out.append([was, q, PATH * lerpf(from, 1.0, (s - 1) / 4.0), PATH * lerpf(from, 1.0, t)])
		was = q

## woods on a mountain hex: pines, with some oak among them that has turned. The trees nearest a path are the small ones,
## and none stands where from the side the battle opens on it would lie over a path
func plant(f: Field, c: Cell, r: RandomNumberGenerator, dens: float) -> void:
	var ctr := f.map.world(c)
	var out := outside(c)
	for k in (3 if not out else 2):
		var a := TAU * (k + r.randf() * 0.7) / 3.0
		var p := ctr + Vector2(cos(a), sin(a)) * r.randf_range(0.9, 2.3)
		var near := _clear(f, p)
		if near < 3.1 or _open_side(f, p): continue
		var s := lerpf(0.5, 0.86, smoothstep(3.0, 6.0, near)) * r.randf_range(0.85, 1.12)
		# from the north, which is where the battle is looked at from, a tree hides what lies south of it
		if [2.5, 4.6, 6.6].any(func(d: float) -> bool: return _clear(f, p + Vector2(0, d * s)) < 1.7): continue
		EnvProps._tree(f, "pine_dark" if r.randf() < PINES else ["oak_gold", "oak_rust", "oak"][r.randi() % 3], p, s, r)
	for k in int((3 if not out else 1) * dens):
		var p := ctr + EnvProps._ring(r, 0.6, 2.6)
		if _clear(f, p) > 2.5 and not _open_side(f, p): EnvProps._bush(f, ["maquis_1", "broom_0", "maquis_0"][r.randi() % 3], p, r.randf_range(0.5, 1.0), r)

## where the shields go when a company lays them down on a way: beside the mouth of it. t, m: the trees and the mouth
static func pile(t: Vector2, m: Vector2) -> Vector2:
	var up := (m - t).normalized()
	return m + Vector2(-up.y, up.x) * 2.35 + up * 1.6
## nothing grows there or just above it, so that it can be seen from the path
func _open_side(f: Field, p: Vector2) -> bool:
	for w: Dictionary in ways:
		var t := f._ctr[w.trees]; var m := f._ctr[w.mouth]
		var at := pile(t, m)
		if Field._seg_dist(p, at, at + (m - t).normalized() * 6.0) < 3.6: return true
	return false

## metres to the nearest path, as far as it matters
func _clear(f: Field, p: Vector2) -> float:
	var c := f.cell_near(p.x, p.y)
	if not _tracks.has(c.i):
		_tracks[c.i] = f._roads.filter(func(s: Array) -> bool: return Field._seg_dist(f._ctr[c.i], s[0], s[1]) < 9.0)
	var best := 9.0
	for s: Array in _tracks[c.i]: best = minf(best, Field._seg_dist(p, s[0], s[1]))
	return best
var _tracks := {}

## mist lies in the valleys outside and never comes over the rim: 0 to 1
func mist_at(f: Field, x: float, z: float) -> float:
	var p := Vector2(x, z)
	var far := INF
	for i: int in rim: far = minf(far, p.distance_squared_to(f._ctr[i]))
	return smoothstep(4.0, 15.0, sqrt(far)) if f.cell_at_world(x, z) == null or outside(f.cell_at_world(x, z)) else 0.0
