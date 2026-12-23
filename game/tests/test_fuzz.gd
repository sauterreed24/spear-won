extends GutTest
## checks/fuzz.js: random orders, every rule of the board checked after each one.

func test_random_orders_break_nothing() -> void:
	var errs := []
	for g in 6:
		var b := T.beach([0.8, 1.0, 1.25][g % 3], 4000 + g)
		var rng := RandomNumberGenerator.new(); rng.seed = 77 + g
		var steps := 0
		# every command and every special order, whoever could ever learn them
		b.skills = DB.data().skills.keys()
		for u in b.side_units("A"): if not u.hero and u.rec is Dictionary: u.rec.tr = [["wall", "shove"], ["ready", "pin"], ["away", "ride"], ["terror", "firepots"]][rng.randi_range(0, 3)]
		while not b.over and steps < 400:
			steps += 1
			var mine: Array[Unit] = []
			for u in b.side_units("A"): if b.can_order(u): mine.append(u)
			if mine.is_empty() or rng.randf() < 0.08:
				b.end_player_turn()
			elif rng.randf() < 0.2:
				b.mom = maxi(b.mom, 3)
				var ks := Commands.known(b).filter(func(k: String) -> bool: return Commands.why_not(b, k) == "")
				if ks.size():
					var k: String = ks[rng.randi_range(0, ks.size() - 1)]
					var ts := Commands.targets(b, k)
					var at: Cell = ts[rng.randi_range(0, ts.size() - 1)] if ts.size() else null
					var two: Cell = null
					if DB.skill(k).tgt == "swap":
						var o := Commands.targets(b, k, b.unit_at(at))
						if o.size(): two = o[rng.randi_range(0, o.size() - 1)]
					if not Commands.use(b, k, at, two): errs.append("game %d: %s was offered and refused" % [g, k])
			elif rng.randf() < 0.1 and King.why_not(b) == "":
				var ls := King.lines(b).values()
				if not King.charge(b, ls[rng.randi_range(0, ls.size() - 1)].to): errs.append("game %d: a charge was offered and refused" % g)
			elif rng.randf() < 0.5 and KingSpear.ours(b) and b.unit_at(KingSpear.cell(b)) and KingSpear.why_not_again(b, b.unit_at(KingSpear.cell(b))) == "":
				var cs := KingSpear.again_cells(b)
				if not KingSpear.throw_again(b, b.unit_at(KingSpear.cell(b)), cs[rng.randi_range(0, cs.size() - 1)]): errs.append("game %d: a second throw was offered and refused" % g)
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
						var one: String = ab[rng.randi_range(0, ab.size() - 1)] if ab.size() else ""
						if one != "" and b.can_strike_from(u, t, one, b.attack_spot(u, t, false)) and rng.randf() < 0.6: opts[one] = true
						b.order_attack(u, t, b.attack_spot(u, t, false), opts)
						if rng.randf() < 0.5: Ground.charge_on(b)
				elif roll < 0.72: b.order_face(u, rng.randi_range(0, 5))
				elif roll < 0.75: b.order_wall(u)
				elif roll < 0.78: b.order_ready(u)
				elif roll < 0.8: b.order_brace(u)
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
