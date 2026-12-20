// Visible text smaller than MIN px (default 11) on the current screen. Run on a phone-size screen:
//   python3 tools/shot.py 390 844 touch "js:<get to a screen>" "js:@checks/fontsize.js"
(()=>{
  const MIN = window.__MINFS || 11, out = new Map();
  const vis = el => { for (let a = el; a && a !== document.body; a = a.parentElement) { const s = getComputedStyle(a); if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity < 0.05) return false; } const r = el.getBoundingClientRect(); return r.width > 0 && r.height > 0 && r.bottom > 0 && r.top < innerHeight; };
  const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); let n;
  while ((n = w.nextNode())) { if (!n.nodeValue.trim()) continue; const el = n.parentElement; if (!el || el.closest('script,style') || !vis(el)) continue; const fs = parseFloat(getComputedStyle(el).fontSize); if (fs < MIN - 0.01) { const k = (el.id ? '#' + el.id : el.className ? '.' + String(el.className).split(' ')[0] : el.tagName) + ' ' + fs + 'px'; if (!out.has(k)) out.set(k, n.nodeValue.trim().slice(0, 30)); } }
  return out.size ? 'SMALL ' + [...out].map(([k, t]) => `${k} "${t}"`).join(' | ') : 'all text ' + MIN + ' px or larger';
})()
