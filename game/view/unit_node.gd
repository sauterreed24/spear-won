class_name UnitNode
extends Node3D
## One company on the field: its soldiers (real rigged men drawn by the Crowd) in the order their arms call
## for, the officer, standard and trumpet at their head, the painted edge they stand inside and their plate. Elephants, chariots and stone-throwers are BeastRigs: the beast or machine with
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
var bar_fill: MeshInstance3D  ## an empty stand-in: the plate draws the whole bar
var side_col: Color
var hp := 0.0
var maxhp := 1.0
var routed := false
var body: Node3D          ## everything that lunges and turns

## the battlefield that new companies join, set by the battle view. Each company then keeps its own, so an
## old field on its way out never writes into the one that replaces it
static var field_crowd: Crowd
static var field_height: Callable
static var field_rect := Rect2()          ## the ground it stands on (x, z), so that beaten men know which way is out
var crowd: Crowd = field_crowd
var height_fn: Callable = field_height        ## ground height at (x, z)
var kit := ""
var men: Array[Dictionary] = []             ## {h, off, yaw, alive, rank, role, kit, scl}; role -1 for the ranks
var _last_xf := Transform3D()
## how far the men have turned from the way the company faces, to look at something. The painted edge doesn't turn with
## them: that is Unit.facing, and it decides blows from the side
var gaze := 0.0
func _stand_xf() -> Transform3D: return body.global_transform * Transform3D(Basis(Vector3.UP, gaze), Vector3.ZERO) if gaze != 0.0 else body.global_transform
var _clip := "idle"

## the dyed cloth of each army: the art direction's palette, deeper than the ring colours
const CLOTH := {"mac": Color("#5a3078"), "car": Color("#a3201f"), "ely": Color("#6f7d3a"), "cam": Color("#c06a28"),
	"syr": Color("#2a7f96"), "rom": Color("#b8432c"), "reb": Color("#5f6a32"), "neu": Color("#8a7a5a")}

static func kit_for(v: Dictionary) -> String:
	if not field_crowd or not Crowd.has_kit("hoplite"): return ""
	var cls: String = v.cls
	var a: int = DB.unit(v.t).a
	var mac: bool = v.fac == "mac"
	if v.get("vow", false) and Crowd.has_kit("horse"): return "cav"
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
				"companion", "royalile", "king": return "cav_mac"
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
var spared := 0              ## so many men are left standing whatever its strength says
var royal := false           ## Alexander is at the head of it
const IVORY := Color(0.97, 0.95, 0.88)
const TYRIAN := Color("#6e1850")
var lone := false             ## one man on one horse, by himself (Decius)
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

## In War each side has one colour, and every company of it stands on that and carries it, whoever they are: {"A", "B", "N"}.
## {} in the story, where a company has its people's
static var sides := {}
const WAR_DYE := {"mac": Color("#8d5cf2"), "car": Color("#dc3242"), "rom": Color("#f08a24"), "syr": Color("#1fb2d8")}
const FREE := Color("#b5a98f")          ## whoever belongs to neither side

## Rome and Carthage both dress in red. When those two meet Carthage has the purple she sold to everybody else
static func war_dyes(ours: String, foe: String) -> Dictionary:
	var dye := func(k: String) -> Color: return Color("#a05ae6") if k == "car" and "rom" in [ours, foe] else WAR_DYE.get(k, fac_color(k))
	return {"A": dye.call(ours), "B": dye.call(foe), "N": FREE}

var wreath: MeshInstance3D

func setup(v: Dictionary) -> void:
	info = v
	id = v.id
	royal = bool(v.get("king", false))
	lone = str(v.get("boss", "")) == "decius"
	hp = v.hp; maxhp = v.maxhp
	side_col = fac_color(v.fac)
	body = Node3D.new()
	add_child(body)
	kit = kit_for(v)
	if kit != "": _build_men()
	else: _build_figs()
	_build_ring()
	_build_bar()
	set_facing(int(v.facing), true)
	_leave_out(hp / maxhp)
	set_hp(hp)

## a company that marches under strength has gaps in it from the start, and nobody falls to make them
func _leave_out(k: float) -> void:
	if men.is_empty() or k >= 1.0: return
	# the gaps are at the back; whoever leads them is still there
	var order: Array = men.filter(func(m: Dictionary) -> bool: return int(m.role) >= 0) + men.filter(func(m: Dictionary) -> bool: return int(m.role) < 0)
	for i in range(maxi(1, ceili(men.size() * k)), men.size()):
		var m: Dictionary = order[i]
		m.alive = false
		if beasts:
			for h: int in m.rig.handles(): crowd.remove(h)
			m.gone = true
			continue
		crowd.remove(m.h)
		if m.has("hh"): crowd.remove(m.hh)

## the painted edge round the ground the company stands on. It follows the lie of the land, turns with the
## company and is heavier along the front
const RIM := 40
const CLIMB := 0.9               ## metres the edge may rise or fall from where the company stands
func _build_ring() -> void:
	ring = MeshInstance3D.new()
	ring.mesh = ArrayMesh.new()
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = load("res://view/unit_ring.gdshader")
	# ours on the blue side of purple and theirs on the orange side of red, so the two don't meet in the middle
	var c := side_col.lerp(Color(0.62, 0.5, 1.0) if info.side == "A" else Color(1.0, 0.36, 0.2) if info.side == "B" else Color.WHITE, 0.6 if info.side in ["A", "B"] else 0.12)
	if info.boss: c = Color(1.0, 0.2, 0.12)
	if info.hero: c = GOLD
	if royal: c = IVORY
	if sides.has(info.side): c = sides[info.side]
	_ring_mat.set_shader_parameter("army", c)
	ring.material_override = _ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

var _ring_mat: ShaderMaterial
var _by := false
## he is on their side of the field and takes no part: a pale ring, neither army's
func stand_by(on: bool) -> void:
	if on == _by: return
	_by = on
	if on: set_meta("ring", _ring_mat.get_shader_parameter("army"))
	_ring_mat.set_shader_parameter("army", Color(0.86, 0.84, 0.78) if on else get_meta("ring"))
var _plate: ShaderMaterial
var _half := Vector2(1.7, 1.7)      ## half the company's front and half its depth
var _mid := 0.0                     ## how far behind the hex's centre the middle of it stands

func _lay_ring(xf: Transform3D) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	var origin := ring.global_position
	var low := _floor(xf.origin)
	for k in RIM:
		var a := TAU * (k + 0.5) / RIM
		# a square with its corners well rounded
		var c := cos(a); var q := sin(a)
		var e := pow(pow(absf(c), 4.2) + pow(absf(q), 4.2), -1.0 / 4.2)
		var front := clampf((-q * e - 0.75) * 8.0, 0.0, 1.0)
		# where the ground goes up a wall or down a cliff the line stays on this side of it, near the men's feet
		var back := 1.0
		for turn in 4:
			var far := xf * Vector3(c * e * (_half.x + 0.34) * back, 0, q * e * (_half.y + 0.34) * back + _mid)
			if absf(_floor(far) - low) < CLIMB: break
			back -= 0.13
		for j in 2:
			var out := 0.34 if j == 1 else -0.3
			var p := xf * Vector3(c * e * (_half.x + out) * back, 0, q * e * (_half.y + out) * back + _mid)
			v.append(Vector3(p.x, clampf(_floor(p), low - CLIMB, low + CLIMB) + 0.05, p.z) - origin)
			uv.append(Vector2(front, j))
		var i := k * 2; var n := (k + 1) % RIM * 2
		ix.append_array(PackedInt32Array([i, i + 1, n + 1, i, n + 1, n]))
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var am: ArrayMesh = ring.mesh
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

## The ground under the company, read once at nine points while it moves and exactly once it stands: forty men
## asking for the height of the ground sixty times a second is what a march would cost otherwise
var _lie := PackedFloat32Array()
var _lie_at := Vector3.ZERO
var _rough := false
const LIE := 2.6
func _survey(c: Vector3, moving: bool) -> void:
	_rough = moving and height_fn.is_valid()
	if not _rough: return
	_lie_at = c
	_lie.resize(9)
	for j in 3: for i in 3: _lie[j * 3 + i] = float(height_fn.call(c.x + (i - 1) * LIE, c.z + (j - 1) * LIE))

func _floor(p: Vector3) -> float:
	if not height_fn.is_valid(): return p.y
	if not _rough: return float(height_fn.call(p.x, p.z))
	var u := clampf((p.x - _lie_at.x) / LIE + 1.0, 0.0, 1.999); var w := clampf((p.z - _lie_at.z) / LIE + 1.0, 0.0, 1.999)
	var i := int(u); var j := int(w)
	u -= i; w -= j
	return lerpf(lerpf(_lie[j * 3 + i], _lie[j * 3 + i + 1], u), lerpf(_lie[j * 3 + i + 3], _lie[j * 3 + i + 4], u), w)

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

## How each kind of company stands: files and ranks at Low, Medium and High, the space between men across and
## deep, how far a man strays from his place, and whether alternate ranks stand in the gaps.
## Pikes stand deepest and closest, shields locked behind; swordsmen need room to swing; javelins and bows
## make a loose screen.
const ORDER := {
	"pike": [[6, 5], [8, 6], [9, 7], 0.5, 0.62, 0.035, false],
	"spear": [[6, 4], [8, 5], [8, 6], 0.52, 0.72, 0.045, false],
	"sword": [[5, 4], [7, 5], [8, 5], 0.6, 0.78, 0.085, true],
	"levy": [[5, 4], [7, 5], [7, 6], 0.58, 0.72, 0.15, false],
	"loose": [[4, 4], [6, 4], [6, 5], 0.76, 0.98, 0.2, true],
}

func _order() -> String:
	if kit in ["pikeman", "silver"]: return "pike" if kit == "pikeman" else "spear"
	if info.cls in ["skirm", "missile"]: return "loose"
	if kit == "militia": return "levy"
	return "sword" if kit in SWORDS else "spear"

## the places in the ranks, front rank first (local -z is the front): [place, rank]
func _men_layout() -> Array:
	var out := []
	var r := RandomNumberGenerator.new()
	r.seed = int(info.id) * 131 + 7
	var q := Quality.get_level()
	if info.cls == "hero" and not riders:
		# the general, and his guard in an arc behind him
		out.append([Vector3(0, 0, -0.85), 0])
		var n: int = [4, 6, 8][q]
		for k in n:
			var a := lerpf(-1.25, 1.25, float(k) / (n - 1))
			out.append([Vector3(sin(a) * 1.5 + r.randf_range(-0.08, 0.08), 0, cos(a) * 1.15 - 0.05 + r.randf_range(-0.08, 0.08)), 1])
		return out
	if lone: return [[Vector3.ZERO, 0]]
	if riders:
		# the shock horse in a wedge behind its leader, everyone else in two loose lines; each rank rides in the gaps
		var rows: Array = [[1, 2, 3], [1, 2, 3, 4], [1, 2, 3, 4, 3]][q]
		if kit in ["lcav", "numidian"]: rows = [[3, 3], [4, 3, 2], [4, 4, 3]][q]
		var gap := 1.0 if kit == "cav_mac" or kit == "cav" else 1.22
		if royal: rows = [[1, 2, 3], [1, 2, 3, 2], [1, 2, 3, 4]][q]
		var deep := 1.28 if rows.size() > 3 else 1.45
		for k in rows.size():
			for f in rows[k]:
				var x: float = (f - (rows[k] - 1) / 2.0) * gap
				if kit in ["lcav", "numidian"]: x += r.randf_range(-0.14, 0.14)
				if royal and k == 0: out.append([Vector3(0, 0, -(rows.size() - 1) / 2.0 * deep - 0.6), 0]); continue
				out.append([Vector3(x + r.randf_range(-0.05, 0.05), 0, (k - (rows.size() - 1) / 2.0) * deep + r.randf_range(-0.1, 0.1)), k])
		return out
	var o: Array = ORDER[_order()]
	var files: int = o[q][0]
	var ranks: int = o[q][1]
	for k in ranks:
		for f in files:
			var x: float = (f - (files - 1) / 2.0) * o[3]
			var z: float = (k - (ranks - 1) / 2.0) * o[4] + 0.32
			if o[6]: x += (0.25 if k % 2 else -0.25) * o[3]
			var j: float = o[5]
			out.append([Vector3(x + r.randf_range(-j, j), 0, z + r.randf_range(-j, j)), k])
	return out

## the men who lead: their part, and where they stand in front of the ranks
func _leaders(front: float) -> Array:
	if info.cls == "hero" and not riders: return [[Regalia.STANDARD, Vector3(0.95, 0, -0.45)]]
	if riders: return []
	var loose := _order() == "loose"
	var out := [[Regalia.STANDARD, Vector3(0.05, 0, front - 0.62)], [Regalia.OFFICER, Vector3(0.85 if not loose else -0.8, 0, front - 0.74)]]
	if not loose and Quality.get_level() > 0: out.append([Regalia.TRUMPET, Vector3(-0.8, 0, front - 0.6)])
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
	var offs: Array = [] if BeastRig.is_beast(kit) else _men_layout()
	_spots = offs
	var tint := _cloth()
	var r := RandomNumberGenerator.new()
	r.seed = int(info.id) * 977 + 3
	if BeastRig.is_beast(kit):
		beasts = true
		_spots = _beast_layout()
		for o: Vector3 in _beast_layout():
			var rig := BeastRig.make(crowd, kit, tint, r.randf(), int(info.id), str(info.fac))
			men.append({"h": rig.h, "off": o, "yaw": r.randf_range(-0.06, 0.06), "alive": true, "rig": rig, "rank": 0, "role": -1, "kit": kit})
		shown = men.size()
		_half = Vector2(2.0, 1.9)
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		return
	var lo := Vector2(99, 99); var hi := Vector2(-99, -99)
	for o: Array in offs:
		var k := kit
		if info.cls == "hero" and not riders and int(o[1]) > 0: k = GUARD.get(info.fac, "hoplite")
		if royal and men.is_empty(): k = "cav_king"
		_enlist(k, o[0], int(o[1]), -1, TYRIAN if k == "cav_king" else tint, r)
		lo = lo.min(Vector2(o[0].x, o[0].z)); hi = hi.max(Vector2(o[0].x, o[0].z))
	for l: Array in _leaders(lo.y):
		var k := kit
		if info.cls == "hero": k = GUARD.get(info.fac, "hoplite")
		_enlist(k, l[1], 0, l[0], tint, r)
		lo = lo.min(Vector2(l[1].x, l[1].z))
	if lone:
		men[0].scl = 1.1
		if Vow.man_veiled(info): veil()
	elif riders:
		# the leader of the wedge, and the standard at his shoulder; the king's rides in the last rank, where it can't hide him
		for part: Array in [[0, Regalia.OFFICER], [offs.size() - 1 if royal else 1 if men.size() < 8 else 2, Regalia.STANDARD]]:
			if kit == "numidian" or part[0] == 0 and info.get("vow", false): continue
			men[part[0]].role = part[1]
			if royal:
				crowd.wear(men[part[0]].h, "king|mac|w_lance" if part[0] == 0 else "std|royal|w_lance", TYRIAN, Regalia.seed_of(part[1], r.randf()), int(info.id))
				continue
			crowd.wear(men[part[0]].h, "std|%s|w_lance" % info.fac, tint, Regalia.seed_of(part[1], r.randf()), int(info.id))
		if info.get("vow", false) and not info.get("bare", false): veil()
	shown = men.size()
	_half = Vector2(maxf(hi.x, -lo.x) + (0.5 if riders else 0.42), (hi.y - lo.y) * 0.5 + (0.95 if riders else 0.42))
	_mid = (hi.y + lo.y) * 0.5
	if info.cls == "hero" and not riders: _half = Vector2(1.75, 1.6); _mid = 0.0
	_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

## the horse goes up on its hind legs, whatever it's pulling or carrying
func rear() -> void:
	if beasts: anim("rear", 0.15); return
	for m in men: if m.alive and m.has("hh"):
		crowd.play(m.hh, "rear")
		crowd.play(m.hh, "idle", Crowd.clip_len("rear", crowd.kit_of(m.hh)))

## he pulls his cloak up over his head, and it stays there
func veil() -> void:
	if men.is_empty() or men[0].has("veiled"): return
	men[0].veiled = true
	var h: int = men[0].h
	crowd.wear(h, "veil|rom|w_lance", Color.WHITE, Regalia.seed_of(Regalia.OFFICER, 0.5), int(info.id))
	# he may be standing still, and then nobody else would put it on him
	crowd.place(h, crowd.transform_of(h))
	crowd._follow(crowd.worn[h], h)

const GREY := 0.0886          ## the seed that gives a horse a grey coat (soldier.gdshader, coat())
const GUARD := {"mac": "hoplite_mac", "syr": "hoplite", "car": "sacred", "rom": "triarius", "cam": "swordsman"}

func _enlist(k: String, at: Vector3, rank: int, role: int, tint: Color, r: RandomNumberGenerator) -> void:
	# no two men the same height, and none quite in line
	var m := {"h": 0, "off": at, "yaw": r.randf_range(-0.09, 0.09), "alive": true, "rank": rank, "role": role, "kit": k,
		"scl": r.randf_range(0.93, 0.99)}
	if info.cls in ["skirm", "missile"]: m.yaw = r.randf_range(-0.35, 0.35)
	if info.cls == "hero" and rank == 0 and role < 0: m.scl = 1.08; m.yaw = 0.0
	# dye varies from man to man (the shader does the rest)
	var c := Color.from_hsv(fposmod(tint.h + r.randf_range(-0.012, 0.012), 1.0), clampf(tint.s * r.randf_range(0.82, 1.08), 0.0, 1.0), tint.v)
	m.h = crowd.add(k, c, r.randf(), int(info.id))
	if riders:
		m.yaw = r.randf_range(-0.07, 0.07)
		if royal:
			# he sits a pale horse; the men behind him ride bays, chestnuts and blacks
			if k == "cav_king": m.scl = 1.06; m.yaw = 0.0
			m.hh = crowd.add("horse_king" if k == "cav_king" else "horse", TYRIAN if k == "cav_king" else tint, GREY if k == "cav_king" else [0.02, 0.12, 0.045, 0.16, 0.26][men.size() % 5], int(info.id))
		else: m.hh = crowd.add("horse_bare" if kit == "numidian" else "horse", tint, r.randf(), int(info.id))
		crowd.play(m.hh, "idle", 0.0, r.randf() * 3.0)
	if role >= 0: crowd.wear(m.h, "std|%s|%s" % [info.fac, "w_pike" if k == "pikeman" else "w_spear"], tint, Regalia.seed_of(role, r.randf()), int(info.id))
	men.append(m)
	crowd.play(m.h, _idle_clip(), 0.0, r.randf() * 2.0)

var _spots: Array = []         ## the places in the hex, front rank first

func _idle_clip() -> String:
	if riders: return "ride"
	return "idle_free" if kit == "archer" or kit == "slinger" else "idle"

## how a man stands when nothing is asked of him: with the enemy close the front ranks bring their shields up
## and their points down, and the men behind keep theirs in the air
func _rest(m: Dictionary) -> String:
	if riders: return "ride"
	if pose != "" and not (pose in ["kneel", "roof"] and int(m.role) in [Regalia.STANDARD, Regalia.TRUMPET]): return pose
	if routed: return "idle_free"
	if (_alert or _set) and int(m.role) != Regalia.STANDARD and int(m.role) != Regalia.TRUMPET and int(m.rank) < (3 if kit == "pikeman" else 2) and (m.kit in SPEARS or m.kit in SWORDS): return "ready"
	return _idle_clip()

## what they have been told to do with themselves instead: "lie" flat, or "sit" (Poses). A march or a blow ends it
var pose := ""
func strike(p: String) -> void:
	if p == pose or not Poses.known(): return
	var was := pose
	pose = p
	if men.is_empty() or beasts or riders or out or _step > 0.0: return
	for m in men:
		if not m.alive: continue
		var late := randf() * 0.22
		if p in ["kneel", "roof"] and int(m.role) in [Regalia.STANDARD, Regalia.TRUMPET]: continue
		if p in ["kneel", "roof"]: _do(m, p + "_down", late); _do(m, p, late + 0.55, 0.0)
		elif p == "lie": _do(m, "lie_down", late)
		elif was == "lie": _do(m, "lie_up", late); _do(m, _rest(m), late + 0.55, 0.0)
		else: _do(m, _rest(m), late)

## the men who carry the standard and the trumpet don't strike with them
const DEEDS := ["ready", "thrust", "slash", "slash2", "throw", "throw_free", "shoot", "aim", "block", "ride_strike", "ride_throw"]
func _do(m: Dictionary, clip: String, delay := 0.0, phase := 0.0, rate := 1.0) -> void:
	if (int(m.role) == Regalia.STANDARD or int(m.role) == Regalia.TRUMPET) and clip in DEEDS: clip = "ride" if riders else "idle"
	crowd.play(m.h, clip, delay, phase, rate)

static var _field: Array[UnitNode] = []
var _alert := false            ## an enemy company is a hex or so away
var _set := false              ## they have been told to stand fast (see set_status)
var _ear := randf() * 0.8

func _enter_tree() -> void: _field.append(self)
func _exit_tree() -> void: _field.erase(self)

func _listen() -> void:
	var near := false
	for o in _field:
		if o == self or o.info.is_empty() or o.info.side == info.side or o.hp <= 0.0 or o.crowd != crowd: continue
		if o.global_position.distance_squared_to(global_position) < 52.0: near = true; break
	if near == _alert: return
	_alert = near
	_stand()

func _stand() -> void:
	if men.is_empty() or beasts or riders or out or _step > 0.0: return
	for m in men: if m.alive: _do(m, _rest(m), randf() * 0.5, randf())

var _was := Vector3.INF
var _step := 0.0               ## metres a second just now
var _dusty := 0.0
var _faded := -1.0
var done := false              ## has had its orders this turn: only the plate says so
const DONE := 0.5             ## how much of the plate is left then
var _tick := randi() % 4

func _process(_d: float) -> void:
	if not is_inside_tree(): return
	var cam := get_viewport().get_camera_3d()
	if _way != _way_to or _tight != (CLOSE if pressed else 1.0): _give_way(_d)
	if cam and wreath:
		var s := clampf(cam.global_position.distance_to(global_position) / 55.0, 0.15, 1.0)
		wreath.scale = Vector3.ONE * s
	# the web renderer has no fading of its own, so the ring and the plate are told
	var f := (1.0 - ring.transparency) * 8.0 + (1.0 - bar_bg.transparency) + (20.0 if done and _lit < 2 else 0.0)
	if f != _faded:
		_faded = f
		_ring_mat.set_shader_parameter("fade", 1.0 - ring.transparency)
		_plate.set_shader_parameter("fade", (1.0 - bar_bg.transparency) * lerpf(1.0, 0.2, ring.transparency) * (DONE if done and _lit < 2 else 1.0))
	var xf := _stand_xf()
	var here := global_position
	_step = here.distance_to(_was) / maxf(_d, 0.001) if _was != Vector3.INF else 0.0
	if _step > 40.0: _step = 0.0       # set down somewhere else, not marched there
	_was = here
	var turned := not xf.is_equal_approx(_last_xf)
	if turned: _survey(here, _step > 0.0)
	if turned: _lay_ring(body.global_transform * Transform3D(Basis.from_scale(Vector3(_tight, 1.0, _tight)), Vector3.ZERO))
	if _flung.size(): _fly(_d)
	if men.is_empty(): _last_xf = xf; return
	_ear -= _d
	if _ear <= 0.0: _ear = 0.7; _listen()
	if routed: _be_beaten(_d)
	if _step > 0.5 and not beasts or _step > 0.3 and beasts: _raise_dust(xf, _d)
	if _dress_in > 0.0:
		_dress_in -= _d
		if _dress_in <= 0.0 and not out: _dress()
	if out: _walk_men(xf, _d)
	if beasts:
		_last_xf = xf
		_place_beasts(xf, _d)
		return
	if riders:
		# a horse standing at the far end of the field needn't be reseated every frame
		_tick = (_tick + 1) % 4
		if turned or out or _tick == 0 or not cam or cam.global_position.distance_to(here) < 32.0: _seat_riders()
	if not turned and not out and _grown == grow: return
	_last_xf = xf
	_grown = grow
	var base := _floor(here) if height_fn.is_valid() else 0.0
	for m in men:
		if not m.alive: continue
		var p: Vector3 = m.at if out else xf * (m.off * _tight)
		# each man stands on the ground under his own feet; lifts and drops of the company carry over
		if height_fn.is_valid(): p.y = _floor(p) + (xf.origin.y - base)
		var scl: float = m.scl * xf.basis.y.length() * grow
		var bas := (Basis(Vector3.UP, m.ang) if out else xf.basis * Basis(Vector3.UP, m.yaw)).orthonormalized().scaled(Vector3(scl, scl, scl))
		if riders:
			# the horse stands on the ground, pitched to the slope under it; the rider follows in _seat_riders
			var fwd := -bas.z.normalized()
			var hf := _floor(p + fwd * 1.1) if height_fn.is_valid() else p.y
			var hb := _floor(p - fwd * 1.1) if height_fn.is_valid() else p.y
			crowd.place(m.hh, Transform3D(bas * Basis(Vector3.RIGHT, atan2(hf - hb, 2.2)), p))
			continue
		crowd.place(m.h, Transform3D(bas, p))

## the dust of feet and hooves, thicker the faster they go, hanging behind them
func _raise_dust(xf: Transform3D, d: float) -> void:
	var rate := (5.0 if not riders else 9.0) * clampf(_step / 5.0, 0.3, 1.8)
	if beasts: rate = 9.0
	_dusty += d * rate
	if _dusty < 1.0: return
	_dusty -= 1.0
	var fx := Fx.of(self)
	var big := 1.75 if beasts else 1.35 if riders else 0.95
	var at := xf * Vector3(randf_range(-_half.x, _half.x) * 0.9, 0, _mid + randf_range(-0.2, 1.0) * _half.y)
	fx.dust(at, 1.3, 0.5, big, 1.9, 0.0, xf.basis.z * _step * -0.12, 0.45)

# ------------------------------------------------------------------ out of the ranks: the fight itself

## Men in a melee (and on the way there and back) have their own place in the world: at, ang (where they are),
## to, look (where they're going), v (metres a second), row (their rank in the line), next (their next blow).
var out := false
var fighting := false
var pace := 1.0                ## the battle's speed
var _dress_in := 0.0
var _home := false             ## on the way back to the ranks
var marching := false          ## on the road: each man keeps to his own place in the column as it bends

var covers := false            ## their pikes and standard would stand in front of another company, from where the player looks
var pressed := false           ## others stand close about them on several sides (BattleView)
const CLOSE := 0.88            ## how far they close up then
var _tight := 1.0
var _way := 0.0                ## how far their pikes and standard have come down, 0 to 1
var _way_to := 0.0
func make_way(on: bool) -> void: _way_to = 1.0 if on else 0.0
func _give_way(d: float) -> void:
	_way = move_toward(_way, _way_to, d * 5.0)
	if crowd: crowd.lower(id, _way)
	var to := CLOSE if pressed else 1.0
	if _tight == to: return
	_tight = move_toward(_tight, to, d * 0.5)
	_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

## how much larger than life the men are drawn: life size close up, bigger from the height you give orders from
static var grow := 1.0
var _grown := 1.0

func man_pos(m: Dictionary) -> Vector3: return m.at if out else _stand_xf() * (m.off as Vector3 * _tight)

func _step_out() -> void:
	if out: return
	var xf := _stand_xf()
	for m in men:
		m.at = xf * (m.off as Vector3 * _tight)
		m.ang = body.global_rotation.y + gaze + float(m.yaw)
		m.run = false
		m.late = 0.0
	out = true

## leave the ranks for a place in the line of battle, there within `sec` seconds
func join_line(list: Array, ahead: Vector3, sec: float, charge: bool) -> void:
	_step_out()
	_home = false
	fighting = true
	var ahead_n := ahead.normalized()
	for x: Dictionary in list:
		var m: Dictionary = x.m
		m.to = x.at
		m.row = x.row
		m.look = atan2(-ahead.x, -ahead.z)
		m.late = randf() * sec * 0.25
		m.v = maxf(1.2, (m.at as Vector3).distance_to(m.to) / maxf(sec * 0.7, 0.05))
		m.next = randf_range(0.0, 0.5)
		_go_clip(m, true, charge)
	if charge: _shock(list, ahead_n, sec / maxf(pace, 0.1))

## the lines meet: dust off the run in, then the jar of it all along the front
func _shock(list: Array, ahead: Vector3, sec: float) -> void:
	var fx := Fx.of(self)
	var heavy := riders or beasts
	for x: Dictionary in list:
		var from: Vector3 = x.m.at
		var to: Vector3 = x.at
		if randf() < (0.4 if not heavy else 1.0): fx.dust(from.lerp(to, 0.4), 1.2 if not heavy else 2.5, 0.4, 0.9 if not heavy else 1.5, 1.6, sec * 0.35, ahead * -0.5, 0.5)
		if int(x.row) > 0: continue
		fx.dust(to + ahead * 0.3, 2.2 if not heavy else 4.0, 0.5, 1.25 if not heavy else 2.0, 1.6, sec * 0.85, -ahead * 0.3, 0.6)
		if randf() < 0.55: fx.sparks(to + ahead * 0.45 + Vector3(0, randf_range(1.0, 1.5) + (0.4 if heavy else 0.0), 0), 5.0, sec * randf_range(0.8, 1.1))
		if heavy: fx.clods(to + Vector3(0, 0.1, 0), 4.0, 4.2, sec * 0.8)
	get_tree().create_timer(sec * 0.85).timeout.connect(func() -> void: if is_inside_tree(): Fx.shake(self, 0.72 if heavy else 0.36, global_position))

## horses, elephants or a wedge come through the front: the men they meet are knocked back off their feet
func brunt(ahead: Vector3, sec: float) -> void:
	if beasts or men.is_empty(): return
	get_tree().create_timer(sec * 0.9).timeout.connect(func() -> void:
		if not is_inside_tree(): return
		for m in men:
			if not m.alive or not out or int(m.get("row", 9)) > 1 or randf() > 0.6: continue
			if riders: _do(m, "ride_hit", randf() * 0.12); crowd.play(m.hh, "hit", randf() * 0.12)
			else: _do(m, "knock", randf() * 0.14)
			m.to = (m.to as Vector3) + ahead * randf_range(0.25, 0.85)
			m.v = 2.6; m.late = 0.0; m.next = randf_range(0.9, 1.6))

func _go_clip(m: Dictionary, on: bool, fast: bool) -> void:
	m.run = on
	if beasts: (m.rig as BeastRig).move(on, float(m.v)); return
	if riders:
		if on: crowd.play(m.hh, "gallop" if fast else "walk", 0.0, randf() * 0.3)
		else: crowd.play(m.hh, "idle", 0.0, randf() * 2.0)
		return
	if on: _do(m, "run" if fast else "march", 0.0, randf() * 0.3, clampf(float(m.v) / (RUN_MPS if fast else WALK_MPS), 0.8, 1.9))
	else: _do(m, ("ready" if m.kit in SPEARS or m.kit in SWORDS else _idle_clip()) if fighting else _rest(m), 0.0, randf())

func _walk_men(xf: Transform3D, d: float) -> void:
	var still := true
	var step := d * pace
	if marching:
		var head := xf.basis.get_euler().y
		for m in men:
			if not m.alive: continue
			var to: Vector3 = xf * (m.off as Vector3 * _tight)
			var gone: Vector3 = (to - (m.at as Vector3)) * (1.0 - exp(-float(m.lag) * step))
			gone.y = 0
			m.at = (m.at as Vector3) + gone
			m.at.y = to.y
			var way := head if gone.length() < 0.004 else atan2(-gone.x, -gone.z)
			m.ang = lerp_angle(m.ang, way, 1.0 - exp(-9.0 * step))
		return
	for m in men:
		if not m.alive: continue
		if _home:
			m.to = xf * (m.off as Vector3 * _tight)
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
		_do(m, attack_clip(false))
		if m.row == 0 and randf() < 0.3:
			crowd.play(m.hh, "rear")
			crowd.play(m.hh, "idle", Crowd.clip_len("rear", crowd.kit_of(m.hh)), randf())
		return
	var r := randf()
	if m.row == 0 and r < 0.6 or r < 0.3:
		_do(m, attack_clip(false, m.kit))
		if m.row == 0 and randf() < 0.16:
			# steel on a shield rim here and there along the line, and feet dragging in the dirt
			var on := Vector3(-sin(m.ang), 0, -cos(m.ang))
			if randf() < 0.6: Fx.of(self).sparks((m.at as Vector3) + on * 0.55 + Vector3(0, _floor(m.at) - (m.at as Vector3).y + randf_range(1.0, 1.5), 0), 4.0, 0.25)
			else: Fx.of(self).dust(m.at, 1.0, 0.3, 0.8, 1.3, 0.1, Vector3.ZERO, 0.34)
	elif r < 0.85 and kit != "pikeman" and (m.kit in SPEARS or m.kit in SWORDS): _do(m, "block")

## the line gives ground (or takes it)
func give(by: Vector3) -> void:
	if not fighting: return
	for m in men:
		if not m.alive or not m.has("to"): continue
		m.to = (m.to as Vector3) + by * randf_range(0.6, 1.3)
		m.v = 1.3

# ------------------------------------------------------------------ the king's charge comes through

## men in the air: {m, from, vel, t, sec, yaw, tip}
var _flung: Array[Dictionary] = []

## `at` a point of the line he rides and `along` the way he goes, at `mps`. The men in his way are thrown aside as he
## reaches each of them, the rest shoved clear or cut down by those behind him, until `to_hp` is what is left
func ride_down(at: Vector3, along: Vector3, mps: float, to_hp: float) -> void:
	along.y = 0
	along = along.normalized()
	if men.is_empty() or beasts:
		anim_hurt()
		set_hp(to_hp)
		return
	_step_out()
	fighting = false; marching = false; _home = false
	var side := Vector3(-along.z, 0, along.x)
	var live: Array = men.filter(func(m: Dictionary) -> bool: return m.alive)
	var keep := maxi(1, ceili(men.size() * clampf(to_hp / maxhp, 0.0, 1.0))) if to_hp > 0 else 0
	var lose := live.size() - keep
	var off := func(m: Dictionary) -> float: return absf(((m.at as Vector3) - at).dot(side))
	live.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return off.call(x) + float(int(x.role) >= 0) * 1.5 < off.call(y) + float(int(y.role) >= 0) * 1.5)
	for i in live.size():
		var m: Dictionary = live[i]
		var q: Vector3 = m.at
		var when := maxf(0.0, (q - at).dot(along)) / mps
		var lat := (q - at).dot(side)
		var way := signf(lat) if absf(lat) > 0.12 else (1.0 if randf() < 0.5 else -1.0)
		m.to = q; m.look = m.ang; m.v = 0.0; m.row = 9; m.late = 0.0; m.next = 9.0
		if i < lose:
			if absf(lat) < 1.9: _fling(m, side * way, along, when, mps)
			else: _kill(m, when + 0.1 + randf() * 0.5)
			continue
		# whoever keeps his feet is knocked out of the way
		if absf(lat) < 2.1:
			m.to = q + side * way * (2.25 - absf(lat) + randf() * 0.3) + along * randf_range(0.1, 0.6)
			m.v = 4.6
			m.late = maxf(0.0, when - 0.12)
			m.run = false
			if riders: _do(m, "ride_hit", when); crowd.play(m.hh, "hit", when)
			else: _do(m, "knock", when)
	shown = keep
	set_hp(to_hp)
	if keep > 0: get_tree().create_timer(2.6).timeout.connect(func() -> void: if is_inside_tree() and out and not fighting: _dress())

func _fling(m: Dictionary, side: Vector3, along: Vector3, when: float, mps: float) -> void:
	m.alive = false
	var from: Vector3 = m.at
	from.y = _floor(from)
	var up := randf_range(2.2, 4.6)
	if riders:
		# the horse goes down where it is and its rider goes over its neck
		crowd.play(m.hh, "die", when)
		crowd.corpses.append(m.hh)
		Fx.of(self).fall(from, when, true)
		from.y += 1.1
	crowd.play(m.h, "die", when, 0.12, 2.1)
	crowd.corpses.append(m.h)
	_flung.append({"m": m, "from": from, "vel": side * randf_range(2.0, 4.4) + along * randf_range(0.25, 0.6) * mps * 0.6 + Vector3(0, up, 0),
		"t": -when, "yaw": randf_range(-2.4, 2.4), "tip": randf_range(0.5, 1.25), "bas": Basis(Vector3.UP, float(m.ang)), "axis": Vector3.UP.cross(side + along * 0.5).normalized()})
	var fx := Fx.of(self)
	fx.dust(from + side * 1.6, 2.2, 0.5, 1.2, 1.5, when + up / 5.0)
	fx.clods(from, 2.5, 3.8, when)
	if randf() < 0.5: fx.sparks(from + Vector3(0, 1.3, 0), 5.0, when)
	if randf() < 0.55: fx.drop_shield(from + side * randf_range(0.6, 2.4), _cloth(), when)
	while crowd.corpses.size() > MAX_CORPSES[Quality.get_level()]: crowd.remove(crowd.corpses.pop_front())

func _fly(d: float) -> void:
	for f in _flung.duplicate():
		f.t += d
		if f.t < 0.0: continue
		var t: float = f.t
		var v: Vector3 = f.vel
		var p: Vector3 = (f.from as Vector3) + v * t + Vector3(0, -4.9 * t * t, 0)
		var g := _floor(p)
		var down := t > 0.1 and p.y <= g
		if down: p.y = g
		var land := (v.y + sqrt(v.y * v.y + 19.6 * maxf(0.0, (f.from as Vector3).y - g))) / 9.8
		var k := clampf(t / maxf(land, 0.1), 0.0, 1.0)
		# tipped over by the blow, straight again (and on his back) as he meets the ground
		var bas := Basis(f.axis as Vector3, float(f.tip) * sin(PI * k)) * Basis(Vector3.UP, float(f.yaw) * k) * (f.bas as Basis)
		var mid := Vector3(0, 0.95, 0)
		crowd.place(f.m.h, Transform3D(bas.scaled(Vector3.ONE * float(f.m.scl)), p + (mid - bas * mid) * sin(PI * k)))
		if down: _flung.erase(f)

## the company is gone, but not before the last man thrown has come down
func go_when_landed() -> void:
	while _flung.size() and is_inside_tree(): await get_tree().process_frame
	queue_free()

## our own men pull back to let the king through, and close up behind him
func open_lane(at: Vector3, along: Vector3, wide := 1.75) -> void:
	if men.is_empty() or beasts: return
	along.y = 0
	along = along.normalized()
	_step_out()
	fighting = false; marching = false; _home = false
	var side := Vector3(-along.z, 0, along.x)
	for m in men:
		if not m.alive: continue
		var lat := ((m.at as Vector3) - at).dot(side)
		m.to = m.at; m.look = m.ang; m.v = 3.4; m.late = 0.0; m.row = 9; m.next = 9.0
		if absf(lat) > wide: continue
		var way := signf(lat) if absf(lat) > 0.05 else 1.0
		m.to = (m.at as Vector3) + side * way * (wide - absf(lat) * 0.55)
		_go_clip(m, true, false)

func close_lane() -> void:
	if not out or men.is_empty(): return
	_home = true
	for m in men: if m.alive: m.v = 2.2; m.late = randf() * 0.4; _go_clip(m, true, false)

## something goes by along the front of them and every head turns after it
func watch_go_by(along: Vector3) -> void:
	if beasts or men.is_empty() or out: return
	var way := body.global_basis.inverse() * along
	var to := -signf(way.x)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		for m in men:
			if not m.alive or int(m.role) >= 0 and riders: continue
			m.yaw = float(m.get("yaw0", m.yaw)) + to * k * (0.75 if not riders else 0.25)
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	for m in men: m.yaw0 = m.yaw; if m.alive and not riders: _do(m, "idle_free", randf() * 0.3, randf())

## the king and his Companions bring their lances down and hold them there; `up` sits them back
func couch(on: bool, spread := 0.25) -> void:
	for m in men:
		if not m.alive or not riders: continue
		if int(m.role) == Regalia.STANDARD or not on: crowd.play(m.h, "ride", 0.0, randf()); continue
		var first := spread * randf() if m.kit != "cav_king" else 0.0
		crowd.play(m.h, "ride_strike", first, 0.0, 0.55)
		var h: int = m.h
		get_tree().create_timer(first + 0.86).timeout.connect(func() -> void:
			if is_inside_tree() and crowd.track.get(h, [""])[0] == "ride_strike": crowd.play(h, "ride_strike", 0.0, 0.47, 0.05))

## the fight is over: the men left walk back and close up their ranks
func fall_in() -> void:
	if not out: return
	fighting = false
	_dress()

const LEFT_BEHIND := 8.0        ## how far a man can straggle behind his company, in metres

## on the march at `speed` metres a second, or (0) arrived: the last men close up and stand
func march(speed: float) -> void:
	if men.is_empty(): return
	if speed > 0.0:
		_step_out()
		fighting = false; _home = false
		marching = true
		anim_move(true, speed)
		for m in men: m.lag = randf_range(6.0, 11.0) if m.role < 0 else 12.0
		return
	marching = false
	_home = true
	for m in men:
		if not m.alive: continue
		m.v = 3.2; m.late = 0.0; m.run = true
		# a show cut short sets the company down where it was going, and its men can't be left to run the whole way
		var post: Vector3 = _stand_xf() * (m.off as Vector3 * _tight)
		if (m.at as Vector3).distance_to(post) > LEFT_BEHIND: m.at = post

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
	if live.is_empty() or info.cls == "hero" or beasts:
		if out:
			_home = true
			for m: Dictionary in live: m.v = 2.4; m.late = 0.0
		return
	_step_out()
	# the leaders keep their own places
	var order := live.filter(func(m: Dictionary) -> bool: return int(m.role) >= 0 and not riders)
	live = live.filter(func(m: Dictionary) -> bool: return int(m.role) < 0 or riders)
	# a leader who has thrown his standard down is one more man than the ranks have places for (BreakShow.strip): he stays put
	while live.size() > _spots.size(): order.append(live.pop_back())
	var spots: Array = _spots.slice(0, live.size())
	var xf := _stand_xf()
	# rank by rank: the nearest men step up, and nobody walks across the company to do it
	var by := live.map(func(m: Dictionary) -> Array: return [(xf.affine_inverse() * (m.at as Vector3)).z, m])
	if royal: for x: Array in by: if x[1].kit == "cav_king": x[0] = -99.0
	by.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var i := 0
	while i < by.size():
		var j := i
		while j < by.size() and int(spots[j][1]) == int(spots[i][1]): j += 1
		var row: Array = by.slice(i, j).map(func(x: Array) -> Array: return [(xf.affine_inverse() * (x[1].at as Vector3)).x, x[1]])
		row.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var free: Array = spots.slice(i, j)
		# a rank that isn't full stands in the middle
		if j == by.size():
			var whole: Array = _spots.filter(func(o: Array) -> bool: return int(o[1]) == int(spots[i][1]))
			var skip := (whole.size() - free.size()) / 2
			free = whole.slice(skip, skip + free.size())
		free.sort_custom(func(x: Array, y: Array) -> bool: return x[0].x < y[0].x)
		for k in row.size():
			var m: Dictionary = row[k][1]
			m.off = free[k][0]; m.rank = free[k][1]
			order.append(m)
		i = j
	for m: Dictionary in order:
		m.v = maxf(1.1, (m.at as Vector3).distance_to(xf * (m.off as Vector3 * _tight)) / 0.8)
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
			var p: Vector3 = m.at if out else xf * (m.off * _tight)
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
	for m in men:
		if not m.alive: continue
		var c := clip
		if front > 0 and int(m.rank) >= front:
			if others == "": continue
			c = others
		_do(m, c, randf() * spread)

## the company moves: march (or run) in step-ish, then stand
## ground speeds of the motion-captured cycles, measured from the feet (tools/art/humans.py clips)
const WALK_MPS := 1.0
const RUN_MPS := 2.7

## speed: metres a second the company covers; the men walk or run with their stride matched to it
func anim_move(on: bool, speed := 0.0) -> void:
	if on: pose = ""
	if men.is_empty(): return
	if on and out and not marching:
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
			rate = clampf(speed / (RUN_MPS * grow), 0.8, 1.9)
		else:
			rate = clampf(speed / WALK_MPS, 0.7, 1.6)
	for m in men:
		# drilled men keep step, or near enough
		if m.alive: _do(m, clip if on else _rest(m), 0.0, randf() * (0.12 if kit in SPEARS else 0.45), rate if on else 1.0)

func attack_clip(_ranged: bool, k := "") -> String:
	if k == "": k = kit
	if k in SPEARS: return "thrust"
	if k in SWORDS: return "slash" if randf() < 0.5 else "slash2"
	match k:
		"numidian": return "ride_throw"
		"cav_mac", "cav", "lcav": return "ride_strike"
		"skirmisher": return "throw"
		"slinger": return "throw_free"
		"archer": return "shoot"
	return "thrust"

func anim_attack(ranged: bool) -> void:
	pose = ""
	if men.is_empty(): return
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).attack(ranged)
		return
	if riders:
		for m in men:
			if not m.alive: continue
			_do(m, attack_clip(ranged), randf() * 0.25)
			# the front horses rear into the enemy, the others stamp
			if not ranged and int(m.rank) == 0 and randf() < 0.4: crowd.play(m.hh, "rear", randf() * 0.15)
		return
	if info.cls == "hero":
		# he fights; his guard keep their shields up and leave him room
		for m in men:
			if not m.alive: continue
			if int(m.rank) == 0 and int(m.role) < 0 or fighting and int(m.get("row", 9)) == 0: _do(m, attack_clip(ranged, m.kit), randf() * 0.12)
			else: _do(m, "ready", randf() * 0.2)
		return
	for m in men:
		if not m.alive: continue
		var row := int(m.get("row", m.rank)) if fighting else int(m.rank)
		if ranged: _do(m, attack_clip(true, m.kit), randf() * 0.3)
		elif row < 2: _do(m, attack_clip(false, m.kit), randf() * 0.25)
		else: _do(m, "ready" if m.kit in SPEARS else _idle_clip())

func anim_hurt() -> void:
	if men.is_empty(): return
	if beasts:
		for m in men: if m.alive and randf() < 0.7: (m.rig as BeastRig).hurt()
		return
	# the blow runs back through them: the front reels hardest, a beat before the men behind
	for m in men:
		if not m.alive: continue
		var row := int(m.get("row", m.rank)) if fighting else int(m.rank)
		if row > 2 or randf() > [0.75, 0.4, 0.15][row]: continue
		var late := row * 0.09 + randf() * 0.14
		if riders:
			_do(m, "ride_hit", late)
			if randf() < 0.5: crowd.play(m.hh, "hit", late)
		else: _do(m, "hit" if randf() < 0.65 or row > 0 else "knock", late)

func anim_settle() -> void:
	if men.is_empty(): return
	if out: fall_in(); return
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).idle()
		return
	for m in men:
		if not m.alive: continue
		if riders: crowd.play(m.hh, "idle", randf() * 0.4, randf() * 3.0)
		_do(m, _rest(m), randf() * 0.4)

func anim_cheer() -> void:
	if beasts:
		for m in men: if m.alive: (m.rig as BeastRig).cheer()
		return
	for m in men:
		if m.alive and randf() < 0.8: _do(m, "ride_cheer" if riders else "cheer", randf() * 0.4)

## a man falls where he stands and stays there; the company closes up around the gap
func _kill(m: Dictionary, delay: float) -> void:
	m.alive = false
	if beasts:
		var rig: BeastRig = m.rig
		rig.die(delay)
		Fx.of(self).fall(rig.xf.origin, delay + 0.6, true)
		crowd.corpses.append_array(rig.handles())
		while crowd.corpses.size() > MAX_CORPSES[Quality.get_level()]:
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
	var at := crowd.transform_of(m.h).origin
	Fx.of(self).fall(at, delay, riders)
	if randf() < 0.3 and not kit in ["archer", "slinger", "hero_mac"]: Fx.of(self).drop_shield(at, _cloth(), delay)
	while crowd.corpses.size() > MAX_CORPSES[Quality.get_level()]:
		crowd.remove(crowd.corpses.pop_front())

const MAX_CORPSES := [160, 320, 520]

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

const ICON := {"spear": 0, "pike": 1, "sword": 2, "bow": 3, "sling": 4, "jav": 5, "cav": 6, "ele": 7, "chariot": 8, "siege": 9, "hero": 10, "boss": 11, "king": 12}

func _class_icon() -> int:
	if royal: return ICON.king
	if info.hero: return ICON.hero
	if info.boss != "" and info.cls == "hero": return ICON.boss
	match str(info.cls):
		"pike", "ele", "chariot", "siege": return ICON[info.cls]
		"cav", "lcav": return ICON.cav
		"skirm": return ICON.jav
		"missile": return ICON.bow if DB.unit(info.t).a == 2 else ICON.sling
	return ICON.sword if DB.unit(info.t).a == 1 else ICON.spear

## the plate over their heads (see unit_plate.gdshader). bar_bg carries it; bar_fill stays for those who fade both
func _build_bar() -> void:
	var top := 2.9
	if info.mounted: top = 3.3
	if info.cls == "ele": top = 6.0 if kit == "elephant_ind" else 5.0
	if kit == "pikeman": top = 3.3
	bar_bg = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(250, 56)
	q.center_offset = Vector3(0, 23, 0)
	bar_bg.mesh = q
	bar_bg.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8))
	_plate = ShaderMaterial.new()
	_plate.shader = load("res://view/unit_plate.gdshader")
	_plate.render_priority = 10
	_plate.set_shader_parameter("sheet", load("res://assets/units/plate.png"))
	_plate.set_shader_parameter("army", TYRIAN.darkened(0.15) if royal else (CLOTH.get(info.fac, Color("#8a7a5a")) as Color).lerp(side_col, 0.35))
	if sides.has(info.side): _plate.set_shader_parameter("army", (sides[info.side] as Color).darkened(0.3))
	_plate.set_shader_parameter("shift", 0.0)
	_plate.set_shader_parameter("edge", IVORY if royal else GOLD if info.hero else Color(0.92, 0.26, 0.18) if info.boss != "" else Color(0.75, 0.86, 0.6) if info.side == "A" else Color(0.1, 0.07, 0.055))
	_plate.set_shader_parameter("strong", Color(0.52, 0.76, 0.36) if info.side == "A" else Color(0.86, 0.3, 0.2))
	_plate.set_shader_parameter("icon", float(_class_icon()))
	bar_bg.material_override = _plate
	bar_bg.position.y = top
	# the king's floats over the king himself, at the point of the wedge, and turns with him
	if royal and men.size(): bar_bg.position = Vector3(0, 4.3, float(men[0].off.z)); body.add_child(bar_bg)
	else: add_child(bar_bg)
	bar_fill = MeshInstance3D.new()
	bar_fill.position.y = top
	add_child(bar_fill)
	if int(info.get("wr", 0)) > 0:
		# the king's wreath, beside the bar for the rest of the war
		wreath = MeshInstance3D.new()
		var wq := QuadMesh.new(); wq.size = Vector2(0.95, 0.95)
		wq.center_offset = Vector3(-2.15, 0.25, 0)
		wreath.mesh = wq
		var wm := _bar_mat(Color.WHITE, 2)
		wm.albedo_texture = Portraits.wreath()
		wreath.material_override = wm
		wreath.position.y = top
		wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wreath)
	for b in [bar_bg, bar_fill]: b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## the men of a town that's free because of you have a bar like one of yours, and not a red one
func befriend(yes: bool) -> void:
	if _plate: _plate.set_shader_parameter("strong", Color(0.52, 0.76, 0.36) if yes or info.side == "A" else Color(0.86, 0.3, 0.2))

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

## how steady they are, 0 to 1: the slim bar under their strength. Not shown until somebody says
## where the plate is on the screen, as a box round its foot, and how far (in points) it has been moved up to
## stand clear of the others; the battle view works that out every frame
func plate_box(cam: Camera3D, high: float) -> Rect2:
	var at := bar_bg.global_position
	var deep := -(cam.global_transform.affine_inverse() * at).z
	if deep < 0.5: return Rect2()
	var one := high / 900.0      # a point of the plate's drawing on this screen
	var tab := 23.0 if crest != "" else 17.0 if number > 0 else 0.0
	if small:
		var q := cam.unproject_position(at)
		var more := 27.0 if _chips and _chip_n > 0 else 0.0
		return Rect2(q.x - (14.0 + tab) * one, q.y - 25.0 * one, (28.0 + tab + more) * one, 35.0 * one)
	var pt := 2.0 * deep * tan(deg_to_rad(cam.fov) * 0.5) / 900.0
	var k := one * minf(1.0, _widest / 108.0 / pt)
	var p := cam.unproject_position(at)
	# the signs of what they are doing stand over the plate, in the middle of it
	var over := 26.0 if _chips and _chip_n > 0 else 0.0
	var wide := maxf(53.0, (29.0 if _lit > 0 and k / one >= 0.86 else 14.0) * _chip_n + 1.0) if over > 0.0 else 53.0
	var left := minf(-55.0 - tab, -wide)
	return Rect2(p.x + left * k, p.y - (25.0 + over) * k, (wide - left) * k, (26.0 + over) * k)

var number := 0                    ## which of several companies of one kind this is, or 0 (BattleView._number)
func set_number(n: int) -> void:
	if n == number: return
	number = n
	_plate.set_shader_parameter("num", float(n) if n <= 12 else 0.0)

var crest := ""                    ## the sign of the man they follow, on the same tab: a marshal's, or a captain of theirs (WingShow)
func set_crest(icon: String, dye := Color.WHITE) -> void:
	if icon == crest: return
	crest = icon
	if icon != "": _plate.set_shader_parameter("crest", Icons.tex(icon, 64))
	_plate.set_shader_parameter("crest_dye", Color(dye, 1.0) if icon != "" else Color(0, 0, 0, 0))

var _lit := 0
## 0 as it is, 1 under the pointer (theirs or their tile's), 2 chosen
func light(n: int) -> void:
	if n == _lit: return
	_lit = n
	_plate.set_shader_parameter("lit", float(n))

var small := false                 ## only a sign: the class on its side's colour and a sliver of strength
var _widest := 4.7
## how much of the plate is shown: "sign", "plate", or "all" (as large as it is drawn, with what they are doing on it)
## the room the whole plate would take, without drawing it so
func whole_box(cam: Camera3D, high: float) -> Rect2:
	var was := [small, _widest, _chips]
	small = false
	_widest = 4.7
	_chips = sides.is_empty()
	var r := plate_box(cam, high)
	small = was[0]
	_widest = was[1]
	_chips = was[2]
	return r

func plate_as(how: String) -> void:
	var wide := 40.0 if how == "all" else 4.7
	if small != (how == "sign"):
		small = how == "sign"
		_plate.set_shader_parameter("small", 1.0 if small else 0.0)
	if wide != _widest: _widest = wide; _plate.set_shader_parameter("widest", wide)
	var chips := how == "all" or sides.is_empty()      # in War only those the player has to do with say what they are doing
	if chips != _chips: _chips = chips; _plate.set_shader_parameter("chip_n", _chip_n if chips else 0)
var _chips := true
var _chip_n := 0

## from high up the ground they stand on says whose they are: 0 near by, 1 from the top
func ground_dye(k: float) -> void:
	k = snappedf(k, 0.1)
	if k == _dyed: return
	_dyed = k
	_ring_mat.set_shader_parameter("wash_k", lerpf(0.32, 0.8, k))
var _dyed := 0.0

var plate_to := Vector2.ZERO       ## where it is making for, clear of the others, in points of a 900-line screen
var _plate_at := Vector2.ZERO

## `k` of the way there
func glide_plate(k: float) -> void:
	var at := _plate_at.lerp(plate_to, k)
	if at.distance_to(plate_to) < 0.3: at = plate_to
	if at == _plate_at: return
	_plate_at = at
	_plate.set_shader_parameter("shift", at)

func set_morale(k: float) -> void:
	_plate.set_shader_parameter("morale", clampf(k, 0.0, 1.0))

const TAGS := ["wall", "ready", "pinned", "duped", "taunted", "braced", "tired", "waver", "acted", "broken1", "broken2", "broken3"]
var _tags: Array[String] = []

## small chips over the plate, four at the most, bad news first
func set_status(tags: Array[String]) -> void:
	if tags == _tags: return
	_tags = tags.duplicate()
	var ids: Array[int] = []
	for t: String in ["broken1", "broken2", "broken3", "pinned", "duped", "taunted", "waver", "wall", "braced", "ready", "tired"]:       # "acted" has no sign of its own: the whole plate goes dim
		if t in tags and ids.size() < 4: ids.append(TAGS.find(t))
	_chip_n = ids.size()
	_plate.set_shader_parameter("chip_n", _chip_n if _chips else 0)
	_plate.set_shader_parameter("spent", 1.0 if tags.any(func(t: String) -> bool: return t.begins_with("broken")) else 0.0)
	ids.resize(4)
	_plate.set_shader_parameter("chips", Vector4i(ids[0], ids[1], ids[2], ids[3]))
	var fast := "wall" in tags or "braced" in tags or "ready" in tags
	if fast != _set: _set = fast; _stand()

## a brief light over the company and the ground it stands on
func flash(color: Color) -> void:
	if _pulse: _pulse.kill()
	_pulse = create_tween()
	_pulse.tween_method(func(k: float) -> void:
		var c := Color(color, k)
		_ring_mat.set_shader_parameter("glow", c)
		if crowd: crowd.glow(int(info.id), c), 0.0, 1.0, 0.12).set_ease(Tween.EASE_OUT)
	_pulse.tween_method(func(k: float) -> void:
		var c := Color(color, k)
		_ring_mat.set_shader_parameter("glow", c)
		if crowd: crowd.glow(int(info.id), LIFTED[_lifted].lerp(c, k) if _lifted else c), 1.0, 0.0, 0.6).set_ease(Tween.EASE_IN)
var _pulse: Tween

## arrows left standing in some of their shields
func stick(n: int, sec: float) -> void:
	if beasts or men.is_empty(): return
	get_tree().create_timer(sec).timeout.connect(func() -> void:
		if not is_inside_tree() or men.is_empty(): return
		for k in n:
			var m: Dictionary = men[randi() % men.size()]
			if m.alive and int(m.role) < 0 and not crowd.worn.has(m.h) and Crowd.meta.get("shields", {}).has(m.kit):
				crowd.wear(m.h, "stuck|" + str(m.kit), Color.WHITE, randf(), int(info.id))
				crowd.place(m.h, crowd.transform_of(m.h)))

var _drain: Tween
func set_hp(v: float) -> void:
	var was := clampf(hp / maxhp, 0, 1)
	hp = maxf(0, v)
	var k := clampf(hp / maxhp, 0, 1)
	_plate.set_shader_parameter("hp", k)
	if was > k and is_inside_tree():
		if _drain: _drain.kill()
		_drain = create_tween()
		_plate.set_shader_parameter("hit", was - k)
		_drain.tween_interval(0.35)
		_drain.tween_method(func(x: float) -> void: _plate.set_shader_parameter("hit", x), was - k, 0.0, 0.5)
	if not men.is_empty():
		var alive := men.filter(func(m): return m.alive)
		var keep := maxi(1, ceili(men.size() * k)) if hp > 0 else 0
		keep = maxi(keep, mini(spared, alive.size()))
		var lose := alive.size() - keep
		# casualties come from the front ranks, where the fighting is
		while lose > 0:
			var live: Array = men.filter(func(m): return m.alive)
			# the general, his standard and the officers are the last to go
			var ranks: Array = live.filter(func(m): return int(m.role) < 0 and not (info.cls == "hero" and int(m.rank) == 0))
			if ranks.size(): live = ranks
			# and the king after all of them
			var under := live.filter(func(m): return m.kit != "cav_king")
			if under.size(): live = under
			var m: Dictionary = live[randi() % mini(live.size(), 14 if not beasts else 2)]
			if fighting:
				# in a fight it's the men at the line who fall, and the man behind steps up
				live.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.get("row", 0)) < int(y.get("row", 0)))
				m = live[randi() % mini(live.size(), 9 if not beasts else 2)]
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

## How beaten men stand when they have run as far as they could: [share of them, clip, second of it they are held at].
## None of these was made for it: they are the moments in a fall when a man is doubled up with his hands on his knees,
## and when he is down with an arm up in front of his face
const SPENT := [[0.42, "die", 0.19], [0.62, "die", 0.4], [0.72, "knock", 0.09]]
var _heave := 0.0
var _out_yaw := 0.0

func _be_beaten(d: float) -> void:
	var still := _step <= 0.5 and not out
	gaze = lerp_angle(gaze, _out_yaw if still else 0.0, 1.0 - exp(-d * 4.0))
	_heave -= d
	if _heave > 0.0 or not still: return
	_heave = 0.7
	_out_yaw = wrapf(way_out() - body.rotation.y, -PI, PI)
	if beasts: return
	for m in men:
		# half of them each time: the clip creeps on a little and is drawn back, which looks like hard breathing
		if not m.alive or randf() < 0.5: continue
		if riders:
			if float(m.get("spent", 1.0)) < 0.5 and int(m.role) < 0: crowd.play(m.h, "ride_hit", 0.0, 0.25, 0.05)
			continue
		if int(m.role) == Regalia.STANDARD or info.cls == "hero" and int(m.rank) == 0: continue
		for s: Array in SPENT:
			if float(m.get("spent", 1.0)) > s[0]: continue
			crowd.play(m.h, s[1], 0.0, Crowd.clip_len(s[1]) * s[2], 0.05)
			break

## the way off the field, as an angle for `body`: the nearest edge that doesn't lead them back through us
func way_out() -> float:
	var foes := Vector2.ZERO
	var n := 0
	for o in _field:
		if o.info.is_empty() or o.info.side == info.side or o.routed or o.hp <= 0.0 or o.crowd != crowd: continue
		foes += Vector2(o.position.x, o.position.z); n += 1
	var here := Vector2(position.x, position.z)
	var from := (here - foes / n).normalized() if n > 0 else Vector2.ZERO
	var best := Vector2(0, -1)
	var least := INF
	for w: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		var far := absf((field_rect.end.x if w.x > 0.0 else field_rect.position.x) - here.x) if w.x != 0.0 else absf((field_rect.end.y if w.y > 0.0 else field_rect.position.y) - here.y)
		var cost := far - from.dot(w) * 45.0
		if cost < least: least = cost; best = w
	return atan2(best.x, best.y) + PI

func set_routed(on: bool) -> void:
	routed = on
	if not on: gaze = 0.0; BreakShow.arm(self)
	if beasts:
		for m in men:
			m.yaw = randf_range(-0.6, 0.6) if on else randf_range(-0.06, 0.06)
		return
	if not men.is_empty():
		_heave = 1.5
		for m in men:
			if m.alive: _do(m, _rest(m), randf() * 0.3)
			m.yaw = randf_range(-0.12, 0.12)
			if not on: continue
			# most have their backs to us; one in four looks round to see who is coming
			m.spent = randf()
			m.yaw = randf_range(-0.5, 0.5) + (PI * (1.0 if randf() < 0.5 else -1.0) if randf() < 0.25 else 0.0)
		_last_xf = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		return
	for f in figs: f.rotation.z = 0.25 if on else 0.0

## their ground lights up under them while the pointer is on their tile
const LIFTED: Array[Color] = [Color(1, 1, 1, 0), Color(1.0, 0.3, 0.16, 0.42), Color(1.0, 0.95, 0.8, 0.62)]
var _lifted := 0
## how far they are picked out from the rest: 0 not, 1 as somebody to strike, 2 as the one the pointer is on
func lift(k: int) -> void:
	if k == _lifted: return
	_lifted = k
	beckon(k == 2)
	if crowd and not (_pulse and _pulse.is_running()): crowd.glow(int(info.id), LIFTED[k])

func beckon(on: bool) -> void:
	_ring_mat.set_shader_parameter("beckon", 1.0 if on else 0.0)

func set_selected(on: bool) -> void:
	_ring_mat.set_shader_parameter("chosen", 1.0 if on else 0.0)
