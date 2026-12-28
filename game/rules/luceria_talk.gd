class_name LuceriaTalk
extends RefCounted
## Everything said in and around Luceria (docs/r24-luceria.md). ChapterLuceria and the Tablet ask for it here and nothing in
## this file changes a rule.
##
## A line is {c, t, sub}, as in Story, and one that needs the king alive carries "dead". Everything handed out has been
## through Story.heard already, so pass the flags from Story.now(scenario). {H} is left for the screens.
##   read(f, r)                    the evening before: a rider is caught with the tablet. r: Tablet.record
##   intro(f, r)                   before the battle
##   once(k, f)                    the first time something happens
##   next(k)                       he has got ready for something else
##   PROMPT, options(), after(i, f), log(i)     Papirius, Fabius and the axe
##   meet(), commit(), again(), lost()

const HOME := 0
const HOLD := 1
const FABIUS := 2

## how each of the four is put on the tablet, and what his men do about it
const WAYS := {
	"side": {"n": "From the side", "short": "side", "d": "Foot who strike from the side or behind", "how": "His spears stand at both ends of the line and face outwards."},
	"shot": {"n": "From a distance", "short": "shot", "d": "Arrows, javelins and stones", "how": "They walk with their shields over their heads, and his horse goes after your shooters."},
	"charge": {"n": "On horseback", "short": "horse", "d": "Horse, elephants and the king's charge", "how": "His spears kneel in front of the line."},
	"front": {"n": "Straight ahead", "short": "front", "d": "Foot who strike from in front", "how": "His spears stand close behind the line and push."}}

## what Tablet.record says when nobody has asked it
const UNREAD := {"n": 0, "side": 0, "shot": 0, "charge": 0, "front": 100, "top": "front", "king": 0}

## what the Forks has left waiting there, for the campaign map
static func news(f: Dictionary) -> String:
	if f.get("lost_forks") and f.get("caudine", {}).get("sat", []).is_empty(): return "Both consuls got back to him over the hills with most of their men."
	if f.get("lost_forks"): return "Both consuls got back to him, and Craterus sent the ones who hadn't after them with their swords."
	if f.get("forksKilled"): return "The men who sat down at Caudium won't be there, and he has been filling their places with boys. The towns have shut their gates to you. Until Rome is beaten nobody will find you new men or sell you supplies."
	if f.get("forksYoke"): return "The Senate threw out the peace. The companies that went under your spear are in his line, and they've sworn not to run from you."
	return "The men you let go at Caudium are there too. They've said they'll stand and watch, as long as nobody strikes them first."

# ------------------------------------------------------------------ the evening before

const WROTE := {
	"side": "They go round. While you're looking at the pikes somebody else is behind you.",
	"shot": "They stand off and shoot. By the time you reach them there's half of you left.",
	"charge": "It's the horse. Everything else they do is to keep you still until the horse gets there.",
	"front": "They walk straight at you and they don't stop. There isn't any more to it than that."}

static func read(f: Dictionary, r: Dictionary) -> Array:
	var out: Array = [
		{"c": "scout", "t": "We caught one of their riders by the river, going like mad. He had this inside his tunic. It's all writing."},
		{"c": "ptolemy", "t": "It's a wax tablet. It's Latin, and very bad handwriting. Turn it to the light. {H}, it's about you."}]
	if int(r.n) > 0:
		out.append({"c": "ptolemy", "t": "He's been asking people who fought us. He has your last %s written down here, with who fell and what killed them. Of every hundred men we've put on the ground, %d went down %s." % [
			"battle" if int(r.n) == 1 else "%s battles" % Company._num(int(r.n)), int(r[r.top]), {"side": "with one of ours beside them or behind them", "shot": "to arrows and javelins", "charge": "under a horse", "front": "facing us"}[r.top]]})
	else:
		out.append({"c": "ptolemy", "t": "He's had somebody lying in the grass counting us. Every company is here, and what it carries. He has drawn a line under one of them."})
	out.append({"c": "ptolemy", "t": "And under that he's put, \"%s\"" % WROTE[r.top]})
	out.append({"c": "menon", "t": "That's right, isn't it? That is what I do."})
	if int(r.king) > 0: out.append({"c": "ptolemy", "t": "There's a line about you as well, Basileus. It says the king rides on turn %d, as a rule." % int(r.king), "dead": {}})
	out.append_array([
		{"c": "alexander", "t": "I've waited eleven years for somebody to do his homework. Darius never did. So he'll be standing ready for that, {H}, and you'll have to show him something else.",
			"dead": {"c": "ptolemy", "t": "The king waited years for somebody to do his homework. So he'll be standing ready for that, {H}, and you'll have to show him something else."}},
		{"c": "menon", "t": "And when he's got used to that?"},
		{"c": "ptolemy", "t": "He'll write it down, I should think. Then I'd go back to the first thing."}])
	return Story.heard(out, f)

# ------------------------------------------------------------------ before it

static func intro(f: Dictionary, _r := {}) -> Array:
	var out: Array = [
		{"c": "scout", "t": "That's Luceria on the hill. The Samnites inside have been eating their mules since the new moon."},
		{"c": "papirius", "sub": "Consul of Rome", "t": "Tell the Greeks I've asked the man who keeps the sacred chickens, and the chickens are eating beautifully. We fight today."},
		{"c": "fabius", "sub": "Master of horse", "t": "I could go now, sir. They're still getting into line."},
		{"c": "papirius", "t": "You'll stand behind the line with the reserve until I send for you, Fabius. We've talked about this."}]
	if f.get("forksFreed") and not f.get("lost_forks"): out.append({"c": "captain", "sub": "Centurion, from the valley at Caudium", "t": "That's the ones who let us go, sir. We said we wouldn't strike first and we won't. You can put us on a charge for it."})
	elif f.get("forksYoke"): out.append({"c": "postumius", "t": "The ones on the left are from the valley, {H}. You'll see they've scratched the crests off their helmets. They won't run from you, so please don't wait for it."})
	elif f.get("forksKilled"): out.append({"c": "papirius", "t": "Half of you have never stood in a line before. That's because of what they did at Caudium. Keep your shield on the man to your left and do what he does."})
	else: out.append({"c": "papirius", "t": "Some of you were in that valley and climbed out of it. Tell the others what it was like while we wait."})
	out.append_array([
		{"c": "alexander", "t": "There's the reserve, behind the middle. He'll send it to whichever end of his line is having the worst of it. I would. So hurt him at one end, {H}, and win it at the other.",
			"dead": {"c": "seleucus", "t": "There's the reserve, behind the middle. He'll send it to whichever end of his line is having the worst of it. So hurt him at one end, {H}, and win it at the other."}},
		{"c": "menon", "t": "Watch his spears, all of you. Where they stand tells you what he's waiting for, so do something else."}])
	return Story.heard(out, f)

const AGAIN := [{"c": "ptolemy", "t": "He'll have written last time down as well, {H}. I'd assume he knows about that."},
	{"c": "menon", "t": "Good. Then I know what he's expecting."}]
static func again() -> Array: return AGAIN.duplicate(true)

const LOST := [{"c": "scout", "t": "Luceria's opened its gates. They're marching the garrison out with nothing on but their shirts."},
	{"c": "papirius", "t": "Under the yoke with them, and make it a low one. And find out what that man over there will do next. I want it on my table by tonight."}]
static func lost() -> Array: return LOST.duplicate(true)

# ------------------------------------------------------------------ while it goes on

const NEXT := {
	"side": [{"c": "papirius", "t": "Spears to the ends! They're coming round!"}],
	"shot": [{"c": "papirius", "t": "Shields up! And ride those shooters down, somebody!"}],
	"charge": [{"c": "papirius", "t": "Spears to the front, and kneel! Here come the horses!"}],
	"front": [{"c": "papirius", "t": "Spears up behind the line, and push!"}]}
static func next(k: String) -> String: return NEXT[k][0].t

const ONCE := {
	"trumpet": [{"c": "scout", "t": "That's a trumpet. Their spears are moving. He's getting ready for something else!"},
		{"c": "menon", "t": "He's getting ready for what we just did. So we'll stop doing it."}],
	"unread": [{"c": "papirius", "t": "I had no note of that. Somebody write it down."}],
	"reserve": [{"c": "fabius", "t": "That's us! At last! Follow me!"},
		{"c": "menon", "t": "There goes his reserve. He hasn't got another one. The other end's on its own now!"}],
	"hunger": [{"c": "scout", "t": "There's a man on the wall at Luceria waving an empty sack at us. They can't hold out another day."}],
	"gates": [{"c": "scout", "t": "The gate's open! That's the garrison coming out! Look at the state of them!"},
		{"c": "menon", "t": "They're behind him! Everybody forward!"}],
	"owed": [{"c": "captain", "sub": "Centurion", "t": "We stood here and did nothing for you! All right, then! Swords out!"}]}
static func once(k: String, f := {}) -> Array: return Story.heard(ONCE[k].duplicate(true), f)

static func objective(hungry := false) -> String: return "Break Papirius' army. Luceria is starving and every turn costs you" if hungry else "Break Papirius' army before Luceria starves"
static func meet() -> String: return "I've read about you. You drop your left shoulder. Come on, then."
static func commit() -> Array: return [{"c": "papirius", "t": "I used to outrun every man in this army. Get out of my way and I'll show you."}]

# ------------------------------------------------------------------ after it

const FOUND := {"c": "scout", "t": "Papirius is alive. He'd got up and walked half a mile before anybody thought to stop him."}

## how the day went for the tablet. n: how often the trumpet blew
static func score(n: int) -> Array:
	if n == 0: return [{"c": "papirius", "t": "I was ready for you from start to finish, and you did it to me anyway. I don't know how I'm to write that down."}]
	if n == 1: return [{"c": "papirius", "t": "I had one good look at you, turned my whole line round, and you went and did the other thing. Who taught you that?"}, {"c": "menon", "t": "You did, about noon."}]
	return [{"c": "papirius", "t": "I turned my army round %s times today. My trumpeter has a split lip and won't speak to me." % Company._num(n)}, {"c": "menon", "t": "You kept getting ready for the thing we'd just stopped doing."}]

const PROMPT := "The lictor is standing behind Fabius with the axe. Papirius is waiting for your answer."

static func night(f: Dictionary) -> Array:
	return Story.heard([
		{"c": "papirius", "t": "I had you nearly right. I'd like to see what I got wrong, if somebody could bring me my tablet."},
		{"c": "ptolemy", "t": "It's very good. I've copied some of it."},
		{"c": "papirius", "t": "That's Quintus Fabius they've got there. He went before I'd sent for him. He did it five years ago too, and won a battle by it. I sent for the axe, and the whole Senate had to come and cry on me before I'd put it away. I'm asking for it again."},
		{"c": "fabius", "t": "I saw a gap, sir."},
		{"c": "papirius", "t": "You always see a gap. An army where every man goes when he likes isn't an army. You're the one who shouts the orders on the other side, they tell me. Do you wait to be told?"},
		{"c": "menon", "t": "Not every time."},
		{"c": "papirius", "t": "And what does your king do with you?", "dead": {"c": "papirius", "t": "And what did your king do about it?"}},
		{"c": "alexander", "t": "I've been wondering when somebody would ask. I give him supper. Go on, {H}. They're your prisoners. What happens to them?",
			"dead": {"c": "menon", "t": "He gave me supper. He never said a word about it, and I'd like to have asked him."}}], f)

static func options() -> Array:
	return [["Send them both home", "Papirius says he'll owe you one day. No money."],
		["Keep Papirius", "Rome has nobody else who has read about you. Fabius goes home. +3,000 drachmae for the consul's baggage."],
		["Ask Fabius to stay", "Papirius goes home with a new tablet. Fabius rides with you, with a company of Equites."]]

static func log(i: int) -> String:
	return ["Beat Papirius Cursor at Luceria and sent him home", "Beat Papirius Cursor at Luceria and kept him", "Beat Papirius Cursor at Luceria and took on his master of horse"][i]

static func after(i: int, f: Dictionary) -> Array:
	if f.get("lost_luceria"): return []
	return Story.heard([
		[{"c": "menon", "t": "Put the axe away and go home, the pair of you."},
			{"c": "papirius", "t": "I don't like owing people. One day, then. You can have one day of mine, and I'd be glad if you'd use it soon."},
			{"c": "fabius", "t": "Can I have my horse back?"},
			{"c": "papirius", "t": "He'll walk."}],
		[{"c": "menon", "t": "He stays here. Fabius can go home and see his father."},
			{"c": "papirius", "t": "I'll need my tablet, a lamp and dinner for three. I eat a good deal."},
			{"c": "ptolemy", "t": "I'll share my table with him. I want to ask how he got the part about the left shoulder."}],
		[{"c": "menon", "t": "I could use a man who sees gaps. You'd have to fight for us, though, and not against Rome. There's a long road after Rome."},
			{"c": "fabius", "t": "He'll have me killed the day I get home. My father can't cry on him twice. All right."},
			{"c": "papirius", "t": "You'll be sorry. He never once closed a gate behind him either. Give me something to write with."}]][i], f)

# ------------------------------------------------------------------ for the tests

static func all(f: Dictionary) -> Array:
	var out := [["found", [FOUND]], ["score 0", score(0)], ["score 1", score(1)], ["score 3", score(3)], ["again", again()], ["lost", lost()], ["night", night(f)], ["commit", commit()], ["meet", [{"c": "papirius", "t": meet()}]]]
	for k: String in Tablet.KINDS:
		for n in [0, 1, 4]: out.append(["read %s %d" % [k, n], read(f, {"n": n, "top": k, "side": 40, "shot": 40, "charge": 40, "front": 40, "king": 4 if n > 1 else 0})])
		out.append(["next " + k, NEXT[k]])
	out.append(["intro", intro(f)])
	for k: String in ONCE: out.append(["once " + k, once(k, f)])
	for i in 3: out.append(["after %d" % i, after(i, f)])
	return out
