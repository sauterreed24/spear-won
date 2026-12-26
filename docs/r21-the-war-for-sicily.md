<!-- Picked by the judge from three pitches. Pitch 1, repaired against history.md and code.md. -->
# R21: What Is He Buying?

"Hamilcar was buying every mule in Agyrion, so I knew he meant to cut the island in two. I let him march, went round him and took Agyrion while he was gone."

The enemy general prepares in one town, in the open. You find out what he's buying and what it's for, then meet him, hold the towns he wants, or rob the town he left.

Money is in drachmae (the code counts tens). "He" is the enemy power. Every number is an untested starting value: make each a named constant.

## 1. The map

| Size | Grid | Towns | Shore to his seat, at least | Scheme deadline, or a turn more than he reckons it takes |
|---|---|---|---|---|
| Small | 24x18 (was 20x15) | 8 | 13 | 6 turns |
| Medium | 26x20 | 11 | 14 | 7 |
| Large | 32x24 | 15 (sometimes 14) | 17 | 8 |

- Towns are at least 3 hexes apart. Seats are Lilybaeum, Messana and Syracuse. Heraclea is an ordinary town and Macedon has no seat.
- With Macedon in the war, reserve its legal shores first, then deal towns at least 2 hexes from each. The starred towns in section 3 come first, then the rest shuffled.
- **Stand-ins.** Some towns sit too near a bigger one ever to be dealt. In one war in three (one in two on Small) make one swap: Thermae for Himera, Solus for Panormus, Heraclea for Akragas, Halicyae or Iaitas for Segesta, Motya for Lilybaeum. Never swap a seat. If the stand-in breaks the 3-hex gap or crowds a shore, keep the original.
- A town is **cut off** when every chain of road links from it to its capital passes through a town the other side holds.

## 2. The landing

Macedon opens at sea with Menon, two phalanxes, hypaspists, Agrianians, archers and prodromoi aboard, and 3,300 drachmae. The camera rises from behind the king in the bow. Each legal shore has a flag. Hover shows its gift, the towns within 6 hexes with their pictures, and "Hamilcar, 5 turns away". Click, the ships run in, and he throws the spear. That hex is the capital: a village with one wall and barracks 1. Everyone is ashore and can act on turn 1.

*Which towns do I want beside me, and how soon will he come?*

| Shore | Gift | Small | Medium | Large |
|---|---|---|---|---|
| Naxos | Etna's timber. Buildings at the beach cost a third less | [19,5] C18 | [21,5] C20 | [26,7] C25 |
| Kale Akte | Settlers. Your first city is free, a town with a market and a company to hold it | [15,4] C14 | [16,4] C15 | [19,5] C19 |
| Eknomos | Farmland. The capital pays 200 more a turn | [11,11] C13, [10,11] R15 | [12,13] C14 | [15,15] C17 R20 |
| Kamarina | Marsh on two sides of the beach | [14,13] C17 | none | [20,18] C23 R17 |
| Pachynos | An early start. 1,000 more in the chest | [18,15] C22 R13 | [19,17] C23 R15 | [25,20] C29 R18 |
| Leontini shore | Exiles. One level 2 hoplite company joins | [19,10] C20 | [20,11] C21 | [25,13] C26 |
| Akragas's harbour | Oil and wine. Two more wines and a kit | none | [11,12] R17 | none |
| Heraclea | Dion's welcome. The two nearest free towns start at 40 goodwill | [7,9] R17 S14 | [8,10] R19 S15 | [10,12] R24 S18 |
| Selinus | Stone lying cut. The beach starts with walls 2 | [4,7] R19 S18 | [5,8] R21 S19 | [6,10] R27 S23 |
| Drepana | The Sickle. Ships from the capital sail free, storm or not | [2,4] R20 S22 | [2,4] R22 S24 | [2,5] R28 S29 |
| Panormus bay | Men looking for work. The capital hires Iberians and slingers | [6,2] R15 S19 | [5,3] R18 S21 | [8,3] R21 S24 |
| Himera | Warm springs. Companies in or beside the beach heal 15 a turn | none | [10,4] R14 S16 | [12,5] R18 S19 |

[column, row], then the hexes to the seat of Carthage (C), Rome (R) or Syracuse (S). A shore is open only against a seat listed. The gift lasts all war and follows the capital if the court moves.

**When Macedon lands on you.** Same table, same army. On turn 1 you see six sails and the shore they're making for, named. They land at the start of Macedon's turn 2. Any of their companies landing beside one of yours loses 20 morale and can't act that turn (`Sea.held_beach`). If you stand on the hex itself, the spear goes into the nearest open one. *March to meet them, or use the turn to take a town?* Macedon picks among the three shores with most town worth within 6 hexes, less 20 for each company of yours within 4 at odds of 50, 30 and 20.

The king stays by the spear, or with the court if it moves. Menon or Ptolemy leads the army.

## 3. The towns

Whoever holds the town has the gift, him included. It sleeps while the town is besieged, restless or cut off, and a free town's gift helps nobody. Each town wears one small picture. The words are on hover.

| Town | Its one thing | Hook |
|---|---|---|
| Akragas* | Horses. Riders cost half here, a level up, no stables. Each one bought puts the price up for a while | `unit_cost`, `recruitable`, `recruit` |
| Henna* | Grain. None of your companies goes hungry anywhere | Hunger loop |
| Syracuse* | The arsenal. Stone-throwers at half price, no workshop | As Akragas |
| Panormus* | The harbour. Voyages from it take one turn and cost nothing | `Sea.landings`, `fare` |
| Messana* | The strait. No enemy ship passes within 3 hexes, and it pays 100 more | A wall in `Sea.landings` |
| Himera* | Hot springs. A company in or beside it heals 40 a turn | `cell_heal` |
| Segesta* | The treasury. 3,000 to the first taker. One time in three the silver is borrowed and it's 600. An envoy can count it first | `_capture`, `join_town`. Decided at the start |
| Lilybaeum* | The great ditch. Sieges take 2 turns more, and engines don't shorten them | `on_move`, siege loop |
| Gela | The congress of 424. 15 more to spend on terms | `Peace.budget` |
| Selinus | The quarries. Walls and buildings cost a third less everywhere | `bld_cost` |
| Katane | Charondas's laws. Towns you take are never restless | `_capture` |
| Leontini | Gorgias's town. Envoys cost half | `envoy_cost` |
| Tauromenion | The crag. Enemies must stop on any hex beside it | Marked hexes, `move_range` |
| Kamarina | The marsh. Attackers standing in it hit 25% softer. Drain it once for 150 a turn and lose that for good | `calc`. He never drains it |
| Morgantina | Wine. One wine every 3 turns | `_turn_start`. In his hands, 40 morale to the company there |
| Entella | Campanians. Hire them here at 800, whoever you are | `recruitable` |
| Agyrion | Agyris's ambushers. Enemies within 4 go hungry | Hunger loop |
| Kentoripa | The lookout. You see his base from 9 hexes. In his hands, yours must be within 2 | `Scheme.scout` |
| Kale Akte | Ducetius's Sicels. Free inland towns warm to you by 8 a turn | `_turn_start` |
| Herbita | Archonides the founder. Any company can found a city, at half price | `order_found`, `found_cost` |
| Hippana | The high passes. Hills cost your companies nothing extra | `step_cost` |
| Makella | Hard to storm. The company that takes it goes up a level | `_capture` |
| Heraclea | Dion's welcome. Your first gift to any free town counts double | `send_envoys` |
| Solus | The headland. Enemies landing within 6 can't act that turn | `Sea._land` |
| Thermae | Agathocles's birthplace. Once, 500 opens an unguarded enemy town without walls within 8 | Town panel. He picks your best one |
| Halicyae | Its own men turn out. A free garrison returns 3 turns after it's lost | `_turn_start` |
| Iaitas | Sheer rock. Only foot can besiege it | `on_move` |
| Motya | The causeway. Only one company a turn can strike into it | `targets_from` and the danger display |

One-off gifts (Segesta, Makella) pay as the town is taken. Build the starred eight first, then the table in order. A town's **worth**, used below, is `Gifts.worth`.

## 4. His schemes

`rules/scheme.gd`, one scheme at a time, in `state.scheme`. He settles on the first on turn 3, or turn 4 if he has just landed. Before that he takes free towns.

**His armies.**
- **Garrisons:** one at his seat, one in the base, and one in a town of his you're within 5 hexes of, starting with the one worth most.
- **Screen:** his two fastest, 3 hexes ahead of the strike force on the side of your nearest army. It falls back from a fight.
- **Strike force:** three quarters of the field companies, at least 3 and at most 10. Whoever has less than 30% of its men left drops out. His general stays at the seat until his will is under 60, then rides with it.
- With fewer than six in the field, drop the screen, then the third garrison.

**Steps**
1. **Prepare, 3 turns.** He picks his targets and a **base**: his own town nearest the first target. The strike force and recruits gather there and goods pile up in the square. With fewer than 3 he waits a turn, then drops it. He waits a turn for stragglers too.
2. **March.** Everyone keeps within 2 hexes of a leader and goes at the pace of the slowest. They never turn back, they go round your army where there's a way round, and they leave the militia of other towns alone. Those with one of yours within 2 hexes in an open fight use the ordinary AI, and the rest march on.
3. **Take and hold.** One company stays in the first target and the rest go on to the second. It **comes off** when he has held all targets through one full turn. The deadline counts from the turn he marches.

He only picks a scheme he reckons takes 7, 9 or 11 turns at most, with the first town within 4 turns' march, and with no more than one and a half times what he'd send standing on the way. If none fits, the strike force takes the nearest free town and the square is empty.

| Aim | In the square | Targets | If it comes off, until you retake one |
|---|---|---|---|
| Cut the island in two | Mules with packs | The two inland towns that cut off most of your towns. You must hold 3 or more | Yours beyond the cut pay half, raise nobody and lose their gifts |
| Starve the capital | Empty grain carts | Two of the three towns nearest your capital, free or yours | Your capital pays nothing, and your companies within 6 of it go hungry |
| Take the coast | Hulls drawn up on the shore | Two ports, free or yours, one of them yours or within 8 hexes of your army or capital. Up to 4 companies go by ship, 2 to each. In a storm, or with no way by sea, they march | You can't put to sea, and each of his ports pays 100 more |
| Bleed your army | Nothing, and the gate stands open | Your biggest group of 3 or more. The base is the weak town nearest it, with one company inside. The rest wait 3 hexes behind | See below |

**Bleed.** It springs when a company of yours ends a turn within 1 hex of the bait: his men deal +25% for his next turn. It comes off if your army breaks there, or you lose two companies, within 3 turns. If nobody bites within 3 turns it has failed, and that costs him no more for having been named.

**Habits.** Hamilcar favours the coast, Postumius starves you, Ptolemy cuts the island, Sosistratus bleeds you. The favourite has weight 40, the others 20.

### Finding out

- **Unscouted,** the goods are under canvas. You know where, and not what.
- **Scouts.** End a turn with any company within 4 hexes of the base and the canvas is off. The square never lies. *Can I spare the horse?*
- **Spies.** 600, once a scheme, from the face card: the turn he marches and how many go.
- **A captured officer** (section 5). At supper the king asks him one thing. *Where* rings the targets, *What next* names the scheme after this one.
- **Name it.** Once a scheme, click his seat for the wax tablet with four drawings. Right: his road is drawn in red, the targets are ringed, and ruining it costs him three times as much. Wrong: he marches a turn sooner, or gets a turn longer if he's already out.

### Ruining it

- **Meet him.** Break the strike force, or leave it with fewer than 2 companies.
- **Hold it.** Keep one target out of his hands until the deadline.
- **Rob him.** After he marches, end a turn with two companies in or beside the base, and more than he has there. Taking it does as well. You get 1,000 and 2 supplies, and nobody is guarding what he went for. For bleed the bait is the base, so only the first two work.

The strike force then stands idle for his next turn. That's your opening. Then he picks an aim he hasn't tried and corrects the last mistake: met, his screen is three companies. Held, he brings a stone-thrower. Robbed, two companies stay at the base. After all four he goes back to the one that came closest. After one that came off he leaves a company in each target and rests a turn.

## 5. Armies that break

- **A field opens** when a blow lands and each side has 3 or more companies within 3 hexes of it. Everyone within 3 joins, and so does anyone who later ends a turn within 2 of a member. It closes after 2 turns with no blow. Two fields that touch become one, the older, with ledgers added. A company is in one field at a time. Militia, generals and engines don't count towards the three or the strength.
- Each side of a field has R20's morale with War's numbers: `100 - 110 x (strength lost / strength joined) - ledger`. A routed company counts 0.7. Flank or rear blow 1, at most 3 a turn. General 18, never below 10. It breaks at 3 or less when a turn ends, at 0, or when it's down to its last company.
- In a field only, worn companies get breath back, elephants bolt, and a second side counts for 40%, as in the story. Smaller fights are as now. `Plan` and `Foe` stay off in War.
- Each field wears a small two-part bar. The forecast says "This breaks their army" as in R20.

**The break.** R20's, for that field only. Its companies run for their nearest town and rally there in 3 turns (2 for Rome) with the strength they had left. No enemy may be beside them. A side with no town left loses them for good. A wagon marks where his general stood, or his best company if he wasn't there: that's the baggage.

**The pursuit.** The winner's companies in that field get one free turn: fresh orders at no command cost, then they're done for the turn. If he breaks on his own turn, you choose at the start of yours. Everyone else plays on.

| | You get | You pay |
|---|---|---|
| Ride them down | Horse and light foot go 2 hexes farther. Whoever is struck is gone, and his general is taken if he's struck | Riders who struck drop to 80 morale |
| Take the baggage | End a march on the wagon: 1,500 and an officer | They all get home |
| Let them go | 600, and 15 goodwill in every free town | They're back in 3 turns |

When yours break he chooses by character. Postumius and Ptolemy ride. Hamilcar and Sosistratus take the baggage: 1,500 out of your chest, and the next scheme goes for your weakest town.

A general struck down in a fight is carried off for 3 turns on either side. One taken in a pursuit is out of the war. His power fights on without him.

## 6. Will

R20's bar at top centre shows each power's will, from 100 and never above. Numbers on hover.

| Event | Will |
|---|---|
| Town lost / town taken | -5 / +3 |
| Capital lost | -30 instead. The court moves to your town of most worth |
| Field army broken | -15 |
| General carried off or taken | -10 |
| Scheme ruined / ruined after you named it | -6 / -18 for him |
| A company lost (not a town's militia) | -1 |
| Scheme comes off | You -18, him +10 |
| Three quarters of the towns held against you at your turn's start, unless your last throw is on | -8 |
| His scheme ran out of days and nobody of yours kept him out / after you named it | -3 / -6 for him |
| A last throw won | him +25, the other side -20 |
| A last throw beaten / out of days | -30 / -15 |

**The last throw** (`last_throw.gd`), once a side: with three quarters of the towns against it or 30 will left, a power calls in every company and comes for one named thing. He says so a turn ahead. While it's on nobody signs. A beaten general asks for terms the next morning. **The free towns** (`free_towns.gd`): from the second one a power takes, the two nearest arm each time. **No general is shut in** (`breakout.gd`): two roads out of every seat, and he sails round with half his men, or goes at the weakest place in the line with everybody else.

At 0 you sign. A side with no town and no ships at sea, or nobody left and no means to raise anyone, goes to 0 at once. Taking a capital or three quarters of the towns no longer wins by itself.

**Second wind,** once for each side, the first time it falls under 50: 3 companies and 1,000 come by sea. The sails show a turn ahead with the port they want. They land at the capital, or the next own port if an enemy stands beside it. If every port has an enemy beside it they turn back, and are lost. *Finish him now, or go and shut the port?* Carthage sends Libyans and Punic horse, Rome three hastati, Syracuse gets hoplites from Corinth, Macedon two phalanxes and Companions.

**Weariness.** From turn 22 both lose 1 will, then 2, then 3, one more each turn, and nothing gives will back. Every war is over by turn 35. If both reach 0 together, more towns wins, then more field companies.

## 7. Peace

| Who | Offers when | The other accepts when |
|---|---|---|
| He | His will first reaches 40, and again at 20. A herald comes at the start of your turn, never while a field is open | You choose the terms and sign, or refuse |
| You | Any turn your will is under 60, from the face card | He always agrees, unless his scheme is out and has 2 turns or less to run |
| Either | Will at 0 | Signed at once. The winner writes the terms |

The winner has 100 minus the loser's will to spend, so 60, 80 or 100 from him.

| Term | Price | What it does in the next war between the two powers |
|---|---|---|
| Each of his towns | 10, his seat 40 | It's yours on the last map, and starts the next war with 60 goodwill to you. **Towns taken from him and not listed go back** |
| Tribute | 15 | 1,500 from his opening chest to yours |
| Hostages | 20 | You: his first scheme is named for you. Him: his first preparation takes a turn less |
| His general's oath | 25, or 10 if you hold him | He doesn't take the field, and his side starts a company short. If the oath was yours, your general comes on turn 4 |

Free towns you won are yours without paying. The table is one scene: the king and his enemy across a lamp, the map between them recolouring as you tick. Another power's leader sits there when you play it. The treaty is kept in `user://treaties.json` and used once. Without it the terms mean nothing.

**Refuse** and he raises 2 companies at his seat, your will drops 5, and he won't ask again before 20. *Sixty worth of terms now, or more later from a man who's still fighting?*

**When you ask,** it counts as a loss. He spends his budget in order. Hamilcar: tribute, then towns. Postumius: hostages, then towns. Ptolemy: the oath, then towns. Sosistratus: towns.

**Give up a town,** once a war, from the town's panel. You get 4 turns of truce, his scheme is dropped, he gains 5 will. He accepts a town he's after, or one worth at least your median, never the capital. During the truce he doesn't attack or enter your towns. If you do either, it ends and your will drops 10. *Which town can you live without?*

**Endings** (`state.why`): `peace` (he asked, you signed), `signed` (at 0), `asked` (you asked), `army` (the last company). All but `asked` count as wins for the side that wrote the terms.

## 8. When you aren't Macedon

| You | What's different |
|---|---|
| Carthage, under Hamilcar at Lilybaeum | Ships go 12 hexes, so you can meet a landing or rob a port base by sea. |
| Rome, under Postumius at Messana | Broken companies are back in 2 turns, so losing a field costs you less. Few horse to scout with |
| Syracuse, under Sosistratus | Cheap walls make holding a target easier. Any empty town may throw your friends out |

You start with four companies and a seat: council house 2, one wall, barracks 1. Macedon is the default enemy and lands on you as in section 2. With Macedon out of the war, both seats stand and nobody lands. Every other rule is the same both ways.

## 9. What you see

| Rule | On the screen |
|---|---|
| His base | Canvas, then mules, carts, hulls or an open gate |
| A named scheme | Red road and two rings |
| Cut off, or a sleeping gift | Grey roads, dim picture |
| Pursuit | R20's three cards, and a wagon |
| Second wind, landing | Sails |
| Weariness | One banner: "The men want to go home" |

At most one new banner a turn, and three lessons in all: the canvas, the break, the herald.

**Setup,** no scrolling at 1366 by 768. Your four face cards: portrait, three soldiers, two lines. Three smaller enemy cards. One strip: size, difficulty, Begin. The rest on hover.

- Macedon: "No city. Lands where it likes with six companies." / "Pikes and the Companions."
- Carthage: "The fullest chest and the fastest ships." / "Hired men, who leave when the pay does."
- Rome: "Cheap foot that comes back after a rout." / "Hardly any horse."
- Syracuse: "Cheap walls and the best engines." / "Its towns would like to be rid of it."

**Orders in battle.** One row always. When names don't fit, a button is its picture and cost, with the name on hover.

## 10. What they say

One line at a time, over the speaker.

| | Met | Held | Robbed | Asks for peace |
|---|---|---|---|---|
| Hamilcar | That was the Council's money lying out there. | They wouldn't open the gate, and I ran out of days. | He went to the shop while I was at his door. | I told the Council you were a story sailors tell. Now I have to go home and explain. |
| Postumius | Count who's left. We go again. | Next time we bring something for the wall. | Who was watching the stores? Bring him here. | Rome doesn't ask. I'm here, though. |
| Ptolemy | I've had better mornings. | He sat still. I didn't think he had it in him. | That's how I'd have done it. | He says he's been dead, and he didn't care for this any better. |
| Sosistratus | Get them inside the walls. Any walls. | He won't come out. I wouldn't either. | They let him in? They let me in too, once. | Half of Syracuse will want me dead for this. |

- Menon, canvas: "He's got something under canvas at {town}. Send a rider and we'll know."
- Menon, mules: "Nobody buys forty mules to stay on the coast road." Carts: "Those carts are empty. He means to fill them somewhere." Hulls: "He's caulking hulls. Watch the ports." Open gate: "Nothing in the square and the gate's open. I don't like it."
- The king at the landing: "I did this at Troy, from the boat. Tell them to stand back." Menon: "Mind your heads!"
- The king, to an officer: "Sit down, you've had a bad day. One question and then there's supper."
- The king at the table, if a scheme came off: "You had me at {town}. I was watching the wrong road for two days."
- The king, asking: "I turned back once for a river. I can do it for you."

## 11. Saves

- New wars have `state.v = 2`. Without it `War.relink()` converts: both wills 100, no scheme (he thinks of one next turn), no fields, `links` worked out from the towns, no gifts taken yet, `raid`, `sieging` and `hold` dropped. The map, towns and capitals stay. Old wars go on under the new rules.
- War can be saved while choosing a pursuit, at the peace table and with a herald waiting. The landing isn't saved. Restart goes back to it.

## 12. The computer, on both sides

**WarBot** plays by what a player can see:
1. Landing: worth of the towns within 6 hexes, less 5 for every hex nearer than 18 to his seat.
2. The main body moves as one, within 2 hexes, for the town with the most worth for the distance. Garrisons: the capital when he's within 5, and the best two towns he could reach in 2 turns.
3. Its fastest company scouts the base while he prepares. It names a scheme only after seeing the square.
4. Then it scores the three answers. Meet if its main body has 1.2 times his strength. Rob if the base has at most one company and is nearer than his targets. Otherwise put two companies in the target worth most.
5. Pursuit: ride if two or more can be caught, else baggage if somebody can reach it, else let them go.
6. Peace: sign at 40 if the budget buys his two best towns or its own will is under 60. Refuse only when his strike force has just broken and it's within 6 of his seat. Ask when its will is under 25 and it's 20 behind. Give up a town under 45 will when it can't hold a target.
7. Second wind: stand beside the port if it can get there in the turn.

**Tests and targets.** 60 wars or more, across all pairs and sizes.
- Medium's median captures 10 or more. Small's free towns under half at the end. Under a third of wins by `army`. None at turn 40.
- Macedon on Medium: 60% to 75% on Veteran, 25% to 40% on Companion.
- Two schemes ruined in a median war, each way at least 20% of them. The bot beats one that ignores schemes by 15 points.

## 13. Cut

R20's plans and general's commands inside War, fog of war, two schemes at once, alliances, instant wins, the feint, any-hex landings. **The king's charges in War:** with four to six fields in a war, seven were never scarce, so they brought no decision.

**Cut first if time is short:** *What next* at supper, then the stand-ins, then giving up a town, then the last twelve gifts in the table. Never the goods in the square, and never the peace.

---

# Who builds what

Six owners. Nobody edits another's file. If you need a change in one, ask its owner. In the first hour **A lands stubs of every new rules file with the signatures below**, returning neutral values, with all hooks in `war.gd` calling them, and every test green. Then everyone replaces their own stubs.

| Owner | Files |
|---|---|
| **A. War core, will, peace** | `rules/war.gd`, `rules/scenario.gd`, `rules/deeds.gd`. New: `rules/will.gd`, `rules/peace.gd`. Tests: `test_war.gd`, `test_will.gd`, `test_peace.gd`, `helpers.gd` |
| **B. Fields and pursuit** | `rules/battle.gd`, `rules/army.gd`, `rules/pursuit.gd`, `rules/breath.gd`, `rules/bolting.gd`. New: `rules/fields.gd`, `rules/war_pursuit.gd`. Tests: `test_army.gd`, `test_fields.gd`, `test_war_pursuit.gd` |
| **C. Schemes and the bot** | `rules/plan.gd` (one line), `rules/war_bot.gd`, `rules/bot.gd`, `tools/godot/war_probe.sh`, `probe_sum.py`. New: `rules/scheme.gd`. Tests: `test_scheme.gd`, `test_war_bot.gd` |
| **D. Land, sea and gifts** | `rules/sea.gd`, `data/library.json`. New: `rules/landing.gd`, `rules/gifts.gd`. Tests: `test_sea.gd`, `test_landing.gd`, `test_gifts.gd` |
| **E. The field on screen** | `view/battle_view.gd`, `view/army_bar.gd`, `view/general_show.gd`, `view/plan_tablet.gd`, `view/pursuit_view.gd`, `view/pursuit_cards.gd`, `view/break_show.gd`, `view/sea_view.gd`, `view/after_break.gd`, `view/field.gd`, `view/field_prompts.gd`. New: `view/landing_view.gd`, `view/square_view.gd`, `view/field_bars.gd` |
| **F. Panels and menus** | `view/main.gd`, `view/hud.gd`, `view/war_setup.gd`, `view/war_panel.gd`, `view/deeds_screen.gd`, `data/icons.json`. New: `view/peace_view.gd`. Tests: `test_hud.gd`, `test_orders_view.gd`, `test_menus.gd`, `test_view.gd` |

## Shared state (`War.state`)

```
v: 2
capA, capB: int                    # -1 while at sea or with no court
links: [[int, int], ...]           # town cell indexes
landing: {} or {side, key, i, turn, army: [[kind, lvl], ...]}     # empty once ashore
shore: {} or {side, key}           # the landing gift, for the whole war
gifts: {got: {town name: "A"/"B"}, drained: bool, borrowed: bool, counted: bool, wine: int}
scheme: {kind: ""|"cut"|"starve"|"coast"|"bleed", stage: "rest"|"prepare"|"march"|"hold"|"done",
         since, march, due: int, base: int, targets: [int], roles: {unit id: "strike"|"screen"|"garrison"},
         posts: {unit id: cell}, lead: int, seen, spied: bool, called: ""|"right"|"wrong",
         ringed: bool, tried: {kind: how near 0..1}, learn: {screen, engine, base: int}, next: kind or "", prize: {kind, targets}, sprung: int}
fields: [{id, opened, last: int, A: SIDE, B: SIDE, broke: ""|"A"|"B", at: int}]     # at: the baggage
        # SIDE: {ids: {unit id: strength on joining}, ledger: float, ft, fn, gen: int}
chase: {} or {field: int, side, stage: "ask"|"run", k: ""|"ride"|"baggage"|"go", caught: int, struck: [int], got: bool}
broken: {unit id: turn it rallies}
officer: "" or name                # waiting for the king's question
will: {A: int, B: int}
wind: {A: {used: bool, turn: int, port: int}, B: ...}
peace: {asked: [40, 20], herald: bool, refused: int, truce: int, gave: bool, terms: {}}
generalDown: {A: int, B: int}      # turns until he's back. -1 taken
why: "peace"|"signed"|"asked"|"army"
```

`heroDown` stays as the old name for `generalDown.A` when reading old saves only.

## Shared functions

```gdscript
# A: war.gd
func cap_cell(side: String) -> Cell                       # null at -1
func cut_off(t: Dictionary) -> bool
func town_worth(side: String, t: Dictionary) -> int       # calls Gifts.worth
func unit_cost(k: String, fac: String, b: Dictionary, side := "A", t := {}) -> int
func recruitable(fac: String, b: Dictionary, t := {}, side := "") -> Array
func move_court(side: String) -> void
func supplied(u: Unit) -> bool                            # one place for every hunger rule
# scenario.gd: on_turn is awaited by Battle for both sides. told(u) as today
func fingerprint() -> int                                 # 0 in the story. In War: scheme, fields, chase, gifts, sieges, sides, truce

# A: will.gd (class Will), peace.gd (class Peace)
static func Will.add(w: War, side: String, n: int, why: String) -> void
static func Will.turn(w: War, side: String) -> void       # weariness, three quarters, second wind
static func Will.verdict(w: War) -> String                # "", "win", "lose". War.check() returns it
static func Peace.budget(w: War, winner: String) -> int
static func Peace.price(w: War, winner: String, term: String, town := {}) -> int
static func Peace.offers(w: War) -> bool                  # is a herald waiting
static func Peace.sign(w: War, winner: String, terms: Dictionary) -> void
          # terms: {towns: [int], tribute, hostages, oath: bool}
static func Peace.refuse(w: War) -> void
static func Peace.can_ask(w: War) -> String               # "" or why not
static func Peace.ask(w: War) -> Dictionary               # the terms he sets
static func Peace.can_give(w: War, t: Dictionary) -> String
static func Peace.give_up(w: War, t: Dictionary) -> void
static func Peace.truce(w: War) -> bool
static func Peace.treaty(a: String, b: String) -> Dictionary      # War.create takes one, {} in tests and probes

# B: fields.gd (class Fields), war_pursuit.gd (class WarPursuit)
static func Fields.opened(b: Battle, a: Unit, d: Unit) -> void    # from Battle._attack
static func Fields.of(b: Battle, u: Unit) -> Dictionary           # {} when in none
static func Fields.morale(b: Battle, f: Dictionary, side: String) -> float
static func Fields.bar(b: Battle, f: Dictionary) -> Array         # [ours, theirs]
static func Fields.settle(b: Battle) -> void                      # joins, merges, breaks. From check_end
static func Fields.turn(b: Battle, side: String) -> void          # closes quiet ones, rallies the broken
static func Fields.groups(b: Battle, side: String, gap := 2) -> Array   # arrays of Unit
static func WarPursuit.asking(b: Battle) -> bool
static func WarPursuit.running(b: Battle) -> bool
static func WarPursuit.free(b: Battle, u: Unit) -> bool           # Battle.cost and can_order ask this
static func WarPursuit.choices(b: Battle) -> Array                # same shape as Pursuit.choices
static func WarPursuit.choose(b: Battle, k: String) -> bool
static func WarPursuit.done(b: Battle) -> void                    # End turn calls it while running
static func WarPursuit.his(b: Battle) -> void                     # coroutine

# C: scheme.gd (class Scheme), war_bot.gd
static func Scheme.turn(w: War) -> void                           # coroutine, from War.ai_turn, instead of _ai_goals and _ai_ships
static func Scheme.order(w: War, u: Unit) -> Dictionary           # {beh, i, leash, face} for War.told, {} in an open field
static func Scheme.scout(w: War) -> void                          # end of the player's turn
static func Scheme.goods(w: War) -> Dictionary                    # {i, kind: ""|"canvas"|"cut"|"starve"|"coast"|"bleed"} for the view
static func Scheme.name_it(w: War, kind: String) -> bool
static func Scheme.spy(w: War) -> Dictionary                      # {turn, n}
static func Scheme.ask(w: War, what: String) -> Dictionary        # "where" or "next"
static func Scheme.road(w: War) -> Array                          # cell indexes, [] unless named
static func Scheme.broke(w: War, f: Dictionary, side: String) -> void     # B calls it
static func Scheme.took(w: War, t: Dictionary, side: String) -> void      # War._capture calls it
static func Scheme.drop(w: War) -> void                           # a truce

# D: landing.gd (class Landing), gifts.gd (class Gifts), sea.gd
static func Landing.offer(w: War) -> Array        # [{key, i, n, gift, near: [town], turns}]
static func Landing.reserve(w: War) -> Array      # cells, from _gen_map before the towns are dealt
static func Landing.land(w: War, key: String) -> bool
static func Landing.bot_pick(w: War) -> String
static func Landing.turn(w: War) -> void          # Macedon as the enemy
static func Gifts.has(w: War, side: String, town: String) -> bool     # awake and held
static func Gifts.shore(w: War, side: String, key: String) -> bool
static func Gifts.worth(w: War, side: String, t: Dictionary) -> int
static func Gifts.line(name: String) -> String    # the hover words
static func Gifts.icon(name: String) -> String
static func Gifts.refresh(w: War) -> void         # after any change of side, siege, unrest or cut
static func Gifts.stops(w: War, side: String) -> Dictionary           # cells marked once a turn, for move_range
static func Gifts.turn(w: War, side: String) -> void
static func Sea.reinforce(w: War, side: String, kinds: Array, port: int) -> void
```

**Events** the view listens for: `will {A, B, was, why}`, `field {id, what: "open"|"bar"|"close"}`, `break` with `field` added, `chase {what, k}`, `scheme {what: "prepare"|"seen"|"named"|"march"|"ruined"|"off", kind, how}`, `gift {i}`, `sails {i, what: "land"|"wind"}`, `spear_in {i}`, `herald {}`, `peace {terms, winner}`, `court {side, i}`.

## Rules for the hard places

- **B:** give each `Army` function an optional field. With none it must behave exactly as now, and the story's tests must pass unchanged before anything else goes in. A field's break never calls `_finish`. Members are kept by id, so a missing company counts as lost, except one gone to sea.
- **B:** use `scenario.fingerprint()` in `world_hash`. Await `scenario.on_turn` in `start_turn` for both sides, and await `start_turn` in `start`. With `breathe` unset it all runs straight through.
- **C:** in `Plan.order`, ask `scenario.told(u)` before testing `Plan.on`. Leave `goal_q` at -9999 for anyone with a role. The danger display then follows the scheme with no further work.
- **D:** ships can't cross water shut by Messana, for either side. Replace the list search in `Sea.landings` with buckets, and work it out once per port per turn.
- **A:** `check()` returns "" while `landing` isn't empty. `Deeds`: `w_cap` is for winning a war in which you took his capital, `w_towns` for holding three quarters at the end, `w_army` as now.
- **D and A:** while the map is made, flatten each shore hex and its land neighbours (mountain, river and marsh become plain) and join each shore to his seat by road. Skip the second road where it would need sea filled. Never change ground after the landing.
- **D:** `Gifts.worth` is the one price of a town, for schemes, bot, court and peace: income in tens, plus 60 for a starred town and 30 for others, 20 if coastal, 30 if it's a capital.
- **A and C:** his council is a coroutine, with `battle._breath()` between towns, aims, targets and ports, and no piece over 8 ms native.
- **C:** `Bot.turn`'s `_pursue` must not end the player's turn in War.
- **A:** a capital of -1 means at sea or no court. `cap_cell` returns null then and every caller checks. `cells[-1]` raises no error and is a corner of the sea.
- **B:** `to_dict` leaves out dead companies that are in no open field, and keeps the last 100 lines of `chron`.
- **E:** mules are the bare horse at 0.8 scale with sacks. Carts and hulls are models the game has. New art under 300 KB in all.
- **D, Library.** Mark as alternate history: a living Himera and Motya, Macedon and Rome in Sicily, Postumius as consul in 322, Messana's tolls, the shore bonuses, and the effects of Solus, Hippana and Thermae. Give no firm site for Herbita, Halicyae, Makella or Hippana. Nobody mentions Pyrrhus, Duilius, the Caudine Forks or Agathocles in power.
- **A:** `_roads` works out the pairs and throws them away. Save them as `state.links`, adding the shortest links that make one network. A founded city, and the landing, link to their two nearest towns.
- **A:** deal in this order: his seat, Syracuse, Messana, Lilybaeum, Akragas, Panormus, Henna, Himera, Segesta, the rest.
- **Everyone's tests:** each scheme can come off and be ruined on every size. The square matches the scheme. Every gift works held and sleeps when it should. Every shore is legal on 20 seeds. Saves round-trip in every stage of a scheme, in a field, a pursuit, a truce and at the table. An R20 war save opens and plays 10 turns. Voice passes.
- **C, tuning:** `Fields.LOSS`, then will prices, his income, the opening six companies. One at a time.
- **F:** 1366 by 768 is laid out as 1601 by 900. Setup panel 1500 by 820, your cards 350 by 300, his 350 by 200, one 64-high strip. Orders sit in an `HBoxContainer`, picture and cost alone when names don't fit.
- **E:** `Plan.general` is null in War. `GeneralShow` and the tablet take their list and hex from `Scheme` there.

## Order

1. **A** stubs and hooks, the coroutine council. **B** awaits it in `battle.gd`, shrinks the save, then starts on `Army` with fields. **D** the grids, shores and towns.
2. **D** landing and the starred gifts. **B** breaking and rallying. **C** schemes. **A** will and conversion of old saves. Run `war_probe.sh` with the old bot, for crashes only.
3. **C** the bot. **A** peace, second wind and treaties. **B** pursuit. **D** the other gifts.
4. All rules tests green, then 60 wars and tuning by **C**, who asks owners for number changes.
5. Screens. **F** can build setup and the single row of orders from step 1, since they need no new rules. **E** landing, square, field bars, will bar, town pictures, then pursuit. **F** town hover cards, spy and supper, the peace table.
6. Browser smoothness against R16, download under 16.1 MB, 1366 by 768 captures, 60 wars again.

---

# What was repaired in the pitch, and why

1. Small had only three legal shores against Syracuse, so it grows to 24 by 18. The shores are a fixed table per size.
2. 14 and 18 towns don't fit once shores are kept free. 11 and 15 do.
3. Gela's, Katane's and Mazara's shores aren't in the checked table. Their gifts moved to shores that are. Timber went to Naxos, since Diodorus's timber came from Etna. Phintias wasn't founded yet, so that shore is Eknomos.
4. "Sail from the capital" gave nothing, because any coastal town can already do it.
5. Five more towns could never be dealt, as Motya couldn't. The stand-ins cover them.
6. Losing everybody costs 110 and not 70, or armies fight to the last company and nobody is left to chase.
7. The deadline grows with the map, and a scheme he can't finish in time isn't chosen.
8. Bleed had no clear way to spring, succeed or fail.
9. Kentoripa and Solus gave the enemy nothing.
10. Gorgias had no school at Leontini. Drepana is a harbour, not a town.
11. The terms stay meaningful only if they carry over, so treaties are no longer first to be cut. The king's charges are cut instead.
