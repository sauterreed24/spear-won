class_name VaseProps
extends RefCounted
## Things in the opening that aren't men: the coin, the ring, the mirror, the cup, the lamp, ships and the sea.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const GOLD := VaseInk.GOLD

## the ferryman's coin, about 100 across: an owl on one side, a head on the other
static func coin(k: VaseInk, owl := true) -> void:
	var rim := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		rim.append(Vector2(cos(a), sin(a)) * (50.0 + sin(a * 3.0) * 1.6 + sin(a * 7.0) * 0.8))
	rim = VaseInk.smooth(rim, true, k.px)
	k.loop(rim, K, 5.0)
	k.fill(rim, Color("#8d8778"))
	k.xf = k.xf * Transform2D(0, Vector2(-1.6, -1.8))
	k.dot(Vector2.ZERO, 47.0, VaseInk.SILVER)
	k.xf = k.xf * Transform2D(0, Vector2(1.6, 1.8))
	var ink := Color("#3a3128")
	k.line("M -39 -22 C -30 -40 -10 -46 8 -45", 3.0, Color("#f4efe2"), 0.8)
	if owl:
		k.shape("M -12 -26 C -2 -32 14 -30 18 -20 C 22 -6 22 14 10 28 L 6 34 L -4 34 C -16 22 -22 -6 -12 -26 Z", Color("#aaa393"))
		k.line("M -12 -26 C -2 -32 14 -30 18 -20 C 22 -6 22 14 10 28 C 6 32 0 32 -4 30 C -16 20 -22 -6 -12 -26 Z", 2.0, ink, 0.0)
		for x in [-3.0, 10.0]: k.dot(Vector2(x, -17), 5.4, VaseInk.SILVER); k.ring(Vector2(x, -17), 5.4, 1.5, ink); k.dot(Vector2(x, -17), 2.0, ink)
		k.line("M 3 -13 L 4 -7 L 6 -13", 1.6, ink, 0.2)
		for r in 4:
			for i in 3: k.line("M %.1f %.1f q 3 4 6 0" % [-11.0 + i * 8.0 + r * 1.2, -1.0 + r * 7.0], 1.2, ink, 0.4)
		k.line("M -2 33 L -4 39 M 5 33 L 5 39", 1.8, ink, 0.2)
		k.line("M -30 -14 C -26 -22 -22 -26 -18 -28 M -30 -14 C -34 -20 -34 -26 -32 -30 M -28 -18 C -34 -18 -38 -16 -40 -12", 1.7, ink, 0.5)
	else:
		k.shape("M -8 34 C -12 24 -22 14 -22 -4 C -22 -24 -6 -34 8 -32 C 20 -30 24 -20 23 -12 L 29 3 L 24 6 L 25 14 C 24 22 14 22 10 22 L 12 34 Z", Color("#aaa393"))
		k.line("M -8 34 C -12 24 -22 14 -22 -4 C -22 -24 -6 -34 8 -32 C 20 -30 24 -20 23 -12 L 29 3 L 24 6 L 25 14 C 24 22 14 22 10 22 L 12 34", 2.0, ink, 0.0)
		k.line("M -20 -8 C -8 -18 8 -20 22 -14", 2.2, ink, 0.2); k.line("M 13 -5 L 20 -5", 1.8, ink, 0.4)

## the king's ring seen flat on, `r` its half width and `ry` how round it looks
static func ring_far(k: VaseInk, r: float, ry: float, thick: float) -> void:
	## the far half, that goes behind the finger
	k.stroke(_arc(r, ry, PI, TAU, k.px), K, thick + 5.0, 0.0)
	k.stroke(_arc(r, ry, PI, TAU, k.px), VaseInk.GOLD2, thick, 0.0)
static func ring_near(k: VaseInk, r: float, ry: float, thick: float) -> void:
	k.stroke(_arc(r, ry, -0.06, PI + 0.06, k.px), K, thick + 5.0, 0.0)
	k.stroke(_arc(r, ry, -0.04, PI + 0.04, k.px), GOLD, thick, 0.0)
	k.stroke(_arc(r, ry, 0.0, PI, k.px), K, 1.4, 0.4)
	# the seal
	var c := Vector2(0, ry)
	k.dot(c, thick * 1.16, K, thick * 0.98); k.dot(c, thick * 0.98, GOLD, thick * 0.8); k.ring(c, thick * 0.66, 1.3, K, thick * 0.5)
	for i in 8:
		var v := Vector2.from_angle(TAU * i / 8.0)
		k.stroke(PackedVector2Array([c + v * thick * 0.14, c + v * Vector2(1, 0.76) * thick * 0.46]), K, 1.3, 0.3)

static func _arc(r: float, ry: float, a: float, b: float, px: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := clampi(int(sqrt(r / px) * 3.0), 10, 64)
	for i in n + 1:
		var q := lerpf(a, b, float(i) / n)
		out.append(Vector2(cos(q) * r, sin(q) * ry))
	return out

## a round bronze hand mirror, the disc's middle at (0,0), `r` across; the handle runs off to the right and down
static func mirror(k: VaseInk, r: float) -> void:
	k.solid("M %.1f -13 L %.1f -17 L %.1f -20 C %.1f -26 %.1f -22 %.1f 0 C %.1f 22 %.1f 26 %.1f 20 L %.1f 17 L %.1f 13 Z" % [r - 6, r + 60, r + 330, r + 352, r + 372, r + 374, r + 372, r + 352, r + 330, r + 60, r - 6], T2, 6.0)
	k.solid("M %.1f -26 C %.1f -44 %.1f -40 %.1f -14 L %.1f 14 C %.1f 40 %.1f 44 %.1f 26 Z" % [r - 8, r + 18, r + 38, r + 44, r + 44, r + 38, r + 18, r - 8], T, 5.0)
	k.dot(Vector2(r + 24, 0), 6.0, K)
	k.dot(Vector2.ZERO, r + 4, K); k.dot(Vector2.ZERO, r, T)
	for i in 96:
		var a := TAU * i / 96.0
		k.dot(Vector2.from_angle(a) * (r - 9.0), 2.4, K)
	k.dot(Vector2.ZERO, r - 18, K); k.dot(Vector2.ZERO, r - 22, DIL)
	k.ring(Vector2.ZERO, r - 34, 2.0, Color(K, 0.6))
	# polished, but only bronze: two broad strokes of lighter wash
	k.stroke(_arc(r * 0.78, r * 0.78, 3.5, 4.5, k.px), Color(T, 0.55), r * 0.07, 0.8)
	k.stroke(_arc(r * 0.64, r * 0.64, 3.62, 4.3, k.px), Color(T, 0.4), r * 0.035, 0.8)

## breath on the bronze: dabs of thin white, thick in the middle
static func breath(k: VaseInk, r: float, seed_ := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in 150:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		var at := Vector2(cos(a), sin(a) * 0.62) * d * r
		k.dot(at, lerpf(0.30, 0.10, d) * r * rng.randf_range(0.7, 1.2), Color(W, lerpf(0.24, 0.10, d)), lerpf(0.22, 0.07, d) * r)

## a drinking cup from the side: bowl, two handles, stem and foot. The foot stands at (0,0), 230 wide with its handles
static func cup(k: VaseInk) -> void:
	for s in [-1.0, 1.0]:
		k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(74 * s, -84), Vector2(120 * s, -108), Vector2(128 * s, -92), Vector2(66 * s, -66)]), false, k.px), K, 15.0, 0.0)
		k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(74 * s, -84), Vector2(120 * s, -108), Vector2(128 * s, -92), Vector2(66 * s, -66)]), false, k.px), T, 9.0, 0.0)
	k.solid("M -9 -46 L -7 -14 C -14 -8 -46 -8 -50 0 L 50 0 C 46 -8 14 -8 7 -14 L 9 -46 Z", T, 4.0)
	k.solid("M -92 -106 C -84 -66 -40 -44 0 -44 C 40 -44 84 -66 92 -106 Z", T, 5.0)
	k.dot(Vector2(0, -106), 93.0, K, 11.0); k.dot(Vector2(0, -106), 90.0, T3, 9.0); k.dot(Vector2(0, -105), 82.0, Color("#4a1526"), 6.6)
	for i in 13: k.line("M %.1f -91 q 4.6 -5 9 0" % (-62.0 + i * 9.6), 1.4)
	k.line("M -82 -86 C -50 -78 50 -78 82 -86", 1.7, K, 0.1); k.line("M -60 -62 C -30 -52 30 -52 60 -62", 2.4, K, 0.2)

## the lamp that hangs over the bed, seen from under it: a round body, one spout. The flame is separate
static func lamp(k: VaseInk) -> void:
	k.solid("M -34 58 C -30 90 -22 126 -14 146 C -6 158 6 158 14 146 C 22 126 30 90 34 58 Z", T, 5.0)
	k.dot(Vector2(0, 142), 9.0, K)
	k.dot(Vector2.ZERO, 88.0, K); k.dot(Vector2.ZERO, 84.0, T)
	k.ring(Vector2.ZERO, 74.0, 2.4, K); k.ring(Vector2.ZERO, 50.0, 3.0, K); k.dot(Vector2.ZERO, 14.0, K); k.dot(Vector2.ZERO, 9.0, T3)
	for i in 24:
		var a := TAU * i / 24.0
		k.stroke(PackedVector2Array([Vector2.from_angle(a) * 54.0, Vector2.from_angle(a) * 70.0]), K, 4.4, 0.4)
	for i in 12:
		var a := TAU * i / 12.0
		var p := VaseInk.smooth(PackedVector2Array([Vector2(16, 0), Vector2(30, 6), Vector2(45, 0), Vector2(30, -6)]), true, k.px)
		k.fill(Transform2D(a, Vector2.ZERO) * p, K)
	for i in 3:
		var a := TAU * i / 3.0 - PI / 2
		k.dot(Vector2.from_angle(a) * 82.0, 9.0, K); k.dot(Vector2.from_angle(a) * 82.0, 6.0, T3)

static func flame(k: VaseInk) -> void:
	k.shape("M 0 -62 C 6 -40 20 -26 19 -6 C 18 10 8 18 0 18 C -8 18 -18 10 -19 -6 C -20 -24 -4 -38 0 -62 Z", W)
	k.shape("M 1 -30 C 4 -18 10 -12 9 -2 C 8 6 4 9 0 9 C -4 9 -9 5 -9 -2 C -9 -12 -1 -18 1 -30 Z", Color("#f3c98a"))

# ------------------------------------------------------------------ ornament

## the key pattern in a band from x0 to x1, `h` tall, drawn in `col`
static func meander(k: VaseInk, x0: float, x1: float, y: float, h: float, col: Color, w := 3.0) -> void:
	var u := h * 1.1
	var n := maxi(1, roundi((x1 - x0) / u))
	u = (x1 - x0) / n
	for i in n:
		var x := x0 + i * u
		var p := PackedVector2Array([Vector2(x, y + h), Vector2(x, y), Vector2(x + u * 0.78, y), Vector2(x + u * 0.78, y + h * 0.7), Vector2(x + u * 0.30, y + h * 0.7), Vector2(x + u * 0.30, y + h * 0.38), Vector2(x + u * 0.52, y + h * 0.38)])
		k.stroke(p, col, w, 0.0)
		k.stroke(PackedVector2Array([Vector2(x, y + h), Vector2(x + u, y + h)]), col, w, 0.0)

## a row of tongues, as on the shoulder of a jar
static func tongues(k: VaseInk, x0: float, x1: float, y: float, h: float, step: float, col: Color) -> void:
	var n := int((x1 - x0) / step)
	for i in n:
		var x := x0 + (i + 0.5) * step
		k.fill(VaseInk.path("M %.1f %.1f L %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f Z" % [x - step * 0.34, y, x + step * 0.34, y, x + step * 0.34, y + h * 1.25, x - step * 0.34, y + h * 1.25, x - step * 0.34, y], k.px)[0], col)

## a palmette opening upward from (x, y)
static func palmette(k: VaseInk, at: Vector2, r: float, col: Color) -> void:
	for i in 7:
		var a := deg_to_rad(-90.0 + (i - 3) * 27.0)
		var l := r * (1.0 - absf(i - 3) * 0.09)
		var d := Vector2.from_angle(a)
		var s := d.orthogonal()
		k.fill(VaseInk.smooth(PackedVector2Array([at + d * r * 0.20, at + d * l * 0.7 + s * r * 0.10, at + d * l, at + d * l * 0.7 - s * r * 0.10]), true, k.px), col)
	k.dot(at, r * 0.14, col)
	for s in [-1.0, 1.0]:
		k.stroke(VaseInk.smooth(PackedVector2Array([at + Vector2(0, r * 0.2), at + Vector2(s * r * 0.5, r * 0.34), at + Vector2(s * r * 0.86, r * 0.08), at + Vector2(s * r * 0.62, -r * 0.10), at + Vector2(s * r * 0.5, r * 0.08)]), false, k.px), col, r * 0.07, 0.3)
