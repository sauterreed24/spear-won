class_name Regalia
extends RefCounted
## What marks a company's leaders out from its men, built here as small skinned meshes and worn over the
## ordinary soldier (Crowd.wear): the standard on its pole, the officer's crest and cloak, the trumpet.
## All three share a mesh, so a company's leaders cost one draw between them; the wearer's seed picks his part.

enum { STANDARD, OFFICER, TRUMPET }

## the sign on each army's cloth (see device() in soldier.gdshader)
const DEVICE := {"mac": [1.0], "car": [6.0], "syr": [3.0], "ely": [4.0], "cam": [7.0], "rom": [9.0], "reb": [2.0], "neu": [2.0]}
const WOOD := Color(0.42, 0.29, 0.17)
const GOLD := Color(0.88, 0.66, 0.26)
const BRONZE := Color(0.66, 0.45, 0.2)

var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _b := PackedFloat32Array()
var _w := PackedFloat32Array()
var _x := PackedFloat32Array()
var _c := PackedFloat32Array()
var _i := PackedInt32Array()

static func seed_of(role: int, r: float) -> float: return role * 0.1 + 0.01 + r * 0.08

## name: "std|<army>|<weapon bone>"
static func build(name: String) -> ArrayMesh:
	var r := Regalia.new()
	if name.begins_with("stuck|"):
		r._stuck(Crowd.meta.shields[name.get_slice("|", 1)])
		return r._mesh()
	var fac := name.get_slice("|", 1)
	var bone := name.get_slice("|", 2)
	r._standard(fac, bone)
	r._officer(fac)
	r._trumpet(fac, bone)
	return r._mesh()

func _bone(n: String) -> int: return (Crowd.meta.bones as Array).find(n)

func _vert(p: Vector3, n: Vector3, uv: Vector2, bones: Array, col: Color, mask: float, metal: float, rough: float, part: float, slack := 0.0) -> int:
	_p.append(p); _n.append(n.normalized()); _uv.append(uv)
	var bi := [0.0, 0.0, 0.0, 0.0]; var bw := [0.0, 0.0, 0.0, 0.0]
	for k in bones.size(): bi[k] = float(_bone(bones[k][0])); bw[k] = float(bones[k][1])
	_b.append_array(PackedFloat32Array(bi)); _w.append_array(PackedFloat32Array(bw))
	_x.append_array(PackedFloat32Array([metal, rough, part, slack * 0.49]))
	_c.append_array(PackedFloat32Array([col.r, col.g, col.b, mask]))
	return _p.size() - 1

func _quad(a: int, b: int, c: int, d: int) -> void: _i.append_array(PackedInt32Array([a, b, c, a, c, d]))

## a turned piece round the line from a to b: rings of (how far along, radius)
func _turned(a: Vector3, b: Vector3, rings: Array, sides: int, bones: Array, col: Color, metal: float, rough: float, part: float) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var base := _p.size()
	for g: Vector2 in rings:
		for k in sides:
			var t := TAU * k / sides
			var out := u * cos(t) + v * sin(t)
			_vert(a.lerp(b, g.x) + out * g.y, out, Vector2.ZERO, bones, col, 0.0, metal, rough, part)
	for g in rings.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			_quad(base + g * sides + k, base + g * sides + k2, base + (g + 1) * sides + k2, base + (g + 1) * sides + k)

## cloth hung from a bar: nx by ny squares, left to right and top to bottom, free at the foot
func _cloth(tl: Vector3, right: Vector3, down: Vector3, nx: int, ny: int, bones: Array, part: float, tails := false) -> void:
	var base := _p.size()
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx; var t := float(j) / ny
			var p := tl + right * u + down * t
			if tails and j == ny and i % 2 == 1: p -= down * 0.18
			_vert(p, right.cross(down), Vector2(u, 1.0 - t), bones, Color(0.85, 0.85, 0.85), 1.0, 0.0, 0.9, part, t)
	for j in ny:
		for i in nx: _quad(base + j * (nx + 1) + i, base + j * (nx + 1) + i + 1, base + (j + 1) * (nx + 1) + i + 1, base + (j + 1) * (nx + 1) + i)

func _standard(fac: String, bone: String) -> void:
	var on := [[bone, 1.0]]
	var part := 20.0
	# how far the grip is above the ground when the butt rests on it (tools/art/humans.py, WEAPONS)
	var g: float = {"w_spear": 0.9, "w_pike": 1.9, "w_lance": 1.3}.get(bone, 0.9)
	var top := (3.75 if bone != "w_lance" else 3.2) - g
	_turned(Vector3(0, -g, 0), Vector3(0, top, 0), [Vector2(0, 0.026), Vector2(1, 0.022)], 6, on, WOOD, 0.0, 0.7, part)
	var at := func(y: float) -> Vector3: return Vector3(0, top + y, 0)
	match fac:
		"rom":
			# the maniple's signum: discs down the pole under an open hand's wreath, and a small cloth
			for k in 3:
				var y := -0.62 - 0.26 * k
				_turned(at.call(y) + Vector3(0, 0, -0.045), at.call(y) + Vector3(0, 0, 0.045), [Vector2(0, 0.0), Vector2(0.1, 0.105), Vector2(0.9, 0.105), Vector2(1, 0.0)], 12, on, GOLD, 0.85, 0.3, part)
			_turned(at.call(-0.06), at.call(0.26), [Vector2(0, 0.03), Vector2(0.35, 0.11), Vector2(0.7, 0.09), Vector2(1, 0.0)], 8, on, GOLD, 0.85, 0.3, part)
			_bar_cloth(at.call(-0.12), 0.62, 0.42, on)
		"car":
			# disc over crescent, the sign the Carthaginians set on their poles, over a deep cloth
			_turned(at.call(0.2) + Vector3(0, 0, -0.03), at.call(0.2) + Vector3(0, 0, 0.03), [Vector2(0, 0.0), Vector2(0.1, 0.13), Vector2(0.9, 0.13), Vector2(1, 0.0)], 14, on, GOLD, 0.85, 0.3, part)
			for k in 8:
				var a0 := PI * (1.02 + 0.96 * k / 8.0); var a1 := PI * (1.02 + 0.96 * (k + 1) / 8.0)
				var c: Vector3 = at.call(0.24)
				_turned(c + Vector3(cos(a0), sin(a0), 0) * 0.23, c + Vector3(cos(a1), sin(a1), 0) * 0.23, [Vector2(0, 0.028 * sin(PI * (k + 0.2) / 8.2)), Vector2(1, 0.028 * sin(PI * (k + 1.0) / 8.2))], 5, on, GOLD, 0.85, 0.3, part)
			_bar_cloth(at.call(-0.12), 0.74, 1.0, on)
		_:
			# a spearhead over a hanging cloth
			_turned(at.call(-0.04), at.call(0.42), [Vector2(0, 0.028), Vector2(0.12, 0.05), Vector2(0.2, 0.026), Vector2(0.42, 0.07), Vector2(1, 0.0)], 6, on, GOLD, 0.85, 0.3, part)
			_bar_cloth(at.call(-0.14), 0.82, 0.95, on)

func _bar_cloth(c: Vector3, wide: float, deep: float, on: Array) -> void:
	_turned(c + Vector3(-wide * 0.56, 0, -0.03), c + Vector3(wide * 0.56, 0, -0.03), [Vector2(0, 0.0), Vector2(0.02, 0.028), Vector2(0.05, 0.016), Vector2(0.95, 0.016), Vector2(0.98, 0.028), Vector2(1, 0.0)], 5, on, GOLD, 0.8, 0.35, 20.0)
	_cloth(c + Vector3(-wide * 0.5, 0, -0.045), Vector3(wide, 0, 0), Vector3(0, -deep, 0), 6, 6, on, 20.25, true)

## a crest set across the helmet, so the men behind can find him, and a cloak in the army's colour
func _officer(fac: String) -> void:
	var on := [["Head", 1.0]]
	var part := 21.0
	var c := Vector3(0, 1.72, 0.01)
	var plume := Color(0.86, 0.82, 0.74) if fac in ["mac", "cam", "syr"] else Color(0.46, 0.09, 0.06)
	var arc := 10
	var base := _p.size()
	for k in arc + 1:
		var a := PI * (0.06 + 0.88 * k / arc)
		var dir := Vector3(cos(a), sin(a), 0)
		for s in [-1.0, 1.0]:
			_vert(c + dir * 0.13 + Vector3(0, 0, 0.022 * s), dir + Vector3(0, 0, s), Vector2.ZERO, on, plume * 0.6, 0.0, 0.0, 0.9, part)
			_vert(c + dir * (0.27 + 0.015 * (k % 2)) + Vector3(0, 0, 0.034 * s), dir + Vector3(0, 0, s * 0.6), Vector2.ZERO, on, plume, 0.0, 0.0, 0.9, part)
	for k in arc:
		var q := base + k * 4
		_quad(q, q + 4, q + 5, q + 1); _quad(q + 2, q + 3, q + 7, q + 6); _quad(q + 1, q + 5, q + 7, q + 3)
	# the cloak falls from the shoulders and swings free at the hem
	var top := 1.5
	base = _p.size()
	for j in 7:
		var t := j / 6.0
		for i in 9:
			var u := i / 8.0 - 0.5
			var x := u * (0.46 + 0.32 * t)
			var z := 0.15 + 0.13 * t + 0.03 * sin(u * 25.0) * t - 0.36 * u * u * (1.0 - 0.5 * t)
			var sh := 0.85 * (0.86 + 0.14 * sin(u * 25.0) * t)
			_vert(Vector3(x, top - 1.08 * t, z), Vector3(u * 1.2, 0.1, 1.0), Vector2(u, t), [["spine_03", 1.0 - 0.75 * t], ["pelvis", 0.75 * t]], Color(sh, sh, sh), 1.0, 0.0, 0.92, 21.5, 0.55 * t)
	for j in 6:
		for i in 8: _quad(base + j * 9 + i, base + j * 9 + i + 1, base + (j + 1) * 9 + i + 1, base + (j + 1) * 9 + i)

## the salpinx: a long straight tube of bronze with a bell at the end, carried upright
func _trumpet(_fac: String, bone: String) -> void:
	var on := [[bone, 1.0]]
	_turned(Vector3(0.0, -0.15, -0.02), Vector3(0, 1.25, -0.02), [Vector2(0, 0.022), Vector2(0.03, 0.03), Vector2(0.06, 0.018), Vector2(0.72, 0.024), Vector2(0.88, 0.045), Vector2(0.97, 0.095), Vector2(1, 0.13), Vector2(0.99, 0.12), Vector2(0.9, 0.03)], 9, on, BRONZE, 0.85, 0.3, 22.0)

## three arrows in the face of a shield
func _stuck(sh: Dictionary) -> void:
	var v := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
	var c: Vector3 = v.call(sh.c); var u: Vector3 = v.call(sh.u); var w: Vector3 = v.call(sh.v); var n: Vector3 = v.call(sh.n)
	var on := [["lowerarm_l", 1.0]]
	for k: Array in [[-0.4, 0.3, 0.2, -0.25], [0.35, 0.12, -0.12, -0.35], [0.0, -0.45, 0.3, -0.15]]:
		var at: Vector3 = c + u * k[0] * sh.r[0] + w * k[1] * sh.r[1] + n * 0.03
		var d: Vector3 = (n + u * k[2] + w * k[3]).normalized()
		_turned(at, at + d * 0.6, [Vector2(0, 0.009), Vector2(1, 0.009)], 3, on, WOOD, 0.0, 0.8, 0.0)
		_turned(at + d * 0.46, at + d * 0.62, [Vector2(0, 0.012), Vector2(0.2, 0.03), Vector2(1, 0.03)], 3, on, Color(0.85, 0.82, 0.74), 0.0, 0.9, 0.0)

func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _p; arrays[Mesh.ARRAY_NORMAL] = _n; arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_CUSTOM0] = _b; arrays[Mesh.ARRAY_CUSTOM1] = _w; arrays[Mesh.ARRAY_CUSTOM2] = _x; arrays[Mesh.ARRAY_CUSTOM3] = _c
	arrays[Mesh.ARRAY_INDEX] = _i
	var flags := 0
	for k in 4: flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	am.custom_aabb = AABB(Vector3(-6, -0.5, -6), Vector3(12, 5.5, 12))
	return am
