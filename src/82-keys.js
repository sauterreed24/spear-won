// ===== keyboard: full desktop control =====
// WASD / arrows pan (held) · Q E turn · R F or + - zoom · Space / Enter end turn · Tab next idle company (Shift back)
// X attack · H hold · Z undo · V danger zone · I enemy plans · L chronicle · M mute · F3 performance · Esc closes, then pauses
const KEYS = new Set();
const KEY_HELP = [
  ['W A S D or arrows', 'Pan the camera'], ['Q and E', 'Turn the camera'], ['R and F, or + and \u2212', 'Zoom'],
  ['Tab', 'Next company still to act (Shift+Tab goes back)'], ['X', 'Attack with the selected company'], ['H', 'Hold: the selected company waits'],
  ['Z', 'Undo the last move'], ['Space or Enter', 'End the turn, or move on in a conversation'], ['V', 'Show the danger zone'],
  ['I', 'Show or hide enemy plans'], ['L', 'Open or close the Chronicle'], ['M', 'Mute or unmute'], ['F3', 'Performance overlay'], ['Esc', 'Close a panel, cancel, or open the menu'],
];
function modalOpen() { const m = $('modal'); return !!m && m.style.display === 'flex'; }
function modalButtons() { return [...document.querySelectorAll('#modalIn .mbtn')]; }
function typing(e) { const t = e.target; return t && (/INPUT|TEXTAREA|SELECT/.test(t.tagName) || t.isContentEditable); }
function escapeStep() {
  // one thing at a time, innermost first
  if (modalOpen()) { const bs = modalButtons(); const back = bs.find(b => /^(back|go back|cancel|close|not now|no)\b/i.test(b.textContent.trim())); if (back) back.click(); return; }
  if ($('lib') && $('lib').classList.contains('on')) { if ($('lib').classList.contains('read')) $('lib').classList.remove('read'); else closeLibrary(); return; }
  if ($('chron') && $('chron').classList.contains('on')) { toggleChron(false); return; }
  if ($('perf') && $('perf').classList.contains('on') && PERFUI.pinned === false) { togglePerf(false); return; }
  if (!GS.battle) return;
  if ($('fc') && $('fc').style.display !== 'none' && $('fc').style.display !== '') { const n = $('fcNo'); if (n) n.click(); return; }
  if ($('tip') && $('tip').style.display === 'block') { $('tip').style.display = 'none'; return; }
  if (GS.sel || UI.info) { deselect(); UI.info = null; uiDirty = true; return; }
  if (GS.phase === 'player' && !GS.busy) openMenu();
}
function cycleCompany(back) {
  const l = sideUnits('A').filter(u => canOrder(u) && !u.ally); if (!l.length) return;
  const i = l.indexOf(GS.sel), n = i < 0 ? (back ? l.length - 1 : 0) : (i + (back ? l.length - 1 : 1)) % l.length;
  selectUnit(l[n]); focusOn(l[n].vx, l[n].vz); sfx('select');
}
function actKey(k) { if (GS.sel) renderActs(); const b = $('actRow') && $('actRow').querySelector(`[data-a="${k}"]`); if (b && !b.disabled) { b.click(); return true; } return false; }
addEventListener('keydown', e => {
  if (typing(e)) return;
  const k = e.key.toLowerCase(), code = e.code;
  if (code === 'F3' || k === 'f3') { e.preventDefault(); togglePerf(); return; }
  if (k === 'm' && !e.ctrlKey && !e.metaKey) { toggleMute(); return; }
  if (k === 'escape') { e.preventDefault(); escapeStep(); return; }
  if (modalOpen()) {
    const bs = modalButtons(); if (!bs.length) return;
    if ((k === 'enter' || k === ' ') && !e.repeat) { e.preventDefault(); (bs.find(b => b.classList.contains('gold')) || bs[bs.length - 1]).click(); }
    else if (/^[1-9]$/.test(k) && bs[+k - 1]) { e.preventDefault(); bs[+k - 1].click(); }
    return;
  }
  if (DLG && (k === ' ' || k === 'enter')) { e.preventDefault(); if (!e.repeat) DLG.next(); return; }
  if ([' ', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright', 'tab'].includes(k)) e.preventDefault();
  KEYS.add(code || k);
  if (!GS.battle || $('lib') && $('lib').classList.contains('on')) return;
  if ((k === ' ' || k === 'enter') && !e.repeat) { if (GS.phase === 'player' && !GS.busy && !CAM.cine) { sfx('order'); endPlayerTurn(); } return; }
  if (k === 'tab') { cycleCompany(e.shiftKey); return; }
  if (e.repeat) return;
  if (k === 'x') actKey('atk'); else if (k === 'h') actKey('wait'); else if (k === 'z') actKey('undo');
  else if (k === 'v') toggleDanger(); else if (k === 'i') toggleIntent(); else if (k === 'l') toggleChron();
});
addEventListener('keyup', e => { KEYS.delete(e.code || e.key.toLowerCase()); KEYS.delete(e.key.toLowerCase()); });
addEventListener('blur', () => KEYS.clear());
// held keys move the camera smoothly, scaled to how far out it is
function keyTick(dt) {
  if (!KEYS.size || modalOpen() || CAM.cine) return;
  const has = (...c) => c.some(x => KEYS.has(x));
  let dx = 0, dz = 0; if (has('KeyA', 'ArrowLeft')) dx--; if (has('KeyD', 'ArrowRight')) dx++; if (has('KeyW', 'ArrowUp')) dz--; if (has('KeyS', 'ArrowDown')) dz++;
  if (dx || dz) { const sp = CAM.dist * 1.15 * dt * (KEYS.has('ShiftLeft') || KEYS.has('ShiftRight') ? 2 : 1), n = Math.hypot(dx, dz); panCam(dx / n * sp, dz / n * sp); }
  if (has('KeyQ')) CAM.yaw += 1.7 * dt; if (has('KeyE')) CAM.yaw -= 1.7 * dt;
  if (has('KeyR', 'Equal', 'NumpadAdd')) CAM.tdist = clamp(CAM.tdist * Math.exp(-1.4 * dt), 9, 90);
  if (has('KeyF', 'Minus', 'NumpadSubtract')) CAM.tdist = clamp(CAM.tdist * Math.exp(1.4 * dt), 9, 90);
}
