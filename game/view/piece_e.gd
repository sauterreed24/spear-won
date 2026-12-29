class_name PieceE
extends Node3D
## Under Vesuvius as the player sees it (rules: Vow): the white line from Decius to whoever he rides at next, the hexes round
## him, the spear he stood on lying in the grass, and the moments worth watching. BattleView owns one. In any other battle it does
## nothing at all.

const DYE := Color("#fffaf0")          ## his cloak
const GOLD := "#eabd45"
const RED := "#ff9a72"
const LAYER := "vow"

var v: BattleView
var here := false
var card: VowCard = null
var line: GroundLine = null
var spear: Node3D = null
var says: Label3D = null              ## what the spear is
var going := {}                       ## Vow.next, as the player's turn stands

func _init(view: BattleView) -> void:
	v = view
	name = "PieceE"
	here = Vow.on(v.b)

func plant() -> void:
	if not here: return
	line = GroundLine.new(v.field, DYE)
	add_child(line)
	spear = _lying()
	add_child(spear)
	spear.position = v.field.cell_pos(Vow.spot(v.b)) + Vector3(0.6, 0.12, 1.5)
	says = v._place_name("The spear he stood on", Color("#fffaf0"), 34)
	says.reparent(self)
	says.position = v.field.cell_pos(Vow.spot(v.b)) + Vector3(0, 1.4, 2.2)

## a plain Roman spear on the ground, with a strip of white wool tied round it
func _lying() -> Node3D:
	var n := Node3D.new()
	var add := func(m: Mesh, c: Color, at: Vector3, rough: float, metal := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c; mat.roughness = rough; mat.metallic = metal
		mi.mesh = m; mi.material_override = mat; mi.position = at
		mi.rotation.z = PI * 0.5
		n.add_child(mi)
	var shaft := CylinderMesh.new(); shaft.top_radius = 0.035; shaft.bottom_radius = 0.045; shaft.height = 3.4; shaft.radial_segments = 8
	add.call(shaft, Color("#8a6236"), Vector3.ZERO, 0.8)
	var head := CylinderMesh.new(); head.top_radius = 0.0; head.bottom_radius = 0.1; head.height = 0.62; head.radial_segments = 6
	add.call(head, Color("#c9ccd0"), Vector3(-2.0, 0, 0), 0.3, 0.8)
	for x: float in [-0.55, 0.15, 0.85]:
		var wool := CylinderMesh.new(); wool.top_radius = 0.075; wool.bottom_radius = 0.075; wool.height = 0.2; wool.radial_segments = 8
		add.call(wool, Color("#f6f0e2"), Vector3(x, 0.01, 0), 1.0)
	n.rotation.y = 0.35
	return n

func sync() -> void:
	if not here or v.preview: return
	if card == null:
		card = VowCard.new()
		v.hud.add_child(card)
		v.hud.move_child(card, v.hud.card.get_index())
		card.visible = false
		card.tapped.connect(func(t: String) -> void: if v.touch: v.hud.hover_tip(t))
	spear.visible = Vow.ended(v.b) != "spoiled"
	# (until it's worked out the line stays as it was)
	if going.is_empty() or not Vow.riding(v.b) or v.b.phase != "player" or Standing.ready(v.b): aim()
	_think()

## the line goes by where the companies on standing orders will be, and that takes a few pictures to work out
var _asked := 0
func _think() -> void:
	_asked += 1
	var mine := _asked
	if not Vow.riding(v.b) or v.b.phase != "player" or v.b.over or Standing.ready(v.b): return
	# in a picture of its own, after the panels and whatever else was waiting
	await v.own_picture()
	if mine != _asked or not is_inside_tree() or v.busy or v.b.over or not Vow.riding(v.b) or v.b.phase != "player": return
	if not await Standing.plan_slowly(v.b, func() -> bool: return mine != _asked or v.busy): return
	if mine == _asked and is_inside_tree() and not v.busy: aim()

func _process(d: float) -> void:
	if card == null: return
	var h := v.hud
	var on := Vow.riding(v.b) and not v.b.over and not Pursuit.on(v.b)
	if card.visible: card._line.visible = v.b.phase == "player" and not v.busy
	card.visible = on and card.b != null and h.top.visible and not h.dialogue_open() and not h.modal
	card.size = Vector2.ZERO
	card.position = Vector2(h.top.position.x, h.under())
	h.corner = Rect2(card.position, card.size) if card.visible else Rect2()
	line.fade(move_toward(line.strong, 0.95 if on and v.b.phase == "player" and not v.busy else 0.0, d * 5.0))
	says.visible = spear.visible and v.b.phase == "player" and not v.busy and str(Vow.of(v.b).stage) != "over"
	says.pixel_size = 0.00034 * v.rig.dist

## where he goes if the turn ends now
func aim() -> void:
	v.field.clear_marks(LAYER)
	going = {}
	if not Vow.riding(v.b) or v.b.over: line.visible = false; return
	if v.b.phase == "player": going = Vow.next(v.b, true)
	card.sync(v.b, going)
	if going.is_empty() or going.from == null: line.visible = false; return
	var here_ := _flat(v.b.hex_of(Vow.man(v.b)))
	var road := PackedVector2Array([here_])
	if going.from != v.b.hex_of(Vow.man(v.b)): road.append(_flat(going.from))
	if going.t != null: road.append(_flat(v.b.hex_of(going.t)))
	if going.to != null: road.append(_flat(going.to))
	if road.size() < 2: line.visible = false; return
	if road.size() == 2: road = PackedVector2Array([road[0], (road[0] + road[1]) * 0.5, road[1]])
	line.aim(road, (going.to if going.to != null else v.b.hex_of(going.t) if going.t != null else going.from).i)
	# where three of ours have to be
	for c in v.b.map.neighbors(v.b.hex_of(Vow.man(v.b))):
		if v.b.unit_at(c) == null and not c.edge and c.cost() < 99: v.field.mark(c, "run", LAYER)

func _flat(c: Cell) -> Vector2: var p := v.field.cell_pos(c); return Vector2(p.x, p.z)

# ------------------------------------------------------------------ what is watched

func play(e: Dictionary) -> void:
	if not here: return
	var n: UnitNode = v.nodes.get(int(e.id))
	if v.prompts and e.what in ["taken", "dead", "spoiled"]: for k in ["vow", "beside"]: v.prompts.did(k)
	match str(e.what):
		"said":
			line.visible = false
			if n:
				_look(n.position + Vector3(0, 1.2, 0), 12.0, n.body.rotation.y - PI + 0.45)
				await v.wait(0.9)
				Audio.sfx("linen", n.position, 2.0)
				n.veil()
				await v.wait(1.1)
			v.hud.banner("Decius has given himself to the dead", "He'll ride at us alone until somebody kills him", "red")
			Audio.sfx("horn")
			await v.wait(1.6)
		"ride":
			line.visible = false
			v.field.clear_marks(LAYER)
			var t := v.b.unit_by_id(int(e.t))
			if n:
				Audio.sfx("heartbeat")
				_look(n.position, 18.0)
				await v.wait(0.45)
				v._pop(n.position + Vector3(0, 4.6, 0), "Riding at %s" % t.name if t else "Looking for a way through", DYE, 1.0)
				Audio.sfx("gallop", n.position, 3.0)
				await v.wait(0.35)
		"taken":
			line.visible = false
			v.field.clear_marks(LAYER)
			await _taken(e, n)
		"dead":
			line.visible = false
			v.field.clear_marks(LAYER)
			# he goes down first, and then they all see it
			if n: await v._play_one({"e": "die", "id": int(e.id)}, false)
			Audio.sfx("horn")
			v.hud.banner("Decius is dead", "He's what they paid for this field with, and not one of them will run now", "red")
			for u in v.b.side_units("B"):
				var o: UnitNode = v.nodes.get(u.id)
				if o and not o.out: o.anim_cheer()
			_back_off(34.0)
			await v.wait(2.0)
			for u in v.b.side_units("B"):
				var o: UnitNode = v.nodes.get(u.id)
				if o and not o.out: o.anim_settle()
		"spoiled":
			line.visible = false
			v.field.clear_marks(LAYER)
			_look(spear.position, 18.0)
			Audio.sfx("spear_won", spear.position)
			await v.wait(0.4)
			spear.visible = false
			v.hud.banner("We have the spear he stood on", "The vow is no good now, and he's a general like any other", "gold")
			await v.wait(1.5)

## three of them have him by the arms
func _taken(e: Dictionary, n: UnitNode) -> void:
	if n == null: return
	v.nodes.erase(int(e.id))
	n.hp = 0.0
	n.ring.visible = false; n.bar_bg.visible = false; n.bar_fill.visible = false
	_look(n.position, 14.0)
	await v.wait(0.4)
	Audio.sfx("rear", n.position, 2.0)
	n.rear()
	for id: int in e.men:
		var o: UnitNode = v.nodes.get(int(id))
		if o == null: continue
		var way := n.position - o.position
		o.body.rotation.y = atan2(way.x, way.z) + PI
		o.anim_cheer()
	await v.wait(0.9)
	Audio.sfx("body", n.position)
	Audio.sfx("shields_down", n.position, -3.0)
	Fx.of(v).dust(n.position, 16.0, 1.8, 1.3, 1.6)
	v._pop(n.position + Vector3(0, 4.4, 0), "Alive", UIKit.GOLD, 1.4)
	v.hud.banner("Decius is taken alive", "His army has nobody to tell it what to do. It stands still for a turn", "gold")
	await v.wait(1.3)
	for id: int in e.men:
		var o: UnitNode = v.nodes.get(int(id))
		if o: o.anim_settle()
	_led_away(n)

## he's taken back to our camp, and that's the last this field sees of him
func _led_away(n: UnitNode) -> void:
	var to := v.field.cell_pos(Army.camp(v.b, "A")) if Army.camp(v.b, "A") else v._centre("A")
	var far := n.position.distance_to(to)
	await BreakShow._go(v, n, to, clampf(far / 6.0, 3.0, 12.0))
	if is_instance_valid(n): n.queue_free()

func _look(at: Vector3, far: float, yaw := INF) -> void:
	if v.hud.auto: return
	if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
	if yaw != INF: v.rig._goal_yaw = v.rig._goal_yaw + wrapf(yaw - v.rig._goal_yaw, -PI, PI)
	v.rig.look_at_point(at, minf(v.rig._goal_dist, far))
func _back_off(far: float) -> void: if not v.hud.auto: v.rig._goal_dist = maxf(v.rig._goal_dist, far)

# ------------------------------------------------------------------ what a company has to say about it

func over(o: Unit) -> String:
	if not here or o == null: return ""
	var x: Dictionary = Vow.of(v.b)
	if Vow.is_he(v.b, o):
		if x.stage == "before": return "\n[color=%s]When this turn is over he'll give himself to the gods of the dead and ride at you alone[/color]" % RED
		if x.stage == "riding":
			return "\n[color=%s]%s kill%s him, and then none of them ever runs[/color]\n[color=%s]Three companies beside him take him alive[/color]" % [RED, ["", "One more blow", "Two more blows", "Three blows"][clampi(Vow.left(v.b), 0, 3)], "s" if Vow.left(v.b) == 1 else "", GOLD]
		return ""
	if o.side == "A" and going.get("t") == o: return "\n[color=%s]Decius rides at them next[/color]" % ("#fffaf0")
	if o.side == "B" and Vow.stuck(v.b, o): return "\n[color=%s]Nobody has told them what to do. They stand still this turn[/color]" % GOLD
	if o.side == "B" and x.stage == "riding" and o.id in x.guard: return "\n[color=%s]Guarding the spear he stood on. They won't leave it[/color]" % RED
	if o.side == "B" and x.stage == "riding" and o.id in x.escort: return "\n[color=%s]Rides with Decius to keep you off him. Papirius wrote and told them to[/color]" % RED
	return ""

## on his own card
static func about(b: Battle, _u: Unit) -> String:
	match str(Vow.of(b).stage):
		"before": return "Consul of Rome. His father gave himself to the dead on this ground, and he means to do the same."
		"riding": return "He has given himself to the dead and wants to be killed. Three of ours beside him take him alive."
	return "Consul of Rome. The vow is broken and he's a general like any other."

## a hex under the pointer
func words(c: Cell) -> String:
	if not here or c == null or c != Vow.spot(v.b) or str(Vow.of(v.b).stage) != "riding": return ""
	return "The spear Decius stood on. Have a company of yours on it when your turn ends and the vow is broken. That's %d off his army and he's a general like any other" % Vow.SPOILED

func teach() -> void:
	if not here or v.prompts == null or not Vow.riding(v.b): return
	if not v.b.side_units("A").any(func(u: Unit) -> bool: return Lanes.opened(v.b, u)): v.prompts.ask("vow")
	else: v.prompts.did("vow")
	if v.b.turn >= 3: v.prompts.ask("beside")
