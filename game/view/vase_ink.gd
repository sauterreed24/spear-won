class_name VaseInk
extends RefCounted
## The painter's brush for the opening: clay figures left in black glaze, with relief line that swells and thins.
## Shapes and lines are turned into one list of soft-edged triangles, so a whole man is a single thing for the graphics
## card to draw, and moving him costs nothing.
##
## A path is text. Capitals take points: M x y to start, L x y ... straight, C as in SVG, R x y x y ... a smooth
## line through all the points, Z to close. Small letters m l c q count from where the brush is.

const K := Color("#1b1411")          ## black glaze
const T := Color("#d0763c")          ## the clay
const T2 := Color("#b9612c")         ## clay in shadow
const T3 := Color("#dc8a50")         ## clay with the lamp on it
const DIL := Color("#8a4a22")        ## dilute glaze, the brown wash
const W := Color("#efe2c6")          ## added white
const PURE := Color("#ffffff")       ## only ever the whites of the king's eyes
const PUR := Color("#6a2a4c")        ## added purple
const VIO := Color("#8d6ad0")        ## Menon's crest
const GOLD := Color("#e6b640")
const GOLD2 := Color("#a87420")
const SILVER := Color("#d8d2c4")

var v := PackedVector2Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var px := 1.0                        ## how big a point on the screen is, in the drawing's own measure
var xf := Transform2D.IDENTITY       ## laid over whatever is drawn next
var fine := 1.0                      ## thickness of every line

func _init(pixel := 1.0) -> void: px = pixel

static var _parsed := {}

## a path's text as lists of points
static func path(d: String, pixel := 1.0) -> Array[PackedVector2Array]:
	var key := "%s@%.3f" % [d, pixel]
	if _parsed.has(key): return _parsed[key]
	var out: Array[PackedVector2Array] = []
	var toks := d.replace(",", " ").split(" ", false)
	var i := 0
	var cmd := "M"
	var cur := PackedVector2Array()
	var p := Vector2.ZERO
	var closed := false
	while i < toks.size():
		if not toks[i].is_valid_float():
			cmd = toks[i]; i += 1
			if cmd == "Z" or cmd == "z":
				closed = true
				if cur.size() > 2 and cur[0].distance_to(cur[-1]) < 0.01: cur.remove_at(cur.size() - 1)
				out.append(cur); cur = PackedVector2Array()
				continue
		match cmd:
			"M", "m":
				if cur.size() > 1: out.append(cur)
				p = Vector2(float(toks[i]), float(toks[i + 1])) + (p if cmd == "m" else Vector2.ZERO)
				i += 2
				cur = PackedVector2Array([p])
				cmd = "L" if cmd == "M" else "l"
			"L", "l":
				p = Vector2(float(toks[i]), float(toks[i + 1])) + (p if cmd == "l" else Vector2.ZERO)
				i += 2
				cur.append(p)
			"C", "c", "Q", "q":
				var o := p if cmd in ["c", "q"] else Vector2.ZERO
				var a := Vector2(float(toks[i]), float(toks[i + 1])) + o
				var b := Vector2(float(toks[i + 2]), float(toks[i + 3])) + o
				var e := b
				if cmd in ["C", "c"]: e = Vector2(float(toks[i + 4]), float(toks[i + 5])) + o; i += 6
				else:
					var q := a
					a = p.lerp(q, 2.0 / 3.0); b = e.lerp(q, 2.0 / 3.0); i += 4
				var n := _steps(p.distance_to(a) + a.distance_to(b) + b.distance_to(e), pixel)
				for k in range(1, n + 1): cur.append(p.bezier_interpolate(a, b, e, float(k) / n))
				p = e
			"R":
				var pts := PackedVector2Array([p])
				while i < toks.size() and toks[i].is_valid_float():
					pts.append(Vector2(float(toks[i]), float(toks[i + 1]))); i += 2
				var s := smooth(pts, false, pixel)
				for k in range(1, s.size()): cur.append(s[k])
				p = pts[-1]
			_:
				push_error("vase path: " + cmd + " in " + d); return out
	if cur.size() > 1: out.append(cur)
	if _parsed.size() > 4000: _parsed.clear()
	_parsed[key] = out
	return out

static func _steps(length: float, pixel: float) -> int: return clampi(int(sqrt(length / pixel) * 1.1), 4, 48)

## a smooth line through points
static func smooth(pts: PackedVector2Array, closed := false, pixel := 1.0) -> PackedVector2Array:
	var n := pts.size()
	if n < 3 and not closed: return pts
	var out := PackedVector2Array()
	for i in (n if closed else n - 1):
		var a := pts[posmod(i - 1, n)] if closed or i > 0 else pts[0]
		var b := pts[i]
		var e := pts[(i + 1) % n]
		var f := pts[(i + 2) % n] if closed or i < n - 2 else pts[n - 1]
		# measured by the distance between points, so a crowd of points near a long stretch doesn't make it loop
		var d1 := maxf(sqrt(a.distance_to(b)), 0.001)
		var d2 := maxf(sqrt(b.distance_to(e)), 0.001)
		var d3 := maxf(sqrt(e.distance_to(f)), 0.001)
		var m1 := (e - b) + ((b - a) / d1 - (e - a) / (d1 + d2)) * d2 if a != b else (e - b)
		var m2 := (e - b) + ((f - e) / d3 - (f - b) / (d2 + d3)) * d2 if e != f else (e - b)
		var k := _steps(b.distance_to(e) * 1.1, pixel)
		for j in k:
			var t := float(j) / k
			var t2 := t * t
			var t3 := t2 * t
			out.append(b * (2 * t3 - 3 * t2 + 1) + m1 * (t3 - 2 * t2 + t) + e * (-2 * t3 + 3 * t2) + m2 * (t3 - t2))
	if not closed: out.append(pts[n - 1])
	return out

## several shapes as one, the sharp corners where they meet filled in the way flesh fills them
static func melt(parts: Array[PackedVector2Array], r: float) -> PackedVector2Array:
	var all: Array[PackedVector2Array] = [parts[0]]
	for i in range(1, parts.size()):
		var got := Geometry2D.merge_polygons(all[0], parts[i])
		all[0] = got[0]
		for g: PackedVector2Array in got:
			if g.size() > 2 and not Geometry2D.is_polygon_clockwise(g) and _area(g) > _area(all[0]): all[0] = g
	var big := Geometry2D.offset_polygon(all[0], r, Geometry2D.JOIN_ROUND)
	if big.is_empty(): return all[0]
	var back := Geometry2D.offset_polygon(big[0], -r, Geometry2D.JOIN_ROUND)
	if back.is_empty(): return all[0]
	var best: PackedVector2Array = back[0]
	for g: PackedVector2Array in back:
		if _area(g) > _area(best): best = g
	return best

static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i - 1].cross(p[i])
	return absf(a)

static func ellipse(at: Vector2, rx: float, ry: float, pixel := 1.0, rot := 0.0) -> PackedVector2Array:
	var n := clampi(int(sqrt(maxf(rx, ry) / pixel) * 5.0), 10, 160)
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(at + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return out

# ------------------------------------------------------------------ shapes

func fill(pts: PackedVector2Array, col: Color) -> void:
	var n := pts.size()
	if n < 3: return
	var tri := Geometry2D.triangulate_polygon(pts)
	if tri.is_empty():
		# two points on the same spot are enough to stop it
		var q := PackedVector2Array()
		for p in pts:
			if q.is_empty() or q[-1].distance_to(p) > px * 0.05: q.append(p)
		if q.size() > 2 and q[0].distance_to(q[-1]) <= px * 0.05: q.remove_at(q.size() - 1)
		pts = q; n = pts.size()
		if n < 3: return
		tri = Geometry2D.triangulate_polygon(pts)
		if tri.is_empty(): 
			var parts := Geometry2D.merge_polygons(pts, PackedVector2Array())
			if parts.size() == 1 and parts[0] == pts: return
			for part: PackedVector2Array in parts:
				if not Geometry2D.is_polygon_clockwise(part) and not Geometry2D.triangulate_polygon(part).is_empty(): fill(part, col)
			return
	var s := px * (1.0 if not Geometry2D.is_polygon_clockwise(pts) else -1.0)
	var at := v.size()
	var clear := Color(col, 0.0)
	for i in n:
		var p := pts[i]
		var e1 := (p - pts[i - 1 if i else n - 1]).normalized()
		var e2 := (pts[(i + 1) % n] - p).normalized()
		var nm := Vector2(e1.y + e2.y, -e1.x - e2.x)
		var l := nm.length_squared()
		nm = nm * (minf(2.0 / l, 1.6)) if l > 0.001 else Vector2(e1.y, -e1.x)
		v.append(xf * p); c.append(col)
		v.append(xf * (p + nm * s)); c.append(clear)
	for t in tri: ix.append(at + t * 2)
	for i in n:
		var a := at + i * 2
		var b := at + ((i + 1) % n) * 2
		ix.append_array([a, a + 1, b + 1, a, b + 1, b])

func shape(d: String, col: Color) -> void:
	for p in path(d, px): fill(p, col)

## a shape with its contour in black behind it, so it stands off whatever it covers
func solid(d: String, col: Color, w := 5.0, edge := K) -> void:
	for p in path(d, px): loop(p, edge, w); fill(p, col)

func dot(at: Vector2, r: float, col: Color, ry := -1.0, rot := 0.0) -> void: fill(ellipse(at, r, ry if ry > 0.0 else r, px, rot), col)
func ring(at: Vector2, r: float, w: float, col: Color, ry := -1.0) -> void: loop(ellipse(at, r, ry if ry > 0.0 else r, px), col, w)

# ------------------------------------------------------------------ lines

## the relief line: `w` at its thickest, thinning to the ends by `thin` (0 keeps it even)
func line(d: String, w := 3.0, col := K, thin := 0.75) -> void:
	for p in path(d, px): stroke(p, col, w, thin)

func loop(pts: PackedVector2Array, col: Color, w: float) -> void:
	var q := pts.duplicate()
	q.append(pts[0])
	_ribbon(q, col, w, 0.0, 0.0, true)

func stroke(pts: PackedVector2Array, col: Color, w: float, thin := 0.75, thin_end := -1.0) -> void:
	_ribbon(pts, col, w, thin, thin if thin_end < 0.0 else thin_end, false)

func _ribbon(pts: PackedVector2Array, col: Color, w: float, ta: float, tb: float, closed: bool) -> void:
	var n := pts.size()
	if n < 2: return
	w *= fine
	var len := 0.0
	var at := PackedFloat32Array([0.0])
	for i in range(1, n):
		len += pts[i].distance_to(pts[i - 1]); at.append(len)
	if len <= 0.0: return
	var base := v.size()
	var clear := Color(col, 0.0)
	for i in n:
		var a := pts[i - 1] if i else (pts[n - 2] if closed else pts[0])
		var b := pts[i + 1] if i < n - 1 else (pts[1] if closed else pts[n - 1])
		var t := (b - a).normalized()
		var nm := Vector2(t.y, -t.x)
		var k := at[i] / len
		var h := w * 0.5
		if ta > 0.0 and k < 0.5: h *= 1.0 - ta * pow(1.0 - k * 2.0, 2.2)
		if tb > 0.0 and k >= 0.5: h *= 1.0 - tb * pow(k * 2.0 - 1.0, 2.2)
		var p := pts[i]
		if not closed:
			if i == 0: p -= t * minf(h, w * 0.35)
			elif i == n - 1: p += t * minf(h, w * 0.35)
		h = maxf(h - px * 0.35, 0.0)
		v.append(xf * (p + nm * (h + px))); c.append(clear)
		v.append(xf * (p + nm * h)); c.append(col)
		v.append(xf * (p - nm * h)); c.append(col)
		v.append(xf * (p - nm * (h + px))); c.append(clear)
	for i in n - 1:
		var q := base + i * 4
		for j in 3: ix.append_array([q + j, q + j + 1, q + j + 5, q + j, q + j + 5, q + j + 4])

# ------------------------------------------------------------------ handing it over

func art() -> Art2:
	var a := Art2.new()
	a.take(self)
	return a

## a drawing that stays as it was drawn and can be moved about
class Art2 extends Node2D:
	var _v: PackedVector2Array
	var _c: PackedColorArray
	var _i: PackedInt32Array
	func take(k: VaseInk) -> void:
		_v = k.v; _c = k.c; _i = k.ix
		queue_redraw()
	func _draw() -> void:
		if _i.size(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _i, _v, _c)
