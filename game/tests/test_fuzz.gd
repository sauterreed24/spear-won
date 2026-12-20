extends GutTest
## checks/fuzz.js: random orders, every rule of the board checked after each one.

func test_random_orders_break_nothing() -> void:
	var errs := []
	for g in 6:
		var b := T.beach([0.8, 1.0, 1.25][g % 3], 4000 + g)
		var rng := RandomNumberGenerator.new(); rng.seed = 77 + g
		var steps := 0
		while not b.over and steps < 400:
			steps += 1
			var mine: Array[Unit] = []
			for u in b.side_units("A"): if b.can_order(u): mine.append(u)
			if mine.is_empty() or rng.randf() < 0.08:
				b.end_player_turn()
			else:
				var u: Unit = mine[rng.randi_range(0, mine.size() - 1)]
				var roll := rng.randf()
				if roll < 0.35:
					var rg := b.move_range(u)
					var keys := rg.keys()
					var dest: Cell = rg[keys[rng.randi_range(0, keys.size() - 1)]].h
					var origin := b.hex_of(u)
					if b.order_move(u, dest) and rng.randf() < 0.3: b.order_undo(u, origin)
				elif roll < 0.7:
					var tg := []
					for t in b.units:
						if t.alive() and t.side != "A" and b.attack_spot(u, t, false): tg.append(t)
					if tg.size():
						var t: Unit = tg[rng.randi_range(0, tg.size() - 1)]
						var opts := {}
						var ab := b.abilities_ready(u)
						if ab.size() and rng.randf() < 0.5 and ab[0] != "brace": opts[ab[0]] = true
						b.order_attack(u, t, b.attack_spot(u, t, false), opts)
				elif roll < 0.78: b.order_brace(u)
				elif roll < 0.86: b.use_sup(u, ["kit", "wine", "pitch"][rng.randi_range(0, 2)])
				elif roll < 0.92:
					var rel := b.relief_targets(u)
					if rel.size(): b.relieve(u, rel[0])
				else: b.order_wait(u)
			for p in T.invariants(b): errs.append("game %d step %d: %s" % [g, steps, p])
			for pt in b.pending_traits:
				var pu := b.unit_by_id(pt.id)
				if pu: b.give_tr(pu, pt.options[0])
			b.pending_traits.clear()
			b.events.clear()
			if errs.size() > 20: break
	assert_eq(errs, [], "\n".join(errs.slice(0, 20)))
