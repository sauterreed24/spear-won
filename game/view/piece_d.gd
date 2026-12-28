class_name PieceD
extends Node3D
## Luceria as the player sees it (rules: Tablet): the wax tablet in the corner, his spears on their knees or with their shields
## over their heads, and the arrow that says which end of his line the reserve would go to. BattleView owns one. In any other
## battle it does nothing at all.

const DYE := Color("#ffb300")          ## not the red of his rings, which it runs across
const INK := "#ffc24a"                 ## the same in words
const GOLD := "#eabd45"

var v: BattleView
var here := false
var tablet: TabletCard = null
var line: GroundLine = null          ## where the reserve goes
var says: Label3D = null             ## and the words at the end of it

func _init(view: BattleView) -> void:
	v = view
	name = "PieceD"
	here = Tablet.on(v.b)
	if here: Poses.learn()

func plant() -> void:
	if not here: return
	line = GroundLine.new(v.field, DYE)
	add_child(line)
	says = v._place_name("His reserve\ngoes here", Color("#fff0c0"), 38)
	says.reparent(self)
	says.visible = false

func sync() -> void:
	if not here or v.preview: return
	if tablet == null:
		tablet = TabletCard.new()
		v.hud.add_child(tablet)
		v.hud.move_child(tablet, v.hud.card.get_index())
		tablet.tapped.connect(func(t: String) -> void: if v.touch: v.hud.hover_tip(t))
		v.hud.weighed.connect(func(a: Unit, d: Unit, f: Dictionary) -> void: tablet.weigh(a, d, f))
	tablet.sync(v.b)
	stand()
	aim()

func _process(_d: float) -> void:
	if tablet == null: return
	var h := v.hud
	tablet.visible = not v.b.over and not Pursuit.on(v.b) and h.top.visible and not h.dialogue_open() and not h.modal
	tablet.size = Vector2.ZERO
	tablet.position = Vector2(h.top.position.x, h.under())
	h.corner = Rect2(tablet.position, tablet.size) if tablet.visible else Rect2()
	line.fade(move_toward(line.strong, 0.95 if (v.b.phase == "player" or v.drawing) and not v.busy else 0.0, _d * 5.0))
	says.visible = line.visible and line.strong > 0.05
	says.pixel_size = 0.00046 * v.rig.dist        # about as big on the screen from any height
	says.modulate.a = line.strong
	says.outline_modulate.a = line.strong * 0.9

## how his men are standing
func stand() -> void:
	var k := Tablet.ready(v.b)
	for u in v.b.side_units("B"):
		var n: UnitNode = v.nodes.get(u.id)
		if n == null or n.out or u.routed: continue
		var idle := Tablet.idle(v.b, u)
		n.stand_by(idle)
		if idle: continue
		if not u.cls in ["heavy", "spear"]: continue
		n.strike("kneel" if u.braced and Tablet.role(v.b, u) == "spear" else "roof" if k == "shot" and u.boss == "" else "")

func _reserve() -> Array[Unit]: return Tablet._men(v.b, "reserve")

## from the middle of the reserve to the end of the line it would go to if this turn ended now
func aim() -> void:
	var men := _reserve()
	if v.b.over or int(Tablet.of(v.b).sent) != 0 or men.is_empty(): line.visible = false; return
	var from := Vector2.ZERO
	for u in men: var p := v.field.cell_pos(v.b.hex_of(u)); from += Vector2(p.x, p.z) / men.size()
	var end := Tablet.end(v.b)
	var far: Unit = null
	for u in Tablet._men(v.b, "") + Tablet._men(v.b, "spear"):
		if not u.cls in ["heavy", "spear"] or u.boss != "" or Tablet.idle(v.b, u): continue
		if far == null or Plan._at(v.b.hex_of(u)).y * end > Plan._at(v.b.hex_of(far)).y * end: far = u
	if far == null: line.visible = false; return
	var q := v.field.cell_pos(v.b.hex_of(far))
	line.aim(PackedVector2Array([from, (from + Vector2(q.x, q.z)) * 0.5 + Vector2(2.5, end * 1.5), Vector2(q.x, q.z)]), end)
	says.position = v.field.cell_pos(v.b.hex_of(far)) + Vector3(0, 2.0, end * 5.4)

# ------------------------------------------------------------------ what is watched

func play(e: Dictionary) -> void:
	if not here: return
	match str(e.e):
		"tablet":
			Audio.sfx("horn")
			if tablet: tablet.turned()
			var l := Tablet.line(v.b)
			_look(Tablet._men(v.b, "spear") + Tablet._men(v.b, ""), l)
			stand()
			await v.wait(0.9)
		"reserve":
			line.visible = false
			Audio.sfx("horn")
			_look(_reserve(), {})
			var end := "left" if int(e.end) < 0 else "right"
			v.hud.banner("His reserve is moving", "It goes to the end on our %s, and he hasn't got another" % end, "red")
			await v.wait(1.2)
		"brace":
			var n: UnitNode = v.nodes.get(int(e.id))
			if n: n.strike("kneel")

func _look(men: Array, _l: Dictionary) -> void:
	if men.is_empty() or v.hud.auto: return
	var at := Vector3.ZERO
	for u: Unit in men: at += v.field.cell_pos(v.b.hex_of(u)) / men.size()
	v.rig.look_at_point(at)

# ------------------------------------------------------------------ what a company has to say about it

func over(o: Unit) -> String:
	if not here or o == null or o.side != "B" or o.routed: return ""
	var t := Tablet.of(v.b)
	if Tablet.idle(v.b, o): return "\n[color=%s]You let them go at Caudium. They stand and watch until somebody strikes one of them, and then they all fight[/color]" % GOLD
	var out := ""
	if o.id in v.b.scenario.state.get("stands", []): out = "\n[color=%s]Went under your spear at Caudium. They won't run[/color]" % GOLD
	match Tablet.role(v.b, o):
		"reserve": if int(t.sent) == 0: out += "\n[color=#ff9a72]His reserve. It goes once, to whichever end of his line you've hurt more, on turn %d or when his foot begins to run[/color]" % Tablet.GOES
		"spear": out += "\n[color=#ff9a72]His spears. Where they stand shows what he's ready for[/color]"
	return out

func teach() -> void:
	if not here or v.prompts == null: return
	v.prompts.ask("tablet")
	if v.b.turn >= 2 and int(Tablet.of(v.b).sent) == 0: v.prompts.ask("fresh")
