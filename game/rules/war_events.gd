class_name WarEvents
extends RefCounted
## What War's choices between turns say before you choose: the place, the price, and what each answer gets you or risks. What
## the answers do is in War.resolve_event, and the numbers here are the ones it goes by.

## the town it happens in. It's the same one however often it is asked for within the turn
static func place(w: War, k: String) -> Dictionary:
	var cap := w.cap_town("A")
	if k in ["merc", "deserters", "omen", "veteran"]: return cap
	var l: Array = w.towns_of("A").filter(func(t: Dictionary) -> bool: return (not t.cap) if k == "plague" else w.is_coast(w.cell(t)) if k in ["grain", "storm"] else true)
	return l[w.battle.turn % l.size()] if l.size() else cap

## can it happen at all: grain ships need a harbour of yours to put in at
static func fits(w: War, k: String) -> bool:
	return k != "grain" or w.towns_of("A").any(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))

static func _name(w: War, k: String) -> String:
	var t := place(w, k)
	return t.name if t.size() else "camp"

## {b: what has happened, d: [what each answer comes to]}
static func tell(w: War, k: String) -> Dictionary:
	var at := _name(w, k)
	var me := w.battle.hero_name
	var purse := func(n: int) -> String: return War.dr(mini(n, maxi(0, w.gold("A"))))
	match k:
		"merc": return {"b": "An Oscan captain has walked down to %s with three hundred men. Their last employer stopped paying them, and he'd like to work for you." % at,
			"d": ["1,200 drachmae. You get Campanian Swords, level 3, at %s. They draw %s a turn." % [at, War.dr(w.wage_of("campanian", "cam", "A"))], "It costs nothing and nothing comes of it."]}
		"grain": return {"b": "Three merchantmen from Naucratis are in the harbour at %s with wheat for the army. The grain dealers there would buy the lot." % at,
			"d": ["You get 800 drachmae.", "Every company gets back 15% of its strength and 25 morale."]}
		"omen": return {"b": "At dawn an eagle came down on the right of the camp at %s and took a hare. %s Yours wants a bull sacrificed to be sure." % [at, "The seer Aristander would have called it a sign." if w.state.pfac == "mac" else "Any seer would call it a sign."],
			"d": ["300 drachmae. Every company goes to full morale and every special order is ready again.", "It costs nothing. The seer will sulk."]}
		"plague": return {"b": "Fever has broken out in the lower town at %s, and the soldiers have been drinking there. The physicians want money for herbs and to burn the bedding." % at,
			"d": ["%s drachmae, and nobody else falls ill." % purse.call(60), "It costs nothing. Each of your companies has 1 chance in 3 of losing a quarter of its strength."]}
		"deserters": return {"b": "A company of %s's soldiers came over to %s last night. They haven't been paid in months and want to serve you instead." % [War.FAC[w.state.foe].n, at],
			"d": ["500 drachmae. You get %s, level 3, at %s. They draw %s a turn." % [DB.unit(War.ARMY[w.state.foe][0]).n, at, War.dr(w.wage_of(War.ARMY[w.state.foe][0], w.state.pfac, "A"))],
				"Their old commander pays you up to 400 drachmae for them, if he has it."]}
		"spy":
			var his := w.cap_town("B")
			return {"b": "A clerk in the treasury%s will open the strongroom for 400 drachmae and send you a third of what's inside." % (" at " + his.name if his.size() else " of " + War.FAC[w.state.foe].n),
				"d": ["400 drachmae. 7 times in 10 he gets it out to you. Otherwise he's caught and your money is gone.", "It costs nothing and nothing comes of it."]}
		"storm": return {"b": "The fishermen at %s are hauling their boats high up the beach. They say a storm is coming in off the sea and it will last for days." % at,
			"d": ["Until it passes, missiles do 30% less damage and no ship puts out."]}
		"veteran": return {"b": "An old file leader has come to %s at %s and wants to retire on a plot of land. Twenty years in the ranks, every wound in front. The men want to see what you do." % [me, at],
			"d": ["%s drachmae. The men hear of it, and every company gains 15 morale." % purse.call(40), "It costs nothing. He stays and drills a veteran company, which learns 60 experience from him."]}
	return {"b": "", "d": []}
