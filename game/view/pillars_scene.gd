class_name PillarsScene
extends ShoutScene
## The Pillars of Heracles (rules: Pillars): the shore, the two rocks, the king leaning on Menon or his ring on his spear, and three
## names to choose from. The army answers as it does after a battle, or doesn't when there's no name.
##
##   var film := PillarsScene.new(camp)
##   film.play()
##   var k: String = await film.ask()
##   await film.shout(k, [])

const CH := 11
const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const T3 := VaseInk.T3
const W := VaseInk.W
const GOLD := VaseInk.GOLD
var dead := false

func _init(c: Campaign = null) -> void:
	dead = c != null and not King.lives(c)
	var opts := Pillars.options(c) if c else []
	var names := Pillars.names(c) if c else []
	var p := {"on": true, "final": true, "reader": "alexander", "who": "", "earned": "", "his": 0, "mine": 0, "options": []}
	for i in opts.size():
		p.options.append({"k": names[i], "ok": true, "d": opts[i].s, "cost": 0, "t": "" if names[i] != Pillars.NOBODY else "Say there isn't one"})
	super(c, null, p, Pillars.lines({"kingDead": true} if dead else {}) if c else [])
	ch = CH

func _first() -> VaseShot: return Shore.new(dead)

func shout(k: String, lines: Array) -> void:
	if k != Pillars.NOBODY: await super(k, lines); return
	picked = k
	quiet()
	_row.visible = false
	voice("op_murmur", -12.0)
	await rest(2.6)

## sand, sea, a low sun, and two rocks a long way apart
class Shore extends VaseShot:
	var gone := false
	var king := {}
	var me := {}
	var sea: Node2D
	var ring: Node2D
	var ship: Node2D
	func _init(dead_ := false) -> void: gone = dead_
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: art(self, _far),
			func() -> void: sea = group(self); art(sea, _waves),
			func() -> void: ship = group(self, Vector2(800, 512)); art(ship, func(k: VaseInk) -> void: VaseGames._prow(k, Vector2.ZERO, 0.42 if gone else 0.26)),
			func() -> void: art(self, _sand)]
		if gone:
			o.append(func() -> void: art(self, func(k: VaseInk) -> void:
				# his spear, stood in the sand
				k.stroke(PackedVector2Array([Vector2(596, -60), Vector2(618, 800)]), K, 17.0, 0.0)
				k.stroke(PackedVector2Array([Vector2(596, -60), Vector2(618, 800)]), T2, 11.0, 0.0)))
			o.append(func() -> void: ring = group(self, Vector2(604, 300)); art(ring, func(k: VaseInk) -> void:
				k.stroke(PackedVector2Array([Vector2(0, -34), Vector2(0, 6)]), W, 4.0, 0.0)
				k.ring(Vector2(0, 32), 26.0, 15.0, K); k.ring(Vector2(0, 32), 26.0, 9.0, GOLD)
				k.solid("M -13 50 L 13 50 L 9 68 L -9 68 Z", GOLD, 4.0)))
		else: o.append(func() -> void: king = man(self, VaseGames.man_of("alexander"), Vector2(450, 900), 2.2, 0.10))
		o.append(func() -> void: me = man(self, VaseGames.man_of("menon"), Vector2(1170, 900), 2.05, 0.0, true))
		return o
	func _far(k: VaseInk) -> void:
		for i in 9: k.dot(Vector2(800, 470), 600.0 - i * 58.0, Color(0.85, 0.42, 0.14, 0.06), 420.0 - i * 42.0)
		k.dot(Vector2(800, 452), 92, T3)
		VaseGames.rocks(k, Vector2(800, 500), 1.0)
	func _waves(k: VaseInk) -> void:
		k.fill(PackedVector2Array([Vector2(-600, 498), Vector2(2200, 498), Vector2(2200, 1400), Vector2(-600, 1400)]), Color("#24150f"))
		for i in 7:
			var y := 512.0 + i * i * 5.0 + i * 8.0
			var pts := PackedVector2Array()
			for j in 24: pts.append(Vector2(-600 + j * 122 + (i % 2) * 60, y + (4.0 + i) * (1.0 if j % 2 else -1.0)))
			k.stroke(VaseInk.smooth(pts, false, k.px), Color(T, 0.55 - i * 0.05), 3.5 + i * 0.5, 0.0)
		# the sun on the water
		for i in 6: k.stroke(PackedVector2Array([Vector2(800 - 70 + i * 6, 520 + i * 26), Vector2(800 + 70 - i * 9, 520 + i * 26)]), Color(T3, 0.8 - i * 0.1), 7.0, 0.8)
	func _sand(k: VaseInk) -> void:
		k.solid("M -600 742 C -200 700 200 716 560 740 C 960 768 1400 708 2200 736 L 2200 2400 L -600 2400 Z", Color("#3a2114"), 5.0)
		for i in 26: k.dot(Vector2(-300.0 + i * 88.0, 790.0 + sin(i * 2.7) * 26.0), 3.4, Color(T, 0.5))
	func at(t: float) -> void:
		var f := film as Telling
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 0.8)
		scale = Vector2.ONE * (1.0 + 0.04 * sm(t, 0.0, 14.0))
		position = -Vector2(800, 460) * (scale.x - 1.0)
		sea.position.x = sin(t * 0.5) * 16.0
		ship.position = Vector2((800.0 if gone else 850.0) + sin(t * 0.3) * 8.0, 512 + sin(t * 1.1) * 3.0)
		ship.rotation = sin(t * 0.9) * 0.02
		(me.all as Node2D).position = me.pos + Vector2(-40.0 * sm(t, 1.0, 2.6), sin(t * 1.1 + 1.0) * 1.8)
		(me.neck as Node2D).rotation = 0.06 + sin(t * 0.8) * 0.012
		look(me, Vector2(0.9, 0.2))
		if gone: ring.rotation = sin(t * 1.4) * 0.10; return
		var lean := body(t, 0.8, 2.4, 0.03)
		(king.all as Node2D).position = king.pos + Vector2(120.0 * lean, 8.0 * lean + sin(t * 1.2) * 1.6)
		(king.all as Node2D).rotation = king.turn + 0.07 * lean
		(king.jaw as Node2D).rotation = VaseGames.talk(t) if f and f.talking() and f.talker == "alexander" else 0.0
		look(king, Vector2(1.0, 0.0))
