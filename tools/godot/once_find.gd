extends SceneTree
## Plays wars with the bot, headless, until there's something to look at of what a power can do once (Once), and saves them there. From game/:
## OUT=dir WARS="mac:car:7 car:mac:8" godot --headless --path . -s ../tools/godot/once_find.gd
## <fac>-<foe>-call.json: you could call yours, with his army near. <fac>-<foe>-his.json: his is on the field and it's your turn
## FROM="a-call.json ..." instead of WARS: calls it there, ends the turn, and saves what comes after as a-ride.json
func _initialize() -> void: _go()
func _go() -> void:
	await process_frame
	var out := OS.get_environment("OUT")
	if OS.has_environment("FROM"): await _after(OS.get_environment("FROM").split(" ")); quit(); return
	for x: String in OS.get_environment("WARS").split(" "):
		var q := x.split(":")
		var b := War.create(q[0], q[1], "m", 1.0, int(q[2]), "Menon", {})
		var w := b.scenario as War
		if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
		await b.start()
		var bot := WarBot.new(b)
		var saved := {}
		while not b.over and b.turn < 30 and saved.size() < 2:
			b.take_events()
			var g := b.hero_of("A")
			if not saved.has("call") and g and Once.can_call(w) == "" and b.side_units("B").filter(func(u: Unit) -> bool: return not u.routed and HexMap.dist(u, g) <= 4).size() >= 3:
				_save(b, "%s/%s-%s-call.json" % [out, q[0], q[1]]); saved.call = true
			if not saved.has("his") and Once.here(w, "B") and (Once.kind(w, "B") == "engines" or Once.riders(w, "B").any(func(u: Unit) -> bool: return Once.next(w, u).size() > 0)):
				_save(b, "%s/%s-%s-his.json" % [out, q[0], q[1]]); saved.his = true
			await bot.turn()
			if b.over: break
			await b.end_player_turn()
		print(x, " ", saved.keys(), " turn ", b.turn)
	quit()
func _save(b: Battle, p: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify({"battle": b.to_dict()}))
	f.close()
func _after(from: PackedStringArray) -> void:
	for p in from:
		var b := Battle.from_dict(JSON.parse_string(FileAccess.get_file_as_string(p)).battle)
		var w := b.scenario as War
		w.state.pending = ""
		Once.call_it(w, "A", Once._best_mark(w, "A") if Once.kind(w, "A") == "engines" else null)
		await b.end_player_turn()
		b.take_events()
		_save(b, p.replace("-call", "-ride"))
		print(p.get_file(), " ", Once.of(w, "A"))
