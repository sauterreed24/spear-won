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

func _view(seed_v := 77, auto := false, stage := 0) -> BattleView:
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, 1.0, seed_v)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = auto
	v.prompts._stage = stage
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	_hushed(v)
	v._refresh()
	return v

## whatever was being said when the turn opened is over: a lesson waits for that
func _hushed(v: BattleView) -> void:
	v.general._words.clear()
	v.general._free_at = 0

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
	FieldPrompts.mark_seen("look")
	var v: BattleView = await _view(77, false, 2)
	var u := _hypaspists(v.b)
	await v._select(u)
	assert_eq(v.prompts.cur, "select", "selecting a company explains marching")
	assert_true(v.prompts.visible)
	assert_true(FieldPrompts.seen().has("select"), "and it is saved as seen")
	assert_true("ability" in v.prompts.q, "the special order waits its turn")
	v.prompts.close()
	v.prompts.pump()
	assert_eq(v.prompts.cur, "", "one new thing a turn is enough")
	v.b.turn = 2
	v._clear_sel()
	await v._select(u)
	assert_ne(v.prompts.cur, "", "another may come on the next")
	assert_ne(v.prompts.cur, "select", "but a seen prompt does not come back")
	# a new battle remembers what this one showed (one battle on screen at a time: the crowd is shared)
	await _drop(v)
	var w: BattleView = await _view(78)
	await w._select(_hypaspists(w.b))
	assert_false(w.prompts.shown.has("select"), "nor in the next battle")

func test_end_turn_closes_the_prompt_and_queues_standing_orders() -> void:
	FieldPrompts.mark_seen("look")
	var v: BattleView = await _view(77, false, 2)
	await v._select(_hypaspists(v.b))
	assert_true(v.prompts.visible)
	v._clear_sel()
	v.busy = true              # as in _end_turn: the field is no longer the player's
	v._teach_end_turn()
	assert_false(v.prompts.visible, "a prompt goes away with the turn")
	assert_eq(v.prompts.q, ["standing"], "what waited is asked for again if it still matters, and companies left without orders explain standing orders")
	v.busy = false
	v.b.turn = 2
	for k: String in ["boat", "call"]: FieldPrompts.mark_seen(k)
	v._teach()
	assert_eq(v.prompts.cur, "standing", "the next turn opens with it")

func test_the_first_lesson_is_how_to_march() -> void:
	var v: BattleView = await _view()
	v.prompts.pump()
	assert_eq(v.prompts.cur, "", "nothing else takes its place")
	assert_true("look" in v.prompts.q)
	await v._select(_hypaspists(v.b))
	assert_eq(v.prompts.cur, "select")

func test_doing_it_puts_the_lesson_away_for_good() -> void:
	var v: BattleView = await _view()
	var u := _hypaspists(v.b)
	await v._select(u)
	assert_eq(v.prompts.cur, "select")
	var to: Cell = null
	for k in v.rg: if v.rg[k].h != v.b.hex_of(u) and v.b.unit_at(v.rg[k].h) == null: to = v.rg[k].h
	assert_not_null(to)
	await v._commit_move(u, to)
	assert_ne(v.prompts.cur, "select", "he's marching")
	# he struck somebody without being told how: he isn't told afterwards
	v.prompts.did("forecast")
	v.b.turn = 2
	v.prompts.ask("forecast")
	assert_false("forecast" in v.prompts.q)
	for i in FieldPrompts.ORDERS: v.prompts.did("command")
	assert_true(FieldPrompts.seen().has("command"), "after so many orders he knows what they cost")

func test_nothing_comes_late() -> void:
	for k: String in ["look", "call"]: FieldPrompts.mark_seen(k)
	var v: BattleView = await _view(77, false, 2)
	v.b.turn = 6
	for k: String in ["select", "forecast", "command", "bar"]:
		v.prompts.ask(k)
		assert_false(k in v.prompts.q, "%s on turn 6" % k)
	assert_false(FieldPrompts.seen().has("forecast"), "somebody who hasn't used it may still be told in the next battle")

func test_the_advice_comes_before_the_lesson() -> void:
	FieldPrompts.mark_seen("look")
	var v: BattleView = await _view()
	await v._select(_hypaspists(v.b))
	assert_true(v.prompts.visible)
	v._clear_sel()
	Plan.say(v.b, v.b.plan.kind)
	v.b.take_events()
	v.general.sync()
	assert_true(v.general.advising(), "he has read the plan and there's a way to break it")
	await wait_process_frames(3)
	v.general._place()
	assert_true(v.general._note.visible, "it shows at once")
	assert_false(v.prompts.visible, "and the lesson waits")
	assert_false(FieldPrompts.seen().has("select"), "it wasn't read, so it can come again")
	v.b.turn = 2
	v.prompts.ask("bar")
	v.prompts.pump()
	assert_eq(v.prompts.cur, "", "for as long as there's advice")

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

func test_the_first_battle_explains_less() -> void:
	FieldPrompts.mark_seen("look")
	var v: BattleView = await _view()
	assert_eq(v.prompts.stage(), 0)
	v.prompts.ask("look")
	for k in FieldPrompts.STORY: v.prompts.ask(k)
	var up: Array = v.prompts.q + [v.prompts.cur]
	var own := ["quarters", "boat", "drill", "wagon", "lanes", "climbers", "volley", "bolting", "overwall", "ways", "eyes", "axe", "tablet", "fresh", "vow", "beside", "places", "halt"]      # each is only asked for in its own battle
	assert_lt(up.filter(func(k: String) -> bool: return not k in own).size(), 12, "%s" % [up])
	for k in ["ground", "ability", "chronicle", "flank"]: assert_false(k in up, k)
	assert_true("quarters" in up, "a prompt with no chapter of its own is never held back")

func test_the_general_the_call_and_the_bar_explain_themselves() -> void:
	FieldPrompts.mark_seen("select")
	FieldPrompts.mark_seen("boat")
	var v: BattleView = await _view()
	var b := v.b
	assert_not_null(Plan.look(b))
	v.prompts.pump()
	assert_eq(v.prompts.cur, "look", "he's looking at something from the first turn")
	assert_true("Bostar" in v.prompts._body.text)
	v.prompts.close()
	v.prompts.pump()
	assert_eq(v.prompts.cur, "", "and nothing else is said on turn 1 until something happens")
	b.turn = 2
	v.prompts.pump()
	assert_eq(v.prompts.cur, "call")
	v.prompts.close()
	Army.hit(b, "B", 10, "test")
	b.turn = 3
	v.prompts.pump()
	assert_eq(v.prompts.cur, "bar")
	v.prompts.close()
	var u := _hypaspists(b)
	u.hp = u.maxhp * 0.4
	b.turn = 4
	v.prompts.pump()
	assert_eq(v.prompts.cur, "", "getting their breath waits for the second battle")
	v.prompts._stage = 1
	v.prompts.pump()
	assert_eq(v.prompts.cur, "breath")

func test_a_prompt_on_the_field_is_one_sentence() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	for k in FieldPrompts.STORY:
		for bb in [b, null]:
			var t := FieldPrompts.brief(k, bb)
			if k == "chronicle": assert_eq(t, "", "it is only in the manual"); continue
			assert_gt(t.length(), 30, k)
			assert_true(t.ends_with("."), k)
			assert_eq(t.count(". "), 0, "%s: %s" % [k, t])
			assert_lt(t.length(), 175, "%s: %s" % [k, t])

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
	assert_true(quick[5] in ["End turn", "Call them in", "Turn back"], "and the button is itself again, or the pursuit's: %s" % quick[5])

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
	# what became of Carthage, at Carthage, and then the end of the story
	camp.data.flags.carthSpared = 1
	camp.data.diff = 1.25
	for c in Campaign.CHAPTERS: camp.data.stars[c.id] = 2
	var there := Deeds.story({"swift": false, "whole": true, "id": "byrsa", "final": false}, camp)
	assert_true("whole" in there and "spare" in there)
	for id in ["burn", "story", "laurels"]: assert_false(id in there, id)
	var fin := Deeds.story({"swift": false, "whole": false, "id": "forks", "final": true}, camp)
	for id in ["story", "laurels"]: assert_true(id in fin, id)
	for id in ["comp", "spare"]: assert_true(id in there or id in fin, id)

func test_deeds_from_a_won_war() -> void:
	var b := War.create("rom", "car", "l", 1.25, 11)
	b.take_events()
	var w := b.scenario as War
	b.turn = 14
	# since R21 the three are earned by what you did in the war, not by how it ended (Deeds.war)
	w.state.why = "signed"
	w.state.end = {"A": 12, "B": 1, "of": 15, "need": 12, "turn": 14}
	w.state.founded = 2
	var now := Deeds.war(b, true)
	for id in ["w_win", "w_rom", "w_towns", "w_fast", "w_large", "w_comp", "w_found"]: assert_true(id in now, id)
	assert_false("w_four" in now or "w_cap" in now or "w_army" in now)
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
	(s.scenario as War).state.why = "signed"
	(s.scenario as War).state.took = true
	var got := Deeds.war(s, true)
	assert_true("w_syr" in got and "w_four" in got and "w_cap" in got)
	assert_false("w_fast" in got)

func test_deeds_for_reading_the_general() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	b.start()
	assert_eq(Deeds.plans(b), [], "nothing read, nothing earned")
	var k: String = b.plan.kind
	assert_true(Plan.say(b, k))
	assert_eq(Tale.of(b).read, 1)
	assert_eq(Tale.of(b).kinds, [k])
	Plan._break(b, b.turn, "stood")
	assert_eq(Tale.of(b).beat, 1)
	assert_eq(Deeds.plans(b), ["p_beat", "p_none"])
	assert_eq(Deeds.plans(b), [], "never earned twice")
	Plan._choose(b, b.turn)
	assert_ne(b.plan.kind, "")
	Plan.say(b, b.plan.kind)
	Tale.note(b, "sprung")
	assert_eq(Deeds.plans(b), ["p_two"])
	# saved with the battle, and in the deeds file across battles
	var back := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(Tale.n(back, "read"), 2)
	for x in Plan.KINDS: Tale.of(b).kinds.append(x)
	assert_eq(Deeds.plans(b), ["p_five"])

func test_a_wrong_guess_and_a_plan_that_went_off() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	b.start()
	assert_eq(Tale.undone(b), "")
	Plan.say(b, Plan.KINDS.filter(func(x: String) -> bool: return x != b.plan.kind)[0])
	assert_eq(Tale.n(b, "wrong"), 1)
	Tale.note(b, "sprung")
	assert_eq(Tale.undone(b), b.plan.kind, "a plan we got wrong counts as one we didn't read")
	b.turn += Tale.FRESH + 1
	assert_eq(Tale.undone(b), "", "too long ago to blame")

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

func test_a_lesson_and_a_spoken_line_take_turns() -> void:
	var v: BattleView = await _view(77, false, 2)
	var g := v.general
	v.prompts.close()
	v.prompts.q.clear()
	FieldPrompts.forget()
	for k: String in ["look", "call", "bar", "breath", "select"]: FieldPrompts.mark_seen(k)
	v.prompts._told = ""
	v.prompts.ask("flank")
	v.prompts.pump()
	assert_true(v.prompts.visible)
	g.say(v.b.hero_of("A").id, "menon", "Menon", "Hold there.")
	for i in 5: g._speak()
	assert_eq(g._words.size(), 1, "nobody speaks over a lesson")
	assert_false(g.speaking())
	v.prompts.close()
	g._speak()
	assert_eq(g._words.size(), 0, "then it is said")
	assert_true(g.speaking())
	v.b.turn = 2
	v.prompts.ask("push")
	v.prompts.pump()
	assert_false(v.prompts.visible, "and the next lesson waits for him to finish")
	g._free_at = 0
	await wait_process_frames(3)
	assert_eq(v.prompts.cur, "push")

## R20: massing on one company is taught when there is somebody to do it to
func test_two_sides_at_once_is_taught_when_it_can_be_done() -> void:
	for k: String in ["look", "call", "bar", "breath", "select", "command", "intent", "boat"]: FieldPrompts.mark_seen(k)
	var v: BattleView = await _view(77, false, 0)
	var b := v.b
	v.prompts.close()
	v.prompts.q.clear()
	v.prompts._told = ""
	b.turn = 2
	var foot := b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in ["heavy", "spear"] and not u.hero and not u.king)
	var t: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and not u.unseen)[0]
	var ring := b.map.neighbors(b.hex_of(foot[0])).filter(func(c: Cell) -> bool: return c.cost() < 99 and b.unit_at(c) == null)
	b.place_unit(t, ring[0])
	assert_false(v._second_side(), "nobody has struck it yet")
	t.sides = 1 << HexMap.dir_to(b.hex_of(t), b.hex_of(foot[0]))
	for u in b.side_units("A"): u.acted = u != foot[0]
	foot[0].acted = true
	assert_false(v._second_side(), "there's nobody left to do it")
	foot[1].acted = false
	var other := b.map.neighbors(b.hex_of(t)).filter(func(c: Cell) -> bool: return c.cost() < 99 and b.unit_at(c) == null)
	b.place_unit(foot[1], other[0])
	assert_true(v._second_side())
	v.general._free_at = 0
	v._teach()
	await wait_process_frames(3)
	assert_eq(v.prompts.cur, "press")
	assert_string_contains(v.prompts._body.text, "40%")
	v.prompts.did("press")
	assert_eq(v.prompts.cur, "", "and it goes when he does it")

func test_the_flank_prompt_gives_the_figures_of_its_own_battle() -> void:
	var war := War.create("mac", "car", "s", 1.0, 3)
	var story := Chapters.make("beach").build(Campaign.create(), 1.0, 3)
	assert_string_contains(FieldPrompts.brief("flank", war), "25% more and one from behind 50% more")
	assert_string_contains(FieldPrompts.brief("flank", story), "60% more and one from behind 125% more")
	assert_string_contains(FieldPrompts.text("flank", story), "85% and 170%")
