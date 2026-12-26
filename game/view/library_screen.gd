class_name LibraryScreen
extends Control
## The Library (src/72-lore.js): the history behind the game, real and alternate. Shelves of entries on the
## left, the open entry on the right, with "What really happened" and "In this story" set apart so the
## player always knows which timeline a fact belongs to. Text lives in data/library.json.

signal closed

const DATA := "res://data/library.json"

static var _lib: Dictionary = {}
## the parts that stay shut until somebody has told you: an entry's "more" is [{k, a}], and k has to be in here
## (GamesTalk.told for the campaign being played)
static var told: Array = []
var current := "fork"
var query := ""
var _list: VBoxContainer
var _article: VBoxContainer
var _art_scroll: ScrollContainer
var _list_scroll: ScrollContainer
var _back: Button
var _buttons := {}

static func data() -> Dictionary:
	if _lib.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		_lib = JSON.parse_string(f.get_as_text())
	return _lib

static func entry(id: String) -> Dictionary:
	for e in data().entries:
		if e.id == id: return e
	return {}

func _init(start := "fork") -> void:
	if not entry(start).is_empty(): current = start

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UIKit.GLAZE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 22)
	add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	head.add_child(UIKit.title("The Library", 32))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_back = UIKit.button("Contents", func(): _show_list(true), 16)
	head.add_child(_back)
	var q := LineEdit.new()
	q.placeholder_text = "Search"
	q.custom_minimum_size.x = 240
	q.add_theme_font_size_override("font_size", 16)
	q.add_theme_stylebox_override("normal", UIKit.box(UIKit.GLAZE2, Color("#5a4636"), 1, 6, 8))
	q.add_theme_stylebox_override("focus", UIKit.box(UIKit.GLAZE2, UIKit.TERRA, 1, 6, 8))
	q.text_changed.connect(func(t: String): query = t; _fill_list())
	head.add_child(q)
	head.add_child(UIKit.button("Close", func(): closed.emit(), 16))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	vb.add_child(body)
	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size.x = 290
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_list_scroll.add_child(_list)
	var rule := ColorRect.new()
	rule.color = Color("#4a3a2c")
	rule.custom_minimum_size.x = 1
	body.add_child(rule)
	_art_scroll = ScrollContainer.new()
	_art_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_art_scroll)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.use_top_left = false
	_art_scroll.add_child(cc)
	_article = VBoxContainer.new()
	_article.add_theme_constant_override("separation", 12)
	cc.add_child(_article)
	resized.connect(_layout)
	_fill_list()
	_open(current)
	_layout()

## a phone shows the contents or the entry, never both
func _narrow() -> bool:
	return size.x < 900

func _layout() -> void:
	var w := size.x - (44 if _narrow() else 44 + 290 + 37)
	_article.custom_minimum_size.x = clampf(w - 24, 280, 760)
	_back.visible = _narrow()
	if not _narrow():
		_list_scroll.visible = true
		_art_scroll.visible = true

func _show_list(on: bool) -> void:
	if not _narrow(): return
	_list_scroll.visible = on
	_art_scroll.visible = not on

func _hit(e: Dictionary) -> bool:
	var q := query.strip_edges().to_lower()
	if q == "": return true
	return (str(e.t) + " " + str(e.sub) + " " + str(e.b) + str(e.h) + str(e.a)).to_lower().contains(q)

func _fill_list() -> void:
	for c in _list.get_children(): c.queue_free()
	_buttons.clear()
	var any := false
	for cat in data().cats:
		var shelf := []
		for e in data().entries:
			if e.cat == cat.k and _hit(e): shelf.append(e)
		if shelf.is_empty(): continue
		any = true
		var h := UIKit.title(cat.n, 17, UIKit.TERRA)
		h.custom_minimum_size.y = 34
		h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_list.add_child(h)
		for e in shelf:
			var id: String = e.id
			var b := UIKit.button(e.t, func(): _open(id); _show_list(false), 16)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 36
			for st in ["normal", "hover", "pressed"]:
				var bx := UIKit.box(Color("#2e2318") if st != "normal" else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 8)
				b.add_theme_stylebox_override(st, bx)
			_list.add_child(b)
			_buttons[id] = b
	if not any: _list.add_child(UIKit.label("Nothing found.", 16, UIKit.MUTED))
	_mark()

func _mark() -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		var on: bool = id == current
		b.add_theme_color_override("font_color", UIKit.GOLD if on else UIKit.MUTED)
		b.add_theme_color_override("font_hover_color", UIKit.GOLD if on else UIKit.CREAM)
		var bx := UIKit.box(Color("#2e2318") if on else Color(0, 0, 0, 0), UIKit.GOLD if on else Color(0, 0, 0, 0), 0, 4, 8)
		bx.border_width_left = 2 if on else 0
		b.add_theme_stylebox_override("normal", bx)

func _open(id: String) -> void:
	var e := entry(id)
	if e.is_empty(): return
	current = id
	_mark()
	if _buttons.has(id): _list_scroll.ensure_control_visible.call_deferred(_buttons[id])
	for c in _article.get_children(): c.queue_free()
	var cats := {}
	for cat in data().cats: cats[cat.k] = cat.n
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	_article.add_child(top)
	if str(e.get("por", "")) != "":
		var who: String = e.por
		top.add_child(UIKit.Portrait.new(who, UIKit.char_name(who, "Menon"), 84))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	top.add_child(tv)
	tv.add_child(UIKit.label(str(cats.get(e.cat, "")).to_upper(), 13, UIKit.TERRA, UIKit.bold_font))
	var t := UIKit.title(e.t, 34, UIKit.CREAM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(t)
	if str(e.sub) != "":
		var s := UIKit.rich(17)
		s.add_theme_font_size_override("italics_font_size", 17)
		s.text = "[i][color=#eabd45]%s[/color][/i]" % e.sub
		tv.add_child(s)
	var body := UIKit.rich(18)
	body.add_theme_font_size_override("italics_font_size", 18)
	body.add_theme_constant_override("line_separation", 3)
	body.text = e.b
	_article.add_child(body)
	if str(e.h) != "": _article.add_child(_boxed("What really happened", e.h, Color("#7da0b8")))
	if str(e.a) != "": _article.add_child(_boxed("In this story", e.a, UIKit.TERRA))
	for m: Dictionary in e.get("more", []): if m.k in told: _article.add_child(_boxed("What you've been told", m.a, UIKit.TERRA))
	if str(e.pl) != "": _article.add_child(_boxed("", e.pl, UIKit.GOLD))
	var rel := []
	for r in e.rel:
		var re := entry(r)
		if not re.is_empty(): rel.append("[url=%s]%s[/url]" % [r, re.t])
	if rel.size():
		var rl := UIKit.rich(17)
		rl.mouse_filter = Control.MOUSE_FILTER_STOP
		rl.meta_underlined = true
		rl.add_theme_color_override("default_color", UIKit.MUTED)
		rl.text = "Read on:  [color=#eabd45]%s[/color]" % "    ".join(rel)
		rl.meta_clicked.connect(func(m): Audio.sfx("click", Vector3.INF, -6.0); _open(str(m)))
		_article.add_child(rl)
	var pad := Control.new()
	pad.custom_minimum_size.y = 30
	_article.add_child(pad)
	_art_scroll.scroll_vertical = 0

func _boxed(head: String, text: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UIKit.box(Color(col, 0.08), Color(col, 0.0), 0, 4, 14)
	st.border_width_left = 3
	st.border_color = col
	p.add_theme_stylebox_override("panel", st)
	var r := UIKit.rich(17)
	r.add_theme_font_size_override("italics_font_size", 17)
	r.text = ("[b][color=#%s]%s[/color][/b]\n" % [col.to_html(false), head] if head != "" else "") + text
	p.add_child(r)
	return p
