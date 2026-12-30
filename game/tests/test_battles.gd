extends "res://addons/gut/test.gd"
## The fights of a war have names, and it remembers who won them (Battles)

func _war() -> War:
	var b := War.create("car", "rom", "m", 1.0, 5, "Menon", {})
	b.take_events()
	return b.scenario as War

func _field(w: War, id: int) -> Dictionary:
	return {"id": id, "A": {"ids": {1: 10.0, 2: 10.0, 3: 10.0}}, "B": {"ids": {4: 10.0, 5: 10.0, 6: 10.0, 7: 5.0}}}

func test_a_name_comes_from_the_ground() -> void:
	var w := _war()
	var seen := {}
	for c in w.battle.map.cells:
		if c.t == "sea" or c.edge: continue
		var n := Battles.place(w, c)
		assert_true(n.length() > 6 and n.length() < 44, n)
		seen[n] = true
	assert_gt(seen.size(), 20, "the island has places enough")
	var t: Dictionary = w.state.towns[0]
	assert_true(str(t.name) in Battles.place(w, w.cell(t)))

func test_the_second_one_is_called_the_second() -> void:
	var w := _war()
	var c := w.cell(w.state.towns[1])
	var x := Battles.begin(w.battle, _field(w, 1), c)
	var y := Battles.begin(w.battle, _field(w, 2), c)
	assert_true(str(x.n).begins_with("The Battle "))
	assert_eq(y.n, str(x.n).replace("The Battle", "The Second Battle"))

func test_the_last_page_counts_them() -> void:
	var w := _war()
	assert_eq(Battles.told(w), "")
	Battles.begin(w.battle, _field(w, 1), w.cell(w.state.towns[1]))
	Battles.ended(w.battle, 1, "A")
	assert_true("won it" in Battles.told(w), Battles.told(w))
	Battles.begin(w.battle, _field(w, 2), w.cell(w.state.towns[2]))
	Battles.ended(w.battle, 2, "B")
	Battles.ended(w.battle, 2, "A")
	assert_true("Two battles" in Battles.told(w) and "one of them" in Battles.told(w), Battles.told(w))
	Battles.begin(w.battle, _field(w, 3), w.cell(w.state.towns[2]))
	Battles.joined(w.battle, 3, 2)
	assert_eq(Battles.all(w).size(), 2)
	assert_eq(int(Battles.of(w, 2).B), 8)
	var o: Dictionary = JSON.parse_string(JSON.stringify(w.battle.to_dict()))
	var again := Battle.from_dict(o)
	assert_eq(Battles.told(again.scenario as War), Battles.told(w), "it comes through a save")

func test_a_war_names_its_fights_by_itself() -> void:
	var b := War.create("car", "rom", "s", 1.0, 3, "Menon", {})
	var w := b.scenario as War
	await b.start()
	var bot := WarBot.new(b)
	while not b.over and b.turn < 14 and Battles.all(w).is_empty():
		await bot.turn()
		if not b.over: await b.end_player_turn()
		b.take_events()
	assert_gt(Battles.all(w).size(), 0, "two armies met")
