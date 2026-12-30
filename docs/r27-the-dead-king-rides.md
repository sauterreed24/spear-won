# R27. The Dead King rides

"I sent for the king on turn 11 and nobody at Akragas believed it until he came up the road. He went through four companies. He had three turns with us and I've been telling people about it since."

War for Sicily has landings, schemes and terms, and nothing in it as big as the king's charge in the story. So each power gets one great stroke, once a war. The other side sees it coming a whole turn ahead, and can take the sting out of it by where he stands.

**New decisions:** which battle is worth the one time you can do it, and what you give up to get out of the way of his.

## One rule for all four

- Once a war for each side, from turn 4. It's called where your general is, it's there at once for everybody to see, and it can strike from your next turn on.
- It needs an army to come to: your general on his feet, with three companies within 3 hexes of him.
- State: `War.state.once = {A: {stage, turn, k, ids, left}, B: ...}`. Stages: "" / called / here / spent. Rules in `rules/once.gd`, on screen in `view/once_view.gd`.
- **A ride** goes straight along one of the six lines from a man, up to 6 hexes, through everybody in it, and nobody strikes back. Only water, walls, towns and mountains are in its way. With no room beyond the last of them the rider pulls up in front.
- **Close ranks.** Spears or pikes that face the ride, with two thirds of their men and a friend right behind them, stop it. They take the blow and nobody behind them does. This is true for his men and for yours.

| Power | What it is | What the other side can do in the turn he has |
|---|---|---|
| Macedon | **The king rides out.** Alexander comes up beside your general with the Companions. Yours within 4 hexes get 15 morale, his lose 15. He stays three turns, fights, and can ride once. If he's cut down he dies, and it costs 30 will | Get off the lines, or close ranks. Kill him while he's there |
| Rome | **The vow.** The consul covers his head and gives himself to the gods of the dead. He rides, and dies at the end of it. For three turns no Roman within 4 hexes of where he fell runs, and they hit a quarter harder. He's gone for the war | Leave him nobody to ride at. If he has found nobody in three turns the gods haven't taken him, and that costs Rome 15 will. Killing him first is what he wants |
| Carthage | **The beasts.** Three companies of elephants come up from the ships. Each can be loosed once down a line, 4 hexes, over friend and enemy, for a quarter of everybody's strength. They stay for the rest of the war, and they bolt like any others | Open lanes. Then hurt them, and they go back over their own men |
| Syracuse | **The engines of Dionysius.** Three salvoes, one a turn, on a hex within 7 of your general and the six round it. They knock a wall down as well | Step off the ring. It's on the ground a turn ahead |

## His side of it

The computer calls his when there's a fight worth it: his general in a field with three of yours or more within 4 hexes. Rome waits until that army is wavering or his will is under 50. Everything he means to do is drawn on the ground during your turn, and it moves as you move, like the white line at Vesuvius.

## What you see

- **The king comes.** The view goes down among your men. He rides up through them, nobody says anything, and then somebody at the back starts banging a shield.
- **The ride** is the story's film of it, for the king and the consul. The beasts have one low on the ground.
- **The name of the battle.** When two armies meet the field gets its name, with who leads on each side and how many. The last page tells the war by those names.

## Said

- Hamilcar, when the king is sent for: "He's dead. I've got it from three people that he's dead."
- Postumius: "They tell me he's coming himself. Good. I'd like to see what's holding him up."
- Postumius, covering his head: "Hold my horse's bridle until I've done this up. I don't want it slipping."
- Menon, when the consul covers his head: "Nobody touch him. Get out of his way and let him feel silly."

## Measured

Macedon on Medium still wins 60% to 75% on Veteran and 25% to 40% on Companion. In a middle war both sides use theirs. It decides the field it's played in more often than not, and the war less than half the time.
