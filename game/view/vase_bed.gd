class_name VaseBed
extends RefCounted
## Babylon, seen from the pillow: shots 1 to 7.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const PUR := VaseInk.PUR

## painted beams straight overhead, the walls falling away on every side, and the head of the bed's curtain
class Ceiling extends VaseShot:
	const C := Rect2(330, 200, 940, 480)
	var lamp: Node2D
	var flame: Node2D
	var chain: Node2D
	func steps() -> Array[Callable]:
		return [func() -> void: art(self, _walls), func() -> void: art(self, _beams), _hang, func() -> void: art(self, _curtain)]
	static func _walls(k: VaseInk) -> void:
		# four walls run from the frame's corners up to the ceiling, and stay dark
		var a := [Vector2(-160, -140), Vector2(1760, -140), Vector2(1760, 1040), Vector2(-160, 1040)]
		var b := [C.position, Vector2(C.end.x, C.position.y), C.end, Vector2(C.position.x, C.end.y)]
		for i in 4: k.stroke(PackedVector2Array([a[i], b[i]]), VaseInk.T, 4.0, 0.0); k.stroke(PackedVector2Array([b[i], b[(i + 1) % 4]]), VaseInk.T, 4.0, 0.0)
		for i in 4:
			var j := (i + 1) % 4
			# a painted band high on each wall, narrowing with the distance
			for q: Array in [[0.80, 5.0], [0.60, 6.0]]:
				k.stroke(PackedVector2Array([a[i].lerp(b[i], q[0]), a[j].lerp(b[j], q[0])]), VaseInk.T, q[1], 0.0)
			var n := 26 if i % 2 == 0 else 15
			for s in n:
				var f := (s + 0.5) / n
				var p0: Vector2 = a[i].lerp(b[i], 0.62).lerp(a[j].lerp(b[j], 0.62), f)
				var p1: Vector2 = a[i].lerp(b[i], 0.78).lerp(a[j].lerp(b[j], 0.78), f)
				k.stroke(PackedVector2Array([p0, p1]), VaseInk.T, 11.0 if s % 2 == 0 else 3.5, 0.55)
	static func _beams(k: VaseInk) -> void:
		k.fill(PackedVector2Array([C.position - Vector2(12, 12), Vector2(C.end.x + 12, C.position.y - 12), C.end + Vector2(12, 12), Vector2(C.position.x - 12, C.end.y + 12)]), T)
		k.fill(PackedVector2Array([C.position, Vector2(C.end.x, C.position.y), C.end, Vector2(C.position.x, C.end.y)]), K)
		var n := 7
		var w := C.size.x / n
		for i in n:
			var x := C.position.x + i * w
			# each beam shows its near side and the painted face under it
			k.fill(PackedVector2Array([Vector2(x + 14, C.position.y), Vector2(x + 26, C.position.y), Vector2(x + 26, C.end.y), Vector2(x + 14, C.end.y)]), T2)
			k.fill(PackedVector2Array([Vector2(x + 28, C.position.y), Vector2(x + w - 14, C.position.y), Vector2(x + w - 14, C.end.y), Vector2(x + 28, C.end.y)]), T)
			for e in [x + 36, x + w - 22]: k.stroke(PackedVector2Array([Vector2(e, C.position.y), Vector2(e, C.end.y)]), PUR, 5.0, 0.0)
			var cx: float = x + 7 + w * 0.5
			for j in 6:
				var y := C.position.y + 40 + j * 80
				if (i + j) % 2 == 0: VaseProps.palmette(k, Vector2(cx, y + 14), 31, K)
				else:
					for r in 8:
						var d := Vector2.from_angle(TAU * r / 8.0)
						k.fill(VaseInk.smooth(PackedVector2Array([Vector2(cx, y) + d * 6, Vector2(cx, y) + d * 16 + d.orthogonal() * 5, Vector2(cx, y) + d * 26, Vector2(cx, y) + d * 16 - d.orthogonal() * 5]), true, k.px), K)
			for y in [C.position.y + 80, C.position.y + 160, C.position.y + 240, C.position.y + 320, C.position.y + 400]:
				k.stroke(PackedVector2Array([Vector2(x + 42, y), Vector2(x + w - 28, y)]), K, 2.2, 0.0)
		# one heavy beam across, that the lamp hangs from
		k.fill(PackedVector2Array([Vector2(C.position.x, 406), Vector2(C.end.x, 406), Vector2(C.end.x, 478), Vector2(C.position.x, 478)]), K)
		k.fill(PackedVector2Array([Vector2(C.position.x, 412), Vector2(C.end.x, 412), Vector2(C.end.x, 472), Vector2(C.position.x, 472)]), T)
		k.stroke(PackedVector2Array([Vector2(C.position.x, 420), Vector2(C.end.x, 420)]), K, 2.4, 0.0)
		k.stroke(PackedVector2Array([Vector2(C.position.x, 464), Vector2(C.end.x, 464)]), K, 2.4, 0.0)
		VaseProps.meander(k, C.position.x + 8, C.end.x - 8, 428, 28, K, 4.0)
	func _hang() -> void:
		chain = group(self, Vector2(880, 442))
		lamp = group(self)
		art(lamp, func(k: VaseInk) -> void: VaseProps.lamp(k), Vector2.ZERO, 1.25)
		flame = group(lamp, Vector2(0, 192))
		art(flame, func(k: VaseInk) -> void: k.xf = Transform2D(PI, Vector2(0, 0)); VaseProps.flame(k), Vector2.ZERO, 1.1)
		var links := VaseInk.new(1.0 / film.sharp)
		chain.set_meta("ink", links)
		art(chain, func(k: VaseInk) -> void: k.dot(Vector2.ZERO, 15, K); k.dot(Vector2.ZERO, 11, T3); k.dot(Vector2.ZERO, 4, K))
		for i in 3:
			var c := art(chain, func(k: VaseInk) -> void:
				for s in 10: k.loop(VaseInk.ellipse(Vector2(s * 10.0 + 5.0, 0), 6.4, 2.6 if s % 2 else 4.2, k.px), T3 if s % 2 else T, 2.2))
			c.name = "c%d" % i
	static func _curtain(k: VaseInk) -> void:
		# the hem of the curtain at the head of the bed, hanging into the top of what he can see
		var top := PackedVector2Array([Vector2(-40, -60), Vector2(1640, -60)])
		var hem := PackedVector2Array()
		for i in 81:
			var x := 1640.0 - i * 21.0
			hem.append(Vector2(x, 104 + 26 * sin(x * 0.0042 + 0.5) + 13 * absf(sin(x * 0.0196)) + 74 * pow(absf(x - 800) / 840.0, 3.0)))
		var p := top.duplicate(); p.append_array(hem)
		k.loop(p, K, 7.0)
		k.fill(p, T)
		var band := hem.duplicate()
		for i in range(80, -1, -1): band.append(hem[i] - Vector2(0, 26))
		k.fill(band, PUR)
		for o in [6.0, 32.0]:
			var ln := PackedVector2Array()
			for q in hem: ln.append(q - Vector2(0, o))
			k.stroke(ln, K, 2.4, 0.0)
		for i in 21:
			var x := 22.0 + i * 80.0
			var y := 104 + 26 * sin(x * 0.0042 + 0.5) + 74 * pow(absf(x - 800) / 840.0, 3.0)
			k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(x + 14, -50), Vector2(x - 6, y * 0.4), Vector2(x + 2, y - 30)]), false, k.px), K, 3.4 if i % 2 else 2.0, 0.7)
		for i in 82:
			var h := hem[mini(i, 80)]
			k.stroke(PackedVector2Array([h, h + Vector2(0, 13)]), T3, 3.0, 0.5)
	func at(t: float) -> void:
		var sw := Vector2(sin(t * 1.5) * 20.0, sin(t * 1.5 + 0.7) * 7.0)
		var hook := chain.position
		lamp.position = Vector2(905, 508) + sw
		lamp.rotation = sw.x * 0.0016
		for i in 3:
			var a := TAU * i / 3.0 - PI / 2 + lamp.rotation
			var to := lamp.position + Vector2.from_angle(a) * 102.0 - hook
			var c := chain.get_node("c%d" % i) as Node2D
			c.rotation = to.angle()
			c.scale = Vector2(to.length() / 100.0, 1.0)
		var f := 1.0 + sin(t * 17.0) * 0.05 + sin(t * 29.0 + 1.0) * 0.04
		flame.scale = Vector2(1.0 - (f - 1.0) * 0.7, f)
		flame.rotation = -sw.x * 0.007 + sin(t * 9.0) * 0.04
		position = Vector2(sin(t * 0.9) * 5.0, sin(t * 0.63 + 1.0) * 6.0)
		film.fever = 1.0
		film.level = 0.5
		# they part, sag, and open again
		film.open = 0.55 * sm(t, 0.7, 1.9) - 0.42 * sm(t, 2.5, 3.2) + 0.72 * sm(t, 3.5, 4.6) + 0.03 * sin(t * 2.2) * u(t, 1.5, 2.5)

## the army goes by. Fourteen men
class File extends VaseShot:
	const MEN := [
		{"hair": "short", "beard": 2, "dress": "linen", "scar": 1, "hold": "cor", "crest": "#6a2a4c"},
		{"hair": "curls", "beard": 1, "dress": "chiton", "hold": "pilos"},
		{"hair": "short", "beard": 2, "grey": 1, "dress": "cloak", "cloak": "#8a4a22", "hold": "attic", "crest": "#efe2c6"},
		{"hair": "bald", "beard": 3, "dress": "linen", "heavy": 1, "hold": "cor", "crest": "#1f1613"},
		{"hair": "long", "beard": 1, "dress": "cloak", "cloak": "#6a2a4c", "hold": "attic", "crest": "#6a2a4c"},
		{"hair": "short", "beard": 0, "lined": 1, "dress": "linen", "scar": 1, "hold": "pilos"},
		{"hair": "curls", "beard": 2, "dress": "chiton", "band": "#efe2c6", "hold": "cor", "crest": "#efe2c6"},
		{"hair": "short", "beard": 1, "dress": "linen", "heavy": 1, "hold": "attic", "crest": "#6a2a4c"},
		{"hair": "bald", "beard": 2, "grey": 1, "dress": "chiton", "hold": "pilos"},
		{"hair": "long", "beard": 3, "dress": "linen", "band": "#6a2a4c", "hold": "cor", "crest": "#6a2a4c"},
		{"hair": "curls", "beard": 1, "dress": "cloak", "cloak": "#8a4a22", "scar": 1, "hold": "attic", "crest": "#1f1613"},
		{"hair": "short", "beard": 3, "dress": "chiton", "hold": "cor", "crest": "#efe2c6"},
		{"hair": "short", "beard": 2, "lined": 1, "dress": "linen", "hold": "pilos"},
		{"hair": "curls", "beard": 0, "dress": "linen", "hold": "phryg", "crest": "#8d6ad0"}]
	const S := 2.7
	const PASS := [1.15, 1.98, 2.79, 3.58, 4.35, 5.10, 5.83, 6.54, 7.23, 7.89, 8.52, 9.12, 9.68, 10.28]   ## when each is over us
	var who: Array[Dictionary] = []
	func steps() -> Array[Callable]:
		var out_: Array[Callable] = []
		for i in range(13, -1, -1): out_.append(_one.bind(i))
		out_.append(func() -> void: art(self, _cover))
		return out_
	func _one(i: int) -> void:
		var m: Dictionary = MEN[i]
		var d := man(self, m, Vector2(-900, 846), S * (0.97 + 0.05 * sin(i * 2.4)))
		var body_: Node2D = d.all
		# the helmet against his hip, and the arm that holds it there
		var hs := group(body_, Vector2(28, -66))
		art(hs, func(k: VaseInk) -> void: VaseMan.helmet(k, m.hold, Color(str(m.get("crest", "#6a2a4c")))), Vector2.ZERO, 0.92, 0.12, S)
		art(body_, func(k: VaseInk) -> void:
			var col := T if m.dress != "cloak" else Color(str(m.cloak))
			k.xf = Transform2D(0.16, Vector2(-34, -116)); VaseMan.limb(k, 74, 19, 15, 3.5, col)
			if m.dress != "cloak": k.line("M -17 20 C -6 26 8 26 17 19", 1.6, K, 0.3)
			k.xf = Transform2D(-1.36, Vector2(-46, -44)); VaseMan.limb(k, 84, 14.5, 9.5, 2.5)
			k.xf = Transform2D.IDENTITY
			var px := k.px
			k.px = px / 0.27
			k.xf = Transform2D(1.40, Vector2(33, -28)) * Transform2D(0, Vector2(0.25, 0.25), 0, Vector2.ZERO)
			var h := VaseHand.hand(k, {"f": [[4, 24, 40], [6, 22, 36], [8, 20, 32], [14, 22, 30]], "thumb": [-40, -20, 0], "len": [[0.8, 0.8, 0.8], [0.8, 0.8, 0.8], [0.8, 0.8, 0.8], [0.8, 0.8, 0.8]]}, true, T, 0.0, 1.12)
			VaseHand.finger_lines(k, h, true)
			k.px = px, Vector2.ZERO, 1.0, 0.0, S)
		who.append(d)
	static func _cover(k: VaseInk) -> void:
		# the edge of the coverlet, over his own chest
		var p := PackedVector2Array([Vector2(1700, 1000), Vector2(-100, 1000)])
		for i in 61: p.append(Vector2(-100 + i * 30, _edge(-100 + i * 30)))
		k.loop(p, K, 12.0)
		k.fill(p, T)
		var b1 := PackedVector2Array(); var b2 := PackedVector2Array(); var b3 := PackedVector2Array(); var b4 := PackedVector2Array()
		for i in 61:
			var x := -100.0 + i * 30
			b1.append(Vector2(x, _edge(x) + 10)); b2.append(Vector2(x, _edge(x) + 22)); b3.append(Vector2(x, _edge(x) + 60)); b4.append(Vector2(x, _edge(x) + 74))
		k.stroke(b1, K, 3.0, 0.0); k.stroke(b2, K, 3.0, 0.0); k.stroke(b3, K, 3.0, 0.0)
		k.stroke(b4, PUR, 15.0, 0.0)
		for i in 42:
			var x := -40.0 + i * 41
			var y := _edge(x) + 26
			var q := PackedVector2Array([Vector2(x, y + 30), Vector2(x, y), Vector2(x + 30, y), Vector2(x + 30, y + 21), Vector2(x + 12, y + 21), Vector2(x + 12, y + 11), Vector2(x + 21, y + 11)])
			k.stroke(q, K, 3.4, 0.0)
		for s: String in ["M 250 1000 C 300 940 330 900 340 850", "M 620 1000 C 640 950 650 910 640 868", "M 980 1000 C 960 950 960 910 976 868", "M 1330 1000 C 1290 940 1270 900 1262 852"]: k.line(s, 5.0, K, 0.8)
	static func _edge(x: float) -> float: return 744.0 + 26.0 * pow((x - 800) / 800.0, 2.0) + 5.0 * sin(x * 0.011)
	func at(t: float) -> void:
		film.fever = 0.72
		film.level = 0.5
		film.open = 1.0 - 0.80 * (sm(t, 6.75, 7.1) - sm(t, 7.2, 7.75))
		for q in who.size():
			var i := 13 - q
			var d := who[q]
			var all: Node2D = d.all
			var k: float = t - float(PASS[i])       # seconds before and after he is over us
			# his own gait: he pushes off, rides over the leg and comes down on the next
			var gait := 0.60
			var ph := (k + i * 0.17) / gait
			var x := 800.0 + k * 470.0 + sin(ph * TAU) * 13.0
			if i == 13: x = 800.0 + (k + 0.3 * sm(k, -0.5, 0.35) * (1.0 - sm(k, 0.35, 0.8))) * 440.0 + sin(ph * TAU) * 10.0
			all.visible = x > -420 and x < 2060
			if not all.visible: continue
			all.position = Vector2(x, 846 - absf(sin(ph * PI)) * 15.0)
			all.rotation = 0.03 + sin(ph * TAU) * 0.012
			# he bows from the neck, then the head follows it down
			var nod := sm(k, -1.15, -0.55) - sm(k, 0.35, 0.95)
			var late := sm(k, -0.95, -0.30) - sm(k, 0.50, 1.10)
			var neck: Node2D = d.neck
			if i < 13:
				neck.rotation = nod * 0.24 + late * 0.18 + sin(ph * TAU + 0.8) * 0.012
				all.rotation += nod * 0.05
				look(d, Vector2(-0.8, 2.6) * late)
			else:
				# he looks at the floor in front of him. He starts to turn to us, and doesn't
				var turn_ := sm(k, -0.42, 0.10) - sm(k, 0.22, 0.62)
				neck.rotation = 0.34 - turn_ * 0.13 + sin(ph * TAU + 0.8) * 0.01
				look(d, Vector2(1.2, 2.2) + Vector2(-3.6, -0.8) * turn_)

## who gets it all
class Asked extends VaseShot:
	var m := {}
	var ear: Node2D
	func steps() -> Array[Callable]:
		var o: Array[Callable] = []
		o.append(func() -> void: m.leo = man(self, VaseMan.MARSHALS.leonnatos, Vector2(-70, -20), 2.9, 2.0))
		o.append(func() -> void: m.peu = man(self, VaseMan.MARSHALS.peukestas, Vector2(1660, -40), 2.9, -2.02, true))
		o.append(func() -> void: m.per = man(self, VaseMan.MARSHALS.perdiccas, Vector2(1730, 1010), 3.2, -0.72, true))
		o.append(func() -> void: m.pto = man(self, VaseMan.MARSHALS.ptolemy, Vector2(-90, 960), 3.2, 0.74))
		o.append(func() -> void: ear = group(self); art(ear, _ear))
		return o
	static func _ear(k: VaseInk) -> void:
		# the side of Ptolemy's head: temple and cheek, the curls over the ear, the edge of the beard
		k.solid("M -700 -900 L 900 -900 L 900 620 C 760 700 560 690 380 640 C 240 760 40 800 -160 760 C -420 720 -640 640 -760 480 Z", T, 12.0)
		k.shape("M -700 -900 L 900 -900 L 900 -430 C 780 -360 640 -330 520 -350 C 420 -330 340 -300 280 -340 C 180 -400 60 -420 -40 -396 C -120 -372 -170 -320 -200 -250 C -250 -120 -240 60 -210 200 C -190 320 -210 430 -290 500 C -420 520 -560 440 -700 260 Z", K)
		var rng := RandomNumberGenerator.new(); rng.seed = 11
		for r in 16:
			for c in 20:
				var p := Vector2(-720 + c * 88 + (r % 2) * 44, -880 + r * 82) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
				var in_hair := (p.y < -480 - maxf(0, absf(p.x - 90) - 260) * 0.0 and p.x > -230) or (p.x < -300 and p.y < 300 + (p.x + 700) * 0.4) or (p.x <= -230 and p.y < -200)
				if not in_hair: continue
				var q := PackedVector2Array()
				var a0 := rng.randf() * TAU
				for s in 17: q.append(p + Vector2.from_angle(a0 + s / 16.0 * 7.6) * 36.0 * (1.0 - s / 16.0 * 0.78))
				k.stroke(VaseInk.smooth(q, false, k.px), T, 5.5, 0.5)
		# raised curls along the edge of the hair
		var edge := VaseInk.path("M 860 -420 R 700 -340 520 -350 390 -318 280 -340 120 -404 -40 -396 -150 -340 -210 -230 -244 -60 -236 90 -206 230 -204 340 -262 480", k.px)[0]
		var walked := 0.0
		for i in range(1, edge.size()):
			walked += edge[i].distance_to(edge[i - 1])
			if walked > 62.0:
				walked = 0.0
				k.dot(edge[i], 35, K); k.ring(edge[i], 22, 6.0, T); k.dot(edge[i], 6, T)
		# the ear itself
		k.shape("M -120 -190 C -90 -330 60 -390 200 -350 C 330 -310 390 -190 366 -60 C 350 40 290 100 262 180 C 236 262 214 330 130 372 C 50 404 -30 370 -50 290 C -64 220 -40 170 -56 100 C -76 10 -140 -70 -120 -190 Z", T)
		k.line("M -84 52 C -112 -20 -138 -100 -120 -190 C -90 -330 60 -390 200 -350 C 330 -310 390 -190 366 -60 C 350 40 290 100 262 180 C 236 262 214 330 130 372 C 50 404 -30 370 -50 290 C -54 250 -48 226 -50 196", 15.0, K, 0.55)
		# the rolled rim, turning in over the hollow
		k.line("M -46 -78 C -60 -150 -40 -238 50 -278 C 150 -318 268 -270 296 -168 C 318 -80 280 0 236 62 C 214 96 204 120 200 146", 10.0, K, 0.7)
		k.line("M -46 -78 C -30 -50 0 -46 26 -58", 9.0, K, 0.7)
		# the inner fold and its fork
		k.line("M 60 -206 C 130 -232 206 -196 214 -128 C 222 -60 186 -6 156 44 C 132 90 126 134 100 160", 9.0, K, 0.7)
		k.line("M 34 -150 C 90 -166 134 -146 148 -104", 6.0, K, 0.8)
		# the hollow, the small flap in front, the notch
		k.shape("M 10 -20 C 50 -60 116 -50 128 -6 C 138 40 104 92 86 128 C 72 152 46 160 34 140 C 22 116 44 92 36 66 C 28 38 -6 16 10 -20 Z", K)
		k.line("M 26 -36 C 70 -58 110 -44 114 -4 C 116 34 92 74 74 108", 4.5, VaseInk.T, 0.7)
		k.solid("M -64 -8 C -20 -14 26 10 38 58 C 44 92 26 118 -4 120 C -34 118 -50 96 -56 70 Z", T, 9.0)
		k.fill(VaseInk.path("M -84 -30 L -54 -4 L -44 60 L -48 112 L -96 90 Z", k.px)[0], T)
		k.line("M 4 120 C 18 150 44 176 76 176 C 96 174 108 162 114 146", 8.0, K, 0.7)
		# the lobe
		k.line("M -8 236 C 20 262 66 268 104 246", 5.0, K, 0.85); k.line("M -20 310 C 6 336 48 346 84 332", 4.0, Color(K, 0.8), 0.85)
		k.line("M 300 -230 C 338 -170 340 -90 316 -20", 30.0, Color(T3, 0.9), 0.85)
		k.line("M -86 -190 C -50 -300 80 -350 190 -316", 26.0, Color(T3, 0.9), 0.85)
		k.line("M 20 350 C 70 366 120 350 150 316", 22.0, Color(T3, 0.8), 0.85)
		# cheek, jaw and beard
		k.shape("M 900 420 C 760 470 640 500 520 480 C 440 470 390 420 350 330 C 330 420 330 520 370 640 C 560 690 760 700 900 620 Z", K)
		for r in 4:
			for i in 9:
				var p := Vector2(390 + i * 60 + r * 14, 440 + r * 52 + absf(i - 3) * 8)
				k.stroke(VaseInk.smooth(PackedVector2Array([p, p + Vector2(16, 18), p + Vector2(20, 40), p + Vector2(36, 56)]), false, k.px), T, 4.5, 0.7)
		k.line("M 420 -240 C 480 -150 500 -40 470 80", 5.0, Color(K, 0.35), 0.9)
		k.line("M 560 -180 C 620 -130 700 -120 780 -140", 8.0, K, 0.8)
	func at(t: float) -> void:
		film.fever = 0.55
		film.level = 0.5
		film.open = 1.0
		# they lean in and wait
		var lean := out(t, -0.4, 1.0)
		var dirs := {"leo": Vector2(0.86, 0.5), "peu": Vector2(-0.86, 0.45), "per": Vector2(-0.7, -0.7), "pto": Vector2(0.7, -0.7)}
		var n := 0
		for k: String in dirs:
			var d: Dictionary = m[k]
			(d.all as Node2D).position = d.pos - dirs[k] * 120.0 * (1.0 - lean) + Vector2(sin(t * 1.3 + n * 2.0), cos(t * 1.1 + n)) * 3.0
			(d.neck as Node2D).rotation = 0.10 * lean + 0.02 * sin(t * 1.7 + n * 1.3)
			n += 1
		# Ptolemy goes out of the frame and his ear comes down over everything
		var dn := body(t, 1.0, 1.75, 0.05)
		var up := body(t, 3.7, 4.45, 0.05)
		(m.pto.all as Node2D).position += Vector2(-300, 40) * sm(t, 0.7, 1.15) + Vector2(300, -40) * sm(t, 4.3, 4.95)
		ear.visible = t > 0.95 and t < 4.6
		ear.position = Vector2(760, 470) + Vector2(140, -1320) * (1.0 - dn + up) + Vector2(sin(t * 0.8) * 5.0, sin(t * 1.3) * 4.0)
		ear.rotation = -0.16 + 0.05 * (dn - up)
		ear.scale = Vector2.ONE * (1.06 + 0.03 * sm(t, 1.6, 3.6))
		# behind it the others look at one another
		(m.leo.neck as Node2D).rotation -= 0.16 * sm(t, 3.9, 4.4)
		look(m.leo, Vector2(1.4, -1.2) * sm(t, 3.8, 4.1))
		(m.peu.neck as Node2D).rotation -= 0.16 * sm(t, 4.1, 4.6)
		look(m.peu, Vector2(1.2, -1.6) * sm(t, 4.0, 4.3))
		(m.per.neck as Node2D).rotation -= 0.20 * sm(t, 4.0, 4.45) - 0.40 * sm(t, 5.05, 5.55)
		look(m.per, Vector2(1.0, -2.2) * sm(t, 3.9, 4.2) * (1.0 - sm(t, 4.9, 5.1)) + Vector2(-0.6, 3.6) * sm(t, 4.95, 5.2))

## no breath
class Mirror extends VaseShot:
	var pto := {}
	var hand: Node2D
	var fog: Node2D
	func steps() -> Array[Callable]:
		return [func() -> void: art(self, Ceiling._walls), func() -> void: pto = man(self, VaseMan.MARSHALS.ptolemy, Vector2(1500, 330), 3.0, -1.18, true),
			func() -> void:
				hand = group(self)
				art(hand, func(k: VaseInk) -> void: VaseProps.mirror(k, 330)),
			func() -> void: fog = group(hand); art(fog, func(k: VaseInk) -> void: VaseProps.breath(k, 215)),
			func() -> void:
				# his fist on the handle, the arm going up to him
				art(hand, func(k: VaseInk) -> void: k.xf = Transform2D(-PI / 2 - 0.02, Vector2(560, 6)); VaseHand.grip(k, T, 1000.0), Vector2.ZERO, 1.0)]
	func at(t: float) -> void:
		film.fever = 0.5 * (1.0 - sm(t, 2.0, 5.2))
		film.level = 0.5
		film.open = 1.0
		var come := body(t, -0.25, 0.75, 0.05)
		var still := 1.0 - sm(t, 3.5, 5.0)
		hand.position = Vector2(690, 690) + Vector2(420, 560) * (1.0 - come) + Vector2(sin(t * 1.7) * 4.0, sin(t * 2.3) * 3.0) * still
		hand.rotation = -0.10 + 0.25 * (1.0 - come)
		(pto.all as Node2D).position = pto.pos + Vector2(150, -130) * (1.0 - out(t, -0.3, 0.9)) + Vector2(0, sin(t * 1.4) * 4.0) * still
		(pto.neck as Node2D).rotation = 0.14 + 0.05 * sm(t, 4.6, 5.4)
		look(pto, Vector2(0.4, 2.4))
		# three breaths, each smaller. The fourth doesn't come
		var a := 0.0
		var s := 0.5
		for b: Array in [[0.95, 1.55, 2.2, 1.0], [2.35, 2.85, 3.4, 0.68], [3.65, 4.05, 4.55, 0.36]]:
			var g := sm(t, b[0], b[1]) - sm(t, b[1] + 0.1, b[2])
			if g > 0.0: a = g * (0.55 + 0.45 * float(b[3])); s = float(b[3]) * (0.72 + 0.28 * sm(t, b[0], b[1]))
		fog.visible = a > 0.002
		fog.modulate.a = a
		fog.scale = Vector2.ONE * s

## the coin, and the hand over his eyes
class Fare extends VaseShot:
	var hold: Node2D
	var faces: Array[Node2D] = []
	var spin: Node2D
	var glint: Node2D
	var palm: Node2D
	func steps() -> Array[Callable]:
		return [func() -> void: art(self, Ceiling._walls),
			func() -> void:
				hold = group(self)
				spin = group(hold, Vector2(-26, 0))
				for o in 2: faces.append(art(spin, func(k: VaseInk) -> void: VaseProps.coin(k, o == 0), Vector2.ZERO, 1.0, 0.0, 2.2))
				glint = art(spin, func(k: VaseInk) -> void: k.shape("M -30 -34 L -10 -44 L 16 30 L -6 40 Z", Color(W, 0.95)); k.shape("M -2 -46 L 6 -47 L 30 20 L 24 28 Z", Color(W, 0.8)), Vector2.ZERO, 1.0, 0.0, 2.2),
			func() -> void: art(hold, func(k: VaseInk) -> void: VaseHand.pinch(k), Vector2(0, 0), 1.0, 0.0, 2.2),
			func() -> void:
				palm = group(self)
				art(palm, func(k: VaseInk) -> void:
					var h := VaseHand.hand(k, VaseHand.EASY, false, T, 420.0)
					VaseHand.creases(k, h), Vector2(0, 120), 5.4)]
	func at(t: float) -> void:
		film.fever = 0.0
		film.level = 0.66
		# it comes toward us, turns over once in his fingers, and goes in under the edge of what we can see
		var come := sm(t, -0.3, 1.5)
		var go := ins(t, 1.7, 2.45)
		hold.visible = t < 2.6
		hold.scale = Vector2.ONE * (1.0 + 1.5 * come + 0.5 * go)
		hold.position = Vector2(1080, 60).lerp(Vector2(770, 400), come) + Vector2(20, 1050) * go
		hold.rotation = -0.2 + 0.2 * come + 0.1 * go
		var a := PI * sm(t, 0.75, 1.45)
		spin.scale = Vector2(maxf(absf(cos(a)), 0.05), 1.0)
		faces[0].visible = a > PI / 2
		faces[1].visible = a <= PI / 2
		glint.visible = t > 1.02 and t < 1.34
		glint.modulate.a = 1.0 - absf(t - 1.18) / 0.16
		# the palm comes down from the brow and the lids go with it
		var dn := body(t, 2.75, 3.75, 0.03)
		var drag := sm(t, 3.8, 5.0)
		palm.visible = t > 2.7
		palm.position = Vector2(900, -1750).lerp(Vector2(790, -40), dn) + Vector2(-20, 1900) * drag
		palm.rotation = PI + 0.16 - 0.1 * dn
		palm.scale = Vector2.ONE * (0.92 + 0.1 * dn)
		film.open = lerpf(1.0, SLIT, sm(t, 3.95, 4.9))

const SLIT := 0.098

## an hour behind lids that didn't quite close
class DeadHour extends VaseShot:
	var room: Node2D
	var mine: Node2D
	var roll: Array[Node2D] = []
	var ring_: Node2D
	var cup: Node2D
	var draw_: Node2D
	var cut: Node2D
	var coast: Node2D
	var stroke_: Node2D
	var thief: Array[Node2D] = []
	var big: Node2D
	var bigring: Array[Node2D] = []
	var shade: Node2D
	const COAST := "M 520 588 R 560 582 600 590 640 584 668 592 700 586 742 594 790 586 830 592 880 584 930 590 980 586"
	func steps() -> Array[Callable]:
		return [func() -> void: art(self, _table), func() -> void: _mine_make(), func() -> void: _others(), func() -> void: _thieves(), func() -> void: _big()]
	static func _table(k: VaseInk) -> void:
		# a low table by the bed, its top just at the height of his eyes, wine all over it
		k.fill(PackedVector2Array([Vector2(-200, 556), Vector2(1800, 556), Vector2(1800, 604), Vector2(-200, 604)]), K)
		k.stroke(PackedVector2Array([Vector2(-200, 552), Vector2(1800, 552)]), T, 3.0, 0.0)
		k.stroke(PackedVector2Array([Vector2(-200, 616), Vector2(1800, 616)]), T, 5.0, 0.0)
		k.stroke(PackedVector2Array([Vector2(-200, 626), Vector2(1800, 626)]), PUR, 7.0, 0.0)
		k.line("M 424 580 C 500 562 640 566 760 564 C 900 558 1040 562 1096 577 C 1128 590 1040 604 930 604 C 780 608 600 606 500 604 C 432 602 392 591 424 580", 3.0, T, 0.0)
		k.shape("M 430 580 C 500 566 640 570 760 568 C 900 562 1040 566 1090 578 C 1120 588 1040 600 930 600 C 780 604 600 602 500 600 C 440 598 400 590 430 580 Z", Color("#5a1a30"))
		k.line("M 470 577 C 560 570 640 572 720 571", 2.4, Color("#8c3a4c"), 0.8)
	func _others() -> void:
		cup = group(self, Vector2(1190, 600)); art(cup, func(k: VaseInk) -> void: VaseProps.cup(k), Vector2.ZERO, 0.8)
		# the coast of the world, as a finger leaves it in the wine
		coast = Node2D.new(); add_child(coast)
		coast.draw.connect(_draw_coast)
		draw_ = group(self); cut = group(self)
		for g: Node2D in [draw_, cut]:
			art(g, func(k: VaseInk) -> void:
				var f := VaseHand.finger(Vector2(120, -210), [198.0, 206.0, 214.0], [96.0, 74.0, 56.0], [34.0, 30.0, 26.0, 19.0], k.px)
				var o: Vector2 = -f[1][3]
				f = VaseHand.finger(Vector2(120, -210) + o, [198.0, 206.0, 214.0], [96.0, 74.0, 56.0], [34.0, 30.0, 26.0, 19.0], k.px)
				k.loop(f[0], K, 6.0); k.fill(f[0], T)
				for i in [1, 2]:
					var uu: Vector2 = (f[2][i - 1] + f[2][i]).normalized()
					var s := Vector2(-uu.y, uu.x) * 24.0
					VaseHand._bow(k, f[1][i] - s * 0.9, f[1][i] + s * 0.2, uu * -5.0, 2.2)
				VaseHand.nail(k, f[1][3] + Vector2(-6, 1), f[2][2], 14.0), Vector2.ZERO, 1.0)
		(cut.get_child(0) as Node2D).scale = Vector2(-1.1, 1.1)
	func _mine_make() -> void:
		mine = group(self)
		# our own right hand on the coverlet, side on: as it lay, and as they left it
		roll.append(art(mine, func(k: VaseInk) -> void: _side(k, false)))
		roll.append(art(mine, func(k: VaseInk) -> void: _side(k, true)))
		ring_ = group(mine)
		art(ring_, func(k: VaseInk) -> void: VaseProps.ring_near(k, 21, 5, 12), Vector2.ZERO, 1.0, PI / 2)
	static func _side(k: VaseInk, up: bool) -> void:
		var skin: PackedVector2Array
		if not up:
			# palm down, the back of it and two knuckles toward us
			skin = VaseInk.path("M 1900 548 C 1700 556 1400 568 1160 572 C 1080 566 1010 574 950 586 C 900 594 840 596 780 604 C 730 610 668 618 640 628 C 622 636 632 646 652 646 L 1900 700 Z", k.px)[0]
			var fs := [[Vector2(980, 604), [-94.0, -97.0, -101.0], [112.0, 74.0, 52.0], [24.0, 21.5, 19.0, 15.0]], [Vector2(1000, 618), [-91.0, -95.0, -99.0], [122.0, 82.0, 56.0], [25.0, 22.0, 20.0, 15.5]]]
			k.loop(skin, K, 6.0); k.fill(skin, T)
			for f: Array in fs:
				var g := VaseHand.finger(f[0], f[1], f[2], f[3], k.px)
				k.loop(g[0], K, 5.0); k.fill(g[0], T)
				k.fill(VaseInk.path("M 960 582 L 1060 580 L 1080 648 L 970 646 Z", k.px)[0], T)
				for i in [1, 2]: VaseHand._bow(k, g[1][i] + Vector2(-4, -18), g[1][i] + Vector2(-2, -2), Vector2(-6, 0), 2.0); VaseHand._bow(k, g[1][i] + Vector2(6, -18), g[1][i] + Vector2(7, -3), Vector2(6, 0), 1.6)
				VaseHand.nail(k, g[1][3] + Vector2(-2, -6), g[2][2], 10.0)
			k.line("M 1000 588 C 1020 578 1050 580 1064 594", 2.4, K, 0.7)
			k.line("M 1080 588 C 1160 592 1240 588 1330 584", 1.8, Color(K, 0.7), 0.9)
		else:
			# rolled over: the palm up, the fingers loose and curled at the ceiling
			for f: Array in [[Vector2(930, 610), [-66.0, -28.0, 12.0], [84.0, 56.0, 40.0], [22.0, 20.0, 18.0, 14.0]], [Vector2(950, 612), [-76.0, -40.0, -2.0], [96.0, 64.0, 46.0], [23.0, 21.0, 19.0, 15.0]], [Vector2(968, 618), [-84.0, -50.0, -14.0], [98.0, 66.0, 48.0], [24.0, 22.0, 20.0, 15.5]]]:
				var g := VaseHand.finger(f[0], f[1], f[2], f[3], k.px)
				k.loop(g[0], K, 5.0); k.fill(g[0], T)
				for i in [1, 2]:
					var uu: Vector2 = (g[2][i - 1] + g[2][i]).normalized()
					var s := Vector2(-uu.y, uu.x) * 20.0
					VaseHand._bow(k, g[1][i] - s * 0.1, g[1][i] + s * 0.86, uu * -4.0, 1.9)
			skin = VaseInk.path("M 1900 566 C 1700 574 1440 588 1210 590 C 1160 588 1130 574 1090 576 C 1050 582 1010 596 960 594 C 920 596 900 612 908 634 L 930 660 L 1900 700 Z", k.px)[0]
			k.loop(skin, K, 5.0); k.fill(skin, T)
			k.fill(VaseInk.path("M 900 600 L 990 590 L 1000 650 L 920 650 Z", k.px)[0], T)
			var th := VaseHand.finger(Vector2(1110, 604), [-62.0, -84.0, -92.0], [62.0, 60.0, 46.0], [28.0, 23.0, 21.0, 16.0], k.px)
			k.loop(th[0], K, 5.0); k.fill(th[0], T)
			k.fill(VaseInk.path("M 1080 584 L 1140 580 L 1150 640 L 1090 644 Z", k.px)[0], T)
			VaseHand._bow(k, th[1][2] + Vector2(0, -20), th[1][2] + Vector2(4, 12), Vector2(-5, 0), 1.9)
			k.line("M 1090 600 C 1060 612 1020 620 980 620", 2.6, K, 0.8)
			k.line("M 1216 594 C 1220 610 1220 626 1214 640", 2.4, K, 0.7); k.line("M 1234 592 C 1238 610 1238 626 1232 642", 1.8, K, 0.7)
	func _thieves() -> void:
		# two strangers' fingers, one hand to hold us by the wrist and one to work the ring off
		for side in 2:
			var g := group(self)
			art(g, func(k: VaseInk) -> void:
				for i in ([2, 1, 0] if side == 0 else [1, 0]):
					var f := VaseHand.finger(Vector2(-i * 44.0, -190), [182.0 - i * 2.0, 178.0, 170.0], [94.0, 70.0, 52.0], [30.0, 27.0, 24.0, 18.0], k.px)
					k.loop(f[0], K, 6.0); k.fill(f[0], T3 if side == 0 else T)
					for q in [1, 2]:
						VaseHand._bow(k, f[1][q] + Vector2(-18, -4), f[1][q] + Vector2(18, -4), Vector2(0, -7), 2.0)
						VaseHand._bow(k, f[1][q] + Vector2(-16, 5), f[1][q] + Vector2(16, 5), Vector2(0, 6), 1.5)
					VaseHand.nail(k, f[1][3], f[2][2], 18.0), Vector2.ZERO, 1.0)
			thief.append(g)
	func _big() -> void:
		# Perdiccas: a thick finger, a purple cuff, and the ring too big for it
		big = group(self)
		bigring.append(art(big, func(k: VaseInk) -> void: VaseProps.ring_far(k, 52, 15, 15), Vector2(0, 0)))
		art(big, func(k: VaseInk) -> void:
			for q: Array in [[Vector2(150, -24), 0.94], [Vector2(74, -40), 1.0], [Vector2(-76, -30), 0.95]]:
				var f0 := VaseHand.finger(q[0] + Vector2(0, -120), [180.0, 177.0, 172.0], [120.0 * q[1], 74.0, 54.0], [37.0, 35.0, 31.0, 23.0], k.px)
				k.loop(f0[0], K, 6.0); k.fill(f0[0], T)
				for i in [1, 2]: VaseHand._bow(k, f0[1][i] + Vector2(-22, -4), f0[1][i] + Vector2(22, -4), Vector2(0, -7), 2.0); VaseHand._bow(k, f0[1][i] + Vector2(-20, 6), f0[1][i] + Vector2(20, 6), Vector2(0, 7), 1.6)
				VaseHand.nail(k, f0[1][3], f0[2][2], 22.0)
			var f := VaseHand.finger(Vector2(0, -160), [181.0, 178.0, 176.0], [134.0, 80.0, 58.0], [39.0, 37.0, 33.0, 24.0], k.px)
			k.loop(f[0], K, 6.0); k.fill(f[0], T)
			for i in [1, 2]: VaseHand._bow(k, f[1][i] + Vector2(-24, -5), f[1][i] + Vector2(24, -5), Vector2(0, -8), 2.2); VaseHand._bow(k, f[1][i] + Vector2(-22, 6), f[1][i] + Vector2(22, 6), Vector2(0, 8), 1.7)
			VaseHand.nail(k, f[1][3], f[2][2], 23.0)
			k.solid("M -190 -420 L 250 -420 L 230 -170 C 210 -110 -120 -110 -130 -160 Z", T, 6.0)
			for x in [-76.0, 0.0, 76.0, 150.0]: VaseHand._bow(k, Vector2(x - 22, -132), Vector2(x + 22, -132), Vector2(0, 14), 2.4)
			k.solid("M -260 -700 L 340 -700 L 300 -330 C 180 -296 -110 -296 -224 -330 Z", PUR, 6.0)
			for x in [-160.0, -60.0, 60.0, 180.0]: k.line("M %.1f -690 C %.1f -560 %.1f -440 %.1f -330" % [x, x - 20, x + 16, x], 3.0, Color("#c98a9a"), 0.7))
		bigring.append(art(big, func(k: VaseInk) -> void: VaseProps.ring_near(k, 52, 15, 15), Vector2(0, 0)))
	var _drawn := 0.0
	func _draw_coast() -> void:
		var line := VaseInk.path(COAST, 1.0)[0]
		var n := int(line.size() * _drawn)
		if n > 1: coast.draw_polyline(line.slice(0, n), W, 4.0, true)
	func at(t: float) -> void:
		film.fever = 0.0
		film.level = 0.66
		# he can't move them, but they tremble when the ring goes
		film.open = SLIT + 0.05 * (sm(t, 5.9, 6.4) - sm(t, 10.6, 11.0)) + 0.002 * sin(t * 2.0)
		# the lamp's shadows jump: time has passed
		var day := 0 if t < 2.0 else 1 if t < 5.55 else 2
		film.dull = [0.0, 0.10, 0.20][day]
		cup.visible = t > 0.5
		cup.position = Vector2(1200, 596) + Vector2(16, -190) * (1.0 - ins(t, 0.6, 1.05)) + Vector2(-46, 0) * float(day == 2)
		cup.rotation = 0.05 * wob(t, 1.05, 5.0, 0.12)
		# a finger draws a coast in the wine
		var pen := sm(t, 2.35, 4.0)
		var line := VaseInk.path(COAST, 1.0)[0]
		var tip := line[clampi(int((line.size() - 1) * pen), 0, line.size() - 1)]
		if absf(pen - _drawn) > 0.001: _drawn = pen; coast.queue_redraw()
		draw_.visible = t > 1.9 and t < 4.7
		draw_.position = tip + Vector2(0, -3) + Vector2(60, -230) * (1.0 - sm(t, 2.0, 2.35) + sm(t, 4.1, 4.6))
		# and another man's finger goes through it
		var slash := sm(t, 4.55, 4.95)
		cut.visible = t > 4.0 and t < 5.6
		cut.position = Vector2(760, 566).lerp(Vector2(700, 604), slash) + Vector2(-120, -240) * (1.0 - sm(t, 4.2, 4.5) + sm(t, 5.1, 5.5))
		coast.modulate.a = 1.0
		if stroke_ == null:
			stroke_ = art(self, func(k: VaseInk) -> void: k.line("M 766 564 C 750 578 728 590 700 604", 15.0, Color("#5a1a30"), 0.2); k.line("M 772 564 C 756 578 734 590 708 604", 3.0, W, 0.4))
			move_child(stroke_, coast.get_index() + 1)
		stroke_.visible = slash > 0.6
		# they take our hand
		var on := sm(t, 5.75, 6.2)
		var pull := sm(t, 6.45, 7.75)
		var jerk := sin(clampf(pull, 0.0, 1.0) * PI * 3.0) * 7.0 * (1.0 - pull)
		var lift := sm(t, 6.0, 6.4) - sm(t, 7.95, 8.22)
		var over := t > 8.0
		roll[0].visible = not over
		roll[1].visible = over
		mine.position = Vector2(jerk, -16.0 * lift + (3.0 * wob(t, 8.2, 6.0, 0.1)))
		mine.rotation = 0.0
		var slip := Vector2(884, 604).lerp(Vector2(700, 622), pow(pull, 1.5))
		ring_.visible = t < 7.9
		ring_.position = slip + Vector2(0, -170) * ins(t, 7.72, 7.95)
		thief[0].visible = t > 5.6 and t < 8.6
		thief[0].position = Vector2(1130, 604) + Vector2(60, -260) * (1.0 - on + sm(t, 7.95, 8.3)) + mine.position
		thief[1].visible = thief[0].visible
		thief[1].position = Vector2(slip.x + 14, 596) + Vector2(-40, -260) * (1.0 - on + ins(t, 7.7, 8.0)) + Vector2(jerk, 0)
		thief[1].rotation = 0.10 + 0.05 * jerk * 0.2
		# and put it on another man
		var show_ := sm(t, 8.45, 8.95)
		big.visible = t > 8.3
		big.position = Vector2(560, 560) + Vector2(-30, -520) * (1.0 - show_) + Vector2(-16, 560) * sm(t, 10.05, 10.95)
		big.rotation = 0.10 * (1.0 - show_) + 0.02 * sin(t * 2.0)
		var push := sm(t, 9.0, 9.7)
		var hang := wob(t, 9.7, 1.5, 0.7)
		for i in 2:
			var r := bigring[i]
			r.position = Vector2(5 * hang, lerpf(150.0, 34.0, push) + 10.0 * sm(t, 9.7, 9.95))
			r.rotation = 0.16 * hang + 0.12 * sm(t, 9.6, 9.9)

## THE EYES, FROM INSIDE
class Woken extends VaseShot:
	const SEATS := [      ## who, his waist, size, turn, facing left, when he stops
		["ptolemy", Vector2(-150, 740), 2.15, 1.20, false, 0.0],
		["lysimachos", Vector2(-10, 80), 1.9, 2.18, true, 5.2],
		["leonnatos", Vector2(560, -130), 1.85, 2.86, false, 5.7],
		["seleukos", Vector2(1110, -130), 1.85, -2.80, true, 6.2],
		["peukestas", Vector2(1640, 120), 1.95, -2.10, false, 6.7],
		["eumenes", Vector2(1660, 640), 2.0, -1.26, true, 7.2]]
	## where the eye we go into is on the screen when the shot ends
	static func eye_at() -> Vector2:
		var c := Vector2(1010, 1010) + VaseEyes.PER_EYE * 2.35
		return MID + (c - MID - Vector2(-96, 30)) * 1.10
	var men: Array[Dictionary] = []
	var arms: Array[Node2D] = []
	var per := {}
	var per_all: Node2D
	var front: Node2D
	var arm: Node2D
	var ring_: Array[Node2D] = []
	var gaze: Node2D
	var wall: Node2D
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: gaze = group(self); wall = art(gaze, Ceiling._walls)]
		for i in SEATS.size():
			o.append(func() -> void:
				var s: Array = SEATS[i]
				var d := man(gaze, VaseMan.MARSHALS[s[0]], s[1], s[2], s[3], s[4])
				men.append(d)
				arms.append(_arm(d.all, i)))
		o.append(func() -> void:
			per_all = group(gaze)
			per = man(per_all, VaseMan.MARSHALS.perdiccas, Vector2(1010, 1010), 2.35, -0.10, true))
		o.append(func() -> void: front = group(per_all, Vector2(1010, 1010)); art(front, func(k: VaseInk) -> void: VaseEyes.perdiccas(k), Vector2.ZERO, 2.35))
		o.append(_pointing)
		return o
	func _arm(p: Node, i: int) -> Node2D:
		# each of them is telling the rest what he thinks: an arm from the shoulder with the hand open or pointing
		var a := group(p, Vector2(-18, -116))
		art(a, func(k: VaseInk) -> void:
			k.xf = Transform2D(-1.05, Vector2.ZERO); VaseMan.limb(k, 78, 18, 14, 4)
			var el := Vector2(78, 0).rotated(PI / 2 - 1.05)
			k.xf = Transform2D(-2.15, el); VaseMan.limb(k, 74, 14, 9, 3)
			var wr := el + Vector2(74, 0).rotated(PI / 2 - 2.15)
			var px := k.px
			k.px = px / 0.26
			k.xf = Transform2D(-2.15 + PI + 0.12, wr) * Transform2D(0, Vector2(-0.26 if i % 2 else 0.26, 0.26), 0, Vector2.ZERO)
			var pose := {"f": [[-4, 0, 2], [14, 90, 150], [22, 96, 160], [30, 100, 160]], "thumb": [-20, 20, 40], "len": [[1, 1, 1], [0.7, 0.5, 0.4], [0.7, 0.5, 0.4], [0.7, 0.5, 0.4]]} if i % 3 == 1 else VaseHand.OPEN
			var h := VaseHand.hand(k, pose, i % 2 == 0, T, 0.0, 1.1)
			if i % 3 != 1: VaseHand.finger_lines(k, h, i % 2 == 0)
			k.px = px, Vector2.ZERO, 1.0, 0.0, 1.9)
		return a
	func _pointing() -> void:
		# Perdiccas has his arm right across us
		arm = group(gaze, Vector2(905, 905))
		art(arm, func(k: VaseInk) -> void:
			k.solid("M 60 120 C 20 40 -60 -40 -150 -96 L -196 -20 C -130 30 -70 110 -40 210 Z", PUR, 7.0)
			for s: String in ["M 30 120 C -20 40 -90 -20 -164 -66", "M 0 160 C -50 70 -110 10 -176 -44"]: k.line(s, 3.0, Color("#c98a9a"), 0.7)
			k.solid("M -148 -92 C -230 -140 -330 -190 -420 -222 L -448 -160 C -360 -120 -270 -70 -194 -22 Z", T, 7.0)
			k.line("M -190 -70 C -260 -110 -330 -146 -400 -176", 2.4, Color(K, 0.7), 0.9)
			k.xf = Transform2D(-1.17, Vector2(-430, -190)) * Transform2D(0, Vector2(0.78, 0.78), 0, Vector2.ZERO), Vector2.ZERO)
		ring_.append(group(arm))
		art(arm, func(k: VaseInk) -> void:
			k.xf = Transform2D(-1.17, Vector2(-430, -190)) * Transform2D(0, Vector2(0.64, 0.64), 0, Vector2.ZERO)
			var h := VaseHand.hand(k, {"f": [[-6, -2, 0], [10, 20, 30], [16, 26, 36], [26, 34, 40]], "thumb": [-34, -10, 6], "len": [[1, 1, 1], [0.62, 0.4, 0.3], [0.58, 0.4, 0.3], [0.6, 0.4, 0.3]]}, true, T, 0.0, 1.16)
			VaseHand.finger_lines(k, h, true), Vector2.ZERO)
		ring_.append(group(arm))
		for i in 2: art(ring_[i], func(k: VaseInk) -> void: (VaseProps.ring_far(k, 24, 8, 11) if i == 0 else VaseProps.ring_near(k, 24, 8, 11)), Vector2.ZERO, 1.0, 0.0, 3.0)
	func at(t: float) -> void:
		film.fever = 0.0
		film.level = lerpf(0.66, 0.5, sm(t, 0.6, 2.8))
		film.open = VaseBed.SLIT * (1.0 - sm(t, 0.0, 0.45)) + out(t, 3.0, 3.4)
		film.dull = 0.0
		if t < 2.8: return
		# our eyes go to the ring, hard, and stay
		var to := sm(t, 4.4, 4.62)
		var zoom := 1.0 + 0.10 * to
		gaze.scale = Vector2.ONE * zoom
		gaze.position = MID - (MID + Vector2(-96, 30) * to) * zoom + Vector2(-4, 2) * wob(t, 4.62, 9.0, 0.08)
		for i in men.size():
			var s: Array = SEATS[i]
			var d := men[i]
			var stop: float = s[5]
			var q := 1.0 - sm(t, stop - 0.05, stop + 0.18)       # still talking
			var seen := sm(t, stop - 0.12, stop + 0.22)
			var beat := t * (1.9 + 0.23 * i) + i * 1.7
			(d.jaw as Node2D).rotation = maxf(0.0, sin(beat * 5.0) * 0.6 + sin(beat * 8.3) * 0.5) * 0.20 * q + 0.07 * seen * (1.0 if i else 0.0)
			(d.neck as Node2D).rotation = (sin(beat * 1.3) * 0.09 + sin(beat * 2.9) * 0.035) * q + (0.16 if i else 0.18) * seen - 0.09 * body(t, stop + 0.05, stop + 0.4, 0.2) * float(i > 0)
			(d.all as Node2D).rotation = float(s[3]) + sin(beat * 0.9) * 0.025 * q
			look(d, Vector2(-0.6, 2.8) * seen + Vector2(sin(beat * 0.7) * 1.2, 0) * q)
			var a := arms[i]
			a.rotation = (0.9 if i == 1 else 0.55) + (sin(beat * 1.6) * 0.22 + sin(beat * 3.1) * 0.08) * q + 0.10 * seen
			a.visible = i > 0
		# Perdiccas has his back to it all, still talking, until nobody answers
		var pq := 1.0 - sm(t, 7.7, 7.85)
		var turn_ := sm(t, 8.05, 8.45)
		var b2 := t * 2.1
		(per.jaw as Node2D).rotation = maxf(0.0, sin(b2 * 5.4) * 0.6 + sin(b2 * 8.7) * 0.5) * 0.20 * pq + 0.05 * (1.0 - pq)
		(per.neck as Node2D).rotation = sin(b2 * 1.4) * 0.07 * pq + 0.10 * (1.0 - pq)
		var prof: Node2D = per.all
		prof.visible = turn_ < 0.5
		front.visible = turn_ >= 0.5
		var squash := maxf(absf(cos(turn_ * PI)), 0.0) * 0.30 + 0.70
		prof.scale = Vector2(-2.35 * squash, 2.35)
		front.scale = Vector2(squash, 1.0)
		front.position = Vector2(1010 - 30 * (1.0 - turn_), 1010)
		var shake := (sin(b2 * 1.7) * 0.03 + sin(b2 * 3.7) * 0.014) * pq
		arm.rotation = 0.45 + shake - 0.02 * (1.0 - pq) + 0.012 * wob(t, 7.75, 7.0, 0.2)
		arm.scale = Vector2.ONE * 0.84
		# the ring hangs on the finger he points with, and then it doesn't
		var fd := Vector2.from_angle(-1.17 - deg_to_rad(94.0))
		var home := Vector2(-430, -190) + (Vector2(-74, -206) * 0.64).rotated(-1.17) + fd * 36.0
		var off := ins(t, 9.12, 9.45)
		var fall := ins(t, 9.38, 10.02)
		for i in 2:
			var r := ring_[i]
			r.position = home + fd * (190.0 * off + 5.0 * sin(b2 * 3.0) * pq) + Vector2(-70, 900) * fall
			r.rotation = fd.angle() - PI / 2 + 0.12 * sin(b2 * 2.3) * pq + 5.0 * fall
			r.scale = Vector2.ONE * (1.0 + 3.2 * fall)
