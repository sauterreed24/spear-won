class_name PieceF
extends Node
## Outside Rome as the player sees it (rules: Halt): the card with the two places and the button that stops the battle, a plate over
## each of them, and the men who come out of the gates. BattleView owns one. In any other battle it does nothing at all.

const GOLD := "#eabd45"
const RED := "#ff9a72"

var v: BattleView
var here := false
var card: HaltCard = null
var pins: HaltCard.Pins = null
var _asking := false

func _init(view: BattleView) -> void:
	v = view
	name = "PieceF"
	here = Halt.on(v.b)

func sync() -> void:
	if not here or v.preview: return
	if card == null:
		pins = HaltCard.Pins.new(v)
		v.hud.add_child(pins)
		v.hud.move_child(pins, 0)
		card = HaltCard.new()
		v.hud.add_child(card)
		v.hud.move_child(card, v.hud.card.get_index())
		card.visible = false
		pins.visible = false
		card.tapped.connect(func(t: String) -> void: if v.touch: v.hud.hover_tip(t))
		card.halt.connect(call_off)
	card.sync(v.b)

func _process(_d: float) -> void:
	if card == null: return
	var h := v.hud
	var on := not v.b.over and not Halt.called(v.b) and not Pursuit.on(v.b)
	card.visible = on and v.b.turn_started and h.top.visible and not h.dialogue_open() and not h.modal
	card.go.visible = v.b.phase == "player" and not v.busy
	card._line.visible = card.go.visible
	card.size = Vector2.ZERO
	card.position = Vector2(h.top.position.x, h.under())
	h.corner = Rect2(card.position, card.size) if card.visible else Rect2()
	pins.visible = on and h.top.visible and not h.dialogue_open() and not h.modal and not h._cleared

## he has pressed it. It can't be taken back, so it says what he comes away with, and who would be left behind
func call_off() -> void:
	if _asking or v.busy or Halt.why_not(v.b) != "" or v.hud.modal: return
	_asking = true
	var how := Halt.marshal(v.b)
	var who: String = Rivals.NAMES.get(str(Rivals.of(v.b).get("who", "")), "")
	var t := "You come away with [b]%s[/b]." % RomeTalk.got_words(Halt.held(v.b, "ford"), Halt.held(v.b, "gate"))
	var more: Array[String] = []
	for k: String in Halt.PLACES:
		if Halt.stands(v.b, k) == "A" and Halt.held(v.b, k) < Halt.MOST: more.append(RomeTalk.SHORT[k].to_lower())
	if more.size(): t += " Another turn on %s would get you more." % " and ".join(more)
	if how == "deaf": t += "\n[color=%s]%s is under the wall and won't hear it. He'll get himself out, and he won't forget it.[/color]" % [RED, who]
	elif how == "fetched": t += "\n[color=%s]Your men beside %s will bring him away.[/color]" % ["#8fcf6a", who]
	var i := await v.hud.choose("Call the army off?", t, [["Go without %s" % who if how == "deaf" else "Call them off", "Menon shouts it, and the battle is over.", "horn"], ["Not yet", "Put a company of yours beside him first." if how == "deaf" else "The army stays where it is.", "sword"]])
	_asking = false
	if i != 0 or not is_inside_tree() or v.busy: return
	v.hud.hide_forecast()
	v._simple(func() -> void: Halt.call_off(v.b))

## there's no general to look at when it opens. There's the gate
func in_view() -> Array[Vector3]:
	var at := v.field.cell_pos(Halt.cell(v.b, "gate"))
	return [at, v.field.cell_pos(Halt.cell(v.b, "ford")), at + Vector3(4.0, 7.0, 0)]

# ------------------------------------------------------------------ what is watched

func play(e: Dictionary) -> void:
	if not here: return
	match str(e.what):
		"place":
			var at := v.field.cell_pos(v.b.map.cells[int(e.i)])
			card.sync(v.b)
			if v.hud.auto: return
			v.rig.look_at_point(at, minf(v.rig._goal_dist, 46.0))
			await v.wait(0.35)
			var n: String = RomeTalk.SHORT[e.k]
			if e.lost:
				Audio.sfx("spear_lost", at)
				v._pop(at + Vector3(0, 5.4, 0), "%s is theirs again" % n, UIKit.RED, 1.3)
			else:
				Audio.sfx("spear_won", at, -4.0)
				v._pop(at + Vector3(0, 5.4, 0), "%s, %d of %d" % [n, int(e.n), Halt.MOST], UIKit.GOLD, 1.3)
				if v.prompts: v.prompts.did("places")
			await v.wait(0.8)
		"out":
			var mid := Vector3.ZERO
			var k := 0
			for id: int in e.ids:
				var o: UnitNode = v.nodes.get(int(id))
				if o == null: continue
				mid += o.position; k += 1
				Fx.of(v).dust(o.position, 10.0, 1.4, 1.0, 1.2)
				v._pop(o.position + Vector3(0, 4.6, 0), v.b.unit_by_id(int(id)).name, UIKit.CREAM, 1.2)
			if k == 0: return
			if not v.hud.auto: v.rig.look_at_point(mid / k, clampf(v.rig._goal_dist, 34.0, 52.0))
			Audio.sfx("gate", mid / k)
			Audio.sfx("march", mid / k)
			await v.wait(0.8)
		"called": await _stopped(e)

## he shouts it, and it goes from company to company
func _stopped(e: Dictionary) -> void:
	card.visible = false
	var me: UnitNode = null
	for u in v.b.side_units("A"): if u.hero: me = v.nodes.get(u.id)
	if me and not v.hud.auto:
		if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
		v.rig.look_at_point(me.position + Vector3(0, 1.2, 0), 13.0)
	Audio.music("")
	await v.wait(0.9)
	if me:
		me.anim_cheer()
		v._pop(me.position + Vector3(0, 4.6, 0), "That's enough!", UIKit.CREAM, 1.8)
		Fx.burst(v, me.position, "command", HexMap.HW * 3.0)
	Audio.sfx("horn")
	await v.wait(1.3)
	# one after another they take their weight off the front foot, and those under the wall hear it last
	if not v.hud.auto: v.rig.look_at_point(v.field.cell_pos(Halt.cell(v.b, "gate" if Halt.stands(v.b, "gate") == "A" or Halt.stands(v.b, "ford") != "A" else "ford")), 36.0)
	await v.wait(0.7)
	var list := v.b.side_units("A")
	if me: list.sort_custom(func(x: Unit, y: Unit) -> bool: return v.nodes[x.id].position.distance_squared_to(me.position) < v.nodes[y.id].position.distance_squared_to(me.position) if v.nodes.has(x.id) and v.nodes.has(y.id) else x.id < y.id)
	for u in list:
		var o: UnitNode = v.nodes.get(u.id)
		if o == null or o == me: continue
		if e.left and u.wing != "" and Halt.by_wall(v.b, u): continue
		Audio.sfx("shields_down", o.position, -8.0)
		o.set_facing(3)
		await v.wait(0.16)
	if me: me.anim_settle(); me.set_facing(3)
	v.hud.banner("The army stops", "You come away with %s" % RomeTalk.got_words(int(e.ford), int(e.gate)), "gold")
	await v.wait(2.2)

# ------------------------------------------------------------------ what a company has to say about it

func over(o: Unit) -> String:
	if not here or o == null: return ""
	if o.side == "B" and Halt.never_runs(v.b, o): return "\n[color=%s]They won't run%s[/color]" % [RED, ". Killing them costs our own army %d" % Halt.PITY if o.name == Halt.BOYS else ""]
	if o.side == "A" and o.wing != "" and o in Halt.deaf(v.b): return "\n[color=%s]Too near the wall to hear anybody. If you call the army off he stays[/color]" % RED
	return ""

func teach() -> void:
	if not here or v.prompts == null: return
	v.prompts.ask("places")
	if v.b.turn >= Halt.FROM - 1: v.prompts.ask("halt")
