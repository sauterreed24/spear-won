extends GutTest
## Giving ground: a hard blow drives a company back, friends behind hold it up, and the winner may step forward.

func _field() -> Battle:
	var b := Battle.new()
	b.map = HexMap.parse(PackedStringArray([".......", ".......", ".......", ".......", "......."]))
	b.auto = true
	b.phase = "player"
	b.cp = 3; b.cp_max = 3
	return b

func _pair(b: Battle) -> Array:
	var at := b.map.at(2, 2)
	var home := b.map.at(0, 4)
	b.mk_unit("hero", "A", home.q, home.r, {"hero": true, "name": "Menon"})
	var a := b.mk_unit("hypaspist", "A", at.q, at.r)
	var n: Cell = b.map.at(3, 2)
	var d := b.mk_unit("libyan", "B", n.q, n.r)
	a.atk = 70
	d.maxhp = 200; d.hp = 200; d.mor = 100
	d.facing = HexMap.dir_to(d, a); a.facing = HexMap.dir_to(a, d)
	return [a, d]

func test_driven_back_as_the_forecast_says() -> void:
	var b := _field()
	var p := _pair(b)
	var a: Unit = p[0]; var d: Unit = p[1]
	var was := b.hex_of(d)
	assert_eq(b.forecast(a, d).ground, "back")
	b.order_attack(a, d, b.hex_of(a))
	assert_ne(b.hex_of(d), was, "they left the hex")
	assert_eq(HexMap.dist(a, d), 2, "straight away from the blow")
	assert_eq(T.invariants(b), [])
	assert_eq(Ground.who(b), a, "the winner may follow")
	var cp := b.cp
	assert_true(Ground.step_up(b))
	assert_eq(b.hex_of(a), was)
	assert_eq(b.cp, cp, "and it costs no command")
	assert_eq(T.invariants(b), [])
	assert_null(Ground.who(b), "once only")

func test_friends_behind_hold_the_line() -> void:
	var b := _field()
	var p := _pair(b)
	var c := b.map.at(4, 2)
	b.mk_unit("libyan", "B", c.q, c.r)
	assert_eq(b.forecast(p[0], p[1]).ground, "held")
	var was := b.hex_of(p[1])
	b.order_attack(p[0], p[1], b.hex_of(p[0]))
	assert_eq(b.hex_of(p[1]), was)
	assert_null(Ground.who(b))

func test_nowhere_to_go_costs_heart() -> void:
	var b := _field()
	var p := _pair(b)
	var d: Unit = p[1]
	for c in b.map.neighbors(b.hex_of(d)):
		if HexMap.dist(c, p[0]) >= 2: c.t = "mount"
	assert_eq(b.forecast(p[0], d).ground, "pinned")
	var was := b.hex_of(d)
	b.order_attack(p[0], d, b.hex_of(p[0]))
	assert_eq(b.hex_of(d), was)

func test_who_never_gives_ground() -> void:
	var b := _field()
	var p := _pair(b)
	var d: Unit = p[1]
	d.braced = true
	assert_eq(b.forecast(p[0], d).ground, "", "braced men")
	d.braced = false
	b.hex_of(d).t = "fort"
	assert_eq(b.forecast(p[0], d).ground, "", "men behind walls")

func test_another_order_lets_the_ground_go() -> void:
	var b := _field()
	var p := _pair(b)
	b.order_attack(p[0], p[1], b.hex_of(p[0]))
	assert_not_null(Ground.who(b))
	b.end_player_turn()
	assert_null(Ground.who(b))

func test_men_meet_on_the_line_and_go_home() -> void:
	var crowd := Crowd.new()
	add_child_autofree(crowd)
	UnitNode.field_crowd = crowd
	UnitNode.field_height = Callable()
	var b := _field()
	var p := _pair(b)
	var nodes: Array[UnitNode] = []
	for i in 2:
		var n := UnitNode.new()
		add_child_autofree(n)
		n.setup(b.unit_view(p[i]))
		n.position = Vector3(4.5 * i, 0, 0)
		n.set_facing(p[i].facing, true)
		nodes.append(n)
	assert_false(nodes[0].men.is_empty())
	Melee.meet(nodes[0], nodes[1], 0.3)
	for k in 60: for n in nodes: n._process(0.05)
	var near := 99.0
	for x in nodes[0].men: for y in nodes[1].men: near = minf(near, (x.at as Vector3).distance_to(y.at))
	assert_between(near, 0.6, 2.4, "front ranks within a spear's length")
	nodes[1].set_hp(nodes[1].maxhp * 0.5)
	for n in nodes: n.anim_settle()
	for k in 120: for n in nodes: n._process(0.05)
	for n in nodes: assert_false(n.out, "back in the ranks")
	UnitNode.field_crowd = null

## Rome's maniples: a fresh line steps through a tired one for nothing and still has its blow to strike
func test_maniples_step_through_and_strike() -> void:
	var b := _field()
	var p := _pair(b)
	var a: Unit = p[0]; var d: Unit = p[1]
	b.place_unit(a, b.map.at(0, 0))
	var front: Cell = b.map.at(2, 2)
	var rear: Cell = b.map.at(1, 2)
	var tired := b.mk_unit("hastati", "A", front.q, front.r)
	var fresh := b.mk_unit("principes", "A", rear.q, rear.r)
	tired.hp = 20
	var cp := b.cp
	assert_true(b.relieve(fresh, tired))
	assert_eq(b.hex_of(fresh), front)
	assert_eq(b.hex_of(tired), rear)
	assert_eq(b.cp, cp, "it costs no command")
	assert_true(tired.acted, "the tired men are done")
	assert_false(fresh.acted)
	assert_false(b.relieve(fresh, tired), "once a turn")
	var was := d.hp
	assert_true(b.order_attack(fresh, d, front))
	assert_lt(d.hp, was, "and they strike from the front")
	assert_true(fresh.acted)
	assert_eq(T.invariants(b), [])

func test_the_enemy_uses_his_second_line_too() -> void:
	var b := _field()
	var at: Cell = b.map.at(2, 2)
	var front: Cell = b.map.at(3, 2)
	var rear: Cell = b.map.at(4, 2)
	b.mk_unit("hero", "A", at.q, at.r, {"hero": true, "name": "Menon"})
	var tired := b.mk_unit("hastati", "B", front.q, front.r)
	var fresh := b.mk_unit("principes", "B", rear.q, rear.r)
	tired.hp = 25
	b.phase = "ai"
	b.ai_unit(fresh, "advance")
	assert_eq(b.hex_of(fresh), front)
	assert_eq(b.hex_of(tired), rear)
	b.ai_unit(tired, "advance")
	assert_eq(b.hex_of(tired), rear, "the men who stepped back stay back this turn")
	assert_eq(T.invariants(b), [])

func test_only_rome_does_it() -> void:
	var b := _field()
	var c: Cell = b.map.at(4, 4)
	var e: Cell = b.map.at(5, 4)
	assert_false(b.maniples(b.mk_unit("hoplite", "A", c.q, c.r), b.mk_unit("hastati", "A", e.q, e.r)))

## a weak company in front, another behind it: destroy the first and there is a way through to the second
func test_a_company_charges_on_through_the_gap() -> void:
	var b := Battle.new()
	var rows := PackedStringArray()
	for i in 9: rows.append("...........")
	b.map = HexMap.parse(rows)
	b.phase = "player"; b.turn = 2; b.cp = 6; b.cp_max = 6; b.mom = 0
	var put := func(t: String, side: String, col: int, o := {}) -> Unit:
		var c := b.map.at(col, 4)
		return b.mk_unit(t, side, c.q, c.r, o)
	put.call("hero", "A", 0, {"hero": true, "name": "Menon"})
	var a: Unit = put.call("hypaspist", "A", 3)
	var front: Unit = put.call("libyan", "B", 4)
	var behind: Unit = put.call("libyan", "B", 5)
	put.call("libyan", "B", 10)
	front.hp = 1
	var gap := b.hex_of(front)
	b.order_attack(a, front, b.hex_of(a))
	assert_false(front.alive())
	assert_eq(Ground.beyond(b), [behind] as Array[Unit])
	b.mom = 1
	assert_false(Ground.charge_on(b), "momentum pays for it")
	b.mom = 3
	assert_true(Ground.charge_on(b))
	assert_eq(b.mom, 1)
	assert_eq(b.hex_of(a), gap)
	assert_true(b.can_order(a))
	assert_eq(b.move_range(a).size(), 1, "it may strike, not march")
	behind.hp = 1
	assert_true(b.order_attack(a, behind, b.hex_of(a)))
	assert_false(behind.alive())
	assert_true(a.acted)
	b.mom = 6
	assert_false(Ground.charge_on(b), "once a turn for each company")
