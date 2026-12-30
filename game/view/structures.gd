class_name Structures
extends RefCounted
## The architecture of the battlefield, built from the modelled pieces in assets/env/structures/arch.glb
## (tools/art/env/build_structures.py):
## - walls (W) and gates (G) become one continuous curtain: neighbouring wall hexes are joined into runs,
##   the zigzag of the hex rows is smoothed out, towers stand at the ends, corners and every few hexes,
##   and each gate gets a gatehouse whose doors show the damage as the gate's strength falls;
## - towns (T) are Punic or Greek houses standing on the corners of the town hexes, so every hex keeps a
##   little square in the middle for the company standing there;
## - forts (F), camps (C), temples (A) and ruins (R) are pieces fitted to one hex;
## - landmarks (cell.big: "eryx", "citadel") are built large over their hex and spill onto the
##   neighbours; the ground under them is levelled (Field reads footprints() before baking heights).
## Repeated pieces are MultiMeshes with one shared material, so the whole town costs a few draw calls.

const GLB := "res://assets/env/structures/arch.glb"
const SETTLED := ["town", "fort", "temple", "camp", "ruin"]
const BIG_S := {"eryx": 0.4, "citadel": 0.5}

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

## what the field keeps after building: gate nodes, fire points, the shared materials
class Built:
	var placed: Dictionary = {}     ## piece -> where each one stands, for whoever has to climb it
	var gates: Dictionary = {}      ## cell index -> {node, left, right, debris, frac, base}
	var fires: Array = []           ## [Vector3 pos, float radius, int priority]
	var flames: Array = []          ## [Vector3 pos, float size]

## per-piece instance lists, turned into MultiMeshes at the end
class Batch:
	var xf: Dictionary = {}         ## piece name -> Array[Transform3D]
	var tint: Dictionary = {}       ## piece name -> Array[Color]
	func add(piece: String, t: Transform3D, c := Color(1, 1, 1, 0)) -> void:
		if not xf.has(piece):
			xf[piece] = []
			tint[piece] = []
		xf[piece].append(t)
		if c.a == 0.0: c.a = randf()
		tint[piece].append(c)

# ------------------------------------------------------------------ cell helpers

static func big_of(c: Cell) -> String:
	var v: Variant = c.get("big")
	if v == null or str(v) == "": v = c.get_meta("big", "")
	return str(v)

static func big_s_of(c: Cell, kind: String) -> float:
	var v: Variant = c.get("big_s")
	if v == null or float(v) <= 0.0: v = c.get_meta("big_s", 0.0)
	var s := float(v)
	return s if s > 0.0 else float(BIG_S.get(kind, 0.4))

static func style_of(c: Cell) -> String:
	if c.style == "punic" or (c.style == "" and c.own == "car"): return "P"
	return "G"

# ------------------------------------------------------------------ assets

static func mesh(piece: String) -> Mesh:
	if _meshes.is_empty():
		var ps: PackedScene = load(GLB)
		var root := ps.instantiate()
		_collect(root)
		root.free()
	return _meshes.get(piece)

static func _collect(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		_meshes[String(n.name)] = n.mesh
	for ch in n.get_children(): _collect(ch)

## the shared material; custom = MultiMesh instance tints
static func material(custom := true) -> ShaderMaterial:
	return _material("multi" if custom else "single")

## a gatehouse's own, which knows how wide the way through it is
static func gate_material() -> ShaderMaterial: return _material("gate")

static func _material(key: String) -> ShaderMaterial:
	if _mats.has(key): return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://view/arch.gdshader")
	m.set_shader_parameter("arch_albedo", load("res://assets/env/structures/arch_albedo.webp"))
	m.set_shader_parameter("arch_normal", load("res://assets/env/structures/arch_normal.webp"))
	m.set_shader_parameter("macro_noise", load("res://assets/env/ground/macro_noise.png"))
	m.set_shader_parameter("use_custom", key == "multi")
	# the doors are what he has to break, so more of a gate is left than of a wall
	m.set_shader_parameter("stub", 1.8 if key == "gate" else 1.0)
	m.set_shader_parameter("passage", 1.84 if key == "gate" else 0.0)
	m.set_shader_parameter("sway", 1.0)
	_mats[key] = m
	return m

static func set_param(p: String, v: Variant) -> void:
	for m in materials(): m.set_shader_parameter(p, v)

static func materials() -> Array[ShaderMaterial]: return [material(true), material(false), gate_material()]

# ------------------------------------------------------------------ landmark footprints

## the rectangles levelled under landmarks: [{c: Vector2 centre, half: Vector2, yaw, cell}], read by Field
## before it bakes the ground, so a temple or keep stands on a terrace instead of a slope
static func footprints(f: Field) -> Array:
	var out := []
	for c in f.map.cells:
		var k := big_of(c)
		if k == "": continue
		var lm := _landmark(f, c, k)
		if lm.is_empty(): continue
		out.append(lm)
	return out

static func _landmark(f: Field, c: Cell, kind: String) -> Dictionary:
	var w := f.map.world(c)
	var s := big_s_of(c, kind) / float(BIG_S.get(kind, 0.4))
	match kind:
		"eryx":
			# the temple stands behind the hex with its long side to it; the hex is inside the court
			var sc := 0.8 * s
			return {"kind": kind, "cell": c, "piece": "eryx_sanctuary", "scale": sc, "yaw": 0.0,
				"c": w + Vector2(-2.5, -5.2) * sc, "half": Vector2(12.4, 9.0) * sc}
		"citadel":
			# the keep stands to the seaward side of the hex, its door and steps toward the hex
			var sc := 1.0 * s / 1.0
			var dir := _seaward(f, c)
			var yaw := atan2(dir.y, -dir.x)   # local +x (the door) points away from the sea
			var ctr := w + dir * 6.2 * sc
			return {"kind": kind, "cell": c, "piece": "citadel", "scale": sc, "yaw": yaw,
				"c": ctr, "half": Vector2(5.3, 5.3) * sc}
	return {}

## unit vector from a cell toward the nearest sea, or west if there is none
static func _seaward(f: Field, c: Cell) -> Vector2:
	var w := f.map.world(c)
	var acc := Vector2.ZERO
	for o in f.map.cells:
		if o.t != "sea": continue
		var d := f.map.world(o) - w
		var l := d.length()
		if l < 14.0 and l > 0.1: acc += d / (l * l)
	if acc.length() < 1e-4: return Vector2(-1, 0)
	# snap to a hex direction so the keep lines up with the streets
	var a := snappedf(atan2(acc.y, acc.x), PI / 3.0)
	return Vector2(cos(a), sin(a))

static func _in_footprint(p: Vector2, lms: Array, pad: float) -> bool:
	for lm in lms:
		var d: Vector2 = (p - lm.c).rotated(lm.yaw)
		var h: Vector2 = lm.half
		if absf(d.x) < h.x + pad and absf(d.y) < h.y + pad: return true
	return false

# ------------------------------------------------------------------ build

static func build(f: Field) -> Built:
	var out := Built.new()
	var batch := Batch.new()
	var lms: Array = f.footprints
	var lo := Field.quality == 0
	for lm in lms:
		var y := f.height_at(lm.c.x, lm.c.y)
		var sc: float = lm.scale
		batch.add(lm.piece, Transform3D(Basis(Vector3.UP, lm.yaw).scaled(Vector3.ONE * sc), Vector3(lm.c.x, y - 0.05, lm.c.y)), Color(1, 1, 1, 0))
		_landmark_extras(f, lm, batch, out)
	_walls(f, batch, out, lo)
	for c in f.map.cells:
		if big_of(c) != "": continue
		match c.t:
			"fort": _fort(f, c, batch, out)
			"camp": _camp(f, c, batch, out)
			"temple": _temple(f, c, batch, out)
			"ruin": _ruin(f, c, batch)
	_town(f, batch, lms)
	_quarter_fires(f, batch, out)
	_commit(f, batch)
	out.placed = batch.xf
	return out

static func _commit(f: Field, batch: Batch, parent: Node3D = null) -> void:
	if parent == null: parent = f
	var mat := material(true)
	for piece in batch.xf:
		var m := mesh(piece)
		if m == null:
			push_warning("arch piece missing: " + piece)
			continue
		var list: Array = batch.xf[piece]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true   # the Compatibility renderer multiplies COLOR by the instance colour, so set it
		mm.mesh = m
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_custom_data(i, batch.tint[piece][i])
			mm.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.name = "Arch_" + piece
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if piece in ["banner", "torch", "brazier", "standard", "camp_gear", "palisade", "gate_debris"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Field.quality == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)

## War mode: a town's own ring of curtain and towers (taller with a second level of walls) and its owner's
## banner, on a node of its own so it can be rebuilt when the town is walled higher or changes hands
static func town_ring(f: Field, c: Cell, walls: int, own: String, cap: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "TownRing"
	var batch := Batch.new()
	var style := style_of(c)
	var w := f.map.world(c)
	var hs := 0.3 + 0.1 * (walls - 1)        # a town wall, far lower than a besieged city's land wall
	var rad := HexMap.HR * 1.08
	var lo := Field.quality == 0
	if walls > 0:
		var pts: Array[Vector2] = []
		for k in 6:
			var a := deg_to_rad(60 * k)
			pts.append(w + Vector2(cos(a), sin(a)) * rad)
		for k in 6:
			var pa: Vector2 = pts[k]
			var pb: Vector2 = pts[(k + 1) % 6]
			var dd := pb - pa
			var mid := (pa + pb) * 0.5
			var yaw := _yaw_to(dd.normalized())
			var y := minf(minf(_ground(f, pa), _ground(f, pb)), _ground(f, mid)) - 0.12
			batch.add("wall_%s%s" % [style, "_lo" if lo else ""], _xf(Vector3(mid.x, y, mid.y), yaw, Vector3(dd.length() / 4.0 * 1.03, hs, 0.45)), Color(1.0, 0.99, 0.97, 0))
			batch.add("tower_%s%s" % [style, "_lo" if lo else ""], _xf(Vector3(pa.x, _ground(f, pa) - 0.1, pa.y), yaw, Vector3(0.36, hs * 1.15, 0.36)), Color(1.0, 0.99, 0.97, 0))
	var bp := w + Vector2(-0.95, -1.65)
	_banner(batch, Vector3(bp.x, f.height_at(bp.x, bp.y), bp.y), 0.0, own, 1.15 if cap else 0.9, dye(own))
	_commit(f, batch, root)
	f.add_child(root)
	return root

## War mode: houses for a city founded mid-war, on four corners of its hex, pulled a little toward the middle
static func found_houses(f: Field, c: Cell) -> Node3D:
	var root := Node3D.new()
	root.name = "Founded"
	var batch := Batch.new()
	var style := style_of(c)
	var w := f.map.world(c)
	var r := RandomNumberGenerator.new()
	r.seed = c.i * 7919
	for k in [0, 1, 3, 4]:
		var a := deg_to_rad(60 * k - 30)
		var p := w + Vector2(cos(a), sin(a)) * HexMap.HR * 0.72
		var yaw := _yaw_to((w - p).normalized()) + r.randf_range(-0.1, 0.1)
		var sc := Vector3(r.randf_range(0.85, 1.0), r.randf_range(0.9, 1.1), r.randf_range(0.85, 1.0))
		batch.add("house_%s%d" % [style, r.randi_range(0, 3)], _xf(Vector3(p.x, f.height_at(p.x, p.y) - 0.05, p.y), yaw, sc))
	_commit(f, batch, root)
	f.add_child(root)
	return root

static func _ground(f: Field, p: Vector2) -> float:
	return f.height_at(p.x, p.y)

static func _xf(pos: Vector3, yaw: float, s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), pos)   # scale in the piece's own axes

## yaw that turns local +x toward a direction (x, z)
static func _yaw_to(d: Vector2) -> float:
	return atan2(-d.y, d.x)

## the cloth of a town's flag in War: the dye its men wear and their plates are painted with
static func dye(own: String) -> Color:
	if own == "": return Color(0.85, 0.8, 0.7, 0)
	var c := (UnitNode.CLOTH.get(own, Color("#8a7a5a")) as Color).lerp(Field.fac_color(own), 0.35).srgb_to_linear() * 1.25
	return Color(c.r, c.g, c.b, 0)

static func _fac_tint(own: String) -> Color:
	if own == "": return Color(0.85, 0.8, 0.7, 0)
	var c := Field.fac_color(own)
	return Color(c.r, c.g, c.b, 0)

## a pole with a cloth in the faction's colour, its foot at p
static func _banner(batch: Batch, p: Vector3, yaw: float, own: String, s := 1.0, tint := Color(-1, 0, 0)) -> void:
	batch.add("standard", _xf(p, yaw, Vector3.ONE * s))
	batch.add("banner", _xf(p + Vector3(0, 3.88 * s, 0), yaw, Vector3.ONE * s), _fac_tint(own) if tint.r < 0.0 else tint)

## a banner on its own, for a place that can change hands mid-battle
static func flag(f: Field, p: Vector3, own: String, s: float, yaw := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Flag"
	var batch := Batch.new()
	_banner(batch, p, yaw, own, s)
	_commit(f, batch, root)
	f.add_child(root)
	return root

static func _fire(out: Built, p: Vector3, size: float, radius: float, prio: int) -> void:
	out.flames.append([p, size])
	out.fires.append([p, radius, prio])

# ------------------------------------------------------------------ walls and gates

static func _walls(f: Field, batch: Batch, out: Built, lo: bool) -> void:
	var cells := {}
	if f.vale: return          # what shuts a path there is trees (PieceC)
	for c in f.map.cells:
		if c.t == "wall" or c.t == "gate": cells[c.i] = c
	if cells.is_empty(): return
	var adj := {}
	for i in cells:
		var a: Array[int] = []
		for n in f.map.neighbors(cells[i]):
			if cells.has(n.i): a.append(n.i)
		adj[i] = a
	_prune_triangles(f, adj)
	for ch in _chains(adj):
		_build_run(f, ch, cells, batch, out, lo)

## three wall hexes that all touch would make a triangle of wall; drop the edge that leaves the
## straightest run with no forks
static func _prune_triangles(f: Field, adj: Dictionary) -> void:
	var tris := []
	for i in adj:
		for j in adj[i]:
			if j <= i: continue
			for k in adj[j]:
				if k <= j: continue
				if k in adj[i]: tris.append([i, j, k])
	for t in tris:
		var edges := [[t[0], t[1]], [t[1], t[2]], [t[0], t[2]]]
		var alive := true
		for e in edges:
			if not (e[1] in adj[e[0]]): alive = false
		if not alive: continue
		var best := 0
		var best_cost := INF
		for ei in 3:
			var e: Array = edges[ei]
			adj[e[0]].erase(e[1]); adj[e[1]].erase(e[0])
			var cost := 0.0
			for n in t:
				var deg: int = adj[n].size()
				if deg > 2: cost += 100.0 * (deg - 2)
				if deg == 2:
					var a := f.map.world(f.map.cells[adj[n][0]]) - f.map.world(f.map.cells[n])
					var b := f.map.world(f.map.cells[adj[n][1]]) - f.map.world(f.map.cells[n])
					cost += PI - absf(a.angle_to(b))
			adj[e[0]].append(e[1]); adj[e[1]].append(e[0])
			if cost < best_cost: best_cost = cost; best = ei
		var e: Array = edges[best]
		adj[e[0]].erase(e[1]); adj[e[1]].erase(e[0])

## runs of wall between ends and forks; closed rings come back to where they began
static func _chains(adj: Dictionary) -> Array:
	var used := {}
	var out := []
	var key := func(a: int, b: int) -> String: return "%d_%d" % [mini(a, b), maxi(a, b)]
	for i in adj:
		if adj[i].size() == 0: out.append([i])
	for i in adj:
		if adj[i].size() == 2: continue
		for j in adj[i]:
			if used.has(key.call(i, j)): continue
			var ch := [i]
			var prev: int = i
			var cur: int = j
			used[key.call(i, j)] = true
			while true:
				ch.append(cur)
				if adj[cur].size() != 2: break
				var nxt: int = adj[cur][0] if adj[cur][0] != prev else adj[cur][1]
				if used.has(key.call(cur, nxt)): break
				used[key.call(cur, nxt)] = true
				prev = cur; cur = nxt
			out.append(ch)
	# rings
	for i in adj:
		for j in adj[i]:
			if used.has(key.call(i, j)): continue
			var ch := [i]
			var prev: int = i
			var cur: int = j
			used[key.call(i, j)] = true
			while cur != i:
				ch.append(cur)
				var nxt: int = adj[cur][0] if adj[cur][0] != prev else adj[cur][1]
				used[key.call(cur, nxt)] = true
				prev = cur; cur = nxt
			ch.append(i)
			out.append(ch)
	return out

static func _settled_score(f: Field, p: Vector2) -> float:
	var c := f.cell_at_world(p.x, p.y)
	if c == null: return 0.0
	if big_of(c) != "": return 2.0
	if c.t in SETTLED: return 1.0
	return 0.0

static func _build_run(f: Field, ch: Array, cells: Dictionary, batch: Batch, out: Built, lo: bool) -> void:
	var first: Cell = cells[ch[0]]
	var style := style_of(first)
	var closed: bool = ch.size() > 2 and ch[0] == ch[ch.size() - 1]
	var pts := PackedVector2Array()
	var pin: Array[bool] = []
	for i in ch:
		pts.append(f.map.world(cells[i]))
		pin.append(cells[i].t == "gate")
	if pts.size() == 1:
		_tower(f, batch, out, pts[0], 0.0, style, lo, cells[ch[0]].own)
		return
	if not closed:
		pin[0] = true
		pin[pin.size() - 1] = true
		# a wall that runs off the map keeps going past the edge
		for e: int in [0, pts.size() - 1]:
			var c: Cell = cells[ch[e]]
			if c.col == 0 or c.row == 0 or c.col == f.map.cols - 1 or c.row == f.map.rows - 1:
				var nb := pts[1] if e == 0 else pts[pts.size() - 2]
				var dir := (pts[e] - nb).normalized()
				if e == 0:
					pts.insert(0, pts[0] + dir * 5.0); pin.insert(0, true)
				else:
					pts.append(pts[pts.size() - 1] + dir * 5.0); pin.append(true)
	# smooth the zigzag of the hex rows out of the line, keeping ends and gates where they are
	for it in 4:
		var nxt := pts.duplicate()
		for i in pts.size():
			if pin[i]: continue
			var a := pts[(i - 1 + pts.size()) % pts.size()] if (closed or i > 0) else pts[i]
			var b := pts[(i + 1) % pts.size()] if (closed or i < pts.size() - 1) else pts[i]
			if closed and (i == 0 or i == pts.size() - 1):
				a = pts[pts.size() - 2] if i == 0 else pts[i - 1]
				b = pts[1] if i == pts.size() - 1 else pts[i + 1]
			nxt[i] = pts[i] * 0.5 + (a + b) * 0.25
		if closed: nxt[nxt.size() - 1] = nxt[0]
		pts = nxt
	# arc length along the run
	var s := PackedFloat32Array([0.0])
	for i in range(1, pts.size()): s.append(s[i - 1] + pts[i].distance_to(pts[i - 1]))
	var total := s[s.size() - 1]
	# which side is the town: the battlements face the other way
	var side := 0.0
	var k := 0.5
	while k < total:
		var p := _at(pts, s, k)
		var d := _dir(pts, s, k)
		var n := Vector2(-d.y, d.x)
		side += _settled_score(f, p + n * 4.4) - _settled_score(f, p - n * 4.4)
		k += 2.0
	var flip := side > 0.0   # local +z must point away from the town: unturned it points at p + n
	# gates
	var blocked: Array = []   # [s0, s1]
	var tower_s: Array[float] = []
	for i in ch.size():
		var c: Cell = cells[ch[i]]
		if c.t != "gate": continue
		var gp := f.map.world(c)
		var gs := _nearest_s(pts, s, gp)
		var d := _dir(pts, s, gs)
		_gate(f, batch, out, c, gp, d, flip, style, lo)
		blocked.append([gs - 6.0, gs + 6.0])
		tower_s.append(gs - 4.2); tower_s.append(gs + 4.2)
	# towers at the ends, at corners and every few hexes
	var want: Array[float] = []
	if not closed:
		want.append(0.0); want.append(total)
	var step := 1.0
	var last_corner := -99.0
	var t := 3.0
	while t < total - 3.0:
		var turn := absf(_dir(pts, s, t - 2.5).angle_to(_dir(pts, s, t + 2.5)))
		if turn > deg_to_rad(28) and t - last_corner > 6.0:
			want.append(t); last_corner = t
		t += step
	var spacing := 14.0 if not lo else 18.0
	for ts in want:
		if _blocked(ts, blocked, 2.5): continue
		if _near(ts, tower_s, 7.0): continue
		tower_s.append(ts)
	# fill long runs
	tower_s.sort()
	var marks: Array[float] = tower_s.duplicate()
	if not closed:
		marks.push_front(0.0); marks.append(total)
	marks.sort()
	for i in range(marks.size() - 1):
		var gap := marks[i + 1] - marks[i]
		var n_add := int(floor(gap / spacing))
		for j in n_add:
			var ts := marks[i] + gap * (j + 1) / (n_add + 1)
			if not _blocked(ts, blocked, 2.5) and not _near(ts, tower_s, 7.0): tower_s.append(ts)
	for ts in tower_s:
		if ts < -0.5 or ts > total + 0.5: continue
		if _blocked(ts, blocked, -1.0): continue   # gate towers are part of the gatehouse
		var p := _at(pts, s, clampf(ts, 0.0, total))
		var d := _dir(pts, s, clampf(ts, 0.0, total))
		var yaw := _yaw_to(d) + (PI if flip else 0.0)
		_tower(f, batch, out, p, yaw, style, lo, first.own)
	# curtain modules between the gates
	var spans: Array = [[0.0, total]]
	for bl in blocked:
		var nxt: Array = []
		for sp in spans:
			if bl[1] <= sp[0] or bl[0] >= sp[1]: nxt.append(sp); continue
			if bl[0] > sp[0]: nxt.append([sp[0], bl[0]])
			if bl[1] < sp[1]: nxt.append([bl[1], sp[1]])
		spans = nxt
	var wname := "wall_%s%s" % [style, "_lo" if lo else ""]
	var torch_i := 0
	for sp in spans:
		var L: float = sp[1] - sp[0]
		if L < 0.5: continue
		var n := maxi(1, int(round(L / 4.0)))
		for i in n:
			var a: float = sp[0] + L * i / n
			var b: float = sp[0] + L * (i + 1) / n
			var pa := _at(pts, s, a)
			var pb := _at(pts, s, b)
			var mid := (pa + pb) * 0.5
			var dd := pb - pa
			var yaw := _yaw_to(dd.normalized()) + (PI if flip else 0.0)
			var y := minf(minf(_ground(f, pa), _ground(f, pb)), _ground(f, mid)) - 0.12
			y = maxf(y, Field.WATER_Y - 0.6)
			var sx := dd.length() / 4.0 * 1.03 + 0.02
			batch.add(wname, _xf(Vector3(mid.x, y, mid.y), yaw, Vector3(sx, 1.0, 1.0)), Color(1.0, 0.99, 0.97, -1))
			# torches along the walk, on the town side
			torch_i += 1
			if f.lit() and torch_i % 2 == 0 and not lo:
				var inner := Vector3(0, 0, -1.0).rotated(Vector3.UP, yaw)
				var walk := 6.18 if style == "P" else 5.62
				var tp := Vector3(mid.x, y + walk, mid.y) + inner
				batch.add("torch", _xf(tp, 0.0))
				_fire(out, tp + Vector3(0, 2.05, 0), 0.5, 5.5, 1)

static func _blocked(ts: float, blocked: Array, pad: float) -> bool:
	for bl in blocked:
		if ts > bl[0] - pad and ts < bl[1] + pad: return true
	return false

static func _near(ts: float, list: Array[float], d: float) -> bool:
	for x in list:
		if absf(x - ts) < d: return true
	return false

static func _at(pts: PackedVector2Array, s: PackedFloat32Array, t: float) -> Vector2:
	if t <= 0.0: return pts[0] + (pts[1] - pts[0]).normalized() * t
	for i in range(1, pts.size()):
		if s[i] >= t or i == pts.size() - 1:
			var seg := s[i] - s[i - 1]
			var k := (t - s[i - 1]) / maxf(seg, 1e-4)
			return pts[i - 1].lerp(pts[i], k) if k <= 1.0 else pts[i] + (pts[i] - pts[i - 1]).normalized() * (t - s[i])
	return pts[pts.size() - 1]

static func _dir(pts: PackedVector2Array, s: PackedFloat32Array, t: float) -> Vector2:
	var total := s[s.size() - 1]
	var a := _at(pts, s, clampf(t - 1.5, 0.0, total))
	var b := _at(pts, s, clampf(t + 1.5, 0.0, total))
	var d := b - a
	return d.normalized() if d.length() > 1e-4 else Vector2(1, 0)

static func _nearest_s(pts: PackedVector2Array, s: PackedFloat32Array, p: Vector2) -> float:
	var best := 0.0
	var bd := INF
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var ab := b - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d := p.distance_to(a + ab * k)
		if d < bd: bd = d; best = s[i - 1] + ab.length() * k
	return best

static func _tower(f: Field, batch: Batch, out: Built, p: Vector2, yaw: float, style: String, lo: bool, own: String) -> void:
	var y := f.height_at(p.x, p.y)
	for o: Vector2 in [Vector2(2.4, 2.4), Vector2(-2.4, 2.4), Vector2(2.4, -2.4), Vector2(-2.4, -2.4)]:
		y = minf(y, f.height_at(p.x + o.x, p.y + o.y))
	y = maxf(y - 0.12, Field.WATER_Y - 0.6)
	batch.add("tower_%s%s" % [style, "_lo" if lo else ""], _xf(Vector3(p.x, y, p.y), yaw), Color(1.0, 0.99, 0.97, 0))
	var top := y + (9.62 if style == "P" else 9.22)
	if f.lit():
		var bp := Vector3(p.x, top, p.y) + Vector3(-0.9, 0, 0.6).rotated(Vector3.UP, yaw)
		batch.add("brazier", _xf(bp, yaw))
		_fire(out, bp + Vector3(0, 1.12, 0), 0.75, 8.0, 2)
	if own != "" and not lo:
		_banner(batch, Vector3(p.x, top, p.y) + Vector3(1.0, 0, -0.9).rotated(Vector3.UP, yaw), yaw, own, 0.8)

static func _gate(f: Field, batch: Batch, out: Built, c: Cell, gp: Vector2, d: Vector2, flip: bool, style: String, lo: bool) -> void:
	var yaw := _yaw_to(d) + (PI if flip else 0.0)
	var y := f.height_at(gp.x, gp.y)
	for o: float in [-4.2, 4.2]:
		var q := gp + d * o
		y = minf(y, f.height_at(q.x, q.y))
	y -= 0.1
	var node := Node3D.new()
	node.name = "Gate_%d" % c.i
	node.position = Vector3(gp.x, y, gp.y)
	node.rotation.y = yaw
	f.add_child(node)
	var mat := material(false)
	var house := MeshInstance3D.new()
	house.mesh = mesh("gate_%s%s" % [style, "_lo" if lo else ""])
	house.material_override = gate_material()
	node.add_child(house)
	var left := MeshInstance3D.new()
	left.material_override = gate_material()
	left.name = "DoorL"
	node.add_child(left)
	var right := MeshInstance3D.new()
	right.material_override = gate_material()
	right.name = "DoorR"
	node.add_child(right)
	var debris := MeshInstance3D.new()
	debris.mesh = mesh("gate_debris")
	debris.material_override = mat
	debris.visible = false
	node.add_child(debris)
	var g := {"node": node, "left": left, "right": right, "debris": debris, "frac": -1.0, "hp0": maxi(c.gate_hp, 1)}
	out.gates[c.i] = g
	# braziers inside the gate light the passage and whoever holds it
	if f.lit():
		for sx: float in [-1.0, 1.0]:
			var lp := node.transform * Vector3(sx * 2.6, 0.0, -2.4)
			lp.y = f.height_at(lp.x, lp.z)
			batch.add("brazier", _xf(lp, yaw))
			_fire(out, lp + Vector3(0, 1.12, 0), 0.8, 9.0, 5 if sx < 0 else 4)
		var top := y + (10.62 if style == "P" else 10.22)
		for sx: float in [-1.0, 1.0]:
			var bp := node.transform * Vector3(sx * 4.2, 0.0, 0.0)
			bp.y = top
			batch.add("brazier", _xf(bp + Vector3(0.0, 0.0, 0.0), yaw))
			_fire(out, bp + Vector3(0, 1.12, 0), 0.75, 8.0, 3)
	if c.own != "" and not lo:
		var top := y + (10.62 if style == "P" else 10.22)
		for sx: float in [-1.0, 1.0]:
			var bp := node.transform * Vector3(sx * 4.2 + 0.9 * sx, 0.0, 1.0)
			bp.y = top
			_banner(batch, bp, yaw, c.own, 0.9)
	var frac := 1.0
	if c.gate_side != "" and c.gate_hp <= 0: frac = 0.0
	apply_gate(g, frac)

## battle_view calls this when a gate is hit: the doors split, sag and finally come down
static func set_gate_state(f: Field, c: Cell) -> void:
	if f.built == null or not f.built.gates.has(c.i): return
	var g: Dictionary = f.built.gates[c.i]
	var frac := 0.0 if c.gate_hp <= 0 else clampf(float(c.gate_hp) / float(g.hp0), 0.01, 1.0)
	apply_gate(g, frac)

## shows a gate's doors for its remaining strength: whole, split and sagging, smashed, or down
static func apply_gate(g: Dictionary, frac: float) -> void:
	var state := 0 if frac > 0.66 else 1 if frac > 0.33 else 2 if frac > 0.0 else 3
	var prev: float = g.frac
	g.frac = frac
	var left: MeshInstance3D = g.left
	var right: MeshInstance3D = g.right
	var hz := 0.7
	var hx := 1.88
	match state:
		0:
			left.mesh = mesh("door_intact"); right.mesh = mesh("door_intact")
			left.transform = Transform3D(Basis(), Vector3(-hx, 0, hz))
			right.transform = Transform3D(Basis().scaled(Vector3(-1, 1, 1)), Vector3(hx, 0, hz))
		1:
			left.mesh = mesh("door_damaged"); right.mesh = mesh("door_intact")
			left.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(5)) * Basis(Vector3.BACK, deg_to_rad(-1.5)), Vector3(-hx, 0, hz))
			right.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-3)) * Basis().scaled(Vector3(-1, 1, 1)), Vector3(hx, 0, hz))
		2:
			left.mesh = mesh("door_broken"); right.mesh = mesh("door_damaged")
			left.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(18)) * Basis(Vector3.BACK, deg_to_rad(-5)), Vector3(-hx, 0, hz))
			right.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-11)) * Basis(Vector3.BACK, deg_to_rad(3)) * Basis().scaled(Vector3(-1, 1, 1)), Vector3(hx, 0, hz))
		3:
			# one leaf torn off and flat in the passage, the other hanging open from one hinge
			left.mesh = mesh("door_damaged"); right.mesh = mesh("door_broken")
			left.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(8)) * Basis(Vector3.RIGHT, deg_to_rad(-88)), Vector3(-hx + 0.2, 0.1, hz - 0.15))
			right.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-105)) * Basis(Vector3.BACK, deg_to_rad(7)) * Basis().scaled(Vector3(-1, 1, 1)), Vector3(hx, 0.05, hz))
	(g.debris as Node3D).visible = state >= 2
	(g.debris as Node3D).position = Vector3(0, 0, -0.4 if state == 3 else 0.3)
	(g.debris as Node3D).scale = Vector3.ONE * (1.0 if state == 3 else 0.55)
	if prev >= 0.0 and frac < prev:
		_dust(g.node, state)

static func _dust(node: Node3D, state: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 26 if state == 3 else 12
	p.lifetime = 2.2
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.8, 1.2, 0.6)
	p.position = Vector3(0, 1.5, 0.9)
	p.direction = Vector3(0, 0.4, 1)
	p.spread = 70
	p.gravity = Vector3(0, -0.6, 0)
	p.initial_velocity_min = 0.6; p.initial_velocity_max = 2.2
	p.damping_min = 0.8; p.damping_max = 1.4
	p.scale_amount_min = 1.2; p.scale_amount_max = 2.6
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/env/ground/macro_noise.png")
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(0.72, 0.64, 0.52, 0.55))
	g.set_color(1, Color(0.7, 0.64, 0.55, 0.0))
	p.color_ramp = g
	node.add_child(p)
	p.finished.connect(p.queue_free)

# ------------------------------------------------------------------ towns

## the named quarters of a besieged city burn big braziers in their squares, so they show from across the field
static func _quarter_fires(f: Field, batch: Batch, out: Built) -> void:
	if f.map.geo != "carthage": return
	for c in f.map.cells:
		if c.name == "" or not c.t in ["town", "temple"]: continue
		var w := f.map.world(c)
		for s: float in [-1.0, 1.0]:
			var p := w + Vector2(1.55 * s, 1.35)
			var foot := Vector3(p.x, f.height_at(p.x, p.y), p.y)
			batch.add("brazier", _xf(foot, 0.0, Vector3.ONE * 1.4))
			_fire(out, foot + Vector3(0, 1.45, 0), 1.3, 13.0, 9)

static func _town(f: Field, batch: Batch, lms: Array) -> void:
	var done := {}
	var r := RandomNumberGenerator.new()
	for c in f.map.cells:
		if c.t != "town" or big_of(c) != "" or c.has_meta("tents"): continue      # a camp that is still tents (LandingView)
		var ctr := f.map.world(c)
		var style := style_of(c)
		for k in 6:
			var a := deg_to_rad(60 * k - 30)
			var v := ctr + Vector2(cos(a), sin(a)) * HexMap.HR
			var key := Vector2i(roundi(v.x * 10.0), roundi(v.y * 10.0))
			if done.has(key): continue
			done[key] = true
			if _in_footprint(v, lms, 1.2): continue
			# keep clear of walls, water and mountains round this corner
			var ok := true
			for j in 3:
				var aj := a + PI + deg_to_rad(120 * j)
				var q := v + Vector2(cos(aj), sin(aj)) * 1.2
				var cc := f.cell_at_world(q.x, q.y)
				if cc and cc.t in ["wall", "gate", "sea", "river", "mount", "fort"]: ok = false
			if not ok: continue
			r.seed = hash(key)
			var edge := deg_to_rad(60 * k - 30) + PI + deg_to_rad(120 * r.randi_range(0, 2)) + deg_to_rad(90)
			var yaw := _yaw_to(Vector2(cos(edge), sin(edge))) + r.randf_range(-0.08, 0.08)
			# pull the house a little toward the town, so the edge of the town doesn't crowd its neighbours
			var pull := Vector2.ZERO
			var n_town := 0
			for j in 3:
				var aj := a + PI + deg_to_rad(120 * j)
				var q := v + Vector2(cos(aj), sin(aj)) * 1.2
				var cc := f.cell_at_world(q.x, q.y)
				if cc and cc.t == "town":
					n_town += 1
					pull += (f.map.world(cc) - v)
			if n_town < 3 and n_town > 0: pull = pull / n_town * 0.22
			else: pull = Vector2.ZERO
			var p := v + pull
			var y := f.height_at(p.x, p.y)
			for o: Vector2 in [Vector2(1.1, 1.0), Vector2(-1.1, 1.0), Vector2(1.1, -1.0), Vector2(-1.1, -1.0)]:
				y = minf(y, f.height_at(p.x + o.x, p.y + o.y))
			var variant := r.randi_range(0, 3)
			var sc := Vector3(r.randf_range(0.85, 1.05), r.randf_range(0.9, 1.15), r.randf_range(0.85, 1.05))
			var tint := Color(1, 1, 1, 0)
			if style == "P":
				var w := r.randf()
				tint = Color(1.0, 0.98, 0.94, 0) if w < 0.5 else Color(1.02, 1.0, 0.97, 0) if w < 0.8 else Color(0.96, 0.88, 0.74, 0)
			else:
				tint = Color(r.randf_range(0.95, 1.03), r.randf_range(0.93, 1.0), r.randf_range(0.88, 0.97), 0)
			batch.add("house_%s%d" % [style, variant], _xf(Vector3(p.x, y - 0.05, p.y), yaw, sc), tint)

## where the houses of a lone town in War stand: _town's corners, near enough for a fire
static func house_spots(f: Field, c: Cell) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ctr := f.map.world(c)
	for k in 6:
		var a := deg_to_rad(60 * k - 30)
		var v := ctr + Vector2(cos(a), sin(a)) * HexMap.HR
		var ok := true
		for j in 3:
			var aj := a + PI + deg_to_rad(120 * j)
			var cc := f.cell_at_world(v.x + cos(aj) * 1.2, v.y + sin(aj) * 1.2)
			if cc and cc.t in ["wall", "gate", "sea", "river", "mount", "fort"]: ok = false
		if not ok: continue
		var p := v.lerp(ctr, 0.22)
		out.append(Vector3(p.x, f.height_at(p.x, p.y), p.y))
	return out

# ------------------------------------------------------------------ forts, camps, temples, ruins

## yaw (snapped to hex edges) that turns a piece's front, at local angle front_deg (atan2(z, x)), toward
## the middle of the map
static func _face_centre(f: Field, c: Cell, front_deg: float) -> float:
	var w := f.map.world(c)
	var mid := Vector2((f.min_x + f.max_x) * 0.5, (f.min_z + f.max_z) * 0.5)
	var d := mid - w
	if d.length() < 1.0: d = Vector2(0, 1)
	var want := atan2(d.y, d.x)
	var rot := snappedf(want - deg_to_rad(front_deg), PI / 3.0)
	return -rot

static func _fort(f: Field, c: Cell, batch: Batch, out: Built) -> void:
	var style := style_of(c)
	var w := f.map.world(c)
	var yaw := _face_centre(f, c, 60.0)
	var y := f.height_at(w.x, w.y)
	batch.add("fort_" + style, _xf(Vector3(w.x, y - 0.05, w.y), yaw))
	var tw := Vector2(cos(deg_to_rad(-30)), sin(deg_to_rad(-30))) * 2.55
	var tp := Vector3(tw.x, 0, tw.y).rotated(Vector3.UP, yaw) + Vector3(w.x, y + 5.15, w.y)
	if c.own != "": _banner(batch, tp, yaw, c.own, 0.7)
	if f.lit():
		var gp := Vector3(cos(deg_to_rad(60)) * 1.6, 0, sin(deg_to_rad(60)) * 1.6).rotated(Vector3.UP, yaw) + Vector3(w.x, 0, w.y)
		gp.y = f.height_at(gp.x, gp.z)
		batch.add("torch", _xf(gp, 0.0))
		_fire(out, gp + Vector3(0, 2.05, 0), 0.55, 6.5, 4)

## the edges of a camp hex round its back, in its own frame (front is +z after _face_centre(..., 90))
static func yaw_edge(k: int) -> float:
	return deg_to_rad(-180.0 + 60.0 * k)

## camps whose banner is hung by CampView, since it comes down when the camp is taken
static var own_flag: Array = []

static func _camp(f: Field, c: Cell, batch: Batch, out: Built) -> void:
	var w := f.map.world(c)
	var r := RandomNumberGenerator.new()
	r.seed = c.i * 31 + 7
	# the palisade and tents stand on the enemy's side of the hex and the camp opens to the rear, which is
	# where the camera sits: the general in his camp is never hidden behind his own tents
	var yaw := _face_centre(f, c, 90.0) + PI
	var here := func(lx: float, lz: float) -> Vector3:
		var p := Vector3(lx, 0, lz).rotated(Vector3.UP, yaw) + Vector3(w.x, 0, w.y)
		p.y = f.height_at(p.x, p.z) - 0.04
		return p
	# tents round the back of the hex, doors toward the middle
	# (a company's tents at the hex's scale: smaller than life, so the men in the camp still show)
	var tents := [[-150.0, 1.6, 1], [-90.0, 1.5, 0], [-30.0, 1.6, 0], [160.0, 1.7, 0]]
	for t in tents:
		var a := deg_to_rad(t[0])
		var p: Vector3 = here.call(cos(a) * t[1], sin(a) * t[1])
		if p.y < Field.WATER_Y + 0.15: continue
		var face := _yaw_to(Vector2(-cos(a), -sin(a)).rotated(-yaw)) + yaw
		batch.add("tent_%d" % t[2], _xf(p, face + r.randf_range(-0.15, 0.15), Vector3.ONE * 0.62), Color(r.randf_range(0.95, 1.04), r.randf_range(0.95, 1.02), r.randf_range(0.93, 1.0), 0))
	# pikes, shields and the hearth
	var gp: Vector3 = here.call(1.6, -0.9)
	batch.add("camp_gear", _xf(gp, yaw + 0.4))
	# the standard in the middle-front, in the army's colour
	if not c.i in own_flag: _banner(batch, here.call(1.9, 0.3), yaw, c.own if c.own != "" else "mac", 1.0)
	# a palisade on a bank behind the tents
	# along the two back edges of the hex, so it never stands in a neighbour's square and the camp stays
	# open to the field
	for k: int in [1, 2]:
		var a := yaw_edge(k)
		var p: Vector3 = here.call(cos(a) * 2.3, sin(a) * 2.3)
		if p.y < Field.WATER_Y + 0.15: continue
		var face := -(a + PI / 2) + yaw
		batch.add("palisade", _xf(p + Vector3(0, 0.02, 0), face, Vector3(0.95, r.randf_range(0.85, 1.0), 0.7)))
	if f.lit():
		var hearth := gp + Vector3(-1.1, 0, 0.6).rotated(Vector3.UP, yaw + 0.4)
		hearth.y = f.height_at(hearth.x, hearth.z)
		_fire(out, hearth + Vector3(0, 0.3, 0), 0.9, 8.0, 6)
		var tp: Vector3 = here.call(-1.9, 0.3)
		batch.add("torch", _xf(tp, 0.0))
		_fire(out, tp + Vector3(0, 2.05, 0), 0.5, 5.0, 2)

static func _temple(f: Field, c: Cell, batch: Batch, out: Built) -> void:
	var w := f.map.world(c)
	# the shrine stands at the back of the hex, its front and altar toward the middle of the map
	var yaw := _face_centre(f, c, 0.0)
	var front := Vector3(1, 0, 0).rotated(Vector3.UP, yaw)
	var p := Vector3(w.x, 0, w.y) - front * 1.9
	var y := f.height_at(p.x, p.z)
	for o: Vector3 in [Vector3(2.0, 0, 1.4), Vector3(-2.0, 0, 1.4), Vector3(2.0, 0, -1.4), Vector3(-2.0, 0, -1.4)]:
		var q := p + o.rotated(Vector3.UP, yaw)
		y = minf(y, f.height_at(q.x, q.z))
	batch.add("temple_small", _xf(Vector3(p.x, y - 0.05, p.z), yaw))
	if f.lit():
		var ap := p + front * 3.25
		_fire(out, Vector3(ap.x, y + 1.25, ap.z), 0.5, 6.0, 3)

static func _ruin(f: Field, c: Cell, batch: Batch) -> void:
	var w := f.map.world(c)
	var r := RandomNumberGenerator.new()
	r.seed = c.i * 13 + 5
	var yaw := r.randf() * TAU
	batch.add("ruin", _xf(Vector3(w.x, f.height_at(w.x, w.y) - 0.05, w.y), yaw))

static func _landmark_extras(f: Field, lm: Dictionary, batch: Batch, out: Built) -> void:
	var sc: float = lm.scale
	var base := Vector3(lm.c.x, f.height_at(lm.c.x, lm.c.y), lm.c.y)
	var xf := Transform3D(Basis(Vector3.UP, lm.yaw).scaled(Vector3.ONE * sc), base)
	var cell: Cell = lm.cell
	match lm.kind:
		"eryx":
			if f.lit():
				# the sacred fire on the great altar, and braziers at the gateway
				_fire(out, xf * Vector3(9.3, 1.4, -2.6), 1.0, 9.0, 6)
				for x: float in [-2.4, 2.4]:
					var bp := xf * Vector3(x, 0, 9.6)
					bp.y = f.height_at(bp.x, bp.z)
					batch.add("brazier", _xf(bp, lm.yaw))
					_fire(out, bp + Vector3(0, 1.12, 0), 0.75, 8.0, 4)
			if cell.own != "": _banner(batch, xf * Vector3(2.2, 0, 9.9), lm.yaw, cell.own, 0.9)
		"citadel":
			var top := 12.75
			for k in 4:
				var o := Vector3([-1, 1][k % 2] * 4.0, top, [-1, 1][k / 2] * 4.0)
				if f.lit():
					var bp := xf * o
					batch.add("brazier", _xf(bp, lm.yaw, Vector3.ONE * sc))
					_fire(out, bp + Vector3(0, 1.12 * sc, 0), 0.8, 9.0, 3)
			if cell.own != "":
				_banner(batch, xf * Vector3(0, 12.75 + 1.6, 0), lm.yaw, cell.own, 1.3)
			if f.lit():
				for z: float in [-1.8, 1.8]:
					var bp := xf * Vector3(6.6, 0, z)
					bp.y = f.height_at(bp.x, bp.z)
					batch.add("brazier", _xf(bp, lm.yaw))
					_fire(out, bp + Vector3(0, 1.12, 0), 0.8, 9.0, 5)
