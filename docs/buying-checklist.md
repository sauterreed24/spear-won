# Buying checklist: the approved "best" list

Reed approved the best column of `docs/shopping-list.md` on 20 December 2026 (about $945, everything except the medieval siege pack). Claude can't pay for anything, so Reed buys on his own accounts. Check each page on the day: prices move and sales are frequent.

## Step 1: buy these now (about $540)

None of these depend on anything else. When a store offers licence tiers, pick the one named here.

| # | Item | Store | Price | Licence to pick |
|---|---|---|---|---|
| 1 | Horse Herd by 3DBear | [Fab](https://www.fab.com/listings/6b3bb5d4-5057-4e77-bcc9-eaf455171959) | about $60 | Standard (not Personal) |
| 2 | Horse AnimSet Pro by Malbers | Fab (search "Malbers Horse AnimSet Pro"), or [Unity](https://assetstore.unity.com/packages/3d/characters/animals/horse-animset-pro-riding-system-79902) if Fab doesn't have it | about $75 | Standard on Fab |
| 3 | Greek trireme (Olympias) | [Fab](https://www.fab.com/listings/3be9ecf3-246c-4efc-8b8a-7eca13527d47) | about $64 | Standard |
| 4 | Sword and Shield Pro by Kubold | [Fab](https://www.fab.com/sellers/Kubold) | about $65 | Standard |
| 5 | Spear and Halberd AnimSet by Kubold | Fab if listed there, else [Unity](https://assetstore.unity.com/packages/3d/animations/spear-and-halberd-animset-168429) | about $50 | Standard on Fab |
| 6 | African Animal Elephant 2 | [Unity Asset Store](https://assetstore.unity.com/packages/3d/characters/animals/mammals/african-animal-elephant-2-50210) | about $30 | the normal one |
| 7 | Mega Roman-Greek City Pack | [Unity Asset Store](https://assetstore.unity.com/packages/3d/environments/historic/mega-roman-greek-city-pack-125443) | about $139 | the normal one |
| 8 | Human Archer Animations by Kevin Iglesias | [itch.io](https://kevdev.itch.io/human-archer-animations) | about $18 | pay the asking price |
| 9 | Human Throwing Animations by Kevin Iglesias | [itch.io](https://kevdev.itch.io/human-throwing-animations) | about $18 | pay the asking price |
| 10 | Realistic olive trees by FoliMesh | [itch.io](https://folimesh.itch.io/realistic-olive-trees-16-game-ready-3d-models) | about $5 | pay the asking price |
| 11 | Date palm with LODs | [CGTrader](https://cgtrader.com/3d-models/plant/other/date-palm-tree-full-texture-and-particle-set-and-lods-for-games) | about $16 | Royalty Free (not Editorial) |

Free, but claim them on your account: Megascans on Fab (free since November). Claude fetches Poly Haven and ambientCG itself.

## Step 2: Character Creator, after a free trial (about $405 plus licence upgrades)

Character Creator 5 runs on Windows or Mac, not on Claude's cloud machine. So the soldiers will be built and exported on your laptop, with Claude driving it through the connected folder (step 3). Before spending about $400 on it, Claude will check that this works using the free 30-day trial of Character Creator 5. If it works:

| # | Item | Store | Price | Licence to pick |
|---|---|---|---|---|
| 12 | Character Creator 5 | [Reallusion](https://www.reallusion.com/character-creator/) | $299 | the normal one |
| 13 | Greek Hoplite Warfare Bundle | [Reallusion Content Store](https://reallusion.com/contentstore/pack/greek-hoplite-warfare-bundle) | $75 plus the Extended price | **Extended** |
| 14 | Roman Legionary Full Bundle | [Reallusion Content Store](https://www.reallusion.com/ContentStore/Pack/roman-legionary-full-bundle) | $30 to $50 plus the Extended price | **Extended** |

**The Extended licence must be bought at checkout. Reallusion can't upgrade a Standard licence later, so buying Standard first means paying twice.** Each item's page shows its "Extended License Price" under the normal price. Reallusion doesn't publish a fixed rate; users report it at roughly 1.5 to 3 times the normal price, so expect these two bundles to add about $100 to $250. If either shows much more than that, stop and tell Claude before paying.

If the trial shows Character Creator can't be driven remotely, the fallback is MPFB2 (free, open source, runs on Claude's machine) with commissioned armour. Then step 2 isn't bought at all.

## Step 3: get the files to Claude

Store downloads are tied to your accounts, so they come down on your laptop and Claude picks them up from a shared folder.

1. Make a folder on your laptop called `Spear-Won assets`.
2. In the Claude desktop app on that laptop: Settings, Claude Code, Remote Control. Add that folder.
3. Fab, itch.io and CGTrader: download each item (choose FBX or "all formats" where asked) into the folder.
4. Unity Asset Store items (the elephant and the city pack, plus any you bought there instead of Fab): these download only through Unity. Install the free Unity Hub, install any Unity editor it offers, make an empty project, then Window, Package Manager, My Assets, and press Download (not Import) on each. Then copy the folder `%AppData%\Unity\Asset Store-5.x` into `Spear-Won assets`. Claude unpacks the rest.
5. Tell Claude the folder is ready. A session will ask to connect to it, and you approve it on the laptop.
