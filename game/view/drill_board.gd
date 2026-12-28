class_name DrillBoard
extends Control
## One company's own tree: a pair of doctrines at levels 3, 6 and 9, and the promotion open to it at level 5.
## `on_pick(tier, id)` is called when the player clicks a doctrine he could take now.

const R := 30.0
const W := 1120.0
const H := 292.0

var r: Dictionary
var on_pick: Callable
var on_promote: Callable
var _hot := ""
var _cols: Array = []      ## [{x, lv, kind, opts}]

func _init(rec: Dictionary) -> void: r = rec

func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tree := DB.drills(DB.unit(r.t).cls)
	var lv: Array = DB.data().trait_levels
	var promo = DB.unit(r.t).get("promo")
	var list := [["d", int(lv[0]), tree[0], 0]]
	if promo: list.append(["p", 5, promo, -1])
	list.append(["d", int(lv[1]), tree[1], 1])
	list.append(["d", int(lv[2]), tree[2], 2])
	for i in list.size(): _cols.append({"x": W * (i + 0.5) / list.size(), "kind": list[i][0], "lv": list[i][1], "opts": list[i][2], "tier": list[i][3]})
	mouse_exited.connect(func(): _hot = ""; queue_redraw())

func _pos(col: Dictionary, i: int) -> Vector2: return Vector2(col.x - W / _cols.size() * 0.5 + 36, 68 + i * 116)

## have, open (can be taken now), swap (the other one is taken, this can replace it) or shut
func state(col: Dictionary, k: String) -> String:
	var tr: Array = r.get("tr", [])
	if col.kind == "p": return "open" if int(r.lvl) >= 5 else "shut"
	if k in tr: return "have"
	if int(r.lvl) < int(col.lv): return "shut"
	return "swap" if col.opts.any(func(o: String) -> bool: return o in tr) else "open"

func _draw() -> void:
	var f := UIKit.body_font
	draw_line(Vector2(20, 36), Vector2(W - 20, 36), Color(UIKit.MUTED, 0.3), 2, true)
	for col in _cols:
		var x0: float = col.x - W / _cols.size() * 0.5
		var on: bool = int(r.lvl) >= int(col.lv)
		draw_circle(Vector2(x0 + 36, 36), 6, UIKit.GOLD if on else Color("#4a3d32"), true, -1, true)
		draw_string(UIKit.title_font, Vector2(x0 + 14, 22), "Level %d%s" % [int(col.lv), ", promotion" if col.kind == "p" else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UIKit.GOLD if on else UIKit.MUTED)
		for i in col.opts.size():
			var k: String = col.opts[i]
			var p := _pos(col, i) + Vector2(0, 14)
			var st := state(col, k)
			var D: Dictionary = DB.unit(k) if col.kind == "p" else DB.trait_def(k)
			Icons.medallion(self, p, R, "c_" + str(D.cls) if col.kind == "p" else D.ic, {"swap": "idle"}.get(st, st), k == _hot, UIKit.GOLD)
			var ink := UIKit.CREAM if st != "shut" else Color(UIKit.MUTED, 0.7)
			var tw := W / _cols.size() - 88
			draw_string(UIKit.bold_font, p + Vector2(R + 9, -13), D.n, HORIZONTAL_ALIGNMENT_LEFT, tw, 18, UIKit.GOLD if st == "have" else ink)
			var t: String = str(D.get("desc", "")) if col.kind == "p" else str(D.d)
			draw_multiline_string(f, p + Vector2(R + 9, 7), t.replace("New order. ", ""), HORIZONTAL_ALIGNMENT_LEFT, tw, 15, 6, Color(ink, 0.8))

func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseMotion or ev is InputEventMouseButton): return
	var hit := ""
	var hc: Dictionary = {}
	for col in _cols:
		for i in col.opts.size():
			if Rect2(_pos(col, i) + Vector2(-R - 4, -20), Vector2(W / _cols.size() - 12, 108)).has_point(ev.position): hit = col.opts[i]; hc = col
	if hit != _hot:
		_hot = hit
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit != "" and state(hc, hit) in ["open", "swap"] else CURSOR_ARROW
		queue_redraw()
	if hit != "" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and state(hc, hit) in ["open", "swap"]:
		accept_event()
		# (the two ifs were on one line once, so the else went with the wrong one and no drill could be chosen)
		if hc.kind == "p":
			if on_promote.is_valid(): on_promote.call(hit)
		elif on_pick.is_valid():
			on_pick.call(int(hc.tier), hit, state(hc, hit) == "swap")
