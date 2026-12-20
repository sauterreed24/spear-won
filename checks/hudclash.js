// Reports HUD panels that cover each other. checks/overlap.js compares text inside one panel;
// this one compares whole panels, e.g. the tip panel landing on the unit card.
//   python3 tools/shot.py 844 390 touch "js:<get to a screen>" "js:@checks/hudclash.js"
(()=>{
  const ids = ['topL', 'topC', 'topR', 'boss', 'hint', 'esum', 'card', 'fc', 'actRow', 'endT', 'tip', 'chron'];
  const vis = el => { for (let a = el; a && a !== document.body; a = a.parentElement) { const s = getComputedStyle(a); if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity < 0.05) return false; } const r = el.getBoundingClientRect(); return r.width > 1 && r.height > 1; };
  const on = ids.map(id => document.getElementById(id)).filter(el => el && vis(el)).map(el => ({ id: el.id, r: el.getBoundingClientRect() }));
  // the forecast carries its own Back and Strike, so on a phone it may cover the turn buttons
  const ALLOWED = ['fc actRow', 'fc endT'];
  const out = [];
  for (let i = 0; i < on.length; i++) for (let j = i + 1; j < on.length; j++) {
    const a = on[i].r, b = on[j].r, w = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
    const pair = on[i].id + ' ' + on[j].id; if (ALLOWED.includes(pair)) continue;
    if (w > 2 && h > 2) out.push(`CLASH #${on[i].id} x #${on[j].id} (${Math.round(w)}x${Math.round(h)})`);
  }
  return (out.join('\n') || 'clear') + ' | showing: ' + on.map(o => o.id).join(' ');
})()
