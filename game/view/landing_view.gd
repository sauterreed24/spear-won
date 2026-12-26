class_name LandingView
extends Node3D
## How Macedon comes to Sicily. When you play Macedon the war opens at sea: the king in the bow, then the whole island with
## a flag on every shore you can land on, then the run in, and his spear in the sand. When you play anybody else you see six
## sails off a named shore a turn before, and the same landing from where you stand. Afterwards the camp, the spear and a few
## hulls stay where they are for the rest of the war. BattleView owns one in every war with Macedon in it.
## The rules are in Landing. Nothing here changes them, except that picking a flag calls Landing.land.

signal _picked(key: String)

const HULL := 0.62               ## the size of a galley with men in it, against the men
const FAR_HULL := 0.4            ## and seen from where orders are given
const DECK := 2.54               ## the height of its deck, and where the king stands on it, in the hull's own measure
const BOW := 8.1
const CREW := 9                  ## men on each deck
const GROUP := 90071
const FLEET := [Vector2(0, 0), Vector2(-15, 9), Vector2(14, 15), Vector2(27, -3), Vector2(-29, -4), Vector2(9, -20)]     ## across, ahead
const STANDS := 3.4              ## seconds behind him in the bow
const RISES := 5.4               ## and on the way up from there
const KNOTS := 3.1                ## metres a second out there
const RUN := 3.3                 ## the run in, from where we join it to the throw
const FLIES := 1.35
const CAMP_IN := 1.5

var v: BattleView
var w: War
var eye: Camera3D
var spear: SpearNode = null
var tents: Node3D = null         ## the camp, until it's a town
var choosing := false            ## the flags are up and the player is making up his mind
var film := false                ## something is being shown that a click cuts short
var looked := ""                 ## the shore whose card is up
var tags := {}                   ## key -> {tag, flag, x: the offer, top}
var card: PanelContainer
var ships: Fleet
var _lead: Label3D = null        ## the words over their sails
var _crew: Array[Dictionary] = []      ## {h, ship, off, yaw, king}
var due_done := false            ## the player has landed in this sitting, and the view is where the landing left it
var _skip := false
var _ui: CanvasLayer
var _say: PanelContainer
var _head: PanelContainer
var _dark: ColorRect
var _touched := ""

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "LandingView"

static func wanted(b: Battle) -> bool:
	if b.mode != "war": return false
	var w := b.scenario as War
	return not w.state.landing.is_empty() or not w.state.shore.is_empty()

## is it for the player to say where?
func due() -> bool: return not w.state.landing.is_empty() and w.state.landing.side == "A"

# ------------------------------------------------------------------ what stands there for the rest of the war

## the town that began as the camp on the beach, or null before there is one
static func camp_of(w: War) -> Cell:
	if w.state.shore.is_empty(): return null
	var h: Cell = w.battle.map.cells[Landing.shores(w)[w.state.shore.key]]
	for c: Cell in [h] + w.battle.map.neighbors(h): if w.town_at(c).get("new", false): return c
	return null

## still tents: nobody has built a council house worth the name
static func is_camp(w: War, c: Cell) -> bool:
	var t := w.town_at(c) if c else {}
	return not t.is_empty() and War._i(w.bld(t).get("hall", 1)) < 2

## the light to build the island in: a bright morning while the king chooses his beach, and then the war's own hour
static func hour(w: War) -> String:
	return "morning" if not w.state.landing.is_empty() and w.state.landing.side == "A" else str(w.state.get("tod", "day"))

## the houses are left off the camp when the field is built (Structures._town)
static func mark_out(b: Battle) -> void:
	if not wanted(b): return
	var c := camp_of(b.scenario as War)
	if c and is_camp(b.scenario as War, c): c.set_meta("tents", true)

func _ready() -> void:
	ships = Fleet.new()
	add_child(ships)
	ships.setup(v.field, [])
	ships._hull_mat = v.fleet._hull_mat
	eye = Camera3D.new()
	eye.near = 0.1; eye.far = 1100; eye.fov = 42
	add_child(eye)
	if v.preview: _stand(); return
	if due():
		if v.hud and not v.hud.auto: _put_to_sea()
	elif not w.state.landing.is_empty(): offshore()
	else: _stand()

## the spear, the tents and the hulls on the sand, as they are left after a landing
func _stand() -> void:
	var c := camp_of(w)
	if c == null: return
	_plant(c)
	_pitch(c)
	var way := seaward(c)
	_beach(c, way)

func _plant(c: Cell) -> void:
	if spear == null:
		spear = SpearNode.make()
		add_child(spear)
		_dye()
	spear.stand(spear_spot(c))

## Macedon's purple, whoever plays it. Seen from as high up as this the story's dye turns pink in the sun
func _dye() -> void:
	spear.ours = [Color("#4a2a80"), SpearNode.OURS[1]]
	spear.set_own("A")

## where in the hex it goes in: toward the water, clear of whoever stands in the middle
func spear_spot(c: Cell) -> Vector3:
	var p := v.field.cell_pos(c) + seaward(c) * HexMap.HR * 0.5
	p.y = v.field.height_at(p.x, p.z)
	return p

const TENTS := [[-150, 0.86, "tent_1", 0.62], [150, 0.9, "tent_0", 0.62], [95, 0.94, "tent_0", 0.56], [-95, 0.92, "tent_0", 0.58], [180, 0.8, "camp_gear", 0.6]]
func _pitch(c: Cell) -> void:
	if tents: tents.queue_free(); tents = null
	if not is_camp(w, c): return
	tents = Node3D.new()
	tents.position = v.field.cell_pos(c)
	add_child(tents)
	var batch := Structures.Batch.new()
	var way := seaward(c)
	var out := atan2(way.z, way.x)
	for t: Array in TENTS:
		var a := out + deg_to_rad(t[0])
		var p := Vector3(cos(a), 0, sin(a)) * HexMap.HR * float(t[1])
		p.y = v.field.height_at(tents.position.x + p.x, tents.position.z + p.z) - tents.position.y
		batch.add(t[2], Structures._xf(p, Structures._yaw_to(Vector2(-p.x, -p.z).normalized()) + PI * 0.5, Vector3.ONE * float(t[3])))
	Structures._commit(v.field, batch, tents)

## the camp has been built on: houses go up where the tents were. BattleView calls it whenever a town changes
func grow(i: int) -> void:
	if tents == null or not film and is_instance_valid(tents) and w.state.shore.is_empty(): return
	var c := camp_of(w)
	if c == null or c.i != i or is_camp(w, c): return
	tents.queue_free(); tents = null
	Structures.found_houses(v.field, c)

# ------------------------------------------------------------------ the water by a shore

## which way the open sea lies from a hex, level
func seaward(c: Cell) -> Vector3:
	var best := Vector3.BACK
	var top := -INF
	var at := v.field.cell_pos(c)
	for i in 24:
		var d := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0))
		var mark := 0.0
		for k in range(1, 9):
			var q := at + d * HexMap.HW * 0.75 * k
			if v.field.height_at(q.x, q.z) < Field.WATER_Y - 0.3: mark += 1.0 + 0.6 / k
			else: mark -= 0.4 * k if k > 1 else 0.0       # land beyond the first stretch of water
		if mark > top: top = mark; best = d
	return best

## places on the sand beside the camp: along the shore, and turned a little
const BEACHED := [Vector2(-0.95, 0.0), Vector2(1.05, 0.06), Vector2(2.15, -0.05)]

## the hulls that are left there, except one that would lie across ground where men stand
func _beach(c: Cell, way: Vector3) -> void:
	for k in BEACHED.size():
		var p := _ashore(c, way, k)
		var bow := p - way * 11.0 * FAR_HULL
		if v.field.height_at(bow.x, bow.z) < Field.WATER_Y + 0.5 and v.field.height_at(p.x, p.z) < Field.WATER_Y: _hull(p, -way, FAR_HULL)

## where a hull comes to rest: as far in as it floats, and a little more
func _ashore(c: Cell, way: Vector3, k: int) -> Vector3:
	var along := way.cross(Vector3.UP)
	var p := v.field.cell_pos(c) + along * HexMap.HR * 1.9 * float((BEACHED[k] as Vector2).x if k < BEACHED.size() else 0.0)
	return _aground(p, way)

func _aground(p: Vector3, way: Vector3) -> Vector3:
	var bow := 9.0 * HULL
	for i in 60:
		var q := p + way * (i * 0.5)
		if v.field.height_at(q.x, q.z) < Field.WATER_Y - 0.45: return Vector3(q.x, 0, q.z) + way * (bow - 2.4)
	return p + way * 12.0

## the height the keel rides at there, and how far it is tipped up by the sand
func _lie(n: Node3D, p: Vector3, d: Vector3, s: float) -> void:
	var l := 8.0 * s
	var a := maxf(v.field.height_at(p.x + d.x * l, p.z + d.z * l) - 0.1, Field.WATER_Y - s)
	var z := maxf(v.field.height_at(p.x - d.x * l, p.z - d.z * l) - 0.1, Field.WATER_Y - s)
	n.set_meta("afloat", maxf(a, z) <= Field.WATER_Y - s + 0.02)
	n.set_meta("base", Transform3D((Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis(Vector3.BACK, atan2(a - z, l * 2.0))).scaled(Vector3.ONE * s), Vector3(p.x, (a + z) * 0.5, p.z)))
	if not n.get_meta("afloat"): n.transform = n.get_meta("base")

func _hull(p: Vector3, d: Vector3, s: float, rowed := false) -> Node3D:
	ships._add({"kind": "war", "at": [0, 0], "rig": rowed})
	var n: Node3D = ships.ships.back()
	n.set_meta("ph", ships.ships.size() * 1.7)
	_lie(n, p, d, s)
	n.transform = n.get_meta("base")
	if rowed: ships._oars(n, true)
	# her rigging stands close to the eye out here, and isn't to be thinned out like a tree
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = ships._hull_mat
	return n

## the mast and ropes of the king's own ship: a rope runs down past his ear, so they're away while we stand behind him
func _mast(on: bool) -> void:
	for m: MeshInstance3D in ships.ships[0].find_children("*", "MeshInstance3D", true, false):
		if m.mesh == Structures.mesh("rig_war"): m.visible = on

func _clear_ships() -> void:
	for m in _crew: v.crowd.remove(int(m.h))
	_crew.clear()
	for n in ships.ships: ships._oars(n, false); n.queue_free()
	ships.ships.clear()

func _exit_tree() -> void:
	if is_instance_valid(v) and is_instance_valid(v.crowd): for m in _crew: v.crowd.remove(int(m.h))
	_crew.clear()

# ------------------------------------------------------------------ men in the boats

func _man(n: Node3D, king: bool, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	if king and Crowd.has_kit("foot_king"):
		var h := v.crowd.add("foot_king", UnitNode.TYRIAN, 0.31, GROUP)
		v.crowd.wear(h, "king|mac|w_lance", UnitNode.TYRIAN, Regalia.seed_of(Regalia.OFFICER, 0.5), GROUP)
		v.crowd.play(h, "idle_free")
		_crew.append({"h": h, "ship": n, "off": Vector3(BOW, DECK, 0), "yaw": -PI * 0.5, "scl": 1.06, "king": true})
	for i in CREW:
		# two files on the deck, the first of them a few steps behind him
		var h := v.crowd.add("hoplite_mac", UnitNode.CLOTH.mac, r.randf(), GROUP)
		v.crowd.play(h, "idle", 0.0, r.randf() * 3.0)
		var off := Vector3(0.9 - (i / 2) * 2.2 + r.randf_range(-0.3, 0.3), DECK, (0.85 if i % 2 else -0.85) + r.randf_range(-0.12, 0.12))
		_crew.append({"h": h, "ship": n, "off": off, "yaw": -PI * 0.5 + r.randf_range(-0.35, 0.35), "scl": r.randf_range(0.95, 1.02), "king": false})

func _seat_men() -> void:
	for m in _crew:
		var n: Node3D = m.ship
		var s := n.global_transform.basis.get_scale().x / HULL
		var turn := Basis(Vector3.UP, atan2(-n.global_basis.x.z, n.global_basis.x.x) + float(m.yaw))
		v.crowd.place(int(m.h), Transform3D(turn.scaled(Vector3.ONE * float(m.scl) * s), n.global_transform * (m.off as Vector3)))

## once behind the curtain: the pictures on the cards, the two faces, and the camp
func warm(stage: Node3D, at: Vector3) -> void:
	if w.state.landing.is_empty(): return
	if due():
		for k: String in Landing.shores(w): Icons.tex(Icons.of_shore(k), 48); Icons.tex(Icons.of_shore(k), 88)
		for t: Dictionary in w.state.towns: Icons.tex(Icons.of_town(t.name), 44)
		for c: String in ["alexander", "menon"]: Portraits.texture(c, 128)
	for k: String in ["tent_0", "tent_1", "camp_gear"]:
		var mi := MeshInstance3D.new()
		mi.mesh = Structures.mesh(k)
		mi.material_override = Structures.material(false)
		stage.add_child(mi)
		mi.position = at
		mi.scale = Vector3.ONE * 0.1

func _process(_d: float) -> void:
	_seat_men()
	if choosing: _place_tags()
	if _lead: _lead.scale = Vector3.ONE * clampf(v.rig.dist / 50.0, 0.6, 2.6)

# ------------------------------------------------------------------ the war opens at sea

var _off := Vector3.ZERO         ## where the king's ship is
var _t := 0.0

func _put_to_sea() -> void:
	film = true
	v.hud.visible = false
	if v.war_ui: v.war_ui.visible = false
	# so far to the south that she lies in the open water of the map when the view is up there
	_frame_isle()
	var vs := v.get_viewport().get_visible_rect().size
	_off = v.rig.ground_at(Vector2(vs.x * 0.27, vs.y * 0.74)) + Vector3(0, 0, KNOTS * (STANDS + RISES))
	_off.y = 0.0
	for k in FLEET.size():
		var n := _hull(_off, Vector3.FORWARD, HULL, true)
		_man(n, k == 0, 71 + k)
	_sail_on(0.0, 1.0)
	_ui = CanvasLayer.new()
	add_child(_ui)
	eye.current = true
	_shoulder(0.0)
	_glare(0.0)
	_bare(true)
	_mast(false)

## a hand over the eyes: down at the water half the picture is sky, and it's brighter than the land. 0 to 1, and 1 is the
## field as it always is
var _open_eye := -1.0
func _glare(k: float) -> void:
	var e := v.field.env.environment
	if _open_eye < 0.0: _open_eye = e.tonemap_exposure
	e.tonemap_exposure = _open_eye * lerpf(0.88, 1.0, k)

var _bared: Array = []
## nothing written over the picture while it's a view and not a map: no name bars, no painted edges, no names of towns
func _bare(on: bool, towns := true) -> void:
	for x: Variant in _bared: if is_instance_valid(x): x.visible = true
	_bared.clear()
	if not on: return
	for id: int in v.nodes:
		var n: UnitNode = v.nodes[id]
		for x: Node3D in [n.bar_bg, n.ring, n.wreath]: if x and x.visible: _bared.append(x)
	if towns: for i: int in v._town_marks: _bared.append_array(v._town_marks[i])
	for x: Node3D in _bared: x.visible = false

## the fleet under way, north to the island. `s`: how large it is, since from high up a true hull would be as long as a county
func _sail_on(t: float, s: float) -> void:
	for k in FLEET.size():
		var f: Vector2 = FLEET[k]
		var p := _off + Vector3(f.x, 0, -f.y) * s + Vector3(0, 0, -t * KNOTS)
		_lie(ships.ships[k], p, Vector3.FORWARD, HULL * s)

func _bow(at := Vector3.ZERO) -> Vector3: return (ships.ships[0].get_meta("base") as Transform3D) * (Vector3(BOW, DECK, 0) + at / HULL)

## a pace behind him and to one side, looking where he looks
func _shoulder(t: float) -> void:
	var at := _bow(Vector3(-3.7 - t * 0.12, 2.15, -1.3))
	eye.look_at_from_position(at, _bow(Vector3(30.0, 1.0, 16.0)), Vector3.UP)

## the whole of it, from the king in the bow to the first morning ashore. BattleView.begin waits for this before turn 1
func open() -> void:
	if ships.ships.is_empty() or v.hud.auto:
		_clear_ships()
		_bare(false)
		_glare(1.0)
		film = false
		v.rig.cam.current = true
		v.hud.visible = true
		if v.war_ui: v.war_ui.visible = true
		# nobody is watching: the shore with the most to it, and no film
		Landing.land(w, Landing.bot_pick(w))
		_to_his_hour()
		await v.play(v.b.take_events())
		return
	due_done = true
	_skip = false
	Audio.ambience(0.9, 0.5)
	_title()
	while _t < STANDS and not _skip:
		await get_tree().process_frame
		if not is_inside_tree(): return
		_t += get_process_delta_time()
		_sail_on(_t, 1.0)
		_shoulder(_t)
	# up and up, until it's the whole island
	v.rig.frame_all()
	_frame_isle()
	var a := eye.transform
	var k := 0.0
	while k < 1.0:
		await get_tree().process_frame
		if not is_inside_tree(): return
		var d := get_process_delta_time()
		_t += d
		k = 1.0 if _skip else minf(1.0, k + d / RISES)
		var e := smoothstep(0.0, 1.0, k)
		if k > 0.5: _mast(true)
		_glare(e)
		_sail_on(_t, lerpf(1.0, FAR_HULL, e))
		var z := v.rig.cam.global_transform
		# first straight up behind him, and then away
		var mid := a.origin + Vector3(0, 16, 30)
		var p := a.origin.lerp(mid, e).lerp(mid.lerp(z.origin, e), e)
		eye.global_transform = Transform3D(_turned(a.basis, z.basis, smoothstep(0.1, 0.9, e)), p)
		eye.fov = lerpf(42.0, v.rig.cam.fov, e)
		eye.v_offset = v.rig.cam.v_offset * e
	film = false
	if is_instance_valid(_name): _name.queue_free()
	_bare(false)
	_bare(true, false)
	v.rig.cam.current = true
	await _choose()

## high enough for all of it, with the open sea under it for the card
func _frame_isle() -> void:
	var pts: Array[Vector3] = []
	for t: Dictionary in w.state.towns: pts.append(v.field.cell_pos(w.cell(t)))
	# the flags and their names as well, which stand up off the beach
	for x: Dictionary in Landing.offer(w): pts.append(v.field.cell_pos(v.b.map.cells[int(x.i)])); pts.append(pts.back() + Vector3(0, 7.2, 0))
	var vs := v.get_viewport().get_visible_rect().size
	v.rig.fit(pts, Rect2(76, 116, vs.x - 152, vs.y - 116 - 44), 60.0, 190.0)
	v.rig.snap()

## from looking one way to looking another with the horizon kept level
static func _turned(a: Basis, z: Basis, k: float) -> Basis:
	var p := a.orthonormalized().get_euler(); var q := z.orthonormalized().get_euler()
	return Basis.from_euler(Vector3(lerpf(p.x, q.x, k), lerp_angle(p.y, q.y, k), 0.0))

var _name: Control
func _title() -> void:
	var l := UIKit.title("War for Sicily", 44)
	var s := UIKit.label("%s against %s" % [War.FAC[w.state.pfac].n, War.FAC[w.state.foe].n], 20)
	var vb := VBoxContainer.new()
	vb.add_child(l); vb.add_child(s)
	var says := [l, s]
	var sworn := WarPanel.sworn(w.state.treaty, w.state.pfac)
	if sworn.size():
		says.append(UIKit.label("The last peace still counts. " + " ".join(sworn), 18, UIKit.GOLD))
		vb.add_child(says.back())
	for x: Label in says:
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.add_theme_constant_override("outline_size", 10)
		x.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.75))
	vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vb.position.y = 64
	vb.theme = UIKit.theme
	_name = vb
	_ui.add_child(vb)
	var tw := vb.create_tween()
	vb.modulate.a = 0.0
	tw.tween_property(vb, "modulate:a", 1.0, 0.7)
	tw.tween_interval(3.0 if sworn.is_empty() else 4.5)
	tw.tween_property(vb, "modulate:a", 0.0, 0.7)
	tw.tween_callback(vb.queue_free)

func _input(e: InputEvent) -> void:
	if not film: return
	var go: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventScreenTouch and e.pressed \
		or e is InputEventKey and e.pressed and not e.is_echo() and (e as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	if not go: return
	_skip = true
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ choosing a shore

func _choose() -> void:
	_board()
	choosing = true
	var where: Vector2 = get_viewport().get_screen_transform() * tags[Landing.bot_pick(w)].tag.get_global_rect().get_center()
	Art.tell("shore", [where.x, where.y])
	v._autosave()
	Audio.sfx("order", Vector3.INF, -6.0)
	v.rig.enabled = true
	v.rig.hovered.connect(_over)
	v.rig.tapped.connect(_tap)
	var key: String = await _picked
	v.rig.hovered.disconnect(_over)
	v.rig.tapped.disconnect(_tap)
	choosing = false
	v.kept.clear()
	v.field.clear_marks("landing")
	v.field.clear_marks("shores")
	_dim([])
	for k: String in tags: tags[k].flag.queue_free(); tags[k].tag.queue_free()
	tags.clear()
	card.queue_free(); _head.queue_free()
	Audio.sfx("horn")
	await _run_in(key)

func _board() -> void:
	_head = PanelContainer.new()
	_head.theme = UIKit.theme
	_head.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.82), Color(UIKit.GOLD, 0.6), 1, 10, 10))
	_ui.add_child(_head)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_head.add_child(hb)
	var t := UIKit.title("Where do we land?", 26)
	hb.add_child(t)
	var l := UIKit.label("The beach you choose becomes your capital. Point at a flag to see what it gives." if not v.touch else "The beach you choose becomes your capital. Tap a flag to see what it gives.", 16)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	var m := UIKit.button("Menu", func() -> void: v.hud.menu_pressed.emit(), 15)
	hb.add_child(m)
	card = PanelContainer.new()
	card.theme = UIKit.theme
	card.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.93), Color(UIKit.GOLD, 0.7), 1, 10, 13))
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(card)
	for x: Dictionary in Landing.offer(w):
		var c: Cell = v.b.map.cells[int(x.i)]
		var flag := _standard(c)
		v.field.mark(c, "dest", "shores")
		var tag := PanelContainer.new()
		tag.theme = UIKit.theme
		tag.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		tag.add_child(row)
		row.add_child(Icons.rect(Icons.of_shore(x.key), 24, UIKit.GOLD))
		var n := UIKit.label(x.n, 16, UIKit.CREAM, UIKit.bold_font)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(n)
		_ui.add_child(tag)
		_ui.move_child(tag, 0)
		tags[x.key] = {"tag": tag, "flag": flag, "x": x, "cell": c}
		_paint(x.key, false)
		tag.mouse_entered.connect(func() -> void: look(x.key))
		tag.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _press(x.key))
	_place_tags()

## a flag you can see from up there, in his purple
func _standard(c: Cell) -> Node3D:
	var root := Node3D.new()
	var batch := Structures.Batch.new()
	var p := v.field.cell_pos(c)
	batch.add("standard", Structures._xf(p, 0.0, Vector3.ONE * 1.7))
	batch.add("banner", Structures._xf(p + Vector3(0, 3.88 * 1.7, 0), 0.0, Vector3.ONE * 1.7), Structures.dye("mac"))
	Structures._commit(v.field, batch, root)
	add_child(root)
	return root

func _paint(key: String, on: bool) -> void:
	(tags[key].tag as PanelContainer).add_theme_stylebox_override("panel", UIKit.box(Color("#4a2350", 0.95) if on else Color(UIKit.GLAZE, 0.86), UIKit.GOLD if on else Color("#8f5bb0"), 2, 8, 5))

func _place_tags() -> void:
	var vs := v.get_viewport().get_visible_rect().size
	_head.size = Vector2.ZERO
	_head.position = Vector2((vs.x - _head.size.x) * 0.5, 10)
	v.kept.clear()
	for k: String in tags:
		var x: Dictionary = tags[k]
		var tag: PanelContainer = x.tag
		tag.size = Vector2.ZERO
		var top := v.field.cell_pos(x.cell) + Vector3(0, 7.2, 0)
		tag.visible = not v.rig.cam.is_position_behind(top)
		if not tag.visible: continue
		var p := v.rig.cam.unproject_position(top) - Vector2(tag.size.x * 0.5, tag.size.y)
		# with the map pushed about, a name slides down from under the question at the top
		if p.y < _head.get_rect().end.y + 4 and p.y + tag.size.y > 0 and p.x < _head.get_rect().end.x and p.x + tag.size.x > _head.position.x: p.y = _head.get_rect().end.y + 4
		tag.position = p
		v.kept.append(Rect2(p, tag.size))
	if card.visible:
		card.size = Vector2.ZERO
		card.position = Vector2(14, vs.y - card.size.y - 14)

func _near(sp: Vector2) -> String:
	var best := ""
	var bd := 44.0
	for k: String in tags:
		var p := v.rig.cam.unproject_position(v.field.cell_pos(tags[k].cell) + Vector3(0, 2.4, 0))
		if p.distance_to(sp) < bd: bd = p.distance_to(sp); best = k
	return best

func _over(sp: Vector2) -> void:
	var k := _near(sp)
	if k != "": look(k)

func _tap(sp: Vector2) -> void:
	var k := _near(sp)
	if k != "": _press(k)

## a finger can't point first, so its first press only shows the card
func _press(key: String) -> void:
	if not choosing: return
	if v.touch and _touched != key: _touched = key; look(key); return
	_picked.emit(key)

## put up the card of a shore, and light the towns near it. It stays until another is looked at
func look(key: String) -> void:
	if key == looked or not tags.has(key): return
	if tags.has(looked): _paint(looked, false)
	looked = key
	_paint(key, true)
	Audio.sfx("click", Vector3.INF, -10.0)
	var x: Dictionary = tags[key].x
	v.field.clear_marks("landing")
	v.field.mark(tags[key].cell, "sel", "landing")
	for t: Dictionary in x.near: v.field.mark(w.cell(t), "dest", "landing")
	_dim(x.near)
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	card.add_child(_words(x))
	card.visible = true

## the names of the towns that aren't near this beach step back
func _dim(near: Array) -> void:
	for t: Dictionary in w.state.towns:
		var m: Array = v._town_marks.get(int(t.i), [])
		if m.is_empty(): continue
		var l: Label3D = m.back()
		var on := near.is_empty() or near.any(func(x: Dictionary) -> bool: return int(x.i) == int(t.i))
		l.modulate.a = 1.0 if on else 0.9
		l.outline_modulate.a = 0.9
		for p: Node3D in l.get_children(): p.visible = on

func _words(x: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	top.add_child(Icons.rect(Icons.of_shore(x.key), 44, UIKit.GOLD))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	top.add_child(tv)
	tv.add_child(UIKit.title(x.n, 24))
	var g := UIKit.label(x.gift, 16)
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size.x = 300
	tv.add_child(g)
	var him := UIKit.label("%s is %d turns away" % [Hud.foe_general(v.b), int(x.turns)], 17, Color("#ff9d86"), UIKit.bold_font)
	vb.add_child(him)
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 16)
	list.add_theme_constant_override("v_separation", 4)
	vb.add_child(list)
	for t: Dictionary in x.near:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		row.add_child(Icons.rect(Icons.of_town(t.name) if Icons.has(Icons.of_town(t.name)) else "city", 22))
		row.add_child(UIKit.label(t.name, 16, UIKit.CREAM, UIKit.bold_font))
		row.add_child(UIKit.label(gives(t.name), 15, UIKit.MUTED))
		list.add_child(row)
	vb.add_child(UIKit.label("%s to land here" % ("Tap it again" if v.touch else "Click"), 15, UIKit.GOLD))
	return vb

## a town's gift in a word or two: the first sentence of what is said about it
static func gives(name: String) -> String: return Gifts.line(name).get_slice(".", 0)

# ------------------------------------------------------------------ the run in

## what the king or Menon has to say, out of War's own book of lines
func _speak(moment: String) -> void:
	var l := WarTalk.line(w, moment)
	if l.size(): _line(l.c, l.n, l.t)

## one line at a time at the foot of the picture
func _line(face: String, who: String, t: String) -> void:
	if is_instance_valid(_say): _say.queue_free()
	if t == "": return
	_say = PanelContainer.new()
	_say.theme = UIKit.theme
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.9), Color(UIKit.GOLD, 0.6), 1, 10, 9))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_say.add_child(hb)
	hb.add_child(UIKit.Portrait.new(face, who, 56))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(vb)
	vb.add_child(UIKit.title(who, 17))
	vb.add_child(UIKit.label(t, 19))
	_ui.add_child(_say)
	_say.size = _say.get_combined_minimum_size()
	var vs := v.get_viewport().get_visible_rect().size
	_say.position = Vector2((vs.x - _say.size.x) * 0.5, vs.y - _say.size.y - 34)
	_say.modulate.a = 0.0
	_say.create_tween().tween_property(_say, "modulate:a", 1.0, 0.2)

## the picture goes dark for a moment and comes back somewhere else
func _cut(to: float, secs: float) -> void:
	if _dark == null:
		_dark = ColorRect.new()
		_dark.color = Color(0.03, 0.02, 0.02, 0.0)
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ui.add_child(_dark)
	_ui.move_child(_dark, 0)
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", to, secs)
	await tw.finished

## the morning is over: from here on it's the hour this war is fought at. Done while the picture is dark
func _to_his_hour() -> void:
	v.field.set_mood(str(w.state.get("tod", "day")), v.b.weather)
	_open_eye = -1.0
	_glare(1.0)

func _king() -> int:
	for m in _crew: if m.king: return int(m.h)
	return -1

func _run_in(key: String) -> void:
	film = true
	_skip = false
	v.rig.enabled = false
	var c: Cell = v.b.map.cells[Landing.shores(w)[key]]
	var way := seaward(c)
	var along := way.cross(Vector3.UP)
	var spot := spear_spot(c)
	if spear == null: spear = SpearNode.make(); add_child(spear); _dye()
	spear.visible = false
	await _cut(1.0, 0.3)
	if not is_inside_tree(): return
	# his ship makes for the spear, and the rest for either side of it
	var ends: Array[Vector3] = [_aground(spot + along * 1.2, way) + way * 2.6]
	for x: float in [-1.0, 1.0, 2.0, -2.0, 3.0]: ends.append(_aground(v.field.cell_pos(c) + along * x * 7.4, way))
	var from: Array[float] = [19.0, 23.0, 27.0, 34.0, 32.0, 40.0]
	var sail := func(t: float) -> void:
		for k in ships.ships.size():
			# hard in, and stopped by the sand
			var g := clampf(t / (RUN + FLIES + 0.5 + k * 0.16), 0.0, 1.0)
			_lie(ships.ships[k], ends[k] + way * from[k] * (1.0 - g) * (1.0 - 0.28 * g), -way, HULL)
	sail.call(0.0)
	eye.current = true
	_bare(true)
	eye.v_offset = 0.0
	eye.fov = 46.0
	var stand := func(t: float) -> void:
		eye.look_at_from_position(_bow(Vector3(-3.1, 2.0, 1.45)), _bow(Vector3(2.0, 1.15, -0.1)).lerp(spot + Vector3(0, 1.4, 0), 0.62 + 0.1 * minf(1.0, t / RUN)), Vector3.UP)
	stand.call(0.0)
	_mast(false)
	_glare(0.25)
	_cut(0.0, 0.35)
	_speak("spear")
	Audio.sfx("war_sails", Vector3.INF, WarSound.HERE)
	var t := 0.0
	var king := _king()
	var step := 0
	var hand := func() -> Vector3: return _bow(Vector3(0.1, 2.05, 0.42))
	while t < RUN + 0.35 and not _skip:
		await get_tree().process_frame
		if not is_inside_tree(): return
		t += get_process_delta_time()
		sail.call(t)
		stand.call(t)
		if step == 0 and t > RUN - 1.05:
			step = 1
			_speak("heads")
			if king >= 0: v.crowd.play(king, "throw_free")
		if step == 1 and t > RUN - 0.35:
			step = 2
			spear.fly(hand.call(), spot, FLIES)
	_mast(true)
	_glare(1.0)
	# from the beach: it comes down in front of us with the ships behind it
	if not _skip:
		var low := spot - way * 3.9 + along * 1.9
		low.y = v.field.height_at(low.x, low.z) + 1.15
		var u := 0.0
		while u < FLIES + 1.7 and not _skip:
			await get_tree().process_frame
			if not is_inside_tree(): return
			var d := get_process_delta_time()
			u += d
			t += d
			sail.call(t)
			eye.fov = 50.0
			eye.look_at_from_position(low - way * 0.12 * u, spot + way * 5.0 + Vector3(0, 1.5, 0), Vector3.UP)
			if step == 2 and u > FLIES + 0.15:
				step = 3
				Audio.sfx("war_spear", spot)
				_line("", "", "")
				for m in _crew: v.crowd.play(int(m.h), "cheer", randf() * 0.4)
	_line("", "", "")
	await _come_ashore(key, c, sail, t, spot)

## the camp goes up and the men run to their places while the view climbs to where orders are given from
func _come_ashore(key: String, c: Cell, sail: Callable, t: float, spot: Vector3) -> void:
	spear.stand(spot)
	Landing.land(w, key)
	var evs := v.b.take_events()
	var at := camp_of(w)
	if at and at != c: spear.stand(spear_spot(at))
	v.rig.shoulder_k = 0.0
	v.view_lines(true)
	if not _skip: await v.own_picture()
	_raise_camp(at if at else c)
	for e: Dictionary in evs:
		if e.e != "town": continue
		if not _skip: await v.own_picture()
		v._war_dress(int(e.i))
	var come := evs.filter(func(e: Dictionary) -> bool: return e.e == "spawn")
	var men: Array[UnitNode] = []
	_bare(false)
	_bare(true)
	# up to a view of the camp, and not of the whole island he chose the beach from
	v.rig.look_at_point(v.field.cell_pos(at if at else c), clampf(v.rig._goal_dist, 34.0, 52.0))
	v.rig.snap()
	var a := eye.global_transform
	var fov := eye.fov
	var over := _over_hills(a.origin, v.rig.cam.global_transform.origin)
	var k := 0.0
	if _skip: sail.call(99.0)
	while k < 1.0:
		await get_tree().process_frame
		if not is_inside_tree(): return
		var d := get_process_delta_time()
		t += d
		sail.call(t)
		k = 1.0 if _skip else minf(1.0, k + d / 3.0)
		var e := smoothstep(0.0, 1.0, k)
		# out of the lens before they come up the beach
		while come.size():
			men.append(_muster(come.pop_front()))
			if not _skip: break          # one company to a picture
		if (k > 0.36 or _skip) and come.is_empty() and men.size():
			_run_up(men, spot)
			men = []
		var z := v.rig.cam.global_transform
		eye.global_transform = Transform3D(_turned(a.basis, z.basis, e), _climb(a.origin, z.origin, e, over))
		eye.fov = lerpf(fov, v.rig.cam.fov, e)
		eye.v_offset = v.rig.cam.v_offset * e
	if _skip: sail.call(99.0)
	# hours go by while the camp is made
	if not _skip:
		await _cut(1.0, 0.35)
		if not is_inside_tree(): return
	_to_his_hour()
	_leave(c)
	if not _skip:
		for i in 2: await get_tree().process_frame
		if not is_inside_tree(): return
		await _cut(0.0, 0.5)
		if not is_inside_tree(): return
	film = false
	_bare(false)
	v.rig.cam.current = true
	v.rig.enabled = true
	v._sync()
	v.hud.visible = true
	if v.war_ui: v.war_ui.visible = true
	if is_instance_valid(_ui): _ui.queue_free()
	_ui = null
	_dark = null
	Audio.ambience(0.55, 0.45)

## where the view is on its way up, `over` being how much higher than it need go on open ground
static func _climb(from: Vector3, to: Vector3, e: float, over: float) -> Vector3:
	return from.lerp(from + Vector3(0, 14, 0), e).lerp(from.lerp(to, e), e) + Vector3(0, over * sin(PI * e), 0)

## enough to keep out of a mountain beside the beach and the boulders on it
func _over_hills(from: Vector3, to: Vector3) -> float:
	var most := 0.0
	for i in range(2, 19):
		var e := i / 20.0
		var p := _climb(from, to, e, 0.0)
		most = maxf(most, (v.field.height_at(p.x, p.z) + BOULDERS * minf(1.0, e * 5.0) - p.y) / sin(PI * e))
	return minf(most, 24.0)

const BOULDERS := 7.0

## the men are out of them now: the hulls that lie beside the camp stay, without masts or oars, and the rest pull off
func _leave(c: Cell) -> void:
	_clear_ships()
	var way := seaward(c)
	_beach(c, way)

func _raise_camp(c: Cell) -> void:
	_pitch(c)
	if tents == null: return
	Fx.of(v).dust(Fx.ground(tents.position), 14.0, 2.4)
	if _skip: return
	tents.scale = Vector3(1, 0.02, 1)
	create_tween().tween_property(tents, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(1.0)

## one of the companies that came, waiting a long way off until it's time to run up the beach
func _muster(e: Dictionary) -> UnitNode:
	var n := v._spawn(e, false)
	n.set_facing(int(e.facing), true)
	if _bared.size(): for x: Node3D in [n.bar_bg, n.ring, n.wreath]: if x and x.visible: x.visible = false; _bared.append(x)
	if not _skip: n.position += Vector3(0, 0, FAR)
	return n

const FAR := 600.0
## from the water to their places
func _run_up(men: Array[UnitNode], spot: Vector3) -> void:
	for n in men:
		if n.position.z < FAR * 0.6: continue
		var to := n.position - Vector3(0, 0, FAR)
		n.position = to if _skip else spot.lerp(to, 0.25)
		if _skip: continue
		n.anim_move(true, 9.0)
		v._ride_over(n, to, 1.5 + randf() * 0.5)

# ------------------------------------------------------------------ Macedon landing on you

var _shore: Cell = null

## their six sails, lying off the shore they've been seen making for
func offshore() -> void:
	if w.state.landing.is_empty() or ships.ships.size(): return
	var c: Cell = v.b.map.cells[int(w.state.landing.i)]
	_shore = c
	for k in 6: _hull(_lying(k, _out()), -seaward(c), FAR_HULL, true)
	_lead = v._place_name("Macedon\nAshore when turn %d ends" % int(w.state.landing.turn), Color("#ff9d86"), 42)
	v.remove_child(_lead)
	add_child(_lead)
	_lead.position = _lying(1, _out()) + Vector3(0, 9.5, 0)

## how far off they lie, in hexes, and where each of them does
func _out() -> float: return 2.2 if v.b.turn >= int(w.state.landing.turn) else 3.6
func _lying(k: int, out: float) -> Vector3:
	var way := seaward(_shore)
	return v.field.cell_pos(_shore) + way * HexMap.HW * out + way.cross(Vector3.UP) * (float(k % 3) - 1.0) * 5.4 + way * (float(k / 3) * 9.6 + (k % 3) * 0.9)

## a turn goes by and they're nearer
func come_on() -> void:
	if _shore == null or _lead == null or w.state.landing.is_empty(): return
	var a: Array[Vector3] = []
	for n in ships.ships: a.append((n.get_meta("base") as Transform3D).origin)
	var up := _lead.position
	var out := _out()
	create_tween().tween_method(func(k: float) -> void:
		if _lead == null: return
		for j in ships.ships.size(): _lie(ships.ships[j], a[j].lerp(_lying(j, out), k), -seaward(_shore), FAR_HULL)
		_lead.position = up.lerp(_lying(1, out) + Vector3(0, 9.5, 0), k), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE)

func seen_off() -> void:
	offshore()
	if _shore == null: return
	Audio.sfx("horn", v.field.cell_pos(_shore), -3.0)
	var pts: Array[Vector3] = [v.field.cell_pos(_shore), _lead.position + Vector3(0, 2, 0)]
	for n in ships.ships: pts.append((n.get_meta("base") as Transform3D).origin)
	v.rig.ease_k = 4.0
	v.show_all(pts, 48.0)
	await v.wait(2.0)

## how many of these events are the landing itself, which is shown as one scene: 0 when it doesn't start here
static func span(evs: Array, i: int) -> int:
	if evs[i].e != "town" and evs[i].e != "spawn": return 0
	for k in range(i, evs.size()):
		if evs[k].e == "spear_in": return k - i + 1
		if not evs[k].e in ["town", "spawn", "text", "chron"]: return 0
	return 0

## they run in, the spear comes over the bows, and there's a camp
func theirs(evs: Array) -> void:
	var c: Cell = v.b.map.cells[int(evs.back().i)]
	if ships.ships.is_empty(): _shore = c
	var way := seaward(c)
	var along := way.cross(Vector3.UP)
	var spot := spear_spot(c)
	if _lead: _lead.queue_free(); _lead = null
	v.rig.look_at_point(v.field.cell_pos(c) + way * 2.0, 36.0)
	await v.wait(0.6)
	var a: Array[Vector3] = []
	var z: Array[Vector3] = []
	for k in ships.ships.size():
		a.append((ships.ships[k].get_meta("base") as Transform3D).origin)
		z.append(_ashore(c, way, k) if k < 3 else _aground(v.field.cell_pos(c) + along * (float(k) - 4.0) * 5.0, way) + way * 9.0)
	Audio.sfx("horn", v.field.cell_pos(c))
	Audio.sfx("war_sails", v.field.cell_pos(c))
	var run := func(k: float) -> void:
		for j in ships.ships.size(): _lie(ships.ships[j], a[j].lerp(z[j], k), -way, lerpf(FAR_HULL, HULL if j < 3 else FAR_HULL, k))
	if ships.ships.size():
		var tw := create_tween()
		tw.tween_method(run, 0.0, 1.0, 2.0 / v.spd).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await v.wait(1.1)
	if spear == null: spear = SpearNode.make(); add_child(spear); _dye()
	await spear.fly(v.field.cell_pos(c) + way * 11.0 + Vector3(0, 2.6, 0), spot, 1.0 / v.spd)
	Audio.sfx("war_spear", spot)
	_raise_camp(c)
	for e: Dictionary in evs:
		if e.e == "town": v._war_dress(int(e.i))
	var men: Array[UnitNode] = []
	for e: Dictionary in evs: if e.e == "spawn": men.append(_muster(e)); await v.own_picture()
	_run_up(men, spot)
	for e: Dictionary in evs: if e.e in ["text", "chron"]: await v._play_one(e)
	await v.wait(1.5)
	_leave(c)
