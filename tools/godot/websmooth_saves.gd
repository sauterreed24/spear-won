extends SceneTree
## Makes the battles websmooth.js can carry on (PLAY=<file>): moments when one blow of ours breaks the enemy general's
## plan, or his army. The bot plays on until it finds one, and the file has the battle as it stood and the blow to strike.
##   OUT=<folder> godot --headless --path game -s "$PWD/tools/godot/websmooth_saves.gd"
## Writes beach-plan.json, beach-break.json, halycus-plan.json, halycus-break.json ({order: {u, t, i}, save: {camp, battle}}).
## For the break his army is set down to its last two points of heart, since the bot seldom comes that near by itself.

func _init() -> void:
	var out := OS.get_environment("OUT")
	for key: String in ["beach", "halycus"]:
		var got := {}
		for sd in range(3, 30):
			if got.size() == 2: break
			seed(sd)
			var c := Campaign.create()
			while c.chapter_meta().id != key: c.data.ch = int(c.data.ch) + 1; c.bot_camp()
			_look_through(key, sd, c, got, out)
	quit()

func _look_through(key: String, sd: int, c: Campaign, got: Dictionary, out: String) -> void:
	var b: Battle = Chapters.make(key).build(c, 1.0, sd)
	b.auto = true
	var bot := Bot.new(b)
	bot.hinges = false          # it isn't to break the plan by itself
	bot.before()
	b.start()
	b.events.clear()
	while not b.over and b.turn < 9 and got.size() < 2:
		b.compute_intent()
		var s := JSON.stringify(b.to_dict())
		for kind: String in ["plan", "break"]:
			if got.has(kind) or Pursuit.on(b) or kind == "break" and b.turn < 3: continue
			var o: Dictionary = JSON.parse_string(s)
			if kind == "break": o.army.B.ledger = float(o.army.B.ledger) + Army.bar(b)[1] - 2.0
			var order := _blow(o, c, kind)
			if order.is_empty(): continue
			got[kind] = true
			print("%s-%s: turn %d, company %d on %d" % [key, kind, b.turn, order.u, order.t])
			FileAccess.open("%s/%s-%s.json" % [out, key, kind], FileAccess.WRITE).store_string(JSON.stringify({"order": order, "save": {"camp": c.data, "battle": o}}))
		bot.turn()
		b.events.clear()
		if not b.over: b.end_player_turn()
		b.events.clear()

func _battle(o: Dictionary, c: Campaign) -> Battle:
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(o)), [], null)
	if b.scenario: b.scenario.camp = c
	return b

## the blow that does it, or {}
func _blow(o: Dictionary, c: Campaign, kind: String) -> Dictionary:
	var now := _battle(o, c)
	for u in now.side_units("A"):
		if not now.can_order(u) or u.king: continue
		for t in now.side_units("B"):
			var at := now.attack_spot(u, t, false) if not t.unseen else null
			if at == null: continue
			var b := _battle(o, c)
			b.compute_intent()
			b.take_events()
			b.order_attack(b.unit_by_id(u.id), b.unit_by_id(t.id), b.map.cells[at.i])
			b.after_action()
			for e: Dictionary in b.take_events():
				if kind == "plan" and e.e == "plan" and e.what == "broken" or kind == "break" and e.e == "break": return {"u": u.id, "t": t.id, "i": at.i}
	return {}
