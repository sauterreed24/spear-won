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
		var t := TrophyNode.make(loser(w, x))
		add_child(t)
		# at the edge of the hex, so men can stand on the rest of it
		var p := v.field.cell_pos(c) + Vector3(HexMap.HR * 0.52, 0, -HexMap.HR * 0.42)
		p.y = v.field.height_at(p.x, p.z)
		t.position = p
		t.rotation.y = 0.35 * sin(i * 3.7)
		_at[i] = t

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
	return "%s. %s" % [x.n, "%s's army broke here, and that's their armour on the post." % who if x.won == "A" else "Your army broke here, and nobody has had the heart to take it down."]
