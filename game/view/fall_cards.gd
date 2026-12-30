class_name FallCards
extends PursuitCards
## What to do with a town that has just fallen: spare it, sack it, or give it back to the people in it. The same three cards along the foot of the
## screen as after a broken army, with the town itself above them (Fall)

const PIC := {"spare": "envoy", "sack": "fire", "free": "flag"}

var town: Dictionary = {}

static func said(w: War, x: Dictionary) -> Array:
	var t := w.town_at(w.battle.map.cells[int(x.i)])
	var great: bool = t.name in Gifts.GREAT
	var fought: bool = x.how != "bread"
	var no := Fall.cant_free(w, x)
	var pays := w.town_income(t, "A")
	return [
		{"k": "spare", "n": "Spare it", "ok": true, "gain": "The town is yours with nothing broken. It pays %s a turn%s." % [War.dr(pays * (2 if War._i(t.unrest) > 0 else 1)), " once it settles" if War._i(t.unrest) > 0 else ""],
			"cost": "It's restless for %d turns and somebody has to watch it." % War._i(t.unrest) if War._i(t.unrest) > 0 else "It'll take no trouble to hold.", "foot": "They'll speak well of you in the next town. Name up 1" if fought else "Nobody will be surprised"},
		{"k": "sack", "n": "Sack it", "ok": true, "gain": "%s drachmae now, and the men who took it get their heart back.%s" % [War.dr(Fall.loot(w, "A", t)), " He loses %d will." % -Fall.HORROR if x.was == "B" else ""],
			"cost": "It burns. For %d turns it pays next to nothing, and its walls are gone. The men are drunk tomorrow." % Fall.BURNS, "foot": "Every town on the island will hear about it. Name down 2" if not great else "There are poems about this place. All of Greece will hear about it. Name down 2"},
		{"k": "free", "n": "Give it back", "ok": no == "", "gain": "It holds itself, pays you %s a turn, and some of its men march with you." % War.dr(Battle.jround(pays * (2 if War._i(t.unrest) > 0 else 1) * Fall.SHARE)),
			"cost": "It isn't yours, and he can take it from them.", "foot": no if no != "" else "They'll speak very well of you in the next town. Name up 2"}]

static func put(v: BattleView, x: Dictionary) -> String:
	var w := v.b.scenario as War
	var l := said(w, x)
	if v.hud.auto: return Fall.bot_pick(w, x)
	var c := FallCards.new()
	c.view = v
	c.list = l
	c.town = w.town_at(v.b.map.cells[int(x.i)])
	v.hud.add_child(c)
	var i: int = await c.picked
	c.close()
	return l[i].k

func _over() -> String: return "%s has fallen" % town.name
func _heads() -> Array:
	var w := view.b.scenario as War
	return [["%s has fallen" % town.name, 40, UIKit.GOLD], ["What happens to it is up to you", 18, UIKit.CREAM], [Fall.standing(w), 16, UIKit.CREAM]]
func _icon(k: String) -> String: return PIC[k]
func _about(k: String) -> void: if view.falls: view.falls.point(int(town.i), k)
