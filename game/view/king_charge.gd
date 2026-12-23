class_name KingCharge
## Alexander's charge as it is shown. A plain stand-in until the real one is merged: he rides the line and the
## companies in it are hurt as he passes.

static func play(view: BattleView, charge: Dictionary, after: Array) -> void:
	var n: UnitNode = view.nodes.get(int(charge.id))
	var path: Array = charge.path
	var end: Array = path[path.size() - 1]
	if n:
		var to := view.field.cell_pos(view.b.map.hex_at(int(end[0]), int(end[1])))
		n.set_facing(int(charge.facing), true)
		n.anim_move(true, 12.0)
		view._ride_over(n, to, n.position.distance_to(to) / 14.0 / view.spd)
	for e: Dictionary in after:
		if e.e != "king_hit":
			if e.e != "king_done": await view.play([e])
			continue
		var o: UnitNode = view.nodes.get(int(e.id))
		if o:
			view._pop(o.position + Vector3(0, 3.2, 0), "-%d" % int(e.dmg), UIKit.GOLD, 1.2)
			view._impact(o.position, 1.6)
			o.set_hp(float(e.hp))
		await view.wait(0.25)

static func fallen(view: BattleView, _e: Dictionary = {}) -> void:
	await view.wait(0.6)
