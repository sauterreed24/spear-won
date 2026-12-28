class_name VaseHour
extends Opening
## The hour: the king's death scene (docs/r19-opening.md), in the paint of the opening and by the same rules. It is that
## night seen from the other side. We stand by the bed and look down at him. Ptolemy's mirror stays clear, nobody says
## it for an hour, the dark coin comes off its cloth, his eyes are pressed shut and the army files past. The last man in
## the file is us. Shown once, after the won battle he died in.

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const DIL := VaseInk.DIL
const W := VaseInk.W
const PUR := VaseInk.PUR
const ROSE := Color("#c98a9a")

const ENDS := 58.0
const PLAN := [[0.0, Clear], [11.0, RingShot], [25.6, Fare], [40.0, Past]]
const SAID := [[4.9, 10.6], [13.0, 15.0], [15.4, 19.4], [34.0, 39.5], [52.0, 55.2]]      ## when each line of Story.the_hour is up
const HEARD := [[0.6, "op_lamp", -10.0], [4.6, "op_lamp", -13.0], [2.3, "op_coin_palm", -20.0], [11.4, "op_lamp", -11.0], [15.4, "op_lamp", -13.0], [19.9, "op_lamp", -10.0], [23.9, "op_lamp", -13.0],
	[27.2, "op_coin_palm", -9.0], [30.6, "op_coin_teeth", -3.0], [33.0, "op_lamp", -14.0], [37.0, "op_lamp", -14.0], [50.0, "op_lamp", -12.0], [54.0, "op_lamp", -14.0]]
const HALF := 0.24                    ## how far his eyes are open until Ptolemy shuts them

var left := 0                         ## the charges he had left: as many silver coins still lie on the case
var _who: Label

func _init(hero := "Menon", won := true, coins := 0) -> void:
	super()
	lone = true
	left = clampi(coins, 0, King.CHARGES)
	plan = PLAN
	sounds = HEARD
	hushes = {"op_lamp": [57.0, 58.0]}
	tunes = []
	rests = []
	words = []
	var lines := Story.the_hour(hero, won)
	for i in lines.size(): words.append([SAID[i][0], SAID[i][1], str(lines[i].t), UIKit.char_name(str(lines[i].c), hero), str(lines[i].c)])

func last() -> float: return ENDS

func _ready() -> void:
	super()
	_who = UIKit.label("", 21, UIKit.GOLD)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_who.add_theme_color_override("font_outline_color", Color("#120c09"))
	_who.add_theme_constant_override("outline_size", 8)
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.get_parent().add_child(_who)

func seek(at: float) -> void:
	super(at)
	_who.visible = _words.visible
	if not _who.visible: return
	for q: Array in words:
		if at < float(q[0]) or at >= float(q[1]): continue
		_who.text = q[3]
		_who.add_theme_color_override("font_color", Color(UIKit.CHARS.get(q[4], {"crest": "#eabd45"}).crest).lightened(0.25))
	_who.modulate.a = _words.modulate.a
	# just over the words, however many lines they take
	var tall := _words.get_line_count() * float(_words.get_line_height())
	_who.size = Vector2(_words.size.x, 26)
	_who.position = Vector2(_words.position.x, _words.position.y + _words.size.y - tall - 30.0)

## thirteen men, one at a time, and then one more who stops
func _feet(from: float, to: float) -> void:
	for i in 14:
		var at := 40.0 + (Past.pass_at(i) if i < 13 else 11.6) - 0.35
		if at > from and at <= to: _voice("op_feet%d" % (i * 2 % 3 + 1), -6.0 if i < 13 else -1.0)

# ------------------------------------------------------------------ the bed from over it. (0,0) is between his eyes

const WIDE := 2650.0       ## half the bed's width in the face's own measure

static func bed(k: VaseInk) -> void:
	# the frame, the mattress, the pillow
	k.solid("M -2850 -2350 L 2850 -2350 L 2850 7000 L -2850 7000 Z", T2, 40.0)
	k.fill(PackedVector2Array([Vector2(-2660, -2060), Vector2(2660, -2060), Vector2(2660, 7000), Vector2(-2660, 7000)]), K)
	for i in 17: VaseProps.palmette(k, Vector2(-2560 + i * 320, -2130), 120, K)
	k.fill(PackedVector2Array([Vector2(-WIDE, -2000), Vector2(WIDE, -2000), Vector2(WIDE, 7000), Vector2(-WIDE, 7000)]), T2)
	for i in 26: k.stroke(PackedVector2Array([Vector2(-2560 + i * 205, -1990), Vector2(-2560 + i * 205, 2400)]), Color(K, 0.4), 12.0, 0.0)
	k.solid("M -2000 -1540 C -1300 -1720 1300 -1720 2000 -1540 C 2240 -1000 2240 900 2040 1480 C 1300 1700 -1300 1700 -2040 1480 C -2240 900 -2240 -1000 -2000 -1540 Z", T3, 34.0)
	k.line("M -1880 -1400 C -1250 -1560 1250 -1560 1880 -1400 C 2080 -900 2080 800 1900 1340 C 1300 1540 -1300 1540 -1900 1340 C -2080 800 -2080 -900 -1880 -1400", 46.0, PUR, 0.0)
	for q: String in ["M -1880 -1000 C -1700 -860 -1560 -700 -1500 -420", "M 1880 -1000 C 1700 -860 1560 -700 1500 -420", "M -1900 500 C -1700 480 -1500 400 -1400 260", "M 1900 500 C 1700 480 1500 400 1400 260", "M -1820 1060 C -1600 980 -1420 860 -1300 700", "M 1820 1060 C 1600 980 1420 860 1300 700"]: k.line(q, 20.0, K, 0.85)
	# neck and shoulders in a tunic
	k.solid("M -440 1000 C -430 1400 -480 1640 -760 1760 C -1300 1920 -1800 2000 -1960 2600 L -1960 3600 L 1960 3600 L 1960 2600 C 1800 2000 1300 1920 760 1760 C 480 1640 430 1400 440 1000 Z", T, 26.0)
	k.line("M -330 1500 C -300 1720 -200 1900 -90 1990 M 330 1500 C 300 1720 200 1900 90 1990", 14.0, K, 0.7)
	k.line("M -760 1770 C -560 2150 -200 2330 0 2340 C 200 2330 560 2150 760 1770", 26.0, K, 0.1)
	for i in 9: k.line("M %d %d C %d 2500 %d 2700 %d 2900" % [-1440 + i * 360, 2000 + absi(i - 4) * 10 + (330 if i > 2 and i < 6 else 0), -1400 + i * 350, -1440 + i * 360, -1420 + i * 355], 13.0, K, 0.6)
	# the coverlet
	k.solid("M -2760 2760 C -1500 2600 1500 2600 2760 2760 L 2760 7000 L -2760 7000 Z", T, 34.0)
	for q: String in ["M -2100 3300 C -1900 4200 -1960 5000 -2060 6000", "M 2100 3300 C 1900 4200 1960 5000 2060 6000", "M -1300 4300 C -900 4900 -760 5400 -720 6200", "M 1300 4300 C 900 4900 760 5400 720 6200", "M -200 4700 C -120 5200 -140 5600 -160 6200"]: k.line(q, 26.0, K, 0.8)

## its edge, turned down over his chest: the key pattern and the purple band we know from the other side
static func hem(k: VaseInk) -> void:
	k.solid("M -2760 2760 C -1500 2600 1500 2600 2760 2760 L 2760 3190 C 1500 3170 -1500 3170 -2760 3190 Z", T, 26.0)
	VaseProps.meander(k, -2600, 2600, 2790, 190, K, 30.0)
	k.stroke(PackedVector2Array([Vector2(-2740, 3090), Vector2(2740, 3090)]), PUR, 120.0, 0.0)

## his hands, laid one on the other over the coverlet, with the ring on the right one
static func hands(k: VaseInk) -> void:
	var px := k.px
	for side in 2:
		var s := 3.1
		k.px = px / s
		var x := Transform2D(2.02, Vector2(-560, 3560)) if side else Transform2D(-2.02, Vector2(640, 3640))
		k.xf = x * Transform2D(0, Vector2(s if side else -s, s), 0, Vector2.ZERO)
		var h := VaseHand.hand(k, {"f": [[-4, 2, 8], [0, 4, 10], [5, 8, 12], [12, 14, 16]], "thumb": [-34, -18, -6]}, true, T, 520.0, 1.04)
		VaseHand.finger_lines(k, h, true)
		if side:
			var b: PackedVector2Array = h.f[2][1]
			k.xf = k.xf * Transform2D((b[1] - b[0]).angle() - PI / 2, b[0].lerp(b[1], 0.52))
			VaseProps.ring_near(k, 29, 8, 24)
	k.px = px
	k.xf = Transform2D.IDENTITY

## his face with lids that can be shut: {all, lids, _o}
static func face(s: VaseShot, parent: Node, close: float) -> Dictionary:
	var g := s.group(parent)
	s.art(g, func(k: VaseInk) -> void: VaseEyes.king_face(k, false), Vector2.ZERO, 1.0, 0.0, close)
	var d := {"all": g, "lids": [], "o": -1.0, "close": close}
	for q in 2:
		var e := s.group(g)
		e.scale = Vector2(-1 if q == 0 else 1, 1)
		s.art(e, func(k: VaseInk) -> void:
			VaseEyes.white(k)
			k.xf = Transform2D(0, VaseEyes.EYE + Vector2(0, 10)); VaseEyes.iris(k); k.dot(Vector2.ZERO, 122.0, K), Vector2.ZERO, 1.0, 0.0, close)
		(d.lids as Array).append(s.art(e, func(_k: VaseInk) -> void: pass))
		s.art(e, func(k: VaseInk) -> void: VaseEyes.corner(k, 0.0), Vector2.ZERO, 1.0, 0.0, close)
	return d

static func shut(s: VaseShot, d: Dictionary, o: float) -> void:
	if absf(o - float(d.o)) < 0.002: return
	d.o = o
	for a: VaseInk.Art2 in d.lids:
		var k := VaseInk.new(1.0 / (s.film.sharp * float(d.close)))
		VaseEyes.lids(k, o)
		a.take(k)

# ------------------------------------------------------------------ no breath, again

class Clear extends VaseShot:
	const S := 0.36
	var king: Node2D
	var f := {}
	var pto := {}
	var hand: Node2D
	var disc: Array[Node2D] = []
	var gleam: Node2D
	func steps() -> Array[Callable]:
		return [func() -> void: king = group(self, Vector2(720, 330), S, 0.05); art(king, VaseHour.bed, Vector2.ZERO, 1.0, 0.0, S),
			func() -> void: f = VaseHour.face(self, king, S); VaseHour.shut(self, f, HALF),
			func() -> void:
				hand = group(self)
				for i in 2: disc.append(group(hand))
				art(disc[0], func(k: VaseInk) -> void: VaseProps.mirror(k, 190))
				art(disc[1], _back)
				gleam = art(disc[0], func(k: VaseInk) -> void:
					k.shape("M -30 -160 C -10 -165 20 -164 44 -155 L -14 156 C -40 154 -62 148 -80 138 Z", Color(W, 0.34)); k.shape("M 62 -148 L 82 -138 L 34 150 L 12 156 Z", Color(W, 0.24))),
			func() -> void: art(hand, func(k: VaseInk) -> void:
				k.xf = Transform2D(-PI / 2 - 0.02, Vector2(372, 5)) * Transform2D(0, Vector2(0.80, 0.80), 0, Vector2.ZERO); VaseHand.grip(k, T, 1200.0)),
			func() -> void: pto = man(self, VaseMan.MARSHALS.ptolemy, Vector2(1690, 330), 2.8, -1.16, true)]
	## the engraved side, which is what shows while it lies over his mouth
	static func _back(k: VaseInk) -> void:
		VaseProps.mirror(k, 190)
		k.dot(Vector2.ZERO, 176, K); k.dot(Vector2.ZERO, 171, T)
		k.ring(Vector2.ZERO, 158, 3.0, K); k.ring(Vector2.ZERO, 116, 3.0, K); k.ring(Vector2.ZERO, 40, 3.0, K)
		for i in 24: k.stroke(VaseInk.smooth(PackedVector2Array([Vector2.from_angle(TAU * i / 24.0) * 122.0, Vector2.from_angle(TAU * (i + 0.7) / 24.0) * 138.0, Vector2.from_angle(TAU * (i + 0.5) / 24.0) * 152.0]), false, k.px), K, 6.0, 0.5)
		var was := k.xf
		for i in 6:
			k.xf = was * Transform2D(TAU * i / 6.0, Vector2.ZERO)
			VaseProps.palmette(k, Vector2(0, -56), 50, K)
		k.xf = was
		k.dot(Vector2.ZERO, 14, K)
	func at(t: float) -> void:
		film.fever = 0.0; film.level = 0.5; film.open = 1.0
		film.dull = 1.0 - sm(t, 0.1, 1.7) + sm(t, 10.7, 11.0)
		king.scale = Vector2.ONE * S * (1.0 + 0.035 * sm(t, 0.0, 11.0))
		# it comes down over his mouth and is held there. Then he turns it to the lamp
		var come := body(t, 1.1, 2.3, 0.03)
		var lift := sm(t, 5.9, 7.2)
		var turn_ := sm(t, 6.3, 7.3) * PI
		var mouth := king.transform * Vector2(10, 800)
		var live := Vector2(sin(t * 1.6) * 2.2, sin(t * 2.1) * 1.8)
		hand.position = mouth + Vector2(560, 420) * (1.0 - come) + Vector2(90, -8) * lift + live
		hand.rotation = -0.16 + 0.22 * (1.0 - come) - 0.05 * lift
		for i in 2: disc[i].scale = Vector2(1.0, maxf(absf(cos(turn_)), 0.04))
		disc[1].visible = turn_ < PI * 0.5
		disc[0].visible = not disc[1].visible
		gleam.position = Vector2(lerpf(-150.0, 120.0, sm(t, 7.0, 8.6)), 0)
		gleam.modulate.a = sm(t, 7.0, 7.5) * (1.0 - sm(t, 8.2, 8.9))
		(pto.all as Node2D).position = pto.pos + Vector2(190, -60) * (1.0 - out(t, 0.8, 2.2)) + Vector2(-20, 14) * sm(t, 2.4, 3.6) + Vector2(18, -10) * sm(t, 8.6, 9.8)
		(pto.neck as Node2D).rotation = 0.10 + 0.10 * sm(t, 2.4, 3.6) - 0.16 * sm(t, 8.8, 9.9)
		look(pto, Vector2(0.2, 2.2) + Vector2(0.5, 0.4) * sm(t, 6.4, 7.0))
		(pto.jaw as Node2D).rotation = maxf(0.0, sin(t * 11.0) * 0.6 + sin(t * 17.3) * 0.5) * 0.13 * (sm(t, 5.0, 5.2) - sm(t, 9.4, 9.7))

# ------------------------------------------------------------------ the ring of them

class RingShot extends VaseShot:
	const S := 0.120
	## who, his waist, size, turn, facing left
	const SEATS := [
		["ptolemy", Vector2(-80, 350), 2.15, 1.46, false],
		["lysimachos", Vector2(-120, 30), 1.75, 1.72, false],
		["leonnatos", Vector2(-60, 1010), 2.05, 0.62, false],
		["seleukos", Vector2(1720, 30), 1.75, -1.72, true],
		["peukestas", Vector2(1720, 370), 1.95, -1.50, true],
		["perdiccas", Vector2(1650, 1050), 2.35, -0.60, true]]
	const SHADE := "M 40 302 C 36 240 38 184 74 160 C 84 152 82 140 78 124 C 58 100 58 48 96 33 C 130 28 138 58 137 80 L 147 104 L 139 122 C 140 142 132 152 122 152 C 122 162 124 168 150 190 C 162 230 158 270 154 302 Z"
	const JUMP := [9.0, 11.6]
	var king: Node2D
	var men: Array[Dictionary] = []
	var shades: Array[Node2D] = []
	var pool: CanvasGroup
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: king = group(self, Vector2(800, 212), S); art(king, VaseHour.bed, Vector2.ZERO, 1.0, 0.0, S),
			func() -> void: art(king, VaseHour.hands, Vector2.ZERO, 1.0, 0.0, S); art(king, VaseHour.hem, Vector2.ZERO, 1.0, 0.0, S),
			func() -> void: var f := VaseHour.face(self, king, S); VaseHour.shut(self, f, HALF),
			func() -> void:
				# one lamp: where two shadows cross it is no darker, so they are laid on together
				pool = CanvasGroup.new()
				pool.self_modulate.a = 0.50
				add_child(pool)
				for i in SEATS.size():
					var g := group(pool)
					art(g, func(k: VaseInk) -> void: k.xf = Transform2D(0, Vector2(-100, -300)); k.shape(SHADE, Color("#2a130a")))
					shades.append(g)]
		for i in SEATS.size():
			o.append(func() -> void:
				var s: Array = SEATS[i]
				men.append(man(self, VaseMan.MARSHALS[s[0]], s[1], s[2], s[3], s[4])))
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.level = 0.5; film.open = 1.0
		var day := 0 if t < JUMP[0] else 1 if t < JUMP[1] else 2
		film.dull = [0.0, 0.12, 0.26][day] + (1.0 - sm(t, 0.0, 0.5)) + sm(t, 14.1, 14.6)
		# the lamp has burned down and somebody has moved it: every shadow is somewhere else
		var from: Vector2 = [Vector2(0.55, 0.10), Vector2(-0.10, 0.95), Vector2(-0.70, -0.25)][day]
		for i in men.size():
			var s: Array = SEATS[i]
			var d := men[i]
			var side := -1.0 if i < 3 else 1.0
			var still := sin(t * (0.7 + 0.11 * i) + i * 2.1 + day * 1.7)
			# where each of them has got to by then
			var down: float = [0.0, 0.10, 0.17][day] * (0.7 + 0.3 * sin(i * 2.7 + day))
			var pos: Vector2 = s[1] + Vector2(side * [0.0, 14.0, 34.0][day], [0.0, 10.0, -6.0][day] * sin(i * 1.9 + day * 2.0)) + Vector2(0, still * 1.6)
			pos.x -= side * maxf(0.0, 1600.0 - film.across()) * 0.40      # a tall window sees less of the picture's width
			if i == 0: pos += Vector2(-46, 22) * sm(t, 0.7, 2.0)      # he sits down
			(d.all as Node2D).position = pos
			(d.all as Node2D).rotation = float(s[3]) + still * 0.006 - side * down * 0.25 * (1.0 if not s[4] else -1.0) * (-side)
			(d.neck as Node2D).rotation = 0.13 + down + still * 0.012
			look(d, Vector2(-0.4, 2.2))
			var big: float = float(s[2]) * [1.25, 1.42, 1.34][day]
			shades[i].position = pos + from * 200.0 - Vector2(side * [120.0, 90.0, 210.0][day], 0)
			shades[i].rotation = (d.all as Node2D).rotation + from.x * 0.18
			shades[i].scale = Vector2(-big if s[4] else big, big)
		# he looks at the king's hand, and asks
		var p: Dictionary = men[5]
		var ask := sm(t, 1.0, 1.5)
		var told := sm(t, 6.4, 7.2)
		look(p, Vector2(1.2, 1.0).lerp(Vector2(-0.4, 3.0), told) * ask + Vector2(0.2, 1.6) * (1.0 - ask))
		(p.neck as Node2D).rotation += -0.12 * ask + 0.26 * told
		(p.jaw as Node2D).rotation = _talk(t, 2.1, 3.0)
		# Ptolemy answers without getting up
		var o: Dictionary = men[0]
		var up := sm(t, 3.5, 4.1) - sm(t, 7.7, 8.4)
		(o.neck as Node2D).rotation -= 0.20 * up
		look(o, Vector2(1.0, 0.4) * up + Vector2(-0.4, 2.2) * (1.0 - up))
		(o.jaw as Node2D).rotation = _talk(t, 4.5, 7.4)
		(men[4].neck as Node2D).rotation -= 0.08 * (sm(t, 2.6, 3.1) - sm(t, 4.6, 5.4))
		(men[2].neck as Node2D).rotation -= 0.10 * (sm(t, 2.9, 3.4) - sm(t, 5.0, 5.9))
	static func _talk(t: float, a: float, b: float) -> float: return maxf(0.0, sin(t * 11.0) * 0.6 + sin(t * 17.3) * 0.5) * 0.17 * (sm(t, a - 0.1, a + 0.05) - sm(t, b - 0.1, b + 0.1))

# ------------------------------------------------------------------ the dark coin, and his eyes

class Fare extends VaseShot:
	const DARK := Color(0.52, 0.46, 0.37)
	const LIE := Vector2(1010, 520)
	const CUT := 3.3                        ## from the case to the king
	var case_: Node2D
	var lying: Node2D
	var king: Node2D
	var f := {}
	var lip: Node2D
	var coin: Node2D
	var hold: Node2D
	var press: Node2D
	func steps() -> Array[Callable]:
		return [func() -> void: case_ = group(self); art(case_, _case),
			func() -> void:
				var n := (film as VaseHour).left
				for i in n: art(case_, func(k: VaseInk) -> void: k.xf = Transform2D(0, Vector2(0.62, 0.24), 0, Vector2.ZERO); VaseProps.coin(k), Vector2(430 + i * 68, 524))
				lying = art(case_, func(k: VaseInk) -> void: VaseProps.coin(k, false), LIE, 1.0, 0.0, 1.6)
				lying.modulate = DARK,
			func() -> void: king = group(self); art(king, VaseHour.bed, Vector2.ZERO, 1.0, 0.0, 0.8),
			func() -> void: f = VaseHour.face(self, king, 0.8),
			func() -> void: coin = art(king, func(k: VaseInk) -> void: VaseProps.coin(k, false), Vector2.ZERO, 1.9, 0.0, 0.8); coin.modulate = DARK,
			func() -> void: lip = art(king, _lip, Vector2.ZERO, 1.0, 0.0, 0.8),
			func() -> void: hold = group(self); art(hold, _pinch, Vector2.ZERO, 1.0, 0.0, 1.6),
			func() -> void:
				press = group(king)
				art(press, func(k: VaseInk) -> void:
					var h := VaseHand.hand(k, {"f": [[-14, -13, -10], [15, 14, 11], [34, 120, 172], [40, 118, 168]], "thumb": [-58, -30, -4], "len": [[1, 1, 1], [0.93, 0.93, 0.93], [0.8, 0.62, 0.5], [0.8, 0.62, 0.5]]}, true, T, 900.0, 1.06)
					VaseHand.finger_lines(k, h, true), Vector2.ZERO, 3.7, 0.0, 0.8)]
	## Ptolemy's writing case with its lid shut, the cup, and the purple cloth
	static func _case(k: VaseInk) -> void:
		k.solid("M 250 470 L 1350 470 L 1450 580 L 150 580 Z", T3, 8.0)
		k.solid("M 150 580 L 1450 580 L 1450 760 L 150 760 Z", T, 8.0)
		k.line("M 262 484 L 1338 484 M 172 566 L 1428 566", 3.0, K, 0.0)
		VaseProps.meander(k, 176, 1424, 600, 46, K, 7.0)
		k.stroke(PackedVector2Array([Vector2(150, 668), Vector2(1450, 668)]), PUR, 12.0, 0.0)
		VaseProps.tongues(k, 176, 1424, 684, 62, 31, K)
		k.solid("M 602 586 C 608 572 672 572 678 586 L 678 650 C 672 664 608 664 602 650 Z", VaseInk.GOLD2, 6.0); k.dot(Vector2(640, 618), 9.0, K)
		k.fill(PackedVector2Array([Vector2(-200, 764), Vector2(1800, 764), Vector2(1800, 776), Vector2(-200, 776)]), T)
		k.line("M -200 796 L 1800 796", 4.0, T, 0.0)
		k.xf = Transform2D(0, Vector2(320, 536)) * Transform2D(0, Vector2(1.15, 1.15), 0, Vector2.ZERO); VaseProps.cup(k); k.xf = Transform2D.IDENTITY
		# the cloth lies over the lid and hangs down the front
		k.solid("M 836 486 C 930 474 1090 476 1190 486 L 1236 566 C 1244 600 1238 650 1246 700 L 1206 684 L 1170 712 L 1124 690 L 1080 716 L 1030 694 L 984 718 L 938 692 L 890 712 L 850 692 L 812 706 C 820 650 808 610 800 570 Z", PUR, 6.0)
		for s: String in ["M 846 498 C 940 488 1090 488 1180 498", "M 806 578 C 940 570 1100 570 1234 578", "M 860 580 C 866 620 858 660 864 694", "M 950 576 C 944 620 954 660 948 690", "M 1050 576 C 1058 620 1046 660 1052 694", "M 1140 576 C 1134 620 1146 660 1140 694"]: k.line(s, 3.2, ROSE, 0.5)
		k.line("M 816 690 L 852 676 L 890 696 L 938 676 L 984 702 L 1030 678 L 1080 700 L 1124 674 L 1170 696 L 1206 668 L 1242 684", 4.0, VaseInk.GOLD, 0.0)
	## thumb and finger, on an arm long enough to leave the picture
	static func _pinch(k: VaseInk) -> void:
		k.solid("M 400 -312 L 1240 -1320 L 1440 -1140 L 540 -190 Z", T, 7.0)
		VaseHand.pinch(k)
		k.fill(PackedVector2Array([Vector2(384, -285), Vector2(440, -354), Vector2(579, -231), Vector2(520, -166)]), T)
	## the under lip and the chin again, over whatever goes in between the lips
	static func _lip(k: VaseInk) -> void:
		k.shape("M -250 862 C -90 896 90 896 250 862 C 230 940 180 1000 150 1160 L -150 1160 C -180 1000 -230 940 -250 862 Z", T)
		k.line("M -250 862 C -90 896 90 896 250 862", 22.0, K, 0.6); k.line("M -150 980 C -60 1010 60 1010 150 980", 13.0, K, 0.8)
	func at(t: float) -> void:
		film.fever = 0.0; film.level = 0.5; film.open = 1.0
		var there := t < CUT
		case_.visible = there; king.visible = not there
		film.dull = 0.16 + 0.84 * (1.0 - sm(t, 0.0, 0.5)) + 0.84 * (sm(t, CUT - 0.3, CUT) - sm(t, CUT, CUT + 0.35)) + sm(t, 14.0, 14.4)
		if there:
			# off the cloth, up on its edge between his fingers, and away
			var come := sm(t, 0.5, 1.35)
			var up := sm(t, 1.62, 2.3)
			var go := ins(t, 2.3, CUT)
			var at_ := LIE + Vector2(0, -230) * up + Vector2(200, -420) * go
			hold.visible = true
			hold.scale = Vector2.ONE * (1.0 + 0.10 * up)
			hold.position = at_ + Vector2(330, -520) * (1.0 - come) + Vector2(6, -10) * (1.0 - up)
			hold.rotation = -0.62 + 0.62 * up
			case_.scale = Vector2.ONE * (1.0 + 0.02 * t / CUT)
			case_.position = -MID * 0.02 * t / CUT
			lying.position = at_
			lying.scale = Vector2(1.0, lerpf(0.34, 1.0, up)) * (0.86 + 0.24 * up)
			lying.rotation = 0.2 * up
			coin.visible = false; press.visible = false
			return
		# his mouth, then up to his eyes
		var c := t - CUT
		var up_ := sm(c, 2.0, 3.3)
		var z := lerpf(0.52, 0.80, up_)
		king.scale = Vector2.ONE * z
		king.position = Vector2(800, 470) - Vector2(0, lerpf(700.0, 70.0, up_)) * z
		var down := body(c, 0.15, 0.95, 0.02)
		var inn := sm(c, 1.05, 1.65)
		var off := sm(c, 1.75, 2.5)
		var slot := Vector2(6, 850)
		var cp := slot + Vector2(420, -900) * (1.0 - down) + Vector2(-6, 128) * inn
		coin.visible = inn < 1.0
		coin.position = cp
		coin.scale = Vector2(1.9, 1.9)
		hold.visible = off < 1.0
		hold.scale = Vector2.ONE * 0.9
		hold.position = king.transform * (cp - Vector2(0, 40) * inn + Vector2(560, -1100) * off)
		hold.rotation = 0.12 * (1.0 - down) + 0.10 * off
		# two fingers on the lids. They stay there until it's done
		var on := body(c, 3.1, 4.1, 0.02)
		var shut_ := sm(c, 4.25, 5.3)
		var give := sm(c, 5.3, 5.9) - sm(c, 6.9, 7.6)
		var away := sm(c, 7.7, 8.9)
		press.visible = c > 3.0 and away < 1.0
		press.rotation = PI + 0.19 + 0.10 * (1.0 - on) - 0.12 * away
		press.scale = Vector2.ONE * (1.0 + 0.012 * give)
		press.position = Vector2(190, -1600) + Vector2(260, -1500) * (1.0 - on) + Vector2(0, 88) * shut_ + Vector2(0, 16) * give + Vector2(300, -1500) * away
		VaseHour.shut(self, f, HALF * (1.0 - shut_))

# ------------------------------------------------------------------ the file, from inside it

class Past extends VaseShot:
	const S := 1.5                          ## how big he lies there
	const HEAD := Vector2(560, 500)         ## the hinge of his neck on the pillow
	static func pass_at(i: int) -> float: return 0.2 + i * 0.80
	var room: Node2D
	var king := {}
	var pto := {}
	var flame: Node2D
	var men: Array[Dictionary] = []
	var mine: Node2D
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: room = group(self); art(room, _behind, Vector2.ZERO, 1.0, 0.0, 1.6),
			func() -> void: pto = man(room, VaseMan.MARSHALS.ptolemy, Vector2(300, 610), 1.62, 0.16); art(pto.all, _seat, -Vector2(300, 610) / 1.62, 1.0 / 1.62, 0.0, 2.6),
			func() -> void: art(room, _bed, Vector2.ZERO, 1.0, 0.0, 2.6),
			_lay,
			func() -> void: art(room, _cover, Vector2.ZERO, 1.0, 0.0, 2.6),
			func() -> void:
				var l := group(room, Vector2(980, 60))
				art(l, func(k: VaseInk) -> void: k.xf = Transform2D(0, Vector2(0.9, 0.9), 0, Vector2.ZERO); _lamp(k), Vector2.ZERO, 1.0, 0.0, 1.6)
				flame = group(l, Vector2(92, 98))
				art(flame, VaseProps.flame, Vector2.ZERO, 0.8, 0.0, 2.0)]
		for i in 13: o.append(_one.bind(i))
		# below the picture, for a tall window
		o.append(func() -> void: art(self, func(k: VaseInk) -> void:
			k.fill(PackedVector2Array([Vector2(-200, 1010), Vector2(1800, 1010), Vector2(1800, 2600), Vector2(-200, 2600)]), K)
			k.stroke(PackedVector2Array([Vector2(-200, 1014), Vector2(1800, 1014)]), T, 5.0, 0.0)))
		o.append(func() -> void:
			# what we have under our own arm
			mine = group(self)
			art(mine, func(k: VaseInk) -> void: VaseMan.helmet(k, "phryg", VaseInk.VIO), Vector2.ZERO, 3.6))
		return o
	static func _behind(k: VaseInk) -> void:
		k.stroke(PackedVector2Array([Vector2(-900, 172), Vector2(2500, 172)]), T, 4.0, 0.0)
		VaseProps.meander(k, -900, 2500, 184, 30, Color(T, 0.8), 4.0)
		k.stroke(PackedVector2Array([Vector2(-900, 226), Vector2(2500, 226)]), T, 4.0, 0.0)
	static func _lamp(k: VaseInk) -> void:
		k.line("M 0 -200 L 0 40 M 0 40 L -62 96 M 0 40 L 62 96", 3.4, T3, 0.0)
		k.solid("M -66 96 L 66 96 C 80 96 96 100 108 108 C 100 122 80 124 66 122 C 50 144 -50 144 -66 122 Z", T, 5.0)
		k.line("M -58 108 L 60 108", 2.2, K, 0.1); k.dot(Vector2(0, 92), 9.0, T)
	## what Ptolemy sits in, and the rest of him
	static func _seat(k: VaseInk) -> void:
		k.solid("M 212 596 C 196 700 200 800 188 900 L 322 900 L 322 596 Z", PUR, 5.0)
		for q: String in ["M 236 604 C 226 700 232 800 220 896", "M 262 604 C 258 700 262 800 252 896", "M 290 604 C 288 700 294 800 286 896"]: k.line(q, 3.0, ROSE, 0.6)
		k.line("M 214 598 C 240 612 270 614 300 610", 5.0, T, 0.2)
	## the bed from the side: turned legs, a rail with the key pattern, the mattress and two pillows
	static func _bed(k: VaseInk) -> void:
		for x: float in [330.0, 1450.0]:
			k.solid("M %.1f 560 L %.1f 560 L %.1f 650 L %.1f 666 L %.1f 720 L %.1f 742 L %.1f 850 L %.1f 850 L %.1f 742 L %.1f 720 L %.1f 666 L %.1f 650 Z" % [x - 34, x + 34, x + 34, x + 16, x + 16, x + 34, x + 26, x - 26, x - 34, x - 16, x - 16, x - 34], T, 5.0)
			VaseProps.palmette(k, Vector2(x, 632), 27, K); VaseProps.palmette(k, Vector2(x, 812), 25, K)
			k.stroke(PackedVector2Array([Vector2(x - 30, 658), Vector2(x + 30, 658)]), K, 3.0, 0.0); k.stroke(PackedVector2Array([Vector2(x - 30, 752), Vector2(x + 30, 752)]), K, 3.0, 0.0)
		# the headboard, curled over
		k.solid("M 300 600 L 300 520 C 296 460 250 440 236 470 C 230 492 254 500 262 486 C 230 540 236 580 262 600 Z", T, 5.0)
		k.solid("M 296 566 L 1484 566 L 1484 640 L 296 640 Z", T, 5.0)
		k.stroke(PackedVector2Array([Vector2(296, 578), Vector2(1484, 578)]), K, 2.6, 0.0); k.stroke(PackedVector2Array([Vector2(296, 630), Vector2(1484, 630)]), K, 2.6, 0.0)
		VaseProps.meander(k, 368, 1412, 588, 32, K, 4.0)
		k.solid("M 300 530 C 296 526 1490 524 1490 534 L 1490 568 L 300 568 Z", T2, 5.0)
		for i in 34: k.stroke(PackedVector2Array([Vector2(316 + i * 35, 532), Vector2(312 + i * 35, 564)]), PUR if i % 2 else K, 4.6, 0.2)
		k.solid("M 296 548 C 268 520 280 484 318 484 C 400 474 520 480 566 500 C 590 520 580 548 556 550 Z", T3, 5.0)
		k.line("M 306 496 C 296 510 296 530 306 542 M 322 494 C 312 510 312 530 322 543", 5.0, PUR, 0.2)
		k.line("M 380 492 C 420 506 470 508 510 500", 2.4, K, 0.8)
	func _lay() -> void:
		var g := group(room, HEAD, S, -PI / 2 + 0.10)
		var close := 2.6
		var o := VaseMan.NECK
		var m := {"hair": "king", "dress": "chiton", "band": "#efe2c6", "lined": 1}
		art(g, func(k: VaseInk) -> void: VaseMan.bust(k, m), -o, 1.0, 0.0, S * close)
		art(g, func(k: VaseInk) -> void: VaseMan.jaw(k, m), -o, 1.0, 0.0, S * close)
		art(g, func(k: VaseInk) -> void:
			VaseMan.head(k, m, false)
			# shut, and they stay shut
			k.shape("M 114.6 90 C 117 79.6 126 75.8 135 81 L 133.4 91 C 128 93.6 120 93.6 114.6 90 Z", T)
			k.line("M 115.8 86.4 C 120 91.2 127.6 92.2 133 87.8", 2.3, K, 0.45)
			k.line("M 117 82.4 C 121 78.6 127 77.4 132.4 79.6", 1.0)
			k.line("M 119 85 C 122.6 82.6 127.6 82 131.4 83.6", 0.7, Color(DIL, 0.7))
			for i in 5: k.line("M %.1f %.1f l %.1f 3.2" % [119.0 + i * 2.9, 89.4 + sin(i * 0.8) * 1.4, 0.4 + i * 0.35], 0.8, K, 0.8), -o, 1.0, 0.0, S * close)
	## the coverlet over him, his hands on it, the ring
	static func _cover(k: VaseInk) -> void:
		k.solid("M 742 436 C 800 414 900 424 980 440 C 1090 458 1210 470 1290 468 C 1330 440 1352 404 1384 404 C 1420 408 1440 470 1470 510 C 1500 540 1500 580 1498 610 C 1440 624 1400 604 1340 616 C 1260 630 1200 606 1120 618 C 1040 630 980 606 900 616 C 840 624 790 610 748 616 C 734 560 724 480 742 436 Z", T, 5.0)
		_arm(k)
		k.line("M 762 434 C 746 490 752 560 768 612", 11.0, PUR, 0.0); k.line("M 776 431 C 760 490 766 560 782 613 M 750 440 C 736 490 740 560 754 613", 2.4, K, 0.0)
		for i in range(2, 7): k.stroke(PackedVector2Array([Vector2(786 - 8 * sin(i * 0.5), 452 + i * 23), Vector2(806 - 8 * sin(i * 0.5), 452 + i * 23), Vector2(806 - 8 * sin(i * 0.5), 464 + i * 23), Vector2(795 - 8 * sin(i * 0.5), 464 + i * 23)]), K, 2.6, 0.0)
		for s: String in ["M 860 470 C 900 520 910 570 900 612", "M 1060 480 C 1040 530 1050 580 1066 616", "M 1180 486 C 1170 530 1180 570 1196 608", "M 1300 480 C 1290 520 1300 570 1320 612", "M 1390 430 C 1380 480 1390 550 1410 606"]: k.line(s, 3.0, K, 0.8)
	static func _arm(k: VaseInk) -> void:
		k.solid("M 752 474 C 830 448 910 436 960 432 L 968 458 C 910 466 850 482 760 512 Z", T, 4.0)
		var px := k.px
		k.px = px / 0.21
		k.xf = Transform2D(1.52, Vector2(960, 446)) * Transform2D(0, Vector2(0.21, 0.21), 0, Vector2.ZERO)
		var h := VaseHand.hand(k, {"f": [[-2, 8, 18], [2, 11, 20], [6, 14, 22], [12, 18, 24]], "thumb": [-26, -4, 14]}, true, T, 40.0, 1.08)
		VaseHand.finger_lines(k, h, true)
		var b: PackedVector2Array = h.f[2][1]
		k.xf = k.xf * Transform2D((b[1] - b[0]).angle() - PI / 2, b[0].lerp(b[1], 0.5))
		VaseProps.ring_near(k, 28, 7, 22)
		k.px = px; k.xf = Transform2D.IDENTITY
	func _one(i: int) -> void:
		var m: Dictionary = VaseBed.File.MEN[i]
		var size := 2.2 * (0.97 + 0.05 * sin(i * 2.4))
		var d := man(self, m, Vector2(-900, 1100), size, 0.0, true)
		var hs := group(d.all, Vector2(28, -66))
		art(hs, func(k: VaseInk) -> void: VaseMan.helmet(k, m.hold, Color(str(m.get("crest", "#6a2a4c")))), Vector2.ZERO, 0.92, 0.12, size)
		art(d.all, func(k: VaseInk) -> void:
			k.xf = Transform2D(0.16, Vector2(-34, -116)); VaseMan.limb(k, 74, 19, 15, 3.5, T if m.dress != "cloak" else Color(str(m.cloak)))
			k.xf = Transform2D(-1.36, Vector2(-46, -44)); VaseMan.limb(k, 84, 14.5, 9.5, 2.5), Vector2.ZERO, 1.0, 0.0, size)
		men.append(d)
	func at(t: float) -> void:
		film.fever = 0.0; film.level = 0.5; film.open = 1.0
		film.dull = 0.14 + 0.86 * (1.0 - sm(t, 0.0, 0.8)) + 0.86 * sm(t, 16.4, 17.9)
		# we move up with the file, stop where he lies, and look
		var walk := sm(t, -2.0, 11.4)
		var near := sm(t, 10.4, 13.6)
		var step := absf(sin(t / 0.80 * PI)) * 5.0 * (1.0 - sm(t, 10.0, 11.4))
		var z := lerpf(1.0, 2.9, near) + 0.05 * sm(t, 13.0, 18.0)
		var focus := Vector2(lerpf(1180.0, 640.0, walk), 450).lerp(Vector2(535, 482), near)
		room.scale = Vector2.ONE * z
		room.position = Vector2(800, lerpf(450.0, 385.0, near)) - focus * z + Vector2(0, step)
		flame.scale = Vector2(1.0 - sin(t * 17.0) * 0.04, 1.0 + sin(t * 17.0) * 0.06 + sin(t * 29.0) * 0.04)
		flame.rotation = sin(t * 9.0) * 0.05
		(pto.neck as Node2D).rotation = 0.30 + sin(t * 0.8) * 0.01
		look(pto, Vector2(-0.4, 2.4))
		# he gives the last man room
		(pto.all as Node2D).position = pto.pos + Vector2(-330, 0) * sm(t, 8.2, 10.6)
		var head_x := room.position.x + 545.0 * z
		for i in men.size():
			var k := t - Past.pass_at(i)
			# he slows by the king's face, and goes on
			var x := head_x - (k - 0.22 * sin(clampf(k + 0.6, 0.0, 1.2) / 1.2 * TAU)) * 300.0 * (1.0 + 0.35 * u(k, 0.4, 2.5))
			var all: Node2D = men[i].all
			all.visible = x > -330 and x < 1960
			if not all.visible: continue
			var ph := (k + i * 0.17) / 0.62
			all.position = Vector2(x, 1096 + 14 * sin(i * 1.7) - absf(sin(ph * PI)) * 9.0)
			all.rotation = -0.03 - sin(ph * TAU) * 0.010
			var nod := sm(k, -1.0, -0.35) - sm(k, 0.7, 1.4)
			(men[i].neck as Node2D).rotation = 0.06 + 0.34 * nod
			look(men[i], Vector2(0.4, -1.6) * sm(k, -2.6, -1.8) * (1.0 - nod) + Vector2(-0.8, 2.6) * nod)
		mine.position = Vector2(1330, 860) + Vector2(260, 420) * (1.0 - sm(t, 10.8, 12.6)) + Vector2(0, sin(t * 1.1) * 2.5)
		mine.rotation = 0.16
