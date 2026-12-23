class_name VaseHand
extends RefCounted
## Hands for the close-ups. A finger is a chain of three bones with flesh on it, so it can bend; a hand is a palm and
## five of them. All of it is drawn as one silhouette first and then lined, the way a vase painter does it.
## A right hand seen from the palm, wrist at the bottom, about 520 tall. Mirror it for the left, or for the back.

const K := VaseInk.K
const T := VaseInk.T
const DIL := VaseInk.DIL

## root on the palm, lengths of the bones, half the width at root, middle joint, last joint and tip
const FINGERS := [
	{"at": Vector2(-74, -206), "len": [92.0, 60.0, 48.0], "w": [25.0, 23.0, 20.0, 16.5]},
	{"at": Vector2(-22, -228), "len": [104.0, 70.0, 50.0], "w": [25.5, 24.0, 21.0, 17.0]},
	{"at": Vector2(30, -220), "len": [96.0, 65.0, 50.0], "w": [24.5, 22.5, 20.0, 16.0]},
	{"at": Vector2(76, -188), "len": [70.0, 46.0, 42.0], "w": [21.5, 19.5, 17.0, 14.0]}]
const THUMB := {"at": Vector2(-82, -84), "len": [78.0, 66.0, 56.0], "w": [38.0, 28.0, 26.0, 20.0]}

const PALM := "M -62 6 C -76 -14 -104 -46 -112 -88 C -114 -124 -102 -168 -98 -206 C -94 -224 -84 -230 -74 -230 C -56 -240 -36 -250 -22 -250 C -4 -250 14 -246 30 -240 C 48 -234 64 -220 76 -208 C 92 -200 99 -190 99 -172 C 104 -120 100 -60 66 6 Z"

## a finger's flesh, from its root out: [the outline, the joints, the direction of each bone]
static func finger(root: Vector2, ang: Array, len_: Array, w: Array, px := 1.0, tip := 1.0) -> Array:
	var j := PackedVector2Array([root])
	var d: Array[Vector2] = []
	for i in len_.size():
		var v := Vector2.from_angle(deg_to_rad(float(ang[i]) - 90.0))
		d.append(v); j.append(j[-1] + v * float(len_[i]))
	# along the middle, the bends softened
	var mid := PackedVector2Array(); var half := PackedFloat32Array()
	var steps := 8
	for i in len_.size():
		for s in steps:
			var t := float(s) / steps
			mid.append(j[i].lerp(j[i + 1], t))
			# a joint is a little thicker than the bone between two of them, and the last bone ends in a pad
			half.append(lerpf(float(w[i]), float(w[i + 1]), t) * (1.0 - 0.085 * sin(t * PI) if i < len_.size() - 1 else 1.0 + 0.07 * sin(t * PI)))
	mid.append(j[-1])
	var soft := mid.duplicate()
	for i in range(1, mid.size() - 1):
		var r0 := mini(3, mini(i, mid.size() - 1 - i))
		var sum := Vector2.ZERO
		for q in range(-r0, r0 + 1): sum += mid[i + q]
		soft[i] = sum / (r0 * 2 + 1)
	var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in half.size():
		var n := (soft[i + 1] - soft[maxi(i - 1, 0)]).normalized()
		var side := Vector2(n.y, -n.x) * half[i]
		a.append(soft[i] + side); b.append(soft[i] - side)
	var e := j[-1]
	var dl := d[-1]
	var sd := Vector2(dl.y, -dl.x)
	var r := float(w[-1])
	for s in range(0, 23):
		var q := PI * s / 22.0
		a.append(e + sd * cos(q) * r + dl * sin(q) * r * 0.92 * tip)
	b.reverse()
	a.append_array(b)
	return [a, j, d]

## a whole hand. `pose` = {"f": [[angles], ...four], "thumb": [angles], "len": how foreshortened each bone is (optional)}
## back true draws the back of it, with nails and knuckles
static func hand(k: VaseInk, pose: Dictionary, back := false, col := VaseInk.T, wrist := 120.0, thick := 1.0) -> Dictionary:
	var parts: Array[PackedVector2Array] = []
	var bones := []
	for i in 4:
		var f: Dictionary = FINGERS[i]
		var short: Array = pose.get("len", [[1, 1, 1], [1, 1, 1], [1, 1, 1], [1, 1, 1]])[i]
		var ln := []
		for q in 3: ln.append(float(f.len[q]) * float(short[q]))
		var r := finger(f.at, pose.f[i], ln, (f.w as Array).map(func(x: float) -> float: return x * thick), k.px)
		parts.append(r[0]); bones.append(r)
	var tl: Array = pose.get("tlen", [1, 1, 1])
	var th := finger(THUMB.at, pose.thumb, [THUMB.len[0] * tl[0], THUMB.len[1] * tl[1], THUMB.len[2] * tl[2]], (THUMB.w as Array).map(func(x: float) -> float: return x * thick), k.px)
	var all: Array[PackedVector2Array] = [VaseInk.path(PALM, k.px)[0]]
	if wrist > 0.0: all.append(VaseInk.path("M -62 -14 C -58 30 -60 %.1f -66 %.1f L 72 %.1f C 66 %.1f 62 30 66 -14 Z" % [wrist * 0.6, wrist, wrist, wrist * 0.6], k.px)[0])
	all.append(th[0])
	for p in parts: all.append(p)
	var skin := VaseInk.melt(all, 5.0)
	k.loop(skin, K, 7.0)
	k.fill(skin, col)
	# where one finger lies over the next, its edge shows
	for i in [2, 1, 0]:
		if Geometry2D.intersect_polygons(parts[i], parts[i + 1]).is_empty(): continue
		k.stroke(parts[i].slice(8, 32), K, 3.4, 0.6)
		var over := Geometry2D.intersect_polygons(parts[i], parts[i + 1])
		for o: PackedVector2Array in over: if VaseInk._area(o) > 40.0: k.fill(o, col)
	return {"f": bones, "thumb": th}

## the creases of the palm: Ptolemy's, the same whenever we see them
static func creases(k: VaseInk, h: Dictionary) -> void:
	k.line("M -96 -150 C -70 -160 -40 -146 -22 -112 C -10 -86 -12 -44 -26 -2", 4.2, K, 0.7)          # life
	k.line("M -97 -156 C -60 -160 -20 -148 20 -118 C 40 -104 56 -90 66 -76", 3.8, K, 0.8)               # head
	k.line("M 96 -146 C 70 -146 40 -152 14 -170 C -4 -182 -24 -196 -34 -212", 3.8, K, 0.8)              # heart
	k.line("M 4 -20 C 8 -70 2 -120 -8 -176", 2.0, K, 0.9)                                               # fate
	k.line("M 40 -34 C 46 -60 50 -84 52 -100", 1.6, K, 0.9)
	k.line("M 90 -128 C 84 -124 78 -124 72 -128", 1.6, K, 0.8); k.line("M 93 -118 C 86 -113 80 -112 74 -115", 1.4, K, 0.8)
	for i in 4: k.line("M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f" % [-92 + i * 8, -96 + i * 14, -80 + i * 7, -92 + i * 12, -66 + i * 6, -86 + i * 9, -52 + i * 4, -88 + i * 10], 1.3, Color(K, 0.8), 0.9)
	k.line("M 84 -96 C 74 -90 66 -80 60 -64", 1.3, Color(K, 0.8), 0.9); k.line("M 80 -70 C 72 -62 66 -52 60 -38", 1.3, Color(K, 0.8), 0.9)
	k.line("M -12 -206 C -10 -196 -4 -192 4 -194", 1.3, Color(K, 0.8), 0.8); k.line("M 40 -198 C 44 -188 50 -184 58 -186", 1.3, Color(K, 0.8), 0.8)
	k.line("M -62 -204 C -58 -196 -52 -192 -44 -194", 1.3, Color(K, 0.8), 0.8)
	# the wrist
	k.line("M -56 14 C -24 24 28 24 60 12", 2.8, K, 0.7); k.line("M -54 26 C -22 35 28 34 58 25", 1.8, K, 0.8)
	k.line("M -6 40 C -8 62 -8 84 -6 110", 1.8, Color(K, 0.8), 0.9); k.line("M 8 40 C 10 62 10 84 8 110", 1.4, Color(K, 0.8), 0.9)
	finger_lines(k, h, false)
	# the heel of the thumb in wash
	k.line("M -70 -22 C -36 -30 -22 -66 -26 -106", 13.0, Color(DIL, 0.2), 0.9)
	k.line("M 78 -30 C 86 -70 88 -110 84 -140", 12.0, Color(DIL, 0.17), 0.9)

## the folds at the joints; on the back, knuckles and nails
static func finger_lines(k: VaseInk, h: Dictionary, back: bool) -> void:
	var all: Array = h.f + [h.thumb]
	for n in all.size():
		var j: PackedVector2Array = all[n][1]
		var d: Array[Vector2] = all[n][2]
		var ws: Array = FINGERS[n].w if n < 4 else THUMB.w
		for i in range(1 if n < 4 or back else 2, 3):
			if n == 4 and i == 1: continue
			var u := (d[i - 1] + d[i]).normalized()
			var s := Vector2(-u.y, u.x) * float(ws[i])
			var at := j[i]
			if not back:
				_bow(k, at - s * 0.84, at + s * 0.84, u * -4.0, 2.4)
				if i == 1: _bow(k, at - s * 0.7 + u * 7.0, at + s * 0.7 + u * 7.0, u * -3.0, 1.5)
			else:
				_bow(k, at - s * 0.6 - u * 4.0, at + s * 0.6 - u * 4.0, u * -7.0, 1.8)
				_bow(k, at - s * 0.55 + u * 4.0, at + s * 0.55 + u * 4.0, u * 6.0, 1.5)
		if n < 4 and not back:
			var s0 := Vector2(-d[0].y, d[0].x) * float(ws[0])
			_bow(k, j[0] - s0 * 0.9 + d[0] * 16.0, j[0] + s0 * 0.9 + d[0] * 16.0, d[0] * -4.0, 2.6)
		if back and n < 4:
			# the knuckle, and the cord running back from it
			var at0: Vector2 = j[0] + d[0] * 2.0
			var s1 := Vector2(-d[0].y, d[0].x) * float(ws[0])
			_bow(k, at0 - s1 * 0.66, at0 + s1 * 0.6, d[0] * 13.0, 2.0)
			_bow(k, at0 - d[0] * 16.0, at0.lerp(Vector2(4, 0), 0.62), Vector2(3, 0), 1.7, Color(K, 0.75))
		if back: nail(k, j[3], d[2], float(ws[3]))
		else:
			# the pad of the fingertip
			var s2 := Vector2(-d[2].y, d[2].x) * float(ws[3])
			_bow(k, j[3] - s2 * 0.45 - d[2] * 8.0, j[3] + s2 * 0.45 - d[2] * 8.0, d[2] * 13.0, 1.0)

static func _bow(k: VaseInk, a: Vector2, b: Vector2, out: Vector2, w: float, col := K) -> void:
	k.stroke(VaseInk.smooth(PackedVector2Array([a, a.lerp(b, 0.5) + out, b]), false, k.px), col, w, 0.75)

## a nail at the end of a finger pointing along d
static func nail(k: VaseInk, at: Vector2, d: Vector2, r: float) -> void:
	var s := Vector2(-d.y, d.x)
	var p := VaseInk.smooth(PackedVector2Array([at - s * r * 0.60 - d * r * 0.5, at - s * r * 0.66 + d * r * 0.30, at + d * r * 0.86, at + s * r * 0.66 + d * r * 0.30, at + s * r * 0.60 - d * r * 0.5, at - d * r * 0.72]), true, k.px)
	k.loop(p, K, 2.4)
	k.fill(p, VaseInk.T3)
	k.stroke(VaseInk.smooth(PackedVector2Array([at - s * r * 0.46 - d * r * 0.18, at - d * r * 0.38, at + s * r * 0.46 - d * r * 0.18]), false, k.px), Color(K, 0.7), 1.1, 0.6)
	k.stroke(PackedVector2Array([at - s * r * 0.44 + d * r * 0.42, at + d * r * 0.70, at + s * r * 0.44 + d * r * 0.42]), VaseInk.W, 1.6, 0.6)

const OPEN := {"f": [[-9, -7, -5], [-1, -1, 1], [6, 5, 3], [16, 13, 10]], "thumb": [-52, -34, -22]}
const EASY := {"f": [[-6, -2, 2], [-1, 1, 3], [4, 3, 2], [11, 6, 2]], "thumb": [-40, -26, -16]}

# ------------------------------------------------------------------ a fist round something

## a right fist round a bar that stands upright through (0,0), seen from the side of the fingertips. The arm goes off
## to the right and down. About 230 tall. Draw the bar first, then this
static func grip(k: VaseInk, col := VaseInk.T, arm := 260.0) -> void:
	# the heel of the hand and the wrist, behind the fingers
	var heel := VaseInk.path("M 12 -108 C 52 -122 92 -104 106 -68 C 122 -40 130 -8 %.1f %.1f L %.1f %.1f C 92 96 60 112 30 104 C 14 60 8 -40 12 -108 Z" % [118.0 + arm * 0.72, arm * 0.60, 58.0 + arm * 0.66, 88.0 + arm * 0.72], k.px)[0]
	k.loop(heel, K, 7.0)
	k.fill(heel, col)
	k.line("M 74 -84 C 96 -60 104 -30 100 4", 1.6, K, 0.8)
	k.line("M 60 70 C 80 64 96 50 106 30", 2.0, K, 0.8)
	var rows := [[-78.0, 27.0, -66.0, 44.0], [-27.0, 28.0, -74.0, 50.0], [25.0, 26.5, -70.0, 44.0], [72.0, 22.0, -58.0, 34.0]]
	for i in [3, 2, 1, 0]:
		var y: float = rows[i][0]; var r: float = rows[i][1]; var x0: float = rows[i][2]; var x1: float = rows[i][3]
		# the middle bone comes round the front of the bar, the last one tucks in
		var p := VaseInk.smooth(PackedVector2Array([Vector2(x0 + 6, y - r * 0.92), Vector2(x0 + 40, y - r), Vector2(x1 - 16, y - r * 0.84 + 5), Vector2(x1 + 6, y - r * 0.2 + 7), Vector2(x1 - 6, y + r * 0.72 + 6), Vector2(x0 + 44, y + r * 1.0), Vector2(x0 + 6, y + r * 0.9), Vector2(x0 - 12, y)]), true, k.px)
		k.loop(p, K, 6.6)
		k.fill(p, col)
		_bow(k, Vector2(x0 + 52, y - r * 0.72), Vector2(x0 + 50, y + r * 0.76), Vector2(7, 0), 2.2)
		_bow(k, Vector2(x0 + 60, y - r * 0.5), Vector2(x0 + 58, y + r * 0.5), Vector2(6, 0), 1.3)
		_bow(k, Vector2(x0 + 8, y - r * 0.5), Vector2(x0 + 8, y + r * 0.5), Vector2(-7, 0), 1.4)
		nail(k, Vector2(x1 - 10, y + 4), Vector2(1, 0.16).normalized(), r * 0.72)
	# the thumb, over the first two fingers
	var t := finger(Vector2(84, -52), [-52.0, -74.0, -98.0], [50.0, 54.0, 42.0], [34.0, 27.0, 25.0, 19.0], k.px)
	k.loop(t[0], K, 6.6)
	k.fill(t[0], col)
	k.fill(VaseInk.path("M 62 -84 C 84 -96 108 -70 112 -40 L 100 0 L 66 -20 Z", k.px)[0], col)
	_bow(k, t[1][2] + Vector2(-4, -22), t[1][2] + Vector2(6, 20), Vector2(-6, 0), 2.0)
	_bow(k, t[1][2] + Vector2(4, -20), t[1][2] + Vector2(13, 18), Vector2(4, 0), 1.3)
	nail(k, t[1][3], t[2][2], 19.0)

## thumb and first finger holding something flat between their tips at (0,0). The arm goes up and to the right
static func pinch(k: VaseInk, col := VaseInk.T) -> void:
	var back_ := VaseInk.path("M 168 -40 C 160 -76 170 -100 190 -112 C 240 -150 330 -230 420 -330 L 560 -210 C 470 -110 380 -20 300 40 C 262 72 214 84 176 74 C 150 66 178 20 168 -40 Z", k.px)[0]
	# the three fingers not in use, folded behind
	for q: Array in [[Vector2(236, 52), [-152.0, -196.0, -238.0], [92.0, 60.0, 42.0], [27.0, 25.0, 22.0, 17.0]], [Vector2(218, 30), [-138.0, -178.0, -216.0], [104.0, 66.0, 46.0], [28.0, 26.0, 23.0, 18.0]], [Vector2(206, 0), [-122.0, -158.0, -192.0], [104.0, 70.0, 48.0], [28.0, 26.5, 23.0, 18.0]]]:
		var f := finger(q[0], q[1], q[2], q[3], k.px)
		k.loop(f[0], K, 6.6); k.fill(f[0], col)
		for i in [1, 2]:
			var u: Vector2 = (f[2][i - 1] + f[2][i]).normalized()
			var s: Vector2 = Vector2(-u.y, u.x) * float(q[3][i])
			_bow(k, f[1][i] - s * 0.8, f[1][i] - s * 0.1, u * -5.0, 1.8)
		nail(k, f[1][3], f[2][2], 17.0)
	k.loop(back_, K, 7.0)
	k.fill(back_, col)
	# the first finger comes over the top, the thumb from under
	var ix := finger(Vector2(150, -78), [-88.0, -122.0, -148.0], [84.0, 62.0, 38.0], [30.0, 26.0, 22.5, 17.0], k.px)
	var shift: Vector2 = Vector2(2, -15) - ix[1][3]
	ix = finger(Vector2(150, -78) + shift, [-88.0, -122.0, -148.0], [84.0, 62.0, 38.0], [30.0, 26.0, 22.5, 17.0], k.px)
	var th := finger(Vector2(170, 66), [-104.0, -76.0, -66.0], [70.0, 66.0, 44.0], [34.0, 30.0, 27.0, 20.0], k.px)
	shift = Vector2(6, 17) - th[1][3]
	th = finger(Vector2(170, 66) + shift, [-104.0, -76.0, -66.0], [70.0, 66.0, 44.0], [34.0, 30.0, 27.0, 20.0], k.px)
	for f: Array in [ix, th]:
		k.loop(f[0], K, 6.6)
		k.fill(f[0], col)
	for f: Array in [ix, th]:
		# grown into the hand at the root
		var r: Vector2 = f[1][0]
		var d: Vector2 = -f[2][0]
		var h := d.orthogonal() * (29.0 if f == ix else 33.0)
		k.fill(PackedVector2Array([r - d * 6.0 - h, r - d * 6.0 + h, r + d * 62.0 + h * 0.8, r + d * 62.0 - h * 0.8]), col)
	k.line("M 200 -96 C 214 -70 216 -40 206 -10", 1.7, K, 0.8)
	k.line("M 240 -80 C 280 -110 320 -150 356 -196", 1.7, Color(K, 0.75), 0.9)
	for f: Array in [ix, th]:
		for i in [1, 2]:
			var u: Vector2 = (f[2][i - 1] + f[2][i]).normalized()
			var s: Vector2 = Vector2(-u.y, u.x) * 26.0
			_bow(k, f[1][i] - s * 0.8, f[1][i] + s * 0.1, u * -5.0, 2.0)
			_bow(k, f[1][i] - s * 0.7 + u * 7.0, f[1][i] - s * 0.1 + u * 7.0, u * -3.0, 1.3)
	nail(k, ix[1][3] + Vector2(3, -7), ix[2][2].rotated(0.12), 12.0)
	nail(k, th[1][3] + Vector2(5, 7), th[2][2].rotated(-0.1), 14.0)
