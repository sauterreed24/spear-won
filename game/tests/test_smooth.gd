extends GutTest
## Work spread over many pictures has to come out exactly as it would have in one, and a field opened
## behind the curtain has to end up the same as one opened at once.

func _fight(slow: bool) -> Array:
	var b: Battle = War.create("mac", "car", "s", 1.0, 4242, "Menon")
	b.start(); b.take_events()
	var breaths := [0]
	if slow: b.breathe = func() -> void:
		breaths[0] += 1
		await get_tree().process_frame
	var seen := []
	for i in 3:
		if b.over: break
		await b.end_player_turn()
		b.take_events()
		seen.append(b.world_hash())
	return [seen, JSON.stringify(b.to_dict()), breaths[0]]

func test_an_enemy_turn_thought_over_slowly_is_the_same_turn() -> void:
	var straight: Array = await _fight(false)
	var slow: Array = await _fight(true)
	assert_gt(int(slow[2]), 5, "it stopped for breath")
	assert_eq(slow[0], straight[0])
	assert_eq(slow[1], straight[1])

func test_a_field_opens_behind_a_curtain() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 1)
	b.take_events()
	var c := Curtain.raise(self, "The beach", true)
	var steps := []
	var v := BattleView.new()
	add_child_autofree(v)
	await v.setup(b, Campaign.create(), false, func(k: float) -> void:
		steps.append(k)
		await get_tree().process_frame)
	await v.warm_up(c)
	assert_gt(steps.size(), 5, "made in small steps")
	for i in range(1, steps.size()): assert_gte(steps[i], steps[i - 1], "the bar never runs backwards")
	assert_eq(v.nodes.size(), b.units.filter(func(u: Unit) -> bool: return u.alive()).size(), "everyone is on the field")
	c.lift()
	await get_tree().create_timer(0.8).timeout
	assert_false(is_instance_valid(c), "and the curtain goes")
