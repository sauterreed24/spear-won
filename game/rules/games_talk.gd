class_name GamesTalk
extends RefCounted
## Everything said about the Funeral Games (docs/r22-the-funeral-games.md): the marshals on the wing, the favours and the
## secrets, the king's judgement, the enemy captains who come back, and the retreat. Nothing here changes a rule.
##
## A line is {c: whose face, t: words, sub: a title}, as in Story, and one of the king's carries "dead" as well (Story.heard).
##   line(camp, moment, who, args)   one marshal's line: the moments are the keys of MEN[who]
##   lines(camp, moment, who, args)  the ones that are a whole talk: secret, opis, opis_call
##   say(b, who, moment)             the same, over the head of one of his companies on the field (event "word")
##   opening(sc), evening(camp)      what Tale adds before a battle and in camp (nobody else has to call them)
##   ask(camp)                       the man who calls your half bone tonight
##   judgement(camp, b, page), shouted(camp, b, page, k)      either side of the page, from Rivals.settle and Rivals.judge
##   captain(camp, m, moment)        an enemy captain: m is his record, moment meet, back, away or taken
##   sounded, price, rear, credit, kneel           the retreat (how the army got past the field is in Retreat._told)
##   told(camp)                      which locked pages of the Library are open
##
## Which of a man's lines comes up goes by the campaign, the chapter and how often this battle has been lost, so a marshal
## says something else the next time he has the wing and the next campaign starts somewhere else on the list.
## Fills: {H} Menon (the screens do that one), {W} the marshal, {R} the reason, {n} a number, {G} a general or captain.

const TITLES := {"perdiccas": "Commander of the Companion horse", "craterus": "Who brought the veterans back", "seleucus": "Commander of the royal hypaspists", "ptolemy": "Bodyguard of the King"}

## for the top of a marshal's card
const ABOUT := {
	"perdiccas": "Had the king's ring on for an hour in Babylon. He'd like somebody to tell him he was right.",
	"craterus": "Was in Cilicia with ten thousand old soldiers when the king was taken for dead. He wants to take them home.",
	"seleucus": "Drilled the hypaspists, your file with them. He'd like you back in it.",
	"ptolemy": "Is writing it all down. He'd like his to be the only copy."}

# ------------------------------------------------------------------ the marshals
# wing: the battle opens. came: Ptolemy arrives. saved, robbed, borrowed, ran (one of his companies), left (both, and you
# weren't there: said afterwards). asks: he calls your debt. agreed, refused. loose: you broke your word to Seleucus.
# gives: you call his. shouted: he earned it and you said so. gift: you earned it and shouted him. passed: he earned it and you
# shouted yourself. fair: you earned it and said so. paid: you shouted Ptolemy because you'd promised to, and sold: from the
# man who earned it that day. minds: passed over at Carthage. broke: you'd promised him the shout and gave it to somebody else. secret, kept, told. rear: he holds it for
# you. credit: he got the army away

const MEN := {
	"perdiccas": {
		"wing": ["I've got the wing today. I'm going straight at them, so don't wait for me and don't get in front.",
			"My horses are saddled. The men in the ranks still ask each other about that ring. By tonight I'd like them talking about something else.",
			"I'm on your flank, file leader. Keep up or stay clear. I don't mind which."],
		"saved": ["I had one of them on my shield and no way back, and then he wasn't there. That was you, was it?",
			"Fine. You got me out. You needn't bring it up at supper.",
			"Nobody asked you to come over. I'm glad you did, and that's the only time I'll say so."],
		"robbed": ["That was mine! I'd done everything but bury them!",
			"My men bled for that one, and yours walked up and took the shields!",
			"I know what you did there, {H}. So does every man I've got left."],
		"borrowed": ["Take them, then. If you break them I want to hear it from you and not from a clerk.",
			"You want my Companions? They've never taken orders from a man on foot. Be polite.",
			"Have them. I'll stand here and be looked at."],
		"ran": ["Half of mine are gone. You were near enough to see it.",
			"Those were men from Orestis! I know their mothers!",
			"Let them run. They'll come back to me when they've stopped being sick."],
		"left": ["I looked round for you twice today. I know exactly where you were standing.",
			"Both my companies, and you watched. I might have done it to you. I'd have been ashamed, though.",
			"You let them cut me to pieces so your count would look better. I've got sixty men to burn tonight. Come and help carry."],
		"asks": ["You've got half a bone of mine, and here's what I want for it. Tomorrow I throw the spear, as far as it'll go, and everybody sees me do it.",
			"I've ridden behind that spear for twelve years and never had it in my hand. Tomorrow I throw it, and we're square.",
			"Call the debt paid. I throw, and you run after it. It'll go a long way out, so bring everyone."],
		"agreed": ["Good. Stand well back.",
			"Good. I've been practising where nobody could see me.",
			"That's settled, then. I didn't think you would."],
		"refused": ["You broke a bone with me and now you won't pay on it. All right. I've told the men.",
			"No? Then I've no reason to keep it to myself. They'll have it from my grooms by tonight.",
			"I took a ring off a dead man, and even I pay what I owe."],
		"gives": ["Hit them again! Go on, they haven't got their breath!",
			"You've called it, so you get it. Once more, straight at them!",
			"My trumpeter's blowing for your men. He says yours don't know the call."],
		"shouted": ["They shouted it. Did you hear? The ones at the back as well.",
			"You told them the truth. I'd come ready to argue.",
			"That's the first time they've called my name since Babylon and not wanted my head."],
		"gift": ["That was yours and you gave it to me. What do you want for it?",
			"I didn't earn that. I'm keeping it, mind.",
			"Why would you do that? I was all ready to be angry."],
		"passed": ["I broke more than you did, and you stood up there and shouted your own name. I was right beside you.",
			"So that's how you're going to do it. I owned up to the ring, at least.",
			"The men looked at me when you said it. Some of them laughed."],
		"sold": ["I broke more of them than anybody, and you shouted Ptolemy! He's never been in front of anything in his life!",
			"Ptolemy? What did he give you? I'd have given you more."],
		"broke": ["You gave me your word! You looked me in the eye and gave me your word!",
			"I'd told the men what you were going to shout. I'd told all of them.",
			"So that's what a promise from you is worth. I've had better ones from Persians."],
		"fair": ["Yours. I counted too.",
			"You had more room over there than I did. Never mind. It's yours.",
			"You earned it. Stop looking at me."],
		"minds": ["You had the pick of us for Carthage and you didn't pick me. I hope he's worth it.",
			"I've been first through every gate since Halicarnassus. Today I'm to mind the baggage, am I?",
			"You've got reasons, I expect. I don't want to hear them. You'll pay me for it."],
		"kept": ["You haven't told anyone. I'd be dead by now if you had. That's worth half a bone to me."],
		"told": ["You went to him with it. He's had the wreath off me and he read me my own letter. Don't come to me for anything again, {H}. Not if you're drowning."],
		"rear": ["Go. I'll hold them here. When they ask who got you out, you tell them.",
			"Take the army and go. I'm staying, and I want every man to know I did it.",
			"I'll have the rear. Somebody has to, and I've the best horses."],
		"credit": ["I got them away. You lost it and I got them away, and I want that shouted in that order.",
			"They're all asking who held the road. I've told them. I didn't have to dress it up.",
			"Give me the wreath. I've earned it, and I had to watch you lose a battle to do it."]},
	"craterus": {
		"wing": ["My lads are fifty and over. We'll stand here till it's worth moving, and then we'll finish whatever you've started.",
			"I've got the wing. Don't fret if we look asleep. Hurt them a bit and send them our way.",
			"Morning, lad. We've had our bread and we're in no hurry. You lot go first."],
		"saved": ["That was well done, lad! There's sixty men eating tonight because of it!",
			"You came back for us. My old ones won't forget a thing like that, and nor will I.",
			"I thought we'd had it. Thank you. I'm not too proud to say so."],
		"robbed": ["Oi! We'd knocked them flat, and you came along and picked them up!",
			"That was ours, lad, and you know it was!",
			"My front file did all the work on that one. Three of them are dead of it, and your lads have got the shields."],
		"borrowed": ["Take them, then. Walk them, don't run them. Half of them have bad knees.",
			"They're yours. They'll do what you say if you say it once.",
			"All right. I want them back, mind, and I'll be counting."],
		"ran": ["That's my old file running. I never saw them do that before.",
			"They walked back from Cilicia for this! Somebody get round them!",
			"Let them go. They've done thirty years."],
		"left": ["You left us to it, lad. I'd have expected that of Perdiccas.",
			"I buried forty men tonight that I'd known since Pella. You were just over the rise.",
			"We shouted for you. I'm going to say you didn't hear."],
		"asks": ["I'm calling in that half bone. Lend me your oldest hands tomorrow, the ones with most fights behind them. What they break is mine.",
			"I want steady men tomorrow and you've got the best of them. Give me the company that's seen most. I'll bring them home again.",
			"Your old soldiers would sooner fight under me. I asked them. Let them do it for a day and we're even."],
		"agreed": ["Good lad. I'll see they're fed.",
			"That's handsome of you. Tell them to bring their own blankets.",
			"Right you are. I'll look after them as if they were mine."],
		"refused": ["No? I'd told the men you were good for it. Now I'll have to tell them something else.",
			"I've broken bones with grooms who paid up quicker.",
			"Then it's no, and I won't ask twice. The lads heard you, mind. These tents are thin."],
		"gives": ["I've put some of mine in behind them. They're not going anywhere this turn.",
			"Stand there, lads! Look at me! If you run I'll have to run after you, and I'm fifty!",
			"I've told your boys what I tell mine. It hurts more in the back."],
		"shouted": ["They shouted it! Did you see old Theodoros? He was crying.",
			"That'll be round all the tents by dark. Thank you, lad.",
			"It's a daft thing to be pleased about at my age. I'm pleased, though."],
		"gift": ["That was yours. I can count, you know. What are you after?",
			"You'd no need to do that, lad.",
			"The old ones think I did it. I'll have to tell them. After supper."],
		"passed": ["My men broke their backs out there and you shouted your own name. I'll say nothing about it. They won't be so quiet.",
			"I've known kings do that. I'd thought better of you, lad.",
			"You took it for yourself, then. I've eleven dead, and I've to go and tell their friends whose day it was."],
		"sold": ["My old lads won that, and you looked straight at me and shouted for Ptolemy.",
			"What does Ptolemy want with it? He'll only write it down. My men would have sung about it."],
		"broke": ["You promised me that, lad. I'd have let you off if you'd asked.",
			"I told the old ones you'd given your word. They'd taken their caps off ready.",
			"Your word's your word, I always thought. I'm too old to start thinking something else."],
		"fair": ["Yours, and no argument. That was good work.",
			"You earned that one. I was watching.",
			"I'm not sore about it. You broke more of them than I did."],
		"minds": ["You had the pick of us and you left my old lads in camp. They'd got their boots on.",
			"So it's not to be us today. They walked all this way to see Carthage, you know.",
			"You might have asked me first, lad. I'd have said it was all right. It isn't, but I'd have said it."],
		"kept": ["You've said nothing. I've been listening out for it. I'll remember that, lad."],
		"told": ["You told him I'd talked. He took it badly, and he was right to. We'll have no more favours, you and me."],
		"rear": ["Off you go. We're too old to run anyway.",
			"My lads'll have the rear. We've done it before, in worse places, for worse officers.",
			"Go on, lad. Don't stand about being sorry. Get them moving."],
		"credit": ["We got them away. I lost some good old men doing it, and I'd like their names said before mine.",
			"Everybody's out who's coming out. I'll take the wreath. The lads want to hang it on the mule.",
			"You'll win the next one. This one was ours, such as it was."]},
	"seleucus": {
		"wing": ["My elephants go forward when you've a company beside them and not before. An elephant on its own is a very large target.",
			"Keep somebody close to my elephants, file leader. They won't walk without company and I won't make them.",
			"I drilled half your men. If there's a gap in that line I'll see it before they do."],
		"saved": ["Good. That was done the way it's taught.",
			"I had nobody left to send, and you came without being sent for. I've noted it.",
			"My second rank was gone. You came in on the right side of them, and in time."],
		"robbed": ["That was my kill, file leader! My men had it on its knees!",
			"You stepped out of your place to take that. I've had men flogged for it.",
			"I'd paid for that one with two drivers. We'll talk about it afterwards."],
		"borrowed": ["One turn. They know the drill. Do you?",
			"You have my men for the turn. Don't teach them anything.",
			"Take them. She turns left better than she turns right."],
		"ran": ["They ran. I saw which man went first.",
			"That was a front rank I trained myself. It took me two years.",
			"They've broken. Keep your own people closed up, or it'll spread."],
		"left": ["I asked for one company beside my elephants. You had plenty, and I got none.",
			"I stood there until there was nobody left to stand with. I've put it in the day's report.",
			"I've seen a man lose his place in the file for doing that to his neighbour. I was the one who took it off him."],
		"asks": ["I'm calling the half bone in. I'll name one of your companies, and it stays beside my elephants until the fifth turn, whatever else goes on.",
			"An elephant with nobody beside it dies of small cuts. Lend me a company to walk with mine. I'll say which.",
			"I want one of yours next to my elephants, close in, until the fifth turn. It's dull work. That's why I'm using a favour on it."],
		"agreed": ["Good. I'll show them where to stand.",
			"Good. Then that's off the list.",
			"Right. Tell them to keep away from the back feet."],
		"refused": ["Then the army marches knowing you don't pay. It'll be read out with the orders.",
			"I see. I'd put you down as reliable. I'll change it.",
			"Very well. I won't shout about it. But I'll be asked, and I don't lie on parade."],
		"loose": ["Where's my company? You gave me your word last night!",
			"They were to stay by the elephants! I can see their backs from here!",
			"That's a promise broken in front of two armies, file leader!"],
		"gives": ["Step back there, you're relieved! My men have the place!",
			"Open the ranks! Let them through! Now close up!",
			"Your men can go and sit down. Mine haven't done anything yet today."],
		"shouted": ["They shouted it in step. I'd like to think that was me.",
			"Thank you, file leader. It was accurate.",
			"I've waited a long time to hear that from the back ranks."],
		"gift": ["That isn't what the count said. I saw the count.",
			"You reported it wrongly, and in my favour. I'm not sure what I'm supposed to do about that.",
			"A present. I'd have preferred a written order, but thank you."],
		"passed": ["The count said my name and you said yours. I taught you to report better than that.",
			"I've struck men off for a false report. They were better soldiers than you, some of them.",
			"The ranks heard you. They can count as well, you know. I taught them that too."],
		"sold": ["The count said Seleucus and you reported Ptolemy. I've broken file leaders for less.",
			"Ptolemy had no men in the line today. I looked for them. You shouted him anyway."],
		"broke": ["You gave your word and you've broken it on parade. I heard you. The rear rank heard you.",
			"That was an undertaking, file leader. I'd written it down as done.",
			"I've known you since you couldn't keep step. I never knew you to lie."],
		"fair": ["Correct. You broke more of them.",
			"That's a fair report. I'd have made the same one.",
			"You kept your files closed and I didn't. It was yours."],
		"minds": ["I trained the men who are going over that wall, and I'm to watch them do it. I see.",
			"You passed me over. It's your right. I've written down the date.",
			"I'd have had us inside by noon. You can tell me how he gets on."],
		"kept": ["You haven't reported it. You ought to have. I'm obliged to you."],
		"told": ["You reported me. It was the correct thing to do, and I'll never forgive you for it."],
		"rear": ["We'll hold here in four ranks. Take the rest away in good order, and I mean order.",
			"Go. My men have been trained to walk backwards. It takes a year, and nobody ever thanks you for it.",
			"I'll have the rear. The elephants can block the road. They're good at that."],
		"credit": ["The army is away, less the men I've listed. The wreath comes to me, I believe.",
			"The retreat was in good order. I can't speak for the battle.",
			"The army's whole, or near it. Please have that shouted with my name."]},
	"ptolemy": {
		"wing": ["I'll be along on the third turn, by the flag. Keep them facing you until then.",
			"You see the flag? That's where I'll be, in a while. Do hold them somewhere I can find their backs.",
			"I could come earlier, but then they'd see me."],
		"came": ["Good morning. I see you've started.",
			"Sorry to be late. They've left their backs to me, which was kind.",
			"I'm here. I'll be writing that I was here from the beginning."],
		"saved": ["That was timely. I shall write that I had it in hand.",
			"I'd started wondering who would finish the book. Thank you.",
			"My horse is dead and I've lost a boot. Otherwise I've no complaints."],
		"robbed": ["Oh, had I only been turning them round for you? How generous of me.",
			"Interesting. The way I'll tell it, they fall over before you get there.",
			"That one was mine. I don't shout about these things. I make a note."],
		"borrowed": ["By all means. They run away very well, if you should need that.",
			"Do put them behind somebody. They sulk if they're in front.",
			"They're yours. Try to bring back the horses, at least."],
		"ran": ["There go the light horse. They were always going to be quicker than the rest of us.",
			"I promised those men's fathers I'd be careful with them.",
			"I seem to be running out of wing."],
		"left": ["I looked about for you near the end, you know. You were very well placed to see it.",
			"Both of my companies. I've half a page on today already, and you're most of it.",
			"I won't make a scene. They were cut to pieces and you were three hundred paces off. I had it measured."],
		"asks": ["About that half bone. I'd like my name shouted tomorrow, if it's won. It doesn't matter who wins it. I'm not proud.",
			"I need a victory for the fourth book and I'm short of one. Shout my name tomorrow and we'll call it settled.",
			"Nobody will see the count in three hundred years. They'll read me. So tomorrow you shout Ptolemy, whatever happens, and we're even."],
		"agreed": ["Good. I'll be modest about it.",
			"Excellent. I wrote the page this afternoon, to save time.",
			"Then that's done. Do try to sound surprised."],
		"refused": ["No? I'll have to write that down as well.",
			"That's a pity. You'd be surprised how fast a thing like that gets about. I'm starting now.",
			"As you like. I've only mentioned it to one or two people. Twenty, perhaps."],
		"gives": ["I've had a man in his baggage since the spring. This is what he's up to.",
			"I know what he's planning. I bought it last night, and it was cheap.",
			"Watch him now. I'm told it goes like this."],
		"shouted": ["How nice. I'll quote that exactly.",
			"They got the name right. Some of them even cheered.",
			"Thank you. It's true, too, which will make a change for me to write."],
		"gift": ["That's not what happened. I'm the last man to object.",
			"You won that and gave it away. I'd like to know what it's going to cost me.",
			"I'll copy it down just as you shouted it. Nobody need know but the two of us."],
		"passed": ["Did you? I must have been at some other battle.",
			"I have the count here in my own hand. I think I'll keep it.",
			"I see. You'll find I remember it the other way round."],
		"paid": ["Very nicely done. You even sounded surprised.",
			"We're even, then. I'd half expected you to forget.",
			"Thank you. I'd written it down already, so it's as well you did."],
		"broke": ["That isn't what we agreed. I'd already written the page.",
			"I see. You gave me your word, and I believed it. I'll be more careful with both of us.",
			"Do you know, I'd practised looking modest. I must have looked very foolish."],
		"fair": ["Quite right. I arrived a little late for that one.",
			"Yours. I'll put it in, somewhere near the end.",
			"I make it the same. It's annoying when that happens."],
		"minds": ["I'd rather hoped to be there. I'll have to ask people what it was like.",
			"So somebody else has the wing at Carthage. That chapter will be short.",
			"You've passed me over. I expect you thought I wouldn't mind. I've put it in the book."],
		"kept": ["Nobody's said a word to me about collars. I'm obliged to you."],
		"told": ["He had me read my page aloud at supper, and then he told them what you'd told him. I shan't be doing you any more favours, {H}. You're still in the book, though."],
		"rear": ["I'll stay behind with the horses. If I'm not back by dark, the book's under my bed.",
			"Do go. I retreat very well. I've had it described as the best thing I do.",
			"Leave me the light horse and the bridge. I'll be along."],
		"credit": ["We withdrew to better ground. That's how it will read, and that I arranged it.",
			"The army's safe and I'm to be thanked for it. I'd almost sooner have won.",
			"I'll take the wreath. You may have the page about the battle, if you like. I was going to burn it."]}}

## what a man says as the armies draw up when the place means something to him, in place of his "wing"
const WING_AT := {
	"forks": {"craterus": ["My old lads asked me what's over those hills. I said Apulia, then the sea, then Epirus, and then home. They'd like to get on with it, so tell me which path is ours.",
		"We've been lying in the wet up here since before it was light. If one of them comes past us limping we're going down after him, lad. I'm telling you now.",
		"I know, I know. Stay on the path. You try telling that to men who've been running after people for thirty years."]},
	"luceria": {"seleucus": ["That's a proper line over there, file leader. I'd like to have drilled it. I'll take the end you aren't making a noise at.",
		"He has three ranks and each one knows what the other two are for. I've been telling people about that for years. Try not to let him turn round twice before I'm in place.",
		"I read his tablet. He spells my name wrong and he has my drill right. I'll do something else today, and I won't enjoy it."]},
	"vesuvius": {"perdiccas": ["That's three leaves on a horse, and you want me to let him past?",
		"Alive, then. Fine. If my men get hold of him first I expect it to be written down that they did.",
		"I've sat by one dead man who wasn't. Tell your lads to keep out of the way and mine will have his arms."]},
	"rome": {"perdiccas": ["Nobody has ever walked in there with an army behind him. I'd like to be first, and I don't much mind who's second.",
		"You can hold your ford, {H}. I'm going over there to knock.",
		"If I hear anybody shout for us to come back I shall assume it was the wind."]}}

# ------------------------------------------------------------------ the secrets, and the bone from Opis

## told the evening after a debt between you is settled. Said to Menon alone
const SECRETS := {
	"perdiccas": [
		{"c": "perdiccas", "t": "That's one debt done with between us, so I'll tell you something. In Babylon, when I had the ring on, I sealed one letter with it. It went to Craterus. It told him to stay in Cilicia."},
		{"c": "menon", "t": "He had ten thousand veterans with him."},
		{"c": "perdiccas", "t": "That's why. They'd have made him king by supper. I had the ring for an hour and nobody else in that room knew what to do next, and that's what I did with it."},
		{"c": "perdiccas", "t": "The rider was a day out when I sent another one after him to bring it back. Craterus never saw it. If he finds out he'll kill me, and I couldn't say he was wrong."}],
	"craterus": [
		{"c": "craterus", "t": "You've been straight with me, lad, so here's something I don't tell people. You know how they got Philotas?"},
		{"c": "menon", "t": "I heard it was a plot."},
		{"c": "craterus", "t": "He had a girl, Antigone. He bragged to her when he'd been drinking, about how he and his father had won all the king's battles. She told a friend, and it came round to me. I took her to the king, and after that she went back to his bed every night and reported to us."},
		{"c": "craterus", "t": "It was only bragging. I knew that. They tortured him and killed him, and then they sent men to kill his father. The king told me never to speak of it, and I never have. I did well out of it, too."}],
	"seleucus": [
		{"c": "seleucus", "t": "That's settled, file leader, so I'll make a report. It's a year late. The wind took the king's diadem off on the marshes below Babylon. It caught in the reeds by the old tombs."},
		{"c": "menon", "t": "One of the sailors swam for it. Everybody knows that."},
		{"c": "seleucus", "t": "I swam for it. It was wet and I needed both hands to swim. So yes, I put it on my head."},
		{"c": "seleucus", "t": "The priests said whoever had worn it ought to lose that head. So I pointed at a sailor. They flogged him, and I stood there and counted the strokes. It fitted me, {H}. I noticed that while I was still in the water."}],
	"ptolemy": [
		{"c": "ptolemy", "t": "That's one debt out of the way, so here's a small correction to the record. I've written up how I captured Bessus. It's a very good page. I ride ten days' road in four and I surround a village."},
		{"c": "menon", "t": "And you didn't?"},
		{"c": "ptolemy", "t": "I did ride. By the time I got there two of his own friends had tied him up. They walked him over to my pickets, with no clothes on and a wooden collar round his neck, and asked who they should give him to."},
		{"c": "ptolemy", "t": "I said, me. That was the whole of it. Aristobulus knows, and he's writing a book as well. I'd like it not to come from two people."}]}

## how a man who has been wronged since leads into it instead: [how it opens, what he says in place of that]
const STILL := {
	"perdiccas": ["That's one debt done with between us, so", "All the same, that's one debt done with, so"],
	"craterus": ["You've been straight with me, lad, so", "Still, we've settled one debt between us, so"],
	"seleucus": ["That's settled, file leader, so", "One debt's settled all the same, file leader, so"],
	"ptolemy": ["That's one debt out of the way, so", "Still, that's one debt out of the way, so"]}

## you wronged him in the last battle, and this is the first thing he says the next time he speaks to you, whatever else he
## came to say. passed: you shouted your own name over his. robbed: you took his kill. left: you left him to it. refused:
## you turned his favour down. broke: you gave him your word and broke it
const SORE := {
	"perdiccas": {
		"passed": "You shouted your own name over mine. I've slept on it and I'm still angry.",
		"robbed": "You took a kill off my men, and I haven't forgotten it. I wanted you to hear that from me.",
		"left": "You stood and watched my men die. I've had their names read out to me. It took a while.",
		"refused": "I asked you for one thing and you said no. My grooms still do an impression of it.",
		"broke": "You gave me your word and then you didn't keep it. I notice that kind of thing. People say I shouldn't."},
	"craterus": {
		"passed": "I said I'd keep quiet about you shouting your own name. I find I'm not over it, lad.",
		"robbed": "The lads are still on about that kill you took. So am I, if you want to know.",
		"left": "I can't look at you without counting who's missing, lad. I'll get past it. I haven't yet.",
		"refused": "You said no to me, lad. I've not brought it up since. I'm bringing it up now.",
		"broke": "You gave me your word and it wasn't worth anything. I was more sorry than angry, lad. I'm a bit of both today."},
	"seleucus": {
		"passed": "The count had my name on it and you shouted yours. I put in a complaint. Complaints come to me, so I've read it.",
		"robbed": "You stepped out of your place and took my kill. I haven't struck you off for it. I did get the pen out.",
		"left": "You left my men on their own out there. I've had to train two new drivers this week.",
		"refused": "You owed me and you wouldn't pay. It's written down, file leader, and I read it now and then.",
		"broke": "You broke your word to me in front of two armies. I drilled you better than that."},
	"ptolemy": {
		"passed": "I've been writing up whose name you shouted. I had to press rather hard with the pen.",
		"robbed": "That company you took off my men. I've put down that they fell over. I do remember that they didn't.",
		"left": "I've been writing to the fathers of the men I lost while you looked on. I'm about halfway.",
		"refused": "You turned me down, {H}. I said I'd only told one or two people. It's rather more than that now.",
		"broke": "You gave me your word and then you shouted something else. I'd already written the page. I had to scrape it off."}}

## what Menon can say to a man who has just told him: keep it, or take it to the king
const SECRET_KEEP := "Keep it to yourself"
const SECRET_TELL := "Tell the king"

## what is on the half bone you owe Seleucus from the first evening, until he has said what for and after it
const OPIS_CARD := "From Opis. He hasn't said what for."
const OPIS_CARD_TOLD := "From Opis. He was sent for fourteen men and brought thirteen."

## on the crossing to Africa, once the king has told Menon at Lilybaeum. Nothing before this may hint at it
const OPIS := [
	{"c": "seleucus", "sub": "Commander of the royal hypaspists", "t": "File leader. That half bone of mine."},
	{"c": "menon", "t": "You never said what it was for."},
	{"c": "seleucus", "t": "I was the officer at Opis. The king pointed, and I went into the ranks and fetched them out. He asked me for fourteen men. I brought him thirteen, and I said that was all of them."},
	{"c": "menon", "t": "You knew it was me?"},
	{"c": "seleucus", "t": "You were as near as you are now. I'd drilled your file for two years and I needed one man in it who could make himself heard."},
	{"c": "seleucus", "t": "Curse me for it or thank me, I don't mind. The others went in the river with their chains on. You owe me for one man, {H}, and I'll be calling it in."}]

## and when he does, at White Tunis
const OPIS_CALL := [
	{"c": "seleucus", "t": "I'm calling in the bone from Opis. I'll name one of your companies, and it stays beside my elephants until the fifth turn."},
	{"c": "menon", "t": "That's all? For that?"},
	{"c": "seleucus", "t": "They may not come back from it, file leader. I think that's a fair price for one man."}]

# ------------------------------------------------------------------ the king's judgement
# [the king's words, what Perdiccas says when he's dead]. {R} is what earned it, and stands on its own as a sentence

const JUDGE := {
	"eryxA": {
		"his": [["{W} came in behind the men you were holding on that mountain. {R} Go and tell them {W} won it, {H}.",
				"Ptolemy came in behind the men you were holding. {R} I'd like it to say something else. It's his."],
			["You kept them looking at the temple and {W} cut them up from the back. {R} It's his day, {H}. Tell them.",
				"You kept them looking at the temple and Ptolemy got in behind. {R} The count says him."]],
		"mine": [["{W} turned up when it suited him, and you'd been on those steps since morning. {R} Go and shout your own name, {H}. It feels odd the first time.",
				"Ptolemy turned up when it suited him. {R} It's yours, {H}. He'd have liked that."],
			["You held that mountain while {W} was still looking for the path. {R} It's your day.",
				"You held that mountain while Ptolemy was looking for the path. {R} It says {H} on here."]]},
	"eryxB": {
		"his": [["You were knocking at the front of that town and {W} went round to the back. {R} Tell them it was his, {H}.",
				"You knocked at the front and Ptolemy went round the back. {R} It's his. Don't look at me like that."],
			["You broke the wall and {W} got the men who came out from behind it. {R} That makes it his, {H}.",
				"You broke the wall and Ptolemy got the men behind it. {R} The count says him."]],
		"mine": [["You went up that hill with one engine and {W} went for a ride round it. {R} It's yours, {H}. Go and say so.",
				"You went up that hill and Ptolemy went for a ride round it. {R} It's yours."],
			["Old Entellos was watching for {W}, and it was you he should have watched. {R} Shout your own name.",
				"The old man was watching for Ptolemy. He should have watched you. {R} Your day, {H}."]]},
	"halycus": {
		"his": [["{W} stood there half the morning, and then he walked through everything you'd started. {R} Those old men won it, {H}. Tell them so.",
				"Craterus stood there half the morning and then he walked through them. {R} It's his. The old men will be unbearable."],
			["Did you see them go in? Some of them marched with my father, and they never broke step. {R} Shout {W}.",
				"Some of those men marched with Philip, and they never broke step. {R} It's Craterus."]],
		"mine": [["{W} left you the chariots to begin on, and you went ahead and finished. {R} It's your day, {H}.",
				"Craterus was waiting for you to leave him something, and you didn't. {R} Yours, {H}."],
			["I kept looking down the line for {W}, and it was you every time. {R} Go and tell them.",
				"Craterus never got started. {R} It's yours, and I'm not the one who has to tell him."]]},
	"lily": {
		"his": [["{W} said he'd go in first, and he went. {R} You needn't like him, {H}. Shout his name.",
				"I've been over the count twice, so nobody can say I didn't. {R} It's mine."],
			["{W} went at that wall as if I'd been standing behind him with a stick. {R} Tell them he won it, and have a look at his face when you do.",
				"I had Ptolemy read it as well, so ask him. {R} It says Perdiccas."]],
		"mine": [["{W} went straight at the front of it, and you'd stopped to think. {R} It's yours, {H}.",
				"It says you. {R} I went over it looking for a mistake."],
			["{W} wanted this one more than you did, and you had it off him. {R} Go and shout your own name. I'll talk to him.",
				"I wanted that one, and I'm not going to pretend I didn't. {R} It's yours."]]},
	"landing": {
		"his": [["{W} came off his ships behind them and they never got over it. {R} It's his day, {H}.",
				"Ptolemy came off his ships behind them. {R} It's his, and he'll be writing it up already."],
			["That prince never once looked at the sea, and there was {W} coming out of it. {R} Shout him.",
				"That prince never looked at the sea. {R} It's Ptolemy's. I'm only the one reading it."]],
		"mine": [["You held a beach with nothing behind you but water, and {W} strolled up later on. {R} It's yours, {H}.",
				"You held a beach with nothing behind you but water. {R} It's yours."],
			["{W} will write that he won this. {R} So go and shout your own name before he finds a pen.",
				"Ptolemy's telling everyone he won it. {R} He didn't. It says {H}."]]},
	"tunis": {
		"his": [["{W} took those elephants in as if we were back on the Hydaspes. {R} That's his, {H}. Say it loud.",
				"Seleucus took his elephants in the way he did in India. {R} It's his."],
			["{W} drilled half this army, and today you could tell. {R} Tell them he won it.",
				"Seleucus drilled half this army and he never lets you forget it. {R} It's his."]],
		"mine": [["{W} took his elephants for a fine walk in the sun and you did the killing. {R} It's yours, {H}.",
				"Seleucus' elephants had a walk in the sun. {R} It's yours, {H}."],
			["You used to stand in the ranks for {W}. {R} Tonight he can stand in his own and hear your name.",
				"You used to stand in Seleucus' ranks. {R} It's yours. He'll have to stand and listen."]]},
	"byrsa": {
		"his": [["That's Carthage. {W} had the best of the day. {R}", "That's Carthage, then. {W} had the best of the day. {R}"],
			["I'd like to walk round it in the morning. The day belongs to {W}. {R}", "He'd have wanted to walk round it in the morning. The day goes to {W}. {R}"]],
		"mine": [["That's Carthage. You had the best of the day, {H}. {R}", "That's Carthage, then. You had the best of the day, {H}. {R}"],
			["I'd like to walk round it in the morning. The day was yours, {H}. {R}", "He'd have wanted to walk round it in the morning. The day was yours, {H}. {R}"]]},
	"forks": {
		"his": [["You pulled the trees down and {W} was the one standing at the top of the path. {R} It's his day, {H}. Go and tell them.",
				"Somebody had to be standing at the top when the trees came down. {R} It's {W}'s day."],
			["I told {W} to stay on his path, and he did, more or less. {R} That makes it his. Shout {W}.",
				"{W} was told to stay on his path, and he did, more or less. {R} The count says {W}."]],
		"mine": [["I've never seen a battle won by lying down. {R} It's yours, {H}. Don't make a habit of it.",
				"He'd have hated winning one by lying down. {R} It's yours, {H}, and I hated it too."],
			["{W} wanted to run down that hill all day, and you sat on yours. {R} Shout your own name.",
				"{W} wanted to be down that hill all day, and you sat still on yours. {R} It says {H}."]]},
	"luceria": {
		"his": [["He'd written pages about you, {H}, and one line about {W}. {R} He should have asked more people. Shout {W}.",
				"There were pages about you on that tablet and one line about {W}. {R} So it's {W}'s."],
			["{W} fought that whole battle out of a drill book and it worked. {R} Don't let him tell you which page. It's his.",
				"{W} fought it out of a drill book from end to end. {R} It's his, and I've heard which page."]],
		"mine": [["A man sat up for a week working out what you'd do, and then you didn't do it. {R} It's yours, {H}. I enjoyed that.",
				"A man sat up for a week working out what you'd do, and you didn't do it. {R} It's yours, {H}. He'd have enjoyed that."],
			["{W} says you changed your mind four times out there. I told him that was the idea. {R} Shout your own name.",
				"{W} says you kept changing your mind out there. I told him that was the idea. {R} It says {H}."]]},
	"vesuvius": {
		"his": [["A man threw himself at us and {W} kept his head. {R} It's his. I'd never have bet on it.",
				"A man threw himself at us and {W} kept his head. {R} It's his."],
			["I'd have liked it to be you, {H}, with the consul. {R} But it's {W}'s day. Tell them.",
				"It could have been you, {H}, with the consul. {R} But it's {W}'s day."]],
		"mine": [["You told four thousand men to stand still and get out of the way, and they did it. I couldn't always get them to. {R} Shout your own name, {H}.",
				"You told four thousand men to stand still and get out of the way, and they did it. He couldn't always get them to. {R} It's yours, {H}."],
			["{W} has been explaining to me how close he was. {R} It's yours, {H}. Shout it loudly, he's just behind you.",
				"{W} has been explaining how close he was. {R} It says {H}."]]},
	"rome": {
		"his": [["{W} went and knocked on the gate of Rome. {R} It's his. Say it before he does.",
				"{W} went and knocked on the gate of Rome. {R} It's his."],
			["I wasn't going to give anybody this one. {R} But I can count. {W}.",
				"Nobody ought to have this one. {R} But it says {W}."]],
		"mine": [["You stopped my army. I've been sitting here trying to be angry about it. {R} It's yours, {H}, and I hope you never have to shout another.",
				"You stopped the army, and it stopped. {R} It's yours, {H}."],
			["{W} would have it that we'd be inside by now. {R} We'd be inside, and there'd be four of us. Your name, {H}.",
				"I still say we'd be inside by now. {R} It's yours, {H}."]]}}
## when neither of them broke anybody
const JUDGE_NONE := [["Well, we won, and neither of you broke anybody worth counting. Even goes to the marshal, so it's {W}. Tell them, {H}, and don't make a feast of it.",
		"We won, and neither of them broke anybody worth counting. Even goes to the marshal, so it's {W}."],
	["I've got nothing down for you and nothing down for {W}. That makes it even, and even is his. Somebody must have won this battle, {H}. Go and shout.",
		"There's nothing down for you and nothing for {W}. Even is his. I don't make the rules."]]
const JUDGE_NONE_SELF := "We won, and neither of us broke anybody worth counting. Even goes to the marshal, so it's me."
## when it's Perdiccas who reads out his own name after the king's death, where any of the four may have had the wing
const JUDGE_SELF := ["That's done, then. I had the best of the day. {R}", "I've read it through and it says what I hoped it would. {R} The day's mine.",
	"Somebody else can read this one out if they'd like to. No? {R} So it's me again.",
	"I had my hand on it. {R} Write that down next to my name."]

const REASONS := {
	"his": {"boss": "He had {G} himself.", "spear": "His men got to the spear first.", "n": "He broke {n} of them.", "one": "He broke one of them, and that was enough."},
	"self": {"boss": "I had {G} myself.", "spear": "My men got to the spear first.", "n": "I broke {n} of them.", "one": "I broke one of them, and that was enough."},
	"mine": {"boss": "You had {G} yourself.", "spear": "You got to the spear before anybody.", "n": "You broke {n} of them on your own.", "one": "You broke one of them, and that was enough."},
	"company": {"boss": "{C} had {G}.", "spear": "{C} got to the spear first.", "n": "{C} broke {n} of them.", "one": "{C} broke one of them, and that was enough."},
	"start": "He keeps the tally in his own battles, and he gave himself one to start with.",
	"stolen": "One of the ones you broke was his by rights, and I've counted it for him.",
	"saved": "You got his men out of trouble when you needn't have, and I've counted that.",
	"level": "It came out even, and you haven't got the wreath.",
	"tie": "It came out even, and even goes to the man with the wreath on."}

## Menon tells the army. [with the king alive, with him dead]
const CRY := {
	"his": [["The king says it was {W}! Let's hear it!", "The count says {W}! Let's hear it!"],
		["The day goes to {W}! If you didn't see it, ask the man next to you!", "The day goes to {W}! If you didn't see it, ask the man next to you!"],
		["Listen! It was {W} who won it! The king said so with his mouth full!", "Listen! It was {W} who won it! Perdiccas read it out!"]],
	"mine": [["The king says it was me! Don't all argue at once!", "The count says it was me! Don't all argue at once!"],
		["It was us! Ours! The king's own words!", "It was us! Ours! It's written down!"],
		["You're looking at him! {H}! That's what I was told to shout!", "You're looking at him! {H}! That's what it says!"]]}

## you shouted some other name than the one you were given. [the king, Perdiccas once he's dead]
const CHANGED := {
	"mine": [["Is that what I said? All right. It sounded better the way you did it.", "That isn't what's on the paper. He'd have let it go, so I suppose I have to."],
		["That isn't what I told you. I can't very well call it back, can I? You've got the voice.", "I read out {W}. I read it slowly. What did you think I said?"],
		["I said {W}. Never mind. I've taken things that weren't mine, and some of them were countries.", "You heard me say {W}. I won't tell them. I want you to know I heard, that's all."]],
	"his": [["You gave it away. I used to do that with cities. They always remembered who from.", "It said {H}, and you shouted {W}. What's he got on you?"],
		["I told you to shout your own name and you shouted {W}. What did he pay you?", "That was yours and you've thrown it to him. I hope you know what you're buying."],
		["That one was yours, {H}. I won't tell them. I couldn't if I tried.", "You had it, and you gave it to {W}. I don't understand you at all."]],
	"other": [["I said {E} and you shouted {W}. What has he got on you?", "It says {E} here, and you shouted {W}. What has he got on you?"],
		["{W}? I said {E}. I said it twice.", "{W}? It says {E}. I read it out twice."]]}

## you'd promised it to one of them and shouted another. [the king, Perdiccas once he's dead]
const BROKE := [["I saw {P} getting ready to look surprised. You gave him your word, didn't you? I've broken mine to better men, and it cost me.",
		"You'd promised that to {P}. Don't ask how I know, he's told everyone. He used to say a broken promise is the dearest thing a man can buy."],
	["You promised it to {P} and shouted {K}. I won't scold you. I burned down a palace once and said it was somebody else's idea.",
		"You promised it to {P} and shouted {K}. I'd have liked to do that to him myself, years ago. I still wouldn't have."],
	["{P} had your word on that, {H}. The army doesn't know it. The marshals all do, and they're the ones who'll be lending you things.",
		"{P} had your word on that, {H}. All of us knew it. Don't expect anybody to take it again in a hurry."]]

## at Carthage, whom he would name if it were tonight. The Pillars are a long way off yet: {who has most: [what the king says, what Perdiccas says when he's dead]}
const HEIR := {
	"menon": ["I'll name him at the Pillars, as I said. But I've counted, and if I had to say it tonight it would be you, {H}. A file leader. Go and shout it, if you've got the stomach.",
		"He said he'd name a man at the Pillars. He won't be there, so all we've got is the count, and if it stopped tonight it would be you, {H}. He'd have laughed himself sick. Go and shout it, if you've got the stomach."],
	"perdiccas": ["I'll name him at the Pillars, as I said. If I had to say it tonight it would be {W}. He had the ring off my hand before I was cold, and he's paid for it since. Go and shout it, {H}.",
		"He said he'd name a man at the Pillars. I've got the count as it stands tonight, and it's me. I didn't cook it. Go on, {H}. Shout it."],
	"craterus": ["I'll name him at the Pillars, as I said. If I had to say it tonight it would be {W}. He's the only one of them who wasn't standing round my bed. Go and shout it, {H}.",
		"He said he'd name a man at the Pillars. I've got the count as it stands tonight, and it's Craterus. He was in Cilicia with a fever while the rest of us did the worrying. Shout it, {H}, before I change my mind."],
	"seleucus": ["I'll name him at the Pillars, as I said. If I had to say it tonight it would be {W}. He'd have them all marching in step. Go and shout it, {H}.",
		"He said he'd name a man at the Pillars. I've got the count as it stands tonight, and it's Seleucus. I'd better start practising my salute. Shout it, {H}."],
	"ptolemy": ["I'll name him at the Pillars, as I said. If I had to say it tonight it would be {W}. He asked for Egypt when I was dead. I should have said yes and got rid of him. Go and shout it, {H}.",
		"He said he'd name a man at the Pillars. I've got the count as it stands tonight, and it's Ptolemy. I'd give a good deal to be able to say I'd lost the paper. Shout it, {H}."]}
## what is said once it has been shouted: the name you were given, or your own over his. [alive, dead]
const HEIR_AFTER := {
	"given": ["Good. Now they've all heard it, and the other three will be writing letters by morning.", "Well, it's out. The others will be writing letters by morning, and so will I."],
	"menon": ["You heard your own name and you shouted it. I had to have an oracle do that for me.", "Your own name, from your own mouth. He'd have been proud of you, and I could break your neck."],
	"stolen": ["I said {W}. You looked me in the face and shouted {H}. I'd have done it too. I don't know yet if I'll let it stand.",
		"I read out {W} and you shouted {H}. There's nobody to overrule you any more. You knew that when you opened your mouth."]}
## the same when the name he read out was his own: you shouted it, or yours over it
const HEIR_SELF := {"given": "Well, it's out. They cheered, too. I'll want a guard on my tent tonight.",
	"stolen": "I read out my own name and you shouted {H}. There's nobody to overrule you any more. You knew that when you opened your mouth."}

# ------------------------------------------------------------------ the enemy captains
# meet: the first time. back, by what hurt him last. twice: he's got away from us two times or more. away, taken

const CAPTAINS := {
	"himilco": {
		"meet": "I'm Himilco. This is my first command, so I'd be grateful if you came at the front.",
		"flank": "You came at my side last time and I never saw it. I've put my cousin there. He's bigger than you.",
		"missile": "I was four days picking arrowheads out of my shield. It's got three hides on it now.",
		"charge": "I dream about those horses. My men have had their spears planted since dawn.",
		"grudge": "I know which company it was. I've been asking after them.",
		"twice": "You again. My mother's stopped writing to say well done. Now she writes to ask if I'm finished."},
	"adherbal": {
		"meet": "Adherbal, son of nobody you've heard of. I've buried three generals. I mean to outlast this one.",
		"flank": "Somebody got round me last time while I was being clever at the front. I'm not being clever today.",
		"missile": "You killed half my company and I never got near enough to spit. We've brought ox hides.",
		"charge": "I've been trodden on by a horse, Macedonian. Have you? We're standing very close together today.",
		"grudge": "There's one of your companies I owe for my nose. Would you ask them to step forward?",
		"twice": "Twice now. The men have started a rumour that I can't be killed. I haven't corrected them."},
	"maharbal": {
		"meet": "Maharbal. I'm told you like to look at a man's eyes to see what he's planning. I'm not planning anything. I'm just coming.",
		"flank": "I had nobody beside me when you came round the end. I've two brothers. I've brought one of them.",
		"missile": "You wouldn't come near me. You stood off and threw things, like boys at a dog.",
		"charge": "You rode over us and I lay there and counted the hooves. Try it again. We've dug in our heels.",
		"grudge": "Which of you broke my company? No, don't tell me. I can see them.",
		"twice": "I've run from you twice, and I've told everyone it was three times. I'd like to get it over with."},
	"carthalo": {
		"meet": "I'm Carthalo. I fought Timoleon at the Crimissus, in the hail. You won't show me anything worse than that.",
		"flank": "I'm old and I don't hear well on that side. You found that out. My grandson's standing there today.",
		"missile": "One of your people knocked out the last of my good teeth from sixty paces. I've got a proper shield now, and I'm in no mood.",
		"charge": "At my age you only want to be ridden down once. We'll be standing still, thank you.",
		"grudge": "I asked who they were, the ones who broke us. I've come back for them. I haven't long, so I'd like it to be today.",
		"twice": "Still here. The young ones ask me how I do it. I leave early."},
	"ailymas": {
		"flank": "You came at me from the left last time. I sleep on that side now, so I've had a while to think about it.",
		"missile": "You stood on that mountain and threw things until I went away. I've bought some shields.",
		"charge": "I was knocked off my horse in front of my cousins. Nobody rides in among us today. We've agreed on it.",
		"grudge": "I've told everyone I left that mountain because I was bored. There's one company over there that knows better.",
		"twice": "You know, I'm beginning to look forward to these."}}

## for any of them, and for a man with no lines of his own
const CAPTAIN_ANY := {
	"meet": ["They've given me the front today. You may as well know my name.", "I asked for this place in the line. Try not to make me sorry."],
	"flank": ["You found my side last time. There's a friend of mine standing on it now.", "I've got somebody on my left today, and somebody on my right."],
	"missile": ["We had nothing to throw back last time. We've brought hides for the shields.", "Shoot all you like. I've learned to keep my head down."],
	"charge": ["We've practised standing still. The men hate it, but they can do it.", "Bring the horses. The spears are in the ground already."],
	"grudge": ["There's one company of yours I've come for. The others can wait.", "I know the shields of the men who broke us. I'm looking at them."],
	"menon": ["I asked who it was doing all the shouting. So that's you."],
	"beat": ["You left in a hurry last time. I've got two of your tents.", "I thought you'd still be running. I've had to walk my men all the way here.",
		"We won the last one. My men wanted to go home on that and I've told them not yet."],
	"twice": ["We keep meeting. One of us ought to be getting better at this.", "That's two I owe you for."],
	"away": ["Not today, Macedonian! Which way is the road?", "Leave the shields! Run, and I'll find you after dark!", "I'll be back. I'm leaving you my lunch.", "You've got the field. You haven't got me."],
	"taken": ["All right. There's nowhere left to go. Take the sword, it's a good one.", "I looked for a gap and you were standing in it. Well done. I mean it.", "Tell your men to stop. I've stopped.", "Is there water? I'll come along. I only want some water first."]}

## the mark each kind of hurt leaves on his face (Portraits draws them): the jaw, an eye, the brow, the nose
const SCARS := {"flank": 4, "missile": 5, "charge": 3, "grudge": 6}

# ------------------------------------------------------------------ the retreat

const SOUND := ["Fall back! By files, and nobody runs! Bring anyone who can walk!",
	"That's enough! Back to the road! Leave the tents!",
	"Trumpeter, sound it. Yes, that one. I know what it means.",
	"We're going! Shields on your backs and keep hold of the man in front!"]

## on the button that does it. {W} is the marshal on the wing, or Perdiccas
const PRICE := "The war goes on. {W} takes the credit."
const PRICE_LAST := "This is as far as the army goes. {W} takes the credit."

## the captain whose company is told to hold the rear. Any voice will do
const REAR := ["How long do you want us to hold? No, don't say. Just go.",
	"Right. Would somebody take my dog?",
	"We'll give you till dark. After that I can't promise.",
	"I'd have picked us too. Go on, {H}."]

## what became of them, for the evenings after. {A} is the company and {G} its captain
const FATES := {
	"dead": ["A shepherd took us to them. {A} were lying in a line across the road, facing the right way. {G} was at the end of it.",
		"{A} aren't coming. A deserter saw it. He said {G} was still shouting numbers when there was nobody left to number.",
		"They sent {G}'s helmet back, with a herald. They said {A} held for longer than they'd thought men could."],
	"captured": ["I speak for Carthage. We have {G}, and what's left of {A}. A thousand drachmae and you can have them back. I won't come a second time.",
		"{G} is alive and complaining about the food. {A} are in our quarries. A thousand drachmae, tonight.",
		"We took {A} on the road, too tired to stand. {G} says you'll pay. My general has a bet that you won't. A thousand."],
	"paid": ["We're back. Half of us, anyway. Did you really pay a thousand for that lot?",
		"They counted the money three times in front of us. I've never been so insulted."],
	"unpaid": ["Very well. I'll tell them. They were sure you'd pay.", "Then they stay with us. {G} asked me to say he understands. He didn't look as if he did."],
	"back": ["They stopped looking after three days. I'd eaten the belt by then. Is there bread?",
		"We came home by night, along the ditches. It took a while. There were more of us when we started.",
		"Is this still the army? Good. We've been following your rubbish for a month.",
		"A farmer hid us under his onions. He wants forty drachmae and I said you'd pay it."]}

## the king, the evening after a retreat. [alive, dead]
const LOST := [["You got them out. I've left whole armies lying in the sand and called it a march. Sit down, {H}, and eat something.",
		{"c": "ptolemy", "t": "You got most of them out. He once lost more than that to a desert, and he had a feast afterwards. Sit down, {H}."}],
	["I hear {W} saved us. He's told me twice. Well, he can have it. What did we do wrong, {H}?",
		{"c": "menon", "t": "I hear {W} saved us. He's told me twice."}],
	["Nobody beat me in the field while I had a voice. I'd like to blame that. I was sitting right behind you, though, and I'd have done the same.",
		{"c": "ptolemy", "t": "He was never beaten in the field, and he used to say so rather often. You'll have to get used to it, {H}. The rest of us did."}]]

## and when he was killed on the field they left
const LOST_HIM := [["ptolemy", "We lost the field and we lost him, and you still got them out. Sit down, {H}. Nobody has anything clever to say tonight."],
	["ptolemy", "I counted them in at the gate. There are more of them than I'd expected. He'd have asked you how you did it, {H}. I'm only asking you to sit down."]]

# ------------------------------------------------------------------ the supper before Eryx

## the rules of the games and the first wreath, before he says what it's for (Story.interlude)
const SUPPER := [
	{"c": "alexander", "t": "You haven't met those two. Craterus was taking ten thousand old men home when I died, and he turned round and brought them back. Seleucus had your hypaspists in India.",
		"dead": {"c": "ptolemy", "t": "You haven't met those two. Craterus was taking ten thousand old men home, and he turned round and brought them back. Seleucus had your hypaspists in India."}},
	{"c": "craterus", "sub": "Who brought the veterans back", "t": "I wasn't in Babylon. I was in Cilicia with ten thousand old men and a fever. I'd like that remembered, when people tell you who was in that room."},
	{"c": "seleucus", "sub": "Commander of the royal hypaspists", "t": "We've met. I've half a knucklebone here with your name on it, {H}. From Opis."},
	{"c": "menon", "t": "What's it for?"},
	{"c": "seleucus", "t": "I'll tell you when I want it back."},
	{"c": "ptolemy", "t": "It's how we do things at this table. Two men break a bone and keep half each, and whoever owes, owes. I've got a bag of them. I've got the king's cook."}]

const RULES := [
	{"c": "alexander", "t": "Here's how it's played. One of these four has the wing in every battle from now on. When it's over I'll look at his best company and your best company, and whichever broke more of them, that man had the day. If it's level it's whoever has the wreath. I'll say the name, and {H} will go out and shout the name.",
		"dead": {"c": "perdiccas", "t": "This is how he meant it to go. One of us four has the wing in every battle. When it's over we look at his best company and your best company, and whichever broke more of them, that man had the day. If it's level it's whoever has the wreath. He was going to say the name. I'll read it out, and {H} can go on shouting."}},
	{"c": "menon", "t": "And if I shout it wrong?"},
	{"c": "alexander", "t": "Then that's what the army heard. I can't correct you, can I?",
		"dead": {"c": "ptolemy", "t": "Then that's what the army heard. He'd thought of that. I believe he was looking forward to it."}},
	{"c": "alexander", "t": "Whoever is shouted wears the wreath until the next time. He picks the road, and his friends get a place in the line. The beach was yours, {H}. Here, put it on. Now there are four men at this table who want something off you.",
		"dead": {"c": "ptolemy", "t": "Whoever is shouted wears the wreath until the next time. He picks the road, and his friends get a place in the line. The king had put this one by for the beach. It's yours, {H}. There are four men at this table who'd like it."}}]

# ------------------------------------------------------------------ finding a line

const TURN := [0, 0, 1, 0, 1, 0, 2, 0, 1]      ## where on his list each chapter stands: whoever has the wing twice gets two of them

static func _seed(camp: Campaign) -> int:
	return absi(hash(str(camp.data.roster[0].uid))) if camp and camp.data.get("roster", []).size() else 0

static func _at(camp: Campaign, key: String, n: int) -> int:
	if n <= 1: return 0
	var ch := int(camp.data.ch) if camp else 0
	return (absi(hash(key)) + _seed(camp) + TURN[clampi(ch, 0, TURN.size() - 1)] + (camp.fails_here() if camp else 0)) % n

static func pick(camp: Campaign, key: String, list: Array) -> Variant: return list[_at(camp, key, list.size())]

static func name_of(id: String) -> String: return str(Rivals.NAMES.get(id, id.capitalize()))

static func _fill(t: String, args: Dictionary) -> String:
	for k: String in args: t = t.replace("{%s}" % k, str(args[k]))
	return t

## one marshal's line, or {} when he has nothing to say about that
static func line(camp: Campaign, moment: String, who: String, args := {}) -> Dictionary:
	var l: Array = MEN.get(who, {}).get(moment, [])
	return {} if l.is_empty() else {"c": who, "t": _fill(pick(camp, who + moment, l), args)}

## a line for [king alive, king dead], the second read out by Perdiccas unless it is a whole line of its own
static func _kings(two: Array, args: Dictionary) -> Dictionary:
	var d: Dictionary = two[1].duplicate() if two[1] is Dictionary else {"c": "perdiccas", "t": two[1]}
	d.t = _fill(d.t, args)
	return {"c": "alexander", "t": _fill(two[0], args), "dead": d}

## a talk of several lines: secret (any of the four), opis, opis_call
static func lines(camp: Campaign, moment: String, who := "seleucus") -> Array:
	match moment:
		"secret":
			var out: Array = SECRETS[who].duplicate(true)
			var how := sore(camp, who, "secret")
			if how != "":
				out[0].t = STILL[who][1] + str(out[0].t).trim_prefix(STILL[who][0])
				out.push_front({"c": who, "t": SORE[who][how]})
			return out
		"opis": return OPIS.duplicate(true)
		"opis_call": return OPIS_CALL.duplicate(true)
	return []

## he has something to say on the field, over whichever of his companies can still be seen. False when there's nobody to say it
static func say(b: Battle, who: String, moment: String) -> bool:
	if b.scenario == null or b.mode != "story": return false
	var l := line(b.scenario.camp, moment, who)
	if l.is_empty(): return false
	for u in b.side_units("A"):
		if u.wing != who or u.routed or not Rivals.his(b, u): continue
		b.emit("word", {"id": u.id, "c": who, "text": l.t.replace("{H}", b.hero_name)})
		return true
	return false

# ------------------------------------------------------------------ before the battle

## the marshal on the wing has a word as the armies draw up (Tale.before)
static func opening(sc: Scenario) -> Array:
	var b := sc.battle
	if b == null or sc.camp == null or not Rivals.on(b): return []
	var out := []
	var who: String = Rivals.of(b).who
	if str(sc.camp.chapter_meta().id) == "byrsa":
		var minds := Rivals.passed_over(sc.camp, who)
		if minds != "": out.append(line(sc.camp, "minds", minds))
	out.append_array(_sore_line(sc.camp, who, "wing"))
	var here: Array = WING_AT.get(sc.id(), {}).get(who, [])
	out.append(line(sc.camp, "wing", who) if here.is_empty() else {"c": who, "t": pick(sc.camp, "wing" + sc.id(), here)})
	return out

# ------------------------------------------------------------------ a man you have wronged

## the battle is over and `k` has been shouted ("" after a retreat, when nobody asked you). Which of the four has something
## against you is written down, with what it was: flags.sore_<id> {how, said: where he told you, or ""}. The last thing you
## did to him counts, and shouting his name makes up for a kill
static func remember(camp: Campaign, b: Battle, page: Dictionary, k := "") -> void:
	if not Rivals.on(b) or not Rivals.in_games(camp): return
	var r := Rivals.of(b)
	var who: String = r.who
	var f: Dictionary = r.get("favour", {})
	if f.size(): _wrong(camp, str(f.id), "" if f.ok else "refused")
	if f.get("id", "") == "seleucus" and f.ok and int(r.lent) == 0 and int(r.tied) == 0 and b.turn < Rivals.TIED: _wrong(camp, "seleucus", "broke")
	_wrong(camp, who, "left" if r.left else "robbed" if r.stolen and k != who else "")
	if page.is_empty() or page.get("final", false): return
	if k == "menon" and page.earned == who: _wrong(camp, who, "passed")
	var to := promised_to(page)
	if to != "" and k != to: _wrong(camp, to, "broke")
	elif k in Rivals.IDS and k != "" and not (k == who and r.left): camp.data.flags.erase("sore_" + k)

static func _wrong(camp: Campaign, id: String, how: String) -> void: if how != "": camp.data.flags["sore_" + id] = {"how": how, "said": ""}

## whom the shout was promised to, or ""
static func promised_to(page: Dictionary) -> String:
	var p: Variant = page.get("promised", "")
	return p if p is String else "ptolemy" if p else ""

## what he has against you and hasn't said, or "". `where` he is speaking: he says it once, and asked again in the same place
## on the same day he is still saying it
static func sore(camp: Campaign, id: String, where: String) -> String:
	var s: Variant = camp.data.flags.get("sore_" + id) if camp else null
	if not s is Dictionary: return ""
	var here := "%d%s" % [int(camp.data.ch), where]
	if str(s.said) != "" and str(s.said) != here: return ""
	s.said = here
	return str(s.how)

static func _sore_line(camp: Campaign, id: String, where: String) -> Array:
	var how := sore(camp, id, where)
	return [] if how == "" else [{"c": id, "t": SORE[id][how]}]

## what is said in camp that night about the games (Tale.wake)
static func evening(camp: Campaign) -> Array:
	return lines(camp, "opis") if opis_due(camp) else []

## the crossing to Africa, and the bone from Opis is still out
static func opis_due(camp: Campaign) -> bool: return Rivals.in_games(camp) and str(camp.chapter_meta().id) == "landing" and from_opis(camp)

## is the half bone Seleucus holds still the one from Opis
static func from_opis(camp: Campaign) -> bool:
	var r: Dictionary = camp.data.rivals.seleucus
	return int(r.bone) < 0 and int(r.since) < 0

static func opis_told(camp: Campaign) -> bool:
	return int(camp.data.ch) > 4 or (int(camp.data.ch) == 4 and camp.data.flags.has("int_landing"))

## what the standing says of it, or "" once it's paid
static func opis_card(camp: Campaign) -> String: return "" if not from_opis(camp) else OPIS_CARD_TOLD if opis_told(camp) else OPIS_CARD

## the man who calls your half bone tonight, in his own words, or []
static func ask(camp: Campaign) -> Array:
	var f := Rivals.today(camp)
	if f.is_empty(): return []
	return lines(camp, "opis_call") if f.id == "seleucus" and from_opis(camp) else _sore_line(camp, f.id, "ask") + [line(camp, "asks", f.id)]

## and what he says to your answer
static func answered(camp: Campaign, id: String, yes: bool) -> Dictionary: return line(camp, "agreed" if yes else "refused", id)

# ------------------------------------------------------------------ the judgement

## the king says who earned it, or Perdiccas reads it out. `page` is what Rivals.settle gave. The lines still go through Story.heard
static func judgement(camp: Campaign, b: Battle, page: Dictionary) -> Array:
	if not page.get("on", false): return []
	var key: String = b.scenario.id()
	var mine: bool = page.earned == "menon"
	var none: bool = page.his == 0 and page.mine == 0
	var two: Array = pick(camp, "none", JUDGE_NONE) if none else pick(camp, "judge" + key, JUDGE[key if JUDGE.has(key) else str(camp.chapter_meta().id)]["mine" if mine else "his"])
	var w := name_of(page.who)
	var l := _kings(two, {"W": w, "R": reason(b, page, false)})
	# he reads out his own
	if page.who == "perdiccas":
		l.dead.t = JUDGE_NONE_SELF if none else _fill(JUDGE_SELF[maxi(0, ["lily", "byrsa", "vesuvius", "rome"].find(key))] if "{W}" in str(two[1]) and not mine else two[1], {"W": w, "R": reason(b, page, true)})
	var out := [l]
	if Rivals.of(b).get("left", false): out.append(line(camp, "left", page.who))
	if page.final: out.append(_kings(HEIR[page.says], {"W": name_of(page.says)}))
	return out

## what earned it, as a sentence. `own`: Perdiccas is reading about himself
static func reason(b: Battle, page: Dictionary, own := false) -> String:
	if page.his == page.mine: return REASONS.tie if page.earned == "menon" else REASONS.level
	var log_: Array = Rivals.of(b).get("log", [])
	var how := "self" if own else "his"
	var ids: Array = Rivals.of(b).get("ids", [])
	var c := ""
	if page.earned == "menon":
		var best := Rivals.best_of(b, "menon")
		if best == null: return REASONS.saved
		how = "mine" if best.hero else "company"
		# (an ally goes by his own name)
		c = best.name if best.ally else "Your " + best.name
		ids = [best.id]
	elif Rivals.best_of(b, page.who): ids = [Rivals.best_of(b, page.who).id]
	var got := log_.filter(func(x: Dictionary) -> bool: return int(x.n) > 0 and int(x.id) in ids)
	var broke := got.filter(func(x: Dictionary) -> bool: return x.of != "the spear").size()
	var R: Dictionary = REASONS[how]
	for x: Dictionary in got: if x.get("boss", false) or int(x.n) == 3: return _fill(R.boss, {"G": x.of, "C": c})
	if broke == 0:
		if got.size(): return _fill(R.spear, {"C": c})
		return REASONS.saved if page.earned == "menon" else REASONS.stolen if int(Rivals.of(b).his_x) > 0 else REASONS.start
	return _fill(R.one if broke == 1 else R.n, {"n": Company._num(broke), "C": c})

## a name has been shouted: Menon, then whoever has something to say about it. `k` is the name
static func shouted(camp: Campaign, _b: Battle, page: Dictionary, k: String) -> Array:
	if not page.get("on", false): return []
	var args := {"W": name_of(page.says if page.final and page.says != "menon" else page.who if k == "menon" else k)}
	var two: Array = pick(camp, "cry", CRY["mine" if k == "menon" else "his"])
	var out := [{"c": "menon", "t": _fill(two[0], args), "dead": {"c": "menon", "t": _fill(two[1], args)}}]
	if page.final:
		var how := "stolen" if k != page.says else "menon" if k == "menon" else "given"
		var l := _kings(HEIR_AFTER[how], args)
		if page.says == "perdiccas": l.dead.t = HEIR_SELF[how]
		out.append(l)
		return out
	var to := promised_to(page)
	if to != "" and k != to:
		# he had your word. Nobody talks about anything else
		var x := _kings(pick(camp, "broke", BROKE), {"P": name_of(to), "K": "{H}" if k == "menon" else name_of(k)})
		if to == "perdiccas": x.dead = {}
		out.append(x)
		out.append(line(camp, "broke", to))
		if page.earned != to and page.earned != k and page.earned != "menon": out.append(line(camp, "passed", page.earned))
		return out
	if k != page.earned:
		args.E = name_of(page.earned)
		var l := _kings(pick(camp, "changed", CHANGED["mine" if k == "menon" else "his" if page.earned == "menon" else "other"]), args)
		# Perdiccas has already said it for himself
		if page.who == "perdiccas": l.dead = {}
		out.append(l)
	if to != "" and k != page.earned:
		# it was promised to Ptolemy. The man who earned it has something to say about that, if it wasn't you
		if page.earned != "menon": out.append(line(camp, "sold", page.earned))
		out.append(line(camp, "paid", k))
		return out
	out.append(line(camp, ("shouted" if k == page.earned else "gift") if k != "menon" else "fair" if page.earned == "menon" else "passed", page.who))
	return out

## what a man says when you've kept what he told you, or haven't
static func heard_out(camp: Campaign, who: String, keep: bool) -> Dictionary: return line(camp, "kept" if keep else "told", who)

# ------------------------------------------------------------------ the enemy captains

## a face for him with everything we've done to it: "himilco|45"
static func face(id: String, tricks: Array) -> String:
	var s := "".join(tricks.map(func(k: Variant) -> String: return str(SCARS.get(str(k), ""))))
	return id if s == "" else "%s|%s" % [id, s]

## one line from an enemy captain, m being his record (Captains): {id, name, tricks, last or by: what hurt him}. moment: meet,
## back, away or taken
static func captain(camp: Campaign, m: Dictionary, moment: String) -> Dictionary:
	var id := str(m.get("id", ""))
	var tricks: Array = m.get("tricks", [])
	var k := moment
	if moment == "back":
		k = str(m.get("last", ""))
		if k == "grudge" and str(m.get("by", "")) == "menon": k = "menon"
		elif not SCARS.has(k): k = "grudge"
		if m.get("beat", false): k = "beat"
		elif int(m.get("ran", tricks.size())) >= 2 and _at(camp, id + "twice", 2) == 0: k = "twice"
	var own: Dictionary = CAPTAINS.get(id, {})
	var t: String = own[k] if own.has(k) else str(pick(camp, id + k, CAPTAIN_ANY[k]))
	return {"c": face(id, tricks), "t": t, "n": str(m.get("name", id.capitalize()))}

# ------------------------------------------------------------------ the retreat

## it is sounded, and the men told to hold the rear answer: a company's captain, or the marshal
static func sounded(camp: Campaign, wing := "") -> Array:
	return [{"c": "menon", "t": pick(camp, "sound", SOUND)}, line(camp, "rear", wing) if wing != "" else {"c": "captain", "t": pick(camp, "rear", REAR)}]

static func price(wing: String, last := false) -> String: return _fill(PRICE_LAST if last else PRICE, {"W": name_of(wing if wing != "" else "perdiccas")})

## the evening after: the king, and the man who took the wreath for it
static func credit(camp: Campaign, wing: String) -> Array:
	var k := King.of(camp)
	if not k.alive and str(k.fell) == Campaign.CHAPTERS[maxi(0, int(camp.data.ch) - 1)].id:
		var x: Array = pick(camp, "losthim", LOST_HIM)
		return [{"c": x[0], "t": x[1]}, line(camp, "credit", wing)]
	# (he wasn't sitting behind anybody if he had been carried off by then)
	var list := LOST.slice(0, 2) if Tale.struck(camp) > 0 else LOST
	return [_kings(pick(camp, "lost", list), {"W": name_of(wing)}), line(camp, "credit", wing)]

## what became of the rear. fate: dead, captured, paid, unpaid or back. a: the company, g: its captain
static func rear(camp: Campaign, fate: String, a: String, g: String) -> Dictionary:
	var who: String = {"dead": "scout", "captured": "envoy", "unpaid": "envoy"}.get(fate, "captain")
	var t := _fill(pick(camp, "rear" + fate, FATES[fate]), {"A": "the " + a.get_slice(",", 0).trim_prefix("The "), "G": g}).replace(". the ", ". The ")
	return {"c": who, "t": t[0].to_upper() + t.substr(1)}

## Lilybaeum was lost and got round, and the king still has something to tell Menon there: his part of the end of that chapter
static func kneel(sc: Scenario) -> Array:
	var all_: Array = sc.outro().lines
	var a := -1
	var z := -1
	for i in all_.size():
		if a < 0 and "kneel" in str(all_[i].t): a = i
		if "You're a Companion of the King" in str(all_[i].t): z = i
	return all_.slice(a, z + 1) if a >= 0 and z >= a else []

# ------------------------------------------------------------------ the Library

## the locked pages that are open to this campaign: letter, opis
static func told(camp: Campaign) -> Array:
	var out := []
	if not Rivals.in_games(camp): return out
	if int(camp.data.rivals.perdiccas.told) >= 0: out.append("letter")
	if opis_told(camp): out.append("opis")
	return out

# ------------------------------------------------------------------ for the tests

## every line there is: [[where, who, words]], with the names filled in
static func all() -> Array:
	var out := []
	var args := {"W": "Craterus", "R": "He broke four of them.", "n": "four", "G": "Gisgo", "C": "Your Hypaspists", "E": "Seleucus", "A": "The Pikes"}
	var put := func(where: String, who: String, t: String) -> void: out.append([where, who, _fill(t, args)])
	for id: String in ABOUT: put.call("about", "", ABOUT[id])
	for id: String in MEN: for m: String in MEN[id]: for t: String in MEN[id][m]: put.call("%s %s" % [id, m], id, t)
	for ch: String in WING_AT: for id: String in WING_AT[ch]: for t: String in WING_AT[ch][id]: put.call("wing " + ch, id, t)
	for id: String in SECRETS: for l: Dictionary in SECRETS[id]: put.call("secret " + id, l.c, l.t)
	for x: Array in [["opis", OPIS], ["opis", OPIS_CALL], ["supper", SUPPER], ["rules", RULES]]:
		for l: Dictionary in x[1]:
			put.call(x[0], l.c, l.t)
			if l.has("dead"): put.call(x[0] + " dead", l.dead.c, l.dead.t)
	put.call("card", "", OPIS_CARD)
	put.call("opis", "", OPIS_CARD_TOLD)
	var kings := func(where: String, two: Array) -> void:
		var l := _kings(two, {})
		put.call(where, l.c, l.t)
		put.call(where + " dead", l.dead.c, l.dead.t)
	for k: String in JUDGE: for side: String in JUDGE[k]: for two: Array in JUDGE[k][side]: kings.call("judge %s %s" % [k, side], two)
	for two: Array in JUDGE_NONE: kings.call("judge none", two)
	for t: String in [JUDGE_NONE_SELF] + HEIR_SELF.values(): put.call("self dead", "perdiccas", t)
	for t: String in JUDGE_SELF: put.call("judge self dead", "perdiccas", t)
	for k: String in REASONS:
		if REASONS[k] is String: put.call("reason", "", REASONS[k])
		else: for r: String in REASONS[k]: put.call("reason " + k, "", REASONS[k][r])
	for k: String in CRY:
		for two: Array in CRY[k]:
			put.call("cry", "menon", two[0])
			put.call("cry dead", "menon", two[1])
	for id: String in SORE: for how: String in SORE[id]: put.call("sore %s %s" % [id, how], id, SORE[id][how])
	for id: String in STILL: put.call("still " + id, id, STILL[id][1] + " I'll tell you something.")
	args.P = "Ptolemy"
	args.K = "Menon"
	for two: Array in BROKE: kings.call("broke", two)
	for x: Array in LOST_HIM: put.call("lost him", x[0], x[1])
	for k: String in CHANGED: for two: Array in CHANGED[k]: kings.call("changed " + k, two)
	for k: String in HEIR: kings.call("heir " + k, HEIR[k])
	for k: String in HEIR_AFTER: kings.call("heir after " + k, HEIR_AFTER[k])
	for id: String in CAPTAINS: for k: String in CAPTAINS[id]: put.call("captain " + k, id, CAPTAINS[id][k])
	for k: String in CAPTAIN_ANY: for t: String in CAPTAIN_ANY[k]: put.call("captain " + k, "himilco", t)
	for t: String in SOUND: put.call("sound", "menon", t)
	for t: String in REAR: put.call("rear", "captain", t)
	put.call("price", "", PRICE)
	put.call("price last", "", PRICE_LAST)
	for k: String in FATES: for t: String in FATES[k]: put.call("rear " + k, "", t)
	for two: Array in LOST: kings.call("lost", two)
	return out
