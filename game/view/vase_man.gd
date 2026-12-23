class_name VaseMan
extends RefCounted
## The men of the opening: heads in profile, bodies, arms, and the parts a face needs to turn, talk and look.
## The head uses the same measure as view/portraits.gd (a box of 200, facing right), drawn finer for the big screen.
## A man is described by a dictionary: hair short|curls|long|bald|king, beard 0 none 1 short 2 full 3 pointed,
## grey, band (a fillet's colour), scar, dress chiton|linen|cloak, cloak (its colour), heavy (a thick neck).

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W

const NECK := Vector2(98, 140)          ## where the head sits on the neck
const HINGE := Vector2(98, 116)         ## the hinge of the jaw
const EYE := Vector2(127.5, 85)

const MARSHALS := {
	"ptolemy": {"hair": "curls", "beard": 1, "dress": "linen", "cloak": "#6a2a4c"},
	"perdiccas": {"hair": "short", "beard": 3, "dress": "cloak", "cloak": "#6a2a4c", "heavy": 1, "band": "#6a2a4c"},
	"krateros": {"hair": "long", "beard": 2, "dress": "cloak", "cloak": "#8a4a22"},
	"leonnatos": {"hair": "long", "beard": 0, "dress": "chiton", "band": "#efe2c6"},
	"peukestas": {"hair": "curls", "beard": 2, "dress": "linen", "scar": 1},
	"lysimachos": {"hair": "short", "beard": 1, "dress": "linen", "scar": 1, "heavy": 1},
	"eumenes": {"hair": "bald", "beard": 1, "dress": "chiton"},
	"seleukos": {"hair": "short", "beard": 0, "dress": "linen", "heavy": 1},
}

# ------------------------------------------------------------------ the head in profile

const SKULL := "M 97 128 C 86 124 77 114 73.6 100 C 70 90 69 82 70 74 C 73 47 99 34 119 41 C 129 45 132 55 132.8 65 C 133 71 133.8 75 135.4 79 L 145 101.4 C 146.6 105 144.6 107.8 141.4 108.6 C 139.6 109.2 138.8 110.6 139.2 113 C 141.2 115 142.4 116.4 141.8 118.4 C 141 120.2 138.4 120.6 135 121 L 126 126 C 118 132 104 134 97 128 Z"
const SKULL_LINE := "M 97 128 C 86 124 77 114 73.6 100 C 70 90 69 82 70 74 C 73 47 99 34 119 41 C 129 45 132 55 132.8 65 C 133 71 133.8 75 135.4 79 L 145 101.4 C 146.6 105 144.6 107.8 141.4 108.6 C 139.6 109.2 138.8 110.6 139.2 113 C 141.2 115 142.4 116.4 141.8 118.4 C 141 120.2 138.4 120.6 135 121"
const JAW := "M 135 120.4 C 138.4 121.6 140.4 123 139.6 125.6 C 138.8 128 136 128.8 136.2 131 C 138.2 134 139.4 138 137.2 142 C 134.4 147 127.6 147.4 121 145.4 C 111 142 101.6 137 95.6 126 L 95 106 L 118 104 Z"
const JAW_LINE := "M 136 120.8 C 138.4 121.6 140.4 123 139.6 125.6 C 138.8 128 136 128.8 136.2 131 C 138.2 134 139.4 138 137.2 142 C 134.4 147 127.6 147.4 121 145.4 C 111 142 101.6 137 96.6 127"

## everything under the mouth, on its own so a man can talk. Its turning point is HINGE
static func jaw(k: VaseInk, m: Dictionary) -> void:
	var grey: bool = m.has("grey")
	k.line(JAW_LINE, 3.4, K, 0.2)
	k.shape(JAW, T)
	# the under lip and the chin
	k.line("M 131.4 127.4 C 133.4 129 135.4 129 136.6 128.6", 1.0)
	match int(m.get("beard", 0)):
		0: k.line("M 129 138 C 131 136.6 133.4 136.6 135 138", 0.9)
		1: _beard(k, "M 95 104 C 97.6 113 103 121 111 124 C 118 126.6 124 125 128.6 125.4 C 131 128 131.4 130.4 134.6 131.2 C 138.6 133.6 141 139 138.4 144.4 C 134.6 150.6 126.6 150.6 119.6 148 C 108.6 144 98.6 137 94 124 Z", grey, 9.0)
		2: _beard(k, "M 94 100 C 96.6 112 103 120.4 111 123.4 C 118 126 124 124.4 128.6 125 C 131 128 131.4 130.4 134.6 131 C 142 135 145.6 146 142 157 C 139 166 132 171.6 126 172 C 112 168 98 150 93 128 Z", grey, 15.0)
		3: _beard(k, "M 95 106 C 98 114 104 121.4 111 124.4 C 118 127 124 125 128.6 125.4 C 131 128 131.4 130.4 134.6 131.2 C 141 134 145.6 142 148 154 C 140 156.6 130 154.4 121 149.4 C 109 143 99 136 95 124 Z", grey, 11.0)

static func _beard(k: VaseInk, d: String, grey: bool, length: float) -> void:
	var line := T if not grey else DIL
	for p in VaseInk.path(d, k.px):
		k.loop(p, T if not grey else K, 1.5)
		k.fill(p, K if not grey else W)
		# strands, following the jaw round and curling at the ends
		for row in 3:
			for i in 9:
				var a := Vector2(99.5 + i * 4.2 + row * 1.2, 113.0 + i * 1.6 + row * (4.6 + length * 0.34) + (0.0 if i < 5 else (i - 4) * 0.7))
				var dir := Vector2(0.30 + i * 0.03, 1.0).normalized()
				var b := a + dir * (length * 0.62)
				var q := PackedVector2Array([a, a.lerp(b, 0.4) + dir.orthogonal() * -0.9, a.lerp(b, 0.75) + dir.orthogonal() * 0.7, b + dir.orthogonal() * -0.8])
				if not Geometry2D.is_point_in_polygon(b + dir * 1.4, p) or not Geometry2D.is_point_in_polygon(a - dir * 1.0, p): continue
				k.stroke(VaseInk.smooth(q, false, k.px), Color(line, 0.8), 0.95, 0.6)

## the head without the jaw. `eye` false leaves the pupil out, for a man who looks about
static func head(k: VaseInk, m: Dictionary, eye := true) -> void:
	var grey: bool = m.has("grey")
	k.line(SKULL_LINE, 3.2, K, 0.0)
	k.shape(SKULL, T)
	# shade under the cheekbone and behind the jaw, in thin wash
	k.line("M 116 98 C 114 106 111 112 106 117", 4.5, Color(DIL, 0.22), 0.9)
	# the eye: the ball a little lighter, two lids, the fold above, the brow
	k.shape("M 117.6 87.6 C 120.4 81 127 79 133.4 82.6 L 131.8 88.4 C 128 90.8 122.6 91 117.6 87.6 Z", T3)
	if eye: pupil(k, Vector2.ZERO)
	k.line("M 116 88.4 C 119.4 80.4 127 78 134 82.4", 2.1, K, 0.45)
	k.line("M 118.4 88.8 C 122.6 91.6 128 91 131.8 88.4", 1.1)
	k.line("M 116.6 82.6 C 120.6 77 127 75.2 132.6 77.6", 1.0)
	k.line("M 111.6 76.8 C 117.6 70.4 126 68.8 133 72.8", 2.3, K, 0.8)
	# nose
	k.line("M 137.4 99.6 C 135 102.6 135.4 107.4 139.6 108.4", 1.2)
	k.line("M 140.2 105.4 C 142 103.6 144 104.6 143.6 107", 1.3)
	# mouth: the line between the lips
	k.line("M 127.6 119.6 C 130.6 121.4 134 120 138.6 120.4", 1.6, K, 0.7)
	k.line("M 127.6 117.4 C 126.6 119 126.6 121 127.6 122.6", 0.9)
	# the crease from the nose, for a grown man
	if int(m.get("beard", 0)) > 0 or grey: k.line("M 133.6 105.6 C 130 109 127.6 112.6 126 116", 0.9)
	if grey or m.has("lined"):
		k.line("M 113 62 C 119 59.4 125 59.4 129.6 61", 0.9)
		k.line("M 113 66.6 C 119 64 125 64 130 65.6", 0.9)
		k.line("M 112.6 87 C 110.6 88.6 109.4 90 108.6 92", 0.8)
	if int(m.get("beard", 0)) > 0:
		# the moustache
		var mo := "M 138.6 111.4 C 134.6 111 129 113.4 124 122 C 128 121.8 133 119.4 139.6 117.6 C 140.4 115.6 139.6 113.4 138.6 111.4 Z"
		k.shape(mo, K if not grey else W)
		for i in 3: k.line("M %.1f %.1f q -4 1.6 -6.6 5.4" % [138.0 - i * 2.4, 113.4 + i * 1.1], 0.7, Color(T if not grey else DIL, 0.8))
	if m.has("scar"):
		k.line("M 113.6 90 C 117 96 119.6 101 120.6 108", 1.5, DIL, 0.4)
		for i in 3: k.line("M %.1f %.1f l 4.6 -2" % [113.4 + i * 2.2, 96.0 + i * 4.4], 1.0, DIL)
	_hair(k, m)

static func pupil(k: VaseInk, off: Vector2) -> void:
	k.dot(EYE + Vector2(1.6, -0.5) + off, 2.9, K, 3.4)

static func _ear(k: VaseInk) -> void:
	k.solid("M 91 86.6 C 94 82 101 82.4 102.4 88 C 103.4 93.4 100.6 96.4 99.4 100.4 C 98.4 104.6 95 106.4 92.6 103.4 C 90.6 100.6 92 97.4 91 93.6 C 90.2 91 90 88.6 91 86.6 Z", T, 1.8)
	k.line("M 93.4 89.4 C 96 86 100 87.4 99.6 91.4 C 99 95 96.4 95.4 96.6 98.6 C 96.6 100.4 95.4 101 94.6 100", 1.1)
	k.line("M 94 93.4 C 95.6 92 97.4 92.4 97 94.4", 0.9)

static func _hair(k: VaseInk, m: Dictionary) -> void:
	var grey: bool = m.has("grey")
	var col := K if not grey else W
	var rim := T if not grey else K
	var lit := T if not grey else DIL
	var style: String = m.get("hair", "short")
	var d := ""
	match style:
		"short": d = "M 124 50 C 114 47 107 52 102.6 58 C 99.6 64 98.6 72 98.4 80 C 95 83 90.6 86 90 92 C 89.6 100 89 108 85.6 114 C 76 106 70 92 67.4 80 C 66 60 80 40 100 35.6 C 112 33 124 37 129 44 C 129 47 127 49.6 124 50 Z"
		"curls": d = "M 128 54 C 122 51 116 54.6 110.6 56.4 C 106 60 103.6 66 102 73 C 101.4 78 99.6 82 95 84.6 C 91 88 90.6 97 90 104 C 89 112 88 118 84 121 C 74 116 67 100 65 86 C 62 66 72 42 94 33.6 C 108 29.6 126 32 134 44 C 134.6 49 132 53.6 128 54 Z"
		"long": d = "M 126 52 C 118 49 110 53 105.6 59 C 102 65 101.6 73 100 80 C 97 86 95.6 92 96 100 C 96.4 112 99 124 95 138 C 91 150 81 154 72 149 C 66 141 63 120 63 98 C 61.6 68 72 42 96 34.6 C 110 31 126 35 131 46 C 131 50 129 52.6 126 52 Z"
		"bald": d = "M 96 74 C 93 70 88 68.6 82 70 C 76 70.6 70.6 72.6 68.6 79 C 68 92 75 108 86 117 C 90 111 91 102 91 95 C 92 88 97 82 96 74 Z"
		"king": d = "M 122 58 C 116 58 110 61.6 106.6 68 C 103 76 101 82 98 88 C 95.6 96 97 106 97.6 116 C 98.4 128 96 139 88.6 145 C 78 149 69 141 66 128 C 61 108 61 84 66 67 C 72 46 90 33.6 108 32.6 C 116 28 126 27.6 131 32 C 136 31 140.6 35 139.6 41 C 139 47.6 133 50 129 55 C 127 57.6 124.6 58.4 122 58 Z"
	for p in VaseInk.path(d, k.px):
		k.loop(p, rim, 2.0)
		k.fill(p, col)
		match style:
			"short", "bald":
				# close-cropped: short strokes lying the way the hair grows, from the crown
				var c := Vector2(86, 58) if style == "short" else Vector2(100, 40)
				for r in 7:
					for i in 18:
						var a := TAU * (i + (r % 2) * 0.5) / 18.0
						var at := c + Vector2(cos(a), sin(a) * 1.0) * (7.0 + r * 8.4)
						var out := Vector2(cos(a + 0.5), sin(a + 0.5))
						if Geometry2D.is_point_in_polygon(at - out * 1.4, p) and Geometry2D.is_point_in_polygon(at + out * 6.6, p):
							k.stroke(VaseInk.smooth(PackedVector2Array([at, at + out * 2.6 + out.orthogonal() * 0.8, at + out * 5.4]), false, k.px), Color(lit, 0.85), 1.0, 0.6)
			"curls":
				for r in 9:
					for i in 26:
						var a := TAU * (i + (r % 2) * 0.5) / 26.0
						var at := Vector2(90, 72) + Vector2(cos(a), sin(a) * 1.16) * (4.0 + r * 6.4)
						if (i % 2 == 1 and r < 4) or (r < 2 and i % 4): continue
						if Geometry2D.is_point_in_polygon(at + Vector2(3.6, 0), p) and Geometry2D.is_point_in_polygon(at - Vector2(3.6, 0), p) and Geometry2D.is_point_in_polygon(at + Vector2(0, 3.4), p) and Geometry2D.is_point_in_polygon(at - Vector2(0, 3.4), p):
							_curl(k, at, 2.9, a, Color(lit, 0.95), 1.15)
			"long", "king":
				var strands := ["M 112 40 R 98 41 84 52 75 70 73 92 76 116", "M 118 44 R 104 47 92 58 84 74 82 96 84 122", "M 104 35.6 R 88 40 76 54 69 74 67.6 98 71 124",
					"M 117 50 R 106 54 98 64 93 78 90 92 91 112", "M 76 122 R 74 130 78 136 82 134", "M 84 124 R 83 132 87 137 91 133", "M 91 114 R 91 122 94 126 94 132"]
				for s: String in strands:
					for q in VaseInk.path(s, k.px): k.stroke(q, Color(lit, 0.9), 1.15, 0.7)
	if style == "king":
		# the lock swept up from the brow, the thing everyone remembered about his hair
		for s: String in ["M 121 55 R 124 47 130 42 136 41", "M 117 55 R 119 45 125 38 132 36", "M 112 58 R 113 47 118 39 125 33"]: k.line(s, 1.3, T, 0.7)
	if style != "bald": _brow_curls(k, style, lit, col)
	if style in ["short", "curls", "bald"] or style == "long": _ear(k)
	if m.has("band"):
		var bc := Color(str(m.band))
		var bd := "M 68 78 C 82 64 106 57 128 58" if style != "king" else "M 66 80 C 82 68 104 61 122 62"
		k.line(bd, 6.4, K, 0.0)
		k.line(bd, 4.4, bc, 0.0)
		for s: String in ["M 69 78 R 62 92 64 106 58 120", "M 70 78 R 68 94 72 108 68 124"]:
			k.line(s, 5.0, K, 0.0); k.line(s, 3.4, bc, 0.0)

static func _curl(k: VaseInk, at: Vector2, r: float, a: float, col: Color, w: float) -> void:
	var q := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		q.append(at + Vector2(cos(a + t * 5.0), sin(a + t * 5.0)) * r * (1.0 - t * 0.68))
	k.stroke(q, col, w, 0.5)

## the row of small raised curls where the hair meets the face
static func _brow_curls(k: VaseInk, style: String, lit: Color, col: Color) -> void:
	var d: String = {"short": "M 126 49 R 114 48 105 55 100 65 98.6 78", "curls": "M 129.6 53.6 R 119 52.6 109 57 104 66 101.6 77",
		"long": "M 128 51.6 R 117 50 107 57 102.6 67 100.6 79 97 92", "king": ""}.get(style, "")
	if d == "": return
	for p in VaseInk.path(d, k.px):
		var walked := 0.0
		for i in range(1, p.size()):
			walked += p[i].distance_to(p[i - 1])
			if walked > 5.0:
				walked = 0.0
				k.dot(p[i], 2.9, col)
				k.ring(p[i], 1.7, 1.0, lit)

# ------------------------------------------------------------------ the body, to the waist, facing right

## neck, shoulders and chest. The neck ends at NECK so the head can nod on it. The waist is at y 300
static func bust(k: VaseInk, m: Dictionary) -> void:
	var fat := 5.0 if m.has("heavy") else 0.0
	var dress: String = m.get("dress", "chiton")
	# the far shoulder, turned away
	k.shape("M 112 166 C 128 168 146 176 156 192 C 162 206 160 240 156 300 L 120 300 Z", T2)
	# neck
	k.shape("M %.1f 138 C %.1f 150 80 156 72 164 L 126 178 C 123 162 121 150 122.6 138 C 120 124 110 114 98 115 C 87 116 %.1f 126 %.1f 138 Z" % [80.5 - fat, 80.5 - fat, 80.5 - fat, 80.5 - fat], T)
	k.line("M 100 142 C 104 152 110 162 119 170", 1.3)
	k.line("M 122.4 148 C 121.6 156 122.6 164 125 170", 1.0)
	# the near side, chest forward
	var trunk := "M 74 160 C 58 166 46 178 43 198 C 42 228 50 262 54 302 L 142 302 C 146 270 152 232 146 206 C 142 188 134 176 122 170 C 106 174 88 170 74 160 Z"
	k.solid(trunk, T, 3.6)
	match dress:
		"linen":
			# a cuirass of glued linen: the shoulder piece tied down on the chest, a band of key pattern, the flaps
			k.line("M 74 163 C 90 174 110 176 124 172", 2.4, K, 0.2)
			k.solid("M 60 170 C 74 164 92 176 104 184 C 118 192 128 206 128 220 L 112 226 C 104 210 88 198 70 196 C 60 192 54 178 60 170 Z", T, 2.6)
			k.line("M 64 174 C 78 172 92 182 104 192 C 112 200 118 210 119 220", 1.0)
			k.ring(Vector2(119, 222), 3.4, 1.4, K)
			k.line("M 119 226 R 122 234 118 240 122 248", 1.2); k.line("M 121 226 R 128 232 126 238 131 244", 1.2)
			for y in [250.0, 266.0]: k.line("M 49 %.1f C 78 %.1f 118 %.1f 148 %.1f" % [y, y + 6, y + 5, y - 3], 2.0, K, 0.0)
			for i in 9:
				var x := 54.0 + i * 10.6
				var y := 257.0 + sin(i / 8.0 * PI) * 4.6
				k.line("M %.1f %.1f l 0 -4.6 l 6.4 0 l 0 6 l -3.4 0 l 0 -3" % [x, y + 3.4], 1.3, K, 0.0)
			for i in 9: k.line("M %.1f 272 L %.1f 302" % [55.0 + i * 11, 57.0 + i * 10.4], 1.5, K, 0.2)
			k.line("M 134 192 C 140 208 140 228 137 246", 1.1)
		"cloak":
			var cl := Color(str(m.get("cloak", "#6a2a4c")))
			for s: String in ["M 128 182 C 134 212 134 250 130 302", "M 136 190 C 142 214 142 256 138 302"]: k.line(s, 1.3)
			k.solid("M 74 158 C 54 164 40 178 37 202 C 34 236 38 268 42 302 L 122 302 C 126 262 124 226 118 196 C 114 184 116 178 122 172 C 106 176 88 170 74 158 Z", cl, 3.0)
			k.line("M 74 158 C 88 171 106 176 122 171.6 C 116 178 114 184 118 196 C 124 226 126 262 122 302", 2.6, T, 0.1)
			for s: String in ["M 116 190 C 98 206 80 214 58 212", "M 118 200 C 104 224 82 238 52 238", "M 120 218 C 108 246 84 264 50 266", "M 122 240 C 112 266 96 284 74 300"]: k.line(s, 1.5, Color("#c98a9a") if cl.r < 0.5 else T, 0.8)
			k.dot(Vector2(117, 184), 6.4, K); k.dot(Vector2(117, 184), 4.8, T3); k.ring(Vector2(117, 184), 2.4, 1.1, K)
		_:
			# a tunic of thin cloth, pinned along the shoulder
			k.line("M 74 163 C 90 178 112 180 126 173", 2.0, K, 0.3)
			for i in 9:
				var x := 60.0 + i * 9.6
				k.line("M %.1f %.1f C %.1f 206 %.1f 240 %.1f 302" % [x, 178.0 + absf(i - 4.5) * 1.4, x - 5, x + 4, x - 1], 1.2 if i % 2 else 1.9, K, 0.6)
			for i in 4: k.dot(Vector2(64 + i * 8, 169 + i * 2.6), 1.7, K)
			k.line("M 48 276 C 80 284 116 284 146 274", 3.0, K, 0.1)

## one straight limb with muscle, from (0,0) down to (0,len). Upper arm or forearm
static func limb(k: VaseInk, length: float, w0: float, w1: float, bulge: float, col := VaseInk.T) -> void:
	var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var h := lerpf(w0, w1, t) + bulge * sin(pow(t, 0.72) * PI)
		a.append(Vector2(-h, t * length)); b.append(Vector2(h * 0.92, t * length))
	b.reverse()
	var p := a.duplicate(); p.append_array(b)
	k.loop(p, K, 3.2)
	k.fill(p, col)
	k.dot(Vector2(0, 0), w0 * 0.98, col)

## Menon's helmet and the rest, held under an arm: its own middle at (0,0), about 90 across
static func helmet(k: VaseInk, kind: String, crest: Color) -> void:
	match kind:
		"phryg":
			k.solid("M -34 30 C -42 -4 -30 -34 -4 -44 C 14 -52 34 -50 44 -40 C 52 -32 46 -20 36 -24 C 28 -28 24 -20 30 -10 C 34 -2 34 6 32 12 L 10 12 C 2 14 -2 22 -2 34 Z", T, 3.4)
			k.solid("M -2 14 C 6 22 10 36 6 52 C -2 56 -10 50 -14 42 C -14 32 -10 22 -2 14 Z", T2, 2.6)
			k.line("M -30 10 C -14 -10 10 -20 32 -14", 1.6); k.line("M 8 12 L 38 15", 3.0)
			k.line("M -30 -18 C -16 -50 18 -66 50 -56", 9.0, K, 0.2)
			k.line("M -30 -18 C -16 -50 18 -66 50 -56", 6.6, crest, 0.3)
			for i in 8: k.line("M %.1f %.1f l 3 -7" % [-24.0 + i * 8.6, -26.0 - sin(i / 7.0 * 1.9) * 30.0], 1.0, K)
		"cor":
			k.solid("M -38 34 C -44 -10 -26 -40 4 -42 C 26 -42 38 -26 38 -6 L 42 22 L 32 40 L 24 22 L 18 6 L 8 8 L 6 40 C -8 46 -26 42 -38 34 Z", T, 3.4)
			k.line("M -36 6 C -14 -8 14 -10 36 -4", 1.6); k.line("M 8 10 C 14 4 22 2 32 4", 2.0)
			_crest(k, crest)
		"pilos":
			k.solid("M -36 28 C -34 -6 -16 -40 2 -52 C 20 -38 34 -6 36 26 C 14 36 -14 36 -36 28 Z", T, 3.4)
			k.line("M -35 18 C -12 27 14 27 35 17", 1.8)
			k.line("M -14 -20 C -10 -32 -4 -42 2 -48", 1.2)
		_:
			k.solid("M -36 28 C -42 -12 -22 -40 4 -40 C 26 -38 38 -22 36 4 L 12 4 C 2 8 -2 18 -2 30 Z", T, 3.4)
			k.solid("M 0 8 C 10 18 12 34 8 48 C 0 52 -8 46 -12 38 C -12 28 -8 16 0 8 Z", T2, 2.6)
			k.line("M -34 6 C -14 -4 12 -6 36 0", 1.6)
			_crest(k, crest)

static func _crest(k: VaseInk, col: Color) -> void:
	k.solid("M -44 10 C -56 -30 -26 -66 14 -62 C 30 -60 42 -52 48 -40 C 36 -48 18 -50 4 -44 C -16 -38 -30 -22 -32 8 Z", col, 2.6)
	for i in 8:
		var a := 3.35 + i * 0.27
		k.line("M %.1f %.1f L %.1f %.1f" % [cos(a) * 41 + 2, sin(a) * 45 - 4, cos(a) * 50 + 1, sin(a) * 54 - 4], 1.0, Color(K, 0.8))
