# R22, THE FUNERAL GAMES. Build spec

Checked by reading the code as it stands after R21. Nothing was run. [I] marks our invention. (tune) marks a starting value.

## 1. The sentence

The king has no voice, so after each battle he tells you who earned it, and you shout that man's name to the army or your own.

It asks the player to choose between winning the battle and winning the credit, and to say who gets left behind.

Greek friends broke a knucklebone and kept half each, so a debt here is half a bone with a man's name on it.

## 2. The rivals

| | Wants | Style | Wing | Secret |
|---|---|---|---|---|
| Perdiccas | To hear he was right to pick up the ring | Goes at the nearest enemy from turn 1. +15% on a company nobody has struck this turn. Never falls back, takes any bait | Companions, hypaspists | With the ring on he sealed a letter keeping Craterus in Cilicia [I] |
| Craterus | To take the veterans home | Stands until turn 4 or until struck, then goes for any enemy under half, +50% | Two phalanxes | He brought Philotas's mistress to the king as an informer (Plutarch) |
| Seleucus | You back in his file | His elephant goes forward only with a company of yours within 2 hexes | Elephant, hypaspists | He put the king's diadem on in the reeds [I]. The ancient writers disagree about who did |
| Ptolemy | To be the only man whose account survives | Off the field until turn 3, with a flag on his hex from turn 1. Strikes sides and rears, then steps back 2 | Agrianians, prodromoi | His book says he captured Bessus. Aristobulus says two Persians handed him over |

The percentages are named mods in `Battle.calc`, so the forecast lists them.

Perdiccas is stiff and hurt, Craterus blunt and warm. Seleucus drills you and Ptolemy is dry.

- Perdiccas. "I had the ring on for an hour. Nobody else in that room knew what to do next, and they've never asked me about it."
- Craterus. "I wasn't in Babylon. I was in Cilicia with ten thousand old men and a fever."
- Seleucus. "It was wet and I needed both hands to swim. So yes, I put it on my head."
- Ptolemy. "I've written up the river. You're in it. You arrive a little after me."

Craterus was never at the bedside, so no line may put him there. Seleucus and Craterus need rows in `Portraits.LOOKS` and `UIKit.CHARS`. Their film figures exist.

## 3. A battle with a rival on the wing

**Setting up.** `Scenario.build` calls `Rivals.join(b)` after `Army.join`. It puts his two companies on one end of our line, `ally: true` with `Unit.wing = id`. They count in our army bar, as allies do now. He takes one of your places in line on every difficulty, unless you wear the wreath. The enemy is made fuller to match by `Rivals.STIFF[chapter][difficulty]`, 1.05 to start (tune), on top of `King.STIFF`.

**One turn.**

1. Your turn begins. Each wing company has a line to where it will go and on to whom it will strike.
2. You move. The lines are worked out again after every order.
3. You press End turn. The wing moves, then your standing orders, then the enemy.

The pitch let Perdiccas move before you. That's dropped, because his line would have had to guess the enemy's turn.

**The line must be honest.** `Rivals.think(b, u)` both draws the line and makes the move, with no dice. Model it on `Standing`, trying `move_range` against `targets_from` and placing his companies in order. It can't call `ai_unit`, which rolls for special blows. If a target is dead when a company's turn comes, it thinks again. Draw with the code behind `_arrow` and `_draw_wishes`.

**Limits.** `can_order` is false for his companies unless borrowed, and `on_their_own` skips them. He won't take the spear, a camp or the hinge for its own sake, or a hex you've ordered somebody into. He uses no special blows. In the pursuit his men ride under your orders.

**Borrow his men.** Once a battle, from his card. Both companies obey you for this one turn and cost no command. What they break is his. It costs half a bone. If he owes you, he's paid. If you're square, you owe him. If you owe him already it's closed. One turn is the limit, so a debt can't switch a rival off for a battle.

**Three things that move a bone,** once each a battle.

| | When | Result |
|---|---|---|
| Save his wing | You break an enemy beside a company of his that is under two thirds or wavering | He owes you |
| Take his kill | You break an enemy his men struck on their last move | You owe him |
| Leave him to it | Both his companies break with none of yours within 3 hexes | You owe him |

A blow that is both a save and a theft is a save.

**Let him bleed.** Each company of his that breaks takes a leaf off his count, down to none. His card says it beforehand. "In trouble. If they run he loses a leaf." That is the honest gain. Leave him to it is the price of doing it twice and from far off.

**On screen.**

- His lines, dim until you point at him or his target.
- "Craterus 3, Menon 4" under our half of the army bar. Point at it for what earned each leaf. War shows nothing new there.
- His card, with his next move in a sentence, the borrow button and the bone.

**The forecast** gains one line, only when the blow may break the target.

- "Saves Craterus. He'll owe you one."
- "Takes his kill. You'll owe him one."
- "Himilco gets away."
- "Nowhere to run. This takes Himilco."

If two apply, the captain's shows and the other goes in the hover.

The danger colours judge his wing where it stands now, as they do for standing orders. The hover says so.

## 4. Credit, judgement and standing

**Leaves** go once for each enemy company, to the first man to make it run or destroy it.

| | Leaves |
|---|---|
| A company | 1 |
| Reaching the spear first | 1 |
| A captain's company | 2, in place of 1 |
| The general, by the killing blow or the last blow on him before his army breaks | 3, in place of 1 |

Panic, fire, the pursuit, companies that run when the army breaks and the king's own blows give none.

**The count.** The marshal is judged on his two companies, you on your best two, yourself and any ally under your orders included. That keeps a line of eight from beating two by numbers. Ptolemy keeps the tally in his own battles and starts at one, and the hover says who is counting. The higher count earned the day. A tie goes to the marshal.

**The page** comes after the chapter's choice and before the summary.

> Alexander. "Craterus broke four of them, {H}. Go on, tell them who won it."
>
> **Shout Craterus.** He picks the long road, and his friends take one of your places.
>
> **Shout Menon.** You pick the road and march with 9 companies in place of 8. You'll owe Craterus one.

If you change the name he lets it stand. "Is that what I said? All right. It sounded better the way you did it."

**What a wreath is worth.** The man last shouted wears it until the next judgement.

- **You.** The next wing takes no place from you, and you pick the next road.
- **A marshal.** The next wing takes a place, and he picks the road. Perdiccas and Seleucus take the short one, Craterus and Ptolemy the long one. The map marks it with a line from him.

Eryx has no roads. Everything after it does.

**The bone at a judgement.**

| Who earned it | Bone now | Shout him | Shout yourself |
|---|---|---|---|
| Him | Square | Nothing | You owe him |
| Him | He owes you | Nothing | Square |
| Him | You owe him | Nothing | Closed. "He won't have it twice." |
| You | Square | He owes you | Nothing |
| You | He owes you | Nothing | Nothing |
| You | You owe him | Square | Nothing |

**So that neither button becomes a habit:**

1. One bone per man at most, either way.
2. You can hold two debts from the marshals in all. With two in hand a gift buys nothing, and the button says so.
3. Giving always costs the place and the road.

If the probes still find one policy winning the next battle by more than 5 points, turn one dial. When taking wins, a called favour works twice in its battle. When giving wins, favours can't be called before turn 3.

When a bone can't move, a leaf does. A second theft is his leaf. A save by you when he can't owe you more is one more leaf for you.

**The standing** is a strip in camp with five names, their wreaths, their half bones and the last reason. "Craterus, 2. Held the ford at the Halycus." At the end of Carthage the king says the name with most wreaths, ties going to the man wearing it. You shout that name or your own, and it's kept as `heir_said` for the Pillars.

**Odd cases.**

- **The king is dead.** Perdiccas reads the count and you still shout. If he died today, his last hour comes first.
- **The battle is lost.** No judgement. Bones and leaves stay in `scenario.state.rival` until `Rivals.settle`, so Fight again forgets them and gives called favours back.
- **You fell and it was won.** The page is the same.

`MenScreen.wreath` already gives a company "the king's wreath". Rename that "the company's wreath".

## 5. Favours

**The man you owe calls it** the evening before a battle, where a captain's request goes (`camp_screen._ask`). One an evening, oldest first, and the captain waits.

| | He calls yours | You call his, in battle |
|---|---|---|
| Perdiccas | He throws the spear, as far as the rules allow | A company that has struck strikes again |
| Craterus | Your most experienced company fights under his orders today, whoever has the wing. Its kills aren't yours | One company can't be made to run this turn |
| Seleucus | One company he names ends each turn within 2 hexes of his elephant until turn 5 | Fresh hypaspists take a worn company's place in the line, and it walks off alive |
| Ptolemy | You'll shout his name today, whatever happens | He names the enemy's plan, and it counts as your call |

- Agree and the debt is paid. Refuse and it's gone too, but your army starts 15 morale down (tune). The card shows both.
- Seleucus calls only when he has the wing. If you press End turn with his company too far off, the game warns you, and going ahead costs the same 15.
- Ptolemy's promise leaves one button on the page and makes no new bone.
- You may call one favour a battle, from anybody who owes you, on the field or not. It works twice in that battle. If the enemy has no plan to call, Ptolemy's is greyed out.

**The bone from Opis.** Seleucus holds one of yours from the start. "From Opis. He hasn't said what for." He calls it at Tunis. After Lilybaeum he explains. The king asked him for fourteen men and he brought thirteen [I]. Nothing earlier may hint at it, the Library included.

**Secrets.** The first time a debt with a man is settled, he tells you his the next evening. Keep it and he owes you one. Tell the king and he loses his latest wreath, and is done with favours.

## 6. Captains who come back

A captain leads an ordinary enemy company, 15% fuller, with a name, crest and scar on its card. `Unit.cap` holds his id, never `boss`, which each side may have only once. One a story battle from Eryx, seated after `Roads.apply`.

**One rule for getting away, in Story and War.** When his company breaks he gets away unless he's shut in, with every hex beside him blocked, held, or touching a company of ours. Two of ours on opposite sides usually do it. The pursuit can also catch him. Taken, he's gone for good. The leaves count either way.

**He comes back** two battles later, or in the next after a retreat, with a scar, a word about last time and a trick. `apply_damage` adds up what hurt him in `Unit.hurt`.

| Hurt most by | Trick, on his card and in the forecast |
|---|---|
| The side or rear | No flank bonus while a friend stands beside him |
| Missiles | Half harm from them |
| A charge | His men brace every turn |
| Anything else | 15% harder on whoever broke him |

The second time he adds another. A man due back takes the place before a new one is made.

New ones come in the order Himilco, Adherbal, Maharbal, Carthalo, real names on invented men. Ailymas already gets away at Eryx, so on that road he's the first back. "You came at me from the left last time. I sleep on that side now, so I've had a while to think about it."

**In War** each strike force from `Scheme` has one, named from `WarTale.CAPTAINS` or, for Macedon and Syracuse, `Company.FOLK`. He's back in 4 turns with his trick, or your prisoner. At the peace, hand him back for 10 more to spend on terms or keep him out of the next war.

## 7. Sound the retreat

**Where.** On the defeat screen beside "Fight again", from Eryx to Tunis. Also in battle from turn 4 while our bar is under a third, and hidden otherwise. Never at the Beach or Carthage, and never twice running.

**The page** shows the three companies nearest the enemy and what will probably become of each (per cent, tune).

| | Dead | Captured | Waiting |
|---|---|---|---|
| Under half | 50 | 35 | 15 |
| Half or more | 35 | 40 | 25 |
| Half or more on a hill, in a wood or at a ford | 20 | 45 | 35 |

The roll uses the battle's own seeded dice, so a reload can't change it. You hear at camp.

- **Dead.** The company is lost and its captain goes on the list of the dead.
- **Captured.** At the next camp an envoy asks 1,000 drachmae, once. Pay and it's back at half strength.
- **Waiting.** He walks in two chapters later, by Carthage at the latest, at half strength and a level up. "They stopped looking after three days. I'd eaten the belt by then. Is there bread?"

A fourth card offers the marshal's wing, and nobody of yours is left. If he owes you, that pays it. If you're square, you owe him. If you owe him already he isn't offered.

**The price,** said on the button. "The war goes on. Perdiccas takes the credit."

- No pay and no plunder. The wing's marshal wears the wreath and picks the next road.
- The next enemy army has one more company and 1 more momentum, and today's captain is with it.
- If you fell, you start the next battle at two thirds. The king's charges stay spent, and a dead king stays dead.
- The marshal makes the chapter's choice.

| Chapter | His choice |
|---|---|
| Eryx, hold | Ptolemy makes allies of the Elymians, as a win does |
| Eryx, storm | Ptolemy strips the gold |
| Halycus | Craterus hands Agathocles to Syracuse |
| Lilybaeum | Perdiccas sacks it |
| Landing | Ptolemy keeps the fleet |
| Tunis | Seleucus takes Bomilcar's offer |

**In the code.** A defeat reloads the campaign today. A retreat keeps the live one and runs `King.settle`, `Campaign.absorb`, the rear, `choose()`, `Rivals.retreat`, then `ch += 1`. `win_battle` isn't called. Lilybaeum still shows its act page, so the king tells Menon there as he would after a win. Each chapter needs a few lines on how the army got past a lost field.

## 8. What a new war remembers

It's cheap, so it's in. `user://captains.json` keeps up to two living captains per power beside the treaty. They lead that power's first strike forces next time. Its first scheme leans towards a town the last peace took from it, and the captain says so on turn 1. "You signed for Halicyae. I was born there." The treaty already holds the town names.

Bots never write the file. "Start this war over" passes the same captains in, as it does the treaty.

## 9. Chapter by chapter

Places are with the wreath, then without.

| Battle | Wing | Places | Captain | What the wing asks |
|---|---|---|---|---|
| Beach | None | 5 | None | The first battle teaches enough |
| Eryx, hold | Ptolemy | 6, 5 | Ailymas, the general | He comes on turn 3 behind the men you're holding |
| Eryx, storm | Ptolemy | 6, 5 | Himilco | He goes round for the company you want |
| Halycus | Craterus | 7, 6 | Next new man | He stands until turn 4, then wants all you've half beaten |
| Lilybaeum | Perdiccas | 9, 8 | One due back | He goes first and alone. Save him or let him bleed |
| Landing | Ptolemy, from his ships | 9, 8 | One due back | He lands on turn 3 at the flag |
| Tunis | Seleucus [I] | 10, 9 | One due back | The elephant goes only where you go |
| Carthage | You choose | 10, 9 | One due back | You'll owe one to the man you pass over who has most wreaths |

If nobody is due back, the next new name comes. The skill that adds a place at Carthage still does, in both `Campaign.slots()` and `spawn_roster`.

At the supper before Eryx the king gives the rules, and Menon the first wreath, for the Beach. You start in front and have something to lose. Craterus is named there as the man who brought the veterans.

## 10. Library

New, each with its alternate history marked.

- **Craterus.** Cilicia, the veterans, his death in 321. Ours, his return to Alexander and the misheard word. No ancient writer links it to his name. That's a modern guess.
- **Seleucus.** Hypaspists against elephants at the Hydaspes. Ours, his elephants here and the diadem.
- **The Funeral Games.** Patroclus, and the contest for valour old Atarrhias won in 331 (Curtius 5.2). Ours, the standing.
- **Half a Knucklebone.** Tokens split between friends. Ours, debts among marshals.
- **The Men Who Hold the Rear.** Xenophon's march.
- **The Ransom of Prisoners.** Rhodes and Demetrius set 1,000 drachmae for a free man (Diodorus 20.84). Ours, Carthage asking it for a company.

Corrected.

- **The Last Plans.** Craterus apart from the men round the bed.
- **Perdiccas and the Ring.** Plutarch gives him Hephaestion's cavalry, and Arrian says nobody was named. Say both. Perdiccas really did have Craterus's last orders cancelled. The letter is ours.
- **Ptolemy.** Bessus, both ways.
- **Bostar, Gisgo and the Others.** The four new captains.

Check the knucklebone and Curtius 5.2 against the texts first. If one can't be checked, leave the reference out. The letter and the bone from Opis unlock once you've been told.

## 11. Save fields and old saves

**Campaign,** in `create()` and `upgrade()`, each with a tidy because JSON numbers come back as fractions.

- `rivals {id: {wreaths: [{ch, why}], bone, since, told, secret}}`, bone being -1, 0 or 1
- `menon_wreaths`, `wears`, `favour {id, agreed}`, `heir_said`
- `captains [{id, name, face, scar, tricks, met, by, back}]`
- `rear {company, fate, due}`, `retreats`, `last_retreat`

**Battle.** `scenario.state.rival` holds the wing's man and what was borrowed, saved, stolen and called. It's saved and hashed already. `Unit` gains `wing`, `cap`, `leaves`, `counted`, `his_t`, `hurt`, `hit_by` and `trick`, which `Unit.to_dict` saves by itself. **War** gains `state.captains` in `War.fresh()`.

**Old saves.**

- A campaign opens with a wreath for Menon for each battle won, wearing the last, and Seleucus's bone if Tunis is still to come.
- A battle half fought finishes with no wing and no judgement, because `Rivals.on(b)` is false without `state.rival`. A win gives Menon the wreath. A retreat gives it to Perdiccas.
- A war opens with no captains, and the next scheme brings one.

## 12. Bots

All of it lives in `rules/`. `story_probe`, `retry_probe` and `campaign_probe` each have their own loop and must call `Rivals.settle`, `Rivals.judge` and `Captains.settle` as `main.gd` does.

- The wing plays by the same function for bots and people.
- The bot prefers a blow that saves the wing. It takes his kill only for the general or with our bar under half. It borrows or calls a favour when that turns a forecast into a break.
- It shouts whoever earned the day, but gives its own day away when no road comes next, they're square and it holds fewer than two debts.
- It agrees to every favour, keeps secrets, and pays a ransom it can afford after repairs.
- It never retreats unless a switch says so.

## 13. Tests and probe numbers

**Tests.**

1. Drawn line and move match for all four men over 200 seeded turns.
2. A wing company obeys only on the borrowed turn, and never takes the spear, a camp or an ordered hex.
3. Leaves come once a company, and never from fire, panic, the pursuit or the king.
4. Every row of the bone table, the cap of two, the tie and the dead king.
5. Fight again leaves the campaign as it was, favours included.
6. The forecast's save, theft and captain lines match what happens over 200 blows.
7. A captain shut in is taken and one with a way out isn't, in both modes.
8. A retreat from each chapter reaches the next with the right flags, places and charges, never twice running, with the same fate after a reload.
9. R21 campaign, battle and war saves open and play on.
10. The voice check on every new string, a `"dead"` variant for each Alexander line, and no hint of the Opis secret before Lilybaeum ends.
11. The bar, both counts and the forecast's extra line fit at 1366 by 768.

**Probes.** 16 campaigns each on Veteran and Companion, against `docs/probes/r20-*`.

| Number | Must be |
|---|---|
| Veteran, each chapter | Won within four tries |
| Companion, each chapter | Won once in six. Tunis was 15 of 36 |
| Median turns in a win | 8 to 12 overall, no chapter shorter than in R20 |
| General's death decides | Under half. It was 10 of 223 |
| The marshal earned the day | 35% to 50% of wins |
| Either button, default bot | Two thirds at most |
| Next battle won after always yours, always his, mixed | Within 5 points |
| His wing breaks completely | 10% to 30% of battles |
| Bones moved in battle | At least one in the middle battle |
| Captains taken when broken | 30% to 60%, and one met twice in the middle campaign |
| Retreat at each first defeat, Veteran | Half the campaigns finish |
| War, Macedon on Medium | 60% to 75% on Veteran, 25% to 40% on Companion |

**Two warnings.** The Landing, Tunis and Carthage take 6 turns in the middle Veteran win today, under the floor of 8. Two more companies on our side would shorten them, so tune those first with `Rivals.STIFF`, towards 8 while Companion Tunis holds. War on Companion was at 26% against a floor of 25%, so captains there are no fuller than other companies.

## 14. Build order

One owner per big file. Everybody else hands over a function and the line that calls it.

| Piece | Owns | Makes |
|---|---|---|
| A. The wing and the count | `battle.gd`, `unit.gd`, `scenario.gd`, `campaign.gd`, chapters, new `rivals.gd` | Rules of sections 3, 4, 5 and 11 |
| B. Captains | new `captains.gd` | Section 6 and the shut in rule |
| C. Retreat | new `retreat.gd` | Section 7, no screens |
| D. War | `war.gd`, `scheme.gd`, `peace.gd`, `war_tale.gd` | Captains in War, section 8 |
| E. The field | `battle_view.gd` | Lines, flag, crest |
| F. The frame | `hud.gd`, `army_bar.gd` | Counts, his card, forecast line, buttons |
| G. Between battles | `main.gd`, `camp_screen.gd`, `road_map.gd`, new judgement and retreat pages | Sections 4, 5 and 7 on screen |
| H. Words | `story.gd`, `tale.gd`, `library.json`, portraits | Every string, section 10 |
| I. Proof | `bot.gd`, `war_bot.gd`, `tools/`, `tests/` | Sections 12 and 13 |

1. A alone, short. Save fields and empty functions with their final names. Merge.
2. A, B, C, D and H side by side, with I writing tests.
3. I probes the story as soon as a wing can fight, before any screen is built. Fix length and lopsided buttons now.
4. E, F and G side by side.
5. The war probe, then tuning. One probe on the machine at a time.
6. Captures of the line, a save, a judgement, a returned captain and a retreat.

## 15. What to cut first

1. Choosing the man at Carthage. Whichever marshal has most wreaths takes the wing.
2. A captain's second trick.
3. The retreat button in battle. The defeat screen keeps it.
4. Secrets as a choice. The men still tell them.
5. The town the next war's first scheme leans towards.

Never cut the shout, the half bone or the line that shows his next move.
