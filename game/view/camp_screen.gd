class_name CampScreen
extends Control
## The camp between battles: who marches, who you hire, what the baggage carries, and Menon's rank and skills. It is
## laid round the edges of the next battlefield, where the army already stands. Pick a company and the camera goes
## to its men; send one to rest and it leaves the line.

signal march
signal to_title
signal scouting(on: bool)
signal came_home                    ## somebody has been paid for and is walking in

var camp: Campaign
var view: BattleView = null         ## the field behind, with the army on it
var remake := Callable()            ## makes that field's battle again after the army has changed
var tab := "army"
var next_name := ""
var sel := ""                       ## the company picked, by its uid
var want := ""                      ## the kind of company you're thinking of hiring
var _top: PanelContainer
var _money: Label
var _tabs: HBoxContainer
var _go: Button
var _panel: PanelContainer          ## the list
var _scroll: ScrollContainer
var _body: VBoxContainer
var _sheet: PanelContainer          ## the one picked
var _sheet_scroll: ScrollContainer
var _sheet_box: VBoxContainer
var _mid: VBoxContainer             ## over the open middle: the scouts' count
var _talk: VBoxContainer            ## and a captain with something to ask
var _back: Button
var coins: CoinTable                ## Ptolemy's count of the king's charges, in the bottom right corner
var _foot: HBoxContainer
var _rows: VBoxContainer            ## the top bar: one row, and a second for the tabs on a narrow screen
var _line := ""                     ## who stands on the field now

const CLS_ICON := {"heavy": "Heavy foot", "spear": "Spears", "pike": "Pikes", "skirm": "Skirmishers", "missile": "Missiles",
	"cav": "Cavalry", "lcav": "Light horse", "ele": "Elephants", "chariot": "Chariots", "siege": "Engine", "hero": "Officer"}
const PAD := 14.0
const HURT := Color("#f08a78")

func _init(c: Campaign, next_chapter: String) -> void:
	camp = c
	next_name = next_chapter

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = _box()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	_top.add_child(_rows)
	_rows.add_child(head)
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tvb.add_theme_constant_override("separation", -3)
	head.add_child(tvb)
	var name := UIKit.title("Camp", 26)
	tvb.add_child(name)
	var nx := UIKit.label("Next: " + next_name, 16, UIKit.MUTED)
	nx.clip_text = true
	nx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nx.tooltip_text = next_name
	nx.mouse_filter = Control.MOUSE_FILTER_PASS
	tvb.add_child(nx)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tabs)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 6)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse.tooltip_text = "Drachmae in the war chest"
	head.add_child(purse)
	purse.add_child(Icons.rect("coins", 22, UIKit.GOLD))
	_money = UIKit.label("", 21, UIKit.GOLD, UIKit.bold_font)
	purse.add_child(_money)
	_go = UIKit.main_button("March", func(): Audio.sfx("order"); march.emit(), 22)
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_go)

	_panel = _box()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = _column(_scroll)
	_foot = HBoxContainer.new()
	var foot := _foot
	foot.add_theme_constant_override("separation", 8)
	vb.add_child(foot)
	for x: Array in [["See the field", func(): _scout(true)], ["Save and leave", func(): camp.save(); to_title.emit()]]:
		var b := UIKit.button(x[0], x[1], 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)

	_sheet = _box()
	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sheet.add_child(_sheet_scroll)
	_sheet_box = _column(_sheet_scroll)
	_mid = VBoxContainer.new()
	_talk = VBoxContainer.new()
	for m: VBoxContainer in [_mid, _talk]:
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(m)
	coins = CoinTable.new(camp)
	add_child(coins)
	_back = UIKit.button("Back to camp", func(): _scout(false), 20)
	_back.custom_minimum_size = Vector2(180, 50)
	_back.visible = false
	add_child(_back)
	_line = _who()
	get_viewport().size_changed.connect(refresh)
	refresh()
	_settle()

func _box() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.9), Color(UIKit.TERRA, 0.5), 1, 10, 12))
	add_child(p)
	return p

func _column(sc: ScrollContainer) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v

## no room for a list, the men and a sheet side by side: the sheet opens inside the list
func _slim() -> bool: return get_viewport_rect().size.x < 1000

func _side() -> float: return clampf(get_viewport_rect().size.x * 0.27, 330.0, 420.0)

func _layout() -> void:
	var vs := get_viewport_rect().size
	var slim := _slim()
	_top.position = Vector2(PAD, PAD)
	_top.size = Vector2(vs.x - PAD * 2, 0)
	var y := PAD * 2 + _top.get_combined_minimum_size().y
	var full := tab == "hero" or slim
	_panel.position = Vector2(PAD, y)
	_panel.size = Vector2(vs.x - PAD * 2 if full else _side(), vs.y - y - PAD)
	_sheet.size.x = _side()
	_sheet.position = Vector2(vs.x - _side() - PAD, y)
	if coins.get_parent() == self:
		coins.size = Vector2(_side(), 0)
		coins.position = vs - coins.size - Vector2(PAD, PAD)
	_back.position = Vector2(vs.x - _back.size.x - 20, vs.y - _back.size.y - 20)

## panels as tall as what's in them, once the text has wrapped
func _process(_d: float) -> void:
	if not _top.visible: return
	_layout()
	_frames += 1
	if _frames < 4: _still_from = Time.get_ticks_msec()
	_wake_answers()
	var vs := get_viewport_rect().size
	var y := _sheet.position.y
	if _sheet.visible:
		_sheet_scroll.custom_minimum_size.y = minf(_sheet_box.get_combined_minimum_size().y, vs.y - y - PAD - 26 - (coins.size.y + 10 if coins.visible else 0.0))
		_sheet.size.y = 0
	var x0 := PAD * 2 + _side()
	var w := vs.x - x0 * 2
	_mid.position = Vector2(x0, y)
	_mid.size = Vector2(w, 0)
	# (on a phone the king's table is wider than the column over it)
	var tw := minf(w, coins.position.x - PAD - x0) if coins.visible and coins.get_parent() == self else w
	_talk.size = Vector2(minf(tw, 640.0), 0)
	_talk.position = Vector2(x0 + (tw - _talk.size.x) * 0.5, vs.y - PAD - _talk.get_combined_minimum_size().y)

## hide the camp to look over the battlefield ahead; the camera can be moved while it's hidden
func _scout(on: bool) -> void:
	for c: Control in [_top, _panel, _mid, _talk, coins]: c.visible = not on
	_sheet.visible = false
	_back.visible = on
	if on and view: view.camp_view()
	scouting.emit(on)
	if not on: refresh()

# ------------------------------------------------------------------ the field behind

func _who() -> String:
	var out := []
	for r: Dictionary in camp.data.roster: if r.get("dep", true): out.append("%s/%s/%d" % [r.uid, r.t, Company.short(r)])
	return ",".join(out)

func _rec(uid: String) -> Dictionary:
	for r: Dictionary in camp.data.roster: if r.uid == uid: return r
	return {}

## the army on the field follows the list
func _settle(look := true) -> void:
	if not view: return
	var now := _who()
	if now != _line and remake.is_valid():
		_line = now
		view.line_up(remake.call())
	if not look: return
	if tab == "recruit" and want != "": view.show_guest(want); return
	if tab == "army" and sel != "":
		for u in view.b.units:
			if u.side == "A" and u.rec is Dictionary and not u.hero and u.rec.get("uid", "") == sel: view.look_over(u); return
	view.camp_view()

## a click on the men themselves picks their company
func _unhandled_input(e: InputEvent) -> void:
	if not view or not _top.visible or tab != "army": return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		var u := view.company_near(e.position)
		if u and u.rec is Dictionary and u.rec.has("uid"): _pick_company(u.rec.uid)

func _pick_company(uid: String) -> void:
	sel = uid
	refresh()
	_settle()

func _go_tab(t: String) -> void:
	tab = t
	if t == "recruit" and want == "" and camp.data.unlocked.size() and not _slim(): want = camp.data.unlocked[0]
	_scroll.scroll_vertical = 0
	refresh()
	_settle()

# ------------------------------------------------------------------ drawing

func _empty(box: Control) -> void:
	for c in box.get_children(): box.remove_child(c); c.queue_free()

func refresh() -> void:
	_money.text = _dr(int(camp.data.talents))
	_go.custom_minimum_size = Vector2(84 if _slim() else 140, 48)
	_foot.visible = tab != "hero"       # the tree needs the height
	_empty(_tabs)
	var narrow := get_viewport_rect().size.x < 760
	var home: Node = _rows if narrow else _rows.get_child(0)
	if _tabs.get_parent() != home: _tabs.reparent(home, false)
	if not narrow: home.move_child(_tabs, 1)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if tab == "hero" and _slim() else ScrollContainer.SCROLL_MODE_DISABLED
	var pts := int(camp.data.hero.sp)
	for t in [["army", "Army"], ["recruit", "Recruit"], ["stores", "Stores"], ["hero", str(camp.data.name) + (" (%d)" % pts if pts > 0 else "")]]:
		var b := UIKit.button(t[1], func(): _go_tab(t[0]), 14 if _slim() else 18)
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(0 if _slim() else 96, 40)
		if tab == t[0]: b.add_theme_color_override("font_color", UIKit.GOLD)
		if t[0] == "hero" and pts > 0: b.tooltip_text = "%d skill point%s to spend" % [pts, "" if pts == 1 else "s"]
		_tabs.add_child(b)
	# on a narrow screen the table stands at the foot of the list of companies
	if coins.get_parent() != self: coins.reparent(self, false)
	_answers = null
	for x: Control in [_body, _sheet_box, _mid, _talk]: _empty(x)
	match tab:
		"army": _army()
		"recruit": _recruit()
		"stores": _stores()
		"hero": _hero()
	coins.visible = tab != "hero" and (tab == "army" or not _slim())
	if _slim() and tab == "army": coins.reparent(_body, false)
	_sheet.visible = _sheet_box.get_child_count() > 0 and not _slim()
	if _sheet.visible: _count()
	if tab == "army" and GamesStrip.due(camp): _games()
	_layout()

## the Funeral Games as they stand, over the middle. On a narrow screen they head the list
func _games() -> void:
	var g := GamesStrip.new(camp)
	var home: Control = _body if _slim() else _mid
	home.add_child(g)
	home.move_child(g, 0)
	g.wing_given.connect(func(_id: String) -> void: camp.save(); refresh(); _settle(false))

static func _dr(n: int) -> String:
	var s := str(n * 10)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

const SHUT := "The towns of Italy have shut their gates to you, because of the men you killed at Caudium. Nobody here will find you new men or sell you supplies until Rome is beaten."

func _note(text: String) -> void: _body.add_child(MenScreen.text(text, 16, UIKit.MUTED))

func _heading(box: Control, text: String, col := UIKit.GOLD) -> void: box.add_child(UIKit.title(text, 19, col))

## a name and a line under it, for the middle of a row
func _two(row: UIKit.PickRow, name: String, under: String, col := UIKit.CREAM) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.hbox.add_child(v)
	var t := UIKit.title(name, 18, col)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(t)
	if under != "":
		var l := UIKit.label(under, 15, UIKit.MUTED)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	return v

func _sheet_to() -> VBoxContainer:
	if not _slim(): return _sheet_box
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE2, 0.7), Color(UIKit.GOLD, 0.5), 1, 7, 12))
	_body.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v

func _stats(box: Container, d: Dictionary, hp: int, atk: int, def: int) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	UIKit.stat(v, "Strength", str(hp), hp / 180.0, UIKit.GREEN)
	UIKit.stat(v, "Attack", str(atk), atk / 40.0)
	UIKit.stat(v, "Defence", str(def), def / 26.0)
	UIKit.stat(v, "Move", str(int(d.mv) / 2), int(d.mv) / 16.0, Color("#c9b48c"))
	if int(d.r[1]) > 1: UIKit.stat(v, "Range", str(int(d.r[1])), int(d.r[1]) / 5.0, Color("#6fb6e8"))

## what the scouts have counted on the far side, coloured by how the picked company would fare against each kind
func _count() -> void:
	if not view: return
	var n := {}
	for u in view.b.units:
		if u.side == "B" and (u.alive() or u.hid) and u.cls != "hero": n[u.cls] = int(n.get(u.cls, 0)) + 1
	if n.is_empty(): return
	var mine := ""
	if tab == "army" and not _rec(sel).is_empty(): mine = DB.unit(_rec(sel).t).cls
	elif tab == "recruit" and want != "": mine = DB.unit(want).cls
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.82), Color(UIKit.TERRA, 0.4), 1, 10, 8))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)
	hb.add_child(UIKit.label("The scouts count", 16, UIKit.MUTED))
	var good := []
	var bad := []
	for c: String in n:
		var col := UIKit.CREAM
		if mine != "":
			if DB.counter(mine, c) >= 1.2: col = UIKit.GREEN; good.append(str(CLS_ICON.get(c, c)).to_lower())
			elif DB.counter(c, mine) >= 1.2: col = HURT; bad.append(str(CLS_ICON.get(c, c)).to_lower())
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 4)
		one.tooltip_text = CLS_ICON.get(c, c)
		hb.add_child(one)
		one.add_child(UIKit.label(str(n[c]), 18, col, UIKit.bold_font))
		one.add_child(Icons.rect("c_" + c, 22, col))
	if good.size() or bad.size():
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_theme_constant_override("separation", 14)
		v.add_child(r)
		if good.size(): r.add_child(UIKit.label("Beats their " + " and ".join(good.slice(0, 2)), 15, UIKit.GREEN))
		if bad.size(): r.add_child(UIKit.label("Fears their " + " and ".join(bad.slice(0, 2)), 15, HURT))
	# and what the last pursuit has done to this battle
	for x: Array in AfterBreak.camp_notes(view.b.scenario):
		var l := UIKit.label(x[0], 15, UIKit.GREEN if x[1] else Color("#e5a184"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
		v.add_child(l)

## Somebody wants an answer before the next battle: an envoy with a price, a marshal with half a bone, or a captain. One of them
## at a time, and marching without an answer is an answer. `ways` are [words, called when picked]
func _card(face: Control, head: String, words: Array, ways: Array, small := "") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.92), Color(UIKit.GOLD, 0.8), 1, 10, 12))
	(_body if _slim() else _talk).add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	p.add_child(hb)
	hb.add_child(face)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)
	vb.add_child(MenScreen.text(head, 16, UIKit.GOLD))
	for w: String in words: if w != "": vb.add_child(MenScreen.text(w, 19 if small != "" else 16))
	if small != "": vb.add_child(MenScreen.text(small, 15, UIKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	vb.add_child(row)
	for o: Array in ways:
		var b := UIKit.button(o[0], o[1], 17 if small != "" else 15)
		b.custom_minimum_size.x = 130
		if o.size() > 2 and not o[2]: b.disabled = true
		row.add_child(b)
		if _running_on(): b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_answers = row

var _answers: Control = null        ## the buttons 1 and 2 press

## Whoever clicks his way through the evening's talk is still clicking when the camp opens, and the answers to a marshal lie
## where the talk was. They take no notice of the mouse until it has been let alone for a moment
var _still_from := Time.get_ticks_msec()
var _frames := 0                    ## the first few take a while, and nothing can be read before they've been drawn
func _running_on() -> bool: return Time.get_ticks_msec() - _still_from < UIKit.RUN_ON
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and _running_on(): _still_from = Time.get_ticks_msec()
func _wake_answers() -> void:
	if not is_instance_valid(_answers) or _running_on(): return
	for b: Control in _answers.get_children(): b.mouse_filter = Control.MOUSE_FILTER_STOP

func _ask() -> void:
	if _envoy() or _favour(): return
	var a := Asks.today(camp)
	if a.is_empty(): return
	var r := Asks.rec(camp, a)
	var ans := int(a.ans)
	var ways := []
	for o in [[true, "I promise", 1], [false, "Not this time", -1]]:
		if ans == o[2]: continue
		ways.append([o[1] if ans == 0 else "Change your mind", func():
			Asks.answer(camp, o[0])
			Audio.sfx("level" if o[0] else "click"); camp.save(); refresh()])
	_card(MenScreen.medal(Company.face(r), 52 if _slim() or ans != 0 else 76, r.get("wr", []).size()), "Captain %s, %s" % [Company.title(r), r.get("name", DB.unit(r.t).n)],
		[Asks.words(camp, a) if ans == 0 else "You promised. " + Asks.terms(a).get_slice(" Say no", 0) if ans > 0 else "You told him no."], ways, Asks.terms(a) + " Marching without an answer counts as a no." if ans == 0 else "")

## Carthage has the rearguard and wants money for it
func _envoy() -> bool:
	var t := Retreat.tonight(camp)
	if t.is_empty() or not t.ask: return false
	var who: String = t.cap if t.cap != "" else t.n
	_card(MenScreen.medal("envoy", 52 if _slim() else 76), "The envoy from Carthage", ["A thousand drachmae for %s and what's left of the company." % who],
		[["Pay %s" % _dr(int(t.price)), func() -> void: _ransom(true), t.can], ["Send him away", func() -> void: _ransom(false)]],
		"They come back tonight at half strength. Send him away and they don't come back." + ("" if t.can else " You haven't got a thousand."))
	return true

func _ransom(pay: bool) -> void:
	if not Retreat.answer(camp, pay): return
	Audio.sfx("coin_cup" if pay else "click")
	camp.save()
	refresh()
	_settle(false)
	came_home.emit()

## a marshal calls in the half bone you owe him
func _favour() -> bool:
	var f := Rivals.today(camp)
	if f.is_empty(): return false
	var id: String = f.id
	var ans := int(f.ans)
	var say := func(yes: bool) -> void:
		Rivals.answer(camp, yes)
		_said = GamesTalk.answered(camp, id, yes)
		Audio.sfx("order" if yes else "click"); camp.save(); refresh()
	var head: String = "%s calls in his half bone" % Rivals.NAMES[id] if ans == 0 else Rivals.NAMES[id]
	if ans == 0:
		var words := Story.heard(GamesTalk.ask(camp), camp.data.flags).filter(func(l: Dictionary) -> bool: return l.c == id).map(func(l: Dictionary) -> String: return str(l.t).replace("{H}", camp.data.name))
		_card(MenScreen.medal(id, 52 if _slim() else 76), head, words, [["All right", say.bind(true)], ["No", say.bind(false)]], Rivals.terms(id) + " Marching without an answer is a no.")
	else:
		var back: String = str(_said.get("t", "")).replace("{H}", camp.data.name)
		_card(MenScreen.medal(id, 52), head, ["\"%s\"" % back if back != "" else "", Rivals.ASKS[id] + " You said yes." if ans > 0 else "You said no. The army starts %d morale down." % Rivals.COST], [["Change your mind", say.bind(ans < 0)]])
	return true

var _said := {}                     ## what he said to your answer

func _answer_key(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo() or not _top.visible or not is_visible_in_tree() or tab != "army" or not is_instance_valid(_answers): return
	var i := [KEY_1, KEY_2, KEY_KP_1, KEY_KP_2].find((e as InputEventKey).keycode)
	if i < 0 or i % 2 >= _answers.get_child_count() or _answers.is_queued_for_deletion(): return
	var b: Button = _answers.get_child(i % 2)
	if not b.disabled: get_viewport().set_input_as_handled(); b.pressed.emit()

func _army() -> void:
	_ask()
	if sel != "" and _rec(sel).is_empty(): sel = ""
	if sel == "" and not _slim() and camp.data.roster.size(): sel = camp.data.roster[0].uid
	_heading(_body, "Marching, %d of %d" % [camp.deployed(), camp.slots()])
	if camp.shut_out(): _note(SHUT)
	var all := camp.fill_all_cost()
	if all > 0:
		var fb := UIKit.button("Fill the ranks for %s dr." % _dr(all), func():
			if camp.fill_all() > 0: Audio.sfx("level"); camp.save()
			refresh(); _settle(), 16)
		fb.disabled = int(camp.data.talents) <= 0
		fb.tooltip_text = UIKit.tip("New men for every company that marches. They cost money and know less than the men they replace.")
		_body.add_child(fb)
	var rest: Array = camp.data.roster.filter(func(r: Dictionary) -> bool: return not r.get("dep", true))
	for r: Dictionary in camp.data.roster: if r.get("dep", true): _company_row(r)
	_heading(_body, "Resting" if rest.size() else "Nobody is resting", UIKit.MUTED)
	if rest.is_empty(): _note("A company that sits out a battle gets all its men back. One that marches gets back half of those it loses.")
	for r: Dictionary in rest: _company_row(r)
	MenScreen.dead(_body, camp)

func _company_row(r: Dictionary) -> void:
	var d := DB.unit(r.t)
	var dep: bool = r.get("dep", true)
	var row := UIKit.PickRow.new(sel == r.uid)
	row.pressed.connect(func(): _pick_company("" if _slim() and sel == r.uid else str(r.uid)))
	_body.add_child(row)
	var m := MenScreen.medal(Company.face(r), 46, 0)
	if not dep: m.modulate = Color(0.75, 0.72, 0.7)
	row.hbox.add_child(m)
	var v := _two(row, str(r.get("name", d.n)), "%s, level %d" % [CLS_ICON.get(d.cls, d.cls), int(r.lvl)], UIKit.CREAM if dep else UIKit.MUTED)
	var sh := Company.short(r)
	if sh > 0 and dep:
		v.add_theme_constant_override("separation", 2)
		v.add_child(UIKit.meter(float(int(r.hp) - sh) / int(r.hp), HURT, 5))
	if Campaign.drills_due(r) or camp.promotions(r).size() > 0:
		var st := Icons.rect("star", 20, UIKit.GOLD)
		st.mouse_filter = Control.MOUSE_FILTER_PASS
		st.tooltip_text = "Ready to learn a drill"
		row.hbox.add_child(st)
	if sel == r.uid: _company(r)

## everything about the company you picked, and what you can do with it
func _company(r: Dictionary) -> void:
	var box := _sheet_to()
	var d := DB.unit(r.t)
	var dep: bool = r.get("dep", true)
	var nm := UIKit.title(str(r.get("name", d.n)), 25)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not _slim(): box.add_child(nm)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 12)
	box.add_child(ch)
	ch.add_child(MenScreen.medal(Company.face(r), 78, r.get("wr", []).size()))
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 1)
	ch.add_child(cv)
	cv.add_child(MenScreen.text("Captain " + Company.title(r), 17))
	cv.add_child(MenScreen.text("%s. %s" % [Company.NATURES[r.cap.nat].n, Company.NATURES[r.cap.nat].d], 16, UIKit.GREEN))
	var kills := int(r.get("kills", 0))
	var past := "Has broken %d compan%s" % [kills, "y" if kills == 1 else "ies"] if kills else "Hasn't broken anyone yet"
	if int(r.get("fallen", 0)): past += ", and been broken %s" % ("once" if int(r.fallen) == 1 else "%d times" % int(r.fallen))
	cv.add_child(MenScreen.text(past + "." + (" Known as " + str(r.epi) + "." if r.has("epi") else ""), 16, UIKit.MUTED))
	var xp := HBoxContainer.new()
	xp.add_theme_constant_override("separation", 10)
	box.add_child(xp)
	xp.add_child(UIKit.label("Level %d" % int(r.lvl), 16, UIKit.GOLD, UIKit.bold_font))
	xp.add_child(UIKit.meter(float(r.get("xp", 0)) / 100.0, UIKit.GOLD, 6))
	xp.tooltip_text = "%d of 100 experience toward the next level" % int(r.get("xp", 0))
	_stats(box, d, int(r.hp), int(r.atk), int(r.def))
	for k in r.get("tr", []):
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 8)
		one.tooltip_text = UIKit.tip(DB.trait_def(k).d)
		one.add_child(Icons.rect(DB.trait_def(k).ic, 20, UIKit.GREEN))
		one.add_child(UIKit.label(DB.trait_def(k).n, 16, UIKit.GREEN))
		box.add_child(one)
	var sh := Company.short(r)
	if sh > 0:
		var x := Company.fill_xp(r)
		box.add_child(MenScreen.text("Marches with %d of %d men." % [int(r.hp) - sh, int(r.hp)] if dep else "Everyone will be back after this battle.", 16, HURT if dep else UIKit.GREEN))
		if dep and not camp.shut_out():
			var nb := UIKit.button("New men for %s dr.%s" % [_dr(Company.fill_cost(r)), " and %d xp" % x if x else ""], func():
				var c := Company.fill_cost(r)
				if c > int(camp.data.talents): return
				camp.data.talents = int(camp.data.talents) - c
				Company.fill(r)
				Audio.sfx("click"); camp.save(); refresh(); _settle(), 16)
			nb.disabled = Company.fill_cost(r) > int(camp.data.talents)
			box.add_child(nb)
	var due := Campaign.drills_due(r) or camp.promotions(r).size() > 0
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	box.add_child(hb)
	var tb := UIKit.button("Drill", func(): show_drills(r), 17)
	tb.tooltip_text = "The company's own tree: drills and promotion"
	if due:
		tb = UIKit.main_button("Choose a drill", func(): show_drills(r), 17)
		tb.tooltip_text = "There is something new for them to learn"
	hb.add_child(tb)
	hb.add_child(UIKit.button("Record", func(): show_record(r), 17))
	for b: Button in hb.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var full := not dep and camp.deployed() >= camp.slots()
	var db := UIKit.button("Rest them this battle" if dep else "March with us", func():
		if camp.toggle_dep(r): Audio.sfx("order"); camp.save()
		refresh(); _settle(), 17)
	db.disabled = full
	box.add_child(db)
	if full: box.add_child(MenScreen.text("The line is full. Rest another company first.", 15, UIKit.MUTED))

func show_record(r: Dictionary) -> void:
	var m := MenScreen.new()
	get_parent().add_child(m)
	await m.record(r)
	Audio.sfx("click")
	m.queue_free()

func _recruit() -> void:
	_heading(_body, "Companies for hire")
	var full := camp.deployed() >= camp.slots()
	_note("They join at level 1" + (" and wait in reserve, because the line is full." if full else " and march with you."))
	for k: String in camp.data.unlocked:
		var d := DB.unit(k)
		var row := UIKit.PickRow.new(want == k)
		row.pressed.connect(func(): want = "" if _slim() and want == k else k; refresh(); _settle())
		_body.add_child(row)
		row.hbox.add_child(UIKit.tile("c_" + str(d.cls), 44))
		_two(row, str(d.n), CLS_ICON.get(d.cls, d.cls))
		row.hbox.add_child(UIKit.price(_dr(camp.recruit_cost(k)), camp.can_recruit(k)))
		if want == k: _for_hire(k)

func _for_hire(k: String) -> void:
	var box := _sheet_to()
	var d := DB.unit(k)
	if not _slim(): box.add_child(UIKit.title(str(d.n), 25))
	box.add_child(MenScreen.text(str(d.get("desc", "")), 17))
	_stats(box, d, int(d.hp), int(d.atk), int(d.def))
	var beats := FieldSetup._beats(d.cls)
	if beats != "": box.add_child(MenScreen.text(beats, 16, UIKit.GREEN))
	var cost := camp.recruit_cost(k)
	var b := UIKit.main_button("Hire for %s dr." % _dr(cost), func():
		var r := camp.recruit(k)
		if r.is_empty(): return
		Audio.sfx("level"); camp.save()
		refresh(); _settle(), 18)
	b.disabled = not camp.can_recruit(k)
	box.add_child(b)
	if b.disabled: box.add_child(MenScreen.text("You need %s more." % _dr(cost - int(camp.data.talents)) if cost > int(camp.data.talents) else "You have as many companies as you can feed.", 15, HURT))

func _stores() -> void:
	_heading(_body, "In the baggage, %d of %d" % [camp.sup_count(), Campaign.SUP_MAX])
	_note("Any company can use one of these in battle after it moves, in place of its attack.")
	if camp.shut_out(): _note(SHUT)
	var S: Dictionary = DB.data().supplies
	for k: String in S:
		var d: Dictionary = S[k]
		var have := int(camp.data.sup.get(k, 0))
		var row := UIKit.PickRow.new(false, false)
		row.live = false
		_body.add_child(row)
		row.hbox.add_child(UIKit.tile(k, 48))
		var v := _two(row, str(d.n), "")
		v.add_child(MenScreen.text(str(d.d), 16, UIKit.MUTED))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		v.add_child(hb)
		var hl := UIKit.label("You have %d" % have, 16, UIKit.GOLD if have else UIKit.MUTED, UIKit.bold_font)
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(hl)
		var b := UIKit.button("Buy for %s dr." % _dr(camp.sup_cost(k)), func():
			if camp.buy_sup(k): Audio.sfx("click"); camp.save()
			refresh(), 16)
		b.disabled = not camp.can_buy_sup(k)
		hb.add_child(b)

func _hero() -> void:
	var H: Dictionary = camp.data.hero
	var ranks: Array = DB.data().ranks
	var rk: Dictionary = ranks[0]
	var next: Dictionary = {}
	for r in ranks:
		if int(r.lvl) <= int(H.lvl): rk = r
		elif next.is_empty(): next = r
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	_body.add_child(top)
	top.add_child(MenScreen.medal("menon", 58))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 1)
	top.add_child(vb)
	var first := HFlowContainer.new()
	first.add_theme_constant_override("h_separation", 18)
	vb.add_child(first)
	first.add_child(UIKit.title("%s, %s" % [camp.data.name, rk.n], 24))
	var r := UIKit.label("Level %d.  Strength %d.  Attack %d.  Defence %d." % [int(H.lvl), int(H.hp), int(H.atk), int(H.def)], 17, UIKit.CREAM)
	r.size_flags_vertical = Control.SIZE_SHRINK_END
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.tooltip_text = "%d of 100 experience toward the next level" % int(H.xp)
	first.add_child(r)
	var t := "%s. Command %d a turn, reaching %d hexes." % [str(rk.d).trim_suffix("."), int(rk.cp) + (1 if "c4" in H.skills else 0), int(rk.rad) + (1 if "c1" in H.skills else 0)]
	if not next.is_empty(): t += " Next rank, %s, at level %d." % [next.n, int(next.lvl)]
	vb.add_child(MenScreen.text(t, 16, UIKit.MUTED))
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

var _drills: Control = null         ## the drill page, while it is open
func _close_drills() -> void:
	if not is_instance_valid(_drills): return
	_drills.queue_free()
	_drills = null
	refresh()
	_settle()

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE) or not is_instance_valid(_drills):
		if not is_instance_valid(_drills): _answer_key(e)
		return
	get_viewport().set_input_as_handled()
	Audio.sfx("click")
	_close_drills()

## a company's own tree, on a page of its own
func show_drills(r: Dictionary) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_drills = shade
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
		hb.add_child(UIKit.button("Close", _close_drills, 17))
		vb.add_child(MenScreen.text("One drill from each pair. Changing your mind later costs %s drachmae." % _dr(Campaign.RETRAIN), 16, UIKit.MUTED))
		var bd := DrillBoard.new(r)
		bd.on_pick = func(tier: int, k: String, swap: bool):
			if camp.teach(r, tier, k): Audio.sfx("level"); camp.save()
			elif swap: Audio.sfx("thud")
			self_fill.call(self_fill)
			_money.text = _dr(int(camp.data.talents))
		bd.on_promote = func(k: String): camp.promote(r, k); Audio.sfx("level"); camp.save(); self_fill.call(self_fill)
		vb.add_child(bd)
		var old: Array = r.get("tr", []).filter(func(k: String) -> bool: return not DB.drills(DB.unit(r.t).cls).any(func(pr: Array) -> bool: return k in pr))
		if old.size(): vb.add_child(MenScreen.text("Learned earlier: " + ". ".join(old.map(func(k: String) -> String: return "%s (%s)" % [DB.trait_def(k).n, str(DB.trait_def(k).d).trim_suffix(".")])), 15, UIKit.GREEN))
	fill.call(fill)
