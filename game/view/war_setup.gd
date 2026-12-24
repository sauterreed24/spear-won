class_name WarSetup
extends Control
## The War for Sicily setup (src/65-war.js openWarSetup): pick the power you play, the one you fight,
## the size of the island and the difficulty, over a live map of Sicily.

signal begin(cfg: Dictionary)
signal back
signal resized_island(isle: String)   ## the island size changed: the map behind is drawn again

const DIFFS := [["Recruit", 0.8, "The enemy hits softer and earns less."], ["Veteran", 1.0, "The war as intended."], ["Companion", 1.25, "The enemy hits harder and raises veterans."]]
const SIZES := [["s", "Small", "8 towns"], ["m", "Medium", "11 towns"], ["l", "Large", "15 towns"]]

var pfac := "mac"
var foe := "car"
var isle := "m"
var diff := 1.0
var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.93), Color(UIKit.TERRA, 0.7), 1, 14, 18))
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UIKit.title("War for Sicily", 36)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UIKit.button("Back", func(): back.emit(), 17))
	var go := UIKit.button("Begin the war", func(): Audio.sfx("order"); begin.emit({"pfac": pfac, "foe": foe, "size": isle, "diff": diff}), 22)
	go.custom_minimum_size = Vector2(190, 50)
	go.add_theme_color_override("font_color", UIKit.GOLD)
	go.add_theme_stylebox_override("normal", UIKit.box(Color(UIKit.GLAZE2, 0.95), UIKit.GOLD, 2, 10, 10))
	head.add_child(go)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()

func _layout() -> void:
	var vs := get_viewport_rect().size
	var w := minf(1000.0, vs.x - 24)
	if vs.x > 1200: w = minf(w, vs.x * 0.62)
	_panel.size = Vector2(w, vs.y - 40)
	_panel.position = Vector2(20 if vs.x > 1200 else (vs.x - w) / 2, 20)

func _seg(row: HBoxContainer, text: String, on: bool, cb: Callable, col := UIKit.CREAM) -> Button:
	var b := UIKit.button(text, func(): Audio.sfx("click"); cb.call(); refresh(), 16)
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(120, 40)
	b.add_theme_color_override("font_color", UIKit.GOLD if on else col)
	if on: b.add_theme_stylebox_override("normal", UIKit.box(Color("#3a2c12"), UIKit.GOLD, 2, 8, 10))
	row.add_child(b)
	return b

func _heading(text: String) -> void:
	_body.add_child(UIKit.title(text, 20, UIKit.CREAM))

func refresh() -> void:
	if foe == pfac:
		for k in War.POWERS:
			if k != pfac: foe = k; break
	for c in _body.get_children(): c.queue_free()
	var intro := UIKit.label(_intro(), 16, UIKit.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(intro)
	_heading("Play as")
	var me := HBoxContainer.new()
	me.add_theme_constant_override("separation", 8)
	_body.add_child(me)
	for k in War.POWERS:
		_seg(me, War.FAC[k].n, k == pfac, func(): pfac = k, Color(DB.fac(k).css).lightened(0.3))
	_body.add_child(_card(pfac, true))
	_heading("Choose your enemy")
	var grid := GridContainer.new()
	grid.columns = 3 if _panel.size.x > 820 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	for k in War.POWERS:
		if k == pfac: continue
		grid.add_child(_card(k, false))
	_heading("Island size")
	var sz := HBoxContainer.new()
	sz.add_theme_constant_override("separation", 8)
	_body.add_child(sz)
	for s in SIZES:
		_seg(sz, "%s · %s" % [s[1], s[2]], s[0] == isle, func(): _set_isle(s[0]))
	_heading("Difficulty")
	var df := HBoxContainer.new()
	df.add_theme_constant_override("separation", 8)
	_body.add_child(df)
	for d in DIFFS:
		var b := _seg(df, d[0], is_equal_approx(float(d[1]), diff), func(): diff = d[1])
		b.tooltip_text = d[2]

func _set_isle(k: String) -> void:
	if k == isle: return
	isle = k
	resized_island.emit(isle)

func _intro() -> String:
	var lead: String = War.LEAD[pfac]
	var who: String = "the officer you named" if lead == "" else DB.boss(lead).n
	var here := "You land with six companies, led by %s." % who
	if War.SEAT.has(pfac): here = "You hold %s%s, led by %s." % [War.SEAT[pfac], "" if War.SEAT[pfac] == War.FAC[pfac].n else " for " + War.FAC[pfac].n, who]
	return here + " To win, take the enemy capital, hold three quarters of the towns for three turns, or wipe out the enemy army when their treasury is too empty to raise another. Towns pay drachmae every turn and every company draws wages. Your general can found new cities on open ground and send envoys to the free towns."

## a power's card: motto and seat, what it does well in green and badly in red
func _card(k: String, mine: bool) -> Control:
	var F: Dictionary = War.FAC[k]
	var col := Color(DB.fac(k).css)
	var picked := not mine and k == foe
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color("#3a2c12") if picked else Color(UIKit.GLAZE2, 0.92), UIKit.GOLD if picked else Color(col, 0.6), 2 if picked else 1, 10, 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var t := UIKit.title(F.n, 22, col.lightened(0.25))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	hb.add_child(UIKit.label("%s · %s" % [F.motto, War.SEAT.get(k, "No city")], 15, UIKit.MUTED))
	var r := UIKit.rich(15)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := []
	for x in F.plus: lines.append("[color=#8fcf6a]+[/color] " + x)
	for x in F.minus: lines.append("[color=#e0475a]-[/color] " + x)
	if mine: lines.append("[color=#bfae92]%s[/color]" % F.hist)
	r.text = "\n".join(lines)
	vb.add_child(r)
	if not mine:
		var b := UIKit.button("Fighting %s" % F.n if picked else "Fight %s" % F.n, func(): Audio.sfx("click"); foe = k; refresh(), 15)
		if picked: b.add_theme_color_override("font_color", UIKit.GOLD)
		vb.add_child(b)
	return p
