extends Node
## Plays the real game with real clicks, choices and menus and all, and says so when a button can't be reached, nothing
## can be clicked, a turn never comes back or a script fails. Run it with play_by_hand.sh.
var m: Main
var rng := RandomNumberGenerator.new()
var last := ""
var said := {}
var tally := {}
func soft(id: String, t: String) -> void:
	tally[id] = [int(tally.get(id, [0, 0])[0]) + 1 if int(tally.get(id, [0, -9])[1]) >= Engine.get_process_frames() - 6 else 1, Engine.get_process_frames()]
	if tally[id][0] >= 8 and not get_tree().paused: bad(t)
func bad(t: String) -> void:
	if said.has(t): return
	said[t] = 1
	print("PROBLEM ", t, "   after: ", last)
	# where the corner of the screen stood, for a button that wouldn't fit
	for h: Hud in get_tree().root.find_children("*", "Hud", true, false):
		if t.begins_with("cut off") or t.begins_with("off screen"): print("  the corner: ", h.ord.get_global_rect(), " wants ", h.ord.get_combined_minimum_size(), " hold ", h.hold_btn.get_global_rect() if h.hold_btn.visible else "away", " size ", h.size, " runs ", h.is_processing(), " busy ", h.end_btn.disabled)
func fr(n: int) -> void:
	for i in n: await get_tree().process_frame
func click(p: Vector2, btn := MOUSE_BUTTON_LEFT) -> void:
	var mv := InputEventMouseMotion.new(); mv.position = p; mv.global_position = p; mv.relative = Vector2(1,1)
	get_viewport().push_input(mv, true)
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = btn; e.pressed = d; e.position = p; e.global_position = p
		get_viewport().push_input(e, true)
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d
		get_viewport().push_input(e, true)
func buttons(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.is_visible_in_tree(): return
	if n.is_queued_for_deletion(): return
	if n is BaseButton and not n.disabled: out.append(n)
	for c in n.get_children(): buttons(c, out)
func in_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer: return true
		p = p.get_parent()
	return false
func label(b: Node) -> String:
	if "head" in b: return str(b.head)
	if "title" in b: return str(b.title)
	return (b.text if b is Button and b.text != "" else str(b.get_path()).right(50)).replace("\n", " | ")
func reach(b: Control) -> bool:
	var p := b.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new(); mv.position = p; mv.global_position = p
	get_viewport().push_input(mv, true)
	var h := get_viewport().gui_get_hovered_control()
	return h == b or (h and b.is_ancestor_of(h))
func start(ch: String) -> void:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if ch.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	if ch.begins_with("eryx"): c.data.flags.eryxPath = ch
	c.save()
	m._start(c)
const OWN := ["Row ", "Land the men", "Shout", "Lock shields", "Open lanes", "Up the wall", "Call ", "Show the flags", "Open the gate", "Over the wall", "Aim the ships", "The ships are aimed"]
func note(d: Dictionary, k: String) -> void: d[k] = int(d.get(k, 0)) + 1
func tap_at(v: BattleView, p: Vector3, up: float) -> void:
	v.rig.look_at_point(p, 40.0); v.rig.snap()
	await fr(1)
	if not is_instance_valid(v): return
	if OS.get_environment("LOUD"): print("  ", last)
	click(v.rig.cam.unproject_position(p + Vector3(0, up, 0)))
	await fr(2)
func tap_hex(v: BattleView, c: Cell) -> void: await tap_at(v, v.field.cell_pos(c), 0.0)
func tap_unit(v: BattleView, u: Unit) -> void: await tap_at(v, v.nodes[u.id].position, 1.0)

# ------------------------------------------------------------------ War

const POWERS := ["mac", "car", "rom", "syr"]
var _war_t := 0              ## when something was last brought about in the war being played
var _named := 0              ## ways through the war, taken in turn: the second wind, his will, an officer and so on

## the page to choose a war on, with the power asked for already picked
func war_page(k: String) -> void:
	var foes := POWERS.filter(func(x: String) -> bool: return x != k)
	m._war_setup({"pfac": k, "foe": foes[rng.randi() % 3], "size": ["s", "s", "m"][rng.randi() % 3], "diff": 1.0})

## the middle of a thing that is drawn and clicked rather than being a button, if nothing lies over it
func open_at(p: Vector2, on: Control) -> bool:
	var mv := InputEventMouseMotion.new(); mv.position = p; mv.global_position = p
	get_viewport().push_input(mv, true)
	var h := get_viewport().gui_get_hovered_control()
	return h == on or h != null and on.is_ancestor_of(h)

## what the pointer is on, and whose it is
func over() -> String:
	var n: Node = get_viewport().gui_get_hovered_control()
	var L := []
	while n and L.size() < 5: L.append("%s %s" % [n.name, (n.get_script() as Script).resource_path if n.get_script() else n.get_class()]); n = n.get_parent()
	return " in ".join(L)

## a player's hands in a War: the landing, the tablet, the pursuit, and the table. True when that was this moment's click
func war_step(v: BattleView, heads: Dictionary) -> bool:
	var w := v.b.scenario as War
	var b := v.b
	if b.over and not v.has_meta("ended") and w.state.why != "": v.set_meta("ended", true); note(heads, "war ended: " + w.state.why)
	if v.landing and v.landing.film:
		if last != "the landing film": note(heads, "watched the landing"); last = "the landing film"
		if rng.randf() < 0.01: last = "skip the film"; note(heads, last); click(Vector2(600, 300))
		return true
	if v.landing and v.landing.choosing:
		var keys: Array = v.landing.tags.keys()
		var k: String = keys[rng.randi() % keys.size()]
		var tag: Control = v.landing.tags[k].tag
		var p := tag.get_global_rect().get_center()
		if not get_viewport().get_visible_rect().encloses(tag.get_global_rect()): bad("the shore %s has its name off the screen: %s" % [k, tag.get_global_rect()])
		if not open_at(p, tag): bad("the shore %s can't be reached, %s is in the way" % [k, over()]); return true
		await fr(2)
		if not is_instance_valid(v): return true
		if v.landing.looked != k: bad("pointing at %s showed %s" % [k, v.landing.looked])
		if v.landing.card.get_global_rect().intersects(tag.get_global_rect()): bad("the card lies over the shore it's about, %s" % k)
		note(heads, "looked at a shore")
		if rng.randf() < 0.4:
			last = "land at " + k; note(heads, "landed"); click(p)
			await fr(3)
		return true
	var t := v.hud.modal as PeaceView if is_instance_valid(v.hud.modal) and v.hud.modal is PeaceView else null
	if t:
		# it takes no notice of a press until nothing has been pressed for half a second
		if not t.has_meta("met"): t.set_meta("met", true); note(heads, "table: " + t.mode); await get_tree().create_timer(0.7).timeout; return true
		if t._done or t._map == null or not t.mine() or rng.randf() < 0.35: return false      # the buttons are pressed like any others
		if rng.randf() < 0.6 and t._map.towns.size():
			var x: Dictionary = t._map.towns[rng.randi() % t._map.towns.size()]
			last = "ask for " + x.t.name
			if not open_at(t._map.global_position + x.at, t._map): bad("%s can't be reached on the map at the table" % x.t.name)
			click(t._map.global_position + x.at)
		elif t._seals.size():
			var s: Control = t._seals.values()[rng.randi() % t._seals.size()]
			last = "ask for " + s.term
			if not open_at(s.get_global_rect().get_center(), s): bad("%s can't be reached at the table" % s.term)
			click(s.get_global_rect().get_center())
		await fr(1)
		if is_instance_valid(t) and t.left() < 0: bad("more was asked for than he'll give")
		return true
	if v.hud.modal or v.busy or b.over or b.phase != "player" or v.aim_k != "" or not b.turn_started: return false
	if WarPursuit.running(b) and rng.randf() < 0.5:
		var l := WarPursuit.matches(b) if PursuitView.key(b) == "ride" else WarPursuit.near(b).map(func(u: Unit) -> Array: return [u, null])
		if l.size():
			v._select(l[0][0]); await fr(3)
			if not is_instance_valid(v) or v.sel == null: return true
			if l[0][1]: last = "ride down " + l[0][1].name; note(heads, "sent after somebody"); await tap_unit(v, l[0][1])
			elif WarPursuit.wagon(b): last = "march onto the wagons"; note(heads, "sent to the wagons"); await tap_hex(v, WarPursuit.wagon(b))
			return true
	if WarPursuit.running(b): return false
	if rng.randf() < 0.012 and not (v.landing and v.landing.choosing):
		last = "left the war and came back"; note(heads, last)
		v._autosave()
		if FileAccess.file_exists(Main.WAR_SAVE): m._continue_war(); await fr(8)
		return true
	if Peace.can_ask(w) == "" and rng.randf() < 0.06:
		last = "ask him for peace"
		if v.war_ui.page != "him": click(v.war_ui._him_btn.get_global_rect().get_center()); await fr(3)
		if not is_instance_valid(v): return true
		for x: Node in v.war_ui._body.get_children():
			if x is Control and (x as Control).tooltip_text.begins_with("He names his terms"): v.war_ui._scroll.ensure_control_visible(x); await fr(2); click((x as Control).get_global_rect().get_center()); note(heads, last); break
		return true
	if Scheme.can_name(w) and not v.general.tablet.visible and v.sel == null and rng.randf() < 0.1:
		last = "click his stores"
		var i := int(Scheme.goods(w).i)
		if i >= 0: await tap_hex(v, b.map.cells[i])
		if is_instance_valid(v) and v.general.tablet.visible: note(heads, "the tablet came out")
		return true
	# a war has more in it than a few minutes of clicking gets to, so now and then the next thing is brought about, by the rules' own hands
	if Time.get_ticks_msec() - _war_t < 9000 or v.landing and v.landing.due(): return false
	_war_t = Time.get_ticks_msec()
	_named += 1
	match _named % 5:
		0:
			w.state.officer = "Himilco"
			last = "an officer is brought in"
		1:
			if Will.of(w, "B") > 30: Will.add(w, "B", 38 - Will.of(w, "B"), "town")
			last = "his will is low"
		2:
			var open: Array = w.state.fields.filter(func(f: Dictionary) -> bool: return f.broke == "")
			if open.size(): open[0]["B" if rng.randf() < 0.7 else "A"].ledger = 200.0; last = "an army in War has had enough"
			else: _fight(b); last = "two armies are put together"
		3:
			if Will.of(w, "A") > 50: Will.add(w, "A", 45 - Will.of(w, "A"), "town")
			last = "our will is low"
		4:
			if rng.randf() < 0.5: Will.add(w, "B" if rng.randf() < 0.6 else "A", -100, "town"); last = "somebody's will is gone"
	note(heads, last)
	b.check_end()
	v._simple(func() -> void: pass)
	return true

## three of ours and three of theirs, side by side, and the first blow struck
func _fight(b: Battle) -> void:
	var ours: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.routed and u.cls != "siege" and u.t != "militia").slice(0, 4)
	var them: Array = b.side_units("B").filter(func(u: Unit) -> bool: return not u.hero and not u.routed and u.cls != "siege" and u.t != "militia" and not Fields._lord(u)).slice(0, 4)
	if ours.size() < 3 or them.size() < 3: return
	var at: Cell = b.hex_of(ours[0])
	var spots: Array = (b.scenario as War)._spots(at, 8)
	for u: Unit in ours.slice(1) + them:
		if spots.is_empty(): return
		b.place_unit(u, spots.pop_front())
	m.view._sync()
	for a: Unit in ours: for d: Unit in them:
		if HexMap.dist(a, d) == 1 and b.can_order(a): Fields.opened(b, a, d); return

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; _go()
func _go() -> void:
	rng.seed = int(OS.get_environment("SEED")); seed(rng.seed)
	var vs := Vector2i(int(OS.get_environment("W")), int(OS.get_environment("H")))
	get_window().size = vs
	m = load("res://view/main.tscn").instantiate() if ResourceLoader.exists("res://view/main.tscn") else Main.new()
	get_tree().root.add_child(m)
	await fr(10)
	print("VS ", get_viewport().get_visible_rect().size)
	var t0 := Time.get_ticks_msec()
	var mode := OS.get_environment("MODE")
	var secs := float(OS.get_environment("SECS"))
	var busy0 := 0
	var none0 := 0
	var turns := 0; var steps := 0; var modals := 0; var seen_t := -1
	var begun := false; var rode := false; var throws := 0; var rides := 0
	var heads := {}              # how often each new thing was reached: a plan called, a boat rowed, an army broken
	var talk := ""; var talk0 := 0; var quiet0 := Time.get_ticks_msec()
	var fought: Battle = null; var broke := ""; var since := 0
	BreakShow.whole = true       # an army breaks in full even with no screen
	var war_as := OS.get_environment("CH") if OS.get_environment("CH") in POWERS else ""
	if war_as != "": war_page(war_as); await fr(10)
	elif OS.get_environment("CH") != "": start(OS.get_environment("CH")); await fr(10)
	while (Time.get_ticks_msec() - t0) / 1000.0 < secs:
		steps += 1
		await fr(2)
		var v: BattleView = m.view
		if v and v.preview or v == null:
			# back at the title. With a chapter asked for, that is the one to be in
			if OS.get_environment("CH") != "" and Time.get_ticks_msec() - quiet0 > 12000:
				quiet0 = Time.get_ticks_msec()
				if war_as != "": war_page(war_as); await fr(10)
				else: start(OS.get_environment("CH"))
				continue
		else: quiet0 = Time.get_ticks_msec()
		# it pressed New campaign or the like, and is in some other battle
		var asked := OS.get_environment("CH")
		if asked != "" and war_as == "" and v and not v.preview and v.b.mode == "story" and not v.busy and not v.b.over and not Retreat.sounded(v.b):
			if not asked.begins_with(str(v.b.scenario.id())): note(heads, "wandered off"); start(asked); await fr(10); continue
			if v.b.turn != seen_t: note(heads, "turns in " + asked)
		var S := get_viewport().get_visible_rect()
		if v and not v.preview:
			v.spd = 80.0
			if v.b.turn != seen_t: seen_t = v.b.turn; turns += 1
		if v and not v.hud: v = null
		if v and not v.preview and v.b.mode == "war" and not get_tree().paused and not is_instance_valid(m._curtain):
			if v.landing and (v.landing.film or v.landing.choosing): busy0 = 0; none0 = 0
			# WIN=1: every war is won after a few turns, to see more of what comes after one
			if OS.get_environment("WIN") != "" and v.b.turn > 3 and not v.busy and not v.b.over and v.b.phase == "player" and not v.hud.modal and rng.randf() < 0.02:
				Will.add(v.b.scenario as War, "B", -200, "quarters")
				if Reign.on(v.b.scenario as War): note(heads, "won war %d of the reign" % Reign.number(v.b.scenario as War))
			if await war_step(v, heads): continue
		var page: Array = m.find_children("*", "WarPage", true, false)
		if page.size() and not page[0].has_meta("met"):
			page[0].set_meta("met", true); note(heads, "read the last page"); await get_tree().create_timer(0.8).timeout
			continue
		if page.size() and rng.randf() < 0.7:
			# an island that's won is kept, three times out of four
			var B := []
			buttons(page[0], B)
			var keep_it: Array = B.filter(func(x: Control) -> bool: return x is Button and (x as Button).text == "Hold the island" and reach(x))
			if keep_it.size(): note(heads, "held the island"); last = "Hold the island"; click(keep_it[0].get_global_rect().get_center()); await fr(6); continue
		var cold: Array = m.find_children("*", "WinterPage", true, false)
		if cold.size() and not cold[0].is_queued_for_deletion() and rng.randf() < 0.85:
			var pg: WinterPage = cold[0]
			var want: Control = pg._go if pg.ready_() else pg._jobs.values()[rng.randi() % pg._jobs.size()] if pg.works.size() < Reign.TIME_FOR else pg._men.values()[rng.randi() % pg._men.size()]
			if pg.ready_(): note(heads, "a winter chosen")
			last = "winter"; click(want.get_global_rect().get_center()); await fr(3); continue
		var L := []
		buttons(m, L)
		var ok := []
		for b: Control in L:
			var r := b.get_global_rect()
			var cc := r.get_center()
			if not S.has_point(cc):
				if not in_scroll(b) and b.modulate.a > 0: soft("o" + label(b), "off screen: %s %s" % [label(b), r])
				continue
			if not S.grow(2).encloses(r) and not in_scroll(b): soft("c" + label(b), "cut off: %s %s" % [label(b), r])
			ok.append(b)
		if v and v.hud and v.hud.modal: modals += 1
		var hit := []
		for b in ok: if reach(b): hit.append(b)
		var map: Array = m.find_children("*", "RoadMap", true, false)
		if map.size() and not map[0].walking and map[0].sel < 0 and map[0]._cards.size():
			# the roads are cards, not buttons
			var road: Control = map[0]._cards[rng.randi() % map[0]._cards.size()]
			last = "pick a road"; click(road.get_global_rect().get_center()); none0 = 0; continue
		if m.ui and m.ui.get_children().any(func(x: Node) -> bool: return x is Hud and (x as Hud).dialogue_open()):
			# the talk in camp, before there is anything to press
			last = "talk in camp"; click(S.size * 0.5); none0 = 0; continue
		if not (v and v.hud and v.hud.dialogue_open()): talk = ""
		if hit.is_empty() and m.find_children("*", "Opening", true, false).size():
			none0 = 0          # a film has nothing to press
			if last != "film": note(heads, "watched a film"); last = "film"
		if hit.is_empty() and not (v and v.hud and v.hud.dialogue_open()):
			if none0 == 0: none0 = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - none0 > 15000: 
				var h := get_viewport().gui_get_hovered_control()
				bad("nothing to click for 15 s, time at %.2f: buttons %s  over %s  paused %s view %s %s" % [Engine.time_scale, L.map(label), h.get_path() if h else null, get_tree().paused, v, [v.busy, v._computer, v.b.phase, v.b.over, v.b.turn, v._end_event] if v else []]); none0 = 0
		else: none0 = 0
		if v and not v.preview and v.busy and not v.hud.modal and not v.hud.dialogue_open() and not get_tree().paused and not (v.hud.duel and v.hud.duel.visible) and not v.b.over and L.size() > 0:
			if busy0 == 0: busy0 = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - busy0 > 15000: bad("busy for 15 s, turn %d phase %s" % [v.b.turn, v.b.phase]); busy0 = 0
		else: busy0 = 0
		if v and v.hud and v.hud.dialogue_open() and rng.randf() < 0.8:
			var line: String = v.hud.dlg_text.text
			if line != talk: talk = line; talk0 = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - talk0 > 20000: bad("the talk won't go on: %s  over %s" % [line, get_viewport().gui_get_hovered_control().get_path() if get_viewport().gui_get_hovered_control() else null]); talk0 = Time.get_ticks_msec()
			last = "dialogue"; click(S.size * 0.5); continue
		var fight: bool = v != null and v.hud != null and not v.preview and not get_tree().paused
		if fight and v.b.turn_started != begun:
			begun = v.b.turn_started
			if begun and KingSpear.on(v.b):
				throws += 1
				if not KingSpear.thrown(v.b): bad("turn 1 began and the spear was never thrown")
		if fight and bool(v.b.king.get("used", false)) != rode:
			rode = not rode
			if rode: rides += 1
		if fight and v.b != fought: fought = v.b; broke = ""; since = Time.get_ticks_msec()
		if fight and not v.b.army.is_empty() and str(v.b.army.broke) != broke:
			broke = str(v.b.army.broke); note(heads, "their army broke" if broke == "B" else "our army broke")
		if fight and PursuitView.asking(v.b) and v.hud.has_node("PursuitCards"): note(heads, "the three cards (pictures)")
		if fight and not v.busy and not v.hud.modal and v.b.turn_started and not v.b.over and not v.drawing and v.b.phase == "player" and rng.randf() < 0.012:
			# he closes the game and opens it again
			last = "left and came back"; note(heads, "reopened in the pursuit" if Pursuit.on(v.b) else "reopened")
			if OS.get_environment("LOUD"): print("  ", last)
			if v.b.mode == "story": v._autosave()
			if FileAccess.file_exists(m.BATTLE_SAVE) and v.b.mode == "story": m._continue(); await fr(6)
			continue
		if fight and not v.busy and not v.hud.modal and v.b.turn_started and v.b.phase == "player" and not v.b.over and v.aim_k == "":
			var b2 := v.b
			if Pursuit.running(b2) and b2.pursuit.k == "ride" and rng.randf() < 0.5:
				var l := Pursuit.matches(b2)
				if l.size():
					v._select(l[0][0]); await fr(3)
					if is_instance_valid(v) and v.nodes.has(l[0][1].id): last = "ride down " + l[0][1].name; await tap_unit(v, l[0][1]); note(heads, "sent after somebody")
					continue
			if Pursuit.running(b2) and b2.pursuit.k == "camp" and rng.randf() < 0.4:
				var l := Pursuit.near_camp(b2)
				if l.size():
					v._select(l[0]); await fr(3)
					last = "march into the camp"; note(heads, "sent to the camp")
					if is_instance_valid(v) and v.sel: await tap_hex(v, Army.camp(b2, "B"))
					continue
			if not Pursuit.on(b2) and Plan.can_call(b2) and not v.general.tablet.visible and v.sel == null and rng.randf() < 0.12 and v.nodes.has(Plan.general(b2).id):
				last = "click the general"; note(heads, "looked with him")
				await tap_unit(v, Plan.general(b2))
				continue
			# a long battle, or a dull one, is brought to its end as the rules end one
			if not Pursuit.on(b2) and Army.on(b2) and b2.turn >= 2 and Time.get_ticks_msec() - since > 12000 and rng.randf() < 0.05:
				b2.army["B" if rng.randf() < 0.8 else "A"].ledger = 200.0; since = Time.get_ticks_msec()
				last = "an army has had enough"
				var ours: Array = b2.side_units("A").filter(func(x: Unit) -> bool: return b2.can_order(x))
				if ours.size(): v._select(ours[0]); await fr(3)
				if ours.size() and is_instance_valid(v) and not b2.over: v._simple(func() -> void: b2.order_wait(ours[0]))
				continue
		if fight and not v.busy and not v.hud.modal and v.aim_k in PieceB.AIMS and rng.randf() < 0.7:
			var on: Array = v.feats._reach.keys() if v.aim_k == "ships" else v.feats._spots.map(func(c: Cell) -> int: return c.i)
			last = "aim " + v.aim_k; note(heads, last)
			if on.size(): await tap_hex(v, v.b.map.cells[int(on[rng.randi() % on.size()])])
			if not is_instance_valid(v) or v.feats.plan.is_empty(): continue
			await fr(2)
			var P := []
			buttons(v.hud.forecast, P)
			if P.is_empty(): bad("a jump was aimed and there is nothing to press"); continue
			last = "press " + label(P[0]); note(heads, last)
			click((P[0] as Control).get_global_rect().get_center())
			continue
		if fight and not v.busy and not v.hud.modal and v.aim_k == "" and rng.randf() < 0.35:
			# the orders that belong to one battle, and the tablet's drawings
			var mine := hit.filter(func(x: Control) -> bool: return OWN.any(func(t: String) -> bool: return label(x).begins_with(t)) or v.general.tablet.visible and v.general.tablet.is_ancestor_of(x))
			if mine.size():
				var x: Control = mine[rng.randi() % mine.size()]
				last = "press " + label(x); note(heads, "the tablet" if v.general.tablet.is_ancestor_of(x) else label(x).get_slice(" \u00b7", 0))
				if OS.get_environment("LOUD"): print("  ", last)
				click(x.get_global_rect().get_center())
				await fr(1)
				continue
		if fight and not v.busy and not v.hud.modal and (v.royal.throwing or v.aim_k in KingOrders.AIMS) and rng.randf() < 0.6:
			# the throw, throwing it on and the charge: mostly a hex that answers, as a player would
			var on: Array = v.royal.lines.keys() if v.aim_k == "charge" else v.royal.zone.keys()
			if on.size():
				var c: Cell = v.b.map.cells[int(on[rng.randi() % on.size()])]
				v.rig.look_at_point(v.field.cell_pos(c), 40.0); v.rig.snap()
				await fr(1)
				if not is_instance_valid(v): continue
				var q := v.rig.cam.unproject_position(v.field.cell_pos(c)); last = "aim at a hex, %s" % (v.aim_k if v.aim_k else "throw")
				if OS.get_environment("LOUD"): print("  ", last)
				if S.has_point(q): click(q)
				if v.royal.plan.is_empty(): continue
				await fr(2)
				if not is_instance_valid(v): continue
				var P := []
				buttons(v.hud.forecast, P)
				if P.size() == 0: bad("a charge was aimed and there is nothing to press"); continue
				var go: Control = P[0 if rng.randf() < 0.7 else P.size() - 1]
				last = "press " + label(go)
				if OS.get_environment("LOUD"): print("  ", last)
				click(go.get_global_rect().get_center())
				continue
		if fight and not v.busy and not v.hud.modal and v.aim_k == "" and v.b.turn_started and King.unit(v.b) and v.b.can_order(King.unit(v.b)) and not v.b.king.get("used", false) and rng.randf() < 0.05:
			# random clicks hardly ever bring him within reach of anybody, so he is stood where he has a line and selected
			var k := King.unit(v.b)
			var home: Cell = v.b.hex_of(k)
			for foe: Unit in v.b.side_units("B"):
				for c: Cell in v.b.map.neighbors(v.b.hex_of(foe)):
					if not King.lines(v.b).is_empty() or c.edge or c.water() or c.cost() >= 4 or v.b.unit_at(c): continue
					v.b.place_unit(k, c)
			if King.lines(v.b).is_empty(): v.b.place_unit(k, home)
			v._sync()
			v._select(k); await fr(3)
			hit = hit.filter(func(x: Variant) -> bool: return is_instance_valid(x))
			if not is_instance_valid(v): continue
		if fight and not v.busy and not v.hud.modal and v.aim_k == "" and v.sel and rng.randf() < 0.5:
			# an order of the king's that can be given is given
			for x in hit:
				if label(x).begins_with("Charge ·") or label(x) == "Throw it on":
					last = "press " + label(x)
					if OS.get_environment("LOUD"): print("  ", last)
					click((x as Control).get_global_rect().get_center())
					await fr(2)
					break
			if not is_instance_valid(v) or v.aim_k != "": continue
		if fight and not v.busy and not v.hud.modal and rng.randf() < 0.55:
			# a company, an enemy near it or a hex, clicked where it stands on the screen
			var p := Vector2.INF
			var pool: Array = v.b.units.filter(func(u): return u.alive() and v.nodes.has(u.id))
			var w := rng.randf()
			if w < 0.7 and pool.size():
				var u: Unit = pool[rng.randi() % pool.size()]
				var k := King.unit(v.b)
				if k and v.b.can_order(k) and rng.randf() < 0.3: u = k
				elif rng.randf() < 0.5 and v.sel == null:
					var mine: Array = v.b.side_units("A").filter(func(x): return v.b.can_order(x))
					if mine.size(): u = mine[rng.randi() % mine.size()]
				v.rig.look_at_point(v.nodes[u.id].position, 40.0); v.rig.snap() if v.rig.has_method("snap") else null
				await fr(1)
				if not is_instance_valid(v) or not v.nodes.has(u.id): continue
				p = v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1, 0)); last = "tap " + u.name
			elif v.sel:
				var cs: Array = v.b.map.neighbors(v.b.hex_of(v.sel))
				p = v.rig.cam.unproject_position(v.field.cell_pos(cs[rng.randi() % cs.size()])); last = "tap hex"
			else: p = Vector2(rng.randf() * S.size.x, rng.randf() * S.size.y); last = "tap anywhere"
			if S.has_point(p): click(p)
			continue
		if rng.randf() < 0.06:
			var k: int = [KEY_ESCAPE, KEY_TAB, KEY_F, KEY_C, KEY_T, KEY_U, KEY_X, KEY_SPACE, KEY_ENTER, KEY_1, KEY_2, KEY_3, KEY_F3, KEY_M, KEY_G][rng.randi() % 15]
			last = "key " + OS.get_keycode_string(k); key(k); continue
		hit = hit.filter(func(x: Variant) -> bool: return is_instance_valid(x))       # some may have gone while we waited
		if hit.is_empty(): continue
		var b: Control = hit[rng.randi() % hit.size()]
		var lab := label(b)
		if fight and rng.randf() < 0.45:
			for x in hit: if label(x).begins_with("End turn") or label(x) in ["Begin battle", "Throw the spear"]: b = x; lab = label(x)
		if not fight:
			var want: String = {"war": "War for Sicily", "story": "New campaign", "field": "A single battle"}[mode]
			for x in hit: if label(x) == want and rng.randf() < 0.7: b = x; lab = want
			for x in hit: if label(x) in ['Veteran','Recruit','Start the war','Begin the war','To the beach','March','Begin battle','Throw the spear','A new war','To battle'] and rng.randf() < 0.4: b = x; lab = label(x)
		if lab.contains("Save and leave") and rng.randf() < 0.96: continue
		if lab.contains("over") and lab.contains("Start this") and rng.randf() < 0.96: continue
		if ('Library' in lab or lab in ['Chronicle','Field manual','Credits']) and rng.randf() < 0.8: continue
		if (lab in ['Close','Back to the battle'] or 'Back' in lab): pass
		elif not fight and rng.randf() < 0.3:
			for x in hit: if label(x) in ['Close', 'Back']: b = x; lab = label(x)
		if lab.to_lower().contains("fullscreen") or lab == "Quit" or lab.contains("Erase"): continue
		last = "press " + lab
		if OS.get_environment("LOUD"): print("  ", last)
		click(b.get_global_rect().get_center())
	print("DONE ", mode, " seed ", rng.seed, " steps ", steps, " turns ", turns, " choice pictures ", modals, " throws ", throws, " charges ", rides, " ", heads)
	get_tree().quit()
