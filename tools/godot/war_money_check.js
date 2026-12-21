// Expected War money from the web build's own source. Usage: node war_money_check.js <repo root> <dump json>
const fs = require('fs');
const root = process.argv[2];
const war = fs.readFileSync(root + '/src/65-war.js', 'utf8').split('\n');
const core = fs.readFileSync(root + '/src/10-core.js', 'utf8').split('\n');
const grab = (lines, start) => { // from a "const X = {" line to its closing "};" at column 0
  let i = start, out = [];
  for (; i < lines.length; i++) { out.push(lines[i]); if (i > start && /^\};/.test(lines[i])) break; }
  return out.join('\n');
};
const find = (lines, re) => lines.findIndex(l => re.test(l));
let src = '';
src += grab(core, find(core, /^const UT = \{/)) + '\n';
src += grab(war, find(war, /^const WFAC = \{/)) + '\n';
src += war[find(war, /^const MERCS/)] + '\n';
src += grab(war, find(war, /^const PERS = \{/)) + '\n';
for (const name of ['wageOf', 'upkeepOf', 'warUpkeep', 'townIncome', 'warIncome', 'aiIncK', 'netIncome']) src += war[find(war, new RegExp('^function ' + name + '\\('))] + '\n';
const depth = fs.readFileSync(root + '/src/66-wardepth.js', 'utf8').split('\n');
src += 'let townIncome2 = townIncome; ' + depth[find(depth, /townIncome = function/)].trim().replace('_inc(t)', 'townIncome2(t)').replace(/^townIncome = /, 'townIncome = ') + '\n';
const fixtures = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
const res = [];
for (const fx of fixtures) {
  const ctx = new Function('fx', `
    let GS, sideUnits, hasSkill;
    ${src.replace(/^function townIncome\(/m, 'var townIncome = function (').replace(/^let townIncome2/m, 'var townIncome2')}
    GS = { diff: fx.diff, war: { pfac: fx.pfac, foe: fx.foe, towns: [], bld: {} } };
    for (const t of fx.towns) { if (t.side === 'N') continue; const o = { i: t.i, side: t.side, cap: t.cap, unrest: t.unrest, siege: t.siege ? {} : null }; GS.war.towns.push(o); GS.war.bld[t.i] = t.bld; }
    sideUnits = s => fx.units.filter(u => u.side === s);
    hasSkill = k => fx.skills.includes(k);
    return { incA: warIncome('A'), incB: warIncome('B'), paidB: Math.round(warIncome('B') * aiIncK()), upA: warUpkeep('A'), upB: warUpkeep('B'), netA: netIncome('A'), netB: netIncome('B') };`);
  res.push({ cfg: [fx.pfac, fx.foe, fx.diff], web: ctx(fx), godot: fx.godot });
}
console.log(JSON.stringify(res, null, 1));
