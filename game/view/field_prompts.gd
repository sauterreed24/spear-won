class_name FieldPrompts
extends PanelContainer
## Field prompts (port of src/82-hints.js). Each rule is explained once, on the field, the first time it
## matters, and at most one of them in a turn. A prompt never blocks play: it sits in a small panel under the top bar
## until Got it is pressed, the player does what it's about, or the turn ends. What will break the plan he has read
## always comes before it. Whatever he does without being told he is never told (did), and the first things to know
## aren't brought up late (LATEST). On the field it is one sentence (brief), and only what the
## player can use in the battle he is in (FIRST). The long version is in the manual (text). What has been shown is kept in its own small file,
## apart from any save. Nothing shows while the bot plays, in captures or in tests. Every prompt can be
## read again from the battle's pause menu (Field manual).

static var path := "user://field-prompts.json"
static var enabled := true        ## captures switch them off

const STORY := ["draw", "spear", "king", "throwon", "select", "command", "forecast", "look", "call", "bar", "breath", "press", "flank", "push", "standing", "momentum", "facing", "ability", "woods", "intent", "ground", "fatigue", "supplies", "weather", "chronicle", "quarters", "boat", "drill", "wagon", "lanes", "climbers", "volley", "bolting", "overwall", "ways", "eyes", "axe", "tablet", "fresh", "vow", "beside", "places", "halt"]
const WAR := ["walls", "canvas", "armybreak", "captive", "table", "herald", "money", "towns", "found", "skills", "siege", "supply", "envoys", "spend", "unrest", "ships", "sails", "maniples", "allin", "once", "ride", "hisride", "hisstones"]
## in War most prompts are the long version, since there is time to read. These come in the middle of things
const SHORT := ["walls", "canvas", "armybreak", "herald", "allin", "once", "ride", "hisride", "hisstones"]
## the chapter from which a prompt may come up, so the first battle isn't a lecture. Anything not here can come any time
const FIRST := {"flank": 1, "facing": 1, "push": 1, "momentum": 1, "intent": 1, "breath": 1,
	"ground": 2, "ability": 2, "woods": 2, "weather": 2, "standing": 2, "throwon": 2, "fatigue": 3, "supplies": 3, "chronicle": 99}
## the last turn on which these are still news
const LATEST := {"select": 2, "command": 3, "king": 4, "forecast": 4, "look": 4, "bar": 4, "weather": 3, "facing": 5, "intent": 5, "standing": 5}
## which of the ones waiting goes first: how to play at all, then what only this battle has, then him, then the rest
const RANK := ["places", "halt", "vow", "beside", "ways", "axe", "tablet", "fresh", "draw", "herald", "hisride", "hisstones", "ride", "armybreak", "allin", "once", "walls", "canvas", "climbers", "spear", "select", "quarters", "wagon", "drill", "boat", "lanes", "press", "volley", "bolting", "overwall", "look", "call", "forecast", "command", "standing", "king", "throwon", "flank", "push", "momentum", "intent"]
const ORDERS := 3                ## paid orders after which nobody needs to be told what command is
const TITLES := {
	"look": "What he's looking at", "call": "Saying what he's up to", "bar": "The two armies", "breath": "Getting their breath",
	"draw": "Drawing up", "spear": "The spear", "king": "The king rides", "throwon": "Throwing it on", "select": "Marching", "command": "Command", "forecast": "The forecast", "flank": "Flanks", "press": "Two sides at once", "push": "Driving them back", "standing": "Standing orders",
	"ability": "Special orders", "momentum": "Momentum", "facing": "Facing", "woods": "Woods", "intent": "Danger", "ground": "Ground", "fatigue": "Fatigue and relief",
	"supplies": "Supplies", "weather": "Weather", "chronicle": "The Chronicle", "quarters": "Quarters of Carthage", "boat": "The boat", "drill": "The silent drill", "wagon": "The wagon", "lanes": "Opening lanes",
	"places": "The ford and the gate", "halt": "Stopping", "vow": "Decius", "beside": "Taking him alive", "tablet": "The tablet", "fresh": "His reserve", "ways": "The six ways", "eyes": "Where they're going", "axe": "The axe",
	"climbers": "Up the wall", "volley": "The ships", "bolting": "Wounded elephants", "overwall": "Over the wall",
	"walls": "Over the walls", "canvas": "Under the canvas", "armybreak": "Two armies meet", "herald": "The herald", "allin": "The last throw",
	"once": "Once in a war", "ride": "One ride", "hisride": "The red road", "hisstones": "The stones",
	"table": "The table", "captive": "Your general taken", "money": "Money", "towns": "Towns", "found": "New cities", "skills": "Skills", "siege": "Walls and sieges",
	"maniples": "The maniples", "ships": "Ships", "sails": "Sails off the coast", "supply": "Supply", "envoys": "Envoys", "spend": "Spend the chest", "unrest": "Captured towns",
}

## what a prompt says on the field: one sentence. "" when there's no short way to say it
static func brief(k: String, b: Battle, touch := false) -> String:
	var H: String = b.hero_name if b else "Menon"
	var click := "Tap" if touch else "Click"
	var g := Plan.general(b) if b else null
	var him: String = g.name if g else "their general"
	match k:
		"canvas": return "\"He's buying something at %s and keeping it under canvas. Click the town and we'll guess what it's for, or get a company within %d hexes and see. Spoil it and it costs him more than a lost battle.\"" % [_canvas(b), _sight(b)]
		"armybreak": return "When two armies meet each of them has a bar, and the one that runs out breaks and runs. Hit it from two sides, or from behind, to get there sooner."
		"walls": return "You can wait for this town to give up, or this company can go over the walls today. It costs men, and they'll sack the place if %s isn't within %d hexes." % [H, Fall.NEAR]
		"allin": return "You can still win this. Call in every company and go for one thing he can't do without. %s his face at the top and choose Make your last throw." % click
		"once": return "There's one thing your power can do once in a war, and %s has the companies round him to do it now. %s him and you'll see it among his orders." % [H, click]
		"ride": return "They're ready to go. Pick them, and every line they could ride down is marked, with what it would do to whoever is on it."
		"hisride": return "The red road is where he rides next turn, straight through everyone on it. Step off it, or meet him with spears facing him and a friend right behind them, and he's stopped."
		"hisstones": return "The stones come down on the red hexes as his next turn begins, so be somewhere else when you end yours."
		"herald": return "He's had enough. Sign and the war is over on your terms, or send his man home and try for more."
		"draw": return "%s a company and then a blue hex to change where it stands, and press Begin battle when the line suits you." % click
		"spear": return "The first of your companies to end a march on the spear lifts the whole army, and the farther you throw it the more momentum it's worth."
		"king": return "Once a battle Alexander can charge straight through a line of the enemy, and the doctor thinks he has %d of those left in him for the whole campaign." % King.CHARGES
		"throwon": return "Once a battle the company standing at the spear can pull it out and throw it farther on, and whoever gets there next is paid again."
		"select": return "%s a blue hex to march there, or an enemy on a red one to see what a blow would do." % click
		"command": return "The gold pips are command, and an order costs 1 near %s and 2 farther away." % H
		"forecast": return "On the left is what you'll do to them, and on the right is what you'll get back."
		"look": return "%s %s to see what he's looking at, because whatever his plan is, it depends on that." % [click, him]
		"call": return "Once for each plan you can say what he's up to, and if you're right, breaking it costs his army %d morale where it would have cost %d." % [Plan.PRICE_READ, Plan.PRICE]
		"bar": return "The bar at the top is the heart left in the two armies, ours on the left, and the one that gets to nothing breaks and runs."
		"breath": return "A company with no enemy within %d hexes gets some of its men back every turn, so pull one out before it's finished." % Breath.NEAR
		"flank": return "A blow from the side does %d%% more and one from behind %d%% more, so keep your own line closed." % Battle.sides_said(b).slice(0, 2)
		"press": return "One of theirs has been struck, and another of yours can hit it from a different side this turn for %d%% more, which also breaks its heart faster." % roundi(Battle.PRESS * 100)
		"push": return "A hard enough blow drives them back a hex, and your men can step into the ground for nothing."
		"standing" when Ring.on(b): return "Up here the companies you give no orders to stay at their posts, and strike only what comes up beside them."
		"standing": return "Companies you give no orders to keep near %s and fight whatever comes close." % H
		"momentum": return "The blue diamonds are momentum, and they pay for %s's commands above End turn." % H
		"facing": return "A company guards the side it last marched or struck toward, and Face turns it on the spot for nothing."
		"ability": return "This company has an order of its own, under the numbers in the forecast or in the row at the bottom."
		"woods": return "Bows, slings and javelins can't reach through a wood unless they're on higher ground."
		"intent": return "Press Danger in the top corner to see every hex they can strike next turn."
		"ground": return "The arrows on the hexes show good ground for this company in green and bad ground in red."
		"fatigue": return "Tired men fight worse, and a fresh company beside them can take their place with Relieve."
		"supplies": return "What you bought in camp is on a company's card until it marches, and it costs command to use."
		"weather": return "Wet weather spoils shooting, slows the fords and puts out fires."
		"quarters": return "Every quarter you march into takes something away from Hasdrubal for good, and the name on the hex says which it is."
		"boat": return "Your sixth company is still in its boat, and once a turn it can row along the shore to draw a guard off his post, or land its men."
		"drill": return "A company of foot that stands a whole turn without marching or striking can Shout on the next, and riders within %d hexes shy back." % SilentDrill.REACH
		"wagon": return "They let the wagon go down the red road when your turn is over, so step aside, or give foot in its way the order Lock shields."
		"lanes": return "Foot can Open lanes in their ranks, and a chariot that charges them runs straight through, hurts nobody and is stuck behind you for a turn."
		"climbers": return "%s a company of foot and press Up the wall, and on turn %d they're inside the town with nobody the wiser." % [click, Climbers.COMES]
		"volley": return "Press Aim the ships, over End turn, and pick a hex, and the stones land on whoever stands there when your next turn begins, ours or his."
		"bolting": return "An elephant hurt below half its strength bolts straight away from whoever hurt it, over anyone in its path, so mind which side you strike from."
		"ways": return "%s the sign at the top of a path and the men there stand up or lie flat, and the Romans go where they see the fewest shields." % click
		"eyes": return "The two lines show where each consul goes when you end your turn, and they swing round as soon as he sees something he likes better."
		"vow": return "The white line shows whom Decius rides at next, so choose that company, press Let him by, and he goes through without a scratch."
		"places": return "End the turn with a company on the ford and another on the ground outside the gate, and each is worth one more every turn you stay."
		"halt": return "Nobody will stop this battle but you, so press Call them off, on the card at the left, while the army still has something in it."
		"beside": return "Get three companies onto the marked hexes beside Decius, by marching only, and they pull him off his horse alive."
		"tablet": return "The tablet on the left shows which kind of blow he's ready for, so hit him with one of the others and watch the arrow to see what he'd turn to next."
		"fresh": return "The yellow line on the ground runs to the end of his line you've hurt more, which is where his reserve will go, so hurt one end and win it at the other."
		"axe": return "There are Romans past the pines on this path, and the axe beside its sign brings the trees down behind them, so have somebody at the top first."
		"overwall": return "Once, from a hex beside the wall, the king can jump down inside, and if none of ours gets beside him within %d turns he's carried off hurt." % Leap.TURNS
	return ""

## the town whose square is covered
static func _canvas(b: Battle) -> String:
	var w: War = b.scenario as War if b and b.mode == "war" else null
	var t: Dictionary = w.town_at(b.map.cells[int(w.state.scheme.base)]) if w and int(w.state.scheme.base) >= 0 else {}
	return str(t.get("name", "the town"))

## how near you have to be to see into it
static func _sight(b: Battle) -> int: return Scheme.sight(b.scenario as War) if b and b.mode == "war" else Scheme.SCOUT

## the words of one prompt in the manual, for this battle. `b` may be null (the manual outside a battle)
static func text(k: String, b: Battle, touch := false) -> String:
	var H: String = b.hero_name if b else "Menon"
	var click := "Tap" if touch else "Click"
	match k:
		"draw":
			return "Before the first turn you choose who stands where. %s a company, then a blue hex to move it there or another company to change places. Look at their line first. Pikes want open ground in front of them and slingers want a hill behind. Danger shows what they can reach on turn 1. Press Begin battle when the line suits you." % click
		"walls":
			return "A company that has a town surrounded can wait for it to give up, or go over the walls with ladders and have it today. The card says how many men that costs. Once they're in there's no holding them, so they'll sack the place and burn it unless %s is within %d hexes. If he is, you decide what happens to the town: spare it, sack it, or give it back to its own people." % [H, Fall.NEAR]
		"spear":
			return "%s spear goes in ahead of the line before turn 1. The first of your companies to end its march on that hex gives every company %d morale, and brings you more momentum the farther it was thrown. If one of theirs ends its turn on it, your men lose %d and their general takes the momentum. A red dot marks a hex they could get to next turn. Rest the pointer on a hex to see what it's worth." % ["The king's" if not b or b.mode == "story" else "Your", KingSpear.LIFT, KingSpear.DROP]
		"king":
			return "Alexander rides with the Companions and costs no command. He stays where he is until you tell him otherwise. Once a battle, before he has moved, he can charge up to %d hexes straight through every company in a line, and nobody strikes back. The doctor thinks he has %d charges left in him for the whole campaign. One more after those would kill him." % [King.REACH, King.CHARGES]
		"throwon":
			return "This company is standing at the spear. Once a battle it can pull it out and Throw it on, up to %d hexes nearer the enemy. Whoever reaches it next is paid all over again. Until you do, your companies fight %d%% harder within %d hexes of where it stands, so it's worth asking whether you need it farther on." % [KingSpear.FAR, roundi((KingSpear.HARD - 1.0) * 100), KingSpear.ROUND]
		"select":
			return "The blue hexes are where this company can march. %s one and they go%s. You can take a march back with Undo march if it showed you nothing new. Enemies on red hexes are in reach. %s one to see the forecast, then press Strike." % [click, " (tap it once to see the path and again to march)" if touch else "", click]
		"command":
			var rad: int = b.cmd_radius() if b and b.hero_of("A") else 2
			return "Every order costs command, the gold pips in the corner. A company within %d hexes of %s costs 1, and one farther out costs 2. %s's own orders are free, and each card says what its company costs. Command you don't spend becomes momentum, which pays for %s's commands." % [rad, H, H, H]
		"forecast":
			return "It shows the damage you deal and what they strike back with, and the chance that either company is destroyed. The blow lands somewhere in the range shown, so a 64% chance to destroy them still fails about a third of the time. Anything that helps or hurts the blow is listed under the numbers."
		"look":
			return "An enemy general settles on a plan and carries it out over three turns or more. %s him to see where he's looking. It is always the thing the plan depends on, a company or a piece of ground, and he can't help it. Spoil that and the plan is gone. His army loses morale, and he gives no command on his next turn." % click
		"call":
			return "%s him and you can also say which of the five plans it is, once for each plan. If you're right you gain 1 momentum, the thing it depends on is ringed on the ground, and breaking it costs his army %d morale where it would have cost %d. His surprise also does you less harm if it comes, %d morale and not %d. If you're wrong he gains 1 momentum. The Library has a page on each of the five." % [click, Plan.PRICE_READ, Plan.PRICE, Plan.SHOCK_READ, Plan.SHOCK]
		"bar":
			return "The bar at the top is the heart left in the two armies. It goes down when companies are lost or run, when they're struck from the side, when the camp or the spear is taken, and when a plan goes wrong. The army that gets to nothing breaks, and so does one with a single company still fighting. Killing the general costs his army %d, but it doesn't win the battle by itself. The red diamonds under it are what their general has saved up for his commands. %s." % [Army.LORD, "Tap either one to read more" if touch else "Rest the pointer on either one to read more"]
		"breath":
			return "A company with no enemy within %d hexes when its turn begins gets back %d%% of its full strength, until it has %d%%, and %d morale with it. The same goes for his. Pull a mauled company out of the line while there's something left of it, and go after his before they've had time to rest." % [Breath.NEAR, roundi(Breath.BACK * 100), roundi(Breath.MOST * 100), Breath.HEART]
		"flank":
			return "Strike a company from the side for %d%% more damage, and from behind for %d%% more. A pike phalanx suffers worse, %d%% and %d%%. A company with friends beside it defends better, so keep your own line closed." % Battle.sides_said(b)
		"press":
			return "A company struck hand to hand from a second side in the same turn takes %d%% more damage and loses a lot of heart. From a third side it is worse. The forecast says so when it counts. Shots don't count toward it, and locked shields and open ranks don't suffer from it. The same goes for your own men." % roundi(Battle.PRESS * 100)
		"push":
			return "A hard enough blow drives a company back one hex, and the forecast tells you when it will. Your men can then step into the ground for free or hold their line. If the blow destroys the company, two momentum lets your men charge on through the gap and strike again. Friends standing right behind a company hold it up. So do walls and a braced front. Men with no room behind them lose heart instead. All of it works on your own line too."
		"standing" when b != null and Ring.on(b): return brief(k, b, touch)
		"standing":
			return "Companies you leave without orders still act when you end the turn. They keep near %s%s and strike what comes close when it pays. They won't cross a river alone or start a fight they'd lose, and a badly hurt one hangs back.%s" % [H, "" if b and b.mode == "war" else " or the companies you've moved,", "" if touch else " Rest the pointer on End turn to see where they'll go."]
		"momentum":
			return "The blue diamonds are momentum. You gain one for every company you destroy, one for your first flank or rear attack each turn, and one for each command point you leave unspent. It buys %s's commands, the blue buttons above End turn. Rest the pointer on one to see what it does. Each can be given once a turn, and new ones come from his skills." % H
		"facing":
			return "A company faces the way it last marched or struck, and that is the side it guards. Choose Face to turn one on the spot. It costs nothing, so finish your turn with the line looking at the enemy."
		"ability":
			return "Some companies have special orders. The ones you strike with show under the numbers in the forecast. %s one to see what it changes, then strike. Brace, Shield wall and Stand ready are on the row of orders at the bottom instead. Most need a few turns' rest after use." % click
		"woods":
			return "Archers, slingers and javelinmen can't shoot through a forest hex unless they shoot from high ground. Stone-throwers lob over it. Your foot companies in a forest are hidden until they strike or an enemy stands next to them."
		"intent":
			return "Press Danger in the top corner, or T, to see every hex the enemy can strike next turn. The red arrows show who means to strike whom. Each of your companies then carries a Threat number, about how much damage is coming at it. The numbers change as you move, so you can step out of a blow or offer one as bait. %s's number always shows. A grey line at the top says when they can reach him, and a red one when he could well fall." % H
		"ground":
			return "Every kind of company has ground it likes and ground it hates. A phalanx falls apart in woods, marsh and rivers. Horsemen want open plains. Skirmishers like woods and hills. When the ground helps or hurts a blow, the forecast says so."
		"fatigue":
			return "Fighting tires a company. Its card shows Fresh, Tired or Exhausted, and tired men strike and defend worse. A company out of contact gets less tired every turn. A fresh company beside a tired one in the line can Relieve it. They swap places and the tired men step back."
		"supplies":
			return "The kits, wine and pitch you bought in camp show on a company's card until it marches. Using one costs command and ends the company's orders. Pitch is the exception. They light it and can strike with fire straight away."
		"weather":
			return "Mist cuts missile damage by 15%, rain by 20% and a storm by 30%. Nothing burns in the wet, and rain makes rivers and fords slower to cross."
		"chronicle":
			return "The scroll in the top corner lists everything that has happened in this battle."
		"quarters":
			return "While he holds the stables Hasdrubal can send for elephants, and while he holds the arsenal he can arm the citizens. While the vow at the temple of Tanit holds, Hasdrubal and the Sacred Band take a fifth less damage. March a company onto the hex under the name to stop it for good. Hasdrubal stays on the Byrsa until he is badly hurt, or his army is nearly done, or he has lost all three. Then he comes down with everyone he has left."
		"boat":
			return "Your sixth company is still in its boat behind the ships. %s the boat, or let go of the company you've chosen, and its orders come up. Once a turn it can row along the shore, and one of his guard companies leaves its post to meet it. He'll believe that twice. Or it can land where it lies and fight from the next turn on." % click
		"drill":
			return "Horses hate a sudden noise. A company of foot that stands a whole turn without marching or striking can Shout on the next, once a battle. Riders within %d hexes lose %d morale and shy back. The order is on the company's card, and it tells you who would hear it." % [SilentDrill.REACH, SilentDrill.FEAR]
		"wagon":
			return "They let the wagon go when your turn is over, and it runs down the red road until it hits somebody. Step aside, but look who's standing behind you. Or give foot in its way the order Lock shields. It goes over them, does next to nothing, and rolls on. Another comes every second turn until the gate is down."
		"lanes":
			return "Foot can Open lanes in their ranks. A chariot that charges them runs straight through, hurts nobody, and is stuck behind you for its next turn. Its driver can't see it coming. Everyone else hits open ranks harder, so do it where the chariots are coming. The order on a company's card tells you if one means to charge it."
		"climbers":
			return "One company of foot can go up the wall on ropes tonight. %s a company and press Up the wall. A tenth are lost and the rest are in the town on turn %d, where nobody has seen them. Then show the flags, and his whole army loses %d morale, or stay hidden and open a gate from inside a turn later." % [click, Climbers.COMES, Climbers.FLAGS]
		"volley":
			return "The catapults on the ships will shoot for you %d times. Press Aim the ships, over End turn, and pick a hex. The stones come down as your next turn begins on whoever is there, ours or his. He can see where, so pick men who can't get away." % ShipVolley.VOLLEYS
		"bolting":
			return "Hurt an elephant below half its strength and it bolts %d hexes straight away from whoever hurt it, over anyone in the way, ours or his. So mind which side you strike from. Rest the pointer on one you can reach and an arrow shows where it would go." % Bolting.RUN
		"ways":
			return "Six paths lead out of the valley and each has a sign at the top. The shields on it are what a consul counts when he looks up there, 2 for a company standing and 1 for a band of shepherds. %s it, or press its number, and everybody there lies flat or gets up again. It costs nothing, and you can change it as often as you like in your own turn. An empty path can still show shields, as long as one of the three bands of shepherds is free." % click
		"eyes":
			return "A line runs from each consul to the path he'll take when your turn ends. At first he goes where he sees the fewest shields. When he's been shut in once he sends riders up to look, and after a second time he only follows men he has seen beaten. %s him and his card says what he believes now." % click
		"vow":
			return "Decius wants to be killed. Every turn he rides at whichever of your companies would hurt him most, out of those he can reach, and they strike back by themselves unless you've told them to let him by. Three blows kill him, whoever strikes them, and then nobody in his army ever runs. Move another company into his reach and the line may swing to them."
		"beside":
			return "The marked hexes are the ones beside him. Three of your companies there at once, marshal's men included, and he's a prisoner. It costs his army %d and it stands still for a turn. He won't end a ride where three of yours are waiting, so leave gaps and close them on your turn." % Vow.TAKEN
		"places":
			return "Rome can't be broken. Whatever you cut down, more come out of the gates, as many as %d a turn. What you can win is the ford and the ground outside the Colline Gate. When their turn ends each is worth one more if a company of yours is standing on it, up to %d, and nothing at all again if one of theirs is. A company in front of a gate also stops anybody coming out of it." % [Halt.OUT, Halt.MOST]
		"halt":
			return "The battle ends well only when you end it. From turn %d, with the ford and the gate worth %d or more between them, Call them off is lit. After that turn every one you stay costs the army %d. The king will say not yet, every time. A marshal near the wall won't hear you, so get a company of your own beside him first or go without him." % [Halt.FROM, Halt.LEAST, Halt.TOLL]
		"tablet":
			return "Papirius is always ready for one of four things, which are blows from the side, shooting, horse, and blows from in front. A blow he's ready for does half the harm and they strike back harder. When your turn ends he looks at which of the four hurt him most over your last two turns and gets ready for that one. For one turn after he has changed, the one he was ready for before does half as much again. The tablet shows what he'd do if you ended the turn now, and it's always right."
		"fresh":
			return "A few companies stand behind his line and wait. They go once, to whichever end of the line you've hurt more, on turn %d or as soon as any of his foot runs. The yellow line shows which end that is now. Hurt him at the end you don't want, and when they've gone there win it at the other." % Tablet.GOES
		"axe":
			return "The pines over each path are sawn nearly through. The axe beside the sign lights up when Romans have gone past them, with how many companies. Bring the trees down and those companies can't go back. They have one turn to fight their way over the top, and if they're still on the path after it they lay down their shields. Each path has its trees once, and with nobody at the top they simply walk out."
		"overwall":
			return "Once, from a hex beside the wall, the king can jump down inside. For %d turns he takes half of any blow and every enemy within %d hexes goes for him. If none of ours is beside him by the end of the second turn he is carried off hurt. Choose him and press Over the wall." % [Leap.TURNS, Leap.PULL]
		"canvas":
			return "Now and then he picks a town of his and fills the square with stores, under canvas, for his next move. End a turn within %d hexes of it and you see what they are. Mules mean he wants the towns where your roads meet. Grain carts mean the towns round your capital, and hulls mean your ports. An empty square with the gate open is a trap. A spy tells you when he marches and with how many. Break the force he sends, hold the towns he wants until he's out of days, or carry off the stores while he's away, and his will drops. It drops much further if you said beforehand what he was up to. %s the town to say it." % [_sight(b), click]
		"armybreak":
			return "When %d companies or more a side come to blows, that fight gets a bar of its own with the heart left in both armies. Losing men, being struck from the side or behind and losing the general all drain it. The army that runs out breaks and runs, and whoever broke it gets one free turn to go after them, to take the baggage or to let them go. Broken companies are in order again in %d turns, and Romans in %d." % [Fields.NEED, Fields.RALLY, Fields.RALLY_ROME]
		"herald":
			return "Each side starts with %d will. Lost towns, broken armies and spoiled schemes wear it down, and three quarters of the towns in one side's hands costs the other %d a turn unless it makes its last throw. When his is down to %d he sends a herald, and again at %d. Sign, and you write the terms. The more will you have left over his, the more you can ask for, but never all of it. Send the herald home and he raises %d companies, and your own men lose a little heart. If your will is under %d you can ask him instead, and then he writes them." % [Will.START, -Will.QUARTERS, Peace.ASKS_AT[0], Peace.ASKS_AT[1], Peace.RAISES, Peace.MAY_ASK]
		"allin":
			return "A side that has lost three quarters of the towns, or is down to %d will, can stake everything on one thing, once in a war. It names the other side's capital, its general or one town, and every company marches the turn after, fresh and fed. Take what was named and it gives %d will back and costs the other side %d. Lose the army on the way and it costs %d. A general who loses his asks for terms. Yours is on the page behind the enemy general's face." % [LastThrow.LOW, LastThrow.WON, -LastThrow.WON_FROM, -LastThrow.LOST]
		"once":
			return "Each power can do one thing once in a war, from turn %d, with your general on his feet and %d companies within %d hexes of him. Macedon sends for the king. A consul of Rome gives himself to the gods of the dead. Carthage lands elephants. Syracuse brings up the old engines of Dionysius. It's there at once and strikes from the next turn, so the other side always has a turn to do something about it. His side has one too." % [Once.FROM, Once.NEED, Once.NEAR]
		"ride":
			return "The king, a consul and the elephants go straight through everyone in a line and nobody strikes back. Spears, pikes or heavy foot at two thirds strength stop them, if they're facing it with a friend right behind them."
		"hisride":
			return "The red road shows where he rides when your turn ends, as things stand. Move and it moves. Foot that faces it with a friend right behind stops him there and takes half the harm."
		"hisstones":
			return "His engines have marked a hex. The stones come down on it and everyone beside it as his next turn begins, and it's the same for his own men. They bring down a wall if they hit a town."
		"money":
			return "Every town pays drachmae each turn and every company draws wages. The bar under the top shows your chest and what is left each turn once the wages are paid. If the chest runs dry, every company loses morale."
		"towns":
			return "%s one of your towns to build and to raise companies there. The council house turns a village into a town and a town into a city. It also lets the agora, barracks and stables go a level higher." % click
		"ships":
			return "A company in or beside one of your coastal towns can take ship. Choose Take ship on its card, then the shore you want. Enemy towns send out boats against ships that pass within two hexes, so a longer way round can be the better one."
		"sails":
			return "The enemy has companies at sea. The red shore is where they're making for, and the words over each ship say when they land. Put a company beside that beach and they'll come ashore shaken, with no orders that turn."
		"table":
			return "Some evenings your own people sit down with a plan each. Take one and your men hit %d%% harder at whatever it's about. Get it done in time and the enemy loses will, and you get what he promised. Run out of days and your side loses %d will, and he stays away from the next table. Say no to the same man twice running and he goes by himself with one of your companies. End an order beside him and he falls in with you." % [roundi((Counsel.HIT - 1.0) * 100), -Counsel.LATE]
		"captive":
			return "The army whose bar runs out breaks. If %s is in it he can be ridden down and taken, so get him clear before it does. While they have him you've 2 command a turn. Break any army of theirs in the field, or take their capital, and he's back the turn after. You can also pay %s drachmae for him on the General page." % [H, War.dr(OurMan.PRICE)]
		"found":
			return "Stand %s on open ground at least 3 hexes from any town and choose Found a city on his card. A new city pays and raises companies like any other town, and it carries your supply line forward." % H
		"skills":
			var sp: int = b.sp if b else 3
			return "%s has %d skill point%s to spend. Press General on the treasury bar to choose. Statecraft skills bring in more money." % [H, sp, "" if sp == 1 else "s"]
		"siege":
			return "A town without walls falls the moment you march in. A walled town has to be besieged. Keep a company in it for 1 turn per level of wall, plus 1 for a capital. A stone-thrower within 2 hexes makes it quicker. Men on foot who are in it can also go over the walls the same day. That costs them men, and fewer with another company beside the town."
		"supply":
			return "A company more than 6 hexes from your nearest town goes hungry. It loses strength and morale every turn until it comes back."
		"envoys":
			return "With %s within 3 hexes of a free town, his card offers Envoys. Gifts win goodwill, and at 100 the town joins you with its militia. The enemy sends gifts too." % H
		"spend":
			var w: War = b.scenario as War if b and b.mode == "war" else null
			var chest := ("You have %s drachmae in the chest. " % War.dr(w.gold("A"))) if w else "Your chest fills every turn. "
			var foe := str(War.FAC[w.state.foe].n) if w else "The enemy"
			return "%s%s one of your towns to raise companies or put up buildings. %s spends everything it gets." % [chest, click, foe]
		"maniples":
			return "Roman lines pass through each other. When hastati are worn down, a fresh company beside them can Step through. It costs no command, and the fresh men can strike from the front that same turn. So keep a second line close behind the first."
		"unrest":
			return "A captured town is restless for a few turns and pays half. If none of your companies is in it or next to it, it may throw you out."
	return ""

static func seen() -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var o = JSON.parse_string(FileAccess.get_file_as_string(path))
	return o.get("seen", {}) if o is Dictionary and o.get("seen") is Dictionary else {}

static func mark_seen(k: String) -> void:
	var s := seen()
	s[k] = 1
	_keep(s)

static func _keep(s: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"seen": s}))

## every prompt can show again, from the next battle on
static func forget() -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

var view: BattleView
var cur := ""
var q: Array[String] = []
var shown: Array[String] = []     ## this battle's prompts, in the order they came up
var _head: Label
var _body: RichTextLabel
var _go: Button                  ## to what it's about, while that is off the screen
var _stage := -1                 ## how far on the player is: the chapter, or in a single battle whether he has fought before
var _bar := []                   ## the morale of the two armies when we first looked

func _init(v: BattleView) -> void:
	view = v

func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.93), Color(UIKit.GOLD, 0.7), 1, 10, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_head = UIKit.title("", 21)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_head)
	var ok := UIKit.button("Got it", func(): close(); pump(), 16)
	ok.add_theme_color_override("font_color", UIKit.GOLD)
	hb.add_child(ok)
	_body = UIKit.rich(16)
	_body.custom_minimum_size.x = 340
	vb.add_child(_body)
	_go = UIKit.button("Show me", _go_there, 16)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_go.visible = false
	vb.add_child(_go)
	visible = false

## where on the field the thing is that a prompt sends him to, or INF when it isn't one place
func place_of(k: String) -> Vector3:
	var b := view.b
	var at := func(i: int) -> Vector3: return view.field.cell_pos(b.map.cells[i]) if i >= 0 and i < b.map.cells.size() else Vector3.INF
	match k:
		"canvas": return at.call(int((b.scenario as War).state.scheme.base)) if b.mode == "war" else Vector3.INF
		"look", "call":
			var g := Plan.general(b)
			return view.nodes[g.id].position if g and view.nodes.has(g.id) and not g.unseen else Vector3.INF
		"axe": return view.forks.place_of(k)
		"unrest":
			for t: Dictionary in (b.scenario as War).state.towns: if t.side == "A" and War._i(t.unrest) > 0: return at.call(int(t.i))
		"sails":
			for s: Dictionary in Sea.ships(b.scenario as War, "B"): return at.call(int(s.to))
		"armybreak":
			for u in b.units: if u.alive() and u.side == "A" and Fields.fights(b, u): return at.call(b.hex_of(u).i)
	return Vector3.INF

func _go_there() -> void:
	var p := place_of(cur)
	if p == Vector3.INF: return
	view.rig.ease_k = 5.0
	view.rig.look_at_point(p, clampf(view.rig._goal_dist, 30.0, 52.0))

var _again := false       ## something was asked for, or held back while somebody was speaking
var _told := ""           ## the moment the last new one came up at (_now): there's one for each at most
var _paid := 0            ## orders paid for in this battle

func _process(_d: float) -> void:
	if visible and _advised(): _put_by()
	if _again and not view.busy and not view.general.speaking() and not view.general.tablet.visible: _again = false; pump()
	if not visible or not view.hud: return
	var there := place_of(cur)
	_go.visible = there != Vector3.INF and (not view._on_screen(there) or view._under_panels().any(func(r: Rect2) -> bool: return r.has_point(view.rig.cam.unproject_position(there))))
	var hud := view.hud
	modulate.a = hud.card.modulate.a          # out of the way of a fight, a plan and the break, like the other panels
	var vs := get_viewport_rect().size
	var pad := 10.0
	var w := minf(400.0, vs.x - pad * 2)
	custom_minimum_size.x = w
	_body.custom_minimum_size.x = w - 28
	size = Vector2(w, 0)
	var y := hud.under()
	if view.war_ui: y += view.war_ui.bar.size.y + pad
	if hud.narrow and hud.forecast.visible: y = hud.forecast.position.y + hud.forecast.size.y + pad
	var x := pad
	if not hud.narrow: x = maxf(x, hud.side() + pad)
	if view.war_ui and view.war_ui.side.visible and not hud.narrow: x = maxf(x, pad + view.war_ui.side.size.x + pad)
	position = Vector2(x, y)

func off() -> bool:
	return not enabled or view.preview or not view.hud or view.hud.auto or view.b.auto

## ask for a prompt. The best of those asked for shows at the next pump, or with the next frame
func ask(k: String) -> void:
	if off() or Pursuit.on(view.b) or k == cur or k in q or not TITLES.has(k) or seen().has(k) or stage() < int(FIRST.get(k, 0)) or late(k): return
	q.append(k)
	_again = true

## too late in the battle to begin on that
func late(k: String) -> bool:
	return view.b.mode != "war" and view.b.turn > int(LATEST.get(k, 9999))

## he has done it, so there's nothing left to tell him about it: now, later or in the next battle
func did(k: String) -> void:
	if off(): return
	if k == "command":
		_paid += 1
		if cur != k and _paid < ORDERS: return
	q.erase(k)
	if cur == k: close()
	elif not seen().has(k): mark_seen(k)

## the turn is over: what was up has had its time, and what waited is asked for again if it still matters then
func turn_over() -> void:
	close()
	q.clear()

## the moment the player is at: each has room for one new thing
func _now() -> String:
	return "draw" if view.drawing else "throw" if view.royal.throwing else "turn %d" % view.b.turn

## what would break the plan he has read is up, or will be as soon as the field is his. It lies where a prompt would
func _advised() -> bool:
	return view.b.mode != "war" and view.general != null and not view.drawing and not view.royal.throwing and view.general.advising()

## out of the way of the advice. It hasn't been read, so it may come another turn
func _put_by() -> void:
	var s := seen()
	s.erase(cur)
	_keep(s)
	shown.erase(cur)
	close()

func stage() -> int:
	if _stage < 0: _stage = view.b.chapter if view.b.mode == "story" else 0 if view.b.mode == "field" and not seen().has("select") else 9
	return _stage

## the enemy general, the bar and the worn companies ask for their own prompts, whenever the player has the field
func _notice() -> void:
	var b := view.b
	if b.mode == "war" or b.phase != "player" or view.drawing or view.royal.throwing or not Army.on(b) or Pursuit.on(b): return
	if Plan.look(b) and not Plan.seen(b): ask("look")
	if b.turn >= 2 and Plan.can_call(b) and seen().has("look"): ask("call")
	if _bar.is_empty(): _bar = Army.bar(b)
	elif Army.bar(b) != _bar: ask("bar")
	if b.side_units("A").any(func(u: Unit) -> bool: return Army.counts(u) and u.hp < u.maxhp * 0.5): ask("breath")

## will this one come up as soon as it is asked for? The view keeps clear of where it will lie
func due(k: String) -> bool: return not off() and not seen().has(k) and stage() >= int(FIRST.get(k, 0)) and not late(k) and (_told != _now() or k in NOW)

## show the best of the prompts waiting, if it is the player's turn, the field is still and he hasn't had one this turn
## these are about what is happening in front of him, so they come up though he has had his lesson for this turn
const NOW := ["armybreak", "canvas", "axe"]
var q_now: Array = []

func pump() -> void:
	if cur != "" or off(): return
	_notice()
	q = q.filter(func(k: String) -> bool: return not late(k))
	if _told == _now(): q_now = q.filter(func(k: String) -> bool: return k in NOW)
	else: q_now = q
	if cur != "" or q_now.is_empty() or _advised(): return
	if view.busy or view.b.over or (view.b.phase != "player" and not view.drawing and not view.royal.throwing) or view.hud.dialogue_open(): return
	# one thing at a time: a line said on the field is let finish, and _process asks again
	if view.general and (view.general.speaking() or view.general.looking or view.general.tablet.visible): _again = true; return
	if view.b.mode == "war" and (view.hud.bannering() or is_instance_valid(view.hud.modal)): _again = true; return
	var k := _best()
	if k == "": return
	q.erase(k)
	mark_seen(k)
	cur = k
	_told = _now()
	shown.append(k)
	_head.text = TITLES[k]
	var words := brief(k, view.b, view.touch) if view.b.mode != "war" or k in SHORT else ""
	_body.text = words if words != "" else text(k, view.b, view.touch)
	visible = true
	Audio.sfx("click", Vector3.INF, -8.0)

func _best() -> String:
	# the very first thing is how to march, and nothing takes its place on the first turn
	var first := view.b.mode != "war" and view.b.turn <= 1 and not view.drawing and not view.royal.throwing and not seen().has("select")
	var best := ""
	var at := 999
	for k in q_now:
		if first and k != "select": continue
		var r := RANK.find(k)
		if r < 0: r = RANK.size()
		if r < at: at = r; best = k
	return best

func close() -> void:
	cur = ""
	visible = false

# ------------------------------------------------------------------ the Field manual

const KEYS := [
	["Drag, or W A S D", "Move the view"],
	["Wheel", "Closer or further. Closing in goes to the ground under the pointer."],
	["Right drag, or Q and E", "Turn the view"],
	["Tab", "The next company still waiting for orders (Shift and Tab for the one before)"],
	["F", "The whole field, and back behind your line"],
	["C", "Go to the chosen company, or to Menon"],
	["X", "Hold: the chosen company stays put"],
	["1 to 9", "Give the order with that number"],
	["Enter", "Strike, when a forecast is showing"],
	["U", "Undo a march"],
	["T", "Show or hide threats"],
	["Space", "Hurry the enemy's turn"],
	["Right click", "Put aside a blow, then take back a march, then let go of a company"],
	["Esc", "Close a page, then the same as right click, and pause when there is nothing left to put away"],
]

## every prompt on one page, for the pause menu, sized for a screen of `vs`. Back calls `on_close`
static func manual(b: Battle, touch: bool, vs: Vector2, on_close: Callable) -> Control:
	var root := Control.new()
	root.theme = UIKit.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 2, 14, 22))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UIKit.title("Field manual", 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var again := UIKit.button("Show prompts again", func(): pass, 15)
	again.tooltip_text = "Every prompt comes up again the first time it matters"
	again.pressed.connect(func(): forget(); again.text = "They will show again"; again.disabled = true)
	head.add_child(again)
	head.add_child(UIKit.button("Back", on_close, 17))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(820.0, vs.x - 60), minf(640.0, vs.y - 170))
	vb.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	sc.add_child(body)
	var war_first := b != null and b.mode == "war"
	for sec in ([["War for Sicily", WAR], ["Battle", STORY]] if war_first else [["Battle", STORY], ["War for Sicily", WAR]]):
		body.add_child(UIKit.title(sec[0], 22, UIKit.TERRA))
		for k in sec[1]:
			if war_first and k in ["look", "call", "bar", "breath"]: continue     # the war hasn't got these
			var r := UIKit.rich(16)
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.text = "[color=#f6ead0][b]%s.[/b][/color] %s" % [TITLES[k], text(k, b, touch)]
			body.add_child(r)
	if not touch:
		body.add_child(UIKit.title("Mouse and keys", 22, UIKit.TERRA))
		var r := UIKit.rich(16)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lines: Array[String] = []
		for k in KEYS: lines.append("[color=#f6ead0][b]%s[/b][/color]  %s" % k)
		r.text = "\n".join(lines)
		body.add_child(r)
	return root
