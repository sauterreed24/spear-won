# R29. The king's table

"Perdiccas wanted the man himself. I went with Craterus and we broke Hamilcar's army under Henna. Then I looked at the map and there was Perdiccas, alone, in front of the walls of Lilybaeum, because I'd passed him over twice. I had to decide whether to go and get him."

Only the enemy has grand plans today. You have standing orders and a list of towns. This gives you a table with three people round it who each know how to win your war, and who can't all be right.

**New decisions:** whose war you're fighting, what you leave alone while you fight it, and what to do about the one you didn't listen to.

## The table

- It's laid on turn 4, and again two turns after a plan has ended either way. The camera goes up over the island as it gets dark, and three of your people put their arguments on the map: a line of pebbles each, in their own colour, from where you are to what they want.
- Each has a face, one sentence, what has to be done, by which turn, and what it's worth. Pointing at one shows it on the island.
- Take one, or send them all to bed. No plan costs nothing.

## Five kinds of plan

| | What has to be done | Turns | Worth |
|---|---|---|---|
| **The army** | Break one army of his in the field | 7 | He loses 8 will on top. Your best company there goes up a level |
| **The man** | Bring his general down, or beat him man to man | 7 | He loses 8 will on top. His next scheme starts two turns late |
| **The road** | Hold two named towns together for a full turn | 9 | He loses 10 will. A company comes to you from the people who live along it |
| **The gates** | Two more towns come over with no blow struck at either, bought, starved or talked round | 7 | He loses 6 will. 600 drachmae |
| **The seat** | Besiege his capital, or have it | 9 | He loses 12 will, and his men get no pay that turn |

- The towns, the army and the days come off the map you're playing, the way his do, and a plan that can't be done isn't offered.
- **While it runs** your men hit 10% harder at what the plan is about, and the forecast says whose plan that is.
- **If it runs out of days** your side loses 5 will, and whoever sold it to you isn't at the next table.

## Who sits at it

- **Macedon:** Craterus (the army), Perdiccas (the man), Seleucus (the road), Ptolemy (the gates). Alexander hears them out and says one thing.
- **Rome:** Papirius Cursor (the army), Fabius Rullianus (the road), Publilius Philo (the gates. He really did get Naples to open hers, three years before this).
- **Carthage:** Hanno (the seat), Bomilcar (the road, and it's always harbours), Gisco (the gates, with money).
- **Syracuse:** Agathocles (the man), Heracleides (the seat), Antandros (the army). Antandros is Agathocles' brother and wrote the history.

## The one you passed over

- Pass the same one over twice running and he goes by himself, and takes one of your companies with him: Perdiccas the horse, Craterus the Hypaspists. His card says which one before you say no. It's still on your side and it won't take an order from you.
- If he gets there he's insufferable, and the plan is worth half to you. If his company is lost you lose 3 will. If you put another company beside it he'll fall in with you and it's yours again.
- Agathocles wouldn't come back. In ten years' time he'll have Syracuse.

## The end of it

The last page of the war says whose plan won it.

## Measured

Macedon on Medium keeps its targets. The bot takes a plan as a person would, by what's near. Every kind is taken, comes off at least one time in three and fails at least one time in four.

## Your general in their hands (added after the first outsider played it)

An army that breaks with your general in it can have him ridden down and taken. That used to be the end of him for the war, and it was the dullest thing in it: 2 command a turn and nothing to be done.

- **They keep him with their baggage.** Break any army of theirs in the field, or take their capital, and he's at your capital the turn after.
- **Or pay:** 2,500 drachmae on the General page, and they gain 4 will.
- **The table is laid without him,** and whoever has the plan to break an army makes it about fetching him.
- **Before it happens** a red line says the army is one company from breaking and that he's in it, and End turn asks once.
- Rules in `rules/our_man.gd`, tests in `tests/test_counsel.gd`.
