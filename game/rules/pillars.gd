class_name Pillars
extends RefCounted
## How the story ends (docs/r26-rome.md): the Pillars of Heracles, autumn 319 BC, and a name to be shouted. The king promised his heir there on
## the eleventh night. If he's alive he leans over to Menon and doesn't give one. If he's dead his ring is hanging on his spear and the
## marshals ask what the last name was. Nothing here is a battle and no rule hangs on it.

const NOBODY := "nobody"

## whose name there is to shout: the marshal with most wreaths, your own, or none
static func names(camp: Campaign) -> Array:
	var best := ""
	for id: String in Rivals.IDS: if best == "" or Rivals.wreaths(camp, id) > Rivals.wreaths(camp, best): best = id
	return [best, "menon", NOBODY]

static func options(camp: Campaign) -> Array:
	return names(camp).map(func(k: String) -> Dictionary:
		if k == NOBODY: return {"t": "There isn't a name", "s": "It's the truth. They'll have to settle it themselves."}
		var n := Rivals.wreaths(camp, k)
		var had := "%d wreath%s." % [n, "" if n == 1 else "s"]
		if k == "menon": return {"t": "Your own", "s": had + (" Nobody has more." if Rivals.heir(camp) == "menon" else " They can all count, and somebody has more.")}
		return {"t": Rivals.NAMES[k], "s": had + {"perdiccas": " He had the ring on once.", "craterus": " The men would follow him into the sea.", "seleucus": " He's very good at it, and he knows.", "ptolemy": " He's asked you not to."}[k]})

static func lines(f: Dictionary) -> Array:
	return Story.heard([
		{"c": "scout", "t": "That's them. Two rocks with a lot of water in between. I thought there'd be pillars."},
		{"c": "ptolemy", "t": "Four years ago we were standing round a bed in Babylon. He told us to come here and he'd say who gets it all. I've written down every wreath since, and nobody has liked the total."},
		{"c": "craterus", "t": "The lads have drawn up on the sand without being told. They want to hear it."},
		{"c": "alexander", "t": "Come here, {H}. Closer than that. I've been thinking about it since the eleventh night and I'll tell you what I've got.",
			"dead": {"c": "perdiccas", "t": "There's his ring, on his spear, where he said. It never did fit me. You were the last one he talked to, so what was the name?"}},
		{"c": "alexander", "t": "I've got nothing. I had thirteen years of being certain about everything, and then I was dead for an hour and I listened. You've been giving my orders for longer than you think. Give this one.",
			"dead": {"c": "ptolemy", "t": "Think before you answer, {H}. I was there too, and I didn't hear one. I haven't written that down yet."}},
		{"c": "alexander", "t": "Go on. They only ever hear you.", "dead": {"c": "perdiccas", "t": "Well? They're all looking at you. They always are."}}], f)

## what comes of it: a few paragraphs, the last of them about the man himself. k: whose name it was
static func ending(camp: Campaign, k: String) -> Array:
	var f: Dictionary = camp.data.flags
	var dead := not King.lives(camp)
	var most := Rivals.heir(camp) == k
	var out := []
	match k:
		"menon":
			out.append("You shouted your own name. It went down the line from file to file, and for a while nobody at the far end could work out what the noise was. Then they started banging their shields." if most
				else "You shouted your own name. There was a long quiet on that beach. Then an old man from your file at Opis banged his spear on his shield, once, and after a bit somebody else did.")
			out.append("The man who was never on the list at Opis is king of everything from here to the Indus. He's trying to give some of it back. Ptolemy says it's the first time that has come up, and he isn't sure there's a word for it.")
		"perdiccas":
			out.append("You shouted for Perdiccas. He'd had a speech ready for four years and he couldn't remember any of it.")
			out.append("He had the ring made smaller. He's a hard king and he works at it every day until he falls asleep in his chair, and he keeps a man by the door whose whole job is to say how things look from outside." +
				(" He has never mentioned the night you left him under the wall of Rome. He has never sat with his back to you either." if f.get("leftHim") else ""))
		"craterus":
			out.append("You shouted for Craterus, and you couldn't hear the end of it for the cheering. Half the army had thought it was him since Babylon. They'd only been waiting for somebody to say it properly.")
			out.append("He took them home. Ten thousand men went up the beach at Dium and in at their own front doors, and he stood in the road until the last one was in. He's king in Macedon and he'd like people to stop writing to him about Persia.")
		"seleucus":
			out.append("You shouted for Seleucus. He nodded, as if you'd told him the time.")
			out.append("He went east with the elephants, and he has built nine cities and named most of them after his father. The rest of it he runs by letter. The letters are short and everybody does what they say.")
		"ptolemy":
			out.append("You shouted for Ptolemy. He said something that isn't going in the history.")
			out.append("He governs from Egypt, because of the library. There's one more scroll in it than there are in the list, and it's about an hour in Babylon. He has left word that nobody is to unroll it until everyone in it is dead.")
		_:
			out.append("You told them there wasn't a name. It was so quiet that you could hear the ropes on the ships.")
			out.append("They were polite about it for nearly a year. Then Perdiccas marched on Egypt, and after that it went the way it was always going to go. They were fighting over it for forty years. Ptolemy says that's what would have happened if the king had never opened his eyes.")
	out.append(_king(k, dead))
	out.append(_rome(f))
	if f.get("carthSpared"): out.append("Carthage still sends a ship of figs every autumn. Nobody asked it to.")
	elif f.get("carthBurned"): out.append("There's grass on the Byrsa. The shepherds say it's good grass.")
	elif f.get("carthAga"): out.append("Agathocles has had himself painted on every wall in Carthage. In the paintings he's taller.")
	out.append(_you(k, f, dead))
	return out

static func _king(k: String, dead: bool) -> String:
	if dead: return "They threw the king's spear into the sea off the southern rock, as far as anybody could throw it. It was Craterus who threw it. He'd been told to give it to somebody younger."
	return "The king took one ship and went out between the rocks the next morning to see what was on the other side. He asked who wanted to come and they had to turn men away. Before he went he threw his spear at the sunset, and he was annoyed about the distance." if k != NOBODY \
		else "The king took one ship and went out between the rocks the next morning. He didn't look round. Nobody has heard from him, and in every port on that coast there's somebody who says he owes them for a drink."

static func _rome(f: Dictionary) -> String:
	if f.get("lost_rome"): return "Rome never sent anybody to talk. It has put up a small stone outside the Colline Gate with the date on it and the word \"beans\"."
	var n := int(f.get("romeFord", 0)) + int(f.get("romeGate", 0))
	if n >= 5: return "Rome has kept the treaty. It's written on bronze on the Capitol, and people there will tell you it was the king of Macedon who asked for it."
	if n >= 3: return "Rome has left the Samnites alone for thirty years, as it said, and it's counting. Pontius is an old man and he's counting as well."
	return "Rome says it won. It's had it carved on something. They sold the field again in the spring and the price had gone up."

static func _you(k: String, f: Dictionary, dead: bool) -> String:
	if k == "menon": return "You still can't sleep past dawn. Most mornings you go down to the lines and walk along the files, and if there's a file with thirteen men in it you ask who's missing."
	if f.get("lost_rome"): return "You went home to a farm above Pella with a bad knee. In Ptolemy's history the army leaves Rome because the weather turned. You've got a copy. You were there and it was a lovely morning."
	if f.get("haltBoys"): return "You went home to a farm above Pella with a bad knee. A letter came from Rome once, in bad Greek, from somebody who'd had a helmet that didn't fit. He has two boys of his own now."
	if f.get("haltHim"): return "You went home to a farm above Pella with a bad knee. People come up the road to ask if it's true that you told him to his face. You ask them which time."
	return "You went home to a farm above Pella with a bad knee. In Ptolemy's history the army halts outside Rome because the king ordered it%s. You've got a copy. You've never marked the page, though it falls open there." % (" before he died" if dead else "")
