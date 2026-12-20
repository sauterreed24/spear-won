// Every line a player can read, held to the house voice (CLAUDE.md "Writing" and Reed's December list).
//   node checks/voice.js            fails (exit 1) on any finding; prints file:line and the text
//   node checks/voice.js --list     prints every player-facing string it found, for reading through
const fs = require('fs'), path = require('path');
const acorn = require(require.resolve('acorn', { paths: [path.join(__dirname, '..'), process.cwd()] })); // npm install once
const ROOT = process.env.SWROOT || path.join(__dirname, '..');
const SRC = path.join(ROOT, 'src');
const BANNED = ['testament', 'tapestry', 'delv(e|es|ed|ing)', 'crucial(ly)?', 'strong(er|est|ly)?', 'unleash(es|ed|ing)?', 'forg(e|es|ed|ing)', 'echo(es|ed|ing)?', 'whisper(s|ed|ing)?', 'journey(s|ed)?', 'legacy', 'legacies', 'quietly', 'truly'];
const BAN_RE = new RegExp('\\b(' + BANNED.join('|') + ')\\b', 'i');
const PH = '\u2058'; // stands in for a ${...} hole
// code, not prose
const CODEY = /(\bvec[234]\b|\bfloat \w|gl_|#include|#ifdef|uniform |=>|\bfunction\s*\(|==|&&|\|\||\+=|\*=|\(\)|\bpx\b|\d+px|rgba?\(|var\(--|@media|\{[^}]*:[^}]*\}|^[\w.#\-]+$|^[a-z]+[A-Z]\w*$|\b\w+(\.\w+)* [-+*\/]?= [^;]*;|\bnormalize\(|\bmix\()/;
const CSSY = /[a-z-]+\s*:\s*[^;]{1,40};/i;
function prose(t) {
  if (!t || t.length < 4) return false;
  if (CODEY.test(t) || CSSY.test(t)) return false;
  const words = t.match(/[A-Za-z\u00c0-\u024f\u2019']{2,}/g) || [];
  if (words.length < 2 || !/[a-z]{2}/.test(t)) return false;
  if (!/\s/.test(t.replace(new RegExp(PH, 'g'), ''))) return false;
  return true;
}
// html -> visible text pieces
function pieces(s) {
  return s.replace(/<(style|script)[\s\S]*?<\/\1>/gi, ' ').replace(/<!--[\s\S]*?-->/g, ' ')
    .replace(/\b(title|aria-label|alt|placeholder)="([^"]*)"/gi, '>$2<')
    .split(/<[^>]*>/).map(x => x.replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&').replace(/&[a-z]+;/g, '').replace(/\s+/g, ' ').trim()).filter(Boolean);
}
const out = [], all = [];
function check(file, line, text, kind) {
  for (const t of pieces(text)) {
    if (!prose(t)) continue;
    all.push(`${file}:${line} [${kind}] ${t}`);
    const why = [];
    const nd = t.replace(new RegExp(`(\\d|${PH})\\s*\\u2013\\s*(\\d|${PH}|\\u2212)`, 'g'), '$1-$2'); // 46–54 is a number range, not a dash
    if (/[\u2014\u2013]|\s--\s/.test(nd)) why.push('dash');
    if (/;/.test(t)) why.push('semicolon');
    if (kind === 'talk' && /:\s/.test(t)) why.push('colon in dialogue');
    else if (/[a-z\u2019)]:\s+[a-z]/.test(t)) why.push('colon inside a sentence');
    const b = t.match(BAN_RE); if (b) why.push('banned word "' + b[0] + '"');
    if (/\bnot (just|only|merely)\b[^.!?]*\bbut\b/i.test(t)) why.push('not just X but Y');
    if (why.length) out.push(`${file}:${line} ${why.join(', ')}: ${t.slice(0, 160)}`);
  }
}
let sirs = 0;
for (const f of fs.readdirSync(SRC).sort()) {
  const p = path.join(SRC, f), code = fs.readFileSync(p, 'utf8');
  if (f.endsWith('.html')) { const body = code.replace(/<style[\s\S]*?<\/style>/g, ''); body.split('\n').forEach((l, i) => check(f, i + 1, l, 'html')); continue; }
  if (!f.endsWith('.js')) continue;
  let ast; try { ast = acorn.parse(code, { ecmaVersion: 'latest', sourceType: 'script', locations: true, allowReturnOutsideFunction: true }); } catch (e) { out.push(`${f}: cannot parse: ${e.message}`); continue; }
  const talk = new Set(); // string nodes that are a line someone says: { c: 'menon', t: '...' }
  (function walk(n, parent) {
    if (!n || typeof n.type !== 'string') return;
    if (n.type === 'ObjectExpression') { const keys = n.properties.map(p => p.key && (p.key.name || p.key.value)); if (keys.includes('c') && keys.includes('t')) for (const p of n.properties) if ((p.key.name || p.key.value) === 't') talk.add(p.value); }
    if (n.type === 'Literal' && typeof n.value === 'string') check(f, n.loc.start.line, n.value, talk.has(n) ? 'talk' : 'text');
    else if (n.type === 'TemplateLiteral') check(f, n.loc.start.line, n.quasis.map(q => q.value.cooked).join(PH), talk.has(n) ? 'talk' : 'text');
    for (const k in n) { if (k === 'loc') continue; const v = n[k]; if (Array.isArray(v)) v.forEach(x => walk(x, n)); else if (v && typeof v.type === 'string') walk(v, n); }
  })(ast);
}
for (const l of all) sirs += (l.match(/\bsir\b/gi) || []).length;
if (sirs > 12) out.push(`"sir" appears ${sirs} times; keep it to a dozen at most, for the moments it means something`);
if (process.argv.includes('--list')) console.log(all.join('\n'));
console.log(out.join('\n'));
console.log(out.length ? `FAIL ${out.length} findings in ${all.length} player-facing strings` : `PASS ${all.length} player-facing strings, house voice`);
process.exitCode = out.length ? 1 : 0;
