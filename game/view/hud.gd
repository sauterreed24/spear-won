class_name Hud
extends Control
## The battle interface: top bar, unit card, orders, the strike forecast, dialogue, banners, the chronicle
## and choice boxes. It shows what BattleView tells it and calls back; it never changes the rules itself.

signal command_pressed(k: String)
signal company_pressed(id: int)
signal end_turn_pressed
signal menu_pressed
signal dialogue_done
signal choice_made(i: int)

var top: PanelContainer
var turn_l: Label
var obj_l: Label
var pips: Control
var _cp := 0
var _cp_max := 3
var dlg_catch: Control
var end_btn: Button
var threat_btn: Button
var speed_btn: Button
var log_btn: Button
var warn: PanelContainer
var warn_l: Label

var card: PanelContainer
var card_box: VBoxContainer
var actp: PanelContainer
var actions: HFlowContainer
var forecast: PanelContainer
var fc_box: VBoxContainer
var tip: PanelContainer
var tip_l: RichTextLabel

var dlg: PanelContainer
var dlg_por: HBoxContainer
var dlg_name: Label
var dlg_text: RichTextLabel
var dlg_hint: Label
var _lines: Array = []
var _li := 0
var hero_name := "Menon"

var ban: VBoxContainer
var ban_t: Label
var ban_s: Label
var _ban_tw: Tween

var chron: PanelContainer
var chron_text: RichTextLabel

var modal: Control
var narrow := false
var auto := false   ## tests and the bot: dialogue and choices answer themselves
var talk_only := false   ## outside battle (the camp): only dialogue, choices and banners

func _ready() -> void:
	UIKit.init()
	theme = UIKit.theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top()
	_build_card()
	_build_forecast()
	_build_tip()
	_build_chron()
	_build_banner()
	_build_dialogue()
	if talk_only:
		for c in [top, tools, ord, actp, card, forecast, tip, chron, warn, army]: c.visible = false
		top.modulate.a = 0
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	_place_tools.call_deferred()
	var vs := get_viewport_rect().size
	position = Vector2.ZERO
	size = vs
	dlg_catch.position = Vector2.ZERO
	dlg_catch.size = vs
	narrow = vs.x < 760
	var pad := 10.0
	top.position = Vector2(pad, pad)
	top.size = Vector2.ZERO
	threat_btn.text = "" if _slim or vs.x < 1100 else "Danger"
	log_btn.text = "" if _slim or vs.x < 1100 else "Chronicle"
	favour_btn.text = "" if vs.x < 1100 else "Favours"
	tools.size = Vector2.ZERO
	tools.position = Vector2(vs.x - tools.get_combined_minimum_size().x - pad, pad)
	obj_l.visible = not narrow
	var th := top.get_combined_minimum_size().y
	warn.position = Vector2(vs.x / 2 - warn.size.x / 2, th + pad * 2)
	var cw := minf(372.0, vs.x - pad * 2)
	card.custom_minimum_size.x = cw
	card.size = Vector2(cw, 0)
	card.position = Vector2(_card_x(), vs.y - card.get_combined_minimum_size().y - pad)
	var fw := minf(360.0, vs.x - pad * 2)
	forecast.custom_minimum_size.x = fw
	fc_words.custom_minimum_size.x = fw - forecast.get_theme_stylebox("panel").get_minimum_size().x - 14.0      # room for the bar at the side, if there is one
	forecast.size = Vector2(fw, 0)
	if narrow: forecast.position = Vector2(pad, th + pad * 2 + 40)
	else: forecast.position = Vector2(vs.x - fw - pad, th + pad * 2)
	chron.size = Vector2(minf(420.0, vs.x - pad * 2), minf(360.0, vs.y * 0.45))
	chron.position = Vector2(vs.x - chron.size.x - pad, th + pad * 2)
	var dw := minf(860.0, vs.x - pad * 2)
	dlg.custom_minimum_size.x = dw
	dlg.size = Vector2(dw, 0)
	dlg.position = Vector2((vs.x - dw) / 2, vs.y - dlg.get_combined_minimum_size().y - pad * 3)
	ban.position = Vector2(0, vs.y * 0.3)
	ban.size = Vector2(vs.x, 0)
	_place_modal()

## beside the roll in War, which has the edge of the screen to itself there
func _card_x() -> float: return 10.0 if narrow or not _in_war or not roll_shown else 66.0

func _place_tools() -> void:
	tools.size = Vector2.ZERO
	tools.position = Vector2(get_viewport_rect().size.x - tools.get_combined_minimum_size().x - 10.0, 10.0)

func _process(_d: float) -> void:
	# panels change height with their content; keep them anchored to their corners
	var vs := get_viewport_rect().size
	var pad := 10.0
	_place_modal()
	ord.size = Vector2.ZERO
	var os := ord.get_combined_minimum_size()
	ord.position = Vector2(vs.x - os.x - pad, vs.y - os.y - pad)
	var foot := vs.y - (os.y + pad if narrow else 0.0)
	card.position = Vector2(_card_x(), foot - card.get_combined_minimum_size().y - pad)
	card.size.y = 0
	roll.visible = roll_shown and not narrow and not talk_only and not dlg.visible and roll.get_child_count() > 0
	roll.position = Vector2(pad, maxf(maxf(roll_top, top.position.y + top.size.y + pad), corner.end.y + 8.0 if corner.has_area() else 0.0))
	_place_roll(vs)
	# the orders sit between the card and the corner
	actp.size = Vector2.ZERO
	var x0 := card.position.x + card.size.x + pad if card.visible and not narrow else pad
	var x1 := ord.position.x - pad if not narrow else vs.x - pad
	_fit_actions(x1 - x0 - 24.0)
	var asz := actp.get_combined_minimum_size()
	actp.position = Vector2(clampf((x0 + x1 - asz.x) * 0.5, x0, maxf(x0, x1 - asz.x)), foot - asz.y - pad if not narrow else card.position.y - asz.y - pad)
	tip.position = Vector2(vs.x - tip.size.x - pad, ord.position.y - tip.size.y - pad) if not narrow else Vector2(pad, top.size.y + pad * 2)
	if forecast.visible and tip.visible and tip.get_global_rect().intersects(forecast.get_global_rect()): tip.visible = false
	_place_army(vs)
	hint.position = _beside(hint, under_why())
	if hov.visible:
		var m := get_local_mouse_position() + Vector2(20, 16)
		hov.position = Vector2(minf(m.x, vs.x - hov.size.x - 6), minf(m.y, vs.y - hov.size.y - 6))
		if is_instance_valid(_hov_over) and _hov_over.get_parent() == roll: hov.position = Vector2(roll.global_position.x + roll.size.x + 8.0, clampf(_hov_over.global_position.y, 6.0, vs.y - hov.size.y - 6.0))
		elif is_instance_valid(_hov_over): hov.position = Vector2(clampf(_hov_over.global_position.x - global_position.x, 6.0, vs.x - hov.size.x - 6), actp.position.y - hov.size.y - 8)
	if dlg.visible:
		dlg.size.y = 0
		dlg.position.y = vs.y - dlg.get_combined_minimum_size().y - pad * 3
		# in the middle, unless that would lay it over the corner with End turn in it
		var mid := (vs.x - dlg.size.x) * 0.5
		dlg.position.x = mid if narrow or not ord.visible or ord.modulate.a < 0.1 else maxf(pad, minf(mid, ord.position.x - pad - dlg.size.x))
	var th := under()
	if not narrow: forecast.position.y = th
	_fit_forecast(ord.position.y - pad if not narrow else (card.position.y if card.visible else foot) - pad)
	chron.position.y = th
	warn.position = _beside(warn, maxf(th, hint.position.y + hint.size.y + pad) if hint.visible else under_why())
	_place_bubble()
	if narrow and card.visible: forecast.position.y = minf(forecast.position.y, card.position.y - forecast.get_combined_minimum_size().y - pad)

# ------------------------------------------------------------------ top bar

func _build_top() -> void:
	top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.78), Color(UIKit.TERRA, 0.45), 1, 10, 9))
	add_child(top)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	top.add_child(hb)
	turn_l = UIKit.title("Turn 1", 22)
	hb.add_child(turn_l)
	obj_l = UIKit.label("", 17, UIKit.CREAM)
	obj_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(obj_l)
	army = ArmyBar.new()
	add_child(army)
	# what the enemy's general has in hand, there only while he has any
	foe_l = HBoxContainer.new()
	foe_l.add_theme_constant_override("separation", 7)
	foe_l.mouse_filter = Control.MOUSE_FILTER_PASS
	foe_l.visible = false
	hb.add_child(foe_l)
	_foe_n = UIKit.label("", 14, UIKit.MUTED)
	_foe_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foe_l.add_child(_foe_n)
	_foe_d = Control.new()
	_foe_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foe_d.draw.connect(func() -> void:
		for i in _foe_mom:
			var c := Vector2(6 + i * 13, _foe_d.size.y / 2)
			_foe_d.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 0), c + Vector2(0, 6), c + Vector2(-5, 0)]), Color("#c25a48")))
	foe_l.add_child(_foe_d)
	# the small switches, out of the way in the other corner
	tools = PanelContainer.new()
	tools.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.78), Color(UIKit.TERRA, 0.45), 1, 10, 5))
	add_child(tools)
	# a button that comes or goes, or a longer word on one, and the row still ends at the edge of the screen
	tools.minimum_size_changed.connect(func() -> void: _place_tools.call_deferred())
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 5)
	tools.add_child(tb)
	# there only while one of the marshals owes you something
	favour_btn = _tool("bone", "Favours", "What the marshals owe you, and calling it in")
	favour_btn.visible = false
	tb.add_child(favour_btn)
	threat_btn = _tool("threat", "Danger", "Show what the enemy can strike next turn, and who he means to strike (T)")
	threat_btn.toggle_mode = true
	tb.add_child(threat_btn)
	log_btn = _tool("log", "Chronicle", "Everything that has happened in this battle")
	log_btn.pressed.connect(func(): chron.visible = not chron.visible)
	tb.add_child(log_btn)
	speed_btn = UIKit.button("Speed 1x", func(): pass, 15)
	speed_btn.tooltip_text = "How fast the battle is shown"
	tb.add_child(speed_btn)
	var menu_btn := UIKit.button("Menu", func(): menu_pressed.emit(), 15)
	menu_btn.tooltip_text = "Pause, change settings, or save and leave (Esc)"
	tb.add_child(menu_btn)
	_build_orders()
	warn = PanelContainer.new()
	warn.add_theme_stylebox_override("panel", _warn_box(false))
	warn_l = UIKit.label("", 18, UIKit.CREAM, UIKit.bold_font)
	warn.add_child(warn_l)
	warn.visible = false
	warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warn)
	hint = PanelContainer.new()
	hint.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.92), Color("#6fb6e8"), 2, 8, 10))
	hint_l = UIKit.label("", 18, UIKit.CREAM, UIKit.bold_font)
	hint.add_child(hint_l)
	hint.visible = false
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	hov = PanelContainer.new()
	hov.add_theme_stylebox_override("panel", UIKit.box(Color("#130d0a", 0.95), Color(UIKit.GOLD, 0.6), 1, 8, 9))
	hov_l = UIKit.rich(16)
	hov_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	hov.add_child(hov_l)
	hov.visible = false
	hov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hov.z_index = 6             # over the card and an open page, both of which are built after it
	add_child(hov)

var army: ArmyBar                ## both armies' heart, and his general's hand, in the middle at the top
## the first free line under the bars at the top
func under() -> float: return maxf(maxf(top.position.y + top.size.y, army.position.y + army.size.y if army.visible else 0.0) + 10.0, roll_top)
## and clear of the line that says why the count moved, while that is up
func under_why() -> float: return maxf(under(), army.why_end() + 6.0)
func _place_army(vs: Vector2) -> void:
	if not army.visible: return
	var left := maxf(top.position.x + top.size.x, war_end) + 8.0
	var right := tools.position.x - 8.0
	if army.war: army.fit(right - left)
	var w := army.size.x
	if right - left >= w: army.position = Vector2(clampf((vs.x - w) * 0.5, left, right - w), 10.0)
	else: army.position = Vector2(maxf(4.0, (vs.x - w) * 0.5), maxf(top.position.y + top.size.y, tools.position.y + tools.size.y) + 6.0)

var war_end := 0.0               ## where War's treasury ends, when it stands on the same line
## War needs the room on the top line for its treasury, so the small switches there are only their pictures
func slim(on: bool) -> void:
	if _slim == on: return
	_slim = on
	for t: Button in [threat_btn, log_btn]: t.text = ""
	top.size = Vector2.ZERO
	_place_tools()
var _slim := false

var foe_l: HBoxContainer         ## the enemy general's momentum
var _foe_n: Label
var _foe_d: Control
var _foe_mom := 0

## the name of the general against us
static func foe_general(b: Battle) -> String:
	for u in b.units: if u.side == "B" and u.boss != "" and u.alive(): return u.name
	return "Their general"

var tools: PanelContainer
var hint: PanelContainer
var hint_l: Label
var hov: PanelContainer
var hov_l: RichTextLabel

func _tool(ic: String, t: String, why: String) -> Button:
	var b := UIKit.button("", func(): pass, 15)
	b.text = t
	b.icon = Icons.tex(ic, 52)
	b.add_theme_constant_override("icon_max_width", 22)
	b.custom_minimum_size = Vector2(44, 38)
	b.tooltip_text = UIKit.tip(t + ". " + why)
	return b

## the bottom right corner: command, momentum and what it buys, and End turn
var ord: PanelContainer
var cmds: HFlowContainer
var laurels: Control
var _mom := 0

func _build_orders() -> void:
	ord = PanelContainer.new()
	ord.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.86), Color(UIKit.TERRA, 0.6), 1, 12, 12))
	add_child(ord)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	ord.add_child(vb)
	cmds = HFlowContainer.new()
	cmds.add_theme_constant_override("h_separation", 6)
	cmds.add_theme_constant_override("v_separation", 6)
	vb.add_child(cmds)
	_ord_box = vb
	var row := HBoxContainer.new()
	_ord_row = row
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	meters = VBoxContainer.new()
	meters.add_theme_constant_override("separation", 2)
	meters.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(meters)
	var cpb := HBoxContainer.new()
	cpb.tooltip_text = UIKit.tip("Command pays for orders. What you don't spend turns into momentum at the end of the turn.")
	cpb.mouse_filter = Control.MOUSE_FILTER_PASS
	meters.add_child(cpb)
	var cl := UIKit.label("Command", 15)
	cl.custom_minimum_size.x = 84
	cpb.add_child(cl)
	pips = Control.new()
	pips.custom_minimum_size = Vector2(150, 24)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(_draw_pips)
	cpb.add_child(pips)
	var mb := HBoxContainer.new()
	mb.tooltip_text = UIKit.tip("Momentum pays for the general's commands. You gain 1 for each company you destroy, 1 for your first flank or rear attack each turn, and 1 for each command point left over. It holds 6.")
	mb.mouse_filter = Control.MOUSE_FILTER_PASS
	meters.add_child(mb)
	var ml := UIKit.label("Momentum", 15)
	ml.custom_minimum_size.x = 84
	mb.add_child(ml)
	laurels = Control.new()
	laurels.custom_minimum_size = Vector2(150, 24)
	laurels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	laurels.draw.connect(_draw_laurels)
	mb.add_child(laurels)
	end_btn = UIKit.button("End turn", func(): end_turn_pressed.emit(), 22)
	end_btn.custom_minimum_size = Vector2(158, 56)
	end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end_btn.add_theme_stylebox_override("normal", UIKit.box(Color("#6a3a18"), UIKit.GOLD, 2, 8, 10))
	end_btn.add_theme_stylebox_override("hover", UIKit.box(Color("#84491f"), UIKit.GOLD, 2, 8, 10))
	var ends := VBoxContainer.new()
	ends.add_theme_constant_override("separation", 5)
	ends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ends)
	hold_btn = UIKit.button("Hold the rest", func(): hold_pressed.emit(), 14)
	hold_btn.tooltip_text = _hold_tip()
	hold_btn.visible = false
	retreat_btn = UIKit.button("Sound the retreat", func() -> void: pass, 14)
	retreat_btn.visible = false
	ends.add_child(retreat_btn)
	ends.add_child(hold_btn)
	ends.add_child(end_btn)
	_left_l = UIKit.label("", 13, Color(UIKit.CREAM, 0.8))
	_left_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_left_l.offset_top = -21
	_left_l.offset_bottom = -3
	end_btn.add_child(_left_l)
	roll = VFlowContainer.new()
	roll.add_theme_constant_override("h_separation", 5)
	roll.add_theme_constant_override("v_separation", 5)
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(roll)
	move_child(roll, 0)
var _left_l: Label
var hold_btn: Button
var retreat_btn: Button          ## there when the battle is as good as lost (Retreat.offered). WingShow sees to it
var favour_btn: Button
var card_fn := Callable()        ## what else belongs on a company's card: (Unit, VBoxContainer). A marshal's or a captain's (WingShow.card)
signal hold_pressed
var _loose := 0                  ## companies without an order that will do as they think best when the turn ends
var _goers := 0                  ## and how many of those may leave the hex they stand on
var _ord_box: VBoxContainer
var _ord_row: HBoxContainer
var roll: VFlowContainer         ## one tile for each of our companies, down the left side
var roll_shown := true
var roll_top := 0.0
var corner := Rect2()            ## what a battle of its own keeps at the top on the left, over the roll (Papirius' tablet)
## how far in from the left the top of the screen is taken
func side() -> float: return maxf(roll.get_global_rect().end.x if roll and roll.visible else 0.0, corner.end.x)

## the roll of companies: class, strength, and whether they still have orders to give. A click goes to them. In War it is one
## column with room for all of them, each in the place it had, and only what has changed about a tile is drawn again: one that
## was made anew under the pointer would lose the click
func set_roll(b: Battle, sel: Unit, ready: Callable, which: Callable, num := Callable()) -> void:
	var n := 0
	var war := b.mode == "war"
	var men := b.side_units("A")
	# he comes first and the rest in the order they joined, so a tile is found where it was a moment ago
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return x.id < y.id if x.hero == y.hero else x.hero)
	var dye: Color = (UnitNode.sides.get("A", Color("#4a2f7a")) as Color)
	if UnitNode.sides.has("A"): dye = dye.darkened(0.45)
	var ids := {}
	for i in men.size():
		var u: Unit = men[i]
		ids[u.id] = true
		var can: bool = ready.call(u)
		if can and not u.king: n += 1          # he does nothing unless he's told, so nobody has to be told to tell him
		var t: RollTile = _tiles.get(u.id)
		if t == null:
			t = RollTile.new(u.id, war)
			_tiles[u.id] = t
			t.pressed.connect(func() -> void: company_pressed.emit(t.id))
			t.mouse_entered.connect(func() -> void:
				company_pointed.emit(t.id)
				if war: hover_tip(t.words, t))
			t.mouse_exited.connect(func() -> void:
				company_pointed.emit(-1)
				if _hov_over == t: hover_tip(""))
			t.gui_input.connect(_roll_wheel)
			roll.add_child(t)
		if t.get_index() != i: roll.move_child(t, i)
		t.icon = _sign(int(which.call(u)))
		var ground := dye if war or not u.hero and not u.king else Color("#7a5514")
		if not can and u != sel: ground = Color(UIKit.GLAZE, 0.85)
		var number := int(num.call(u)) if num.is_valid() else 0
		var its_name: String = u.name + (" " + str(BattleView.ROMAN[number]) if number > 0 else "")
		var how: String = FieldBars.rallies(b, u) if Fields.is_broken(b, u) else "Routed" if u.routed else "Drunk after the sack, no use today" if _drunk(b, u) else "Orders given" if u.acted else "Ready for orders" if can else "Not enough command"
		if not Rivals.obeys(b, u) and not u.routed: how = "They go by %s orders" % (Counsel._whose(u.wing) if war else Rivals.whose(u.wing))
		var words := UIKit.tip("%s\nStrength %d of %d. %s" % [its_name, roundi(u.hp), u.maxhp, how])
		if war: words = "[b]%s[/b]\n%s" % [words.get_slice("\n", 0), words.substr(words.find("\n") + 1)]
		t.show_as(ground, Color.WHITE if u == sel else UIKit.GOLD if can else Color(UIKit.MUTED, 0.35), 3 if u == sel else 2 if can else 1, can or u == sel,
			u.hp / u.maxhp, Standing.of(u) if war and not u.hero else "", number, words, u.wing)
		if _hov_over == t: hover_tip(words, t)
	for id: int in _tiles.keys():
		if ids.has(id): continue
		if _hov_over == _tiles[id]: hover_tip("")
		roll.remove_child(_tiles[id])
		_tiles[id].queue_free()
		_tiles.erase(id)
	_ready_n = n
	if war != _in_war:
		_in_war = war
		hold_btn.tooltip_text = _hold_tip()
	_loose = b.on_their_own().size() if b.phase == "player" and b.turn_started else 0
	_goers = b.may_go().size() if _loose else 0
	_say_left()

func _hold_tip() -> String:
	return UIKit.tip("Everyone without orders stands where he is this turn. It costs nothing. Otherwise they keep near %s%s and strike only when it pays. Rest the pointer on End turn to see where they'll go." % [hero_name, "" if _in_war else " or the companies you've moved,"])

signal company_pointed(id: int)  ## the pointer has come onto a company's tile, or gone from it (-1)
var _tiles := {}                 ## unit id -> RollTile

## one company on the roll
class RollTile extends Button:
	var id := 0
	var words := ""
	var side_px := 48.0
	var _war := false
	var _look: Array = []
	var _hp := 1.0
	var _order := ""
	var _num := 0
	var _wing := ""          ## the marshal they follow
	func _init(id_: int, war: bool) -> void:
		id = id_
		_war = war
		custom_minimum_size = Vector2(48, 48)
		focus_mode = Control.FOCUS_NONE
		expand_icon = true
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_theme_font_size_override("font_size", 1)      # it has no words, and the room kept for them would stop it from getting lower
	func show_as(ground: Color, rim: Color, thick: int, awake: bool, hp: float, order: String, num: int, words_: String, wing := "") -> void:
		words = words_
		if not _war: tooltip_text = words_
		var look := [ground, rim, thick, awake, snappedf(hp, 0.005), order, num, wing]
		if look == _look: return
		_look = look
		_hp = hp; _order = order; _num = num; _wing = wing
		var st := UIKit.box(ground, rim, thick, 8, 7)
		st.content_margin_bottom = 13
		if num > 0: st.content_margin_right = 14
		_trim(st)
		var hot := st.duplicate() as StyleBoxFlat
		hot.bg_color = ground.lightened(0.18)
		add_theme_stylebox_override("normal", st)
		add_theme_stylebox_override("hover", hot)
		add_theme_stylebox_override("pressed", hot)
		add_theme_color_override("icon_normal_color", UIKit.CREAM if awake else Color(UIKit.MUTED, 0.55))
		queue_redraw()
	## how high a tile is: they get lower together when there are many
	func tall(px: float) -> void:
		if is_equal_approx(custom_minimum_size.y, px): return
		custom_minimum_size = Vector2(48, px)
		for k: String in ["normal", "hover", "pressed"]: _trim(get_theme_stylebox(k) as StyleBoxFlat)
		size = Vector2.ZERO
		queue_redraw()
	## a low tile keeps as much of itself as it can for the picture
	func _trim(st: StyleBoxFlat) -> void:
		var low := custom_minimum_size.y < 42.0
		st.content_margin_top = 4.0 if low else 7.0
		st.content_margin_bottom = 11.0 if low else 13.0
	func _draw() -> void:
		var h := size.y
		if _hp <= HURT:
			# cut about: a notch out of the corner, the one mark a whole company never has
			draw_colored_polygon(PackedVector2Array([Vector2(48, 0), Vector2(48, 19), Vector2(29, 0)]), UIKit.RED)
			draw_line(Vector2(41, 3), Vector2(41, 10), Color.WHITE, 2.5)
			draw_line(Vector2(41, 12), Vector2(41, 14), Color.WHITE, 2.5)
		Hud._order_sign(self, _order)
		if _wing != "":
			# his sign on his colour in the corner, as it stands before their plate on the field
			var dye: Color = WingShow.DYE.get(_wing, UIKit.TERRA)
			draw_colored_polygon(PackedVector2Array([Vector2(24, 2), Vector2(46, 2), Vector2(46, 24), Vector2(28, 24), Vector2(24, 20)]), dye.darkened(0.3))
			draw_texture_rect(Icons.tex(WingShow.MARK.get(_wing, "crown"), 36), Rect2(26, 4, 18, 18), false, UIKit.CREAM)
		if _num > 0:
			var f := UIKit.heavy_font
			var t: String = BattleView.ROMAN[_num]
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var at := Vector2(44.0 - w, h - 13.0)
			draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.06, 0.04, 0.03))
			draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffe9ad") if _look[3] else UIKit.MUTED)
		draw_rect(Rect2(6, h - 10, 36, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(6, h - 10, 36.0 * clampf(_hp, 0.0, 1.0), 5), UIKit.GREEN if _hp > 0.5 else UIKit.GOLD if _hp > 0.25 else UIKit.RED)

const TILE_LEAST := 34.0
## in War the roll keeps the left edge of the screen to itself from top to bottom, and the card stands beside it. So it never
## folds or moves. Past two dozen companies or so it scrolls
func _place_roll(vs: Vector2) -> void:
	var room := vs.y - roll.position.y - 10.0
	if not _in_war:
		# room for the card is left whether it's up or not, or picking a company would move the others about
		roll.size = Vector2(0, maxf(60.0, minf(vs.y - CARD_TALL, card.position.y if card.visible else vs.y) - roll.position.y - 10.0))
		return
	var n := _tiles.size()
	if n == 0: return
	var px := clampf(floorf((room + 5.0) / n) - 5.0, TILE_LEAST, 48.0)
	for id: int in _tiles: (_tiles[id] as RollTile).tall(px)
	var over := maxf(0.0, n * (px + 5.0) - 5.0 - room)
	_roll_off = clampf(_roll_off, 0.0, over)
	roll.position.y -= _roll_off
	roll.size = Vector2(48.0, maxf(room, n * (px + 5.0)) + _roll_off)
const CARD_TALL := 268.0         ## as tall as the card of a company with a captain gets
var _roll_off := 0.0             ## how far it has been scrolled

func _roll_wheel(ev: InputEvent) -> void:
	if _in_war and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_roll_off += -40.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 40.0
		if roll.is_inside_tree(): get_viewport().set_input_as_handled()

var _ready_n := 0
var _in_war := false
var _clear_tw: Tween
var _cleared := false          ## what clear_for_fight was last asked for

## the card, the orders and the roll step aside while a fight is shown close up
func clear_for_fight(on: bool) -> void:
	# what was asked for last counts, not how it looks now: it may still be on its way there from the time before
	if not is_inside_tree() or on == _cleared: return
	_cleared = on
	if _clear_tw: _clear_tw.kill()
	_clear_tw = create_tween().set_parallel()
	for c: Control in [card, actp, roll]: _clear_tw.tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.25)

## the talk after a battle is had over a field with no orders left on it
func all_over(won: bool, war := false) -> void:
	for c: Control in [ord, actp, card]: c.visible = false
	roll_shown = false
	say_hint("")
	set_warning("")
	_ended = true
	_over_top(won, war)

var _ended := false              ## and nothing written over it afterwards

func _over_top(won: bool, war: bool) -> void:
	turn_l.text = "The %s is %s" % ["war" if war else "battle", "won" if won else "lost"]
	obj_l.text = ""

const HURT := 0.5                ## with no more than this of its strength left a company is marked as cut about

## how it goes about its turn untold, very small in the corner of its tile. Staying with the army is what they all do, so
## that has no sign: a bar is Hold here and a chevron Go at them
static func _order_sign(t: Control, order: String) -> void:
	match order:
		"hold": t.draw_rect(Rect2(5, 5, 9, 4), UIKit.CREAM)
		"advance": t.draw_polyline(PackedVector2Array([Vector2(5, 4), Vector2(11, 8), Vector2(5, 12)]), UIKit.CREAM, 2.5, true)

## the same signs the plates over the companies carry
static var _signs: Dictionary = {}
static func _sign(i: int) -> Texture2D:
	if not _signs.has(i):
		var a := AtlasTexture.new()
		a.atlas = load("res://assets/units/plate.png")
		a.region = Rect2(i % 8 * 64, i / 8 * 64, 64, 64)
		_signs[i] = a
	return _signs[i]

## End turn says how many companies could still act, and lights up once none can
func _say_left() -> void:
	var on := end_btn.text == "End turn" and not end_btn.disabled
	_left_l.text = "" if not on else "%d without orders" % _loose if _in_war and _loose > 0 else "%d will move by %s" % [_goers, "itself" if _goers == 1 else "themselves"] if _goers > 0 else "The rest stay at their posts" if _loose > 0 else "All orders given"
	if hold_btn: hold_btn.visible = on and (_goers > 0 or _in_war and _loose > 0)
	var bright := on and (_ready_n == 0 or _loose == 0)
	end_btn.add_theme_stylebox_override("normal", _end_box(Color("#a8651c") if bright else Color("#5a3216"), on))
	end_btn.add_theme_stylebox_override("hover", _end_box(Color("#c07826") if bright else Color("#84491f"), on))

## asked on the button itself, once: the next press is the answer. Whatever else he does takes the question back
var asking_end := false
func ask_end(n: int) -> void:
	asking_end = true
	_asked_at = Time.get_ticks_msec()
	end_btn.text = "%d command%s left.\nEnd the turn?" % [n, "" if n == 1 else "s"]
	end_btn.add_theme_font_size_override("font_size", 16)
	_left_l.text = ""
	for k: String in ["normal", "hover"]: end_btn.add_theme_stylebox_override(k, _end_box(Color("#8c2f1c"), false))

## has he had time to read it? Presses that come right behind the one that raised the question are the same press going on
func meant_it() -> bool:
	var now := Time.get_ticks_msec()
	var ok := now - _asked_at > UIKit.RUN_ON
	if not ok: _asked_at = now
	return ok
var _asked_at := 0

## the same about something else: `t` on the button, and what there is to say about it over the field
func ask_end_word(t: String, why: String) -> void:
	ask_end(0)
	end_btn.text = t
	_end_why = true
	say_hint(UIKit.tip(why, 74))
var _end_why := false

func calm_end() -> void:
	if not asking_end: return
	asking_end = false
	if _end_why: _end_why = false; say_hint("")
	end_btn.text = "End turn"
	end_btn.add_theme_font_size_override("font_size", 22)
	_say_left()

func _end_box(c: Color, words: bool) -> StyleBoxFlat:
	var s := UIKit.box(c, UIKit.GOLD, 2, 8, 10)
	if words: s.content_margin_bottom = 22; s.content_margin_top = 4
	return s
var meters: VBoxContainer

func _draw_laurels() -> void:
	for i in 6:
		var c := Vector2(9 + i * 23, laurels.size.y / 2)
		var on := i < _mom
		var pts := PackedVector2Array([c + Vector2(0, -9), c + Vector2(8, 0), c + Vector2(0, 9), c + Vector2(-8, 0)])
		laurels.draw_colored_polygon(pts, Color("#6fb6e8") if on else Color("#25303a"))
		pts.append(pts[0])
		laurels.draw_polyline(pts, Color("#c8e6ff") if on else Color("#4a5a68"), 1.4, true)

## something new to press: it lights up for a moment
func nudge(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	for i in 2:
		tw.tween_property(c, "modulate", Color(1.7, 1.55, 1.2), 0.25)
		tw.tween_property(c, "modulate", Color.WHITE, 0.45)

## the general's commands: [[skill id, why it can't be given now or ""], ...]; `on` is the one being aimed
func set_commands(list: Array, on := "") -> void:
	for c in cmds.get_children(): c.queue_free()
	cmds.visible = list.size() > 0
	# one or two sit beside the counters; more take a row of their own
	var home: Container = _ord_row if list.size() <= 2 else _ord_box
	if cmds.get_parent() != home:
		cmds.reparent(home, false)
		home.move_child(cmds, 0)
	cmds.custom_minimum_size.x = 58 * list.size() - 6 if home == _ord_row else 0
	cmds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for x: Array in list:
		var S := DB.skill(x[0])
		var b := UIKit.button("", func(): command_pressed.emit(x[0]), 14)
		b.icon = Icons.tex(S.ic, 72)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(52, 52)
		var ok: bool = x[1] == ""
		b.disabled = not ok and on != x[0]
		b.add_theme_stylebox_override("normal", UIKit.box(Color("#12304a") if on != x[0] else Color("#2a6a9a"), Color("#6fb6e8") if on != x[0] else Color.WHITE, 2, 10, 8))
		b.add_theme_stylebox_override("hover", UIKit.box(Color("#1d4a70"), Color("#c8e6ff"), 2, 10, 8))
		b.add_theme_stylebox_override("disabled", UIKit.box(Color("#181d22", 0.8), Color("#3a4650"), 1, 10, 8))
		b.add_theme_color_override("icon_disabled_color", Color(UIKit.MUTED, 0.4))
		b.tooltip_text = UIKit.tip("%s. %d momentum" % [S.n, int(S.cost)] + "\n" + str(S.d).replace("Menon", hero_name) + ("" if ok else "\n" + x[1]))
		var n := UIKit.label(str(int(S.cost)), 14, UIKit.CREAM if ok else UIKit.MUTED, UIKit.heavy_font)
		n.position = Vector2(38, 30)
		n.add_theme_color_override("font_outline_color", Color("#0a1822"))
		n.add_theme_constant_override("outline_size", 6)
		b.add_child(n)
		cmds.add_child(b)

## what lies at the top on the left (a lesson, or how to break his plan): a line over the field keeps clear of it
var notes: Array[Control] = []

## where a line goes: in the middle, or as far to the right as those need, or under them when there's no room beside
func _beside(c: Control, y: float) -> Vector2:
	var vs := get_viewport_rect().size
	var want := c.get_combined_minimum_size().max(c.size)
	var at := Vector2((vs.x - want.x) * 0.5, y)
	for n in notes:
		if not is_instance_valid(n) or not n.is_visible_in_tree(): continue
		var r := n.get_global_rect().grow(10.0)
		if not r.intersects(Rect2(at, want)): continue
		if r.end.x + want.x < vs.x - 10.0: at.x = r.end.x
		else: at.y = r.end.y
	return at

## one line over the field while something is being picked; "" hides it
static func _drunk(b: Battle, u: Unit) -> bool: return b.mode == "war" and Fall.is_drunk(b.scenario as War, u)

func say_hint(t: String) -> void:
	hint.visible = t != ""
	hint_l.text = t
	hint.size = Vector2.ZERO

var _hov_over: Control        ## the order the words are about: they stand over it, not over the others

## a few words beside the pointer, or over the button they belong to; "" hides them
func hover_tip(t: String, over: Control = null) -> void:
	_hov_over = over
	hov.visible = t != ""
	if t == "" or hov_l.text == t: return
	hov_l.text = t
	hov.size = Vector2.ZERO

var called := Callable()         ## a company's name with its number, where several are alike (BattleView.called)
var _of: Battle                  ## the battle on the screen, for the names in the chronicle

func set_top(b: Battle, objective: String) -> void:
	_of = b
	turn_l.text = "Turn %d" % b.turn
	_cp = b.cp; _cp_max = b.cp_max
	_mom = b.mom
	pips.queue_redraw()
	laurels.queue_redraw()
	obj_l.text = objective if b.mode != "war" else WarPanel.brief(b.scenario as War)
	top.tooltip_text = UIKit.tip(objective) if b.mode == "war" else ""
	# War has no plans yet, so what he holds there is only what the spear brought him
	foe_l.visible = b.foe_mom > 0 and not Army.on(b)
	if foe_l.visible and b.foe_mom != _foe_mom:
		_foe_mom = b.foe_mom
		_foe_n.text = "%s's momentum" % foe_general(b)
		_foe_d.custom_minimum_size = Vector2(_foe_mom * 13, 20)
		_foe_d.queue_redraw()
		foe_l.tooltip_text = UIKit.tip("He took it with the spear. For %d of it he can send a company near him in a second time." % KingSpear.AGAIN)
		top.size = Vector2.ZERO
	end_btn.disabled = (b.phase != "player" or b.over) and hurry_mode == ""
	calm_end()
	# how a war ended isn't given away while his last turn is still being shown
	if _ended: _over_top(b.won, b.mode == "war")
	elif has_meta("chase") or b.mode == "war" and PursuitView.running(b): PursuitView.top(self, b)

## the press has been heard, and what it asked for hasn't begun to show yet
func end_heard(on: bool) -> void:
	calm_end()
	if on == (end_btn.text == HEARD): return
	if on: _end_was = end_btn.text
	end_btn.text = HEARD if on else _end_was
	_say_left()
const HEARD := "Ending turn"
var _end_was := "End turn"       ## what it said before: after a break it is another button

## while the computer moves, End turn becomes Hurry: "" (End turn), "hurry" (press to hurry) or "on"
var hurry_mode := ""
func set_hurry(m: String) -> void:
	hurry_mode = m
	end_btn.text = {"": "End turn", "hurry": "Hurry", "on": "Hurrying"}[m]
	end_btn.tooltip_text = {"": "", "hurry": "Play enemy turns three times faster for the rest of this battle (Space)", "on": "Watch enemy turns at normal speed again (Space)"}[m]
	if m != "": end_btn.disabled = false
	_say_left()

## before the first turn End turn begins the battle instead, and the order counters mean nothing yet
func set_drawing(on: bool, text := "", go := "Begin battle", why := "Keep this line and start turn 1") -> void:
	end_btn.text = go if on else "End turn"
	end_btn.tooltip_text = why if on else ""
	meters.visible = not on
	if on: cmds.visible = false
	if on:
		turn_l.text = "Before battle"
		obj_l.text = text
		end_btn.disabled = false
	_say_left()

func _draw_pips() -> void:
	for i in maxi(_cp, _cp_max):
		var c := Vector2(9 + i * 19, pips.size.y / 2)
		pips.draw_circle(c, 7.5, UIKit.GOLD if i < _cp else Color("#5a4a3a"))
		pips.draw_arc(c, 7.5, 0, TAU, 20, Color(0, 0, 0, 0.5), 1.0, true)

var _warn_soft := false
static func _warn_box(soft: bool) -> StyleBoxFlat:
	return UIKit.box(Color(UIKit.GLAZE, 0.82), Color(UIKit.MUTED, 0.6), 1, 8, 6) if soft else UIKit.box(Color(0.45, 0.06, 0.05, 0.9), UIKit.RED, 2, 8, 8)

## `soft`: worth knowing, and nothing to be frightened of
func set_warning(text: String, soft := false) -> void:
	warn.visible = text != ""
	if soft != _warn_soft:
		_warn_soft = soft
		warn.add_theme_stylebox_override("panel", _warn_box(soft))
		warn_l.add_theme_font_size_override("font_size", 15 if soft else 18)
	warn_l.text = text
	warn.size = Vector2.ZERO
	warn.position.x = get_viewport_rect().size.x / 2 - warn.get_combined_minimum_size().x / 2

# ------------------------------------------------------------------ the unit card and orders

func _build_card() -> void:
	card = PanelContainer.new()
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	card_box = VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 4)
	vb.add_child(card_box)
	actp = PanelContainer.new()
	actp.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.86), Color(UIKit.TERRA, 0.6), 1, 12, 8))
	add_child(actp)
	actions = HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("h_separation", ORDER_GAP)
	actions.add_theme_constant_override("v_separation", ORDER_GAP)
	actp.add_child(actions)
	actp.visible = false
	card.visible = false

func _bar(frac: float, col: Color, w := 150.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 10)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0, 0, 0, 0.55))
		c.draw_rect(Rect2(Vector2.ZERO, Vector2(c.size.x * clampf(frac, 0, 1), c.size.y)), col))
	return c

func show_unit(u: Unit, b: Battle) -> void:
	for ch: Control in card_box.get_children(): ch.visible = false; ch.queue_free()          # hidden, or for one picture the card is as tall as both
	if not u:
		card.visible = false
		return
	card.visible = true
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	card_box.add_child(head)
	var side_col := Color(DB.fac(u.fac).css) if u.side != "A" else UIKit.GOLD if u.hero or u.king else Color("#b9a0ff")
	if UnitNode.sides.has(u.side): side_col = (UnitNode.sides[u.side] as Color).lightened(0.3)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	head.add_child(vb)
	var nm := UIKit.title(called.call(u) if called.is_valid() else u.name, 20, side_col)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 220
	nm.size.x = 220
	vb.add_child(nm)
	var sub := "%s · level %d" % [DB.cls_name(u.cls), u.lvl]
	if u.title != "": sub = u.title + " · " + sub
	if u.hero and u.side == "A": sub = "%s · level %d" % [u.title if u.title != "" else b.hero_rank(u.lvl).n, u.lvl]
	if u.king: sub = "King of Macedon, with the Companions"
	vb.add_child(UIKit.label(sub, 15, UIKit.MUTED))
	if u.nature() != "" and u.side == "A" and u.rec is Dictionary:
		# the captain, and what he brings
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card_box.add_child(hb)
		hb.add_child(MenScreen.medal(Company.face(u.rec), 52, u.rec.get("wr", []).size()))
		var nat: Dictionary = Company.NATURES[u.nature()]
		var ct := MenScreen.text("Captain %s\n%s. %s" % [Company.title(u.rec), nat.n, nat.d], 15, UIKit.CREAM)
		ct.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(ct)
		var goal := Asks.goal(b.scenario.camp, u.rec) if b.scenario and b.scenario.camp else ""
		if goal != "": card_box.add_child(MenScreen.text(goal, 15, UIKit.GOLD))
	if card_fn.is_valid(): card_fn.call(u, card_box)
	var stats := GridContainer.new()
	stats.columns = 3
	stats.add_theme_constant_override("h_separation", 8)
	card_box.add_child(stats)
	stats.add_child(UIKit.label("Strength", 15, UIKit.MUTED))
	stats.add_child(_bar(u.hp / u.maxhp, Color("#8fcf6a") if u.side == "A" else Color("#e07a5a")))
	stats.add_child(UIKit.label("%d / %d" % [roundi(u.hp), u.maxhp], 15))
	stats.add_child(UIKit.label("Morale", 15, UIKit.MUTED))
	stats.add_child(_bar(u.mor / 100.0, Color("#eabd45") if u.mor >= 30 else UIKit.RED))
	stats.add_child(UIKit.label("Broken" if Fields.is_broken(b, u) else "Routed" if u.routed else "Wavering" if u.mor < 30 else "%d" % roundi(u.mor), 15))
	var fs := b.fat_state(u)
	stats.add_child(UIKit.label("Fatigue", 15, UIKit.MUTED))
	stats.add_child(_bar(u.fat / 100.0, Color("#c0a080") if fs == 0 else Color("#e0a040") if fs == 1 else UIKit.RED))
	stats.add_child(UIKit.label(["Fresh", "Tired", "Exhausted"][fs], 15))
	var line := "Attack [b]%d[/b]   Defence [b]%d[/b]   Move [b]%d[/b]" % [u.atk, u.def, int((u.mv + u.mv_buff) / 2.0)]
	if u.rng.y > 1: line += "   Range [b]%d-%d[/b]" % [u.rng.x, u.rng.y]
	var r := UIKit.rich(15)
	r.text = line
	card_box.add_child(r)
	var tags: Array[String] = []
	var h := b.hex_of(u)
	if h: tags.append(h.ter().n + ("" if not h.ter().def else " (cover %+d%%)" % roundi(float(h.ter().def) * 100)))
	if u.braced: tags.append("Braced")
	if u.wall: tags.append("Shield wall")
	if u.ready > 0: tags.append("Standing ready, shoots the next %s to come into range" % ("one" if u.ready == 1 else "two"))
	if u.pinned: tags.append("Pinned, moves half as far")
	if Breath.due(b, u): tags.append("Out of the fighting, gets %d back next turn" % Breath.gain(u))
	if u.duped: tags.append("Following false orders")
	if u.taunt: tags.append("Challenged by %s" % b.hero_name)
	if u.away: tags.append("Has struck, can still fall back")
	if _drunk(b, u): tags.append("Drunk after the sack, no use to anybody today")
	elif u.acted and u.side == "A": tags.append("Orders given")
	if b.concealed(u): tags.append("Hidden in the woods")
	if u.king:
		var war_ := b.scenario as War if b.mode == "war" else null
		var left := (1 if Once.can_ride(war_, u) else 0) if war_ else King.now_left(b)
		tags.append("Costs no command")
		if war_: tags.append("One charge in him" if left else "He has made his charge")
		else: tags.append("No charges left in him" if left == 0 else "1 charge left in him" if left == 1 else "%d charges left in him" % left)
	elif u.side == "A" and not u.hero and u.alive() and b.cost(u) > 0 and Rivals.obeys(b, u): tags.append("Costs %d command" % b.cost(u))
	if tags.size():
		var t := UIKit.label(" · ".join(tags), 14, UIKit.MUTED)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 300
		t.size.x = 300
		card_box.add_child(t)
	var tr := u.traits()
	if tr.size():
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 12)
		card_box.add_child(fl)
		for k in tr:
			var one := HBoxContainer.new()
			one.tooltip_text = UIKit.tip(DB.trait_def(k).d)
			one.add_child(Icons.rect(DB.trait_def(k).ic, 20, UIKit.GREEN))
			one.add_child(UIKit.label(DB.trait_def(k).n, 15, UIKit.GREEN))
			fl.add_child(one)
	if u.d.has("desc") and not u.hero and u.side != "A":
		var dsc := UIKit.label(PieceE.about(b, u) if Vow.is_he(b, u) else Halt.ABOUT.get(u.name, str(u.d.desc)) if Halt.on(b) else str(u.d.desc), 14, Color(UIKit.CREAM, 0.7))
		dsc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dsc.custom_minimum_size.x = 300
		dsc.size.x = 300
		card_box.add_child(dsc)

## The orders stand in one row, always. Each has its picture with its name under it, on one line or two, and gives up width
## and then a little letter size until they all fit. When they still don't, every one becomes its picture and what it
## costs, and the name comes up over the button when the pointer is on it
const ORDER_GAP := 6
const ORDER_W := 66.0            ## no order with its name on it is narrower than this
const BARE_W := 62.0             ## a picture with its cost, and how small it may get on a phone
const BARE_LEAST := 34.0
const ORDER_PX := [15, 14, 13]   ## the letter sizes a name can have

func _fit_actions(room: float) -> void:
	# asked every frame, and the answer changes only with the orders and the room
	if is_equal_approx(float(actions.get_meta("room", -1.0)), room): return
	actions.set_meta("room", room)
	var l: Array[Button] = []
	for c in actions.get_children(): if not c.is_queued_for_deletion(): l.append(c as Button)
	if l.is_empty(): return
	# the whole names, and if they won't go in the short ones. Only when those won't either do the words go
	for k: String in ["_full", "_short"]:
		for b in l: for m: String in ["says", "wide", "half"]: b.set_meta(m, b.get_meta(m + k))
		if _row_of(l, ORDER_W, ORDER_PX[-1]) <= room: break
	var most := 0.0
	for b in l: most = maxf(most, float(b.get_meta("wide")))
	var w := most
	var px: int = ORDER_PX[0]
	while w > ORDER_W and _row_of(l, w, px) > room: w -= 4.0
	w = maxf(w, minf(most, ORDER_W))
	for smaller: int in ORDER_PX:
		px = smaller
		if _row_of(l, w, px) <= room: break
	# in War the everyday orders give up their names first, so that the ones about somebody or some town keep theirs
	if not narrow and _row_of(l, w, px) > room:
		if _some_bare(l, room): return
		if _in_war: _two_rows(l, room); return
	var bare := _row_of(l, w, px) > room
	if bare: w = clampf(floorf((room + ORDER_GAP) / l.size()) - ORDER_GAP, BARE_LEAST, BARE_W)
	var tall := 72.0
	if bare: tall = 72.0 if l.any(func(b: Button) -> bool: return str(b.get_meta("cost")) != "") else 54.0
	for b in l:
		var wide := w if bare else _wide(b, w, px)
		b.text = str(b.get_meta("cost" if bare else "says"))
		b.set_meta("bare", bare)
		b.tooltip_text = "" if bare else str(b.get_meta("why"))
		b.add_theme_constant_override("icon_max_width", 34)
		b.clip_text = bare           # so that its width is ours to say: a cost is always short enough
		b.autowrap_mode = TextServer.AUTOWRAP_WORD if not bare and float(b.get_meta("wide")) > wide else TextServer.AUTOWRAP_OFF
		b.add_theme_font_size_override("font_size", 14 if bare else px)
		b.custom_minimum_size = Vector2(wide, tall)
		b.size = Vector2(wide, 0)      # words wrap to the width a button has, so it has it before it's measured
	actions.custom_minimum_size.x = minf(room, ceilf((l.size() * (w + ORDER_GAP) - ORDER_GAP) if bare else _row_of(l, w, px)))

## one row in which some orders are only their picture and what they cost: first those that can't be given now, then the
## everyday ones, which stand on every company and are known by their pictures. Says no when even that is too long
const EVERYDAY := ["Surgeon", "Wine and bread", "Hold", "Brace", "Face", "Hold here", "Shield wall", "Undo march"]
const SMALL_W := 50.0
const COST_W := 60.0            ## and with a price under it
func _small(b: Button) -> float: return SMALL_W if str(b.get_meta("cost")).length() < 4 else COST_W
func _some_bare(l: Array[Button], room: float) -> bool:
	var px: int = ORDER_PX[-1]
	var known := func(b: Button) -> int: return EVERYDAY.find(str(b.get_meta("name")).get_slice(" (", 0))
	var turn := l.filter(func(b: Button) -> bool: return b.disabled)
	for i in EVERYDAY.size(): turn.append_array(l.filter(func(b: Button) -> bool: return not b.disabled and known.call(b) == i))
	var bare := {}
	var long := func() -> float:
		var sum := float(-ORDER_GAP)
		for b in l: sum += (_small(b) if bare.has(b) else _wide(b, ORDER_W, px)) + ORDER_GAP
		return sum
	for b: Button in turn:
		if long.call() <= room: break
		bare[b] = true
	if long.call() > room: return false
	for b in l:
		var small := bare.has(b)
		var wide := _small(b) if small else _wide(b, ORDER_W, px)
		b.text = str(b.get_meta("cost" if small else "says"))
		b.set_meta("bare", small)
		b.tooltip_text = "" if small else str(b.get_meta("why"))
		b.clip_text = small
		b.add_theme_constant_override("icon_max_width", 30 if small else 34)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD if not small and float(b.get_meta("wide")) > wide else TextServer.AUTOWRAP_OFF
		b.add_theme_font_size_override("font_size", 14 if small else px)
		b.custom_minimum_size = Vector2(wide, 72)
		b.size = Vector2(wide, 0)
	actions.custom_minimum_size.x = ceilf(long.call())
	return true

## on a screen too small even for that, two rows: the first as long as the second or one longer, each with its picture before its name
func _two_rows(l: Array[Button], room: float) -> void:
	var n := ceili(l.size() / 2.0)
	var w := floorf((room + ORDER_GAP) / n) - ORDER_GAP
	var px: int = ORDER_PX[0]
	for smaller: int in ORDER_PX:
		px = smaller
		if l.all(func(b: Button) -> bool: return _wide(b, w, px) <= w): break
	var most := 0.0
	for b in l: most = maxf(most, _wide(b, w, px))
	w = minf(w, maxf(most, ORDER_W))
	for b in l:
		b.text = str(b.get_meta("says"))
		b.set_meta("bare", false)
		b.tooltip_text = str(b.get_meta("why"))
		b.clip_text = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD if float(b.get_meta("wide")) > w else TextServer.AUTOWRAP_OFF
		b.add_theme_font_size_override("font_size", px)
		b.custom_minimum_size = Vector2(w, 66)
		b.size = Vector2(w, 0)
	actions.custom_minimum_size.x = minf(room, n * (w + ORDER_GAP) - ORDER_GAP)

static func _row_of(l: Array[Button], w: float, px: int) -> float:
	var sum := float(-ORDER_GAP)
	for b in l: sum += _wide(b, w, px) + ORDER_GAP
	return sum

## how wide one order is when `w` is what there is for it: never so narrow that its name would need a third line
static func _wide(b: Button, w: float, px: int) -> float:
	return minf(float(b.get_meta("wide")), maxf(w, ceilf(float(b.get_meta("half")) * px + float(b.get_meta("rim")))))

## the width of the longer line when a name is broken in two at the best place, for each point of letter size
static func _half(t: String, f: Font) -> float:
	var words := t.split(" ")
	var best := INF
	for i in range(1, words.size()):
		var a := f.get_string_size(" ".join(words.slice(0, i)), HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
		best = minf(best, maxf(a, f.get_string_size(" ".join(words.slice(i)), HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x))
	return (best if words.size() > 1 else f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x) / 60.0

const SHORTER := {"Stay with the army": "With army", "Go at them": "Go at", "Hold here": "Hold here", "Take ship": "Ship", "Found a city": "Found", "Undo march": "Undo", "Shield wall": "Shields",
	"Stand ready": "Ready", "Wine and bread": "Wine", "Lock shields": "Shields"}
## the same order in fewer letters: the name of a company or a town goes first, since the pointer still says it
static func short_of(label: String) -> String:
	var cost := cost_of(label)
	var t := label.get_slice(" · ", 0).trim_suffix(" (%s)" % cost)
	if SHORTER.has(t): t = SHORTER[t]
	elif t.begins_with("Relieve "): t = "Relieve " + _brief(t.trim_prefix("Relieve "))
	elif t.begins_with("Step through "): t = "Step through " + _brief(t.trim_prefix("Step through "))
	else: for k: String in ["Envoys", "Duel"]: if t.begins_with(k + " "): t = k; break
	return t if cost == "" else t + " (%s)" % cost if label.ends_with(")") else "%s · %s" % [t, cost]

## a company in a few letters, its number with it: "Pezhetairoi II" is "Pezh. II". The last word of a name says what they
## are, the first often only where they're from: "Syracusan Hoplites" is "Hoplites"
static func _brief(who: String) -> String:
	var words := who.split(" ")
	var n := words[-1] if words.size() > 1 and words[-1].lstrip("IVX") == "" else ""
	var what := words[-2] if n != "" else words[-1]
	var a := what if what.length() <= 8 else what.left(4) + "."
	return a if n == "" else "%s %s" % [a, n]

## what an order costs, or how many there are of it, out of its name: "Take ship · 200", "Surgeon (2)", "Charge · 7 left"
static func cost_of(label: String) -> String:
	if " · " in label: return label.get_slice(" · ", label.get_slice_count(" · ") - 1).trim_suffix(" left")
	return label.get_slice("(", 1).trim_suffix(")") if label.ends_with(")") else ""

## orders: [[label, callable, enabled, tooltip, icon, look], ...]. The number on a button is its key. `look`, when there is
## one, is called with true when the pointer comes onto the button (a dead one too) and false when it goes
func set_actions(list: Array) -> void:
	for ch: Control in actions.get_children(): ch.visible = false; ch.queue_free()
	for i in list.size():
		var a: Array = list[i]
		var b := UIKit.button(a[0], a[1], 15)
		b.disabled = not a[2] if a.size() > 2 else false
		b.icon = Icons.tex(a[4] if a.size() > 4 else "sword", 60)
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_color_override("icon_disabled_color", Color(UIKit.MUTED, 0.35))
		b.add_theme_color_override("icon_normal_color", Color("#f3c98a"))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(92, 72)
		var why := str(a[3]) if a.size() > 3 else ""
		b.set_meta("name", str(a[0]))
		b.set_meta("says_full", str(a[0]))
		b.set_meta("says_short", short_of(a[0]))
		b.set_meta("cost", cost_of(a[0]))
		b.set_meta("why", UIKit.tip((a[0] + ". " + why) if why != "" else a[0]) if a.size() <= 5 else "")
		if a.size() > 5:
			b.mouse_entered.connect(a[5].bind(true, b))
			b.mouse_exited.connect(a[5].bind(false, b))
		else:
			# with no name on it the name can't wait for a tooltip
			b.mouse_entered.connect(func() -> void: if b.get_meta("bare", false): hover_tip("[b]%s[/b]%s" % [a[0], "\n" + UIKit.tip(why) if why != "" else ""], b))
			b.mouse_exited.connect(func() -> void: if _hov_over == b: hover_tip(""))
			b.tree_exiting.connect(func() -> void: if _hov_over == b: hover_tip(""))
		if i < 9:
			var n := UIKit.label(str(i + 1), 13, UIKit.MUTED)
			n.position = Vector2(8, 3)
			b.add_child(n)
		actions.add_child(b)
		for k: String in ["_short", "_full"]:
			b.text = b.get_meta("says" + k)
			b.set_meta("wide" + k, ceilf(b.get_combined_minimum_size().x))
			b.set_meta("half" + k, _half(b.text, b.get_theme_font("font")))
		b.set_meta("rim", b.get_theme_stylebox("normal").get_minimum_size().x + 2.0)
	actions.set_meta("room", -1.0)
	actp.visible = list.size() > 0

## the number keys give the orders on screen
func press_action(i: int) -> bool:
	var l := actions.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	if i >= l.size() or (l[i] as Button).disabled: return false
	(l[i] as Button).pressed.emit()
	return true

# ------------------------------------------------------------------ the forecast

func _build_forecast() -> void:
	forecast = PanelContainer.new()
	add_child(forecast)
	fc_box = VBoxContainer.new()
	fc_box.add_theme_constant_override("separation", 6)
	forecast.add_child(fc_box)
	_fc_scroll = ScrollContainer.new()
	_fc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fc_box.add_child(_fc_scroll)
	fc_words = VBoxContainer.new()
	fc_words.add_theme_constant_override("separation", 6)
	fc_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fc_scroll.add_child(fc_words)
	forecast.visible = false

var fc_words: VBoxContainer      ## what the panel says. It scrolls when the screen is too low for it, and the buttons under it never do
var _fc_scroll: ScrollContainer

## the last thing it said is taken out at once: what is only on its way out would still count toward the height of the next
func _fc_clear() -> void:
	for ch in fc_words.get_children(): fc_words.remove_child(ch); ch.queue_free()
	for ch in fc_box.get_children(): if ch != _fc_scroll: fc_box.remove_child(ch); ch.queue_free()
	_fc_scroll.scroll_vertical = 0

## exactly as tall as what's in it, and never down over End turn: `foot` is as low as it may reach
func _fit_forecast(foot: float) -> void:
	if not forecast.visible: return
	var words := fc_words.get_combined_minimum_size().y
	_fc_scroll.custom_minimum_size.y = 0.0
	var rest := forecast.get_combined_minimum_size().y
	var room := maxf(60.0, foot - forecast.position.y - rest)
	# no bar at the side while the words fit: it would take their width, and narrower words are taller ones
	_fc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if words <= room else ScrollContainer.SCROLL_MODE_AUTO
	_fc_scroll.custom_minimum_size.y = minf(words, room)
	forecast.size = Vector2(forecast.custom_minimum_size.x, 0.0)

func hide_forecast() -> void:
	forecast.visible = false
	army.threaten(0.0)
	weighed.emit(null, null, {})

signal weighed(a: Unit, d: Unit, f: Dictionary)      ## a blow is being weighed up, or none is any more

## what a blow would do to their army, and to the spear under the men who strike it. BattleView._stakes puts `heart` (how much comes
## off their army), `breaks`, `may` (how likely it is to break them when it isn't certain) and `leaves_spear` in the forecast
## A blow that takes only a little off it says nothing: nearly every one does, and it isn't a reason to choose one
const HEART := 3
static func beyond(f: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var n := float(f.get("heart", 0.0))
	if f.get("breaks", false): out.append("[color=#eabd45][b]This breaks them.[/b][/color]")
	elif float(f.get("may", 0.0)) > 0.0: out.append("[color=#eabd45]This may break their army (%d%%)[/color]" % clampi(roundi(float(f.may) * 100), 1, 99))
	elif f.get("ends", false): out.append("[color=#eabd45]Their army will break when this turn ends[/color]")
	elif roundi(n) >= HEART: out.append("Takes about [b]%d[/b] off their army" % roundi(n))
	if f.get("leaves_spear", false): out.append("[color=#ff9d86]This leaves the spear. They could take it.[/color]")
	return out

## an order that wants a second look before it's given, in the forecast's place
func show_order(title: String, text: String, go: Array, cancel: Callable, no := "Cancel", also := []) -> void:
	_fc_clear()
	forecast.visible = true
	army.threaten(0.0)
	var hd := UIKit.title(title, 18, UIKit.GOLD)
	hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fc_words.add_child(hd)
	var r := UIKit.rich(16)
	r.text = text
	fc_words.add_child(r)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	fc_box.add_child(row)
	var gb := UIKit.button(go[0], go[1], 19)
	gb.add_theme_stylebox_override("normal", UIKit.box(Color("#6a2a18"), UIKit.GOLD, 2, 8, 10))
	gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if also.size():
		# the bolder order has a row of its own, over the plain one
		var ab := UIKit.button(also[0], also[1], 19)
		ab.disabled = not also[2]
		ab.add_theme_stylebox_override("normal", UIKit.box(Color("#1d3f63"), Color("#7cc4ff"), 2, 8, 10))
		fc_box.add_child(ab)
		fc_box.move_child(ab, row.get_index())
	row.add_child(gb)
	row.add_child(UIKit.button(no, cancel, 16))

## one side of the fight: name, a bar with the strength it stands to lose cut out of it, and the numbers
func _fc_side(u: Unit, lose: float, col: Color) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	hb.add_child(Icons.rect("c_" + u.cls, 22, col))
	# a long name takes a second line: cut short, two companies of one kind are the same company
	var n := UIKit.title(u.name, 17, col)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_constant_override("line_spacing", -4)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(n)
	var left := maxf(0.0, u.hp - lose)
	hb.add_child(UIKit.label("%d > %d" % [roundi(u.hp), roundi(left)] if lose > 0 else "%d" % roundi(u.hp), 18, UIKit.CREAM, UIKit.bold_font))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 13)
	bar.draw.connect(func():
		var w := bar.size.x
		bar.draw_rect(Rect2(0, 0, w, 13), Color(0, 0, 0, 0.6))
		bar.draw_rect(Rect2(0, 0, w * u.hp / u.maxhp, 13), Color("#e0475a"))
		bar.draw_rect(Rect2(0, 0, w * left / u.maxhp, 13), Color("#8fcf6a") if u.side == "A" else Color("#e8a070"))
		for i in range(1, 10): bar.draw_line(Vector2(w * i / 10.0, 0), Vector2(w * i / 10.0, 13), Color(0, 0, 0, 0.35), 1.0))
	vb.add_child(bar)
	return vb

## one figure of the two that matter, large, with what it is under it
func _fc_blow(n: String, what: String, col: Color, odds: String, odds_col: Color) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(UIKit.label(n, 28, col, UIKit.bold_font))
	vb.add_child(UIKit.label(what, 15, UIKit.MUTED.lightened(0.2)))
	if odds != "": vb.add_child(UIKit.label(odds, 15, odds_col, UIKit.bold_font))
	return vb

static func _span(lo: int, hi: int) -> String: return "%d" % lo if lo == hi else "%d-%d" % [lo, hi]

static var _tags: RegEx
static func _plain(t: String) -> String:
	if _tags == null: _tags = RegEx.create_from_string("\\[/?[a-z]+(=[^\\]]*)?\\]")
	return _tags.sub(t, "", true)

## Why the blow is worth striking or not: [the three lines that matter most, everything else]. What it brings about comes
## before what makes it hard or soft, but one line of the second kind is always there if there are any
const REASONS := 3
static func reasons(f: Dictionary) -> Array:
	var out: Array = []          # [weight, words]
	var gold := "[color=#eabd45]%s[/color]"
	match str(f.get("ground", "")):
		"back": out.append([50, gold % "They'll be driven back a hex"])
		"held": out.append([25, "[color=#e0a080]The company behind will hold them up[/color]"])
		"pinned": out.append([55, gold % "They've nowhere to go. Their morale drops by %d more" % Ground.PINNED])
	for x: String in f.get("bolt", []): out.append([80, gold % x])
	for x in beyond(f): out.append([100 if f.get("breaks", false) and x.contains("breaks") else 95 if x.contains("leaves the spear") else 30 if x.begins_with("Takes") else 60, x])
	# what it means to a captain of theirs or to the marshal beside us, and what that costs is always seen
	var theft: String = f.get("theft", "")
	for x: String in f.get("says", []): out.append([90, "[color=#ffb070][b]%s[/b][/color]" % x] if x == theft else [75, gold % ("[b]%s[/b]" % x)])
	for x: String in f.get("town", []): out.append([70, "[color=#e08a70]%s[/color]" % x])
	if str(f.get("fall", "")) != "": out.append([92, str(f.fall)])
	var mods: Array = []
	for md: Array in f.a.mods:
		var k := float(md[1])
		if roundi(absf(k - 1.0) * 100) == 0: out.append([90, "[color=#e0a080]%s[/color]" % md[0]]); continue
		mods.append([absf(log(maxf(k, 0.01))), "[color=%s]%s %s[/color]" % ["#8fcf6a" if k > 1 else "#e0a080", md[0], ("+%d%%" % roundi((k - 1) * 100)) if k > 1 else ("-%d%%" % roundi((1 - k) * 100))]])
	# sort_custom keeps no order among equals, so the place in the list settles it
	for l: Array in [out, mods]:
		for i in l.size(): l[i].append(i)
		l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] if x[0] != y[0] else x[2] < y[2])
	var first := mini(out.size(), REASONS - mini(1, mods.size()))
	var shown: Array = out.slice(0, first) + mods.slice(0, REASONS - first)
	var rest: Array = out.slice(first) + mods.slice(REASONS - first)
	var words := func(x: Array) -> String: return x[1]
	return [shown.map(words), rest.map(words)]

## f is Battle.forecast(); go is [label, callable, why it can't be paid for or ""]; alts is [[label, callable, icon, chosen, tooltip], ...]
func show_forecast(a: Unit, d: Unit, f: Dictionary, go: Array, alts: Array, cancel: Callable) -> void:
	_fc_clear()
	forecast.visible = true
	var ours := UIKit.GOLD if a.hero else Color("#c9b6ff")
	var his := Color(DB.fac(d.fac).css).lightened(0.2)
	if UnitNode.sides.has(d.side): his = (UnitNode.sides[d.side] as Color).lightened(0.25); ours = (UnitNode.sides.A as Color).lightened(0.35)
	fc_words.add_child(_fc_side(d, minf(d.hp, f.a.dmg), his))
	fc_words.add_child(_fc_side(a, minf(a.hp, f.c.dmg) if f.c else 0.0, ours))
	var kp := roundi(f.kill_p * 100)
	var both := HBoxContainer.new()
	both.name = "Blows"
	both.add_theme_constant_override("separation", 8)
	fc_words.add_child(both)
	both.add_child(_fc_blow(_span(f.lo, f.hi), "you deal", UIKit.GOLD if kp > 0 else UIKit.CREAM, "%d%% to destroy them" % kp if kp > 0 else "", UIKit.GOLD))
	if f.c:
		both.add_child(_fc_blow(_span(Battle.jround(f.c.dmg * 0.92), Battle.jround(f.c.dmg * 1.08)), "they strike first" if f.vantage else "they strike back", Color("#ff9d86") if f.vantage else UIKit.CREAM,
			"%d%% you're destroyed" % maxi(1, roundi(f.die_p * 100)) if f.die_p > 0.005 else "", Color("#ff7d6a")))
	else: both.add_child(_fc_blow("0", "no blow back", Color("#8fcf6a"), "", UIKit.CREAM))
	army.threaten(100.0 if f.get("breaks", false) else float(f.get("heart", 0.0)))
	weighed.emit(a, d, f)
	var why := reasons(f)
	var r := UIKit.rich(16)
	r.name = "Why"
	r.text = "\n".join(why[0])
	if why[0].size(): fc_words.add_child(r)
	else: r.free()
	why[1].append("%d%% critical" % f.a.crit)
	var rest := UIKit.tip("\n".join(why[1].map(func(x: String) -> String: return _plain(x))))
	fc_words.mouse_filter = Control.MOUSE_FILTER_STOP
	fc_words.tooltip_text = rest
	if why[1].size() > 1:
		var more := UIKit.label("and %d more" % (why[1].size() - 1), 14, UIKit.MUTED)
		more.tooltip_text = rest
		more.mouse_filter = Control.MOUSE_FILTER_STOP
		fc_words.add_child(more)
	if alts.size():
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		fc_box.add_child(fl)
		for x: Array in alts:
			var b := UIKit.button(x[0], x[1], 15)
			b.icon = Icons.tex(x[2], 40)
			b.add_theme_constant_override("icon_max_width", 20)
			b.tooltip_text = UIKit.tip(x[4])
			if x[3]: b.add_theme_stylebox_override("normal", UIKit.box(Color("#4a3426"), UIKit.GOLD, 2, 8, 9))
			fl.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	fc_box.add_child(row)
	if go.size():
		var gb := UIKit.button(go[0], go[1], 20)
		gb.icon = Icons.tex("strike", 44)
		gb.add_theme_constant_override("icon_max_width", 24)
		gb.add_theme_stylebox_override("normal", UIKit.box(Color("#7a2c1a"), UIKit.GOLD, 2, 8, 11))
		gb.add_theme_stylebox_override("hover", UIKit.box(Color("#983a22"), UIKit.GOLD, 2, 8, 11))
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gb)
		if go.size() > 2 and go[2] != "":
			# what is missing stands on the button itself, where he is about to press
			gb.disabled = true
			gb.text = go[2]
			gb.add_theme_font_size_override("font_size", 16)
			gb.add_theme_stylebox_override("disabled", UIKit.box(Color("#2a211c"), Color(UIKit.MUTED, 0.5), 1, 8, 11))
	row.add_child(UIKit.button("Cancel", cancel, 16))

# ------------------------------------------------------------------ tile tip

func _build_tip() -> void:
	tip = PanelContainer.new()
	tip_l = UIKit.rich(15)
	tip_l.custom_minimum_size.x = 220
	tip.add_child(tip_l)
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)

var note_fn: Callable       ## the chapter's own words about a hex, if it has any

## any few words in the hex's place; "" puts them away
func show_words(t: String) -> void:
	tip.visible = t != ""
	if t == "" or tip_l.text == t: return
	tip_l.text = t
	tip.size = Vector2.ZERO

func show_tip(c: Cell) -> void:
	if not c: tip.visible = false; return
	var t := c.ter()
	var trees := Ring.on(_of) and c.t == "gate"          # what shuts a path at the Caudine Forks
	var s := "[b]%s[/b]\n" % (c.name if c.name != "" else "Fallen pines" if trees else t.n)
	# a gate that is down costs what any road does
	s += "Impassable" if c.cost() >= 99 else "Move cost %s" % str(float(c.cost()) / 2.0).trim_suffix(".0")
	if float(t.def): s += " · defence %+d%%" % roundi(float(t.def) * 100)
	if t.has("heal"): s += " · heals %d" % int(t.heal)
	if c.fire: s += " · burning"
	if trees: pass
	elif c.has_gate(): s += "\n[color=#eabd45]Gate, strength %d.[/color] %s" % [c.gate_hp, "Any company can batter it from next to it. Stone-throwers do far more, from range." if c.gate_side != "A" else "Ours."]
	elif c.t == "gate" and c.gate_side != "": s += "\n[color=#eabd45]The gate is broken.[/color] Companies can march through."
	var note: String = note_fn.call(c) if note_fn.is_valid() else ""
	if note != "": s += "\n" + note
	tip_l.text = s
	tip.visible = true
	tip.size = Vector2.ZERO
	_layout()

# ------------------------------------------------------------------ chronicle

func _build_chron() -> void:
	chron = PanelContainer.new()
	chron.mouse_force_pass_scroll_events = false       # the wheel reads on, and leaves the map where it is
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chron.add_child(sc)
	chron_text = UIKit.rich(15)
	chron_text.fit_content = true
	chron_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(chron_text)
	chron.visible = false
	# it opens on the latest news. What was added while it was shut couldn't scroll it
	chron.visibility_changed.connect(func() -> void:
		if not chron.visible: return
		for i in 2: await get_tree().process_frame
		sc.scroll_vertical = int(chron_text.size.y))
	add_child(chron)

func chron_add(turn: int, txt: String, cls: String) -> void:
	var col: String = {"good": "#8fcf6a", "bad": "#e0475a", "gold": "#eabd45", "foe": "#e0a080"}.get(cls, "#f6ead0")
	chron_text.append_text("[color=#8a7a62]T%d[/color]  [color=%s]%s[/color]\n" % [turn, col, Tale.plain(_of, txt)])
	var sc: ScrollContainer = chron_text.get_parent()
	await get_tree().process_frame
	sc.scroll_vertical = int(chron_text.size.y)

# ------------------------------------------------------------------ banner

func _build_banner() -> void:
	ban = VBoxContainer.new()
	ban.alignment = BoxContainer.ALIGNMENT_CENTER
	ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ban_t = UIKit.title("", 44)
	ban_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ban_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ban_t.add_theme_constant_override("outline_size", 10)
	ban_s = UIKit.label("", 20)
	ban_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ban_s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ban_s.add_theme_constant_override("outline_size", 6)
	# a soft shadow under the words, so they read over men and their plates
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.02, 0.02, 0.72), Color(0.03, 0.02, 0.02, 0.5), Color(0.03, 0.02, 0.02, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128; gt.height = 128
	ban.draw.connect(func() -> void:
		var w := minf(maxf(ban_t.get_minimum_size().x, ban_s.get_minimum_size().x if ban_s.visible else 0.0) + 340.0, ban.size.x)
		ban.draw_texture_rect(gt, Rect2((ban.size.x - w) * 0.5, -46.0, w, ban.size.y + 92.0), false))
	ban.add_child(ban_t)
	ban.add_child(ban_s)
	ban.modulate.a = 0
	add_child(ban)

## is there one up, or on its way?
func bannering() -> bool: return _ban_tw != null and _ban_tw.is_running()

func banner(text: String, sub := "", kind := "") -> void:
	ban_t.text = text
	ban.size.y = 0
	ban.queue_redraw()
	ban_s.text = sub
	ban_s.visible = sub != ""
	ban_t.add_theme_color_override("font_color", UIKit.RED if kind == "red" else UIKit.GOLD if kind == "gold" else UIKit.CREAM)
	ban_t.add_theme_font_size_override("font_size", 34 if narrow else 46)
	if _ban_tw: _ban_tw.kill()
	_ban_tw = create_tween()
	_ban_tw.tween_property(ban, "modulate:a", 1.0, 0.2)
	_ban_tw.tween_interval(1.1)
	_ban_tw.tween_property(ban, "modulate:a", 0.0, 0.5)

# ------------------------------------------------------------------ dialogue

func _build_dialogue() -> void:
	dlg = PanelContainer.new()
	dlg.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.94), UIKit.GOLD, 2, 12, 14))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	dlg.add_child(hb)
	dlg_por = HBoxContainer.new()
	hb.add_child(dlg_por)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	dlg_name = UIKit.title("", 22)
	vb.add_child(dlg_name)
	dlg_text = UIKit.rich(19)
	dlg_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(dlg_text)
	dlg_hint = UIKit.label("Click to continue", 14, Color(UIKit.MUTED, 0.8))
	dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(dlg_hint)
	dlg.visible = false
	dlg.mouse_filter = Control.MOUSE_FILTER_STOP
	# while someone is talking, a click anywhere moves the conversation on
	dlg_catch = Control.new()
	dlg_catch.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_catch.visible = false
	dlg_catch.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _next_line())
	add_child(dlg_catch)
	dlg.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _next_line())
	add_child(dlg)

func say(lines: Array) -> void:
	if lines.is_empty() or auto: return
	_lines = lines
	_li = 0
	dlg.visible = true
	dlg_catch.visible = true
	move_child(dlg_catch, get_child_count() - 1)
	move_child(dlg, get_child_count() - 1)
	_show_line()
	await dialogue_done

func dialogue_open() -> bool: return dlg.visible

func _show_line() -> void:
	var l: Dictionary = _lines[_li]
	var c: String = l.get("c", "scout")
	var nm: String = l.get("n", UIKit.char_name(c, hero_name))
	for ch in dlg_por.get_children(): ch.queue_free()
	dlg_por.add_child(UIKit.Portrait.new(c, nm, 64 if narrow else 84))
	dlg_name.text = nm + ("" if not l.has("sub") else "  ·  " + str(l.sub))
	dlg_name.add_theme_color_override("font_color", Color(UIKit.CHARS.get(c, {"crest": "#eabd45"}).crest).lightened(0.25))
	dlg_text.text = str(l.t).replace("{H}", hero_name)
	dlg_hint.text = "Click to continue" if _li < _lines.size() - 1 else "Click to close"
	dlg.size.y = 0

func _next_line() -> void:
	_li += 1
	if _li >= _lines.size():
		dlg.visible = false
		dlg_catch.visible = false
		dialogue_done.emit()
	else:
		_show_line()

func _unhandled_key_input(ev: InputEvent) -> void:
	if dlg.visible and ev.is_pressed() and (ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]):
		_next_line()
		get_viewport().set_input_as_handled()
	elif dlg.visible and ev.is_pressed() and ev.keycode == KEY_ESCAPE:
		# the menu would open underneath, where nothing on it can be clicked, and stop the talk above it too
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ captains shouting

var _bub: PanelContainer
var _bub_at: Callable
var _bub_over: Node3D

## a captain's words in a small bubble over his company, `over`. `at` gives the spot in the world, frame by frame
func shout(face: String, who: String, words: String, over: Node3D, at: Callable, secs := 3.4) -> void:
	if auto or talk_only: return
	if is_instance_valid(_bub): _bub.queue_free()
	_bub = PanelContainer.new()
	_bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bub.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.92), UIKit.TERRA, 1, 10, 7))
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 9)
	_bub.add_child(hb)
	hb.add_child(UIKit.Portrait.new(face, who, 46))
	var l := UIKit.label(words, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = clampf(words.length() * 7.4, 90.0, 215.0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)
	add_child(_bub)
	move_child(_bub, 0)
	_bub_at = at
	_bub_over = over
	_bub.modulate.a = 0.0
	var tw := _bub.create_tween()
	tw.tween_property(_bub, "modulate:a", 1.0, 0.15)
	tw.tween_interval(secs)
	tw.tween_property(_bub, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_bub.queue_free)
	_place_bubble()               # or it's in the corner, over the turn, until the next picture

var far_voices := false       ## in War the man who is talking may be at the other end of the island, and is heard all the same

func _place_bubble() -> void:
	if not is_instance_valid(_bub): return
	# the company he speaks for may leave the field before he has finished
	if not is_instance_valid(_bub_over): _bub.queue_free(); _bub = null; return
	var cam := get_viewport().get_camera_3d()
	var p: Vector3 = _bub_at.call() if _bub_at.is_valid() else Vector3.INF
	if not cam or p == Vector3.INF or (cam.is_position_behind(p) and not far_voices): _bub.visible = false; return
	_bub.visible = true
	_bub.size = Vector2.ZERO
	var s := _bub.get_combined_minimum_size()
	var vs := get_viewport_rect().size
	var q := cam.unproject_position(p) - Vector2(s.x * 0.5, s.y + 8)
	if not q.is_finite(): q = Vector2(vs.x * 0.24, vs.y - s.y - 150)
	# somebody behind us is heard from the bottom of the screen, on his own side of it
	if cam.is_position_behind(p): q = Vector2(vs.x * (0.68 if cam.to_local(p).x > 0 else 0.24), vs.y - s.y - 150)
	_bub.position = clear_of(Rect2(clampf(q.x, 8, maxf(8, vs.x - s.x - 8)), clampf(q.y, under(), maxf(under(), vs.y - s.y - 8)), s.x, s.y))

## the nearest place for `r` that no panel covers: beside the panel in the way if there's room, or else below or above it
func clear_of(r: Rect2) -> Vector2:
	var vs := get_viewport_rect().size
	var off: Array[Rect2] = []
	for c: Control in [roll, card, ord, actp, warn, forecast, army] + get_children().filter(func(x: Node) -> bool: return x is FieldPrompts or x is TabletCard or x is PlanTablet or x.name in [&"Advice", &"Herald"]) + army.whys():
		if c.is_visible_in_tree() and c.modulate.a >= 0.1: off.append(c.get_global_rect())
	for x: Node in get_children(): if x is WayPins and x.is_visible_in_tree(): off.append_array((x as WayPins).rects())
	for o: Rect2 in off:
		o = o.grow(6.0)
		if not o.intersects(r): continue
		var ways: Array = [Vector2(o.end.x, r.position.y), Vector2(o.position.x - r.size.x, r.position.y), Vector2(r.position.x, o.end.y), Vector2(r.position.x, o.position.y - r.size.y)]
		ways = ways.filter(func(p: Vector2) -> bool: return p.x >= 0 and p.y >= under() and p.x + r.size.x <= vs.x and p.y + r.size.y <= vs.y)
		ways.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(r.position) < q.distance_squared_to(r.position))
		if ways.size(): r.position = ways[0]
	return r.position

# ------------------------------------------------------------------ choices and modals

## the choice stands in the middle of the screen, as tall as its words and never taller than the screen. Its words
## learn their width a picture after they are written and are measured far too tall before that, so its place is
## worked out again in every picture (_process), never once and for all
func _place_modal() -> void:
	if not is_instance_valid(modal) or modal is PeaceView: return
	var vs := get_viewport_rect().size
	var w := minf(620.0, vs.x - 24.0)
	modal.custom_minimum_size.x = w
	_modal_words.custom_minimum_size.x = w - 48.0
	_modal_scroll.custom_minimum_size.y = minf(_modal_words.get_combined_minimum_size().y, maxf(120.0, vs.y - 64.0))
	modal.size = Vector2.ZERO
	modal.position = ((vs - modal.get_combined_minimum_size()) * 0.5).max(Vector2(4, 4))

var _modal_words: VBoxContainer
var _modal_scroll: ScrollContainer

## a modal with a heading, text and options [[title, sub], ...]; returns the index picked
func choose(heading: String, text: String, options: Array) -> int:
	if auto: return 0
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 2, 12, 18))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vb)
	_modal_words = vb
	_modal_scroll = sc
	var h := UIKit.title(heading, 26)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(h)
	if text != "":
		var t := UIKit.rich(18)
		t.text = text
		vb.add_child(t)
	var picked := [-1]
	for i in options.size():
		var o: Array = options[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 58
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = o[0] + ("" if o.size() < 2 or o[1] == "" else "\n" + o[1])
		b.add_theme_font_override("font", UIKit.body_font)
		b.add_theme_font_size_override("font_size", 17)
		if o.size() > 2:
			b.icon = Icons.tex(o[2], 88)
			b.add_theme_constant_override("icon_max_width", 44)
			b.add_theme_constant_override("h_separation", 14)
			b.add_theme_color_override("icon_normal_color", UIKit.GOLD)
		b.pressed.connect(func(): picked[0] = i; choice_made.emit(i))
		vb.add_child(b)
	add_child(p)
	modal = p
	_place_modal()
	await choice_made
	modal = null
	p.queue_free()
	shade.queue_free()
	return picked[0]

# ------------------------------------------------------------------ duels

signal duel_pick(s: String)
var duel: PanelContainer
var _du_names: Label
var _du_round: Label
var _du_tell: RichTextLabel
var _du_habit: Label
var _du_read: Button
var _du_btns: Array[Button] = []
var _du_new := false             ## it has just come up and nobody has seen it yet

const DUEL_HELP := {"strike": "Beats a feint", "feint": "Beats a guard", "guard": "Beats a strike"}

func _build_duel() -> void:
	duel = PanelContainer.new()
	duel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.95), UIKit.GOLD, 2, 14, 16))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	duel.add_child(vb)
	_du_names = UIKit.title("", 24, UIKit.CREAM)
	_du_names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_du_names)
	_du_round = UIKit.title("", 30, UIKit.GOLD)
	_du_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_du_round)
	_du_tell = UIKit.rich(20)
	_du_tell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_du_tell)
	_du_habit = UIKit.label("", 15, UIKit.MUTED)
	_du_habit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_du_habit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_du_habit)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	for k in ["strike", "feint", "guard"]:
		var b := UIKit.button("%s\n%s" % [k.capitalize(), DUEL_HELP[k]], func(): duel_pick.emit(k), 19)
		b.custom_minimum_size = Vector2(170, 64)
		hb.add_child(b)
		_du_btns.append(b)
	_du_read = UIKit.button("", func(): duel_pick.emit("read"), 16)
	_du_read.add_theme_color_override("font_color", UIKit.GOLD)
	var rc := CenterContainer.new()
	rc.add_child(_du_read)
	vb.add_child(rc)
	_du_habit.custom_minimum_size.x = minf(600.0, get_viewport_rect().size.x - 60)
	duel.visible = false
	duel.minimum_size_changed.connect(_duel_settle)
	add_child(duel)

func _duel_place() -> void:
	var vs := get_viewport_rect().size
	var w := minf(640.0, vs.x - 20)
	duel.custom_minimum_size.x = w
	duel.size = Vector2(w, 0)
	duel.position = Vector2((vs.x - w) / 2, vs.y - duel.get_combined_minimum_size().y - 24)
	_duel_settle.call_deferred()

## its words wrap a moment after they are set, and only then is its height known
func _duel_settle() -> void:
	await get_tree().process_frame
	if not is_instance_valid(duel): return
	duel.size.y = 0
	duel.position.y = get_viewport_rect().size.y - duel.get_combined_minimum_size().y - 24
	if not _du_new: return
	# until then it's a tall empty box, and nobody should see that
	_du_new = false
	for i in 2: await get_tree().process_frame
	if is_instance_valid(duel) and duel.is_inside_tree(): create_tween().tween_property(duel, "modulate:a", 1.0, 0.18)

## show the state of the duel; `pick` true waits for Menon's stance (or a read) and returns it
func duel_show(names: String, round_text: String, tell: String, habit: String, read_text: String, pick: bool) -> String:
	if not duel: _build_duel()
	if not duel.visible: duel.modulate.a = 0.0; _du_new = true
	duel.visible = true
	_du_names.text = names
	_du_round.text = round_text
	_du_tell.text = tell
	_du_habit.text = habit
	_du_habit.visible = habit != ""
	_du_read.text = read_text
	_du_read.visible = read_text != "" and pick
	for b in _du_btns: b.visible = pick
	_duel_place()
	if not pick: return ""
	if auto: return "auto"
	return await duel_pick

## in a film the panel stands by itself over the picture, and `null` puts it back
func duel_lift(to: Node) -> void:
	if not duel: _build_duel()
	duel.reparent(to if to else self, false)
	duel.theme = UIKit.theme if to else null

func duel_hide() -> void:
	if duel: duel.visible = false
