class_name VaseGames
## The painted scenes of the Funeral Games, by the rules of the opening: the king leaning over the table to say who won it, Menon
## shouting it to the army, the wreath going on, a captain staying behind to hold the rear, and one walking back into the
## firelight. Where the army stands goes by the chapter, so two of them running never look the same.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const DARK := Color("#5e3218")        ## clay a long way off, with hardly any light on it

const MEN := {
	"alexander": {"hair": "king", "dress": "cloak", "cloak": "#6a2a4c", "band": "#efe2c6", "lined": 1},
	"menon": {"hair": "short", "beard": 0, "dress": "linen"},
	"craterus": {"hair": "long", "beard": 2, "dress": "cloak", "cloak": "#8a4a22", "lined": 1},
	"seleucus": {"hair": "curls", "beard": 0, "dress": "cloak", "cloak": "#3f5f52", "lined": 1}}

static func man_of(id: String) -> Dictionary: return MEN[id] if MEN.has(id) else VaseMan.MARSHALS.get(id, MEN.menon)

## a company's captain as the film draws him, from the face on his card ("cap|helm|beard|age|long hair|crest|scar")
static func like(face: String) -> Dictionary:
	if not face.begins_with("cap|"): return man_of(face)
	var L := Portraits.look(face)
	var m := {"hair": "long" if int(L.hair) else "curls" if int(L.beard) == 1 else "short", "beard": int(L.beard), "dress": "linen", "crest": str(L.crest),
		"hold": {"phryg": "phryg", "cor": "cor", "attic": "attic", "cap": "pilos"}.get(L.helm, "attic")}
	if int(L.age) >= 2: m.grey = 1
	if int(L.age) >= 1: m.lined = 1
	if int(L.scar): m.scar = 1
	return m

# ------------------------------------------------------------------ pieces

## one of the helmets, on the head it belongs to (the head's own measure)
static func helmed(k: VaseInk, kind: String, crest: Color) -> void:
	var was := k.xf
	k.xf = was * Transform2D(-0.04, Vector2(1.10, 1.10), 0.0, Vector2(97, 60))
	VaseMan.helmet(k, kind, crest)
	k.xf = was

## a wreath of gold leaves round a head
static func laurel(k: VaseInk) -> void:
	k.line("M 70 80 C 84 66 106 59 129 60", 2.6, VaseInk.GOLD2, 0.0)
	var a := Vector2(70, 80); var b := Vector2(84, 66); var c := Vector2(106, 59); var d := Vector2(129, 60)
	for i in 9:
		var f := i / 8.0
		var p := a.bezier_interpolate(b, c, d, f)
		var dir := (a.bezier_interpolate(b, c, d, minf(1.0, f + 0.05)) - a.bezier_interpolate(b, c, d, maxf(0.0, f - 0.05))).angle()
		for s: float in [-1.0, 1.0]:
			var at := p + Vector2.from_angle(dir + s * 1.0) * 6.4
			k.dot(at, 8.6, K, 4.4, dir + s * 0.62)
			k.dot(at, 7.2, VaseInk.GOLD, 3.0, dir + s * 0.62)

static func spear(k: VaseInk, x: float, y0: float, y1: float, w := 7.0, col := T) -> void:
	k.stroke(PackedVector2Array([Vector2(x, y0), Vector2(x, y1)]), K, w + 5.0, 0.0)
	k.stroke(PackedVector2Array([Vector2(x, y0), Vector2(x, y1)]), col, w, 0.0)
	k.solid("M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f Z" % [x, y0 - w * 7.0, x + w * 2.0, y0 - w * 4.2, x + w * 1.5, y0 - w, x, y0 + w, x - w * 1.5, y0 - w, x - w * 2.0, y0 - w * 4.2, x, y0 - w * 7.0], W if col == T else col, w * 0.5)

## a round shield with the star of Macedon on it
static func shield(k: VaseInk, at: Vector2, r: float, col := T) -> void:
	k.dot(at, r + r * 0.05, K); k.dot(at, r, col); k.ring(at, r * 0.86, r * 0.035, K)
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var n := d.orthogonal() * r * 0.07
		k.fill(PackedVector2Array([at + d * r * 0.2 + n, at + d * r * (0.74 if i % 2 == 0 else 0.55), at + d * r * 0.2 - n]), K)
	k.dot(at, r * 0.14, K)

## a rank a long way back: helmets and shoulders, all in the same thin clay
static func rank(k: VaseInk, n: int, gap: float, col: Color, seed_: int) -> void:
	for i in n:
		var x := (i - (n - 1) * 0.5) * gap + sin(i * 2.3 + seed_) * gap * 0.10
		var y := sin(i * 1.7 + seed_ * 0.7) * 7.0
		k.xf = Transform2D(0.0, Vector2(x, y))
		k.solid("M -52 120 C -50 60 -36 40 -14 34 L -12 10 L 14 10 L 16 34 C 38 40 52 60 54 120 L 54 400 L -52 400 Z", col, 5.0)
		match (i + seed_) % 3:
			0: k.solid("M -34 8 C -36 -30 -16 -52 4 -56 C 24 -52 38 -30 36 6 C 12 14 -12 14 -34 8 Z", col, 5.0)
			1:
				k.line("M -40 -16 C -34 -62 14 -76 46 -48", 13.0, col, 0.2)
				k.solid("M -34 22 C -40 -18 -20 -46 4 -46 C 28 -44 38 -26 36 0 L 14 2 L 12 28 C -2 34 -22 32 -34 22 Z", col, 5.0)
			_: k.solid("M -34 26 C -42 -8 -30 -38 -4 -46 C 14 -54 34 -52 42 -40 C 48 -30 38 -24 30 -22 C 34 -8 36 2 32 12 L 10 14 L 6 34 C -10 38 -26 36 -34 26 Z", col, 5.0)
	k.xf = Transform2D.IDENTITY

## what lies behind the army. The ground starts at y 0
static func place(k: VaseInk, ch: int) -> void:
	k.fill(PackedVector2Array([Vector2(-1200, 0), Vector2(1200, 0), Vector2(1200, 800), Vector2(-1200, 800)]), Color("#2a180f"))
	k.stroke(PackedVector2Array([Vector2(-1200, 0), Vector2(1200, 0)]), DARK, 5.0, 0.0)
	match ch:
		1:
			# the mountain with the temple on it
			k.shape("M -760 0 C -560 -60 -420 -240 -250 -330 L -90 -336 C 60 -250 160 -90 460 0 Z", DARK)
			for i in 6: k.line("M %d %d l %d %d" % [-60 + i * 62, -300 + i * 48, -22, 74 - i * 6], 5.0, K)
			_temple(k, Vector2(-170, -334), 1.0)
		2:
			# the river, and reeds along it
			for i in 5: k.stroke(VaseInk.smooth(PackedVector2Array([Vector2(-1200, 30 + i * 22), Vector2(-600, 14 + i * 24), Vector2(0, 34 + i * 22), Vector2(600, 16 + i * 24), Vector2(1200, 32 + i * 22)]), false, k.px), Color(T, 0.55), 5.0, 0.0)
			for i in 34:
				var x := -1100.0 + i * 66.0 + sin(i * 3.1) * 20.0
				var h := 150.0 + sin(i * 1.9) * 60.0
				k.line("M %.1f 6 q %.1f %.1f %.1f %.1f" % [x, 4.0, -h * 0.6, 14.0 + sin(i) * 16.0, -h], 6.0, DARK, 0.7)
				if i % 2 == 0: k.dot(Vector2(x + 14.0 + sin(i) * 16.0, -h), 6.0, DARK, 22.0, 0.1)
		3:
			# the walls, with fires behind them
			for i in 5:
				var x := -1000.0 + i * 440.0
				k.dot(Vector2(x + 220, -190), 150, Color(T2, 0.18), 120)
				_wall(k, x, 440.0, 170.0); _tower(k, x, 300.0)
		4:
			# the ships run up on the sand
			for i in 4: _prow(k, Vector2(-840 + i * 520, 10), 1.0 + 0.1 * (i % 2))
		5:
			# the lake, and the hills across it
			k.shape("M -1200 0 C -900 -90 -760 -100 -560 -40 C -400 -130 -240 -150 -80 -50 C 120 -110 300 -120 460 -40 C 700 -130 900 -110 1200 -20 L 1200 0 Z", DARK)
			for i in 4: k.stroke(PackedVector2Array([Vector2(-1200, 26 + i * 24), Vector2(1200, 26 + i * 24)]), Color(W, 0.16), 4.0, 0.0)
		6:
			# the hill of Carthage in the storm, and what's burning on it
			k.shape("M -900 0 C -640 -40 -520 -200 -260 -250 L 220 -256 C 460 -200 620 -40 960 0 Z", DARK)
			for i in 7: _tower(k, -330.0 + i * 100.0, 340.0 + (90.0 if i == 3 else 24.0 * (i % 2)), -210.0)
			_temple(k, Vector2(-30, -330), 1.1)
			k.line("M 520 -640 L 470 -520 L 520 -510 L 450 -380 L 496 -372 L 440 -260", 7.0, W, 0.3)
		7:
			# the hills over Caudium, the one way through them, and the pines on both sides of it
			k.shape("M -1200 0 L -1200 -250 C -1040 -330 -960 -300 -860 -390 C -760 -470 -640 -430 -560 -350 C -440 -400 -320 -300 -180 -210 C -40 -330 80 -420 220 -400 C 340 -480 480 -470 580 -390 C 720 -430 900 -330 1200 -280 L 1200 0 Z", Color("#3d2214"))
			k.shape("M -1200 0 L -1200 -120 C -1000 -210 -880 -330 -700 -340 C -560 -348 -420 -330 -330 -290 C -270 -262 -262 -200 -256 -140 C -250 -90 -240 -40 -226 0 Z", DARK)
			k.shape("M -108 0 C -98 -50 -96 -110 -84 -170 C -72 -240 -40 -290 30 -312 C 130 -346 270 -360 400 -320 C 620 -270 860 -120 1200 -90 L 1200 0 Z", DARK)
			for i in 5: k.line("M %d %d l %d %d" % [-288 - i * 76, -196 + i * 14, 12 - i * 5, 84 - i * 9], 5.0, K)
			for i in 5: k.line("M %d %d l %d %d" % [-46 + i * 78, -216 + i * 12, -12 + i * 5, 88 - i * 9], 5.0, K)
			# the path goes up through the gap and over
			k.solid("M -218 0 C -190 -40 -206 -78 -182 -112 C -168 -140 -186 -168 -176 -210 L -166 -210 C -170 -168 -144 -142 -156 -110 C -170 -74 -138 -42 -114 0 Z", T2, 4.0)
			for p: Array in [[-690, -330, 0.55], [-540, -330, 0.6], [-420, -318, 0.7], [-300, -270, 0.8], [30, -300, 0.8], [180, -340, 0.65], [330, -336, 0.6], [540, -270, 0.7], [-660, -90, 0.9], [-460, -64, 1.0], [-292, -30, 1.25], [-26, -34, 1.25], [172, -70, 1.0], [420, -100, 0.9], [690, -110, 0.9]]: _pine(k, Vector2(p[0], p[1]), p[2])
		8:
			# Luceria on its hill, over the plain
			k.shape("M -900 0 C -600 -30 -480 -170 -300 -210 L 330 -214 C 520 -170 640 -30 980 0 Z", DARK)
			for i in 6: _tower(k, -290.0 + i * 118.0, 300.0 + 26.0 * (i % 2), -170.0)
		9:
			# the mountain, with nothing the matter with it, and vines up the side
			k.shape("M -1200 0 C -820 -40 -560 -240 -300 -390 C -230 -430 -190 -446 -150 -440 L -40 -430 C 10 -440 60 -420 130 -370 C 380 -200 700 -40 1200 0 Z", DARK)
			for i in 9: k.line("M %d %d l %d %d" % [-560 + i * 130, -110 - (i % 3) * 34, -30, 76], 4.0, K)
			for i in 14: k.dot(Vector2(-820 + i * 126, -26 - (i % 2) * 26), 15.0, Color("#3d2214"), 22.0)
		10:
			# the wall of Rome with the gate shut, and smoke from the roofs
			for i in 6: k.line("M %d -170 c -30 -70 40 -120 6 -220 c -20 -60 30 -100 20 -160" % (-880 + i * 350), 16.0, Color(T2, 0.22), 0.8)
			for i in 6: _wall(k, -1100.0 + i * 380.0, 380.0, 190.0)
			for x: float in [-190.0, 190.0]: _tower(k, x, 320.0)
			k.solid("M -96 0 L -96 -150 C -80 -210 80 -210 96 -150 L 96 0 Z", Color("#3d2214"), 5.0)
			k.line("M 0 -194 L 0 0", 5.0, K, 0.0)
		11: rocks(k, Vector2(0, 0), 1.0)
		_:
			# the beach: the sea, and one ship
			for i in 5: k.stroke(PackedVector2Array([Vector2(-1200, -14 - i * 20), Vector2(1200, -14 - i * 20)]), Color(T, 0.4 - i * 0.06), 4.0, 0.0)
			_prow(k, Vector2(-420, 8), 1.1)

## the two at the end of the world, with the way out between them
static func rocks(k: VaseInk, at: Vector2, s: float) -> void:
	k.xf = Transform2D(0.0, Vector2(s, s), 0.0, at)
	k.shape("M -1400 0 L -1400 -160 C -1200 -210 -1080 -190 -960 -260 C -880 -330 -800 -420 -690 -430 C -610 -432 -560 -360 -530 -270 C -500 -180 -452 -90 -420 0 Z", DARK)
	k.shape("M 1400 0 L 1400 -120 C 1200 -150 1060 -210 940 -290 C 860 -340 770 -350 700 -290 C 620 -210 560 -90 520 0 Z", DARK)
	for i in 5: k.line("M %d %d l %d %d" % [-660 + i * 34, -380 + i * 66, -26, 90], 5.0, K)
	for i in 4: k.line("M %d %d l %d %d" % [760 - i * 48, -290 + i * 62, 22, 80], 5.0, K)
	k.xf = Transform2D.IDENTITY

## a mountain pine: a bare crooked trunk and flat shelves of needles, more to one side than the other
static func _pine(k: VaseInk, at: Vector2, s: float) -> void:
	k.xf = Transform2D(0.0, Vector2(s if int(at.x) % 4 == 0 else -s, s), 0.0, at)
	k.solid("M -9 8 C -4 -40 -12 -90 -2 -150 L 5 -150 C 0 -90 8 -40 10 8 Z", Color("#8a4622"), 4.0)
	for r: Array in [[-6, -40, 14], [6, -72, 40], [-8, -98, -46]]: k.stroke(PackedVector2Array([Vector2(0, r[1] as float), Vector2(r[2] as float, (r[1] as float) - 14.0)]), Color("#8a4622"), 5.0, 0.3)
	for r: Array in [[44, -90, 30], [-46, -114, 34], [34, -134, 34], [-14, -164, 42]]:
		var w: float = r[2]
		k.solid("M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f Z" % [r[0] - w, r[1] + 4.0, r[0] - w * 1.1, r[1] - 12.0, r[0] - w * 0.5, r[1] - 24.0, r[0] - w * 0.1, r[1] - 22.0,
			r[0] + w * 0.5, r[1] - 26.0, r[0] + w * 1.1, r[1] - 12.0, r[0] + w, r[1] + 4.0, r[0] + w * 0.4, r[1] + 12.0, r[0] - w * 0.4, r[1] + 12.0, r[0] - w, r[1] + 4.0], DARK, 4.0)
	k.xf = Transform2D.IDENTITY

static func _temple(k: VaseInk, at: Vector2, s: float) -> void:
	k.xf = Transform2D(0.0, Vector2(s, s), 0.0, at)
	k.solid("M -86 -74 L 0 -112 L 86 -74 Z", T2, 4.0)
	for i in 6: k.solid("M %d -72 l 14 0 l 0 66 l -14 0 Z" % [-78 + i * 28], T2, 3.0)
	k.solid("M -92 -8 L 92 -8 L 92 6 L -92 6 Z", T2, 4.0)
	k.xf = Transform2D.IDENTITY

static func _wall(k: VaseInk, x: float, w: float, h: float) -> void:
	k.fill(PackedVector2Array([Vector2(x, 0), Vector2(x, -h), Vector2(x + w, -h), Vector2(x + w, 0)]), DARK)
	var n := int(w / 44.0)
	for i in n: k.fill(PackedVector2Array([Vector2(x + i * w / n, -h + 2), Vector2(x + i * w / n, -h - 26), Vector2(x + (i + 0.55) * w / n, -h - 26), Vector2(x + (i + 0.55) * w / n, -h + 2)]), DARK)
	for r in 3: k.stroke(PackedVector2Array([Vector2(x, -h * (0.24 + r * 0.24)), Vector2(x + w, -h * (0.24 + r * 0.24))]), Color(K, 0.6), 3.0, 0.0)

static func _tower(k: VaseInk, x: float, h: float, y := 0.0) -> void:
	k.solid("M %.1f %.1f l 0 %.1f l 90 0 l 0 %.1f Z" % [x - 45, y, -(h + y), h + y], DARK, 5.0)
	for i in 3: k.fill(PackedVector2Array([Vector2(x - 45 + i * 34, -h + 2), Vector2(x - 45 + i * 34, -h - 24), Vector2(x - 23 + i * 34, -h - 24), Vector2(x - 23 + i * 34, -h + 2)]), DARK)
	k.fill(PackedVector2Array([Vector2(x - 8, -h + 60), Vector2(x - 8, -h + 26), Vector2(x + 8, -h + 26), Vector2(x + 8, -h + 60)]), T3)

static func _prow(k: VaseInk, at: Vector2, s: float) -> void:
	k.xf = Transform2D(0.0, Vector2(s, s), 0.0, at)
	k.solid("M 330 0 L 330 -120 C 200 -112 60 -120 -30 -160 C -80 -190 -96 -250 -70 -292 C -100 -286 -132 -250 -130 -200 C -128 -150 -120 -90 -170 -40 L -220 -30 L -160 0 Z", DARK, 5.0)
	k.dot(Vector2(-66, -96), 22, W, 14); k.dot(Vector2(-70, -96), 9, K)
	k.line("M 330 -84 C 180 -80 40 -86 -60 -130", 6.0, K, 0.0)
	k.xf = Transform2D.IDENTITY

static func talk(t: float) -> float: return maxf(0.0, sin(t * 11.0) * 0.6 + sin(t * 17.3) * 0.5) * 0.15

## letters as the painters put them on a vase, coming out of a man's mouth
static func letters(parent: Node, text: String, px: int, col: Color) -> Node2D:
	var g := Node2D.new()
	parent.add_child(g)
	var x := 0.0
	for i in text.length():
		var l := Label.new()
		l.text = text[i]
		l.add_theme_font_override("font", UIKit.title_font)
		l.add_theme_font_size_override("font_size", px)
		l.add_theme_color_override("font_color", col)
		l.add_theme_color_override("font_outline_color", K)
		l.add_theme_constant_override("outline_size", maxi(4, px / 6))
		g.add_child(l)
		l.position = Vector2(x, -px * 0.65)
		l.set_meta("home", l.position)
		x += UIKit.title_font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * 0.04
	g.set_meta("wide", x)
	return g

# ------------------------------------------------------------------ across the table

## the king (or Perdiccas with the count in his hand), Menon, and the man who had the wing sitting where he can hear it
class Table extends VaseShot:
	const EDGE := 560.0
	var reader := "alexander"
	var other := "craterus"
	var ch := 1
	var left := {}
	var right := {}
	var third := {}
	var flame: Node2D
	var note: Node2D
	func _init(who_reads := "alexander", marshal := "", chapter := 1) -> void:
		reader = who_reads; other = marshal; ch = chapter
	func flipped() -> bool: return ch % 2 == 0
	func _x(x: float) -> float: return 1600.0 - x if flipped() else x
	func steps() -> Array[Callable]:
		return [func() -> void: art(self, _room),
			func() -> void:
				if other == "" or other == reader: return
				third = man(self, VaseGames.man_of(other), Vector2(_x(980), EDGE + 40), 1.12, 0.0, not flipped())
				(third.all as Node2D).modulate = Color(0.66, 0.60, 0.58),
			func() -> void: left = man(self, VaseGames.man_of(reader), Vector2(_x(440), EDGE + 44), 2.02, 0.14 if not flipped() else -0.14, flipped()),
			func() -> void: right = man(self, VaseGames.man_of("menon"), Vector2(_x(1250), EDGE + 30), 1.72, 0.0, not flipped()),
			func() -> void:
				if reader != "perdiccas": return
				# the paper with the count on it
				note = art(self, func(k: VaseInk) -> void:
					k.xf = Transform2D(-0.5, Vector2(-120, 60)); VaseMan.limb(k, 130, 22, 17, 3.0)
					k.xf = Transform2D.IDENTITY
					k.solid("M -70 -96 L 78 -104 L 84 92 L -64 98 Z", W, 5.0)
					for i in 6: k.stroke(PackedVector2Array([Vector2(-48, -70 + i * 26), Vector2(56 - (i % 3) * 22, -74 + i * 26)]), DIL, 4.0, 0.3), Vector2(_x(700), EDGE - 74), 1.0),
			func() -> void: art(self, _board),
			func() -> void:
				flame = art(self, func(k: VaseInk) -> void: VaseProps.flame(k), Vector2(_x(800) + 52, EDGE - 112), 0.62)]
	func _room(k: VaseInk) -> void:
		# lamplight on the back of the tent, and its poles
		for i in 9: k.dot(Vector2(_x(800), 430), 640.0 - i * 62.0, Color(0.72, 0.32, 0.12, 0.05), 430.0 - i * 42.0)
		VaseProps.meander(k, -300, 1900, 54, 30, Color(T, 0.45), 4.0)
		k.stroke(PackedVector2Array([Vector2(-300, 40), Vector2(1900, 40)]), Color(T, 0.45), 4.0, 0.0)
		k.stroke(PackedVector2Array([Vector2(-300, 98), Vector2(1900, 98)]), Color(T, 0.45), 4.0, 0.0)
		for x: float in [_x(140), _x(1500)]:
			k.stroke(PackedVector2Array([Vector2(x, 98), Vector2(x, 900)]), DARK, 16.0, 0.0)
		match ch % 3:
			0: VaseGames.shield(k, Vector2(_x(690), 250), 92, DARK)
			1:
				for i in 3: VaseGames.spear(k, _x(660) + i * 34, 190 + i * 14, 700, 6.0, DARK)
			2:
				k.xf = Transform2D(0.0, Vector2(1.5, 1.5), 0.0, Vector2(_x(680), 250)); VaseMan.helmet(k, "cor", DARK); k.xf = Transform2D.IDENTITY
	func _board(k: VaseInk) -> void:
		k.fill(PackedVector2Array([Vector2(-600, EDGE), Vector2(2200, EDGE), Vector2(2200, 2400), Vector2(-600, 2400)]), Color("#1d130e"))
		k.fill(PackedVector2Array([Vector2(-600, EDGE), Vector2(2200, EDGE), Vector2(2200, EDGE + 7), Vector2(-600, EDGE + 7)]), T)
		k.xf = Transform2D(0.0, Vector2(_x(800), EDGE + 3))
		k.solid("M -30 0 C -22 -8 -8 -8 -5 -16 L -4 -78 L 4 -78 L 5 -16 C 8 -8 22 -8 30 0 Z", T2, 4.0)
		k.solid("M -40 -96 C -36 -76 24 -74 34 -88 L 56 -100 C 58 -106 50 -108 46 -106 L 22 -102 C 4 -108 -34 -106 -40 -96 Z", T, 4.0)
		for x: float in [_x(1010), _x(700)]:
			if reader == "perdiccas" and x == _x(700): continue
			k.xf = Transform2D(0.0, Vector2(0.62, 0.62), 0.0, Vector2(x, EDGE + 3)); VaseProps.cup(k)
		k.xf = Transform2D.IDENTITY
	func at(t: float) -> void:
		var f := film as Telling
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 0.5)
		scale = Vector2.ONE * (1.0 + 0.03 * sm(t, 0.0, 6.0))
		position = -MID * (scale.x - 1.0)
		var s := -1.0 if flipped() else 1.0
		# he comes in over the table so that nobody else has to hear it
		var lean := body(t, 0.5, 1.7, 0.03)
		var on := f != null and f.talking()
		(left.all as Node2D).position = left.pos + Vector2(110.0 * s * lean, 10.0 * lean + sin(t * 1.3) * 1.6)
		(left.all as Node2D).rotation = left.turn + 0.10 * s * lean
		(left.neck as Node2D).rotation = -0.06 * lean + sin(t * 0.9) * 0.012
		(left.jaw as Node2D).rotation = VaseGames.talk(t) if on and f.talker in [reader, "alexander"] else 0.0
		look(left, Vector2(1.0, 0.2))
		(right.all as Node2D).position = right.pos + Vector2(-26.0 * s * lean, sin(t * 1.1 + 1.0) * 1.8)
		(right.neck as Node2D).rotation = 0.10 * sm(t, 0.9, 1.8) + sin(t * 0.8 + 2.0) * 0.012
		look(right, Vector2(0.9, 0.3))
		if note: note.position.y = EDGE - 74 + sin(t * 1.4) * 2.0
		if third.size():
			(third.neck as Node2D).rotation = 0.05 - 0.10 * sm(t, 1.4, 2.4)
			(third.jaw as Node2D).rotation = VaseGames.talk(t) if on and f.talker == other else 0.0
			look(third, Vector2(1.0, -0.3) * sm(t, 1.4, 1.9))
		var w := sin(t * 7.0) * 0.5 + sin(t * 12.7) * 0.3 + sin(t * 3.1) * 0.2
		flame.scale = Vector2(0.62 - w * 0.02, 0.62 + w * 0.05)

# ------------------------------------------------------------------ Menon tells them

class Cry extends VaseShot:
	const HIT := 0.55              ## when his mouth opens
	var name_ := "CRATERUS"
	var ch := 1
	var me := {}
	var back: Node2D
	var rows: Array[Node2D] = []
	var word: Node2D
	func _init(shouted := "Craterus", chapter := 1) -> void:
		name_ = shouted.to_upper(); ch = chapter
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: back = group(self, Vector2(800, 560)); art(back, VaseGames.place.bind(ch))]
		for r in 3:
			o.append(func() -> void:
				var g := group(self, Vector2(1010, 640 + r * 84))
				art(g, VaseGames.rank.bind(9 - r, 118.0 + r * 22.0, [DARK, Color("#8a4622"), T2][r], r + ch), Vector2.ZERO, -1.0 - r * 0.16)      # they look at him
				rows.append(g))
		o.append(func() -> void:
			me = man(self, VaseGames.man_of("menon"), Vector2(400, 960), 2.7)
			art(me.neck, func(k: VaseInk) -> void: VaseGames.helmed(k, "phryg", VaseInk.VIO), -VaseMan.NECK, 1.0, 0.0, 2.7))
		o.append(func() -> void: word = VaseGames.letters(self, name_ + "!", 118, W))
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 0.18)
		var hit := t - HIT
		var kick := exp(-maxf(hit, 0.0) * 5.0) * (1.0 if hit > 0.0 else 0.0)
		scale = Vector2.ONE * (1.06 + 0.05 * sm(t, 0.0, 3.0) + 0.02 * kick)
		position = -Vector2(560, 470) * (scale.x - 1.0) + Vector2(sin(t * 61.0), cos(t * 53.0)) * 5.0 * kick
		for i in rows.size(): rows[i].position = Vector2(1010 - 30 * sm(t, 0.0, 3.0) * (i + 1) * 0.3, 640 + i * 84 + sin(t * 1.2 + i) * 2.0)
		# he fills his chest, throws his head back, and lets it go
		var breath := sm(t, 0.0, HIT - 0.08)
		var go := out(t, HIT - 0.06, HIT + 0.16)
		(me.all as Node2D).position = me.pos + Vector2(-22.0 * breath + 60.0 * go, -14.0 * breath + 6.0 * go)
		(me.all as Node2D).rotation = -0.05 * breath + 0.09 * go
		(me.neck as Node2D).rotation = -0.16 * breath - 0.02 * go
		(me.jaw as Node2D).rotation = (0.36 * go * (1.0 - 0.7 * sm(t, HIT + 1.3, HIT + 1.9))) + VaseGames.talk(t) * 0.4 * sm(t, HIT + 1.9, HIT + 2.0)
		look(me, Vector2(1.4, -0.4))
		word.visible = hit > 0.0
		var wide: float = word.get_meta("wide")
		var sz := minf(1.0, 860.0 / wide)
		word.position = Vector2(690, 330)
		word.rotation = -0.05
		word.scale = Vector2.ONE * sz
		for i in word.get_child_count():
			var l: Label = word.get_child(i)
			var k := out(hit, i * 0.035, i * 0.035 + 0.22)
			l.modulate.a = k
			l.position = l.get_meta("home") + Vector2(-60.0 * (1.0 - k), sin(i * 1.3) * 9.0 + sin(hit * 38.0 + i) * 7.0 * exp(-maxf(hit, 0.0) * 3.2))

# ------------------------------------------------------------------ and they answer, and the wreath goes on him

class Answer extends VaseShot:
	const RISE := 0.25
	var who := "craterus"
	var name_ := "CRATERUS"
	var ch := 1
	var him := {}
	var front: Array[Node2D] = []
	var arms: Array[Node2D] = []
	var caps: Array[Node2D] = []
	var calls: Array[Node2D] = []
	var wreath: Node2D
	var hold: Node2D
	func _init(id := "craterus", shouted := "Craterus", chapter := 1) -> void:
		who = id; name_ = shouted.to_upper(); ch = chapter
	func flipped() -> bool: return ch % 2 == 0
	## what they do about it goes by the chapter: spears up, shields beaten, helmets in the air
	func way() -> int: return ch % 3
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: art(group(self, Vector2(800, 520)), VaseGames.place.bind(ch))]
		for r in 2:
			o.append(func() -> void:
				var a := group(self)
				arms.append(a)
				art(a, _held.bind(r))
				var g := group(self, Vector2(800, 570 + r * 96))
				art(g, VaseGames.rank.bind(13 - r * 2, 128.0 + r * 26.0, [DARK, Color("#8a4622")][r], r + ch + 1), Vector2.ZERO, 1.0 + r * 0.16)
				front.append(g))
		if way() == 2:
			o.append(func() -> void:
				for i in 7: caps.append(art(self, func(k: VaseInk) -> void: VaseMan.helmet(k, ["cor", "attic", "phryg"][i % 3], T2), Vector2.ZERO, 0.74)))
		o.append(func() -> void:
			for i in 6: calls.append(VaseGames.letters(self, name_ + "!", 34 + (i % 3) * 9, Color(W, 0.92))))
		o.append(func() -> void:
			him = man(self, VaseGames.man_of(who), Vector2(800, 960), 2.5, 0.0, flipped())
			wreath = art(him.neck, VaseGames.laurel, -VaseMan.NECK, 1.0, 0.0, 2.5))
		o.append(func() -> void:
			hold = group(self)
			art(hold, VaseHour.Fare._pinch, Vector2.ZERO, 0.62, 0.0, 1.0))
		return o
	func _held(k: VaseInk, r: int) -> void:
		var n := 14 - r * 2
		for i in n:
			var x := 800.0 + (i - (n - 1) * 0.5) * (128.0 + r * 26.0) + sin(i * 2.9) * 22.0
			if way() == 1: VaseGames.shield(k, Vector2(x, 560 + r * 90 + sin(i * 1.9) * 16.0), 62 + r * 10, [DARK, T2][r])
			else: VaseGames.spear(k, x, 330 + r * 70 + sin(i * 2.1) * 34.0, 1000, 6.0 + r * 2.0, [DARK, T2][r])
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 0.55 * (1.0 - sm(t, 0.0, 0.2))
		scale = Vector2.ONE * (1.10 - 0.05 * out(t, 0.0, 2.6))
		position = -Vector2(800, 520) * (scale.x - 1.0)
		var s := -1.0 if flipped() else 1.0
		for r in 2:
			# three times, and every time a little less together
			var beat := absf(sin(maxf(0.0, t - RISE - r * 0.07) * PI / 0.62)) if t < RISE + 0.62 * 5.0 else 0.0
			var up := out(t, RISE, RISE + 0.25)
			arms[r].position.y = lerpf(190.0, 0.0, up) - (54.0 if way() != 1 else 90.0) * beat
			front[r].position.y = 570 + r * 96 - 12.0 * beat
		for i in caps.size():
			var a := t - RISE - 0.06 * (i * 3 % 7)
			var k := clampf(a / 1.5, 0.0, 1.0)
			caps[i].visible = a > 0.0 and k < 1.0
			caps[i].position = Vector2(170 + i * 212 + 60.0 * k * sin(i * 2.0), 600 - sin(k * PI) * (400 + 60 * sin(i * 1.7)))
			caps[i].rotation = a * (3.0 if i % 2 else -2.4)
		for i in calls.size():
			var a := t - RISE - 0.10 - i * 0.16
			var c := calls[i]
			var wide: float = c.get_meta("wide")
			c.visible = a > 0.0
			c.modulate.a = u(a, 0.0, 0.14) * (1.0 - u(a, 1.7, 2.6))
			var x: float = [210, 1390, 330, 1270, 180, 1420][i]
			c.position = Vector2(clampf(x - wide * 0.5, 20.0, 1560.0 - wide * 1.1), [330, 300, 200, 180, 440, 420][i] - 46.0 * out(a, 0.0, 2.4))
			c.rotation = [-0.10, 0.09, 0.05, -0.06, -0.04, 0.05][i]
			c.scale = Vector2.ONE * (0.8 + 0.3 * out(a, 0.0, 0.3))
		# somebody puts it on his head from behind him
		var on := sm(t, 0.7, 1.55)
		var off := sm(t, 1.8, 2.5)
		(him.all as Node2D).position = him.pos + Vector2(0, 26.0 * (1.0 - out(t, 0.0, 0.6)) + sin(t * 1.3) * 2.0)
		(him.neck as Node2D).rotation = 0.17 * sm(t, 0.5, 1.2) - 0.20 * sm(t, 1.75, 2.4)
		wreath.position = -VaseMan.NECK + Vector2(-26, -78) * (1.0 - on)
		wreath.rotation = -0.3 * (1.0 - on)
		wreath.modulate.a = u(t, 0.62, 0.72)
		hold.visible = t > 0.6 and off < 1.0
		var tip := (him.neck as Node2D).global_transform * (Vector2(74, 74) - VaseMan.NECK + Vector2(-26, -78) * (1.0 - on))
		hold.global_position = tip + Vector2(-150 * s, -420) * off * global_scale.x
		hold.scale = Vector2(-s, 1.0)
		var f := film as Telling
		(him.jaw as Node2D).rotation = VaseGames.talk(t) if f and f.talking() and f.talker == who else 0.0
		look(him, Vector2(0.4, 1.6).lerp(Vector2(1.0, -0.2), sm(t, 1.8, 2.3)))

# ------------------------------------------------------------------ the men who hold the rear

## he turns round in the road with his shield on his arm, and the army goes away behind him
class Rear extends VaseShot:
	var look_ := {}
	var ch := 1
	var him := {}
	var going: Array[Node2D] = []
	var mates: Array[Node2D] = []
	func _init(m := {}, chapter := 1) -> void:
		look_ = m; ch = chapter
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: art(group(self, Vector2(800, 470)), VaseGames.place.bind(ch))]
		for i in 9:
			o.append(func() -> void: going.append(art(self, func(k: VaseInk) -> void:
				k.xf = Transform2D(0.0, Vector2(-0.62, 0.62), 0.0, Vector2.ZERO)
				VaseGames.rank(k, 1, 100.0, DARK, i)
				k.xf = Transform2D.IDENTITY
				VaseGames.spear(k, 24, -130 + sin(i * 2.0) * 14, 220, 4.0, DARK))))
		for i in 3:
			o.append(func() -> void:
				var g := group(self, Vector2(1010 + i * 205, 770 - i * 26))
				art(g, func(k: VaseInk) -> void:
					VaseGames.spear(k, 78, -330, 400, 7.0, T2)
					VaseGames.rank(k, 1, 100.0, Color("#a5542a"), i + ch), Vector2.ZERO, 1.34 - i * 0.12)
				art(g, func(k: VaseInk) -> void: VaseGames.shield(k, Vector2(30, 150), 92, T2), Vector2.ZERO, 1.2 - i * 0.1)
				mates.push_front(g))
		o.append(func() -> void:
			var m := look_
			him = man(self, m, Vector2(560, 960), 2.45)
			art(him.neck, func(k: VaseInk) -> void: VaseGames.helmed(k, m.get("hold", "attic"), Color(str(m.get("crest", "#6a2a4c")))), -VaseMan.NECK, 1.0, 0.0, 2.45)
			art(him.all, func(k: VaseInk) -> void:
				VaseGames.spear(k, 78, -300, 60, 5.0)
				VaseGames.shield(k, Vector2(-8, -14), 78), Vector2.ZERO, 1.0, 0.0, 2.45))
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 0.10 + 0.9 * (1.0 - sm(t, 0.0, 0.6))
		scale = Vector2.ONE * (1.0 + 0.06 * sm(t, 0.0, 9.0))
		position = -Vector2(620, 520) * (scale.x - 1.0)
		for i in going.size():
			var x := 1500.0 - i * 150.0 - t * 46.0
			going[i].position = Vector2(x, 520 - absf(sin(t * 4.4 + i * 1.3)) * 6.0)
			going[i].modulate.a = 1.0 - 0.6 * u(x, 500.0, -200.0)
		for i in mates.size(): mates[i].rotation = sin(t * 1.0 + i * 2.0) * 0.006
		# he watches them go, and then he looks the other way
		var turn_ := body(t, 1.7, 2.7, 0.03)
		var k := lerpf(-1.0, 1.0, turn_)
		if absf(k) < 0.12: k = 0.12 * signf(k if k != 0.0 else 1.0)
		(him.all as Node2D).scale.x = 2.45 * k
		(him.all as Node2D).position = him.pos + Vector2(0, sin(t * 1.2) * 2.0)
		(him.neck as Node2D).rotation = 0.03 + sin(t * 0.7) * 0.012
		var f := film as Telling
		(him.jaw as Node2D).rotation = VaseGames.talk(t) if f and f.talking() and f.talker != "menon" and f.talker != "scout" else 0.0
		look(him, Vector2(1.2, 0.0))

# ------------------------------------------------------------------ the man who walks back in

class Home extends VaseShot:
	const COMES := 0.9
	var look_ := {}
	var him := {}
	var sat := {}
	var up := {}
	var flame: Node2D
	var glow: Node2D
	func _init(m := {}) -> void: look_ = m
	func steps() -> Array[Callable]:
		return [func() -> void:
				art(self, func(k: VaseInk) -> void:
					k.fill(PackedVector2Array([Vector2(-600, 700), Vector2(2200, 700), Vector2(2200, 2400), Vector2(-600, 2400)]), Color("#24150d"))
					for i in 3:
						var x := 150.0 + i * 330.0
						k.shape("M %.1f 702 L %.1f 470 L %.1f 702 Z" % [x - 170, x, x + 170], Color("#3a2114"))
						k.line("M %.1f 480 L %.1f 702" % [x, x - 30], 5.0, K, 0.2))
				glow = art(self, func(k: VaseInk) -> void: for i in 9: k.dot(Vector2.ZERO, 520.0 - i * 52.0, Color(0.85, 0.40, 0.14, 0.055), 360.0 - i * 36.0), Vector2(640, 640)),
			func() -> void: sat = man(self, VaseMan.MARSHALS.lysimachos, Vector2(230, 900), 1.62, 0.10),
			func() -> void:
				him = man(self, look_, Vector2(1190, 960), 2.2, 0.0, true)
				# what's left of his cloak, and a stick
				art(him.all, func(k: VaseInk) -> void:
					k.solid("M -40 -140 C -58 -90 -66 -40 -60 4 L 20 4 C 24 -50 14 -100 -8 -134 Z", DIL, 3.2)
					for s: String in ["M -34 -120 C -44 -70 -46 -30 -42 2", "M -16 -120 C -8 -76 -4 -36 -4 2"]: k.line(s, 1.8)
					k.stroke(PackedVector2Array([Vector2(62, -150), Vector2(54, 40)]), K, 8.0, 0.0); k.stroke(PackedVector2Array([Vector2(62, -150), Vector2(54, 40)]), T2, 5.0, 0.0), Vector2.ZERO, 1.0, 0.0, 2.2),
			func() -> void:
				var g := group(self, Vector2(640, 790))
				art(g, func(k: VaseInk) -> void:
					for a: float in [-0.5, 0.35, -0.1]:
						k.xf = Transform2D(a, Vector2.ZERO); k.solid("M -120 -12 L 120 -12 L 126 0 L 120 12 L -120 12 Z", DIL, 5.0))
				flame = art(g, VaseProps.flame, Vector2(0, -4), 3.4),
			func() -> void: up = man(self, VaseMan.MARSHALS.peukestas, Vector2(520, 1010), 1.75)]
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 0.7)
		scale = Vector2.ONE * (1.0 + 0.07 * sm(t, 0.0, 8.0))
		position = -Vector2(980, 480) * (scale.x - 1.0)
		var w := sin(t * 7.0) * 0.5 + sin(t * 12.7) * 0.3 + sin(t * 3.1) * 0.2
		flame.scale = Vector2(3.4 - w * 0.12, 3.4 + w * 0.32)
		glow.modulate.a = 0.92 + w * 0.08
		# out of the dark, slowly, and he stops where he can feel the fire
		var come := out(t, COMES, COMES + 2.6)
		var step := absf(sin((t - COMES) * 4.6)) * 9.0 * (1.0 - come)
		(him.all as Node2D).position = him.pos + Vector2(560.0 * (1.0 - come), -step)
		var lit := sm(t, COMES + 0.4, COMES + 2.6)
		(him.all as Node2D).modulate = Color(0.16, 0.13, 0.14).lerp(Color.WHITE, lit)
		(him.neck as Node2D).rotation = 0.16 - 0.10 * lit
		var f := film as Telling
		(him.jaw as Node2D).rotation = VaseGames.talk(t) if f and f.talking() else 0.0
		look(him, Vector2(0.8, 1.6))
		# one of them gets up
		(up.all as Node2D).position = up.pos + Vector2(24, -92) * body(t, COMES + 1.5, COMES + 2.4, 0.04)
		(up.neck as Node2D).rotation = 0.22 - 0.26 * sm(t, COMES + 1.0, COMES + 1.6)
		look(up, Vector2(1.3, -0.4) * sm(t, COMES + 1.0, COMES + 1.4))
		(sat.neck as Node2D).rotation = 0.20 - 0.22 * sm(t, COMES + 1.3, COMES + 1.9)
		look(sat, Vector2(1.2, -0.3) * sm(t, COMES + 1.3, COMES + 1.7))
