class_name PursuitView
extends RefCounted
## The one turn after the break, on the battle screen: what the top line and the button say, who can still be caught,
## the camp picked out, one press to ride a company down, and what that looks like. The battle view asks this at a few
## points and otherwise works as it always does. In War the same turn is WarPursuit's: the war goes on round it, the prizes
## are others, and calling the men in ends the pursuit and not the turn.

const LAYER := "chase"

# ------------------------------------------------------------------ either of the two

static func asking(b: Battle) -> bool: return WarPursuit.asking(b) if b.mode == "war" else Pursuit.asking(b)
static func running(b: Battle) -> bool: return WarPursuit.running(b) if b.mode == "war" else Pursuit.running(b)
static func key(b: Battle) -> String: return str(b.scenario.state.chase.get("k", "")) if b.mode == "war" else str(b.pursuit.k)
static func _matches(b: Battle) -> Array: return WarPursuit.matches(b) if b.mode == "war" else Pursuit.matches(b)
static func _near(b: Battle) -> Array[Unit]: return WarPursuit.near(b) if b.mode == "war" else Pursuit.near_camp(b)
## the hex the camp or the wagons stand on
static func _prize(b: Battle) -> Cell: return WarPursuit.wagon(b) if b.mode == "war" else Army.camp(b, "B")

## In War: somebody of ours is on the wagons. He may still strike from there, and then it's over
static func got_it(b: Battle) -> bool: return b.mode == "war" and bool(b.scenario.state.chase.get("got", false))

static func choose(b: Battle, k: String) -> void:
	if b.mode != "war": Pursuit.choose(b, k); return
	WarPursuit.choose(b, k)
	WarPursuit.after(b)          # another army of his may have broken the same turn
	b.check_end()                # and it may have been all that peace was waiting for

## In War, End turn while they are after them only calls them in. True when it did
static func call_off(v: BattleView) -> void:
	v._clear_sel()
	WarPursuit.done(v.b)
	WarPursuit.after(v.b)
	v.b.check_end()
	await v._after()

## the words beside "The pursuit": what is done and what there is left to do
static func line(b: Battle) -> String:
	if b.mode == "war":
		if key(b) == "baggage":
			if got_it(b): return "The baggage is ours"
			var m := _near(b).size()
			return "Their wagons are out of reach" if m == 0 else "March onto their wagons. %s" % ("One company can" if m == 1 else "%d companies can" % m)
		var got := int(b.scenario.state.chase.caught)
		var more := left_to_catch(b)
		return "%s. %s" % ["Nobody caught yet" if got == 0 else "%d caught" % got, "The rest are out of reach" if more == 0 else "%d still in reach" % more]
	if b.pursuit.k == "camp":
		var n := Pursuit.near_camp(b).size()
		return "March into their camp. %s" % ("Nobody can reach it now" if n == 0 else "One company can reach it" if n == 1 else "%d companies can reach it" % n)
	var left := left_to_catch(b)
	return "%s. %s" % ["Nobody caught yet" if int(b.pursuit.caught) == 0 else "%d caught" % int(b.pursuit.caught), "The rest are out of reach" if left == 0 else "%d still in reach" % left]

static func left_to_catch(b: Battle) -> int: return _matches(b).size()

static func spent(b: Battle) -> bool:
	return left_to_catch(b) == 0 if key(b) == "ride" else _near(b).is_empty()

## End turn, worded for it
static func button(b: Battle) -> String:
	if got_it(b): return "Carry on"
	return "Call them in" if key(b) == "ride" else "Turn back"
static func button_why(b: Battle) -> String:
	if got_it(b): return "The pursuit is over. Your turn goes on."
	if b.mode == "war": return "End the pursuit. Your turn goes on, and whoever is still running gets away." if key(b) == "ride" else "Leave the wagons. Your turn goes on."
	return "End the pursuit and the battle with it. Whoever is still running gets away." if b.pursuit.k == "ride" else "Leave the camp alone and end the battle."

# ------------------------------------------------------------------ the screen

## the top line, whenever it is written
static func top(h: Hud, b: Battle) -> void:
	if b.mode == "war":
		h.turn_l.text = "The pursuit"
		h.obj_l.text = line(b) if running(b) else ""
		return
	h.foe_l.visible = false
	h.turn_l.text = "The pursuit" if Pursuit.running(b) and not b.over else "The battle is won"
	h.obj_l.text = line(b) if Pursuit.running(b) and not b.over else ""

## after the battle view has filled in its panels: what doesn't matter now is put away
static func dress(v: BattleView) -> void:
	var h := v.hud
	if v.b.mode == "war": _dress_war(v); return
	var on := Pursuit.on(v.b) and not v.b.over
	if not on:
		if h.has_meta("chase"): h.remove_meta("chase"); h.meters.visible = true; h.threat_btn.visible = true; h._place_tools.call_deferred(); v.field.clear_marks(LAYER)
		return
	h.set_meta("chase", true)
	top(h, v.b)
	h.meters.visible = false
	h.cmds.visible = false
	if h.threat_btn.visible: h.threat_btn.visible = false; h._place_tools.call_deferred()       # no empty frame where it was
	h.set_warning("")
	if h.hold_btn: h.hold_btn.visible = false
	if not Pursuit.running(v.b): return
	_button(v)
	marks(v)

static func _button(v: BattleView) -> void:
	var h := v.hud
	h.end_btn.text = button(v.b)
	h.end_btn.tooltip_text = button_why(v.b)
	h._left_l.text = ""
	var bright := spent(v.b)
	h.end_btn.add_theme_stylebox_override("normal", h._end_box(Color("#a8651c") if bright else Color("#5a3216"), false))

## in War the rest of the army still has its turn, so nothing is put away but the words on the button and the top line
static func _dress_war(v: BattleView) -> void:
	var h := v.hud
	if running(v.b):
		h.set_meta("chase", true)
		if h.hold_btn: h.hold_btn.visible = false        # it would stand the hunters down with everybody else
		top(h, v.b)
		_button(v)
		marks(v)
	elif h.has_meta("chase"):
		h.remove_meta("chase")
		v.field.clear_marks(LAYER)
		h.set_hurry(h.hurry_mode)

## with nobody picked: those who can be caught in red, and the companies that could do it in blue. With a company
## picked, the battle view's own marks say where it can go and whom it can strike
static func marks(v: BattleView) -> void:
	v.field.clear_marks(LAYER)
	if not running(v.b): return
	point_out(v, key(v.b) if v.sel == null or key(v.b) in ["camp", "baggage"] else "")

static func point_out(v: BattleView, k: String) -> void:
	v.field.clear_marks(LAYER)
	var b := v.b
	match k:
		"ride":
			for x: Array in _matches(b):
				v.field.mark(b.hex_of(x[1]), "target", LAYER)
				v.field.mark(b.hex_of(x[0]), "move", LAYER)
		"camp", "baggage":
			var c := _prize(b)
			if c == null or got_it(b): return
			v.field.mark(c, "dest", LAYER)
			for u in _near(b): v.field.mark(b.hex_of(u), "move", LAYER)

## what the pointer says over one of theirs, "" for the battle view's own words
static func tip(v: BattleView, u: Unit, o: Unit) -> String:
	if not running(v.b) or o.side != "B" or not o.routed: return ""
	if v.b.mode == "war" and not o in WarPursuit.prey(v.b): return ""
	if key(v.b) == "baggage": return "\nRunning. You sent the men for the baggage"
	if key(v.b) != "ride": return "\nRunning. You sent the men for the camp"
	if u == null: return "\nRunning. Pick a company to send after them"
	return "\n[color=#eabd45]Click to ride them down[/color]" if v.atk_set.has(v.b.hex_of(o).i) else "\nOut of reach for %s" % u.name

## a broken company needs no second look before it is struck
static func strike(v: BattleView, u: Unit, t: Unit) -> bool:
	if not Pursuit.catches(v.b, u, t): return false
	var at := v.b.attack_spot(u, t, v.moved)
	if at: v.hud.hover_tip(""); v._do_attack(u, t, at)
	return true

## in the place of "All orders given": says when there's nothing left to do. True while the pursuit is on
static func told(v: BattleView) -> bool:
	if not running(v.b): return false
	v._autosave()
	if got_it(v.b): return true
	if spent(v.b): v.hud.banner("Nobody left in reach" if key(v.b) == "ride" else "The wagons are out of reach", "%s when you're ready" % button(v.b), "gold") if v.b.mode == "war" else v.hud.banner("Nobody left in reach" if v.b.pursuit.k == "ride" else "The camp is out of reach", "%s when you're ready" % button(v.b), "gold")
	return true

## a saved battle opened again after the break: the shields are down, the wind is up
static func resume(v: BattleView) -> bool:
	if v.b.mode == "war":
		for u in v.b.units: if Fields.is_broken(v.b, u) and v.nodes.has(u.id): BreakShow.empty_hands(v.nodes[u.id])
		if not running(v.b): return false
		look(v)
		v.hud.banner("The pursuit", "They're still running", "gold")
		return true
	if not Army.on(v.b) or str(v.b.army.broke) == "": return false
	for u in v.b.side_units(str(v.b.army.broke)):
		if u.routed and v.nodes.has(u.id): BreakShow.empty_hands(v.nodes[u.id])
	if not Pursuit.on(v.b): return false
	Audio.music("")
	Audio.ambience(1.0, 0.0)
	look(v)
	v.hud.banner("The pursuit" if Pursuit.running(v.b) else "The battle is won", "They're still running" if Pursuit.running(v.b) else "", "gold")
	return true

# ------------------------------------------------------------------ what is seen

## everybody the choice is about in one picture: those who can be caught and who can catch them, or the camp and whoever
## can reach it
static func look(v: BattleView) -> void:
	if not running(v.b) and not (v.b.mode == "war" and asking(v.b)): return
	var pts: Array[Vector3] = []
	var add := func(u: Unit) -> void: if v.nodes.has(u.id): pts.append((v.nodes[u.id] as UnitNode).position)
	if v.b.mode == "war" and asking(v.b):
		# what there is to choose from: the wagons, those who are running and are still near, and ours who could go
		var w := _prize(v.b)
		if w: pts.append(v.field.cell_pos(w))
		for u in _near(v.b): add.call(u)
		for x: Array in _matches(v.b): add.call(x[0]); add.call(x[1])
		if pts.size() < 2:
			for u in WarPursuit.prey(v.b): add.call(u)
			for u in WarPursuit.hunters(v.b): add.call(u)
	elif key(v.b) == "ride":
		for x: Array in _matches(v.b): add.call(x[0]); add.call(x[1])
	elif key(v.b) in ["camp", "baggage"]:
		var c := _prize(v.b)
		if c: pts.append(v.field.cell_pos(c))
		for u in _near(v.b): add.call(u)
	if pts.is_empty(): return
	v._saved_view = {}            # the last blow's own view isn't what he should come back to
	v.rig.ease_k = 4.0
	v.show_all(pts, 36.0, 110.0)

## how the turn opens and closes
static func event(v: BattleView, e: Dictionary) -> void:
	if e.what == "start":
		look(v)
		match str(e.k):
			"ride": Audio.sfx("horn"); v.hud.banner("Ride them down", "Everyone may go, and orders cost nothing", "gold")
			"camp": Audio.sfx("horn"); v.hud.banner("Take the camp", "March one company into it", "gold")
			_: return
		await v.wait(1.1)
	elif e.what == "end":
		match str(e.k):
			"ride":
				var n := int(e.caught)
				v.hud.banner("Nobody caught" if n == 0 else "One company caught" if n == 1 else "%d companies caught" % n, "They'll be missed next time" if int(e.get("quarters", 0)) > 0 else "", "gold")
			"camp":
				if e.got: return
				v.hud.banner("The camp is left", "", "")
			_: v.hud.banner("You let them go", "Their families will pay %s drachmae" % War.dr(Pursuit.RANSOM), "gold")
		await v.wait(1.3)

## the same in War, for either side. It says so on a line at the top and not across the screen: the break had the banner
static func war_event(v: BattleView, e: Dictionary) -> void:
	var ours: bool = e.side == "A"
	var bag: Baggage = v.fields.wagons.get(int(e.field)) if v.fields else null
	if e.what in ["start", "end"]: await v._let_finish(5.0)       # one voice at a time
	match str(e.what):
		"start":
			if e.k == "go": return
			Audio.sfx("horn")
			if ours: look(v); v.general.herald("Ride them down. Everyone in that fight may go, for nothing" if e.k == "ride" else "March one company onto the wagons, for nothing")
			else:
				v.general.herald("They come after our men" if e.k == "ride" else "They let our men run and go for the baggage")
				if e.k == "baggage" and bag:
					# and there it stays until somebody has been through them
					v.fields._back = v._saved_view if v._saved_view.size() else {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
					v._saved_view = {}
					v.rig.look_at_point(bag.position, minf(v.rig._goal_dist, 30.0))
			await v.wait(0.9)
		"end":
			var t := ""
			match str(e.k):
				"ride":
					var n := int(e.caught)
					t = "%s nobody" if n == 0 else "%s one company" if n == 1 else "%s " + "%d companies" % n
					t = t % ("Your men caught" if ours else "They caught")
				"baggage":
					if not e.got: t = "The wagons are left where they stand" if ours else "They never got to the wagons"
					elif ours: t = "The baggage is ours"
					elif int(e.gold) > 0: t = "They have our baggage and %s drachmae" % War.dr(int(e.gold))
					else: t = "They have our baggage. There was no silver in it"
				_: t = "You let them go. Their families send %s drachmae" % War.dr(int(e.gold)) if ours else "They let our men go"
			if e.got and bag:
				await v._follow(bag.position)
				if int(e.gold) > 0: v._pop(bag.position + Vector3(0, 4.4, 0), "%s%s" % ["+" if ours else "-", War.dr(int(e.gold))], UIKit.GOLD if ours else UIKit.RED, 1.3)
				Audio.sfx("camp_taken", bag.position, -2.0)
			v.general.herald(t)
			if v.fields: v.fields.clear_away(int(e.field))
			await v.wait(0.9)
			if v.fields and v.fields._back.size(): v._saved_view = v.fields._back; v.fields._back = {}

## A company catches another. Horsemen go through it at the gallop and rein in beyond; men on foot run into its back;
## those with bows and javelins shoot it down as it runs. The "die" that follows finds nobody standing
static func caught(v: BattleView, e: Dictionary) -> void:
	var a: UnitNode = v.nodes.get(int(e.a))
	var d: UnitNode = v.nodes.get(int(e.d))
	if a == null or d == null: return
	if BreakShow.quick(v) or v._hurried or a.men.is_empty() or d.men.is_empty():
		a.anim_attack(bool(e.ranged))
		await v.wait(0.4)
		return
	# in close enough to see it, wherever on the field it is
	# and back again once it is done with (the next event that isn't part of it does that, or _after)
	if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
	v.rig.look_at_point((a.position + d.position) * 0.5, minf(v.rig._goal_dist, 22.0))
	await v.wait(0.4)
	var way := d.position - a.position
	way.y = 0
	var far := way.length()
	way = way.normalized()
	d.pace = v.spd; a.pace = v.spd
	Audio.sfx("fear_cry", d.position, -3.0)
	if e.ranged:
		_bolt(v, d, way, 2.2, 1.2)
		a.anim_attack(true)
		await v.wait(0.4)
		Audio.sfx("bow" if a.kit == "archer" else "throw", a.position)
		await v.wait(Fx.volley(a, d, v.spd) * v.spd)
		Audio.sfx("body", d.position, -2.0)
		return
	var home := a.position
	if a.riders:
		Audio.sfx("ride_down", d.position, 1.0)
		_bolt(v, d, way, 1.4, 0.8)
		a.march(9.5)
		a.body.rotation.y = atan2(way.x, way.z) + PI
		var reach := far + 2.6
		var gone := 0.0
		var hit := false
		while gone < reach and is_instance_valid(a) and is_instance_valid(d):
			await v.get_tree().process_frame
			if not is_instance_valid(a): return
			gone = minf(reach, gone + 9.5 * v.get_process_delta_time() * v.spd)
			var p := home + way * gone
			p.y = maxf(v.field.height_at(p.x, p.z), Field.WATER_Y)
			a.position = p
			if not hit and gone > far - 2.9 and is_instance_valid(d):
				hit = true
				d.ride_down(a.position, way, 9.5 * v.spd, 0.0)
				Fx.shake(v, 0.3, d.position)
		if is_instance_valid(a): await _rein_in(v, a, home)
		return
	_bolt(v, d, way, 1.4, 0.7)
	Melee.meet(a, d, 0.55)
	await v.wait(0.5)
	Audio.sfx("ride_down", d.position, -5.0)
	Audio.sfx("body", d.position)
	a.anim_attack(false)
	await v.wait(0.3)
	v._settle_later(a, 1.2)

## the ones being caught run on a little way first
static func _bolt(v: BattleView, d: UnitNode, way: Vector3, far: float, secs: float) -> void:
	d.body.rotation.y = atan2(way.x, way.z) + PI
	d.march(far / secs + 2.0)
	var to := d.position + way * far
	to.y = maxf(v.field.height_at(to.x, to.z), Field.WATER_Y)
	d.create_tween().tween_property(d, "position", to, secs / v.spd)

## back to the hex the rules have them in, at a trot
static func _rein_in(v: BattleView, a: UnitNode, home: Vector3) -> void:
	await v.wait(0.35)
	if not is_instance_valid(a): return
	var from := a.position
	var secs := clampf(from.distance_to(home) / 5.0, 0.5, 1.6) / v.spd
	var t := 0.0
	var turn := a.body.rotation.y
	a.march(4.0)
	while t < secs and is_instance_valid(a):
		await v.get_tree().process_frame
		if not is_instance_valid(a): return
		t += v.get_process_delta_time()
		var p := from.lerp(home, smoothstep(0.0, 1.0, t / secs))
		p.y = maxf(v.field.height_at(p.x, p.z), Field.WATER_Y)
		a.position = p
		a.body.rotation.y = turn
	if is_instance_valid(a): a.position = home; a.march(0.0)
