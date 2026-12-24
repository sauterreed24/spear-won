class_name PieceShow
extends RefCounted
## Something plain on the battle screen for the set pieces of Lilybaeum, Cape Hermaeum, the White Tunis and Carthage
## (Climbers, ShipVolley, Bolting, Leap) when there is nobody watching a film of it (PieceBFilms): the bot at play, a
## turn being hurried, and the few moments that need no more than this.

static func play(v: BattleView, e: Dictionary) -> void:
	if v.feats and await v.feats.film(e): return
	var u := v.b.unit_by_id(int(e.id)) if e.has("id") else null
	var at := v.field.cell_pos(v.b.map.cells[int(e.i)]) if int(e.get("i", -1)) >= 0 else Vector3.ZERO
	match "%s %s" % [e.e, e.get("what", "")]:
		"climb sent": v._lift(int(e.id))
		"climb back": v._spawn(e, true)
		"climb up":
			at = v.field.cell_pos(v.b.map.hex_at(int(e.q), int(e.r)))
			await v._follow(at)
			v._spawn(e, true)
			v.hud.banner("Over the wall", "%s lost %d on the ropes. Nobody has seen them" % [e.name, int(e.lost)], "gold")
			await v.wait(1.1)
		"climb flags":
			await v._follow(at)
			Audio.sfx("horn", at)
			v._ripple(at, HexMap.HW * 4.0)
			v.hud.banner("Linen on the roofs", "The whole garrison has seen it", "gold")
			await v.wait(1.1)
		"climb gate": v.hud.banner("The bars are off", u.name, "gold")
		"climb seen": v._pop(v.field.cell_pos(v.b.hex_of(u)) + Vector3(0, 4.6, 0), "They've been seen", UIKit.CREAM, 1.0)
		"volley mark": v._ripple(at, HexMap.HW * 1.5)
		"volley fall":
			await v._follow(at)
			Audio.sfx("body", at)
			for k in 3: v._impact(at + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), 1.4, false)
			v._pop(at + Vector3(0, 4.0, 0), "Stones from the ships", UIKit.GOLD, 1.0)
			await v.wait(0.5)
		"bolt ":
			var n: UnitNode = v.nodes.get(int(e.id))
			if n == null: return
			Audio.sfx("rear", n.position)
			v._pop(n.position + Vector3(0, 5.0, 0), "Bolts!", UIKit.RED, 1.2)
			await v.wait(0.4)
			if e.path.size() > 1: await v._play_one({"e": "move", "id": e.id, "path": e.path, "facing": e.facing})
		"leap in":
			await v._follow(at)
			await v._play_one({"e": "move", "id": e.id, "path": [[u.q, u.r]], "facing": e.facing, "snap": true})
			v._ripple(at, HexMap.HW * 4.0)
			v.hud.banner("%s is over the wall" % ("The king" if u.king else u.name), "Get to %s within %d turns" % ["him" if u.king else "them", Leap.TURNS], "red")
			await v.wait(1.1)
		"leap reached":
			v.hud.banner("They've got to %s" % ("the king" if u.king else u.name), v.b.unit_by_id(int(e.by)).name, "gold")
			await v.wait(0.9)
		"leap lost":
			v.hud.banner("Nobody got to %s" % ("the king" if u.king else u.name), "", "red")
			await v.wait(0.9)
