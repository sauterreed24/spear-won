# Spear-Won house voice

Every line a player can read should sound like Reed wrote it: short, plain, natural, specific. `game/tests/test_voice.gd` enforces the mechanical rules (the web build used `checks/voice.js`). `game/tests/test_story.gd` reads every spoken line with the king alive and with him dead. The rest is judgement.

## The rules the tests enforce
- No em dashes or en dashes in prose. A number range like 46–54 is fine.
- No semicolons in prose. Split the sentence or use "and".
- No colons inside dialogue at all, and no colon in the middle of a sentence elsewhere ("Mist: missiles do less" becomes "Mist. Missiles do 15% less damage."). A label before a value is fine when it is UI ("Str 106").
- Banned words: testament, tapestry, delve, crucial, strong, unleash, forge, echo, whisper, journey, legacy, quietly, truly (and their forms).
- "Strongest" is allowed in one place, the king's own words when they asked who should have the kingdom: "to the strongest". Quote it whole.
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
- Alexander: proud and generous. Since Babylon he has no voice. He can talk across a table and no farther, so write him close up: at supper, or with Menon beside him. If someone across a field has to hear it, he says "tell him" and Menon shouts it, shorter and blunter. He jokes about having been dead. He holds no grudge and lets everyone know he heard. Talks about himself and his old battles, gives credit freely, decides fast. Never petty.
- Perdiccas: blunt and senior, and he doesn't apologise for the ring. Says what the other marshals are thinking. After the king's death he talks over people. Not a villain, and sometimes right.
- Ptolemy: dry. Says less than he means. The jokes are understatement, not punchlines.
- Menon (the player's officer, renamable as {H}): wry, practical, a file leader who got promoted. Talks like a soldier, not a poet.
- Agathocles: sharp, funny, ambitious, a potter's son. Wants Sicily and doesn't hide it well.
- What Carthage and Rome call the king is the Dead King. Some of their men won't stand in front of him. The enemy generals use the name without sneering.
- Enemies (Bostar, Gisgo, Hamilcar, Sosistratus, Naravas, Hanno, Hasdrubal...): dignified. They believe in their side. No sneering villains.
- Scouts and soldiers: short reports. What, where, how many.

## History
Keep every real fact accurate (names, dates, places, what happened at Tyre, Gaugamela, Crimissus...). The Library marks the alternate history as such ("In this story..." or the existing "Alternate history" labels). Don't invent new real-world claims while rewriting.

## When the king is dead
- He can die in any battle and the story goes on, so every line of his needs an answer to that. Give it a `"dead"` line (`{c, t}`, or `{}` for silence) and `Story.heard` makes the swap. A line of his with none is dropped. Other people's lines need one too if they call him Basileus or say what the king wants.
- Nobody makes a speech about him. They say what he would have said, or argue about where to bury him.
- Nothing before the end of Lilybaeum may give away what he tells Menon there, the Library included.

## UI text
- Tooltips and help: say what it does and what it costs, in the fewest plain words. Numbers beat adjectives.
- Buttons stay short. Toasts fit on one line on a phone (about 40 characters).
