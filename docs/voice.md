# Spear-Won house voice

Every line a player can read should sound like Reed wrote it: short, plain, natural, specific. `node checks/voice.js` enforces the mechanical rules; the rest is judgement.

## The rules checks/voice.js enforces
- No em dashes or en dashes in prose. A number range like 46–54 is fine.
- No semicolons in prose. Split the sentence or use "and".
- No colons inside dialogue at all, and no colon in the middle of a sentence elsewhere ("Mist: missiles do less" becomes "Mist. Missiles do 15% less damage."). A label before a value is fine when it is UI ("Str 106").
- Banned words: testament, tapestry, delve, crucial, strong, unleash, forge, echo, whisper, journey, legacy, quietly, truly (and their forms).
- No "not just X but Y". "sir" at most a dozen times in the whole game.

## The habits to kill (judgement)
- Lines that end on a saying or a twist. ("They always talk to the man who spared them.") End on the fact instead, or cut the last sentence.
- Literary decoration. ("quietly counting the crowns of Sicily")
- Tidy mirrored pairs. ("In Carthage they'll like it less, and they'll fight all the harder for it.")
- Explaining the mood instead of giving the fact. Say what happened, what it costs, what to do.
- Lists of three for rhythm.
- "sir" on every soldier line. Soldiers mostly just talk.
- Hype and filler: "truly", "incredible", "mighty", "the very", "a force to be reckoned with".

## What good sounds like
- "Agathocles rides at your side, quietly counting the crowns of Sicily." becomes "Agathocles rides with you. He wants Sicily for himself and everyone knows it."
- "Level 3. The company has fought enough to learn something. Choose what they make their own; it stays with them for the rest of the campaign." becomes "Level 3. Pick a doctrine. They keep it for the rest of the campaign."
- "Every general has his habits. Fight Sosistratus once and you will know his." becomes "Sosistratus fights the same way every time. Watch him once and you'll see it."
- Uneven sentence lengths. Some lines are three words. Contractions are fine.
- Blunt and sometimes funny, never cute.

## The people
- Alexander: proud and generous. Talks about himself and his old battles, gives credit freely, decides fast. Never petty.
- Ptolemy: dry. Says less than he means. The jokes are understatement, not punchlines.
- Menon (the player's officer, renamable as {H}): wry, practical, a file leader who got promoted. Talks like a soldier, not a poet.
- Agathocles: sharp, funny, ambitious, a potter's son. Wants Sicily and doesn't hide it well.
- Enemies (Bostar, Gisgo, Hamilcar, Sosistratus, Naravas, Hanno, Hasdrubal...): dignified. They believe in their side. No sneering villains.
- Scouts and soldiers: short reports. What, where, how many.

## History
Keep every real fact accurate (names, dates, places, what happened at Tyre, Gaugamela, Crimissus...). The Library marks the alternate history as such ("In this story..." or the existing "Alternate history" labels). Don't invent new real-world claims while rewriting.

## UI text
- Tooltips and help: say what it does and what it costs, in the fewest plain words. Numbers beat adjectives.
- Buttons stay short. Toasts fit on one line on a phone (about 40 characters).
