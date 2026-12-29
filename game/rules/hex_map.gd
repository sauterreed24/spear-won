class_name HexMap
extends RefCounted
## The hex grid: pointy-top hexes, axial coordinates, odd-r offset storage. Same layout and maths as src/10-core.js.

const HR := 2.6                       ## hex radius in metres (world units)
const HW := 1.7320508075688772 * HR   ## hex width
const DIRS := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const LEGEND := {".": "plain", ",": "meadow", "f": "forest", "h": "hill", "M": "mount", "~": "river", "=": "ford", "S": "sea", "s": "sand", "m": "marsh", "r": "road", "T": "town", "F": "fort", "A": "temple", "C": "camp", "W": "wall", "G": "gate", "w": "farm", "R": "ruin"}

var cols: int
var rows: int
var cells: Array[Cell] = []
var geo: String = ""
var rows_src: PackedStringArray

static var DIRANG: Array[float] = _dirang()

static func _dirang() -> Array[float]:
	var out: Array[float] = []
	for d in DIRS:
		var w := axial_to_world(d.x, d.y)
		out.append(atan2(w.x, w.y))
	return out

## world position (x, z) of an axial hex centre
static func axial_to_world(q: float, r: float) -> Vector2:
	return Vector2(HW * (q + r / 2.0), 1.5 * HR * r)

static func dist_qr(aq: int, ar: int, bq: int, br: int) -> int:
	return (absi(aq - bq) + absi(aq + ar - bq - br) + absi(ar - br)) / 2

static func parse(map_rows: PackedStringArray, map_geo: String = "") -> HexMap:
	var m := HexMap.new()
	m.rows = map_rows.size(); m.cols = map_rows[0].length(); m.geo = map_geo; m.rows_src = map_rows
	for r in m.rows:
		var line: String = map_rows[r]
		assert(line.length() == m.cols, "map row %d is %d long" % [r, line.length()])
		for c in m.cols:
			var cell := Cell.new()
			cell.i = r * m.cols + c; cell.col = c; cell.row = r
			cell.q = c - (r - (r & 1)) / 2; cell.r = r
			cell.t = LEGEND.get(line[c], "plain")
			m.cells.append(cell)
	return m

func at(c: int, r: int) -> Cell:
	if c < 0 or r < 0 or c >= cols or r >= rows: return null
	return cells[r * cols + c]

func hex_at(q: int, r: int) -> Cell:
	var row := r
	var col := q + (r - (r & 1)) / 2
	if row < 0 or col < 0 or row >= rows or col >= cols: return null
	return cells[row * cols + col]

## the hexes touching this one, worked out once. Read it, never change it
var _near: Array = []
func neighbors(h: Cell) -> Array[Cell]:
	if _near.is_empty(): _near.resize(cells.size())
	if _near[h.i] != null: return _near[h.i]
	var out: Array[Cell] = []
	for d in DIRS:
		var n := hex_at(h.q + d.x, h.r + d.y)
		if n: out.append(n)
	_near[h.i] = out
	return out

## every hex no more than n steps away, itself among them, worked out once. Read it, never change it
var _disc := {}
func within(h: Cell, n: int) -> Array[Cell]:
	var key := h.i * 64 + n
	if _disc.has(key): return _disc[key]
	var out: Array[Cell] = []
	for dq in range(-n, n + 1):
		for dr in range(maxi(-n, -dq - n), mini(n, -dq + n) + 1):
			var c := hex_at(h.q + dq, h.r + dr)
			if c: out.append(c)
	_disc[key] = out
	return out

static func dist(a, b) -> int:
	return dist_qr(a.q, a.r, b.q, b.r)

## which of the six directions points from a to b
static func dir_to(a, b) -> int: return dir_along(axial_to_world(b.q, b.r) - axial_to_world(a.q, a.r))

## and which of them points along a line on the ground
static func dir_along(way: Vector2) -> int:
	var ang := atan2(way.x, way.y)
	var best := 0
	var bd := 9.0
	for i in 6:
		var k := absf(fposmod(ang - DIRANG[i] + PI * 3.0, TAU) - PI)
		if k < bd: bd = k; best = i
	return best

static func dir_diff(a: int, b: int) -> int:
	var d := absi(a - b) % 6
	return mini(d, 6 - d)

## rounding to a hex, kept exactly as src/50-rules.js hexRound so line of sight matches the web build
func hex_round(q: float, r: float) -> Cell:
	var x := q; var z := r; var y := -q - r
	var rx := roundf(x); var ry := roundf(y); var rz := roundf(z)
	var dx := absf(rx - x); var dy := absf(ry - y); var dz := absf(rz - z)
	if dx > dy and dx > dz: rx = -ry - rz
	elif dy <= dz: rz = -rx - ry
	return hex_at(int(rx), int(rz))

## woods screen missiles: a shot longer than one hex can't pass through forest unless loosed from high ground
func los_blocked(a: Cell, b: Cell, siege: bool) -> bool:
	var n := dist(a, b)
	if n <= 1 or siege or a.high(): return false
	for i in range(1, n):
		var k := float(i) / n
		var h := hex_round(a.q + (b.q - a.q) * k + 1e-6, a.r + (b.r - a.r) * k + 1e-6)
		if h and h != a and h != b and h.t == "forest": return true
	return false

func world(h: Cell) -> Vector2:
	return axial_to_world(h.q, h.r)
