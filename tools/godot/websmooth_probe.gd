extends Node
## Put into a built game by websmooth.js and never part of one. It reads the battle and says where things are on the page,
## so that a real pointer can be sent there. It gives no orders and changes no rules. Whatever it touches has to be there
## in every build that is measured, so it goes by the names of things and asks before it uses one.
## websmooth.js calls PROBE_CALL between two pictures; nothing here runs while a picture is made.

var _cb: JavaScriptObject
var _win: JavaScriptObject

func _enter_tree() -> void:
	# a battle to carry on, or a campaign, is laid down before the title looks for one
	_win = JavaScriptBridge.get_interface("window")
	for k: String in ["battle-in-progress.json", "spearwon-tactics-v1.json", "war-in-progress.json"]:
		var t: Variant = JavaScriptBridge.eval("(window.SAVES || {})['%s'] || ''" % k, true)
		if str(t) != "": FileAccess.open("user://" + k, FileAccess.WRITE).store_string(str(t))
	_cb = JavaScriptBridge.create_callback(_asked)
	_win.PROBE_CALL = _cb

## the battle's own dice are thrown when it is made: the same seed for every build, until there is a battle
func _process(_d: float) -> void:
	var v: Variant = _view()
	if v == null: seed(11)
	else: set_process(false)

func _view() -> Variant:
	var m := get_tree().current_scene
	if m == null or not "view" in m or not is_instance_valid(m.view) or m.view.preview or m.view.hud == null: return null
	return m.view

func _asked(_a: Array) -> void: _win.PROBE = JSON.stringify(_state())

func _page(p: Vector2) -> Array:
	var k := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	return [snappedf(p.x * k.x, 0.1), snappedf(p.y * k.y, 0.1)]

func _buttons(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.visible or n is CanvasLayer and not n.visible: return
	if n is BaseButton and n.is_visible_in_tree() and not n.disabled:
		var t: String = str(n.text) if "text" in n else ""
		if t == "" and "head" in n: t = str(n.head)          # the title's own
		out.append([t, _page(n.get_global_rect().get_center())])
	for c in n.get_children(): _buttons(c, out)

func _on_page(v: Node, p: Vector3) -> Variant:
	if v.rig.cam.is_position_behind(p): return null
	var s: Vector2 = v.rig.cam.unproject_position(p)
	var r := get_viewport().get_visible_rect().grow(-14)
	return s if r.has_point(s) else null

func _state() -> Dictionary:
	var over := get_viewport().gui_get_hovered_control()
	var o := {"over": str(over.name) if over else "", "buttons": []}
	_buttons(get_tree().root, o.buttons)
	# a battle that is still being made ready behind the card isn't one yet
	var m := get_tree().current_scene
	if m and "_curtain" in m and is_instance_valid(m._curtain): return o
	var x: Variant = _view()
	if x == null: return o
	var v: Node = x
	var b: Object = v.b
	o.battle = true
	o.turn = b.turn; o.phase = b.phase; o.done = b.over; o.busy = v.busy; o.drawing = v.drawing; o.mode = v.mode; o.moved = v.moved
	o.throwing = "royal" in v and v.royal.throwing
	o.talk = v.hud.dialogue_open(); o.modal = v.hud.modal != null; o.cards = v.hud.has_node("PursuitCards"); o.running = "pursuit" in b and not b.pursuit.is_empty()
	o.end = _page(v.hud.end_btn.get_global_rect().get_center())
	o.says = v.hud.end_btn.text
	o.fc = v.hud.forecast.visible; o.dist = v.rig.dist
	o.sel = v.sel.id if v.sel else 0
	o.ours = []; o.foes = []
	for u: Object in b.units:
		if not u.alive() or not v.nodes.has(u.id): continue
		var s: Variant = _on_page(v, v.nodes[u.id].position + Vector3(0, 1.4, 0))
		var e := {"id": u.id, "n": u.name, "at": _page(s) if s != null else null, "hit": s != null and v._pick_unit(s) == u, "hp": u.hp}
		# somebody's plate lies over his men: his own plate is the thing to click, as it is for a player
		if s != null and not e.hit and "_plate_on" in v and v._plate_on.has(u.id):
			var on: Vector2 = v._plate_on[u.id].get_center()
			if get_viewport().get_visible_rect().has_point(on) and v._pick_unit(on) == u: e.hit = true; e.at = _page(on)
		if u.side == "A": e.can = b.can_order(u) and (u.paid >= 0 or b.cp >= b.cost(u)); e.lead = u.hero or "king" in u and u.king; o.ours.append(e)
		else: e.strike = v.sel != null and v.atk_set.has(b.hex_of(u).i) and not v.moved; o.foes.append(e)
	o.hexes = []
	if v.sel and v.mode == "move" and not v.moved:
		var foes: Array = b.side_units("B")
		for k: Variant in v.rg:
			var h: Object = v.rg[k].h
			if b.unit_at(h): continue
			var s: Variant = _on_page(v, v.field.cell_pos(h))
			if s == null or v._pick_unit(s) != null or v._pick_cell(s) != h: continue
			o.hexes.append([snappedf(b.nearest_dist(h, foes), 0.01), h.i, _page(s)])
		o.hexes.sort()
	if b.mode == "war":
		o.towns = []
		for t: Dictionary in b.scenario.towns_of("A"):
			var c: Object = b.map.cells[int(t.i)]
			var s: Variant = _on_page(v, v.field.cell_pos(c))
			if s != null and v._pick_unit(s) == null and v._pick_cell(s) == c and b.unit_at(c) == null: o.towns.append(_page(s))
		if "landing" in v and v.landing and v.landing.due():
			o.landing = true; o.shores = _shores(v.landing)
	if "general" in v and v.general:
		var g: Object = v.general.general()
		o.general = g.id if g and not g.unseen and v.general.takes(g) else 0
		o.looking = v.general.looking
		o.tablet = v.general.tablet.visible
		var leaves := []
		if o.tablet: _leaves(v.general.tablet, leaves)
		o.leaves = leaves
	return o

func _leaves(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.size.y > 60.0 and c.size.x < 260.0: out.append(_page(c.get_global_rect().get_center()))
		_leaves(c, out)

## the shores the king can land on, while he is asked for one
func _shores(l: Object) -> Array:
	var out := []
	if l.choosing: for k: String in l.tags: if l.tags[k].tag.visible: out.append(_page(l.tags[k].tag.get_global_rect().get_center()))
	return out
