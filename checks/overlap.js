// Reports visible text boxes that overlap each other or spill out of their panel. Run on any screen:
//   python3 tools/shot.py 390 844 touch "js:<get to a screen>" "js:@checks/overlap.js"
(()=>{
  const vis = el => { const s = getComputedStyle(el); if (s.visibility === 'hidden' || s.display === 'none' || +s.opacity === 0) return false; const r = el.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  // a fixed, absolute or sticky box is its own layer: text is only compared within one layer
  const cont = el => { let p = el.parentElement; while (p && p !== document.body) { const s = getComputedStyle(p); if (s.position === 'fixed' || s.position === 'absolute' || s.position === 'sticky') return p; p = p.parentElement; } return document.body; };
  const name = el => (el.id ? '#' + el.id : '') + (el.className && typeof el.className === 'string' ? '.' + el.className.trim().split(/\s+/).join('.') : '') + '<' + el.tagName.toLowerCase() + '>';
  const items = [];
  const out = [];
  const walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  const seen = new Map();
  let n;
  while ((n = walk.nextNode())) {
    if (!n.nodeValue.trim()) continue;
    const el = n.parentElement; if (!el || !vis(el)) continue;
    let a = el; let ok = true; while (a && a !== document.body) { if (!vis(a)) { ok = false; break; } a = a.parentElement; } if (!ok) continue;
    const rg = document.createRange(); rg.selectNodeContents(n);
    const rs = [...rg.getClientRects()].filter(r => r.width > 1 && r.height > 1);
    if (!rs.length) continue;
    if (!seen.has(el)) { seen.set(el, { el, rs: [], txt: '' }); items.push(seen.get(el)); }
    const it = seen.get(el); it.rs.push(...rs); it.txt += n.nodeValue.trim().slice(0, 40) + ' ';
  }
  for (const it of items) {
    const er = it.el.getBoundingClientRect(); const s = getComputedStyle(it.el);
    if (s.overflow === 'visible' && s.display !== 'inline') for (const r of it.rs) if (r.right > er.right + 3 || r.left < er.left - 3) { out.push('SPILL ' + name(it.el) + ' "' + it.txt.slice(0, 50) + '" text ' + Math.round(r.left) + '-' + Math.round(r.right) + ' box ' + Math.round(er.left) + '-' + Math.round(er.right)); break; }
    for (const r of it.rs) if (r.right > innerWidth + 2 || r.left < -2) { out.push('OFFSCREEN ' + name(it.el) + ' "' + it.txt.slice(0, 50) + '" ' + Math.round(r.left) + '-' + Math.round(r.right)); break; }
    it.c = cont(it.el);
  }
  for (let i = 0; i < items.length; i++) for (let j = i + 1; j < items.length; j++) {
    const A = items[i], B = items[j];
    if (A.c !== B.c || A.el.contains(B.el) || B.el.contains(A.el)) continue;
    let hit = null;
    for (const a of A.rs) { for (const b of B.rs) { const w = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top); if (w > 2 && h > 3) { hit = [w, h]; break; } } if (hit) break; }
    if (!hit) { for (const a of A.rs) { for (const b of B.rs) { const vo = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top); if (vo < Math.min(a.height, b.height) * 0.5) continue; const L = a.left < b.left ? [a, A] : [b, B], R = a.left < b.left ? [b, B] : [a, A]; const gap = R[0].left - L[0].right; if (gap > -2 && gap < 2.5 && /[A-Za-z0-9]$/.test(L[1].txt.trim()) && /^[A-Za-z0-9]/.test(R[1].txt.trim())) { hit = 'touch'; break; } } if (hit) break; } if (hit) { out.push('TOUCH ' + name(A.el) + ' "' + A.txt.slice(0, 30) + '" | ' + name(B.el) + ' "' + B.txt.slice(0, 30) + '"'); continue; } }
    if (hit) out.push('OVERLAP ' + name(A.el) + ' "' + A.txt.slice(0, 30) + '" x ' + name(B.el) + ' "' + B.txt.slice(0, 30) + '"');
  }
  return [...new Set(out)].slice(0, 40).join('\n') || 'clean';
})()
