// ===== performance overlay (F3, or Settings): FPS, frame time, triangles, draw calls, and a running error log =====
const PERFUI = { on: false, pinned: true, frames: [], work: [], errors: [], last: 0, tris: 0, calls: 0, el: null };
function perfLog(msg) {
  const t = new Date(); const stamp = `${String(t.getHours()).padStart(2, '0')}:${String(t.getMinutes()).padStart(2, '0')}:${String(t.getSeconds()).padStart(2, '0')}`;
  PERFUI.errors.push(stamp + '  ' + String(msg).slice(0, 220)); if (PERFUI.errors.length > 40) PERFUI.errors.shift(); PERFUI.dirty = true;
}
addEventListener('error', e => perfLog((e.message || 'Error') + (e.filename ? ` (line ${e.lineno})` : '')));
addEventListener('unhandledrejection', e => perfLog('Unhandled: ' + (e.reason && (e.reason.message || e.reason))));
{ const ce = console.error.bind(console); console.error = (...a) => { perfLog(a.map(x => x && x.message ? x.message : String(x)).join(' ')); ce(...a); }; }
function togglePerf(on) {
  PERFUI.on = on ?? !PERFUI.on; store.set(STORAGE_KEYS.perf, PERFUI.on ? 1 : 0);
  if (!PERFUI.el) { document.body.insertAdjacentHTML('beforeend', '<div id="perf" aria-live="off"></div>'); PERFUI.el = $('perf'); }
  PERFUI.el.classList.toggle('on', PERFUI.on); if (renderer) renderer.info.autoReset = !PERFUI.on;
}
// called by the frame loop: raw frame interval and the time the game's own work took
function perfFrame(raw, workMs) {
  if (!PERFUI.on || !renderer) return;
  const inf = renderer.info.render; PERFUI.tris = inf.triangles; PERFUI.calls = inf.calls; renderer.info.reset();
  PERFUI.frames.push(raw * 1000); PERFUI.work.push(workMs); if (PERFUI.frames.length > 120) { PERFUI.frames.shift(); PERFUI.work.shift(); }
  const now = performance.now(); if (now - PERFUI.last < 250 && !PERFUI.dirty) return; PERFUI.last = now; PERFUI.dirty = false;
  const f = PERFUI.frames.slice().sort((a, b) => a - b), avg = f.reduce((a, b) => a + b, 0) / f.length, p95 = f[Math.floor(f.length * 0.95)] || avg, w = PERFUI.work.reduce((a, b) => a + b, 0) / PERFUI.work.length;
  const mem = renderer.info.memory, gl = renderer.getContext(), dbg = gl.getExtension('WEBGL_debug_renderer_info'), gpu = dbg ? gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) : 'GPU hidden';
  const res = renderer.getPixelRatio(), fps = 1000 / avg, col = fps >= 55 ? '#a9e07e' : fps >= 30 ? '#f2c66d' : '#ff8d6e';
  PERFUI.el.innerHTML = `<b style="color:${col}">${fps.toFixed(0)} fps</b> <span>${avg.toFixed(1)} ms avg · ${p95.toFixed(1)} ms 95th · game ${w.toFixed(1)} ms</span>
<span>Triangles ${(PERFUI.tris / 1000).toFixed(0)}k · draw calls ${PERFUI.calls}</span>
<span>Geometries ${mem.geometries} · textures ${mem.textures} · ${QUALITY} · pixel ratio ${res.toFixed(2)}</span>
<span class="dim">${esc(String(gpu).slice(0, 70))}</span>
${PERFUI.errors.length ? `<span style="color:#ff8d6e">Errors (${PERFUI.errors.length})</span>${PERFUI.errors.slice(-6).map(x => `<span class="err">${esc(x)}</span>`).join('')}` : '<span class="dim">No errors</span>'}`;
}
document.head.insertAdjacentHTML('beforeend', `<style>
#perf{position:fixed;left:calc(8px + var(--sl));bottom:calc(8px + var(--sb));z-index:60;display:none;flex-direction:column;gap:2px;padding:8px 10px;max-width:min(460px,calc(100vw - 16px));background:rgba(10,7,5,.86);border:1px solid #5b4433;border-radius:6px;font:500 12.5px/1.35 ui-monospace,Menlo,Consolas,monospace;color:#e8dcc4;pointer-events:none}
#perf.on{display:flex}#perf b{font-size:15px}#perf .dim{color:#9c8c74}#perf .err{color:#ffc0b0;white-space:normal;word-break:break-word}
</style>`);
setTimeout(() => { if (store.get(STORAGE_KEYS.perf)) togglePerf(true); }, 0);
