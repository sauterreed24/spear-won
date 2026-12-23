class_name VaseSea
extends RefCounted
## The rest of the opening: his eyes from outside, the coin back, the ships, the throw and the title. Shots 8 to 12.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const PUR := VaseInk.PUR
const GOLD := VaseInk.GOLD

## THE EYES, FROM OUTSIDE
class Alive extends VaseShot:
	const DEEP := 132.0                  ## how much nearer we are at the end of the push
	var per: Array[Node2D] = []
	var king: Node2D
	var faces: Array[Node2D] = []
	var iris: Array[Node2D] = []
	var pupils: Array[Node2D] = []
	var lids_: Array = []
	var line_: VaseInk.Art2
	var _o := -1.0
	var _a := -1.0
	func steps() -> Array[Callable]:
		var o: Array[Callable] = []
		for i in 4:
			# the same face drawn finer and finer, for nearer and nearer
			o.append(func() -> void:
				var close: float = [1.0, 5.0, 22.0, 80.0][i]
				per.append(art(self, func(k: VaseInk) -> void:
					if i < 3: VaseEyes.perdiccas(k)
					else:
						k.fill(PackedVector2Array([Vector2(-2, -240), Vector2(36, -240), Vector2(36, -190), Vector2(-2, -190)]), T)
						VaseEyes.per_eye(k), Vector2.ZERO, 1.0, 0.0, 2.35 * close)))
		o.append(func() -> void: king = group(self))
		for i in 3: o.append(func() -> void: faces.append(art(king, VaseEyes.king_face, Vector2.ZERO, 1.0, 0.0, [0.03, 0.2, 1.0][i])))
		o.append(func() -> void:
			for s in 2:
				var side := group(king)
				side.scale = Vector2(-1 if s == 0 else 1, 1)
				art(side, VaseEyes.white)
				var ir := group(side, VaseEyes.EYE)
				art(ir, VaseEyes.iris)
				var pu := group(ir); art(pu, VaseEyes.pupil)
				iris.append(ir); pupils.append(pu)
				lids_.append(art(side, func(k: VaseInk) -> void: VaseEyes.lids(k, 0.0)))
				if s == 0: art(side, func(k: VaseInk) -> void: VaseEyes.corner(k, 0.0))
				else: line_ = art(side, func(k: VaseInk) -> void: VaseEyes.corner(k, 0.0)))
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 0.0; film.level = 0.5
		film.open = 1.0
		# in, at one speed, until it stops
		var k := u(t, 0.0, 3.0)
		var z := exp(log(DEEP) * k)
		var from := VaseBed.Woken.eye_at()
		var p := MID + (from - MID) * pow(1.0 - k, 1.6)
		var size := 2.35 * 1.10 * z
		for i in 4:
			per[i].visible = t < 3.0 and z >= 2.6 and i == (0 if z < 2.6 else 1 if z < 11.0 else 2 if z < 44.0 else 3)
			per[i].scale = Vector2.ONE * size
			per[i].position = p - VaseEyes.PER_EYE * size
		# it starts from the ring of men as we left them
		var room: VaseShot = film.shots[6]
		room.visible = z < 2.6
		if room.visible:
			if not room.ready_: room.make()
			room.at(10.0)
			room.scale = Vector2.ONE * z
			room.position = p - from * z
			film.open = 1.0
		var ks := z / DEEP * exp(log(0.10) * (1.0 - k))
		king.scale = Vector2.ONE * ks
		king.position = p + Vector2(0, 24) * ks
		king.visible = z > 2.6
		for i in 3: faces[i].visible = i == (0 if ks < 0.09 else 1 if ks < 0.5 else 2)
		# his eyes
		var o := out(t, 3.0, 3.26) * 1.04 - 0.04 * sm(t, 3.26, 3.5)
		var am := sm(t, 7.5, 8.7)
		if absf(o - _o) > 0.002 or absf(am - _a) > 0.004:
			_o = o; _a = am
			for s in 2:
				var ink := VaseInk.new(1.0 / film.sharp)
				VaseEyes.lids(ink, o, am if s == 1 else am * 0.25)
				lids_[s].take(ink)
			var ink2 := VaseInk.new(1.0 / film.sharp)
			VaseEyes.corner(ink2, am)
			line_.take(ink2)
		var close := sm(t, 5.3, 6.8)
		var look_ := sm(t, 6.8, 7.0) * 1.0
		for s in 2:
			pupils[s].scale = Vector2.ONE * lerpf(1.24, 0.62, close)
			# up to now he looked past us. The left one is mirrored
			iris[s].position = VaseEyes.EYE + Vector2((-20.0 if s else 20.0) * (1.0 - look_) , -9.0 * (1.0 - look_))

## the coin comes back
class Spat extends VaseShot:
	var head: Dictionary
	var palm: Node2D
	var fingers: VaseInk.Art2
	var coin: Node2D
	var sweat: Node2D
	var _c := -1.0
	const S := 5.4
	const LAY := Vector2(846, 690)
	static func plate() -> Transform2D: return Transform2D(Vector2(0.30, -0.56), Vector2(1.04, -0.02), Vector2(1010, 700))
	func steps() -> Array[Callable]:
		return [func() -> void:
				art(self, _pillow)
				head = man(self, {"hair": "king", "dress": "chiton", "band": "#efe2c6", "lined": 1}, Vector2(120, 1190), S, 0.30),
			func() -> void: palm = group(self); art(palm, _palm),
			func() -> void:
				coin = group(self)
				art(coin, func(k: VaseInk) -> void: VaseProps.coin(k), Vector2.ZERO, 1.0),
			func() -> void: fingers = art(self, func(k: VaseInk) -> void: _fingers(k, 0.0)),
			func() -> void: sweat = group(self); art(sweat, func(k: VaseInk) -> void: k.shape("M 0 -20 C 5 -6 9 0 8 8 C 7 16 -7 16 -8 8 C -9 0 -5 -6 0 -20 Z", W))]
	static func _pillow(k: VaseInk) -> void:
		k.solid("M -300 -200 C -60 -60 60 200 40 420 C 20 700 -100 900 -300 1000 Z", T2, 8.0)
		k.line("M -100 100 C -40 260 -40 480 -110 640", 5.0, K, 0.7)
	## Ptolemy's hand held out flat under the king's chin: the same palm and the same creases as before, seen along it
	static func _palm(k: VaseInk) -> void:
		var x := plate()
		var arm := VaseInk.smooth(PackedVector2Array([Vector2(1000, 662), Vector2(1140, 662), Vector2(1330, 650), Vector2(1700, 690), Vector2(1760, 900), Vector2(1330, 800), Vector2(1120, 756), Vector2(990, 740)]), true, k.px)
		var pl: PackedVector2Array = x * VaseInk.path(VaseHand.PALM, k.px)[0]
		var all := VaseInk.melt([pl, arm] as Array[PackedVector2Array], 26.0)
		k.loop(all, K, 9.0); k.fill(all, T)
		# the thickness of the hand under it
		k.stroke(VaseInk.smooth(PackedVector2Array([x * Vector2(-104, -190), x * Vector2(-124, -100), x * Vector2(-66, 4), Vector2(1330, 790)]), false, k.px), Color(DIL, 0.5), 20.0, 0.8)
		k.xf = x
		for s: Array in [["M -96 -150 C -70 -160 -40 -146 -22 -112 C -10 -86 -12 -44 -26 -2", 6.0], ["M -97 -156 C -60 -160 -20 -148 20 -118 C 40 -104 56 -90 66 -76", 5.4], ["M 96 -146 C 70 -146 40 -152 14 -170 C -4 -182 -24 -196 -34 -212", 5.4], ["M 4 -20 C 8 -70 2 -120 -8 -176", 3.0], ["M 40 -34 C 46 -60 50 -84 52 -100", 2.4], ["M -56 14 C -24 24 28 24 60 12", 4.0], ["M -54 30 C -22 39 28 38 58 29", 2.6]]: k.line(s[0], s[1], K, 0.75)
		for i in 4: k.line("M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f" % [-92 + i * 8, -96 + i * 14, -80 + i * 7, -92 + i * 12, -66 + i * 6, -86 + i * 9, -52 + i * 4, -88 + i * 10], 2.0, Color(K, 0.8), 0.9)
		k.xf = Transform2D.IDENTITY
	static func _fingers(k: VaseInk, c: float) -> void:
		var x := plate()
		for i in [3, 2, 1, 0]:
			# they go one after another, the little one first
			var q := smoothstep(0.0, 1.0, clampf(c * 1.5 - (3 - i) * 0.16, 0.0, 1.0))
			var f: Dictionary = VaseHand.FINGERS[i]
			var root: Vector2 = x * (f.at as Vector2)
			var ang := [lerpf(-90.0 + i * 2.0, -26.0 + i * 5.0, q), lerpf(-82.0 + i * 2.0, 84.0 + i * 4.0, q), lerpf(-70.0, 158.0, q)]
			var ln := (f.len as Array).map(func(v: float) -> float: return v * 1.04)
			var g := VaseHand.finger(root, ang, [ln[0] * lerpf(1.0, 0.86, q), ln[1], ln[2]], (f.w as Array).map(func(v: float) -> float: return v * 0.92), k.px)
			k.loop(g[0], K, 7.0); k.fill(g[0], T)
			# open into the palm at the root
			k.dot(root + Vector2(12, 0), float(f.w[0]) * 0.86, T)
			for j in [1, 2]:
				var uu: Vector2 = (g[2][j - 1] + g[2][j]).normalized()
				var s := Vector2(-uu.y, uu.x) * float(f.w[j])
				VaseHand._bow(k, g[1][j] + s * 0.05, g[1][j] + s * 0.88, uu * -5.0, 2.6)
				VaseHand._bow(k, g[1][j] - s * 0.7 + uu * 3.0, g[1][j] - s * 0.1 + uu * 3.0, uu * -4.0, 1.7 * q + 0.2)
			if q > 0.5: VaseHand.nail(k, g[1][3], g[2][2], float(f.w[3]) * (q - 0.5) * 2.0)
		var th := VaseHand.finger(x * Vector2(-84, -70), [lerpf(-98.0, -66.0, c), lerpf(-84.0, -40.0, c), lerpf(-72.0, -14.0, c)], [84.0, 68.0, 54.0], [34.0, 28.0, 26.0, 19.0], k.px)
		k.loop(th[0], K, 7.0); k.fill(th[0], T)
		k.fill(x * VaseInk.path("M -104 -40 L -112 -96 L -40 -120 L -30 -30 Z", k.px)[0], T)
		VaseHand._bow(k, th[1][2] + Vector2(-6, -22), th[1][2] + Vector2(2, 16), Vector2(-7, 0), 2.4)
		VaseHand.nail(k, th[1][3] + Vector2(-2, -4), th[2][2], 15.0)
	func at(t: float) -> void:
		film.open = 1.0; film.level = 0.5; film.fever = 0.0; film.dull = 0.0
		var come := out(t, -0.6, 0.5)
		(head.all as Node2D).position = (head.pos as Vector2) + Vector2(-60, 30) * (1.0 - come) + Vector2(14, 8) * sm(t, 0.5, 0.95)
		(head.neck as Node2D).rotation = 0.02 + 0.06 * sm(t, 0.35, 0.9) - 0.05 * sm(t, 1.5, 2.6)
		(head.jaw as Node2D).rotation = 0.30 * (sm(t, 0.45, 0.85) - sm(t, 1.15, 1.6))
		look(head, Vector2(-0.4, 1.6) * (1.0 - sm(t, 2.6, 3.0)))
		var mouth: Vector2 = (head.neck as Node2D).get_global_transform() * (Vector2(139, 121) - VaseMan.NECK) if head.neck.is_inside_tree() else Vector2(700, 330)
		mouth = get_global_transform().affine_inverse() * mouth
		var out_ := sm(t, 0.62, 0.95)
		var fall := u(t, 0.95, 1.30)
		var p := mouth + Vector2(-34, -4).lerp(Vector2(42, 14), out_)
		p = p.lerp(LAY, fall) if fall > 0.0 else p
		if fall > 0.0: p.y = lerpf(mouth.y + 14, LAY.y, fall * fall)
		var hop := u(t, 1.30, 1.58)
		p.y -= sin(hop * PI) * 46.0
		p.x += -20.0 * (1.0 - hop) if fall >= 1.0 and hop < 1.0 else 0.0
		coin.position = p
		coin.visible = t > 0.55
		var turn_ := fall * 3.4 + hop * 2.75
		coin.scale = Vector2(0.86, lerpf(0.86, maxf(absf(cos(turn_)), 0.14) * 0.86, minf(fall * 6.0, 1.0))) if hop < 1.0 else Vector2(0.86, 0.46)
		coin.rotation = 0.3 if fall <= 0.0 else -0.12
		coin.z_index = -1 if out_ < 0.5 else 0
		var give := wob(t, 1.30, 4.0, 0.12) * 7.0
		palm.position = Vector2(0, give) + Vector2(80, 60) * (1.0 - come)
		fingers.position = palm.position
		var c := sm(t, 2.3, 4.0)
		if absf(c - _c) > 0.0015:
			_c = c
			var ink := VaseInk.new(1.0 / film.sharp)
			_fingers(ink, c)
			fingers.take(ink)
		# one drop, down the side of his jaw
		var s := sm(t, 0.9, 3.8)
		var a := (head.neck as Node2D)
		var way: PackedVector2Array = VaseInk.path("M 108 98 R 107 108 109 118 114 128 119 138 121 145", 0.2)[0]
		var i := clampi(int(s * (way.size() - 1)), 0, way.size() - 1)
		sweat.position = get_global_transform().affine_inverse() * (a.get_global_transform() * (way[i] - VaseMan.NECK)) if a.is_inside_tree() else Vector2.ZERO
		sweat.scale = Vector2(1, 1.2)
		if trail and absf(s - _s) > 0.002:
			_s = s
			var ink := VaseInk.new(1.0 / (S * film.sharp))
			if i > 1: ink.stroke(way.slice(0, i + 1), W, 1.5, 0.9, 0.0)
			trail.take(ink)
		if not trail:
			trail = VaseInk.Art2.new(); a.add_child(trail); trail.position = -VaseMan.NECK
	var trail: VaseInk.Art2
	var _s := -1.0

# ------------------------------------------------------------------ ships and sea

static func waves(k: VaseInk, x0: float, x1: float, y0: float, rows: int, gap: float, len_: float, col: Color, seed_: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	for r in rows:
		var x := x0 + rng.randf() * len_ * 2.0
		while x < x1:
			var y := y0 + r * gap + rng.randf_range(-gap, gap) * 0.18
			var l := len_ * rng.randf_range(0.8, 1.15)
			k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(x, y), Vector2(x + l * 0.25, y - l * 0.16), Vector2(x + l * 0.5, y), Vector2(x + l * 0.75, y - l * 0.16), Vector2(x + l, y)]), false, k.px), col, maxf(2.2, len_ * 0.05), 0.7)
			x += l * rng.randf_range(1.7, 2.6)

## a warship from the side, going right, its waterline at y 0, about 1000 long
static func ship(k: VaseInk, sail_col: Color) -> void:
	# sternpost curling over, hull, ram
	k.solid("M -470 -70 C -520 -130 -540 -210 -500 -270 C -480 -300 -440 -300 -436 -270 C -450 -276 -470 -262 -474 -236 C -480 -180 -450 -120 -400 -96 Z", T, 6.0)
	for i in 3: k.line("M %.0f %.0f C %.0f %.0f %.0f %.0f %.0f %.0f" % [-486 + i * 9, -250 + i * 12, -502 + i * 12, -200, -486 + i * 14, -140, -440 + i * 14, -96], 2.6, K, 0.6)
	k.solid("M -480 -104 C -300 -84 0 -78 260 -90 C 340 -94 392 -112 424 -150 C 440 -176 470 -178 474 -156 C 470 -120 450 -84 462 -48 L 560 -34 L 566 -20 L 556 -6 L 450 6 C 200 26 -300 26 -420 -6 C -470 -26 -500 -64 -480 -104 Z", T, 7.0)
	k.fill(VaseInk.path("M -440 -30 C -200 0 200 0 556 -22 L 556 -6 L 450 6 C 200 26 -300 26 -420 -6 Z", k.px)[0], K)
	k.stroke(VaseInk.path("M -440 -16 C -200 12 200 12 556 -14", k.px)[0], T, 3.0, 0.0)
	k.fill(VaseInk.path("M -476 -88 C -300 -66 0 -60 262 -72 C 340 -76 400 -92 436 -128 L 440 -112 C 400 -72 340 -56 262 -52 C 0 -42 -300 -48 -474 -70 Z", k.px)[0], sail_col)
	k.line("M -478 -89 C -300 -67 0 -61 262 -73 C 340 -77 400 -93 436 -130", 3.0, K, 0.0); k.line("M -476 -68 C -300 -47 0 -41 262 -51 C 340 -55 400 -71 442 -110", 3.0, K, 0.0)
	k.line("M 470 -40 L 560 -28", 3.0, K, 0.1); k.line("M 470 -22 L 562 -18", 3.0, K, 0.1)
	# her eye
	k.dot(Vector2(396, -58), 27, W, 17); k.line("M 366 -56 C 380 -82 414 -82 428 -58 C 414 -38 380 -38 366 -56 Z", 4.0, K, 0.0); k.dot(Vector2(398, -59), 10, K)
	for i in 15: k.dot(Vector2(-380 + i * 46, -34 + 6 * sin(i / 14.0 * PI)), 6.0, K)

static func oars(k: VaseInk) -> void:
	for i in 15:
		var x := -380.0 + i * 46
		k.stroke(PackedVector2Array([Vector2(x, 0), Vector2(x - 62, 92)]), K, 8.0, 0.0)
		k.stroke(PackedVector2Array([Vector2(x, 0), Vector2(x - 62, 92)]), T, 4.0, 0.0)
		k.fill(VaseInk.smooth(PackedVector2Array([Vector2(x - 56, 78), Vector2(x - 52, 100), Vector2(x - 76, 130), Vector2(x - 78, 106)]), true, k.px), T)

## upright, under way, and all of them out there watching him
class AtSea extends VaseShot:
	const FLEET := [   ## who, where, size, going left, which layer
		["eumenes", Vector2(330, 424), 0.34, false], ["seleukos", Vector2(1290, 428), 0.36, true],
		["lysimachos", Vector2(60, 486), 0.52, false], ["peukestas", Vector2(1570, 492), 0.55, true],
		["leonnatos", Vector2(270, 602), 0.80, false],
		["ptolemy", Vector2(1530, 620), 0.86, true], ["perdiccas", Vector2(-60, 772), 1.16, false]]
	var world: Node2D
	var sky: Node2D
	var sea: Array[Node2D] = []
	var ships: Array[Dictionary] = []
	var prow: Node2D
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void:
			world = group(self, MID)
			sky = Node2D.new(); world.add_child(sky)
			sky.draw.connect(_sky)]
		for i in FLEET.size():
			if i in [0, 2, 4, 6]: o.append(_water.bind(i / 2))
			o.append(_ship.bind(i))
		o.append(_bow)
		return o
	var _dawn := 0.0
	func _sky() -> void:
		# flat bands along the sea's edge, from black to clay to gold
		var a := K.lerp(T, smoothstep(0.0, 0.5, _dawn)).lerp(T3, smoothstep(0.6, 1.0, _dawn))
		var b := K.lerp(T, smoothstep(0.15, 0.6, _dawn)).lerp(GOLD, smoothstep(0.5, 1.0, _dawn))
		var c := K.lerp(T2, smoothstep(0.3, 0.9, _dawn))
		var y := -50.0
		sky.draw_rect(Rect2(-1700, y - 250, 3400, 254), c)
		for i in 86:
			var x := -1700.0 + i * 40
			sky.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 249), Vector2(x + 20, y - 276), Vector2(x + 40, y - 249)]), c)
		sky.draw_rect(Rect2(-1700, y - 172, 3400, 174), K)
		sky.draw_rect(Rect2(-1700, y - 166, 3400, 170), a)
		sky.draw_rect(Rect2(-1700, y - 84, 3400, 86), K)
		sky.draw_rect(Rect2(-1700, y - 78, 3400, 82), b)
	func _water(i: int) -> void:
		var top: float = [-50.0, 24.0, 104.0, 250.0][i]
		var g := group(world)
		art(g, func(k: VaseInk) -> void:
			var p := PackedVector2Array([Vector2(1900, 1300), Vector2(-1900, 1300)])
			for x in range(-1900, 1901, 40): p.append(Vector2(x, top + (0.0 if i == 0 else (5.0 + i * 3.0) * sin(x * (0.022 - i * 0.004)))))
			k.fill(p, K)
			k.stroke(p.slice(2), T, 2.4 + i * 1.2, 0.0)
			VaseSea.waves(k, -1850, 1850, top + [22.0, 30.0, 44.0, 60.0][i], [2, 2, 4, 6][i], [22.0, 28.0, 38.0, 54.0][i], [34.0, 54.0, 84.0, 124.0][i], T, 7 + i))
		sea.append(g)
	func _ship(i: int) -> void:
		var f: Array = FLEET[i]
		var g := group(world)
		var hull := group(g)
		hull.scale = Vector2(-f[2] if f[3] else f[2], f[2])
		var m: Dictionary = VaseMan.MARSHALS[f[0]]
		# he stands amidships with his back to where he's going, if that's what it takes to watch us
		var d := man(g, m, Vector2(0, -64) * float(f[2]), 1.0 * float(f[2]), 0.0, f[1].x > 800)
		art(g, func(k: VaseInk) -> void:
			k.xf = Transform2D(0, Vector2(-1.0 if f[3] else 1.0, 1), 0, Vector2.ZERO)
			VaseSea.ship(k, PUR if i % 2 == 0 else W), Vector2.ZERO, f[2])
		var oar := group(g)
		art(oar, func(k: VaseInk) -> void:
			k.xf = Transform2D(0, Vector2(-1.0 if f[3] else 1.0, 1), 0, Vector2.ZERO)
			VaseSea.oars(k), Vector2(0, -30) * float(f[2]), f[2])
		hull.queue_free()
		ships.append({"g": g, "man": d, "oar": oar, "f": f})
	func _bow() -> void:
		# our own ship's stem, and our hand on it with the ring back where it was
		prow = group(self)
		art(prow, func(k: VaseInk) -> void:
			k.solid("M 420 1100 C 560 900 640 800 700 740 C 730 640 742 520 726 400 C 716 330 760 280 820 292 C 872 306 880 372 838 388 C 846 360 820 344 800 360 C 778 380 794 440 800 520 C 806 620 812 690 830 740 C 900 810 1010 900 1180 1100 Z", T2, 9.0)
			k.line("M 744 700 C 764 600 768 500 754 400 C 748 350 776 318 812 320", 5.0, K, 0.4)
			k.line("M 774 720 C 790 620 790 500 776 420", 3.4, K, 0.7)
			k.fill(VaseInk.path("M 660 782 C 720 750 800 748 872 780 L 900 806 C 810 768 710 772 632 812 Z", k.px)[0], PUR)
			k.line("M 660 782 C 720 750 800 748 872 780", 4.0, K, 0.0); k.line("M 632 812 C 710 772 810 768 900 806", 4.0, K, 0.0)
			for s: String in ["M 770 800 L 772 1000", "M 700 830 C 640 880 590 940 560 1000", "M 840 830 C 910 880 970 940 1000 1000"]: k.line(s, 4.0, K, 0.6))
		var hand := group(prow, Vector2(968, 800), 0.80, -1.02)
		art(hand, func(k: VaseInk) -> void:
			var h := VaseHand.hand(k, {"f": [[-4, 10, 26], [1, 12, 28], [6, 15, 30], [14, 20, 32]], "thumb": [-30, -12, 4], "len": [[1, 0.9, 0.8], [1, 0.9, 0.8], [1, 0.9, 0.8], [1, 0.9, 0.8]]}, true, T, 60.0)
			VaseHand.finger_lines(k, h, true)
			k.solid("M -78 60 C -40 40 40 40 84 60 L 260 700 L -220 700 Z", PUR, 8.0)
			for x in [-50.0, 0.0, 50.0]: k.line("M %.0f 60 C %.0f 200 %.0f 360 %.0f 640" % [x, x - 14, x * 1.6, x * 2.0], 3.4, Color("#c98a9a"), 0.7)
			k.stroke(PackedVector2Array([Vector2(-80, 62), Vector2(-40, 44), Vector2(40, 44), Vector2(86, 62)]), GOLD, 9.0, 0.0)
			# the ring, on the finger beside the little one
			k.xf = Transform2D(deg_to_rad(6), Vector2(37, -284))
			VaseProps.ring_near(k, 23, -7, 13), Vector2.ZERO, 1.0, 0.0, 0.8)
	func at(t: float) -> void:
		film.open = 1.0; film.level = 0.5; film.fever = 0.0; film.dull = 0.0
		var up := body(t, -0.35, 1.7, 0.035)
		var swell := sin(t * 1.55 + 0.4)
		world.rotation = -PI * 0.5 * (1.0 - up) + 0.018 * sin(t * 0.9) * up
		world.position = MID + Vector2(sin(t * 0.7) * 8.0, 20.0 * swell * up)
		world.scale = Vector2.ONE * (1.10 + 0.30 * (1.0 - up))
		var dawn := sm(t, 0.5, 5.4)
		if absf(dawn - _dawn) > 0.004: _dawn = dawn; sky.queue_redraw()
		for i in sea.size():
			sea[i].position = Vector2(-t * (6.0 + i * 13.0) + 40.0, sin(t * 1.4 + i * 1.3) * (1.0 + i * 2.6))
		for i in ships.size():
			var s := ships[i]
			var f: Array = s.f
			var z: float = f[2]
			var way := -1.0 if f[3] else 1.0
			var g: Node2D = s.g
			var row := fposmod(t * 0.62 + i * 0.13, 1.0)
			g.position = (f[1] as Vector2) - MID + Vector2(way * z * (t * 62.0 + 9.0 * sin(row * TAU)) , sin(t * 1.4 + i * 1.7) * 9.0 * z)
			g.rotation = sin(t * 1.2 + i * 2.1) * 0.022
			(s.oar as Node2D).rotation = way * (0.30 * sin(row * TAU))
			(s.oar as Node2D).position.y = 13.0 * z * cos(row * TAU)
			var neck: Node2D = s.man.neck
			neck.rotation = 0.02 + 0.03 * sin(t * 1.1 + i)
			look(s.man, Vector2(0.8, 0.6))
			if f[0] == "perdiccas":
				# he is the first to look away
				neck.rotation += 0.30 * sm(t, 4.2, 4.75)
				look(s.man, Vector2(0.8, 0.6) + Vector2(-1.6, 2.6) * sm(t, 4.05, 4.3))
		prow.position = Vector2(sin(t * 0.7) * 5.0, 90 * (1.0 - sm(t, 0.9, 1.9)) + 520.0 * (1.0 - sm(t, 0.4, 1.7)) - 16.0 * swell)
		prow.rotation = 0.012 * swell

# ------------------------------------------------------------------ the throw and the title

## the king's spear lying level, its point at (0,0), `length` long behind it
static func spear(k: VaseInk, length: float, w := 11.0) -> void:
	var y := w * 0.5
	k.solid("M %.1f %.1f L -128 %.1f L -128 %.1f L %.1f %.1f Z" % [-length, -y * 0.86, -y, y, -length, y * 0.86], Color("#a8662e"), 6.0)
	k.stroke(PackedVector2Array([Vector2(-length + 30, -y * 0.35), Vector2(-140, -y * 0.4)]), Color("#d9975a"), w * 0.22, 0.1)
	for i in 5: k.stroke(PackedVector2Array([Vector2(-length * 0.56 - i * 15, -y), Vector2(-length * 0.56 - i * 15 - 6, y)]), PUR, 7.0, 0.0)
	k.solid("M -140 %.1f L -96 %.1f L -96 %.1f L -140 %.1f Z" % [-y * 1.5, -y * 1.5, y * 1.5, y * 1.5], VaseInk.GOLD2, 5.0)
	k.solid("M -98 %.1f C -84 %.1f -70 -19 -58 -19 C -36 -16 -14 -6 0 0 C -14 6 -36 16 -58 19 C -70 19 -84 %.1f -98 %.1f Z" % [-y * 1.1, -y * 1.1, y * 1.1, y * 1.1], GOLD, 5.0)
	k.stroke(PackedVector2Array([Vector2(-94, 0), Vector2(-6, 0)]), K, 2.2, 0.5)
	k.stroke(PackedVector2Array([Vector2(-70, -9), Vector2(-26, -5)]), Color("#fff0c0"), 2.4, 0.7)
	k.solid("M %.1f %.1f L %.1f %.1f L %.1f 0 L %.1f %.1f L %.1f %.1f Z" % [-length + 6, -y * 1.3, -length - 26, -y * 1.3, -length - 74, -length - 26, y * 1.3, -length + 6, y * 1.3], VaseInk.GOLD2, 5.0)

## the last two shots are one piece: Sicily, the spear, and the name of the game. 13 seconds
class Thrown extends VaseShot:
	const HIT := Vector2(0, 0)
	const REST := Vector2(1286, 520)          ## where the point stops while the name is up
	var land: Node2D
	var ground: Node2D
	var near: Node2D                          ## the spear in his hand, seen along it
	var far: Node2D                           ## the spear in the air
	var view_: Node2D
	var name_: Node2D
	var grains: Array[Node2D] = []
	func steps() -> Array[Callable]:
		return [func() -> void: view_ = group(self); art(view_, _shore), func() -> void: near = group(self); art(near, _hold),
			func() -> void: land = group(self); ground = land; art(land, _land), func() -> void: art(land, _towns),
			func() -> void: far = group(self); art(far, func(k: VaseInk) -> void: VaseSea.spear(k, 1290.0)),
			func() -> void:
				name_ = Node2D.new(); add_child(name_)
				name_.draw.connect(_letters)
				var rng := RandomNumberGenerator.new(); rng.seed = 322
				for i in 5: grains.append(art(self, func(k: VaseInk) -> void:
					for j in 26:
						var a := PI + rng.randf_range(-1.35, 1.35)
						var r := rng.randf_range(60, 330)
						k.dot(Vector2.from_angle(a) * r, rng.randf_range(1.8, 5.2), [T, T3, T2][j % 3], rng.randf_range(1.8, 4.0))))]
	static func _tower(k: VaseInk, x: float, y: float, z: float) -> void:
		k.solid("M %.1f %.1f L %.1f %.1f L %.1f %.1f L %.1f %.1f Z" % [x - 26 * z, y, x - 20 * z, y - 92 * z, x + 20 * z, y - 92 * z, x + 26 * z, y], T2, 5.0 * z)
		k.solid("M %.1f %.1f L %.1f %.1f L %.1f %.1f L %.1f %.1f Z" % [x - 28 * z, y - 92 * z, x - 28 * z, y - 108 * z, x + 28 * z, y - 108 * z, x + 28 * z, y - 92 * z], T, 4.0 * z)
		for i in 3: k.stroke(PackedVector2Array([Vector2(x - 24 * z, y - (22 + i * 24) * z), Vector2(x + 24 * z, y - (22 + i * 24) * z)]), K, 2.0 * z, 0.0)
		k.dot(Vector2(x, y - 40 * z), 5.0 * z, K, 8.0 * z)
		var was := k.xf
		k.xf = was * Transform2D(0, Vector2(z, z), 0, Vector2(x, y - 122 * z))
		VaseProps.flame(k)
		k.xf = was
	static func _shore(k: VaseInk) -> void:
		# what he sees over the prow: water, surf, and the beach with its beacons
		k.fill(PackedVector2Array([Vector2(-200, 330), Vector2(1800, 330), Vector2(1800, 520), Vector2(-200, 520)]), T)
		k.fill(VaseInk.smooth(PackedVector2Array([Vector2(-240, 400), Vector2(-200, 300), Vector2(120, 262), Vector2(330, 206), Vector2(520, 250), Vector2(700, 292), Vector2(940, 268), Vector2(1130, 190), Vector2(1330, 232), Vector2(1560, 290), Vector2(1840, 270), Vector2(1840, 400)]), true, k.px), T2)
		k.line("M -200 300 R 120 262 330 206 520 250 700 292 940 268 1130 190 1330 232 1560 290 1840 270", 5.0, K, 0.0)
		k.stroke(PackedVector2Array([Vector2(-200, 338), Vector2(1800, 338)]), K, 4.0, 0.0)
		for q: Array in [[90, 346, 0.62], [360, 352, 0.74], [610, 344, 0.58], [980, 348, 0.66], [1210, 356, 0.80], [1500, 344, 0.62]]: VaseSea.Thrown._tower(k, q[0], q[1], q[2])
		var rng := RandomNumberGenerator.new(); rng.seed = 4
		for i in 110: k.dot(Vector2(rng.randf_range(-180, 1780), rng.randf_range(372, 482)), rng.randf_range(1.4, 3.0), Color(K, 0.8))
		var surf := PackedVector2Array([Vector2(1840, 1200), Vector2(-240, 1200)])
		for x in range(-240, 1841, 26): surf.append(Vector2(x, 494 + 9 * sin(x * 0.019) + 6 * absf(sin(x * 0.043))))
		k.fill(surf, K)
		k.stroke(surf.slice(2), W, 7.0, 0.0)
		var s2 := PackedVector2Array()
		for q in surf.slice(2): s2.append(q + Vector2(14, 20))
		k.stroke(s2, T, 3.0, 0.0)
		VaseSea.waves(k, -200, 1800, 552, 7, 52, 104, T, 3)
	static func _hold(k: VaseInk) -> void:
		# the spear along his arm, from the near end to the point: (0,0) is the point
		k.solid("M 40 44 L 58 34 L 720 620 L 640 720 Z", Color("#a8662e"), 9.0)
		k.line("M 60 48 L 690 640", 13.0, Color("#d9975a"), 0.0)
		k.solid("M 34 26 L 50 16 L 78 40 L 60 56 Z", VaseInk.GOLD2, 6.0)
		k.solid("M -44 -40 C -16 -40 40 -14 58 14 C 62 26 52 36 40 38 C 10 26 -34 -10 -44 -40 Z", GOLD, 7.0)
		k.line("M -40 -37 L 46 26", 3.4, K, 0.5); k.line("M -22 -32 C 4 -26 30 -10 44 8", 3.0, Color("#fff0c0"), 0.8)
		k.xf = Transform2D(-0.846, Vector2(430, 396)) * Transform2D(0, Vector2(1.18, 1.18), 0, Vector2.ZERO)
		VaseHand.grip(k, T, 620.0)
		# the ring again
		k.xf = k.xf * Transform2D(PI * 0.5, Vector2(-4, 25))
		VaseProps.ring_near(k, 27, -7, 13)
		k.xf = Transform2D.IDENTITY
	static func _land(k: VaseInk) -> void:
		# the coast cut through: sea on the left, sand from where the spear comes down
		k.fill(PackedVector2Array([Vector2(-5200, 60), Vector2(-420, 60), Vector2(-420, 2600), Vector2(-5200, 2600)]), K)
		k.stroke(PackedVector2Array([Vector2(-5200, 50), Vector2(-420, 50)]), T, 6.0, 0.0)
		VaseSea.waves(k, -5200, -520, 104, 9, 66, 120, T, 9)
		var p := PackedVector2Array([Vector2(3600, 2600), Vector2(-420, 2600)])
		for i in 120:
			var x := -520.0 + i * 35.0
			p.append(Vector2(x, 62.0 * smoothstep(-160.0, -520.0, x) - 34.0 * smoothstep(300.0, 900.0, x) + 5.0 * sin(x * 0.013)))
		k.loop(p, K, 9.0); k.fill(p, T)
		var foam := VaseInk.path("M -640 46 R -560 34 -500 52 -430 40 -380 50 -300 36", k.px)[0]
		k.stroke(foam, K, 16.0, 0.3); k.stroke(foam, W, 9.0, 0.3)
		var rng := RandomNumberGenerator.new(); rng.seed = 21
		for i in 520:
			var x := rng.randf_range(-460, 1500)
			k.dot(Vector2(x, 26 + 60 * smoothstep(-160.0, -520.0, x) + rng.randf() * rng.randf() * 900), rng.randf_range(1.6, 4.2), Color(K, 0.75) if i % 3 else T3)
		for r in 5: k.line("M %d %d R %d %d %d %d %d %d" % [-300 + r * 60, 90 + r * 92, 100 + r * 40, 70 + r * 96, 480, 104 + r * 90, 900 - r * 50, 76 + r * 94], 3.0, Color(K, 0.8), 0.8)
	static func _towns(k: VaseInk) -> void:
		for q: Array in [[520, -8, 1.5], [1010, -34, 1.2], [1560, -34, 1.6], [2300, -34, 1.3]]: VaseSea.Thrown._tower(k, q[0], q[1], q[2])
	func _letters() -> void:
		# as it stands on the title page, with the spear for its underline
		var f := UIKit.title_font
		var px := 176
		var w := f.get_string_size("Spear-Won", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		name_.draw_string_outline(f, Vector2(-w * 0.5, 0), "Spear-Won", HORIZONTAL_ALIGNMENT_LEFT, -1, px, 14, K)
		name_.draw_string(f, Vector2(-w * 0.5, 0), "Spear-Won", HORIZONTAL_ALIGNMENT_LEFT, -1, px, UIKit.GOLD)
	const LET_GO := 2.42
	const LAND := 5.0
	const TURN := 8.05
	func at(t: float) -> void:
		film.open = 1.0; film.level = 0.5; film.fever = 0.0; film.dull = 0.0
		var hand_ := t < LET_GO + 0.16
		near.visible = hand_; view_.visible = hand_
		far.visible = not hand_; land.visible = not hand_
		name_.visible = t >= LAND
		for g in grains: g.visible = t >= LAND and t < 11.4
		if hand_:
			# up, back until the point is at the edge, hold, and throw
			var up := body(t, 0.1, 0.95, 0.05)
			var back_ := sm(t, 0.95, 1.5)
			var go := ins(t, LET_GO - 0.02, LET_GO + 0.2)
			var alive := 1.0 - sm(t, 1.42, 1.56)
			view_.position = Vector2(sin(t * 0.8) * 6.0, sin(t * 1.5) * 13.0) * alive + Vector2(-20, -8) * back_
			view_.scale = Vector2.ONE * (1.0 + 0.02 * back_)
			var shiver := Vector2(sin(t * 61.0), cos(t * 53.0)) * 1.6 * (back_ - go)
			near.position = Vector2(700, 330) + Vector2(260, 760) * (1.0 - up) + Vector2(440, 235) * back_ - Vector2(900, 700) * go + shiver
			near.scale = Vector2.ONE * (1.0 + 0.34 * back_ - 0.5 * go)
			return
		# with the spear. Where it is over the coast, and which way it points
		var k := u(t, LET_GO + 0.16, LAND)
		var place := Vector2(lerpf(-3000.0, HIT.x, 1.0 - pow(1.0 - k, 1.35)), -330.0 * sin(pow(k, 0.86) * PI) - 150.0 * (1.0 - k))
		var dir := lerpf(-0.42, PI * 0.5, pow(k, 1.55))
		# a tall window sees less of the picture's width, so the name is set smaller there
		var fit := clampf(film.across() / 1600.0, 0.55, 1.0)
		var rest := MID + (REST - MID) * fit
		var tip := (MID + (Vector2(1180, 470) - MID) * fit).lerp(rest, sm(t, LAND - 1.0, LAND))
		var deep := 0.0
		var size := lerpf(0.72, 1.0, sm(t, LAND - 1.3, LAND)) * fit
		var spin := 0.0
		if t >= LAND:
			deep = 34.0 * out(t, LAND, LAND + 0.07)
			# the picture turns upright, onto the place where the real spear stands
			spin = body(t, TURN, TURN + 1.5, 0.02)
			tip = rest.lerp(film.goal, sm(t, TURN, TURN + 1.5))
			size = lerpf(fit, film.goal_len / 1290.0, sm(t, TURN, TURN + 1.5))
		var shake := Vector2.ZERO
		if t >= LAND: shake = Vector2(sin((t - LAND) * 88.0) * 5.0, sin((t - LAND) * 107.0) * 11.0) * exp(-(t - LAND) / 0.16)
		var face := spin * (PI * 0.5 + film.goal_lean)
		far.position = tip
		far.scale = Vector2.ONE * size
		far.rotation = face + (0.0 if t < LAND else 0.012 * sin((t - LAND) * 52.0) * exp(-(t - LAND) / 0.22)) + (0.004 * sin(t * 70.0) if t < LAND else 0.0)
		var turned := face - dir
		land.rotation = turned
		land.scale = Vector2.ONE * size
		land.position = tip - (place * size).rotated(turned) - Vector2(deep * size, 0).rotated(face)
		if t >= LAND:
			var gone := sm(t, TURN - 0.15, TURN + 0.55)
			name_.position = tip + Vector2(-640, -46).rotated(face) * size + shake * 0.8
			name_.rotation = face
			name_.scale = Vector2.ONE * size * (1.0 + 0.05 * exp(-(t - LAND) / 0.09))
			name_.modulate.a = 1.0 - gone
			far.position += shake * 0.5
			var hang := 1.0 - exp(-(t - LAND) / 0.30)
			for i in grains.size():
				var g := grains[i]
				g.position = tip + Vector2(-20, 0).rotated(face) + Vector2(3.0 * (t - LAND), 5.0 * (t - LAND) * (0.6 + i * 0.2))
				g.scale = Vector2.ONE * size * (0.15 + hang * (0.8 + 0.42 * i) + 0.03 * (t - LAND))
				g.rotation = face + (i - 2) * 0.05
				g.modulate.a = (1.0 - sm(t, TURN + 0.2, TURN + 1.2)) * (1.0 - 0.14 * i)
