extends GutTest
## R4: field prompts, Hurry and deeds.

const P_FILE := "user://test-field-prompts.json"
const D_FILE := "user://test-deeds.json"

func before_each() -> void:
	FieldPrompts.path = P_FILE
	FieldPrompts.forget()
	FieldPrompts.enabled = true
	Deeds.path = D_FILE
	if FileAccess.file_exists(D_FILE): DirAccess.remove_absolute(D_FILE)

func after_all() -> void:
	FieldPrompts.forget()
	if FileAccess.file_exists(D_FILE): DirAccess.remove_absolute(D_FILE)
	FieldPrompts.path = "user://field-prompts.json"
	Deeds.path = "user://deeds.json"

func _view(seed_v := 77, auto := false) -> BattleView:
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, 1.0, seed_v)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = auto
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	v._refresh()
	return v

func _drop(v: BattleView) -> void:
	v.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _hypaspists(b: Battle) -> Unit:
	for x in b.side_units("A"):
		if x.t == "hypaspist": return x
	return null

# ------------------------------------------------------------------ field prompts

func test_every_prompt_has_words_for_both_modes() -> void:
	var b := War.create("mac", "car", "s", 1.0, 3)
	var story := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	for k in FieldPrompts.STORY + FieldPrompts.WAR:
		assert_true(FieldPrompts.TITLES.has(k), "%s has a title" % k)
		for bb in [story, b, null]:
			var t := FieldPrompts.text(k, bb, false)
			assert_gt(t.length(), 40, "%s says something" % k)
			assert_false("%" in t.replace("%,", "").replace("% ", "").replace("%.", ""), "%s has no unfilled format: %s" % [k, t])
		assert_true("Menon" in FieldPrompts.text("command", story) or story.hero_name in FieldPrompts.text("command", story))

func test_a_prompt_shows_once_and_is_remembered() -> void:
	var v: BattleView = await _view()
	var u := _hypaspists(v.b)
	await v._select(u)
	assert_eq(v.prompts.cur, "select", "selecting a company explains marching")
	assert_true(v.prompts.visible)
	assert_true(FieldPrompts.seen().has("select"), "and it is saved as seen")
	assert_true("ability" in v.prompts.q, "the special order waits its turn")
	v.prompts.close()
	v.prompts.pump()
	assert_eq(v.prompts.cur, "ability", "the next prompt follows Got it")
	v.prompts.close()
	v._clear_sel()
	await v._select(u)
	assert_ne(v.prompts.cur, "select", "a seen prompt does not come back")
	# a new battle remembers what this one showed (one battle on screen at a time: the crowd is shared)
	await _drop(v)
	var w: BattleView = await _view(78)
	await w._select(_hypaspists(w.b))
	assert_false(w.prompts.shown.has("select"), "nor in the next battle")

func test_end_turn_closes_the_prompt_and_queues_standing_orders() -> void:
	var v: BattleView = await _view()
	await v._select(_hypaspists(v.b))
	assert_true(v.prompts.visible)
	v._clear_sel()
	v.busy = true              # as in _end_turn: the field is no longer the player's
	v._teach_end_turn()
	assert_false(v.prompts.visible, "a prompt goes away with the turn")
	assert_true("standing" in v.prompts.q, "companies left without orders explain standing orders")
	v.busy = false
	v._teach()
	assert_true(v.prompts.visible, "the next turn opens with the prompts that waited")
	while v.prompts.cur != "standing" and v.prompts.cur != "":
		v.prompts.close()
		v.prompts.pump()
	assert_eq(v.prompts.cur, "standing", "standing orders among them")

func test_no_prompts_under_the_bot() -> void:
	var v: BattleView = await _view(77, true)
	var bot := Bot.new(v.b)
	for i in 3:
		if v.b.over: break
		await v._select(_hypaspists(v.b))
		v._clear_sel()
		bot.turn()
		await v.play(v.b.take_events())
		await v._end_turn()
	assert_eq(v.prompts.shown.size(), 0, "nothing shows while the bot plays")
	assert_true(FieldPrompts.seen().is_empty(), "and nothing is marked seen")
	FieldPrompts.enabled = false
	await _drop(v)
	var w: BattleView = await _view(79)
	await w._select(_hypaspists(w.b))
	assert_eq(w.prompts.cur, "", "captures switch them off")

func test_the_field_manual_lists_every_prompt() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	var page := FieldPrompts.manual(b, false, Vector2(1600, 900), func(): pass)
	add_child_autofree(page)
	var texts := []
	var q: Array[Node] = [page]
	while q.size():
		var n: Node = q.pop_back()
		q.append_array(n.get_children())
		if n is RichTextLabel: texts.append((n as RichTextLabel).get_parsed_text())
	for k in FieldPrompts.STORY + FieldPrompts.WAR:
		assert_true(texts.any(func(t): return t.begins_with(FieldPrompts.TITLES[k] + ".")), "%s is in the manual" % k)

# ------------------------------------------------------------------ Hurry

func _signature(b: Battle) -> String:
	var s := "%d|%s|%s|%d|%d|" % [b.turn, b.over, b.won, b.lost, b.slain]
	for u in b.units: s += "%d:%d,%d:%d;" % [u.id, u.q, u.r, Battle.jround(u.hp)]
	return s

## both runs lead the same army, captains and all
var _army := ""

func _bot_battle(hurry: bool) -> Array:
	if _army == "": _army = Campaign.create().to_json()
	var camp := Campaign.from_json(_army)
	var b := Chapters.make("beach").build(camp, 1.0, 4242)
	b.take_events()
	b.auto = true
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	var bot := Bot.new(b)
	var turns := 0
	var labels := []
	while not b.over and turns < 30:
		turns += 1
		bot.turn()
		await v.play(b.take_events())
		if b.over: break
		v._end_turn()
		await get_tree().process_frame
		if v._computer:
			labels.append(v.hud.end_btn.text)
			if hurry and not v.hurry: v._end_turn()     # pressing End turn while the enemy moves is Hurry
			if hurry: labels.append(v.hud.end_btn.text)
		while v._computer or v.busy: await get_tree().process_frame
	var out := [_signature(b), labels, v.hurry, v._hurried, v.spd, v.hud.end_btn.text]
	await _drop(v)
	return out

func test_hurry_changes_only_the_show() -> void:
	var plain: Array = await _bot_battle(false)
	var quick: Array = await _bot_battle(true)
	assert_eq(quick[0], plain[0], "the battle ends exactly the same with Hurry on")
	assert_true("Hurry" in plain[1], "End turn becomes Hurry while the enemy moves")
	assert_true("Hurrying" in quick[1], "and says so once pressed")
	assert_true(quick[2], "Hurry holds for the rest of the battle")
	assert_false(quick[3], "but the speed is back to normal on the player's turn")
	assert_almost_eq(float(quick[4]), 400.0, 0.01)
	assert_eq(quick[5], "End turn")

func test_hurry_triples_the_speed_and_can_be_turned_off() -> void:
	var v: BattleView = await _view(77, true)
	v.spd = 1.0
	v._computer = true
	v.toggle_hurry()
	assert_almost_eq(v.spd, 3.0, 0.01, "three times faster")
	assert_eq(v.hud.end_btn.text, "Hurrying")
	v.toggle_hurry()
	assert_almost_eq(v.spd, 1.0, 0.01, "and back")
	assert_eq(v.hud.end_btn.text, "Hurry")
	v._computer = false
	v._apply_hurry()
	v.toggle_hurry()
	assert_false(v.hurry, "nothing to hurry on the player's own turn")

# ------------------------------------------------------------------ deeds

func test_deeds_from_a_won_battle_are_kept_and_never_earned_twice() -> void:
	var camp := Campaign.create()
	var sm := {"swift": true, "whole": false, "final": false}
	var now := Deeds.story(sm, camp)
	assert_eq(now, ["first", "swift"])
	assert_eq(Deeds.count(), 2)
	assert_true(Deeds.done("swift"))
	assert_eq(Deeds.story(sm, camp), [], "never earned twice")
	var rep := Deeds.report(now, "Story")
	assert_true(rep[0].contains("2 of %d" % Deeds.LIST.size()))
	assert_true(rep.back().contains("Every man home"), "the next goal is suggested")
	# the end of the story
	camp.data.flags.carthSpared = 1
	camp.data.diff = 1.25
	for c in Campaign.CHAPTERS: camp.data.stars[c.id] = 2
	var fin := Deeds.story({"swift": false, "whole": true, "final": true}, camp)
	for id in ["whole", "story", "spare", "laurels", "comp"]: assert_true(id in fin, id)
	assert_false("burn" in fin)

func test_deeds_from_a_won_war() -> void:
	var b := War.create("rom", "car", "l", 1.25, 11)
	b.take_events()
	var w := b.scenario as War
	b.turn = 14
	w.state.why = "towns"
	w.state.founded = 2
	var now := Deeds.war(b, true)
	for id in ["w_win", "w_rom", "w_towns", "w_fast", "w_large", "w_comp", "w_found"]: assert_true(id in now, id)
	assert_false("w_four" in now)
	assert_eq(int(Deeds.data().best.rom), 14, "the fastest win is kept")
	b.turn = 20
	assert_eq(Deeds.war(b, true), [], "never earned twice")
	assert_eq(int(Deeds.data().best.rom), 14, "a slower win does not replace it")
	# saved and loaded from the file
	var raw = JSON.parse_string(FileAccess.get_file_as_string(D_FILE))
	assert_true(raw.got.has("w_rom"))
	# the three others, then the last power earns Lord of Sicily
	Deeds.gain(["w_mac", "w_car"])
	var s := War.create("syr", "car", "s", 1.0, 12)
	s.take_events()
	s.turn = 30
	(s.scenario as War).state.why = "cap"
	var got := Deeds.war(s, true)
	assert_true("w_syr" in got and "w_four" in got and "w_cap" in got)
	assert_false("w_fast" in got)

func test_a_lost_war_can_still_earn_founding() -> void:
	var b := War.create("mac", "car", "m", 1.0, 13)
	b.take_events()
	(b.scenario as War).state.founded = 3
	assert_eq(Deeds.war(b, false), ["w_found"])
	assert_false(Deeds.data().best.has("mac"), "a loss sets no best time")

func test_the_deeds_screen_counts() -> void:
	Deeds.gain(["first", "w_win"])
	var ds := DeedsScreen.new()
	add_child_autofree(ds)
	await get_tree().process_frame
	var found := false
	var q: Array[Node] = [ds]
	while q.size():
		var n: Node = q.pop_back()
		q.append_array(n.get_children())
		if n is Label and (n as Label).text.begins_with("2 of %d done" % Deeds.LIST.size()): found = true
	assert_true(found, "the Deeds page says how many are done")
