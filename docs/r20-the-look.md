<!-- Picked by the writers' room, Dec 23. Pitch 1 of three. -->
# R20: He Can't Help Looking

The enemy general can't help looking at the one thing his plan depends on, so you watch him, work out what he's up to, and wreck it before he springs it.

## 1. The look

- New `rules/plan.gd`. `Battle.plan`: {kind, stage, hinge cell, roles {unit id: role}, called, used []}. Saved and hashed.
- The look is **view only**. Never write it to `Unit.facing`, which decides flanks. At the end of each enemy turn, and at the start of the battle, the general's men turn to the hinge and his standard leans toward it. It is always honest.
- Clicking him swings the camera low behind his shoulder, looking where he looks, for 2 seconds. No text.
- **Call it.** Once per plan, before it springs, the same click offers a wax tablet with five small drawings. Right: +1 momentum for us and the hinge is ringed on the ground. Wrong: +1 for him. Breaking a hinge works whether it was called or not.
- He stays behind his line. In story and single battles drop the turn and losses triggers in `boss_commits`. He rides out only when wounded below 60% or when his army is under 35. At Byrsa he still comes down when the quarters fall.

## 2. The five plans

Roles go to existing companies and override `guard`, `ai` and Spear parties while the plan runs. Forms on his turn 1, moves on turn 2, springs from turn 3, abandoned after turn 5 (counted from the plan's start). **Sprung:** strikers deal +25% that turn and our army loses 8.

| Plan | What you see | Springs | Hinge |
|---|---|---|---|
| Double envelopment (7+ companies) | T1: two fastest pairs march outward, centre stands. T2: wings draw level with our ends, centre steps back 1 | Both wings within 2 hexes of our end companies | The middle hex between the centre and the wing nearer us. It locks after T2. A company of ours within 1 hex of it at the end of our turn and still there after his breaks it. So does routing either wing |
| False retreat | T1: two light companies come within 2 and throw. T2: they go back 3 in ranks, still facing us. Real routers show their backs | Two of ours within 2 hexes of the marked killing ground. Two foot strike | The bait. Hit it from flank or rear, or keep everyone out for two turns |
| Refused flank | T1: one end two deep, the other 3 hexes back in steps. T2: only the deep end advances | Deep end's first contact | The last company of the thin end. Rout it, or hit its flank or rear |
| Hidden reserve | Two fewer companies on the field than the camp count, and dust behind one rise. The line leaves a gap there | His plan turn 4, or a 3-hex gap in our line | The reserve. End a turn within 2 hexes and it is revealed, and fights at once without the bonus |
| Hammer from the woods | Birds up from one wood on T1 and T2. The line halts 3 hexes short and edges away from it | One of our end companies within 3 hexes of the trees | The wood. End a turn in or beside it, or set it alight (not in rain or storm) |

Hidden companies come out of his normal army and are never extras. Add `Unit.hid`: not drawn, not targetable, absent from our forecasts. Marching into one stops the company a hex short and reveals it.

**Broken:** he loses 2 momentum and 8 army morale and gives no command next turn. His companies fight on plain orders that turn. Then he picks an unused plan. When none are left he fights plainly.

**Choice:** weights 40/35/25, and he never opens with the plan he opened with last attempt.

| Battle | Plans |
|---|---|
| beach | refused flank, hidden reserve, hammer (woods, columns 11 to 13) |
| eryxA | envelopment, false retreat, hammer |
| eryxB | false retreat (outer two run for the gate), hammer (woods, columns 14 to 16), hidden reserve (behind the temple houses) |
| halycus | envelopment (both fords), refused flank (one ford), false retreat |
| lily | false retreat (field companies run for the gate), hammer (woods before the wall), hidden reserve (in the houses) |
| landing | false retreat, envelopment, hammer |
| tunis | refused flank, hidden reserve, envelopment. Never uses Bomilcar's wing |
| byrsa | hidden reserve (houses), false retreat (up the main street), refused flank (one gate heavy, one thin) |

Single battles use any plan the army and map allow. War stays as it is until R21.

The danger display must go through the same plan orders the AI will follow. The one thing it leaves out is hidden companies.

## 3. His momentum

Starts at 2, +2 a turn, maximum 6, shown as six small pips beside his half of the bar. Spear ours: -1 each turn. First flank or rear hit on his army each turn: -1. Taking the Spear still pays him as now. One command a turn, called with a horn. Remove `foe_spends` and the free storm, rocks, whip, oath, fire, stampede, twice and hit-point reserves. They live on only as commands. Dead, he gives none and his plan ends.

| General | Commands (cost) |
|---|---|
| Bostar | Lock Shields: foot within 2 (1). Beacon: a company moves again (2). Hold the Road: a company can't rout this turn (2). Marines Ashore, once (4) |
| Ailymas | Wheel: strike, then ride off 2 (1). Javelin Storm: 12 to all within 2 (2). Fire the Olives (2). All Riders to Me: two riders strike one target (3) |
| Entellos | Stones: 12 to three companies within 3 (1). Goat Path: a javelin company moves 5 through woods (2). Bar the Gate: +30 (2). The Lady's Hour: no routs this turn (3) |
| Gisgo | Whip: chariots +4 movement (1). Wheel About: a chariot turns and can act again (2). Libyans Forward, once (2). Through the Ford: every chariot charges (4) |
| Hamilcar | Change the Watch: swap two companies (1). Sortie: one company out and back (2). Boiling Sand: 10% to ours beside a wall, shield bonuses gone (2). Sacred Band to the Breach, once (3) |
| Naravas | Scatter: riders can't be flanked this turn (1). Javelin Storm (2). Ride Round: a rider +6 movement (2). Down to the Sand: three riders on one target, +25% (3) |
| Hanno | Close Ranks: foot take 15% less (1). Drivers Hold: no bolting this turn (2). Send to Bomilcar: works only if the wing was hurt (2). Stampede (4) |
| Hasdrubal | Shut the Quarter: block one street hex for a turn (1). Arm the Street: needs the arsenal (2). The Vow: Sacred Band can't rout, needs the temple (2). Open the Doors: needs the stables (4) |

Arm the Street and Open the Doors replace the city's free spawns.

Single-battle generals get Lock Shields, Beacon, Hold the Road and Javelin Storm.

## 4. Army morale

One thin bar at top centre, two halves meeting. Numbers only on hover.

`morale = 100 - 120 × (strength lost ÷ strength fielded) - ledger`

A company counts at its full strength. Destroyed: all of it. Routed: half, returned if it rallies. Arrivals add to strength fielded, so the bar rises when they come. Generals, the king and engines don't count.

Ledger: flank or rear hit 2 (at most 6 a turn). Camp 12. Spear held by the other side 8, returned if won back. Plan sprung 8 to us, plan broken 8 to him. General killed 18, and his death can't take the bar below 10. The king's death costs us the same 18. Menon's death still loses.

Change `die()`: a boss's fall costs his companies 12 morale, 20 within 2 hexes, not 35 for all.

An army breaks at 0, or with one fighting company left. If both break, whoever is acting wins.

**Camps** (needs a tent prop): beach fort (5,2); eryxA (9,11); eryxB (8,1); halycus (9,0); lily (3,3); landing (9,0); tunis (8,0). Byrsa has none, and each quarter costs him 4.

Remove "general dead = win" from every chapter's `check()` and from single battles, and rewrite the objectives ("Break Bostar's army"). Eryx A is won by holding 8 turns or by breaking him.

## 5. Eight set pieces

- **beach: the feint (Hydaspes, 326).** A sixth company waits in a boat. Change Ptolemy's line to "You have five companies ashore and one more still in a boat." Each turn send the boat 5 columns left or right, or land it. While it rows, the nearest guard company marches to face it, down to row 7. After two feints he stops believing it and it goes home. *Land early, or keep pulling his line apart?*
- **eryxA: the silent drill (Pelium, 335).** Once each, a foot company that neither moved nor struck last turn can shout. Riders within 3 lose 20 morale and go back 2. *Is that worth a turn of blows?*
- **eryxB: wagons (Thrace, 335).** On turns 2, 4 and 6, until the gate falls, a wagon stands outside it for one turn, pole pointing down the straight hex lane holding most of our men. Next turn it rolls 7 hexes. Shield wall: 5% lost and it goes over them. Caught standing: 35%. *Step aside and it runs on to whatever is behind, the engine included.*
- **halycus: lanes (Gaugamela, 331).** "Open lanes" takes a foot company's turn. A chariot that charges it does no harm, stops at the nearest free hex behind, back turned, and can't act next turn. The AI judges the charge as if the ranks were closed. Bracing stops it dead but costs men. *Who opens, and who waits behind?*
- **lily: climbers (the Sogdian Rock, 327).** Before turn 1 send one foot or light company. It loses 10% and appears on turn 4 at (5,1), hidden. Show linen flags and his army loses 15. Or stay hidden two turns, get beside the gate at (6,4) and open it. Any strike reveals them. *Frighten him or let us in?*
- **landing: ship catapults (the Jaxartes, 329).** Six volleys, one a turn, at a hex marked a turn ahead, up to 6 hexes from the water. 40 there, 20 around it, friends included. His men avoid the mark. *Kill, or shut a road?* The Library notes that Arrian puts the engines on the bank and Curtius on the rafts.
- **tunis: elephants (the Hydaspes, 326).** An elephant under half strength bolts 3 hexes straight away from whoever hurt it, once, costing everything in its path 20%, then can't act next turn. Hovering an attack shows the path. Hanno's own beast never bolts. Give every difficulty two ordinary elephants, (7,3) and (11,3), and below Companion drop the Iberians at (5,2). Ours bolt too. *Where do you shoot from?*
- **byrsa: over the wall (the Mallian town, 326).** Once, the king, standing beside the wall, jumps down inside. For two turns he takes half damage, every enemy within 4 goes for him, and any quarter within 4 stops working. End a turn with a company beside him by then or he is struck down: two charges, or his life if he has fewer. The panel says so first. If he's dead, a chosen company goes, and is lost if not reached.

New models: wagon, rope, linen flags. The boat is the cargo hull made smaller.

## 6. The break

After the blow finishes: music and battle sound drop to wind. The camera pulls up once and stays. The lowest-morale company in contact throws down its shields, then its neighbours, ring by ring, 0.4 seconds a ring, 6 seconds at most. Companies touching nobody go last. The general stops looking at us and turns to his men. Skippable. All routed companies then run one move.

If we break it plays the same way and we lose. The battle restarts as now.

## 7. The pursuit

Three choices with their price, then one free turn: every company moves and acts at no command cost.

- **Ride them down.** Horse and light foot move +2 hexes and take no counterblow. A routed company struck is gone. Every two caught is one company fewer in the next battle against Carthage, two at most, taken from its plain companies. Every company that struck starts our next battle at 80 morale.
- **Take the camp.** End on the camp hex: 1,500 drachmae and 2 supplies. If we took it during the battle, 500 is paid then and this choice is closed.
- **Let them go.** 600 drachmae ransom and one `let_go` mark (not the story's `mercy` flag). Each mark starts every later enemy army 5 lower, 15 at most.

No pursuit at Byrsa or in single battles. At Eryx A it comes only if he broke. After Entellos, riding down counts against Gisgo's army, since Carthage hires what's left.

A living general is taken at the end, so Bostar's, Entellos's, Hamilcar's, Naravas's and Hasdrubal's scenes stand. Hanno won't leave and dies in the rout, so his outro stands. Ailymas rides away. Gisgo alive needs one new line. Agathocles: "Gisgo's tied to his own wheel and the rest is firewood. So, my price."

## 8. What they say

One line at a time, over the speaker, no pause.

| | Made | Called right | Broken |
|---|---|---|---|
| Bostar | You know your places. Go to them. | He's seen it. Hold anyway. | That was the only good idea I had. Give me a minute. |
| Ailymas | Ride how I showed you. | Somebody up there keeps horses. | Back! Leave it, we'll try the other side. |
| Entellos | Wait till you can see their teeth. | They've got a shepherd with them. | My grandfather's trick, and he lost with it too. |
| Gisgo | Walk the horses. Nobody runs yet. | He's looking right at it, damn him. | Turn them round before they foul the traces! |
| Hamilcar | Do it without trumpets. | So he can read. That's a pity. | Send to every tower. We start again. |
| Naravas | Let them think we're bored. | Good. I was afraid he'd be stupid. | I liked that one. Bring me my other horse. |
| Hanno | Tell Bomilcar nothing. | Who told him? Find out who told him. | Then we do it the slow way. |
| Hasdrubal | Every street has its orders. | He's had a map drawn. | Close that street and open the next. |

Menon, right: envelopment "He's watching that gap. So that's where we go." Retreat "Nobody runs that tidily." Refused "He's worried about the man on the end." Reserve "There's nothing on that rise, and he won't stop looking at it." Hammer "He keeps looking at those trees." Wrong: "I'd have sworn to it."

## 9. Tests

- 20 bot games per battle: three plans or more seen; the general's death is the breaking blow in under half of wins; median 8 to 12 turns; the lower bar changes sides at least once in most.
- A bot that breaks hinges beats one that ignores them by 15 points or more. If not, raise +25%.
- An army at one company never wins. Saves round-trip mid-plan and mid-pursuit. The look always points at the hinge. Every plan can spring and can be broken on every map in its table.
- Never more on screen than one bar, one row of pips and one line of speech.

**Cut first if time is short:** the dust, then Shut the Quarter. Never the look.

## What was changed in it, and why

Pitch 1 has the sentence a player would repeat: the enemy general can't help looking at the thing his plan depends on. It needs no rules knowledge, it's one habit to learn, and it turns reading the field into a guess with a stake. Pitch 2's dipped standard is close, but its sentence tells one lucky story and gives no idea to pass on. Pitch 3's sentence is about the rout, not the enemy general's mind, and Menon names the plan aloud on turn 3, which spoils the reading.

What was wrong in Pitch 1 against the real code, all fixed in the spec:
1. Unit.facing decides flank and rear hits (battle.gd calc), so turning the general to look would expose his back. The look must be a separate value that only the view uses.
2. A face can't be read from the height turns are played at. The standard has to point too, and clicking him brings the camera down behind his shoulder.
3. boss_commits sends him forward between turns 3 and 7, hang_back moves him, and his old abilities fire for free. All three have to go or become paid commands.
4. Killing a boss takes 35 morale off every enemy company, which would break the army by itself.
5. With income of 1, holding the Spear shut him off for the whole battle.
6. concealed() only hides our companies, guards never leave their posts, and the danger display would lie about planned moves.
7. The envelopment hinge sat between moving companies. It has to lock to a hex.
8. No table said which plan works on which map, and walled maps had none.
9. Beach: Ptolemy says there are only five companies, so the boat needs a source. Eryx B: the painted road runs away from our line, and the engine isn't on it. Tunis: on normal difficulty only one elephant besides Hanno's exists. Byrsa: the arsenal is five hexes from the wall, so nobody can jump down beside it. Lilybaeum's wall runs north to south.
10. A lost battle restarts as if it never happened, so companies can't be saved by reaching our edge. 'Mercy' is already a story flag (Lilybaeum spared). Mercy costing an extra enemy company made it a trap. 400 drachmae is too small beside the 2,500 the Beach pays. The last battle has no next battle to pay a pursuit off in.
11. Ailymas said 'down there' about men above him, and Hamilcar's line about Bostar contradicts the spared-Bostar story. Gisgo's outro says he is dead, and Hanno's does too.
