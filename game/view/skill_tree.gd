class_name SkillTree
extends HBoxContainer
## The general's skills as four trees side by side, with the details of the one you point at on the right.
## The camp and War mode both use it: they pass in who knows what, and what learning does.

const R := 30.0
const ROW := 116.0
const BLURB := ["{H} in the fight himself", "Getting more out of the men near him", "Ground, tricks and marching", "Money, men and favours"]
const BRANCH_IC := ["sword", "banner", "scroll", "coins"]
const BRANCH_COL := [Color("#e07a5a"), Color("#eabd45"), Color("#8fcf6a"), Color("#6fb6e8")]

var known: Callable         ## -> Array of skill ids
var points: Callable        ## -> int
var learn: Callable         ## (id) -> bool
var forget: Callable        ## hand every point back; not valid where that isn't allowed
var hero_name := "Menon"
var pick := ""
var _sure := false         ## asked whether to hand every point back, and waiting for the answer
var hot := ""
var war := false                 ## in War nobody marches to the next battle of a campaign, so the cards don't speak of it
var _board: Control
var _info: VBoxContainer

func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_board = Control.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.custom_minimum_size = Vector2(620, 92 + ROW * 4 - 6)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_board_input)
	_board.mouse_exited.connect(func(): _hover(""))
	add_child(_board)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.92), Color(UIKit.TERRA, 0.5), 1, 10, 14))
	p.custom_minimum_size.x = 290
	add_child(p)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 8)
	p.add_child(_info)
	if pick == "": pick = _first_open()
	_details()

func _first_open() -> String:
	for k: String in DB.data().skills: if DB.skill_open(k, known.call()): return k
	return "v1"

func at(k: String) -> Vector2:
	var S := DB.skill(k)
	var w := _board.size.x / 4.0
	return Vector2(w * (float(S.b) + 0.5) + (float(S.col) - 1.0) * w * 0.29, 92 + R + float(S.row) * ROW)

func state(k: String) -> String:
	var kn: Array = known.call()
	return "have" if k in kn else "open" if DB.skill_open(k, kn) else "shut"

func _draw_board() -> void:
	var w := _board.size.x / 4.0
	var S: Dictionary = DB.data().skills
	var kn: Array = known.call()
	for i in 4:
		var r := Rect2(w * i + 4, 0, w - 8, _board.size.y)
		_board.draw_style_box(UIKit.box(Color(BRANCH_COL[i], 0.055), Color(BRANCH_COL[i], 0.22), 1, 12, 0), r)
		var n := 0
		for k: String in kn: if int(S[k].b) == i: n += 1
		var t: String = DB.data().branches[i]
		_board.draw_texture_rect(Icons.tex(BRANCH_IC[i], 64), Rect2(r.position + Vector2(12, 10), Vector2(28, 28)), false, BRANCH_COL[i])
		_board.draw_string(UIKit.title_font, r.position + Vector2(48, 33), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.CREAM)
		if n: _board.draw_string(UIKit.bold_font, r.position + Vector2(0, 32), str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, 18, BRANCH_COL[i])
		_board.draw_multiline_string(UIKit.body_font, r.position + Vector2(12, 58), BLURB[i].replace("{H}", hero_name), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 14, 1, UIKit.MUTED)
	for k: String in S:
		if int(S[k].b) < 0: continue
		for q: String in S[k].req + S[k].get("any", []):
			var a := at(q)
			var z := at(k)
			var on: bool = q in kn and k in kn
			var lit: bool = q in kn and state(k) == "open"
			var col := Color(BRANCH_COL[int(S[k].b)], 0.95) if on else Color(UIKit.CREAM, 0.55) if lit else Color(UIKit.MUTED, 0.2)
			_board.draw_line(a + (z - a).normalized() * R, z - (z - a).normalized() * R, col, 3.0 if on else 1.6, true)
	for k: String in S:
		var s: Dictionary = S[k]
		if int(s.b) < 0: continue
		var st := state(k)
		if s.has("ex") and int(s.col) == 0:
			var m := (at(k) + at(s.ex)) * 0.5
			_board.draw_string(UIKit.body_font, m + Vector2(-20, 5), "or", HORIZONTAL_ALIGNMENT_CENTER, 40, 16, UIKit.MUTED)
		if s.get("ex", "") in kn: st = "shut"
		var c := at(k)
		var acc: Color = BRANCH_COL[int(s.b)]
		if s.has("cap"): _board.draw_arc(c, R + 5, 0, TAU, 56, Color(acc, 0.7 if st != "shut" else 0.2), 1.4, true)
		Icons.medallion(_board, c, R, s.ic, st, k == hot or k == pick, acc)
		if s.has("act"):
			# a command: what it costs, on a tab under the medallion
			var tag := str(int(s.cost))
			var p := c + Vector2(R * 0.72, R * 0.72)
			_board.draw_circle(p, 11, Color("#12304a") if st != "shut" else Color("#1b1f24"), true, -1, true)
			_board.draw_arc(p, 11, 0, TAU, 30, Color("#6fb6e8") if st != "shut" else Color("#4a5560"), 1.5, true)
			_board.draw_string(UIKit.bold_font, p + Vector2(-11, 5), tag, HORIZONTAL_ALIGNMENT_CENTER, 22, 15, UIKit.CREAM if st != "shut" else UIKit.MUTED)
		_board.draw_multiline_string_outline(UIKit.bold_font, c + Vector2(-w * 0.145, R + 18), s.n, HORIZONTAL_ALIGNMENT_CENTER, w * 0.29, 14, 2, 7, Color("#1d1713"))
		_board.draw_multiline_string(UIKit.bold_font, c + Vector2(-w * 0.145, R + 18), s.n, HORIZONTAL_ALIGNMENT_CENTER, w * 0.29, 14, 2, UIKit.CREAM if st != "shut" else Color(UIKit.MUTED, 0.65))

func _at_point(p: Vector2) -> String:
	for k: String in DB.data().skills:
		if int(DB.skill(k).b) >= 0 and at(k).distance_to(p) <= R + 6: return k
	return ""

func _hover(k: String) -> void:
	if k == hot: return
	hot = k
	_board.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k != "" else Control.CURSOR_ARROW
	_board.queue_redraw()
	_details()

func _board_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion: _hover(_at_point(ev.position))
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var k := _at_point(ev.position)
		if k == "": return
		if (ev as InputEventMouseButton).double_click and k == pick: _learn(k); return
		pick = k
		_sure = false
		Audio.sfx("click")
		redraw()

func _learn(k: String) -> void:
	if points.call() > 0 and DB.skill_open(k, known.call()) and learn.call(k): Audio.sfx("level")
	redraw()

func redraw() -> void:
	_board.queue_redraw()
	_details()

## what a skill does, without what it only does in the campaign
static func _in_war(d: String) -> String:
	var out := []
	for s: String in d.trim_suffix(".").split(". "):
		if s.begins_with("In the campaign"): continue
		s = s.trim_prefix("In War, ").trim_suffix(", in camp and in war")
		out.append(s.left(1).to_upper() + s.substr(1))
	return ". ".join(out) + "."

static func why_shut(k: String, kn: Array) -> String:
	var S := DB.skill(k)
	if S.get("ex", "") in kn: return "Closed. You chose %s." % DB.skill(S.ex).n
	for q in S.req: if not q in kn: return "Learn %s first." % DB.skill(q).n
	if S.has("any"):
		var names: Array = S.any.map(func(q: String) -> String: return DB.skill(q).n)
		return "Learn %s or %s first." % [", ".join(names.slice(0, -1)), names[-1]]
	return ""

func _details() -> void:
	for c in _info.get_children(): c.queue_free()
	var kn: Array = known.call()
	var pts: int = points.call()
	_info.add_child(UIKit.title("%d point%s to spend" % [pts, "" if pts == 1 else "s"], 21, UIKit.GOLD if pts else UIKit.MUTED))
	if forget.is_valid() and kn.size(): _give_back(kn.size())
	_info.add_child(HSeparator.new())
	var k := hot if hot != "" else pick
	var S := DB.skill(k)
	var st := state(k)
	_info.add_child(Icons.rect(S.ic, 64, BRANCH_COL[int(S.b)] if st != "shut" else UIKit.MUTED))
	var hd := UIKit.title(S.n, 25, UIKit.CREAM)
	hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(hd)
	_info.add_child(UIKit.label("Command. Costs %d momentum" % int(S.cost) if S.has("act") else "Always on", 15, Color("#8cc8f0") if S.has("act") else UIKit.GREEN))
	var d := UIKit.label((_in_war(S.d) if war else str(S.d)).replace("Menon", hero_name), 17)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(d)
	if S.has("ex") and st != "have" and not S.ex in kn: _wrap("You can have this or %s, never both." % DB.skill(S.ex).n, UIKit.TERRA)
	if st == "have": _wrap("Learned.", UIKit.GOLD)
	elif st == "shut": _wrap(why_shut(k, kn), UIKit.MUTED)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_child(sp)
	if st == "open":
		var b := UIKit.button("Learn it" if pts > 0 else "No points left", func(): _learn(k), 20)
		b.disabled = pts <= 0
		b.custom_minimum_size.y = 46
		if pts > 0: b.add_theme_stylebox_override("normal", UIKit.box(Color("#6a3a18"), UIKit.GOLD, 2, 8, 10))
		_info.add_child(b)

## handing the points back stands at the top, away from "Learn it" at the bottom, and asks first
func _give_back(n: int) -> void:
	if not _sure:
		var f := UIKit.button("Take back every point", func(): _sure = true; redraw(), 14)
		f.tooltip_text = "Free, as often as you like, between battles. It asks you first"
		f.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_info.add_child(f)
		return
	_wrap("%s will forget %s. The points come back to you." % [hero_name, "the one skill he has" if n == 1 else "all %d of his skills" % n], UIKit.TERRA)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_info.add_child(row)
	for x: Array in [["Keep them", func() -> void: _sure = false; redraw()], ["Take them back", func() -> void: _sure = false; forget.call(); redraw()]]:
		var b := UIKit.button(x[0], x[1], 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

func _wrap(t: String, col: Color) -> void:
	var l := UIKit.label(t, 15, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(l)
