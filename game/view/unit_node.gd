class_name UnitNode
extends Node3D
## One company on the field: its soldiers (real rigged men drawn by the Crowd), the coloured ring and
## the strength bar. Elephants, chariots and stone-throwers are BeastRigs: the beast or machine with
## its crew and team. Soldiers fall one by one as the company loses strength and stay where they fell.

const SKIN := Color(0.78, 0.6, 0.45)
const BRONZE := Color(0.72, 0.52, 0.26)
const GOLD := Color(0.93, 0.74, 0.3)
const WOOD := Color(0.45, 0.32, 0.2)
const HORSE := [Color(0.42, 0.28, 0.18), Color(0.3, 0.2, 0.14), Color(0.55, 0.42, 0.3)]

static var _mats: Dictionary = {}

var id: int
var info: Dictionary
var figs: Array[Node3D] = []
var shown := 0
var ring: MeshInstance3D
var bar_bg: MeshInstance3D
var bar_fill: MeshInstance3D
var fill_mesh: QuadMesh
var side_col: Color
var hp := 0.0
var maxhp := 1.0
var routed := false
var body: Node3D          ## everything that lunges and turns
const BAR_W := 2.2

## the battlefield that new companies join, set by the battle view. Each company then keeps its own, so an
## old field on its way out never writes into the one that replaces it
static var field_crowd: Crowd
static var field_height: Callable
var crowd: Crowd = field_crowd
var height_fn: Callable = field_height        ## ground height at (x, z)
var kit := ""
var men: Array[Dictionary] = []             ## {h, off, yaw, alive}
var _last_xf := Transform3D()
var _clip := "idle"

## the dyed cloth of each army: the art direction's palette, deeper than the ring colours
const CLOTH := {"mac": Color("#5a3078"), "car": Color("#a3201f"), "ely": Color("#6f7d3a"), "cam": Color("#c06a28"),
	"syr": Color("#2a7f96"), "rom": Color("#b8432c"), "reb": Color("#5f6a32"), "neu": Color("#8a7a5a")}

static func kit_for(v: Dictionary) -> String:
	if not field_crowd or not Crowd.has_kit("hoplite"): return ""
	var cls: String = v.cls
	var a: int = DB.unit(v.t).a
	var mac: bool = v.fac == "mac"
	var own: String = DRESS.get(str(v.t), "")
	if own != "" and Crowd.has_kit(own): return own
	match cls:
		"hero": return "hero_mac" if mac else "swordsman"
		"heavy": return ("hoplite_mac" if mac else "hoplite") if a == 0 else "swordsman"
		"spear": return "hoplite_mac" if mac else "hoplite"
		"pike": return "pikeman"
		"skirm": return "skirmisher"
		"missile": return "archer" if a == 2 else "slinger"
		"cav", "lcav":
			if not Crowd.has_kit("horse"): return ""
			match str(v.t):
				"companion", "royalile": return "cav_mac"
				"prodromoi": return "lcav"
				"numidian": return "numidian"
			return "lcav" if cls == "lcav" else "cav"
		"ele":
			# Macedon's elephants came from India with Porus's mahouts; Carthage's are the African forest kind
			var k := "elephant_ind" if str(v.t) == "elephantM" or v.fac in ["mac", "syr"] else "elephant_afr"
			return k if Crowd.has_kit(k) else ""
		"chariot": return "chariot" if Crowd.has_kit("chariot") else ""
		"siege": return "engine" if Crowd.has_kit("engine") else ""
	return ""

## peoples and guards with a look of their own; everyone else is dressed by the work they do
const DRESS := {"argyraspid": "silver", "agema": "agema", "libyan": "libyan", "sacred": "sacred", "iberian": "iberian", "celt": "celt",
	"hastati": "hastatus", "principes": "princeps", "triarii": "triarius", "militia": "militia"}
const SPEARS := ["hoplite", "hoplite_mac", "pikeman", "silver", "libyan", "sacred", "triarius", "militia"]     ## they thrust
const SWORDS := ["swordsman", "agema", "iberian", "celt", "hastatus", "princeps"]                             ## they cut
const RIDERS := ["cav_mac", "cav", "lcav", "numidian"]
var riders := false          ## men are mounted: each has a horse ("hh") and sits in its saddle
var beasts := false          ## men are elephants, chariots or engines: each entry carries its BeastRig ("rig")

static func mat(c: Color, unshaded := false, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [c.to_html(), unshaded, rough, metal]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m

static func fac_color(fac: String) -> Color:
	return Color.hex((int(DB.fac(fac).col) << 8) | 0xff)

var wreath: MeshInstance3D

func setup(v: Dictionary) -> void:
	info = v
	id = v.id
	hp = v.hp; maxhp = v.maxhp
	side_col = fac_color(v.fac)
	body = Node3D.new()
	add_child(body)
	_build_ring()
	kit = kit_for(v)
	if kit != "": _build_men()
	else: _build_figs()
	_build_bar()
	set_facing(int(v.facing), true)
	_leave_out(hp / maxhp)
	set_hp(hp)

## a company that marches under strength has gaps in it from the start, and nobody falls to make them
func _leave_out(k: float) -> void:
	if men.is_empty() or k >= 1.0: return
	for i in range(maxi(1, ceili(men.size() * k)), men.size()):
		var m: Dictionary = men[i]
		m.alive = false
		if beasts:
			for h: int in m.rig.handles(): crowd.remove(h)
			m.gone = true
			continue
		crowd.remove(m.h)
		if m.has("hh"): crowd.remove(m.hh)

func _build_ring() -> void:
	ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.75; t.outer_radius = 1.95; t.rings = 24; t.ring_segments = 4
	ring.mesh = t
	ring.scale = Vector3(1, 0.12, 1)
	ring.position.y = 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = side_col.lerp(Color.WHITE, 0.15) if info.side != "A" else side_col.lerp(Color.WHITE, 0.3)
	if info.boss: m.albedo_color = Color(0.95, 0.3, 0.25)
	if info.hero: m.albedo_color = GOLD
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

## formation offsets inside a hex for n figures, front rank first (local -z is the front)
static func formation(n: int, big: bool) -> Array:
	var s := 1.5 if big else 1.0
	match n:
		1: return [Vector3.ZERO]
		2: return [Vector3(-0.85 * s, 0, 0), Vector3(0.85 * s, 0, 0)]
		3: return [Vector3(0, 0, -0.6), Vector3(-0.85, 0, 0.5), Vector3(0.85, 0, 0.5)]
		4: return [Vector3(-0.6 * s, 0, -0.55 * s), Vector3(0.6 * s, 0, -0.55 * s), Vector3(-0.6 * s, 0, 0.6 * s), Vector3(0.6 * s, 0, 0.6 * s)]
		5: return [Vector3(-0.95, 0, -0.55), Vector3(0, 0, -0.55), Vector3(0.95, 0, -0.55), Vector3(-0.5, 0, 0.55), Vector3(0.5, 0, 0.55)]
	return [Vector3(-0.95, 0, -0.55), Vector3(0, 0, -0.55), Vector3(0.95, 0, -0.55), Vector3(-0.95, 0, 0.6), Vector3(0, 0, 0.6), Vector3(0.95, 0, 0.6)]

func _build_figs() -> void:
	var cls: String = info.cls
	var n: int = info.N
	var big := cls == "ele" or cls == "chariot"
	var offs := formation(n, big or info.mounted)
	for i in n:
		var f := Node3D.new()
		f.position = offs[i]
		body.add_child(f)
		if cls == "ele": _elephant(f)
		elif cls == "chariot": _chariot(f)
		elif cls == "siege": _engine(f)
		elif info.mounted: _rider(f, i)
		else: _man(f, Vector3.ZERO, i == 0)
		figs.append(f)
	shown = n

## soldiers in ranks inside the hex, front rank first (local -z is the front)
func _men_layout() -> Array:
	var cls: String = info.cls
	var out := []
	if cls == "hero":
		return [Vector3.ZERO]
	if riders:
		# two ranks of three horses, nose to tail, a little staggered
		var rr := RandomNumberGenerator.new()
		rr.seed = int(info.id) * 131 + 7
		for k in 2:
			for f in 3:
				out.append(Vector3((f - 1) * 1.35 + (0.3 if k == 1 else 0.0) + rr.randf_range(-0.1, 0.1), 0, (k - 0.5) * 2.25 + rr.randf_range(-0.12, 0.12)))
		return out
	var loose := cls == "skirm" or cls == "missile"
	var files := 4 if not loose else 4
	var ranks := 4 if not loose else 3
	var sx := 0.92 if not loose else 1.15
	var sz := 0.95 if not loose else 1.25
	var r := RandomNumberGenerator.new()
	r.seed = int(info.id) * 131 + 7
	for k in ranks:
		for f in files:
			var x := (f - (files - 1) / 2.0) * sx
			var z := (k - (ranks - 1) / 2.0) * sz
			if loose: x += (k % 2) * sx * 0.5 - sx * 0.25
			var j := 0.06 if not loose else 0.28
			out.append(Vector3(x + r.randf_range(-j, j), 0, z + r.randf_range(-j, j)))
	return out

## where each beast stands in the hex (its own origin: an elephant's centre, a chariot's axle, the
## engine's bed); two elephants side by side, three chariots in a shallow wedge, one engine
func _beast_layout() -> Array[Vector3]:
	match kit:
		"chariot": return [Vector3(-1.55, 0, 1.3), Vector3(0, 0, 0.85), Vector3(1.55, 0, 1.3)]
		"engine": return [Vector3(0, 0, -0.1)]
	return [Vector3(-1.3, 0, 0.25), Vector3(1.3, 0, -0.25)]

func _cloth() -> Color:
	if info.hero: return Color("#8a2a3c")
	return CLOTH.get(info.fac, Color("#8a7a5a"))

func _build_men() -> void:
	riders = kit in RIDERS
	var offs := _men_layout()
	_spots = offs
	var tint := _cloth()
	var r := RandomNumberGenerator.new()
	r.seed = int(info.id) * 977 + 3
	if BeastRig.is_beast(kit):
		beasts = true
		_spots = _beast_layout()
		for o: Vector3 in _beast_layout():
			var rig := BeastRig.make(crowd, kit, tint, r.randf(), int(info.id), str(info.fac))
			men.append({"h": rig.h, "off": o, "yaw": r.randf_range(-0.06, 0.06), "alive": true, "rig": rig})
		shown = men.size()
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		return
	for o in offs:
		var h := crowd.add(kit, tint, r.randf(), int(info.id))
		var yaw := r.randf_range(-0.12, 0.12) if info.cls != "skirm" else r.randf_range(-0.35, 0.35)
		var m := {"h": h, "off": o, "yaw": yaw, "alive": true}
		if riders:
			m.yaw = r.randf_range(-0.08, 0.08)
			m.hh = crowd.add("horse_bare" if kit == "numidian" else "horse", tint, r.randf(), int(info.id))
			crowd.play(m.hh, "idle", 0.0, r.randf() * 3.0)
		men.append(m)
		crowd.play(h, _idle_clip(), 0.0, r.randf() * 2.0)
	shown = men.size()
	_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

var _spots: Array = []         ## the places in the hex, front rank first

func _idle_clip() -> String:
	if riders: return "ride"
	return "idle_free" if kit == "archer" or kit == "slinger" else "idle"

var _far := false

func _process(_d: float) -> void:
	if not is_inside_tree(): return
	var cam := get_viewport().get_camera_3d()
	# bars keep a steady size on screen instead of filling it in a close-up
	if cam and bar_bg:
		var s := clampf(cam.global_position.distance_to(global_position) / 55.0, 0.15, 1.0)
		bar_bg.scale = Vector3.ONE * s
		bar_fill.scale = Vector3.ONE * s
		if wreath: wreath.scale = Vector3.ONE * s
	if men.is_empty(): return
	# detailed men close to the camera, light ones further off
	if cam:
		var d := cam.global_position.distance_to(global_position)
		var fa := Quality.far_at()
		var far := d > (fa + 4.0 if not _far else fa - 4.0)
		if far != _far: _far = far; crowd.set_far(int(info.id), far)
	var xf := body.global_transform
	if _dress_in > 0.0:
		_dress_in -= _d
		if _dress_in <= 0.0 and not out: _dress()
	if out: _walk_men(xf, _d)
	if beasts:
		_place_beasts(xf, _d)
		return
	if riders: _seat_riders()
	if xf.is_equal_approx(_last_xf) and not out: return
	_last_xf = xf
	var scl := 1.08 if info.cls == "hero" else 1.0
	var base := 0.0
	if height_fn.is_valid(): base = float(height_fn.call(global_position.x, global_position.z))
	for m in men:
		if not m.alive: continue
		var p: Vector3 = m.at if out else xf * m.off
		# each man stands on the ground under his own feet; lifts and drops of the company carry over
		if height_fn.is_valid(): p.y = float(height_fn.call(p.x, p.z)) + (xf.origin.y - base)
		var bas := (Basis(Vector3.UP, m.ang) if out else xf.basis * Basis(Vector3.UP, m.yaw)).orthonormalized().scaled(Vector3(scl, scl, scl))
		if riders:
			# the horse stands on the ground, pitched to the slope under it; the rider follows in _seat_riders
			var fwd := -bas.z.normalized()
			var hf := float(height_fn.call(p.x + fwd.x * 1.1, p.z + fwd.z * 1.1)) if height_fn.is_valid() else p.y
			var hb := float(height_fn.call(p.x - fwd.x * 1.1, p.z - fwd.z * 1.1)) if height_fn.is_valid() else p.y
			var pitch := atan2(hf - hb, 2.2)
			crowd.place(m.hh, Transform3D(bas * Basis(Vector3.RIGHT, pitch), p))
			continue
		crowd.place(m.h, Transform3D(bas, p))

# ------------------------------------------------------------------ out of the ranks: the fight itself

## Men in a melee (and on the way there and back) have their own place in the world: at, ang (where they are),
## to, look (where they're going), v (metres a second), row (their rank in the line), next (their next blow).
var out := false
var fighting := false
var pace := 1.0                ## the battle's speed
var _dress_in := 0.0
var _home := false             ## on the way back to the ranks

func man_pos(m: Dictionary) -> Vector3: return m.at if out else body.global_transform * (m.off as Vector3)

func _step_out() -> void:
	if out: return
	var xf := body.global_transform
	for m in men:
		m.at = xf * (m.off as Vector3)
		m.ang = body.global_rotation.y + float(m.yaw)
		m.run = false
		m.late = 0.0
	out = true

## leave the ranks for a place in the line of battle, there within `sec` seconds
func join_line(list: Array, ahead: Vector3, sec: float, charge: bool) -> void:
	_step_out()
	_home = false
	fighting = true
	for x: Dictionary in list:
		var m: Dictionary = x.m
		m.to = x.at
		m.row = x.row
		m.look = atan2(-ahead.x, -ahead.z)
		m.late = randf() * sec * 0.25
		m.v = maxf(1.2, (m.at as Vector3).distance_to(m.to) / maxf(sec * 0.7, 0.05))
		m.next = randf_range(0.0, 0.5)
		_go_clip(m, true, charge)

func _go_clip(m: Dictionary, on: bool, fast: bool) -> void:
	m.run = on
	if beasts: (m.rig as BeastRig).move(on, float(m.v)); return
	if riders:
		if on: crowd.play(m.hh, "gallop" if fast else "walk", 0.0, randf() * 0.3)
		else: crowd.play(m.hh, "idle", 0.0, randf() * 2.0)
		return
	if on: crowd.play(m.h, "run" if fast else "march", 0.0, randf() * 0.3, clampf(float(m.v) / (RUN_MPS if fast else WALK_MPS), 0.8, 1.9))
	else: crowd.play(m.h, ("ready" if kit in SPEARS or kit in SWORDS else _idle_clip()) if fighting else _idle_clip(), 0.0, randf())

func _walk_men(xf: Transform3D, d: float) -> void:
	var still := true
	var step := d * pace
	for m in men:
		if not m.alive: continue
		if _home:
			m.to = xf * (m.off as Vector3)
			m.look = xf.basis.get_euler().y + float(m.yaw)
		if m.late > 0.0: m.late -= step; still = false; continue
		var gap: Vector3 = (m.to as Vector3) - (m.at as Vector3)
		gap.y = 0
		var far := gap.length()
		var look: float = m.look
		if far > 0.03:
			still = false
			m.at = (m.at as Vector3) + gap / far * minf(far, float(m.v) * step)
			# a man with some way to go looks where he's running
			if far > 1.5: look = atan2(-gap.x, -gap.z)
		elif m.run: _go_clip(m, false, false)
		m.ang = lerp_angle(m.ang, look, 1.0 - exp(-10.0 * step))
		if absf(angle_difference(m.ang, look)) > 0.05: still = false
		if fighting and far < 0.25 and int(m.row) < 2: _trade(m, step)
	if _home and still:
		out = false
		_home = false
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

## a man in the first two ranks keeps at it: a blow, a shield raised, a breath
func _trade(m: Dictionary, step: float) -> void:
	m.next = float(m.next) - step
	if m.next > 0.0: return
	m.next = randf_range(0.7, 1.5)
	if beasts:
		m.next = randf_range(1.8, 2.8)
		(m.rig as BeastRig).attack(false)
		return
	if riders:
		crowd.play(m.h, attack_clip(false))
		if m.row == 0 and randf() < 0.3:
			crowd.play(m.hh, "rear")
			crowd.play(m.hh, "idle", Crowd.clip_len("rear", crowd.kit_of(m.hh)), randf())
		return
	var r := randf()
	if m.row == 0 and r < 0.6 or r < 0.3: crowd.play(m.h, attack_clip(false))
	elif r < 0.85 and kit != "pikeman" and (kit in SPEARS or kit in SWORDS): crowd.play(m.h, "block")

## the line gives ground (or takes it)
func give(by: Vector3) -> void:
	if not fighting: return
	for m in men:
		if not m.alive or not m.has("to"): continue
		m.to = (m.to as Vector3) + by * randf_range(0.6, 1.3)
		m.v = 1.3

## the fight is over: the men left walk back and close up their ranks
func fall_in() -> void:
	if not out: return
	fighting = false
	_dress()

## the company's place moves to `to` while its men, wherever they are, make their own way there
func shift(to: Vector3, sec: float, back: bool) -> void:
	if men.is_empty():
		create_tween().tween_property(self, "position", to, sec)
		return
	_step_out()
	fighting = false
	position = to
	_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	_dress()
	for m: Dictionary in men:
		if m.alive and back: m.late = randf() * 0.12

## the living take the front places and the gaps go to the rear
func _dress() -> void:
	if men.is_empty() or riders and not out and shown == men.size(): return
	var live: Array = men.filter(func(m: Dictionary) -> bool: return m.alive)
	if live.is_empty() or info.cls == "hero": 
		if out: _home = true; for m: Dictionary in live: m.v = 2.4; m.late = 0.0
		return
	_step_out()
	var spots: Array = _spots.slice(0, live.size())
	var xf := body.global_transform
	var order := []
	for s: Vector3 in spots:
		var w := xf * s
		var best: Dictionary = live[0]
		for m: Dictionary in live:
			if (m.at as Vector3).distance_squared_to(w) < (best.at as Vector3).distance_squared_to(w): best = m
		live.erase(best)
		best.off = s
		order.append(best)
	for m: Dictionary in order:
		m.v = maxf(1.1, (m.at as Vector3).distance_to(xf * (m.off as Vector3)) / 0.8)
		m.late = randf() * 0.2
		_go_clip(m, true, float(m.v) > 2.2)
	men.assign(order + men.filter(func(m: Dictionary) -> bool: return not m.alive))
	_home = true

## beasts stand on the ground pitched to the slope under them; their crews ride along (every frame)
func _place_beasts(xf: Transform3D, d: float) -> void:
	var base := 0.0
	if height_fn.is_valid(): base = float(height_fn.call(global_position.x, global_position.z))
	var reach := 1.9 if kit.begins_with("elephant") else 1.2
	for m in men:
		var rig: BeastRig = m.rig
		if m.has("gone"): continue
		if m.alive:
			var p: Vector3 = m.at if out else xf * m.off
			var bas := (Basis(Vector3.UP, m.ang) if out else xf.basis * Basis(Vector3.UP, m.yaw)).orthonormalized()
			if height_fn.is_valid():
				p.y = float(height_fn.call(p.x, p.z)) + (xf.origin.y - base)
				var fwd := -bas.z
				var hf := float(height_fn.call(p.x + fwd.x * reach, p.z + fwd.z * reach))
				var hb := float(height_fn.call(p.x - fwd.x * reach, p.z - fwd.z * reach))
				bas = bas * Basis(Vector3.RIGHT, atan2(hf - hb, reach * 2.0))
			rig.xf = Transform3D(bas, p)
		rig.update(d)

## each rider sits in his horse's saddle as it moves under him (every frame: the seat bobs with the gait)
func _seat_riders() -> void:
	var lift := Vector3(0, 0.1, 0) - _ride_pelvis()
	for m in men:
		if not m.alive: continue
		var hx := crowd.transform_of(m.hh)
		crowd.place(m.h, hx * crowd.seat(m.hh) * Transform3D(Basis(), lift))

static var _pelvis := Vector3.INF
static func _ride_pelvis() -> Vector3:
	if _pelvis == Vector3.INF:
		var rp: Array = Crowd.meta.get("ride_pelvis", [0.0, 0.91, 0.08])
		_pelvis = Vector3(rp[0], rp[1], rp[2])
	return _pelvis

## every living man plays a clip; `front` limits it to the front rank (the rest hold `others`)
func anim(clip: String, spread := 0.0, front := 0, others := "") -> void:
	if men.is_empty(): return
	_clip = clip
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).play(clip, randf() * spread)
		return
	var files := 4
	for i in men.size():
		var m: Dictionary = men[i]
		if not m.alive: continue
		var c := clip
		if front > 0 and i >= files * front: 
			if others == "": continue
			c = others
		crowd.play(m.h, c, randf() * spread)

## the company moves: march (or run) in step-ish, then stand
## ground speeds of the motion-captured cycles, measured from the feet (tools/art/humans.py clips)
const WALK_MPS := 1.0
const RUN_MPS := 2.7

## speed: metres a second the company covers; the men walk or run with their stride matched to it
func anim_move(on: bool, speed := 0.0) -> void:
	if men.is_empty(): return
	if on and out:
		# off they go: whoever is still out of his place is back in it at once
		out = false; fighting = false; _home = false
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).move(on, speed)
		return
	if riders:
		Crowd.load_saddle()
		var g := "walk"
		if speed > 4.5: g = "gallop"
		elif speed > 1.9: g = "trot"
		var base: float = float(Crowd.saddle_speed.get(g, 7.0))
		var rate := clampf(speed / maxf(base, 0.1), 0.7, 1.6) if speed > 0.0 else 1.0
		for m in men:
			if not m.alive: continue
			crowd.play(m.hh, g if on else "idle", 0.0, randf() * 0.3 if on else randf() * 2.0, rate if on else 1.0)
			crowd.play(m.h, "ride", 0.0, randf() * 0.5)
		return
	var clip := "march" if kit not in ["archer", "slinger"] else "march_free"
	var rate := 1.0
	if on and speed > 0.0:
		if speed > WALK_MPS * 1.8:
			clip = "run"
			rate = clampf(speed / RUN_MPS, 0.8, 1.9)
		else:
			rate = clampf(speed / WALK_MPS, 0.7, 1.6)
	for m in men:
		if m.alive: crowd.play(m.h, clip if on else _idle_clip(), 0.0, randf() * 0.4 if on else 0.0, rate if on else 1.0)

func attack_clip(ranged: bool) -> String:
	if kit in SPEARS: return "thrust"
	if kit in SWORDS: return "slash" if randf() < 0.5 else "slash2"
	match kit:
		"numidian": return "ride_throw"
		"cav_mac", "cav", "lcav": return "ride_strike"
		"skirmisher": return "throw"
		"slinger": return "throw_free"
		"archer": return "shoot"
	return "thrust"

func anim_attack(ranged: bool) -> void:
	if men.is_empty(): return
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).attack(ranged)
		return
	var files := 4
	if riders:
		for i in men.size():
			var m: Dictionary = men[i]
			if not m.alive: continue
			crowd.play(m.h, attack_clip(ranged), randf() * 0.25)
			# the front horses rear into the enemy, the others stamp
			if not ranged and i < 3 and randf() < 0.4: crowd.play(m.hh, "rear", randf() * 0.15)
		return
	for i in men.size():
		var m: Dictionary = men[i]
		if not m.alive: continue
		if ranged or i < files * 2: crowd.play(m.h, attack_clip(ranged), randf() * 0.25)
		else: crowd.play(m.h, "ready" if kit in SPEARS else _idle_clip())

func anim_hurt() -> void:
	if men.is_empty(): return
	if beasts:
		for m in men: if m.alive and randf() < 0.7: (m.rig as BeastRig).hurt()
		return
	for i in mini(4, men.size()):
		var m: Dictionary = men[i]
		if not (m.alive and randf() < 0.6): continue
		if riders:
			crowd.play(m.h, "ride_hit", randf() * 0.15)
			if randf() < 0.5: crowd.play(m.hh, "hit", randf() * 0.15)
		else: crowd.play(m.h, "hit" if randf() < 0.7 else "knock", randf() * 0.15)

func anim_settle() -> void:
	if men.is_empty(): return
	if out: fall_in(); return
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).idle()
		return
	for m in men:
		if not m.alive: continue
		if riders: crowd.play(m.hh, "idle", randf() * 0.4, randf() * 3.0)
		crowd.play(m.h, _idle_clip() if not routed or riders else "idle_free", randf() * 0.4)

func anim_cheer() -> void:
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).cheer()
		return
	for m in men:
		if m.alive and randf() < 0.7: crowd.play(m.h, "ride_cheer" if riders else "cheer", randf() * 0.3)

## a man falls where he stands and stays there; the company closes up around the gap
func _kill(m: Dictionary, delay: float) -> void:
	m.alive = false
	if beasts:
		var rig: BeastRig = m.rig
		rig.die(delay)
		crowd.corpses.append_array(rig.handles())
		while crowd.corpses.size() > MAX_CORPSES:
			crowd.remove(crowd.corpses.pop_front())
		return
	if riders:
		# the horse goes down on its side; the rider is thrown clear and falls beside it
		var hx := crowd.transform_of(m.hh)
		var side := hx.basis.x.normalized() * -1.3
		var p := hx.origin + side
		if height_fn.is_valid(): p.y = float(height_fn.call(p.x, p.z))
		crowd.place(m.h, Transform3D(hx.basis.orthonormalized(), p))
		crowd.play(m.hh, "die", delay)
		crowd.corpses.append(m.hh)
	crowd.play(m.h, "die", delay)
	crowd.corpses.append(m.h)
	while crowd.corpses.size() > MAX_CORPSES:
		crowd.remove(crowd.corpses.pop_front())

const MAX_CORPSES := 260

## every remaining man falls (the company is destroyed)
func fall_all() -> void:
	for m in men:
		if m.alive: _kill(m, randf() * 0.6)

func _mesh(parent: Node3D, m: Mesh, c: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, rough := 0.85, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(c, false, rough, metal)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static var _shapes: Dictionary = {}
static func shape(k: String) -> Mesh:
	if _shapes.has(k): return _shapes[k]
	var m: Mesh
	match k:
		"torso": var c := CapsuleMesh.new(); c.radius = 0.2; c.height = 0.9; c.radial_segments = 10; c.rings = 3; m = c
		"legs": var c := CylinderMesh.new(); c.top_radius = 0.17; c.bottom_radius = 0.12; c.height = 0.8; c.radial_segments = 8; m = c
		"head": var s := SphereMesh.new(); s.radius = 0.13; s.height = 0.26; s.radial_segments = 10; s.rings = 6; m = s
		"helm": var s := SphereMesh.new(); s.radius = 0.15; s.height = 0.18; s.is_hemisphere = true; s.radial_segments = 10; s.rings = 4; m = s
		"crest": var b := BoxMesh.new(); b.size = Vector3(0.04, 0.12, 0.3); m = b
		"shield": var c := CylinderMesh.new(); c.top_radius = 0.42; c.bottom_radius = 0.42; c.height = 0.05; c.radial_segments = 16; m = c
		"oval": var c := CylinderMesh.new(); c.top_radius = 0.34; c.bottom_radius = 0.34; c.height = 0.05; c.radial_segments = 12; m = c
		"pelte": var c := CylinderMesh.new(); c.top_radius = 0.26; c.bottom_radius = 0.26; c.height = 0.04; c.radial_segments = 10; m = c
		"spear": var c := CylinderMesh.new(); c.top_radius = 0.015; c.bottom_radius = 0.02; c.height = 2.6; c.radial_segments = 4; m = c
		"sarissa": var c := CylinderMesh.new(); c.top_radius = 0.015; c.bottom_radius = 0.025; c.height = 5.5; c.radial_segments = 4; m = c
		"sword": var b := BoxMesh.new(); b.size = Vector3(0.05, 0.7, 0.02); m = b
		"bow": var t := TorusMesh.new(); t.inner_radius = 0.48; t.outer_radius = 0.52; t.rings = 12; t.ring_segments = 3; m = t
		"jav": var c := CylinderMesh.new(); c.top_radius = 0.01; c.bottom_radius = 0.012; c.height = 1.5; c.radial_segments = 4; m = c
		"horse": var b := CapsuleMesh.new(); b.radius = 0.32; b.height = 1.7; b.radial_segments = 10; b.rings = 3; m = b
		"hneck": var b := BoxMesh.new(); b.size = Vector3(0.22, 0.7, 0.3); m = b
		"hhead": var b := BoxMesh.new(); b.size = Vector3(0.2, 0.22, 0.55); m = b
		"hleg": var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.045; c.height = 0.95; c.radial_segments = 6; m = c
		"ele": var b := CapsuleMesh.new(); b.radius = 0.85; b.height = 2.9; b.radial_segments = 12; b.rings = 4; m = b
		"eleg": var c := CylinderMesh.new(); c.top_radius = 0.24; c.bottom_radius = 0.22; c.height = 1.4; c.radial_segments = 8; m = c
		"ehead": var s := SphereMesh.new(); s.radius = 0.6; s.height = 1.1; s.radial_segments = 12; s.rings = 6; m = s
		"trunk": var c := CylinderMesh.new(); c.top_radius = 0.1; c.bottom_radius = 0.2; c.height = 1.3; c.radial_segments = 8; m = c
		"tower": var b := BoxMesh.new(); b.size = Vector3(1.0, 0.7, 1.1); m = b
		"cart": var b := BoxMesh.new(); b.size = Vector3(1.0, 0.5, 0.8); m = b
		"wheel": var c := CylinderMesh.new(); c.top_radius = 0.45; c.bottom_radius = 0.45; c.height = 0.08; c.radial_segments = 12; m = c
		"frame": var b := BoxMesh.new(); b.size = Vector3(1.2, 0.35, 2.2); m = b
		"arm": var b := BoxMesh.new(); b.size = Vector3(0.12, 0.12, 2.0); m = b
	_shapes[k] = m
	return m

## a man: legs, torso in the faction's tunic, head, helmet, shield and weapon by kind
func _man(f: Node3D, at: Vector3, lead: bool) -> void:
	var fc := side_col
	var tunic := fc.darkened(0.15)
	var cls: String = info.cls
	var hero: bool = info.hero or info.boss != ""
	var metal := GOLD if hero else BRONZE
	if info.t == "sacred": tunic = Color(0.92, 0.9, 0.84)
	_mesh(f, shape("legs"), tunic.darkened(0.3), at + Vector3(0, 0.4, 0))
	_mesh(f, shape("torso"), tunic, at + Vector3(0, 1.1, 0))
	_mesh(f, shape("head"), SKIN, at + Vector3(0, 1.72, 0))
	if cls != "skirm" and cls != "missile": _mesh(f, shape("helm"), metal, at + Vector3(0, 1.77, 0), Vector3.ZERO, Vector3.ONE, 0.4, 0.8)
	if hero: _mesh(f, shape("crest"), Color(0.95, 0.95, 0.9) if info.boss == "" else Color(0.85, 0.15, 0.12), at + Vector3(0, 1.98, 0))
	var a: int = DB.unit(info.t).a
	# shield on the left arm, facing forward (-z)
	var sh := "shield"
	if cls == "skirm" or cls == "missile" or cls == "pike": sh = "pelte"
	if info.fac == "rom" or info.t == "libyan": sh = "oval"
	if not (cls == "missile" and a == 2):
		var shield_col := Color(0.95, 0.94, 0.9) if info.t == "sacred" else fc.lerp(metal, 0.25)
		_mesh(f, shape(sh), shield_col, at + Vector3(-0.3, 1.1, -0.18), Vector3(PI / 2, 0, 0), Vector3.ONE, 0.5, 0.3)
	# weapon in the right hand
	match a:
		0:
			if cls == "pike": _mesh(f, shape("sarissa"), WOOD, at + Vector3(0.25, 1.35, -1.6), Vector3(deg_to_rad(-75), 0, 0))
			else: _mesh(f, shape("spear"), WOOD, at + Vector3(0.28, 1.4, -0.2), Vector3(deg_to_rad(-20), 0, 0))
		1: _mesh(f, shape("sword"), Color(0.75, 0.75, 0.72), at + Vector3(0.32, 1.25, -0.3), Vector3(deg_to_rad(-50), 0, 0), Vector3.ONE, 0.3, 0.9)
		2: _mesh(f, shape("bow"), WOOD, at + Vector3(-0.25, 1.25, -0.2), Vector3(0, PI / 2, PI / 2), Vector3(1, 1, 0.4))
		3: _mesh(f, shape("jav"), WOOD, at + Vector3(0.3, 1.5, 0), Vector3(deg_to_rad(-30), 0, 0))

func _rider(f: Node3D, i: int) -> void:
	var hc: Color = HORSE[i % HORSE.size()]
	if info.hero: hc = Color(0.9, 0.88, 0.84)
	_mesh(f, shape("horse"), hc, Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0))
	_mesh(f, shape("hneck"), hc, Vector3(0, 1.65, -0.8), Vector3(deg_to_rad(-30), 0, 0))
	_mesh(f, shape("hhead"), hc, Vector3(0, 1.95, -1.1), Vector3(deg_to_rad(20), 0, 0))
	for p in [Vector3(-0.18, 0.47, -0.6), Vector3(0.18, 0.47, -0.6), Vector3(-0.18, 0.47, 0.6), Vector3(0.18, 0.47, 0.6)]:
		_mesh(f, shape("hleg"), hc.darkened(0.2), p)
	_man(f, Vector3(0, 0.75, 0.1), false)

func _elephant(f: Node3D) -> void:
	var g := Color(0.5, 0.48, 0.45)
	_mesh(f, shape("ele"), g, Vector3(0, 2.1, 0), Vector3(PI / 2, 0, 0))
	_mesh(f, shape("ehead"), g, Vector3(0, 2.5, -1.7))
	_mesh(f, shape("trunk"), g, Vector3(0, 1.6, -2.1), Vector3(deg_to_rad(-15), 0, 0))
	for p in [Vector3(-0.5, 0.7, -0.9), Vector3(0.5, 0.7, -0.9), Vector3(-0.5, 0.7, 0.9), Vector3(0.5, 0.7, 0.9)]:
		_mesh(f, shape("eleg"), g.darkened(0.15), p)
	_mesh(f, shape("tower"), side_col.darkened(0.2), Vector3(0, 3.2, 0.2))
	_man(f, Vector3(0, 2.6, -0.9), false)

func _chariot(f: Node3D) -> void:
	_mesh(f, shape("cart"), WOOD, Vector3(0, 0.75, 0.6))
	_mesh(f, shape("wheel"), WOOD.darkened(0.3), Vector3(-0.55, 0.45, 0.7), Vector3(0, 0, PI / 2))
	_mesh(f, shape("wheel"), WOOD.darkened(0.3), Vector3(0.55, 0.45, 0.7), Vector3(0, 0, PI / 2))
	for x in [-0.35, 0.35]:
		var h := Node3D.new(); h.position = Vector3(x, 0, -1.2); h.scale = Vector3(0.8, 0.8, 0.8); f.add_child(h)
		_mesh(h, shape("horse"), HORSE[0], Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0))
		_mesh(h, shape("hhead"), HORSE[0], Vector3(0, 1.8, -1.0), Vector3(deg_to_rad(20), 0, 0))
	_man(f, Vector3(0, 0.6, 0.6), false)

func _engine(f: Node3D) -> void:
	_mesh(f, shape("frame"), WOOD, Vector3(0, 0.5, 0))
	_mesh(f, shape("arm"), WOOD.darkened(0.2), Vector3(0, 1.1, -0.2), Vector3(deg_to_rad(-35), 0, 0))
	for p in [Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)]: _man(f, p, false)

func _build_bar() -> void:
	var top := 3.3
	if info.mounted: top = 4.0
	if info.cls == "ele": top = 6.4 if kit == "elephant_ind" else 5.4
	bar_bg = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(BAR_W + 0.16, 0.36)
	bar_bg.mesh = q
	bar_bg.material_override = _bar_mat(Color(0.08, 0.05, 0.04, 0.85))
	bar_bg.position.y = top
	add_child(bar_bg)
	bar_fill = MeshInstance3D.new()
	fill_mesh = QuadMesh.new(); fill_mesh.size = Vector2(BAR_W, 0.22)
	bar_fill.mesh = fill_mesh
	var c := side_col.lerp(Color.WHITE, 0.25)
	if info.side == "A": c = Color(0.55, 0.82, 0.45)
	if info.hero or info.boss != "": c = GOLD
	bar_fill.material_override = _bar_mat(c, 1)
	bar_fill.position.y = top
	add_child(bar_fill)
	if int(info.get("wr", 0)) > 0:
		# the king's wreath, beside the bar for the rest of the war
		wreath = MeshInstance3D.new()
		var wq := QuadMesh.new(); wq.size = Vector2(0.95, 0.95)
		wq.center_offset = Vector3(-BAR_W / 2 - 0.62, 0, 0)
		wreath.mesh = wq
		var wm := _bar_mat(Color.WHITE, 2)
		wm.albedo_texture = Portraits.wreath()
		wreath.material_override = wm
		wreath.position.y = top
		wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wreath)
	for b in [bar_bg, bar_fill]: b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _bar_mat(c: Color, prio := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.render_priority = 10 + prio
	m.fixed_size = false
	return m

func set_hp(v: float) -> void:
	hp = maxf(0, v)
	var k := clampf(hp / maxhp, 0, 1)
	fill_mesh.size = Vector2(maxf(0.001, BAR_W * k), 0.22)
	fill_mesh.center_offset = Vector3(-BAR_W / 2 + BAR_W * k / 2, 0, 0)
	if not men.is_empty():
		var alive := men.filter(func(m): return m.alive)
		var keep := maxi(1, ceili(men.size() * k)) if hp > 0 else 0
		var lose := alive.size() - keep
		# casualties come from the front ranks, where the fighting is
		while lose > 0:
			var live: Array = men.filter(func(m): return m.alive)
			var m: Dictionary = live[randi() % mini(live.size(), 8 if not beasts else 2)]
			if fighting:
				# in a fight it's the men at the line who fall, and the man behind steps up
				live.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.get("row", 0)) < int(y.get("row", 0)))
				m = live[randi() % mini(live.size(), 5 if not beasts else 2)]
				for o: Dictionary in live:
					if o != m and int(o.get("row", 0)) == int(m.get("row", 0)) + 1:
						o.to = m.to; o.row = m.row; o.v = 1.6; o.late = 0.5
						break
			_kill(m, randf() * 0.35)
			lose -= 1
		if alive.size() > keep and keep > 0 and not fighting: _dress_in = 1.1
		shown = keep
		return
	# figures fall away as the company loses strength
	var want := maxi(1, ceili(figs.size() * k)) if hp > 0 else 0
	if figs.size() == 1: want = 1 if hp > 0 else 0
	for i in figs.size():
		var vis := i < want
		if figs[i].visible and not vis: _drop(figs[i])
		elif vis and not figs[i].visible: figs[i].visible = true; figs[i].rotation = Vector3.ZERO; figs[i].position.y = 0
	shown = want

func _drop(f: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(f, "rotation:x", PI / 2.2, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "position:y", -1.5, 0.6)
	tw.tween_callback(func(): f.visible = false; f.position.y = 0)

func set_facing(dir: int, snap := false) -> void:
	# direction angles are atan2(x, z); figures face local -z, so add PI
	var ang: float = HexMap.DIRANG[dir] + PI
	if snap: body.rotation.y = ang
	else:
		var cur := body.rotation.y
		var diff := wrapf(ang - cur, -PI, PI)
		create_tween().tween_property(body, "rotation:y", cur + diff, 0.2)

func set_routed(on: bool) -> void:
	routed = on
	if beasts:
		for m in men:
			m.yaw = randf_range(-0.9, 0.9) if on else randf_range(-0.06, 0.06)
		return
	if not men.is_empty():
		for m in men:
			if m.alive: crowd.play(m.h, "idle_free" if on and not riders else _idle_clip(), randf() * 0.3)
			m.yaw = randf_range(-1.2, 1.2) if on else randf_range(-0.12, 0.12)
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		return
	for f in figs: f.rotation.z = 0.25 if on else 0.0

func set_selected(on: bool) -> void:
	ring.scale = Vector3(1.12, 0.2, 1.12) if on else Vector3(1, 0.12, 1)
