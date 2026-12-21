extends GutTest
## The ships behind the army: where they lie, and that they sail, burn and land without a hitch.

func _view(key: String, ch: int) -> BattleView:
	var camp := Campaign.create()
	camp.data.ch = ch
	camp.data.flags.fleetKept = 1
	var bt := Chapters.make(key).build(camp, 1.0, 5)
	var v := BattleView.new()
	add_child(v)
	v.setup(bt, camp)
	return v

func test_ships_leave_the_ground_free() -> void:
	for row: Array in [["beach", 0], ["landing", 4]]:
		var v := _view(row[0], row[1])
		assert_gt(v.fleet.ships.size(), 6, "%s has a fleet" % row[0])
		for n in v.fleet.ships:
			var l: float = Fleet.LEN[n.get_meta("kind")]
			for k: float in [-0.9, -0.5, 0.0, 0.5, 0.9]:
				var p := n.transform * Vector3(l * k, 0, 0)
				for c in v.b.map.cells:
					if c.water(): continue
					assert_gt(v.b.map.world(c).distance_to(Vector2(p.x, p.z)), 2.2, "%s: a hull lies on %d,%d" % [row[0], c.col, c.row])
		v.free()   # one battle at a time: they share the crowd

func test_burn_and_depart() -> void:
	var v := _view("landing", 4)
	var at := v.fleet.ships[0].position
	v.fleet.burn(0.1)
	await wait_seconds(0.4)
	assert_gt(v.fleet.ships[0].get_child_count(), 2, "fire aboard")
	v.fleet.depart(0.3)
	await wait_seconds(0.6)
	assert_gt(v.fleet.ships[0].position.distance_to(at), 30.0, "gone to sea")
	v.free()

func test_marines_come_by_ship() -> void:
	var v := _view("byrsa", 6)
	assert_eq(v.fleet.ships.size(), 0)
	v.b.scenario.on_turn(3, "A")
	var evs := v.b.take_events()
	assert_true(evs.any(func(e: Dictionary) -> bool: return e.e == "fleet"))
	v.fleet.arrive(v.b.scenario.ships(), 0.2)
	await wait_seconds(0.5)
	assert_gt(v.fleet.ships.size(), 3)
	v.free()
