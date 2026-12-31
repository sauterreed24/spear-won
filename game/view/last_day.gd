class_name LastDay
extends RefCounted
## The last thing seen of a war, before the peace is written: the place where it was decided, the men of the side that has
## given up laying down their arms one company after another, and whoever beat them making a noise about it.
##   if LastDay.due(v): await LastDay.play(v)

const NEAR := 5                ## hexes from there that a company can be and still be in the picture
const GAP := 0.3               ## seconds from one company to the next
const MOST := 1.5              ## and no longer than this for all of them
const STAYS := 1.9

static func due(v: BattleView) -> bool:
	return v.b.mode == "war" and v.b.over and not BreakShow.quick(v) and str((v.b.scenario as War).state.why) in ["signed", "army"]

## the place it was decided at. The last blow, the last town to change hands, or their capital when it was neither
static func place(v: BattleView) -> Vector3:
	if v.last_at != Vector3.INF: return v.last_at
	var c := (v.b.scenario as War).cap_cell("B" if v.b.won else "A")
	return v.field.cell_pos(c) if c else v.rig._goal_target

## the nearest first
static func men(v: BattleView, side: String, at: Vector3) -> Array:
	var L: Array = v.b.side_units(side).filter(func(u: Unit) -> bool: return u.alive() and v.nodes.has(u.id) and v.nodes[u.id].position.distance_to(at) < NEAR * 6.0)
	L.sort_custom(func(x: Unit, y: Unit) -> bool: return v.nodes[x.id].position.distance_to(at) < v.nodes[y.id].position.distance_to(at))
	return L

static func play(v: BattleView) -> void:
	var beaten := "B" if v.b.won else "A"
	var at := place(v)
	var theirs := men(v, beaten, at)
	var ours := men(v, "A" if v.b.won else "B", at)
	# beasts have nothing to lay down, so the view leans to the nearest men who have
	var look := theirs.filter(func(u: Unit) -> bool: return not (v.nodes[u.id] as UnitNode).beasts)
	if look.size(): at = at.lerp(v.nodes[look[0].id].position, 0.6)
	v.rig.ease_k = 2.6
	v.rig.look_at_point(at, 24.0)
	v.hud.all_over(v.b.won, true)
	Audio.hush(0.9)
	v.hud.banner("It's over", WarTale.how(v.b.scenario as War), "gold" if v.b.won else "red")
	await v.wait(0.7)
	var step := minf(GAP, MOST / maxi(1, theirs.size()))
	for u: Unit in theirs:
		if not is_instance_valid(v) or not v.is_inside_tree(): return
		_down(v, v.nodes.get(u.id))
		await v.wait(step)
	if not is_instance_valid(v) or not v.is_inside_tree(): return
	for u: Unit in ours: if v.nodes.has(u.id): (v.nodes[u.id] as UnitNode).anim_cheer()
	if ours.size(): Audio.sfx("horn", v.nodes[ours[0].id].position, -5.0)
	await v.wait(STAYS)
	if is_instance_valid(v) and v.is_inside_tree(): v.rig.ease_k = 5.0

static func _down(v: BattleView, n: UnitNode) -> void:
	if n == null or n.beasts: return
	Audio.sfx("shields_down", n.global_position, -4.0)
	for m: Dictionary in n.men:
		if not m.alive: continue
		v.get_tree().create_timer(randf() * 0.5 / v.spd).timeout.connect(func() -> void:
			if is_instance_valid(n) and n.is_inside_tree() and BreakShow.strip(n, m) and not n.riders: n.crowd.play(m.h, "throw_free", 0.0, 0.25, 1.3))
