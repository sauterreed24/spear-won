class_name VaseEyes
extends RefCounted
## The two faces that look straight out of the opening: Perdiccas when he turns round, and the king.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const GOLD := VaseInk.GOLD
const PUR := VaseInk.PUR

const PER_EYE := Vector2(17.5, -215.0)      ## the eye we go into
const PER_PUPIL := 3.7

static func _both(k: VaseInk, f: Callable) -> void:
	var was := k.xf
	f.call()
	k.xf = was * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	f.call()
	k.xf = was

## Perdiccas full face, waist at (0,0), in the measure of VaseMan
static func perdiccas(k: VaseInk) -> void:
	k.solid("M -92 0 C -96 -60 -98 -104 -80 -120 C -62 -134 -40 -138 -26 -146 L 26 -146 C 40 -138 62 -134 80 -120 C 98 -104 96 -60 92 0 Z", PUR, 3.0)
	k.shape("M 20 -148 C 40 -138 66 -132 82 -118 C 98 -102 96 -60 92 0 L 44 0 C 50 -50 44 -100 20 -148 Z", T)
	for s: String in ["M 52 -124 C 62 -90 66 -44 62 0", "M 66 -122 C 80 -90 82 -44 78 0"]: k.line(s, 1.6)
	for s: String in ["M 26 -132 C 4 -112 -30 -106 -66 -112", "M 34 -114 C 6 -86 -36 -76 -82 -84", "M 42 -84 C 10 -52 -36 -40 -88 -48", "M 46 -44 C 20 -18 -20 -8 -60 -4"]: k.line(s, 1.6, Color("#c98a9a"), 0.8)
	k.dot(Vector2(33, -128), 6.6, K); k.dot(Vector2(33, -128), 5.0, T3); k.ring(Vector2(33, -128), 2.4, 1.1, K)
	k.solid("M -25 -180 C -24 -160 -26 -150 -32 -142 C -14 -128 14 -128 32 -142 C 26 -150 24 -160 25 -180 Z", T, 2.6)
	k.line("M -16 -158 C -12 -148 -6 -140 0 -136 C 6 -140 12 -148 16 -158", 1.3, K, 0.6)
	# hair behind, ears, then the face
	var hair := VaseInk.path("M -43 -206 C -50 -240 -36 -268 0 -270 C 36 -268 50 -240 43 -206 C 40 -196 36 -200 36 -214 L -36 -214 C -36 -200 -40 -196 -43 -206 Z", k.px)[0]
	k.loop(hair, T, 2.0); k.fill(hair, K)
	_both(k, func() -> void:
		k.solid("M 37 -222 C 45 -228 49 -218 46 -208 C 44 -198 40 -194 36 -198 Z", T, 1.8)
		k.line("M 40 -218 C 44 -219 44 -212 41 -206", 0.9))
	k.solid("M 0 -252 C 24 -252 38 -238 38 -214 C 38 -192 30 -172 18 -161 C 10 -154 -10 -154 -18 -161 C -30 -172 -38 -192 -38 -214 C -38 -238 -24 -252 0 -252 Z", T, 2.8)
	# hairline, in small raised curls
	for i in 13:
		var a := PI + (i + 0.5) / 13.0 * PI
		var c := Vector2(0, -222) + Vector2(cos(a) * 36.0, sin(a) * 29.0)
		k.dot(c, 5.4, K); k.ring(c, 2.7, 1.2, T)
	for r in 2:
		for i in 11:
			var a := PI + (i + 0.7) / 12.0 * PI
			var c := Vector2(0, -222) + Vector2(cos(a) * (39.0 + r * 4.0), sin(a) * (37.0 + r * 6.0))
			if not Geometry2D.is_point_in_polygon(c + Vector2(cos(a), sin(a)) * 6.4, hair): continue
			k.stroke(VaseInk.smooth(PackedVector2Array([c, c + Vector2(cos(a + 0.7), sin(a + 0.7)) * 3.0, c + Vector2(cos(a), sin(a)) * 5.4]), false, k.px), Color(T, 0.85), 1.0, 0.6)
	k.line("M -41 -226 C -28 -246 28 -246 41 -226", 6.2, K, 0.0); k.line("M -41 -226 C -28 -246 28 -246 41 -226", 4.4, Color("#8a3f68"), 0.0)
	# beard and moustache
	var b := VaseInk.path("M -37 -204 C -33 -190 -24 -185 -14 -184 C -8 -187 8 -187 14 -184 C 24 -185 33 -190 37 -204 C 38 -180 28 -160 14 -150 C 8 -143 4 -136 0 -132 C -4 -136 -8 -143 -14 -150 C -28 -160 -38 -180 -37 -204 Z", k.px)[0]
	k.loop(b, T, 1.4); k.fill(b, K)
	for i in 11:
		var x := -25.0 + i * 5.0
		for r in 3:
			var p := Vector2(x * (1.0 - r * 0.22), -178.0 + r * 11.0 - absf(x) * 0.32 + (3.0 if absf(x) < 6 else 0.0))
			k.stroke(VaseInk.smooth(PackedVector2Array([p, p + Vector2(0.8, 3), p + Vector2(-0.6, 6), p + Vector2(0.6, 9)]), false, k.px), Color(T, 0.8), 1.0, 0.6)
	k.shape("M -7.4 -178.6 C -4 -180.4 4 -180.4 7.4 -178.6 C 4 -174.6 -4 -174.6 -7.4 -178.6 Z", T); k.line("M -7.6 -178.6 C -3 -177.6 3 -177.6 7.6 -178.6", 1.3)
	_both(k, func() -> void:
		k.shape("M 0 -185 C 6 -187.6 14 -186 21 -177 C 14 -178.4 7 -180.4 0 -181.4 Z", K))
	# nose
	k.line("M 5.4 -222 C 6 -212 5 -204 8.4 -197.4 C 9.6 -193.4 7 -191.6 4.6 -192.4", 1.5, K, 0.5)
	k.line("M -8.4 -197.4 C -9.6 -193.4 -7 -191.6 -4.6 -192.4", 1.4, K, 0.5)
	k.line("M -4.4 -192.4 C -2 -190.4 2 -190.4 4.4 -192.4", 1.2)
	k.line("M 13 -190 C 17 -194 20 -196 21 -200", 0.9, K, 0.8); k.line("M -13 -190 C -17 -194 -20 -196 -21 -200", 0.9, K, 0.8)
	_both(k, func() -> void: per_eye(k))
	for s: String in ["M -15 -236.6 C -6 -239 6 -239 15 -236.6", "M -12 -232.6 C -5 -234.4 5 -234.4 12 -232.6"]: k.line(s, 0.9)

## one of his eyes, wide open. It has to stand being looked at from very near
static func per_eye(k: VaseInk) -> void:
	k.shape("M 7.6 -213.4 C 11 -221 22 -222.6 28.6 -213.6 C 23 -208.4 12.6 -208.2 7.6 -213.4 Z", W)
	k.dot(PER_EYE, 5.5, K); k.dot(PER_EYE, 5.05, DIL); k.dot(PER_EYE, PER_PUPIL, K)
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		k.stroke(PackedVector2Array([PER_EYE + d * 3.9, PER_EYE + d * 4.9]), Color(T3, 0.7), 0.16, 0.6)
	k.shape("M 6 -214 C 10 -224 24 -226 30 -214 L 28.8 -213.2 C 23 -221.4 11.4 -220.6 7.4 -213.2 Z", T)
	k.line("M 5.6 -212.2 C 9.6 -221.8 23 -223.6 30.6 -212.6", 1.9, K, 0.5)
	k.line("M 7.6 -213 C 12.6 -207.8 23 -208 28.6 -213.2", 1.0, K, 0.5)
	k.line("M 7 -217.6 C 11 -225.6 23 -227 30.4 -218", 0.9, K, 0.7)
	for i in 7:
		var f := i / 6.0
		var p := Vector2(9.6 + f * 18.6, -217.0 - sin(f * PI * 0.94 + 0.1) * 3.3)
		k.stroke(PackedVector2Array([p, p + Vector2(-0.8 + f * 2.2, -2.0)]), K, 0.42, 0.6)
	k.line("M 4.8 -224 C 11 -233.4 24 -234.6 33 -225", 3.0, K, 0.75)
	k.line("M 9 -204.6 C 14 -201.6 21 -201.8 26 -205", 0.8, K, 0.85)

# ------------------------------------------------------------------ the king, front on. (0,0) is between his eyes

const EYE := Vector2(400, 6)
const IRIS := 152.0

## upper and lower lid of the right-hand eye, `o` open. `amused` lifts the lower one a little at the outside
static func lid(o: float, amused := 0.0) -> Array[PackedVector2Array]:
	var a := Vector2(128, 62)
	var b := Vector2(712, 22)
	var up := PackedVector2Array(); var dn := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		var base := a.lerp(b, t)
		# the lower lid dips past the middle, the upper one is highest a little toward the nose
		var low := base + Vector2(0, 112.0 * pow(sin(pow(t, 1.12) * PI), 0.86) - amused * 26.0 * pow(sin(pow(t, 1.9) * PI), 1.4))
		var high := base + Vector2(0, -178.0 * pow(sin(pow(t, 0.80) * PI), 0.74))
		up.append(low.lerp(high, o)); dn.append(low)
	return [up, dn]

## everything on his face that doesn't move. `fever` leaves the sweat on it
static func king_face(k: VaseInk, fever := true) -> void:
	# his hair spread on the pillow. There is no pillow: the black round him is the black of the other man's eye
	var hair := VaseInk.smooth(PackedVector2Array([Vector2(-1000, 1000), Vector2(-1240, 760), Vector2(-1180, 420), Vector2(-1330, 120), Vector2(-1230, -240), Vector2(-1280, -620), Vector2(-980, -900), Vector2(-700, -1120), Vector2(-260, -1130), Vector2(40, -1240), Vector2(420, -1140), Vector2(800, -1080), Vector2(1060, -850), Vector2(1290, -560), Vector2(1230, -200), Vector2(1340, 140), Vector2(1190, 460), Vector2(1240, 780), Vector2(980, 1000)]), true, k.px)
	k.loop(hair, T, 16.0); k.fill(hair, K)
	k.solid("M 0 -640 C 520 -640 900 -460 900 60 C 900 640 760 1120 420 1420 C 220 1580 -220 1580 -420 1420 C -760 1120 -900 640 -900 60 C -900 -460 -520 -640 0 -640 Z", T, 24.0)
	# locks over the brow, parted off centre and swept up from it
	for q: Array in [[60, -1, 1.0], [-20, -1, 0.86], [180, 1, 1.0], [300, 1, 0.9], [-200, -1, 0.9], [430, 1, 0.94], [-370, -1, 0.94], [570, 1, 1.0], [-540, -1, 1.02], [700, 1, 1.05], [-690, -1, 1.05], [810, 1, 0.9], [-810, -1, 0.9]]:
		var x := float(q[0]); var s := float(q[1]); var z := float(q[2])
		var y := -640.0 + 330.0 * pow(absf(x) / 860.0, 2.4)
		var p := VaseInk.path("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f Z" % [x - 70 * s, y - 150, x + 10 * s, y - 40, x + 60 * s, y + 90 * z, x + 200 * s, y + 118 * z,
			x + 250 * s, y + 116 * z, x + 262 * s, y + 60 * z, x + 214 * s, y + 52 * z, x + 150 * s, y + 20, x + 150 * s, y - 90, x + 190 * s, y - 200], k.px)[0]
		k.loop(p, T, 8.0); k.fill(p, K)
		k.line("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f" % [x + 20 * s, y - 130, x + 50 * s, y - 20, x + 100 * s, y + 60 * z, x + 200 * s, y + 88 * z], 6.0, T, 0.8)
		k.line("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f" % [x + 90 * s, y - 150, x + 96 * s, y - 50, x + 130 * s, y + 20 * z, x + 190 * s, y + 66 * z], 5.0, T, 0.8)
	# locks down past the temples
	_both(k, func() -> void:
		for i in 7:
			var y := -520.0 + i * 220.0
			k.line("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f" % [960.0 + 20 * (i % 2), y, 1060.0, y + 60, 1120.0, y + 120, 1010.0 + 30 * (i % 3), y + 210], 10.0, T, 0.8))
	# brows: one long stroke each, with the hairs of it at the inner end
	_both(k, func() -> void:
		k.fill(VaseInk.path("M 120 -178 C 190 -262 330 -330 480 -322 C 620 -314 730 -262 800 -176 C 716 -232 612 -266 484 -270 C 350 -276 232 -226 150 -138 C 128 -140 116 -156 120 -178 Z", k.px)[0], K)
		for i in 9: k.line("M %.0f %.0f l %.0f -34" % [140.0 + i * 42, -172.0 - sin(i / 8.0 * 1.6) * 108.0, 18.0 + i * 3], 5.0, K, 0.8)
		# shadow in the socket and beside the nose, in thinned glaze
		k.line("M 96 -96 C 104 -10 96 90 74 190", 46.0, Color(DIL, 0.24), 0.9)
		k.line("M 190 -168 C 320 -236 520 -240 690 -120", 34.0, Color(DIL, 0.18), 0.9)
		k.line("M 190 236 C 330 300 520 290 660 190", 24.0, Color(DIL, 0.20), 0.9))
	# nose
	k.line("M 98 -120 C 74 -30 92 120 108 250 C 124 330 176 380 168 440 C 162 480 126 492 96 476", 11.0, K, 0.7)
	k.line("M -98 -120 C -84 -60 -84 -10 -88 30", 8.0, K, 0.8)
	k.line("M -150 372 C -178 410 -172 470 -132 484 C -118 488 -104 484 -96 476", 10.0, K, 0.6)
	k.line("M -84 470 C -48 512 48 512 84 470", 9.0, K, 0.6)
	k.line("M -20 60 C -26 180 -22 290 -30 380", 30.0, Color(T3, 0.7), 0.9)
	k.dot(Vector2(-92, 462), 26.0, K, 13.0); k.dot(Vector2(92, 462), 26.0, K, 13.0)
	# mouth and chin, seen only from far off
	k.line("M -290 850 C -160 800 -60 826 0 846 C 60 826 160 800 290 850", 18.0, K, 0.7)
	k.line("M -250 862 C -90 896 90 896 250 862", 22.0, K, 0.6); k.line("M -150 980 C -60 1010 60 1010 150 980", 13.0, K, 0.8)
	k.line("M -110 1290 C -40 1320 40 1320 110 1290", 12.0, K, 0.8)
	k.line("M -40 560 L -46 740 M 40 560 L 46 740", 9.0, Color(K, 0.7), 0.8)
	# three days without sleep, and sweat
	_both(k, func() -> void:
		k.line("M 176 196 C 280 262 420 276 560 226", 7.0, K, 0.85)
		k.line("M 210 236 C 300 290 420 304 520 274", 5.0, Color(K, 0.8), 0.9))
	for q: Array in [] if not fever else [[-560, -396, 1.0], [250, -420, 0.8], [-770, 170, 1.0], [812, 60, 0.9], [-300, 372, 0.7]]:
		var p := Vector2(q[0], q[1]); var z := float(q[2])
		k.shape("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f Z" % [p.x, p.y - 34 * z, p.x + 8 * z, p.y - 8 * z, p.x + 15 * z, p.y + 2 * z, p.x, p.y + 16 * z, p.x - 15 * z, p.y + 2 * z, p.x - 8 * z, p.y - 8 * z, p.x, p.y - 34 * z], W)

static func white(k: VaseInk) -> void:
	k.fill(VaseInk.path("M 124 62 C 170 -250 610 -260 716 22 C 620 230 220 230 124 62 Z", k.px)[0], VaseInk.PURE)
static func iris(k: VaseInk) -> void:
	k.dot(Vector2.ZERO, IRIS + 7.0, K); k.dot(Vector2.ZERO, IRIS, GOLD)
	k.ring(Vector2.ZERO, IRIS - 14.0, 2.6, Color(K, 0.85))
	for i in 60:
		var d := Vector2.from_angle(TAU * i / 60.0)
		k.stroke(PackedVector2Array([d * (IRIS - 18.0), d * (IRIS - (44.0 if i % 2 else 62.0))]), K, 2.6, 0.75)
static func pupil(k: VaseInk) -> void: k.dot(Vector2.ZERO, 100.0, K)

## the skin round one eye, its lids and lashes, over the iris. Redrawn while they move
static func lids(k: VaseInk, o: float, amused := 0.0) -> void:
	var l := lid(o, amused)
	var up := l[0]; var dn := l[1]
	var over := PackedVector2Array(up)
	var top := PackedVector2Array(); var bot := PackedVector2Array()
	for i in 21:
		var t := 1.0 - i / 20.0
		top.append(Vector2(lerpf(96, 744, t), 44 - 236.0 * pow(sin(pow(t, 0.90) * PI), 0.46)))
		bot.append(Vector2(lerpf(96, 744, t), 44 + 176.0 * pow(sin(pow(t, 1.1) * PI), 0.62)))
	over.append_array(top)
	k.fill(over, T)
	var under := PackedVector2Array(dn)
	under.append_array(bot)
	k.fill(under, T)
	# the lid's own thickness, and the wet edge of the lower one
	if o < 0.98:
		var sh := PackedVector2Array()
		for i in range(3, 38): sh.append(up[i] + Vector2(0, -34.0 - 10.0 * (1.0 - o)))
		k.stroke(sh, Color(DIL, 0.30 * (1.0 - o)), 44.0, 0.9)
	k.stroke(up, K, 19.0, 0.62, 0.30)
	k.stroke(dn, K, 9.0, 0.7, 0.35)
	# the corner by the nose
	k.stroke(VaseInk.smooth(PackedVector2Array([up[0] + Vector2(-34, 20), up[0] + Vector2(-8, 0), up[2] + Vector2(2, -6)]), false, k.px), K, 9.0, 0.7)
	if o > 0.2: k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(150, 40), Vector2(170, 62), Vector2(156, 78)]), false, k.px), Color(DIL, 0.7), 3.0, 0.6)
	# the fold over the lid
	var fold := PackedVector2Array()
	for i in range(2, 41): fold.append(Vector2(lerpf(108, 744, i / 40.0), 26 - 226.0 * pow(sin(pow(i / 40.0, 0.80) * PI), 0.70)) + Vector2(0, 26.0 * (1.0 - o)))
	k.stroke(fold, K, 7.0, 0.8, 0.5)
	# lashes, thick and few
	for i in 11:
		var f := 0.18 + i * 0.078
		var p := up[int(f * 40)]
		var lean := (f - 0.42) * 60.0
		var len := 34.0 + 22.0 * f
		var dir := Vector2(lean, lerpf(len * 0.75, -len, smoothstep(0.1, 0.8, o)))
		k.stroke(VaseInk.smooth(PackedVector2Array([p, p + dir * 0.55 + Vector2(-3, 0), p + dir + Vector2(lean * 0.25, 0)]), false, k.px), K, 7.5, 0.0, 0.95)
	if o > 0.5:
		for i in 8:
			var p := dn[int((0.34 + i * 0.072) * 40)]
			k.stroke(PackedVector2Array([p, p + Vector2((i - 2.5) * 4.0, 21.0)]), K, 4.0, 0.0, 0.95)

## the lines at the outer corner of his eye. One of them bends when he is amused
static func corner(k: VaseInk, amused: float) -> void:
	var a := amused
	k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(738, 34), Vector2(790, 40 - 16 * a), Vector2(852, 62 - 62 * a)]), false, k.px), K, 8.0, 0.4, 0.9)
	k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(742, 6), Vector2(792, -14 - 6 * a), Vector2(842, -52 - 16 * a)]), false, k.px), K, 5.5, 0.5, 0.9)
	if a > 0.02: k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(724, 78), Vector2(772, 92 - 6 * a), Vector2(816, 104 - 34 * a)]), false, k.px), Color(K, minf(a * 1.4, 1.0)), 5.0, 0.6, 0.9)
