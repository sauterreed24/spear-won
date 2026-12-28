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
const DEEP := -2.6        ## a sea floor below this is never seen
const MAX_DEPTH := 6.0   ## sea depth that reads as open water
const OUTER := 620.0     ## how far the land and sea run toward the horizon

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
var wx := "clear"                 ## weather: clear, mist, rain, storm
var vale: Vale = null            ## a battle round a bowl has its own land. Set before build()
var war := false                  ## the island of the War for Sicily: its own light, sea and marks. Set before build()
var footprints: Array = []        ## landmarks levelled into the ground (Structures.footprints)
var built: Structures.Built       ## gates, fire points
var ridge := FastNoiseLite.new()  ## rocky crests on the mountains
var _peak := PackedFloat32Array() ## per cell: how far a mountain's crest rises above its shoulders
var _zones: Array = []            ## levelled ground: [centre, half extents, yaw, height, fade, round]
var _fx: Node3D                   ## weather and fire: rebuilt with the mood
var _lights: Array = []           ## [OmniLight3D, base energy, phase]
var _rain: MultiMeshInstance3D
var _bolt_t := 0.0
var _flash := 0.0
var _env_base := {}

var _ctr := PackedVector2Array()       ## cell centres
var _nb: Array[PackedInt32Array] = []  ## each cell and its neighbours
# baked height grid over the field: base height, noise roughness, water fraction
var _gx0 := 0.0; var _gz0 := 0.0
var _gnx := 0; var _gnz := 0
var _gh := PackedFloat32Array()
var _gr := PackedFloat32Array()
var _gw := PackedFloat32Array()
var _hmax := 0.0
var _gm := 0                         ## baked points between the grid's border and the field's
# ground layer control maps and the per-hex overlay texture
var _ctrl_rect := Vector4()
var _ctrl_b_img: Image
var _ctrl_a_tex: ImageTexture
var _ctrl_b_tex: ImageTexture
var _ctrl_c_img: Image
var _ctrl_c_tex: ImageTexture
var _height_tex: ImageTexture
var _height_rect := Vector4()
var _roads: Array = []                ## [Vector2 a, Vector2 b, width at a, width at b]: the cart tracks
var _grass: Array = []               ## [MultiMeshInstance3D, patch size] that follow the camera
var _ground_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _baked_mat: ShaderMaterial        ## the painted ground (ground.gdshader) once _paint_ground has finished
var _baked_rect := Rect2()
signal painted                        ## the ground has been painted, or never will be
var is_painted := false
var _cell_img: Image
var _cell_tex: ImageTexture
var _info_tex: ImageTexture
var _marks_dirty := false

static func ter_color(t: String) -> Color:
	return Color.hex((int(DB.ter(t).col) << 8) | 0xff)

static func fac_color(fac: String) -> Color:
	return Color.hex((int(DB.fac(fac).col) << 8) | 0xff)

## `pace`, when it is given, is waited on between the big steps so the screen can keep drawing
func build(m: HexMap, time_of_day := "dawn", weather := "clear", pace := Callable()) -> void:
	map = m
	tod = time_of_day
	wx = weather
	noise.seed = 7
	noise.frequency = 0.08
	warp.seed = 21
	warp.frequency = 0.075
	warp.fractal_octaves = 2
	ridge.seed = 33
	ridge.frequency = 0.16
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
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
	if vale: vale.shape(self)
	else: _massif(); _summits()
	footprints = Structures.footprints(self)
	_level_zones()
	for step: Callable in [_bake_heights, _bake_ground, _build_cell_textures, _build_terrain, _build_water, EnvProps.build.bind(self), _upload_ground,
			func() -> void: built = Structures.build(self), _start_sight, _build_light]:
		step.call()
		if pace.is_valid(): await pace.call()
	marks = Node3D.new()
	marks.name = "Marks"
	add_child(marks)
	_paint_ground()

## fires burn on the walls and in the camps from dusk on, and in the storm's gloom
func lit() -> bool:
	return tod == "dusk" or tod == "night" or wx == "storm"

func _cell_h(c: Cell) -> float:
	var h := float(DB.ter(c.t).h)
	# mountains: these are the shoulders; each peak and the ridges between rise from here (_mount_at)
	if c.t == "mount": h = 4.6
	return h

## where mountains and hills crowd together the whole country rises into a massif, so a mountain range
## reads as one high mass above the plain (Eryx, the hills behind the beach), not a row of separate humps
var _lift: PackedFloat32Array = []

func _massif() -> void:
	_lift.resize(map.cells.size())
	for c in map.cells:
		_lift[c.i] = 0.0
		if c.water(): continue
		var sw := 0.0
		var sh := 0.0
		for o in map.cells:
			var d := HexMap.dist(c, o)
			if d > 3: continue
			var k: float = [1.0, 0.8, 0.5, 0.25][d]
			sw += k
			if o.t == "mount": sh += k
			elif o.t == "hill": sh += k * 0.4
			elif o.water(): sh -= k * 0.5
		var dens := sh / maxf(sw, 1e-3)
		_lift[c.i] = 9.0 * smoothstep(0.18, 0.7, dens)
	for c in map.cells:
		heights[c.i] += _lift[c.i]

## settlements among the mountains sit on a levelled shelf high on the slope, the way Eryx stands on
## its summit, and each mountain hex gets its own crest height
func _summits() -> void:
	var settled := ["town", "temple", "fort", "camp", "ruin"]
	var raised := {}
	for c in map.cells:
		if not (c.t in settled or Structures.big_of(c) != ""): continue
		var k := 0.0
		for n in map.neighbors(c):
			if n.t == "mount": k += 1.0
			elif n.t == "hill": k += 0.5
		if k >= 2.0: raised[c.i] = true
	# the rest of the same town climbs with it
	for it in 2:
		for c in map.cells:
			if raised.has(c.i) or not (c.t in settled): continue
			for n in map.neighbors(c):
				if raised.has(n.i):
					var k := 0
					for o in map.neighbors(c):
						if o.t == "mount" or o.t == "hill": k += 1
					if k >= 1: raised[c.i] = true
					break
	# the shelf sits high among its mountains: most of the way up their shoulders
	for i in raised:
		var c: Cell = map.cells[i]
		var sum := 0.0
		var n := 0
		for o in map.cells:
			if o.t == "mount" and HexMap.dist(c, o) <= 2:
				sum += heights[o.i] + 4.0
				n += 1
		var shelf := 0.8 * sum / n if n > 0 else 0.0
		heights[i] = maxf(heights[i], maxf(_lift[i] + 3.4, shelf))
	# and the ground below the shelf ramps down to the plain instead of breaking off in a cliff
	for c in map.cells:
		if raised.has(c.i) or c.water() or c.t in ["mount", "wall", "gate"]: continue
		for i in raised:
			var d := HexMap.dist(c, map.cells[i])
			if d <= 2: heights[c.i] = maxf(heights[c.i], heights[i] - 3.2 * d)
	_peak.resize(map.cells.size())
	for c in map.cells:
		if c.t != "mount": _peak[c.i] = 0.0; continue
		var r := RandomNumberGenerator.new()
		r.seed = c.i * 92821 + 5
		var nm := 0
		for n in map.neighbors(c):
			if n.t == "mount": nm += 1
		var edge := 1.5 if (c.row == 0 or c.col == 0 or c.col == map.cols - 1) else 0.0
		_peak[c.i] = 2.8 + r.randf() * 4.6 + nm * 0.45 + edge

## the ground under every settlement is levelled to its hex, and under a landmark to a terrace
func _level_zones() -> void:
	_zones.clear()
	for c in map.cells:
		if c.t in ["town", "temple", "fort", "camp", "ruin"] and Structures.big_of(c) == "":
			_zones.append([_ctr[c.i], Vector2(1.9, 1.9), 0.0, heights[c.i], 1.7, true])
	for lm in footprints:
		var c: Cell = lm.cell
		_zones.append([lm.c, lm.half, lm.yaw, heights[c.i], 3.5, false])

## how much a zone holds the ground at a point (0 to 1)
func _zone_k(z: Array, x: float, zz: float) -> float:
	var d := Vector2(x, zz) - (z[0] as Vector2)
	var half: Vector2 = z[1]
	var fade: float = z[4]
	if d.length() > half.length() + fade: return 0.0
	var out := 0.0
	if z[5]:
		out = maxf(0.0, d.length() - half.x)
	else:
		var l := d.rotated(z[2])
		out = Vector2(maxf(absf(l.x) - half.x, 0.0), maxf(absf(l.y) - half.y, 0.0)).length()
	return 1.0 - smoothstep(0.0, fade, out)

## mountain crests: a cone over each mountain hex and a ridge along each pair of neighbouring mountain
## hexes, dipping to a saddle between them, broken up with ridged noise into crags
func _mount_at(x: float, z: float) -> float:
	var c := cell_near(x, z)
	var p := Vector2(x, z)
	var best := 0.0
	for i in _nb[c.i]:
		if _peak[i] <= 0.0: continue
		var pa := _ctr[i]
		best = maxf(best, _peak[i] * _prof(p.distance_to(pa)))
		for j in _nb[i]:
			if j <= i or _peak[j] <= 0.0: continue
			var pb := _ctr[j]
			var ab := pb - pa
			var t := clampf((p - pa).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var h := lerpf(_peak[i], _peak[j], t) * (1.0 - 0.3 * sin(PI * t))
			best = maxf(best, h * _prof(p.distance_to(pa + ab * t)))
	if best <= 0.0: return 0.0
	var rn := ridge.get_noise_2d(x, z)
	return best * (0.8 + 0.32 * rn) + maxf(rn, 0.0) * minf(best, 2.0) * 0.4

func _prof(d: float) -> float:
	var k := maxf(0.0, 1.0 - d / 4.6)
	return pow(k, 1.35)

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
	if vale: return vale.rough(c)
	match c.t:
		"hill": return 0.5
		"mount": return 0.55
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
	_gm = int(ceil(2.0 / HSTEP))
	for j in _gnz:
		for i in _gnx:
			var x := clampf(_gx0 + i * HSTEP, min_x + 0.01, max_x - 0.01)
			var z := clampf(_gz0 + j * HSTEP, min_z + 0.01, max_z - 0.01)
			var wx_ := x + warp.get_noise_2d(x, z) * 2.1
			var wz_ := z + warp.get_noise_2d(z + 91.0, x) * 2.1
			var v := _blend_at(wx_, wz_)
			var h := v.x + _mount_at(wx_, wz_)
			var rough := v.y
			for zn in _zones:
				var k := _zone_k(zn, x, z)
				if k > 0.0:
					h = lerpf(h, zn[3], k)
					rough = lerpf(rough, 0.03, k)
			var k := j * _gnx + i
			_gh[k] = h; _gr[k] = rough; _gw[k] = v.z
			_hmax = maxf(_hmax, h + rough)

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
	var e := _edge_at(x, z, cx, cz, out_d)
	h = e.x + noise.get_noise_2d(x, z) * _grid(_gr, cx, cz)
	var land := maxf(1.6 + (noise.get_noise_2d(x * 0.35, z * 0.35) + 0.3) * 4.5, 1.1) + out_d * 0.05
	# hills gather beyond the field and stand up into mountains on the horizon
	if out_d > 24.0:
		var hn := 0.5 + 0.5 * noise.get_noise_2d(x * 0.11 + 40.0, z * 0.11)
		var rn2 := 0.5 + 0.5 * ridge.get_noise_2d(x * 0.07, z * 0.07 + 70.0)
		land += smoothstep(24.0, 130.0, out_d) * hn * hn * 34.0
		land += smoothstep(130.0, 420.0, out_d) * (rn2 * 0.7 + hn * 0.5) * 78.0
	# high ground at the edge of the field carries on past it and falls away slowly, so a mountain range
	# doesn't stop dead at the map's edge
	if h > 4.0:
		var rn := ridge.get_noise_2d(x * 0.6, z * 0.6)
		land = maxf(land, h * (1.0 + 0.25 * rn) - out_d * 0.25)
	var sea := -4.0 - out_d * 0.02
	var wet := smoothstep(0.3, 0.7, e.y)
	h = lerpf(h, lerpf(land, sea, wet), k)
	# landmarks that reach past the edge of the field keep their terrace
	for zn in _zones:
		if zn[5]: continue
		var kz := _zone_k(zn, x, z)
		if kz > 0.0: h = lerpf(h, zn[3], kz)
	return h

## the height and wetness the edge of the field lends a point beyond it. Straight outward the last row of
## hexes would be drawn out into square-cut ribs and ruler-straight coasts, so the place read wanders to
## either side and spreads with distance
func _edge_at(x: float, z: float, cx: float, cz: float, out_d: float) -> Vector2:
	var reach := minf(out_d, 60.0)
	var side := noise.get_noise_2d(x * 0.45 + 300.0, z * 0.45) * minf(out_d, 26.0) * 0.8 + noise.get_noise_2d(x * 0.12, z * 0.12 + 300.0) * reach * 1.5
	var spread := minf(out_d * 0.32, 11.0)
	# along the edge: z beyond the sides, x beyond the top and bottom, a little of both past a corner
	var tx := absf(z - cz) / maxf(out_d, 0.001)
	var tz := absf(x - cx) / maxf(out_d, 0.001)
	if out_d < 3.0:
		var px := clampf(cx + side * tx, min_x + 0.1, max_x - 0.1)
		var pz := clampf(cz + side * tz, min_z + 0.1, max_z - 0.1)
		return Vector2(_grid(_gh, px, pz), _grid(_gw, px, pz))
	# further out the reads are blurred together, so the nearest baked point will do
	var sh := 0.0
	var sw := 0.0
	for i in 3:
		var s := side + (i - 1) * spread * 1.4
		var gx := clampi(int((cx + s * tx - _gx0) / HSTEP + 0.5), _gm, _gnx - 1 - _gm)
		var gz := clampi(int((cz + s * tz - _gz0) / HSTEP + 0.5), _gm, _gnz - 1 - _gm)
		var g := gz * _gnx + gx
		var w := 0.44 if i == 1 else 0.28
		sh += _gh[g] * w
		sw += _gw[g] * w
	return Vector2(sh, sw)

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

## weights per terrain: sand, dry grass, pasture, beaten earth | rock, farm | stony scrub, litter | grass cover
const LAYER_W := {
	"plain": [0.0, 0.66, 0.26, 0.02, 0.0, 0.0, 0.1, 0.0, 0.8],
	"meadow": [0.0, 0.18, 0.85, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
	"farm": [0.0, 0.8, 0.1, 0.05, 0.0, 1.0, 0.0, 0.0, 0.5],
	"forest": [0.0, 0.1, 0.42, 0.02, 0.0, 0.0, 0.12, 0.42, 0.75],
	"hill": [0.0, 0.42, 0.14, 0.02, 0.05, 0.0, 0.62, 0.0, 0.75],
	"mount": [0.0, 0.06, 0.05, 0.04, 0.62, 0.0, 0.5, 0.0, 0.25],
	"sand": [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.06],
	"sea": [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"river": [0.5, 0.0, 0.3, 0.3, 0.0, 0.0, 0.0, 0.0, 0.5],
	"ford": [0.5, 0.0, 0.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.2],
	"road": [0.0, 0.62, 0.3, 0.06, 0.0, 0.0, 0.08, 0.0, 0.75],
	"camp": [0.0, 0.4, 0.05, 0.6, 0.0, 0.0, 0.0, 0.0, 0.25],
	"fort": [0.0, 0.3, 0.0, 0.7, 0.05, 0.0, 0.1, 0.0, 0.2],
	"marsh": [0.0, 0.0, 0.85, 0.2, 0.0, 0.0, 0.0, 0.0, 1.0],
	"town": [0.0, 0.15, 0.05, 0.85, 0.0, 0.0, 0.0, 0.0, 0.1],
	"temple": [0.0, 0.3, 0.1, 0.6, 0.05, 0.0, 0.1, 0.0, 0.25],
	"ruin": [0.0, 0.45, 0.15, 0.25, 0.1, 0.0, 0.3, 0.0, 0.7],
	"wall": [0.0, 0.25, 0.05, 0.65, 0.05, 0.0, 0.1, 0.0, 0.2],
	"gate": [0.0, 0.15, 0.0, 0.9, 0.0, 0.0, 0.0, 0.0, 0.05],
}
const N_W := 9

func _layer_w(t: String) -> Array:
	return LAYER_W.get(t, LAYER_W.plain)

## bakes the maps land.gdshaderinc reads, over the field and a margin: what the ground is made of, how
## thick the grass stands, how far the nearest road runs, and the depth of the sea floor
func _bake_ground() -> void:
	var x0 := min_x - CTRL_M; var z0 := min_z - CTRL_M
	var nx := int(ceil((max_x - min_x + 2.0 * CTRL_M))) + 1
	var nz := int(ceil((max_z - min_z + 2.0 * CTRL_M))) + 1
	_ctrl_rect = Vector4(x0, z0, 1.0 / nx, 1.0 / nz)
	var da := PackedByteArray(); da.resize(nx * nz * 4)
	var db := PackedByteArray(); db.resize(nx * nz * 4)
	var dc := PackedByteArray(); dc.resize(nx * nz * 4)
	var hs := PackedFloat32Array(); hs.resize(nx * nz)
	_roads = vale.tracks(self) if vale else _road_segments()
	var rd := _road_field(x0, z0, nx, nz)
	var lws: Array = []
	for c in map.cells: lws.append(PackedFloat32Array(vale.soil(c) if vale else _layer_w(c.t)))
	var R := HexMap.HR * 1.75
	var w := PackedFloat32Array(); w.resize(N_W)
	for j in nz:
		for i in nx:
			# texel centres, so the shader's bilinear reads line up
			var x := x0 + i + 0.5
			var z := z0 + j + 0.5
			var k_ := j * nx + i
			var h := height_at(x, z)
			hs[k_] = h
			var cx := clampf(x, min_x, max_x)
			var cz := clampf(z, min_z, max_z)
			w.fill(0.0)
			cx += warp.get_noise_2d(cx * 1.7, cz * 1.7) * 2.2
			cz += warp.get_noise_2d(cz * 1.7 + 50.0, cx * 1.7) * 2.2
			var c := cell_near(cx, cz)
			var sw := 0.0
			for ni in _nb[c.i]:
				var p := _ctr[ni]
				var k := maxf(0.0, 1.0 - sqrt((cx - p.x) * (cx - p.x) + (cz - p.y) * (cz - p.y)) / R)
				k *= k
				if ni == c.i: k = maxf(k, 0.01)
				if k <= 0.0: continue
				var lw: PackedFloat32Array = lws[ni]
				for li in N_W: w[li] += lw[li] * k
				sw += k
			if sw > 0.0:
				for li in N_W: w[li] /= sw
			# outside the field the shader makes the country up; lead into it over the margin
			var out_d := Vector2(x - clampf(x, min_x, max_x), z - clampf(z, min_z, max_z)).length()
			if out_d > 0.0:
				var k := smoothstep(0.0, 14.0, out_d)
				var g := smoothstep(-0.1, 0.25, noise.get_noise_2d(x * 0.5, z * 0.5))
				var hi := smoothstep(5.0, 13.0, h)
				var land := [0.0, 0.75 - g * 0.55, 0.15 + g * 0.7, 0.03, hi * 0.35, 0.0, 0.1 + hi * 0.8, 0.0, 0.8]
				for li in N_W: w[li] = lerpf(w[li], maxf(land[li], 0.0), k)
			# the shore and the sea floor are sand whatever the field says
			var shore := 1.0 - smoothstep(WATER_Y + 0.15, WATER_Y + 0.9, h)
			if shore > 0.0:
				for li in N_W: w[li] *= 1.0 - shore
				w[0] += shore
			var o := k_ * 4
			da[o] = int(clampf(w[0], 0.0, 1.0) * 255.0)
			da[o + 1] = int(clampf(w[1], 0.0, 1.0) * 255.0)
			da[o + 2] = int(clampf(w[2], 0.0, 1.0) * 255.0)
			da[o + 3] = int(clampf(w[3], 0.0, 1.0) * 255.0)
			db[o] = int(clampf(w[4], 0.0, 1.0) * 255.0)
			db[o + 1] = int(clampf(w[5], 0.0, 1.0) * 255.0)
			# square-root depth: fine steps in the first few hands of water, where the foam line lives
			db[o + 2] = int(sqrt(clampf((WATER_Y - h) / MAX_DEPTH, 0.0, 1.0)) * 255.0 + 0.5)
			db[o + 3] = int(clampf(rd[k_] / 4.0, 0.0, 1.0) * 255.0)
			dc[o] = int(clampf(w[6], 0.0, 1.0) * 255.0)
			dc[o + 1] = int(clampf(w[7], 0.0, 1.0) * 255.0)
			dc[o + 2] = int(clampf(w[8], 0.0, 1.0) * 255.0)
			dc[o + 3] = 0
	_ctrl_a_tex = ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, da))
	_ctrl_b_img = Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, db)
	_ctrl_b_tex = ImageTexture.create_from_image(_ctrl_b_img)
	_ctrl_c_img = Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, dc)
	# the grass stands on this copy of the heights (half floats, which every renderer can filter)
	var hi := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, hs.to_byte_array())
	hi.convert(Image.FORMAT_RH)
	_height_tex = ImageTexture.create_from_image(hi)
	_height_rect = _ctrl_rect
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = preload("res://view/terrain.gdshader")
	_ground_mat.set_shader_parameter("ground_albedo", load("res://assets/env/ground/ground_albedo.webp"))
	_ground_mat.set_shader_parameter("ground_normal", load("res://assets/env/ground/ground_normal.webp"))
	_ground_mat.set_shader_parameter("water_y", WATER_Y)
	_ground_mat.set_shader_parameter("near_far", 0.0 if quality == 0 else 1.0)

## darken the ground under something that stands on it, and let leaves lie there (before _upload_ground)
func shade_ground(x: float, z: float, r: float, k: float) -> void:
	var w := _ctrl_c_img.get_width(); var h := _ctrl_c_img.get_height()
	var fx := x - _ctrl_rect.x; var fz := z - _ctrl_rect.y
	for j in range(maxi(0, int(fz - r)), mini(h - 1, int(fz + r)) + 1):
		for i in range(maxi(0, int(fx - r)), mini(w - 1, int(fx + r)) + 1):
			var d := Vector2(i + 0.5 - fx, j + 0.5 - fz).length() / r
			if d >= 1.0: continue
			var c := _ctrl_c_img.get_pixel(i, j)
			c.a = minf(1.0, c.a + k * (1.0 - d * d))
			_ctrl_c_img.set_pixel(i, j, c)

func _upload_ground() -> void:
	_ctrl_c_tex = ImageTexture.create_from_image(_ctrl_c_img)
	land_uniforms(_ground_mat)
	for g in _grass: land_uniforms(g[0].material_override)

## what every shader that includes land.gdshaderinc needs to know
func land_uniforms(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("ctrl_a", _ctrl_a_tex)
	mat.set_shader_parameter("ctrl_b", _ctrl_b_tex)
	mat.set_shader_parameter("ctrl_c", _ctrl_c_tex)
	mat.set_shader_parameter("ctrl_rect", _ctrl_rect)
	mat.set_shader_parameter("field_rect", Vector4(min_x, min_z, max_x, max_z))
	mat.set_shader_parameter("macro_noise", load("res://assets/env/ground/macro_noise.png"))
	mat.set_shader_parameter("height_map", _height_tex)
	mat.set_shader_parameter("height_rect", _height_rect)

## the cart tracks. Road hexes on the maps lie in broken stretches: each stretch is joined to the next one
## near it, led on to a gate, a town or the edge of the field if one is close, and otherwise peters out.
## Corners are rounded and the line wanders a little, so a track never follows the hexes.
func _road_segments() -> Array:
	var road: Array[Cell] = []
	for c in map.cells:
		if c.t == "road" or c.t == "gate": road.append(c)
	if road.is_empty(): return []
	var links := {}    # "i:j" -> true
	var deg := {}
	var link := func(a: int, b: int) -> void:
		var key := Vector2i(mini(a, b), maxi(a, b))
		if a == b or links.has(key): return
		links[key] = true
		deg[a] = int(deg.get(a, 0)) + 1; deg[b] = int(deg.get(b, 0)) + 1
	var group := {}
	for c in road: group[c.i] = c.i
	var find := func(i: int) -> int:
		while group[i] != i: i = group[i]
		return i
	for c in road:
		for n in map.neighbors(c):
			if not group.has(n.i) or n.i < c.i: continue
			# a clump of road hexes is one track, not a net: skip a link that only closes a loop
			var ga: int = find.call(c.i); var gb: int = find.call(n.i)
			if ga == gb: continue
			group[ga] = gb
			link.call(c.i, n.i)
	# bridge the gaps between stretches, nearest first
	for reach in [2, 3, 4, 5]:
		for a in road:
			for b in road:
				if b.i <= a.i or HexMap.dist(a, b) != reach: continue
				var ga: int = find.call(a.i); var gb: int = find.call(b.i)
				if ga == gb or not _open_way(a, b): continue
				group[ga] = gb
				link.call(a.i, b.i)
	var out: Array = []
	var fades: Array = []
	for c in road:
		if int(deg.get(c.i, 0)) > 1 or c.t == "gate": continue
		var best: Cell = null
		for o in map.cells:
			if not (o.t in ["gate", "town", "fort", "camp", "temple"]) or HexMap.dist(c, o) > 4: continue
			if (best == null or HexMap.dist(c, o) < HexMap.dist(c, best)) and _open_way(c, o): best = o
		if best: link.call(c.i, best.i); continue
		# off the field, or away into the grass, straight on from where it was going
		var from := _ctr[c.i]
		var dir := Vector2.ZERO
		for key: Vector2i in links:
			if key.x == c.i or key.y == c.i: dir = (from - _ctr[key.y if key.x == c.i else key.x]).normalized()
		if dir == Vector2.ZERO: dir = Vector2.RIGHT.rotated(c.i * 1.7)
		var edge := minf(minf(from.x - min_x, max_x - from.x), minf(from.y - min_z, max_z - from.y))
		fades.append([from, dir, 40.0 if edge < 9.0 else 8.0, c.i])
	var curve := func(a: Vector2, m: Vector2, b: Vector2, w0: float, w1: float) -> void:
		var prev := a
		for s in range(1, 7):
			var t := s / 6.0
			var q := a.lerp(m, t).lerp(m.lerp(b, t), t)
			q += Vector2(warp.get_noise_2d(q.x * 1.3, q.y * 1.3), warp.get_noise_2d(q.y * 1.3 + 40.0, q.x * 1.3)) * 1.1 * sin(PI * t)
			out.append([prev, q, lerpf(w0, w1, (s - 1) / 6.0), lerpf(w0, w1, t)])
			prev = q
	# round each corner: run from the middle of one leg to the middle of the next through the hex between
	var legs := {}
	for key: Vector2i in links:
		var mid := (_ctr[key.x] + _ctr[key.y]) * 0.5
		for e in [key.x, key.y]:
			if not legs.has(e): legs[e] = []
			legs[e].append(mid)
	for f in fades:
		if not legs.has(f[3]): legs[f[3]] = []
		legs[f[3]].append((f[0] as Vector2) + (f[1] as Vector2) * 1.5)
		var a: Vector2 = f[0] + f[1] * 1.5
		var b: Vector2 = f[0] + f[1] * f[2]
		curve.call(a, (a + b) * 0.5 + (f[1] as Vector2).orthogonal() * f[2] * 0.12, b, 1.0, 1.0 if f[2] > 20.0 else 0.0)
	for e in legs:
		var ms: Array = legs[e]
		var c: Vector2 = _ctr[e]
		if ms.size() == 1: curve.call(ms[0], (ms[0] + c) * 0.5, c, 1.0, 0.8)
		for i in range(1, ms.size()): curve.call(ms[0] if i == 1 else c, c, ms[i], 1.0, 1.0)
	return out

## true if a straight line between two hexes crosses no water, crag, wood or wall
func _open_way(a: Cell, b: Cell) -> bool:
	var n := HexMap.dist(a, b) * 2
	for s in range(1, n):
		var p := _ctr[a.i].lerp(_ctr[b.i], float(s) / n)
		var c := cell_near(p.x, p.y)
		if c != a and c != b and c.t in ["sea", "river", "mount", "wall", "forest", "marsh"]: return false
	return true

## metres to the nearest track for every texel of the control maps (a narrowing track reads as further off)
func _road_field(x0: float, z0: float, nx: int, nz: int) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(nx * nz); out.fill(9.0)
	for s in _roads:
		var a: Vector2 = s[0]; var b: Vector2 = s[1]
		var ab := b - a
		var l2 := maxf(ab.length_squared(), 1e-6)
		for j in range(maxi(0, int(minf(a.y, b.y) - z0 - 5.0)), mini(nz - 1, int(maxf(a.y, b.y) - z0 + 5.0)) + 1):
			for i in range(maxi(0, int(minf(a.x, b.x) - x0 - 5.0)), mini(nx - 1, int(maxf(a.x, b.x) - x0 + 5.0)) + 1):
				var p := Vector2(x0 + i + 0.5, z0 + j + 0.5)
				var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				var d := p.distance_to(a + ab * t) + (1.0 - lerpf(s[2], s[3], t)) * 1.3
				var k := j * nx + i
				if d < out[k]: out[k] = d
	return out

## metres from a point to the nearest track
func road_dist(x: float, z: float) -> float:
	var best := 99.0
	for s in _roads: best = minf(best, _seg_dist(Vector2(x, z), s[0], s[1]))
	return best

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## one texel per hex: the overlay colour (cell_tex) and whether the hex shows the grid (cell_info)
func _build_cell_textures() -> void:
	_cell_img = Image.create_empty(map.cols, map.rows, false, Image.FORMAT_RGBA8)
	_cell_tex = ImageTexture.create_from_image(_cell_img)
	var info := Image.create_empty(map.cols, map.rows, false, Image.FORMAT_RGBA8)
	for c in map.cells:
		var g := 0.0 if c.t == "sea" or c.t == "mount" else 1.0
		info.set_pixel(c.col, c.row, Color(g, clampf(stand_h(c) / 40.0, 0.0, 1.0), 0, 1))
	_info_tex = ImageTexture.create_from_image(info)
	for mat in [_ground_mat]:
		_apply_hex_uniforms(mat)
	# trees are drawn small on a hex with an order on it
	EnvProps.orders = [_cell_tex, Vector2(map.cols, map.rows)]
	for m: ShaderMaterial in EnvProps.leafy: EnvProps.heed_orders(m)

func _apply_hex_uniforms(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("cell_tex", _cell_tex)
	mat.set_shader_parameter("cell_info", _info_tex)
	mat.set_shader_parameter("map_size", Vector2(map.cols, map.rows))
	mat.set_shader_parameter("hex_r", HexMap.HR)
	mat.set_shader_parameter("lie_flat", 1.0 if war else 0.0)

# ------------------------------------------------------------------ terrain mesh

func _build_terrain() -> void:
	var xs := _axis(min_x, max_x, STEP)
	var zs := _axis(min_z, max_z, STEP)
	terrain = _grid_mesh(xs, zs, true)
	terrain.material_override = _ground_mat
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.name = "Terrain"
	add_child(terrain)
	_axes = [xs, zs]
	# a coarser copy of the land casts the hills' shadows, at a fraction of the cost
	var shadow := _grid_mesh(_axis(min_x, max_x, STEP * 2.5), _axis(min_z, max_z, STEP * 2.5), false)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# sunk a little so it shades the hills behind it but never the ground it stands in for
	shadow.position.y = -0.45
	shadow.name = "TerrainShadow"
	add_child(shadow)

var _axes: Array = []
const BAKE_M := 10.0          ## how far past the field the painted ground reaches
const BAKE_PX := 34.0         ## texels to a metre, at most
const BAKE_AREA := 7.5e6      ## texels in all, at most

static func _compiling() -> bool:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) > 0

## Lays the ground's seven photographed layers together once, seen from straight above, and keeps the picture.
## From then on the ground inside the field costs two texture reads a pixel (ground.gdshader). High on the
## full renderer keeps working it out afresh, since a card that can run it has the time.
func _paint_ground() -> void:
	if DisplayServer.get_name() == "headless" or quality >= 2:
		is_painted = true
		painted.emit()
		return
	var r := Rect2(min_x - BAKE_M, min_z - BAKE_M, max_x - min_x + BAKE_M * 2.0, max_z - min_z + BAKE_M * 2.0)
	# to the lines of the mesh, so the painted piece and the rest meet exactly
	r = r.intersection(Rect2(_axes[0][0], _axes[1][0], 1e5, 1e5))
	var k := minf(minf(BAKE_PX, 4096.0 / maxf(r.size.x, r.size.y)), sqrt(BAKE_AREA / r.get_area()))
	if quality == 0: k *= 0.7
	var sz := Vector2i(int(r.size.x * k) & ~3, int(r.size.y * k) & ~3)
	# the page's own engine (engine/web) copies the picture on the card; any other has to fetch it back and hand it over
	# again, and the game stands still while it does
	var on_card := OS.has_feature("spearwon_engine")
	var ims: Array[ImageTexture] = []
	for part in 2:
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.size = sz
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.transparent_bg = on_card        # eight bits a colour, as the copy is: a browser won't copy between unlike pictures
		vp.positional_shadow_atlas_size = 0
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var mi := MeshInstance3D.new()
		mi.mesh = terrain.mesh
		var m := ShaderMaterial.new()
		m.shader = preload("res://view/terrain_bake.gdshader")
		for p: Dictionary in _ground_mat.shader.get_shader_uniform_list():
			m.set_shader_parameter(p.name, _ground_mat.get_shader_parameter(p.name))
		m.set_shader_parameter("bake_part", part)
		mi.material_override = m
		vp.add_child(mi)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = r.size.y
		cam.near = 1.0
		cam.far = 400.0
		cam.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(r.get_center().x, 200.0, r.get_center().y))
		vp.add_child(cam)
		add_child(vp)
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if on_card and _compiling():
			# the painter's own shader was among those still to come, and the picture is blank: paint it again when it's in
			for i in 1800:
				if not is_inside_tree() or not _compiling(): break
				await RenderingServer.frame_post_draw
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			for i in 2: if is_inside_tree(): await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
		if on_card:
			var copy := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8))
			RenderingServer.texture_set_path(copy.get_rid(), "@paint_of:%d" % RenderingServer.viewport_get_texture(vp.get_viewport_rid()).get_id())
			vp.queue_free()
			ims.append(copy)
			continue
		var im := vp.get_texture().get_image()
		vp.queue_free()
		if im == null or im.is_empty():
			is_painted = true
			painted.emit()
			return
		im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps()
		ims.append(ImageTexture.create_from_image(im))
	_baked_rect = r
	_baked_mat = ShaderMaterial.new()
	_baked_mat.shader = preload("res://view/ground.gdshader")
	_baked_mat.set_shader_parameter("baked_col", ims[0])
	_baked_mat.set_shader_parameter("baked_nrm", ims[1])
	_baked_mat.set_shader_parameter("baked_rect", Vector4(r.position.x, r.position.y, 1.0 / r.size.x, 1.0 / r.size.y))
	for p in ["ground_albedo", "ground_normal", "water_y", "wet_all", "fire_col", "mark_gain", "field_rect"]:
		_baked_mat.set_shader_parameter(p, _ground_mat.get_shader_parameter(p))
	_apply_hex_uniforms(_baked_mat)
	_paint_fires()
	# the country beyond the field keeps the old way: little of it is ever on the screen
	var whole := terrain.mesh as ArrayMesh
	var arr := whole.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var on := PackedByteArray(); on.resize(vs.size())
	var rr := r.grow(0.01)
	for i in vs.size(): on[i] = 1 if rr.has_point(Vector2(vs[i].x, vs[i].z)) else 0
	var parts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	for t in range(0, ix.size(), 3):
		var inn := on[ix[t]] + on[ix[t + 1]] + on[ix[t + 2]] == 3
		var q := parts[1] if inn else parts[0]
		q.append(ix[t]); q.append(ix[t + 1]); q.append(ix[t + 2])
		parts[1 if inn else 0] = q
	for n in 2:
		if parts[n].is_empty(): continue
		arr[Mesh.ARRAY_INDEX] = parts[n]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi: MeshInstance3D = terrain
		if n == 1:
			mi = MeshInstance3D.new()
			mi.name = "Ground"
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = _baked_mat
		mi.mesh = am
		if n == 1: add_child(mi)
	is_painted = true
	painted.emit()

## how much firelight falls on each metre of the painted ground
func _paint_fires() -> void:
	if _baked_mat == null: return
	var w := maxi(1, int(_baked_rect.size.x)); var h := maxi(1, int(_baked_rect.size.y))
	var f := PackedFloat32Array(); f.resize(w * h)
	var n := int(_ground_mat.get_shader_parameter("n_fires")) if _ground_mat.get_shader_parameter("n_fires") != null else 0
	var pts: Variant = _ground_mat.get_shader_parameter("fire_pos")
	for k in n:
		var p: Vector4 = pts[k]
		var lx := p.x - _baked_rect.position.x; var lz := p.z - _baked_rect.position.y
		for j in range(maxi(0, int(lz - p.w)), mini(h - 1, int(lz + p.w)) + 1):
			for i in range(maxi(0, int(lx - p.w)), mini(w - 1, int(lx + p.w)) + 1):
				var g := Vector3(_baked_rect.position.x + i + 0.5, 0, _baked_rect.position.y + j + 0.5)
				g.y = height_at(g.x, g.z)
				var d := g.distance_to(Vector3(p.x, p.y, p.z))
				var a := 1.0 - smoothstep(0.0, p.w, d)
				f[j * w + i] += a * a
	var by := PackedByteArray(); by.resize(w * h)
	for i in f.size(): by[i] = int(clampf(f[i] * 0.5, 0.0, 1.0) * 255.0)
	_baked_mat.set_shader_parameter("fire_map", ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_L8, by)))

## Far out the land is drawn in steps of tens of metres. An island that only a handful of those steps land on came out
## as a loose slab with ruler-straight sides standing on the sea, so there the sea has it
const ISLE := 16                ## corners an island far off needs, to have a shape
const ISLE_FAR := 40.0          ## and how far from the field that begins
func _drown(verts: PackedVector3Array, nx: int, nz: int) -> void:
	var near := Rect2(min_x, min_z, max_x - min_x, max_z - min_z).grow(ISLE_FAR)
	var seen := PackedByteArray(); seen.resize(verts.size())
	for start in verts.size():
		if seen[start] or verts[start].y < WATER_Y: continue
		var isle := PackedInt32Array([start])
		seen[start] = 1
		var far := true
		var at := 0
		while at < isle.size():
			var k := isle[at]
			at += 1
			if near.has_point(Vector2(verts[k].x, verts[k].z)): far = false
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					var i: int = k % nx + di
					var j: int = k / nx + dj
					if i < 0 or j < 0 or i >= nx or j >= nz: continue
					var n := j * nx + i
					if seen[n] or verts[n].y < WATER_Y: continue
					seen[n] = 1
					isle.append(n)
		if not far or isle.size() >= ISLE: continue
		for k in isle: verts[k].y = DEEP - 1.0

func _grid_mesh(xs: PackedFloat32Array, zs: PackedFloat32Array, normals: bool) -> MeshInstance3D:
	var nx := xs.size()
	var nz := zs.size()
	var verts := PackedVector3Array(); verts.resize(nx * nz)
	for j in nz:
		for i in nx:
			verts[j * nx + i] = Vector3(xs[i], height_at(xs[i], zs[j]), zs[j])
	_drown(verts, nx, nz)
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
			# deep water hides its floor (water.gdshader), so there is no floor there to draw
			if verts[a].y < DEEP and verts[a + 1].y < DEEP and verts[a + nx].y < DEEP and verts[a + nx + 1].y < DEEP: continue
			idx[o] = a; idx[o + 1] = a + 1; idx[o + 2] = a + nx
			idx[o + 3] = a + 1; idx[o + 4] = a + nx + 1; idx[o + 5] = a + nx
			o += 6
	idx.resize(maxi(o, 3))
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
	if vale:      # a brook in a meadow, and no surf on it
		for k: Array in [["shallow", Color("#6f8a72")], ["mid", Color("#33564f")], ["deep", Color("#1f3b3a")], ["foam_col", Color("#8a9479")], ["wave_strength", 0.3]]: _water_mat.set_shader_parameter(k[0], k[1])
	_water_mat.set_shader_parameter("ctrl_b", _ctrl_b_tex)
	_water_mat.set_shader_parameter("ctrl_rect", _ctrl_rect)
	_water_mat.set_shader_parameter("max_depth", MAX_DEPTH)
	_water_mat.set_shader_parameter("wave_tex", load("res://assets/env/water/water_normal.png"))
	_water_mat.set_shader_parameter("macro_noise", load("res://assets/env/ground/macro_noise.png"))
	_water_mat.set_shader_parameter("isle", war)
	_apply_hex_uniforms(_water_mat)
	water.material_override = _water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.name = "Sea"
	add_child(water)

# ------------------------------------------------------------------ sky and light

const SKIES := {
	"dawn": "res://assets/env/sky/kloppenheim_06_puresky_2k.hdr",
	"day": "res://assets/env/sky/kloofendal_43d_clear_puresky_2k.hdr",
	"dusk": "res://assets/env/sky/belfast_sunset_puresky_2k.hdr",
	"autumn": "res://assets/env/sky/kloofendal_43d_clear_puresky_2k.hdr",
	"morning": "res://assets/env/sky/kloofendal_43d_clear_puresky_2k.hdr",
	"night": "res://assets/env/sky/kloppenheim_02_puresky_2k.hdr",
	"storm": "res://assets/env/sky/kloppenheim_01_puresky_1k.hdr",
}
## azimuth (degrees, 0 = north, 90 = east) of the sun or moon in each panorama as it comes (all the
## panoramas used have their sun at the same place); checked by eye against the light's shadows
const SKY_SUN_AZ := 216.0

## a direction toward the sun from an azimuth (0 north, 90 east) and an elevation, in degrees
static func sun_dir(az: float, el: float) -> Vector3:
	var a := deg_to_rad(az)
	var e := deg_to_rad(el)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))

func _aim_sun(az: float, el: float) -> void:
	sun.basis = Basis.looking_at(-sun_dir(az, el), Vector3.UP)

## the colour grade: the darkest tones pulled toward `lo`, the lightest toward `hi`, through a gentle curve
func _grade(lo: Color, hi: Color, sat: float, con: float) -> void:
	_grade_lo = lo; _grade_hi = hi; _grade_sat = sat; _grade_con = con

var _grade_lo := Color.BLACK
var _grade_hi := Color.WHITE
var _grade_sat := 1.0
var _grade_con := 1.0

## The light a man's shaded side keeps (soldier.gdshaderinc), as bright on the screen at noon as by the moon
const SHADED := 0.7

## How much of their own colour the soldiers give back at each hour, over what the exposure asks for. At the Halycus the
## sun stands low behind the enemy, so every man on the field shows us his dark side
const MEN_LIT := {"dusk": 4.4, "dawn": 1.8, "autumn": 1.5}

## In War the camera looks north over the whole island for an hour at a time, so the sun is never beyond the land it
## lights: it comes up in the south-east, stands in the south-west at noon and goes down in the west, and never lower than
## lets a mountain show its rock. A third of the shade's light comes up off the pale ground, warm, as it does at noon in the
## story. `morning` is the hour Macedon chooses its beach by. Gives back how brightly the fires burn.
const WAR_LIT := 1.6
func _war_hour(mood: String, e: Environment, pano: PanoramaSkyMaterial) -> float:
	var az := 212.0
	var fires := 0.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.6
	sun.shadow_opacity = 0.9
	match mood:
		"day": e.ambient_light_energy = 0.72
		"morning":
			az = 138.0
			_aim_sun(az, 47.0)
			sun.light_color = Color("#ffedcc")
			sun.light_energy = 2.6
			pano.energy_multiplier = 1.35
			e.ambient_light_color = Color("#d8bd92")
			e.ambient_light_energy = 0.7
			e.tonemap_exposure = 0.56
			e.fog_light_color = Color("#c4d2dc")
			e.fog_density = 0.0009
			e.fog_height_density = 0.0
			_grade(Color("#0d1420"), Color("#fff4e0"), 1.22, 1.06)
		"dusk":
			az = 244.0
			_aim_sun(az, 27.0)
			sun.light_color = Color("#ffa566")
			sun.light_energy = 2.9
			pano.energy_multiplier = 1.0
			e.ambient_light_color = Color("#b88f86")
			e.ambient_light_energy = 1.2
			e.tonemap_exposure = 0.74
			e.fog_light_color = Color("#b08a86")
			e.fog_density = 0.0009
			e.fog_light_energy = 0.9
			e.fog_height_density = 0.0
			_grade(Color("#130d20"), Color("#ffeed8"), 1.08, 1.06)
			fires = 0.7
		"storm":
			az = 244.0 if tod == "dusk" else 200.0
			_aim_sun(az, 34.0)
			sun.light_energy = 2.4 if tod == "dusk" else 1.7
			sun.shadow_opacity = 0.7
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#8a93a6")
			e.ambient_light_energy = 1.15
			e.fog_height_density = 0.0
			e.fog_density = 0.0022
			e.tonemap_exposure = 1.3
			_grade_sat = 0.86
			fires = 0.8
		_:
			az = 116.0
			_aim_sun(az, 29.0)
			sun.light_color = Color("#ffc78e")
			sun.light_energy = 2.8
			e.ambient_light_color = Color("#cfae96")
			e.ambient_light_energy = 0.8
			e.tonemap_exposure = 0.64
	e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - az)
	return fires

func _apply_grade(e: Environment) -> void:
	e.adjustment_saturation = _grade_sat
	e.adjustment_contrast = _grade_con
	# only the hue shifts: each tone keeps its own brightness, and black stays black
	var tone := func(v: float, c: Color, k: float) -> Color:
		var l := maxf(c.get_luminance(), 0.001)
		return Color(v, v, v).lerp(Color(c.r / l * v, c.g / l * v, c.b / l * v), k)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color.BLACK, tone.call(0.11, _grade_lo, 0.3), tone.call(0.345, _grade_lo, 0.1), tone.call(0.71, _grade_hi, 0.6), _grade_hi])
	var t := GradientTexture1D.new()
	t.gradient = g
	e.adjustment_color_correction = t

## The weather turns in the middle of a war: the light goes over to it in a couple of seconds, and the rain or the mist comes
## up with it. Everything that takes time to make was made behind the curtain (warm_weather)
const TURNING := 2.4
func turn_weather(k: String) -> void:
	if wx == k: return
	if env == null: wx = k; return
	var was := _light_now()
	set_mood(tod, k)
	var to := _light_now()
	_turning = [was, to, 0.0]
	_light_as(was, to, 0.0)

var _turning: Array = []
func _light_now() -> Dictionary:
	var e := env.environment
	return {"sun": sun.light_energy, "sun_c": sun.light_color, "dark": sun.shadow_opacity, "sky": (e.sky.sky_material as PanoramaSkyMaterial).energy_multiplier, "amb": e.ambient_light_energy,
		"amb_c": e.ambient_light_color, "exp": e.tonemap_exposure, "fog": e.fog_density, "fog_c": e.fog_light_color, "low": e.fog_height_density, "sat": e.adjustment_saturation}

func _light_as(a: Dictionary, z: Dictionary, k: float) -> void:
	var e := env.environment
	sun.light_energy = lerpf(a.sun, z.sun, k)
	sun.light_color = (a.sun_c as Color).lerp(z.sun_c, k)
	sun.shadow_opacity = lerpf(a.dark, z.dark, k)
	(e.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = lerpf(a.sky, z.sky, k)
	e.ambient_light_energy = lerpf(a.amb, z.amb, k)
	e.ambient_light_color = (a.amb_c as Color).lerp(z.amb_c, k)
	e.tonemap_exposure = lerpf(a.exp, z.exp, k)
	e.fog_density = lerpf(a.fog, z.fog, k)
	e.fog_light_color = (a.fog_c as Color).lerp(z.fog_c, k)
	e.fog_height_density = lerpf(a.low, z.low, k)
	e.adjustment_saturation = lerpf(a.sat, z.sat, k)
	if _rain:
		var m := _rain.material_override as ShaderMaterial
		var c: Color = m.get_meta("tint")
		m.set_shader_parameter("tint", Color(c, c.a * k))

func _turn_light(delta: float) -> void:
	_turning[2] += delta / TURNING
	_light_as(_turning[0], _turning[1], smoothstep(0.0, 1.0, _turning[2]))
	if _turning[2] >= 1.0: _turning = []

## the day goes while the player watches: a low orange sun and a blue shade, out of the same sky
func evening() -> void:
	if env == null or tod in ["dusk", "night"]: return
	var was := _light_now()
	var to := was.duplicate()
	to.merge({"sun": was.sun * 1.05, "sun_c": Color("#ffa566"), "sky": was.sky * 0.85, "exp": was.exp * 1.14, "amb": was.amb * 1.8, "amb_c": Color("#a9a4c8"), "fog_c": Color("#8a7488"), "fog": was.fog * 1.5, "sat": was.sat * 0.8}, true)
	_turning = [was, to, 0.0]
	var tw := create_tween()
	tw.tween_property(sun, "quaternion", Basis.looking_at(-sun_dir(28.0, 15.0), Vector3.UP).get_rotation_quaternion(), TURNING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## War's four weathers share what they can: a sky that is already up stays up, and the mist is laid once
var _skies := {}
var _mist: Node3D
func warm_weather(stage: Node3D) -> void:
	warm_rain(stage)
	for k: String in ["storm", tod]: _sky_of(k)
	if not is_instance_valid(_mist): _build_mist()
	_mist.visible = true       # drawn behind the curtain for as long as the rest of what is warmed there
	stage.tree_exiting.connect(func() -> void: if is_instance_valid(_mist): _mist.visible = wx == "mist")

func _sky_of(mood: String) -> Sky:
	var key: String = SKIES.get(mood, SKIES.dawn)
	if war and _skies.has(key): return _skies[key]
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load(key)
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if quality == 0 else Sky.RADIANCE_SIZE_256
	if war: _skies[key] = sky
	return sky

## War mode changes the weather as it goes; the story chapters set it once
func set_mood(time_of_day: String, weather: String) -> void:
	tod = time_of_day
	wx = weather
	_turning = []
	for n in [env, sun, _fx]:
		if is_instance_valid(n): n.free()
	_rain = null
	_build_light()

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
	var mood := "storm" if wx == "storm" else tod
	var e := Environment.new()
	var sky := _sky_of(mood)
	var pano := sky.sky_material as PanoramaSkyMaterial
	pano.energy_multiplier = 1.0
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.fog_enabled = true
	e.fog_aerial_perspective = 0.35
	e.fog_sky_affect = 0.15
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.ssao_enabled = quality >= 1
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.4
	e.ssao_power = 1.4
	e.ssao_light_affect = 0.15
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if quality < 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 60.0, 260.0)
	# mist with body to it, so low sun and firelight stand in the air as shafts (Steam build, High)
	if quality >= 2 and mood != "day":
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.0035 if mood != "night" else 0.006
		e.volumetric_fog_albedo = Color(0.95, 0.9, 0.86)
		e.volumetric_fog_anisotropy = 0.55
		e.volumetric_fog_length = 130.0
		e.volumetric_fog_ambient_inject = 0.15
		e.volumetric_fog_sky_affect = 0.2
	e.adjustment_enabled = true
	var fire_k := 0.0
	var wet := 0.0
	# How each hour is built: one strong key light, a sky fill about a quarter as bright in the opposite
	# colour, haze that takes over with distance, and a grade (_grade) that warms the lights and cools the
	# shades the way the Alexander Mosaic does.
	match mood:
		"day":
			# Eryx and Tunis at noon: a high white sun, short hard shadows, glare, haze below the summit
			_aim_sun(212.0, 56.0)
			e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 212.0)
			sun.light_color = Color("#fff0d8")
			sun.light_energy = 2.5
			pano.energy_multiplier = 1.0
			# part of the shade's light comes up off the pale ground
			e.ambient_light_sky_contribution = 0.7
			e.ambient_light_color = Color("#d0b48c")
			e.ambient_light_energy = 0.62
			e.tonemap_exposure = 0.52
			e.fog_light_color = Color("#b9cbdc")
			e.fog_density = 0.0013
			e.fog_sun_scatter = 0.12
			_grade(Color("#0d1420"), Color("#fff6e6"), 1.18, 1.08)
		"autumn":
			# the Caudine Forks: a low gold sun from the left of where we stand, long soft shadows, haze in the valleys outside
			_aim_sun(62.0, 44.0)
			e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 62.0)
			sun.light_color = Color("#ffd9a6")
			sun.light_energy = 2.3
			sun.shadow_opacity = 0.86
			pano.energy_multiplier = 1.0
			e.ambient_light_sky_contribution = 0.75
			e.ambient_light_color = Color("#c8b894")
			e.ambient_light_energy = 0.95
			e.tonemap_exposure = 0.58
			e.fog_light_color = Color("#cfcabc")
			e.fog_density = 0.0011
			e.fog_sun_scatter = 0.12
			_grade(Color("#0f1420"), Color("#fff2dc"), 1.06, 0.96)
		"dusk":
			# the Halycus at dusk: an orange sun low behind the far bank, purple shade, mist in the river bed
			_aim_sun(348.0, 13.0)
			e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 348.0)
			sun.light_color = Color("#ff9450")
			sun.light_energy = 2.6
			sun.shadow_opacity = 0.95
			pano.energy_multiplier = 0.8
			e.ambient_light_energy = 0.7
			e.tonemap_exposure = 0.66
			e.fog_light_color = Color("#927684")
			e.fog_density = 0.0008
			e.fog_light_energy = 0.7
			e.fog_sun_scatter = 0.05
			e.fog_height = 1.6
			e.fog_height_density = 0.01
			e.glow_intensity = 0.5
			_grade(Color("#130d20"), Color("#ffeed8"), 1.05, 1.12)
			fire_k = 0.9
		"night":
			# Lilybaeum by night: cold moonlight from the sea, the walls ringed with fire
			# (the moon stands high in the east-south-east, over the besiegers, so the wall's outer face is lit)
			_aim_sun(112.0, 42.0)
			e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 112.0)
			sun.light_color = Color("#a3bcff")
			sun.light_energy = 1.35
			sun.shadow_opacity = 0.86
			pano.energy_multiplier = 0.35
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#4a5f92")
			e.ambient_light_energy = 1.5
			e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
			e.tonemap_exposure = 1.35
			e.fog_light_color = Color("#1c2942")
			e.fog_density = 0.0028
			e.fog_sun_scatter = 0.0
			e.fog_sky_affect = 0.6
			e.glow_intensity = 0.8
			e.glow_bloom = 0.08
			e.glow_hdr_threshold = 0.9
			_grade(Color("#060b1a"), Color("#fff2e0"), 1.05, 1.1)
			fire_k = 1.5
		"storm":
			# Carthage: a cold grey storm light, rain and lightning, wet stone, the city lit from within
			_aim_sun(290.0, 12.0)
			e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 290.0)
			sun.light_color = Color("#a7b2c4")
			sun.light_energy = 1.3
			sun.shadow_opacity = 0.8
			pano.energy_multiplier = 0.4
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#6d7a92")
			e.ambient_light_energy = 0.95
			e.tonemap_exposure = 1.4
			e.fog_light_color = Color("#4a5464")
			e.fog_density = 0.0032
			e.fog_sun_scatter = 0.3
			e.fog_sky_affect = 0.55
			e.fog_height = 1.0
			e.fog_height_density = 0.05
			e.glow_intensity = 0.6
			_grade(Color("#0a0e18"), Color("#f4f2ee"), 0.95, 1.15)
			if tod == "dusk":
				# the last battle: the sun has got under the edge of the storm and lights the walls copper
				_aim_sun(262.0, 16.0)
				e.sky_rotation.y = deg_to_rad(SKY_SUN_AZ - 262.0)
				sun.light_color = Color("#ffa468")
				sun.light_energy = 2.5
				sun.shadow_opacity = 0.92
				e.ambient_light_color = Color("#68709a")
				e.ambient_light_energy = 0.85
				e.fog_light_color = Color("#655c70")
				_grade(Color("#0f0c1e"), Color("#ffeeda"), 1.0, 1.15)
			fire_k = 1.0
			wet = 1.0
		_:
			# summer dawn: a low peach sun across the field, blue-grey shadows, a haze over the sea
			sun.rotation_degrees = Vector3(-27, 220, 0)
			sun.light_color = Color("#ffc78e")
			sun.light_energy = 2.7
			pano.energy_multiplier = 1.0
			e.ambient_light_energy = 0.55
			e.ambient_light_sky_contribution = 1.0
			e.tonemap_exposure = 0.62
			e.fog_light_color = Color("#cdb3a4")
			e.fog_density = 0.0016
			e.fog_sun_scatter = 0.25
			e.fog_height = 0.9
			e.fog_height_density = 0.02
			_grade(Color("#0c1222"), Color("#fff2de"), 1.18, 1.08)
	if war: fire_k = _war_hour(mood, e, pano)
	if wx == "rain":
		wet = 0.7
		pano.energy_multiplier *= 0.55
		sun.light_energy *= 0.55
		e.fog_density *= 2.2
		_grade_sat *= 0.85
		if war:
			# the cloud that hides the sun is lit by it: the shade is grey, not dark
			sun.light_energy *= 1.15
			e.fog_density *= 0.6
			e.ambient_light_energy *= 2.1
			e.tonemap_exposure *= 1.2 if tod == "dusk" else 1.08
	if wx == "mist" and vale == null and (mood != "dusk" or war):
		e.fog_density *= 2.5
		e.fog_height_density = maxf(e.fog_height_density, 0.18)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# the web renderer keeps less of the sky in the shade: give it back
		e.ambient_light_energy *= 1.7
		sun.shadow_opacity *= 0.9
		_grade_con = 1.0 + (_grade_con - 1.0) * 0.3
		_grade_sat *= 0.92
	_apply_grade(e)
	# marks shine by their own light: as bright on the screen at noon as by the moon
	Crowd.fill = clampf(0.17 / e.tonemap_exposure, 0.05, 0.3)
	Crowd.shade = clampf(SHADED / e.tonemap_exposure, 0.2, 2.0)
	Crowd.sunward = sun.basis.z.normalized()
	Crowd.lit = float(MEN_LIT.get("last" if mood == "storm" and tod == "dusk" else mood, 1.0)) if not war else WAR_LIT
	for m: ShaderMaterial in _over_mats(): m.set_shader_parameter("mark_gain", (1.0 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.55) / e.tonemap_exposure)
	env = WorldEnvironment.new()
	env.name = "Env"
	env.environment = e
	add_child(env)
	add_child(sun)
	_env_base = {"bg": pano.energy_multiplier, "amb": e.ambient_light_energy, "sun": sun.light_energy}
	_build_fx(fire_k, wet)

# ------------------------------------------------------------------ fire, mist, rain, lightning

func _build_fx(fire_k: float, wet: float) -> void:
	_fx = Node3D.new()
	_fx.name = "Fx"
	add_child(_fx)
	_lights.clear()
	_rain = null
	Structures.set_param("wet", wet)
	Structures.set_param("town", 1.0 if war else 0.0)
	Structures.set_param("sway", 2.2 if wx == "storm" else 1.0)
	Structures.set_param("windows", clampf(fire_k * 0.7, 0.0, 1.0))
	for m: ShaderMaterial in _over_mats(): m.set_shader_parameter("wet_all", wet)
	var pts := []
	if fire_k > 0.0 and built:
		_build_flames(built.flames)
		# the brightest few fires get a real light, spread out; the rest light the stone in the shaders
		var order: Array = built.fires.duplicate()
		order.sort_custom(func(a, b): return a[2] > b[2])
		var n_real: int = [1, 4, 8][clampi(quality, 0, 2)]
		var placed: Array[Vector3] = []
		for f in order:
			if placed.size() >= n_real: break
			var p: Vector3 = f[0]
			var ok := true
			for q in placed:
				if q.distance_to(p) < 9.0: ok = false
			if not ok: continue
			placed.append(p)
			var l := OmniLight3D.new()
			l.position = p + Vector3(0, 0.4, 0)
			l.light_color = Color(1.0, 0.62, 0.3)
			l.light_energy = 2.6 * fire_k
			l.omni_range = 10.0
			l.omni_attenuation = 1.2
			l.shadow_enabled = false
			l.light_specular = 0.3
			_fx.add_child(l)
			_lights.append([l, l.light_energy, randf() * 10.0])
		for f in order.slice(0, 24):
			pts.append(Vector4(f[0].x, f[0].y, f[0].z, f[1]))
	var arr := PackedVector4Array()
	for p in pts: arr.append(p)
	while arr.size() < 24: arr.append(Vector4(0, -1000, 0, 0.1))
	for m in [Structures.material(true), Structures.material(false)] + _over_mats():
		m.set_shader_parameter("n_fires", pts.size())
		m.set_shader_parameter("fire_pos", arr)
		m.set_shader_parameter("fire_col", Color(1.0, 0.5, 0.2, 0.55 * fire_k))
	_paint_fires()
	if wx == "mist" and not is_instance_valid(_mist): _build_mist()
	if is_instance_valid(_mist):
		_mist.visible = wx == "mist"
		(_mist.get_meta("mat") as ShaderMaterial).set_shader_parameter("tint", _mist_tint())
	if wx == "rain" or wx == "storm": _build_rain(wx == "storm")
	_bolt_t = 3.0

func _over_mats() -> Array:
	return [_ground_mat, _water_mat] + ([_baked_mat] if _baked_mat else [])

func _build_flames(list: Array) -> void:
	if list.is_empty(): return
	var fl := flame_mesh(list, 0.35 if tod == "night" else 0.2)
	_fx.add_child(fl)
	_flame_mat = fl.material_override
	_give_sight(_flame_mat)
	_give_sink(_flame_mat)

## fires as one draw: list = [[Vector3 foot, float size]...], each with a soft glow round it
static func flame_mesh(list: Array, glow: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = list.size() * 2
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in list.size():
		var p: Vector3 = list[i][0]
		var s: float = list[i][1]
		mm.set_instance_transform(i * 2, Transform3D(Basis().scaled(Vector3(s, s * 1.6, s)), p))
		mm.set_instance_custom_data(i * 2, Color(r.randf(), 0.0, 0, 0))
		# a soft glow round each fire
		mm.set_instance_transform(i * 2 + 1, Transform3D(Basis().scaled(Vector3.ONE * s * 5.0), p - Vector3(0, s * 2.0, 0)))
		mm.set_instance_custom_data(i * 2 + 1, Color(r.randf(), 1.0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Flames"
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/flame.gdshader")
	mat.set_shader_parameter("noise_tex", load("res://assets/env/ground/macro_noise.png"))
	mat.set_shader_parameter("glow", glow)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## low mist lying in the river bed (or over all the low ground when there is no river): stacked sheets
## that fade where they meet the banks, drifting slowly
func _mist_tint() -> Color: return Color("#c4b2bc") if tod == "dusk" else Color("#c8ccd2") if tod != "night" else Color("#3a4458")

func _build_mist() -> void:
	var wet_cells: Array[Cell] = []
	for c in map.cells:
		if c.t == "river" or c.t == "ford" or c.t == "marsh": wet_cells.append(c)
	if vale: wet_cells.clear()
	var low := wet_cells.is_empty()
	var wide := 18.0 if vale == null else 46.0
	var x0 := min_x - wide; var x1 := max_x + wide
	var z0 := min_z - wide; var z1 := max_z + wide
	if not low:
		x0 = INF; x1 = -INF; z0 = INF; z1 = -INF
		for c in wet_cells:
			var w := _ctr[c.i]
			x0 = minf(x0, w.x); x1 = maxf(x1, w.x); z0 = minf(z0, w.y); z1 = maxf(z1, w.y)
		x0 -= 15.0; x1 += 15.0; z0 -= 14.0; z1 += 14.0
	var layers: int = [1, 2, 3][clampi(quality, 0, 2)]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/mist.gdshader")
	mat.set_shader_parameter("noise_tex", load("res://assets/env/ground/macro_noise.png"))
	mat.set_shader_parameter("tint", _mist_tint())
	_mist = Node3D.new()
	_mist.name = "Mist"
	(self if war else _fx).add_child(_mist)
	_mist.set_meta("mat", mat)
	var near := PackedFloat32Array()
	for L in layers:
		var y := WATER_Y + 0.35 + L * 0.85 if vale == null else 3.4 + L * 1.5
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stp := 1.5 if vale == null else 3.0
		var nx := int((x1 - x0) / stp) + 1
		var nz := int((z1 - z0) / stp) + 1
		var a := PackedFloat32Array()
		a.resize(nx * nz)
		if near.is_empty() and not low:
			# how far each point is from the nearest water, as far as it matters
			near.resize(nx * nz)
			near.fill(99.0)
			var span := int(13.0 / stp) + 1
			for c in wet_cells:
				var w := _ctr[c.i]
				var ci := int((w.x - x0) / stp)
				var cj := int((w.y - z0) / stp)
				for j in range(maxi(0, cj - span), mini(nz, cj + span + 2)):
					for i in range(maxi(0, ci - span), mini(nx, ci + span + 2)):
						near[j * nx + i] = minf(near[j * nx + i], w.distance_to(Vector2(x0 + i * stp, z0 + j * stp)))
		for j in nz:
			for i in nx:
				var x := x0 + i * stp
				var z := z0 + j * stp
				var prox := 1.0
				if vale: prox = vale.mist_at(self, x, z)
				if not low:
					prox = 1.0 - smoothstep(3.0, 13.0, near[j * nx + i])
				var above := smoothstep(0.0, 1.0, y - height_at(x, z))
				# thin out toward the sheet's own border, so it never ends in a straight edge over the sea
				var edge := minf(minf(x - x0, x1 - x), minf(z - z0, z1 - z))
				var fade := smoothstep(0.0, 22.0 if low else 6.0, edge)
				a[j * nx + i] = prox * above * fade
		for j in nz - 1:
			for i in nx - 1:
				var ids := [j * nx + i, j * nx + i + 1, (j + 1) * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i]
				var any := false
				for k in ids: any = any or a[k] > 0.01
				if not any: continue
				for k in ids:
					st.set_color(Color(1, 1, 1, a[k]))
					st.set_uv(Vector2(float(L), 0))
					st.add_vertex(Vector3(x0 + (k % nx) * stp, y, z0 + (k / nx) * stp))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Mist%d" % L
		_mist.add_child(mi)

func _build_rain(storm: bool) -> void:
	var n: int = [900, 2200, 3600][clampi(quality, 0, 2)]
	if not storm: n = n * 2 / 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 1.1)
	mm.mesh = q
	mm.instance_count = n
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in n:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	_rain = MultiMeshInstance3D.new()
	_rain.multimesh = mm
	_rain.name = "Rain"
	_rain.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/rain.gdshader")
	mat.set_shader_parameter("tint", Color(0.72, 0.76, 0.86, 0.3 if storm else 0.22))
	mat.set_shader_parameter("wind", Vector2(3.5, 1.5) if storm else Vector2(1.0, 0.4))
	mat.set_meta("tint", Color(0.72, 0.76, 0.86, 0.3 if storm else 0.22))
	_rain.material_override = mat
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx.add_child(_rain)

## one drop, for the card to have met rain before the weather turns in the middle of a war
func warm_rain(stage: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/rain.gdshader")
	mi.material_override = mat
	stage.add_child(mi)

## slide the patches of grass along with the view: they lie round the ground in the middle of the screen,
## drawn in toward the camera when it stands low
func _follow_grass(cam: Camera3D) -> void:
	var o := cam.global_position
	var dir := -cam.global_basis.z
	var drop := maxf(o.y - 1.5, 1.0)
	var reach := minf(drop / maxf(-dir.y, 0.05), 90.0)
	var vh := maxf(get_viewport().get_visible_rect().size.y, 1.0)
	for g in _grass:
		var mi: MultiMeshInstance3D = g[0]
		var size: float = g[1]
		var flat := Vector2(dir.x, dir.z)
		var out := minf(reach * flat.length(), size * 0.42)
		var fl := flat.normalized() * out
		var at := Vector3(o.x + fl.x, 1.5, o.z + fl.y)
		mi.visible = o.distance_to(at) < size * 1.35
		var sm: ShaderMaterial = mi.material_override
		sm.set_shader_parameter("patch_at", Vector2(at.x, at.z))
		sm.set_shader_parameter("px_k", 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / vh * 0.55)

## the camera's distance from what it looks at: up close the far ground goes soft, as through a long lens
## (Steam build only; the web renderer has no depth of field)
func set_focus(dist: float) -> void:
	if not is_instance_valid(env): return
	if env.camera_attributes == null: env.camera_attributes = CameraAttributesPractical.new()
	var at: CameraAttributesPractical = env.camera_attributes
	var on := dist < 24.0 and quality >= 2
	at.dof_blur_far_enabled = on
	if not on: return
	at.dof_blur_far_distance = dist * 1.7 + 10.0
	at.dof_blur_far_transition = dist * 2.0 + 20.0
	at.dof_blur_amount = 0.035 * (1.0 - smoothstep(14.0, 24.0, dist))

func _process(delta: float) -> void:
	_see_men(delta)
	if not is_instance_valid(_fx): return
	var t := Time.get_ticks_msec() / 1000.0
	for l in _lights:
		var light: OmniLight3D = l[0]
		var ph: float = l[2]
		light.light_energy = l[1] * (0.86 + 0.09 * sin(t * 11.0 + ph) + 0.05 * sin(t * 23.0 + ph * 2.0))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam: _follow_grass(cam)
	if _rain and cam:
		var c := cam.global_position - cam.global_basis.z * 24.0
		(_rain.material_override as ShaderMaterial).set_shader_parameter("center", c)
	if _turning.size(): _turn_light(delta)
	elif wx == "storm" and env:
		_bolt_t -= delta
		if _bolt_t <= 0.0:
			_bolt_t = randf_range(6.0, 14.0)
			_flash = 0.0001
		if _flash > 0.0:
			_flash += delta
			# two quick strokes and a fading afterglow
			var k := 0.0
			if _flash < 0.08: k = 1.0
			elif _flash < 0.16: k = 0.15
			elif _flash < 0.24: k = 0.8
			else: k = maxf(0.0, 0.8 - (_flash - 0.24) * 2.5)
			if _flash > 0.6: _flash = 0.0; k = 0.0
			var e := env.environment
			(e.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = _env_base.bg * (1.0 + 5.0 * k)
			e.ambient_light_energy = _env_base.amb * (1.0 + 2.2 * k)
			sun.light_energy = _env_base.sun * (1.0 + 0.8 * k)

# ------------------------------------------------------------------ seeing the men past walls and trees

## Walls, houses and trees open up where they stand between the eye and a company, or a hex with an order on it. The
## shaders work out what lies behind each point (see_through.gdshaderinc); all they are given is a small map of the
## field that says where the men are. It is written again only when somebody has moved or the orders have changed.
const SIGHT_M := 1.0             ## metres to a texel
const SIGHT_PAD := 4.0           ## how far past the field it reaches
const SIGHT_R := Vector2(2.6, 3.8)   ## clear this far round a company, and shut again by there
const SIGHT_EVERY := 0.15        ## seconds between looks at who has moved, and what a change takes to show
const SIGHT_ORDERS := 1 | 4 | 16 | 32 | 64 | 2048 | 8192       ## of MARK_BITS: a place to go, to strike or to throw at

var _sight_base := PackedByteArray()   ## the map with nobody on it: only the heights
var _sight_n := Vector2i.ZERO
var _sight_h := 40.0
var _sight_tex: ImageTexture
var _sight_spots := PackedVector2Array()     ## what is drawn on it now
var _sight_orders := PackedVector2Array()
var _sight_fights := PackedVector2Array()    ## the companies with an enemy near them
var _sight_wait := 0.0
var _sight_k := 1.0
var _sight_film := false
var _flame_mat: ShaderMaterial

func _start_sight() -> void:
	_sight_n = Vector2i(ceili((max_x - min_x + SIGHT_PAD * 2.0) / SIGHT_M), ceili((max_z - min_z + SIGHT_PAD * 2.0) / SIGHT_M))
	_sight_h = maxf(_hmax + 1.0, 8.0)
	UnitNode.field_rect = Rect2(min_x, min_z, max_x - min_x, max_z - min_z)
	_sight_base.resize(_sight_n.x * _sight_n.y * 4)
	for j in _sight_n.y: for i in _sight_n.x:
		var h := height_at(min_x - SIGHT_PAD + (i + 0.5) * SIGHT_M, min_z - SIGHT_PAD + (j + 0.5) * SIGHT_M)
		_sight_base[(j * _sight_n.x + i) * 4 + 1] = int(clampf(maxf(h, WATER_Y) / _sight_h, 0.0, 1.0) * 255.0 + 0.5)
	_sight_tex = ImageTexture.create_from_image(Image.create_from_data(_sight_n.x, _sight_n.y, false, Image.FORMAT_RGBA8, _sight_base))
	for m in _sight_mats(): _give_sight(m)
	Structures.set_param("film", 0.0)
	_start_sink()

func _sight_mats() -> Array:
	var out: Array = Array(Structures.materials())
	out.append_array(EnvProps.leafy)
	if _flame_mat: out.append(_flame_mat)
	return out

func _give_sight(m: ShaderMaterial) -> void:
	m.set_shader_parameter("sight_tex", _sight_tex)
	m.set_shader_parameter("sight_rect", Vector4(min_x - SIGHT_PAD, min_z - SIGHT_PAD, 1.0 / (_sight_n.x * SIGHT_M), 1.0 / (_sight_n.y * SIGHT_M)))
	m.set_shader_parameter("sight_h", _sight_h)
	m.set_shader_parameter("sight_k", _sight_k)

## a few times a second: has anybody moved?
func _see_men(d: float) -> void:
	if _sight_tex == null: return
	_sink_walls(d)
	if _sight_k < 1.0:
		_sight_k = minf(1.0, _sight_k + d / SIGHT_EVERY)
		for m in _sight_mats(): m.set_shader_parameter("sight_k", _sight_k)
	_sight_wait -= d
	if _sight_wait > 0.0: return
	_sight_wait = SIGHT_EVERY
	_ask_sink()
	var now := PackedVector2Array()
	# a film looks after its own view, and wants its walls whole
	var film := get_parent().get_children().any(func(x: Node) -> bool: return x is KingCharge and not x.is_queued_for_deletion())
	if film != _sight_film:
		_sight_film = film
		Structures.set_param("film", 1.0 if film else 0.0)
	for n in UnitNode._field:
		if film: break
		# those still hidden from us stay hidden: no house opens to give them away
		if n.get_parent() != get_parent() or n.hp <= 0.0 or not n.is_visible_in_tree() or n.is_queued_for_deletion(): continue
		now.append(Vector2(n.position.x, n.position.z).snapped(Vector2(0.5, 0.5)))
	if not film: now.append_array(_sight_orders)
	if now != _sight_spots: _open_over(now)

## draw them on the map. What was on it before is kept beside it, so the change is a short fade and not a jump
func _open_over(spots: PackedVector2Array) -> void:
	var px := _sight_base.duplicate()
	_stamp(px, _sight_spots, 2)
	_stamp(px, spots, 0)
	var fights := _fights()
	_stamp_fight(px, _sight_fights, 240)
	_stamp_fight(px, fights, 15)
	_sight_spots = spots
	_sight_fights = fights
	_sight_tex.update(Image.create_from_data(_sight_n.x, _sight_n.y, false, Image.FORMAT_RGBA8, px))
	_sight_k = 0.0
	for m in _sight_mats(): m.set_shader_parameter("sight_k", 0.0)

func _stamp(px: PackedByteArray, spots: PackedVector2Array, part: int) -> void:
	var r := SIGHT_R.y / SIGHT_M
	for s in spots:
		var x := (s.x - min_x + SIGHT_PAD) / SIGHT_M - 0.5
		var z := (s.y - min_z + SIGHT_PAD) / SIGHT_M - 0.5
		for j in range(maxi(0, ceili(z - r)), mini(_sight_n.y - 1, floori(z + r)) + 1):
			for i in range(maxi(0, ceili(x - r)), mini(_sight_n.x - 1, floori(x + r)) + 1):
				var k := 1.0 - smoothstep(SIGHT_R.x, SIGHT_R.y, Vector2(i - x, j - z).length() * SIGHT_M)
				var o := (j * _sight_n.x + i) * 4 + part
				px[o] = maxi(px[o], int(k * 255.0))

## Walls that stand between the player and a fight go down to their foot, whole stretches at a time, and come up again when
## it has moved on. A garrison nobody has reached yet stays behind its walls. The shaders do the lowering
## (sink.gdshaderinc): all they are given is how far it has gone on each hex.
const SINK_FIGHT := 3            ## hexes between the two sides for it to be a fight
const SINK_TALL := 7.0           ## the walls it is worked out for, in metres
const SINK_SEC := 0.45
const SINK_MADE := ["wall", "gate", "tower", "town", "temple", "fort", "camp", "ruin"]
var _sink_img: Image = null
var _sink_tex: ImageTexture
var _sink_to := {}               ## hexes that are to go down
var _sink := {}                  ## hex -> how far down it is, those that are up left out
var _sink_orders := PackedInt32Array()       ## hexes to strike at, and the one a march is meant for
## the companies the player is pointing at or has picked: he wants to see them, fight or no fight (BattleView)
var sink_for: Array[UnitNode] = []

func _start_sink() -> void:
	_sink_img = null
	for m in _sight_mats(): m.set_shader_parameter("sink_map", Vector2.ZERO)
	if war or not map.cells.any(func(c: Cell) -> bool: return c.t in SINK_MADE): return
	_sink_img = Image.create_empty(map.cols, map.rows, false, Image.FORMAT_RG8)
	for c in map.cells: if Structures.big_of(c) != "": _sink_img.set_pixel(c.col, c.row, Color(0, 1, 0))
	_sink_tex = ImageTexture.create_from_image(_sink_img)
	for m in _sight_mats(): _give_sink(m)

func _give_sink(m: ShaderMaterial) -> void:
	if _sink_img == null or m.shader != Structures.material().shader and m != _flame_mat: return
	m.set_shader_parameter("sink_tex", _sink_tex)
	m.set_shader_parameter("sink_map", Vector2(map.cols, map.rows))

## which walls are in the way, from where the player is looking now
func _ask_sink() -> void:
	if _sink_img == null: return
	_sink_to = {}
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _sight_film: return
	var eye := cam.global_position
	var a: Array[UnitNode] = []
	var z: Array[UnitNode] = []
	for n in UnitNode._field:
		if n.get_parent() != get_parent() or n.hp <= 0.0 or not n.is_visible_in_tree() or n.is_queued_for_deletion(): continue
		if n.info.side == "B": z.append(n)
		elif not n.routed: a.append(n)
	var at := {}
	var near := HexMap.HW * (SINK_FIGHT + 0.3)
	for n in a: for o in z:
		if not o.routed and n.position.distance_squared_to(o.position) < near * near: at[n.position] = true; at[o.position] = true
	for n in sink_for: if is_instance_valid(n) and n.hp > 0.0: at[n.position] = true
	for i in _sink_orders: at[cell_pos(map.cells[i])] = true
	for p: Vector3 in at:
		# down among the men a wall is a wall
		if eye.y - p.y < 8.0: continue
		var way := Vector2(eye.x - p.x, eye.z - p.z)
		var run := minf(SINK_TALL * way.length() / (eye.y - p.y), 16.0)
		way = way.normalized()
		var side := Vector2(-way.y, way.x) * 1.7
		var d := 0.0
		while d <= run:
			for s: Vector2 in [Vector2.ZERO, side, -side]:
				var c := cell_at_world(p.x + way.x * d + s.x, p.z + way.y * d + s.y)
				if c: _sink_to[c.i] = true
			d += 1.6
	# a gatehouse is wider than its hex: the walls either side go with it
	if vale == null: for i: int in _sink_to.keys():
		if map.cells[i].t == "gate": for c in map.neighbors(map.cells[i]): _sink_to[c.i] = true

func _sink_walls(d: float) -> void:
	if _sink_img == null: return
	var moved := false
	for i: int in _sink_to:
		var k: float = _sink.get(i, 0.0)
		if k < 1.0: _sink[i] = minf(1.0, k + d / SINK_SEC); moved = true
	for i: int in _sink.keys():
		if _sink_to.has(i): continue
		_sink[i] = _sink[i] - d / SINK_SEC
		moved = true
		if _sink[i] <= 0.0: _sink.erase(i); _sink_dot(map.cells[i], 0.0)
	if not moved: return
	for i: int in _sink: _sink_dot(map.cells[i], smoothstep(0.0, 1.0, _sink[i]))
	_sink_tex.update(_sink_img)

func _sink_dot(c: Cell, k: float) -> void: _sink_img.set_pixel(c.col, c.row, Color(k, 1.0 if Structures.big_of(c) != "" else 0.0, 0))

## how far the walls on this hex are down, 0 to 1
func sunk_at(c: Cell) -> float: return _sink.get(c.i, 0.0)

## In War, where the two sides stand within FIGHT_NEAR of each other, the trees about them are drawn small: a wood with a
## dozen companies in it is otherwise all crowns and holes. The first four bits say so now and the other four a moment ago
const FIGHT_NEAR := HexMap.HW * 3.2
const FIGHT_R := HexMap.HW * 1.45

func _fights() -> PackedVector2Array:
	var out := PackedVector2Array()
	if not war: return out
	var ours: Array[UnitNode] = []
	var theirs: Array[UnitNode] = []
	for n in UnitNode._field:
		if n.get_parent() != get_parent() or n.hp <= 0.0 or not n.is_visible_in_tree() or n.is_queued_for_deletion(): continue
		if n.info.side == "A": ours.append(n)
		elif n.info.side == "B": theirs.append(n)
	var on := {}
	for a in ours: for z in theirs:
		if a.position.distance_squared_to(z.position) < FIGHT_NEAR * FIGHT_NEAR: on[a] = true; on[z] = true
	for n: UnitNode in on: out.append(Vector2(n.position.x, n.position.z).snapped(Vector2(0.5, 0.5)))
	return out

func _stamp_fight(px: PackedByteArray, spots: PackedVector2Array, bits: int) -> void:
	var r := FIGHT_R / SIGHT_M
	for s in spots:
		var x := (s.x - min_x + SIGHT_PAD) / SIGHT_M - 0.5
		var z := (s.y - min_z + SIGHT_PAD) / SIGHT_M - 0.5
		for j in range(maxi(0, ceili(z - r)), mini(_sight_n.y - 1, floori(z + r)) + 1):
			for i in range(maxi(0, ceili(x - r)), mini(_sight_n.x - 1, floori(x + r)) + 1):
				if Vector2(i - x, j - z).length() <= r:
					var o := (j * _sight_n.x + i) * 4 + 3
					px[o] = px[o] | bits

## how clear the view of this place is being kept, 0 to 1
func opened_at(p: Vector3) -> float:
	var out := 0.0
	for s in _sight_spots: out = maxf(out, 1.0 - smoothstep(SIGHT_R.x, SIGHT_R.y, s.distance_to(Vector2(p.x, p.z))))
	return out

# ------------------------------------------------------------------ overlays

## every kind of mark is one bit of its hex's texel; hexgrid.gdshaderinc knows how each is drawn
const MARK_BITS := {
	"move": 1, "zone": 2, "reach": 4, "danger": 8, "target": 16, "path": 32, "dest": 64, "sel": 128,
	"hover": 256, "intent": 512, "held": 1024, "throw": 2048, "risk": 4096, "run": 8192,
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

## gather the marks on each hex into its texel and upload the little texture once
func _flush_marks() -> void:
	_marks_dirty = false
	if not is_instance_valid(marks): return
	var bits := {}
	for ch in marks.get_children():
		var i := int(ch.get_meta("cell"))
		bits[i] = int(bits.get(i, 0)) | int(MARK_BITS.get(ch.get_meta("kind"), MARK_BITS.sel))
	_cell_img.fill(Color(0, 0, 0, 0))
	for i in bits:
		var c: Cell = map.cells[i]
		_cell_img.set_pixel(c.col, c.row, Color.from_rgba8(bits[i] & 255, bits[i] >> 8, 0, 255))
	_cell_tex.update(_cell_img)
	_sight_orders = PackedVector2Array()
	_sink_orders = PackedInt32Array()
	for i in bits: if int(bits[i]) & (16 | 64): _sink_orders.append(i)
	# in War half the island can be marched to: a town stays whole for that, and opens only for the men in it
	for i in bits: if int(bits[i]) & SIGHT_ORDERS and not (war and _by_town(map.cells[i])): _sight_orders.append(_ctr[i])
	_sight_wait = 0.0

func _by_town(c: Cell) -> bool:
	return c.t == "town" or map.neighbors(c).any(func(n: Cell) -> bool: return n.t == "town")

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

## a round soft spot, so a flame has no corners
static var _spot: GradientTexture2D
static func _soft() -> GradientTexture2D:
	if _spot: return _spot
	_spot = GradientTexture2D.new()
	_spot.width = 64; _spot.height = 64
	_spot.fill = GradientTexture2D.FILL_RADIAL
	_spot.fill_from = Vector2(0.5, 0.5); _spot.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	_spot.gradient = g
	return _spot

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
	var q := QuadMesh.new(); q.size = Vector2(1.3, 1.3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _soft()
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.8, 0.3, 0.9))
	g.set_color(1, Color(0.6, 0.1, 0.0, 0.0))
	p.color_ramp = g
	p.position = cell_pos(c) + Vector3(0, 0.5, 0)
	add_child(p)
	fires[c.i] = p
