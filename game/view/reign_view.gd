class_name ReignView
extends Node3D
## What the last war left on the island (Reign): a trophy on every field where an army broke. Point at one and it says whose it is.

var v: BattleView
var w: War
var _at := {}               ## cell index -> the trophy there

func _init(view: BattleView) -> void: v = view; w = view.b.scenario as War

func _ready() -> void:
	for x: Dictionary in Reign.of(w).get("trophies", []):
		var i := War._i(x.i)
		if _at.has(i) or i < 0: continue
		var c: Cell = v.b.map.cells[i]
		if w.town_at(c).size(): continue
		_at[i] = _put(x)

func _put(x: Dictionary) -> TrophyNode:
	var i := War._i(x.i)
	var c: Cell = v.b.map.cells[i]
	var t := TrophyNode.make(loser(w, x))
	add_child(t)
	# at the edge of the hex, so men can stand on the rest of it
	var p := v.field.cell_pos(c) + Vector3(HexMap.HR * 0.52, 0, -HexMap.HR * 0.42)
	p.y = v.field.height_at(p.x, p.z)
	t.position = p
	t.rotation.y = 0.35 * sin(i * 3.7)
	return t

## before the first day of the next war, round the island to see what the last one left
func round() -> void:
	v.busy = true
	for s: Dictionary in OldField.stops(w):
		v.rig.ease_k = 2.6
		v.rig.look_at_point(v.field.cell_pos(v.b.map.cells[int(s.i)]), 34.0)
		await v.wait(1.0)
		if not is_inside_tree(): return
		await v.say([{"c": WarTalk.lead(w), "t": s.t}])
		if not is_inside_tree(): return
	v.rig.ease_k = 8.0

## an old defeat put right (OldField): the armour on the post comes down and his goes up. False when the event is nobody's here
func play(e: Dictionary) -> bool:
	if e.e != "trophy": return false
	for x: Dictionary in Reign.of(w).get("trophies", []):
		if War._i(x.i) != War._i(e.i): continue
		if v.spd < 20.0: await v._follow(v.field.cell_pos(v.b.map.cells[War._i(e.i)]))
		if _at.has(War._i(e.i)):
			_at[War._i(e.i)].queue_free()
			_at[War._i(e.i)] = _put(x)
			var t: TrophyNode = _at[War._i(e.i)]
			t.scale = Vector3(1, 0.02, 1)
			create_tween().tween_property(t, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		break
	v.hud.banner("You broke here once", "Your armour is down off the post, and his is up. Your side gains %d will" % OldField.BACK, "gold")
	Audio.sfx("war_seal")
	await v.wait(1.4)
	return true

## the power whose armour is on it
static func loser(war: War, x: Dictionary) -> String:
	var foes: Array = Reign.of(war).get("beaten", [])
	var k := War._i(x.war) - 1
	return (foes[k] if k < foes.size() else war.state.foe) if x.won == "A" else war.state.pfac

## the line for whoever points at the hex, or ""
static func about(war: War, c: Cell) -> String:
	var x := Reign.trophy(war, c)
	if x.is_empty(): return ""
	var who: String = War.FAC[loser(war, x)].n
	if x.get("back", false): return "%s. You broke here once, and then %s did. Within %d hexes your companies do %d%% more damage." % [x.n, who, OldField.NEAR, roundi((OldField.WON - 1) * 100)]
	return "%s. %s" % [x.n, "%s's army broke here, and that's their armour on the post. Within %d hexes your companies do %d%% more damage, and a company named after this field %d%% more." % [who, OldField.NEAR, roundi((OldField.WON - 1) * 100), roundi((OldField.OURS - 1) * 100)] if x.won == "A"
		else "Your army broke here, and that's your armour on the post. Within %d hexes your companies do %d%% less damage, until you break an army of his on the same ground." % [OldField.NEAR, roundi((1 - OldField.LOST) * 100)]]
