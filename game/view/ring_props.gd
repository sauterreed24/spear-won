class_name RingProps
extends Node3D
## What stands beside the six ways out at the Caudine Forks: the pines sawn nearly through, their stumps, what's left of them
## when an axe has been at them, the shields that were laid down, and the shepherds who hold spare ones up.
## Everything of a kind is one MultiMesh, and only what moves is moved.

const EACH := 6                  ## pines to a way, three on each side
const SAWN := 0.55               ## metres up the trunk
const TALL := 5.0
const LOGS := 2                  ## what is left of each, when it has been cut up
const HEAP := 30                 ## shields to a pile at the most
const BAND := 12
const BARK := Color("#4a3524")
const WOOD := Color("#e2c58c")
const GROUP := 9950

var v: BattleView
var f: Field
var ways: Array = []             ## Ring's, with what is worked out here: at, up, side (Vector3)
var _pines: MultiMesh
var _logs: MultiMesh
var _heaps: MultiMesh
var _roots: Array[Transform3D] = []
var _falls: Array = []           ## [axis, angle] each pine falls by
var down: Array[float] = []      ## how far each way's trees are down, 0 to 1
var left: Array[int] = []        ## and how many of them are still whole
var heaped: Array[int] = []
var _bands := {}                 ## way -> [handles]
var _flying: Array = []          ## [index, from, to, seconds, wait]

func _init(view: BattleView, list: Array) -> void:
	v = view
	f = view.field
	name = "RingProps"
	ways = list.duplicate(true)
	for w: Dictionary in ways:
		var t := f.cell_pos(v.b.map.cells[w.trees]); var m := f.cell_pos(v.b.map.cells[w.mouth])
		w.at = t
		w.up = Vector3(m.x - t.x, 0, m.z - t.z).normalized()
		w.side = Vector3(-w.up.z, 0, w.up.x)
		down.append(0.0); left.append(EACH); heaped.append(0)
	_plant()

func _many(mesh: Mesh, n: int, colours := false, mat: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colours
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat: mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-20, -10, -20), Vector3(240, 60, 240))
	add_child(mi)
	return mm

const NONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -40, 0))

func _plant() -> void:
	var n := ways.size() * EACH
	_pines = _many(EnvProps.model(EnvProps.PROPS + "vegetation.glb", "pine_1#dark"), n)
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 0.9
	var stumps := _many(_timber(0.24, SAWN, 0.09), n, false, wood)
	_logs = _many(_timber(0.2, 1.7, 0.05), n * LOGS, false, wood)
	var r := RandomNumberGenerator.new()
	r.seed = 321
	for w: Dictionary in ways:
		for i in EACH:
			var s := 1.0 if i % 2 else -1.0
			var p: Vector3 = w.at + w.side * s * r.randf_range(2.75, 3.1) + w.up * (float(i / 2) - 1.0) * 1.5 + w.up * r.randf_range(-0.3, 0.3)
			p.y = f.height_at(p.x, p.z) - 0.05
			var k := r.randf_range(0.76, 0.86)
			var stand := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(k, k * 1.06, k)), p + Vector3(0, SAWN * 0.6, 0))
			_roots.append(stand)
			var to: Vector3 = (-w.side * s + w.up * r.randf_range(-0.3, 0.3)).normalized()
			var tip := p + to * TALL
			var lies := PI / 2 + atan((p.y + SAWN - maxf(f.height_at(tip.x, tip.z), p.y - 1.0) - 0.75) / TALL)
			_falls.append([Vector3.UP.cross(to).normalized(), lies])
			var at: int = w.k * EACH + i
			stumps.set_instance_transform(at, Transform3D(Basis(Vector3.UP, r.randf() * TAU), p))
			for l in LOGS: _logs.set_instance_transform(at * LOGS + l, NONE)
		_set_pines(w.k)
	_heaps = _many(scutum(), ways.size() * HEAP, true, Fx.shield_paint())
	_heaps.visible_instance_count = 0

## a round of timber standing on its end, bark outside and pale where the saw went
static func _timber(r: float, h: float, band: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for i in n:
		var a := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)); var z := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		for x: Array in [[0.0, h - band, BARK, 1.0], [h - band, h, WOOD, 1.06]]:
			for q: Array in [[a, x[0]], [z, x[1]], [a, x[1]], [a, x[0]], [z, x[0]], [z, x[1]]]:
				st.set_color(x[2]); st.set_normal(q[0]); st.add_vertex(q[0] * r * float(x[3]) + Vector3(0, q[1], 0))
		for q: Vector3 in [Vector3(0, h, 0), a * r * 1.06 + Vector3(0, h, 0), z * r * 1.06 + Vector3(0, h, 0)]: st.set_color(WOOD); st.set_normal(Vector3.UP); st.add_vertex(q)
		for q: Vector3 in [Vector3.ZERO, z * r, a * r]: st.set_color(WOOD); st.set_normal(Vector3.DOWN); st.add_vertex(q)
	return st.commit()

# ------------------------------------------------------------------ the trees

func _set_pines(w: int) -> void:
	for i in EACH:
		var at := w * EACH + i
		var x := _roots[at]
		if i < EACH - left[w]:
			# cut up. When they're through, what blocked the middle lies along the sides
			_pines.set_instance_transform(at, NONE)
			continue
		var k := clampf(down[w] * 1.35 - 0.07 * i, 0.0, 1.0)
		var fall: Array = _falls[at]
		var a: float = fall[1] * (k * k * k * (1.0 if k < 1.0 else 1.0))
		if a > 0.0:
			var hinge := x.origin + Vector3(0, SAWN * 0.4, 0)
			var turn := Basis(fall[0], a)
			x = Transform3D(turn * x.basis, hinge + turn * (x.origin - hinge))
		_pines.set_instance_transform(at, x)

## how it stands in the rules, with nothing to be seen of how it came to that
func set_way(w: int, is_down: bool, hp: float, open: bool) -> void:
	var n := 0 if open else ceili(EACH * clampf(hp, 0.0, 1.0)) if is_down else EACH
	var k := 1.0 if is_down else 0.0
	if n == left[w] and k == down[w]: return
	down[w] = k
	chop(w, n, false)

## down they come, over `sec` seconds
func fall(w: int, sec: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: down[w] = k; _set_pines(w), 0.0, 1.0, sec)
	await tw.finished

## only so many of them are left whole
func chop(w: int, n: int, dust := true) -> void:
	var was := left[w]
	left[w] = n
	_set_pines(w)
	var r := RandomNumberGenerator.new()
	for i in EACH:
		var at := w * EACH + i
		r.seed = at * 77 + 3
		for l in LOGS:
			if i >= EACH - n: _logs.set_instance_transform(at * LOGS + l, NONE); continue
			var s := 1.0 if (i + l) % 2 else -1.0
			var p: Vector3 = ways[w].at + ways[w].side * s * r.randf_range(1.7, 2.7) + ways[w].up * r.randf_range(-2.2, 2.2)
			p.y = f.height_at(p.x, p.z) + 0.17 + (0.3 if r.randf() < 0.25 else 0.0)
			var along: Vector3 = (ways[w].up + ways[w].side * r.randf_range(-0.5, 0.5)).normalized()
			_logs.set_instance_transform(at * LOGS + l, Transform3D(Basis(Quaternion(Vector3.UP, along)), p - along * 0.8))
	if dust and was > n: Fx.of(v).dust(ways[w].at + Vector3(0, 0.4, 0), 6.0, 1.6, 0.8, 1.2)

# ------------------------------------------------------------------ the shields on a pile

func pile_at(w: int) -> Vector3:
	var q := Vale.pile(f._ctr[ways[w].trees], f._ctr[ways[w].mouth])
	var p := Vector3(q.x, 0, q.y)
	p.y = f.height_at(p.x, p.z)
	return p

func _heap_xf(w: int, i: int) -> Transform3D:
	var r := RandomNumberGenerator.new()
	r.seed = w * 1000 + i
	var row := 0
	var n := i
	for wide: int in [14, 9, 5, 2]:
		if n < wide: break
		n -= wide; row += 1
	var out: float = [1.35, 0.9, 0.5, 0.15][mini(row, 3)] * sqrt(r.randf_range(0.25, 1.0))
	var a := r.randf() * TAU
	var p := pile_at(w) + Vector3(cos(a) * out, 0, sin(a) * out)
	p.y = f.height_at(p.x, p.z) + 0.1 + row * 0.17
	var e := 0.8
	var up := Vector3(f.height_at(p.x - e, p.z) - f.height_at(p.x + e, p.z), 2.0 * e, f.height_at(p.x, p.z - e) - f.height_at(p.x, p.z + e)).normalized()
	var bank := Basis(Quaternion(Vector3.UP, up))
	return Transform3D((bank * Basis(Vector3(-sin(a), 0, cos(a)), -r.randf_range(0.05, 0.55)) * Basis(Vector3.UP, r.randf() * TAU)).scaled(Vector3.ONE * 1.12), p + up * 0.05)

## a Roman's shield lying on its back: long and oval, a cream spine down it and a cream saltire, bound with bronze
static var _scutum: ArrayMesh
static func scutum() -> ArrayMesh:
	if _scutum: return _scutum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var out := [0.0, 0.16, 0.36, 0.55, 0.74, 0.9, 1.0]
	var spot := func(i: int, k: int) -> Array:
		var x: float = cos(TAU * k / n) * out[i]; var z: float = sin(TAU * k / n) * out[i]
		var cream: bool = absf(x) < 0.17 and absf(z) < 0.8 or i > 1 and i < 5 and absf(absf(x) - absf(z)) < 0.2
		var c := Color(0.62, 0.42, 0.2) if i >= 5 else Color(2.2, 2.6, 2.3) if cream else Color.WHITE
		return [Vector3(x * 0.33, 0.17 * (1.0 - x * x) + (0.05 if absf(x) < 0.17 and absf(z) < 0.6 else 0.0), z * 0.6), Vector3(x * 0.8, 1.0, z * 0.1).normalized(), c]
	for i in out.size() - 1:
		for k in n:
			for q: Array in [[i, k], [i + 1, k + 1], [i, k + 1], [i, k], [i + 1, k], [i + 1, k + 1]]:
				var s: Array = spot.call(q[0], q[1])
				st.set_color(s[2]); st.set_normal(s[1]); st.add_vertex(s[0])
	_scutum = st.commit()
	return _scutum
static func release() -> void: _scutum = null
## red paint that has been lived with, and here and there one that lost it
static func paint() -> Color:
	if randf() < 0.1: return Color(0.3, 0.2, 0.12)
	return UnitNode.CLOTH.rom.darkened(randf_range(0.2, 0.55))

## another shield on the pile, thrown there from `from` or lying there already
func heap(w: int, from := Vector3.INF, wait := 0.0) -> void:
	if heaped[w] >= HEAP: return
	var i := _heaps.visible_instance_count
	_heaps.visible_instance_count += 1
	var to := _heap_xf(w, heaped[w])
	heaped[w] += 1
	_heaps.set_instance_color(i, paint())
	if from == Vector3.INF: _heaps.set_instance_transform(i, to)
	else: _heaps.set_instance_transform(i, NONE); _flying.append([i, from, to, 0.0, wait])

func _process(d: float) -> void:
	for x: Array in _flying.duplicate():
		if x[4] > 0.0: x[4] -= d; continue
		x[3] += d / 0.55
		var k := minf(1.0, x[3])
		var to: Transform3D = x[2]
		var p := (x[1] as Vector3).lerp(to.origin, k) + Vector3(0, sin(k * PI) * 0.9, 0)
		_heaps.set_instance_transform(x[0], Transform3D(Basis(Vector3.RIGHT, (1.0 - k) * 3.0) * to.basis, p))
		if k >= 1.0: _flying.erase(x)
	for x: Array in _leaving.duplicate():
		x[2] -= d
		if x[3] != Vector3.ZERO:
			for h: int in x[1]:
				var t := v.crowd.transform_of(h)
				t.origin += (x[3] + Vector3(sin(h * 1.7), 0, cos(h * 2.3)) * 0.35) * 4.2 * d
				t.origin.y = f.height_at(t.origin.x, t.origin.z)
				v.crowd.place(h, t)
		if x[2] > 0.0: continue
		for h: int in x[1]: v.crowd.remove(h)
		_leaving.erase(x)
var _leaving: Array = []         ## [way, handles, seconds left, which way they run]

# ------------------------------------------------------------------ the shepherds

## a line of them along the outer edge of the top, where they stand up against the sky
func band(w: int, on: bool, how := "") -> void:
	if on == _bands.has(w) or v.crowd == null: return
	if not on:
		var l: Array = _bands[w]
		_bands.erase(w)
		var out := _out(w)
		for h: int in l:
			v.crowd.play(h, "run" if how == "run" else "lie_down", randf() * 0.2)
			if how == "run":
				var t := v.crowd.transform_of(h)
				v.crowd.place(h, Transform3D(Basis.looking_at(out, Vector3.UP), t.origin))
		_leaving.append([w, l, 2.6 if how == "run" else 0.75, out if how == "run" else Vector3.ZERO])
		return
	var c := f.cell_pos(v.b.map.cells[ways[w].top])
	var out := _out(w)
	var r := RandomNumberGenerator.new()
	r.seed = w + 40
	var l := []
	for i in BAND:
		var a := lerpf(-1.9, 1.9, i / (BAND - 1.0)) + r.randf_range(-0.05, 0.05)
		var p := c + out.rotated(Vector3.UP, a) * r.randf_range(2.35, 2.6)
		p.y = f.height_at(p.x, p.z)
		var h := v.crowd.add("militia", UnitNode.CLOTH.reb.lerp(UnitNode.CLOTH.neu, r.randf()), r.randf(), GROUP + w)
		var look: Vector3 = (-out).rotated(Vector3.UP, r.randf_range(-0.25, 0.25))
		v.crowd.place(h, Transform3D(Basis.looking_at(look, Vector3.UP).scaled(Vector3.ONE * UnitNode.grow * r.randf_range(0.93, 1.04)), p))
		v.crowd.play(h, "lie_up" if how == "up" else "hail", 0.0, 0.0 if how == "up" else r.randf())
		if how == "up": v.crowd.play(h, "hail", 0.45 + r.randf() * 0.2)
		l.append(h)
	_bands[w] = l

## from the top out over the rim
func _out(w: int) -> Vector3:
	var a := f.cell_pos(v.b.map.cells[ways[w].top]); var z := f.cell_pos(v.b.map.cells[ways[w].rim])
	return Vector3(z.x - a.x, 0, z.z - a.z).normalized()
