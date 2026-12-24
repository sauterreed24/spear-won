class_name CampView
extends Node3D
## The two armies' camps on the field: the banner over each, tents where the camp is a fort or a town that has none of
## its own, and what is seen when one of them is taken. A camp the game's field already draws (tents and a palisade)
## only gets its banner from here, because the banner is what changes.

const TALL := 1.35
const RAISE := 0.8               ## seconds for a banner to go up, or down

var view: BattleView
var flags := {}                  ## side -> the banner over that side's camp
var spots := {}                  ## side -> its foot

## the camps of this battle, told to the field before it is built so that it leaves their banners to us
static func mark_out(b: Battle) -> void:
	Structures.own_flag = [] if not Army.on(b) else b.army.camps.values().map(func(x: Dictionary) -> int: return int(x.i))

static func make(v: BattleView) -> CampView:
	if not Army.on(v.b) or v.b.army.camps.is_empty(): return null
	var c := CampView.new()
	c.name = "Camps"
	c.view = v
	v.add_child(c)
	for side: String in v.b.army.camps: c._pitch(side)
	return c

## whose colours fly there: the side's own, or the other's once it is lost
static func flies(b: Battle, side: String) -> String:
	var whose := side if not b.army.camps[side].lost else Army.other(side)
	if whose == "A": return "mac"
	for u in b.units: if u.side == "B" and u.boss != "": return u.fac
	for u in b.units: if u.side == "B": return u.fac
	return "car"

func _cell(side: String) -> Cell: return view.b.map.cells[int(view.b.army.camps[side].i)]

func _ground(p: Vector3) -> Vector3:
	p.y = view.field.height_at(p.x, p.z) - 0.04
	return p

func _pitch(side: String) -> void:
	var f := view.field
	var c := _cell(side)
	var w := f.cell_pos(c)
	# the way to the middle of the field: a camp opens to the rear and its banner stands clear of the tents
	var mid := Vector3(f.min_x + f.max_x, 0, f.min_z + f.max_z) * 0.5
	var way := mid - w
	way.y = 0
	way = way.normalized() if way.length() > 1.0 else Vector3.FORWARD
	var across := Vector3(-way.z, 0, way.x)
	if c.t == "camp":
		spots[side] = _ground(w + across * 1.9 - way * 0.4)
	else:
		# tents outside the wall, on the side the army came from, and small enough to leave the hex to whoever stands in it
		var root := Node3D.new()
		add_child(root)
		var batch := Structures.Batch.new()
		var r := RandomNumberGenerator.new()
		r.seed = c.i * 17 + 3
		var out := HexMap.HR * (0.95 if Structures.big_of(c) == "" else 1.35)
		for k: Array in [[-0.62, 0.0, 1], [0.0, 0.35, 0], [0.62, 0.05, 0]]:
			var p := _ground(w + across * HexMap.HR * float(k[0]) + way * (out + float(k[1])))
			if p.y < Field.WATER_Y + 0.15: continue
			batch.add("tent_%d" % k[2], Structures._xf(p, Structures._yaw_to(Vector2(-way.x, -way.z)) + r.randf_range(-0.25, 0.25), Vector3.ONE * 0.5), Color(r.randf_range(0.95, 1.04), r.randf_range(0.95, 1.02), r.randf_range(0.93, 1.0), 0))
		Structures._commit(f, batch, root)
		spots[side] = _ground(w + across * HexMap.HR * 1.0 + way * out * 0.8)
	_hoist(side, false)

## the middle of an army, or its camp when there's nobody left of it
func _middle(side: String) -> Vector3:
	var sum := Vector3.ZERO
	var l := view.b.side_units(side)
	for u in l: sum += view.field.cell_pos(view.b.hex_of(u))
	return sum / l.size() if l.size() else spots.get(side, Vector3.ZERO)

func _cloth(flag: Node3D) -> Node3D:
	return flag.find_child("Arch_banner", false, false) as Node3D if is_instance_valid(flag) else null

func _hoist(side: String, slow: bool) -> void:
	if is_instance_valid(flags.get(side)): flags[side].queue_free()
	# its broad side to the way the player looks at the field, a little off square
	var look := _middle("A") - _middle("B")
	var flag := Structures.flag(view.field, spots[side], flies(view.b, side), TALL, atan2(look.x, look.z) + 0.4)
	flags[side] = flag
	flag.set_meta("own", flies(view.b, side))
	var cloth := _cloth(flag)
	if not slow or cloth == null: return
	cloth.position.y = -2.4 * TALL
	cloth.create_tween().tween_property(cloth, "position:y", 0.0, RAISE).set_trans(Tween.TRANS_SINE)

## the banners as the rules have them, for a saved battle and for a show passed over
func refresh() -> void:
	for side: String in flags:
		if str(flags[side].get_meta("own")) != flies(view.b, side): _hoist(side, false)

# ------------------------------------------------------------------ a camp taken

static func words(e: Dictionary) -> Array:
	var gold := "%s drachmae in it" % War.dr(int(e.gold)) if int(e.gold) else ""
	return ["We've taken their camp" if e.side == "B" else "They've taken our camp", gold, "gold" if e.side == "B" else "red"]

## the camera comes down to it, the men shout, his banner comes down and theirs goes up. Ours burns when it is lost
func taken(e: Dictionary) -> void:
	var side := str(e.side)
	var v := view
	var say := words(e)
	if BreakShow.quick(v) or v._hurried:
		refresh()
		v.hud.banner(say[0], say[1], say[2])
		return
	v._no_marks()
	var at := v.field.cell_pos(_cell(side))
	var back := {"t": v.rig._goal_target, "d": v.rig._goal_dist, "k": v.rig.ease_k}
	v.hud.clear_for_fight(true)
	v.rig.ease_k = 3.2
	v.rig.look_at_point(at + Vector3(0, 0.6, 0), 19.0)
	await v.wait(0.75)
	var n: UnitNode = v.nodes.get(int(e.by))
	if n: n.anim_cheer()
	Audio.sfx("camp_taken", at, 2.0)
	v.hud.banner(say[0], say[1], say[2])
	if side == "A" and v.field and _cell(side).fire <= 0:
		v.field.set_fire(_cell(side), 1)
	var old: Node3D = _cloth(flags.get(side))
	if old: old.create_tween().tween_property(old, "position:y", -2.4 * TALL, RAISE * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await v.wait(RAISE)
	if not is_inside_tree(): return
	_hoist(side, true)
	await v.wait(1.3)
	if n and is_instance_valid(n): n.anim_settle()
	if side == "A" and _cell(side).fire <= 0:
		get_tree().create_timer(4.0).timeout.connect(func() -> void: if is_inside_tree() and _cell(side).fire <= 0: view.field.set_fire(_cell(side), 0))
	v.hud.clear_for_fight(false)
	v.rig._goal_target = back.t
	v.rig._goal_dist = back.d
	await v.wait(0.35)
	v.rig.ease_k = back.k
