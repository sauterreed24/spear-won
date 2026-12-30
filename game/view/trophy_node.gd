class_name TrophyNode
extends Node3D
## A trophy as the Greeks set them up: a post with a bar across it on the ground where the enemy turned, wearing the armour of the men who ran, with
## his shield on one arm and spears against the foot. The armour is the beaten soldiers' own (the hard parts of their kit, in the pose it was made
## in). One mesh for each kind of loser, so every trophy on the island is two draws at most.

const TALL := 2.15              ## how many times a man's size it stands
const WEARS := {"mac": "hoplite_mac", "car": "sacred", "rom": "princeps", "syr": "hoplite"}
const WOOD := Color(0.36, 0.25, 0.15)
const POST := 1.95
const SPEARS := [[Vector3(0.62, 0, 0.32), Vector3(0.1, 2.35, 0.06)], [Vector3(-0.42, 0, 0.42), Vector3(0.06, 2.2, 0.1)], [Vector3(0.2, 0, -0.55), Vector3(-0.1, 2.3, -0.1)]]

static var _made := {}

static func make(loser: String) -> TrophyNode:
	var n := TrophyNode.new()
	n.name = "Trophy"
	if not _made.has(loser): _made[loser] = _build(loser)
	var m := MeshInstance3D.new()
	m.mesh = _made[loser]
	m.scale = Vector3.ONE * TALL
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.visibility_range_end = 260.0
	n.add_child(m)
	return n

static func release() -> void: _made = {}

static func _build(loser: String) -> ArrayMesh:
	if not Crowd.ready_data(): return ArrayMesh.new()
	var kit: String = WEARS.get(loser, "hoplite")
	var dye := Field.fac_color(loser)
	var arr := Crowd.mesh(kit).surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var wts: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM1]
	var ex: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM2]
	var col: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM3]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var worn := {}
	for k: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r", "lowerarm_l", "hand_l"]: worn[(Crowd.meta.bones as Array).find(k)] = k
	# the skin came first, and it stays with whoever ran
	var skin: int = Crowd.meta.kits[kit].surfaces[0].verts
	# his shield was made on an arm held out, so it is turned to hang from the end of the bar with its face to whoever comes up the road
	var sh: Dictionary = Crowd.meta.shields.get(kit, {})
	var arm := [(Crowd.meta.bones as Array).find("lowerarm_l"), (Crowd.meta.bones as Array).find("hand_l")]
	var was := Basis.IDENTITY
	var c0 := Vector3.ZERO
	if sh.size():
		c0 = Vector3(sh.c[0], sh.c[1], sh.c[2])
		var out := Vector3(sh.n[0], sh.n[1], sh.n[2]).normalized()
		var side := Vector3(sh.u[0], sh.u[1], sh.u[2])
		side = (side - out * side.dot(out)).normalized()
		was = Basis(side, out.cross(side), out)
	var now := Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.08)
	var hung := Vector3(-0.62, 1.12, 0.14)
	var st := [SurfaceTool.new(), SurfaceTool.new()]
	var any := [false, false]
	for s: SurfaceTool in st: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var ok := true
		for j in 3:
			var v := idx[t + j]
			if v < skin or not worn.has(int(bones[v * 4])) or wts[v * 4] < 0.3 or ex[v * 4 + 2] > 1.5 and ex[v * 4 + 2] < 6.5: ok = false
		if not ok: continue
		var hard := int(ex[idx[t] * 4] > 0.5)
		any[hard] = true
		for j in 3:
			var v := idx[t + j]
			var c := Color(col[v * 4], col[v * 4 + 1], col[v * 4 + 2])
			c = c.lerp(dye, clampf(col[v * 4 + 3], 0.0, 1.0) * 0.85)
			st[hard].set_color(c.lightened(0.08))
			var p := pos[v]
			var n := nrm[v]
			if sh.size() and int(bones[v * 4]) in arm: p = hung + now * (was.transposed() * (p - c0)); n = now * (was.transposed() * n)
			st[hard].set_normal(n)
			st[hard].add_vertex(p)
	any[0] = true
	_rod(st[0], Vector3(0, -0.2, 0), Vector3(0, POST, 0), 0.055, WOOD)
	_rod(st[0], Vector3(-0.78, 1.47, 0.0), Vector3(0.78, 1.5, 0.0), 0.04, WOOD.lightened(0.08))
	for s: Array in SPEARS:
		_rod(st[0], s[0], s[1], 0.018, WOOD.lightened(0.2))
		var way: Vector3 = (s[1] - s[0]).normalized()
		_rod(st[1], s[1], s[1] + way * 0.24, 0.036, Color(0.62, 0.6, 0.56), 0.0)
		any[1] = true
	# stones round the foot to hold it
	for k in 9:
		var a := TAU * k / 9.0 + sin(k * 5.1) * 0.2
		var at := Vector3(cos(a), 0, sin(a)) * (0.24 + 0.09 * sin(k * 2.7))
		_stone(st[0], at, 0.11 + 0.035 * sin(k * 3.3), Color(0.62, 0.58, 0.5).darkened(0.1 * (k % 3)))
	var am := ArrayMesh.new()
	for i in 2:
		if not any[i]: continue
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.metallic = 0.55 if i else 0.0
		m.emission_enabled = true          # a little light of its own, as the men have, or it is a black shape at noon
		m.emission = Color(0.16, 0.13, 0.1)
		m.metallic_specular = 0.6 if i else 0.3
		m.roughness = 0.42 if i else 0.85
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		st[i].index()
		st[i].commit(am)
		am.surface_set_material(am.get_surface_count() - 1, m)
	return am

static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color, end := 1.0) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	st.set_color(c)
	for k in 6:
		var n0 := x * cos(TAU * k / 6.0) + z * sin(TAU * k / 6.0)
		var n1 := x * cos(TAU * (k + 1) / 6.0) + z * sin(TAU * (k + 1) / 6.0)
		for q: Array in [[a, n0, 1.0], [b, n0, end], [b, n1, end], [a, n0, 1.0], [b, n1, end], [a, n1, 1.0]]:
			st.set_normal(q[1])
			st.add_vertex(q[0] + q[1] * r * q[2])

static func _stone(st: SurfaceTool, at: Vector3, r: float, c: Color) -> void:
	st.set_color(c)
	var up := at + Vector3(r * 0.15, r * 0.9, 0)
	for k in 5:
		var a0 := TAU * k / 5.0; var a1 := TAU * (k + 1) / 5.0
		var p0 := at + Vector3(cos(a0) * r, -0.03, sin(a0) * r); var p1 := at + Vector3(cos(a1) * r, -0.03, sin(a1) * r)
		var m0 := p0.lerp(up, 0.45) + Vector3(cos(a0), 0, sin(a0)) * r * 0.25; var m1 := p1.lerp(up, 0.45) + Vector3(cos(a1), 0, sin(a1)) * r * 0.25
		for q: Array in [[p0, m0, m1], [p0, m1, p1], [m0, up, m1]]:
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
			for p: Vector3 in q: st.set_normal(n); st.add_vertex(p)
