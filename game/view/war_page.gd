class_name WarPage
extends PeaceView
## The last page of a War, painted like the peace table: whoever won it sits by the lamp, the island has the colours it was
## left in, and beside it the war is told in a few lines (WarTale.page). Under the table are the deeds done and the way out.
##
##   var k := await WarPage.show_over(host, w, deeds)      # "again", "hold" (Reign) or "title"

const ISLE := Rect2(330, 112, 400, 250)
const COLUMN := Rect2(770, 104, 552, 380)

var deeds: Array = []          ## the ids of the deeds just done

static func show_over(host: Node, war: War, done: Array) -> String:
	var t := WarPage.new()
	t.w = war
	t.mode = "end"
	t.deeds = done
	host.add_child(t)
	return await t.answered

func won() -> bool: return w.state.peace.by == "A"
func mine() -> bool: return false
func pick_town(_i: int) -> void: pass
func pick(_term: String) -> void: pass
func hint(_text := "") -> void: pass
func _lamp_x() -> float: return 545.0
func _left_man() -> Dictionary: return super() if won() else GUESTS[w.state.foe] if WarTalk.away(w) else super._right_man()
## only one of them stayed for this
func _make_man(side: int) -> void: if side == 0: super(side)

func _heading() -> String: return "Sicily is %s's" % War.FAC[w.state.pfac].n if won() else "Sicily is lost"

func _make_map() -> void:
	_map = IslandMap.new()
	_map.view = self
	_map.position = p(ISLE.position.x, ISLE.position.y)
	_map.size = ISLE.size * _k
	_stage.add_child(_map)
	_map.survey()

func _words() -> void:
	super()
	_said.text = WarTale.how(w)
	_said.add_theme_font_size_override("font_size", _px(20))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", roundi(11 * _k))
	col.position = p(COLUMN.position.x, COLUMN.position.y)
	col.size = COLUMN.size * _k
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(col)
	for l: Dictionary in WarTale.page(w):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", roundi(14 * _k))
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(hb)
		var big: bool = l.k == "turn"
		var h := UIKit.title(l.h, _px(19), UIKit.GOLD if big else UIKit.TERRA)
		h.custom_minimum_size.x = 76 * _k
		h.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		hb.add_child(h)
		var x := UIKit.label(l.x, _px(20 if big else 18), Color("#f3d79a") if big else UIKit.CREAM)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(x)

func _speak() -> void: pass

func _make_terms() -> void:
	var under := func(text: String, y: float, px: int, c: Color) -> void:
		var l := UIKit.label(text, _px(px), c)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = p(83, y)
		l.size = Vector2(1200, 26) * _k
		_stage.add_child(l)
	under.call(count(w), 545, 17, UIKit.MUTED)
	var names: Array = deeds.map(func(id: Variant) -> String: return Deeds.by_id(id).n)
	if names.size(): under.call("%s   %s   %d of %d" % ["Deeds done" if names.size() > 1 else "Deed done", "   ".join(names.map(func(n: String) -> String: return "◆ " + n)), Deeds.count(), Deeds.LIST.size()], 584, 17, UIKit.GOLD)
	_push("Back to the title", "title", false, "")
	_push("Fight it again" if redo(w) else "Another war", "again", not Reign.can_hold(w), "")
	if Reign.can_hold(w): _push("Hold the island", "hold", true, "Two winters later somebody comes to take it from you. Same island, same towns, and five of your companies")
	_row.move_to_front()

## the island was yours and was taken from you: the same war can be fought from its first day
static func redo(war: War) -> bool: return Reign.on(war) and war.state.peace.by != "A"

func press(k: String) -> void:
	if _done: return
	Audio.sfx("click")
	await leave()
	answered.emit(k)

func tell_town(_i: int) -> void: pass

## what it came to in numbers
static func count(war: War) -> String:
	var b := war.battle
	return ("%s for the island. " % Reign.title(war) if Reign.on(war) else "") + "%d turns. You held %d of %d towns at the end. You destroyed %d of their companies and lost %d." % [b.turn, war.held("A"), war.state.towns.size(), b.slain, b.lost]
