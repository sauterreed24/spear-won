# R30. Whoever holds Sicily

"I'd had the island for two years when I heard. He was at Messana, and between him and me was Henna, which I'd burned, so there wasn't a wall in his way."

A war for Sicily ended with a treaty and then the island was thrown away. The next one started on a new map with new people. This keeps it. You win Sicily, you have two winters to get ready, and somebody else comes to take it off you. Three wars, one island, and everything you did in the last one is still standing or still black.

**New decisions:** which five companies you keep, what you do with the peace, and how you hold an island with an army that can only be in one place.

## The reign (`game/rules/reign.gd`)

- Winning a war puts **Hold the island** beside the other buttons on the last page. It's kept there, so you can come back to it another day.
- The map is the same one: your towns and their walls, the city you founded, the towns that are your friends, and the ones that were burned, which smoke for five turns more. Your name goes with you.
- **A trophy stands on every field where an army broke:** a post with a bar across it, wearing the beaten side's own helmet, breastplate and shield. Point at it and it says whose. If it was you who broke, it's your armour.
- **You keep five companies,** with their names, their levels and what they've done. The rest take land, and three of those companies stand on the walls nearest to him as old soldiers of the third level.
- **The best of them take the name of a field they won.** The Pezhetairoi who broke Carthage at Henna are the Henna Pezhetairoi from then on. One name for each battle won, so by the third war you know every company by what it did.
- **Old fields** (`game/rules/old_field.gd`): within two hexes of a trophy you won your companies do 10% more damage, and the one named after the field 20%. Where you ran they do 8% less, until you break an army of his there. Then your armour comes down off the post, his goes up and you gain 6 will.
- **They remember.** The first company to march past a trophy, a town you burned or one you set free has something to say about it.
- **What he signed still counts.** Tribute, hostages and an oath from the last war help in this one: 1,500 drachmae, his first scheme told you, and one company fewer to face.
- **A walk round the island** before the first day: the post at the field you won, the town that burned, the new wall, the old soldiers on their farms. On the second morning the new man sends word about something you really did.
- **The winters** have seven things in them and you've time for two: build walls, drill the five, keep ships at sea so two of his companies never cross, settle a quarrel and have two free towns as friends, rebuild what was burned, send the men home for the harvest, or collect what you're owed.
- **The three others come one at a time,** the one a holder of Sicily fears least first: Syracuse, Carthage, Rome, Macedon. Each starts where his people have always been (Syracuse, Lilybaeum, Messana), with towns beside it that go over to him. Macedon comes by sea and lands where it likes. If your court is near his, it moves to the town of yours farthest away.
- Each war is harder than the last, his city sends him money by how much of the island you hold, and in the third his companies come trained.
- **Your men get tired of it.** You start the second war with 85 will and the third with 75. Sending them home for the harvest gives 15 of it back, and that's one of your two things gone.
- Lose the second or third and you can fight that war again from its first day.

## The end of it

Hold it three times and it's told as a painted band: each war as one picture, with the man you beat walking off while his shield goes up on the post, and a line of what happened. After them comes the mountain with the three posts in front of it, and nobody on the road.

## Measured

`game/tools/reign_probe.gd` plays whole reigns with the bot. The figures are in `docs/probes/r30-reign.txt`.
