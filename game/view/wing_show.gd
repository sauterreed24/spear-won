class_name WingShow
extends Node3D
## The marshal on the wing, as the player sees him: his sign on his two companies, his lines on the ground, Ptolemy's flag
## where he will come up, the count under our half of the army bar, and what is said and done with his men and with the
## favours the four of them owe. The enemy's captains are shown from here too, in the story and in War, since a captain and a
## marshal are both a name on somebody else's company. BattleView owns one and passes it the events. Whatever is said about
## a move, a debt or a blow comes from the rules (Rivals, Captains, WarCaptains) as it stands.

const EVENTS := ["wing", "leaf", "bone", "enemy_captain", "cap"]
const MARK := {"perdiccas": "mark_perdiccas", "craterus": "lion", "seleucus": "mark_seleucus", "ptolemy": "mark_ptolemy"}
## his colour. All four have to be told from ours and from the enemy's on brown ground, so they are paler than his crest
const DYE := {"perdiccas": Color("#d8708c"), "craterus": Color("#d9a14e"), "seleucus": Color("#62b896"), "ptolemy": Color("#7ea6e8")}
const THEIRS := Color("#8c2f22")
const DIM := 0.62                ## how much of a line shows until somebody points at it
const HIT := Color(1.0, 0.38, 0.24)

var v: BattleView
var asked := ""                  ## whose favour is being given its target (BattleView.aim_k is "favour")
var _can: Array[Cell] = []       ## and who can have it
var _lines := {}                 ## unit id -> {dim, lit: the two drawings of its line, strike: the id of whom it is for}
var _root: Node3D                ## all the lines, put away while something is being shown
var _drawn: Variant = null       ## the plan the lines there now are of
var _reading := 0
var _on := -1                    ## the company the pointer is on
var _tied: MeshInstance3D = null
var _flag: Node3D = null
var _flag_name: Label3D = null
var _panel: PanelContainer
var _box: VBoxContainer

func _init(view: BattleView) -> void:
	v = view
	name = "WingShow"

func _ready() -> void:
	_root = Node3D.new()
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.name = "Favours"
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.94), Color(UIKit.TERRA, 0.7), 1, 10, 10))
	_panel.visible = false
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	_panel.add_child(_box)
	v.hud.add_child(_panel)
	v.hud.favour_btn.pressed.connect(func() -> void: close() if _panel.visible else open())
	v.hud.card_fn = card
	v.hud.retreat_btn.pressed.connect(func() -> void: if not v.busy and Retreat.offered(v.b): v.retreat_asked.emit())
	if v.b.mode == "story" and Rivals.on(v.b): v.hud.threat_btn.tooltip_text += "\n%s men are judged where they stand now" % Rivals.whose(who())

func who() -> String: return str(Rivals.of(v.b).get("who", "")) if Rivals.on(v.b) else ""

func _process(_d: float) -> void:
	var b := v.b
	if _lines.size():
		var lit := {}
		for id: int in [_on, v.info_unit.id if v.info_unit else -1, (v.plan.t as Unit).id if v.plan.get("t") else -1]: if id >= 0: lit[id] = true
		for id: int in _lines:
			var on: bool = lit.has(id) or lit.has(_lines[id].strike)
			_lines[id].lit.visible = on
			_lines[id].dim.visible = not on
	if is_instance_valid(_flag):
		var far := v.rig.cam.global_position.distance_to(_flag.global_position)
		_flag.scale = Vector3.ONE * lerpf(0.9, 2.0, smoothstep(14.0, 70.0, far))
		_flag.rotation.y = v.rig.cam.global_rotation.y
	if is_instance_valid(_flag_name): _flag_name.scale = Vector3.ONE * clampf(v.rig.dist / 50.0, 0.6, 1.8) * 0.8
	if _panel.visible:
		var vs := v.hud.get_viewport_rect().size
		_panel.size = Vector2.ZERO
		_panel.position = Vector2(vs.x - _panel.size.x - 10.0, v.hud.tools.position.y + v.hud.tools.size.y + 8.0)
		if b.over or b.phase != "player": close()

# ------------------------------------------------------------------ whose they are

## everything as the rules have it now
func sync() -> void:
	var b := v.b
	for u in b.units:
		var n: UnitNode = v.nodes.get(u.id)
		if n == null or not n._plate: continue
		if u.wing != "": n.set_crest(MARK.get(u.wing, ""), (DYE.get(u.wing, Color.WHITE) as Color).darkened(0.33))
		elif u.cap != "" and u.side == "B" and leads(u): n.set_crest("mark_captain", THEIRS)
		else: n.set_crest("")
	_raise_flag()
	v.hud.army.count(who(), Rivals.counts(b) if who() != "" else [])
	refresh()

## is the captain still with this company
func leads(u: Unit) -> bool:
	if u.cap == "": return false
	if v.b.mode == "war": return WarCaptains.of(v.b, u).size() > 0
	var m := Captains.of(v.b, u.cap)
	return m.size() > 0 and str(m.get("out", "")) == "" and u.boss == ""

## the buttons
func refresh() -> void:
	var b := v.b
	var some := favours().size() > 0 and b.phase == "player" and b.turn_started and not b.over and not Pursuit.on(b)
	v.hud.favour_btn.visible = some
	if not some: close()
	v.hud.retreat_btn.visible = Retreat.offered(b) and b.turn_started and not b.over and v.retreat_asked.get_connections().size() > 0
	if v.hud.retreat_btn.visible: v.hud.retreat_btn.tooltip_text = UIKit.tip("Leave the field with what you have left. Somebody has to hold the rear, and %s gets the army away." % GamesTalk.name_of(Retreat.leader(b)))

# ------------------------------------------------------------------ his lines

## the lines as he would go if the turn ended now. Working them out is as dear as reading the enemy, so it has a picture
## to itself, and what was there before stays until the new ones are ready
func marks() -> void:
	var b := v.b
	if v.preview or not Rivals.on(b) or b.phase != "player" or b.over or v.drawing or v.royal.throwing or Pursuit.on(b) or v.hud.auto:
		_wipe()
		return
	_ring_tied()
	_root.visible = true
	_reading += 1
	if DisplayServer.get_name() != "headless":
		var mine := _reading
		await v.own_picture()
		if mine != _reading or not is_inside_tree() or v.busy or b.over or b.phase != "player": return
	_draw(Rivals.plan(b))

func hide_lines() -> void: _root.visible = false

func _wipe() -> void:
	_reading += 1
	for id: int in _lines: _lines[id].dim.queue_free(); _lines[id].lit.queue_free()
	_lines = {}
	_drawn = null
	if is_instance_valid(_tied): _tied.queue_free()
	_tied = null

func _draw(plan: Dictionary) -> void:
	if _drawn is Dictionary and is_same(_drawn, plan): return
	var ring := _tied
	_tied = null
	_wipe()
	_tied = ring
	_drawn = plan
	for id: int in plan:
		var u := v.b.unit_by_id(id)
		var x: Dictionary = plan[id]
		if u == null or not v.nodes.has(id) or _idle(u, x): continue
		_lines[id] = {"dim": _line(u, x, DIM), "lit": _line(u, x, 1.0), "strike": int(x.strike)}
		_lines[id].lit.visible = false

func _idle(u: Unit, x: Dictionary) -> bool: return x.strike < 0 and x.gate < 0 and (x.go == null or x.go == v.b.hex_of(u)) and x.back == null

func _line(u: Unit, x: Dictionary, k: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := v.b
	var f := v.field
	var from := b.hex_of(u)
	var to: Cell = x.go if x.go else from
	var dye: Color = (DYE[u.wing] as Color).lightened(0.25 if k >= 1.0 else 0.1)
	var fat := 1.2 if k >= 1.0 else 0.85
	if to != from:
		v._arrow(st, f.cell_pos(from), f.cell_pos(to), 0.36 * fat, Color(dye, 0.9 * k))
		outline(st, [to], Color(dye, 0.8 * k))
	var at: Cell = b.hex_of(b.unit_by_id(x.strike)) if x.strike >= 0 else b.map.cells[x.gate] if x.gate >= 0 else null
	if at: v._arrow(st, f.cell_pos(to), f.cell_pos(at), 0.42 * fat, Color(HIT, 0.85 * k))
	var last: Cell = x.back
	if last and last != to:
		# the step back is thinner: it is over before you can do anything about it
		v._arrow(st, f.cell_pos(to) + Vector3(0.7, 0, 0.7), f.cell_pos(last), 0.17 * fat, Color(dye, 0.8 * k))
		outline(st, [last], Color(dye, 0.45 * k))
	var m := v._painted(st)
	m.reparent(_root)
	return m

## a thin line round a patch of ground
func outline(st: SurfaceTool, cells: Array, col: Color) -> void:
	var on := {}
	for c: Cell in cells: on[c.i] = true
	for c: Cell in cells:
		var m := v.field.cell_pos(c)
		for k in 6:
			var way := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
			var next := v.field.cell_at_world(m.x + way.x * HexMap.HW, m.z + way.z * HexMap.HW)
			if next and on.has(next.i): continue
			var mid := m + way * HexMap.HW * 0.46
			var side := Vector3(-way.z, 0, way.x) * HexMap.HR * 0.47
			var q: Array = []
			for s: Array in [[-1.0, 0.0], [1.0, 0.0], [1.0, 0.2], [-1.0, 0.2]]:
				var p: Vector3 = mid + side * s[0] - way * s[1]
				p.y = maxf(v.field.height_at(p.x, p.z), Field.WATER_Y) + 0.28
				q.append(p)
			for i: int in [0, 1, 2, 0, 2, 3]: st.set_color(col); st.add_vertex(q[i])

## the ground the company Seleucus named has to end its turn on, while that company is the one being ordered
func _ring_tied() -> void:
	if is_instance_valid(_tied): _tied.queue_free()
	_tied = null
	var b := v.b
	var id := int(Rivals.of(b).tied)
	if id == 0 or b.turn >= Rivals.TIED: return
	var e := Rivals.men(b)[0]
	var late := Rivals.loose(b)
	if not e.alive() or e.routed or not (v.sel and v.sel.id == id or v.info_unit and v.info_unit.id == id or v.hud.asking_end and late): return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	outline(st, b.map.within(b.hex_of(e), Rivals.KEEP), Color((DYE.seleucus as Color).lightened(0.2), 0.8))
	_tied = v._painted(st)
	_tied.reparent(_root)

## the pointer is on this company, or on none
func point(u: Unit) -> void: _on = u.id if u else -1

# ------------------------------------------------------------------ his flag

func _raise_flag() -> void:
	var b := v.b
	var want := Rivals.on(b) and not bool(Rivals.of(b).came) and int(Rivals.of(b).flag) >= 0 and not v.preview
	if not want:
		if is_instance_valid(_flag): _flag.queue_free(); _flag_name.queue_free()
		_flag = null; _flag_name = null
		return
	if is_instance_valid(_flag): return
	var id := who()
	var at := v.field.cell_pos(b.map.cells[int(Rivals.of(b).flag)])
	_flag = make_flag(id)
	add_child(_flag)
	_flag.position = at
	_flag_name = v._place_name("Turn %d" % Rivals.COMES, (DYE[id] as Color).lightened(0.45), 46)
	_flag_name.position = at + Vector3(0, 0.6, 1.4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	outline(st, [b.map.cells[int(Rivals.of(b).flag)]], Color((DYE[id] as Color).lightened(0.2), 0.85))
	var m := v._painted(st)
	m.reparent(_flag_name)

## a square of linen hung from a crossbar, with his sign on it
static func make_flag(id: String) -> Node3D:
	var n := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#3a2616")
	wood.roughness = 0.9
	var stick := func(size: Vector3, at: Vector3) -> void:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		m.mesh = box
		m.material_override = wood
		m.position = at
		n.add_child(m)
	stick.call(Vector3(0.11, 4.6, 0.11), Vector3(0, 2.3, 0))
	stick.call(Vector3(1.75, 0.1, 0.1), Vector3(0, 4.35, 0.05))
	var cloth := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 2.0)
	cloth.mesh = q
	cloth.position = Vector3(0, 3.35, 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _linen(id)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	# a little light of its own, or it is a black square with the sun behind it
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.12
	cloth.material_override = m
	n.add_child(cloth)
	return n

static var _linens := {}
static func _linen(id: String) -> Texture2D:
	if _linens.has(id): return _linens[id]
	var c: Color = DYE[id]
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 200" width="160" height="200">'
	s += '<path d="M4 2H156V196L120 172L80 196L40 172L4 196Z" fill="#%s"/>' % c.darkened(0.5).to_html(false)
	s += '<path d="M12 10H148V180L120 161L80 185L40 161L12 180Z" fill="none" stroke="#efe2c6" stroke-width="4"/>'
	s += '<g transform="translate(26 34) scale(0.211)">%s</g></svg>' % Icons.source(MARK[id])
	var i := Image.new()
	i.load_svg_from_string(s, 1.6)
	i.generate_mipmaps()
	_linens[id] = ImageTexture.create_from_image(i)
	return _linens[id]

static func release() -> void: _linens.clear()

## the names over the field that keep clear of the companies' plates (BattleView._spread_plates)
func names() -> Array: return [_flag_name] if is_instance_valid(_flag_name) else []

# ------------------------------------------------------------------ what is said of them

## what a company will do next, in one sentence, from the line that is drawn
static func next_move(b: Battle, u: Unit) -> String:
	if u.routed: return "They're running."
	if not b.turn_started or b.phase != "player": return ""
	if Rivals.obeys(b, u) and Rivals.his(b, u): return "They take your orders until the turn ends."
	var x: Dictionary = Rivals.plan(b).get(u.id, {})
	if x.is_empty(): return "They've done what they came to do this turn."
	var far := HexMap.dist(b.hex_of(u), x.go) if x.go else 0
	var go := "march %s and " % ("a hex" if far == 1 else "%d hexes" % far) if far > 0 else ""
	var after := ", then step back" if x.back and x.back != x.go else ""
	if int(x.strike) >= 0:
		var t := b.unit_by_id(int(x.strike))
		return "They'll %s%s %s%s." % [go, "shoot at" if HexMap.dist(x.go, t) > 1 else "strike", them(b, t), after]
	if int(x.gate) >= 0: return "They'll %sbatter the gate%s." % [go, after]
	if far > 0: return "They'll march %s." % ("a hex" if far == 1 else "%d hexes" % far)
	# why they're standing there, when it's something you can do about it
	if u.wing == "seleucus" and u == Rivals.men(b)[0] and not b.side_units("A").any(func(o: Unit) -> bool: return Rivals.yours(o) and not o.routed and HexMap.dist(o, u) <= RivalMind.WITH):
		return "They'll wait for a company of yours to come within %d hexes." % RivalMind.WITH
	if u.wing == "craterus" and b.turn < RivalMind.WAITS and not Rivals.of(b).woke: return "They'll wait. Craterus goes on turn %d, or once he's struck." % RivalMind.WAITS
	return "They'll stay where they are."

## a company of theirs in the middle of a sentence
static func them(b: Battle, t: Unit) -> String: return b.called(t) if t.boss != "" or "'" in t.name else "the " + b.called(t)

## what the pointer adds when it rests on a company
func words(o: Unit) -> String:
	var b := v.b
	var t := ""
	if o.side == "B":
		if leads(o) and b.mode == "war": t += "\n[color=#eabd45]%s leads them[/color]" % WarCaptains.of(b, o).name
		if Rivals.on(b) and b.phase == "player":
			for id: int in _lines: if int(_lines[id].strike) == o.id: t += "\n[color=#%s]%s mean to strike them[/color]" % [_tint(who()), b.unit_by_id(id).name]; break
		return t
	if not Rivals.on(b) or o.wing == "": return t
	var next := next_move(b, o)
	if next != "": t += "\n[color=#%s]%s[/color]" % [_tint(o.wing), next]
	if Rivals.his(b, o):
		if Rivals.in_trouble(o): t += "\n[color=#e08a70]In trouble%s[/color]" % (". If they run, what they broke doesn't count" if o.leaves > 0 else "")
		if v.show_threats and next != "" and not Rivals.obeys(b, o): t += "\n[color=#a99a85]The danger is for where they stand now[/color]"
	return t

static func _tint(id: String) -> String: return (DYE.get(id, UIKit.CREAM) as Color).lightened(0.25).to_html(false)

## and on a hex: his flag
func hex_words(c: Cell) -> String:
	if c == null or not is_instance_valid(_flag) or int(Rivals.of(v.b).flag) != c.i: return ""
	return "[b]%s comes up here on turn %d[/b]\nWith %s and %s" % [Rivals.NAMES[who()], Rivals.COMES, Rivals.men(v.b)[0].name, Rivals.men(v.b)[1].name]

## on the card of a marshal's company or a captain's (Hud.card_fn)
func card(u: Unit, box: VBoxContainer) -> void:
	var b := v.b
	if u.wing != "" and Rivals.on(b): _his_card(u, box)
	elif u.cap != "" and u.side == "B" and leads(u): _captain_card(u, box)
	elif int(Rivals.of(b).get("tied", 0)) == u.id and b.turn < Rivals.TIED:
		var l := MenScreen.text("Seleucus named them. They end each turn within %d hexes of his elephants until turn %d." % [Rivals.KEEP, Rivals.TIED], 15, (DYE.seleucus as Color).lightened(0.25))
		box.add_child(l)

func _row(box: VBoxContainer, face: String, px := 56) -> VBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	box.add_child(hb)
	hb.add_child(MenScreen.medal(face, px))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(vb)
	return vb

func _his_card(u: Unit, box: VBoxContainer) -> void:
	var b := v.b
	var id := u.wing
	var vb := _row(box, id)
	(vb.get_parent() as Control).tooltip_text = UIKit.tip("%s. %s." % [Rivals.NAMES[id], Rivals.HABIT[id]])
	var next := next_move(b, u)
	vb.add_child(MenScreen.text(next if next != "" else Rivals.HABIT[id] + ".", 15 if next != "" else 14, (DYE[id] as Color).lightened(0.3)))
	if not Rivals.his(b, u):
		vb.add_child(MenScreen.text("They're lent to him today. What they break isn't yours.", 14, UIKit.MUTED))
		return
	if Rivals.in_trouble(u): vb.add_child(MenScreen.text("In trouble. If they run, what they broke doesn't count." if u.leaves > 0 else "In trouble.", 15, Color("#ffb070")))
	if not b.turn_started: return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var n := Rivals.bone(b, id)
	row.add_child(Icons.rect("bone", 20, UIKit.GREEN if n > 0 else Color("#e0a080") if n < 0 else Color(UIKit.MUTED, 0.6)))
	var says := MenScreen.text(Rivals.bone_words(id, n), 15, UIKit.CREAM if n else UIKit.MUTED)
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(says)
	if Rivals.obeys(b, u): return
	var why := Rivals.why_not_borrow(b)
	var go := UIKit.button("Borrow his men", borrow, 15)
	go.name = "Borrow"
	go.disabled = why != ""
	go.tooltip_text = UIKit.tip(why if why != "" else "Both his companies take your orders for this turn and cost no command. What they break is still his. Then %s. Once a battle (B)" % ("you're square" if n > 0 else "you owe %s one" % Rivals.NAMES[id]))
	row.add_child(go)

func _captain_card(u: Unit, box: VBoxContainer) -> void:
	var b := v.b
	var c := captain(b, u)
	var vb := _row(box, c.face, 64)
	vb.add_child(UIKit.label(c.name, 18, UIKit.GOLD, UIKit.bold_font))
	if c.met: vb.add_child(MenScreen.text("You've met before.", 14, UIKit.MUTED))
	for t: String in c.tricks: vb.add_child(MenScreen.text(t.trim_suffix(".") + ".", 15, Color("#ffcfb0")))

## the captain with this company, the same from either kind of battle: {name, face, met, tricks: [words]}
static func captain(b: Battle, u: Unit) -> Dictionary:
	if b.mode != "war": return Captains.card(b, u)
	var c := WarCaptains.of(b, u)
	return {"name": c.name, "face": c.face, "met": War._i(c.met) > 0, "tricks": WarCaptains.learned(c)}

# ------------------------------------------------------------------ borrowing his men

## the company of his whose card is up
func borrowed_from() -> Unit: return v.info_unit if v.info_unit and Rivals.his(v.b, v.info_unit) else null

func borrow() -> void:
	var b := v.b
	if v.busy or Rivals.why_not_borrow(b) != "": return
	var u := borrowed_from()
	v.aim_stop()
	v.busy = true
	Rivals.borrow(b)
	await v.play(b.take_events())
	v.busy = false
	await v._after()
	if u and b.can_order(u) and v.sel == null and not v.busy: await v._select(u)

# ------------------------------------------------------------------ calling in a favour

## the men whose favour could be called in this battle, whether or not it can be this moment
func favours() -> Array:
	var b := v.b
	if not Rivals.on(b): return []
	var r := Rivals.of(b)
	if r.called != "": return [r.called] if int(r.calls) < Rivals.CALLS else []
	return Rivals.IDS.filter(func(id: String) -> bool: return Rivals.bone(b, id) > 0)

func open() -> void:
	if v.busy or v.hud.dialogue_open() or is_instance_valid(v.hud.modal): return
	if v.aim_k != "": v.aim_stop()
	if v.plan.size(): v._drop_plan()
	for x in _box.get_children(): _box.remove_child(x); x.queue_free()
	for id: String in favours():
		var why := Rivals.why_not_call(v.b, id)
		var row := UIKit.PickRow.new(false, why == "")
		row.name = "Favour_" + id
		row.custom_minimum_size.x = 352
		row.hbox.add_child(MenScreen.medal(id, 54))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.hbox.add_child(vb)
		var again: bool = Rivals.of(v.b).called == id
		for l: Label in [UIKit.label("%s will do it once more" % Rivals.NAMES[id] if again else Rivals.bone_words(id, 1), 17, UIKit.GOLD, UIKit.bold_font),
				MenScreen.text((Rivals.GIVES[id] if again else Rivals.gives(id)) + ".", 15), MenScreen.text(why, 14, Color("#e0a080"))]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if l.text != "": vb.add_child(l)
		row.pressed.connect(call_on.bind(id))
		_box.add_child(row)
	_panel.visible = true
	_why = v.hud.favour_btn.tooltip_text if v.hud.favour_btn.tooltip_text != "" else _why
	v.hud.favour_btn.tooltip_text = ""      # it would lie over the list
	Audio.sfx("click")

var _why := ""

## puts the list away. Says whether it was there
func close() -> bool:
	var was := _panel.visible
	_panel.visible = false
	if was: v.hud.favour_btn.tooltip_text = _why
	return was

func is_open() -> bool: return _panel.visible

func call_on(id: String) -> void:
	close()
	if v.busy or Rivals.why_not_call(v.b, id) != "": return
	if id == "ptolemy": await _give(id, null); return
	if v.sel and v.moved: await v._deselect()
	if v.busy or Rivals.why_not_call(v.b, id) != "": return
	v._clear_sel()
	v.info_unit = null
	asked = id
	v.aim_k = "favour"
	v._refresh()

func drop() -> void:
	asked = ""
	_can = []
	_ask_for([])

## the companies a favour could go to have their ring and their plate lit, since they stand all over the hex they're on
var _asks: Array = []
func _ask_for(ids: Array) -> void:
	for id: int in _asks + ids:
		if v.nodes.has(id): v.nodes[id].set_selected(id in ids or v.sel != null and v.sel.id == id)
	_asks = ids

func wants(id: int) -> bool: return id in _asks

func aim_marks() -> void:
	_can.clear()
	var who_ := Rivals.call_on(v.b, asked)
	for u in who_: _can.append(v.b.hex_of(u))
	_ask_for(who_.map(func(u: Unit) -> int: return u.id))
	for c in _can: v.field.mark(c, "move", "range")
	v.hud.say_hint("%s. Pick one of your companies" % Rivals.GIVES[asked])

func aim_hover(c: Cell) -> void:
	v.field.clear_marks("path")
	if c and c in _can: v.field.mark(c, "dest", "path")

func aim_tap(c: Cell) -> void:
	var id := asked
	var u := v.b.unit_at(c) if c and c in _can else null
	v.aim_stop()
	if u == null:
		v.hud.say_hint("That company can't use it" if c and v.b.unit_at(c) else "")
		v._hint_until = Time.get_ticks_msec() + 3000
		return
	await _give(id, u)

func _give(id: String, u: Unit) -> void:
	v.busy = true
	v.hud.hover_tip("")
	Rivals.call_in(v.b, id, u)
	await v.play(v.b.take_events())
	v.busy = false
	await v._after()
	if u and u.alive() and v.b.can_order(u) and v.sel == null and not v.busy: await v._select(u)

# ------------------------------------------------------------------ the events

func play(e: Dictionary) -> void:
	match e.e:
		"wing": await _wing(e)
		"leaf": _leaf(e)
		"bone": _bone(e)
		"enemy_captain", "cap": await _captain(e)

func _wing(e: Dictionary) -> void:
	var on: Array[UnitNode] = []
	for id: Variant in e.get("ids", [e.get("id", 0)]): if v.nodes.has(int(id)): on.append(v.nodes[int(id)])
	var mid := Vector3.ZERO
	for n in on: mid += n.position / on.size()
	match e.what:
		"moves":
			hide_lines()
			if on.size():
				await v._follow(mid)
				await v.wait(0.2)
		"borrowed":
			hide_lines()
			Audio.sfx("horn", mid)
			for n in on:
				n.anim_cheer()
				v._settle_later(n, 1.1)
				Fx.burst(v, n.position, "command", HexMap.HW * 0.6)
			await v.wait(0.8)
		"down":
			# as loud as the death of a captain: it can cost you a debt that lasts the campaign
			v.hud.banner("%s men are down" % Rivals.whose(e.who), str(e.get("says", "")), "red")
			Audio.sfx("rear", Vector3.INF, -4.0)
			await v.wait(1.4)
		"favour":
			for n in on: Fx.burst(v, n.position, "command", HexMap.HW * 0.7)
			Audio.sfx("horn", mid if on.size() else Vector3.INF)
			await v.wait(0.5)

var _told := 0                 # leaves won and lost, in order
var _shown := 0                # the last of them the count at the top has shown

## a leaf still in the air when another one fell must not bring its old count down with it
func _counted(at: int, now: Array, new := true) -> void:
	if at < _shown: return
	_shown = at
	v.hud.army.count(who(), now, new)

## why the count has just changed, in one short line under it, or "" when it hasn't and there's nothing to say about that
static func why_words(b: Battle, e: Dictionary, was: Array) -> String:
	var his: bool = e.w == "his"
	var what: String = e.of
	var by := int(e.count[0 if his else 1]) - int(was[0 if his else 1])
	var u := b.unit_by_id(int(e.id)) if int(e.id) > 0 else null
	if what in ["ran", "rallied"]:
		if by == 0: return ""
		what = b.called(u) + (" ran" if what == "ran" else " rallied")
	elif u: what = ("%s reached the spear" if what == "the spear" else "%s took Decius alive" if what == "Decius" else "%s broke " + what) % b.called(u)
	# one best company counts on each side, and a leaf to one that is behind it changes nothing yet
	if by == 0: return "%s. That doesn't beat %s best, so the count stays" % [what, "his" if his else "your"]
	return "%s %+d. %s" % [Rivals.NAMES[Rivals.of(b).who] if his else "You", by, what]

func _say_why(e: Dictionary, was: Array) -> void:
	if v.hud.auto or v.preview or not v.hud.army.visible: return
	var words := why_words(v.b, e, was)
	if words == "": return
	v.hud.army.say_why(words, UIKit.MUTED if was == e.count else UIKit.GREEN if (e.w == "his") != (int(e.n) > 0) else Color("#ffb070"))

var _last_count := []

## somebody has won a leaf: it goes from him to the count at the top. Nobody waits for it
func _leaf(e: Dictionary) -> void:
	var bar := v.hud.army
	_told += 1
	var at := _told
	_say_why(e, _last_count if _last_count.size() else bar.leaves)
	_last_count = (e.count as Array).duplicate()
	var u := v.b.unit_by_id(int(e.id)) if int(e.id) > 0 else null
	var n: UnitNode = v.nodes.get(int(e.id))
	if v.hud.auto or v.preview or not bar.visible: _counted(at, e.count, false); return
	var to := bar.leaf_at()
	var many := absi(int(e.n))
	if int(e.n) < 0 or n == null or v.rig.cam.is_position_behind(n.position):
		_counted(at, e.count)
		if int(e.n) < 0: _fall(to)
		return
	var from := v.rig.cam.unproject_position(n.global_position + Vector3(0, 3.6, 0))
	var dye: Color = (DYE[who()] as Color).lightened(0.25) if u.wing != "" else UIKit.GOLD
	for i in mini(many, 3):
		var l := Icons.rect("leaf", 30, dye)
		l.name = "Leaf"
		v.hud.add_child(l)
		l.pivot_offset = Vector2(15, 15)
		l.position = from + Vector2((i - (many - 1) * 0.5) * 26.0, 0) - Vector2(15, 15)
		l.scale = Vector2.ONE * 0.2
		var a := l.position
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector2.ONE * 1.35, 0.22 / v.spd).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval((0.35 + i * 0.1) / v.spd)
		tw.tween_method(func(k: float) -> void:
			l.position = a.lerp(to - Vector2(15, 15), k) + Vector2(0, -sin(k * PI) * 60.0)
			l.rotation = k * 2.4
			l.scale = Vector2.ONE * lerpf(1.35, 0.5, k), 0.0, 1.0, 0.7 / v.spd).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if i == 0: _counted(at, e.count)
			l.queue_free())

func _fall(at: Vector2) -> void:
	var l := Icons.rect("leaf", 20, Color("#b07a48"))
	l.name = "Leaf"
	v.hud.add_child(l)
	l.pivot_offset = Vector2(10, 10)
	l.position = at - Vector2(10, 0)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position", l.position + Vector2(-26, 90), 1.5 / v.spd).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "rotation", -3.0, 1.5 / v.spd)
	tw.tween_property(l, "modulate:a", 0.0, 0.6 / v.spd).set_delay(0.9 / v.spd)
	tw.chain().tween_callback(l.queue_free)

func _bone(e: Dictionary) -> void:
	var over: UnitNode = null
	for u in Rivals.men(v.b): if u.wing == e.who and u.alive() and v.nodes.has(u.id): over = v.nodes[u.id]; break
	var h := v.b.hero_of("A")
	if over == null and h: over = v.nodes.get(h.id)
	if over == null or v.preview: return
	var n := int(e.bone)
	v._pop(over.position + Vector3(0, 5.2, 0), Rivals.bone_words(e.who, n), UIKit.GREEN if n > 0 else Color("#ffb070") if n < 0 else UIKit.CREAM, 0.85)
	if n > 0: v.hud.nudge(v.hud.favour_btn)

func _captain(e: Dictionary) -> void:
	var n: UnitNode = v.nodes.get(int(e.id))
	if n == null or v.hud.auto or v.preview: return
	if str(e.get("what", "")) == "leads":
		var u := v.b.unit_by_id(int(e.id))
		n.set_crest("mark_captain", THEIRS)
		if e.again: await returns(n, captain(v.b, u))
		else: v._pop(n.position + Vector3(0, 4.8, 0), "%s leads them" % e.n, UIKit.GOLD, 0.9)
		return
	n.set_crest("")
	await v._follow(n.position)
	if e.e == "cap" and str(e.what) == "away": v._pop(n.position + Vector3(0, 4.8, 0), "%s gets away" % e.n, Color("#ffb070"))
	elif str(e.get("fate", e.get("what", ""))) == "taken": Fx.burst(v, n.position, "command", HexMap.HW * 0.7)
	await v.wait(0.5)

## the story's captain is on the field as the battle opens. If we've met him he has a moment to himself, before the line is drawn up
func opening() -> void:
	var b := v.b
	if b.mode != "story" or b.scenario == null or v.hud.auto: return
	var m: Dictionary = b.scenario.state.get("captain", {})
	if m.is_empty() or int(m.get("scar", 0)) < 1: return
	var u := b.unit_by_id(int(m.unit))
	var n: UnitNode = v.nodes.get(u.id) if u else null
	if n and not u.unseen: await returns(n, captain(b, u))

## a man we let go is back: the view goes to him, and he is drawn large with his name, his scar and what he has learned.
## A click or a key cuts it short
func returns(n: UnitNode, c: Dictionary) -> void:
	if v.hud.auto or DisplayServer.get_name() == "headless" and v.spd > 5.0: return
	var r := v.rig
	var was := {"t": r._goal_target, "d": r._goal_dist, "y": r._goal_yaw}
	var could := r.enabled
	r.enabled = false
	v._no_marks()
	v.hud.clear_for_fight(true)
	v.hud.ord.modulate.a = 0.0
	# he stands in the upper half, over the band his name is on
	r.look_at_point(n.position + Vector3(sin(r._goal_yaw), 0, cos(r._goal_yaw)) * 4.0, 23.0)
	Audio.sfx("horn", n.position)
	var x := CaptainBack.new(c)
	v.hud.add_child(x)
	n.anim_cheer()
	await x.gone
	if not is_inside_tree(): return
	if is_instance_valid(n): v._settle_later(n, 0.4)
	r.enabled = could
	r._goal_target = was.t; r._goal_dist = was.d; r._goal_yaw = was.y
	v.hud.clear_for_fight(false)
	v.hud.ord.modulate.a = 1.0
