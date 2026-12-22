// The words, the lies and the seven battles. House voice: docs/voice.md.
const L = (...a) => a;
export const WHO = {
  menon: { n: 'Menon', pitch: 88 }, korax: { n: 'Korax', sub: 'the baker\u2019s boy', pitch: 236 }, philinna: { n: 'Philinna', sub: 'who owns the place', pitch: 178 },
  dexias: { n: 'Dexias', sub: 'who has been in a war', pitch: 104 }, arishat: { n: 'Arishat', sub: 'from Carthage, selling purple', pitch: 196 },
};

// What a lie does to the fight. b is the Battle. told is how it reads on the finished pot.
export const LIES = {
  twice: { does: 'A lot more of them', told: 'there were two of them for every one of us', big: 3, go: b => { b.fill(1, 1.35); } },
  more: { does: 'A few more of them', told: 'they had half as many again as we did', big: 2, go: b => b.fill(1, .7) },
  eleph2: { does: 'Two elephants. Hold spears on one and it turns', told: 'they brought two elephants', big: 4, go: b => { b.beast('elephant', 4); b.beast('elephant', 12); } },
  eleph1: { does: 'An elephant. Hold spears on it and it turns', told: 'they brought an elephant', big: 2, go: b => b.beast('elephant', b.r() < .5 ? 3 + b.r() * 3 : 11 + b.r() * 3) },
  lion: { does: 'It bites both sides', told: 'there was a lion, and nobody knew whose', big: 3, go: b => b.beast('lion', 8) },
  giant: { does: 'He kills until you kill him', told: 'one of them was as tall as a door', big: 2, go: b => giant(b, 4, 1.7) },
  giant2: { does: 'Takes eight blows to kill', told: 'one of them had to stoop to get under trees', big: 4, go: b => giant(b, 8, 2.5) },
  mud: { does: 'Slow going, and breath comes back slower', told: 'it had rained all night and the mud came up to your knees', big: 2, go: b => { b.rain = true; } },
  hill: { does: 'Take the top and the rest lose heart', told: 'they had the top of the hill', big: 0, go: b => { b.hill = 1; } },
  riders: { does: 'Hold the end they\u2019re riding for', told: 'their riders kept coming round the ends', big: 0, go: b => { b.riders = 1; } },
  band: { does: 'Hard in the middle. Go round it', told: 'the Sacred Band stood in the middle in white and gold', big: 0, go: b => { b.band = 1; } },
  river: { does: 'Whoever wades across fights badly. Let it be them', told: 'there was a river down the middle of it', big: 2, go: b => { b.river = 1; b.x.fill(180); } },
  sling: { does: 'Stones fall where we\u2019re thickest', told: 'the sky was full of sling stones', big: 2, go: b => { b.arrows += .7; } },
  sling2: { does: 'Stones, twice as often', told: 'nobody saw the sun for sling stones', big: 4, go: b => { b.arrows += 1.4; } },
  hungry: { does: 'We\u2019re weaker and out of breath', told: 'nobody had eaten for three days', big: 2, go: b => { b.power[0] *= .97; b.weary = 1; } },
  night: { does: 'You can\u2019t see their back ranks', told: 'it was the middle of the night', big: 3, go: b => { b.night = true; } },
  clever: { does: 'He shoves much more often', told: 'their general had read every book on the subject', big: 2, go: b => { b.aggro *= 1.7; } },
  chariot: { does: 'Get your men off the dotted lines', told: 'they had chariots with knives on the wheels', big: 3, go: b => { b.chariots += 1; } },
  drunk: { does: 'We scare more easily', told: 'we were all still drunk', big: 2, go: b => { b.nerve[0] *= .88; b.drunk = 1; } },
  alone: { does: 'The king can\u2019t come and help', told: 'the king was in bed with a fever', big: 2, go: b => { b.noKing = 1; b.nerve[0] *= .94; } },
  broken: { does: 'We push a lot worse', told: 'every spear we had was broken', big: 3, go: b => { b.power[0] *= .93; } },
};
function giant(b, hp, size) { const f = b.file[1][8]; if (!f.length) return; const m = f[0]; m.hp = hp; m.size = size; b.giant = m; b.say('giant', { m }); }

// The room asks, Menon answers. w is how much wine they pour him. No lie means he told the truth.
export const ASKS = [
  { id: 'many', who: 'korax', q: 'How many of them were there?', a: [['Twice what we had.', 'twice', 3], ['Half as many again.', 'more', 2], ['About the same as us.', null, 0]] },
  { id: 'eleph', who: 'korax', q: 'Did they have elephants?', a: [['Two.', 'eleph2', 4], ['One. You only need one.', 'eleph1', 2], ['No.', null, 0]] },
  { id: 'lion', who: 'korax', q: 'Was there a lion?', from: 1, a: [['There was, now you mention it.', 'lion', 3], ['Why would there be a lion?', null, 0]] },
  { id: 'big', who: 'korax', q: 'Who was the biggest one?', a: [['He\u2019d have to stoop to get in here.', 'giant2', 4], ['About as tall as that door.', 'giant', 2], ['My height. They were all my height.', null, 0]] },
  { id: 'ground', who: 'dexias', q: 'What was the ground like?', not: ['river'], a: [['A river, right down the middle.', 'river', 2], ['Mud. It had rained all night.', 'mud', 2], ['Dry and flat. Lovely ground.', null, 1]] },
  { id: 'sling', who: 'dexias', q: 'No slingers? They always hire slingers.', a: [['You couldn\u2019t see the sun for stones.', 'sling2', 4], ['A few hundred, from the Balearics.', 'sling', 2], ['Not that day.', null, 1]] },
  { id: 'eat', who: 'dexias', q: 'When had you last eaten?', a: [['Three days before.', 'hungry', 2], ['That morning. Bread and an onion.', null, 1]] },
  { id: 'hour', who: 'arishat', q: 'What hour was this?', not: ['night'], a: [['The middle of the night.', 'night', 3], ['Noon. Very hot.', null, 0]] },
  { id: 'gen', who: 'arishat', q: 'Was their general any good? Be polite.', a: [['The best I ever met.', 'clever', 2], ['He was somebody\u2019s cousin.', null, 0]] },
  { id: 'char', who: 'arishat', q: 'My grandfather drove a chariot. Were there chariots?', from: 1, not: ['chariot'], a: [['Yes. With knives on the wheels.', 'chariot', 3], ['The ground was wrong for them.', null, 0]] },
  { id: 'sober', who: 'philinna', q: 'And you were sober, I suppose?', a: [['Not one of us. It was a birthday.', 'drunk', 2], ['As a priest.', null, 0]] },
  { id: 'king', who: 'philinna', q: 'Where was your king while you did all this?', a: [['In bed with a fever. We were on our own.', 'alone', 2], ['Watching me, mostly.', null, 0]] },
  { id: 'spear', who: 'philinna', q: 'Didn\u2019t your spears break?', from: 1, a: [['Every one. We used the other end.', 'broken', 3], ['Mine didn\u2019t.', null, 0]] },
];

// He drinks to say these. They help.
export const TURNS = {
  sing: { say: 'So we started to sing.', does: 'Nobody\u2019s afraid. Full breath.', w: 2, ok: () => 1, go: b => { b.songT = 8; b.wind = 1; b.mend(0, .7); b.say('sing'); } },
  slip: { say: 'Then their general fell over.', does: 'No shoves for a while.', w: 2, ok: () => 1, go: b => { b.cap.state = 'tired'; b.cap.t = 9; b.cap.down = 9; for (let i = 0; i < b.fear[1].length; i++) b.fear[1][i] += .16; b.say('slip'); } },
  sun: { say: 'The sun came out, right in their eyes.', does: 'They can hardly push for 7 seconds.', w: 3, ok: () => 1, go: b => { b.sun = 7; b.say('sun'); } },
  rise: { say: 'I said wounded. I never said dead.', does: 'Up to 20 of our men get up.', w: 3, ok: b => b.fallen[0] >= 8, go: b => b.rise(20) },
  king: { say: 'And who comes running up but the king.', does: 'Alexander fights beside your thumb.', w: 4, ok: b => !b.noKing && !b.king, go: b => { b.king = { row: b.thumb, t: b.fame ? 15 : 10 }; b.say('king'); } },
  horse: { say: 'That\u2019s when the cavalry turned up.', does: 'Horsemen ride down the back of their line.', w: 5, ok: b => !b.cav, go: b => { b.cav = { row: -3, dir: 1 }; b.say('horse'); } },
  late: { say: 'And then the rearguard woke up.', does: 'Thirty more of us.', w: 4, ok: b => b.gap(0) < .3, go: b => { for (let k = 0; k < 28; k++) { const i = Math.floor(b.r() * b.x.length); if (!b.broke[0][i]) b.file[0][i].push(b.man(0, i)); } b.say('late'); } },
  oxen: { say: 'Did I say elephants? Oxen.', does: 'The elephants turn out to be oxen.', w: 3, ok: b => b.beasts.some(q => q.kind === 'elephant' && !q.mad), go: b => { for (const q of b.beasts) if (q.kind === 'elephant') { q.kind = 'ox'; q.push = .3; } b.say('oxen'); } },
  shrink: { say: 'He was standing on something.', does: 'The tall man turns out to be normal.', w: 2, ok: b => !!b.giant, go: b => { const m = b.giant; m.size = .72; m.hp = 1; b.giant = null; b.say('shrink'); } },
};

// Lies that don't fit together. The room spots it, and the story has to give.
const EL = b => b.beasts.some(q => q.kind === 'elephant' && !q.mad), OX = b => b.beasts.some(q => q.kind === 'ox'), LI = b => b.beasts.some(q => q.kind === 'lion');
export const HOLES = {
  stuck: { cap: 'The chariots got stuck', at: b => b.rain && b.chariots, go: () => { }, talk: [L('dexias', 'Knives on the wheels. In that mud.'), L('menon', 'I never said it was a good idea.')] },
  dark: { cap: 'They couldn\u2019t see who they were hitting', at: b => b.night && b.arrows, go: b => { b.blind = 1; }, talk: [L('dexias', 'Slingers. In the dark.'), L('menon', 'They hit their own side, mostly.')] },
  bath: { cap: 'The elephants had a bath', at: b => b.river && EL(b), go: b => { b.bath = 1; }, talk: [L('arishat', 'They love a river, you know.'), L('menon', 'They got in and wouldn\u2019t come out.')] },
  spook: { cap: 'The elephants had seen the lion', at: b => EL(b) && LI(b), go: b => { b.spook = 1; }, talk: [L('korax', 'Were the elephants scared of the lion?'), L('menon', 'Wouldn\u2019t you be?')] },
  sunk: { cap: 'The tall one sank', at: b => b.rain && b.giant, go: b => { const m = b.giant; m.size = .8; m.hp = 1; b.giant = null; }, talk: [L('philinna', 'A big man like that, in mud?'), L('menon', 'Up to the waist. You\u2019d not have known.')] },
  dinner: { cap: 'So we ate the oxen', at: b => b.weary && OX(b), go: b => { b.beasts = b.beasts.filter(q => q.kind !== 'ox'); b.weary = 0; b.lungs *= 1.3; b.wind = 1; b.power[0] *= 1.09; b.mend(0, .5); }, talk: [L('philinna', 'I thought you were starving.'), L('menon', 'Not after that.')] },
  chase: { cap: 'The lion went for the oxen', at: b => LI(b) && OX(b), go: () => { }, talk: [L('korax', 'It\u2019s eating the ox!')] },
  choir: { cap: 'All the verses', at: b => b.drunk && b.songT > 0, go: b => { b.songT = 20; }, talk: [L('dexias', 'I\u2019ve been on the wrong end of that.')] },
  dawn: { cap: 'And then it was morning', at: b => b.night && b.sun > 0, go: b => { b.night = false; b.blind = 0; }, talk: [L('arishat', 'You said it was the middle of the night.'), L('menon', 'It went on a long time.')] },
  bedside: { cap: 'He got out of bed', at: b => b.noKing && b.fallen[0] >= 22, go: b => { b.noKing = 0; b.king = { row: b.thumb, t: 12 }; }, talk: [L('philinna', 'You said he had a fever.'), L('menon', 'He did. You should have seen him.')] },
};
// What the king gave him afterwards. Each one lasts the evening.
export const GIFTS = {
  shield: { say: 'His own shield.', does: 'Fewer of us fall.', go: b => { b.guard = .82; } },
  flute: { say: 'A flute player. Good lungs.', does: 'Breath comes back faster.', go: b => { b.lungs = 1.45; } },
  mule: { say: 'A mule called Kallisto.', does: 'She kicks their general before every battle.', go: b => { b.cap.t = 9; b.cap.state = 'tired'; b.cap.down = 7; b.mule = 1; } },
  pikes: { say: 'Longer spears.', does: 'We push harder everywhere.', go: b => { b.power[0] *= 1.055; } },
  pig: { say: 'A pig.', does: 'You\u2019ll see. Elephants hate it.', go: b => { b.pig = 1; } },
  bread: { say: 'Bread, for once.', does: 'Ten more men turn up each time.', go: b => b.fill(0, 10 / 17) },
  name: { say: 'He remembered my name.', does: 'When the king comes, he stays longer.', go: b => { b.fame = 1; } },
  drill: { say: 'He showed me how to time it.', does: 'Meeting a shove is easier, and hurts them more.', go: b => { b.knack = 1; } },
  jar: { say: 'A jar of the good stuff.', does: 'Four measures of wine, now.', now: 4, go: () => { } },
};

export const CHAPTERS = [
  { id: 'beach', name: 'The Beach', gk: 'ΛΙΛΥΒΑΙΟΝ', cap: 'ΒΩΣΤΑΡ', foe: 'punic', theirs: .9, base: [], scene: 'ships', asks: 2,
    intro: [L('menon', 'So Alexander jumps off the boat and runs straight at them. In his good cloak.')],
    again: [L('korax', 'Do the beach! Do the beach!'), L('menon', 'So he jumps off the boat. In his good cloak.')],
    outro: [L('menon', 'And that was Sicily. Well, the edge of it.')] },
  { id: 'eryx', name: 'The Mountain', gk: 'ΕΡΥΞ', cap: 'ΑΙΛΥΜΑΣ', foe: 'elym', theirs: .97, base: ['hill'], scene: 'mount', asks: 2,
    intro: [L('menon', 'Next, a mountain. There\u2019s a temple of the goddess on top, full of doves and gold.'), L('philinna', 'And you went up for the doves.'), L('menon', 'We went up because they were on it. Take the top off a hill and the rest of it gets worried.')],
    outro: [L('menon', 'We left the gold where it was. Most of it.')] },
  { id: 'halycus', name: 'The River', gk: 'ΑΛΥΚΟΣ', cap: 'ΓΙΣΚΩΝ', foe: 'libyan', theirs: 1.0, base: ['river'], scene: 'reeds', asks: 2, joins: 'dexias',
    intro: [L('dexias', 'Is this the one about the Halycus? I\u2019ve crossed the Halycus.'), L('menon', 'Then you\u2019ll know how cold it is. Sit down.'), L('dexias', 'I know you don\u2019t wade in. You back off and let them wade to you.')],
    back: [L('dexias', 'It was up to the waist, last time.'), L('menon', 'It\u2019s been raining since.')],
    outro: [L('dexias', 'That\u2019s about where the ford is, to be fair to him.')] },
  { id: 'lily', name: 'The Walls', gk: 'ΝΥΞ', cap: 'ΑΜΙΛΚΑΣ', foe: 'punic', theirs: 1.12, base: ['night'], scene: 'walls', asks: 2,
    intro: [L('menon', 'We went at the walls in the dark, so they wouldn\u2019t see us.'), L('korax', 'Could you see them?'), L('menon', 'No. I\u2019d not thought of that.')],
    outro: [L('menon', 'Hamilcar gave the king his sword, and the king gave it back. He did that. I did see him do that, once.')] },
  { id: 'cape', name: 'The Burning Ships', gk: 'ΛΙΒΥΗ', cap: 'ΑΝΝΩΝ', foe: 'libyan', theirs: 1.25, base: [], scene: 'fire', asks: 2, sea: 26, eclipse: 1, joins: 'arishat',
    intro: [L('menon', 'We landed in Africa and he burned the ships behind us. So nobody would go home.'), L('dexias', 'Agathocles did that. Your own king. I helped carry the torches.'), L('menon', 'Where do you think he got the idea?'), L('arishat', 'Excuse me. Is this about Carthage? I\u2019m from Carthage.')],
    back: [L('dexias', 'I still say that was Agathocles.'), L('menon', 'You say it every time.')],
    outro: [L('arishat', 'My mother saw the smoke from the roof. She never said whose it was.')] },
  { id: 'tunis', name: 'The White Town', gk: 'ΤΥΝΗΣ', cap: 'ΝΑΡΑΥΑΣ', foe: 'tribe', theirs: 1.1, base: ['riders'], scene: 'salt', asks: 2,
    intro: [L('menon', 'Tunis is white. The ground\u2019s white too, that\u2019s salt. And then every rider in Africa comes over the top of it.'), L('arishat', 'That part\u2019s right. They\u2019d go round the end of you, unless there were spears there.')],
    outro: [L('menon', 'You could see Carthage from there. He stood and looked at it till the food was cold.')] },
  { id: 'byrsa', name: 'Carthage', gk: 'ΚΑΡΧΗΔΩΝ', cap: 'ΑΣΔΡΟΥΒΑΣ', foe: 'punic', theirs: 1.42, base: ['band'], scene: 'city', asks: 3, last: 1,
    intro: [L('philinna', 'Last one. I\u2019ve got floors to wash.'), L('menon', 'Carthage, then. The Sacred Band came out in white and gold, and nobody on our side said anything for a bit.'), L('dexias', 'You don\u2019t go through the Sacred Band. You go round.'), L('arishat', 'I\u2019d like it noted that I live there.')],
    outro: [L('menon', 'And the gate opened, and he rode in, and that was the whole world. He\u2019d run out of it.')] },
];

// Said over the fight, never stopping it.
export const HECKLES = {
  twice: [L('korax', 'Look at them all!')], more: [L('korax', 'That\u2019s a lot.')],
  eleph2: [L('korax', 'TWO!'), L('dexias', 'Two. Of course.')], eleph1: [L('korax', 'Yes!'), L('arishat', 'His name was probably Surus.')],
  lion: [L('dexias', 'There are no lions in Sicily.'), L('menon', 'Not any more.')], lionAfrica: [L('dexias', 'I\u2019ll allow a lion in Africa.')],
  giant: [L('korax', 'That door?')], giant2: [L('dexias', 'He gets taller every time.')], mud: [L('dexias', 'I remember mud.')], river: [L('dexias', 'Which river?'), L('menon', 'A wet one.')],
  sling: [L('dexias', 'I hate slingers.')], sling2: [L('philinna', 'Mind the lamp, love.')], hungry: [L('philinna', 'You poor things.')], night: [L('korax', 'I can\u2019t see anything!')],
  clever: [L('arishat', 'Thank you.')], chariot: [L('arishat', 'He\u2019d be so pleased.')], drunk: [L('philinna', 'Whose birthday?'), L('menon', 'Everyone\u2019s.')], alone: [L('philinna', 'Typical.')], broken: [L('dexias', 'It has got a spike on it, the other end.')],
  sing: [L('philinna', 'Don\u2019t sing.')], slip: [L('arishat', 'He did not.')], sun: [L('dexias', 'It\u2019s always the sun.')], rise: [L('korax', 'He was dead!'), L('menon', 'He was tired.')], king: [L('korax', 'Alexander!')], horse: [L('dexias', 'About time.')], late: [L('dexias', 'There\u2019s always one lot asleep.')], oxen: [L('korax', 'Oh.'), L('dexias', 'Ha!')], shrink: [L('dexias', 'I knew it.')],
  mad: [L('korax', 'He\u2019s going the wrong way!')], giantDown: [L('korax', 'You got him!')], meet: [L('dexias', 'That\u2019s how you do it.'), L('korax', 'Crunch!'), L('dexias', 'Right on time.'), L('korax', 'Again!'), L('philinna', 'Mind the crockery.')], bad: [L('philinna', 'It\u2019s not going well, is it?'), L('dexias', 'He\u2019s lost the middle.'), L('korax', 'You\u2019re going to die!'), L('menon', 'I\u2019m sitting here, aren\u2019t I?')], good: [L('korax', 'They\u2019re running!'), L('dexias', 'Don\u2019t chase them.')], pig: [L('menon', 'Now. The pig.')], mule: [L('menon', 'And the mule kicked him.')],
};
export const BREAKS = [
  [L('dexias', 'So you died.'), L('menon', 'No. I\u2019ve told that wrong. Give me a minute.')],
  [L('korax', 'You can\u2019t die! You\u2019re here!'), L('menon', 'That\u2019s what I\u2019m saying. It went another way.')],
  [L('philinna', 'That\u2019s the third time you\u2019ve been killed tonight.'), L('menon', 'It was a hard war.')],
];
export const HOME = [L('philinna', 'That\u2019s enough. You\u2019ve been dead four times and I want my bed.'), L('menon', 'Tomorrow. I\u2019ll tell it right tomorrow.')];

export const OPEN = [L('philinna', 'He\u2019ll tell you all about it. You only have to keep his cup full.'), L('korax', 'Do the one with Alexander!'), L('menon', 'They\u2019re all the one with Alexander.')];
export const PLAIN = ['There were about as many of them as there were of us', 'It was a fair fight on good ground', 'Nothing strange happened', 'It went the way these things go', 'We were lucky'];
export const END = {
  q: ['korax', 'And then what happened to him? The king?'],
  a: [['He went on west. He\u2019ll be at the Pillars by now.', 'west'], ['He got old. He\u2019s a bore about Persia.', 'old'], ['(Say nothing.)', 'true']],
  west: [L('korax', 'Is he coming back?'), L('menon', 'He\u2019ll want to hear how I tell it.'), L('philinna', 'Home, the lot of you.')],
  old: [L('korax', 'Older than you?'), L('menon', 'Nobody\u2019s older than me. He\u2019s fat, though.'), L('philinna', 'Home, the lot of you.')],
};
// Arrian 7.8 to 7.11 for Opis, 7.26 for the men filing past the bed.
export const BABYLON = {
  lines: ['It was June, in Babylon. You couldn\u2019t breathe.', 'They said he was dead already and the officers were hiding it. So we made them let us in.', 'One door in and one door out. No armour. Nobody pushed.', 'The year before, at Opis, he told the old ones to go home, and we shouted at him. The whole army did.', 'I shouted that he could go and fight the world with his father Ammon, if he didn\u2019t need us.', 'It got a laugh.', 'He couldn\u2019t talk by then. He looked at each man as he came.'],
  hold: 'Hold to stay with him.', wait: ['I was going to say sorry for Opis.', 'There were men behind me.'],
  after: [L('dexias', 'I heard he knew every man who went past.'), L('menon', 'He moved his head. I don\u2019t know what he knew.'), L('arishat', 'So who took Carthage?'), L('menon', 'Nobody. You live there.'), L('korax', 'What about the lion?'), L('menon', 'The lion\u2019s true.'), L('philinna', 'Sit down, Menon. This one\u2019s on the house.')],
};
export const AFTER = [L('korax', 'Tell it the way where he lives.'), L('menon', 'That\u2019s the only way I tell it. So he jumps off the boat.')];
