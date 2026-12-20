class_name Field
extends Node3D
## The battlefield: ground shaped from the hex heights and painted with photoscanned layers, the sea,
## trees, scrub, grass and rocks, the forts and camps, the soft hex grid and the move overlays, the sky
## and the light for the chapter.
##
## Speed: heights come from a grid baked once at build time, so height_at and ray_ground are cheap
## enough to call every frame. The grid and every overlay are drawn by the ground shader itself from a
## one-texel-per-hex texture, so marking a hundred hexes costs no extra draw calls.

const WATER_Y := 0.25
const STEP := 1.0        ## terrain mesh spacing over the field, in metres
const HSTEP := 1.0       ## baked height grid spacing
const CTRL_M := 36.0     ## how far the baked ground layers reach beyond the field
const MAX_DEPTH := 6.0   ## sea depth that reads as open water
const OUTER := 230.0     ## how far the land and sea run toward the horizon

## 0 low, 1 medium, 2 high: shadow distance and quality, prop and grass density, ground detail
static var quality := 1

var map: HexMap
var tod := "dawn"
var heights: PackedFloat32Array   ## per cell
var terrain: MeshInstance3D
var water: MeshInstance3D
var fans: Dictionary = {}         ## cell index -> draped hex mesh (kept for callers that want one)
var marks: Node3D                 ## one child per mark (layer, cell, kind); the ground shader draws them
var fires: Dictionary = {}        ## cell index -> Node3D
var min_x: float; var max_x: float; var min_z: float; var max_z: float
var noise := FastNoiseLite.new()
var warp := FastNoiseLite.new()   ## bends hex outlines so coasts and hillsides don't follow the grid
var sun: DirectionalLight3D
var env: WorldEnvironment

var _ctr := PackedVector2Array()       ## cell centres
var _nb: Array[PackedInt32Array] = []  ## each cell and its neighbours
# baked height grid over the field: base height, noise roughness, water fraction
var _gx0 := 0.0; var _gz0 := 0.0
var _gnx := 0; var _gnz := 0
var _gh := PackedFloat32Array()
var _gr := PackedFloat32Array()
var _gw := PackedFloat32Array()
var _hmax := 0.0
# ground layer control maps and the per-hex overlay texture
var _ctrl_rect := Vector4()
var _ctrl_b_img: Image
var _ground_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _cell_img: Image
var _cell_tex: ImageTexture
var _info_tex: ImageTexture
var _marks_dirty := false

static func ter_color(t: String) -> Color:
	return Color.hex((int(DB.ter(t).col) << 8) | 0xff)

static func fac_color(fac: String) -> Color:
	return Color.hex((int(DB.fac(fac).col) << 8) | 0xff)

func build(m: HexMap, time_of_day := "dawn") -> void:
	map = m
	tod = time_of_day
	noise.seed = 7
	noise.frequency = 0.08
	warp.seed = 21
	warp.frequency = 0.075
	warp.fractal_octaves = 2
	heights.resize(map.cells.size())
	for c in map.cells:
		heights[c.i] = _cell_h(c)
		_ctr.append(map.world(c))
	_shelve_sea()
	for c in map.cells:
		var nb := PackedInt32Array([c.i])
		for n in map.neighbors(c): nb.append(n.i)
		_nb.append(nb)
	var a := map.world(map.cells[0])
	var b := map.world(map.cells[map.cells.size() - 1])
	min_x = a.x - HexMap.HW; max_x = b.x + HexMap.HW
	min_z = a.y - HexMap.HR; max_z = b.y + HexMap.HR
	_bake_heights()
	_bake_ground()
	_build_cell_textures()
	_build_terrain()
	_build_water()
	EnvProps.build(self)
	_build_light()
	marks = Node3D.new()
	marks.name = "Marks"
	add_child(marks)

func _cell_h(c: Cell) -> float:
	var h := float(DB.ter(c.t).h)
	if c.t == "mount": h += 1.5
	return h

## the sea floor shelves away from the beach instead of dropping off a cliff at the first sea hex
func _shelve_sea() -> void:
	var dist := {}
	var front: Array[Cell] = []
	for c in map.cells:
		if not c.water(): dist[c.i] = 0; front.append(c)
	var step := 0
	while front.size() and step < 4:
		step += 1
		var nxt: Array[Cell] = []
		for c in front:
			for n in map.neighbors(c):
				if dist.has(n.i): continue
				dist[n.i] = step
				nxt.append(n)
		front = nxt
	for c in map.cells:
		if c.t != "sea": continue
		var d: int = dist.get(c.i, 9)
		heights[c.i] = [-3.8, -0.55, -1.9, -3.0][mini(d, 3)] if d > 0 else heights[c.i]

func _cell_rough(c: Cell) -> float:
	match c.t:
		"hill": return 0.5
		"mount": return 1.6
		"sea", "river", "ford": return 0.05
	return 0.12

# ------------------------------------------------------------------ heights

## the smooth hex-blended height, roughness and water fraction at a point inside the field
func _blend_at(x: float, z: float) -> Vector3:
	var c := cell_near(x, z)
	var sw := 0.0
	var sh := 0.0
	var sr := 0.0
	var swat := 0.0
	# a smooth bump rather than a sharp falloff, so neighbouring hexes slope into each other
	var R := HexMap.HR * 1.8
	for i in _nb[c.i]:
		var w := _ctr[i]
		var d2 := ((x - w.x) * (x - w.x) + (z - w.y) * (z - w.y)) / (R * R)
		var k := maxf(0.0, 1.0 - d2)
		k = k * k
		# points past the outer hexes' corners still take the nearest hex's height
		if i == c.i: k = maxf(k, 0.01)
		sw += k; sh += k * heights[i]
		var ci: Cell = map.cells[i]
		sr += k * _cell_rough(ci)
		if ci.water(): swat += k
	sw = maxf(sw, 1e-4)
	return Vector3(sh / sw, sr / sw, swat / sw)

func _bake_heights() -> void:
	_gx0 = min_x - 2.0; _gz0 = min_z - 2.0
	_gnx = int(ceil((max_x + 2.0 - _gx0) / HSTEP)) + 1
	_gnz = int(ceil((max_z + 2.0 - _gz0) / HSTEP)) + 1
	_gh.resize(_gnx * _gnz); _gr.resize(_gnx * _gnz); _gw.resize(_gnx * _gnz)
	_hmax = -100.0
	for j in _gnz:
		for i in _gnx:
			var x := clampf(_gx0 + i * HSTEP, min_x + 0.01, max_x - 0.01)
			var z := clampf(_gz0 + j * HSTEP, min_z + 0.01, max_z - 0.01)
			var v := _blend_at(x + warp.get_noise_2d(x, z) * 2.1, z + warp.get_noise_2d(z + 91.0, x) * 2.1)
			var k := j * _gnx + i
			_gh[k] = v.x; _gr[k] = v.y; _gw[k] = v.z
			_hmax = maxf(_hmax, v.x + v.y)

func _grid(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - _gx0) / HSTEP, 0.0, _gnx - 1.001)
	var fz := clampf((z - _gz0) / HSTEP, 0.0, _gnz - 1.001)
	var i := int(fx); var j := int(fz)
	var tx := fx - i; var tz := fz - j
	var k := j * _gnx + i
	var a := lerpf(arr[k], arr[k + 1], tx)
	var b := lerpf(arr[k + _gnx], arr[k + _gnx + 1], tx)
	return lerpf(a, b, tz)

## terrain height at any world point: hex heights blended smoothly, a little noise, and beyond the
## field low hills rolling away inland and the sea floor falling away offshore
func height_at(x: float, z: float) -> float:
	var cx := clampf(x, min_x + 0.1, max_x - 0.1)
	var cz := clampf(z, min_z + 0.1, max_z - 0.1)
	var h := _grid(_gh, cx, cz) + noise.get_noise_2d(x, z) * _grid(_gr, cx, cz)
	if cx == x and cz == z: return h
	var out_d := Vector2(x - cx, z - cz).length()
	var k := smoothstep(0.0, 14.0, out_d)
	var land := maxf(1.6 + (noise.get_noise_2d(x * 0.35, z * 0.35) + 0.3) * 4.5, 1.1) + out_d * 0.08
	var sea := -4.0 - out_d * 0.02
	var wet := smoothstep(0.3, 0.7, _grid(_gw, cx, cz))
	return lerpf(h, lerpf(land, sea, wet), k)

func color_at(x: float, z: float) -> Color:
	return ter_color(cell_near(x, z).t)

## centre of a cell in the world, on the ground
func cell_pos(c: Cell) -> Vector3:
	var w := map.world(c)
	return Vector3(w.x, stand_h(c), w.y)

func stand_h(c: Cell) -> float:
	var w := map.world(c)
	return maxf(height_at(w.x, w.y), WATER_Y - 0.35)

## the cell under a world point (standard cube rounding)
func cell_at_world(x: float, z: float) -> Cell:
	var r := z / (1.5 * HexMap.HR)
	var q := x / HexMap.HW - r / 2.0
	var cx := q; var cz := r; var cy := -q - r
	var rx := roundf(cx); var ry := roundf(cy); var rz := roundf(cz)
	var dx := absf(rx - cx); var dy := absf(ry - cy); var dz := absf(rz - cz)
	if dx > dy and dx > dz: rx = -ry - rz
	elif dy > dz: ry = -rx - rz
	else: rz = -rx - ry
	return map.hex_at(int(rx), int(rz))

## the nearest real cell to any world point (clamped to the field)
func cell_near(x: float, z: float) -> Cell:
	var c := cell_at_world(x, z)
	if c: return c
	var row := clampi(roundi(z / (1.5 * HexMap.HR)), 0, map.rows - 1)
	var q := x / HexMap.HW - row / 2.0
	var col := clampi(roundi(q + (row - (row & 1)) / 2.0), 0, map.cols - 1)
	return map.at(col, row)

## the point where a screen ray meets the ground (or the sea surface)
func ray_ground(from: Vector3, dir: Vector3) -> Vector3:
	if dir.y > -1e-4: return Vector3.INF
	var top := maxf(_hmax + 2.0, 32.0)
	var t := maxf(0.0, (from.y - top) / -dir.y)
	var lo := t
	for i in 400:
		var p := from + dir * t
		var gap := p.y - maxf(height_at(p.x, p.z), WATER_Y)
		if gap <= 0.0:
			var hi := t
			for k in 10:
				var mid := (lo + hi) * 0.5
				var pm := from + dir * mid
				if pm.y <= maxf(height_at(pm.x, pm.z), WATER_Y): hi = mid
				else: lo = mid
			return from + dir * hi
		lo = t
		# the ground never climbs faster than about 1.6 in 1, so this step can't jump through it
		t += clampf(gap * 0.55, 0.15, 6.0)
		if t > 2000.0: break
	return Vector3.INF

# ------------------------------------------------------------------ ground layers

## weights per terrain: sand, dry grass, meadow, dirt | rock, farm
const LAYER_W := {
	"plain": [0.0, 0.62, 0.3, 0.08, 0.0, 0.0],
	"meadow": [0.0, 0.25, 0.75, 0.0, 0.0, 0.0],
	"farm": [0.0, 0.75, 0.0, 0.25, 0.0, 1.0],
	"forest": [0.0, 0.2, 0.55, 0.25, 0.0, 0.0],
	"hill": [0.0, 0.6, 0.15, 0.15, 0.1, 0.0],
	"mount": [0.0, 0.1, 0.0, 0.2, 0.7, 0.0],
	"sand": [1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"sea": [1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"river": [0.6, 0.0, 0.0, 0.4, 0.0, 0.0],
	"ford": [0.6, 0.0, 0.0, 0.4, 0.0, 0.0],
	"road": [0.0, 0.7, 0.15, 0.15, 0.0, 0.0],
	"camp": [0.0, 0.45, 0.0, 0.55, 0.0, 0.0],
	"fort": [0.0, 0.35, 0.0, 0.5, 0.15, 0.0],
	"marsh": [0.0, 0.0, 0.7, 0.3, 0.0, 0.0],
	"town": [0.0, 0.3, 0.0, 0.7, 0.0, 0.0],
	"temple": [0.0, 0.4, 0.0, 0.5, 0.1, 0.0],
	"ruin": [0.0, 0.5, 0.0, 0.3, 0.2, 0.0],
	"wall": [0.0, 0.3, 0.0, 0.5, 0.2, 0.0],
	"gate": [0.0, 0.3, 0.0, 0.7, 0.0, 0.0],
}

func _layer_w(t: String) -> Array:
	return LAYER_W.get(t, LAYER_W.plain)

## bakes two small control maps over the field and a margin: layer weights, rock, farmland and the
## depth of the sea floor (which the sea shader reads for its colour and foam)
func _bake_ground() -> void:
	var x0 := min_x - CTRL_M; var z0 := min_z - CTRL_M
	var nx := int(ceil((max_x - min_x + 2.0 * CTRL_M))) + 1
	var nz := int(ceil((max_z - min_z + 2.0 * CTRL_M))) + 1
	_ctrl_rect = Vector4(x0, z0, 1.0 / nx, 1.0 / nz)
	var da := PackedByteArray(); da.resize(nx * nz * 4)
	var db := PackedByteArray(); db.resize(nx * nz * 4)
	var roads := _road_segments()
	var R := HexMap.HR * 1.25
	for j in nz:
		for i in nx:
			# texel centres, so the shader's bilinear reads line up
			var x := x0 + i + 0.5
			var z := z0 + j + 0.5
			var h := height_at(x, z)
			var cx := clampf(x, min_x, max_x)
			var cz := clampf(z, min_z, max_z)
			var w := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			cx += warp.get_noise_2d(cx * 1.7, cz * 1.7) * 1.3
			cz += warp.get_noise_2d(cz * 1.7 + 50.0, cx * 1.7) * 1.3
			var c := cell_near(cx, cz)
			var sw := 0.0
			for ni in _nb[c.i]:
				var p := _ctr[ni]
				var d := sqrt((cx - p.x) * (cx - p.x) + (cz - p.y) * (cz - p.y))
				var k := maxf(0.0, 1.0 - d / R)
				k *= k
				if ni == c.i: k = maxf(k, 0.01)
				if k <= 0.0: continue
				var lw: Array = _layer_w(map.cells[ni].t)
				for li in 6: w[li] += lw[li] * k
				sw += k
			if sw > 0.0:
				for li in 6: w[li] /= sw
			# outside the field the land turns to rolling dry grass and meadow
			var out_d := Vector2(x - clampf(x, min_x, max_x), z - clampf(z, min_z, max_z)).length()
			if out_d > 0.0:
				var k := smoothstep(0.0, 12.0, out_d)
				var dn := noise.get_noise_2d(x * 0.9, z * 0.9)
				var land := [0.0, 0.4 + dn * 0.7, 0.5 - dn * 0.7, 0.15, 0.0, 0.0]
				for li in 6: w[li] = lerpf(w[li], maxf(land[li], 0.0), k)
			# the shore and the sea floor are sand whatever the field says
			var shore := 1.0 - smoothstep(WATER_Y + 0.15, WATER_Y + 0.9, h)
			if shore > 0.0:
				for li in 6: w[li] *= 1.0 - shore
				w[0] += shore
			# roads: a worn track joining the road hexes
			if roads.size():
				var rd := 1e9
				for s in roads:
					rd = minf(rd, _seg_dist(Vector2(x, z), s[0], s[1]))
				var rk := 1.0 - smoothstep(0.45, 1.15, rd + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.3)
				if rk > 0.0:
					for li in 3: w[li] *= 1.0 - rk
					w[3] = lerpf(w[3], 1.0, rk)
			var o := (j * nx + i) * 4
			da[o] = int(clampf(w[0], 0.0, 1.0) * 255.0)
			da[o + 1] = int(clampf(w[1], 0.0, 1.0) * 255.0)
			da[o + 2] = int(clampf(w[2], 0.0, 1.0) * 255.0)
			da[o + 3] = int(clampf(w[3], 0.0, 1.0) * 255.0)
			db[o] = int(clampf(w[4], 0.0, 1.0) * 255.0)
			db[o + 1] = int(clampf(w[5], 0.0, 1.0) * 255.0)
			# square-root depth: fine steps in the first few hands of water, where the foam line lives
			db[o + 2] = int(sqrt(clampf((WATER_Y - h) / MAX_DEPTH, 0.0, 1.0)) * 255.0 + 0.5)
			db[o + 3] = 255
	var ia := Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, da)
	_ctrl_b_img = Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, db)
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = preload("res://view/terrain.gdshader")
	_ground_mat.set_shader_parameter("ctrl_a", ImageTexture.create_from_image(ia))
	_ground_mat.set_shader_parameter("ctrl_b", ImageTexture.create_from_image(_ctrl_b_img))
	_ground_mat.set_shader_parameter("ctrl_rect", _ctrl_rect)
	_ground_mat.set_shader_parameter("ground_albedo", preload("res://assets/env/ground/ground_albedo.webp"))
	_ground_mat.set_shader_parameter("ground_normal", preload("res://assets/env/ground/ground_normal.webp"))
	_ground_mat.set_shader_parameter("macro_noise", preload("res://assets/env/ground/macro_noise.png"))
	_ground_mat.set_shader_parameter("water_y", WATER_Y)
	_ground_mat.set_shader_parameter("field_rect", Vector4(min_x, min_z, max_x, max_z))
	_ground_mat.set_shader_parameter("near_far", 0.0 if quality == 0 else 1.0)
	# grade the photographs toward the art direction's palette: pale gold sand, straw, sage
	_ground_mat.set_shader_parameter("tint_sand", Color(1.04, 0.97, 0.84))
	_ground_mat.set_shader_parameter("tint_dry", Color(0.92, 0.86, 0.64))
	_ground_mat.set_shader_parameter("tint_meadow", Color(0.86, 0.95, 0.66))
	_ground_mat.set_shader_parameter("tint_dirt", Color(0.86, 0.8, 0.74))
	_ground_mat.set_shader_parameter("tint_rock", Color(1.1, 1.04, 0.95))

func _road_segments() -> Array:
	var out := []
	for c in map.cells:
		if c.t != "road": continue
		var n_roads := 0
		for n in map.neighbors(c):
			if n.t == "road":
				n_roads += 1
				if n.i > c.i: out.append([_ctr[c.i], _ctr[n.i]])
		if n_roads == 0: out.append([_ctr[c.i] - Vector2(1.2, 0), _ctr[c.i] + Vector2(1.2, 0)])
	return out

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## one texel per hex: the overlay colour (cell_tex) and whether the hex shows the grid (cell_info)
func _build_cell_textures() -> void:
	_cell_img = Image.create(map.cols, map.rows, false, Image.FORMAT_RGBA8)
	_cell_tex = ImageTexture.create_from_image(_cell_img)
	var info := Image.create(map.cols, map.rows, false, Image.FORMAT_RGBA8)
	for c in map.cells:
		var g := 0.0 if c.t == "sea" or c.t == "mount" else 1.0
		info.set_pixel(c.col, c.row, Color(g, 0, 0, 1))
	_info_tex = ImageTexture.create_from_image(info)
	for mat in [_ground_mat]:
		_apply_hex_uniforms(mat)

func _apply_hex_uniforms(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("cell_tex", _cell_tex)
	mat.set_shader_parameter("cell_info", _info_tex)
	mat.set_shader_parameter("map_size", Vector2(map.cols, map.rows))
	mat.set_shader_parameter("hex_r", HexMap.HR)

# ------------------------------------------------------------------ terrain mesh

func _build_terrain() -> void:
	var xs := _axis(min_x, max_x, STEP)
	var zs := _axis(min_z, max_z, STEP)
	terrain = _grid_mesh(xs, zs, true)
	terrain.material_override = _ground_mat
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.name = "Terrain"
	add_child(terrain)
	# a coarser copy of the land casts the hills' shadows, at a fraction of the cost
	var shadow := _grid_mesh(_axis(min_x, max_x, STEP * 2.5), _axis(min_z, max_z, STEP * 2.5), false)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# sunk a little so it shades the hills behind it but never the ground it stands in for
	shadow.position.y = -0.45
	shadow.name = "TerrainShadow"
	add_child(shadow)

func _grid_mesh(xs: PackedFloat32Array, zs: PackedFloat32Array, normals: bool) -> MeshInstance3D:
	var nx := xs.size()
	var nz := zs.size()
	var verts := PackedVector3Array(); verts.resize(nx * nz)
	for j in nz:
		for i in nx:
			verts[j * nx + i] = Vector3(xs[i], height_at(xs[i], zs[j]), zs[j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if normals:
		var nrm := PackedVector3Array(); nrm.resize(nx * nz)
		for j in nz:
			for i in nx:
				var i0 := maxi(i - 1, 0); var i1 := mini(i + 1, nx - 1)
				var j0 := maxi(j - 1, 0); var j1 := mini(j + 1, nz - 1)
				var dx := verts[j * nx + i1] - verts[j * nx + i0]
				var dz := verts[j1 * nx + i] - verts[j0 * nx + i]
				nrm[j * nx + i] = dz.cross(dx).normalized()
		arrays[Mesh.ARRAY_NORMAL] = nrm
	var idx := PackedInt32Array(); idx.resize((nx - 1) * (nz - 1) * 6)
	var o := 0
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			idx[o] = a; idx[o + 1] = a + 1; idx[o + 2] = a + nx
			idx[o + 3] = a + 1; idx[o + 4] = a + nx + 1; idx[o + 5] = a + nx
			o += 6
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi

## fine spacing over the field, then steps that grow toward the horizon
func _axis(a: float, b: float, step0: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var inner := 6.0
	var v := a - inner
	while v <= b + inner:
		out.append(v); v += step0
	var step := step0
	v = out[out.size() - 1]
	while v < b + OUTER:
		step *= 1.2; v += step; out.append(v)
	var lo := PackedFloat32Array()
	step = step0
	v = out[0]
	while v > a - OUTER:
		step *= 1.2; v -= step; lo.append(v)
	lo.reverse()
	lo.append_array(out)
	return lo

# ------------------------------------------------------------------ the sea

func _build_water() -> void:
	water = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(max_x - min_x + OUTER * 2.0 + 200.0, max_z - min_z + OUTER * 2.0 + 200.0)
	water.mesh = p
	water.position = Vector3((min_x + max_x) / 2, WATER_Y, (min_z + max_z) / 2)
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = preload("res://view/water.gdshader")
	_water_mat.set_shader_parameter("ctrl_b", ImageTexture.create_from_image(_ctrl_b_img))
	_water_mat.set_shader_parameter("ctrl_rect", _ctrl_rect)
	_water_mat.set_shader_parameter("max_depth", MAX_DEPTH)
	_water_mat.set_shader_parameter("wave_tex", preload("res://assets/env/water/water_normal.png"))
	_water_mat.set_shader_parameter("macro_noise", preload("res://assets/env/ground/macro_noise.png"))
	_apply_hex_uniforms(_water_mat)
	water.material_override = _water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.name = "Sea"
	add_child(water)

# ------------------------------------------------------------------ sky and light

const SKIES := {
	"dawn": "res://assets/env/sky/kloppenheim_06_puresky_2k.hdr",
	"day": "res://assets/env/sky/kloofendal_43d_clear_puresky_2k.hdr",
}

func _build_light() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_blend_splits = quality >= 2
	match quality:
		0:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 110.0
		1:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 150.0
			sun.directional_shadow_split_1 = 0.3
		_:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = 200.0
	RenderingServer.directional_shadow_atlas_set_size(2048 if quality == 0 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][clampi(quality, 0, 2)])
	var e := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load(SKIES.get(tod, SKIES.dawn))
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if quality == 0 else Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_aerial_perspective = 0.25
	e.fog_sky_affect = 0.15
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.ssao_enabled = quality >= 2
	e.ssao_radius = 1.6
	e.ssao_intensity = 1.6
	e.adjustment_enabled = true
	match tod:
		"day":
			# high white sun, short hard shadows, haze in the distance
			sun.rotation_degrees = Vector3(-43, 216, 0)
			sun.light_color = Color("#fff3e2")
			sun.light_energy = 1.5
			pano.energy_multiplier = 0.9
			e.ambient_light_energy = 0.65
			e.tonemap_exposure = 0.85
			e.tonemap_white = 6.0
			e.fog_light_color = Color("#c9d6e2")
			e.fog_density = 0.0016
			e.fog_sun_scatter = 0.1
			e.adjustment_saturation = 1.05
			e.adjustment_contrast = 1.04
		_:
			# summer dawn: a low peach sun across the field, blue-grey shadows, a haze over the sea
			sun.rotation_degrees = Vector3(-24, 220, 0)
			sun.light_color = Color("#ffd0a8")
			sun.light_energy = 1.55
			sun.shadow_opacity = 0.85
			pano.energy_multiplier = 1.0
			e.ambient_light_energy = 1.0
			e.ambient_light_sky_contribution = 1.0
			e.tonemap_exposure = 0.85
			e.tonemap_white = 5.0
			e.fog_light_color = Color("#b8aba3")
			e.fog_density = 0.0011
			e.fog_sun_scatter = 0.12
			e.fog_height = 0.9
			e.fog_height_density = 0.04
			e.adjustment_saturation = 1.08
			e.adjustment_contrast = 1.05
	env = WorldEnvironment.new()
	env.name = "Env"
	env.environment = e
	add_child(env)
	add_child(sun)

# ------------------------------------------------------------------ overlays

const MARK_COLS := {
	"move": Color(0.45, 0.72, 1.0, 0.55),
	"reach": Color(1.0, 0.35, 0.25, 0.16),
	"target": Color(1.0, 0.25, 0.2, 0.55),
	"path": Color(1.0, 0.85, 0.35, 0.5),
	"dest": Color(1.0, 0.85, 0.35, 0.7),
	"danger": Color(0.85, 0.15, 0.1, 0.22),
	"sel": Color(1.0, 0.95, 0.75, 0.45),
	"hover": Color(1.0, 1.0, 1.0, 0.25),
	"intent": Color(1.0, 0.45, 0.1, 0.5),
}

func clear_marks(layer := "") -> void:
	for ch in marks.get_children():
		if layer == "" or ch.get_meta("layer", "") == layer:
			marks.remove_child(ch)
			ch.free()
	_dirty_marks()

func mark(c: Cell, kind: String, layer := "sel") -> void:
	if not c: return
	var n := Node.new()
	n.set_meta("layer", layer)
	n.set_meta("cell", c.i)
	n.set_meta("kind", kind)
	marks.add_child(n)
	_dirty_marks()

func _dirty_marks() -> void:
	if _marks_dirty: return
	_marks_dirty = true
	_flush_marks.call_deferred()

## lay every mark, in order, over its hex's texel and upload the little texture once
func _flush_marks() -> void:
	_marks_dirty = false
	if not is_instance_valid(marks): return
	_cell_img.fill(Color(0, 0, 0, 0))
	for ch in marks.get_children():
		var c: Cell = map.cells[int(ch.get_meta("cell"))]
		var m: Color = MARK_COLS.get(ch.get_meta("kind"), MARK_COLS.sel)
		var d := _cell_img.get_pixel(c.col, c.row)
		var a := m.a + d.a * (1.0 - m.a)
		var rgb := (Color(m.r, m.g, m.b) * m.a + Color(d.r, d.g, d.b) * d.a * (1.0 - m.a)) / maxf(a, 1e-4)
		_cell_img.set_pixel(c.col, c.row, Color(rgb.r, rgb.g, rgb.b, a))
	_cell_tex.update(_cell_img)

## a hex draped on the ground, shrunk a little so neighbours read apart
func fan(c: Cell) -> Mesh:
	if fans.has(c.i): return fans[c.i]
	var ctr := map.world(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R := HexMap.HR * 0.94
	for i in 6:
		var a0 := deg_to_rad(60 * i - 30)
		var a1 := deg_to_rad(60 * (i + 1) - 30)
		for v in [Vector2.ZERO, Vector2(cos(a0), sin(a0)) * R, Vector2(cos(a1), sin(a1)) * R]:
			var x: float = ctr.x + v.x; var z: float = ctr.y + v.y
			st.set_uv(Vector2(v.length() / R, 0))
			st.add_vertex(Vector3(x, maxf(height_at(x, z), WATER_Y) + 0.07, z))
	var mesh := st.commit()
	fans[c.i] = mesh
	return mesh

func set_fire(c: Cell, n: int) -> void:
	if n <= 0:
		if fires.has(c.i): fires[c.i].queue_free(); fires.erase(c.i)
		return
	if fires.has(c.i): return
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.direction = Vector3.UP
	p.spread = 15
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.5
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.0
	var q := QuadMesh.new(); q.size = Vector2(0.8, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.8, 0.3, 0.9))
	g.set_color(1, Color(0.6, 0.1, 0.0, 0.0))
	p.color_ramp = g
	p.position = cell_pos(c) + Vector3(0, 0.5, 0)
	add_child(p)
	fires[c.i] = p
