class_name VesuviusTalk
extends RefCounted
## Everything said in and around the battle under Vesuvius (docs/r25-vesuvius.md). ChapterVesuvius and the Vow ask for it here and
## nothing in this file changes a rule.
##
## A line is {c, t, sub}, as in Story, and one that needs the king alive carries "dead". Pass the flags from Story.now(scenario).
##   evening(f)                    the night before: Ptolemy reads out the part about the father
##   intro(f), again(), lost()     before the battle, before another try at it, and over a lost field
##   once(k, f)                    the first time something happens
##   night(f, how), options(alive), after(alive, i, f), log(alive, i)     Decius at the king's table, or what's left of him

# ------------------------------------------------------------------ the evening before

static func evening(f: Dictionary) -> Array:
	var out: Array = [
		{"c": "ptolemy", "t": "The man in front of us is Publius Decius Mus, son of Publius Decius Mus. Twenty years ago the father fought the Latins, more or less where we're sitting. He was losing."},
		{"c": "ptolemy", "t": "So he put his cloak over his head and stood on a spear. A priest told him what to say and he said it. He gave himself to the gods of the dead, and the enemy's legions with him. Then he got on his horse and rode into the Latins by himself."},
		{"c": "menon", "t": "How long did he last?"},
		{"c": "ptolemy", "t": "About as long as it took me to tell you. And after that there wasn't a Roman on the field who'd take a step back."},
		{"c": "alexander", "t": "Read me the words again.", "dead": {"c": "craterus", "t": "And they won?"}},
		{"c": "ptolemy", "t": "\"The legions of the enemy, and myself with them.\" The enemy would be us, Basileus.", "dead": {"c": "ptolemy", "t": "They won. The son's here now, and he has asked for the same priest."}},
		{"c": "alexander", "t": "Then nobody is to touch him. I want him alive, {H}. I've been most of the way to where he's going and there's nothing there to look at.",
			"dead": {"c": "menon", "t": "Then nobody touches him. The king would have wanted a word with him, and so do I."}},
		{"c": "perdiccas", "t": "He'll be riding at us with a sword."},
		{"c": "menon", "t": "So we open the ranks and he rides through. We did it for Gisgo's chariots. He has to stop somewhere, and then it takes three companies to get hold of him."}]
	if f.get("papiriusHeld"): out.append({"c": "papirius", "t": "I never liked it. A battle ought to be won by where people are standing. His horse should ride beside him and keep you off, and if you hadn't got me at this table I'd be writing to tell him so."})
	elif f.get("fabiusJoined"): out.append({"c": "fabius", "t": "I know Decius. He'll have picked a horse he doesn't mind about. Papirius will have written to him, though. If you were thinking of taking the spear he stands on, there'll be twice as many men round it."})
	elif f.get("lost_luceria"): out.append({"c": "scout", "t": "Papirius has lent him his own horsemen. They've been told to ride on both sides of him and not let anybody near."})
	else: out.append({"c": "scout", "t": "They've had a letter from Papirius. His horsemen have been practising all afternoon. They ride on both sides of one man and don't let anybody near him."})
	return Story.heard(out, f)

# ------------------------------------------------------------------ before it

static func intro(f: Dictionary) -> Array:
	var out: Array = [
		{"c": "scout", "t": "There's a spear lying on the grass behind their line, and nobody's picking it up. There's an old man standing next to it with a bowl."},
		{"c": "decius", "sub": "Consul of Rome", "t": "My father did this here. I was a boy, and they wouldn't let me look."},
		{"c": "alexander", "t": "He'll go for whoever he thinks will kill him quickest. That's you or me or whoever hits hardest, {H}. So decide who that is, and tell them to do nothing.",
			"dead": {"c": "ptolemy", "t": "He'll go for whoever he thinks will kill him quickest. So work out who that is, {H}, and tell them to do nothing."}},
		{"c": "menon", "t": "Listen! When he comes at you, open your ranks and let him through! Nobody touches him! I want three companies round him and I want him breathing!"}]
	if f.get("fabiusJoined"): out.append({"c": "fabius", "t": "I'll stay over on the left, if it's all the same to you. His cousin still owes me a horse."})
	elif f.get("papiriusHeld"): out.append({"c": "papirius", "t": "Look at that. His horsemen are out on the wings with nothing to do. I'd have somebody flogged."})
	return Story.heard(out, f)

const AGAIN := [{"c": "ptolemy", "t": "The same spear and the same old man with the bowl. He'll say the words again, {H}, and it won't have got any shorter."},
	{"c": "menon", "t": "Three round him, and nobody strikes him. Let's have it right this time."}]
static func again() -> Array: return AGAIN.duplicate(true)

const LOST := [{"c": "scout", "t": "They aren't cheering. They've stopped where they are and they're all looking at the mountain."},
	{"c": "menon", "t": "Get everybody back to the road."}]
static func lost() -> Array: return LOST.duplicate(true)

static func objective(how := "") -> String:
	match how:
		"riding": return "Get three companies beside Decius and take him alive"
		"dead": return "Decius is dead and they won't run. Cut his army down"
		"taken", "spoiled", "fell": return "Break the Roman army"
	return "Break the Roman army, and take Decius alive"
static func meet() -> String: return "You're standing in my way. Thank you."

# ------------------------------------------------------------------ during it

const ONCE := {
	"vow": [{"c": "decius", "t": "Janus, Jupiter, Father Mars. I give the legions of the enemy, and myself with them, to the Earth and to the gods of the dead."},
		{"c": "scout", "t": "He's got his cloak over his head and he's getting on a horse. He hasn't taken a shield!"}],
	"through": [{"c": "decius", "t": "Fight me! Somebody has to!"},
		{"c": "menon", "t": "He's through! He's behind you! Now get round him, and keep your swords down!"}],
	"last": [{"c": "ptolemy", "t": "He's bleeding badly, {H}. One more of anything and he'll have what he came for."}],
	"taken": [{"c": "decius", "t": "Not like this. It has to be one of you. It's no good like this."},
		{"c": "menon", "t": "Hold his arms. Mind his leg. They can all see him, look, and not one of them knows what to do!"}],
	"theirs": [{"c": "perdiccas", "t": "I've got him. I've got him! Somebody tell the king whose men those are!"},
		{"c": "menon", "t": "He's alive, that's the main thing. Everybody at the line, while they're still staring!"}],
	"dead": [{"c": "scout", "t": "He's down. He's dead. They've all seen it. Listen to that."},
		{"c": "menon", "t": "They won't run now. We'll have to go through every one of them."}],
	"spoiled": [{"c": "scout", "t": "We've got the spear he stood on! The old man's dropped his bowl!"},
		{"c": "ptolemy", "t": "The enemy isn't allowed to have that. It says so in the book. He's a man on a horse again, {H}, and you can treat him like one."}]}
static func once(k: String, f := {}) -> Array: return Story.heard(ONCE[k].duplicate(true), f)

# ------------------------------------------------------------------ after it

const HEAD := ["The body", "The man under the cloak"]
const PROMPT := ["Two Romans have come for Decius with a handcart. They're waiting at the ditch.", "Decius is standing at the end of the table with his cloak still over his head."]

## how: "pulled" off his horse, "sat" down when his army broke with him still riding, or "dead"
static func night(f: Dictionary, how: String) -> Array:
	if how == "dead": return Story.heard([
		{"c": "ptolemy", "t": "Father and son, on the same field. I'll have to write it so that people don't think I've copied it out twice."},
		{"c": "alexander", "t": "Did you see his face, {H}?", "dead": {"c": "craterus", "t": "Did you see his face, lad?"}},
		{"c": "menon", "t": "He looked like somebody who's caught the last boat."},
		{"c": "scout", "t": "There are two of them at the ditch with a handcart. They'd like him back. They've brought a clean cloak."}], f)
	var out: Array = [{"c": "scout", "t": "He won't sit and he won't take his cloak off his head. He says he isn't here."} if how == "pulled" else
		{"c": "scout", "t": "When the rest of them ran he got down and sat on the grass. We walked up to him. He says he isn't here."}]
	out.append_array([
		{"c": "alexander", "t": "I know how that is. Get him a cup of something.", "dead": {"c": "ptolemy", "t": "Our king was the same for a week. Get him a cup of something."}},
		{"c": "decius", "t": "It was done properly. I said all of it. You were meant to kill me."},
		{"c": "alexander", "t": "I was dead for an hour in Babylon. They didn't want me either.", "dead": {"c": "ptolemy", "t": "The king was dead for an hour in Babylon. They didn't want him that time either."}},
		{"c": "decius", "t": "What was it like?"},
		{"c": "alexander", "t": "People talked.", "dead": {"c": "ptolemy", "t": "He said people talked."}},
		{"c": "decius", "t": "I can't go home. A man who's been promised and hasn't gone can't make a clean sacrifice again. There isn't a house in Rome where they'd eat with me."},
		{"c": "pontiff", "sub": "The old man with the bowl", "t": "There's a thing we do for soldiers. You make a figure seven feet tall and put that in the ground instead of him. It's meant for soldiers. I'd say he was one."}])
	return Story.heard(out, f)

static func options(alive: bool) -> Array:
	if not alive: return [["Give them the body", "All Rome will see him brought in. They'll fight harder for it, and they'll remember who sent him."],
		["Bury him here", "Nobody in Rome hears how he died, and Ptolemy leaves it out."]]
	return [["Bury the figure", "By their law he's alive again. He goes home, and he won't fight you any more."],
		["Keep him", "He rides beside you, where the Romans can see him."],
		["Send him home as he is", "By their law he belongs to the dead. Rome will have him walking about in it. Your own men won't like it."]]

static func log(alive: bool, i: int) -> String:
	return (["Beat the legions under Vesuvius and sent Decius home", "Beat the legions under Vesuvius and kept Decius", "Beat the legions under Vesuvius and sent Decius home a dead man"] if alive
		else ["Killed Decius Mus under Vesuvius and gave Rome the body", "Killed Decius Mus under Vesuvius and buried him there"])[i]

static func after(alive: bool, i: int, f: Dictionary) -> Array:
	if f.get("lost_vesuvius"): return []
	if not alive: return Story.heard([
		[{"c": "menon", "t": "Let them have him. And give them something better than a handcart."},
			{"c": "scout", "t": "They took the wagon. One of them asked what your name was."}],
		[{"c": "menon", "t": "Tell them we couldn't find him. Put him up there under the vines, and put a stone on him."},
			{"c": "ptolemy", "t": "I've written that the consul didn't come back. That's true, as far as it goes."}]][i], f)
	return Story.heard([
		[{"c": "menon", "t": "Seven feet. Has anybody got any straw?"},
			{"c": "pontiff", "t": "That will do very well. None of our magistrates may ever stand on this spot, so I'd be glad if you'd put a stone on it."},
			{"c": "decius", "t": "I've got a boy at home. I'd stopped thinking about him this morning. I won't come against you again, Macedonian. I can't answer for the rest."}],
		[{"c": "menon", "t": "He can ride with us. There's room at the front."},
			{"c": "alexander", "t": "Two dead men on horses, side by side. I'd like to see what they make of that on the walls of Rome.", "dead": {"c": "ptolemy", "t": "I'd like to see what they make of him on the walls of Rome."}},
			{"c": "decius", "t": "May I have a different horse? That one knew what I was up to."}],
		[{"c": "menon", "t": "No figure. Put him on the road to Rome as he is."},
			{"c": "pontiff", "t": "They'll have to cross the street when they see him. His own mother will."},
			{"c": "craterus", "t": "He was a brave man, {H}, and you've sent him home to be stared at. I don't care for that, and the lads don't either."}]][i], f)

# ------------------------------------------------------------------ for the tests

static func all(f: Dictionary) -> Array:
	var out := [["evening", evening(f)], ["intro", intro(f)], ["again", again()], ["lost", lost()], ["meet", [{"c": "decius", "t": meet()}]]]
	for k: String in ONCE: out.append(["once " + k, once(k, f)])
	for how: String in ["pulled", "sat", "dead"]: out.append(["night " + how, night(f, how)])
	for i in 3: out.append(["after alive %d" % i, after(true, i, f)])
	for i in 2: out.append(["after dead %d" % i, after(false, i, f)])
	return out
