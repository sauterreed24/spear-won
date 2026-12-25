extends Node
## Pictures of what is said in War, and of its three lessons, in a war the bot has played up to that point. Usage, from game/:
## OUT=dir xvfb-run -a -s "-screen 0 1366x768x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1366x768 -s ../tools/godot/play_by_hand_run.gd
## with BODY set to this file's full path. SEED, ME, FOE and SIZE choose the war, and WANT is any of these with commas
## between: canvas, goods, break, beaten (his army), wind, over (his scheme, however it ended), herald, ashore
var out := OS.get_environment("OUT")
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) else d
func _ready() -> void: _go()
func shot(n: String) -> void:
	get_viewport().disable_3d = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)
	get_viewport().disable_3d = true        # the field is only drawn for the picture, or his turn takes minutes without a graphics card
func war() -> Battle:
	Landing.by_itself = env("ME", "mac") == "mac"      # an enemy Macedon lands while you watch
	var b := War.create(env("ME", "mac"), env("FOE", "car"), env("SIZE", "m"), 1.0, int(env("SEED", "11")))
	b.auto = true
	b.start()
	b.events.clear()
	return b
func fits(want: String, e: Dictionary) -> bool:
	match want:
		"canvas": return e.e == "scheme" and e.what == "prepare"
		"goods": return e.e == "scheme" and e.what == "seen"
		"over": return e.e == "scheme" and e.what in ["ruined", "off"]
		"break": return e.e == "break"
		"wind": return e.e == "sails" and e.what == "wind" or (e.e == "banner" and str(e.text).begins_with("Sails making"))
		"herald": return e.e == "herald"
		"ashore": return e.e == "spear_in"
		"beaten": return e.e == "break" and e.side == "B"
	return false
func _go() -> void:
	await get_tree().process_frame
	Peace.path = "user://shots-treaties.json"
	FieldPrompts.path = "user://shots-prompts.json"
	# once through to see when things happen: the bot's part of a turn, or his
	var when := {}
	var wants := env("WANT", "canvas,goods,break,wind,over,herald").split(",")
	var b := war()
	var bot := WarBot.new(b)
	for i in 30:
		if b.over: break
		for half in 2:
			if half == 0: bot.turn()
			elif not b.over: b.end_player_turn()
			for e in b.events: for k in wants: if not when.has(k) and fits(k, e): when[k] = [i, half]
			b.events.clear()
	print("when ", when)
	for k in wants:
		if when.has(k): await _show(k, when[k][0], when[k][1])
	print("DONE")
	get_tree().quit()
func _show(k: String, turns: int, half: int) -> void:
	var b := war()
	var bot := WarBot.new(b)
	for i in turns:
		bot.turn()
		b.end_player_turn()
		b.events.clear()
	if half == 1: bot.turn(); b.events.clear()
	b.auto = false
	FieldPrompts.forget()
	for x in FieldPrompts.WAR: if not x in FieldPrompts.SHORT: FieldPrompts.mark_seen(x)
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	get_viewport().scaling_3d_scale = 0.6
	get_viewport().disable_3d = true
	v.spd = 8.0
	v.resume()
	# the events of that half turn, as the game would hand them over
	if half == 1: v._end_turn()
	else:
		b.auto = true; bot = WarBot.new(b); bot.turn(); b.auto = false
		v.busy = true
		await v.play(b.take_events())
		v.busy = false
		v._refresh()
	var said := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(env("SECS", "70")) * 1000 and (said < 2 or not v.prompts.visible):
		await get_tree().process_frame
		if v.hud._bub and is_instance_valid(v.hud._bub) and v.hud._bub.modulate.a > 0.9 and not v.hud._bub.has_meta("seen") and v.hud._bub.visible:
			v.hud._bub.set_meta("seen", true)
			said += 1
			v.spd = 1.0
			await shot("%s-said-%d" % [k, said])
			v.spd = 8.0
		if v.b.phase == "player" and not v.busy and said > 0 and v.general._words.is_empty() and Time.get_ticks_msec() - t0 > 20000 and v.prompts.visible: break
	await shot("%s-after" % k)
	v.queue_free()
	await get_tree().process_frame
