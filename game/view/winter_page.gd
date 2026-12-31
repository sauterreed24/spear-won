class_name WinterPage
extends MenScreen
## Between two wars for the same island (Reign): who's coming and where, the five companies you keep, and the two things there's time for before he does.

const WHO := {"syr": "Syracuse was ours for a year. Now there's a new man there with a loud voice, and he's found the old armour.",
	"car": "Carthage counts everything, and it has counted what Sicily was worth. There's a fleet at Drepana's islands, waiting on the wind.",
	"rom": "Some soldiers at Messana have written to Rome asking to be rescued. I don't know what from.",
	"mac": "The merchants say there's a great fleet at sea, and a man at the front of it who was dead for an hour once."}
const FACE := {"syr": "sosistratus", "car": "hamilcar", "rom": "postumius", "mac": "alexander"}

var w: War
var _then: War                 ## the next war as it would begin, to say what you will have
var keep: Array = []           ## ids
var works: Array = []
var _men := {}                 ## id -> its row
var _jobs := {}                ## key -> its row
var _named: Label
var _five: Label
var _two: Label
var _go: Button

## {keep: [ids], works: [keys]}, or {} when you'd sooner leave it there
func ask(war: War) -> Dictionary:
	w = war
	var foe := Reign.next_foe(w)
	_then = Reign.next(w, Reign.bot_keep(w), [], 1).scenario as War
	var box := _page("Two winters later", 1500.0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	box.add_child(top)
	top.add_child(medal(FACE[foe], 92))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 3)
	top.add_child(vb)
	vb.add_child(text("%s: “%s”" % [w.battle.hero_name, WHO[foe]], 20, UIKit.CREAM))
	vb.add_child(text(where(w), 17, UIKit.GOLD))
	vb.add_child(text("%s %s" % [begins(), "If you win this one the island is yours for good." if Reign.number(w) == Reign.WARS - 1 else "Win this one and there's one more to come."], 16, UIKit.CREAM))
	if signed() != "": vb.add_child(text(signed(), 16, UIKit.MUTED))
	vb.add_child(text("Your men are tired of fighting for this island. You'll start with %d of %d will." % [Reign.TIRED[Reign.number(w) + 1], Will.START], 16, Color("#e0a080")))

	var cols: BoxContainer = VBoxContainer.new() if _narrow() else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	box.add_child(cols)
	var a := VBoxContainer.new()
	var c := VBoxContainer.new()
	for x: VBoxContainer in [a, c]:
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.size_flags_stretch_ratio = 1.35 if x == a else 1.0      # a company with a field for a name has a long one
		x.add_theme_constant_override("separation", 5)
		cols.add_child(x)
	_five = UIKit.title("", 21)
	a.add_child(_five)
	var g := GridContainer.new()
	g.columns = 1 if _narrow() or Reign.companies(w).size() <= 6 else 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 5)
	a.add_child(g)
	var all := Reign.companies(w)
	for u: Unit in all.slice(0, 14): g.add_child(_man(u))
	_named = text("", 16, UIKit.GOLD)
	a.add_child(_named)
	a.add_child(text("The rest take land here. Three companies of them will stand on the walls nearest to him.", 15, UIKit.MUTED))
	_two = UIKit.title("", 21)
	c.add_child(_two)
	for k: String in Reign.WORKS: c.add_child(_job(k))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	(_panel.get_child(-1) as VBoxContainer).add_child(row)
	var no := UIKit.button("Leave it there", func() -> void: picked.emit(-1), 19)
	no.custom_minimum_size = Vector2(180, 50)
	row.add_child(no)
	_go = UIKit.main_button("", func() -> void: if ready_(): Audio.sfx("order"); picked.emit(1), 20)
	_go.custom_minimum_size = Vector2(320, 50)
	row.add_child(_go)
	keep = Reign.bot_keep(w)
	_mark()
	_fit()
	var i: int = await picked
	return {"keep": keep, "works": works} if i > 0 else {}

static func where(war: War) -> String:
	var foe := Reign.next_foe(war)
	var t := Reign.seat(war, foe)
	return "%s is coming. %s" % [War.FAC[foe].n, "He could land on any shore there is." if t.is_empty() else "He'll begin at %s, with the towns round it." % t.name]

## what you'll have, and what goes over to him. The next war is made once to find out, so it can't say anything that isn't so
func begins() -> String:
	var court: String = _then.cap_town("A").get("name", "")
	var L := _then.towns_of("A").map(func(t: Dictionary) -> String: return t.name).filter(func(n: String) -> bool: return n != court)
	var gone := w.towns_of("A").map(func(t: Dictionary) -> String: return t.name).filter(func(n: String) -> bool: return n != court and not n in L)
	return "You'll begin at %s%s.%s" % [court, " with %s" % _and(L) if L.size() else "", " %s to him." % (gone[0] + " goes over" if gone.size() == 1 else _and(gone) + " go over") if gone.size() else ""]

static func _and(L: Array) -> String: return L[0] if L.size() == 1 else ", ".join(L.slice(0, -1)) + " and " + str(L[-1])

func signed() -> String:
	var T := Reign.won_terms(w)
	var L := []
	if T.tribute: L.append("pays you 1,500 drachmae")
	if T.hostages: L.append("has sent hostages, and they'll tell you his first scheme")
	if T.oath: L.append("has kept a company of its men out of his army")
	return "" if L.is_empty() else "%s %s." % [War.FAC[w.state.foe].n, _and(L)]

## a job, with the towns it's about
func job(k: String) -> String:
	match k:
		"walls":
			var from := _then.cell(_then.cap_town("B")) if _then.cap_town("B").size() else _then.cap_cell("A")
			var L := _then.towns_of("A")
			L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(_then.cell(x), from) < HexMap.dist(_then.cell(y), from))
			return "%s get%s another level of wall." % [_and(L.slice(0, Reign.WALLED).map(func(t: Dictionary) -> String: return t.name)), "s" if L.size() == 1 else ""] if L.size() else Reign.WORKS[k].d
		"friends":
			var L := Reign._quarrel(_then).map(func(t: Dictionary) -> String: return t.name)
			return "%s stop fighting over a field, and both of them are your friends." % _and(L) if L.size() > 1 else Reign.WORKS[k].d
	return Reign.WORKS[k].d

func most() -> int: return mini(Reign.KEEP, Reign.companies(w).size())
func ready_() -> bool: return keep.size() == most() and works.size() == Reign.TIME_FOR

func _man(u: Unit) -> UIKit.PickRow:
	var r := UIKit.PickRow.new()
	r.hbox.add_child(Icons.rect("c_" + u.cls if Icons.has("c_" + u.cls) else "sword", 26, UIKit.GOLD))
	var n := text(u.name, 17)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.hbox.add_child(n)
	var said := "level %d" % u.lvl + ("" if u.kills == 0 else ", %d destroyed" % u.kills)
	var l := text(said, 15, UIKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.hbox.add_child(l)
	r.tooltip_text = "Level %d. They've destroyed %s." % [u.lvl, "nobody yet" if u.kills == 0 else "1 company" if u.kills == 1 else "%d companies" % u.kills]
	r.pressed.connect(func() -> void: _toggle(keep, u.id, most()))
	_men[u.id] = r
	return r

func _job(k: String) -> UIKit.PickRow:
	var why := Reign.cant(_then, k)
	var r := UIKit.PickRow.new(false, why == "")
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.hbox.add_child(vb)
	for x: Array in [[Reign.WORKS[k].n, 18, UIKit.CREAM if why == "" else UIKit.MUTED], [job(k) if why == "" else why + ".", 15, UIKit.MUTED]]:
		var l := text(x[0], x[1], x[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
	r.pressed.connect(func() -> void: _toggle(works, k, Reign.TIME_FOR))
	_jobs[k] = r
	return r

## one more than there's room for puts the oldest choice back
func _toggle(L: Array, x: Variant, n: int) -> void:
	if x in L: L.erase(x)
	else:
		L.append(x)
		if L.size() > n: L.pop_front()
	_mark()

func _mark() -> void:
	for id: int in _men: _men[id].on = id in keep; _men[id]._dress()
	for k: String in _jobs: _jobs[k].on = k in works; _jobs[k]._dress()
	_five.text = "The %s you keep, %d of %d" % ["five" if most() == 5 else "companies", keep.size(), most()]
	_two.text = "There's time for two of these" if works.is_empty() else "And one more" if works.size() == 1 else "That's the two winters"
	var H := Reign.honours(w, Reign.companies(w).filter(func(u: Unit) -> bool: return u.id in keep))
	for id: int in _men:
		var l := _men[id].hbox.get_child(1) as Label
		l.text = H.get(id, w.battle.unit_by_id(id).name)
		l.add_theme_color_override("font_color", UIKit.GOLD if H.has(id) else UIKit.CREAM)
	_named.text = "" if H.is_empty() else "%s the name of the field where %s broke his army." % ["One company takes" if H.size() == 1 else "%s companies take" % ["", "", "Two", "Three", "Four", "Five"][H.size()], "it" if H.size() == 1 else "they"]
	_named.visible = _named.text != ""
	_go.disabled = not ready_()
	_go.text = "Let him come" if ready_() else "Pick %s" % ("your companies" if keep.size() < most() else "two things to do" if works.is_empty() else "one more thing to do")

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo() or _go == null: return
	get_viewport().set_input_as_handled()
	match (e as InputEventKey).keycode:
		KEY_ENTER, KEY_KP_ENTER: if ready_(): picked.emit(1)
