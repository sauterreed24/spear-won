# R24, LUCERIA

Written as a build spec and brought into line with what was built. The numbers are in `game/rules/tablet.gd`, and the reasons for the changes in `docs/decisions.md`.

Act III's second battle, from the winning pitch ("The Way Out", part 4) with the judge's notes taken in. [I] marks our invention, (tune) a starting value.

## 1. The sentence

**A Roman has written down how you win battles, and his army is drawn up against exactly that, so you have to teach him something false and then do the other thing.**

## 2. Who he is

Lucius Papirius Cursor, consul in 320 BC. Livy says that if Alexander had come to Italy this was the man Rome would have sent. All of this is Livy's, and all of it can be used:

- He condemned Fabius, his own master of horse, for winning a battle he had been told not to fight (8.30 to 36).
- He called for the axe in front of the praetor of Praeneste, who had been slow to bring up his line, let him stand there, and then told the lictor to cut out a root people might trip on (9.16).
- His horsemen asked to be let off something for having done well. He let them off rubbing the horses' backs when they got down (9.16).
- Envoys from Tarentum told both armies to stop. He said the man who keeps the sacred chickens told him the omens were good, and went out to fight (9.14).
- He ate and drank more than anybody and could outrun his whole army, which is one story of how he got the name.

Livy also says he isn't sure Papirius held the command at Luceria. Some of his sources gave it to a dictator called Lucius Cornelius, with Papirius under him (9.15). That goes in the Library.

## 3. The tablet

The evening before, a rider is caught with a wax tablet. It's about you, and the figures on it are your own.

**Four ways of doing harm.** Every blow of ours is one of them, in this order:

- **shot**: arrows, stones, javelins, engines
- **charge**: any blow by horse, elephants or chariots, and the king's wedge
- **side**: foot striking from the side or behind
- **front**: everything else

The campaign keeps the harm done by each over the last four battles where enough of it was done to be worth reading about. (An old save has none. He then goes by who you bring: he has counted your horse, your slingers and your pikes.)

**He's ready for one of the four.** It's on the tablet at the top of the screen, and you can see it in how they stand.

- side: triarii stand at both ends and face outwards
- shot: shields up over their heads, and his horse goes for your nearest shooters
- charge: the triarii come forward and kneel with the spears out
- front: the triarii stand close behind the line

A blow he was ready for does half, and they strike back 1.4 times as hard. The forecast says "Papirius expected this". A company of his that breaks to anything else costs his army 3 more.

**He goes by what hurt him.** When your turn ends he looks at which of the four did most harm over your last two turns. If that isn't what he's ready for, and it's a fifth worse, the trumpet sounds and his army changes. For the turn after that, a blow of the kind he has just turned from does half as much again, and they strike back half as hard. While you're still giving orders the tablet shows what he'd do if you stopped now, and it never lies. Once changed he keeps to it for two turns at least.

*Decision:* go on with what you're good at for half, or hurt him some other way long enough that he turns to face that, and then go back to it.

## 4. The reserve

Three companies stand behind his line under Fabius, his master of horse. They go once, to whichever end of the line has been hurt more, and a yellow line on the ground shows which end that is now. They set out when a company of his foot runs, or on turn 5, whichever is first. Until then they stand still and can be seen.

*Decision:* where to be loud, and where to hit.

This is the live threat the judge asked for: it isn't decided before the battle, and it isn't out of it till it has been spent.

## 5. What the Forks did

- **Freed:** three fewer companies want to fight you, and four of the companies that sat down in the valley are in his line by name. They stand and watch and do nothing until somebody strikes them. Then they fight like anybody.
- **Killed:** two fewer companies, and the rest are a level lower. No town will mend or sell, so nothing is repaired between here and Rome.
- **Yoke:** six companies who were there, by name. They don't run. Two companies of Samnites come with you. When one should, it stands where it is and has to be cut down.
- **Lost, or got out over the top:** those companies are here at full strength, and they were there, so the first tree joke is theirs.

## 6. After

Fabius is brought in, having gone too soon or too late against orders. Papirius asks for the axe. He says to Menon: "My master of horse won a battle I'd told him not to fight. I sent for the axe. What does your king do with you?" With the king alive, the king is standing there and hears it.

- **Send them both home.** Papirius owes you a day. (Rome: one gate is his, and he stands aside once.)
- **Keep Papirius.** Rome has nobody who has read you. (Decius fights without a plan.)
- **Take Fabius.** He'd rather be asked than told. He brings his three companies and asks no pay. (On your wing under Vesuvius. Papirius writes a second tablet.)

(tune, and check against R25 and R26 when they're designed)

## 7. The town

Luceria is starving. From turn 12 every turn costs our army 5. When Papirius' army is down to 45 the gates open and two companies of the garrison come out behind him.

## 8. What was measured

The figures are in `docs/probes/r24-luceria.txt`.

- **Looking at the tablet is worth less than the 25 points we wanted.** On Companion the bot that looks wins 42 first tries of 72, the one that takes no notice wins 36 and the one that goes on in the same way wins 31. On Veteran there's nothing in it. A story army has a bit of everything, so it never runs into the tablet as hard as it might.
- **For an army with one habit it's worth a lot.** An army of nothing but horse wins 20 of 24 with the tablet switched off and 11 with it on.
- **Each blow shows it plainly.** One he was ready for does 33 to 36, and one of the kind he has just turned from does 52 to 59.
- Seven or eight turns. He turns two to three times in a battle, and the reserve goes to both ends.
- With up to six tries every army got past him on every difficulty.
