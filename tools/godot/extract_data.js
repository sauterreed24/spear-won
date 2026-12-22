// Pulls the rules tables out of the old web build (src/*.js) into game/data/*.json,
// so the Godot port uses exactly the numbers the web build was balanced with.
// Usage: node tools/godot/extract_data.js
// STOP: game/data/rules.json has gone its own way since R13 (skill trees, commands, drills). Running this would
// put the old skills back, so it asks for --force.
if (!process.argv.includes('--force')) { console.error('game/data is no longer made from the web build. Pass --force to overwrite it.'); process.exit(1); }
const fs = require('fs'), vm = require('vm'), path = require('path');
const ROOT = path.join(__dirname, '..', '..'), SRC = f => fs.readFileSync(path.join(ROOT, 'src', f), 'utf8');
const ctx = { matchMedia: () => ({ matches: false }), localStorage: { getItem: () => null, setItem() {} }, Math, JSON, console };
vm.createContext(ctx);
// 10-core.js is plain data and helpers: run it whole
const core = vm.runInContext(SRC('10-core.js') + '\n;({TER,FAC,CLS,TRI,UT,BOSS,RANKS,SKILLS,BRANCH,ORDERS})', ctx);
// from the other files take only the literal tables
function grab(file, name, ctxExtra = '') {
  const s = SRC(file), i = s.indexOf('const ' + name + ' = '); if (i < 0) throw new Error(name);
  const open = s.indexOf(name + ' = ', i) + name.length + 3; let depth = 0, j = open;
  for (; j < s.length; j++) { const c = s[j]; if (c === '{' || c === '[' || c === '(') depth++; else if (c === '}' || c === ']' || c === ')') { depth--; if (depth === 0) { j++; break; } } }
  return vm.runInContext(ctxExtra + '(' + s.slice(open, j) + ')', ctx);
}
const INF = "const INF=['heavy','spear','pike'],FOOTALL=['heavy','spear','pike','skirm','missile'],ALLC=['heavy','spear','pike','skirm','missile','cav','lcav','ele','chariot','siege'];";
const out = {
  terrain: core.TER, factions: core.FAC, classes: core.CLS, counters: core.TRI, units: core.UT, bosses: core.BOSS,
  ranks: core.RANKS, skills: core.SKILLS, branches: core.BRANCH, orders: core.ORDERS,
  traits: grab('55-depth.js', 'TRAITS', INF), trait_levels: grab('55-depth.js', 'TRAIT_LV'), supplies: grab('55-depth.js', 'SUP'),
  ground: grab('56-terrain.js', 'GROUND'), ground_summary: grab('56-terrain.js', 'GROUND_SUM'),
  weather: grab('43-weather.js', 'WXDEF'),
};
out.open_ground = ['plain', 'meadow', 'farm', 'road', 'sand', 'camp'];
out.mud_ground = ['plain', 'meadow', 'farm', 'sand', 'camp'];
// numbers like colours stay numbers; strip the 'k' self keys that the JS added at load
for (const k in out.terrain) delete out.terrain[k].k;
for (const k in out.units) delete out.units[k].k;
const dst = path.join(ROOT, 'game', 'data', 'rules.json');
fs.writeFileSync(dst, JSON.stringify(out, null, 1) + '\n');
console.log('wrote', dst, Object.keys(out).map(k => k + ':' + Object.keys(out[k]).length).join(' '));
