# R23, THE CAUDINE FORKS. Build spec

Act III, Rome, opens here. Three writers pitched separately and a judge picked one, "The Way Out", whole. [I] marks our invention, (tune) a starting value.

## 1. The sentence

**You catch two Roman armies in a valley by showing them a way out, and what you do with them that night is what you fight for the next three battles.**

Until now you won by breaking the other army. Here you win by leaving a hole, by not striking a man, and by stopping.

## 2. Why Italy

After Carthage a Samnite, Gavius Pontius, crosses the sea and asks for the king who took it [I]. He can bring both consuls into a pass near Caudium. He hasn't the men to hold it. The king's uncle, Alexander of Epirus, was killed at Pandosia in 331 and is said to have complained that he had met men in Italy while his nephew fought women in Asia. Livy stops his history to argue that Rome would have beaten Alexander, and names Papirius Cursor as his match.

The real battle was in 321 BC. Ours is in the autumn of the same year. The Pillars of Heracles wait until Rome is settled.

- **With the king alive** he wants to see the river where his uncle died, and Rome after it.
- **With the king dead** Pontius asks for whoever is in charge. The marshals look at each other and Menon says yes. Ptolemy still has the body in a cask of honey and hasn't left for Egypt. He says he'll go from the Pillars. (Act II's closing lines have to change to allow both.)

## 3. The battle

### The ground

A long green bowl with a stream, high wooded hills all round it, and six ways out. Each way is a straight path one hex wide:

- **the trees**, where the path leaves the bowl. Pines stand on both sides of it, sawn nearly through.
- **the mouth**, **the neck** and **the top**, one after the other, climbing.
- **the rim**, a path that joins the six tops outside. We stand on it. Nobody else can get there except through a top.

Everything else round the bowl is mountain. The rim is quick going, so a company can cross from one way to the next in one turn and to the one after that in two.

Fourteen Roman companies stand in the bowl, seven under each consul: **Postumius** and **Veturius**. There is room to fight in there, and nothing to gain by it.

You have your line, Menon, the king if he's alive, and Craterus on the wing with his two. Pontius brings two companies of Samnites who obey you (allies). That is enough to hold about four ways of six.

### What a consul sees

Each of the two wants one way out, and **he goes where he sees fewest shields.** If two are even he takes the nearer. Veturius never picks the one Postumius has picked. A dashed line on the ground runs from each consul to the way he'll take, and it never lies. He looks again after everything you do, so the line swings while your finger is still on the mouse. When you press End turn he goes where the line went.

**Shields.** Click a way out and it changes between two states:

- **Showing.** Everyone of ours at that top stands up, and if there's a band of shepherds free they stand up beside them with spare shields. A company counts 2 and a band counts 1 (tune). There are three bands (tune).
- **Lying down.** Everyone there lies flat, the band goes back to the others, and he counts nothing.

It costs no command. A way with nobody on it can be shown by a band alone.

**Shepherds can't fight, and they get found out.** A Roman company that ends its turn in the neck or on the top with nobody but shepherds above it sees them for what they are. The band runs, and shields from a band count for nothing at that way for the rest of the battle.

### The trees

Once for each way, at any time in your turn, you can bring the trees down across the path. It costs no command. Every Roman on the mouth, the neck and the top is then **shut in**.

A company that is still shut in at the end of the next enemy turn lays down its shields and is out of the battle. It has that one turn to fight its way out over the top. It isn't out if one of ours stands in its way.

So you can drop the trees on the first company in and be sure of one, or wait a turn and have three, with the first already on your pikes.

- **On nobody** the trees only shut the path. The Romans can cut through them (like a gate), it gives his men heart, and that way can't be used again.
- **A way that has been used is spent.** The trees lie there until they're cut. If they are, that path stays open for good. So the fight walks round the rim, and you can't sit behind the same two gullies all day.

### He learns, each consul for himself

They don't talk to each other. (Livy has the two armies in one camp and two minds.)

| Times he's been shut in | What he believes | What his card says |
|---|---|---|
| 0 | He goes where he sees fewest shields | "He goes where he sees the fewest shields" |
| 1 | He sends his horse or his light men up first. They see anyone lying within one hex of the top, and he waits a turn for what they say | "He sends riders up first. They'll see anyone lying beside the path" |
| 2 | He trusts nothing but your backs. He goes where he has just seen a company of yours struck and fall back, and otherwise storms the thinnest way he can see | "He only believes it when he sees your backs" |

A scout who is up there and has seen nobody is a company you can catch, or let come back and tell him it's clear.

**Falling back.** One of ours at a top that has been struck this battle turn and steps back off it counts. The line swings at once.

**No sitting.** With nothing that he'd believe on show, he storms the thinnest way. Nobody waits for hunger.

### Hope, and hunger

Their half of the bar is what hope they have left. It uses R20's bar.

| | (tune) |
|---|---|
| A company lays down its shields | 8, on top of what losing it costs |
| Trees dropped on nobody | gives 6 back |
| A company gets out | gives 6 back |
| From turn 8, each turn | 6, hunger |

Killing them in the open costs you more than them.

**It's won** when their half is empty. Nobody runs. They sit down in the grass, a ring at a time, and the horns stop.

**It's lost** when five companies have got out (tune), or your own army breaks. The count is on the objective line. Whoever gets out is at Luceria whatever you decide afterwards.

Eight to twelve turns.

### What you decide, turn by turn

- Which way to bare, and who lies behind it.
- Drop the trees now for one company, or wait for three.
- What to do about the other consul, who is marching at some shepherds while you spring the first one.
- When he's learned, who takes a real beating to make it look true.

Craterus goes down after anybody under half from turn 3, as he always does. If you put him behind a way you mean to keep shut, he may leave it.

### Tricks to close

The two bots that must not win reliably: "four ways shown for good and everyone behind the other two", and "never bait anybody, hold and wait for hunger".

## 4. That night

Herennius Pontius, Gavius's father, comes in a wagon. Livy gives him both answers. Let them all go unhurt, and Rome may be a friend for a long time. Or kill every one, and Rome won't be an enemy for a long time. His son asks for something between the two, and the old man says that way wins no friend and removes no enemy. That has to be on the page, said by him, before you choose.

The page names the companies that sat down. The list is kept (`flags.caudine`): each company by name, kind and level, and who got out.

- **Free them, with their swords.** No money, and Pontius takes his men home. Rome has every company back. The freed ones only watch until they're struck, at Luceria and after.
- **Kill them.** That many fewer against you. The towns of Italy shut their gates, so nobody mends or sells to you until Rome is over.
- **The yoke.** 8,000 drachmae in arms, six hundred hostages and a sworn peace. It's what the king wants. (Perdiccas, if he's dead.) Pontius stays.

**The yoke turns the same evening.** They file under your spear. Then, before the page ends, the Senate's answer. Postumius walks into camp stripped and bound. Rome says the peace was his word and not hers, and here he is. At Luceria the same companies are waiting by name, they know your voice, and they won't run.

Flags: `forksFreed`, `forksKilled`, `forksYoke`. The battles after it (R24 on) carry out what this page says. Until they exist the end of the campaign says plainly what is waiting at Luceria.

## 5. Everything else a chapter needs

- **The campaign goes on after Carthage.** Byrsa stops being the last chapter. Its `final` goes, the act ends as Act I does (with its own words), and everyone mends over the crossing. Finished campaigns saved with ch = 7 open on the map of Italy with Continue.
- **The heir** is still talked about at Carthage and nothing is settled there. The naming at the end of Byrsa stays with Byrsa, by its id, as "if I had to say it tonight". The real one is at the Pillars.
- **The map** gets Italy as far as Rome, drawn like the rest.
- **Roads.** Two roads to the Forks, as every chapter has. By Tarentum (long: Pontius's cousins join, and an extra evening to mend) or straight over from Sicily to Neapolis (short: surprise, so the consuls start farther in and fewer have dug in). Settle the detail in the shape `Roads.ALL` already uses.
- **The wing** is Craterus. Marks for the credit are as everywhere. A company that lays down its shields goes to whoever stands at that top.
- **No captains of Carthage** in this army, and none of the men who got away in Africa: `of_carthage()` false. A Roman officer who gets out may come back at Luceria (R24).
- **No pursuit.** The night is the pursuit.
- **Retreat** works, with its own words.
- **Library:** the Caudine Forks (real, and what we changed), Gavius and Herennius Pontius, the Samnites, the yoke, Alexander of Epirus, Livy's question. Say that many historians doubt Rome ever threw the peace out. The sawn trees are ours. Livy tells the same trick of the Gauls in the Litana forest in 216.
- **Faces:** Gavius Pontius, Herennius, Veturius. Postumius has one.

## 6. Lines to use

- **Herennius.** "Let them go, with their swords. Or kill every one. My son wants a third way and I haven't got one."
- **Gavius Pontius.** "I sent the wagon so you'd tell me how to win, Father. I've been winning since breakfast."
- **Postumius.** "Two consuls and we both picked the same valley. Put that on the tablet."
- **Alexander.** "My uncle died down here. He said he'd met men and I'd been fighting women. I've been annoyed about it for ten years."

## 7. How it's put together

- `game/rules/ring.gd` (`class_name Ring`): everything in section 3. State in `scenario.state.ring`. The view asks it and never works anything out for itself.
- `game/chapters/forks.gd` (`ChapterForks`): map, armies, words, the choice.
- `game/view/piece_c.gd` (`PieceC`): what the player sees and clicks.
- The bot plays it on all three difficulties. `Ring.bot`.

What the view needs from `Ring`:

| | |
|---|---|
| `Ring.of(b)` | the state, {} anywhere else |
| `Ring.ways(b)` | [{k, n: name, trees, mouth, neck, top, rim: cell indexes, shown, spent, open, found}] |
| `Ring.eyes(b)` | {consul's unit id: {way, why, stage, path: [cell indexes]}} as he'd go now |
| `Ring.shields(b, way)` | what he counts there |
| `Ring.show_why(b, way)`, `Ring.show(b, way, on)` | "" when it can be done |
| `Ring.fell_why(b, way)`, `Ring.fell(b, way)`, `Ring.would_shut(b, way)` | the trees, and the ids they'd shut in |
| `Ring.shut(b, u)` | is this company shut in |
| `Ring.out(b)`, `Ring.LOSE` | how many are out, and how many is too many |
| events | `ring` with `what`: "look", "show", "fell", "laid", "out", "found", "learns", "sit" |
