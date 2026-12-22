class_name CampScreen
extends Control
## The camp between battles (src/60-modes.js openCamp): who marches, who you hire, what the baggage carries,
## and Menon's rank and skills. Sits over a live view of the next battlefield, so you plan against what
## the scouts can see.

signal march
signal to_title
signal scouting(on: bool)

var camp: Campaign
var tab := "army"
var next_name := ""
var _body: VBoxContainer
var _money: Label
var _tabs: HBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer

const CLS_ICON := {"heavy": "Heavy foot", "spear": "Spears", "pike": "Pikes", "skirm": "Skirmishers", "missile": "Missiles",
	"cav": "Cavalry", "lcav": "Light horse", "ele": "Elephants", "chariot": "Chariots", "siege": "Engine", "hero": "Officer"}

func _init(c: Campaign, next_chapter: String) -> void:
	camp = c
	next_name = next_chapter

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.93), Color(UIKit.TERRA, 0.7), 1, 14, 16))
	add_child(_panel)
	var slim := _slim()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	# header: where we march next, the war chest, and the march order
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	vb.add_child(head)
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 0)
	head.add_child(tvb)
	tvb.add_child(UIKit.title("Camp", 34))
	var nx := UIKit.label("Next: " + next_name, 16, UIKit.MUTED)
	nx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(nx)
	_money = UIKit.title("", 17 if slim else 24, UIKit.GOLD)
	_money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_money)
	var mb := UIKit.button("March", func(): Audio.sfx("order"); march.emit(), 22)
	mb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mb.custom_minimum_size = Vector2(90 if slim else 150, 50)
	mb.add_theme_color_override("font_color", UIKit.GOLD)
	mb.add_theme_stylebox_override("normal", UIKit.box(Color(UIKit.GLAZE2, 0.95), UIKit.GOLD, 2, 10, 10))
	head.add_child(mb)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	vb.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	var foot := HBoxContainer.new()
	vb.add_child(foot)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	foot.add_child(UIKit.button("Look over the field", func(): _scout(true), 14))
	foot.add_child(UIKit.button("Save and quit to the title", func(): camp.save(); to_title.emit(), 14))
	_back = UIKit.button("Back to camp", func(): _scout(false), 20)
	_back.custom_minimum_size = Vector2(180, 50)
	_back.visible = false
	add_child(_back)
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()

func _slim() -> bool: return get_viewport_rect().size.x < 640

func _layout() -> void:
	var vs := get_viewport_rect().size
	var w := minf(1040.0, vs.x - 24)
	if vs.x > 1200: w = minf(w, vs.x * 0.66)
	if tab == "hero": w = minf(1440.0, vs.x - 40)
	_panel.size = Vector2(w, vs.y - 40)
	_panel.position = Vector2(20 if vs.x > 1200 and tab != "hero" else (vs.x - w) / 2, 20)
	if _back: _back.position = Vector2(vs.x - _back.size.x - 20, vs.y - _back.size.y - 20)

var _back: Button
## hide the camp to look over the battlefield ahead; the camera can be moved while it's hidden
func _scout(on: bool) -> void:
	_panel.visible = not on
	_back.visible = on
	scouting.emit(on)

func _card_w(cols: int) -> float:
	return floorf((_panel.size.x - 32 - 10 * (cols - 1)) / cols) - 2

func _cols() -> int:
	var w := _panel.size.x
	return 3 if w > 980 else 2 if w > 640 else 1

func refresh() -> void:
	_layout()
	_money.text = "%s drachmae" % _dr(int(camp.data.talents))
	for c in _tabs.get_children(): c.queue_free()
	var slots := camp.slots()
	for t in [["army", "Army %d/%d" % [camp.deployed(), slots]], ["recruit", "Recruit"], ["stores", "Stores %d/%d" % [camp.sup_count(), Campaign.SUP_MAX]], ["hero", str(camp.data.name) + (" (%d)" % int(camp.data.hero.sp) if int(camp.data.hero.sp) > 0 else "")]]:
		var b := UIKit.button(t[1], func(): Audio.sfx("click"); tab = t[0]; refresh(), 14 if _slim() else 17)
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(0 if _slim() else 120, 38)
		if tab == t[0]: b.add_theme_color_override("font_color", UIKit.GOLD)
		_tabs.add_child(b)
	for c in _body.get_children(): c.queue_free()
	match tab:
		"army": _army()
		"recruit": _recruit()
		"stores": _stores()
		"hero": _hero()

static func _dr(n: int) -> String:
	var s := str(n * 10)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

func _note(text: String) -> void:
	var l := UIKit.label(text, 15, UIKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)

func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = _cols()
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(g)
	return g

func _card(g: GridContainer, title: String, right: String, accent: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.92), Color(accent, 0.55), 1, 10, 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = _card_w(g.columns)
	g.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	p.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var t := UIKit.title(title, 19, UIKit.CREAM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	hb.add_child(t)
	if right != "": hb.add_child(UIKit.title(right, 18, UIKit.GOLD))
	return vb

func _stats(vb: VBoxContainer, hp: int, atk: int, def: int, mv: int, rng := 1) -> void:
	var r := UIKit.rich(15)
	r.text = "Strength [b]%d[/b]   Attack [b]%d[/b]   Defence [b]%d[/b]   Move [b]%d[/b]%s" % [hp, atk, def, mv / 2, "   Range [b]%d[/b]" % rng if rng > 1 else ""]
	vb.add_child(r)

func _xp_bar(vb: VBoxContainer, frac: float) -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.45)
	bg.custom_minimum_size = Vector2(0, 5)
	var fg := ColorRect.new()
	fg.color = Color("#6fb6e8")
	fg.anchor_bottom = 1.0
	fg.anchor_right = clampf(frac, 0.0, 1.0)
	bg.add_child(fg)
	vb.add_child(bg)

# ------------------------------------------------------------------ tabs

## one captain has something to ask before the next battle
func _ask() -> void:
	var a := Asks.today(camp)
	if a.is_empty(): return
	var r := Asks.rec(camp, a)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.95), UIKit.GOLD, 1, 10, 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	p.add_child(hb)
	hb.add_child(MenScreen.medal(Company.face(r), 56 if _slim() else 84, r.get("wr", []).size()))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	vb.add_child(MenScreen.text("Captain %s, %s" % [Company.title(r), r.get("name", DB.unit(r.t).n)], 15, UIKit.GOLD))
	vb.add_child(MenScreen.text(Asks.words(camp, a), 18))
	vb.add_child(MenScreen.text(Asks.terms(a), 14, UIKit.MUTED))
	var ans := int(a.ans)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	vb.add_child(row)
	for o in [[true, "I promise", 1], [false, "Not this time", -1]]:
		var b := UIKit.button(o[1], func():
			Asks.answer(camp, o[0])
			Audio.sfx("level" if o[0] else "click"); camp.save(); refresh(), 16)
		b.custom_minimum_size.x = 130
		if ans == o[2]: b.add_theme_color_override("font_color", UIKit.GOLD); b.text = ("Promised" if o[0] else "Told him no")
		row.add_child(b)
	if ans == 0: vb.add_child(MenScreen.text("If you march without answering, he'll take it as a no.", 14, UIKit.MUTED))

func _army() -> void:
	_ask()
	_note("Up to %d companies march into the next battle. Half the men a company loses are fit again by the next one. The other half you can replace with new men, who cost money and know less, or you can rest the company for a battle and get everyone back." % camp.slots())
	var all := camp.fill_all_cost()
	if all > 0:
		var fb := UIKit.button("Fill every company that marches: %s drachmae" % _dr(all), func():
			if camp.fill_all() > 0: Audio.sfx("level"); camp.save()
			refresh(), 16)
		fb.disabled = int(camp.data.talents) <= 0
		fb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_body.add_child(fb)
	var g := _grid()
	for r: Dictionary in camp.data.roster:
		var d := DB.unit(r.t)
		var dep: bool = r.get("dep", true)
		var vb := _card(g, str(r.get("name", d.n)), "Lv %d" % int(r.lvl), UIKit.GOLD if dep else UIKit.MUTED)
		var sub := "%s  ·  %d kills" % [CLS_ICON.get(d.cls, d.cls), int(r.get("kills", 0))]
		if int(r.get("fallen", 0)): sub += "  ·  broken %d×" % int(r.fallen)
		if r.has("epi"): sub += "  ·  " + str(r.epi)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 10)
		vb.add_child(ch)
		ch.add_child(MenScreen.medal(Company.face(r), 58, r.get("wr", []).size()))
		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 1)
		ch.add_child(cv)
		cv.add_child(MenScreen.text("Captain " + Company.title(r), 15))
		cv.add_child(MenScreen.text("%s. %s" % [Company.NATURES[r.cap.nat].n, Company.NATURES[r.cap.nat].d], 14, UIKit.GREEN))
		cv.add_child(MenScreen.text(sub, 14, UIKit.MUTED))
		_xp_bar(vb, float(r.get("xp", 0)) / 100.0)
		_stats(vb, int(r.hp), int(r.atk), int(r.def), int(d.mv), int(d.r[1]))
		var sh := Company.short(r)
		if sh > 0:
			var x := Company.fill_xp(r)
			vb.add_child(MenScreen.text("Marches with %d of %d men." % [int(r.hp) - sh, int(r.hp)] if dep else "Resting. Everyone will be back after this battle.", 15, Color("#f08a78") if dep else UIKit.GREEN))
			if dep:
				var nb := UIKit.button("New men: %s dr%s" % [_dr(Company.fill_cost(r)), ", -%d xp" % x if x else ""], func():
					var c := Company.fill_cost(r)
					if c > int(camp.data.talents): return
					camp.data.talents = int(camp.data.talents) - c
					Company.fill(r)
					Audio.sfx("click"); camp.save(); refresh(), 15)
				nb.disabled = Company.fill_cost(r) > int(camp.data.talents)
				nb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				vb.add_child(nb)
		var trs: Array = r.get("tr", [])
		if trs.size():
			var th := HFlowContainer.new()
			th.add_theme_constant_override("h_separation", 12)
			vb.add_child(th)
			for k in trs:
				var one := HBoxContainer.new()
				one.tooltip_text = UIKit.tip(DB.trait_def(k).d)
				one.add_child(Icons.rect(DB.trait_def(k).ic, 18, UIKit.GREEN))
				one.add_child(UIKit.label(DB.trait_def(k).n, 14, UIKit.GREEN))
				th.add_child(one)
		var hb := HFlowContainer.new()
		hb.add_theme_constant_override("h_separation", 6)
		hb.add_theme_constant_override("v_separation", 6)
		vb.add_child(hb)
		var db := UIKit.button("In the line" if dep else "In reserve", func():
			if camp.toggle_dep(r): Audio.sfx("click")
			refresh(), 15)
		if dep: db.add_theme_color_override("font_color", UIKit.GOLD)
		hb.add_child(db)
		hb.add_child(UIKit.button("Record", func(): show_record(r), 15))
		var due := Campaign.drills_due(r) or camp.promotions(r).size() > 0
		var tb := UIKit.button("Drill" + (" (new)" if due else ""), func(): show_drills(r), 15)
		tb.tooltip_text = "The company's own tree: doctrines and promotion"
		if due: tb.add_theme_color_override("font_color", UIKit.GOLD)
		hb.add_child(tb)

	MenScreen.dead(_body, camp)

func show_record(r: Dictionary) -> void:
	var m := MenScreen.new()
	get_parent().add_child(m)
	await m.record(r)
	Audio.sfx("click")
	m.queue_free()

func _recruit() -> void:
	_note("New companies join at level 1. Pick for the battle ahead: spears and pikes hold, heavy foot and cavalry break lines, skirmishers and archers soften them first.")
	var g := _grid()
	for k: String in camp.data.unlocked:
		var d := DB.unit(k)
		var cost := camp.recruit_cost(k)
		var vb := _card(g, str(d.n), _dr(cost), UIKit.TERRA)
		vb.add_child(UIKit.label(CLS_ICON.get(d.cls, d.cls), 14, UIKit.MUTED))
		_stats(vb, int(d.hp), int(d.atk), int(d.def), int(d.mv), int(d.r[1]))
		var ds := UIKit.label(str(d.get("desc", "")), 14, UIKit.MUTED)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(ds)
		var b := UIKit.button("Recruit", func():
			if camp.recruit(k).size(): Audio.sfx("level"); camp.save()
			refresh(), 15)
		b.disabled = not camp.can_recruit(k)
		vb.add_child(b)

func _stores() -> void:
	_note("Any company can use one of these in battle after it moves, in place of its attack. The baggage train carries %d." % Campaign.SUP_MAX)
	var g := _grid()
	var S: Dictionary = DB.data().supplies
	for k: String in S:
		var d: Dictionary = S[k]
		var vb := _card(g, str(d.n), _dr(camp.sup_cost(k)), UIKit.GREEN)
		var ds := UIKit.label(str(d.d), 15, UIKit.CREAM)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(ds)
		vb.add_child(UIKit.label("In the baggage: %d" % int(camp.data.sup.get(k, 0)), 15, UIKit.MUTED))
		var b := UIKit.button("Buy", func():
			if camp.buy_sup(k): Audio.sfx("click"); camp.save()
			refresh(), 15)
		b.disabled = not camp.can_buy_sup(k)
		vb.add_child(b)

func _hero() -> void:
	var H: Dictionary = camp.data.hero
	var ranks: Array = DB.data().ranks
	var rk: Dictionary = ranks[0]
	var next: Dictionary = {}
	for r in ranks:
		if int(r.lvl) <= int(H.lvl): rk = r
		elif next.is_empty(): next = r
	var g := _grid()
	g.columns = 1
	var vb := _card(g, "%s, %s" % [camp.data.name, rk.n], "Level %d" % int(H.lvl), UIKit.GOLD)
	var t := "%s. Command %d a turn, radius %d." % [str(rk.d).trim_suffix("."), int(rk.cp) + (1 if "c4" in H.skills else 0), int(rk.rad) + (1 if "c1" in H.skills else 0)]
	if not next.is_empty(): t += " Next rank, %s, at level %d." % [next.n, int(next.lvl)]
	var tl := UIKit.label(t, 15, UIKit.MUTED)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tl)
	_xp_bar(vb, float(H.xp) / 100.0)
	var r := UIKit.rich(16)
	r.text = "Strength [b]%d[/b]   Attack [b]%d[/b]   Defence [b]%d[/b]   Skill points [color=#eabd45][b]%d[/b][/color]" % [int(H.hp), int(H.atk), int(H.def), int(H.sp)]
	vb.add_child(r)
	var tree := SkillTree.new()
	tree.hero_name = camp.data.name
	tree.pick = _pick
	tree.known = func() -> Array: return camp.data.hero.skills
	tree.points = func() -> int: return int(camp.data.hero.sp)
	tree.learn = func(k: String) -> bool:
		if not camp.learn(k): return false
		_pick = k
		camp.save()
		_later()
		return true
	tree.forget = func(): camp.unlearn_all(); Audio.sfx("click"); camp.save(); _later()
	_body.add_child(tree)

var _pick := ""
## the numbers over the tree change with it
func _later() -> void: (func(): refresh()).call_deferred()

## a company's own tree, on a page of its own
func show_drills(r: Dictionary) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.98), UIKit.GOLD, 2, 14, 20))
	cc.add_child(p)
	var fill: Callable
	fill = func(self_fill: Callable) -> void:
		for c in p.get_children(): c.queue_free()
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 12)
		p.add_child(vb)
		var hb := HBoxContainer.new()
		vb.add_child(hb)
		var t := UIKit.title("%s, level %d" % [r.get("name", DB.unit(r.t).n), int(r.lvl)], 27)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(t)
		hb.add_child(UIKit.button("Close", func(): shade.queue_free(); refresh(), 17))
		vb.add_child(MenScreen.text("One doctrine from each pair. Changing your mind later costs %s drachmae of drill." % _dr(Campaign.RETRAIN), 16, UIKit.MUTED))
		var bd := DrillBoard.new(r)
		bd.on_pick = func(tier: int, k: String, swap: bool):
			if camp.teach(r, tier, k): Audio.sfx("level"); camp.save()
			elif swap: Audio.sfx("thud")
			self_fill.call(self_fill)
			_money.text = "%s drachmae" % _dr(int(camp.data.talents))
		bd.on_promote = func(k: String): camp.promote(r, k); Audio.sfx("level"); camp.save(); self_fill.call(self_fill)
		vb.add_child(bd)
		var old: Array = r.get("tr", []).filter(func(k: String) -> bool: return not DB.drills(DB.unit(r.t).cls).any(func(pr: Array) -> bool: return k in pr))
		if old.size(): vb.add_child(MenScreen.text("Learned earlier: " + ". ".join(old.map(func(k: String) -> String: return "%s (%s)" % [DB.trait_def(k).n, str(DB.trait_def(k).d).trim_suffix(".")])), 15, UIKit.GREEN))
	fill.call(fill)
