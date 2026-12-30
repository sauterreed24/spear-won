class_name WarTalk
extends RefCounted
## What people say in War: Menon and whoever else leads you, the four enemy commanders, a captured officer, and the king,
## who can only talk to somebody at his own table. One line for a moment, picked in turn, so that nobody says the same
## thing twice running and the next war starts further down the list.
##
##   WarTalk.line(w, moment, args) -> {c: whose portrait, t: the words, n: his name}, or {} when nobody has anything to say
## The same line comes back however often it is asked for within a turn, so a screen can be drawn again.
##   WarTalk.say(w, moment, args) puts it over the speaker's head on the field (event "word"). The rules do this themselves
## for everything that happens on the field. The screens ask for the rest with line(): the landing, the supper,
## and the table.
##
## The first word of a war for anybody but Macedon: begin
## Ours, said on the field:   canvas, cut, starve, coast, bleed {town}; their_army, our_army; their_general, their_general_taken
##   {him}; our_general, our_general_taken {me}; wind_ours, wind_his {town}; sails; weary; give, seat, court {town}; gift {town}
## His, said on the field:    met, held, robbed, untaken, off, off_trap; ashore (Ptolemy, when Macedon is the enemy)
## The landing (Macedon):     spear (the king in the bow), heads (Menon, straight after it)
## His captains (CAPTAIN, said with captain(), or captain_line() for a page): cap_new, cap_back_flank, cap_back_missile,
##   cap_back_charge, cap_back_grudge {by}, cap_away; cap_town {town}, cap_again as a war begins; cap_freed, cap_kept at the
##   table. cap_taken {cap} is ours to say
## A captured officer:        officer (the king or your leader asks), where {towns}, next {kind} (he answers)
## At the table:              herald (he asks for peace), had (the king, when a scheme of his came off, {} otherwise), sign (you),
##   signed (him, when it's done), refuse (you), ask (you go to him), his_terms (his answer)
## The last throw (LastThrow): throw_his, throw_ours, throw_ours_won, throw_ours_lost {town: what it's for}, the first three
##   with _man on the end when it's a general and not a town, and his throw_win,
##   throw_fail
## Word he sends you by herald, the morning after (WarTalk.morning, one a turn at most): to_throw_capital, to_throw_town {town},
##   to_throw_general {me}, begun, to_met, to_held, to_robbed,
##   to_untaken, to_off, to_trap {town: where his stores were, aim: the towns he was after}
##
## The first days (EARLY, each once in a war, by herald like the rest): ashore (the king), town {town} and canvas {town}
##   (Ptolemy) when you serve Macedon. sight and later {me} from the man you're fighting
##
## War.state.talk: {from: how many wars came before this one, turn, A, B: lines said this turn by each side, gifts: [towns
## remarked on], due: {m, town, aim, turn} the word on its way to you, every moment used: [how many times, the turn it was last asked for]}

const MOST := 2                  ## lines a turn from either side. A town's gift isn't worth a second one
const ENEMY := ["beaten", "beat", "burned", "burns", "throw_win", "throw_fail", "met", "held", "robbed", "untaken", "off", "off_trap", "ashore", "herald", "signed", "his_terms"]
const KINGS := ["spear", "officer", "had", "sign", "refuse", "ask"]      ## the king's to say, when he's the one you serve
const WAR_ONLY_MAC := ["spear", "heads", "had"]

# ------------------------------------------------------------------ ours. "menon" is Menon's own, "any" is for the other three

const OURS := {
	"fall_spare": {"menon": [
			"Shut the wine shops and put a man on every corner. Nobody touches anything in {town}.",
			"An old woman spat at me and then she brought us bread. I think that's {town} settled.",
			"The men wanted {town}. I told them they could have it at the usual wages.",
			"They'd hidden their daughters down the wells at {town}. You can tell them to come up."],
		"hamilcar": [
			"{town} pays taxes. Ashes don't.",
			"Leave them their gods and their shops. By autumn they'll have forgotten we ever climbed in."],
		"postumius": [
			"Post the prices in the market at {town} and flog the first man who pays less.",
			"They fought well enough. Rome can use people like that."],
		"sosistratus": [
			"I know half of {town} by name. I'd never hear the end of it.",
			"We'll want somebody to vote for us here one day."]},
	"fall_sack": {"menon": [
			"I gave them till dark. It's past midnight and nobody's coming back when I call.",
			"There was a school in {town}. I didn't know that until it was on fire.",
			"The money's in the carts. I'd sooner not talk about {town}.",
			"The king did this at Thebes. He still gives money to anyone who says he's from there."],
		"hamilcar": [
			"The Council will like the figure. I'll leave out how we came by it.",
			"{town} was told what would happen. I'm sorry they thought I was bargaining."],
		"postumius": [
			"They shut their gates on a consul. Write down what it cost {town} and send it to the next place.",
			"Sell what can be sold and burn the rest. Then I want everybody sober."],
		"sosistratus": [
			"There goes {town}. My grandfather used to buy his horses there.",
			"The mercenaries wanted paying, and {town} had money. That's all there is to it."]},
	"fall_free": {"menon": [
			"I gave them the keys to {town} and they counted them twice.",
			"They've put a man on the wall at {town} to watch the road. He's waving at us, I think.",
			"I said {town} was theirs. They asked what I wanted for it, and they didn't believe me."],
		"hamilcar": [
			"{town} can feed its own garrison now. I wish they'd all take that offer.",
			"A town that owes you something will stand longer than one you own."],
		"postumius": [
			"{town} is an ally of the Roman people. They'll find out what that means by degrees.",
			"Give them back their gates and their gods, and take the names of their young men."],
		"sosistratus": [
			"Timoleon used to do this. People still put flowers on his grave.",
			"{town} is a free city again. I'd like to see one of them do as much for me."]},
	"begin": {
		"hamilcar": [
			"The Council wants the rest of the island, and doesn't want to hear what it costs.",
			"I've run the west of this island for years. Now they'd like all of it by the autumn."],
		"postumius": [
			"I've got this army until my year runs out. That ought to be long enough.",
			"They gave me two legions and one summer. Let's not stand about."],
		"sosistratus": [
			"Half the city wants me gone. A war will give them something else to talk about.",
			"The Six Hundred voted for this war. They'll have forgotten that if I lose it."]},
	"canvas": {"menon": [
			"He's got something under canvas at {town}. Send a rider and we'll know.",
			"Carts have been going into {town} all night, and nobody will say what's in them.",
			"They've roped off the square at {town}. I'd like a look under that canvas.",
			"Somebody at {town} is buying. I'd pay a man to go and see what."],
		"any": [
			"He's laying something in at {town}, under canvas. Get a man close enough to look.",
			"{town} is full of his carts. I want to know what's in them.",
			"There's canvas over half the square at {town}. Somebody ride out there."]},
	"cut": {"menon": [
			"Nobody buys forty mules to stay on the coast road.",
			"Mules. He's going up into the hills with this one.",
			"Pack saddles, all new. He wants the towns where our roads meet."],
		"any": [
			"Pack mules. He'll go for the towns where the roads meet.",
			"That many mules means hills. He wants the island in two halves.",
			"Mules, and no wagons. He's going where wagons can't."]},
	"starve": {"menon": [
			"Those carts are empty. He means to fill them somewhere.",
			"Not a sack in any of them. He'll be filling them at our end of the island.",
			"Somebody's greased the axles and loaded nothing. It's our bread he's after."],
		"any": [
			"Empty grain carts. He wants the towns that feed our capital.",
			"He has brought carts and no grain. Watch the towns round the capital.",
			"Those carts are for our harvest. He'll come close to home for it."]},
	"coast": {"menon": [
			"He's caulking hulls. Watch the ports.",
			"You can smell the pitch from here. He's going by water.",
			"Boats all along the beach, and men swearing at them. He wants our harbours."],
		"any": [
			"He has hulls drawn up. It's the harbours he wants.",
			"Those are transports. Put somebody in the ports.",
			"New ropes, new sails. He's going round by sea."]},
	"bleed": {"menon": [
			"Nothing in the square and the gate's open. I don't like it.",
			"One sentry on the gate, asleep. He's asleep very neatly.",
			"No carts, no guard, and somebody's swept the road. I'd stay out of there."],
		"any": [
			"The square is empty and the gate is open. Keep the men out of there.",
			"He wants us to walk in. Look behind the town first.",
			"Nobody leaves a gate like that by accident."]},
	"their_army": {"menon": [
			"There they go! What do we do about them?",
			"They've dropped their shields. The whole road's covered in them.",
			"That's them finished for today. They're all looking for the way home."],
		"any": [
			"Their line is gone. Do we go after them?",
			"They've broken. Give the order, one way or the other.",
			"Look at that road. There isn't one of them facing us."]},
	"our_army": {"menon": [
			"Let them run. You can't shout at a man's back.",
			"That's us beaten. We'll find them when they stop.",
			"They've gone, all of them. I'd have gone too if I'd been nearer the back."],
		"any": [
			"They've broken. Let them run, and we'll gather them at the nearest town.",
			"The line is gone. Save whoever you can.",
			"It's lost here. Get them home."]},
	"their_general": {"menon": [
			"They're carrying {him} off on a shield. He's still giving orders.",
			"{him} is down! It took four men to lift him.",
			"That's {him} out of it for a few days."],
		"any": [
			"{him} is down. They'll be slower without him.",
			"They've had to carry {him} away.",
			"Somebody hit {him}. They're taking him back to his bed."]},
	"their_general_taken": {"menon": [
			"We've got {him}. He's asked for some water and somewhere to sit.",
			"That's {him} himself. Get his hands untied, the king will want to see him.",
			"{him} is ours. He was the last one still walking."],
		"any": [
			"We have {him}. Nobody lays a hand on him.",
			"{him} is our prisoner. Find him a horse and a cloak.",
			"That is {him}. Bring him to my tent and treat him decently."]},
	"our_general": {"any": [
			"{me}'s hurt! We've got him, he's breathing.",
			"They're carrying {me} back. Hold here till he's clear.",
			"{me}'s down. He says to get on with it."]},
	"our_general_taken": {"any": [
			"They've got {me}. We couldn't get to him.",
			"They took {me} alive. I saw him stand up.",
			"{me}'s gone. They rode off with him."]},
	"wind_ours": {"menon": [
			"Sails, and they're ours for once. Keep the harbour at {town} clear.",
			"Three companies from home, making for {town}. Somebody remembered us.",
			"That's Macedonians coming into {town}, in clean boots."],
		"any": [
			"Ships from home. Keep the harbour at {town} clear for them.",
			"Help is coming to {town} by sea. Hold it.",
			"Those are our own sails. Make room on the quay at {town}."]},
	"wind_his": {"menon": [
			"Sails, and they aren't ours. They want {town}, so somebody go and stand in it.",
			"He's sent home for more. Three shiploads of them, for {town}.",
			"More of them, coming in at {town}. I'd just finished counting the last lot."],
		"any": [
			"He has three companies coming in at {town}. Get somebody down to the harbour.",
			"Those ships are his. With our men on the quay at {town} they can't land there.",
			"That's relief for him, and it wants {town}."]},
	"sails": {
		"hamilcar": [
			"They said in Carthage that he was dead. Somebody should go and tell his ships.",
			"Six ships. The Council will ask why I didn't see them sooner."],
		"postumius": [
			"So that's the Dead King. He sails like anybody else.",
			"Six ships, and the men aboard will have been sick for a week. That's worth something."],
		"sosistratus": [
			"Timoleon came with ten ships. This one has brought six.",
			"Another Greek come to help Sicily. They never say who asked."]},
	"weary": {"menon": [
			"They've stopped singing on the road. I only noticed it today.",
			"A man asked me this morning how far it is to Pella. He wasn't joking.",
			"Everyone's got a letter from home, and it's always the roof."],
		"any": [
			"They ask me every morning when it ends.",
			"There's a harvest at home and nobody there to bring it in.",
			"They still do as they're told. They used to do it faster."]},
	"give": {"menon": [
			"{town}, for a bit of quiet. Let's use it.",
			"I had to tell the baker at {town}. He asked if he should learn their word for bread.",
			"That's {town} gone. I hope we needed the time that badly."],
		"any": [
			"Let him have {town}. We need the days more than the town.",
			"He has {town} and we have some peace. Count the days.",
			"I gave him {town} myself, so nobody else has to answer for it."]},
	"seat": {"menon": [
			"That's his capital. There's still soup on his table.",
			"{town} is ours, and all his chairs with it.",
			"He'll be running his war out of a farmhouse now."],
		"any": [
			"{town} is ours. Keep the men out of the houses.",
			"He's lost {town}. He'll have to give his orders from somewhere smaller.",
			"That was his capital. Put a guard on the treasury before anybody else thinks of it."]},
	"cap_taken": {"menon": [
			"We've got {cap}. There was somebody standing on every way out.",
			"{cap} has given me his sword. I've given him some of my soup."],
		"any": [
			"We have {cap}. Feed him, and put a guard on him.",
			"{cap} has given up his sword. He can wait for the peace with us."]},
	"court": {"any": [
			"We've lost {town}. Get what's left of the treasury on a mule.",
			"They're in {town}. Bring out everyone you can by the other gate.",
			"{town} has fallen. We'll have to hold court somewhere else."]},
	"throw_his": {"menon": [
			"He's sent for everybody, and it's {town} he wants. We've got until tomorrow.",
			"Every road's full of his men. They're coming for {town}.",
			"He's emptied his garrisons. I'd put somebody at {town} tonight."],
		"any": [
			"He has called in everyone he has. It's {town} he's after.",
			"His garrisons are on the road. All of them, for {town}.",
			"This is all he's got, and it's coming to {town}."]},
	"throw_his_man": {"menon": [
			"He's sent for everybody, and it's me he wants. Put a company on either side of me.",
			"Every road's full of his men, and they're asking for me by name."],
		"any": [
			"He has called in everyone he has, and he means to find me.",
			"They're all coming, and it's my tent they're coming to."]},
	"throw_ours_man": {"menon": [
			"Everybody who can carry a spear, then. We're going to find {town}.",
			"Leave the towns. If we get {town} the rest of them will go home."],
		"any": [
			"Call them all in. We're going after {town} himself.",
			"Leave the walls alone. Every company goes after {town}."]},
	"throw_ours_won_man": {"menon": [
			"That's {town} out of it. I'd half expected it to be me.",
			"We've put {town} on his back. I can hear them cheering from here."],
		"any": [
			"We got {town}. Now let the rest of them worry.",
			"{town} is down. The men will believe the next thing I tell them."]},
	"throw_ours": {"menon": [
			"Everybody who can carry a spear, then. We're going to {town}.",
			"We've lost most of the island, so we may as well all go to {town} together.",
			"Tell them {town}, and tell them to eat first."],
		"any": [
			"Call them all in. We march on {town} in the morning.",
			"Every company we have goes to {town}. Leave the baggage.",
			"I'm not going to sit here and count towns. It's {town}, and we all go."]},
	"throw_ours_won": {"menon": [
			"That's {town} done. They're singing back there, badly.",
			"It worked! I'd written a letter home in case it didn't."],
		"any": [
			"We did what we came to {town} for. Now let him worry.",
			"Good. The men will believe the next thing I tell them."]},
	"throw_ours_lost": {"menon": [
			"That was all of us, and it wasn't enough.",
			"We don't have another one of those in us."],
		"any": [
			"I asked them for everything and they gave it. It wasn't enough.",
			"There's nobody left to call. We ought to talk to him."]},
	"heads": {"menon": ["Mind your heads!", "Stand clear! He's going to throw it!", "Heads down, all of you!"]},
	"officer": {"any": [
			"Give him a chair. I have one question for you, and then you can eat.",
			"Nobody will hurt you. Tell me one thing and there's supper.",
			"You were unlucky, that's all. One question."]},
	"sign": {"any": [
			"Good. Then we can both go home and explain it.",
			"That's done. Your men will have safe passage to the coast.",
			"Agreed. You kept them in the field longer than I'd have liked."]},
	"refuse": {"any": [
			"No. Go home and tell him it isn't finished.",
			"Not yet. You'll have safe conduct back to your own lines.",
			"He can ask me again when he has less to ask with."]},
}

## the king, at supper or at the table, or in the bow with Menon beside him
const KING := {
	"spear": [
		"I did this at Troy, from the boat. Tell them to stand back.",
		"Hand me the long one, {H}. The last time I threw this I got Asia for it.",
		"I used to shout something as I let go. You'll have to do that part."],
	"officer": [
		"Sit down, you've had a bad day. One question and then there's supper.",
		"They tell me you were asleep in the wagon. I've done that. Eat something, and tell me one thing.",
		"Nobody's going to hurt you. I was dead for a while myself and I hold no grudges. One question."],
	"had": [
		"You had me at {town}. I was watching the wrong road for two days.",
		"That was well done at {town}. I want to hear how you thought of it, once we've eaten.",
		"You took {town} from under my nose. I've been telling everybody about it."],
	"sign": [
		"Good. Keep your sword, you used it well.",
		"That's done. Your men fought well, and I'll say so to anyone who asks.",
		"Now have some wine. I want to know who drew up your line that second day."],
	"refuse": [
		"No. You've still got an army, and I want to see what you do with it.",
		"Not yet. Go back to your men. Nobody will trouble you on the road.",
		"I could say yes, and we'd be sitting here again in a year. Go home and try me."],
	"ask": [
		"I turned back once for a river. I can do it for you.",
		"I've lost before, you know. They leave it out of the histories. What do you want?",
		"You've beaten me. Sit down and tell me how it looked from your side."]}

# ------------------------------------------------------------------ his

const HIS := {
	"hamilcar": {
		"burned": ["You burned {town}. I had the grain tax from that place for eleven years.", "I've got people from {town} sleeping in my stables. They'd like a word with you.", "So {town} is gone. I'll have to find the bread somewhere else, and I'll find it at your end."],
		"burns": ["{town} would have cost me a garrison. It won't now.", "I asked {town} politely first.", "The Council wanted an example made. I let them choose the town."],
		"beaten": ["You're quick. I'd heard that, and I thought they were being kind about you.", "My men saw all of that. I'll have to pay them on time this month.", "I'm past forty and you're very annoying."],
		"beat": ["Go and sit down. You're bleeding on my road.", "You fight the way you write letters. I could see the end coming.", "I asked my surgeon to send you something for that arm."],
		"met": ["That was the Council's money lying out there.", "I paid those men in advance. I won't do that again.", "Get the wounded in. Nobody writes home about this yet."],
		"held": ["They wouldn't open the gate, and I ran out of days.", "You have to know when to stop paying for a thing. Bring them back.", "I needed two more days. Write that down, the Council will ask."],
		"robbed": ["He went to the shop while I was at his door.", "Who signed for those stores? No, don't tell me.", "He has my stores and my clerk. I liked the clerk."],
		"untaken": ["The gate stood open for days and nobody came in. Shut it.", "He thought it was too cheap. So would I.", "They're not coming. Get those men out of the sun."],
		"off": ["Write to the Council. Say it went as I told them it would.", "Both towns, and inside the time. I'll have that in writing.", "That should pay for itself by the spring."],
		"off_trap": ["He came in because I left it open. I'd half hoped he wouldn't.", "Those were good men. Let them collect their dead.", "It cost me an open gate and one sleepy sentry."],
		"throw_win": ["Tell the Council they may keep their letter of recall.", "I spent everything I had on that. It was worth it."],
		"throw_fail": ["That was the last of the money, and the last of the men.", "I bet all of it. I won't be doing that again, I have nothing to do it with."],
		"herald": ["I told the Council you were a story sailors tell. Now I have to go home and explain.", "They say in Carthage that you can't bargain with a dead man. What do you want for it?", "I can go on paying soldiers or I can pay you. I've done the sum."],
		"herald_other": ["I told the Council it would be over by the harvest. Now I have to go home and explain.", "The Council has stopped answering my letters. Tell me what you want for it.", "The Council wants to know what it would cost to stop. So do I."],
		"signed": ["It's a fair price. I've paid worse.", "I'll read it out to them myself. Somebody ought to.", "You'll have it on time. We always pay on time."],
		"his_terms": ["You'll find it's all written down, with the sums.", "I could have asked for more. I'd like to trade with you again.", "Nobody has to kneel. Just sign at the bottom."]},
	"postumius": {
		"burned": ["{town} was under the protection of Rome. People will remember the two of us there.", "I've had {town} written down with the date. We keep that kind of list.", "You'll have to do that everywhere now. {town} was the easy one."],
		"burns": ["{town} held out for a day longer than it should have.", "Tell the next place what happened to {town}. Take your time over it.", "It's done. I walked round {town} afterwards and there wasn't a dog left."],
		"beaten": ["My father would have told me to stay on my horse. He'd have been right.", "Rome has another consul. I'd still like to be the one who finishes this.", "They'll have that in the Forum by the new moon."],
		"beat": ["You're a brave man and you drop your shoulder.", "I've let you walk home. Tell them a Roman did that.", "Get that seen to. I don't want it said I beat a sick man."],
		"met": ["Count who's left. We go again.", "Send to Rome for men. Tell them I'm staying.", "They held as long as they could. Get them fed."],
		"held": ["Next time we bring something for the wall.", "Out of days. Whoever had that gate did his job.", "Pull them back in order. No running."],
		"robbed": ["Who was watching the stores? Bring him here.", "I looked at the road in front of me and never behind. That's my fault.", "Then we eat what we're carrying."],
		"untaken": ["He didn't come. Shut the gate and get the men something to eat.", "Three nights in a ditch for nothing. Up, all of you.", "He smelled it. I'd think less of him if he hadn't."],
		"off": ["Both towns are ours. Dig the ditch and set the watch.", "It's done. Nobody drinks until the walls are manned.", "That's what we came for. Now we keep it."],
		"off_trap": ["I don't care for ambushes. My tribunes talked me into it.", "Stop there. They've had enough.", "My father would have called that a trick. He'd have used it, too."],
		"throw_win": ["They walked here on empty stomachs and still won. See that they're fed.", "That's one. Now we go and get the rest back."],
		"throw_fail": ["They did all I asked. It's my name on it.", "Bring in the wounded. I'll go and see him myself."],
		"herald": ["Rome doesn't ask. I'm here, though.", "The Senate doesn't know I've come. Say what you want.", "I have two sons in that army. What are your terms?"],
		"signed": ["It's written. Rome keeps what it writes.", "Give me the pen. I won't have a clerk do it.", "I'll carry it home myself. If they want to shout at somebody I'll be there."],
		"his_terms": ["You came yourself. I'll remember that while I write it.", "Read it before you sign. I would.", "It's the same as I'd have offered you in the spring."]},
	"ptolemy": {
		"burned": ["The king did that to Thebes when he was twenty one. You'll think of {town} more than you expect to.", "They sang very well in {town}. I'd written that down before you came.", "I'll put {town} in the book, with your name next to it."],
		"burns": ["{town} gave us its word and then it gave it to you. The king doesn't like that.", "We left one house standing in {town}. They say a poet lived in it.", "I don't enjoy it, {me}. I'm told that isn't an excuse."],
		"beaten": ["I'll have to write that down. I'll leave out the part where I fell over.", "The king watched it. He asked if you were looking for work.", "That was a good one. My ear's still ringing."],
		"beat": ["You'd have had me ten years ago. So would most people.", "I was at Tyre, and at the Hydaspes. You mustn't take it to heart.", "Go home and lie down. I'll put in the book that it was close."],
		"met": ["I've had better mornings.", "Well. That wasn't how I drew it.", "You may put me down as disappointed."],
		"held": ["He sat still. I didn't think he had it in him.", "Somebody over there can count days as well as I can.", "We asked them nicely for nearly a week."],
		"robbed": ["That's how I'd have done it.", "I did wonder where he'd got to.", "I left somebody in charge of that. I'd like a word with him."],
		"untaken": ["Three days behind a hill, and he went somewhere else.", "You can all stand up now.", "I thought the open gate was rather good."],
		"off": ["That went the way I said it would. I'd write down the date.", "Two towns. I'll take the one with the better beds.", "Send to the king. Leave out how close it was."],
		"off_trap": ["I'd been lying behind that town since yesterday. I was about to give up.", "He did stop and look at the gate. I'll give him that.", "I've had that done to me. It's better from this side."],
		"ashore": ["The king's thrown his spear. We'd better go and stand round it.", "Nobody drowned. I'll call that a landing.", "So this is Sicily. It was flatter on the map."],
		"throw_win": ["I'd have put money against that, and I planned it.", "The king wanted to lead it himself. I shall be hearing about it for years."],
		"throw_fail": ["That was all of it. I did say so to the king.", "Well, nobody can say we kept anything back."],
		"herald": ["He says he's been dead, and he didn't care for this any better.", "The king would have come himself. He's busy not admitting it.", "I was told to be proud about this. Shall we take that part as done?"],
		"signed": ["By tomorrow he'll be saying it was my idea.", "I've signed worse. I was younger.", "Good. I was running out of ways to tell him."],
		"his_terms": ["The king would have let you off lighter. That's why he sent me.", "It's not a long list. He wanted a longer one.", "I left out the part where you say you're sorry."]},
	"sosistratus": {
		"burned": ["I had cousins in {town}. I'll find out tonight how many.", "You burned a Greek town. I didn't think I'd be the one to have to point that out.", "Leave some of the island standing. I have to live here when you've gone."],
		"burns": ["{town} is paying my mercenaries this month.", "I'll say it was the Celts. People always believe that.", "{town} never liked me. It's quiet there now."],
		"beaten": ["Half the Six Hundred were watching. They looked pleased.", "I had a better sword arm before I went into politics.", "Enjoy it. I've been thrown out of this city by better men and I came back."],
		"beat": ["That one's going up on a vase.", "Were you looking for the sun? It was behind me.", "I haven't enjoyed a morning so much since they made me a general."],
		"met": ["Get them inside the walls. Any walls.", "Don't tell the city today. Tell them tomorrow, after the market.", "The Six Hundred gave me those men. I'd better think what to say."],
		"held": ["He won't come out. I wouldn't either.", "He sat behind a wall and waited. That's how we do it.", "I promised the assembly those towns. Let's go home slowly."],
		"robbed": ["They let him in? They let me in too, once.", "Somebody left a gate unlocked. Find out who his friends are.", "If anyone in the city asks, it was mostly onions."],
		"untaken": ["Nobody in Sicily trusts an open gate.", "He looked at it and went away. Shut it.", "Then I'll have to find something he does want."],
		"off": ["Have it read out in the agora. Both towns, by name.", "Timoleon had a crowd on the quay for less than this.", "Both of them, and the walls still up. Give the men some wine."],
		"off_trap": ["The Athenians were sure of themselves too.", "That's the oldest trick in the city and it still works.", "Enough. Let them pick up their wounded."],
		"throw_win": ["Send a runner home. They can stop packing.", "The Six Hundred told me not to try it. I'll read that letter out loud."],
		"throw_fail": ["Those were their sons. I'd better be the one who tells them.", "That was the whole city out there. There isn't another one."],
		"herald": ["Half of Syracuse will want me dead for this.", "I came at night so nobody would see me on the road. Let's be quick.", "The other half of Syracuse wanted me to ask you a month ago."],
		"signed": ["There. Now I have to get home before the news does.", "Put my name first. They'll want to know who to blame.", "I'll have the stone cut small."],
		"his_terms": ["I won't make a speech. I've had to sit through too many.", "Syracuse has seen worse terms than these. I've got some of them at home.", "Sign it and go, before the assembly thinks of something else."]}}

## what he sends to say to you, by a herald
const WORD := {
	"hamilcar": {
		"to_throw_capital": ["The Council wants to know what I've done with its army. I'm bringing it to {town}. All of it.", "I have one army left and I've paid it in advance. You'll see it at {town}. Send the children out."],
		"to_throw_town": ["I was at {town} before you ever saw this island. I'm coming back, with every man I have.", "Everything I can still pay for is on its way to {town}. I wanted you to have a day's notice."],
		"to_throw_general": ["Every man I have is coming to find you, {me}. I'd sooner lose to somebody I had met.", "You've beaten my captains, {me}. Now I'd like you to try me. Every company I have is coming."],
		"begun": ["The Council has voted me more silver. I'd sooner you heard that from me than from a spy.", "I have bought everything there was to buy at {town}. Come and look at the bill.", "My clerks are working late. You'll have seen the lamps at {town}."],
		"to_met": ["Take up your dead, and let me take up mine. After that I owe you a harder day.", "That was well fought. I've told the Council so, and they didn't thank me for it."],
		"to_held": ["Whoever holds {aim} for you is worth his pay. Tell him I said it.", "I've called my men back from {aim}. They were hired by the day."],
		"to_robbed": ["The clerk you took at {town} has a wife in Carthage. Send him back when you can spare him.", "I've counted what you left me at {town}. It didn't take long."],
		"to_untaken": ["You didn't care for the open gate at {town}. I'd have kept my men out of it too.", "My men lay three nights in a ditch at {town} for you. They'd like to know who warned you."],
		"to_off": ["I hold {aim} now and nobody inside was harmed. You have my word on it.", "I mean to trade at {aim}. Your merchants can come and go as they did before."],
		"to_trap": ["Your men at {town} were brave about it. Come for your dead tomorrow. Nobody will shoot.", "I left a gate open at {town} and your men came in. I'm sorry about the ones in front."]},
	"postumius": {
		"to_throw_capital": ["I won't sit in a corner until my year is out. I'm coming to {town} with every man who can walk.", "I have told the Senate I'll dine in {town} or not come home. We march at first light."],
		"to_throw_town": ["I'm coming for {town}, and I'm bringing everybody. I thought you should hear it from me.", "My men were born to walk a long way and complain about it. They're walking to {town}. All of them."],
		"to_throw_general": ["I'm coming to find you, {me}. I have every company with me and I won't be stopping on the way.", "It ought to be settled between the two of us, {me}. I'll bring my army and you bring yours."],
		"begun": ["I have a few months of my year left and a use for them. You'll see it before long.", "I don't hide things well. There's work going on at {town}, and you'll find out what it is.", "My men have been told to be ready. I'd want to be told, so I'm telling you."],
		"to_met": ["You beat them fairly. I have more, and they've asked to come.", "I knew most of those men by name. I'd be glad of a day to bury them."],
		"to_held": ["Your men at {aim} stood where they were put. I made mine take a good look at them.", "I said I'd have {aim} by now. I was wrong about your men."],
		"to_robbed": ["My stores at {town} were badly guarded and you saw it. The tribune has been spoken to.", "My soldiers are eating barley because of you. They ask me every day when they can call on you."],
		"to_untaken": ["You didn't come in at {town}. I've sent the men back to their tents and I think the better of you.", "The gate at {town} is shut again. I won't try that on you a second time."],
		"to_off": ["I told my men we'd have {aim}, and we have. Your wounded are being looked after.", "We're digging in at {aim}. I expect you'll come. I would."],
		"to_trap": ["Your men at {town} were surrounded and it still took us all day. You can tell their families that.", "I'd sooner have met you in the open. Your dead at {town} are under a guard until you send for them."]},
	"ptolemy": {
		"to_throw_capital": ["The king has run out of patience and we've run out of towns. We're all coming to {town}.", "We're coming to {town} tomorrow, every one of us. I advised against it. I'm coming too."],
		"to_throw_town": ["We would like {town}, please. There are a good many of us and we're all coming to ask.", "The king keeps pointing at {town} on the map. We march tomorrow, all of us, so that he'll stop."],
		"to_throw_general": ["The king would like to meet you, {me}. He's sending the whole army to fetch you.", "I've to bring you in, {me}. I said it would take everybody, so I've been given everybody."],
		"begun": ["I'm told you've been asking what is under the canvas at {town}. It's cheese.", "The king sends his regards. He's in a very good mood, and I'd worry about that if I were you.", "There's a great deal of carting going on at {town}. I only mention it because you'll have noticed."],
		"to_met": ["The king wants to know who led your men. I said I'd ask.", "I've had to write down that you beat us. I used a short sentence."],
		"to_held": ["I'm writing this war down, and I'll have to put in that you held {aim}.", "We've gone home from {aim}. The king says he never wanted it, and nearly kept a straight face."],
		"to_robbed": ["If you've found a box of letters at {town}, they're private. Keep the wine.", "I've seen that done to Persians. I'd never had it done to me."],
		"to_untaken": ["It took me two days to make the gate at {town} look careless. I thought you'd like to know.", "Nobody came to {town}. We'd swept the road and everything."],
		"to_off": ["We have {aim}. The king thinks it was all his own idea, so please don't mention me.", "We're in {aim}. The people have been very polite, and I've had the well looked at."],
		"to_trap": ["It's an old trick, the one at {town}. I'd rather hoped you knew it.", "Your dead at {town} have been washed. Send who you like for them, nobody will trouble him."]},
	"sosistratus": {
		"to_throw_capital": ["The assembly voted last night. Every man with a shield is coming to {town}. I voted for it.", "My city would sooner lose at {town} than wait at home. We march tomorrow, all of us."],
		"to_throw_town": ["Syracuse wants {town}, and it has stopped asking me politely. We're all coming.", "I have promised them {town}. There's nobody left in the city but the old men."],
		"to_throw_general": ["They tell me the whole war is you, {me}. I'm bringing the city to have a look at you.", "I'm coming for you, {me}. I've told everybody where I'm going, so I can't very well turn back."],
		"begun": ["The Six Hundred have agreed on something for once. You won't enjoy it.", "Half of Syracuse knows what I'm doing at {town}. I'm surprised nobody has sold it to you.", "I made a speech about you and they cheered. Now I have to do something."],
		"to_met": ["There'll be funerals in the city all week. Tell your men they fought well.", "You broke the best I had out there. It's a large city, and I'll find others."],
		"to_held": ["I promised them {aim} and you wouldn't let go of it. Who commands there? I'd like him myself.", "My men are back from {aim} and they speak well of yours. I've asked them to do it indoors."],
		"to_robbed": ["My stores at {town} are on your tables. I've told the assembly it was rats.", "Somebody opened a door for you at {town}. I know his family. Don't pay him twice."],
		"to_untaken": ["You stayed out of {town}. The Athenians wouldn't have.", "You saw an open gate and thought about it first. We could use you in the assembly."],
		"to_off": ["From today {aim} will vote with Syracuse. Nobody was thrown out of his house.", "I was cheered on the quay for {aim}. It doesn't happen often, so I thought I'd tell you."],
		"to_trap": ["They'd shut the gate at {town} before I could say stop. You can come for your dead.", "I'm not proud of what we did at {town}. The city is, and I have to live there."]}}
## which of his moments he sends word about
# ------------------------------------------------------------------ the first days

const EARLY := {
	"alexander": {"ashore": [
		"I've sand in everything and I haven't been this happy in a year. Find me a town, {me}.",
		"I fell asleep in the boat and woke up in Sicily. Go and get us a town, {me}. One with a bath."]},
	"ptolemy": {
		"town": [
			"I've put {town} on the king's list. He read it twice and asked me what comes next.",
			"The king wants to see {town}. I said it's like the others and he's sent for his horse."],
		"canvas": [
			"The merchants at {town} won't tell me what he's buying. I offered them good money, too.",
			"Do send a man to look at {town}. The king has guessed four times and he wants to know if he's won."],
		"sight": [
			"We can see your men from the king's tent. They look very tidy. I'm sorry about all this.",
			"That's you across there, {me}, isn't it? The king waved. I don't suppose you saw."],
		"later": [
			"The king asks after you at supper, {me}. I tell him you're being difficult and he's delighted.",
			"I'm writing up this week, {me}. You come out of it rather well. I may have to change that."]},
	"hamilcar": {
		"sight": [
			"My sentries can see your men, {me}. There's good water on my side, if you'd care to surrender.",
			"So that's your army. I'd been told there were more of you, and I paid for that report."],
		"later": [
			"The Council has written to ask what you're like, {me}. I've told them you get up early.",
			"I'd hoped you would be gone by now, {me}. I only hired the horses for a week."]},
	"postumius": {
		"sight": [
			"I've had a look at you, {me}. Your men keep a good line. So do mine.",
			"My scouts have found you, {me}. I'd have been disappointed if you had been hiding."],
		"later": [
			"I've written to my sons about you, {me}. The younger one wants to know if you're tall.",
			"You're still here, {me}, and so am I. My centurions had a bet on it."]},
	"sosistratus": {
		"sight": [
			"Is that all you've brought, {me}? I turned out the whole city guard to look at you.",
			"I can see your men, {me}. Half my council is up on the wall asking which one is you."],
		"later": [
			"Two of my council want to make peace with you, {me}. I've got them carrying baskets.",
			"They're betting on you in the market, {me}. I've had the bookmaker arrested."]}}
const NEAR := 7                  ## he has seen you when two companies are this close
const EARLY_DAYS := 12           ## after this nobody starts introducing himself

const SENDS := {"canvas": "begun", "met": "to_met", "held": "to_held", "robbed": "to_robbed", "untaken": "to_untaken", "off": "to_off", "off_trap": "to_trap"}

## one of his officers at the table, when he can't be there himself
const DEPUTY := {
	"herald": ["You have {him}, so they sent me. We'd like to know what you want for peace.", "Nobody has slept since you took {him}. The men want to go home and so do I.", "{him} would have put this better. We've had enough."],
	"signed": ["I'll take it back to them. Nobody will argue.", "I've never signed anything before. Is that all there is to it?", "Will you let {him} go home now?"],
	"his_terms": ["We want {him} back first. The rest is written down.", "{him} wrote these before you took him. I haven't changed anything.", "I was told to read it out slowly and not to argue."]}

## and when he isn't your prisoner but swore after the last war to stay at home
const AT_HOME := ["{him} kept his oath and stayed at home, so you'll have to make do with me. We want peace.", "The men want to go home. {him} is there already and they've noticed."]
## and when he gave himself to the dead, and they took him (Once)
const AT_REST := ["We buried {him} where he fell. I've come to ask what you want for peace.", "{him} did his part. The rest of us have had enough of doing ours."]

## the officer from the baggage, answering
const OFFICER := {
	"where": ["He wants {towns}. I was to bring up the bread.", "{towns}. I saw it on his map.", "He never tells us why. He told us where, though. {towns}."],
	"next": ["When this one's done he means to {means}. He's talked of nothing else.", "I heard him with his captains. Next he means to {means}.", "He always has another one ready. He means to {means}."]}
## his captains (WarCaptains), over their own heads. cap_town and cap_again come before the first turn, when they've led against you before
const CAPTAIN := {
	"cap_new": ["My name's {cap}. You may as well know who it is.", "I'm {cap}. They've given me the front today.", "{cap}. I asked for this one."],
	"cap_back_flank": ["You came at my side last time. There's a friend of mine standing there now.", "I've got somebody on my left today, and somebody on my right."],
	"cap_back_missile": ["Every man of mine has an ox hide over his shield. Shoot as much as you like.", "I picked your arrows out of my shield for two days. I've brought a thicker one."],
	"cap_back_charge": ["I've been ridden over once. The spears stay down this time.", "We've been practising standing still. The men hate it."],
	"cap_back_grudge": ["I'm looking for {by}. We've met.", "I've got something to settle with {by}. The rest of you can stand aside."],
	"cap_away": ["I'm still on my feet. You'll be seeing me.", "Not today. Which way is the town?", "That's enough for one day. I'll be back."],
	"cap_town": ["You signed for {town}. I was born there.", "My mother lives in {town}. She'd like to know what you wanted it for."],
	"cap_again": ["You and I have done this before. I've had the winter to think about it.", "They asked who had fought you last time, and I put my hand up."],
	"cap_freed": ["You're sending me home? Then I'll see you next time.", "I didn't expect to be walking back. I'll remember who let me."],
	"cap_kept": ["So I stay. Somebody tell my men where I am.", "I thought you might say that. Is there anything to read?"]}
const MEANS := {"cut": "cut the island in two", "starve": "starve your capital", "coast": "take the coast", "bleed": "draw you into a trap"}

# ------------------------------------------------------------------ the towns, the first time each is ours

const GIFT := {
	"Akragas": ["They bury their racehorses here, with headstones. I'll take the live ones.", "They sent three hundred white horses out to meet a runner once. Let's see the stables."],
	"Henna": ["There's wheat right up to the walls. Nobody goes hungry now.", "They say wheat grew here before it grew anywhere. There's certainly enough of it."],
	"Syracuse": ["The arsenal's ours. I've been on the other end of what they make in there.", "Dionysius had his first catapults built in this yard. It still smells of glue."],
	"Panormus": ["All harbour. That's what the name means, and they weren't lying.", "You could float the whole fleet in here and never touch an oar."],
	"Messana": ["That's Italy over there. You can count the goats.", "Whoever sits here says who gets through."],
	"Himera": ["Hot water, straight out of the ground. I may not leave.", "They say the nymphs heated it for Heracles. Wounded men go in first."],
	"Segesta": ["All that silver, and it's real this time. I bit one.", "They've counted it twice. It belongs to the temple, or it did."],
	"Lilybaeum": ["I've looked down into that ditch. I'm glad to be on this side of it.", "Dionysius never got in here. I'm going to walk all the way round the inside."],
	"Gela": ["This is where they talked each other out of a war. Keep the benches.", "Aeschylus is buried here. The stone says he fought at Marathon and leaves out the plays."],
	"Selinus": ["There's a temple column up in the quarry, half cut. They left it the day Hannibal came.", "All this stone cut and never used. We'll use it."],
	"Katane": ["They've had Charondas's laws here longer than anyone can remember. Leave them be.", "The fields are all ash, and look at those vines."],
	"Leontini": ["Gorgias came from here. He talked Athens into a war for them.", "It's a small place. One man from here could talk anybody into anything."],
	"Tauromenion": ["Dionysius came up here in the snow and they threw him back down. I can see how.", "My knees say nobody takes this place by surprise."],
	"Kamarina": ["They have a saying about that marsh. Don't touch it.", "Smell that. It's as good as a wall, that marsh."],
	"Morgantina": ["Try the wine. Go on, that's an order.", "They've a grape here nobody else has. I've had the cellars counted."],
	"Entella": ["The Campanians came here as guests once and kept the town. Count the spoons.", "They'll fight for anybody who pays. So we'd better pay."],
	"Agyrion": ["They starved a whole army from these hills once. The old men still know the paths.", "Heracles left his footprints in the rock here. So did his cows."],
	"Kentoripa": ["You can see half the island from up here, and him in it.", "Find me whoever has the best eyes and give him a stool up here."],
	"Kale Akte": ["Fair Shore, they call it. Ducetius came home from exile and built it.", "An oracle told Ducetius to settle here. He was the only one who heard it."],
	"Herbita": ["They had too many poor men here once, so they went and founded a town for them.", "Archonides built a city with stragglers and beggars. I've got plenty of those."],
	"Hippana": ["The goats here use roads I can't even see.", "Get the shepherds in. They know a way over everything."],
	"Makella": ["That was a hard little town. Buy those men a drink.", "They don't let people in, as a rule."],
	"Heraclea": ["Dion came ashore here with five thousand spare suits of armour. People remember that.", "The last man who landed here brought presents. We'd better do the same."],
	"Solus": ["You'd see a fishing boat from this headland.", "Put somebody up on the headland with a fire and a loud voice."],
	"Thermae": ["Agathocles was born here, the potter's boy. He'll have a friend on every gate.", "A man at the baths tells me he can open any door on the island. He named a price."],
	"Halicyae": ["They turned out with their own spears. They'd sooner look after themselves.", "Leave them their own captain. They won't listen to one of ours."],
	"Iaitas": ["Nobody's getting a ram up here. Nobody's getting a donkey up here.", "I lost count of the steps. Whoever wants it back can climb them."],
	"Motya": ["One road in, and water on both sides of it.", "They cut this causeway themselves once, to keep Dionysius out."]}
## and at Segesta, when the silver turns out not to be theirs
const BORROWED := ["Half these plates have another town's mark on the bottom.", "They did this to Athens too. It's borrowed."]

# ------------------------------------------------------------------ which line

static var path := "user://war-talk.json"
static var from := 0             ## wars begun before this one. War.create copies it into the state

static func fresh() -> Dictionary: return {"from": from, "turn": 0, "A": 0, "B": 0, "gifts": []}

## the player begins another war, or this one over again: everybody starts further down his list. Main calls it
static func another_war() -> void:
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	from = int(o.get("wars", 0)) if o is Dictionary else 0
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"wars": from + 1}))

## who speaks for you: the officer of Macedon, or the power's own leader
static func lead(w: War) -> String: return str(w.state.lead) if str(w.state.lead) != "" else "menon"
static func foe(w: War) -> String: return War.FAC[w.state.foe].boss

static func _choices(w: War, moment: String, args: Dictionary) -> Array:
	var mac: bool = w.state.pfac == "mac"
	if moment in WAR_ONLY_MAC and not mac: return []
	if WORD.hamilcar.has(moment): return WORD[foe(w)][moment]
	if DEPUTY.has(moment) and away(w):
		if Once.given(w, "B"): return AT_REST if moment == "herald" else DEPUTY[moment].filter(func(t: String) -> bool: return not "{him}" in t)
		if Peace.due(w, "oath") != "A": return DEPUTY[moment]
		return AT_HOME if moment == "herald" else DEPUTY[moment].filter(func(t: String) -> bool: return not "{him}" in t)
	if moment in ENEMY:
		var L: Dictionary = HIS[foe(w)]
		return L[moment + "_other"] if not mac and L.has(moment + "_other") else L.get(moment, [])
	if moment == "ask" and not mac: return HIS[lead(w)]["herald" if w.state.foe == "mac" else "herald_other" if HIS[lead(w)].has("herald_other") else "herald"]
	if mac and moment in KINGS: return KING[moment]
	if OFFICER.has(moment): return OFFICER[moment]
	if CAPTAIN.has(moment): return CAPTAIN[moment]
	if moment == "gift": return BORROWED if args.get("town", "") == "Segesta" and w.state.gifts.borrowed else GIFT.get(args.get("town", ""), [])
	var M: Dictionary = OURS.get(moment, {})
	return M.get(lead(w), M.get("any", []))

## he is your prisoner, or he swore to stay at home, so somebody else has to do his talking
static func away(w: War) -> bool: return War._i(w.state.generalDown.B) < 0

static func _who(w: War, moment: String) -> String:
	if DEPUTY.has(moment) and away(w): return "deputy"
	if WORD.hamilcar.has(moment): return foe(w)
	if moment in ENEMY: return foe(w)
	if moment in OFFICER: return "officer"
	if w.state.pfac == "mac" and moment in KINGS: return "alexander"
	if moment in ["our_general", "our_general_taken"] or CAPTAIN.has(moment): return "captain"
	return lead(w)

## how many times this moment has come up before in this war. Asked again on the same turn, it hasn't come up again
static func _count(w: War, moment: String) -> int:
	var T: Dictionary = w.state.talk
	var x: Array = T.get(moment, [0, -1])
	if War._i(x[1]) != w.battle.turn:
		x = [War._i(x[0]) + (1 if War._i(x[1]) >= 0 else 0), w.battle.turn]
		T[moment] = x
	return War._i(x[0])

static func line(w: War, moment: String, args := {}) -> Dictionary:
	var L := _choices(w, moment, args)
	if moment == "had":
		args = {"town": Peace.had(w)}
		if args.town == "": return {}
	if L.is_empty(): return {}
	if not w.state.has("talk"): w.state.talk = fresh()
	# two at a time from one war to the next, since most moments come up twice in a war
	var t: String = L[(War._i(w.state.talk.get("from", 0)) * 2 + _count(w, moment)) % L.size()]
	var c := _who(w, moment)
	if c == lead(w) and Once.given(w, "A"): return {"c": "captain", "n": w.leader("A"), "t": t.format({"H": w.leader("A"), "me": w.leader("A"), "him": w.leader("B"), "towns": _list(args.get("towns", [])), "means": MEANS.get(args.get("kind", ""), "")}.merged(args, true))}
	var more := {"H": w.battle.hero_name, "me": w.battle.hero_name, "him": DB.boss(foe(w)).n, "towns": _list(args.get("towns", [])), "means": MEANS.get(args.get("kind", ""), "")}
	return {"c": "captain" if c == foe(w) and w.taken_general("B") else c, "n": _name(w, c), "t": t.format(args.merged(more, true))}

static func _name(w: War, c: String) -> String:
	match c:
		"officer": return str(w.state.officer) if str(w.state.officer) != "" else "A captured officer"
		"captain": return "Captain"
		"deputy": return w.leader("B")
		"alexander": return "Alexander"
	return w.battle.hero_name if c == lead(w) else w.leader("B") if c == foe(w) else str(DB.boss(c).n)

static func _list(names: Array) -> String: return " and ".join(names)

# ------------------------------------------------------------------ over his head

## say it on the field, over whoever says it. False when there's nobody to say it, or enough has been said this turn
static func say(w: War, moment: String, args := {}) -> bool:
	if w.state.why != "" and not moment in ENEMY: return false
	_send(w, moment)
	if not w.state.has("talk"): w.state.talk = fresh()
	var T: Dictionary = w.state.talk
	if War._i(T.get("turn", 0)) != w.battle.turn: T.turn = w.battle.turn; T.A = 0; T.B = 0
	var side := "B" if moment in ENEMY else "A"
	if moment == "gift":
		if args.town in T.get("gifts", []) or War._i(T.A) > 0: return false
	if War._i(T[side]) >= MOST: return false
	var l := line(w, moment, args)
	if l.is_empty(): return false
	var u := _speaker(w, side, moment)
	if u == null: return false
	# with your general away it's one of the captains who has something to say
	if side == "A" and not u.hero: l.c = "captain"
	T[side] = War._i(T[side]) + 1
	if moment == "gift": T.get_or_add("gifts", []).append(args.town)
	w.battle.emit("word", {"id": u.id, "c": l.c, "text": l.t})
	return true

## what one of his captains says: {c: his face, n: his name, t: the words}
static func captain_line(w: War, moment: String, c: Dictionary, args := {}) -> Dictionary:
	var l := line(w, moment, {"cap": c.name, "by": c.by.get("n", "you")}.merged(args, true))
	if l.size(): l.c = c.face; l.n = c.name
	return l

## and says it on the field, from the company he leads or runs with
static func captain(w: War, moment: String, c: Dictionary, u: Unit) -> void:
	if w.state.why != "": return
	var T: Dictionary = w.state.talk
	if War._i(T.get("turn", 0)) != w.battle.turn: T.turn = w.battle.turn; T.A = 0; T.B = 0
	if War._i(T.B) >= MOST: return
	var l := captain_line(w, moment, c)
	if l.is_empty(): return
	T.B = War._i(T.B) + 1
	w.battle.emit("word", {"id": u.id, "c": l.c, "n": l.n, "text": l.t})

# ------------------------------------------------------------------ by herald

## something of his has begun or ended, and he'll have a word to say to you about it in the morning
static func _send(w: War, moment: String) -> void:
	if not SENDS.has(moment): return
	var S: Dictionary = w.state.scheme
	var names: Array = S.targets.map(func(i: Variant) -> Dictionary: return w.town_at(w.battle.map.cells[int(i)]))
	# the town he didn't get, when he was kept out of one
	if moment == "held": names = names.filter(func(t: Dictionary) -> bool: return t.get("side", "") != "B").slice(0, 1)
	var base := w.town_at(w.battle.map.cells[War._i(S.base)]) if War._i(S.base) >= 0 else {}
	if not w.state.has("talk"): w.state.talk = fresh()
	w.state.talk.due = {"m": SENDS[moment], "town": base.get("name", ""), "aim": _list(names.map(func(t: Dictionary) -> String: return t.get("name", ""))), "turn": w.battle.turn}

## the start of your turn. A herald come to ask for peace says enough for one morning
static func morning(w: War) -> void:
	var T: Dictionary = w.state.get("talk", {})
	var due: Dictionary = T.get("due", {})
	if due.is_empty(): _early(w); return
	T.erase("due")
	T.sent = w.battle.turn
	if w.state.why != "" or away(w) or Peace.offers(w) or War._i(due.turn) < w.battle.turn - 1: return
	var l := line(w, due.m, {"town": due.town if due.town != "" else "?", "aim": due.aim if due.aim != "" else "?"})
	var u := _speaker(w, "A", due.m)
	# a line that wants a name it hasn't got is better not said
	if l.is_empty() or " ?" in l.t or l.t.begins_with("?") or u == null: return
	w.battle.emit("word", {"id": u.id, "c": l.c, "text": "%s sends word. “%s”" % [l.n, l.t]})
	w.battle.log_chron("%s sent you word by a herald. “%s”" % [l.n, l.t], "foe")

## what he'd send word about this morning, if he hasn't already: [who, moment, town]. The best first
static func _news(w: War) -> Array:
	var b := w.battle
	var T: Dictionary = w.state.talk
	var out := []
	var his := foe(w)
	var held: Array = w.towns_of("A").map(func(t: Dictionary) -> int: return War._i(t.i))
	if not T.has("mine"): T.mine = held          # the towns you began with
	if not away(w):
		if b.turn >= 8: out.append([his, "later", ""])
		for u in b.side_units("B"):
			if u.routed or b.side_units("A").all(func(o: Unit) -> bool: return HexMap.dist(o, u) > NEAR): continue
			out.push_front([his, "sight", ""])
			break
	if w.state.pfac == "mac":
		var won := held.filter(func(i: int) -> bool: return not T.mine.any(func(m: Variant) -> bool: return int(m) == i))
		if won.size(): out.append(["ptolemy", "town", w.town_at(b.map.cells[won[0]]).name])
		if T.has("canvas") and War._i(w.state.scheme.base) >= 0 and w.state.scheme.stage == "prepare" and not w.state.scheme.seen:
			out.append(["ptolemy", "canvas", w.town_at(b.map.cells[War._i(w.state.scheme.base)]).name])
		if b.turn >= 2 and b.turn <= 4: out.push_front(["alexander", "ashore", ""])
	return out.filter(func(x: Array) -> bool: return not x[1] in T.get("early", []))

## the people in this war let you hear from them in the first days: one a morning, each thing once, and only on a morning with
## nothing else in it
static func _early(w: War) -> void:
	var b := w.battle
	if b.turn == 2 and Reign.on(w) and OldField.grudge(w): return
	if b.turn < 2 or b.turn > EARLY_DAYS or w.state.why != "" or Peace.offers(w): return
	var T: Dictionary = w.state.talk
	if War._i(T.get("sent", 0)) == b.turn or War._i(T.get("turn", 0)) == b.turn and War._i(T.A) > 0: return
	var L := _news(w)
	var u := _speaker(w, "A", "")
	if L.is_empty() or u == null: return
	var x: Array = L[0]
	T.sent = b.turn
	T.get_or_add("early", []).append(x[1])
	var lines_: Array = EARLY[x[0]][x[1]]
	var t: String = lines_[War._i(T.get("from", 0)) % lines_.size()].format({"me": b.hero_name, "town": x[2]})
	var n := _name(w, x[0]) if x[0] != "ptolemy" or foe(w) == "ptolemy" else "Ptolemy"
	b.emit("word", {"id": u.id, "c": x[0], "text": "%s sends word. “%s”" % [n, t]})
	b.log_chron("%s sent you word. “%s”" % [n, t], "foe" if x[0] == foe(w) else "good")

static func _speaker(w: War, side: String, _moment: String) -> Unit:
	var b := w.battle
	if side == "B":
		return Scheme.general(w)
	var h := b.hero_of("A")
	if h: return h
	var best: Unit = null
	for u in b.side_units("A"): if not u.routed and u.cls != "siege" and u.t != "militia" and (best == null or u.lvl > best.lvl): best = u
	return best

## every line there is, for the tests: [[who, moment, words]]
static func all() -> Array:
	var out := []
	for m: String in OURS: for who: String in OURS[m]: for t: String in OURS[m][who]: out.append([who, m, t])
	for m: String in KING: for t: String in KING[m]: out.append(["alexander", m, t])
	for who: String in HIS: for m: String in HIS[who]: for t: String in HIS[who][m]: out.append([who, m, t])
	for who: String in WORD: for m: String in WORD[who]: for t: String in WORD[who][m]: out.append([who, m, t])
	for who: String in EARLY: for m: String in EARLY[who]: for t: String in EARLY[who][m]: out.append([who, m, t])
	for m: String in DEPUTY: for t: String in DEPUTY[m]: out.append(["deputy", m, t])
	for t: String in AT_HOME: out.append(["deputy", "herald", t])
	for m: String in OFFICER: for t: String in OFFICER[m]: out.append(["officer", m, t])
	for m: String in CAPTAIN: for t: String in CAPTAIN[m]: out.append(["captain", m, t])
	for town: String in GIFT: for t: String in GIFT[town]: out.append([town, "gift", t])
	for t: String in BORROWED: out.append(["Segesta", "gift", t])
	return out
