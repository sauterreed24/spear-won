class_name CounselTalk
## What the people at your table say (Counsel): each arguing for his own plan, and afterwards. {n} is what the plan is about.

## whose face it is, for those whose portrait goes by another name
const FACE := {"cursor": "papirius", "rullianus": "fabius", "philo": "publilius", "gisco": "gisgo"}
static func face(who: String) -> String: return FACE.get(who, who)

const SAY := {
	"craterus": ["Break {n} and the towns will come to us on their own.", "I'm old and I like things simple. He has an army. I'd like him not to have one.", "My boys have been marching for a month and they've hit nobody. Give them {n}."],
	"perdiccas": ["An army's one man and a lot of people who'd rather be at home. Give me {n}.", "I've read his letters. I'd like to meet {n} while he still thinks he's clever.", "Go for the one with the plume. It worked on Darius, and we never even caught him."],
	"seleucus": ["Take {n} and hold them both. After that he can only feed half of what he's got.", "Look at where his wagons go. They all go through {n}.", "It's slow and nobody will sing about it. {n}, and then we sit there."],
	"ptolemy": ["Everybody's talking about walls. I'd knock. Two towns would open if we asked them properly.", "I've bought cities for less than one siege costs. Give me a week and some silver.", "There are people in these towns who can't stand each other. I've had dinner with most of them."],
	"cursor": ["There's {n}. I'd walk at it until one of us stopped.", "Why are we talking about towns? {n}. That's the war, and you can see it from here.", "I'll want my dinner first. Then {n}."],
	"rullianus": ["I'm told I'm slow. {n}, then, slowly.", "I'd leave their army alone. I'd take {n} and wait for it to get hungry.", "Whoever loses {n} goes home by the winter. Let it be them."],
	"philo": ["I've never lost a man to an open gate. Two towns. I know who to write to.", "Every town has a man in it who's owed money. I find him first.", "You'll have heard how we got Naples. Somebody let us in. It can be done twice."],
	"hanno": ["When the house is on fire nobody talks about anything else. Go to {n}.", "The rest of you can have the island. Put men in front of {n} and he'll give it back.", "He left {n} to come and look for us. I'd go and see how they're doing."],
	"bomilcar": ["Give me {n}. I'll bring ships in and he can stand there and watch.", "Whoever holds {n} decides who eats. I'd like it to be us.", "{n}. I've put in at both of them drunk, so we can find them in the dark."],
	"gisco": ["How much is a siege? I'll tell you what I'd want for two gates, and it's less.", "I don't fight. I've brought whole towns over by buying dinner.", "Let me go and talk to them. The worst of it is you're out some wine."],
	"agathocles": ["Everybody says wait. I say I walk over there and knock {n} down in front of his friends.", "My father made pots. You find where it's thin and you hit it there. {n} is where it's thin.", "Give me a horse and one afternoon with {n}."],
	"heracleides": ["I've lived in a city with an enemy outside it. You can't think about anything else. Go to {n}.", "If we're in front of {n} by the end of the month, the rest of this sorts itself out.", "Everyone he owes money to lives in {n}. Let's go and introduce ourselves."],
	"antandros": ["My brother wants a duel. I'd like us to beat {n} and get some sleep.", "I'm writing all this down. So far it's a lot of walking. There's {n}, if anybody wants a chapter.", "There's {n}, and nobody near enough to help it. There will be next week."]}

const AFTER := {
	"craterus": {"short": "One more day after this. My boys can hear me counting.", "off": "That's how it's done. Somebody find my boys a drink.", "late": "I'm sorry, lad. I thought they'd stand.", "goes": "I've asked twice. The boys and I are going, and you can come if you like.", "falls_in": "About time. Where do you want us?", "his_lost": "They were good boys. That's on me, and a bit of it's on you."},
	"perdiccas": {"short": "Today and tomorrow. I'm not asking for much.", "off": "Tell the king it was my idea. Put it near the top.", "late": "It was a good plan. I'd look at who was carrying it out.", "goes": "You've turned me down twice. I'm going to get {n}.", "falls_in": "You took your time. I suppose you want my horsemen now.", "his_lost": "I had him. I was that close to him."},
	"seleucus": {"short": "I've looked at the road again. We've got until tomorrow.", "off": "Good. Now he'll find out how much bread weighs.", "late": "We ran out of days. I've gone over it, and it was the road.", "goes": "I'll take the road myself, then. Somebody has to.", "falls_in": "Good. I was getting lonely.", "his_lost": "I shouldn't have gone with one company. I knew that when I left."},
	"ptolemy": {"short": "They'll talk until tomorrow. After that they'll have talked to somebody else.", "off": "You see? Nobody had to wash anything.", "late": "They were about to say yes. I'm sure they're still about to."},
	"cursor": {"short": "Tomorrow's the last of it. I've stopped eating.", "off": "There. We walked at them and they stopped.", "late": "They kept moving. I can't break a thing that won't stand.", "goes": "I'm going to find them. Send my food on.", "falls_in": "You'll want us on the right.", "his_lost": "I've lost men before. I've never got used to it."},
	"rullianus": {"short": "Even I think we should hurry.", "off": "Now we wait. I'm good at that.", "late": "I said slowly. I didn't mean that slowly.", "goes": "I'll go and sit on the road. Come when you've finished.", "falls_in": "You're early. That's a joke.", "his_lost": "One company on a road is a present for somebody. I should know that."},
	"philo": {"short": "I promised them an answer by tomorrow.", "off": "Two gates and nobody bled. The senate won't know what to do with that.", "late": "They liked me. They didn't like me in time."},
	"hanno": {"short": "I don't like to push. It's tomorrow or it's never.", "off": "Listen to them in there. That's a lot of people sending messages.", "late": "We should have started sooner. I did say so, at some length.", "goes": "I'm too old to ask a third time. I'm off to look at {n}.", "falls_in": "Oh, there you are. My knees are terrible.", "his_lost": "They put me on a mule and got me out. Nobody got them out."},
	"bomilcar": {"short": "The tide won't wait past tomorrow.", "off": "Both of them. Let's see him get a ship past that.", "late": "The wind was wrong. Write down that the wind was wrong.", "goes": "I can't sit at that table another night. I'm going.", "falls_in": "Good. I'd run out of plan.", "his_lost": "I thought they'd come over to me when they saw us. They didn't."},
	"gisco": {"short": "Tomorrow. After that the price goes up.", "off": "That came to less than I said. I'll keep the difference, if you don't mind.", "late": "Somebody's paying them more than we are. I'd like to know who."},
	"agathocles": {"short": "One day left and I'm still sitting here.", "off": "Did you see his face? I want that on a cup.", "late": "You all walked too slowly. I was ready.", "goes": "I'm going. If I win I'll be unbearable, so come and share it.", "falls_in": "Fine. We'll say we did it together.", "his_lost": "I'll get him next time. I'll get all of them, in the end."},
	"heracleides": {"short": "We've got tomorrow. Please, let's not need it.", "off": "They'll be counting the grain in there tonight.", "late": "We never got near enough to frighten anybody.", "goes": "I'm going to stand in front of {n} until somebody comes out.", "falls_in": "I'm glad to see you. They've started throwing things.", "his_lost": "They came out, all of them at once. I hadn't expected all of them."},
	"antandros": {"short": "I've left a page for tomorrow. Nothing after that.", "off": "That's a whole page. My brother won't like who's in it.", "late": "I'll leave this bit out.", "goes": "If I'm going to write it I ought to have been there. We're off.", "falls_in": "Thank you. I'd written the ending already, and we all died.", "his_lost": "I'll write down their names. It's all I'm good for tonight."}}

## the king has heard them out
const KING := ["They're all right. That's the trouble with them.", "I used to do this by myself. It was quicker.", "Pick one, {H}. I'll back you whichever it is.", "They argued like this at my bedside too."]

static func say(w: War, p: Dictionary) -> String:
	if p.k == "army" and OurMan.held(w): return "They've got %s in with their baggage. Break them and we can walk in and fetch him." % w.battle.hero_name
	var L: Array = SAY[p.who]
	return _in(L[(w.battle.turn + War._i(w.state.capA) + p.who.length()) % L.size()], str(p.n))
static func king(w: War) -> String: return (KING[(War._i(w.state.capA) + Counsel.of(w).done.size()) % KING.size()] as String).format({"H": w.battle.hero_name}) if w.state.pfac == "mac" else ""
static func after(who: String, what: String, n := "") -> String: return _in(AFTER[who].get({"his_off": "off"}.get(what, what), ""), n)

## a name at the head of a sentence, or in the middle of one
static func _in(t: String, n: String) -> String:
	var s := t
	for k: String in [". ", "? "]: s = s.replace(k + "{n}", k + n.left(1).to_upper() + n.substr(1))
	if s.begins_with("{n}"): s = n.left(1).to_upper() + n.substr(1) + s.substr(3)
	return s.replace("{n}", n)
