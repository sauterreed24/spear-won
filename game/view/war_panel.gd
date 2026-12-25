class_name WarPanel
extends Control
## War mode's hand on the treasury, laid over the live map: the treasury bar under the top bar, and one
## side panel at a time for a town (build, raise, buy supplies, send envoys), the list of towns, or the
## general's skills. Every order goes through the War rules, then the battle view plays what happened.

var view: BattleView
var w: War
var bar: PanelContainer
var _gold: RichTextLabel
var _towns_l: RichTextLabel
var _gen_btn: Button
var side: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _head: Label
var _sub: Label
var page := ""          ## "" | town | list | general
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
	var hb := HFlowContainer.new()
	hb.add_theme_constant_override("h_separation", 14)
	hb.add_theme_constant_override("v_separation", 4)
	bar.add_child(hb)
	_gold = UIKit.rich(18)
	_gold.fit_content = true
	_gold.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(_gold)
	_towns_l = UIKit.rich(17)
	_towns_l.fit_content = true
	_towns_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	hb.add_child(_towns_l)
	for l: Control in [_gold, _towns_l]: l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(UIKit.button("Towns", func(): Audio.sfx("click"); _toggle("list"), 16))
	_gen_btn = UIKit.button("General", func(): Audio.sfx("click"); _toggle("general"), 16)
	hb.add_child(_gen_btn)
	side = PanelContainer.new()
	side.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.92), Color(UIKit.TERRA, 0.5), 1, 10, 14))
	side.visible = false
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
	_layout()

func _layout() -> void:
	var vs := get_viewport_rect().size
	var pad := 10.0
	var th := pad
	if view.hud: th = view.hud.top.position.y + view.hud.top.size.y + pad
	# beside the turn and the aim where there is room, under them where there isn't
	var beside := false
	if view.hud:
		var free := view.hud.tools.position.x - (view.hud.top.position.x + view.hud.top.size.x) - pad * 2
		beside = bar.size.x > 0.0 and bar.size.x <= free
		view.hud.roll_shown = not is_open()
		if beside: th = view.hud.top.position.y
		if beside: bar.position = Vector2(view.hud.top.position.x + view.hud.top.size.x + pad, th)
		else: bar.position = Vector2(pad, th)
	# one line on a wide screen, and as many as it takes on a phone
	var hb: Control = bar.get_child(0)
	var one := 14.0 * (hb.get_child_count() - 1)
	for ch: Control in hb.get_children(): one += ch.get_combined_minimum_size().x
	hb.custom_minimum_size.x = minf(ceilf(one), vs.x - pad * 2 - 16)
	bar.size = Vector2.ZERO
	if view.hud and not beside: view.hud.roll_top = bar.position.y + bar.size.y + pad
	elif view.hud: view.hud.roll_top = maxf(bar.position.y + bar.size.y, view.hud.top.position.y + view.hud.top.size.y) + pad
	var sw := minf(440.0, vs.x - pad * 2)
	var y := th + bar.size.y + pad
	# on the left, so End turn stays in reach on the right
	side.position = Vector2(pad, y)
	# as tall as what's in it, up to the foot of the screen
	side.size = Vector2(sw, clampf(_body.get_combined_minimum_size().y + _scroll.global_position.y - side.global_position.y + 16.0, 200.0, maxf(200.0, vs.y - y - pad)))

## the side panel is open
func is_open() -> bool: return side.visible or hall != null

func close() -> void:
	page = ""
	side.visible = false
	if hall: hall.queue_free(); hall = null; view.hud.ord.visible = true

func _toggle(p: String) -> void:
	if page == p and is_open(): close(); return
	page = p
	refresh()

func open_town(t: Dictionary) -> void:
	if t.is_empty(): return
	page = "town"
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

func refresh() -> void:
	if not is_inside_tree(): return
	var net := w.net_income("A")
	var inc := w.income_paid("A")
	var up := Battle.jround(w.upkeep("A"))
	_gold.text = "[color=#eabd45][b]%s[/b][/color] dr.   [color=%s]%s%s a turn[/color]" % [War.dr(w.gold("A")), "#8fcf6a" if net >= 0 else "#e0475a", "+" if net >= 0 else "", War.dr(net)]
	_gold.tooltip_text = "Your towns pay %s drachmae a turn. Your companies draw %s in wages. If the chest runs dry, every company loses morale." % [War.dr(inc), War.dr(up)]
	var fc := Color(DB.fac(w.state.foe).css)
	_towns_l.text = "Towns [b]%d[/b] of %d   [color=#%s]%s %d[/color]   Free %d" % [w.held("A"), w.state.towns.size(), fc.to_html(false), War.FAC[w.state.foe].n, w.held("B"), w.held("N")]
	_towns_l.tooltip_text = "With %d towns in one side's hands the other loses %d will every turn." % [w.need(), -Will.QUARTERS]
	_gen_btn.text = "General" + (" (%d)" % view.b.sp if view.b.sp > 0 else "")
	if view.b.sp > 0: _gen_btn.add_theme_color_override("font_color", UIKit.GOLD)
	else: _gen_btn.remove_theme_color_override("font_color")
	if hall: hall.queue_free(); hall = null; view.hud.ord.visible = true
	side.visible = page != ""
	if page == "": return
	for c in _body.get_children(): c.queue_free()
	match page:
		"town": _town()
		"list": _list()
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
func _row(title: String, price: String, desc: String, why: String, cb: Callable, icon := "", have := -1, most := 0) -> UIKit.PickRow:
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
	if have >= 0: hb.add_child(UIKit.Pips.new(have, most))
	if price != "": hb.add_child(UIKit.price(price, why != "Not enough drachmae"))
	elif done: hb.add_child(UIKit.label("Finished", 15, UIKit.GOLD))
	if desc != "": v.add_child(MenScreen.text(desc, 15, UIKit.MUTED))
	if not ok and not done: v.add_child(MenScreen.text(why + ".", 15, Color("#e58a72")))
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
	if t.side != "N": bits.append(["coins", "%s a turn" % War.dr(w.town_income(t)), UIKit.GOLD if t.side == "A" else UIKit.CREAM])
	var wl := War._i(bb.get("walls", 0))
	bits.append(["wall", "Walls, level %d" % wl if wl else "No walls", UIKit.CREAM if wl else UIKit.MUTED])
	if War._i(t.unrest) > 0: bits.append(["shout", "Unrest, %d more turn%s" % [War._i(t.unrest), "s" if War._i(t.unrest) > 1 else ""], Color("#ffb070")])
	if not t.siege.is_empty(): bits.append(["fire", "Besieged by %s, %d turn%s left" % [War.FAC[w.fac_of(t.siege.side)].n, War._i(t.siege.left), "s" if War._i(t.siege.left) > 1 else ""], UIKit.RED])
	_facts(bits)
	if t.side == "N":
		_free_town(t)
		return
	if t.side == "B":
		_note("Held by %s. Take it by marching a company in. A walled town has to be besieged first: one turn for each level of wall, one more for a capital. Stone-throwers nearby shorten it." % War.FAC[fac].n)
		var built := []
		for k in bb:
			if War.BLD.has(k) and War._i(bb[k]) > 0 and k != "hall": built.append("%s %d" % [w.bld_name(k, fac), War._i(bb[k])])
		if built.size(): _note("Scouts report: " + ", ".join(built) + ".")
		return
	var tabs := [["build", "Build"], ["raise", "Raise"]]
	if War._i(bb.get("market", 0)) > 0: tabs.append(["agora", "Agora"])
	if tab == "info": tab = "build"
	_tabs(tabs)
	match tab:
		"build": _build_tab(t, bb, fac)
		"raise": _raise_tab(t, bb, fac)
		"agora": _agora_tab(t)

const BLD_ICON := {"hall": "city", "market": "coins", "barracks": "shield", "stables": "cavalry", "workshop": "catapult", "walls": "wall", "temple": "temple",
	"gymnasion": "boots", "harbour": "ship", "mercs": "bribe", "forum": "column", "arsenal": "anvil"}

## what can be ordered now comes first, then what can't yet, then what is finished
func _build_tab(t: Dictionary, bb: Dictionary, fac: String) -> void:
	var now := []
	var later := []
	var done := []
	for col in War.TREE:
		for k: String in col[1]:
			if not w.bld_allowed(k, fac, w.cell(t)): continue
			var lv := War._i(bb.get(k, 0))
			if lv >= (War.BLD[k].cost as Array).size() - 1: done.append(k)
			elif w.can_build(t, k) == "": now.append(k)
			else: later.append(k)
	for part: Array in [["You can build", now], ["Not yet", later], ["Finished", done]]:
		if part[1].is_empty(): continue
		_body.add_child(UIKit.title(part[0], 18, UIKit.GOLD if part[1] == now else UIKit.MUTED))
		for k: String in part[1]:
			var lv := War._i(bb.get(k, 0))
			var B: Dictionary = War.BLD[k]
			var top: int = (B.cost as Array).size() - 1
			var title := w.bld_name(k, fac)
			if k == "hall" and lv < top: title = "Grow to a %s" % str(B.lv[clampi(lv, 1, 3)]).to_lower()
			var price := "" if part[1] == done else War.dr(w.bld_cost(k, lv + 1, fac, "A", t))
			_row(title, price, B.d, "Complete" if part[1] == done else w.can_build(t, k), func():
				view.war_do(func(): w.build_town("A", t, k), "build"), BLD_ICON.get(k, "city"), lv if top > 1 else -1, top)

func _raise_tab(t: Dictionary, bb: Dictionary, fac: String) -> void:
	_note("New companies stand next to the town and can move next turn.")
	for k: String in w.recruitable(fac, bb, t, "A"):
		var d := DB.unit(k)
		var desc := "%s. Strength %d, attack %d, defence %d, move %d%s." % [CampScreen.CLS_ICON.get(d.cls, d.cls), int(d.hp), int(d.atk), int(d.def), int(d.mv) / 2, ", range %d" % int(d.r[1]) if int(d.r[1]) > 1 else ""]
		var row := _row(str(d.n), War.dr(w.unit_cost(k, fac, bb, "A", t)), desc, w.can_recruit(t, k), func(): view.war_do(func(): w.recruit("A", t, k), "raise"), "c_" + str(d.cls))
		var v: Node = row.hbox.get_child(1)
		var beats := FieldSetup._beats(d.cls)
		if beats != "": v.add_child(MenScreen.text(beats, 15, UIKit.GREEN))
		v.add_child(MenScreen.text("Draws %s a turn in wages." % War.dr(w.wage_of(k, fac, "A")), 15, UIKit.MUTED))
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
		var why := "" if w.can_buy_sup(t, k) else "The baggage is full" if n >= Battle.SUP_MAX else "Not enough drachmae"
		var have := War._i(view.b.sup.get(k, 0))
		_row(str(S[k].n), War.dr(int(S[k].cost)), S[k].d + (" You have %d." % have if have else ""), why, func():
			view.war_do(func(): w.buy_sup(t, k), "buy"), k)

func _free_town(t: Dictionary) -> void:
	var fa := mini(100, War._i(t.fav.get("A", 0)))
	var fb := mini(100, War._i(t.fav.get("B", 0)))
	_note("A free town with its own militia. Win it with gifts and promises, or march in and take it. Gifts bought here are lost if your companies attack its militia.")
	_body.add_child(UIKit.title("Goodwill", 18, UIKit.GOLD))
	UIKit.stat(_body, "You", str(fa), fa / 100.0, UIKit.GOLD)
	UIKit.stat(_body, War.FAC[w.state.foe].n, str(fb), fb / 100.0, Color(DB.fac(w.state.foe).css))
	var hero := view.b.hero_of("A")
	var cost := w.envoy_cost(t)
	var why := ""
	if not hero: why = "Your general is off the field"
	elif HexMap.dist(hero, w.cell(t)) > 3: why = "Bring %s within 3 hexes" % view.b.hero_name
	elif not view.b.can_order(hero): why = "%s has already given his orders" % view.b.hero_name
	elif w.gold("A") < cost: why = "Not enough drachmae"
	_row("Send envoys and silver", War.dr(cost), "Each embassy costs more than the last. At 100 the town joins you with its militia.", why, func():
		view.war_do(func(): w.send_envoys(hero, t), "envoys"), "envoy")

func _list() -> void:
	_head.text = "Towns of Sicily"
	_head.add_theme_color_override("font_color", UIKit.GOLD)
	_sub.text = "%d of %d are yours. Hold %d and their will drops every turn." % [w.held("A"), w.state.towns.size(), w.need()]
	for sd in ["A", "B", "N"]:
		var ts := w.towns_of(sd)
		if ts.is_empty(): continue
		var name: String = "Yours" if sd == "A" else War.FAC[w.state.foe].n if sd == "B" else "Free towns"
		_body.add_child(UIKit.title(name, 18, UIKit.GOLD if sd == "A" else Color(DB.fac(w.fac_of(sd)).css).lightened(0.2)))
		for t in ts:
			var bits := []
			if t.cap: bits.append("capital")
			if sd == "N": bits.append("goodwill %d" % mini(100, War._i(t.fav.get("A", 0))))
			if War._i(t.unrest) > 0: bits.append("unrest")
			if not t.siege.is_empty(): bits.append("besieged")
			var tt: Dictionary = t
			_row(t.name, War.dr(w.town_income(t)) if sd == "A" else "", _cap(", ".join(bits)), "", func(): open_town(tt), "crown" if t.cap else "city")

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
	elif down < 0: st += ". Taken, and out of this war"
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
	var words := ("" if lead == "" else str(War.LEAD_DESC[w.state.pfac]) + " ") + "One point each level. The general can found a city where he stands for %s drachmae, on open ground at least 3 hexes from any town." % War.dr(int(w.found_cost("A")))
	var l := UIKit.label(words, 16, UIKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(l)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.custom_minimum_size = Vector2(minf(1280.0, vs.x - 90), minf(570.0, vs.y - 190))
	vb.add_child(sc)
	var tree := SkillTree.new()
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.hero_name = b.hero_name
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
