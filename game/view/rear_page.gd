class_name RearPage
extends MenScreen
## The battle can't be won and the army is going. Somebody has to stay behind: three of your companies, or the marshal's men.
## Their captains' faces, what will probably become of them, and what the whole thing costs.

var pg := {}
var sel := -1
var _go: Button
var _btns: Array[Button] = []

## the company's uid or "wing", or "" when he thinks better of it
func ask(b: Battle) -> String:
	pg = Retreat.page(b)
	var narrow := _narrow()
	var box := _page("Who holds the rear?", 1240.0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	top.add_child(medal(pg.who, 64 if narrow else 84))
	var price := VBoxContainer.new()
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.add_theme_constant_override("separation", 1)
	top.add_child(price)
	for i in pg.price.size(): price.add_child(text(pg.price[i], 20 if i == 0 else 17, UIKit.GOLD if i == 0 else UIKit.CREAM))
	var g := GridContainer.new()
	g.columns = 1 if narrow else maxi(1, pg.cards.size())
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	box.add_child(g)
	_btns.clear()
	for i in pg.cards.size(): _card(g, b, i)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	(_panel.get_child(-1) as VBoxContainer).add_child(row)
	var no := UIKit.button("Not yet", func() -> void: picked.emit(-1), 20)
	no.custom_minimum_size = Vector2(150, 50)
	row.add_child(no)
	_go = UIKit.main_button("", func() -> void: _sound(), 20)
	_go.custom_minimum_size = Vector2(300, 50)
	row.add_child(_go)
	_mark()
	_fit()
	var i: int = await picked
	return pg.cards[i].k if i >= 0 else ""

func _sound() -> void:
	if sel >= 0: Audio.sfx("order"); picked.emit(sel)

func _card(g: GridContainer, b: Battle, i: int) -> void:
	var narrow := _narrow()
	var c: Dictionary = pg.cards[i]
	var bt := Button.new()
	bt.focus_mode = Control.FOCUS_NONE
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bt.disabled = not c.ok
	bt.set_meta("k", c.k)
	bt.pressed.connect(func() -> void: pick(i))
	g.add_child(bt)
	_btns.append(bt)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 12)
	bt.add_child(m)
	var inner: BoxContainer = HBoxContainer.new() if narrow else VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10 if narrow else 5)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(inner)
	var u: Unit = null
	for x in b.units: if x.id == int(c.id): u = x
	var r: Dictionary = u.rec if u and u.rec is Dictionary else {}
	var por := medal(Company.face(r) if r.get("cap") is Dictionary else str(pg.who), 64 if narrow else 112, r.get("wr", []).size())
	if not narrow: por.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not c.ok: por.modulate = Color(0.6, 0.58, 0.56)
	inner.add_child(por)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(vb)
	var name_ := text(c.name if c.k == "wing" else c.cap if c.cap != "" else c.name, 20, UIKit.GOLD if c.ok else UIKit.MUTED)
	name_.add_theme_font_override("font", UIKit.title_font)
	var rows: Array[Label] = [name_]
	if c.k != "wing": rows.append(text("%s, level %d, %s" % [c.name, int(r.get("lvl", 1)), "at full strength" if u.hp >= u.maxhp else "%d in 100 left" % ceili(100.0 * u.hp / u.maxhp)] if u.hp > 0 else "%s, broken today" % c.name, 16, UIKit.MUTED))
	for l in rows: vb.add_child(l)
	if c.odds.size():
		var bar := Odds.new(c.odds)
		vb.add_child(bar)
		for x: Array in [[c.odds.dead, "they die there", Odds.COLS[0]], [c.odds.captured, "they're captured", Odds.COLS[1]], [c.odds.waiting, "they reach the hills", Odds.COLS[2]]]:
			var l := text("%d in 100  %s" % [x[0], x[1]], 16, (x[2] as Color).lightened(0.45))
			rows.append(l)
			vb.add_child(l)
		var l := text(c.why, 16, UIKit.CREAM)
		rows.append(l)
		vb.add_child(l)
	else:
		var l := text(c.d, 17, UIKit.CREAM if c.ok else Color("#f08a78"))
		rows.append(l)
		vb.add_child(l)
	for l in rows:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not narrow: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt.custom_minimum_size = Vector2((_w - 40.0 - 12.0 * (g.columns - 1)) / g.columns, 0)
	_cards.append([bt, m])

func pick(i: int) -> void:
	if i < 0 or i >= pg.cards.size() or not pg.cards[i].ok: return
	Audio.sfx("click", Vector3.INF, -6.0)
	sel = i
	_mark()

func _mark() -> void:
	for i in _btns.size():
		var on := i == sel
		for s: String in ["normal", "hover", "pressed", "disabled"]:
			_btns[i].add_theme_stylebox_override(s, UIKit.box(Color("#4a2f1a") if on else Color("#33231a") if s == "hover" else Color(UIKit.GLAZE2, 0.95), UIKit.GOLD if on or s == "hover" else Color(UIKit.TERRA, 0.7 if s != "disabled" else 0.3), 2 if on else 1, 10, 12))
	_go.disabled = sel < 0
	_go.text = "Pick who stays" if sel < 0 else "Sound the retreat"

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo() or _go == null: return
	var c := (e as InputEventKey).keycode
	get_viewport().set_input_as_handled()
	match c:
		KEY_ESCAPE: picked.emit(-1)
		KEY_ENTER, KEY_KP_ENTER: _sound()
		KEY_LEFT, KEY_RIGHT:
			for n in range(1, pg.cards.size() + 1):
				var i := posmod((sel if sel >= 0 else -1 if c == KEY_RIGHT else 0) + (n if c == KEY_RIGHT else -n), pg.cards.size())
				if pg.cards[i].ok: pick(i); break
		_:
			if c >= KEY_1 and c <= KEY_9: pick(c - KEY_1)

## the three ends it can come to, as one bar
class Odds extends Control:
	const COLS := [Color("#8e3a30"), Color("#c08a3a"), Color("#6f9a58")]
	var o := {}
	func _init(odds: Dictionary) -> void:
		o = odds
		custom_minimum_size.y = 12
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 0.0
		for i in 3:
			var w: float = size.x * float(o[["dead", "captured", "waiting"][i]]) / 100.0
			draw_rect(Rect2(x, 2, w - 2, size.y - 4), COLS[i])
			x += w
