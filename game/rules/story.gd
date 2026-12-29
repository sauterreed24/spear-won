class_name Story
## The words between battles: the prologue, the evening before each battle, the choice at Eryx, the ends of
## Act I and Act II, the page after the Forks, and everything that is said when the king dies.
##
## A line is {c: who, t: words, sub: a title shown once}. If the king may be dead by the time it is said it can
## carry "dead": what is said instead ({c, t}, or {} for nothing). heard() makes the swap.

## for old paths into the story that skip the opening film (docs/r19-opening.md)
static func prologue(hero_name: String) -> Array:
	return [
		{"h": "Summer, 322 BC", "p": [
			"In the world we know, Alexander of Macedon died in Babylon in June of 323 BC. [b]In this story his friends think so too.[/b] They argue over his empire across the bed for about an hour, and then he opens his eyes.",
			"He punishes nobody. He gives each of them a command and takes them all west, with a thousand warships, to fight over Sicily and Carthage while he watches. At the Pillars of Heracles he'll name his heir.",
			"The army is landing below Lilybaeum, Carthage's chief fortress in Sicily. A file leader named [b]%s[/b] wades ashore with it." % hero_name]}]

# ------------------------------------------------------------------ the king alive or dead

## what the campaign knows, and whether the king has died in the battle being fought (the campaign only
## writes that down once the battle is won)
static func now(sc: Scenario) -> Dictionary:
	if sc == null: return {}
	var f: Dictionary = sc.camp.data.flags if sc.camp else {}
	if sc.battle and sc.battle.king.get("dead", false):
		f = f.duplicate()
		f.kingDead = true
	return f

## the lines as they are spoken: once the king is dead he says nothing, and the lines that need it change.
## Safe to call twice
static func heard(lines: Array, flags: Dictionary) -> Array:
	if not flags.get("kingDead"): return lines
	var out := []
	for l: Dictionary in lines:
		if l.has("dead"):
			if not l.dead.is_empty(): out.append(l.dead)
		elif l.get("c", "") != "alexander": out.append(l)
	return out

## the best of your own companies of these kinds in the line today, as people call it: "the Hypaspists of the Line". "" when you
## have none, so that nobody gives an order to men who aren't there
static func yours(sc: Scenario, kinds: Array) -> String:
	if sc.battle == null: return ""
	var best: Unit = null
	for u in sc.battle.units:
		if u.side == "A" and u.rec is Dictionary and not u.hero and u.cls in kinds and (best == null or u.lvl > best.lvl): best = u
	return "" if best == null else "the " + best.name.get_slice(",", 0).trim_prefix("The ")

## the same to begin a sentence with
static func yours_first(sc: Scenario, kinds: Array) -> String:
	var n := yours(sc, kinds)
	return n if n == "" else n[0].to_upper() + n.substr(1)

const FOOT := ["heavy", "spear", "pike"]

static func _named(lines: Array, hero) -> Array:
	var n: String = hero.name if hero is Unit else str(hero)
	for l: Dictionary in lines: l.t = str(l.t).replace("{H}", n)
	return lines

# ------------------------------------------------------------------ the evening before each battle

## lines spoken in camp the evening before chapter `id`. `wake` is what the marshals say about the last army we beat
## (Tale.wake). It comes first, except at the king's table, where he has to seat everyone before they can start
static func interlude(id: String, f: Dictionary, wake: Array = []) -> Array:
	var talk := Retreat.mend(id, f, _evening(id, f))
	if talk.is_empty(): return []
	talk = heard(talk, f)
	return _morning_after(f) + (talk + wake if id == "eryx" else wake + talk)

static func _evening(id: String, f: Dictionary) -> Array:
	match id:
		"eryx":
			# the supper he promised on the beach
			var out := [
				{"c": "alexander", "t": "There's your seat, {H}. Between Perdiccas and Ptolemy. They won't sit next to each other.",
					"dead": {"c": "ptolemy", "t": "He'd said you were to eat with us, {H}. That's your seat."}},
				{"c": "alexander", "t": "I was dead for about an hour, Ptolemy says. You'd be surprised what people say in front of a dead man."},
				{"c": "alexander", "t": "Perdiccas already had my ring on. It didn't fit him."},
				{"c": "perdiccas", "sub": "Commander of the Companion horse", "t": "You'd stopped breathing. Somebody had to look after it.",
					"dead": {"c": "perdiccas", "sub": "Commander of the Companion horse", "t": "He gave each of us a command and told us to race for his kingdom. Now there's nobody to say who won."}},
				{"c": "menon", "t": "And nobody was punished, Basileus?", "dead": {}},
				{"c": "alexander", "t": "What for? They asked who should have the kingdom and I said, to the strongest. I could see the games they'd hold at my funeral. It looked like a good fight and I wanted to be there for it."},
				{"c": "ptolemy", "t": "So he's having his funeral games early. The west is the ground and every man at this table has a command. We can lie and bribe and steal each other's guides. No blades between us, though. He was clear about that.",
					"dead": {"c": "ptolemy", "t": "He said no blades between us. We can lie and bribe and steal each other's guides, the same as before. I'd like to keep to that."}}]
			# who the other two are, how the day is counted, and the first wreath
			out.append_array(GamesTalk.SUPPER.duplicate(true) + GamesTalk.RULES.duplicate(true))
			out.append({"c": "alexander", "t": "At the Pillars of Heracles I'll say who gets the kingdom. Pass {H} the bread, Perdiccas. He's been shouting all day.",
					"dead": {"c": "perdiccas", "t": "I want to see the Pillars all the same. Pass {H} the bread. The men have been listening to him all day and they'll want him tomorrow."}})
			return out
		"halycus":
			var out := [
				{"c": "ptolemy", "t": "You did well on the mountain, {H}. The king has started to rely on you. Be careful with that.",
					"dead": {"c": "ptolemy", "t": "You did well on the mountain, {H}. The men go where you shout now, and they don't ask who thought of it. Be careful with that."}},
				{"c": "menon", "t": "Careful how, sir?"},
				{"c": "ptolemy", "t": "He relied on Philotas. They killed Philotas in Drangiana.",
					"dead": {"c": "ptolemy", "t": "They'll want you to be him. Perdiccas has been trying that since Babylon and it's given him a bad stomach."}},
				{"c": "scout", "t": "Two Libyans came over from the other bank tonight. They say half of Gisgo's men won't stand across from the king. They call him the Dead King over there.",
					"dead": {"c": "scout", "t": "Two Libyans came over from the other bank tonight. Gisgo told his men the Dead King has been killed and they don't believe him. They say they've heard that one before."}},
				{"c": "alexander", "t": "Good. Nobody correct them. Ptolemy, stop frightening my officers. {H}, the Halycus is the old border, and Carthage keeps its chariots on the far bank. What would you do?",
					"dead": {"c": "ptolemy", "t": "Nobody correct them. {H}, the Halycus is the old border, and Carthage keeps its chariots on the far bank. He'd have asked what you would do, so I'm asking."}},
				{"c": "menon", "t": "Make them come to us, Basileus. Chariots need flat ground and room to get going. They won't get either in a river.",
					"dead": {"c": "menon", "t": "Make them come to us. Chariots need flat ground and room to get going. They won't get either in a river."}},
				{"c": "alexander", "t": "Good. It's more or less what I did at Gaugamela. We cross at dusk.",
					"dead": {"c": "perdiccas", "t": "It's more or less what he did at Gaugamela. All right. We cross at dusk."}}]
			if f.get("looted"): out.append({"c": "scout", "t": "The Elymian villages along the road are empty. They're up in the hills with their javelins."})
			return out
		"lily":
			var out := [
				{"c": "scout", "t": "Diades wants more oxen. He says the big engine won't get up the causeway with the teams he has."},
				{"c": "alexander", "t": "Give him the oxen from my own baggage. At Tyre I had to build a road into the sea to reach the walls. These are on dry land. This will be easy.",
					"dead": {"c": "ptolemy", "t": "Give him the king's own. At Tyre we had to build a road into the sea to reach the walls. He'd have said this would be easy."}},
				{"c": "ptolemy", "t": "Easy. He said the same at Aornos.",
					"dead": {"c": "perdiccas", "t": "He said the same at Aornos."}},
				{"c": "perdiccas", "t": "My men go in first tomorrow. I'd have more to say about it if my guides had come back this evening."},
				{"c": "ptolemy", "t": "Lost, probably. It's very dark out there."},
				{"c": "alexander", "t": "You see how it works, {H}? They've been at it all week and nobody's bleeding."}]
			if f.get("agaHired"):
				out.append({"c": "ptolemy", "t": "Your potter hasn't said a word all evening, {H}. I don't like it."})
				out.append({"c": "agathocles", "t": "I'm thinking, Ptolemy. You should try it some time."})
			else:
				out.append({"c": "ptolemy", "t": "Somewhere out there Agathocles is telling Hamilcar everything he knows about us. It's what I would do."})
			out.append({"c": "alexander", "t": "Tomorrow night we go for Lilybaeum. Get some sleep, {H}. That's an order. One of us has to have a voice in the morning.",
				"dead": {"c": "ptolemy", "t": "Tomorrow night we go for Lilybaeum. Get some sleep, {H}. We need your voice more than we need the oxen."}})
			return out
		"landing":
			var hid := int(f.get("road_landing", 0)) == 1
			var out := [
				{"c": "alexander", "t": "At Siwa the priest of Ammon greeted me as son of the god. That was Africa too, {H}. I'd like to think he's watching.",
					"dead": {"c": "ptolemy", "t": "He asked to be buried at Siwa, with Ammon. That's in Africa too, {H}. I mean to see to it when we're done here."}},
				{"c": "ptolemy", "t": "I hope he's the only one. We haven't seen a sail since Cossyra." if hid else "Maybe. Three Carthaginian ships have been following us since dawn, so someone is.",
					"dead": {"c": "perdiccas", "t": "Siwa is in Egypt, and you've wanted Egypt since Babylon. He'll be buried at Aegae with his fathers, and whoever is king will bury him."}},
				{"c": "menon", "t": "Then let's be ashore before anyone looks." if hid else "Let them watch. We'll be ashore by tomorrow."},
				{"c": "ptolemy", "t": "They know what happened at Lilybaeum. Don't expect anyone here to open a gate for us."} if f.get("sacked")
					else {"c": "ptolemy", "t": "They know you spared Lilybaeum. Some of the Libyan towns may decide Carthage isn't worth dying for."}]
			if f.get("kingDead"): out.insert(2, {"c": "scout", "t": "Still no sail behind us. We haven't seen one since Cossyra." if hid else "Three Carthaginian ships behind us. They've been there since dawn."})
			else: out.append({"c": "perdiccas", "t": "I counted Ptolemy's ships while we were loading. There are six more than he told me."})
			return out
		"tunis":
			return [
				{"c": "alexander", "t": "Hanno is proud, they say, and Bomilcar is clever. They hate each other more than they hate me.",
					"dead": {"c": "perdiccas", "t": "Hanno is proud, they say, and Bomilcar is clever. They share an army and they can't stand each other."}},
				{"c": "ptolemy", "t": "I can't imagine what that's like. Can you, Perdiccas?", "dead": {"c": "ptolemy", "t": "I can't imagine what that's like."}},
				{"c": "menon", "t": "So we hit Hanno hard and give Bomilcar time to think."},
				{"c": "alexander", "t": "You're starting to sound like me, {H}. You gave an order at the landing that I never gave you, and it worked. Ptolemy, should I worry?",
					"dead": {"c": "perdiccas", "t": "That's what Alexander would have said. He gave orders at the landing nobody had given him, too, and I didn't hear anyone complain."}},
				{"c": "ptolemy", "t": "Not yet. He looked guilty about it.",
					"dead": {"c": "ptolemy", "t": "There's nobody left to give him any. I thought he did it rather well."}}]
		"byrsa":
			return [
				{"c": "ptolemy", "t": "When this is over I'm going to write it all down, {H}. The king won't let anyone else near it.",
					"dead": {"c": "ptolemy", "t": "When this is over I'm going to write it all down, {H}. Somebody has to, and Perdiccas has started a draft."}},
				{"c": "menon", "t": "Will I be in it?"},
				{"c": "ptolemy", "t": "Depends how tomorrow goes."},
				{"c": "menon", "t": "And that hour in Babylon?"},
				{"c": "ptolemy", "t": "I'm leaving that out. I'm leaving out what he said before it, too. To the strongest. Every man who reads that will think it means him."},
				{"c": "ptolemy", "t": "The king says somebody asked for Egypt that night, and he always stops there. It was me.",
					"dead": {"c": "ptolemy", "t": "The king used to say somebody asked for Egypt that night, and he always stopped there. It was me."}},
				{"c": "menon", "t": "Does he know?", "dead": {"c": "menon", "t": "Did he know?"}},
				{"c": "ptolemy", "t": "He was lying there listening to me ask for it. He's never said it to my face. He just looks at me whenever anyone mentions the Nile.",
					"dead": {"c": "ptolemy", "t": "He was lying there listening to me ask for it. He never brought it up. I kept meaning to."}}]
		"forks":
			# ashore in Italy. Pontius has come across with them
			return [
				{"c": "alexander", "t": "My uncle died down here. He said he'd met men and I'd been fighting women. I've been annoyed about it for ten years.",
					"dead": {"c": "ptolemy", "t": "His uncle died down here. He said he'd met men in Italy, and his nephew was off fighting women in Asia. The king was annoyed about it for ten years."}},
				{"c": "ptolemy", "t": "The last man to repeat it was Cleitus, Basileus. At supper.", "dead": {"c": "perdiccas", "t": "The last man to repeat it to him was Cleitus, at supper. Ptolemy and I had hold of the king's arms, and we didn't hold on hard enough."}},
				{"c": "alexander", "t": "I know who it was. I've gone over that supper more often than any battle, and he had a point. I'd like to see the river.",
					"dead": {"c": "craterus", "t": "He didn't come out of his tent for three days after Cleitus. I'd have liked him to see that river."}},
				{"c": "pontius", "sub": "Commander of the Samnites", "t": "It's a week south of here, and it was Lucanians who killed him, so please don't look at me. What I've got for you is Romans. They lose, they go home, and in the spring there's another army of them."},
				{"c": "ptolemy", "t": "I had supper with a wine merchant from Tarentum. The whole town is arguing over who'd win, us or Rome. His money is on a Roman called Papirius, who can outrun anybody in their army and eat for four. His horsemen asked to be let off some of their work, and he said all right, they needn't pat the horses when they got down."},
				{"c": "menon", "t": "What odds is he giving?"},
				{"c": "ptolemy", "t": "Three to one against us. I put some money down."},
				{"c": "craterus", "t": "It's one night in a boat from Brundisium to Epirus, did you know that? My old lads have worked it out. Twelve days' walk after that and they're in Pella. They were at it when I came over here."},
				{"c": "perdiccas", "t": "They go home from the Pillars, with everybody else. Ten thousand veterans walking into Pella behind you, Craterus. You can see how that would look."},
				{"c": "craterus", "t": "It'd look like some old men going home. What did you think I meant?"}]
		"luceria": return LuceriaTalk.read(f, f.get("tablet", LuceriaTalk.UNREAD))
		"vesuvius": return VesuviusTalk.evening(f)
	return []

## the first talk in camp after the king's death: the marshals stop pretending. It is
## said once, by whichever scene comes first, and that is written in the flags
static func _morning_after(f: Dictionary) -> Array:
	if not f.get("kingDead") or f.get("kingMourned"): return []
	f.kingMourned = 1
	return [
		{"c": "ptolemy", "t": "The men have asked for games in his honour. I think we should..."},
		{"c": "perdiccas", "sub": "Commander of the Companion horse", "t": "No, Ptolemy. I'm talking. He was going to name an heir at the Pillars and he didn't get there. So there isn't one, and there are seven of us."},
		{"c": "ptolemy", "t": "There's an army as well. You could ask it."},
		{"c": "perdiccas", "t": "The army does what {H} shouts. It has since the beach. Am I the only one who noticed?"},
		{"c": "menon", "t": "I was shouting what he told me."},
		{"c": "ptolemy", "t": "Most of the time. They'll be waiting for the next one, {H}, so you'd better think of it."}]

## the road to Eryx: the priest asks for help, Ptolemy thinks of the gold
static func eryx_lines(f: Dictionary) -> Array:
	var first := "We heard what you did to Bostar, Macedonian. We didn't like it. " if f.get("bostarExecuted") else "They say you let Bostar live. Maybe Macedonians can be trusted after all. "
	return _morning_after(f) + heard([
		{"c": "akestes", "sub": "Priest of the Lady of Eryx", "t": first + "Ailymas the Numidian is riding through our olive groves, telling every Elymian to swear to Carthage by sunset."},
		{"c": "akestes", "t": "Our grandfathers said we came here from Troy. We've outlived bigger armies than his. Help us and you'll have Eryx on your side."},
		{"c": "ptolemy", "t": "Or we take the mountain ourselves, {H}. Kings and sea captains have been leaving gold in that sanctuary for three hundred years. I'm only saying."}], f)

const ERYX_OPTIONS := [["Ride to defend Eryx", "Elymian javelins join you. You fight Numidian riders on the slopes."],
	["Storm Eryx", "Besiege the mountain town with one stone-thrower. Eryx pays you tribute, and its treasury is open."]]

## where things stand on the campaign map
static func news(id: String, f: Dictionary) -> String:
	if Retreat.news(id, f) != "": return Retreat.news(id, f)
	if id == "luceria": return str(Roads.NEWS[id]) + " " + LuceriaTalk.news(f)
	if f.get("kingDead") and NEWS_DEAD.has(id): return NEWS_DEAD[id]
	return str(Roads.NEWS.get(id, ""))

const NEWS_DEAD := {
	"eryx": "The beach is yours and the king is dead. Hamilcar has pulled everyone he has left behind the walls of Lilybaeum. The marshals agree on one thing, which is that you'll need the mountain to the north first.",
	"halycus": "With Eryx behind you the army turns east. Gisgo has brought the chariots of Carthage up to the old border at the Halycus and is waiting on the far bank.",
	"forks": "Carthage is taken and the king is in a cask of honey in Ptolemy's tent. Two Roman armies are camped a day's march from Caudium. Gavius Pontius says he can have both of them in one valley by the end of the week, if somebody will help him shut it.",
	"landing": "The winter is over and Sicily is taken. The marshals spent it writing letters. Two hundred ships are loaded at Lilybaeum. Africa is a day and a night to the southwest."}

# ------------------------------------------------------------------ the king's death (docs/r19-opening.md)

## on horseback, before he rides the charge that will kill him
static func eighth_before(hero) -> Array: return _named([
	{"c": "alexander", "t": "How many is this, {H}?"},
	{"c": "menon", "t": "Eight, Basileus. Ptolemy says you only had seven."},
	{"c": "alexander", "t": "Ptolemy had me dead in Babylon. Stay close on my left, and shout when I tell you."}], hero)

## on the far side, Menon leaning in to hear
static func eighth_after(hero) -> Array: return _named([
	{"c": "alexander", "t": "Did we go all the way through?"},
	{"c": "menon", "t": "All the way, Basileus. They're running."}], hero)

## the field again, after the black
static func eighth_field(hero) -> Array: return _named([
	{"c": "captain", "t": "What does he say, {H}?"},
	{"c": "menon", "t": "He says finish it. Keep your line and go forward."}], hero)

## everyone saw it
## he was struck down and his Companions got him away: it costs him two of the charges he had left
static func carried(hero) -> Array: return _named([
	{"c": "scout", "t": "The king's off his horse! They've got him across a saddle!"},
	{"c": "menon", "t": "He's breathing. Keep your eyes on the enemy, all of you. I'll tell you if that changes."}], hero)

static func cut_down(hero) -> Array: return _named([
	{"c": "scout", "t": "That's the king's horse. There's nobody on it."},
	{"c": "menon", "t": "The king is down! Close up and look to your front. I'll tell you when you can stop."}], hero)

## beside the bed that night. The line with "hour" set is the one said when the hour is up: everything before
## it comes first, then the lamp, the coin and the eyes
static func the_hour(hero, won: bool) -> Array: return _named([
	{"c": "ptolemy", "t": "Nobody says it yet. I was wrong the last time. We'll give him an hour."},
	{"c": "perdiccas", "t": "And the ring?"},
	{"c": "ptolemy", "t": "It's on his hand, Perdiccas. You know how it fits you."},
	{"c": "ptolemy", "t": "That's the hour. Let the men in, {H}. One at a time, the way they did it before.", "hour": true},
	{"c": "menon", "t": "I'm here, Basileus. We took the field." if won else "I'm here, Basileus. We lost the field. We'll go back for it."}], hero)

## what Ptolemy says about the coins on his table. {H} is Menon's name
static func coin_line(left: int, alive: bool) -> String:
	if not alive:
		if left <= 0: return "I've shut the case. There's nothing left to count."
		return "I've shut the case. He had %s left, and he'd have told you he had more." % ["none", "one", "two", "three", "four", "five", "six", "seven"][mini(left, 7)]
	return COINS[clampi(left, 0, 7)]

const COINS := ["None. The coin on the cloth is the one from Babylon, and I'd like to keep it.",
	"One. Don't ask him for it, {H}. He'd say yes.",
	"Two. I asked him to ride at the back. He wanted to know what he'd see from there.",
	"Three. His hands shook at supper, so I talked about Tyre until he'd finished.",
	"Four. He's asked me to keep the coins somewhere else. I've said no.",
	"Five. He was grey for an hour afterwards and blamed the wine. He hadn't had any.",
	"Six. He says he feels twenty years old. He sat down to say it.",
	"The doctor thinks he has seven charges left in him. I've put out seven coins so nobody loses track."]

# ------------------------------------------------------------------ the ends of the acts

## the end of Act I, from the choices made
static func act_one_end(f: Dictionary) -> Array:
	return [
		"Alexander is dead. Each of the marshals has written home about it, and no two of the letters agree. The army still goes where you shout." if f.get("kingDead")
			else "Carthage calls Alexander the Dead King, and the traders have carried the name to Rome. There are companies in Africa that won't stand in front of him.",
		"Bostar is alive and owes you for it. He may remember that in Africa." if f.get("bostarSpared") else "Carthage has made a hero of Bostar. Its citizens will fight to the last man.",
		"Eryx is your ally. Its javelinmen will cross to Africa with you." if f.get("elyAlly") else "You robbed the goddess of Eryx. Every hill town in western Sicily has rebels in it now." if f.get("looted") else "Eryx doesn't like you, but it pays its tribute on time.",
		"Agathocles rides with you. He wants Sicily for himself and everyone knows it." if f.get("agaHired") else "Agathocles is loose somewhere on the island. Carthage is paying him now.",
		"You spared Lilybaeum. Panormus and Selinus opened their gates without a fight." if f.get("mercy") else "Lilybaeum burned. Every Punic city in Africa is digging a second ditch."]

## the end of Act II, after the Byrsa: what became of Carthage and everyone you dealt with
static func act_two_end(f: Dictionary) -> Array:
	var dead: bool = f.get("kingDead", false)
	var out := []
	if f.get("carthSpared"): out.append("Carthage still stands. It belongs to Macedon now, and its shipyards build for %s." % ("whichever marshal pays first" if dead else "the king"))
	elif f.get("carthBurned"): out.append("Carthage is ash. Its people were sold in the slave markets of Sicily and Greece. Every city in the west has heard about it.")
	else: out.append("Agathocles rules Carthage and pays his tribute on time. Ptolemy reads a copy of every letter he writes.")
	if f.get("numidAlly"): out.append("Naravas and his riders are looking after the farms round the city. They'll stay as long as there's something to look after.")
	if f.get("burned"): out.append("The army burned its ships at Cape Hermaeum and won anyway. Wherever it goes next, it goes in Carthaginian ones.")
	else: out.append("The fleet holds the harbour. Macedon controls the sea from Sicily to Gades.")
	if f.get("bostarSpared"): out.append("Bostar of the Sea-Gate opened a gate for you and asked for nothing back.")
	if dead:
		out.append("Nobody is left to name an heir. Perdiccas has sent to Babylon for the king's half-brother Arrhidaeus and means to rule in his name. Ptolemy has the king in a cask of honey and sleeps next to it. He says he'll take him to Egypt once they've seen the Pillars. Perdiccas has asked him twice to put that in writing.")
		out.append("At the end of the summer a Samnite called Gavius Pontius got off a fishing boat and asked for whoever was in charge. He could bring two Roman armies into one valley, he said, and he hadn't the men to keep them there. The marshals looked at each other. You said yes.")
		out.append("Autumn, 321 BC. The army sails for Italy with a file leader from Opis in front of it. The men voted to see the Pillars of Heracles anyway, and they've voted to do Rome first. In Rome they've been told the Dead King is dead, and the Senate has asked for somebody to go and check.")
	else:
		out.append("The king has started waiting to hear what you'll shout before he tells you what to say. He hasn't mentioned it to the marshals. They've noticed.")
		out.append("At the end of the summer a Samnite called Gavius Pontius got off a fishing boat and asked for the king who took Carthage. He could bring two Roman armies into one valley, he said, and he hadn't the men to keep them there. The king had him sit down and draw it.")
		out.append("Autumn, 321 BC. The army sails for Italy, where the king's uncle was killed ten years ago. The Pillars of Heracles, where he'll name his heir, can wait until Rome is settled.")
	return out

## the page after the last battle there is, which is as far as the story goes for now
static func act_three_so_far(f: Dictionary) -> Array:
	var dead: bool = f.get("kingDead", false)
	var out := []
	if f.get("lost_vesuvius"): out.append("Rome buried Decius Mus beside his father, and shut the shops for nine days. Perdiccas brought the army off through the vineyards. He has told everybody how.")
	elif f.get("deciusHome"): out.append("There's a figure seven feet tall under the ground at the foot of Vesuvius, with a stone on top. Decius Mus has gone home to his supper.")
	elif f.get("deciusKept"): out.append("Decius Mus rides beside %s with his cloak off his head. He has asked for his own horse back." % ("you" if dead else "the king"))
	elif f.get("deciusCursed"): out.append("Decius Mus walked into Rome by himself. He belongs to the dead, so people get up and leave when he sits down. The army has been told about it and doesn't like it.")
	elif f.get("deciusBody"): out.append("They carried Decius Mus into Rome on a wagon with an honour guard. Every man in the city who can hold a sword walked behind it.")
	elif f.get("deciusHidden"): out.append("Decius Mus is under the vines on Vesuvius. Rome thinks he may still be walking home, and Ptolemy has left a gap in the page.")
	if f.get("papiriusOwes"): out.append("Papirius Cursor is at home in Rome. He owes you a day and he hasn't forgotten it.")
	elif f.get("papiriusHeld"): out.append("Papirius Cursor is still eating at Ptolemy's table. He has started to correct the history as it's written.")
	elif f.get("fabiusJoined"): out.append("Quintus Fabius knows every gate of Rome and which of them sticks. He hasn't said so to anybody but you.")
	if f.get("forksKilled"): out.append("The towns of Italy still have their gates shut. Until Rome is beaten nobody in them will find you a new man or sell you a sack of barley.")
	elif f.get("forksYoke"): out.append("Six hundred young Romans of good family are still eating with your baggage train. They've started to win at dice.")
	if f.get("lost_vesuvius"):
		out.append("The army stopped for a month and counted itself. Then it took the Latin road anyway, five days from Rome, and nobody came out to stand on it. They'd gone home to get the harvest in.")
		out.append("Ptolemy still has the king's body, and Perdiccas still has a man counting the honey." if dead else "The king asked Pontius what the Romans do after they've won. Pontius said the same as when they've lost. They start on the next army.")
		return out
	out.append("It's five days' march to Rome by the Latin road, and nobody is standing on it. The Senate has met every day since the battle. They haven't sent anybody to talk.")
	out.append("Ptolemy still has the king's body, and Perdiccas still has a man counting the honey." if dead else "The king asked what the Romans do when they've lost everything. Pontius said he'd never seen it happen, because they don't stop.")
	return out
