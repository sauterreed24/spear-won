class_name ForksTalk
extends RefCounted
## Everything said in and around the Caudine Forks (docs/r23-the-forks.md). ChapterForks and the Ring ask for it here and
## nothing in this file changes a rule.
##
## A line is {c, t, sub}, as in Story, and one that needs the king alive carries "dead". Everything handed out has been
## through Story.heard already, so pass the flags from Story.now(scenario). {H} is left for the screens.
##   intro(f)                      before the battle
##   once(k, f, who)               the first time something happens. k is a key of ONCE, who is the consul it happened to
##   stage_words(n)                what a consul's card says when he has been shut in n times
##   objective(out, lose)          the line at the top
##   night(f, names)               Herennius and the wagon. names: the companies that sat down
##   PROMPT, options(), after(i, f, here), log(i)      the choice. here: the consuls who were taken with their men
##   meet(who), commit(who)        a duel, and a consul who comes out himself
##   again(), lost()               the next try, and when too many of them got home

const FREE := 0
const KILL := 1
const YOKE := 2

const NAMES := {"postumius": "Postumius", "veturius": "Veturius"}
const FIRST := {"postumius": "Spurius", "veturius": "Titus"}

static func other(who: String) -> String: return "veturius" if who == "postumius" else "postumius"

# ------------------------------------------------------------------ before it

static func intro(f: Dictionary) -> Array:
	return Story.heard([
		{"c": "pontius", "sub": "Commander of the Samnites", "t": "There's your two Roman armies, having their breakfast. Seven companies for each consul, and six paths they could leave by."},
		{"c": "menon", "t": "What are they doing down there?"},
		{"c": "pontius", "t": "Going to save Luceria. I put ten of my men in sheepskins and had them caught with their goats, in ten different places, and they all said it was under siege. It isn't. I hear they've had a good harvest."},
		{"c": "postumius", "sub": "Consul of Rome", "t": "Two consuls and we both picked the same valley. Put that on the tablet."},
		{"c": "veturius", "sub": "Consul of Rome", "t": "I picked it first, Spurius. Put that on as well."},
		{"c": "alexander", "t": "Six paths, and we've men for about four, so don't try to hold them all. Stand your people up on a ridge, {H}, and he'll see shields and keep away from it. Lay them flat and he'll think it's empty, and he'll walk up it to you.",
			"dead": {"c": "ptolemy", "t": "Six paths, and we've men for about four, so I wouldn't try to hold them all. Stand your people up on a ridge, {H}, and he'll see shields and keep away from it. Lay them flat and he'll think it's empty, and he'll walk up it to you."}},
		{"c": "pontius", "t": "I've got shepherds up there with spare shields. They look like soldiers from the bottom, and they'll run like shepherds if anybody climbs up and has a look. And the pines on each path are sawn nearly through. Pull the ropes and whoever has gone past them can't go back. They'll climb out over the top instead, so have somebody standing there first."},
		{"c": "ptolemy", "t": "Craterus has the wing. He'll go down after anybody he sees limping, so I shouldn't leave him on a path you want kept shut."},
		{"c": "menon", "t": "Right. Don't go down there and start a fight. We want them up here."}], f)

const AGAIN := [{"c": "ptolemy", "t": "The trees only shut the way back, {H}. If nobody is standing at the top they climb out over it and go home."},
	{"c": "menon", "t": "Then somebody's standing there before we pull."}]

static func again() -> Array: return AGAIN.duplicate(true)

const LOST := [{"c": "scout", "t": "That's another company over the top. They're forming up on the road behind us."},
	{"c": "pontius", "t": "There's an army of them outside the valley now, and we're the ones with our backs to it. I'd go."}]

static func lost() -> Array: return LOST.duplicate(true)

# ------------------------------------------------------------------ the first time

## {C} is the consul it happened to, and a line of his has "consul" for a face
const ONCE := {
	"show": [{"c": "scout", "t": "{C} has seen them! He's stopped, he's looking right at us, and he's turning his whole column round!"},
		{"c": "menon", "t": "He goes where there aren't any shields. So let's decide where that is."}],
	"fell": [{"c": "pontius", "t": "There they go! We were nine nights sawing those!"},
		{"c": "menon", "t": "They can't go back, so they'll come up! Stand in the way and let them get tired of it!"}],
	"empty": [{"c": "consul", "t": "They've dropped them on nobody! Get the axes up here, and cheer, will you? I want them to hear it!"},
		{"c": "pontius", "t": "That was a good path."}],
	"laid": [{"c": "scout", "t": "They're putting their shields down! The whole company!"},
		{"c": "menon", "t": "Let them sit! Nobody touches a man who's sitting down!"}],
	"scouts": [{"c": "consul", "t": "That's the last hill I take on trust. Riders first from now on, and nobody moves until they've come back."},
		{"c": "menon", "t": "He's sending somebody up to look. If you're lying next to the path he'll tread on you. Get further back."}],
	"backs": [{"c": "consul", "t": "I don't believe in an empty hill any more, and I don't believe in a full one. When I see one of them run I'll go there."},
		{"c": "alexander", "t": "He wants to see our backs, {H}. It can't be acting, he'd know. Somebody has to go up there and lose a fight.",
			"dead": {"c": "ptolemy", "t": "He wants to see our backs, {H}, and I don't think acting will do it. Somebody has to go up there and lose a fight."}}],
	"found": [{"c": "consul", "t": "Shepherds! I've been marching round this valley all day to keep away from shepherds!"},
		{"c": "pontius", "t": "They've run. I told them to. They can't show themselves on that hill again, he knows what they are."}],
	"out": [{"c": "scout", "t": "There's a company of them out over the top! They're on the road to Luceria!"},
		{"c": "pontius", "t": "Then we'll meet them at Luceria. Don't let many do that."}],
	"out_near": [{"c": "scout", "t": "That's another one gone! One more and there'll be enough of them out there to come back for the rest!"},
		{"c": "menon", "t": "Nobody else gets over the top! I don't care who has to stand in it!"}],
	"hunger": [{"c": "scout", "t": "They've had nothing since breakfast. There's a man down by the stream eating a turnip and six of them watching him."},
		{"c": "consul", "t": "Share out what there is. Officers last."}],
	"craterus": [{"c": "craterus", "t": "That one's limping, lads! Down we go!"},
		{"c": "menon", "t": "Craterus! Somebody has to stand on that path!"}],
	"sit": [{"c": "scout", "t": "They're sitting down. It started by the stream and it's gone right across the valley."},
		{"c": "consul", "t": "That's enough. Sit down, all of you. It's my order, so I'll answer for it."},
		{"c": "menon", "t": "Put your spears up! It's over! Nobody goes near them!"}]}

static func once(k: String, f := {}, who := "postumius") -> Array:
	var out: Array = ONCE[k].duplicate(true)
	for l: Dictionary in out:
		if l.c == "consul": l.c = who
		l.t = str(l.t).replace("{C}", NAMES.get(who, "The consul"))
	return Story.heard(out, f)

const STAGES := ["He goes where he sees the fewest shields", "He sends riders up first. They'll see anyone lying beside the path", "He only goes where he sees your men beaten and running"]
static func stage_words(n: int) -> String: return STAGES[clampi(n, 0, STAGES.size() - 1)]

static func objective(out := 0, lose := 5) -> String:
	if out <= 0: return "Shut the Romans in until they give up. If %d companies get out, it's lost" % lose
	if out >= lose - 1: return "Shut the Romans in until they give up. %d of %d are out. One more loses it" % [out, lose]
	return "Shut the Romans in until they give up. %d of %d are out" % [out, lose]

static func meet(who: String) -> String: return Duel.MEET.get(who, "") if who != "postumius" else "I've had a bad morning and you're the first thing in it I can reach. Draw your sword."

static func commit(who: String) -> Array:
	return [{"c": who, "t": "Nobody else has got through. Give me the front rank, I'll go up myself." if who == "postumius" else "I'm too old to climb hills behind other people. Move over, I'll go first."}]

# ------------------------------------------------------------------ that night

const PROMPT := "They're sitting in the grass by the stream. Their officers have stood up to hear it."

## "the Hastati, the Triarii and two companies of Principes". A long list is cut short
static func listed(names: Array) -> String:
	var n := {}
	for x: Variant in names: n[str(x)] = int(n.get(str(x), 0)) + 1
	var out := []
	var left := names.size()
	for x: String in n:
		if out.size() == 5: break
		var plain := x.trim_prefix("The ").trim_prefix("the ")
		out.append(x if ". " in x else "the " + plain if n[x] == 1 else "%s companies of %s" % [Company._num(n[x]), plain])
		left -= int(n[x])
	if left > 0: out.append("%s more" % Company._num(left))
	if out.is_empty(): return ""
	var s: String = out[0] if out.size() == 1 else ", ".join(out.slice(0, -1)) + " and " + out[-1]
	return s[0].to_upper() + s.substr(1)

static func night(f: Dictionary, names := []) -> Array:
	var who := listed(names)
	return Story.heard([
		{"c": "scout", "t": ("%s. That's who's sitting down there. " % who if who != "" else "") + "They've piled their shields by the stream and they want to know if they can light fires."},
		{"c": "pontius", "t": "I sent the wagon so you'd tell me how to win, Father. I've been winning since breakfast."},
		{"c": "herennius", "sub": "Father of Gavius Pontius", "t": "You asked what to do with them. Let them go, with their swords. Or kill every one. My son wants a third way and I haven't got one."},
		{"c": "menon", "t": "Those are opposite things."},
		{"c": "herennius", "t": "They both work. Let them go, and nobody laughs at them, and you may have Rome for a friend as long as these boys live. Kill them, and it'll be that long before Rome has another army to send."},
		{"c": "pontius", "t": "I say there's a middle. We keep their arms, we send them home under a yoke of spears, and the consuls swear to a peace."},
		{"c": "herennius", "t": "Then you've made a fool of every man down there and left him alive. That won't get you a friend and it won't get rid of an enemy. I'm past eighty, Gavius. I never met anybody who forgot who laughed at him."},
		{"c": "alexander", "t": "I like the yoke. Their arms, six hundred hostages and a peace with Rome, and I'm in bed by midnight. But you're the one who'll be shouting it, {H}. Which is it?",
			"dead": {"c": "perdiccas", "t": "The yoke. Their arms, six hundred hostages and a peace with Rome. He'd have taken it, and I say we take it. But they'll do what you shout, {H}, so you'd better tell us. Which is it?"}}], f)

static func options() -> Array:
	return [["Free them, with their swords", "You get no money and Pontius takes his men home, but these companies will only stand and watch at Luceria until somebody strikes them."],
		["Kill them", "None of them will be at Luceria, and until Rome is beaten no town in Italy will mend your gear or sell to you."],
		["Send them under the yoke", "8,000 drachmae in arms, 600 hostages, a sworn peace, and Pontius stays. They go home alive and shamed."]]

static func log(i: int) -> String:
	return ["Caught two Roman armies at the Caudine Forks and let them go with their swords", "Caught two Roman armies at the Caudine Forks and killed them",
		"Sent two Roman armies under the yoke at the Caudine Forks. Rome threw out the peace"][i]

## what comes of it. here: which consuls were taken. One who got out over the top has nothing to say, and if neither of them is
## here a tribune swears for Rome. [] when the field was lost and a marshal settled it (Retreat._told)
static func after(i: int, f: Dictionary, here := ["postumius", "veturius"]) -> Array:
	if f.get("lost_forks"): return []
	var both: bool = "postumius" in here and "veturius" in here
	var one := "postumius" if "postumius" in here else "veturius" if "veturius" in here else "captain"
	var lines: Array = [_freed(one, both), _killed(one, both), _yoked(one, both)][i]
	if one == "captain": for l: Dictionary in lines: if l.c == "captain" and not l.has("sub"): l.sub = "Tribune of the legions"; break
	return Story.heard(lines, f)

static func _freed(one: String, both: bool) -> Array:
	return [
		{"c": "menon", "t": "Find your swords! You're going home!"},
		{"c": "veturius" if both else one, "t": "What does he want for it?", "dead": {"c": "veturius" if both else one, "t": "What do you want for it?"}},
		{"c": "menon", "t": "Nothing. I asked him twice.", "dead": {"c": "menon", "t": "Nothing. We've been over it twice."}},
		{"c": "alexander", "t": "I beat Porus on the Hydaspes and gave him his kingdom back, with some more on the end of it. He's never sent me a rude letter. Tell them I liked the way they climbed.",
			"dead": {"c": "ptolemy", "t": "He beat Porus on the Hydaspes and gave him his kingdom back, with some more on the end of it. Porus never sent him so much as a rude letter."}},
		{"c": one, "t": "I'd sooner you had asked for something. I've got to stand up in the Senate and explain this."},
		{"c": "pontius", "t": "I've fought them for six years, and tonight I watched them walk out of my valley with their swords on. My father says you're right. I'm taking my men home before I say something."}]

static func _killed(one: String, both: bool) -> Array:
	var out := [{"c": one, "t": "There are boys of seventeen down there. Take the two of us and let them go." if both else "There are boys of seventeen down there. Take me and let them go."}]
	if both: out.append({"c": "veturius", "t": "He won't, Spurius. The consuls go first, then. That's one thing we've agreed on today."})
	out.append_array([
		{"c": "alexander", "t": "I stayed and watched at Tyre, and I'll stay for this. You'll have to shout it, {H}. I'm sorry about that.",
			"dead": {"c": "perdiccas", "t": "He stayed and watched at Tyre, so we'll all stay and watch. You'll have to shout it, {H}. Nobody else here can."}},
		{"c": "ptolemy", "t": "It took until noon. I've put down how many."},
		{"c": "menon", "t": "I was in the ranks at Opis when they came along picking men out. I kept thinking about that while they were counting."},
		{"c": "scout", "t": "Capua has shut its gates, and Neapolis did it after them. We asked for bread and a woman on the wall told us to eat grass."}])
	return out

static func _yoked(one: String, both: bool) -> Array:
	return [
		{"c": "menon", "t": "Shields on the pile! Under the spear, one at a time, and mind your heads!"},
		{"c": one, "t": "Consuls first. Take your helmet off, Titus." if both else "I'll go first. They ought to see me do it."},
		{"c": "ptolemy", "t": "I last saw men go by one at a time like that in Babylon, past the king's bed. They looked at him. This lot all looked at you, {H}."},
		{"c": "alexander", "t": "A peace with Rome, and I hardly had to get on a horse.", "dead": {"c": "perdiccas", "t": "A peace with Rome, and it took one morning. Write that down, Ptolemy, and write down who said so."}},
		{"c": "scout", "t": "That was nine days ago. There's a Roman herald at the gate tonight with %s on a rope. He's got no clothes on." % (NAMES[one] if one != "captain" else "that tribune who swore the oath")},
		{"c": one, "t": "The Senate says the peace was my word and not Rome's, so here I am. You can have me. The herald tied this loose to be polite and I made him do it again."},
		{"c": "ptolemy", "t": "And then he kneed the herald in the leg. He belongs to the Samnites now, he says, so that's a Samnite hitting a Roman envoy, and Rome has a war again. I had to ask him to go through it twice."},
		{"c": "pontius", "t": "If they don't want the peace they can put the army back in the valley. All of it, hungry, the way it was. I'm not taking one man for that. Untie him."},
		{"c": "alexander", "t": "He gave his word, and when it was no good he walked here with nothing on and said so. Somebody give him a cloak. Mine will do.",
			"dead": {"c": "craterus", "t": "He gave his word, and when it was no good he walked all this way with nothing on to say so. Here, lad, have my cloak."}},
		{"c": one, "t": "Thank you. The ones you sent under the spear are at Luceria, with new swords. They say they'd know your voice anywhere, {H}. They won't run from it. I thought you ought to hear that from me."}]

# ------------------------------------------------------------------ for the tests

## every scene there is, [[where, lines]], for the flags given
static func all(f: Dictionary) -> Array:
	var out := [["intro", intro(f)], ["again", again()], ["lost", lost()], ["night", night(f, ["The Hastati", "Principes", "Principes", "The Triarii of Capua"])], ["night, no names", night(f)]]
	for who: String in NAMES:
		for k: String in ONCE: out.append(["once %s, %s" % [k, who], once(k, f, who)])
		out.append(["commit " + who, commit(who)])
		out.append(["meet " + who, [{"c": who, "t": meet(who)}]])
	for i in 3: for here: Array in [["postumius", "veturius"], ["postumius"], ["veturius"], []]: out.append(["after %d %s" % [i, here], after(i, f, here)])
	return out
