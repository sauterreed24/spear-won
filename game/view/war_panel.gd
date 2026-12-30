class_name WarPanel
extends Control
## War mode's hand on the treasury, laid over the live map: the treasury bar under the top bar, and one
## side panel at a time for a town (its gift, build, raise, buy supplies, send envoys), the list of towns, the
## man you're fighting, or your general's skills. Every order goes through the War rules, then the battle view plays what happened.

var view: BattleView
var w: War
var bar: PanelContainer
var _gold: RichTextLabel
var _towns_btn: Button               ## how many towns are yours, his and free. Pressed, it lists them
var _counts: RichTextLabel
var _him_btn: Button                 ## his face: what you know of him, a spy, a word about peace
var _gen_btn: Button
var side: PanelContainer
var _line: HBoxContainer
var _flow: HFlowContainer            ## the same things on a phone, on as many lines as it takes
var _snug := 0                       ## how much has been left out to keep the top on one line
var _ask := ""                       ## the row that has been pressed once and wants to be pressed again
var _asked := -1                     ## the price, while that row is being drawn
var _shown: Unit = null              ## whose card was up when the page was opened
var _body: VBoxContainer
var _scroll: ScrollContainer
var _head: Label
var _sub: Label
var page := ""          ## "" | town | list | him | general
var town_i := -1
var tab := "build"

func _init(v: BattleView) -> void:
	view = v
	w = v.b.scenario as War

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.86), Color(UIKit.GOLD, 0.5), 1, 10, 8))
	add_child(bar)
	_line = HBoxContainer.new()
	_line.add_theme_constant_override("separation", 14)
	bar.add_child(_line)
	_flow = HFlowContainer.new()
	_flow.add_theme_constant_override("h_separation", 14)
	_flow.add_theme_constant_override("v_separation", 4)
	_flow.visible = false
	bar.add_child(_flow)
	var hb := _line
	_gold = UIKit.rich(18)
	_gold.fit_content = true
	_gold.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(_gold)
	_gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_towns_btn = UIKit.button("", func() -> void: Audio.sfx("click"); _toggle("list"), 16)
	hb.add_child(_towns_btn)
	_counts = UIKit.rich(17)
	_counts.autowrap_mode = TextServer.AUTOWRAP_OFF
	_counts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_counts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_counts.offset_left = 10
	_towns_btn.add_child(_counts)
	_him_btn = UIKit.button("", func() -> void: Audio.sfx("click"); _toggle("him"), 16)
	_him_btn.custom_minimum_size = Vector2(46, 38)
	var face := UIKit.Portrait.new(War.FAC[w.state.foe].boss, him(), 34)
	face.position = Vector2(6, 2)
	face.size = Vector2(34, 34)
	_him_btn.add_child(face)
	hb.add_child(_him_btn)
	_gen_btn = UIKit.button("General", func(): Audio.sfx("click"); _toggle("general"), 16)
	hb.add_child(_gen_btn)
	side = PanelContainer.new()
	side.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.92), Color(UIKit.TERRA, 0.5), 1, 10, 14))
	side.visible = false
	# over whatever the field has pinned to the glass, and turning the wheel on it never reaches the map
	side.z_index = 5
	for x: Control in [bar, side]: x.mouse_force_pass_scroll_events = false
	add_child(side)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	side.add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	top.add_child(tv)
	_head = UIKit.title("", 26)
	_head.clip_text = true
	tv.add_child(_head)
	_sub = UIKit.label("", 15, UIKit.MUTED)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_sub)
	var x := UIKit.button("Close", func(): close(), 15)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(x)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_scroll.add_child(_body)
	get_viewport().size_changed.connect(_layout)
	refresh()

func _process(_d: float) -> void:
	if _stale and not view.pressing: refresh()
	_layout()

var _stale := false                  ## something changed while a button was held down

func _layout() -> void:
	var vs := get_viewport_rect().size
	var pad := 10.0
	var th := pad
	if view.hud: th = view.hud.top.position.y + view.hud.top.size.y + pad
	# beside the turn and the aim where there is room, under them where there isn't
	var beside := false
	if view.hud:
		view.hud.slim(true)
		var free: float = view.hud.tools.position.x - (view.hud.top.position.x + view.hud.top.size.x) - pad * 2
		beside = bar.size.x > 0.0 and bar.size.x <= free
		view.hud.roll_shown = not is_open()
		if beside: th = view.hud.top.position.y
		if beside: bar.position = Vector2(view.hud.top.position.x + view.hud.top.size.x + pad, th)
		else: bar.position = Vector2(pad, th)
	# one line on a wide screen, and as many as it takes on a phone
	var phone := vs.x < 760.0
	if phone != _flow.visible:
		var from: Container = _line if phone else _flow
		for ch: Node in from.get_children(): ch.reparent(_flow if phone else _line)
		_line.visible = not phone
		_flow.visible = phone
	if phone: _flow.custom_minimum_size.x = vs.x - pad * 2 - 16
	else: _fit(vs.x)
	bar.size = Vector2.ZERO
	if view.hud:
		var end := bar.position.x + bar.size.x if beside else 0.0
		if absf(end - view.hud.war_end) >= 0.5:
			view.hud.war_end = end
			view.hud._place_army(vs)       # the bar of will hangs beside or under it, in the same picture
	if view.hud and not beside: view.hud.roll_top = bar.position.y + bar.size.y + pad
	elif view.hud: view.hud.roll_top = maxf(bar.position.y + bar.size.y, view.hud.top.position.y + view.hud.top.size.y) + pad
	var sw := minf(440.0, vs.x - pad * 2)
	var y := th + bar.size.y + pad
	_one_thing()
	# on the left, so End turn stays in reach on the right
	side.position = Vector2(pad, y)
	# as tall as what's in it, up to the foot of the screen
	side.size = Vector2(sw, clampf(_body.get_combined_minimum_size().y + _scroll.global_position.y - side.global_position.y + 16.0, 200.0, maxf(200.0, vs.y - y - pad)))

## words are left out of the top line until it fits beside the turn, with room for the bar of will and the switches: first
## "a turn", then the word Towns, and last what stands beside the turn (the pointer still finds it there)
func _fit(wide: float) -> void:
	if view.hud == null: return
	var h := view.hud
	var most := 0
	for n in 4:
		most = n
		if h.turn_l.get_combined_minimum_size().x + (0.0 if n == 3 or h.obj_l.text == "" else h.obj_l.get_combined_minimum_size().x + 14.0) + 24.0 + _wide(n) + ArmyBar.SLIM + 24.0 + h.tools.size.x + 56.0 <= wide: break
	h.obj_l.visible = most < 3 and h.obj_l.text != ""
	if most == _snug: return
	_snug = most
	_top_words()

## how wide the line is with this much left out
func _wide(n: int) -> float:
	var f := UIKit.body_font
	var len := func(t: String, px: int) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return len.call(_chest(n, false), 18) + 6.0 + len.call(_held(n, false), 17) + 28.0 + 46.0 + _gen_btn.get_combined_minimum_size().x + 14.0 * 3 + 18.0

func _chest(n: int, dressed := true) -> String:
	var net := w.net_income("A")
	var a := War.dr(w.gold("A"))
	var z := "%s%s%s" % ["+" if net >= 0 else "", War.dr(net), " a turn" if n < 1 else ""]
	return "[color=#eabd45][b]%s[/b][/color] dr.   [color=%s]%s[/color]" % [a, "#8fcf6a" if net >= 0 else "#e0475a", z] if dressed else "%s dr.   %s" % [a, z]

func _held(n: int, dressed := true) -> String:
	var t := "Towns  " if n < 2 else ""
	return t + ("[color=#eabd45][b]%d[/b][/color]  [color=#%s][b]%d[/b][/color]  [color=#bfae92]%d[/color]" % [w.held("A"), _foe_col().to_html(false), w.held("B"), w.held("N")] if dressed else "%d  %d  %d" % [w.held("A"), w.held("B"), w.held("N")])

func _top_words() -> void:
	_gold.text = _chest(_snug)
	_gold.custom_minimum_size.x = ceilf(UIKit.body_font.get_string_size(_chest(_snug, false), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x) + 6.0
	_counts.text = _held(_snug)
	_towns_btn.custom_minimum_size = Vector2(ceilf(UIKit.body_font.get_string_size(_held(_snug, false), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x) + 28, 38)

## a page and a company's card would lie on each other at the left of the screen, so there is only ever one of them. The
## card waits while a page is open, and picking out another company puts the page away
func _one_thing() -> void:
	if view.hud == null or not is_open(): return
	var u: Unit = view.sel if view.sel else view.info_unit
	if u != null and u != _shown and hall == null: close(); return
	_shown = u
	view.hud.card.visible = false

## the side panel is open
func is_open() -> bool: return side.visible or hall != null

func close() -> void:
	page = ""
	_ask = ""
	side.visible = false
	var u: Unit = view.sel if view.sel else view.info_unit
	if view.hud and u and u.alive(): view.hud.card.visible = true
	if hall: hall.queue_free(); hall = null; view.hud.ord.visible = true

func _toggle(p: String) -> void:
	if page == p and is_open(): close(); return
	page = p
	_ask = ""
	_shown = view.sel if view.sel else view.info_unit
	refresh()

func open_town(t: Dictionary) -> void:
	if t.is_empty(): return
	page = "town"
	_ask = ""
	_shown = view.sel if view.sel else view.info_unit
	if town_i != War._i(t.i): tab = "build" if t.side == "A" else "info"
	town_i = War._i(t.i)
	refresh()
	_visit(t)

## the camera settles on the town, in the open part of the screen beside the panel
func _visit(t: Dictionary) -> void:
	var rig := view.rig
	var p := view.field.cell_pos(w.cell(t))
	var vs := get_viewport_rect().size
	var far := clampf(rig._goal_dist, 30.0, 52.0)
	if vs.x > 900.0:
		var wide := 2.0 * far * tan(deg_to_rad(rig.cam.fov) * 0.5) * vs.aspect()
		p -= Vector3(cos(rig._goal_yaw), 0, -sin(rig._goal_yaw)) * wide * (side.size.x * 0.5 / vs.x)
	rig.ease_k = 5.0
	rig.look_at_point(p, far)

# ------------------------------------------------------------------ drawing

var _drawn := ""                ## the page as it was last drawn
func refresh() -> void:
	if not is_inside_tree(): return
	_stale = view.pressing
	if _stale: return
	var inc := w.income_paid("A")
	var up := Battle.jround(w.upkeep("A"))
	_top_words()
	_gold.tooltip_text = "Your towns pay %s drachmae a turn. Your companies draw %s in wages. If the chest runs dry, every company loses morale." % [War.dr(inc), War.dr(up)]
	var foe: String = War.FAC[w.state.foe].n
	_towns_btn.tooltip_text = UIKit.tip("%d of the %d towns are yours, %s has %d and %d are free. Whoever has %d makes the other lose will every turn." % [w.held("A"), w.state.towns.size(), foe, w.held("B"), w.held("N"), w.need()])
	_him_btn.tooltip_text = UIKit.tip("%s. What you know about him, spies, and peace" % him() if not _caught() else "%s is your prisoner. What you know about his army, spies, and peace" % him())
	_gen_btn.text = "General" + (" (%d)" % view.b.sp if view.b.sp > 0 else "")
	if view.b.sp > 0: _gen_btn.add_theme_color_override("font_color", UIKit.GOLD)
	else: _gen_btn.remove_theme_color_override("font_color")
	if hall: hall.queue_free(); hall = null; view.hud.ord.visible = true
	side.visible = page != ""
	var now := "%s %d" % [page, town_i] if page != "" else ""
	# what was said about a company on the field isn't about this page. What an order given on it did is
	if now != "" and now != _drawn and view.aim_k == "": view.hud.say_hint("")
	_drawn = now
	if page == "": return
	for c in _body.get_children(): _body.remove_child(c); c.queue_free()
	match page:
		"town": _town()
		"list": _list()
		"him": _him()
		"general": _general()

func _note(text: String, col := UIKit.MUTED, size := 15) -> void:
	var l := UIKit.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)

func _rich(text: String, size := 15) -> RichTextLabel:
	var r := UIKit.rich(size)
	r.fit_content = true
	r.text = text
	_body.add_child(r)
	return r

func _tabs(list: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_body.add_child(hb)
	for t in list:
		var b := UIKit.button(t[1], func(): Audio.sfx("click"); tab = t[0]; refresh(), 16)
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(90, 36)
		if tab == t[0]: b.add_theme_color_override("font_color", UIKit.GOLD)
		hb.add_child(b)

## one thing you can order: what it is, how far it has come, what it does and what it costs. When it can't be had yet
## the row says why
func _row(title: String, price: String, desc: String, why: String, cb: Callable, icon := "", have := -1, most := 0, small := "") -> UIKit.PickRow:
	var ok := why == ""
	var done := why == "Complete"
	var row := UIKit.PickRow.new(false, ok)
	row.tooltip_text = UIKit.tip(desc)
	row.pressed.connect(cb)
	_body.add_child(row)
	if icon != "": row.hbox.add_child(UIKit.tile(icon, 42, UIKit.GOLD if done else UIKit.CREAM if ok else UIKit.MUTED))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.hbox.add_child(v)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(hb)
	var t := UIKit.title(title, 18, UIKit.CREAM if ok or done else Color("#cdbd9f"))
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	if small != "":
		t.clip_text = false
		t.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		t.size_flags_horizontal = Control.SIZE_FILL
		var s := UIKit.label(small, 14, UIKit.MUTED)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.clip_text = true
		hb.add_child(s)
	if have >= 0: hb.add_child(UIKit.Pips.new(have, most))
	if price != "": hb.add_child(UIKit.price(price, not why.ends_with(" short")))
	elif done: hb.add_child(UIKit.label("Finished", 15, UIKit.GOLD))
	if desc != "": v.add_child(MenScreen.text(desc, 15, UIKit.MUTED))
	if not ok and not done: v.add_child(MenScreen.text(why + ".", 15, Color("#e58a72")))
	if ok and _asked >= 0: v.add_child(MenScreen.text("Press again to pay. It leaves you %s." % War.dr(w.gold("A") - _asked), 15, UIKit.GOLD))
	_asked = -1
	return row

## small facts with an icon each, on one line
func _facts(list: Array) -> void:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 16)
	f.add_theme_constant_override("v_separation", 4)
	_body.add_child(f)
	for x: Array in list:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		hb.add_child(Icons.rect(x[0], 18, x[2]))
		hb.add_child(UIKit.label(x[1], 17, x[2]))
		f.add_child(hb)

func _town() -> void:
	var t: Dictionary = w.town_at(view.b.map.cells[town_i])
	if t.is_empty(): close(); return
	var bb := w.bld(t)
	var fac := w.fac_of(t.side)
	var col := UIKit.GOLD if t.side == "A" else Color(DB.fac(t.own).css).lightened(0.2)
	_head.text = t.name
	_head.add_theme_color_override("font_color", col)
	var size_n: String = War.BLD.hall.lv[clampi(War._i(bb.get("hall", 1)), 1, 3) - 1]
	var who: String = "free city" if t.side == "N" else War.FAC[fac].n
	var kind := "Capital of %s" % War.FAC[fac].n if t.cap else "%s, %s" % [size_n, who] if t.side != "N" else "A free %s" % ("city" if t.seat else "town")
	_sub.text = kind
	var bits := []
	if t.side != "N": bits.append(["coins", "%s a turn%s" % [War.dr(w.town_income(t)), "" if t.side == "A" else " to him"], UIKit.GOLD if t.side == "A" else UIKit.CREAM])
	if t.side != "A": bits.append(["coins", "Would pay you %s a turn" % War.dr(w.would_pay(t, "A")), UIKit.GOLD])
	var wl := War._i(bb.get("walls", 0))
	bits.append(["wall", "Walls, level %d" % wl if wl else "No walls", UIKit.CREAM if wl else UIKit.MUTED])
	if not t.siege.is_empty(): bits.append(["fire", "Besieged by %s, %d turn%s left" % [War.FAC[w.fac_of(t.siege.side)].n, War._i(t.siege.left), "s" if War._i(t.siege.left) > 1 else ""], UIKit.RED])
	_gift(t)
	_facts(bits)
	if Fall.about(w, t) != "": _note(Fall.about(w, t), Color("#ffb070") if Fall.burnt(w, t) else UIKit.GOLD if Fall.friend(t, "A") else UIKit.CREAM)
	if t.side == "A" and War._i(t.unrest) > 0: _note(unrest_words(t), Color("#ffb070") if not _quiet(t) else UIKit.MUTED)
	if Fall.friend(t, "A"): return
	if t.side == "N":
		_free_town(t)
		return
	if t.side == "B":
		_note("Held by %s. Take it by marching a company in. If it has walls they can sit it out, a turn for each level and one more for a capital, or a company on foot can go over the walls that day and lose men doing it. Stone-throwers nearby help with both." % War.FAC[fac].n)
		var built := []
		for k in bb:
			if War.BLD.has(k) and War._i(bb[k]) > 0 and k != "hall": built.append("%s %d" % [w.bld_name(k, fac), War._i(bb[k])])
		if built.size(): _note("Scouts report: " + ", ".join(built) + ".")
		if t in Gifts.gates(w, "A"):
			_row("Buy the gate", War.dr(Gifts.GATE_COST), "A man in Thermae knows a man in %s. The town is yours in the morning. It works once." % t.name, _short(Gifts.GATE_COST), _twice("gate", Gifts.GATE_COST, func() -> void:
				view.war_do(func() -> void: Gifts.buy_gate(w, "A", t), "envoys")), "bribe")
		return
	var tabs := [["build", "Build"], ["raise", "Raise"]]
	if War._i(bb.get("market", 0)) > 0: tabs.append(["agora", "Agora"])
	if tab == "info": tab = "build"
	_tabs(tabs)
	match tab:
		"build":
			_build_tab(t, bb, fac)
			_other(t)
		"raise": _raise_tab(t, bb, fac)
		"agora": _agora_tab(t)

## what the town gives whoever holds it, before anything else about it: its picture and a line. Dim while it sleeps
func _gift(t: Dictionary) -> void:
	var text := Gifts.line(t.name)
	if text == "": return
	var shut := Gifts.asleep(w, t) if t.side != "N" else ""
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color("#3a2712") if shut == "" else Color("#1c1411"), Color(UIKit.GOLD, 0.65 if shut == "" else 0.2), 1, 8, 8))
	_body.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	p.add_child(hb)
	var pic := UIKit.tile(Icons.of_town(t.name), 56, UIKit.GOLD if shut == "" else Color("#7d6d5b"))
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(vb)
	vb.add_child(UIKit.title(text.get_slice(". ", 0), 18, UIKit.CREAM if shut == "" else UIKit.MUTED))
	if ". " in text: vb.add_child(MenScreen.text(text.substr(text.find(". ") + 2) + ".", 15, UIKit.CREAM if shut == "" else UIKit.MUTED))
	if shut != "": vb.add_child(MenScreen.text(shut + ".", 15, Color("#e58a72")))
	if t.name == "Segesta" and Gifts.count(w) != "": vb.add_child(MenScreen.text(Gifts.count(w), 15, UIKit.GOLD))

## and at the foot of the page, what you can do with a town once
func _other(t: Dictionary) -> void:
	var marsh: bool = t.name == "Kamarina" and not w.state.gifts.drained
	var give := Peace.can_give(w, t)
	if not marsh and (t.cap or w.state.peace.gave): return
	_body.add_child(UIKit.title("The town itself", 18, UIKit.MUTED))
	if marsh:
		_row("Drain the marsh", "", "It pays %s a turn from then on, whoever has the town. The marsh won't slow anybody again." % War.dr(Gifts.DRAINED_PAY), Gifts.cant_drain(w, "A"), func() -> void:
			view.war_do(func() -> void: Gifts.drain(w, "A"), "build"), "gift_kamarina")
	if not t.cap and not w.state.peace.gave:
		_row("Give up this town", "", "%s takes it, drops what he's planning and leaves you alone for %d turns. Once in a war." % [him(), Peace.TRUCE], give, func() -> void:
			if view.busy: return
			var i := await view.hud.choose("Give %s to %s?" % [t.name, War.FAC[w.state.foe].n], "", [["Give it to him", "A truce for %d turns. Attack him in that time and your men will think less of you." % Peace.TRUCE, "swap"], ["Keep it", "", "city"]])
			if i == 0: view.war_do(func() -> void: Peace.give_up(w, t), "envoys"), "swap")

# ------------------------------------------------------------------ the man you're fighting

func him() -> String: return DB.boss(War.FAC[w.state.foe].boss).n
func _foe_col() -> Color: return Color(DB.fac(w.state.foe).css).lightened(0.15)

## how much fight a side has left, in a word: [the word, its colour]
static func heart(n: int) -> Array:
	if n > 75: return ["Eager", Color("#f0a046")]
	if n > 50: return ["Steady", UIKit.CREAM]
	if n > 25: return ["Tired", Color("#cdbd9f")]
	return ["Wants to go home", UIKit.GREEN]

## he's in your camp, and his captains are running the war. (One who swore to stay at home was never here)
func _caught() -> bool: return War._i(w.state.generalDown.B) < 0 and Peace.due(w, "oath") != "A" and not Once.given(w, "B")

func _him() -> void:
	_head.text = him()
	_head.add_theme_color_override("font_color", _foe_col())
	var gone := War._i(w.state.generalDown.B)
	var they := gone < 0
	var power: String = War.FAC[w.state.foe].n
	_sub.text = "Your prisoner. %s leads %s's army now" % [w.leader("B"), power] if _caught() else "Dead by his own vow. %s leads %s's army now" % [w.leader("B"), power] if Once.given(w, "B") else "He swore to stay out of this war. %s leads %s's army" % [w.leader("B"), power] if they else "%s. Fights for %s" % [DB.boss(War.FAC[w.state.foe].boss).title, power]
	var S: Dictionary = w.state.scheme
	var will := Will.of(w, "B")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.tooltip_text = UIKit.tip("%s will to fight is %d out of 100. A herald comes at %d and at %d, and at 0 they sign anything." % [power + "'s", will, Peace.ASKS_AT[0], Peace.ASKS_AT[1]])
	_body.add_child(hb)
	hb.add_child(UIKit.Portrait.new(War.FAC[w.state.foe].boss, him(), 92))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)
	var word := heart(will)
	vb.add_child(UIKit.title(("%s, %s" % [power, word[0].to_lower()]) if they else word[0], 20 if they else 24, word[1]))
	vb.add_child(UIKit.meter(will / 100.0, _foe_col(), 8))
	if gone > 0: vb.add_child(MenScreen.text("Off the field, wounded. Back in %d turn%s." % [gone, "s" if gone > 1 else ""], 15, UIKit.GREEN))
	# what you know, and nothing about what you don't
	_body.add_child(UIKit.title("What %s planning" % ("they're" if they else "he's"), 18, UIKit.GOLD))
	var known := Scheme.known(w)
	var live := Scheme.live(w)
	var base: String = w.town_at(view.b.map.cells[War._i(S.base)]).get("name", "") if War._i(S.base) >= 0 else ""
	var says := []
	if LastThrow.live(w, "B"): says.append(SquareView.throw_words(w).replace("[/color]", ".[/color]") + ".")
	elif not live: says.append("Nothing that anybody has seen.")
	else:
		if known: _planned(S.kind, they)
		elif Scheme.out(w): says.append(("Their" if they else "His") + " men are on the road from %s and nobody can tell you why." % base)
		else: says.append("Something is under canvas in the square at %s. Get a company within %d hexes and you'll see what it is." % [base, Scheme.sight(w)])
		if S.ringed:
			var about := Scheme.about(w)
			says.append(about.replace("He's after", "They're after").replace("He holds", "They hold").replace("he has held", "they have held") if they else about)
		if S.spied and not Scheme.out(w): says.append("[b]%d[/b] companies march on turn [b]%d[/b]." % [Scheme.spy(w).n, War._i(S.march)])
		if Scheme.out(w):
			if known and S.kind != "bleed": says.append("%s until turn [b]%d[/b] to do it." % ["They have" if they else "He has", War._i(S.due)])
			says.append("[b]%d[/b] of your companies within %d hexes of %s could carry off %s stores." % [Scheme.robbers(w), Scheme.ROB_NEAR, base, "their" if they else "his"])
	var pr: Dictionary = S.prize
	if pr.size():
		says.append("[color=#e08a70]%s.[/color] Take back %s and that's over." % [Scheme.OFF[pr.kind], " or ".join(pr.targets.map(func(i: Variant) -> String: return w.town_at(view.b.map.cells[int(i)]).name))])
	if says.size(): _rich("\n".join(says), 16)
	if not LastThrow.live(w, "B"): _row("Send a spy", War.dr(Scheme.SPY), "He finds out which turn they march and how many of them.", _idle(they) if not live else Scheme.why_no_spy(w) if w.gold("A") >= Scheme.SPY or S.spied else _short(Scheme.SPY), _twice("spy", Scheme.SPY, func() -> void:
		view.war_do(func() -> void: Scheme.spy(w), "buy")), "eye")
	if LastThrow.live(w, "A"): _note(LastThrow.about(w) + ".", UIKit.GOLD)
	elif LastThrow.can_call(w) == "":
		_row("Make your last throw", "", "Every company goes for one thing. Take it and you get %d will back and %s loses %d. Lose the army and you lose %d. Once in a war, and lost towns wear nobody down while it's on." % [LastThrow.WON, power, -LastThrow.WON_FROM, -LastThrow.LOST], "", _throw, "strike")
	var no := Peace.can_ask(w)
	_row("Ask %s for peace" % (power if they else "him"), "", "%s terms and you see them before you sign. It loses you the war." % ("They name their" if they else "He names his") if no == "" else "", no, func() -> void: close(); PeaceView.beg(view), "envoy")
	if w.state.treaty.size():
		_body.add_child(UIKit.title("What was sworn last time", 18, UIKit.MUTED))
		for x: String in sworn(w.state.treaty, w.state.pfac): _note(x, UIKit.CREAM)

## which of them to stake everything on
func _throw() -> void:
	if view.busy: return
	var ways := LastThrow.aims(w, "A")
	var about := {"capital": "Their capital", "general": "The man himself. Strike him down and it's won", "town": "The town that would hurt them most"}
	var rows := ways.map(func(a: Dictionary) -> Array: return [a.name, about[a.k], {"capital": "crown", "general": "strike", "town": "city"}[a.k]])
	var i := await view.hud.choose("Stake everything on what?", "They march when your next turn begins, and %s will know where." % him(), rows + [["Not yet", "", "scroll"]])
	if i < 0 or i >= ways.size(): return
	close()
	view.war_do(func() -> void: LastThrow.stake(w, "A", ways[i].k), "raise")

func _idle(they: bool) -> String: return "They have nothing under way" if they else "He has nothing under way"

func _planned(k: String, they := false) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_body.add_child(hb)
	hb.add_child(UIKit.tile({"cut": "swap", "starve": "wheat", "coast": "ship", "bleed": "blood"}[k], 44, UIKit.RED))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	vb.add_child(UIKit.title(Scheme.NAMES[k], 18, UIKit.CREAM))
	vb.add_child(MenScreen.text(Scheme.TELLS[k].replace("He wants", "They want") if they else Scheme.TELLS[k], 15, UIKit.MUTED))

## the treaty this war began with, a line for each term, from the side of whoever is reading it
static func sworn(T: Dictionary, me: String) -> Array:
	var out := []
	if T.is_empty(): return out
	var mine: bool = T.by == me
	var other: String = War.FAC[T.of if mine else T.by].n
	var names: Array = T.get("towns", [])
	if names.size(): out.append(("%s remember%s you kindly." if mine else "%s remember%s them and not you.") % [Peace._list(names), "s" if names.size() == 1 else ""])
	if T.get("tribute", false): out.append("%s pays you 1,500 drachmae." % other if mine else "You pay %s 1,500 drachmae." % other)
	if T.get("hostages", false): out.append("You hold hostages, so you'll know his first scheme." if mine else "They hold hostages from you.")
	if T.get("oath", false): out.append("Their general swore to stay at home." if mine else "Your general swore to come late.")
	return out

const BLD_ICON := {"hall": "city", "market": "coins", "barracks": "shield", "stables": "cavalry", "workshop": "catapult", "walls": "wall", "temple": "temple",
	"gymnasion": "boots", "harbour": "ship", "mercs": "bribe", "forum": "column", "arsenal": "anvil"}

## every building in the order it always has, whatever is in the chest. What was ordered this turn can be taken back
func _build_tab(t: Dictionary, bb: Dictionary, fac: String) -> void:
	for col in War.TREE:
		for k: String in col[1]:
			if not w.bld_allowed(k, fac, w.cell(t)): continue
			var lv := War._i(bb.get(k, 0))
			var B: Dictionary = War.BLD[k]
			var top: int = (B.cost as Array).size() - 1
			var cost := w.bld_cost(k, lv + 1, fac, "A", t)
			var why := w.can_build(t, k)
			var desc: String = B.d
			if k == "hall" and lv < top: desc = "Makes this %s a %s. The agora, barracks and stables can go a level higher." % [str(B.lv[lv - 1]).to_lower(), str(B.lv[lv]).to_lower()]
			var pays := w.bld_earns(t, k) if lv < top else 0
			desc = ("+%s a turn. " % War.dr(pays) if pays > 0 else "Earns nothing. " if lv < top else "") + desc
			var row := _row(w.bld_name(k, fac), "" if lv >= top else War.dr(cost), desc, _short(cost) if why == "Not enough drachmae" else why, func():
				view.war_do(func(): w.build_town("A", t, k), "build"), BLD_ICON.get(k, "city"), lv if top > 1 else -1, top, War.FAC[fac].hall if k == "hall" else "")
			_back(row, t, k)

## the button that takes a building back, on the row of what was ordered this turn, or why it has to stay
func _back(row: UIKit.PickRow, t: Dictionary, k: String) -> void:
	var no := WarWorks.why_not(w, "A", t, k)
	if no == "-": return
	var v: Node = row.hbox.get_child(1)
	if no != "": v.add_child(MenScreen.text("Ordered this turn. %s." % no, 15, UIKit.MUTED)); return
	_undo(v, "Take back %s" % War.dr(War._i(WarWorks.last(w, "A", t, k).cost)), func() -> void: WarWorks.take_back(w, "A", t, k))

func _undo(v: Node, says: String, does: Callable) -> void:
	var b := UIKit.button(says, func() -> void: view.war_do(does, "buy"), 14)
	b.name = "Back"
	b.icon = Icons.tex("undo", 32)
	b.add_theme_constant_override("icon_max_width", 16)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.tooltip_text = "Until the turn ends"
	v.add_child(b)

func _raise_tab(t: Dictionary, bb: Dictionary, fac: String) -> void:
	_note("New companies stand next to the town and can move next turn.")
	for k: String in w.recruitable(fac, bb, t, "A"):
		var d := DB.unit(k)
		var desc := "%s. Strength %d, attack %d, defence %d, move %d%s." % [CampScreen.CLS_ICON.get(d.cls, d.cls), int(d.hp), int(d.atk), int(d.def), int(d.mv) / 2, ", range %d" % int(d.r[1]) if int(d.r[1]) > 1 else ""]
		var cost := w.unit_cost(k, fac, bb, "A", t)
		var why := w.can_recruit(t, k)
		var row := _row(str(d.n), War.dr(cost), desc, _short(cost) if why == "Not enough drachmae" else why, func(): view.war_do(func(): w.recruit("A", t, k), "raise"), "c_" + str(d.cls))
		var v: Node = row.hbox.get_child(1)
		var beats := FieldSetup._beats(d.cls)
		if beats != "": v.add_child(MenScreen.text(beats, 15, UIKit.GREEN))
		v.add_child(MenScreen.text("Draws %s a turn in wages." % War.dr(w.wage_of(k, fac, "A")), 15, UIKit.MUTED))
		var new_ := WarWorks.levy(w, "A", t, k)
		if new_.size():
			v.add_child(MenScreen.text("%d raised here this turn." % new_.size(), 15, UIKit.GOLD))
			_undo(v, "Send one home, %s back" % War.dr(War._i(new_.back().cost)), func() -> void: WarWorks.send_home(w, "A", t, k))
	var lk := w.locked(fac, bb).filter(func(x: Array) -> bool: return not x[0] in w.recruitable(fac, bb, t, "A"))      # some towns hire them anyway
	if lk.size():
		_body.add_child(UIKit.title("Not yet", 18, UIKit.MUTED))
		for x in lk:
			var d := DB.unit(x[0])
			_row(str(d.n), "", "", "Needs " + w.req_text(x[1], fac), func(): pass, "c_" + str(d.cls))

func _agora_tab(t: Dictionary) -> void:
	var n := 0
	for x in view.b.sup: n += War._i(view.b.sup[x])
	_note("The army carries %d of %d supplies. Use them from a company's orders in the field." % [n, Battle.SUP_MAX])
	var S: Dictionary = DB.data().supplies
	for k: String in S:
		var why := "" if w.can_buy_sup(t, k) else "The baggage is full" if n >= Battle.SUP_MAX else _short(int(S[k].cost))
		var have := War._i(view.b.sup.get(k, 0))
		_row(str(S[k].n), War.dr(int(S[k].cost)), S[k].d + (" You have %d." % have if have else ""), why, func():
			view.war_do(func(): w.buy_sup(t, k), "buy"), k)

func _free_town(t: Dictionary) -> void:
	var fa := mini(100, War._i(t.fav.get("A", 0)))
	var fb := mini(100, War._i(t.fav.get("B", 0)))
	# the ways in that aren't a button on this page
	for x: Dictionary in w.ways_in(t): if x.k != "court": _rich("[b]%s.[/b] %s." % [x.n, x.d], 15)
	if view.b.unit_at(w.cell(t)):
		var help := FreeTowns._helper(w, t)
		_note(("Its militia leaves your companies alone while you have goodwill here." if fa > 0 else "Its militia comes out at a company beside its walls that's hurt or has nobody next to it.") + ("" if help.is_empty() else " If you strike and it holds, %s sends help." % help.name))
	if fa > 0: _note("If your companies strike its militia you lose 60 of that goodwill.")
	_body.add_child(UIKit.title("Goodwill", 18, UIKit.GOLD))
	UIKit.stat(_body, "You", str(fa), fa / 100.0, UIKit.GOLD)
	UIKit.stat(_body, War.FAC[w.state.foe].n, str(fb), fb / 100.0, Color(DB.fac(w.state.foe).css))
	var hero := view.b.hero_of("A")
	var cost := w.envoy_cost(t)
	var why := ""
	if not hero: why = "Your general is off the field"
	elif HexMap.dist(hero, w.cell(t)) > 3: why = "Bring %s within 3 hexes" % view.b.hero_name
	elif not view.b.can_order(hero): why = "%s has already given his orders" % view.b.hero_name
	else: why = _short(cost)
	_row("Send envoys and silver", War.dr(cost), "Each embassy costs more than the last. At 100 the town joins you with its militia.", why, _twice("envoys", cost, func():
		view.war_do(func(): w.send_envoys(hero, t), "envoys")), "envoy")

func _list() -> void:
	_head.text = "Towns of Sicily"
	_head.add_theme_color_override("font_color", UIKit.GOLD)
	_sub.text = "%d of %d are yours. Hold %d and their will drops every turn." % [w.held("A"), w.state.towns.size(), w.need()]
	for sd in ["A", "B", "N"]:
		var ts := w.towns_of(sd)
		if ts.is_empty(): continue
		var name: String = "Yours" if sd == "A" else War.FAC[w.state.foe].n if sd == "B" else "Free towns"
		_body.add_child(UIKit.title(name, 18, UIKit.GOLD if sd == "A" else Color(DB.fac(w.fac_of(sd)).css).lightened(0.2)))
		ts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.cap and not y.cap)
		for t in ts:
			var bits := []
			if t.cap: bits.append("capital")
			if sd == "N" and not Fall.friend(t, "A"): bits.append("goodwill %d" % mini(100, War._i(t.fav.get("A", 0))))
			if War._i(t.unrest) > 0 and sd == "A": bits.append("restless" if _quiet(t) else "may revolt, nobody there")
			if not t.siege.is_empty(): bits.append("besieged")
			if Fall.burnt(w, t): bits.append("burned, back on turn %d" % (War._i(t.burnt.turn) + Fall.BURNS))
			if Fall.friend(t, "A"): bits.append("free because of you, pays %s" % War.dr(Battle.jround(w.town_income(t, "A") * Fall.SHARE)))
			var tt: Dictionary = t
			if not t.cap and Gifts.line(t.name) != "": bits.push_front(Gifts.line(t.name).get_slice(". ", 0))
			_row(t.name, War.dr(w.town_income(t)) if sd == "A" else "", _cap(", ".join(bits)), "", func(): open_town(tt), "crown" if t.cap else Icons.of_town(t.name) if Gifts.line(t.name) != "" else "city")

static func _cap(s: String) -> String: return s.left(1).to_upper() + s.substr(1) + ("." if s != "" else "")

func _general() -> void:
	side.visible = false
	var b := view.b
	var h := b.hero_of("A")
	var lead: String = w.state.lead
	var down := War._i(w.state.generalDown.A)
	var st := "Level %d" % (h.lvl if h else War._i(w.state.hero.lvl))
	if lead != "": st = "%s, %s" % [DB.boss(lead).title, st.to_lower()]
	if down > 0: st += ". Back in %d turn%s" % [down, "s" if down > 1 else ""]
	elif Once.given(w, "A"): st += ". Dead by his own vow"
	elif down < 0: st += ". Their prisoner"
	var vs := get_viewport_rect().size
	hall = ColorRect.new()
	(hall as ColorRect).color = Color(0, 0, 0, 0.6)
	hall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hall.gui_input.connect(func(ev: InputEvent): if ev is InputEventMouseButton and ev.pressed: close())
	add_child(hall)
	view.hud.show_tip(null)
	view.hud.ord.visible = false       # the corner with End turn in it lies over the page
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.98), UIKit.GOLD, 2, 14, 18))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# under the line at the top, and over anything pinned to the field
	var roof := bar.position.y + bar.size.y + 6.0
	cc.offset_top = roof
	hall.z_index = 5
	hall.mouse_force_pass_scroll_events = false
	hall.add_child(cc)
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var t := UIKit.title("%s. %s" % [b.hero_name, st], 27)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	hb.add_child(UIKit.button("Close", func(): close(), 17))
	var words := ("" if lead == "" else str(War.LEAD_DESC[w.state.pfac]) + " ") + "One point each level."
	if down == 0: words += " The general can found a city where he stands for %s drachmae, on open ground at least 3 hexes from any town." % War.dr(int(w.found_cost("A")))
	var l := UIKit.label(words, 16, UIKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(l)
	if OurMan.held(w):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		vb.add_child(row)
		var why := UIKit.label("They keep him with their baggage. Break an army of theirs in the field, or take their capital, and he's free. Or pay, and %s gains %d will." % [War.FAC[w.state.foe].n, OurMan.SEEN], 16, UIKit.GOLD)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(why)
		var short := _short(OurMan.PRICE)
		var pay := UIKit.button("Pay %s for him" % War.dr(OurMan.PRICE) if short == "" else short, func() -> void: close(); view.war_do(func() -> void: OurMan.pay(w), "ransom"), 17)
		pay.disabled = not OurMan.can_pay(w)
		row.add_child(pay)
	if Fall.name_of(w, "A") != 0:
		var fl := UIKit.label("%s on this island. %s" % [Fall.word(w, "A"), Fall.does(w, "A")], 16, UIKit.GOLD)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(fl)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.custom_minimum_size = Vector2(minf(1280.0, vs.x - 90), minf(570.0, vs.y - roof - 156.0))
	vb.add_child(sc)
	var tree := SkillTree.new()
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.hero_name = b.hero_name
	tree.war = true
	tree.pick = _pick
	tree.known = func() -> Array: return b.skills
	tree.points = func() -> int: return b.sp
	tree.learn = func(k: String) -> bool:
		if not w.can_learn(k): return false
		_pick = k
		w.learn(k)
		(func(): view._refresh()).call_deferred()
		return true
	sc.add_child(tree)

var _pick := ""
var hall: Control

# ------------------------------------------------------------------ on the map

## what the pointer over a town says: whose it is, its walls, what it gives and what's wrong with it
func town_words(c: Cell) -> String:
	var t: Dictionary = w.town_at(c) if c else {}
	if t.is_empty(): return ""
	var col := UIKit.GOLD if t.side == "A" else _foe_col() if t.side == "B" else UIKit.CREAM
	var who: String = "Yours" if t.side == "A" else War.FAC[w.state.foe].n if t.side == "B" else "Your friends" if Fall.friend(t, "A") else "Free"
	var out := "[color=#%s][b]%s[/b][/color]   %s%s" % [col.to_html(false), t.name, who, ", the capital" if t.cap else ""]
	var wl := War._i(w.bld(t).get("walls", 0))
	var bits := ["Walls %d" % wl if wl else "No walls"]
	if t.side == "A": bits.append("%s a turn" % War.dr(w.town_income(t)))
	if t.side != "A": bits.append("would pay you %s a turn" % War.dr(w.would_pay(t, "A")))
	if t.side == "N": bits.append("goodwill %d, theirs %d" % [mini(100, War._i(t.fav.get("A", 0))), mini(100, War._i(t.fav.get("B", 0)))])
	if t.side == "A" and War._i(t.unrest) > 0 and not _quiet(t): bits.append("[color=#ffb070]may revolt with nobody there[/color]")
	if t.siege.size(): bits.append("[color=#e08a70]falls in %d turn%s[/color]" % [War._i(t.siege.left), "s" if War._i(t.siege.left) > 1 else ""])
	out += "\n[color=#bfae92]%s[/color]" % ", ".join(bits)
	if t.side == "N" and t.has("armed"): out += "\n[color=#ffb070]Gates shut. A town near them fell, so they've built a wall and called out more men[/color]"
	if Fall.about(w, t) != "": out += "\n[color=#%s]%s[/color]" % ["ffb070" if Fall.burnt(w, t) else "eabd45", _fold(Fall.about(w, t), 52)]
	var gift := Gifts.line(t.name)
	if gift != "":
		var shut := Gifts.asleep(w, t) if t.side != "N" else ""
		out += "\n[color=#%s]%s[/color]" % ["eabd45" if shut == "" else "8a7a62", _fold(gift, 52)]
		if shut != "": out += "\n[color=#e58a72]%s[/color]" % shut
	return out

## one of your companies stands in this town or beside it, which keeps a restless town quiet. A capital never rises
func _quiet(t: Dictionary) -> bool:
	if t.cap: return true
	var c := w.cell(t)
	return ([c] + w.battle.map.neighbors(c)).any(func(x: Cell) -> bool:
		var u := w.battle.unit_at(x)
		return u != null and u.side == t.side)

## what a restless town will do and what stops it. War says it itself where it can
func unrest_words(t: Dictionary) -> String:
	var said := str(w.call("unrest_word", w.cell(t))) if w.has_method("unrest_word") else ""
	if said != "": return said.trim_suffix(".") + "."
	var n := War._i(t.unrest)
	var left := "%d more turn%s" % [n, "s" if n > 1 else ""]
	if t.cap: return "Restless for %s, and pays half until then." % left
	if _quiet(t): return "Restless for %s, and pays half until then. Your men in or beside it keep it quiet." % left
	return "It may throw you out. A company in the town or beside it stops that."

## what is short of this price, or "" when the chest covers it
func _short(cost: int) -> String: return "" if w.gold("A") >= cost else "%s drachmae short" % War.dr(cost - w.gold("A"))

## what costs more than half the chest and can't be taken back is asked about once, in its own row
func _twice(key: String, cost: int, cb: Callable) -> Callable:
	_asked = cost if _ask == key else -1
	return func() -> void:
		if cost * 2 > w.gold("A") and _ask != key: _ask = key; refresh(); return
		_ask = ""
		cb.call()

static func _fold(t: String, n: int) -> String: return UIKit.tip(t, n)

## the top line has room for a few words, and only when something won't wait
static func brief(war: War) -> String:
	if not war.state.landing.is_empty(): return war.objective()
	if lasts(war): return "%s has one company left" % War.FAC[war.state.foe].n
	if Peace.truce(war): return "Truce, %d turn%s" % [War._i(war.state.peace.truce), "s" if War._i(war.state.peace.truce) > 1 else ""]
	var x := LastThrow.of(war, "B" if LastThrow.live(war, "B") else "A")
	if x.stage in ["called", "out"]: return "%s for %s%s" % ["All his men" if LastThrow.live(war, "B") else "All your men", x.name, " until turn %d" % War._i(x.due) if x.stage == "out" else ""]
	for side: String in ["B", "A"]:
		if Will.sails(war, side): return "%s for %s" % ["Sails" if side == "B" else "Your ships", war.town_at(war.battle.map.cells[War._i(war.state.wind[side].port)]).name]
	return ""

## is he down to the last company he has
static func lasts(war: War) -> bool:
	if war.state.why != "" or not war.state.landing.is_empty(): return false
	var n := war.battle.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "").size() + Sea.ships(war, "B").size()
	return n == 1

## what is moving the will of either side most as things stand now, in a line, for the tip on the bar
static func will_now(war: War) -> String:
	var foe: String = War.FAC[war.state.foe].n
	var need := war.need()
	var of := WarTale._num(war.state.towns.size())
	if lasts(war): return "%s is down to its last company. Destroy it and %s has no army." % [foe, foe]
	for side: String in ["A", "B"]:
		if war.held(side) < need: continue
		var other := "B" if side == "A" else "A"
		var n := WarTale._num(war.held(side))
		if LastThrow.wears(war, other) == 0: return "%s towns of %s are %s, and it costs %s nothing while %s." % [n.capitalize(), of, "yours" if side == "A" else foe + "'s", foe if side == "A" else "you", "the last throw is on" if LastThrow.live(war, other) else "the men remember the one they won"]
		return "You hold %s towns of %s, so %s loses %d a turn." % [n, of, foe, -Will.QUARTERS] if side == "A" else "%s holds %s towns of %s, so you lose %d a turn." % [foe, n, of, -Will.QUARTERS]
	if war.battle.turn >= Will.WEARY: return "Everybody is tired of the war. Both sides lose %d next turn." % (war.battle.turn + 2 - Will.WEARY)
	var more := need - war.held("A")
	return "Nothing wears it down every turn yet. Take %s more town%s and %s loses %d a turn." % [WarTale._num(more), "" if more == 1 else "s", foe, -Will.QUARTERS]
