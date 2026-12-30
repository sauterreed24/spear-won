class_name ReignFilm
## The painted band at the end of a reign (Reign): each war as one picture, with the man you beat walking off and his armour going up on a post, and
## then the island with nobody coming for it. In the manner of the opening (VaseShot, Telling).
##
##   await ReignFilm.play(film, w)          # film: a Telling made with ReignFilm.shots(w)

const K := VaseInk.K
const T := VaseInk.T
const T2 := VaseInk.T2
const DARK := VaseGames.DARK
const GROUND := {"syr": 1, "car": 3, "rom": 4, "mac": 0}
const VINES := 9
const HELM := {"syr": "cor", "car": "attic", "rom": "attic", "mac": "phryg"}
const DYE := {"syr": "#1f5666", "car": "#8a4a3c", "rom": "#8a3524", "mac": "#6a2a4c"}
const LAST := "Nobody came the year after that. The vines on the mountain did well."

static func shots(w: War) -> Array[VaseShot]:
	var mine: Dictionary = PeaceView.MEN.alexander if w.state.pfac == "mac" else PeaceView.MEN.get(w.state.lead, PeaceView.MEN.menon)
	var out: Array[VaseShot] = []
	for x: Dictionary in Reign.wars(w): out.append(Beaten.new(x.foe, mine))
	out.append(Quiet.new(mine, Reign.wars(w).map(func(x: Dictionary) -> String: return x.foe)))
	return out

static func play(film: Telling, w: War) -> void:
	var says := Reign.told(w)
	film.wants(["shields_down", "march", "op_murmur"])
	film.play()
	await film.painted()
	for i in says.size():
		if film.skipping: return
		film.cut(i)
		film.voice("march", -14.0)
		_clang(film)
		await film.tell(i, [{"c": "", "n": Reign.TITLES[i], "t": says[i]}])
	if film.skipping: return
	await film.show_for(says.size(), 1.6)
	await film.tell(says.size(), [{"c": "", "n": "Sicily", "t": LAST}])
	await film.rest(0.8)

static func _clang(film: Telling) -> void:
	await film.get_tree().create_timer(Beaten.HANGS).timeout
	if is_instance_valid(film) and not film.skipping: film.voice("shields_down", -6.0)

## the post with a beaten man's things on it, standing on y 0 and about 400 high
static func trophy(k: VaseInk, foe: String) -> void:
	var dye := Color(DYE[foe])
	for s: Array in [[-70, 96, 0.16], [84, 88, -0.2]]:
		k.xf = Transform2D(s[2], Vector2(s[0], 0))
		VaseGames.spear(k, 0, -430, 0, 6.0, T2)
	k.xf = Transform2D.IDENTITY
	k.solid("M -9 6 L -8 -400 L 8 -400 L 10 6 Z", VaseInk.DIL, 5.0)
	k.solid("M -150 -300 L 150 -306 L 150 -290 L -150 -284 Z", VaseInk.DIL, 5.0)
	# the breastplate, and the strips that hang from it
	for i in 7: k.solid("M %d -178 l 18 0 l 2 56 l -22 0 Z" % (-64 + i * 18), VaseInk.W if i % 2 == 0 else dye, 3.0)
	k.solid("M -66 -300 C -46 -320 -26 -314 -20 -306 C -8 -296 8 -296 20 -306 C 28 -314 48 -320 66 -300 C 62 -262 54 -226 64 -176 L -64 -176 C -54 -226 -62 -262 -66 -300 Z", T, 5.0)
	k.line("M -44 -268 C -30 -244 -10 -246 0 -262 C 10 -246 30 -244 44 -268", 4.0, K, 0.4)
	k.line("M 0 -262 L 0 -196", 3.0, K, 0.4)
	k.line("M -30 -222 C -12 -210 12 -210 30 -222", 3.0, K, 0.5)
	k.xf = Transform2D(0.0, Vector2(1.05, 1.05), 0.0, Vector2(-104, -478))
	VaseGames.helmed(k, HELM[foe], dye)
	k.xf = Transform2D.IDENTITY
	for i in 6: k.dot(Vector2(-62 + i * 25, 4 + 5 * sin(i * 2.0)), 19, DARK, 12)

class Beaten extends VaseShot:
	const HANGS := 1.5
	var foe := "car"
	var mine := {}
	var me := {}
	var him := {}
	var ranks: Array[Node2D] = []
	var arm: Node2D
	func _init(f := "car", m := {}) -> void: foe = f; mine = m
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: art(group(self, Vector2(800, 520)), VaseGames.place.bind(GROUND[foe]))]
		for i in 5:
			o.append(func() -> void: ranks.append(art(self, func(k: VaseInk) -> void:
				VaseGames.spear(k, 40, -170 + sin(i * 2.0) * 16, 260, 5.0, DARK)
				VaseGames.rank(k, 1, 100.0, DARK, i + 2), Vector2(60 + i * 118, 610 + sin(i * 1.7) * 10), 0.92)))
		o.append_array([
			func() -> void: art(self, func(k: VaseInk) -> void: ReignFilm.trophy(k, foe), Vector2(820, 720), 1.18),
			func() -> void:
				arm = group(self, Vector2(976, 372))
				art(arm, func(k: VaseInk) -> void:
					k.line("M 0 0 L 0 40", 6.0, K, 0.0)
					k.dot(Vector2(0, 112), 88, K); k.dot(Vector2(0, 112), 83, Color(DYE[foe])); k.ring(Vector2(0, 112), 70, 4.0, T); k.dot(Vector2(0, 112), 17, T)),
			func() -> void:
				him = man(self, PeaceView.MEN[{"syr": "sosistratus", "car": "hamilcar", "rom": "postumius", "mac": "alexander"}[foe]], Vector2(1270, 960), 1.75),
			func() -> void: me = man(self, mine, Vector2(330, 990), 2.35)])
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 0.7)
		scale = Vector2.ONE * (1.06 - 0.06 * sm(t, 0.0, 7.0))
		position = -Vector2(820, 480) * (scale.x - 1.0)
		# his shield goes up last, and swings
		var on := ins(t, HANGS - 0.45, HANGS)
		arm.position = Vector2(976, 372 - 520.0 * (1.0 - on))
		arm.rotation = wob(t, HANGS, 1.5, 0.9) * 0.22
		for i in ranks.size(): ranks[i].position.y = 610 + sin(i * 1.7) * 10 - absf(wob(t, HANGS + 0.12 * i, 1.8, 0.8)) * 16.0
		# and he goes, and doesn't look round
		var x := 74.0 * t
		(him.all as Node2D).position = him.pos + Vector2(x, -absf(sin(t * 3.4)) * 8.0)
		(him.neck as Node2D).rotation = 0.24
		look(him, Vector2(0.6, 1.8))
		(me.neck as Node2D).rotation = -0.05 * sm(t, HANGS - 0.3, HANGS + 0.4) + sin(t * 0.8) * 0.01
		look(me, Vector2(1.5, -0.5))

## the mountain, the posts still standing, and whoever kept the island having a look at it
class Quiet extends VaseShot:
	var mine := {}
	var foes: Array = []
	var me := {}
	func _init(m := {}, f := []) -> void: mine = m; foes = f
	func steps() -> Array[Callable]:
		var o: Array[Callable] = [func() -> void: art(group(self, Vector2(900, 560)), VaseGames.place.bind(VINES))]
		for i in foes.size():
			o.append(func() -> void: art(self, func(k: VaseInk) -> void:
				ReignFilm.trophy(k, foes[i])
				k.dot(Vector2(128, -190), 62, K); k.dot(Vector2(128, -190), 57, Color(DYE[foes[i]])); k.dot(Vector2(128, -190), 12, T), Vector2(760 + i * 270, 716 - i * 26), 0.62 - i * 0.07))
		o.append(func() -> void: me = man(self, mine, Vector2(360, 1010), 2.5))
		return o
	func at(t: float) -> void:
		film.fever = 0.0; film.dull = 1.0 - sm(t, 0.0, 1.0)
		scale = Vector2.ONE * (1.0 + 0.05 * sm(t, 0.0, 9.0))
		position = -Vector2(1000, 430) * (scale.x - 1.0)
		(me.all as Node2D).position = me.pos + Vector2(0, sin(t * 1.1) * 2.5)
		(me.neck as Node2D).rotation = 0.05 - 0.10 * sm(t, 1.4, 2.8)
		look(me, Vector2(1.4, -0.6 * sm(t, 1.2, 1.8)))
