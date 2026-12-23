extends GutTest
## The battle screen shows something plain for everything the enemy general's plans and commands send it, and keeps up.

func _view(kind: String) -> BattleView:
	seed(7)   # the captains' names and natures come from here
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	Plan.end(b)
	b.plan.used = []
	Plan.take(b, Plan.lay(b, kind, 1))
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	v._refresh()
	await wait_process_frames(1)
	return v

func test_hidden_men_are_not_drawn_until_they_come_out() -> void:
	var v: BattleView = await _view("hammer")
	var b := v.b
	var hid: Array = b.plan.hid.duplicate()
	for id: int in hid: assert_false(v.nodes.has(id), "nobody can see them")
	assert_true(Plan.say(b, "hammer"))
	b.ignite_hex(b.map.cells[int(b.plan.wood[0])])
	b.check_end()
	await v.play(b.take_events())
	v._refresh()
	for id: int in hid: assert_true(v.nodes.has(id), "they are standing there now")
	Plan.take(b, Plan.lay(b, "reserve", b.turn)) if Plan.lay(b, "reserve", b.turn).size() else null
	await v.play(b.take_events())
	v._refresh()
	for u in b.units: assert_eq(v.nodes.has(u.id), u.alive(), u.name)

func test_a_whole_battle_plays_on_the_screen() -> void:
	var v: BattleView = await _view("refuse")
	var b := v.b
	var bot := Bot.new(b)
	b.auto = true
	assert_true(v.hud.foe_l.tooltip_text.contains("Lock Shields"), "what he can buy is on the card")
	var seen := {}
	while not b.over and b.turn < 7:
		bot.turn()
		if not b.over: b.end_player_turn()
		var ev := b.take_events()
		for e in ev: seen[e.e] = true
		await v.play(ev)
		v._refresh()
		for u in b.units: assert_eq(v.nodes.has(u.id), u.alive(), u.name)
	for k in ["plan", "look", "word", "call", "foe_command"]: assert_true(seen.has(k), k)

func test_the_beads_go_by_his_orders() -> void:
	var v: BattleView = await _view("refuse")
	var u: Unit = v.b.side_units("A")[1]
	await v._select(u)
	var all := v.b.danger_hexes()
	for k in v.rg: assert_eq(v._hot.has(int(k)), all.has(int(k)))
