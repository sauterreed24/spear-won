class_name TentScene
extends ShoutScene
## The evening after Rome, painted: the old consul at the broken fence with his bill, and then the tent, where the king (or Perdiccas,
## if he's dead) asks Menon why he gave the order. The answers are cards, as names are in ShoutScene.
##
##   var film := TentScene.new(camp, outro, lines, chapter)      # Scenario.outro with "tent": how many of the lines are said outside
##   film.play()
##   var i: int = await film.answer()
##   await film.go_on(lines)

var where := 1
var outside := 0
var dead := false

func _init(c: Campaign = null, o := {}, lines := [], chapter := 1, dead_ := false) -> void:
	where = chapter
	dead = dead_
	outside = int(o.get("tent", 0))
	var p := {"on": true, "final": false, "reader": "alexander", "who": "", "earned": "", "his": 0, "mine": 0, "options": []}
	for x: Dictionary in o.get("options", []): p.options.append({"k": str(p.options.size()), "t": x.t, "d": x.s, "ok": true, "cost": 0, "bare": true})
	super(c, null, p, lines)
	ch = chapter
	_mine.append(VaseGames.Table.new("perdiccas" if dead else "alexander", "" if dead else "perdiccas", chapter))
	wants(["fire", "march"])

func _first() -> VaseShot: return Fence.new(where)

func answer() -> int:
	await painted()
	low = 0.955
	await tell(0, told.slice(0, outside))
	low = 0.75
	told = told.slice(outside)
	table = 1
	return int(await ask())

func go_on(lines: Array) -> void:
	quiet()
	_row.visible = false
	_skip.visible = true
	_skip.modulate.a = 0.55
	low = 0.955
	await tell(1, lines)

## outside the wall when it's getting dark, with what's left of a fence
class Fence extends VaseShot:
	const RAIL := 700.0
	var ch := 10
	var him := {}
	var me := {}
	var bill: Node2D
	func _init(chapter := 10) -> void: ch = chapter
	func steps() -> Array[Callable]:
		return [func() -> void: art(group(self, Vector2(800, 520)), VaseGames.place.bind(ch)),
			func() -> void: art(self, _fence),
			func() -> void:
				him = man(self, {"hair": "bald", "beard": 2, "grey": 1, "lined": 1, "dress": "cloak", "cloak": "#e2d3b4"}, Vector2(420, 930), 2.0, 0.03)
				bill = art(self, func(k: VaseInk) -> void:
					k.xf = Transform2D(-1.2, Vector2(-165, 10)); VaseMan.limb(k, 130, 22, 17, 3.0)
					k.xf = Transform2D.IDENTITY
					k.solid("M -66 -92 L 70 -98 L 76 88 L -60 94 Z", VaseGames.W, 5.0)
					for i in 6: k.stroke(PackedVector2Array([Vector2(-44, -66 + i * 25), Vector2(50 - (i % 3) * 20, -70 + i * 25)]), VaseGames.DIL, 4.0, 0.3), Vector2(690, 742), 1.0),
			func() -> void: me = man(self, VaseGames.man_of("menon"), Vector2(1200, 940), 2.0, 0.0, true)]
	func _fence(k: VaseInk) -> void:
		for i in 9:
			var x := -160.0 + i * 240.0
			var down := i in [4, 5]
			var lean := 0.9 if i == 4 else -0.55 if i == 5 else 0.02 * sin(i * 2.3)
			k.xf = Transform2D(lean, Vector2(x, RAIL + 40))
			k.solid("M -9 0 L -8 -%d L 0 -%d L 8 -%d L 9 0 Z" % ([84, 92, 84] if down else [150, 162, 150]), VaseGames.DARK, 4.0)
			k.xf = Transform2D.IDENTITY
			if i in [3, 4, 5, 8]: continue
			for y: float in [-110.0, -56.0]: k.stroke(PackedVector2Array([Vector2(x - 6, RAIL + 40 + y), Vector2(x + 246, RAIL + 40 + y + 5.0 * sin(i + y))]), VaseGames.DARK, 9.0, 0.0)
	func at(t: float) -> void:
		var f := film as Telling
		film.fever = 0.0; film.dull = 0.06 + 0.94 * (1.0 - sm(t, 0.0, 0.7))
		scale = Vector2.ONE * (1.0 + 0.04 * sm(t, 0.0, 14.0))
		position = -Vector2(800, 460) * (scale.x - 1.0)
		(him.all as Node2D).position = him.pos + Vector2(sm(t, 1.0, 2.0) * 26.0, sin(t * 1.2) * 1.8)
		(him.neck as Node2D).rotation = 0.03 + sin(t * 0.9) * 0.014
		(him.jaw as Node2D).rotation = VaseGames.talk(t) if f and f.talking() and f.talker == "publilius" else 0.0
		look(him, Vector2(1.1, 0.1))
		bill.position.y = 742.0 + sin(t * 1.3) * 2.0
		(me.all as Node2D).position = me.pos + Vector2(0, sin(t * 1.1 + 1.0) * 1.8)
		(me.neck as Node2D).rotation = 0.05 + sin(t * 0.8) * 0.012
		look(me, Vector2(1.0, 0.8))
