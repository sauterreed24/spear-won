class_name Melee
extends RefCounted
## Where every man stands when two companies come to blows. Both sides leave their places in the hex and form
## on the line between them, front rank against front rank, however many are left. UnitNode walks them there,
## keeps them fighting and brings them home.

## from the line to the first man, by weapon: a pike keeps a man further off than a sword does
const FRONT := {"pikeman": 1.5, "skirmisher": 0.8, "archer": 0.9, "slinger": 0.9,
	"cav_mac": 1.35, "cav": 1.35, "lcav": 1.35, "numidian": 1.6, "chariot": 2.2, "engine": 2.4}

static func _front(n: UnitNode) -> float:
	if n.kit.begins_with("elephant"): return 2.0
	return float(FRONT.get(n.kit, 0.55 if n.kit in UnitNode.SWORDS else 0.78))

## places for `n`'s men, on its own side of the line that `mid` and `ahead` (toward the enemy) give:
## [{m, at, row}], the nearest men taking the front
static func places(n: UnitNode, mid: Vector3, ahead: Vector3) -> Array:
	var live: Array = n.men.filter(func(m: Dictionary) -> bool: return m.alive)
	var out := []
	if live.is_empty(): return out
	var side := Vector3(-ahead.z, 0, ahead.x)
	var files := 8 if live.size() > 20 else 5
	var gap := 0.6
	var deep := 0.82
	if n.beasts: files = 3 if n.kit == "chariot" else 2; gap = 1.6 if n.kit == "chariot" else 2.6; deep = 3.0
	elif n.riders: files = 4; gap = 1.08; deep = 1.9
	var first := _front(n)
	if n.info.cls == "hero": first = 0.7
	# the general goes first; the standard and the trumpet keep behind the shields
	var by := live.map(func(m: Dictionary) -> Array:
		var lead := 0.0
		if int(m.role) == Regalia.STANDARD or int(m.role) == Regalia.TRUMPET: lead = 2.2
		elif n.info.cls == "hero" and int(m.rank) == 0: lead = -9.0
		return [-(n.man_pos(m) - mid).dot(ahead) + lead, m])
	by.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var i := 0
	var row := 0
	while i < by.size():
		var k := mini(files, by.size() - i)
		var rank: Array = by.slice(i, i + k).map(func(x: Array) -> Dictionary: return x[1])
		# men keep their order along the line so nobody crosses another's path
		rank.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (n.man_pos(x) - mid).dot(side) < (n.man_pos(y) - mid).dot(side))
		for c in k:
			var back := first + row * deep
			var wide := (c - (k - 1) / 2.0) * gap + (0.4 * gap if row % 2 else 0.0)
			if not n.beasts and not n.riders:
				# a line in a fight is never straight
				back += randf_range(-0.16, 0.2)
				wide += randf_range(-0.1, 0.1)
			var p := mid - ahead * back + side * wide
			out.append({"m": rank[c], "at": p, "row": row})
		i += k
		row += 1
	return out

## the two companies close. A company struck from behind or the side only turns once it has been hit (late = true
## comes back so the caller can send it in then)
static func meet(a: UnitNode, d: UnitNode, sec: float) -> bool:
	if a.men.is_empty() or d.men.is_empty(): return false
	var ahead := d.global_position - a.global_position
	ahead.y = 0
	ahead = ahead.normalized()
	var mid := (a.global_position + d.global_position) * 0.5
	var looks := -d.body.global_basis.z
	looks.y = 0
	var late := looks.normalized().dot(-ahead) < 0.5
	if late:
		# they run on until they reach the backs of the nearest men, wherever those stand
		var near := 99.0
		for m in d.men: if m.alive: near = minf(near, (d.man_pos(m) - mid).dot(ahead))
		mid += ahead * clampf(near - _front(d), 0.0, 2.6)
	d.set_meta("line", mid)
	if a.riders or a.beasts: d.brunt(ahead, sec / maxf(a.pace, 0.1))
	# engines and their crews don't charge
	if a.kit != "engine": a.join_line(places(a, mid, ahead), ahead, sec, true)
	if late: return true
	answer(a, d, sec * 0.9)
	return false

## the defender forms on the same line
static func answer(a: UnitNode, d: UnitNode, sec: float) -> void:
	if a.men.is_empty() or d.men.is_empty() or d.kit == "engine": return
	var ahead := d.global_position - a.global_position
	ahead.y = 0
	ahead = ahead.normalized()
	d.join_line(places(d, d.get_meta("line"), -ahead), -ahead, sec, false)
