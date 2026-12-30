extends SceneTree
## Plays whole wars with the bot on both sides' behalf and says what kind of war it was: how far apart the seats are,
## when the armies first met, how often towns changed hands, how it ended and how long it took. Also his schemes (begun,
## ruined and by which way, come off), armies broken and whose, and how the will to fight went up and down.
## godot --headless --path . -s tools/war_probe.gd -- <pfac> <foe> <size> <diff> <first seed> <count> [turn limit] [words]
## With "shores" your Macedon lands on each shore in turn, by the seed, and not on the one the bot likes best.
## With "tell" it prints the chronicle as it goes (without every single blow), with the will of both sides at each turn.
## "shore:selinus", "first:Henna" and "raise:riders" (or raise:foot) say where it lands, which town it goes for first and
## what it raises. A space in a name is written _.
## With "block" it plays like two outsiders did: a strong block in the pass by his seat, and the rest takes a town a turn.
## With "blind" the bot plays as if he had no schemes, to see what answering them is worth.
## One line of JSON for each war, each starting with WAR. tools/godot/war_probe.sh runs many at once and adds them up.

const PEN := 8      ## hexes from his seat. With fewer than two companies and no more than two towns beyond it he counts as shut in

## A person fights better than the bot does, and no person ever lost the pass. The blocker's men are this much better, and he
## has this much more a turn (in tens of drachmae), to stand in for it
const ABLE := 1.2
const ABLE_GOLD := 40

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var most := int(a[6]) if a.size() > 6 else 40
	Landing.by_itself = false      # their Macedon is seen off the coast and lands on turn 2, as in the game
	var words: Array = a.slice(7)
	var blind := "blind" in words
	var tell := "tell" in words
	var said := {}      # shore:selinus, first:Henna, raise:riders
	for x: String in words: if ":" in x: said[x.get_slice(":", 0)] = x.get_slice(":", 1).replace("_", " ")
	Fall.only = said.get("fall", "")
	for k in int(a[5]):
		var t0 := Time.get_ticks_msec()
		var s := int(a[4]) + k
		var b := War.create(a[0], a[1], a[2], float(a[3]), s)
		var w := b.scenario as War
		b.auto = true
		if not w.state.landing.is_empty() and w.state.landing.side == "A":
			var all: Array = Landing.offer(w)
			Landing.land(w, said.shore if said.has("shore") else all[s % all.size()].key if "shores" in words else Landing.bot_pick(w))
		var bot := WarBot.new(b)
		bot.reads = not blind
		bot.blocks = "block" in words
		bot.first = said.get("first", "")
		bot.taste = said.get("raise", "")
		var o := {"p": a[0], "f": a[1], "size": a[2], "diff": float(a[3]), "seed": s, "caps": HexMap.dist(w.cap_cell("A"), w.cap_cell("B")) if w.cap_cell("A") and w.cap_cell("B") else 0, "takes": 0, "take_turns": 0, "met": 0, "stall": false, "blind": blind,
			"begun": {}, "ruined": {}, "off": {}, "dropped": 0, "named": 0, "broke": {"A": 0, "B": 0}, "leads": 0, "wind": 0, "ways": [], "line": [], "why_will": {}, "town_takes": {}, "town_turns": {}, "first": "", "raised": {}, "said": said,
			"block": bot.blocks, "quiet": 0, "big": 0, "pent": 0, "pent_line": [], "throws": [], "once": [], "caps_new": 0, "caps_back": 0, "caps_away": 0, "caps_taken": 0, "caps_twice": 0}
		var free0 := {}
		var ever := {}
		var was := {}
		for t in w.state.towns:
			was[int(t.i)] = t.side
			if t.side == "N": free0[int(t.i)] = true
		var gap := 99
		for u in b.side_units("A"): for e in b.side_units("B"): gap = mini(gap, HexMap.dist(u, e))
		o.gap = gap
		var led := 0
		var drilled := {}
		b.start()
		var known := {}
		for u in b.side_units("A"): known[u.id] = true
		while not b.over and b.turn <= most:
			var t1 := b.turn
			if bot.blocks:
				w.state.gold.A = w.gold("A") + ABLE_GOLD
				for u in b.side_units("A"): if not u.hero and not drilled.has(u.id): drilled[u.id] = true; u.atk *= ABLE; u.def *= ABLE
			bot.turn()
			if not b.over: b.end_player_turn()
			if tell:
				print("--- turn %d ended. Will %d to %d, towns %d to %d, companies %d to %d, chest %d to %d" % [t1, w.state.will.A, w.state.will.B, w.held("A"), w.held("B"),
					b.side_units("A").size(), b.side_units("B").size(), w.gold("A"), w.gold("B")])
				var S: Dictionary = w.state.scheme
				if S.stage in ["prepare", "march", "hold"]:
					var men := Scheme.with_role(w, "strike")
					var ours := Scheme.packs(w, "A")
					print("    (he means to ", S.kind if S.kind != "" else "take a free town", ", ", S.stage, " from ", w.town_at(b.map.cells[S.base]).name, " for ", S.targets.map(func(i: int) -> String: return "%s %s" % [w.town_at(b.map.cells[i]).get("name", "a man"), w.town_at(b.map.cells[i]).get("side", "")]),
						", due ", S.due, ". ", Scheme.strength(w), " companies with power ", roundi(WarBot.power(men)), ", ", S.targets.map(func(i: int) -> int: return HexMap.dist(Scheme.middle(w, men), b.map.cells[i]) if men.size() else -1),
						" hexes off. Ours nearest ", S.targets.map(func(i: int) -> int: return HexMap.dist(Scheme.middle(w, ours[0]), b.map.cells[i]) if ours.size() else -1), " with ", ours[0].size() if ours.size() else 0, " and power ", roundi(WarBot.power(ours[0])) if ours.size() else 0, ")")
			# how it was between the two of them: did anybody strike the other side, and did his field army stay round his seat
			var blow := false
			for e in b.events:
				if e.e == "throw": o.throws.append([e.side, e.what, e.k, t1])
				if e.e == "once" and e.what in ["called", "goes", "killed", "given", "refused"]: o.once.append([e.side, e.what, e.k, t1])
				if e.e == "king_charge" and e.has("kind"): o.once.append([e.side, "ride", e.kind, t1, e.hits.size(), int(e.held) > 0])
				if e.e == "once" and e.what == "fall": o.once.append([e.side, "ride", "engines", t1, e.ids.size(), false])
				if e.e != "clash": continue
				var x := b.unit_by_id(int(e.a))
				var y := b.unit_by_id(int(e.d))
				# (whoever fell to it is off the list already)
				if (x == null or x.side != "N") and (y == null or y.side != "N") and x != y: blow = true
			if not blow: o.quiet += 1
			var seat := w.cap_cell("B")
			var loose := 0
			if seat: for u in b.side_units("B"): if u.boss == "" and u.guard == 0 and HexMap.dist(u, seat) > PEN: loose += 1
			if seat and loose + Sea.ships(w, "B").size() < 2 and w.held("B") <= 2: o.pent += 1
			o.pent_line.append(loose + Sea.ships(w, "B").size())
			for e in b.events:
				match e.e:
					"chron": if tell and not "[b]" in e.txt: print("   ", e.txt)
					"will":
						var key: String = e.side + " " + e.why
						o.why_will[key] = int(o.why_will.get(key, 0)) + int(e[e.side]) - int(e.was[e.side])
					"clash": if o.met == 0:
						var x := b.unit_by_id(int(e.a))
						var y := b.unit_by_id(int(e.d))
						if x and y and x.side != "N" and y.side != "N": o.met = t1
					"cap": o["caps_" + (("back" if e.again else "new") if e.what == "leads" else e.what)] += 1
					"sails": if e.what == "wind": o.wind += 1
					"break": if e.has("field"): o.broke[e.side] += 1; if t1 > 10: o.big += 1
					"scheme":
						# his kind is blank in the event until you've seen it. The state has it
						var kind: String = e.kind if e.kind != "" else str(w.state.scheme.kind)
						match e.what:
							"prepare":
								o.begun[kind] = o.begun.get(kind, 0) + 1
								# kind, turn begun, how it ended, then what for: whose the targets were, the turn he marched, how many
								# went, the turn it ended, how many were left and how many of the towns he had
								o.ways.append([kind, t1, "", "".join(w.state.scheme.targets.map(func(i: int) -> String: return w.town_at(b.map.cells[i]).side)), 0, 0, 0, 0, 0])
							"march": if o.ways.size(): o.ways[-1][4] = t1; o.ways[-1][5] = Scheme.strength(w)
							"ruined": o.ruined[e.how] = o.ruined.get(e.how, 0) + 1
							"off": o.off[kind] = o.off.get(kind, 0) + 1
							"dropped": o.dropped += 1
							"named": o.named += 1
						if e.what in ["ruined", "off", "dropped"] and o.ways.size() and o.ways[-1][2] == "": o.ways[-1][2] = e.what if e.what != "ruined" else e.how; o.ways[-1][6] = t1; o.ways[-1][7] = Scheme.strength(w); o.ways[-1][8] = w.state.scheme.targets.filter(func(i: int) -> bool: return w.town_at(b.map.cells[i]).get("side", "") == "B").size()
			o.line.append([w.state.will.A, w.state.will.B, w.held("A"), w.held("B"), b.side_units("A").size(), b.side_units("B").size()])
			var lead := signi(w.state.will.A - w.state.will.B)
			if lead != 0 and led != 0 and lead != led: o.leads += 1
			if lead != 0: led = lead
			b.events.clear()
			var n := 0
			for u in b.side_units("A"): if not known.has(u.id): known[u.id] = true; o.raised[u.cls] = int(o.raised.get(u.cls, 0)) + 1
			for t in w.state.towns:
				var i := int(t.i)
				if o.first == "" and was.get(i, "") != "A" and was.has(i) and t.side == "A": o.first = t.name
				# (what the terms handed over on the last turn was nobody's capture)
				if was.has(i) and was[i] != t.side and (not b.over or was[i] == "N"): n += 1; ever[i] = true; o.town_takes[t.name] = int(o.town_takes.get(t.name, 0)) + 1
				if t.side != "N":
					var held: Array = o.town_turns.get_or_add(t.name, [0, 0])
					held[0 if t.side == "A" else 1] += 1
				was[i] = t.side
			o.takes += n
			if n: o.take_turns += 1
			if not b.over and (b.turn != t1 + 1 or b.phase != "player"): o.stall = true; break
		var left := 0
		var fought := 0
		for i in free0:
			if was[i] == "N": left += 1
			if ever.has(i): fought += 1
		o.plans = Counsel.of(w).done.map(func(x: Dictionary) -> Array: return [x.k, x.how, x.t])
		o.falls = Fall.of(w).get("did", {})
		o.spared = Fall.of(w).n.duplicate()
		o.caps_twice = w.state.captains.filter(func(c: Dictionary) -> bool: return int(c.met) > 1).size()
		o.merge({"turns": b.turn, "over": b.over, "win": b.won, "why": str(w.state.why) if b.over else "limit", "free": free0.size(), "free_left": left, "free_taken": fought, "towns": w.state.towns.size(), "answers": bot.answers, "will": w.state.will, "shore": w.state.shore.get("key", ""), "lost": b.lost, "slain": b.slain, "ms": Time.get_ticks_msec() - t0})
		print("WAR ", JSON.stringify(o))
	quit()
