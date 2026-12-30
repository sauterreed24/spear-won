class_name CounselCards
extends PursuitCards
## The table in the evening: whoever is at it, each with his face, what he says, what has to be done and what it's worth. The island lies behind
## them with every plan drawn on it, and pointing at one leaves only his (CounselView)

static func said(w: War) -> Array:
	return Counsel.of(w).table.map(func(p: Dictionary) -> Dictionary: return {"k": p.who, "n": Counsel.NAME[p.who], "ok": true, "say": "“%s”" % CounselTalk.say(w, p), "cost": _sore(w, p),
		"gain": "%s." % Counsel.task(w, p), "foot": "%s You have %d turns." % [Counsel.gain(w, p), War._i(p.days)]})

## he won't sit there a third time
static func _sore(w: War, p: Dictionary) -> String:
	return "If you say no again he'll go by himself." if War._i(Counsel.of(w).over.get(p.who, 0)) >= Counsel.PATIENCE - 1 and Counsel.TAKES.has(p.who) and not p.who in Counsel.of(w).went and Counsel.of(w).own.is_empty() else ""

static func put(v: BattleView) -> String:
	var w := v.b.scenario as War
	if v.hud.auto: return Counsel.bot_pick(w)
	var c := CounselCards.new()
	c.view = v
	c.list = said(w)
	v.hud.add_child(c)
	var i: int = await c.picked
	var who: String = c.list[i].k if i < c.list.size() else ""
	c.close()
	return who

func _ready() -> void:
	# it's evening: the island goes dim and the table has the light
	var dusk := ColorRect.new()
	dusk.color = Color(0.035, 0.03, 0.10, 0.36)
	dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dusk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dusk)
	super()
	var bed := Button.new()
	bed.text = "None of them tonight"
	bed.focus_mode = Control.FOCUS_NONE
	bed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bed.add_theme_font_size_override("font_size", 15)
	bed.pressed.connect(func() -> void: if _guard.meant() and (_moved or view.touch) and not is_queued_for_deletion(): picked.emit(list.size()))
	_head.add_theme_constant_override("separation", 3)
	_head.add_child(bed)
	for i in cards.size():
		var row := cards[i].get_node("In").get_child(0).get_child(0) as HBoxContainer
		var d := Dye.new(CounselView.DYES[i % CounselView.DYES.size()])
		row.add_child(d)
		row.move_child(d, row.get_child_count() - 2)

func _over() -> String: return "The table"
func _heads() -> Array:
	var w := view.b.scenario as War
	var k := CounselTalk.king(w)
	return [["Whose war is it?", 32, UIKit.GOLD], ["Alexander: “%s”" % k if k != "" else "Your people each have a plan. You can have one", 18, UIKit.CREAM],
		["Whoever you pick, run out of days and your side loses %d will" % -Counsel.LATE, 16, PursuitCards.COST]]
func _face(x: Dictionary) -> Control:
	var t := TextureRect.new()
	t.texture = Portraits.texture(CounselTalk.face(x.k), 128)
	t.custom_minimum_size = Vector2(66, 66)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
func _about(k: String) -> void: if view.counsel: view.counsel.point(k)

## three of the pebbles his plan is laid out in
class Dye extends Control:
	var col: Color
	func _init(c: Color) -> void:
		col = c
		custom_minimum_size = Vector2(54, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 3:
			draw_circle(Vector2(8 + i * 18, 11 - (i % 2) * 3), 7.0, Color(0, 0, 0, 0.6))
			draw_circle(Vector2(8 + i * 18, 10 - (i % 2) * 3), 6.0, col)
