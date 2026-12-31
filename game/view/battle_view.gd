class_name BattleView
extends Node3D
## Plays a Battle: draws the field and companies, takes the player's orders, and plays back the events
## the rules emit (moves, strikes, deaths, dialogue) one after another. The rules never wait on the view.

signal finished(won: bool)
signal retreat_asked            ## he pressed Sound the retreat while Retreat.offered. The button is there only once somebody listens

const AB_NAME := {"rush": "Shield rush", "fire": "Fire arrows", "wedge": "Wedge charge", "volley": "Javelin storm", "trample": "Trample", "brace": "Brace",
	"wall": "Shield wall", "ready": "Stand ready", "pin": "Pinning shots", "shove": "Push of pikes"}
const AB_TIP := {"rush": "20% more damage and 10 morale off them. Again in 2 turns.", "fire": "Sets the ground under them on fire. Again in 3 turns.",
	"wedge": "35% more damage, no counter-blow, and 15 morale off them. Again in 3 turns.", "volley": "Hits everyone beside the target for 40% as well. Again in 3 turns.",
	"trample": "15% more damage, and every enemy beside the elephants is hurt. Again in 3 turns.", "pin": "30% less damage, but they move half as far next turn and can't charge. Again in 3 turns.",
	"shove": "Drives them back a hex however light the blow. Again in 3 turns."}

var b: Battle
var camp: Campaign
var field: Field
var crowd: Crowd
var fleet: Fleet
var sea: SeaView               ## War mode: the ships that carry armies
var ways := {}                 ## where the chosen company can land, while its landing is being picked
var rig: CamRig
var hud: Hud
var nodes: Dictionary = {}       ## unit id -> UnitNode
var preview := false
var preview_orbit := true        ## the slow sway of the camera behind the menus
static var kept_speed := 1.0       ## the pace he likes: it lasts until he changes it, in the next battle too
var spd := kept_speed
var busy := false
var touch := false

# selection state, as in src/80-input.js
var sel: Unit = null
var mode := "idle"               ## idle | move | act | target
var rg: Dictionary = {}
var atk_set: Dictionary = {}
var origin: Cell = null
var moved := false
var undo_ok := false
var plan: Dictionary = {}
var opts: Dictionary = {}
var hover_cell: Cell = null
var info_unit: Unit = null
var show_threats := false
var _end_event: Dictionary = {}
var _orbit := 0.0
var royal: KingOrders                ## the King's Spear and the king's charge
var general: GeneralShow = null      ## the enemy general: his look, his plans and commands, the two armies' bar
var wing: WingShow = null            ## the marshal on the wing, favours, and the enemy's captains
var pieces: PieceA                   ## the boat, the drill, the wagon and the lanes
var feats: PieceB                    ## the climbers, the ships, the elephants and the king over the wall
var forks: PieceC                    ## the six ways out at the Caudine Forks
var reader: PieceD                   ## Papirius and his tablet, at Luceria
var vow: PieceE                      ## Decius under Vesuvius
var halt: PieceF                     ## the ford and the gate, and stopping, outside Rome
var war_ui: WarPanel = null          ## War mode: the treasury bar and the town panel
var counsel: CounselView = null   ## War mode: your own people's plans, and the table they argue at
var falls: FallView = null           ## War mode: towns that fall, what is done with them, and the smoke
var once: OnceView = null            ## War mode: what each power can do once (the king, the vow, the elephants, the engines)
var landing: LandingView = null      ## War mode with Macedon in it: the ships off the shore, the run in and the camp
var square: SquareView = null        ## War mode: what stands about in the square of the town he's preparing in
var kept: Array[Rect2] = []          ## parts of the screen no plate or town name may lie over
var _town_marks: Dictionary = {}     ## War mode: cell index -> the walls, flag and name drawn on a town

var _height: Callable    ## ground height at (x, z), for the men

## `pace`, when it is given, is waited on between steps with how far along it is (0 to 1)
func setup(battle: Battle, campaign: Campaign, is_preview := false, pace := Callable()) -> void:
	set_process(false)       # nothing to follow until there is a field, a camera and men
	b = battle
	b.breathe = _breathe
	if b.mode == "war": b.naming = called
	UnitNode.sides = UnitNode.war_dyes((b.scenario as War).fac_of("A"), (b.scenario as War).state.foe) if b.mode == "war" else {}
	royal = KingOrders.new(self)
	pieces = PieceA.new(self)
	add_child(pieces)
	feats = PieceB.new(self)
	add_child(feats)
	forks = PieceC.new(self)
	add_child(forks)
	reader = PieceD.new(self)
	add_child(reader)
	vow = PieceE.new(self)
	add_child(vow)
	halt = PieceF.new(self)
	add_child(halt)
	camp = campaign
	preview = is_preview
	var meta: Dictionary = Campaign.CHAPTERS[b.chapter]
	Field.quality = Quality.get_level()
	field = Field.new()
	add_child(field)
	var tod: String = meta.get("tod", "dawn")
	if b.mode in ["war", "field"]: tod = str(b.scenario.state.get("tod", "day"))
	field.war = b.mode == "war"
	if field.war: tod = LandingView.hour(b.scenario as War)
	field.vale = Vale.of(b)
	if field.vale: tod = "autumn"
	var done := [0.0]
	CampView.mark_out(b)
	LandingView.mark_out(b)
	if pace.is_valid():
		await field.build(b.map, tod, b.weather, func() -> void: done[0] += 0.05; await pace.call(done[0]))
	else: field.build(b.map, tod, b.weather)
	forks.plant()
	reader.plant()
	vow.plant()
	if b.mode == "war":
		for t in b.scenario.state.towns: _war_dress(int(t.i))
	if b.scenario:
		for q in b.scenario.state.get("quarters", []): _quarter_dress(q)
	camps = CampView.make(self)
	var hulls: Array = b.scenario.ships() if b.scenario else []
	fleet = Fleet.new()
	add_child(fleet)
	fleet.setup(field, hulls)
	if b.mode == "war":
		sea = SeaView.new()
		add_child(sea)
		sea.begin(field)
		sea.show_ships(b.scenario as War)
	# every soldier of the battle, drawn in batches
	crowd = Crowd.new()
	add_child(crowd)
	var f := field
	_height = func(x: float, z: float) -> float: return maxf(f.height_at(x, z), Field.WATER_Y - 0.35)
	if pace.is_valid(): await pace.call(0.5)
	for u in b.units:
		if u.alive():
			_spawn(b.unit_view(u), false)
			done[0] += 0.2 / b.units.size()
			if pace.is_valid(): await pace.call(done[0] + 0.05)
	for c in b.map.cells:
		if c.fire: field.set_fire(c, c.fire)
	rig = CamRig.new()
	rig.field = field
	rig.bounds = Rect2(field.min_x, field.min_z, field.max_x - field.min_x, field.max_z - field.min_z)
	add_child(rig)
	set_process(true)
	rig.frame_all()
	if preview:
		rig.enabled = false
		if LandingView.wanted(b): _add_landing()
		return
	rig.tapped.connect(_on_tap)
	rig.hovered.connect(_on_hover)
	rig.hovered.connect(func(_p: Vector2) -> void: _ground_tip = hud.hov_l.text if hud.hov.visible and get_viewport().gui_get_hovered_control() == null else "")
	rig.backed_out.connect(_back_out)
	hud = Hud.new()
	hud.hero_name = b.hero_name
	if b.mode == "war": hud.called = called
	hud.note_fn = func(c: Cell) -> String: return "\n".join([b.scenario.cell_note(c) if b.scenario else "", royal.words(c), pieces.words(c), feats.words(c), vow.words(c), once.words(c) if once else "", Army.cell_note(b, c)].filter(func(t: String) -> bool: return t != ""))
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.speed_btn.text = "Speed %dx" % int(kept_speed)
	hud.end_turn_pressed.connect(_end_turn)
	hud.hold_pressed.connect(func(): if not busy and b.phase == "player" and not b.over and not drawing and not royal.throwing: _did(["standing"]); _simple(b.hold_rest))
	hud.command_pressed.connect(command)
	hud.company_pressed.connect(_from_roll)
	hud.company_pointed.connect(_point_out)
	hud.threat_btn.toggled.connect(func(on: bool): show_threats = on; _did(["intent"] if on else []); _refresh())
	hud.speed_btn.pressed.connect(func():
		var k := 3.0 if _hurried else 1.0
		var base := spd / k
		base = 2.0 if base == 1.0 else 3.0 if base == 2.0 else 1.0
		spd = base * k
		kept_speed = base
		hud.speed_btn.text = "Speed %dx" % int(base))
	_stems = Control.new()
	_stems.name = "Stems"
	_stems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stems.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stems.draw.connect(_draw_stems)
	hud.add_child(_stems)
	hud.move_child(_stems, 0)
	prompts = FieldPrompts.new(self)
	hud.add_child(prompts)
	general = GeneralShow.new(self)
	add_child(general)
	wing = WingShow.new(self)
	add_child(wing)
	hud.notes = [prompts, general._note] as Array[Control]
	hud.far_voices = b.mode == "war"
	hud.end_btn.mouse_entered.connect(func() -> void: _wishes(true))
	hud.end_btn.mouse_exited.connect(func() -> void: _wishes(false))
	if b.mode == "war":
		war_ui = WarPanel.new(self)
		layer.add_child(war_ui)
		layer.move_child(war_ui, 0)
		hud.notes.append(war_ui.side)
		fields = FieldBars.new(self)
		hud.add_child(fields)
		hud.move_child(fields, 0)
		if LandingView.wanted(b): _add_landing()
		square = SquareView.new(self)
		add_child(square)
		once = OnceView.new(self)
		add_child(once)
		falls = FallView.new(self)
		add_child(falls)
		counsel = CounselView.new(self)
		add_child(counsel)
		if Reign.on(b.scenario as War): reign = ReignView.new(self); add_child(reign)

func _add_landing() -> void:
	landing = LandingView.new(self)
	add_child(landing)

var reign: ReignView             ## the trophies of the wars before this one, null in the first
var fields: FieldBars            ## in War: the bars over the fights and the wagons broken armies leave, null in the story
var camps: CampView               ## the banners over the two camps, or null where there are none

## Make and draw, once and behind the curtain, everything a fight can ask for: the soldiers' three weights, the dust, the
## arrows, the numbers, the burning hexes. A card meets each of them here instead of in the middle of a charge.
func warm_up(c: Curtain = null, pause := Callable()) -> void:
	var tell := func(k: float) -> void: if c: c.to(k)
	await _let_in(pause)
	var kits := {}
	for x: Crowd.Batch in crowd.blist: kits[x.kit] = x
	var i := 0
	for k: String in kits:
		for l: String in Crowd.LODS + ["@dot"]:
			Crowd.mesh(k + l)
			await _breathe()
		i += 1
		tell.call(0.75 + 0.1 * i / kits.size())
	await BreakShow.warm(self)
	Audio.ready_sounds()
	await _breathe()
	if DisplayServer.get_name() == "headless": return
	var cam: Camera3D = landing.eye if landing and landing.eye.current else rig.cam      # a war may open at sea
	var eye := cam.global_transform
	# the middle of the picture, which the rig sets lower than straight ahead: what is out of the picture is never drawn
	var at := eye.origin - eye.basis.z * 14.0 + eye.basis.y * cam.v_offset + eye.basis.x * cam.h_offset
	var stage := Node3D.new()
	add_child(stage)
	for k: String in kits:
		# men and beasts, near and far, in one line across the view
		var x: Crowd.Batch = kits[k]
		for far in 2:
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = MultiMesh.new()
			mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mi.multimesh.use_colors = true
			mi.multimesh.mesh = Crowd.mesh(k + ("@far" if far else ""))
			mi.multimesh.instance_count = 1
			mi.multimesh.set_instance_transform(0, Transform3D(Basis(), at))
			mi.material_override = x.mat_far if far else x.mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if "|" not in k else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			stage.add_child(mi)
	Fx.burst(self, at, "command")
	Fx.warm_ring(stage, at)
	Fx.hit(self, at)
	_burst(at, 4, Color.WHITE, 0.1, 0.4, 1.0, -2.0, 0.5)
	_burst(at, 4, Color.WHITE, 0.6, 0.4, 1.0, -2.0, 0.5)
	_stone_dust(at, 4, Color.WHITE, 1.8, 0.4, 1.0, -0.5, 1.0, 60.0)
	_stone_dust(at, 4, Color.WHITE, 0.16, 0.4, 1.0, -9.0, 1.0, 60.0)
	_pop(at, "0123456789 -+!", Color.WHITE).reparent(stage)      # gone with the rest of it, however slow the machine
	if not preview: for x: Variant in [royal, general, pieces, feats, forks]: x.warm(stage, at)
	if not preview and (vow.here or reader.here): GroundLine.warm(field, stage, at)
	if square: square.warm(stage, at)
	if landing: landing.warm(stage, at)
	if fields: fields.warm(stage, at)
	if counsel: counsel.warm(stage, at)
	if once: once.warm(stage, at)
	if not preview and b.mode == "war":
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector3 in [Vector3.ZERO, Vector3.RIGHT * 0.2, Vector3.UP * 0.2]: st.set_color(Color(1, 1, 1, 0.02)); st.add_vertex(p)
		var arrow := _painted(st)
		arrow.reparent(stage)
		arrow.global_position = at
		field.warm_weather(stage)
	# the company's panel, with its lettering and portrait
	var first: Array = b.units.filter(func(u: Unit) -> bool: return u.side == "A" and u.alive())
	if hud and not preview and not drawing and first: hud.show_unit(first[0], b)
	var fire := b.map.cells[0]
	if fire.fire <= 0: field.set_fire(fire, 1)
	for k in ["move", "target", "sel", "zone", "danger", "dest", "path"]: field.mark(b.map.cells[1], k, "warm")
	# a thing is drawn by one shader where a fire lights it and by another where none does. Where there are fires, everything
	# is lit in one picture and nothing in the next, or the first look away from the camp fires stops the game for half a second
	var lamps := find_children("*", "OmniLight3D", true, false).filter(func(l: OmniLight3D) -> bool: return l.visible)
	if lamps:
		var all := OmniLight3D.new()
		all.omni_range = 400.0
		all.light_energy = 0.01
		stage.add_child(all)
		all.global_position = at
		lamps.append(all)
	var lit := true
	# drawn at least a few times, then for as long as the card is still at work on something (the engine built for the
	# page does that in the background and says how much is left; others are done as soon as a picture is)
	var t0 := Time.get_ticks_msec()
	var most := 1
	var calm := 0
	while calm < (8 if lamps else 4) and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
		var left := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) if OS.has_feature("web") else 0
		calm = calm + 1 if left == 0 and field.is_painted else 0
		lit = not lit
		for l: Variant in lamps: if is_instance_valid(l): l.visible = lit
		most = maxi(most, left)
		tell.call(0.86 + 0.12 * (1.0 - float(left) / most))
	for l: Variant in lamps: if is_instance_valid(l): l.visible = true
	stage.queue_free()
	if once: once.warmed()
	if not preview: royal.warmed(); general.warmed(); feats.warmed(); forks.warmed()
	field.clear_marks("warm")
	if hud and not preview and not drawing: hud.show_unit(null, b)
	if fire.fire <= 0: field.set_fire(fire, 0)

## The first picture of a whole field asks the graphics card for every kind of drawing in one go, and that picture can take
## a second. So a kind at a time is let into it. `pause` may hold the next one back while something else needs the time
func _let_in(pause: Callable) -> void:
	if DisplayServer.get_name() == "headless": return
	var kinds := {}
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		# not what the ground's painter has in its own picture (_paint_ground): hidden there, the ground comes out blank
		if g.layers == 0 or g.get_viewport() != get_viewport(): continue
		var key := _kind(g)
		if not kinds.has(key): kinds[key] = []
		kinds[key].append([g, g.layers])
		g.layers = 0
	for k: String in kinds:
		if pause.is_valid(): await pause.call()
		for x: Array in kinds[k]: if is_instance_valid(x[0]): (x[0] as GeometryInstance3D).layers = x[1]
		await get_tree().process_frame

static func _kind(g: GeometryInstance3D) -> String:
	var m := g.material_override
	if m == null:
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = g.mesh
			if mesh and mesh.get_surface_count(): m = g.get_active_material(0)
		elif g is MultiMeshInstance3D and g.multimesh: mesh = g.multimesh.mesh
		elif g is CPUParticles3D: mesh = g.mesh
		if m == null and mesh and mesh.get_surface_count(): m = mesh.surface_get_material(0)
	var how := str(m)
	if m is ShaderMaterial and m.shader: how = str(m.shader.get_rid().get_id())
	elif m is BaseMaterial3D: how = "%d %d %d %d" % [m.transparency, m.shading_mode, m.cull_mode, m.billboard_mode]
	return "%s %s" % [g.get_class(), how]

func _process(delta: float) -> void:
	_drew_at = Time.get_ticks_usec()
	_watch_step(delta)
	UnitNode.grow = snappedf(lerpf(1.0, 1.34, smoothstep(18.0, 42.0, rig.dist)), 0.03) if not preview else 1.0
	# floating words shrink with the camera so a close-up stays readable
	var ls := clampf(rig.dist / 48.0, 0.35, 1.0)
	for n in _badges:
		if is_instance_valid(n): (n as Node3D).scale = Vector3.ONE * ls
	if b and _town_marks.size():
		var ts := clampf(rig.dist / 50.0, 0.6, 2.6) * (1.0 if b.mode == "war" else 0.8)
		for i in _town_marks:
			var l: Node = _town_marks[i].back() if _town_marks[i].size() else null
			if l is Label3D and is_instance_valid(l): (l as Label3D).scale = Vector3.ONE * ts
	if b and not preview: _spread_plates(delta)
	if war_ui: _page_on_top()
	if _hint_until > 0 and Time.get_ticks_msec() > _hint_until: _hint_until = 0; if aim_k == "": hud.say_hint("")
	_off_the_ground()
	if royal.throwing: royal.watch()
	if _end_asked: _end_when_free()
	if is_instance_valid(royal.node): royal.node.choosing = not busy and (sel != null or aim_k != "")
	if preview and preview_orbit:
		_orbit += delta * 0.04
		var base := PI / 2 if get_viewport().get_visible_rect().size.aspect() < 0.9 else 0.0
		rig._goal_yaw = _title_yaw + sin(_orbit) * _sway if _title_low else base + sin(_orbit) * 0.5

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch: touch = true
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT: pressing = ev.pressed and get_viewport().gui_get_hovered_control() != null
	elif ev is InputEventMouseMotion and ev.button_mask == 0: pressing = false

## a button of ours is held down this moment. What is under it isn't drawn again until it comes up, or the click would be lost
var pressing := false

## where a plate may go to get clear of the others, nearest its own place first: up a row at a time, and to either side.
## In rows of 27 points and halves of its width, so a crowd of them settles into something like brickwork
const SPOTS := [Vector2.ZERO, Vector2(0, 27), Vector2(-56, 0), Vector2(56, 0), Vector2(-56, 27), Vector2(56, 27), Vector2(0, 54), Vector2(0, -27),
	Vector2(-56, 54), Vector2(56, 54), Vector2(0, 81), Vector2(-56, -27), Vector2(56, -27), Vector2(-56, 81), Vector2(56, 81), Vector2(-112, 0), Vector2(112, 0), Vector2(-112, 27), Vector2(112, 27), Vector2(0, 108), Vector2(-112, 54), Vector2(112, 54), Vector2(-168, 0), Vector2(168, 0)]
var plates: Array[Rect2] = []    ## where the name bars are on the screen, for whatever else is put there (FoeMarker)
var _stems: Control = null       ## the lines from the signs that had to move to the men they belong to
var _stem_from := {}             ## unit id -> where its plate would stand if nothing were in its way
var _plates_in := 0          ## pictures until they are sorted out again; they glide there in between

## no plate or town name covers another: the nearest keeps its place and the ones behind move clear of it
func _spread_plates(delta: float) -> void:
	_plates_in -= 1
	if _stems and (_stem_from.size() or _stems_up): _stems.queue_redraw(); _stems_up = _stem_from.size() > 0
	if _plates_in > 0:
		var g := 1.0 - exp(-delta * 14.0)
		for id: int in nodes: if is_instance_valid(nodes[id]) and nodes[id].bar_bg: (nodes[id] as UnitNode).glide_plate(g)
		return
	_plates_in = 4
	_who_is_in_a_crush()
	var high := get_viewport().get_visible_rect().size.y
	var one := high / 900.0
	var k := 1.0 - exp(-delta * 14.0)
	var all: Array = []
	var war := b.mode == "war"
	for id in nodes:
		var n: UnitNode = nodes[id]
		if not is_instance_valid(n) or not n.bar_bg or not n.bar_bg.is_visible_in_tree(): continue
		if war: n.ground_dye(smoothstep(38.0, 72.0, rig.dist))
		var mine := _matters(n)
		if mine: n.plate_as("all")
		elif war and (rig.dist > SIGNS_FROM or n.small and rig.dist > SIGNS_FROM - 6.0): n.plate_as("sign")
		var r := n.plate_box(rig.cam, high)
		if r.size.x > 0.0: all.append([r, n, n.small, mine, r.position.y + (1e6 if mine else 0.0)])
	# whoever the player has to do with keeps his own place, and the rest give way to him
	all.sort_custom(func(x: Array, y: Array) -> bool: return x[4] > y[4])
	var set_down: Array[Rect2] = kept.duplicate()
	var under := _under_panels()
	plates.clear()
	_plate_on.clear()
	_stem_from.clear()
	for x: Array in all:
		var n: UnitNode = x[1]
		if not x[3] and (not war or rig.dist <= SIGNS_FROM - (6.0 if n.small else 0.0)):
			# a whole plate where there is room for one, and only the sign where it would lie over another. A plate that
			# has given way wants a little more room before it opens again, or it would flicker
			var whole := n.whole_box(rig.cam, high)
			var wide := whole.grow(6.0 * one if x[2] else 0.0)
			var room := true
			for o in set_down: if o.intersects(wide): room = false; break
			if room: for o in under: if o.intersects(whole) and not o.has_point(whole.get_center()): room = false; break
			x[0] = whole
			n.plate_as("plate" if room else "sign")
			if not room: x[0] = n.plate_box(rig.cam, high)
		var about := set_down
		n.light(2 if sel and sel.id == n.id or info_unit and info_unit.id == n.id or wing and wing.wants(n.id) else 1 if n.id == _over or plan.get("t") and (plan.t as Unit).id == n.id else 0)
		# a sign half under a panel comes out from it. One that is all the way under stays there, or it would stand by the
		# panel's edge as if its men did
		var at: Rect2 = x[0]
		for o in under:
			if o.intersects(at) and not o.has_point(at.get_center()): about = set_down.duplicate(); about.append_array(under); break
		var spot := _spot_for(x[0], about, one, n.plate_to, SPOTS if not n.small else SIGN_SPOTS)
		if not _clear_at(x[0], spot, about, one): spot = _spot_for(x[0], about, one, n.plate_to, _far_spots())
		set_down.append(Rect2(x[0].position + Vector2(spot.x, -spot.y) * one, x[0].size))
		plates.append(set_down[-1])
		_plate_on[n.id] = set_down[-1]
		n.plate_to = spot
		if spot.length() > STEM: _stem_from[n.id] = x[0]
		n.glide_plate(k)
	_name_on.clear()
	var names: Array = _town_marks.values().map(func(x: Array) -> Variant: return x.back() if x.size() else null)
	names.append_array(_badges)
	if wing: names.append_array(wing.names())
	if is_instance_valid(_prisoner): names.append(_prisoner)
	for i in names.size():
		var x: Variant = names[i]
		var l: Label3D = x as Label3D if is_instance_valid(x) else null
		if l == null or not l.visible or not l.font or rig.cam.is_position_behind(l.global_position): continue
		var deep := -(rig.cam.global_transform.affine_inverse() * l.global_position).z
		# a point of the lettering on this screen
		var px := l.pixel_size * l.scale.x * high / (2.0 * deep * tan(deg_to_rad(rig.cam.fov) * 0.5))
		var wide := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * px
		var tall := l.font_size * 0.8 * px
		var p := rig.cam.unproject_position(l.global_position)
		var was := Rect2(p.x - wide * 0.5, p.y - tall * 0.5, wide, tall)
		var r := _clear_of(was, set_down, (160.0 if b.mode != "war" else 44.0) * one)
		if b.mode == "war":
			# a name gives way to the companies: a little up, and where that isn't enough it waits until they've gone
			var on := not under.any(func(o: Rect2) -> bool: return o.intersects(r)) and not set_down.any(func(o: Rect2) -> bool: return o.grow(-2.0).intersects(r))
			var a := lerpf(l.modulate.a, 1.0 if on else 0.0, minf(1.0, k * 3.0) if l.has_meta("placed") else 1.0)
			if absf(a - l.modulate.a) > 0.002: l.modulate.a = a; l.outline_modulate.a = a * 0.9
			for s: Node in l.get_children(): if s is Sprite3D: (s as Sprite3D).visible = a > 0.4
			if not on: l.set_meta("placed", true); continue
			if i < _town_marks.size(): _name_on[_town_marks.keys()[i]] = r
		set_down.append(r)
		# a sign put up this moment goes straight to its place
		l.offset.y = lerpf(l.offset.y, (was.position.y - r.position.y) / px, k if l.has_meta("placed") else 1.0)
		l.set_meta("placed", true)

var _stems_up := false
const STEM := 20.0               ## a plate moved further than this has a line to its men
func _draw_stems() -> void:
	if busy and hud.modulate.a < 0.5: return
	var one := get_viewport().get_visible_rect().size.y / 900.0
	for id: int in _stem_from:
		var n: UnitNode = nodes.get(id)
		if not is_instance_valid(n) or not n.bar_bg or not n.bar_bg.is_visible_in_tree() or rig.cam.is_position_behind(n.position): continue
		var box: Rect2 = _stem_from[id]
		var up := n.bar_bg.global_position
		# from the nearest edge of the sign to the heads of the men in the middle of them
		var at := Rect2(box.position + Vector2(n._plate_at.x, -n._plate_at.y) * one, box.size).grow(-3.0 * one)
		var foot := rig.cam.unproject_position(Vector3(up.x, lerpf(n.position.y, up.y, 0.45), up.z))
		if at.grow(6.0 * one).has_point(foot): continue
		var from := foot.clamp(at.position, at.end)
		var col := (UnitNode.sides.get(n.info.side, n.side_col) as Color).lightened(0.45)
		_stems.draw_line(from, foot, Color(UIKit.GLAZE, 0.8), 4.5 * one, true)
		_stems.draw_circle(foot, 4.6 * one, Color(UIKit.GLAZE, 0.85), true, -1.0, true)
		_stems.draw_line(from, foot, col, 2.0 * one, true)
		_stems.draw_circle(foot, 3.0 * one, col, true, -1.0, true)

## Where companies stand shoulder to shoulder they close up a little, so that there is ground to be seen between them. The
## pikes and standard of a company come down where they'd stand up in front of another one, unless it matters just now
const PRESSED := 3               ## so many others about a company, or one of theirs and one more, and it is in a crush
const BESIDE := HexMap.HW * 1.15
const BEHIND := HexMap.HW * 2.1          ## how far behind them a company is still hidden by their pikes
const REACH := HexMap.HW * 2.3
var _crush_in := 0
func _who_is_in_a_crush() -> void:
	_crush_in -= 1
	var look := _crush_in <= 0
	if look: _crush_in = 4
	var away := Vector3(-rig.cam.global_basis.z.x, 0, -rig.cam.global_basis.z.z).normalized()
	var on: Array[UnitNode] = []
	for id: int in nodes:
		var n: UnitNode = nodes[id]
		if is_instance_valid(n) and n.is_inside_tree() and n.hp > 0.0: on.append(n)
	if look:
		var by := PackedInt32Array()
		by.resize(on.size())
		for n in on: n.covers = false
		for i in on.size():
			var n := on[i]
			if not n.visible: continue
			for j in i:
				var o := on[j]
				var d := o.position - n.position
				d.y = 0.0
				var far := d.length_squared()
				if far > REACH * REACH or not o.visible: continue
				if far < BESIDE * BESIDE:
					var k := 2 if o.info.side != n.info.side else 1
					by[i] += k; by[j] += k
				var deep := d.dot(away)
				if absf(deep) > 1.0 and absf(deep) < BEHIND and absf(d.x * away.z - d.z * away.x) < 3.2:
					if deep > 0.0: n.covers = true
					else: o.covers = true
		for i in on.size(): on[i].pressed = by[i] >= PRESSED
	# not in the middle of a blow: nobody looks at plates then, and the men have their pikes to use
	# whoever is pointed at is picked out in light, ring and men, and those within reach of the chosen company in red
	var seen: Array[UnitNode] = []
	for n in on:
		var hot := not busy and _matters(n)
		n.make_way(n.covers and not busy and not hot)
		if hot: seen.append(n)
		# with a blow planned it is the one it falls on, and nobody else
		var aim: Unit = plan.get("t")
		n.lift(0 if not hot else 2 if n.id == (aim.id if aim else _over) else 0 if aim else 1 if n.info.side != "A" and sel and not (info_unit and info_unit.id == n.id) else 0)
	field.sink_for = seen

## with the eye higher than this every company in War is only its sign
const SIGNS_FROM := 58.0
const SIGN_SPOTS := [Vector2.ZERO, Vector2(0, 14), Vector2(0, -14), Vector2(-16, 0), Vector2(16, 0), Vector2(-16, 16), Vector2(16, 16), Vector2(0, 30)]
## where a sign may go when nothing nearer is free: every place in a wider grid, the nearest first
static var _far: Array = []
static func _far_spots() -> Array:
	if _far.is_empty():
		for y in range(-5, 7): for x in range(-6, 7): _far.append(Vector2(x * 18, y * 14))
		_far.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.length_squared() < q.length_squared())
	return _far

func _clear_at(r: Rect2, spot: Vector2, others: Array[Rect2], one: float) -> bool:
	var q := Rect2(r.position + Vector2(spot.x, -spot.y) * one, r.size)
	for o in others: if o.intersects(q): return false
	return true

var _plate_on := {}              ## unit id -> where its plate is on the screen, for the pointer
var _name_on := {}               ## the cell of a town -> where its name is
var _over := -1                  ## the company the pointer is on

## the company that is chosen, those it could strike and the one the pointer is on: these are shown whole
func _matters(n: UnitNode) -> bool:
	if n.id == _over or sel and n.id == sel.id or info_unit and n.id == info_unit.id or plan.get("t") and (plan.t as Unit).id == n.id: return true
	if sel == null or atk_set.is_empty() or busy: return false
	var u := b.unit_by_id(n.id)
	return u != null and u.side != "A" and atk_set.has(b.hex_of(u).i)

## what lies over the field: nothing painted on the field is worth reading half hidden behind it
func _under_panels() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(0, 0, get_viewport().get_visible_rect().size.x, hud.under() - 8.0)]
	for c: Control in [hud.card, hud.actp, hud.ord, hud.roll, hud.forecast, reader.tablet, vow.card, halt.card, war_ui.side if war_ui else null, general.tablet if general else null]:
		if c and c.is_visible_in_tree() and c.modulate.a > 0.2: out.append(c.get_global_rect())
	return out

## an open page of War's lies over everything on the field, and under whoever is talking or asking
func _page_on_top() -> void:
	var layer := war_ui.get_parent()
	var up: bool = war_ui.is_open() and not hud.dialogue_open() and not hud.modal and not general.tablet.visible
	if up != (war_ui.get_index() > hud.get_index()): layer.move_child(war_ui, -1 if up else 0)

## the first of SPOTS with nothing in it, or the one least covered. It stays where it was as long as that is free and
## its own place isn't, or two of them would keep changing about
func _spot_for(r: Rect2, others: Array[Rect2], one: float, was: Vector2, spots := SPOTS) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	if not was in spots: was = Vector2.ZERO
	for i in spots.size() + 1:
		var at: Vector2 = spots[0] if i == 0 else was if i == 1 else spots[i - 1]
		var q := Rect2(r.position + Vector2(at.x, -at.y) * one, r.size)
		if i == 0 and was != Vector2.ZERO: q = q.grow(3.0 * one)
		var over := 0.0
		for o in others:
			var x := q.intersection(o)
			over += x.size.x * x.size.y
			if over >= least: break
		if over <= 0.0: return at
		if over < least: least = over; best = at
	return best

func _clear_of(r: Rect2, others: Array[Rect2], most: float) -> Rect2:
	var out := r
	for turn in 8:
		var hit := false
		for o in others:
			if out.intersects(o):
				out.position.y = o.position.y - out.size.y - 1.0
				hit = true
		if not hit: return out
		if r.position.y - out.position.y > most: return r
	return out

## begin the battle: the intro, then the first turn
func begin(intro: Array) -> void:
	busy = true
	hud.set_top(b, b.scenario.objective() if b.scenario else "")
	if landing and landing.due(): await landing.open(); intro = []; if not is_inside_tree(): return
	# the talk before the battle plays over the enemy's general and his line; then the view sweeps
	# across the field and settles behind our own
	if intro.size():
		view_enemy()
		await say(intro)
		rig.ease_k = 1.9
		await _first_look()
		await wait(1.5)
		rig.ease_k = 8.0
		if wing and not b.turn_started: await wing.opening()
	elif landing == null or not landing.due_done: _first_look(true)
	if not hud.auto and b.mode != "war" and not b.turn_started:
		await _draw_up()
		await royal.throw_step()
	await b.start()
	await play(b.take_events())
	busy = false
	_refresh()
	_autosave()

## drawing up and throwing the spear are looked at the way the first turn is: ours below, his army above, all of it in
func _first_look(now := false) -> void:
	if hud.auto or b.mode == "war" or b.turn_started: view_lines(now)
	else: await _open_view(now)

## before turn 1 the player draws up the line: choose a company, then where it stands
signal _drawn
var drawing := false
var _first_line: Dictionary = {}     ## unit id -> cell index, the line as the chapter gives it

func _draw_up() -> void:
	drawing = true
	busy = false
	_first_line.clear()
	for u in b.side_units("A"): _first_line[u.id] = b.hex_of(u).i
	hud.banner("Draw up your line", "Choose a company, then where it stands", "gold")
	_refresh()
	await _drawn
	drawing = false
	busy = true
	if prompts: prompts.turn_over()
	_clear_sel()
	info_unit = null
	field.clear_marks()
	hud.set_drawing(false)
	hud.show_unit(null, b)
	hud.set_actions([])
	Audio.sfx("horn")

func _draw_refresh() -> void:
	hud.set_drawing(true, "%s a company, then a blue hex or another company to change places.%s" % ["Tap" if touch else "Click", feats.draw_words()])
	field.clear_marks()
	if show_threats:
		for i in b.danger_hexes():
			if b.map.cells[i].cost() < 99: field.mark(b.map.cells[i], "danger", "threat")
	for i in b.draw_zone():
		var c: Cell = b.map.cells[i]
		if sel == null: field.mark(c, "move", "range")
		elif b.can_draw_up(sel, c): field.mark(c, "move", "range")
	if sel: field.mark(b.hex_of(sel), "sel", "range")
	hud.show_unit(sel if sel else info_unit, b)
	var moved_any := false
	for id in _first_line:
		if b.hex_of(b.unit_by_id(id)).i != _first_line[id]: moved_any = true
	hud.set_actions(feats.draw_actions(sel) + ([["Put them back", _draw_back, true, "The line as it was first drawn up", "undo"]] if moved_any else []))
	_sync()
	if prompts:
		prompts.ask("draw")
		if forks.here: prompts.ask("ways")
		if Climbers.company(b): prompts.did("climbers")
		elif Climbers.on(b): prompts.ask("climbers")
		prompts.pump()

func _draw_tap(o: Unit, h: Cell) -> void:
	hud.show_tip(null)
	if sel and h and b.can_draw_up(sel, h):
		var u := sel
		_clear_sel()
		b.draw_up(u, h)
		if prompts: prompts.did("draw")
		Audio.sfx("order")
		busy = true
		await play(b.take_events())
		busy = false
		if not drawing: return
	elif o and b._ours(o) and o != sel:
		_clear_sel()
		sel = o
		info_unit = null
		if nodes.has(o.id): nodes[o.id].set_selected(true)
		Audio.sfx("click")
	else:
		_clear_sel()
		info_unit = o
		if not o and h: hud.show_tip(h)
	_refresh()

func _draw_back() -> void:
	if busy: return
	_clear_sel()
	for id in _first_line:
		var u := b.unit_by_id(id)
		if b.hex_of(u).i != _first_line[id]: b.draw_up(u, b.map.cells[_first_line[id]])
	busy = true
	await play(b.take_events())
	busy = false
	if drawing: _refresh()

## behind the title: down among our own men on the shore, turning slowly, instead of a map from above
var _title_low := false
var _title_yaw := 0.0
var _sway := 0.35            ## how far the view swings behind a menu
func title_view() -> void:
	var h := b.hero_of("A")
	var stands := _in_the_open(h)
	var walled := stands != h             # then the wall is what's behind them, and we look at their faces
	h = stands
	var at: Vector3 = nodes[h.id].position if h and nodes.has(h.id) else _centre("A")
	rig.frame_lines(at, _centre("B"), 22.0)
	rig._goal_target = at
	_title_yaw = rig._goal_yaw - 0.4 + (deg_to_rad(b.scenario.view_turn()) if b.scenario else 0.0) + (PI if walled else 0.0)
	_bare()
	rig._goal_yaw = _title_yaw
	_title_low = true
	rig.snap()

## the nearest company of ours to this one with no wall by it: men drawn up among walls are no picture to talk over
func _in_the_open(h: Unit) -> Unit:
	if h == null: return null
	var best := h
	var bd := 99
	for u in b.side_units("A"):
		if u.king or b.map.within(b.hex_of(u), 2).any(func(c: Cell) -> bool: return c.t in ["wall", "gate", "town", "temple"]): continue
		var d := HexMap.dist(b.hex_of(u), b.hex_of(h))
		if d < bd: bd = d; best = u
	return best

## the men alone, without plates or painted edges
func _bare() -> void:
	for id in nodes:
		var n: UnitNode = nodes[id]
		for x: Node3D in [n.ring, n.bar_bg, n.bar_fill]: x.visible = false

# ---- the camp: the army on its next field, looked over one company at a time

var _guest: Unit = null       ## a company for hire, standing with the army while you think about it

## back to the whole line
func camp_view() -> void:
	_send_off()
	_sway = 0.35
	var at := _centre("A")
	rig.frame_lines(at, _centre("B"), 34.0)
	rig._goal_target = at
	_title_yaw = rig._goal_yaw - 0.4 + (deg_to_rad(b.scenario.view_turn()) if b.scenario else 0.0)
	rig.ease_k = 3.0

## the army after a change of who marches
func line_up(other: Battle) -> void:
	_guest = null
	swap_armies(other)
	_bare()

## go to a company and look it in the face
func look_over(u: Unit) -> void:
	if not u or not nodes.has(u.id): camp_view(); return
	var p: Vector3 = nodes[u.id].position
	rig.look_at_point(p, 15.0 if u.cls in ["ele", "chariot", "siege", "cav", "lcav"] else 12.5)
	_title_yaw = _best_side(u)
	_sway = 0.12
	rig._goal_yaw = rig.yaw + wrapf(_title_yaw - rig.yaw, -PI, PI)
	_orbit = 0.0
	rig.ease_k = 3.0

## where to stand to see a company well: from in front if we can, with the light on them and nobody in the way
func _best_side(u: Unit) -> float:
	var n: UnitNode = nodes[u.id]
	var p := n.position
	var front := n.body.rotation.y - PI
	var sun := field.sun.global_transform.basis.z if field.sun else Vector3.UP
	var near: Array = []
	for c in b.map.cells:
		var q := field.cell_pos(c)
		var o := b.unit_at(c)
		if q.distance_to(p) < 16.0 and ((o and o != u) or c.t in ["wall", "gate", "temple", "fort", "town", "mount", "forest"]): near.append(Vector2(q.x - p.x, q.z - p.z))
	var best := front
	var top := -INF
	for i in range(-7, 8):
		var yaw := front + i * 0.35
		var d := Vector2(sin(yaw), cos(yaw))
		var mark := cos(i * 0.35) * 0.9 + d.dot(Vector2(sun.x, sun.z).normalized()) * 1.1
		for q: Vector2 in near:
			var along := q.dot(d)
			if along > 1.5 and absf(q.cross(d)) < 3.4: mark -= 1.3 if along < 9.0 else 0.6
		if mark > top: top = mark; best = yaw
	return best

## stand a company for hire beside the officer and look it over
func show_guest(kind: String) -> void:
	_send_off()
	var h := b.hero_of("A")
	var c := b.free_near(b.hex_of(h)) if h else null
	if not c: return
	_guest = b.mk_unit(kind, "A", c.q, c.r)
	b.take_events()
	_spawn(b.unit_view(_guest), false)
	_bare()
	look_over(_guest)

func _send_off() -> void:
	if not _guest: return
	_lift(_guest.id)
	b.remove_unit(_guest)
	b.units.erase(_guest)
	_guest = null

## the company of ours nearest a point on the screen
func company_near(at: Vector2, within := 90.0) -> Unit:
	var best: Unit = null
	for u in b.units:
		if u.side != "A" or u == _guest or not nodes.has(u.id): continue
		var p: Vector3 = nodes[u.id].position + Vector3(0, 1, 0)
		if rig.cam.is_position_behind(p): continue
		var d := rig.cam.unproject_position(p).distance_to(at)
		if d < within: within = d; best = u
	return best

## the setup screen of a single battle: from behind your line, looking at his, swaying a little
func setup_view() -> void:
	var a := _centre("A")
	var z := _centre("B")
	rig.frame_lines(a, z, 58.0)
	rig._goal_target = a.lerp(z, 0.35)
	_title_yaw = rig._goal_yaw
	_title_low = true
	rig.snap()

func _centre(side: String) -> Vector3:
	var p := Vector3.ZERO
	var n := 0
	for u in b.units:
		if u.side == side and u.alive() and nodes.has(u.id): p += nodes[u.id].position; n += 1
	return p / n if n else Vector3(rig.bounds.get_center().x, 0, rig.bounds.get_center().y)

## the fighting view: behind our companies, looking across them at the enemy
func view_lines(now := false) -> void:
	var own := _centre("A")
	var foe := _centre("B")
	if b.mode == "war":
		# the island is too big for one fight to set the view: north stays up
		var h := b.hero_of("A")
		var here: Vector3 = nodes[h.id].position if h and nodes.has(h.id) else own
		# lean inland, so the towns to go for are on the screen rather than open sea
		var towns: Array = (b.scenario as War).state.towns.filter(func(t: Dictionary) -> bool: return t.side != "A").map(func(t: Dictionary) -> Vector3: return field.cell_pos(b.map.cells[int(t.i)]))
		towns.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_to(here) < y.distance_to(here))
		var mid := here
		for t: Vector3 in towns.slice(0, 3): mid += t
		rig.look_at_point(here.lerp(mid / (1.0 + mini(3, towns.size())), 0.8), 52.0)
	elif hud.narrow: rig.frame_lines(own, foe, 62.0)
	else: rig.frame_lines(own, foe, 44.0)
	if b.scenario and b.mode != "war": rig._goal_yaw += deg_to_rad(b.scenario.view_turn())
	if now: rig.snap()

## out to sea over the ships, from the beach (the camera turns its back on the land)
func watch_fleet(what: String) -> void:
	if fleet.ships.is_empty(): return
	var c := fleet.centre()
	rig.enabled = false
	rig.ease_k = 1.6
	rig._goal_yaw = rig.yaw + wrapf(PI * 0.86 - rig.yaw, -PI, PI)
	rig.look_at_point(Vector3(c.x, 2.0, c.z - 6.0), 34.0)
	await wait(1.2)
	if what == "burn": fleet.burn(5.0 / spd)
	else: fleet.depart(14.0 / spd)
	await wait(3.4)

## the enemy's general among his companies, seen from our side
func view_enemy() -> void:
	if b.mode == "war": view_lines(true); return
	var foe := _centre("B")
	for u in b.units:
		if u.boss != "" and u.alive() and nodes.has(u.id): foe = nodes[u.id].position
	rig.frame_lines(foe, foe * 2.0 - _centre("A"), 30.0)
	rig.look_at_point(foe, 30.0)
	rig.ease_k = 2.4

## carry on a saved battle
func resume() -> void:
	if landing and landing.due(): begin([]); return      # left while he was making up his mind where to land
	busy = false
	view_lines(true)
	for c in b.chron.slice(maxi(0, b.chron.size() - 40)): hud.chron_add(int(c.t), c.txt, c.cls)
	# saved at the table with the war won and nothing signed: straight back to it
	if b.over and b.mode == "war":
		_refresh()
		hud.all_over(true, true)
		finished.emit(true)
		return
	if not PursuitView.resume(self): hud.banner("Turn %d" % b.turn, "The battle goes on")
	_refresh()
	# a choice that was waiting when the battle was saved is asked again
	if b.phase == "player" and b.mode == "war" and (not (b.scenario as War).pending_event().is_empty() or not Fall.asking(b.scenario as War).is_empty() or PeaceView.waiting(b)): await _after()
	if PursuitView.asking(b): await _after()

# ------------------------------------------------------------------ companies on the field

func _spawn(v: Dictionary, animate: bool) -> UnitNode:
	if nodes.has(v.id): return nodes[v.id]
	UnitNode.field_crowd = crowd
	UnitNode.field_height = _height
	var n := UnitNode.new()
	add_child(n)
	n.setup(v)
	var c := b.map.hex_at(int(v.q), int(v.r))
	n.position = field.cell_pos(c)
	nodes[v.id] = n
	if animate:
		n.position.y += 8
		n.scale = Vector3(0.6, 0.6, 0.6)
		var tw := create_tween().set_parallel()
		tw.tween_property(n, "position:y", field.cell_pos(c).y, 0.45 / spd).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "scale", Vector3.ONE, 0.3 / spd)
	return n

## which of several companies of one kind each of ours is, in War: unit id -> I, II, III. It keeps its number as long as it
## lives, and one raised later takes the first that is free. A company that is the only one of its kind shows none
var _nums := {}
func _number() -> void:
	if b.mode != "war": return
	var S: Dictionary = b.scenario.state
	if _nums.is_empty(): for id: String in S.get("nums", {}): _nums[int(id)] = War._i(S.nums[id])
	var kinds := {}
	for u in b.units: if u.side == "A" and u.alive() and not u.hero: kinds.get_or_add(u.name, []).append(u)
	var now := {}
	for k: String in kinds:
		var taken := {}
		for u: Unit in kinds[k]: if _nums.has(u.id): now[u.id] = _nums[u.id]; taken[_nums[u.id]] = true
		for u: Unit in kinds[k]:
			if now.has(u.id): continue
			var n := 1
			while taken.has(n): n += 1
			now[u.id] = n; taken[n] = true
	_nums = now
	S.nums = {}       # they keep them when the war is put away and taken out again
	for id: int in now: S.nums[str(id)] = now[id]
	_many = {}
	for k: String in kinds: if kinds[k].size() > 1: for u: Unit in kinds[k]: _many[u.id] = true
	for id: int in nodes: (nodes[id] as UnitNode).set_number(number_of(id))
var _many := {}

func number_of(id: int) -> int: return int(_nums.get(id, 0)) if _many.has(id) else 0

const ROMAN := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]
## its name, with its number when there are more of them
func called(u: Unit) -> String:
	var n := 0 if u.hero or u.side != "A" else number_of(u.id)
	return u.name if n < 1 or n >= ROMAN.size() else "%s %s" % [u.name, ROMAN[n]]

## take a company off the field alive
func _lift(id: int) -> void:
	var n: UnitNode = nodes.get(id)
	if not n: return
	nodes.erase(id)
	for m in n.men:
		if m.has("gone"): continue
		if n.beasts:
			for h: int in m.rig.handles(): crowd.remove(h)
			continue
		crowd.remove(int(m.h))
		if m.has("hh"): crowd.remove(int(m.hh))
	n.men.clear()
	n.queue_free()

## a different pair of armies on the same ground (the setup screen's view)
func swap_armies(other: Battle) -> void:
	for id: int in nodes.keys(): _lift(id)
	b = other
	for u in b.units: if u.alive(): _spawn(b.unit_view(u), false)

## the field as the rules have it. The rules run ahead of the show, so while something is being shown (a button can be
## pressed at any time) the companies are left to it: the one being shot down is still needed for the volley to land
func _sync() -> void:
	if _playing > 0: return
	for u in b.units:
		var n: UnitNode = nodes.get(u.id)
		if not u.alive():
			if n: n.queue_free(); nodes.erase(u.id)
			continue
		if not n: n = _spawn(b.unit_view(u), false)
		n.position = field.cell_pos(b.hex_of(u))
		if absf(n.hp - u.hp) > 0.01: n.set_hp(u.hp)
		if n.routed != u.routed: n.set_routed(u.routed)
		n.set_facing(u.facing, true)
		n.body.position = Vector3.ZERO
		# whatever kept them from it (a show cut short, somebody gone from under their spears), they go back to their hex now
		if n.out and not n._home and not n.marching and n.get_meta("due", -1) != n.get_meta("settle", 0): _settle_later(n, 0.9)
		# the plate goes dim over the companies that have had their orders. The men and their outline keep their colours
		var done := u.side == "A" and (u.acted or u.routed) and b.phase == "player"
		n.done = done
		if u.side == "N" and b.mode == "war": n.befriend(_friendly(u))
		n.ring.transparency = 0.0
		n.set_morale(u.mor / maxf(u.mor_max, 1.0))
		if n.has_method("set_status"): n.call("set_status", _status(u, done))
	_number()
	if not preview: royal.sync(); pieces.sync(); feats.sync()
	if general: general.sync()
	if wing: wing.sync()
	if not preview: forks.sync(); reader.sync(); vow.sync(); halt.sync()
	if fields: fields.sync()
	if once: once.sync()
	if falls: falls.sync()
	if counsel: counsel.sync()

## the men of a town you gave back to its people
func _friendly(u: Unit) -> bool:
	var t := (b.scenario as War).town_at(b.hex_of(u))
	return not t.is_empty() and Fall.friend(t, "A")

func _town_men(o: Unit, h: Cell) -> bool: return b.mode == "war" and o.side == "N" and h != null and not (b.scenario as War).town_at(h).is_empty()

## the small signs over a company
func _status(u: Unit, done: bool) -> Array[String]:
	var out: Array[String] = []
	if fields and Fields.is_broken(b, u): out.append("broken%d" % clampi(FieldBars.back_in(b, u), 1, 3))
	for x in [[u.wall, "wall"], [u.ready > 0, "ready"], [u.pinned, "pinned"], [u.duped, "duped"], [u.taunt != 0, "taunted"], [u.braced, "braced"],
		[b.fat_state(u) == 2, "tired"], [u.mor < 30 and not u.routed, "waver"], [done, "acted"]]: if x[0]: out.append(x[1])
	return out

# ------------------------------------------------------------------ event playback

var _dawn: Array = []             ## War: the banners of the small hours, held until the turn is called
var _sailed := false              ## the last thing shown was ships off a coast

## the one piece of news worth a banner this morning. The weather goes under the turn's own, a herald is about to come in
## himself, and the rest are in the chronicle
static func morning(l: Array) -> Dictionary:
	var worth := func(e: Dictionary) -> int: return (4 if e.get("big", false) else 0) + {"red": 2, "gold": 1}.get(e.get("kind", ""), 0)
	var best := {}
	for e: Dictionary in l:
		if e.get("what", "") in ["weather", "herald"]: continue
		if best.is_empty() or worth.call(e) > worth.call(best): best = e
	return best

## whoever is talking on the field gets to the end of it, within reason
func _let_finish(most: float) -> void:
	if DisplayServer.get_name() == "headless" and spd > 5.0: return
	var t := 0.0
	while t < most and (general and (general.bubble_up() or general._herald.modulate.a > 0.05) or hud.bannering()):
		await get_tree().process_frame
		if not is_inside_tree(): return
		t += get_process_delta_time()

func wait(t: float) -> void:
	await get_tree().create_timer(t / spd).timeout

var _prisoner: Label3D = null    ## over their general and his guard, once they've been brought in

## he stands among our own companies from now on, so it has to say whose men those are
func name_prisoner(n: UnitNode, who: String) -> void:
	if is_instance_valid(_prisoner): _prisoner.queue_free()
	_prisoner = _place_name("%s, prisoner" % who, Color("#ff9d86"), 44)
	_prisoner.reparent(n, false)
	_prisoner.position = Vector3(0, 4.6, 0)

var _playing := 0                ## shows running now; the field is put to rights once none is
var _step := 0                   ## the step of the show that began last
var _step_done := 0              ## and the last one that is over
var _open: Array[int] = []       ## the steps still running, a step shown inside another one after it
var _step_t := 0.0
signal _stepped
const STEP_MOST := 20.0          ## no step lasts this long unless something in it broke

## The rules say that a company is gone before they say what blow did it. Shown that way round there was nobody left to
## strike: the last blow was never seen, and whoever struck it stayed out on the line with his ring behind him on empty
## ground. So the blow comes first and the end of them after it. (The king's end is a scene of its own, and keeps its place)
func _blow_first(evs: Array) -> Array:
	var out: Array = []
	for e: Dictionary in evs:
		out.append(e)
		if e.e != "strike" or not e.get("killed", false): continue
		var u := b.unit_by_id(int(e.d))
		if u == null or u.king: continue
		for k in range(out.size() - 2, -1, -1):
			if out[k].e in ["break", "king_charge", "clash"]: break
			if out[k].e == "die" and int(out[k].id) == int(e.d):
				out.append(out[k])
				out.remove_at(k)
				break
	return out

func play(evs: Array) -> void:
	evs = _blow_first(evs)
	_playing += 1
	var i := 0
	while i < evs.size():
		if evs[i].e == "king_charge":
			# the charge and everything it does to them is one scene, up to where he pulls up
			var k := i
			while k < evs.size() and evs[k].e != "king_done": k += 1
			if general: await general.before(evs[i])
			_no_marks()
			feats.mount()
			await _show_step(KingCharge.play.bind(self, evs[i], evs.slice(i + 1, k + 1)))
			i = k + 1
			continue
		if evs[i].e == "break":
			# and so is an army breaking, with everyone who runs and what becomes of their general
			var k := BreakShow.reach(evs, i + 1)
			if general: general.clear()
			_clear_sel()                         # the company that broke them would keep its lit hexes and orders under the scene
			info_unit = null
			if prompts: prompts.close()
			field.clear_marks()
			_no_marks()
			var caught: UnitNode = null
			for x: Dictionary in evs.slice(i + 1, k): if x.e == "general" and x.fate == "taken": caught = nodes.get(int(x.id))
			await _show_step(BreakShow.play.bind(self, evs[i], evs.slice(i + 1, k)))
			if is_instance_valid(caught) and not caught.is_queued_for_deletion(): name_prisoner(caught, str(b.unit_by_id(caught.id).name))
			i = k
			continue
		var ashore := LandingView.span(evs, i) if landing else 0
		if ashore > 0:
			if general: await general.before(evs[i])
			await _show_step(landing.theirs.bind(evs.slice(i, i + ashore)))
			i += ashore
			continue
		var own := pieces.span(evs, i)
		if own > 0:
			if general: await general.before(evs[i])
			await _show_step(pieces.show.bind(evs.slice(i, i + own)))
			i += own
			continue
		# companies that march one after another (standing orders, an advancing line) march together
		var j := i
		while j < evs.size() and (evs[j].e == "move" or (evs[j].e == "face" and j > i)) and pieces.span(evs, j) == 0: j += 1
		var moves := evs.slice(i, j).filter(func(x): return x.e == "move")
		if moves.size() > 1:
			await _show_step(_play_together.bind(evs.slice(i, j)))
			i = j
			continue
		await _show_step(_play_one.bind(evs[i]))
		i += 1
	if _riding > 0.0:
		var t := _riding + 0.03
		_riding = 0.0
		await get_tree().create_timer(t).timeout
	_playing -= 1
	if _playing > 0: return          # a scene of its own is showing these; what's around them goes on
	_pull_back()
	if general: general.done()
	_sync()
	if _end_event.size():
		var won: bool = _end_event.win
		_end_event = {}
		await wait(0.6)
		while get_tree().paused: await get_tree().process_frame          # not underneath the menu, where he may be leaving
		if LastDay.due(self): await LastDay.play(self)
		if not is_inside_tree(): return
		while get_tree().paused: await get_tree().process_frame
		hud.all_over(won, b.mode == "war")
		finished.emit(won)

## one step of the show. If it breaks off half way it is passed over (_watch_step), and the turn goes on
func _show_step(what: Callable) -> void:
	_step += 1
	_step_t = 0.0
	var mine := _step
	_open.append(mine)
	var run := func() -> void:
		await what.call()
		_end_step(mine)
	run.call()
	while mine in _open: await _stepped

func _end_step(n: int) -> void:
	if not n in _open: return
	_open.erase(n)
	_step_done = maxi(n, _step_done)
	_step_t = 0.0
	_stepped.emit()

func _watch_step(delta: float) -> void:
	# somebody reading, or making up his mind, may take as long as he likes
	if _open.is_empty() or (hud and (hud.dialogue_open() or hud.modal)): return
	_step_t += delta
	if _step_t > STEP_MOST:
		push_warning("a step of the show never ended and was passed over")
		_end_step(_open.back())

func _play_together(group: Array) -> void:
	var mid := Vector3.ZERO
	var k := 0
	for e in group:
		if e.e == "move" and nodes.has(int(e.id)): mid += nodes[int(e.id)].position; k += 1
	if b.mode == "war":
		var new := group.filter(func(e: Dictionary) -> bool: return e.e == "move" and _news(e))
		if new.size(): await _follow(nodes[int(new[0].id)].position)
	elif k > 0 and b.phase != "player": await _follow(mid / k)
	var left := [0]
	for e in group:
		if e.e != "move": continue
		left[0] += 1
		var run := func():
			await _play_one(e, false)
			left[0] -= 1
		run.call()
		await wait(0.12)
	while left[0] > 0: await get_tree().process_frame
	for e in group:
		if e.e == "face": await _play_one(e)

## In War the view goes to a fight and to what hasn't been seen before, and lets everybody else march. This is the second:
## one of theirs that comes near any company or town of ours for the first time
var _met := {}
func _news(e: Dictionary) -> bool:
	var u := b.unit_by_id(int(e.id))
	if u == null or u.side != "B" or _met.has(u.id) or e.get("snap", false) or not nodes.has(u.id): return false
	var last: Array = e.path[-1]
	var c := b.map.hex_at(int(last[0]), int(last[1]))
	if not b.side_units("A").any(func(o: Unit) -> bool: return HexMap.dist(o, c) <= 4) \
		and not (b.scenario as War).state.towns.any(func(t: Dictionary) -> bool: return t.side == "A" and HexMap.dist((b.scenario as War).cell(t), c) <= 3): return false
	_met[u.id] = true
	return true

func _on_screen(p: Vector3) -> bool:
	if rig.cam.is_position_behind(p): return false
	var s := rig.cam.unproject_position(p)
	var r := get_viewport().get_visible_rect().grow(-60)
	return r.has_point(s)

## how a battle is first looked at: our line in the lower part of the screen, and over their heads the ground ahead with
## his army on it, him and his standard with it. The boat lies near an edge, and the spear is in it once it's thrown.
## Straight behind our line is the place for it, but often from a little to one side they all come nearer (the Beach would
## be half sea). `now`: be there at once
const VIEW_NEAR := 40.0          ## no nearer than this
const OPEN_FAR := 82.0           ## any higher and nobody can be told apart
## Trying every side it could be seen from takes longer than a picture lasts, so unless it's wanted `now` it is done over
## several, with the camera where it was until the answer is there. If the player takes hold of the view meanwhile it's his
func _open_view(now := false) -> void:
	if forks.here: forks.open_view(now); return
	var held := [rig._goal_target, rig._goal_dist, rig._goal_yaw]
	view_lines(now)
	var from := [rig._goal_target, rig._goal_dist, rig._goal_yaw]
	if not now: _aim_rig(held)
	var ours: Array[Vector3] = []
	for u in b.side_units("A"): if nodes.has(u.id): ours.append(nodes[u.id].position)
	if KingSpear.thrown(b): ours.append(field.cell_pos(KingSpear.cell(b)))
	elif royal.throwing and royal.pick: ours.append(field.cell_pos(royal.pick))        # where the button would throw it
	var theirs: Array[Vector3] = []
	for u in b.side_units("B"): if nodes.has(u.id) and not u.unseen and u.ai != "watch": theirs.append(nodes[u.id].position)
	if ours.is_empty() or theirs.is_empty(): _aim_rig(from); return
	var mid := _centre("A")
	theirs.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_squared_to(mid) < y.distance_squared_to(mid))
	var him: Array[Vector3] = []
	var g := general.general()
	if g and not g.unseen and nodes.has(g.id): him = [nodes[g.id].position, nodes[g.id].position + Vector3(0, 5.0, 0)]
	if halt.here: him = halt.in_view()
	var boat := pieces.first_view()
	var front := theirs.slice(0, FRONT)
	# all of it if that can be had cheaply, and else without some of what can be looked for later. The last is what it's worth
	var best := {}
	for want: Array in [[theirs, him, boat, 0.0], [front, him, boat, 12.0], [front, him, [], 12.0 + 20.0 * signi(boat.size())], [front, [], [], 50.0]]:
		var pts := ours.duplicate()
		for i in 3: pts.append_array(want[i])
		var got: Dictionary = await _best_view(pts, ours, front, him, from, (best.cost if best.size() else INF) - want[3], now)
		if not is_inside_tree(): return
		if got.size() and (best.is_empty() or got.cost + want[3] < best.cost): best = got; best.cost += want[3]
	if not now and [rig._goal_target, rig._goal_dist, rig._goal_yaw] != held: return
	_aim_rig([best.t, best.d, best.y] if best.size() else from)
	if best.is_empty(): return
	rig.clear_over(_centre("A"))
	if now: rig.snap()

func _aim_rig(at: Array) -> void: rig._goal_target = at[0]; rig._goal_dist = at[1]; rig._goal_yaw = at[2]

const FRONT := 4                 ## how many of his companies make up his front

## where a panel of words lies over the field just now, or will as soon as the field is the player's: what would break a plan
## he has named, or the lesson due at this moment. At the top on the left, beside the roll
func _words_at() -> Rect2:
	if hud.narrow or hud.auto: return Rect2()
	var x := 10.0
	if b.turn_started: x += maxf(48.0, hud.roll.get_global_rect().size.x if hud.roll and hud.roll.visible else 0.0) + 10.0
	x = maxf(x, hud.corner.end.x + 10.0)
	var at := Vector2(x, hud.under())
	if general and general.advising() and not drawing and not royal.throwing: return Rect2(at, Vector2(GeneralShow.NOTE + 20.0, 84.0).max(general._note.get_combined_minimum_size()))
	if prompts == null: return Rect2()
	if prompts.visible: return Rect2(at, prompts.size)
	var due := "draw" if drawing or not b.turn_started and not royal.throwing else "spear" if royal.throwing else "select" if b.turn <= 1 else ""
	return Rect2(at, Vector2(400.0, 122.0)) if due != "" and prompts.due(due) else Rect2()

## every part of the screen a company can't be seen under
func _panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var w := _words_at()
	if w.has_area(): out.append(w.grow(6.0))
	if hud.corner.has_area(): out.append(hud.corner.grow(6.0))
	if royal.throwing:
		var vs := get_viewport().get_visible_rect().size
		out.append(Rect2(vs.x - 270.0, vs.y - 196.0, 270.0, 196.0))       # the button, and what the hex is worth over it
	return out

## a man and the standard over him, against those panels
func _covered(at: Array[Vector2], panels: Array[Rect2]) -> int:
	var n := 0
	for p in at: if panels.any(func(r: Rect2) -> bool: return r.grow_individual(34.0, 12.0, 34.0, 30.0).has_point(p)): n += 1
	return n

## the parts of the screen a view can be fitted into: all of it, or what is left beside or under the words
func _rooms(foot := 100.0) -> Array[Rect2]:
	var vs := get_viewport().get_visible_rect().size
	var top := hud.under() + 34.0
	if hud.narrow: return [Rect2(20, top, vs.x - 40, vs.y - top - 230.0)]
	var all := Rect2(vs.x * 0.09, top, vs.x * 0.86, vs.y - top - foot)
	var out: Array[Rect2] = [all]
	var w := _words_at()
	if hud.corner.has_area(): w = w.merge(hud.corner) if w.has_area() else hud.corner
	if w.has_area():
		var y := w.end.y + 34.0
		var x := w.end.x + 40.0
		out.append(Rect2(all.position.x, y, all.size.x, all.end.y - y))
		out.append(Rect2(x, all.position.y, all.end.x - x, all.size.y))
	return out

## the best view that has all of `pts` in it with ours below theirs: near, not turned far, nothing in the way and nobody
## under a panel. {t, d, y, cost}, or {}. `from`: the view behind our line {target, dist, yaw} it turns away from, `least`:
## what the best so far costs, so sides that can't beat it aren't tried. The camera's goal is as it was afterwards, and
## whenever this lets a picture be drawn (never with `now`)
func _best_view(pts: Array[Vector3], ours: Array[Vector3], theirs: Array, him: Array[Vector3], from: Array, least: float, now: bool) -> Dictionary:
	var vs := get_viewport().get_visible_rect().size
	var rooms := _rooms(190.0 if royal.throwing else 100.0)
	var panels := _panels()
	var best := {}
	for step: int in [0, -1, 1, -2, 2, -3, 3, -4, 4, -5, 5]:
		var yaw: float = from[2] + step * deg_to_rad(12.0)
		var hidden := absf(step) * 2.0
		for p in ours: hidden += _hides(p, yaw)
		for room in rooms:
			if VIEW_NEAR * 0.7 + hidden >= least: break
			if not now:
				await _breathe()
				if not is_inside_tree(): return {}
			var was := [rig._goal_target, rig._goal_dist, rig._goal_yaw]
			rig._goal_yaw = yaw
			var fits := rig.fit(pts, room, VIEW_NEAR, OPEN_FAR, (least - hidden) / 0.7)
			var got := {"t": rig._goal_target, "d": rig._goal_dist, "y": yaw}
			var at: Array[Vector2] = []
			if fits: at = rig.seen_from_goal(ours + (theirs if him.is_empty() else theirs + him))
			_aim_rig(was)
			if not fits: continue
			var low := 0.0
			for i in ours.size(): low += at[i].y / ours.size()
			var high := 0.0
			for i in range(ours.size(), at.size()): high += at[i].y / (at.size() - ours.size())
			if low < high: break
			var hid := _covered(at, panels)
			var cost: float = got.d * 0.7 + hidden + hid * 9.0
			cost += maxf(0.0, 0.18 - (low - high) / vs.y) * 120.0
			if cost < least: least = cost; best = got; best.cost = cost
			if hid == 0: break           # the whole screen will do, so there's no need to crowd them into a part of it
	return best

## bring all of these into the picture from the side it is seen from now, clear of the panels, no further off than it takes
func show_all(pts: Array[Vector3], near := 34.0, foot := 150.0) -> void:
	if pts.is_empty() or hud == null: return
	var whole_men := pts.duplicate()
	for p in pts: whole_men.append(p + Vector3(0, 3.4, 0))      # their heads and the bar over them, too
	var panels := _panels()
	var yaw := rig._goal_yaw
	var best := []
	var least := INF
	for room in _rooms(foot):
		rig._goal_yaw = yaw
		var whole := rig.fit(whole_men, room, near, OPEN_FAR + 20.0)
		var cost := rig._goal_dist + _covered(rig.seen_from_goal(pts), panels) * 14.0 + (0.0 if whole else 60.0)
		if cost < least: least = cost; best = [rig._goal_target, rig._goal_dist]
	rig._goal_target = best[0]; rig._goal_dist = best[1]

## the thick of it: the company of ours with most of the fight round it, with everybody of both sides who is in that fight.
## Menon is in it if he's near. Empty while the armies are still apart
func _thick(hero: Vector3) -> Array[Vector3]:
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return nodes.has(u.id) and not u.unseen and not u.routed and not (Tablet.on(b) and Tablet.idle(b, u)))
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return nodes.has(u.id) and not u.routed and foes.any(func(o: Unit) -> bool: return HexMap.dist(u, o) <= CLASH))
	var best: Unit = null
	var most := 0.0
	for u: Unit in ours:
		var n: float = -nodes[u.id].position.distance_to(hero) / (HexMap.HW * 6.0)
		for o: Unit in ours: if HexMap.dist(u, o) <= THICK: n += 1.0
		if best == null or n > most: best = u; most = n
	var out: Array[Vector3] = []
	if best == null: return out
	for u: Unit in ours: if HexMap.dist(best, u) <= THICK: out.append(nodes[u.id].position)
	# one company skirmishing on its own, with the army and Menon somewhere else, isn't the fight
	if out.size() < 2 and hero.distance_to(nodes[best.id].position) > HexMap.HW * 6.0: return [] as Array[Vector3]
	for o: Unit in foes: if HexMap.dist(best, o) <= THICK and ours.any(func(u: Unit) -> bool: return HexMap.dist(u, o) <= CLASH): out.append(nodes[o.id].position)
	if hero.distance_to(nodes[best.id].position) < HexMap.HW * 6.0: out.append(hero)
	return out
const CLASH := 2         ## hexes between two companies who are as good as fighting
const THICK := 4         ## and how far one fight reaches

## one of our turns begins. Once the armies have met it opens on the fight, as he had it if the fight is in the picture
## already. Before that it looks to Menon
func _turn_view(hero: Vector3) -> void:
	if b.mode != "war" and not hud.narrow:
		var thick := _thick(hero)
		if thick.size():
			if rig._goal_dist > OPEN_FAR or not _well_seen(thick): show_all(thick, clampf(rig._goal_dist, 34.0, 60.0))
			return
	_hero_view(hero)

## where the view is going, is every one of these well inside it and clear of the panels?
func _well_seen(pts: Array[Vector3]) -> bool:
	var vs := get_viewport().get_visible_rect().size
	var room := Rect2(vs.x * 0.09, hud.under() + 20.0, vs.x * 0.86, vs.y - hud.under() - 120.0)
	var at := rig.seen_from_goal(pts)
	return at.all(func(p: Vector2) -> bool: return room.has_point(p)) and _covered(at, _panels()) == 0

## look to Menon, and see that neither he nor the front of either army is under the words at the top
func _hero_view(hero: Vector3) -> void:
	# where the view is going counts, and not where it is: it may still be on its way back from the last blow
	var vs := get_viewport().get_visible_rect().size
	# (in War the top of the picture is the far end of the steep view, where a general stands small among the names)
	var top := hud.under() + (80.0 if b.mode == "war" else 0.0)
	if not Rect2(60, top, vs.x - 120, vs.y * 0.8 - top).has_point(rig.seen_from_goal([hero] as Array[Vector3])[0]): rig.look_at_point(hero)
	if hud.narrow or hud.auto: return
	var words := _words_at()
	if not words.has_area(): return
	var near: Array[Vector3] = [hero]
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return nodes.has(u.id) and not u.unseen and not u.routed)
	foes.sort_custom(func(x: Unit, y: Unit) -> bool: return nodes[x.id].position.distance_squared_to(hero) < nodes[y.id].position.distance_squared_to(hero))
	for u: Unit in foes.slice(0, FRONT): if nodes[u.id].position.distance_to(hero) < HexMap.HW * 9.0: near.append(nodes[u.id].position)
	for u in b.side_units("A"): if nodes.has(u.id) and nodes[u.id].position.distance_to(hero) < HexMap.HW * 4.0: near.append(nodes[u.id].position)
	if _covered(rig.seen_from_goal(near), [words.grow(6.0)]) > 0: show_all(near, clampf(rig._goal_dist, 34.0, 60.0))

## the talk after a win: Menon and whoever is round him, over the panel with the words in it
func after_view() -> void:
	var h := b.hero_of("A")
	if h == null or not nodes.has(h.id) or hud.auto or forks.here: return
	var at: Vector3 = nodes[h.id].position
	var near: Array[Vector3] = [at]
	for u in b.side_units("A"): if nodes.has(u.id) and u != h and nodes[u.id].position.distance_to(at) < HexMap.HW * 3.5: near.append(nodes[u.id].position)
	show_all(near, 24.0, 230.0)

## what it would cost to look at a company from there: trees in the next hex hide half of it, and a wall or a roof all of it
func _hides(p: Vector3, yaw: float) -> float:
	var back := Vector3(sin(yaw), 0, cos(yaw)) * HexMap.HW
	var here := field.cell_at_world(p.x, p.z)
	var next := field.cell_at_world(p.x + back.x, p.z + back.z)
	if next and next.t in ["temple", "town", "wall", "gate", "fort"]: return 7.0
	for c in b.map.within(here, 3) if here else []:
		if c.big != "" and (field.cell_pos(c) - p).normalized().dot(back.normalized()) > 0.6: return 7.0
	return 2.5 if next and next.t == "forest" else 0.0

## is it well inside the picture, and not under one of the panels?
func _in_view(p: Vector3) -> bool:
	if not _on_screen(p): return false
	var s := rig.cam.unproject_position(p)
	if s.y < 110.0: return false
	for c: Control in [hud.ord, hud.card, hud.roll, hud.forecast]:
		if c and c.is_visible_in_tree() and c.get_global_rect().grow(36.0).has_point(s): return false
	return rig.dist < 62.0

## a company is chosen from a list or a key: the view goes to it only when it can't be seen well from here
func _bring_in(p: Vector3) -> void:
	if b.mode == "war":
		# how near he looks is his own business
		if not _on_screen(p) or _under_panels().any(func(r: Rect2) -> bool: return r.has_point(rig.cam.unproject_position(p))): rig.look_at_point(p)
		return
	if not _in_view(p): rig.look_at_point(p, minf(rig._goal_dist, 46.0))

## `tall`: how much of what stands there has to be in the picture with it
func _follow(p: Vector3, tall := 0.0) -> void:
	if not _on_screen(p) or tall > 0.0 and not _on_screen(p + Vector3(0, tall, 0)):
		rig.look_at_point(p)
		await wait(0.35)

## melee is shown close, from the side, low over the ground; the view returns once the blows are done
var _saved_view := {}

## a fight that is gone down to even when he has set things to go faster: a general or a king in it, or somebody who won't get up again
func _worth_a_look(a: Unit, d: Unit) -> bool:
	for u: Unit in [a, d]: if u == null or u.hero or u.king or u.boss != "" or not u.alive(): return true
	return false

func _close_in(pa: Vector3, pd: Vector3) -> void:
	if _saved_view.is_empty():
		_saved_view = {"t": rig._goal_target, "d": rig._goal_dist, "y": rig._goal_yaw}
	_no_marks()
	hud.clear_for_fight(true)
	var v := pd - pa
	var side := atan2(v.x, v.z) + PI * 0.5
	if absf(wrapf(side - rig._goal_yaw, -PI, PI)) > PI * 0.5: side += PI
	if b.mode == "war" and _houses_before((pa + pd) * 0.5, side + 0.35) > _houses_before((pa + pd) * 0.5, side + PI + 0.35): side += PI
	rig._goal_yaw = rig._goal_yaw + wrapf(side + 0.35 - rig._goal_yaw, -PI, PI)
	rig.look_at_point((pa + pd) * 0.5 + Vector3(0, 0.4, 0), 12.5)
	await wait(0.55)

## militia who come out of a walled town: from close by there would be nothing but wall in the picture
func _from_the_walls(u: Unit) -> bool:
	if b.mode != "war" or u == null or u.side != "N": return false
	var w := b.scenario as War
	var t := w.town_at(b.hex_of(u))
	return t.size() > 0 and War._i(w.bld(t).get("walls", 0)) > 0

## how many towns stand between a fight and a camera on this side of it. One the fight is in is in the picture either way
func _houses_before(at: Vector3, yaw: float) -> int:
	var to := Vector2(sin(yaw), cos(yaw))
	var n := 0
	for t: Dictionary in (b.scenario as War).state.towns:
		var c := field.cell_pos(b.map.cells[War._i(t.i)]) - at
		var by := Vector2(c.x, c.z)
		if by.dot(to) > HexMap.HR * 0.7 and by.dot(to) < 13.0 and absf(by.cross(to)) < HexMap.HW: n += 1
	return n

## the danger marks are for deciding with. No scene has them in it; the next refresh puts them back
func _no_marks() -> void:
	for l in _badges: if is_instance_valid(l): l.visible = false
	if _arcs: _arcs.visible = false
	field.clear_marks("threat")
	if wing: wing.hide_lines()

func _pull_back() -> void:
	hud.clear_for_fight(false)
	if _saved_view.is_empty(): return
	rig._goal_target = _saved_view.t
	rig._goal_dist = _saved_view.d
	rig._goal_yaw = _saved_view.y
	_saved_view = {}

var last_at := Vector3.INF       ## where the last blow fell or the last town changed hands (LastDay)

func _play_one(e: Dictionary, follow := true) -> void:
	if e.e == "strike" and nodes.has(int(e.d)): last_at = nodes[int(e.d)].position
	elif e.e in ["town", "break"] and int(e.get("i", e.get("at", -1))) >= 0: last_at = field.cell_pos(b.map.cells[int(e.get("i", e.get("at", -1)))])
	if once and await once.play(e): return
	if falls and await falls.play(e): return
	if counsel and await counsel.play(e): return
	if reign and await reign.play(e): return
	if fields and await fields.play(e): return
	if not _saved_view.is_empty() and not (e.e in ["strike", "hurt", "die", "rout", "level", "rank", "chron", "text", "cell_text", "face", "heal", "ground", "army", "ledger", "foe_mom", "word", "look", "leaf", "bone"]):
		_pull_back()
		await wait(0.3)
	if b.mode == "war":
		WarSound.heard(self, e)
		if e.e != "banner": _sailed = false
	if general:
		await general.before(e)
		if e.e in GeneralShow.EVENTS: await general.play(e); return
	if wing and e.e in WingShow.EVENTS: await wing.play(e); return
	match e.e:
		"sail":
			var had := nodes.has(int(e.id))
			if had:
				await _follow(nodes[int(e.id)].position)
				Audio.sfx("horn", nodes[int(e.id)].position)
				_lift(int(e.id))
			sea.show_ships(b.scenario as War, 1.2 / spd)
			var sp := sea.ship_pos(int(e.id))
			if sp != Vector3.INF:
				if not had: await _follow(sp)
				if e.get("storm", false): _pop(sp + Vector3(0, 5, 0), "Storm", UIKit.RED, 1.2)
			await wait(0.7)
		"ashore":
			var at := field.cell_pos(b.map.hex_at(int(e.q), int(e.r)))
			await _follow(at)
			sea.show_ships(b.scenario as War, 0.6 / spd)
			_spawn(e, true)
			Audio.sfx("march", at)
			_pop(at + Vector3(0, 4.6, 0), "Ashore", UIKit.GOLD if e.side == "A" else UIKit.RED, 1.1)
			await wait(0.6)
		"spawn":
			_spawn(e, true)
			await wait(0.2)
		"move":
			var n: UnitNode = nodes.get(int(e.id))
			if not n: return
			var path: Array = e.path
			var last: Array = path[path.size() - 1]
			var dest := field.cell_pos(b.map.hex_at(int(last[0]), int(last[1])))
			if e.get("snap", false) or path.size() < 2:
				n.position = dest
				n.set_facing(int(e.facing), true)
				return
			var u := b.unit_by_id(int(e.id))
			if b.mode == "war" and _computer:
				if follow and _news(e): await _follow(n.position)
				follow = false
				# a march nobody is looking at is over at once
				if not _on_screen(n.position) and not _on_screen(dest):
					n.position = dest
					n.set_facing(int(e.facing), true)
					return
			if follow and u and u.side != "A": await _follow(n.position)
			# real men cover a hex (4.5 m) at a run; horses faster
			var pace := 10.0 if n.info.mounted else 6.6
			n.pace = spd
			n.march(pace)
			var steps: AudioStreamPlayer3D = null
			if not preview:
				if n.info.mounted: Audio.sfx("gallop", n.position)
				else: steps = Audio.loop_at("march", n)
			# one line through the middle of every hex, bends rounded off, walked without a stop
			var road := Curve3D.new()
			road.bake_interval = 0.4
			road.up_vector_enabled = false
			var at: Array[Vector3] = [n.position]
			for i in range(1, path.size()):
				var next := field.cell_pos(b.map.hex_at(int(path[i][0]), int(path[i][1])))
				if next.distance_to(at[-1]) > 0.05: at.append(next)
			if at.size() < 2: at.append(dest)
			for i in at.size():
				var h := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]) / 6.0
				road.add_point(at[i], -h, h)
			var whole := road.get_baked_length()
			var gone := 0.0
			var t := 0.0
			while gone < whole - 0.02 and is_instance_valid(n):
				await get_tree().process_frame
				# a company can leave the field, or the player the battle, while it marches
				if not is_instance_valid(n): break
				var dt := get_process_delta_time() * spd
				t += dt
				n.pace = spd
				# into their stride, and easing up at the end
				gone = minf(whole, gone + pace * dt * clampf(minf(0.35 + t * 2.4, 0.3 + (whole - gone) * 0.45), 0.0, 1.0))
				var here := road.sample_baked(gone, true)
				var ahead := road.sample_baked(minf(whole, gone + 0.7), true) - road.sample_baked(maxf(0.0, gone - 0.3), true)
				n.position = here
				if Vector2(ahead.x, ahead.z).length() > 0.05:
					n.body.rotation.y = lerp_angle(n.body.rotation.y, atan2(ahead.x, ahead.z) + PI, 1.0 - exp(-9.0 * dt))
				if follow and u and u.side == "A" and rig.dist < 60.0 and not _on_screen(here): rig.look_at_point(here)
			if not is_instance_valid(n): Audio.stop_loop(steps); return
			n.position = dest
			n.march(0.0)
			Audio.stop_loop(steps)
			n.set_facing(int(e.facing))
		"face":
			var n: UnitNode = nodes.get(int(e.id))
			if n: n.set_facing(int(e.facing))
		"ground":
			# the beaten men fall back and form again, or the winners walk into the space
			var n: UnitNode = nodes.get(int(e.id))
			if not n: return
			var to := field.cell_pos(b.map.hex_at(int(e.q), int(e.r)))
			n.pace = spd
			n.shift(to, 0.5 / spd, bool(e.back))
			if e.back: _pop(to + Vector3(0, 4.4, 0), "Driven back", Color("#ffb070"), 0.9)
			Audio.sfx("march", to, -4.0)
			await wait(0.7)
		"clash":
			var a: UnitNode = nodes.get(int(e.a))
			var d: UnitNode = nodes.get(int(e.d))
			if a and d:
				var u := b.unit_by_id(int(e.a))
				_turn_late = false
				if not e.ranged:
					# they run together while the camera comes down to them
					a.pace = spd; d.pace = spd
					_turn_late = Melee.meet(a, d, 0.5)
				if not e.ranged and (spd < 1.5 or spd < 3.5 and _worth_a_look(u, b.unit_by_id(int(e.d)))) and not preview and not _hurried and not _from_the_walls(u):
					await _close_in(a.position, d.position)
				elif not e.ranged:
					await _follow(d.position)
					await wait(0.45)
				else:
					await _follow(d.position)
					await wait(0.15)
		"strike":
			var a: UnitNode = nodes.get(int(e.a))
			var d: UnitNode = nodes.get(int(e.d))
			if not a or not d:
				if a: _settle_later(a, 0.4)
				return
			if e.ranged and a.kit == "engine":
				a.anim_attack(true)
				await _stone(a, d)
			elif e.ranged:
				a.anim_attack(true)
				if not a.men.is_empty(): await wait(0.45)
				Audio.sfx("bow" if a.kit == "archer" else "throw", a.position)
				await _shoot(a, d, bool(e.get("fire", false)))
				Audio.sfx("thud" if a.kit == "slinger" else "body", d.position, -3.0)
				_impact(d.position, 0.6, false)
			else:
				a.anim_attack(false)
				if a.fighting: await wait(0.22)
				else: await _lunge(a, d)
				Audio.sfx("critHit" if e.crit else "clash", d.position)
				_impact((a.position * 0.35 + d.position * 0.65), 1.6 if e.crit else 1.0)
				if randf() < 0.65: Audio.sfx("shield", d.position, -2.0)
				Audio.sfx("body", d.position, -4.0)
			if e.crit:
				Audio.sfx("crit", d.position, -3.0)
				_slowmo(0.35, 0.45)
			if int(e.flank) > 0: Audio.sfx("rear" if int(e.flank) == 2 else "flank", d.position)
			d.anim_hurt()
			_settle_later(a, 1.4)
			_settle_later(d, 1.0)
			var col := UIKit.CREAM
			var txt := "-%d" % int(e.dmg)
			if e.crit: txt = "Critical! -%d" % int(e.dmg); col = UIKit.GOLD
			_pop(d.position + Vector3(0, 3.2, 0), txt, col, 1.3 if e.crit else 1.0)
			if int(e.flank) == 1: _pop(d.position + Vector3(0, 4.4, 0), "Flank", Color("#ffb070"), 0.8)
			if int(e.flank) == 2: _pop(d.position + Vector3(0, 4.4, 0), "From the rear", Color("#ff8060"), 0.8)
			var was_hp := d.hp
			_spare(d)
			d.set_hp(float(e.hp))
			if not e.ranged and a.fighting:
				if _turn_late and float(e.hp) > 0: Melee.answer(a, d, 0.45)
				_turn_late = false
				# the harder the blow the more ground they give
				var push := d.position - a.position
				push.y = 0
				push = push.normalized() * clampf((was_hp - float(e.hp)) / d.maxhp * 1.6, 0.1, 0.7)
				a.give(push); d.give(push)
				# the fight goes on for a moment after the first blow
				var mid := (a.position + d.position) * 0.5
				for k in 3:
					get_tree().create_timer((0.18 + 0.2 * k + randf() * 0.08) / spd).timeout.connect(func():
						Audio.sfx(["clash", "shield", "body"][k], mid, -7.0)
						_impact(mid + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 0.4, k < 2))
				await wait(0.75 if spd < 1.5 and not _hurried else 0.4)
			else:
				_shake(d)
				await wait(0.35)
		"hurt":
			var n: UnitNode = nodes.get(int(e.id))
			if not n or feats.felt(e): return
			_pop(n.position + Vector3(0, 3.2, 0), "-%d" % int(e.dmg), Color("#ff9060"))
			_spare(n)
			n.set_hp(float(e.hp))
			_shake(n)
			await wait(0.25)
		"heal":
			var n: UnitNode = nodes.get(int(e.id))
			if not n: return
			n.set_hp(float(e.hp))
			# men who got their breath back come and stand in line again: a small number, and nobody waits for it
			if e.has("why"): _pop(n.position + Vector3(0, 3.2, 0), "+%d" % int(e.v), Color(UIKit.GREEN, 0.85), 0.62); return
			_pop(n.position + Vector3(0, 3.2, 0), "+%d" % int(e.v), UIKit.GREEN)
			await wait(0.15)
		"rout":
			var n: UnitNode = nodes.get(int(e.id))
			if n: n.set_routed(true); _pop(n.position + Vector3(0, 4.2, 0), "Routed!", UIKit.RED, 1.1); Audio.sfx("rear", n.position, -4.0)
			await wait(0.3)
		"place":
			# drawing up the line: the company runs to its new ground
			var n: UnitNode = nodes.get(int(e.id))
			var u := b.unit_by_id(int(e.id))
			if not n or not u: return
			var to := field.cell_pos(b.hex_of(u))
			var t := clampf(n.position.distance_to(to) / 16.0, 0.25, 0.8) / spd
			n.anim_move(true, 9.0)
			_ride_over(n, to, t)
		"rally":
			var n: UnitNode = nodes.get(int(e.id))
			if n: Audio.sfx("horn", n.position, -4.0); n.set_routed(false); n.anim_cheer(); _settle_later(n, 1.2); _pop(n.position + Vector3(0, 4.2, 0), "Rallied", UIKit.GREEN)
		"die":
			var n: UnitNode = nodes.get(int(e.id))
			if not n: return
			if b.mode == "war" and n.info.side == "A" and not n.info.hero and general and not hud.auto:
				general.herald("We've lost the %s" % str(n.info.name).trim_prefix("The ").trim_prefix("the "))
			if n.info.get("king", false) and b.king.get("how", "") == "eighth":
				# the Companions keep him in the saddle and take him off the field: nobody is seen to fall
				_lift(int(e.id))
				return
			nodes.erase(int(e.id))
			if not n.men.is_empty():
				# the last men fall where they stand; the ring and bar fade
				n.fall_all()
				var tw := create_tween()
				tw.tween_property(n.ring, "transparency", 1.0, 0.8 / spd)
				tw.parallel().tween_property(n.bar_bg, "transparency", 1.0, 0.5 / spd)
				tw.parallel().tween_property(n.bar_fill, "transparency", 1.0, 0.5 / spd)
				tw.tween_callback(n.go_when_landed)
				await wait(0.6)
				return
			n.set_hp(0)
			var tw := create_tween()
			tw.tween_interval(0.4 / spd)
			tw.tween_property(n, "position:y", n.position.y - 2.5, 0.7 / spd)
			tw.tween_callback(n.queue_free)
			await wait(0.5)
		"leave":
			# a wing marches off the west edge of the field and is gone
			var west := field.cell_pos(b.map.at(0, 0)) - field.cell_pos(b.map.at(1, 0))
			var tw: Tween = null
			for id in e.ids:
				var n: UnitNode = nodes.get(int(id))
				if not n: continue
				nodes.erase(int(id))
				n.anim_move(true, HexMap.HW / 0.4)
				var to := n.position + west.normalized() * (n.position.distance_to(field.cell_pos(b.map.at(0, b.hex_of(b.unit_by_id(int(id))).row))) + HexMap.HW * 6.0)
				n.body.rotation.y = atan2(west.x, west.z) + PI
				tw = create_tween()
				tw.tween_property(n, "position", to, 1.8 / spd).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.parallel().tween_property(n.ring, "transparency", 1.0, 1.0 / spd)
				tw.tween_callback(n.queue_free)
			if tw: await tw.finished
		"level":
			var n: UnitNode = nodes.get(int(e.id))
			if n: Audio.sfx("level"); n.anim_cheer(); _settle_later(n, 1.2); _pop(n.position + Vector3(0, 4.6, 0), "Level %d" % int(e.lvl), UIKit.GOLD, 1.1)
		"rank":
			if b.mode == "war" and str(b.scenario.state.get("lead", "")) != "": return
			hud.banner("%s is now %s" % [b.hero_name, e.rank], "", "gold")
			await wait(1.2)
		"scheme":
			if square: await square.told(e)
		"throw":
			if square: await square.thrown(e)
		"sails":
			if e.what == "land": await landing.seen_off()
			else: await sea.sighted(int(e.i), b.scenario as War)
			_sailed = true
		"town":
			_war_dress(int(e.i))
			if landing: landing.grow(int(e.i))
			if war_ui: war_ui.refresh()
		"found":
			var c: Cell = b.map.cells[int(e.i)]
			Structures.found_houses(field, c)
			_war_dress(int(e.i))
			Audio.sfx("level", field.cell_pos(c))
			_pop(field.cell_pos(c) + Vector3(0, 4, 0), c.name, UIKit.GOLD, 1.2)
			await wait(0.4)
		"turncoat":
			# the militia swears the oath and takes your colours
			var u := b.unit_by_id(int(e.id))
			var n: UnitNode = nodes.get(int(e.id))
			if u and n:
				for m in n.men:
					crowd.remove(int(m.h))
					if m.has("hh"): crowd.remove(int(m.hh))
				n.men.clear()
				nodes.erase(u.id)
				n.queue_free()
				_spawn(b.unit_view(u), true)
				await wait(0.3)
		"treasury":
			if war_ui: war_ui.refresh()
		"weather": if not preview and field.wx != str(e.k): field.turn_weather(str(e.k))
		"last_company": hud.banner(str(e.text).get_slice(". ", 0) if e.side == "A" or not WarPanel.lasts(b.scenario as War) else WarPanel.brief(b.scenario as War), str(e.text).get_slice(". ", 1), "red" if e.side == "A" else "gold")
		"shout":
			var n: UnitNode = nodes.get(int(e.id))
			if n and not preview:
				if general: general.say(int(e.id), e.face, e.n, e.text)
				await wait(0.5)
		"captain":
			hud.banner("%s is dead" % e.n, "Captain of %s" % e.of, "red")
			Audio.sfx("rear", Vector3.INF, -4.0)
			await wait(1.4)
		"text":
			var n: UnitNode = nodes.get(int(e.id))
			if not n: return
			var col: Color = {"crit": UIKit.GOLD, "warn": Color("#ffb070"), "heal": UIKit.GREEN}.get(e.kind, UIKit.CREAM)
			_pop(n.position + Vector3(0, 4.6, 0), e.text, col, 0.9)
			await wait(0.3)
		"cell_text":
			var c: Cell = b.map.cells[int(e.i)]
			_pop(field.cell_pos(c) + Vector3(0, 2.5, 0), e.text, UIKit.CREAM, 0.9)
		"command":
			var c: Cell = b.map.cells[int(e.i)]
			var hn: UnitNode = nodes.get(int(e.id))
			Audio.sfx("horn")
			if hn: hn.anim_cheer(); _settle_later(hn, 1.2)
			if DB.skill(e.k).tgt == "" and hn: _ripple(hn.position, (float(e.r) + 0.5) * HexMap.HW)
			else:
				await _follow(field.cell_pos(c))
				_ripple(field.cell_pos(c), HexMap.HW * 0.6)
			hud.banner(DB.skill(e.k).n, "", "gold")
			hud.set_top(b, b.scenario.objective() if b.scenario else "")
			await wait(0.55)
		"sky":
			var at := field.cell_pos(b.map.cells[int(e.i)])
			await _follow(at)
			Audio.sfx("bow")
			for id in e.from: if nodes.has(int(id)): nodes[int(id)].anim_attack(true)
			await wait(0.4)
			await _arrow_rain(at)
		"banner":
			if e.get("dawn", false) and not hud.auto:
				# what happened before our turn is told once the turn has been called, unless the view has just gone to look at it
				_dawn.append(e)
				if not _sailed: return
				_dawn = []
				hud.banner(e.text, e.get("sub", ""), e.get("kind", ""))
				await wait(1.5)
				return
			if b.mode == "war" and b.phase != "player": await _let_finish(5.0)      # his turn can wait while a man finishes
			hud.banner(e.text, e.get("sub", ""), e.get("kind", ""))
			await wait(1.1)
		"say":
			await say(e.lines)
		"spear":
			await royal.show_event(e)
		"king_out":
			_no_marks()
			feats.mount()
			await royal.show_out(e)
		"king_dead":
			_no_marks()
			feats.mount()
			await royal.show_death(e)
		"turn":
			_clear_sel()
			hud.set_top(b, b.scenario.objective() if b.scenario else "")
			if not preview:
				Audio.sfx("turn")
				Audio.music("orders" if e.side == "A" else "carthage" if not forks.here and not reader.here and not vow.here and not halt.here else "war")
			# the dead of War are cleared twice as fast: a heap of them on the road would pass for a company
			if crowd and (e.side == "A" or b.mode == "war"): crowd.thin_dead()
			if b.mode == "war": Fx.of(self).gather()
			if e.side == "A":
				Art.tell("turn", b.turn)
				if landing: landing.come_on()
				var news := {}
				var sky := ""
				if b.mode == "war":
					await _let_finish(5.0)
					news = morning(_dawn)
					for x: Dictionary in _dawn: if x.get("what", "") == "weather": sky = str(x.text)
					_dawn = []
				hud.banner("Turn %d" % int(e.n), "Your orders" if sky == "" else sky, "gold")
				if news.size():
					await wait(1.4)
					hud.banner(news.text, news.get("sub", ""), news.get("kind", ""))
					await wait(0.5)
				if _sent.size(): _envoys_back()
				var hero := b.hero_of("A")
				if b.turn == 1 and b.mode != "war" and not hud.auto:
					await general.first_sight()
					rig.ease_k = 2.6
					await _open_view()
					await wait(0.9)
					rig.ease_k = 8.0
				elif forks.here and not hud.auto: forks.turn_view()
				elif hero and nodes.has(hero.id): _turn_view(nodes[hero.id].position)
			else:
				if b.mode == "war": await _let_finish(2.5)
				hud.banner(e.get("name", "The enemy moves"), "", "red")
			await wait(1.0)
		"quarter":
			for q in b.scenario.state.get("quarters", []): if int(q.i) == int(e.i): _quarter_dress(q)
			hud.set_top(b, b.scenario.objective())
			Audio.sfx("level", field.cell_pos(b.map.cells[int(e.i)]))
			await wait(0.4)
		"fleet":
			fleet.arrive(b.scenario.ships(), 6.0 / spd)
		"fire":
			field.set_fire(b.map.cells[int(e.i)], int(e.fire))
		"gate":
			var c: Cell = b.map.cells[int(e.i)]
			if feats.opens(e) or await forks.hacked(e): return
			Audio.sfx("collapse" if e.broken else "thud", field.cell_pos(c))
			Structures.set_gate_state(field, c)
			_pop(field.cell_pos(c) + Vector3(0, 3, 0), "Gate broken" if e.broken else "Gate %d" % int(e.hp), UIKit.GOLD)
			await wait(0.3)
		"chron":
			hud.chron_add(b.turn, e.txt, e.cls)
		"focus":
			var n: UnitNode = nodes.get(int(e.id))
			if n:
				rig.look_at_point(n.position)
				await wait(0.5)
		"boss_phase":
			var n: UnitNode = nodes.get(int(e.id))
			if n: _pop(n.position + Vector3(0, 5, 0), "Phase %d" % int(e.ph), UIKit.RED, 1.2)
			await wait(0.4)
		"camp":
			if camps: await camps.taken(e)
		"general": await BreakShow.general(self, e)
		"caught": await PursuitView.caught(self, e)
		"pursuit": await PursuitView.event(self, e)
		"climb", "volley", "bolt", "leap":
			if e.e == "bolt": _did(["bolting"])
			await PieceShow.play(self, e)
		"boat", "drill", "wagon", "lanes": await pieces.show([e])
		"ring": await forks.play(e)
		"tablet", "reserve", "brace": await reader.play(e)
		"vow": await vow.play(e)
		"halt": await halt.play(e)
		"end":
			_end_event = e

## a ring of gold running out over the ground: the general's voice carrying
func _ripple(p: Vector3, r: float) -> void:
	Fx.burst(self, p, "command", r)

## Dark Sky: a few hundred arrows coming down on one hex and the ground round it
func _arrow_rain(at: Vector3) -> void:
	Fx.burst(self, at, "arrows", HexMap.HW * 1.4)
	await wait(0.6)
	Audio.sfx("body", at)
	_impact(at, 1.4, false)
	await wait(0.5)

## the king is struck down, but not killed: enough of the Companions keep the saddle to get him away
func _spare(n: UnitNode) -> void:
	if n.info.get("king", false) and b.king.get("out", false): n.spared = 5

func _bob(n: UnitNode, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(n.body, "position:y", 0.25, t / 2)
	tw.tween_property(n.body, "position:y", 0.0, t / 2)

func _settle_later(n: UnitNode, t: float) -> void:
	# a later blow puts it off, so nobody walks away in the middle of a fight
	var k := int(n.get_meta("settle", 0)) + 1
	n.set_meta("settle", k)
	n.set_meta("due", k)       # somebody will see to it (_sync), unless a scene has taken them over since
	# by id, not by node: the screen can close before the men are back in their places
	var id := n.get_instance_id()
	get_tree().create_timer(t / spd).timeout.connect(func():
		var m := instance_from_id(id) as UnitNode
		if m and int(m.get_meta("settle")) == k: m.set_meta("due", -1); m.anim_settle())

func _lunge(a: UnitNode, d: UnitNode) -> void:
	var dirv := (d.position - a.position)
	dirv.y = 0
	var local := dirv.normalized() * (1.1 if a.men.is_empty() else 0.7)
	var tw := create_tween()
	tw.tween_property(a.body, "position", local, 0.12 / spd).set_ease(Tween.EASE_OUT)
	tw.tween_property(a.body, "position", Vector3.ZERO, 0.2 / spd)
	await wait(0.12)

## a volley: one missile per shooter, from each man to a spot inside the target's hex
func _shoot(a: UnitNode, d: UnitNode, fire := false) -> void:
	if not a.men.is_empty():
		await wait(Fx.volley(a, d, spd, fire) * spd)
		return
	var srcs: Array[Vector3] = []
	if a.men.is_empty(): srcs.append(a.position + Vector3(0, 2.0, 0))
	else:
		for m in a.men:
			if m.alive: srcs.append(crowd.transform_of(m.h).origin + Vector3(0, 1.7, 0))
	var kind := a.kit
	var len := 0.9 if kind == "archer" else (0.12 if kind == "slinger" else 1.5)
	var thick := 0.03 if kind != "slinger" else 0.09
	var t := 0.55 / spd
	var shots: Array[MeshInstance3D] = []
	var paths: Array = []
	for i in srcs.size():
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(thick, thick, len)
		p.mesh = bm
		p.material_override = UnitNode.mat(Color("#3a2a1a") if kind != "slinger" else Color("#8a8070"))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		shots.append(p)
		var to := d.position + Vector3(randf_range(-1.6, 1.6), 0.9, randf_range(-1.6, 1.6))
		paths.append([srcs[i], to, randf() * 0.12])
	var tw := create_tween()
	tw.tween_method(func(k: float):
		for i in shots.size():
			var from: Vector3 = paths[i][0]; var to: Vector3 = paths[i][1]
			var kk := clampf((k - float(paths[i][2])) / 0.88, 0.0, 1.0)
			var arc := from.distance_to(to) * (0.28 if kind == "archer" else 0.18)
			var pos := from.lerp(to, kk) + Vector3(0, sin(kk * PI) * arc, 0)
			var k2 := minf(1.0, kk + 0.02)
			var nxt := from.lerp(to, k2) + Vector3(0, sin(k2 * PI) * arc, 0)
			shots[i].position = pos
			shots[i].visible = kk > 0.0
			if nxt.distance_to(pos) > 0.001: shots[i].look_at(nxt, Vector3.UP), 0.0, 1.0, t)
	await tw.finished
	for p in shots: p.queue_free()

## the stone-thrower's shot: the arms snap forward at the engine's release, one stone flies high from
## the trough and comes down in the target's hex with a thud and a cloud of dust
func _stone(a: UnitNode, d: UnitNode) -> void:
	var meta: Dictionary = Crowd.sets.engine.meta if Crowd.sets.has("engine") else {}
	await get_tree().create_timer(float(meta.get("release", 0.32))).timeout
	var from := a.position + Vector3(0, 1.6, 0)
	if not a.men.is_empty() and a.men[0].has("rig"):
		var rig: BeastRig = a.men[0].rig
		var mz: Array = meta.get("muzzle", [0.0, 1.6, -1.0])
		from = rig.xf * Vector3(float(mz[0]), float(mz[1]), float(mz[2]))
	Audio.sfx("thud", a.position, 2.0)
	var to := d.position + Vector3(randf_range(-0.9, 0.9), 0.0, randf_range(-0.9, 0.9))
	if field: to.y = maxf(field.height_at(to.x, to.z), Field.WATER_Y) + 0.2
	var rock := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.42; sm.radial_segments = 8; sm.rings = 5
	rock.mesh = sm
	rock.material_override = UnitNode.mat(Color("#8a8276"), false, 0.95)
	add_child(rock)
	rock.position = from
	var arc := clampf(from.distance_to(to) * 0.5, 5.0, 16.0)
	var t := (0.75 + from.distance_to(to) * 0.018) / spd
	var tw := create_tween()
	tw.tween_method(func(k: float):
		rock.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * arc, 0)
		rock.rotation = Vector3(k * 9.0, k * 4.0, 0.0), 0.0, 1.0, t)
	await tw.finished
	rock.queue_free()
	Audio.sfx("collapse", to, 0.0)
	Audio.sfx("body", to, -2.0)
	# a low cloud of earth rolling out from the strike, and clods thrown high
	_stone_dust(to, 40, Color(0.5, 0.43, 0.33, 0.5), 1.8, 2.2, 4.0, -0.5, 2.2, 70.0)
	_stone_dust(to + Vector3(0, 0.2, 0), 16, Color(0.3, 0.25, 0.2, 1.0), 0.16, 1.1, 7.5, -9.8, 0.5, 35.0)

## the stone's dust: like _burst but kept for its whole life in game time, so slow motion doesn't cut it short
func _stone_dust(p: Vector3, n: int, col: Color, size: float, life: float, speed: float, grav: float, spread: float, cone: float) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.amount = n
	ps.lifetime = life
	ps.explosiveness = 0.92
	ps.randomness = 0.5
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ps.emission_sphere_radius = spread * 0.5
	ps.direction = Vector3.UP
	ps.spread = cone
	ps.initial_velocity_min = speed * 0.45
	ps.initial_velocity_max = speed
	ps.gravity = Vector3(0, grav, 0)
	ps.damping_min = 0.8; ps.damping_max = 2.5
	ps.scale_amount_min = 0.6; ps.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, col)
	fade.set_color(1, Color(col, 0.0))
	ps.color_ramp = fade
	# round puffs of earth (spheres read as soft dust from every side), square clods when they're small
	var mesh: PrimitiveMesh
	if size > 0.4:
		var sm := SphereMesh.new(); sm.radius = size * 0.5; sm.height = size * 0.8; sm.radial_segments = 8; sm.rings = 4
		mesh = sm
	else:
		var bm := BoxMesh.new(); bm.size = Vector3(size, size * 0.7, size)
		mesh = bm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mesh.material = m
	ps.mesh = mesh
	if size > 0.4:
		# the cloud swells as it rolls out
		var cv := Curve.new()
		cv.max_value = 2.0
		cv.add_point(Vector2(0.0, 0.6)); cv.add_point(Vector2(1.0, 2.0))
		ps.scale_amount_curve = cv
	ps.particle_flag_rotate_y = true
	ps.angle_min = 0.0; ps.angle_max = 360.0
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ps)
	ps.global_position = p
	ps.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(ps.queue_free)

## where blows land: bronze sparks and a puff of dust kicked up from the ground
func _impact(p: Vector3, k := 1.0, sparks := true) -> void:
	Fx.hit(self, p, k, sparks)

func _burst(p: Vector3, n: int, col: Color, size: float, life: float, speed: float, grav: float, spread: float) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.emitting = false
	ps.amount = maxi(n, 1)
	ps.lifetime = life
	ps.explosiveness = 0.95
	ps.randomness = 0.6
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ps.emission_sphere_radius = spread * 0.5
	ps.direction = Vector3.UP
	ps.spread = 80.0
	ps.initial_velocity_min = speed * 0.4
	ps.initial_velocity_max = speed
	ps.gravity = Vector3(0, -9.8 if grav == 0.0 else grav, 0)
	ps.damping_min = 1.0; ps.damping_max = 3.0
	ps.scale_amount_min = 0.6; ps.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, col)
	fade.set_color(1, Color(col, 0.0))
	ps.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	if size >= 0.2:
		# dust is a soft puff that spreads as it thins
		q.size *= 2.4
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.45)); grow.add_point(Vector2(1, 1.0))
		ps.scale_amount_curve = grow
		ps.angle_min = 0.0; ps.angle_max = 360.0
	q.material = _puff_mat(size < 0.2)
	ps.mesh = q
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ps)
	ps.global_position = p
	ps.emitting = true
	get_tree().create_timer(life + 0.5, true, false, true).timeout.connect(ps.queue_free)

static var _puffs := {}
static func _puff_mat(spark: bool) -> StandardMaterial3D:
	if _puffs.has(spark): return _puffs[spark]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if spark else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	if spark: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.8)); g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.35))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0)
		t.width = 64; t.height = 64
		m.albedo_texture = t
	_puffs[spark] = m
	return m

## a critical blow slows the world for a moment
func _slowmo(scale: float, t: float) -> void:
	if spd > 1.5 or preview: return
	Engine.time_scale = scale
	await get_tree().create_timer(t, true, false, true).timeout
	Engine.time_scale = 1.0

## leaving the battle in the middle of a slow blow would leave the whole game slow
func _exit_tree() -> void:
	Engine.time_scale = 1.0

## carry a company over the ground to a point, keeping its feet on it, while the next one sets off
func _ride_over(n: UnitNode, to: Vector3, t: float) -> void:
	var from := n.position
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(n):
			var p := from.lerp(to, k)
			p.y = maxf(field.height_at(p.x, p.z), Field.WATER_Y)
			n.position = p, 0.0, 1.0, t)
	tw.tween_callback(func(): if is_instance_valid(n): n.position = to; n.anim_settle())
	_riding = maxf(_riding, t)
var _riding := 0.0
var _turn_late := false       ## the company being struck from behind hasn't turned yet

func _shake(n: UnitNode) -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(n.body, "position:x", 0.15 * (1 if i % 2 else -1), 0.04 / spd)
	tw.tween_property(n.body, "position:x", 0.0, 0.04 / spd)

func _pop(p: Vector3, text: String, col: Color, scl := 1.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UIKit.heavy_font
	l.font_size = int(64 * scl)
	l.pixel_size = 0.012
	l.modulate = col
	l.outline_modulate = Color(0.1, 0.05, 0.02, 0.9)
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 20
	l.outline_render_priority = 19
	l.position = p
	l.scale = Vector3.ONE * clampf(rig.dist / 48.0, 0.4, 1.0)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", p.y + 2.0, 1.3 / spd).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5 / spd).set_delay(0.8 / spd)
	tw.tween_callback(l.queue_free)
	return l

## lines spoken on the field, as they stand once the king can't be the one saying them
func say(lines: Array) -> void:
	await hud.say(royal.heard(lines))

# ------------------------------------------------------------------ picking

## in War, who is most likely meant by a click just now: while a blow or a command is being aimed, those it can go to, and
## with nobody chosen one of ours who still has orders to take
func _meant(u: Unit) -> bool:
	if drawing or royal.throwing: return u.side == "A"
	if aim_k != "" and aim_k != "face": return b.hex_of(u) in _aim_at
	if sel and mode in ["move", "act", "target"] and atk_set.size(): return u.side != "A" and atk_set.has(b.hex_of(u).i) and (not moved or u in b.targets_from(sel, b.hex_of(sel)))
	return u.side == "A" and b.can_order(u)

## the company in War whose sign is under the pointer, or else whose men are. Signs never lie on each other, so there is no
## doubt about one. Men do, and then the likelier of them is taken, and of two alike the one whose middle is nearer
func _pick_in_war(sp: Vector2) -> Unit:
	var best: Unit = null
	var near := INF
	for id: int in _plate_on:
		var r: Rect2 = _plate_on[id]
		var n: UnitNode = nodes.get(id)
		if n == null or not n.is_visible_in_tree() or not r.grow(4.0).has_point(sp): continue
		var u := b.unit_by_id(id)
		if u == null or not u.alive() or _runaway(u): continue
		var far := (0.0 if r.has_point(sp) else 100.0) + (0.0 if _meant(u) else 1.0)
		if far < near: near = far; best = u
	if best: return best
	for u in b.units:
		if not u.alive() or not nodes.has(u.id) or _runaway(u) or not (nodes[u.id] as UnitNode).is_visible_in_tree(): continue
		var r := _body_box(nodes[u.id])
		if not r.has_point(sp): continue
		var off := (sp - r.get_center()) / r.size.maxf(1.0)
		var far := off.length() + (0.0 if _meant(u) else 10.0)
		if far < near: near = far; best = u
	return best

func _pick_unit(sp: Vector2) -> Unit:
	if b.mode == "war":
		var on := _pick_in_war(sp)
		if on or not touch: return on
	var best: Unit = null
	var near := INF
	# what he sees under the pointer: a plate first, since it lies over everything, and then the men themselves
	for id: int in _plate_on:
		var r: Rect2 = _plate_on[id]
		var n: UnitNode = nodes.get(id)
		if n == null or not n.is_visible_in_tree() or not r.grow(2.0).has_point(sp) or r.get_center().distance_to(sp) >= near: continue
		var u := b.unit_by_id(id)
		if u and u.alive() and not _runaway(u): near = r.get_center().distance_to(sp); best = u
	if best: return best
	for u in b.units:
		if not u.alive() or not nodes.has(u.id) or _runaway(u): continue
		var r := _body_box(nodes[u.id])
		var far := rig.cam.global_position.distance_to(nodes[u.id].position)
		if far < near and r.has_point(sp): near = far; best = u
	if best or not touch: return best
	var bd := 40.0 ** 2
	for u in b.units:
		if not u.alive() or not nodes.has(u.id) or _runaway(u): continue
		var p: Vector3 = nodes[u.id].position + Vector3(0, 1.4, 0)
		if rig.cam.is_position_behind(p): continue
		var s := rig.cam.unproject_position(p)
		var dd := s.distance_squared_to(sp) * (0.4 if b.mode == "war" and _meant(u) else 1.0)
		if dd < bd: bd = dd; best = u
	return best

## the men of a company as they stand on the screen, a little inside their ring
func _body_box(n: UnitNode) -> Rect2:
	return _box_on(n.position, 1.75, 1.0, 3.6 if n.info.cls == "ele" else 2.7 if n.info.mounted else 1.9)

## a thing standing on the ground at `p`, so wide and deep to each side and so high, as a box on the screen
func _box_on(p: Vector3, wide: float, deep: float, high: float) -> Rect2:
	var cam := rig.cam
	if cam.is_position_behind(p): return Rect2()
	var side := cam.global_basis.x * wide
	var back := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized() * deep
	# close under the eye a corner of it can lie behind the camera, and comes out on the wrong side of the screen
	var out := Rect2()
	var n := 0
	for x: Vector3 in [p - side - back, p + side - back, p + back + Vector3(0, high, 0)]:
		if cam.is_position_behind(x): return Rect2()
		var at := cam.unproject_position(x)
		out = Rect2(at, Vector2.ZERO) if n == 0 else out.expand(at)
		n += 1
	return out

## one of theirs who is running and can't be caught any more: he is no use to anybody while the others are being hunted
func _runaway(u: Unit) -> bool:
	if b.mode != "war" or not WarPursuit.running(b) or PursuitView.key(b) != "ride": return false
	return u.side == "B" and u.routed and not _catchers(u).size()

## which of ours could ride this one down now, the chosen one first
func _catchers(o: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	if not o in WarPursuit.prey(b): return out
	var now := b.world_hash()
	if _hunt.get("now", 0) != now:
		_hunt = {"now": now}
		for u in WarPursuit.hunters(b):
			if u.acted or u.routed: continue
			var spots := [b.hex_of(u)]
			var from := b.move_range(u)
			for i: int in from: spots.append(from[i].h)
			for x in WarPursuit.prey(b):
				if spots.any(func(c: Cell) -> bool: return x in b.targets_from(u, c)): _hunt.get_or_add(x.id, []).append(u)
	out.assign(_hunt.get(o.id, []))
	if sel in out: out.erase(sel); out.push_front(sel)
	return out
var _hunt := {}

const NEAR_ENOUGH := 56.0        ## how far beside a beaten company a click still means it, in points of the screen

## the free turn after a break: a click on or near somebody who can be caught sends a company after him, and asks nothing
func _ride_down(sp: Vector2) -> bool:
	if b.mode != "war" or not WarPursuit.running(b) or PursuitView.key(b) != "ride" or sel and moved: return false
	var one := get_viewport().get_visible_rect().size.y / 900.0
	var prey := WarPursuit.prey(b).filter(func(o: Unit) -> bool: return nodes.has(o.id) and _catchers(o).size() > 0)
	var far := {}
	for o: Unit in prey:
		var box := _body_box(nodes[o.id])
		if _plate_on.has(o.id): box = box.merge(_plate_on[o.id])
		far[o] = 0.0 if box.has_point(sp) else sp.distance_to(sp.clamp(box.position, box.end))
	prey = prey.filter(func(o: Unit) -> bool: return far[o] <= NEAR_ENOUGH * one)
	if prey.is_empty(): return false
	# one of ours under the pointer is picked up, unless there is nothing between it and the beaten man
	var own := _pick_unit(sp)
	if own and own.side == "A" and own != sel and b.can_order(own) and not prey.any(func(o: Unit) -> bool: return far[o] == 0.0): return false
	prey.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := sel != null and sel in _catchers(x)
		return far[x] < far[y] if a == (sel != null and sel in _catchers(y)) else a)
	var t: Unit = prey[0]
	var u: Unit = _catchers(t)[0]
	if u != sel: await _select(u)
	var at := b.attack_spot(u, t, false)
	if sel != u or at == null: return false
	hud.hover_tip("")
	await _do_attack(u, t, at)
	return true

## the town whose name is under the pointer
func _pick_name(sp: Vector2) -> Cell:
	if b.mode == "war": for i: int in _name_on: if (_name_on[i] as Rect2).grow(2.0).has_point(sp): return b.map.cells[i]
	return null

## the town whose houses or whose name are under the pointer. `all`: its outer walls, its roofs and its flag as well, which
## stand up in front of other hexes
func _pick_town(sp: Vector2, all := false) -> Cell:
	if b.mode != "war": return null
	var named := _pick_name(sp)
	if named: return named
	var best: Cell = null
	var near := INF
	for t: Dictionary in (b.scenario as War).state.towns:
		var c := b.map.cells[int(t.i)]
		var p := field.cell_pos(c)
		var far := rig.cam.global_position.distance_to(p)
		if far >= near: continue
		var on := _box_on(p, 1.7, 1.2, 3.0).has_point(sp)
		if all and not on: on = _box_on(p, 2.7, 2.0, 3.2).has_point(sp) or _box_on(p + Vector3(-0.95, 0, -1.65), 0.8, 0.1, 5.2 if t.cap else 4.2).has_point(sp)
		if on: near = far; best = c
	return best

func _pick_cell(sp: Vector2) -> Cell:
	var town := _pick_town(sp)
	if town: return town
	var g := rig.ground_at(sp)
	var c := field.cell_at_world(g.x, g.z) if g != Vector3.INF else null
	# a flag or a roof is the town it stands on, unless the chosen company could go where the ground behind it is
	if c == null or sel == null or not (rg.has(c.i) or atk_set.has(c.i) or ways.has(c.i)): town = _pick_town(sp, true)
	return town if town else c

func _on_hover(sp: Vector2) -> void:
	if forks.hover(sp): _hov_key = ""; return
	var on := _pick_unit(sp) if not touch and get_viewport().gui_get_hovered_control() == null else null
	_over = on.id if on else -1
	if not busy and (royal.throwing or aim_k in KingOrders.AIMS or aim_k in PieceB.AIMS or aim_k in OnceView.AIMS or aim_k == "favour") and not hud.dialogue_open():
		var o := _pick_unit(sp)
		var at := b.hex_of(o) if o else _pick_cell(sp)
		if royal.throwing: royal.hover(at)
		elif at != hover_cell:
			hover_cell = at
			if aim_k in PieceB.AIMS: feats.aim_hover(at)
			elif aim_k in OnceView.AIMS: once.aim_hover(at)
			elif aim_k == "favour": wing.aim_hover(at)
			else: royal.aim_hover(at)
		return
	_hover_words(sp)
	if busy or hud.dialogue_open(): return
	if aim_k != "":
		_aim_hover(_pick_cell(sp))
		return
	if not sel or not mode in ["move", "sail"]: return
	var c := _pick_cell(sp)
	if mode == "sail":
		if c != hover_cell and not plan.has("dest"): sea.show_ships(b.scenario as War, 0.0, ways.get(c.i, {}) if c else {})
		hover_cell = c
		return
	if c == hover_cell: return
	hover_cell = c
	if plan.has("t"): return
	field.clear_marks("path")
	if c and rg.has(c.i) and not b.unit_at(c):
		for h in b.path_to(rg, c): field.mark(h, "path", "path")
		field.mark(c, "dest", "path")

## the words about whatever the pointer was on out in the field. Nothing tells the field when the pointer goes on to a button,
## so they went along with it and stood over End turn
var _ground_tip := ""
func _off_the_ground() -> void:
	if _ground_tip == "" or get_viewport().gui_get_hovered_control() == null: return
	if hud.hov.visible and hud.hov_l.text == _ground_tip: hud.hover_tip("")
	_ground_tip = ""; _hov_key = ""
	if wing and not get_viewport().gui_get_hovered_control() is Hud.RollTile: wing.point(null)
	if not get_viewport().gui_get_hovered_control() is Hud.RollTile: _over = -1

## what the pointer is over, in a few words: who they are, and what a blow at them would do
var _hov_key := ""
func _hover_words(sp: Vector2) -> void:
	if touch or busy or drawing or preview or hud.dialogue_open() or hud.modal or b.over: hud.hover_tip(""); _hov_key = ""; return
	if _too_soon(): return
	var over: Control = get_viewport().gui_get_hovered_control()
	var o: Unit = _pick_unit(sp) if over == null else null
	if wing: wing.point(o)
	if o == null:
		feats.hover_off()
		var c := _pick_cell(sp) if over == null and aim_k == "" else null
		var about := royal.words(c) + feats.words(c) + (wing.hex_words(c) if wing else "") + (fields.hex_words(c) if fields else "") + (once.words(c) if once else "")
		if about == "" and over == null and pieces.at_boat(sp): about = pieces.boat_words()
		if about == "": about = pieces.words(c)
		if about == "" and war_ui and (sel == null or not rg.has(c.i if c else -1)):
			about = war_ui.town_words(c)
			if square: about += square.base_words(c, about != "")
			if about == "" and c: about = ReignView.about(war_ui.w, c)
		if about != "": hud.hover_tip(about); _hov_key = ""
		else: _hex_words(c if sel and mode == "move" and not moved else null)
		return
	var key := "%d/%d/%s/%d/%d" % [o.id, sel.id if sel else 0, mode, roundi(o.hp), b.turn]
	if key == _hov_key: return
	_hov_key = key
	var t := "[b]%s[/b]  %d of %d" % [called(o), roundi(o.hp), o.maxhp]
	var more := ""
	var chase := PursuitView.tip(self, sel, o)
	if chase != "": t += chase
	elif sel and o.side != "A" and aim_k == "" and not sel.away and atk_set.has(b.hex_of(o).i):
		var from := b.attack_spot(sel, o, moved)
		if from:
			var f := b.forecast_with(sel, o, from, {})
			t += "\nDeal [color=#8fcf6a][b]%d-%d[/b][/color]" % [f.lo, f.hi]
			if f.c: t += "   take [color=#e08a70][b]%d[/b][/color]" % f.c.dmg
			if f.kill_p > 0.01: t += "   [color=#eabd45]%d%% to destroy[/color]" % roundi(f.kill_p * 100)
			for x: String in b.stakes(sel, o, from, f).says: more += "\n[color=#eabd45]%s[/color]" % x
			more += feats.over(o, from, f)
	elif o.side == "A" and could_fall(o, b.hex_of(o)) != "": t += "\n" + could_fall(o, b.hex_of(o))
	elif o.side == "A" and int(b.intent.hits.get(o.id, 0)) > 0: t += "\n[color=#e08a70]Up to %d damage coming next turn[/color]" % int(b.intent.hits[o.id])
	elif o.side != "A":
		var goes := ""
		for x: Dictionary in b.intent.list: if int(x.e) == o.id: goes = "\n[color=#e08a70]Means to strike %s for about %d[/color]" % [b.unit_by_id(int(x.t)).name, int(x.dmg)]
		if o.duped: goes = "\n[color=#8cc8f0]Following false orders[/color]"
		if o.ready > 0: goes = "\n[color=#e08a70]Standing ready to shoot whoever comes in range[/color]"
		t += goes
	if royal.words(b.hex_of(o)) != "": t += "\n[color=#eabd45]Standing at the spear[/color]"
	if general: t += general.words(o)
	if wing: t += wing.words(o)
	if square: t += square.base_words(b.hex_of(o))
	if fields and chase == "": t += FieldBars.about(b, o)
	hud.hover_tip(t + forks.over(o) + reader.over(o) + vow.over(o) + halt.over(o) + pieces.about(o) + (more if more != "" else feats.over(o)))

## a hex the chosen company can march to: what the ground is, what it costs, and who can strike there
func _hex_words(c: Cell) -> void:
	if c == null or not rg.has(c.i) or c == b.hex_of(sel) or b.unit_at(c): hud.hover_tip(""); _hov_key = ""; return
	var key := "hex%d/%d" % [sel.id, c.i]
	if key == _hov_key: return
	_hov_key = key
	var t := "[b]March here[/b]   %s" % c.ter().n
	var cover := roundi(float(c.ter().def) * 100)
	if cover: t += "\n[color=%s]Cover %+d%%[/color]" % ["#8fcf6a" if cover > 0 else "#e08a70", cover]
	if sel.cls != "siege" and b.targets_from(sel, c).size(): t += "\n[color=#eabd45]You can strike from here[/color]"
	var could := could_fall(sel, c)
	if could != "": t += "\n" + could
	elif _hot.has(c.i): t += "\n[color=#e08a70]The enemy can strike you here next turn[/color]"
	if war_ui and war_ui.w.leaving_word(sel, c) != "": t += "\n[color=#e08a70]%s[/color]" % war_ui.w.leaving_word(sel, c)
	if b.mode == "war": for x in FreeTowns.beware(b.scenario as War, sel, c): t += "\n[color=#e08a70]%s[/color]" % x
	if counsel: t += counsel.hex_words(c)
	if sel.king and _runs.has(c.i): t += "\n[color=#eabd45]He could charge from here%s[/color]" % ("" if int(_runs[c.i].hits) < 2 else ", through %d companies" % int(_runs[c.i].hits))
	if general.breaks_from(c): t += "\n[color=#eabd45]This is where his plan can be broken[/color]"
	hud.hover_tip(t)

## the most that could be done to Menon or the king where he stands: {dmg, n: by how many, likely: what it's likely to come to,
## fall: may he well go down, hurt: is it worth a softer word (Battle.outlook), which waits until the worst is known}. The words over his hex,
## the sign over his head and the line at the top all have it from here, so they never disagree. The arrows' own figure can
## be the higher one, since they may count two companies on one hex, and then it's that
## `now`: work it out if nobody has yet for the field as it is. Without it, what isn't known is left out (_weigh finds it)
var _most := {}                  ## unit id -> [the field it was worked out for, Battle.danger_at]
func most_on(u: Unit, now := true) -> Dictionary:
	var hits: Dictionary = b.intent.get("hits", {})
	var at := b.world_hash()
	var known: bool = _most.has(u.id) and _most[u.id][0] == at
	if now and not known: _most[u.id] = [at, b.danger_at(u, b.hex_of(u))]; known = true
	var d: Dictionary = _most[u.id][1] if known else {}
	var dmg := maxi(int(d.get("dmg", 0)), int(hits.get(u.id, 0)))
	var n := maxi(d.get("ids", []).size(), b.intent.get("list", []).filter(func(x: Dictionary) -> bool: return int(x.t) == u.id).size())
	var o := Battle.outlook(dmg, int(hits.get(u.id, 0)), u.hp)
	return {"dmg": dmg, "n": n, "likely": o.likely, "fall": o.word == "fall", "hurt": o.word == "hurt" and known}

## for Menon and the king, on a hex they might march to: what everybody who can get at them there could do together,
## and whether it would bring them down. The rules work it out (Battle.danger_at)
func could_fall(u: Unit, c: Cell) -> String:
	if u == null or not (u.hero or u.king): return ""
	var d := most_on(u) if c == b.hex_of(u) else b.danger_at(u, c)
	if d.is_empty(): return ""
	var n: int = d.get("n", d.get("ids", []).size())
	if n == 0 and int(d.dmg) == 0: return "[color=#8fcf6a]No enemy can reach him here next turn[/color]"
	var who := "The enemy" if n == 0 else "One company" if n == 1 else "%d companies" % n
	var grave: bool = d.fall if d.has("likely") else Battle.outlook(int(d.dmg), -1, u.hp).word == "fall"
	if grave: return "[color=#ff7a5a][b]He could fall here.[/b][/color] [color=#e08a70]%s could do %d to him next turn and he has %d[/color]" % [who, int(d.dmg), ceili(u.hp)]
	if d.has("likely") and int(d.likely) > 0: return "[color=#e08a70]About %d damage is likely here next turn, and %d at worst. He has %d[/color]" % [int(d.likely), int(d.dmg), ceili(u.hp)]
	return "[color=#e08a70]%s could do up to %d to him here next turn. He has %d[/color]" % [who, int(d.dmg), ceili(u.hp)]

## the hexes the king could charge from this turn, by cell: {h, hits}. Asked for once, when he is picked (King.runs)
var _runs := {}

func _find_runs() -> void:
	_runs = {}
	if sel and sel.king: _runs = King.runs(b)

# ------------------------------------------------------------------ the general's commands and facing

var aim_k := ""              ## the command being aimed, or "face"
var aim_first: Unit = null   ## the first company of a swap
var _aim_at: Array[Cell] = []

## a command was pressed: give it, or ask where
func command(k: String) -> void:
	if busy or b.phase != "player" or b.over or hud.dialogue_open(): return
	if aim_k == k: aim_stop(); return
	if DB.skill(k).tgt == "" and b.mode == "war":
		# nothing has to be pointed at, so whoever is chosen, and the blow being weighed, stay as they are
		if Commands.why_not(b, k) != "": return
		aim_stop()
		await _command(k)
		_pick_up_again()
		return
	if sel and moved: await _deselect()
	if Commands.why_not(b, k) != "": return
	_clear_sel()
	if DB.skill(k).tgt == "":
		await _command(k)
		return
	aim_k = k
	aim_first = null
	Audio.sfx("click")
	_aim_marks()
	_refresh()

func _aim_marks() -> void:
	_aim_at = Commands.targets(b, aim_k, aim_first)
	var S := DB.skill(aim_k)
	hud.say_hint({"ours": "%s. Pick one of your companies", "foe": "%s. Pick an enemy company", "hex": "%s. Pick a hex",
		"swap": "%s. Pick the first company" if aim_first == null else "%s. Now the one to change places with"}[S.tgt] % S.n)

func aim_stop() -> void:
	if aim_k == "": return
	if aim_k in KingOrders.AIMS: royal.drop()
	if aim_k in PieceB.AIMS: feats.drop()
	if aim_k in OnceView.AIMS: once.drop()
	if aim_k == "favour": wing.drop()
	aim_k = ""
	aim_first = null
	_aim_at = []
	hud.say_hint("")
	field.clear_marks("path")
	_refresh()

func _aim_hover(c: Cell) -> void:
	if c == hover_cell: return
	hover_cell = c
	field.clear_marks("path")
	if aim_k == "face":
		var u := sel
		if u and c and c != b.hex_of(u): field.mark(_facing_cell(u, HexMap.dir_to(b.hex_of(u), c)), "dest", "path")
		return
	if c == null or not c in _aim_at: return
	field.mark(c, "dest", "path")
	if DB.skill(aim_k).act == "sky":
		for n in b.map.neighbors(c): field.mark(n, "path", "path")
		var sum := 0
		for v: int in Commands.sky_hits(b, c).values(): sum += v
		hud.say_hint("Dark Sky. %d companies shooting, %d damage in all" % [Commands.shooters(b).size(), sum])

func _facing_cell(u: Unit, dir: int) -> Cell:
	for n in b.map.neighbors(b.hex_of(u)): if HexMap.dir_to(b.hex_of(u), n) == dir: return n
	return b.hex_of(u)

func _aim_tap(o: Unit, h: Cell) -> void:
	if aim_k == "face":
		var u := sel
		if u and h and h != b.hex_of(u):
			b.order_face(u, HexMap.dir_to(b.hex_of(u), h))
			_did(["facing"])
			Audio.sfx("order")
			aim_stop()
			await play(b.take_events())
			_refresh()
		else: aim_stop()
		return
	if h == null or not h in _aim_at:
		var no := _aim_no(o)
		aim_stop()
		if no != "": hud.say_hint(no); _hint_until = Time.get_ticks_msec() + 4000
		return
	if DB.skill(aim_k).act == "swap" and aim_first == null:
		aim_first = o
		Audio.sfx("click")
		_aim_marks()
		_marks()
		return
	var k := aim_k
	var one := b.hex_of(aim_first) if aim_first else h
	var two: Cell = h if aim_first else null
	aim_stop()
	await _command(k, one, two)

## why the command being aimed can't go to the company that was clicked, or "" when no company was
func _aim_no(o: Unit) -> String:
	if o == null: return ""
	var S := DB.skill(aim_k)
	var ours: bool = S.tgt in ["ours", "swap"]
	if S.tgt == "hex": return "Nothing there will burn" if HexMap.dist(o, b.hero_of("A")) <= int(S.get("rng", 0)) else "Too far from %s" % b.hero_name
	if ours != (o.side == "A"): return "%s is for %s" % [S.n, "your own companies" if ours else "the enemy's companies"]
	if o.routed: return "They're running and won't listen"
	var h := b.hero_of("A")
	if o == h: return "%s can't give that order to himself" % b.hero_name
	if ours and not o in Commands.in_circle(b) or not ours and h and HexMap.dist(o, h) > int(S.get("rng", 0)): return "Too far from %s" % b.hero_name
	if S.act == "again":
		if not o.acted: return "They haven't had their orders yet"
		if Bolting.out_of_hand(b, o): return "They're out of hand"
	if S.act == "swap": return "They can't change places"
	if o.boss != "": return "It doesn't work on their general"
	if S.act == "bribe": return "They won't be bought while they can still fight"
	return "They won't take that"
var _hint_until := 0             ## when a line that answers a click goes away again

func _command(k: String, at: Cell = null, with: Cell = null) -> void:
	busy = true
	hud.hover_tip("")
	Commands.use(b, k, at, with)
	_did(["momentum"])
	await play(b.take_events())
	busy = false
	await _after()

func _face_mode() -> void:
	if not sel: return
	aim_k = "face"
	hud.say_hint("Click the way they should face")
	hud.hide_forecast()

func _on_tap(sp: Vector2) -> void:
	if busy or hud.dialogue_open() or hud.modal or b.over: return
	hud.calm_end()
	if wing and wing.close(): return
	if forks.here and await forks.tap(sp): return
	if await _ride_down(sp): return
	var pu := _pick_unit(sp)
	var h := _pick_cell(sp)
	if pu: h = b.hex_of(pu)
	var u := sel
	# what glows under the pointer takes the click, however much of the field lies behind it
	if pu == null and aim_k == "":
		var g := _glowing(sp)
		if g: h = g
	var o: Unit = pu if pu else (b.unit_at(h) if h else null)
	if royal.throwing: royal.tap(o, h); return
	if drawing: _draw_tap(o, h); return
	hud.hover_tip("")
	if aim_k in KingOrders.AIMS: await royal.aim_tap(h); return
	if aim_k in PieceB.AIMS: await feats.aim_tap(h); return
	if aim_k in OnceView.AIMS: await once.aim_tap(h); return
	if aim_k == "favour": await wing.aim_tap(h); return
	if aim_k != "": await _aim_tap(o, h); return
	hud.show_tip(null)
	if pu == null and b.phase == "player" and mode != "sail":
		# its name, or its walls and flag with nothing the chosen company could do there, opens the page of the town, whoever is in it
		var t := _pick_name(sp)
		if t == null and h and h == _pick_town(sp, true) and not (u and (rg.has(h.i) or atk_set.has(h.i))): t = h
		if t:
			if u: await _deselect()
			if not busy: _war_tap(t)
			return
	if o == null and not moved and not (u and h and (rg.has(h.i) or atk_set.has(h.i))) and pieces.tap(sp): return
	if b.phase != "player":
		if o: info_unit = o; _refresh()
		return
	if u and mode == "sail":
		if h and ways.has(h.i): _plan_voyage(u, h)
		elif o == u or not h or h.t != "sea": _end_voyage()
		return
	if general and general.takes(o): await general.tap(o); return
	if u and mode in ["move", "target"] and not moved:
		if o == u: _deselect(); return
		if o and plan.get("t") == o and not busy: _do_attack(u, o, plan.dest); return
		if o and o.side != "A" and h and atk_set.has(h.i): _plan_attack(u, o); return
		if not o and h and _enemy_gate(h) and atk_set.has(h.i): await _hit_gate(u, h); return
		if h and not o and rg.has(h.i):
			if not touch or (plan.get("dest") == h and not plan.has("t")):
				await _commit_move(u, h)
				return
			plan = {"dest": h}
			hud.hide_forecast()
			_marks()
			for c in b.path_to(rg, h): field.mark(c, "path", "path")
			field.mark(h, "dest", "path")
			hud.banner("Tap again to march")
			return
		if o and b.can_order(o): await _select(o); return
		if o and o.wing != "": _clear_sel()       # his card can't be read under ours
		if o:
			if o.side != "A": _too_far(u, o)
			if _town_men(o, h): _clear_sel()
			info_unit = o; _refresh()
			if _town_men(o, h): _war_tap(h)
			return
		if b.mode == "war" and h and not (b.scenario as War).town_at(h).is_empty(): _deselect(); hud.show_tip(h); _war_tap(h); return
		# a miss says so, and whoever was picked stays picked
		hud.show_tip(h)
		hud.say_hint("%s can't get there this turn. %s" % [called(u), "Tap them to let them go" if touch else "Right click to let them go"])
		_hint_until = Time.get_ticks_msec() + 4000
		return
	if u and (mode == "act" or (mode == "target" and moved)):
		if o and plan.get("t") == o and not busy: _do_attack(u, o, plan.dest); return
		if o and o.side != "A" and o in b.targets_from(u, b.hex_of(u)): _plan_attack(u, o); return
		if not o and h and _enemy_gate(h) and h in b.struct_targets(u, b.hex_of(u)): await _hit_gate(u, h); return
		if o and b.can_order(o) and o != u: await _select(o); return
		if o and o != u:
			if o.side != "A": _too_far(u, o)
			info_unit = o; _refresh()
		return
	if o:
		if b.can_order(o): await _select(o)
		else:
			_deselect(); info_unit = o; _refresh()
			# the men in a free town and the town itself are one thing to whoever clicks on them
			if _town_men(o, h): _war_tap(h)
		return
	_deselect()
	hud.show_tip(h)
	_war_tap(h)

# ------------------------------------------------------------------ orders

## the lit target the pointer is on, as it stands up from the ground: a gate is tall, and the ground straight behind the
## pointer is the town at the back of it. null when it is on none, or on ground the chosen company could march to
func _glowing(sp: Vector2) -> Cell:
	if sel == null or not mode in ["move", "act", "target"] or sel.away: return null
	var on: Array[Cell] = []
	if moved:
		for t in b.targets_from(sel, b.hex_of(sel)): on.append(b.hex_of(t))
		on.append_array(b.struct_targets(sel, b.hex_of(sel)))
	else:
		for i: int in atk_set:
			var o := b.unit_at(b.map.cells[i])
			if o and o.side != "A" or o == null and _enemy_gate(b.map.cells[i]): on.append(b.map.cells[i])
	var g := rig.ground_at(sp)
	var under := field.cell_at_world(g.x, g.z) if g != Vector3.INF else null
	if under in on: return under
	var best: Cell = null
	var near := INF
	for c in on:
		var tall := c.t == "gate"
		if not _box_on(field.cell_pos(c), 2.0, 1.4, lerpf(6.0, 2.4, field.sunk_at(c)) if tall else 2.2).has_point(sp) or not tall and under and rg.has(under.i): continue
		var far := rig.cam.global_position.distance_to(field.cell_pos(c))
		if far < near: near = far; best = c
	return best

func _enemy_gate(c: Cell) -> bool: return c != null and c.has_gate() and c.gate_side != "A"

## batter a gate: from where the company stands if it can, else the nearest hex in its march that reaches
func _hit_gate(u: Unit, g: Cell) -> void:
	if busy: return
	var dest: Cell = null
	if g in b.struct_targets(u, b.hex_of(u)): dest = b.hex_of(u)
	elif not moved and u.cls != "siege":
		var bd := 1e9
		for k in rg:
			var c: Cell = rg[k].h
			if b.unit_at(c) and c != b.hex_of(u): continue
			if not g in b.struct_targets(u, c): continue
			var d: float = rg[k].c
			if d < bd: bd = d; dest = c
	if not dest: hud.banner("Out of reach", "Get closer to the gate"); return
	busy = true
	var ok := b.order_gate(u, g, dest if dest != b.hex_of(u) else null)
	_clear_sel()
	if ok: await play(b.take_events())
	busy = false
	await _after()

func _select(u: Unit) -> void:
	if sel and moved and sel != u and not sel.acted:
		await _let_wait()
		if b.over or not b.can_order(u): return
	_clear_sel()
	sel = u
	info_unit = null
	mode = "move"
	origin = b.hex_of(u)
	moved = false
	undo_ok = false
	_take_up(u)
	_find_reach(u)
	if nodes.has(u.id): nodes[u.id].set_selected(true)
	_refresh_field()
	await _panels_soon()
	if sel != u or b.over: return
	_teach_select(u)

## a command that costs nothing but momentum may have changed what they can do, and never who was chosen
func _pick_up_again() -> void:
	if sel == null: return
	if not b.can_order(sel): _clear_sel(); _refresh(); return
	_find_reach(sel)
	var t: Unit = plan.get("t")
	if t and t.alive() and mode == "target": _plan_attack(sel, t)

## where it can go, and what it could strike from there
func _find_reach(u: Unit) -> void:
	rg = b.move_range(u)
	atk_set = {}
	var spots: Array[Cell] = []
	if u.away: pass
	elif u.cls == "siege": spots.append(b.hex_of(u))
	else:
		for k in rg: spots.append(rg[k].h)
	# only hexes with something to strike in them matter
	var prey: Array[Cell] = []
	for o in b.units:
		if o.alive() and o.side != u.side: prey.append(b.hex_of(o))
	for c in b.map.cells:
		if c.t == "gate" and _enemy_gate(c): prey.append(c)
	for p in spots:
		var r := b.range_of(u, p)
		for c in prey:
			var dd := HexMap.dist(p, c)
			if dd >= r.x and dd <= r.y: atk_set[c.i] = true

func _clear_sel() -> void:
	if aim_k in KingOrders.AIMS: royal.drop()
	if aim_k in PieceB.AIMS: feats.drop()
	if aim_k in OnceView.AIMS: once.drop()
	if aim_k == "favour": wing.drop()
	if aim_k in ["face", "favour"] or aim_k in KingOrders.AIMS or aim_k in PieceB.AIMS or aim_k in OnceView.AIMS: aim_k = ""
	if hud: hud.say_hint("")
	if sel and nodes.has(sel.id): nodes[sel.id].set_selected(false)
	sel = null; mode = "idle"; rg = {}; atk_set = {}; plan = {}; opts = {}; moved = false; undo_ok = false; origin = null
	if hud: hud.hide_forecast()
	if field: field.clear_marks("path")
	if ways.size():
		ways = {}
		sea.show_ships(b.scenario as War)

## the pointer is on a company's tile: the company lights up where it stands, and nothing else moves
func _point_out(id: int) -> void:
	if wing: wing.point(b.unit_by_id(id) if id >= 0 else null)
	if _over >= 0 and _over != id and nodes.has(_over): (nodes[_over] as UnitNode).lift(0)
	_over = id
	if id >= 0 and nodes.has(id): (nodes[id] as UnitNode).lift(2)

## a company was picked off the roll at the side of the screen
func _from_roll(id: int) -> void:
	var u := b.unit_by_id(id)
	if not u or busy or hud.dialogue_open() or hud.modal or not nodes.has(id): return
	if aim_k != "": aim_stop()
	# lining up a blow, and wondering whether somebody else should strike it: the man under it stays where he is, and so does the picture if it can
	var foe: Unit = plan.get("t")
	if foe and (not foe.alive() or not nodes.has(foe.id) or not b.can_order(u) or HexMap.dist(u, foe) > 9): foe = null
	if foe == null: _bring_in(nodes[id].position)
	elif not _on_screen(nodes[id].position): rig.look_at_point(nodes[id].position.lerp(nodes[foe.id].position, 0.5))
	if b.can_order(u):
		await _select(u)
		if foe and sel == u and foe.alive() and atk_set.has(b.hex_of(foe).i): _plan_attack(u, foe)
	elif sel == null:
		info_unit = u
		_refresh()

## companies that marched and were let go of before they struck: id -> {turn, home: the hex they came from, on: whether
## the rules count them as having marched, sig: the field as it was while the march could be taken back, or ""}
var _waits := {}

## let go of a company that has marched. Its turn isn't over: it stands where it is and can be picked up again to strike.
## Only an order ends a company's turn (Done, a blow, Brace and the rest), or the end of ours
func _let_wait() -> void:
	var u := sel
	_waits[u.id] = {"turn": b.turn, "home": origin, "on": u.moved_now, "sig": b.world_sig(u) if undo_ok else ""}
	_clear_sel()
	busy = true
	b.after_action()        # what the march itself brought about: a shore reached, men met in the trees
	await _after()

## pick such a company up again where it was left: the blow is still to come, and the march can be taken back
## if nothing on the field has changed since
func _take_up(u: Unit) -> void:
	var w: Dictionary = _waits.get(u.id, {})
	_waits.erase(u.id)
	if u.paid < 0 or u.away or u.acted: return
	if not w.is_empty() and w.turn == b.turn and w.on == u.moved_now:
		moved = true
		mode = "act"
		origin = w.home
		undo_ok = w.sig != "" and w.sig == b.world_sig(u) and (b.unit_at(origin) == null or b.unit_at(origin) == u)
	elif u.moved_now:       # a battle saved in the middle of its orders
		moved = true
		mode = "act"

func _deselect() -> void:
	if sel and moved and not sel.acted:
		await _let_wait()
		if not b.over and sel == null and b.follow.is_empty(): hud.say_hint("They've marched and can still strike. Pick them again when you want them")
		return
	_clear_sel()
	info_unit = null
	_refresh()

func _commit_move(u: Unit, h: Cell) -> void:
	busy = true
	plan = {}
	hud.hide_forecast()
	field.clear_marks()
	undo_ok = b.order_move(u, h)
	if hud.hint_l.text == TAKEN_BACK: hud.say_hint("")
	_did(["select"] + (["command"] if u.paid > 0 else []))
	await play(b.take_events())
	busy = false
	if not u.alive() or b.over or u.acted: _clear_sel(); await _after(); return
	if u.paid < 0: _refresh(); return   # couldn't pay
	moved = true
	mode = "act"
	_refresh()

## Rome's lines: the fresh company takes the front and still has its blow to strike
func _step_through(u: Unit, o: Unit) -> void:
	if busy: return
	busy = true
	plan = {}
	hud.hide_forecast()
	field.clear_marks()
	if not b.relieve(u, o): busy = false; return
	_did(["fatigue", "maniples"])
	await play(b.take_events())
	busy = false
	if b.over: _clear_sel(); _refresh(); return
	origin = b.hex_of(u)
	undo_ok = false
	moved = true
	mode = "act"
	_refresh()

## choosing a landing: every shore the ships can reach is lit, and red where it would cost men
func _take_ship(u: Unit) -> void:
	ways = Sea.landings(b.scenario as War, u)
	if ways.is_empty(): hud.banner("Nowhere to land", "Every shore in reach is held or too close"); return
	mode = "sail"
	plan = {}
	Audio.sfx("click")
	rig.look_at_point(field.cell_pos(b.hex_of(u)), maxf(rig._goal_dist, 82.0))
	hud.banner("Choose a landing", "Lit shores are in reach. Red ones will cost you men.", "gold")
	_refresh()

func _plan_voyage(u: Unit, h: Cell) -> void:
	var w := b.scenario as War
	var way: Dictionary = ways[h.i]
	plan = {"dest": h}
	_marks()
	field.mark(h, "dest", "range")
	sea.show_ships(w, 0.0, way)
	var t := "Ashore in [b]%s[/b]. The fare is [b]%s[/b] drachmae.\n" % ["a turn" if int(way.turns) == 1 else "%d turns" % int(way.turns), War.dr(Sea.fare(u, w))]
	if way.towns.size():
		var names: Array = way.towns.map(func(i: int) -> String: return w.town_at(b.map.cells[i]).name)
		t += "[color=#ffb070]Boats from %s will catch you on the way. You'd lose about [b]%d[/b] strength.[/color]\n" % [" and ".join(names), Battle.jround(u.hp * float(way.loss))]
	var foe := Sea.held_beach(w, h, "A")
	if foe: t += "[color=#e0475a]%s stand by that beach. Your men would land shaken, with no orders that turn.[/color]\n" % foe.name
	t += "They carry two turns of food. After that they need a town of yours within %d hexes." % War.SUPPLY_R
	hud.show_order("Land near %s" % Sea.near_town(w, h), t, ["Set sail", func():
		var to := h.i
		_end_voyage(false)
		_simple(func(): Sea.embark(w, u, to, way))], _end_voyage)

func _end_voyage(again := true) -> void:
	ways = {}
	plan = {}
	mode = "move"
	hud.hide_forecast()
	sea.show_ships(b.scenario as War)
	if again: _refresh()

func _plan_attack(u: Unit, t: Unit) -> void:
	if u.away or PursuitView.strike(self, u, t): return
	var cur := b.hex_of(u)
	# a special order is struck from the place already chosen
	var best: Cell = plan.dest if opts.size() and plan.get("t") == t and plan.has("dest") else _safe_spot(u, t) if b.mode == "war" and u.rng.y > 1 and u.cls != "siege" and not moved else b.attack_spot(u, t, moved)
	if not best: _too_far(u, t); return
	if plan.get("t") != t: opts = {}
	plan = {"dest": best, "t": t}
	mode = "target"
	_crush_in = 0
	_plates_in = 0
	_marks()
	field.clear_marks("path")
	if best != cur:
		for c in b.path_to(rg, best): field.mark(c, "path", "path")
	field.mark(best, "dest", "path")
	field.mark(b.hex_of(t), "target", "path")
	var f := b.forecast_with(u, t, best, opts)
	f.bolt = Bolting.forecast(b, u, t, best, f)
	_stakes(f, u, t, best)
	feats.keep(f.bolt)
	var alts := []
	for ab in u.abs():
		if not b.can_strike_from(u, t, ab, best): continue
		var on: bool = opts.has(ab)
		alts.append([AB_NAME[ab], func(): opts = {} if on else {ab: true}; _plan_attack(u, t), ab, on, AB_TIP[ab]])
	var label := "Strike"
	if u.pitch: label = "Loose fire" if f.ranged else "Strike with fire"
	for k in opts: label = AB_NAME.get(k, label)
	if f.ranged and label == "Strike": label = "Shoot"
	f.bolt = f.bolt.map(func(x: Dictionary) -> String: return Bolting.words(b, x))
	if b.mode == "war" and u.hero and "He could fall here" in could_fall(u, best): f.fall = could_fall(u, best)
	if b.mode == "war":
		var town := Standing.town_of(b.scenario as War, t)
		if town.size() and f.kill_p < 0.95: f.town = FreeTowns.beware(b.scenario as War, u, best, u.hp - (float(f.c.dmg) if f.c else 0.0), town, float(f.a.dmg))
	if b.mode == "war" and best != cur and b.garrison(u): f.town = f.get("town", []) + ["They'll leave %s with nobody in it" % (b.scenario as War).town_at(cur).name]
	if u.paid < 0 and b.cost(u) > 1: label += " · %d command" % b.cost(u)
	hud.show_forecast(u, t, f, [label, func(): _do_attack(u, t, best), cant_pay(u)], alts, _drop_plan)
	_clear_ground([best, b.hex_of(t), cur])
	_teach_forecast(f)

## what an order for this company is short of, or ""
func cant_pay(u: Unit) -> String:
	return "" if u.paid >= 0 or b.cp >= b.cost(u) else "Needs %d command" % b.cost(u)

## one of theirs was picked out and this company can't strike it this turn: a few words why
func _too_far(u: Unit, t: Unit) -> void:
	var why := "Out of reach this turn"
	if u.away: why = "They've struck. They can only fall back now"
	elif u.cls == "siege" and u.moved_now: why = "Engines can't move and shoot in one turn"
	elif HexMap.dist(u, t) < u.rng.x: why = "Too close for %s to shoot" % called(u)
	elif not Gifts.strikes_into(b.scenario as War, u, b.hex_of(u), b.hex_of(t)) if b.mode == "war" else false: why = "Only one company a turn can strike into %s" % (b.scenario as War).town_at(b.hex_of(t)).name
	elif u.rng.y > 1 and (rg.values() if not moved and u.cls != "siege" else [{"h": b.hex_of(u)}]).any(func(x: Dictionary) -> bool: return HexMap.dist(x.h, t) >= b.range_of(u, x.h).x and HexMap.dist(x.h, t) <= b.range_of(u, x.h).y): why = "No clear shot at them this turn"
	elif moved: why = "Out of reach from here"
	hud.say_hint(why)
	_hint_until = Time.get_ticks_msec() + 4000

## Bows and javelins shoot from where the least can be done to them next turn, among the places the shot is worth taking
## from. The rules' own choice (Battle.attack_spot) looks only at the blow
func _safe_spot(u: Unit, t: Unit) -> Cell:
	var l: Array = []
	for i: int in rg:
		var c: Cell = rg[i].h
		if b.unit_at(c) != null and c != b.hex_of(u) or not t in b.targets_from(u, c): continue
		var f := b.forecast(u, t, c)
		l.append([(30.0 if c == b.hex_of(u) and b.garrison(u) else 0.0) + f.a.dmg + f.kill_p * 50.0 - (f.c.dmg * 0.8 if f.c else 0.0) + b.terr_def(c, u) * 15.0 - float(rg[i].c) * 0.3, c])
	if l.is_empty(): return b.attack_spot(u, t, moved)
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or x[0] == y[0] and (x[1] as Cell).i < (y[1] as Cell).i)
	for x: Array in l.slice(0, 24): x[0] -= float(b.danger_at(u, x[1]).get("dmg", 0))
	l = l.slice(0, 24)
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or x[0] == y[0] and (x[1] as Cell).i < (y[1] as Cell).i)
	return l[0][1]

## the hexes a decision is about are not to lie behind the panel that asks for it: the view moves over until they don't
func _clear_ground(cells: Array[Cell]) -> void:
	if hud.auto or hud.narrow: return
	var pts: Array[Vector3] = []
	for c in cells: pts.append(field.cell_pos(c))
	for i in 2: await get_tree().process_frame       # the panel knows its height by then
	if not is_inside_tree() or not hud.forecast.visible: return
	var room := hud.forecast.get_global_rect()
	for turn in 3:
		var need := 0.0
		for p in rig.seen_from_goal(pts): if room.grow_individual(46.0, 30.0, 400.0, 46.0).has_point(p): need = maxf(need, p.x - room.position.x + 46.0)
		if need <= 0.0: return
		var deep := rig.cam.global_position.distance_to(pts[0])
		var yaw := rig._goal_yaw
		rig._goal_target += Vector3(cos(yaw), 0, -sin(yaw)) * need * 2.0 * deep * tan(deg_to_rad(rig.cam.fov) * 0.5) / get_viewport().get_visible_rect().size.y

## what a blow does beyond the two companies, under the names the forecast panel reads (Hud.beyond): how much comes off
## their army, whether that breaks it, and whether it takes our men off the spear with somebody of his near enough to have it
func _stakes(f: Dictionary, u: Unit, t: Unit, from: Cell) -> void:
	var s := b.stakes(u, t, from, f)
	f.heart = float(s.army.n)
	f.breaks = bool(s.army.breaks)
	f.may = float(s.army.p) if s.army.may else 0.0
	f.ends = b.mode == "war" and s.army.get("ends", false)
	f.says = s.says
	f.theft = Rivals.words(b, u, t, f) if Rivals.touches(b, t) == "theft" else ""
	f.leaves_spear = bool(s.leaves_spear) and int(s.spear_risk) > 0

func _do_attack(u: Unit, t: Unit, dest: Cell) -> void:
	if busy: return
	busy = true
	hud.hide_forecast()
	field.clear_marks()
	var o := opts.duplicate()
	_did(["select", "forecast"] + (["ability"] if o.size() else []) + (["command"] if u.paid < 0 else []) + (["press"] if HexMap.dist(dest, t) == 1 and b.pressed(t, dest) > 0 else []))
	if b.order_attack(u, t, dest, o):
		_clear_sel()
	await play(b.take_events())
	busy = false
	await _after()

## after any order: doctrine picks, then refresh
func _after() -> void:
	busy = true
	await play(b.take_events())
	while b.pending_traits.size():
		var p: Dictionary = b.pending_traits.pop_front()
		var u := b.unit_by_id(int(p.id))
		if not u or not u.alive(): continue
		var ops := []
		for k in p.options:
			var td := DB.trait_def(k)
			ops.append([td.n, td.d, td.ic])
		var i := await hud.choose("%s reached level %d" % [u.name, u.lvl], "Choose a drill for them. The other one stays closed unless you pay to drill them again in camp.", ops)
		b.give_tr(u, p.options[i])
		await play(b.take_events())
	while PursuitView.asking(b) and not b.over:
		_autosave()       # closing the game here loses neither the victory nor the choice
		_sync()
		if b.mode == "war": await _let_finish(5.0)
		PursuitView.choose(b, await PursuitCards.ask(self))
		await play(b.take_events())
	if falls and not b.over and b.phase == "player": await falls.ask()
	if counsel and not b.over and b.phase == "player": await counsel.ask()
	if b.mode == "war" and not b.over and b.phase == "player":
		var pe: Dictionary = (b.scenario as War).pending_event()
		if not pe.is_empty():
			var ops := []
			for n in pe.o.size():
				var o: Variant = pe.o[n]
				if pe.d.size() > n: ops.append([str(o).get_slice(" · ", 0), pe.d[n]]); continue
				var parts := str(o).split(" · ")
				var sub := ""
				if parts.size() > 1: sub = "You gain %s drachmae" % parts[1].trim_prefix("+") if parts[1].begins_with("+") else "Costs %s drachmae" % parts[1]
				ops.append([parts[0], sub])
			_autosave()       # closing the game here loses neither the turn nor the choice
			await _let_finish(5.0)
			if war_ui: war_ui.close()       # a town's page left open would lie on the question for a moment
			var i := await hud.choose(pe.t, pe.b, ops)
			var said := (b.scenario as War).resolve_event(i)
			await play(b.take_events())
			if said != "": hud.banner(said.split(".")[0], "", "gold")
		await PeaceView.callers(self)
	busy = false
	_refresh()
	if b.phase == "player" and not b.over:
		for x in b.side_units("A"):
			if x.away and b.can_order(x) and b.follow.is_empty() and sel == null:
				await _select(x)
				hud.say_hint("They can fall back up to 2 hexes, or hold")
				return
		if PursuitView.told(self): return
		_offer_ground()
		var left := false
		for x in b.side_units("A"):
			if not x.acted and not x.routed and not x.king and Rivals.obeys(b, x): left = true
		if not left: hud.banner("All orders given", "End the turn when you're ready", "gold")

## the ground is won: step into it, or hold the line where it stands. Any other order lets it go
func _offer_ground() -> void:
	var u := Ground.who(b)
	if not u or u.side != "A" or preview: return
	var to: Cell = b.map.cells[int(b.follow.i)]
	field.mark(to, "dest", "path")
	var foes := 0
	for n in b.map.neighbors(to):
		var o := b.unit_at(n)
		if o and o.side != "A" and not o.routed: foes += 1
	var them := "him" if u.hero or u.king else "them"
	var t := "%s can take the ground %s won. It costs no command.\n" % [u.name, "he's" if them == "him" else "they've"]
	t += "[color=#e0a080]%s would be next to %s there.[/color]\n" % ["One enemy company" if foes == 1 else "%d enemy companies" % foes, them] if foes else "No enemy would be next to %s there.\n" % them
	var gain := roundi((b.terr_def(to, u) - b.terr_def(b.hex_of(u), u)) * 100)
	if gain: t += "[color=%s]Defence there is %d%% %s.[/color]\n" % ["#8fcf6a" if gain > 0 else "#e0a080", absi(gain), "better" if gain > 0 else "worse"]
	var into := (b.scenario as War).town_at(to) if b.mode == "war" else {}
	if into.get("side", "A") == "A": into = {}
	if into.size(): t += "[color=#8fcf6a]%s[/color]\n" % ("%s has walls. They can go in and wait for it to give up." % into.name if War._i((b.scenario as War).bld(into).get("walls", 0)) > 0 else "There's nobody left to keep %s out of %s." % [them, into.name])
	var on := []
	var next := Ground.beyond(b)
	if next.size():
		var names := next.map(func(x: Unit) -> String: return x.name)
		var ok := b.mom >= Ground.ON_MOM
		t += "[color=#8fc8ff]Or charge on through the gap and strike %s this turn. It costs %d momentum and tires them, and they'll stand out ahead of your line.%s[/color]\n" % [names[0] if names.size() == 1 else "one of %d companies" % names.size(), Ground.ON_MOM, "" if ok else " You have %d." % b.mom]
		on = ["Charge on · %d momentum" % Ground.ON_MOM, _charge_on, ok]
	if into.size() and War._i((b.scenario as War).bld(into).get("walls", 0)) > 0:
		var war := b.scenario as War
		var no := Fall.cant_carry(war, u, into)
		var men := Fall.toll(war, u, into)
		t += "[color=#8fc8ff]%s[/color]\n" % ("Or go over the walls with ladders and have the town today. It costs about %d of their %d. %s" % [men, roundi(u.hp), "The general is near enough to hold them afterwards." if Fall.held_back(war, u) else "They'll sack it, because the general isn't within %d hexes to stop them." % Fall.NEAR] if no == "" else "Nobody's going over the walls today. %s." % no)
		on = ["Over the walls · lose %d" % men, _step_in.bind(u, true), no == ""]
	hud.show_order("Into %s?" % into.name if into.size() else "The gap is open" if on.size() else "Step forward?", t, ["Go in" if into.size() else "Step forward", _step_in.bind(u, false)], _hold_line, "Hold the line", on)
	_clear_ground([to, b.hex_of(u)])

func _step_in(u: Unit, walls: bool) -> void:
	if busy: return
	busy = true
	hud.hide_forecast()
	field.clear_marks()
	Ground.step_up(b)
	if walls: Fall.carry(b.scenario as War, u, true)
	b.after_action()
	await play(b.take_events())
	busy = false
	await _after()

func _hold_line() -> void:
	b.follow = {}
	hud.hide_forecast()
	field.clear_marks("path")
	_refresh()

## through the gap and straight into the next one: the company keeps its orders for one more blow
func _charge_on() -> void:
	if busy: return
	var u := Ground.who(b)
	if u == null: return
	busy = true
	hud.hide_forecast()
	field.clear_marks()
	var ok := Ground.charge_on(b)
	b.after_action()
	await play(b.take_events())
	busy = false
	if not ok or b.over or not b.can_order(u):
		await _after()
		return
	await _select(u)
	mode = "act"
	moved = true
	_refresh()
	hud.say_hint("Pick someone to strike")

func _simple(fn: Callable) -> void:
	if busy: return
	busy = true
	var u := sel
	fn.call()
	if u and u.acted: _clear_sel()
	await play(b.take_events())
	busy = false
	await _after()

## right click and Escape take back the last thing chosen: the aim, then the blow being weighed, then the march, then the
## company. Neither one ever ends a company's turn. Returns true when there was something to take back
func _back_out() -> bool:
	if preview or not hud or hud.dialogue_open() or hud.modal: return false
	if general.back_out(): return true
	if wing.close(): return true
	if war_ui and war_ui.is_open(): war_ui.close(); return true
	if busy or b.over: return false
	hud.calm_end()
	if aim_k != "": aim_stop()
	elif b.phase == "player" and b.follow.size() and hud.forecast.visible and not plan.has("t"): _hold_line()
	elif sel and mode == "sail": _end_voyage()
	elif sel and plan.size(): _drop_plan()
	elif sel and moved and undo_ok: _undo()
	elif sel: _deselect()
	elif info_unit and hud.card.visible: info_unit = null; _refresh()
	else: return false
	return true

## the blow being weighed, or the hex a first tap picked out, is put aside. The company keeps its orders
func _drop_plan() -> void:
	plan = {}
	opts = {}
	_crush_in = 0
	mode = "act" if moved else "move"
	hud.hide_forecast()
	field.clear_marks("path")
	_marks()

func _undo() -> void:
	if busy or not sel or not undo_ok or not origin: return
	var u := sel
	busy = true
	b.order_undo(u, origin)
	await play(b.take_events())
	busy = false
	await _select(u)
	if sel == u: hud.say_hint(TAKEN_BACK)

func _end_turn() -> void:
	aim_stop()
	hud.hover_tip("")
	if drawing:
		if not busy: _drawn.emit()
		return
	if royal.throwing: royal.go(); return
	if _computer: toggle_hurry(); return
	if busy and b.phase == "player" and not b.over and not _ending and not hud.dialogue_open() and not hud.modal:
		# pressed while a blow is still being shown: it is remembered, the button says so, and a second press takes it back
		_end_asked = not _end_asked
		Audio.sfx("click")
		hud.end_heard(_end_asked)
		return
	if busy or b.phase != "player" or b.over: return
	_ending = true
	await _end_it()
	_ending = false

var _ending := false          ## End turn has been pressed and the turn isn't back with the player yet
var _end_asked := false       ## it was pressed while something of ours was still being shown

## what was asked for during a blow is done once the field is the player's again
func _end_when_free() -> void:
	if busy or drawing or royal.throwing or _computer: return
	_end_asked = false
	hud.end_heard(false)
	if b.phase != "player" or b.over or hud.dialogue_open() or hud.modal: return
	_end_turn()

func _end_it() -> void:
	var chasing := WarPursuit.running(b)      # then the button only calls them in
	if sel and moved and not sel.acted:
		var prev := sel
		_clear_sel()
		b.finish_unit(prev)
		await _after()
		if b.over: return
	if chasing:
		if WarPursuit.running(b): await PursuitView.call_off(self)
		return
	if hud.asking_end and not hud.auto and not hud.meant_it(): return
	if b.mode == "war" and not hud.auto and not hud.asking_end and OurMan.edge(b).get("him", false):
		hud.ask_end_word("%s could be taken.\nEnd the turn?" % b.hero_name, "One more company lost and this army breaks, and %s would run with it. Get him out of the fight, or put somebody fresh in it." % b.hero_name)
		var h := b.hero_of("A")
		if nodes.has(h.id): _bring_in(nodes[h.id].position)
		return
	if b.mode == "war" and not hud.auto and not hud.asking_end and _worth_asking():
		hud.ask_end(b.cp)
		return
	if not hud.auto and not hud.asking_end and Rivals.loose_words(b) != "":
		# he gave his word on this one, so he hears what it costs before it's done
		var far := Rivals.loose(b)
		hud.ask_end_word("You'd lose %d morale.\nEnd the turn?" % Rivals.COST, Rivals.loose_words(b))
		if nodes.has(far.id): _bring_in(nodes[far.id].position)
		wing.marks()
		return
	hud.calm_end()
	_clear_sel()
	if forks.here: forks.leave_view()
	_wishes(false)
	_over = -1
	hud.show_tip(null)
	info_unit = null; hud.show_unit(null, b)          # nobody reads one enemy's card while the armies move
	busy = true
	hud.end_heard(true)          # the enemy's turn is thought out before any of it is shown
	field.clear_marks()
	hud.set_warning("")
	_teach_end_turn()
	await b.end_player_turn()
	_computer = true
	_apply_hurry()
	await play(b.take_events())
	_computer = false
	_apply_hurry()
	busy = false
	if b.over: return
	_not_the_sea()
	await _after()
	_autosave()

## in War a turn that would open on empty sea or on nobody of yours opens on the general
func _not_the_sea() -> void:
	if b.mode != "war": return
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return nodes.has(u.id))
	if ours.is_empty() or ours.any(func(u: Unit) -> bool: return nodes[u.id].position.distance_to(rig._goal_target) < rig._goal_dist * 0.6): return
	var h := b.hero_of("A")
	rig.look_at_point(nodes[(h if h and nodes.has(h.id) else ours[0]).id].position)

## has he command left that somebody without an order could use on an enemy within reach?
func _worth_asking() -> bool:
	if b.cp <= 0: return false
	for u in b.on_their_own():
		if b.cost(u) > b.cp: continue
		if not b.side_units("B").any(func(o: Unit) -> bool: return not o.unseen and HexMap.dist(u, o) <= u.mv + u.rng.y): continue
		if b.targets_from(u, b.hex_of(u)).any(func(o: Unit) -> bool: return o.side == "B"): return true
		var from := b.move_range(u)
		for i: int in from: if b.targets_from(u, from[i].h).any(func(o: Unit) -> bool: return o.side == "B"): return true
	return false

# ------------------------------------------------------------------ what they'll do untold

const STANDING := {
	"with": ["Stay with the army", "horn", "Without orders they keep near %s, or in the fight they're in, and strike when it pays."],
	"hold": ["Hold here", "hold", "Without orders they stand where they are and strike only what is beside them."],
	"advance": ["Go at them", "strike", "Without orders they go for the enemy wherever he is."]}

## one button that says what this company does when it is left without orders, and goes on to the next of the three
func _standing_action(u: Unit) -> Array:
	var is_now := Standing.of(u)
	var to: String = STANDING.keys()[(STANDING.keys().find(is_now) + 1) % STANDING.size()]
	return [STANDING[is_now][0], func() -> void:
		if busy: return
		Standing.give(b, u, to)
		_did(["standing"])
		Audio.sfx("click")
		b.take_events()
		_refresh(), true, "%s Press for %s." % [STANDING[is_now][2].replace("%s", b.hero_name), STANDING[to][0]], STANDING[is_now][1]]

var _wish: MeshInstance3D = null
var _wish_all := false
## faint arrows on the ground: with the pointer on End turn for everybody without an order, and in War for the chosen company
## too, where it will go by itself and whom it will strike
func _wishes(all: bool) -> void:
	_wish_all = all
	_draw_ahead()

## the arrows and the line round the general. What everybody means to do takes the rules several pictures to work out with a big
## army, so it comes after the hexes and the cards, a company at a time, and what was drawn before goes at once
var _ahead := 0
var _ahead_for := []        ## what the arrows there now, or on their way, were asked for
func _draw_ahead() -> void:
	var idle := preview or b.phase != "player" or busy or drawing or (sel == null or b.mode != "war") and not _wish_all
	var now := [] if idle else [sel.id if sel else 0, _wish_all, mode, moved, aim_k, plan.is_empty(), hud.auto, Standing._key(b, Standing.pending(b))]
	if now == _ahead_for and not idle: return
	_ahead_for = now
	_ahead += 1
	for m: MeshInstance3D in [_wish, _voice]: if is_instance_valid(m): m.queue_free()
	_wish = null; _voice = null
	if idle: return
	if DisplayServer.get_name() != "headless":
		var mine := _ahead
		await own_picture()
		if mine != _ahead or not is_inside_tree() or b.over: return
		_draw_voice()
		if _untold().is_empty() or not await Standing.plan_slowly(b, func() -> bool: return mine != _ahead or busy):
			if mine == _ahead: _ahead_for = []
			return
		if mine != _ahead or not is_inside_tree() or b.over: return
	else: _draw_voice()
	_draw_wishes()

## whose arrows are wanted just now
func _untold() -> Array[Unit]:
	var who: Array[Unit] = []
	if b.phase != "player" or b.over or busy or aim_k != "": return who
	if WarPursuit.running(b) or WarPursuit.asking(b) if b.mode == "war" else Pursuit.on(b): return who
	if _wish_all: who = b.on_their_own()
	if not _wish_all and b.mode == "war" and sel and not moved and plan.is_empty() and mode == "move" and sel in b.on_their_own(): who.append(sel)
	return who

func wishes() -> Array:
	var out: Array = []
	for u in _untold():
		var x := Standing.will_do(b, u)
		out.append([u, x.go, b.unit_by_id(int(x.strike)) if int(x.strike) >= 0 else null])
	return out

func _draw_wishes() -> void:
	if hud.auto: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var some := false
	for x: Array in wishes():
		var from := b.hex_of(x[0])
		var to: Cell = x[1]
		if to and to != from: _arrow(st, field.cell_pos(from), field.cell_pos(to), 0.34, Color(1.0, 0.95, 0.8, 0.62)); some = true
		if x[2]: _arrow(st, field.cell_pos(to if to else from), field.cell_pos(b.hex_of(x[2])), 0.42, Color(1.0, 0.38, 0.24, 0.72)); some = true
	if not some: return
	_wish = _painted(st)

var _paint: StandardMaterial3D = null      ## kept: when the last thing that wore it goes, the graphics card would put it together afresh for the next
func _painted(st: SurfaceTool) -> MeshInstance3D:
	if _paint == null: _paint = _paint_new()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

static func _paint_new() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 4
	return m

## a flat arrow over the ground, from a little outside the one hex to a little inside the other. It goes straight from the
## height of the one to the height of the other: laid over every crag between them it looked like smoke
func _arrow(st: SurfaceTool, a: Vector3, z: Vector3, wide: float, col: Color) -> void:
	var way := Vector3(z.x - a.x, 0, z.z - a.z)
	var long := way.length()
	if long < 1.0: return
	way /= long
	var side := way.cross(Vector3.UP) * wide
	var at := func(d: float, k: float) -> Vector3:
		var p := a + way * d + side * k
		p.y = lerpf(maxf(a.y, Field.WATER_Y), maxf(z.y, Field.WATER_Y), d / long) + 0.35 + sin(PI * d / long) * long * 0.05
		return p
	var from := 1.5
	var tip := long - 0.9
	var neck := tip - 1.4
	var n := maxi(2, ceili((neck - from) / 0.8))
	var tri := func(p: Array) -> void:
		for v: Array in p: st.set_color(Color(col, v[1])); st.add_vertex(v[0])
	for i in n:
		var d0 := lerpf(from, neck, float(i) / n)
		var d1 := lerpf(from, neck, float(i + 1) / n)
		var a0 := col.a * lerpf(0.25, 1.0, float(i) / n)
		var a1 := col.a * lerpf(0.25, 1.0, float(i + 1) / n)
		tri.call([[at.call(d0, -1), a0], [at.call(d0, 1), a0], [at.call(d1, 1), a1], [at.call(d0, -1), a0], [at.call(d1, 1), a1], [at.call(d1, -1), a1]])
	tri.call([[at.call(neck, -2.7), col.a], [at.call(neck, 2.7), col.a], [at.call(tip, 0), col.a]])

## the ground in which the general's voice carries, as a thin line round it, when the chosen company stands outside
var _voice: MeshInstance3D = null
func _draw_voice() -> void:
	var h := b.hero_of("A") if b.mode == "war" and b.phase == "player" and not preview else null
	if h == null or sel == null or sel.hero or sel.paid >= 0 or b.in_radius(sel) or b.cost(sel) < 2: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rad := b.cmd_radius()
	var here := b.hex_of(h)
	for c in b.map.within(here, rad):
		var m := field.cell_pos(c)
		for k in 6:
			var way := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
			var on := field.cell_at_world(m.x + way.x * HexMap.HW, m.z + way.z * HexMap.HW)
			if on and HexMap.dist(on, here) <= rad: continue
			var mid := m + way * HexMap.HW * 0.5
			var side := Vector3(-way.z, 0, way.x) * HexMap.HR * 0.5
			var q: Array = []
			for s: Array in [[-1.0, 0.0], [1.0, 0.0], [1.0, 0.24], [-1.0, 0.24]]:
				var p: Vector3 = mid + side * s[0] - way * s[1]
				p.y = maxf(field.height_at(p.x, p.z), Field.WATER_Y) + 0.3
				q.append(p)
			for i: int in [0, 1, 2, 0, 2, 3]: st.set_color(Color(1.0, 0.82, 0.4, 0.6)); st.add_vertex(q[i])
	_voice = _painted(st)

# ------------------------------------------------------------------ refresh

## hexes the enemy companies near `u` could strike next turn: the red beads in its reach
var _hot: Dictionary = {}
var _hot_for := ""
func _find_hot(u: Unit) -> void:
	if _marks_due: _hot.clear(); _hot_for = ""; return
	var key := "%d/%d/%d" % [u.id, b.turn, b.units.reduce(func(s: int, o: Unit) -> int: return (s * 31 + o.q * 97 + o.r * 7 + (1 if o.alive() else 0)) % 1000003, 7)]
	if key == _hot_for: return
	_hot_for = key
	_hot.clear()
	if Foe.on(b):
		# a general with a plan has told his companies where to go: the beads go by the same orders
		var all := b.danger_hexes()
		for i: int in all: if rg.has(i): _hot[i] = true
		return
	var mine := b.hex_of(u)
	for o in b.units:
		if not o.alive() or o.side == u.side or o.routed or o.duped or o.ai == "watch": continue
		if HexMap.dist(b.hex_of(o), mine) > 12: continue
		var from := b.move_range(o)
		for f in from:
			var vh: Cell = from[f].h
			var r := b.range_of(o, vh)
			for c in b.map.within(vh, r.y):
				if rg.has(c.i) and not _hot.has(c.i) and HexMap.dist(vh, c) >= r.x: _hot[c.i] = true

func _marks() -> void:
	if b.mode == "war" or _wish_all or is_instance_valid(_wish): _draw_ahead()
	if wing: wing.marks()
	field.clear_marks("range")
	field.clear_marks("threat")
	_marks_due = _too_soon() and (show_threats or sel != null)
	if show_threats and b.phase == "player" and not _marks_due:
		for i in b.danger_hexes():
			if b.map.cells[i].cost() < 99: field.mark(b.map.cells[i], "danger", "threat")
	if sea and b.phase == "player":
		# the shore an enemy fleet is making for
		for s: Dictionary in Sea.ships(b.scenario as War, "B"): field.mark(b.map.cells[int(s.to)], "target", "threat")
	_runs = {}
	royal.marks()
	pieces.marks()
	feats.marks()
	if once: once.marks()
	if aim_k in KingOrders.AIMS: royal.aim_marks(); return
	if aim_k in PieceB.AIMS: feats.aim_marks(); return
	if aim_k in OnceView.AIMS: once.aim_marks(); return
	if aim_k == "favour": wing.aim_marks(); return
	if aim_k != "" and aim_k != "face":
		var h := b.hero_of("A")
		for c in _aim_at: field.mark(c, "target" if DB.skill(aim_k).tgt == "foe" else "move", "range")
		if aim_first: field.mark(b.hex_of(aim_first), "sel", "range")
		elif h: field.mark(b.hex_of(h), "sel", "range")
		return
	if not sel: return
	if mode == "sail":
		for i: int in ways:
			field.mark(b.map.cells[i], "target" if float(ways[i].loss) > 0 or Sea.held_beach(b.scenario as War, b.map.cells[i], "A") else "move", "range")
		field.mark(b.hex_of(sel), "sel", "range")
		return
	if mode == "move" or (mode == "target" and not moved):
		_find_hot(sel)
		_find_runs()
		for i: int in _runs: if i != b.hex_of(sel).i and rg.has(i): field.mark(b.map.cells[i], "run", "range")
		for k in rg:
			var c: Cell = rg[k].h
			if c == b.hex_of(sel): continue
			field.mark(c, "move", "range")
			if _hot.has(c.i): field.mark(c, "zone", "range")
		for i in atk_set:
			var o := b.unit_at(b.map.cells[i])
			if o and o.side != "A": field.mark(b.map.cells[i], "target", "range")
			elif _enemy_gate(b.map.cells[i]): field.mark(b.map.cells[i], "target", "range")
	else:
		for t in b.targets_from(sel, b.hex_of(sel)): field.mark(b.hex_of(t), "target", "range")
		for g in b.struct_targets(sel, b.hex_of(sel)): field.mark(g, "target", "range")
	field.mark(b.hex_of(sel), "sel", "range")

var _intent_for := 0        ## the state of the battle the enemy's intent was last worked out for
var _reading := 0           ## which reading of the enemy is under way; a newer one puts an older one aside

## Reading the enemy's mind is the dearest thing done after an order, so it is done over the next few pictures and
## shown when it is ready. Picking companies up and down doesn't change it.
func _read_enemy() -> void:
	var now := b.world_hash()
	if now == _intent_for and not b.intent.is_empty(): return
	_intent_for = now
	_reading += 1
	var mine := _reading
	if b.intent.is_empty() or DisplayServer.get_name() == "headless": b.compute_intent(); return
	_read_now = true
	var whole := await b.compute_intent_slowly(func() -> bool: return mine != _reading or b.over or b.phase != "player")
	await _breathe()
	if mine != _reading: return          # the newer one goes on
	_read_now = false
	if not whole or not is_inside_tree(): return
	if _marks_due and not busy: _marks()
	_show_intent()

var _read_now := false       ## is he being read at this moment
var _marks_due := false      ## the red hexes wait for it
## what the danger display needs is part of that reading. While it's under way nobody asks for it all at once
func _too_soon() -> bool: return _read_now and not b.knows_danger()

## the figure for Menon and for the king takes the rules as long as a picture or two does to draw. So each has a picture to
## himself, and only when it can matter: somebody means to strike him, or enough of them are near to bring him down
var _weighing := false
func _weigh() -> void:
	if _weighing or _too_soon() or b.phase != "player" or b.over or Pursuit.on(b): return      # the end of the reading asks again
	_weighing = true
	var told := false
	for u: Unit in [b.hero_of("A"), King.unit(b)]:
		if u == null or not u.alive() or _most.has(u.id) and _most[u.id][0] == b.world_hash() or not _in_danger(u): continue
		if DisplayServer.get_name() != "headless":
			await own_picture()
			if not is_inside_tree() or busy or _too_soon() or b.phase != "player" or b.over or not u.alive(): break
		most_on(u)
		told = true
	_weighing = false
	if told and is_inside_tree(): _show_intent()

func _in_danger(u: Unit) -> bool:
	if int(b.intent.get("hits", {}).get(u.id, 0)) > 0: return true
	var sum := 0.0
	for e in b.side_units("B"):
		if e.routed or HexMap.dist(e, u) > e.mv + maxi(e.rng.y, 1) + 2: continue
		var from := b.hex_of(e)
		sum += maxf(b.calc(e, u, from, false).dmg, b.calc(e, u, from, true).dmg if e.rng.y > 1 else 0.0) * 1.6
	return sum >= u.hp

## an army of yours that's a company from running, said before anything else when your general is in it
func _edge(other: String) -> String:
	var x := OurMan.edge(b) if b.phase == "player" else {}
	if x.is_empty() or other != "" and not x.him: return other
	return "One more company lost and this army breaks%s" % (". %s is in it, and they could take him" % b.hero_name if x.him else "")

func _show_intent() -> void:
	_weigh()
	var red := feats.warning(_edge(royal.warning())) if not Pursuit.on(b) else ""
	hud.set_warning(red if red != "" or Pursuit.on(b) else royal.softer, red == "")
	_intent_badges()
	_intent_arcs()

## the rules think for at most this long before the next picture is drawn
const THINK_US := 5000
const TAKEN_BACK := "The march is taken back"
var _drew_at := 0

func _breathe() -> void:
	if DisplayServer.get_name() == "headless" or Time.get_ticks_usec() - _drew_at < THINK_US: return
	await own_picture()
	_drew_at = Time.get_ticks_usec()

var _line: Array[int] = []      ## who is waiting for a picture of his own, the first of them first
var _tickets := 0
var _taken := -1                ## the picture somebody has already had
## Reading the enemy, weighing up Menon, the advice and the saving each take the best part of a picture, and two of them in
## one are seen as a stumble. So they stand in line, one to a picture. The panels go before any of them: what the player has
## just done shows before what the enemy makes of it
func own_picture() -> void:
	if DisplayServer.get_name() == "headless": return
	_tickets += 1
	var mine := _tickets
	_line.append(mine)
	await get_tree().process_frame
	while is_inside_tree() and (_line[0] != mine or _taken == Engine.get_process_frames() or _panels_due >= Engine.get_process_frames()):
		await get_tree().process_frame
	_line.erase(mine)
	_taken = Engine.get_process_frames()

func _refresh() -> void:
	if preview or not hud: return
	if drawing: _draw_refresh(); return
	if royal.throwing: royal.refresh(); return
	_refresh_field()
	_panels_soon()

## the hexes light up at once, the card and the orders come in the next picture and the rest in the one after: all of it
## together is too much for one. Straight away where nothing is drawn
var _owed := 0
var _panels_due := -9        ## the picture the last part of them came in, or is to come in at the soonest
func _panels_soon() -> void:
	if busy or DisplayServer.get_name() == "headless": _refresh_panels(); return
	_owed += 1
	var mine := _owed
	for part: Callable in [_refresh_card, _refresh_top, _refresh_rest]:
		_panels_due = Engine.get_process_frames() + 1
		await get_tree().process_frame
		while pressing and mine == _owed and is_inside_tree(): await get_tree().process_frame
		# a newer one does it all again, and whatever made us busy ends with one of its own
		if mine != _owed or not is_inside_tree() or busy or not hud or drawing or royal.throwing: return
		part.call()

func _refresh_field() -> void:
	if preview or not hud or drawing or royal.throwing: return
	hud.set_top(b, b.scenario.objective() if b.scenario else "")
	_read_enemy()
	_marks()

func _refresh_panels() -> void:
	if preview or not hud: return
	if drawing: _draw_refresh(); return
	if royal.throwing: return
	_refresh_card()
	_refresh_top()
	_refresh_rest()

func _refresh_card() -> void:
	_number()            # before the orders are written: they name companies by it
	var shown: Unit = sel if sel else info_unit
	if shown and not shown.alive(): shown = null; info_unit = null
	hud.show_unit(shown, b)
	hud.set_actions(_actions())
	feats.panels()

func _refresh_top() -> void:
	if war_ui: war_ui.refresh()
	hud.set_commands(Commands.known(b).map(func(k: String) -> Array: return [k, Commands.why_not(b, k)]) if b.phase == "player" and b.hero_of("A") else [], aim_k)
	hud.set_roll(b, sel, func(u: Unit) -> bool: return b.can_order(u) and (u.paid >= 0 or b.cp >= b.cost(u)),
		func(u: Unit) -> int: return nodes[u.id]._class_icon() if nodes.has(u.id) else 0, func(u: Unit) -> int: return number_of(u.id))
	_show_intent()

func _refresh_rest() -> void:
	PursuitView.dress(self)
	_sync()
	if not Pursuit.on(b) and not PursuitView.running(b): _teach()

var _badges: Array[Node] = []
func _intent_badges() -> void:
	for n in _badges: n.queue_free()
	_badges.clear()
	if b.phase != "player": return
	for id in b.intent.hits:
		var u := b.unit_by_id(int(id))
		if not u or not nodes.has(u.id): continue
		var l := Label3D.new()
		var most := int(most_on(u, false).dmg) if u.hero or u.king else int(b.intent.hits[id])
		l.text = "Threat %d" % most
		l.font = UIKit.heavy_font
		l.font_size = 44
		l.pixel_size = 0.016
		l.modulate = Color("#ff7a5a") if u.hp > most else UIKit.RED
		l.outline_size = 16
		l.outline_modulate = Color(0.1, 0.03, 0.02)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		# over the name bars, and moved clear of them besides (_spread_plates)
		l.render_priority = 13
		l.outline_render_priority = 12
		l.position = nodes[u.id].position + Vector3(0, 4.3 if not u.mounted else 5.0, 0)
		l.visible = show_threats or u.hero or u.king
		add_child(l)
		_badges.append(l)

## with Threats on, an arc runs from each enemy to the company he means to strike
var _arcs: MeshInstance3D
func _intent_arcs() -> void:
	if _arcs: _arcs.queue_free(); _arcs = null
	if not show_threats or b.phase != "player" or b.intent.list.is_empty(): return
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	for x: Dictionary in b.intent.list:
		var a: UnitNode = nodes.get(int(x.e))
		var z: UnitNode = nodes.get(int(x.t))
		if not a or not z: continue
		var p0 := a.position + Vector3(0, 2.0, 0)
		var p1 := z.position + Vector3(0, 2.0, 0)
		var side := (p1 - p0).cross(Vector3.UP).normalized()
		var up := clampf(p0.distance_to(p1) * 0.22, 1.5, 6.0)
		var fat := clampf(float(x.dmg) / 40.0, 0.55, 1.3)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
		for i in 21:
			var k := i / 20.0
			var p := p0.lerp(p1, k) + Vector3(0, sin(k * PI) * up, 0)
			# widening to a head at the far end
			var w := fat * (0.35 + 0.5 * k) if k < 0.86 else fat * 1.9 * (1.0 - k) / 0.14
			im.surface_set_color(Color(1.0, 0.34, 0.22, 0.3 + 0.65 * k))
			im.surface_add_vertex(p - side * w)
			im.surface_set_color(Color(1.0, 0.34, 0.22, 0.3 + 0.65 * k))
			im.surface_add_vertex(p + side * w)
		im.surface_end()
	if im.get_surface_count() == 0: return
	_arcs = MeshInstance3D.new()
	_arcs.mesh = im
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arcs)

func _actions() -> Array:
	var out := []
	var u := sel
	if not u or b.phase != "player" or b.over: return pieces.orders()
	if moved:
		out.append(["Done", func(): _simple(func(): b.order_wait(u)), true, "End this company's orders here (X)", "done"])
		if undo_ok: out.append(["Undo march", _undo, true, "Back to where they started (U)", "undo"])
	else:
		out.append(["Hold", func(): _simple(func(): b.order_wait(u)), true, "Stay put and give no order. It costs nothing (X)", "hold"])
	if b.mode == "war" and not u.hero and not moved and not WarPursuit.running(b): out.append(_standing_action(u))
	if Pursuit.on(b): return out          # nobody braces against men who are running
	var pays := b.cp >= b.cost(u) or u.paid >= 0
	out.append_array(once.actions(u) if once else royal.actions(u))
	if falls: out.append_array(falls.actions(u))
	out.append_array(pieces.actions(u))
	out.append_array(feats.actions(u))
	if not u.away:
		for ab in u.abs():
			var why := b.ab_why(u, ab)
			match ab:
				"brace": out.append(["Brace", func(): _did(["ability"]); _simple(func(): b.order_brace(u)), pays and why == "", "Set spears against a charge. +30% defence from the front, and they strike horsemen first. " + why, "brace"])
				"wall" when pieces.under(u): pass       # Lock shields is the same thing, and says what the wagon will do
				"wall": out.append(["Shield wall", func(): _did(["ability"]); _simple(func(): b.order_wall(u)), pays and why == "", "+35% defence, no flank or rear bonus against them, 40% less from missiles, and nobody pushes them back. Until your next turn. " + why, "wall"])
				"ready": out.append(["Stand ready", func(): _did(["ability"]); _simple(func(): b.order_ready(u)), pays, "Hold their shots for the first two enemy companies to come into range.", "ready"])
				_: if why != "": out.append([AB_NAME[ab], func(): pass, false, why + ".", ab])
		if u.cls != "siege": out.append(["Face", _face_mode, true, "Turn on the spot. It costs nothing. Blows from the side do %d%% more damage and from behind %d%% more." % Battle.sides_said(b).slice(0, 2), "face"])
	if not moved and not u.away:
		for k in ["kit", "wine", "pitch"]:
			if int(b.sup.get(k, 0)) <= 0: continue
			var S: Dictionary = DB.data().supplies[k]
			var ok: bool = (k != "kit" or u.hp < u.maxhp) and (k != "pitch" or not u.pitch)
			out.append(["%s (%d)" % ["Surgeon" if k == "kit" else S.n, int(b.sup[k])], func():
				_did(["supplies"])
				if k == "pitch":
					busy = true
					b.use_sup(u, k)
					await play(b.take_events())
					busy = false
					if u.acted: _clear_sel()
					await _after()
				else: _simple(func(): b.use_sup(u, k)), ok and pays, S.d, k])
		for o in b.relief_targets(u):
			if b.maniples(u, o): out.append(["Step through %s" % called(o), func(): _step_through(u, o), true, "Take their place in the line. It costs no command and these men can still strike", "relieve"])
			else: out.append(["Relieve %s" % called(o), func(): _did(["fatigue"]); _simple(func(): b.relieve(u, o)), pays, "Take their place in the line. They have %d of %d strength and step back to where these men stand%s" % [ceili(o.hp), o.maxhp, "" if pays else ". Needs %d command" % b.cost(u)], "relieve"])
	# a marshal's men in trouble can be relieved after a march as well
	for o in Rivals.relief(b, u): out.append(["Relieve %s" % called(o), func(): _did(["fatigue"]); _simple(func(): Rivals.relieve(b, u, o)), pays, Rivals.relief_words(b, u, o), "relieve"])
	if mode == "sail": return [["Stay ashore", _end_voyage, true, "Go back to this company's other orders", "hold"]]
	if b.mode == "war" and not moved and not u.acted and not Sea.port(b.scenario as War, u).is_empty():
		var wy := Sea.why_not(b.scenario as War, u)
		out.append(["Take ship · %s" % War.dr(Sea.fare(u, b.scenario as War)), func(): _take_ship(u), wy == "", wy if wy != "" else "Sail from this town and land on another shore. It takes a turn or two.", "ship"])
	if b.mode == "war" and not u.acted and (u.hero or Gifts.founds(b.scenario as War, u)):
		var w := b.scenario as War
		var fc := w.found_cost("A")
		var here := b.hex_of(u)
		var why := "" if w.can_found_at(here) else "Stand on open ground at least 3 hexes from any town"
		if why == "" and w.gold("A") < fc: why = "Costs %s drachmae" % War.dr(fc)
		out.append(["Found a city · %s" % War.dr(fc), func(): war_do(func(): w.order_found(u), "found"), why == "", "Found a city where %s stands. It pays and recruits like any town. %s" % [u.name, why], "city"])
		for t in w.envoy_towns(u):
			var tt: Dictionary = t
			var ec := w.envoy_cost(tt)
			out.append(["Envoys to %s · %s" % [tt.name, War.dr(ec)], func(): war_do(func(): w.send_envoys(u, tt), "envoys"), w.gold("A") >= ec,
				"Gifts and promises. Goodwill %d of 100. At 100 the town joins you." % mini(100, int(tt.fav.get("A", 0))), "envoy"])
	if b.mode == "war" and not u.acted and not (b.scenario as War).pay_town(u).is_empty():
		var wp := b.scenario as War
		var no := wp.can_pay(u)
		out.append(["Buy the gates · %s" % War.dr(wp.pay_cost("A", wp.pay_town(u))), func(): war_do(func(): wp.pay_gates(u), "pay"), no == "", "Silver for somebody inside %s. The militia goes home and the town is yours. Every one after it asks %s more. %s" % [wp.pay_town(u).name, War.dr(War.PAY_MORE), no], "envoy"])
	if u.hero and not u.acted:
		var g := Duel.can_start(b, u)
		if g: out.append(["Duel %s" % g.name, func(): _duel(u, g), true, "Call the general out. Three rounds of strike, feint and guard%s" % (". He can lose up to %d strength%s" % [Duel.at_most(g), ". You're hurt, so you'll hit softer" if u.hp < u.maxhp * 0.6 else ""] if b.mode == "war" else ""), "duel"])
		else:
			var r := Duel.refused_by(b, u)
			if r: out.append(["Duel %s" % r.name, func(): pass, false, "He won't come out to you while his army stands in front of him. Wound him, or wear his army down until he has to come.", "duel"])
	return out

## Menon calls out the enemy general: the armies hold, and the two fight it out in close-up
func _duel(h: Unit, g: Unit) -> void:
	busy = true
	_clear_sel()
	var D := Duel.new(b, h, g)
	var hn: UnitNode = nodes[h.id]
	var gn: UnitNode = nodes[g.id]
	hn.set_facing(HexMap.dir_to(b.hex_of(h), b.hex_of(g)))
	gn.set_facing(HexMap.dir_to(b.hex_of(g), b.hex_of(h)))
	var saved := {"t": rig._goal_target, "d": rig._goal_dist, "y": rig._goal_yaw}
	var v := gn.position - hn.position
	rig._goal_yaw = atan2(v.x, v.z) + PI * 0.5 + 0.3
	rig.look_at_point((hn.position + gn.position) * 0.5, 13.0 + (3.0 if g.mounted or g.cls in ["ele", "chariot"] else 0.0))
	Audio.sfx("horn")
	await wait(0.6)
	var challenge: String = Duel.CHALLENGE[randi() % Duel.CHALLENGE.size()]
	await say([{"c": "menon", "t": challenge}, {"c": g.boss, "t": "\"%s\"" % D.meet_line()}])
	var names := func() -> String: return "%s  %d          %s  %d" % [b.hero_name, ceili(h.hp), g.name, ceili(g.hp)]
	var film: DuelFilm = null
	if crowd and not preview and not hud.auto:
		film = DuelFilm.open(self, hn, gn)
		await film.begin()
	while D.next_round():
		var pick := ""
		while true:
			var tell := D.tell_text(D.tell) + ("  [color=#eabd45]%s[/color]" % D.sure_text() if D.sure else "")
			var rt := ("Read him, %d%% sure · 1 of %d momentum" % [roundi(D.read_odds() * 100), b.mom] if D.war else "Read him · 1 of %d momentum" % b.mom) if D.can_read() else ""
			pick = await hud.duel_show(names.call(), "Round %d" % (D.round + 1), tell, D.habit_text(), rt, true)
			if pick == "auto": pick = D.auto_pick()
			if pick == "read":
				if D.read(): Audio.sfx("click"); hud.set_top(b, b.scenario.objective() if b.scenario else "")
				continue
			break
		var r := D.resolve(pick)
		hud.duel_show(names.call(), r.text, "You: %s.  %s: %s." % [str(r.you).capitalize(), g.name, str(r.him).capitalize()], "", "", false)
		hn.anim_attack(false)
		gn.anim_attack(false)
		if film: film.blow(r.kind == "hit")
		await wait(0.32)
		var mid := (hn.position + gn.position) * 0.5 + Vector3(0, 1.6, 0)
		_impact(mid, 1.4)
		Audio.sfx("critHit" if r.kind == "hit" else "clash")
		if r.boss_dmg > 0:
			gn.anim_hurt()
			_pop(gn.position + Vector3(0, 3.5, 0), "-%d" % r.boss_dmg, Color("#ffd28a") if r.kind == "hit" else Color("#ff9a7a"), 1.3 if r.kind == "hit" else 1.0)
		if r.hero_dmg > 0:
			hn.anim_hurt()
			_pop(hn.position + Vector3(0, 3.2, 0), "-%d" % r.hero_dmg, UIKit.RED)
		if r.kind == "hit": _slowmo(0.25, 0.5)
		if film: film.guards()
		hn.set_hp(h.hp)
		gn.set_hp(g.hp)
		hud.duel_show(names.call(), r.text, "You: %s.  %s: %s." % [str(r.you).capitalize(), g.name, str(r.him).capitalize()], "", "", false)
		if film: film.after()
		await wait(1.0)
	var beat := D.won()
	var beaten := not beat and D.lost()
	var fin := D.finish()
	if fin.learned:
		hud.duel_show(names.call(), "You know %s now" % g.name, "", Duel.HABIT[g.boss][1], "", false)
		await wait(2.4)
	hud.duel_hide()
	if film: await film.end(beat, beaten)
	rig._goal_target = saved.t; rig._goal_dist = saved.d; rig._goal_yaw = saved.y
	await play(b.take_events())
	busy = false
	await _after()

## is there nothing here to come back to. A war you've won is still open until its terms are signed, and the player may be
## asked something that is part of it: the pursuit, or the shore he lands on
func _closed() -> bool:
	if b.over: return b.mode != "war" or not Peace.owed(b.scenario as War)
	return b.phase != "player" and not PursuitView.asking(b) and not (landing != null and landing.choosing)

func _autosave() -> void:
	if preview or _closed(): return
	# writing it all down takes a picture to itself
	if DisplayServer.get_name() != "headless":
		for i in 40:
			await get_tree().process_frame
			if not is_inside_tree() or not _read_now and _panels_due < Engine.get_process_frames(): break
		if is_inside_tree(): await own_picture()
		if not is_inside_tree() or is_queued_for_deletion() or _closed(): return
	if b.mode == "war":
		var wf := FileAccess.open(Main.WAR_SAVE, FileAccess.WRITE)
		if wf: wf.store_string(JSON.stringify({"battle": b.to_dict()}))
		return
	if b.mode == "field":
		var ff := FileAccess.open(Main.FIELD_SAVE, FileAccess.WRITE)
		if ff: ff.store_string(JSON.stringify({"battle": b.to_dict()}))
		return
	var f := FileAccess.open(Main.BATTLE_SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"camp": camp.data, "battle": b.to_dict()}))

# ------------------------------------------------------------------ War mode

## a War order from the town panel or the general's orders: run it through the rules, then show it
func war_do(fn: Callable, what := "") -> void:
	if busy or b.phase != "player" or b.over: return
	var u := sel
	busy = true
	var liked := _goodwill()
	fn.call()
	Audio.sfx({"build": "order", "raise": "horn", "buy": "click", "envoys": "order", "found": "horn"}.get(what, "click"))
	if u and u.acted: _clear_sel()
	await play(b.take_events())
	busy = false
	await _after()
	if what == "envoys": _envoys_sent(liked)

## what each free town thinks of us, by its hex
func _goodwill() -> Dictionary:
	var out := {}
	for t: Dictionary in (b.scenario as War).state.towns: if t.side == "N": out[int(t.i)] = War._i(t.fav.get("A", 0))
	return out

## the towns our envoys went to this turn: what they brought back is said again when the next one begins
var _sent := {}
func _envoys_sent(was: Dictionary) -> void:
	var w := b.scenario as War
	for t: Dictionary in w.state.towns:
		var i := int(t.i)
		if not was.has(i): continue
		var now := mini(100, War._i(t.fav.get("A", 0)))
		if t.side == "A": hud.say_hint("%s has opened its gates to you" % t.name)
		elif now > int(was[i]):
			_sent[i] = now
			hud.say_hint("%s took your gifts. Goodwill went from %d to %d. At 100 the town joins you." % [t.name, was[i], now])
		else: continue
		_hint_until = Time.get_ticks_msec() + 9000

func _envoys_back() -> void:
	var said: Array[String] = []
	var w := b.scenario as War
	for i: int in _sent:
		var t := w.town_at(b.map.cells[i])
		if t.is_empty(): continue
		var now := mini(100, War._i(t.fav.get("A", 0)))
		if t.side != "N": said.append("%s is %s now" % [t.name, "yours" if t.side == "A" else "theirs"])
		elif now < int(_sent[i]): said.append("Their envoys were in %s after yours. Your goodwill is down to %d of 100. The next gift costs %s" % [t.name, now, War.dr(w.envoy_cost(t))])
		else: said.append("Your envoys are back from %s. Goodwill is %d of 100, and the next gift costs %s" % [t.name, now, War.dr(w.envoy_cost(t))])
	_sent = {}
	if said.is_empty(): return
	hud.say_hint("\n".join(said.slice(0, 2)))
	_hint_until = Time.get_ticks_msec() + 12000

## tapping an empty hex of a town opens the town panel; tapping anywhere else closes it
func _war_tap(h: Cell) -> void:
	if not war_ui: return
	var t: Dictionary = (b.scenario as War).town_at(h) if h else {}
	# a click on his stores is a click on the town they were brought to
	if t.is_empty() and square and square.is_base(h): h = b.map.cells[int(Scheme.goods(square.w).i)]; t = square.w.town_at(h)
	if t.is_empty():
		if war_ui.page == "town": war_ui.close()
		return
	hud.show_tip(null)
	Audio.sfx("click")
	war_ui.open_town(t)
	if square and square.asks(h): general.offer_war()

## a town on the War map: a ring of walls if it has any, a flag in its owner's colours, and its name
## a quarter of the city: its holder's flag over the roofs and its name, red until it is ours
func _quarter_dress(q: Dictionary) -> void:
	var i := int(q.i)
	for n in _town_marks.get(i, []):
		if is_instance_valid(n): n.queue_free()
	var p := field.cell_pos(b.map.cells[i])
	var ours: bool = q.own == "A"
	var flag := Structures.flag(field, p + Vector3(-1.5, 0, -1.7), "mac" if ours else "car", 1.7)
	var l := _place_name(str(q.n), UIKit.GOLD if ours else Color("#ff9d86"), 64)
	l.position = p + Vector3(0, 7.5, 0)
	_town_marks[i] = [flag, l]

func _place_name(t: String, col: Color, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = UIKit.heavy_font
	l.font_size = size
	l.pixel_size = 0.016
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.05, 0.03, 0.9)
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	# after the sea, which would otherwise be painted over the name of a town on the shore
	l.render_priority = 9
	l.outline_render_priority = 8
	add_child(l)
	return l

func _war_dress(i: int) -> void:
	for n in _town_marks.get(i, []):
		if is_instance_valid(n): n.queue_free()
	_town_marks.erase(i)
	var w := b.scenario as War
	var c: Cell = b.map.cells[i]
	var t := w.town_at(c)
	if t.is_empty(): return
	var marks: Array = []
	var walls := War._i(w.bld(t).get("walls", 0))
	var flag_k: String = t.own if t.side != "N" else ""
	marks.append(Structures.town_ring(field, c, walls, flag_k, t.cap))
	if t.get("friend", "") != "":       # free on your word, or his: that side's flag hangs beside the gate
		var fp := field.cell_pos(c) + Vector3(1.5, 0, -1.4)
		marks.append(Structures.flag(field, Vector3(fp.x, field.height_at(fp.x, fp.z), fp.z), w.fac_of(t.friend), 1.0))
	var p := field.cell_pos(c)
	# a free town we have courted says how far along it is
	var good := mini(100, War._i(t.fav.get("A", 0))) if t.side == "N" else 0
	var friend: String = t.get("friend", "") if t.side == "N" else ""
	var l := _place_name(t.name.to_upper() if t.cap else ("%s, your friends" if friend == "A" else "%s, his friends") % t.name if friend != "" else t.name if good <= 0 else "%s  %d/100" % [t.name, good],
		UIKit.GOLD if t.side == "A" else Color("#ffe3a0") if friend == "A" else Color("#ffc9b4") if friend == "B" else UIKit.CREAM if t.side == "N" else (UnitNode.sides.get("B", Color(DB.fac(flag_k).css)) as Color).lightened(0.25), 52 if t.cap or t.seat else 42)
	l.position = p + Vector3(0, 6.2, 0)
	marks.append(l)
	_town_marks[i] = marks
	if square: square.hang(i)

# ------------------------------------------------------------------ R4: field prompts and Hurry

var prompts: FieldPrompts
var hurry := false        ## the player asked for quick enemy turns; it holds for the rest of the battle
var _computer := false    ## the enemy (or our standing orders) is moving on screen
var _hurried := false     ## spd is running three times over for Hurry

## End turn becomes Hurry while the computer moves: three times the speed and no close-ups, for this
## enemy turn and the ones after, until pressed again. Only the show changes; the rules ran long ago.
func toggle_hurry() -> void:
	if not _computer: return
	hurry = not hurry
	_apply_hurry()

func _apply_hurry() -> void:
	var want := hurry and _computer
	if want != _hurried:
		spd = spd * 3.0 if want else spd / 3.0
		_hurried = want
	if hud: hud.set_hurry("" if not _computer else "on" if hurry else "hurry")

func _unhandled_key_input(ev: InputEvent) -> void:
	if _computer and ev.is_pressed() and not ev.is_echo() and (ev as InputEventKey).keycode == KEY_SPACE and not hud.dialogue_open():
		toggle_hurry()
		get_viewport().set_input_as_handled()
	elif not preview and ev is InputEventKey and ev.is_pressed() and not ev.is_echo() and hud:
		var kc := (ev as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if _back_out(): get_viewport().set_input_as_handled()
		elif kc >= KEY_1 and kc <= KEY_9 and not busy and not hud.modal and not hud.dialogue_open():
			if hud.press_action(kc - KEY_1) or forks.key(kc - KEY_1, (ev as InputEventKey).shift_pressed): get_viewport().set_input_as_handled()
		elif kc in [KEY_ENTER, KEY_KP_ENTER] and royal.throwing and not hud.modal and not hud.dialogue_open():
			get_viewport().set_input_as_handled()
			royal.go()
		elif kc in [KEY_ENTER, KEY_KP_ENTER] and not busy and not hud.modal and royal.plan.size() and not King.fatal(b):
			get_viewport().set_input_as_handled()
			royal.ride(royal.plan.to)
		elif kc in [KEY_ENTER, KEY_KP_ENTER] and not busy and not hud.modal and once and once.plan.size():
			get_viewport().set_input_as_handled()
			once.ride(int(once.plan.key))
		elif kc in [KEY_ENTER, KEY_KP_ENTER] and not busy and not hud.modal and not hud.dialogue_open() and plan.has("t") and sel:
			get_viewport().set_input_as_handled()
			_do_attack(sel, plan.t, plan.dest)
		elif kc == KEY_B and wing.borrowed_from() and not hud.modal and not hud.dialogue_open():
			get_viewport().set_input_as_handled()
			wing.borrow()
		elif kc in [KEY_F, KEY_TAB, KEY_C, KEY_T, KEY_U, KEY_X]:
			get_viewport().set_input_as_handled()
			key(kc, (ev as InputEventKey).shift_pressed)

var _overview := false

## the keys that save a trip across the screen. Returns true when the key was one of ours.
func key(k: int, shift: bool) -> bool:
	if k == KEY_F:
		_overview = not _overview
		rig.ease_k = 5.0
		if _overview:
			rig.frame_all(false)
		else: view_lines()
		return true
	if (drawing or royal.throwing) and k == KEY_T: hud.threat_btn.button_pressed = not hud.threat_btn.button_pressed; return true
	if busy or hud.dialogue_open() or hud.modal or b.over or b.phase != "player": return false
	match k:
		KEY_TAB:
			var ready := b.side_units("A").filter(func(u: Unit) -> bool: return b.can_order(u))
			if ready.is_empty(): return true
			var i := ready.find(sel)
			var u: Unit = ready[posmod(i + (-1 if shift else 1), ready.size())] if i >= 0 else ready[0]
			await _select(u)
			if sel == u and nodes.has(u.id): _bring_in(nodes[u.id].position)
		KEY_C:
			var u: Unit = sel if sel else b.hero_of("A")
			if u and nodes.has(u.id): rig.look_at_point(nodes[u.id].position, minf(rig._goal_dist, 30.0))
		KEY_T: hud.threat_btn.button_pressed = not hud.threat_btn.button_pressed
		KEY_U:
			if moved: _undo()
		KEY_X:
			var u := sel
			if u: _simple(func(): b.order_wait(u))
		_: return false
	return true

## the player is doing these, so nobody need tell him how
func _did(what: Array) -> void:
	if prompts: for k: String in what: prompts.did(k)

func _teach_select(u: Unit) -> void:
	if not prompts or not u or u.side != "A": return
	if b.relief_targets(u).any(func(o: Unit) -> bool: return b.maniples(u, o)): prompts.ask("maniples")
	if b.mode == "war":
		prompts.ask("money")
		if b.turn >= 2 and not Sea.port(b.scenario as War, u).is_empty(): prompts.ask("ships")
		if Sea.ships(b.scenario as War, "B").size(): prompts.ask("sails")
		if u.hero: prompts.ask("found")
		if u.hero and b.sp > 0: prompts.ask("skills")
		prompts.pump()
		return
	prompts.ask("select")
	if u.king: prompts.ask("king")
	if KingSpear.why_not_again(b, u) == "": prompts.ask("throwon")
	if b.turn >= 2: prompts.ask("ground")
	if u.cls == "missile" or u.cls == "skirm": prompts.ask("woods")
	if str(u.d.get("ab", "")) != "" and not u.hero: prompts.ask("ability")
	if b.turn >= 2 and not u.hero: prompts.ask("facing")
	if b.turn >= 2 and b.sup.values().any(func(n): return int(n) > 0): prompts.ask("supplies")
	prompts.pump()

func _teach_forecast(f: Dictionary) -> void:
	if not prompts or b.mode == "war": return
	prompts.ask("forecast")
	for m in f.a.mods:
		if m[0] in ["Flank attack", "Attack from the rear"]: prompts.ask("flank")
	if str(f.get("ground", "")) != "": prompts.ask("push")
	prompts.pump()

func _teach_end_turn() -> void:
	if not prompts: return
	prompts.turn_over()
	if b.mode == "war": return
	for u in b.side_units("A"):
		if not u.acted and not u.hero and not u.king and not u.routed and u.paid < 0: prompts.ask("standing")

## one of theirs has been struck hand to hand this turn and another of ours could still come at it from a different side
func _second_side() -> bool:
	var hit := b.side_units("B").filter(func(t: Unit) -> bool: return t.sides != 0 and not t.unseen and not t.routed and not t.wall and not t.loose)
	if hit.is_empty(): return false
	for u in b.side_units("A"):
		if u.acted or u.routed or u.rng.x > 1: continue
		var rg := b.move_range(u)
		for t: Unit in hit:
			for c in b.map.neighbors(b.hex_of(t)):
				if (c == b.hex_of(u) or (rg.has(c.i) and b.unit_at(c) == null)) and b.pressed(t, c) > 0: return true
	return false

## what the state of the field asks for: called after every refresh, shown only on the player's turn
func _teach() -> void:
	if not prompts or b.phase != "player" or b.over: return
	var A := b.side_units("A")
	if b.mode == "war":
		var w := b.scenario as War
		if Peace.offers(w): prompts.ask("herald")
		if LastThrow.can_call(w) == "": prompts.ask("allin")
		if Fields.any(b): prompts.ask("armybreak")
		once.teach()
		falls.teach()
		if Scheme.goods(w).kind == "canvas" and Scheme.can_name(w): prompts.ask("canvas")
		prompts.ask("money")
		if b.turn >= 2: prompts.ask("towns")
		if b.turn >= 3: prompts.ask("siege")
		if b.turn >= 3 and w.gold("A") >= 150: prompts.ask("spend")
		if b.turn >= 4: prompts.ask("supply")
		if b.turn >= 5: prompts.ask("envoys")
		if w.state.towns.any(func(t): return t.side == "A" and War._i(t.unrest) > 0): prompts.ask("unrest")
	else:
		feats.teach()
		forks.teach()
		reader.teach()
		vow.teach()
		halt.teach()
		if b.scenario and not b.scenario.quarters_held().is_empty(): prompts.ask("quarters")
		if A.any(func(u): return not u.hero and u.paid > 0): prompts.ask("command")
		if b.turn >= 2: prompts.ask("intent")
		if A.any(func(u): return u.fat >= 25): prompts.ask("fatigue")
		if b.weather != "clear": prompts.ask("weather")
		if not "press" in prompts.q and not prompts.off() and _second_side(): prompts.ask("press")
		if Commands.known(b).any(func(k: String) -> bool: return Commands.why_not(b, k) == ""): prompts.ask("momentum")
		if b.turn >= 3: prompts.ask("chronicle")
		pieces.teach(prompts.ask)
		if ShipVolley.on(b) and ShipVolley.marked(b): prompts.did("volley")
	prompts.pump()
