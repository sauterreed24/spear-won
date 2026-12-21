// Ports the web build's Library (src/72-lore.js) to game/data/library.json, with HTML turned into Godot BBCode.
// node tools/port/lore.js
const fs = require('fs');
const src = fs.readFileSync(__dirname + '/../../src/72-lore.js', 'utf8');
const head = src.slice(0, src.indexOf('const LORE_BY'));
const { LORE_CATS, LORE } = new Function(head + '; return { LORE_CATS, LORE };')();
const POR = { alexander: 'alexander', ptolemy: 'ptolemy', menon: 'menon', agathocles: 'agathocles', hamilcar: 'hamilcar', sosistratus: 'sosistratus', postumius: 'postumius', invented: 'bostar', elymians: 'akestes', numidians: 'ailymas' };
function bb(h) {
  if (!h) return '';
  let s = h.replace(/\s*\n\s*/g, ' ');
  s = s.replace(/<ul class="tl">/g, '<ul>');
  s = s.replace(/<p[^>]*>/g, '').replace(/<\/p>/g, '\n\n');
  s = s.replace(/<ul[^>]*>/g, '').replace(/<\/ul>/g, '\n');
  s = s.replace(/<li>/g, '[indent]◆ ').replace(/<\/li>/g, '[/indent]\n');
  s = s.replace(/<i>/g, '[i]').replace(/<\/i>/g, '[/i]').replace(/<b>/g, '[b]').replace(/<\/b>/g, '[/b]');
  s = s.replace(/<em>/g, '[i]').replace(/<\/em>/g, '[/i]').replace(/<strong>/g, '[b]').replace(/<\/strong>/g, '[/b]');
  s = s.replace(/<br\s*\/?>/g, '\n');
  const left = s.match(/<[a-z\/][^>]*>/g);
  if (left) throw new Error('unhandled tag ' + left[0]);
  s = s.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>');
  return s.replace(/\n +/g, '\n').replace(/ +\n/g, '\n').replace(/\n{3,}/g, '\n\n').trim();
}
const out = { cats: LORE_CATS.map(([k, n]) => ({ k, n })), entries: LORE.map(e => ({
  id: e.id, cat: e.cat, t: e.t, sub: e.sub || '', b: bb(e.b), h: bb(e.h), a: bb(e.a), pl: bb(e.pl), rel: e.rel || [], por: POR[e.id] || '',
})) };
const dash = JSON.stringify(out).match(/[\u2013\u2014]/g);
if (dash) console.warn('dashes found:', dash.length);
fs.writeFileSync(__dirname + '/../../game/data/library.json', JSON.stringify(out, null, 1) + '\n');
console.log(out.entries.length, 'entries in', out.cats.length, 'shelves');
