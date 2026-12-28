class_name WayPins
extends Control
## A sign over the top of each way out at the Caudine Forks, always the same size on the screen: the number of its key, the
## shields the consuls count up there or that everybody is lying low, whose line ends there, and an axe for its trees.
## It takes no clicks from the field by itself: PieceC asks it what is under the pointer (at).

const PLATE := Vector2(112, 40)
const AXE := 40.0
const GAP := 4.0

var pins: Array = []             ## {k, at: Vector3, state: "up" / "low" / "none" / "shut" / "open" / "spent", shields, shut, held: could we stop them, would, cut: how much of the fallen trees they have got through, in per cent, axe: is there one, who: [[name, dye]]}
var boxes: Array = []            ## [plate, axe] on the screen, for each
var hot := [-1, false]           ## the way under the pointer, and is it the axe
var keys := true                 ## can 1 to 6 be pressed now
var _was := Transform3D()
var _vs := Vector2.ZERO
var _look: Dictionary = {}
var _by: Array[Rect2] = []

func _init() -> void:
	name = "WayPins"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func give(list: Array) -> void:
	if list == pins: return
	pins = list
	_was = Transform3D()
	queue_redraw()

func point(w: int, axe: bool) -> void:
	if hot == [w, axe]: return
	hot = [w, axe]
	queue_redraw()

## [way, is it the axe] under this spot of the screen, or [-1, false]
func at(p: Vector2) -> Array:
	if not is_visible_in_tree(): return [-1, false]
	for i in boxes.size():
		if boxes[i].is_empty(): continue
		if boxes[i][1].has_area() and boxes[i][1].grow(2.0).has_point(p): return [pins[i].k, true]
		if boxes[i][0].grow(2.0).has_point(p): return [pins[i].k, false]
	return [-1, false]

## put them where they belong for this view. `under`: what lies over the field. True when anything has moved
func place(cam: Camera3D, under: Array[Rect2]) -> bool:
	var vs := size
	if cam.global_transform == _was and vs == _vs and under == _by and boxes.size() == pins.size(): return false
	_was = cam.global_transform; _vs = vs; _by = under
	boxes.clear()
	for p: Dictionary in pins:
		if cam.is_position_behind(p.at): boxes.append([]); continue
		var q := cam.unproject_position(p.at)
		var wide := PLATE.x + (GAP + AXE if p.axe else 0.0)
		var r := Rect2(q - Vector2(wide, PLATE.y) * 0.5, Vector2(wide, PLATE.y))
		if p.who.size(): r = r.grow_side(SIDE_TOP, 19.0)      # whose line ends here is written over it
		if not Rect2(Vector2.ZERO, vs).grow(30.0).has_point(q): boxes.append([]); continue
		# out from under a panel, by the shortest way
		for u in under:
			if not u.intersects(r): continue
			var by: Array[Vector2] = [Vector2(0, u.end.y - r.position.y + 6), Vector2(u.end.x - r.position.x + 6, 0), Vector2(u.position.x - r.end.x - 6, 0), Vector2(0, u.position.y - r.end.y - 6)]
			by = by.filter(func(x: Vector2) -> bool: return Rect2(Vector2.ZERO, vs).encloses(Rect2(r.position + x, r.size)))
			by.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.length() < y.length())
			if by.size() and by[0].length() < 150.0: r.position += by[0]
		r.position = r.position.clamp(Vector2(4, 4), vs - r.size - Vector2(4, 4)).round()
		for x: Array in boxes:
			if x.is_empty(): continue
			var o: Rect2 = x[2]
			if o.intersects(r): r.position.y = o.end.y + 6.0 if r.get_center().y > o.get_center().y else o.position.y - r.size.y - 6.0
		var foot := r.position + Vector2(0, r.size.y - PLATE.y)
		boxes.append([Rect2(foot, PLATE), Rect2(foot + Vector2(PLATE.x + GAP, 0), Vector2(AXE, AXE)) if p.axe else Rect2(), r])
	queue_redraw()
	return true

func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for x: Array in boxes: if x.size(): out.append((x[2] as Rect2).grow(3.0))
	return out

func _box(k: String, bg: Color, line: Color, w: int, r := 9) -> StyleBoxFlat:
	if not _look.has(k):
		var s := UIKit.box(bg, line, w, r, 0)
		s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = 5
		_look[k] = s
	return _look[k]

const LIT := Color("#ffd76a")
func _draw() -> void:
	for i in pins.size():
		if i >= boxes.size() or boxes[i].is_empty(): continue
		var p: Dictionary = pins[i]
		var r: Rect2 = boxes[i][0]
		var over: bool = hot[0] == p.k and not hot[1]
		# whose line ends here
		var x := r.position.x + 6.0
		for w: Array in p.who:
			var f := UIKit.heavy_font
			var wide := f.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0
			var tab := Rect2(x, r.position.y - 19.0, wide, 23.0)
			draw_style_box(_box("tab" + str(w[1]), w[1], Color(0.05, 0.03, 0.02, 0.8), 1, 5), tab)
			draw_string(f, tab.position + Vector2(7, 15), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#1b1008"))
			x += wide + 3.0
		match str(p.state):
			"up": draw_style_box(_box("up" + str(over), Color("#5a3b16") if over else Color("#3d2912"), Color.WHITE if over else LIT, 2), r)
			"low", "none" when p.who.size() and not p.held: draw_style_box(_box("bare" + str(over), Color("#5a2318") if over else Color("#3b1812"), Color.WHITE if over else UIKit.RED, 2), r)      # he's coming and there's nobody to stop him
			"low", "none": draw_style_box(_box("low" + str(over), Color("#3a332c") if over else Color(UIKit.GLAZE, 0.86), Color.WHITE if over else Color(UIKit.MUTED, 0.55), 2 if over else 1), r)
			"shut": draw_style_box(_box("shut", Color("#4a1f16"), LIT, 1), r)
			_: draw_style_box(_box("gone", Color(UIKit.GLAZE, 0.7), Color(UIKit.TERRA, 0.5), 1), r)
		var c := r.get_center()
		draw_string(UIKit.bold_font, r.position + Vector2(7, 15), str(int(p.k) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UIKit.MUTED, 0.95 if keys else 0.45))
		match str(p.state):
			"up":
				var n: int = p.shields
				var icon := Icons.tex("shield", 48)
				if n <= 4:
					var s := 25.0
					var left := c.x + 5.0 - n * (s - 3.0) * 0.5
					for k in n: draw_texture_rect(icon, Rect2(left + k * (s - 3.0), c.y - s * 0.5, s, s), false, LIT)
					if n == 0: _words(r, "Nobody", UIKit.MUTED)
				else:
					draw_texture_rect(icon, Rect2(c.x - 24, c.y - 14, 28, 28), false, LIT)
					draw_string(UIKit.heavy_font, Vector2(c.x + 9, c.y + 9), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, LIT)
			"low": _words(r, "Lying low", UIKit.CREAM if over else Color("#d9c9ab"))
			"none": _words(r, "Nobody", UIKit.CREAM if over else UIKit.MUTED)
			"shut": _words(r, "%d shut in" % p.shut, LIT)
			"open": _words(r, "Cut open", Color("#f08a6a"))
			_: _words(r, "%d%% cut" % p.cut if p.cut else "Trees down", Color("#f08a6a") if p.cut else UIKit.MUTED)
		if p.axe: _axe(p, boxes[i][1])

func _words(r: Rect2, t: String, col: Color) -> void:
	var f := UIKit.bold_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(f, Vector2(r.get_center().x - w * 0.5 + 4.0, r.get_center().y + 6.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)

## lit when there is somebody to shut in, with how many
func _axe(p: Dictionary, r: Rect2) -> void:
	var over: bool = hot[0] == p.k and hot[1]
	var n: int = p.would
	if n: draw_style_box(_box("axe on" + str(over), Color("#b3341f") if over else Color("#8c2616"), Color.WHITE if over else LIT, 2), r)
	else: draw_style_box(_box("axe" + str(over), Color("#3a332c") if over else Color(UIKit.GLAZE, 0.8), Color.WHITE if over else Color(UIKit.MUTED, 0.4), 1), r)
	var c := r.get_center() + (Vector2(-3, 2) if n else Vector2.ZERO)
	var ink := Color("#fff2d8") if n else Color(UIKit.MUTED, 1.0 if over else 0.8)
	# a woodman's axe: the helve and the head
	draw_line(c + Vector2(-9, 11), c + Vector2(7, -9), ink, 3.2, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(1, -8), c + Vector2(8, -12), c + Vector2(15, -2), c + Vector2(9, 5), c + Vector2(7, -2)]), ink)
	if n:
		var b := r.position + Vector2(r.size.x - 3, 3)
		draw_circle(b, 10.5, Color("#1b1411"), true, -1.0, true)
		draw_circle(b, 9.0, LIT, true, -1.0, true)
		var t := str(n)
		draw_string(UIKit.heavy_font, b + Vector2(-UIKit.heavy_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5, 5.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#2a1206"))
