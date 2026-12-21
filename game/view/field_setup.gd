class_name FieldSetup
extends Control
## A single battle's setup: the ground, the powers, the hour, the enemy your scouts have counted, and the
## army you buy to meet him. The field itself is behind the panel, with both armies standing on it.

signal begin(cfg: Dictionary)
signal back
signal ground(cfg: Dictionary)   ## the field, end, hour or weather changed: the view behind is built again
signal armies(cfg: Dictionary)   ## someone's army changed: the companies behind change with it

var cfg := {}
var page := 0                    ## 0 the ground and the enemy, 1 your army
var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _head: HBoxContainer

static func fresh() -> Dictionary:
	var c := {"field": "halycus", "end": 0, "pfac": "mac", "foe": "rom", "purse": 1000, "tod": "day", "wx": "clear", "diff": 1.0, "seed": randi() % 1000000 + 1}
	c.army = FieldBattle.buy(c.pfac, c.purse, c.seed + 1)
	return c

func _init(c: Dictionary, p := 0) -> void:
	cfg = c
	page = p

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
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 8)
	vb.add_child(_head)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 9)
	_scroll.add_child(_body)
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()

func _narrow() -> bool: return get_viewport_rect().size.x < 700

func _layout() -> void:
	var vs := get_viewport_rect().size
	var w := minf(860.0, vs.x - 24)
	if vs.x > 1200: w = minf(w, vs.x * 0.54)
	_panel.size = Vector2(w, vs.y - 40)
	_panel.position = Vector2(20 if vs.x > 1200 else (vs.x - w) / 2, 20)

func _gold_button(text: String, cb: Callable) -> Button:
	var b := UIKit.button(text, cb, 18 if _narrow() else 21)
	b.custom_minimum_size = Vector2(110 if _narrow() else 170, 48)
	b.add_theme_color_override("font_color", UIKit.GOLD)
	b.add_theme_stylebox_override("normal", UIKit.box(Color(UIKit.GLAZE2, 0.95), UIKit.GOLD, 2, 10, 10))
	return b

func _row(label: String, items: Array, is_on: Callable, pick: Callable) -> void:
	_body.add_child(UIKit.title(label, 18, UIKit.CREAM))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 7)
	_body.add_child(row)
	for it: Array in items:
		var on: bool = is_on.call(it[0])
		var b := UIKit.button(it[1], func(): Audio.sfx("click"); pick.call(it[0]), 15)
		b.custom_minimum_size = Vector2(76 if _narrow() else 96, 38)
		if on:
			b.add_theme_color_override("font_color", UIKit.GOLD)
			b.add_theme_stylebox_override("normal", UIKit.box(Color("#3a2c12"), UIKit.GOLD, 2, 8, 10))
		row.add_child(b)

func _set_ground(k: String, v: Variant) -> void:
	if cfg[k] == v: return
	cfg[k] = v
	ground.emit(cfg)

func _set_side(k: String, v: Variant) -> void:
	if k == "pfac" and v == cfg.foe: cfg.foe = cfg.pfac
	elif k == "foe" and v == cfg.pfac: cfg.pfac = cfg.foe
	cfg[k] = v
	cfg.army = FieldBattle.buy(cfg.pfac, cfg.purse, cfg.seed + 1)
	refresh()
	armies.emit(cfg)

func refresh() -> void:
	for c in _body.get_children(): c.queue_free()
	for c in _head.get_children(): c.queue_free()
	_scroll.scroll_vertical = 0
	var t := UIKit.title("A single battle" if page == 0 else "Your army", 24 if _narrow() else 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(t)
	_head.add_child(UIKit.button("Back", func(): Audio.sfx("click"); _back(), 17))
	if page == 0:
		_head.add_child(_gold_button("Your army", func(): Audio.sfx("order"); page = 1; refresh()))
		_ground_page()
	else:
		var go := _gold_button("To battle", func(): Audio.sfx("order"); begin.emit(cfg))
		go.disabled = cfg.army.is_empty()
		_head.add_child(go)
		_army_page()

func _back() -> void:
	if page == 1: page = 0; refresh()
	else: back.emit()

func _powers() -> Array: return War.POWERS.map(func(k: String) -> Array: return [k, War.FAC[k].n])

func _ground_page() -> void:
	var F: Dictionary = FieldBattle.FIELDS[cfg.field]
	_row("The ground", FieldBattle.FIELDS.keys().map(func(k: String) -> Array: return [k, FieldBattle.FIELDS[k].n]), func(k: String) -> bool: return cfg.field == k, func(k: String): _set_ground("field", k))
	_body.add_child(MenScreen.text(F.d, 16, UIKit.MUTED))
	_row("Your end of it", [[0, F.ends[0]], [1, F.ends[1]]], func(k: int) -> bool: return int(cfg.end) == k, func(k: int): _set_ground("end", k))
	_row("You lead", _powers(), func(k: String) -> bool: return cfg.pfac == k, func(k: String): _set_side("pfac", k))
	_row("Against", _powers(), func(k: String) -> bool: return cfg.foe == k, func(k: String): _set_side("foe", k))
	_row("The hour", FieldBattle.HOURS, func(k: String) -> bool: return cfg.tod == k, func(k: String): _set_ground("tod", k))
	_row("The sky", FieldBattle.SKIES, func(k: String) -> bool: return cfg.wx == k, func(k: String): _set_ground("wx", k))
	_row("The armies", FieldBattle.PURSES.map(func(p: Array) -> Array: return [p[0], "%s, %s dr" % [p[1], War.dr(p[0])]]), func(k: int) -> bool: return int(cfg.purse) == k, func(k: int): _set_side("purse", k))
	_row("Difficulty", [[0.8, "Recruit"], [1.0, "Veteran"], [1.25, "Companion"]], func(k: float) -> bool: return is_equal_approx(float(cfg.diff), k), func(k: float): _set_side("diff", k))

## what the scouts say about the enemy
func _scouts() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.95), Color(DB.fac(cfg.foe).css), 1, 10, 12))
	_body.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	p.add_child(hb)
	var k := FieldBattle.boss_of(cfg.foe)
	hb.add_child(MenScreen.medal(k, 56 if _narrow() else 72))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	vb.add_child(MenScreen.text("%s, %s" % [DB.boss(k).n, DB.boss(k).title], 15, UIKit.GOLD))
	var foes := FieldBattle.foe_army(cfg)
	vb.add_child(MenScreen.text("The scouts count %s." % FieldBattle.count_up(foes), 17))
	vb.add_child(MenScreen.text("He's drawn up and he means to wait for you." if FieldBattle.waits(cfg) else "He's getting ready to come at you.", 16, UIKit.MUTED))
	vb.add_child(MenScreen.text("About a third of them will hang back as a second line.", 14, UIKit.MUTED))
	var ab := UIKit.button("Face a different army", func(): Audio.sfx("click"); cfg.seed = randi() % 1000000 + 1; refresh(); armies.emit(cfg), 14)
	ab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(ab)

func _change(fn: Callable) -> void:
	Audio.sfx("click")
	fn.call()
	var y := _scroll.scroll_vertical
	refresh()
	armies.emit(cfg)
	await get_tree().process_frame
	_scroll.scroll_vertical = y

func _army_page() -> void:
	_scouts()
	var army: Array = cfg.army
	var left := int(cfg.purse) - FieldBattle.total(army)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_body.add_child(hb)
	var m := UIKit.title("%s drachmae left" % War.dr(left), 20, UIKit.GOLD)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(m)
	hb.add_child(UIKit.button("Pick for me", func(): _change(func(): cfg.army = FieldBattle.buy(cfg.pfac, cfg.purse, randi())), 14))
	hb.add_child(UIKit.button("Clear", func(): _change(func(): cfg.army = []), 14))
	# the companies you have: press one to make it veteran or send it home
	var have := GridContainer.new()
	have.columns = 1 if _panel.size.x < 560 else 2
	have.add_theme_constant_override("h_separation", 8)
	have.add_theme_constant_override("v_separation", 6)
	_body.add_child(have)
	for i in army.size():
		var a: Array = army[i]
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.92), Color(UIKit.GOLD, 0.7 if a[1] else 0.25), 1, 8, 7))
		have.add_child(p)
		var r := HBoxContainer.new()
		p.add_child(r)
		var l := UIKit.label(DB.unit(a[0]).n, 16)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		r.add_child(l)
		var up := FieldBattle.cost(a[0], true) - FieldBattle.cost(a[0])
		var vb := UIKit.button("Veteran" if a[1] else "Veteran +%s" % War.dr(up), func(): _change(func(): a[1] = not a[1]), 13)
		if a[1]: vb.add_theme_color_override("font_color", UIKit.GOLD)
		vb.disabled = not a[1] and up > left
		vb.tooltip_text = "Two levels higher. Press again to take it back."
		r.add_child(vb)
		r.add_child(UIKit.button("×", func(): _change(func(): army.remove_at(i)), 15))
	if army.is_empty(): _body.add_child(MenScreen.text("Nobody yet. Your general won't win this alone.", 16, UIKit.MUTED))
	_body.add_child(UIKit.title("Hire", 18, UIKit.CREAM))
	if army.size() >= FieldBattle.MAX: _body.add_child(MenScreen.text("Twelve companies is all one man can give orders to.", 15, UIKit.MUTED))
	var g := GridContainer.new()
	g.columns = have.columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_body.add_child(g)
	for t: String in FieldBattle.kinds(cfg.pfac):
		var d := DB.unit(t)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.8), Color(UIKit.TERRA, 0.5), 1, 8, 9))
		g.add_child(p)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		p.add_child(vb)
		var r := HBoxContainer.new()
		vb.add_child(r)
		var l := UIKit.title(d.n, 17, UIKit.CREAM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		r.add_child(l)
		var c := FieldBattle.cost(t)
		var hire := UIKit.button("%s dr" % War.dr(c), func(): _change(func(): army.append([t, false])), 14)
		hire.disabled = c > left or army.size() >= FieldBattle.MAX
		if not hire.disabled: hire.add_theme_color_override("font_color", UIKit.GOLD)
		r.add_child(hire)
		vb.add_child(MenScreen.text("%s. Strength %d, attack %d, defence %d, move %d%s." % [CampScreen.CLS_ICON.get(d.cls, d.cls), d.hp, d.atk, d.def, int(d.mv) / 2, ", range %d" % d.r[1] if int(d.r[1]) > 1 else ""], 14, UIKit.MUTED))
		vb.add_child(MenScreen.text(_beats(d.cls), 14, UIKit.GREEN))

## what a kind of company is good against, from the same table the forecast uses
static func _beats(cls: String) -> String:
	var k: Dictionary = DB.data().counters.get(cls, {})
	var good := []
	for c: String in k: if float(k[c]) >= 1.2: good.append("engines" if c == "siege" else str(CampScreen.CLS_ICON.get(c, c)).to_lower())
	return "" if good.is_empty() else "Good against %s." % " and ".join(good.slice(0, 2)) if good.size() < 3 else "Good against %s, %s and %s." % [good[0], good[1], good[2]]
