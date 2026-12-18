// ===== the mix: three volume buses (music, battle sounds, ambience) and a mute, all ramped so nothing clicks =====
const MIX = Object.assign({ music: 0.8, sfx: 0.9, amb: 0.8, mute: false }, (typeof store !== 'undefined' && store.get(STORAGE_KEYS.audio)) || {});
const MIX_BASE = { master: 0.85, mus: 0.55, trk: 0.68, fx: 0.8 };
function mixRamp(param, v, tc = 0.04) { if (!param || !AU.ctx) return; const now = AU.ctx.currentTime; try { param.cancelScheduledValues(now); param.setValueAtTime(param.value, now); param.setTargetAtTime(v, now, tc); } catch (e) { param.value = v; } }
function mixWire() {
  // ambience and thunder get a volume stage of their own, ahead of the master
  if (!AU.ctx || AU.ambVol) return; const c = AU.ctx;
  AU.ambVol = c.createGain(); AU.ambVol.gain.value = MIX.amb; AU.ambVol.connect(AU.master);
  if (AMB.out) { try { AMB.out.disconnect(); } catch (e) { } AMB.out.connect(AU.ambVol); }
}
function applyMix(tc) {
  if (!AU.ctx) return; mixWire();
  const curve = v => v <= 0.001 ? 0 : Math.pow(v, 1.6); // sliders feel even to the ear
  mixRamp(AU.master.gain, MIX.mute ? 0 : MIX_BASE.master, tc);
  mixRamp(AU.mus.gain, MIX_BASE.mus * curve(MIX.music), tc); if (TRK.out) mixRamp(TRK.out.gain, MIX_BASE.trk * curve(MIX.music), tc);
  mixRamp(AU.fx.gain, MIX_BASE.fx * curve(MIX.sfx), tc); mixRamp(AU.ambVol.gain, curve(MIX.amb), tc);
  const b = $('bMute'); if (b) { b.setAttribute('aria-pressed', MIX.mute); b.title = MIX.mute ? 'Sound is off (M)' : 'Mute (M)'; b.querySelector('.lbl') && (b.querySelector('.lbl').textContent = MIX.mute ? 'Muted' : 'Sound'); b.querySelector('svg').innerHTML = MIX.mute ? MUTE_ICO[1] : MUTE_ICO[0]; }
}
function saveMix() { store.set(STORAGE_KEYS.audio, { music: MIX.music, sfx: MIX.sfx, amb: MIX.amb, mute: MIX.mute }); }
function toggleMute(on) { MIX.mute = on ?? !MIX.mute; applyMix(0.05); saveMix(); for (const el of document.querySelectorAll('[data-mixmute]')) el.setAttribute('aria-pressed', MIX.mute); }
const MUTE_ICO = ['<path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor"/><path d="M16 8a5 5 0 0 1 0 8M18.5 5.5a8.5 8.5 0 0 1 0 13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>', '<path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor"/><path d="M16 9l6 6M22 9l-6 6" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>'];
{
  const _ai = audioInit;
  audioInit = function () { const fresh = !AU.ctx; _ai(); if (fresh && AU.ctx) applyMix(0.01); };
}
// ---- settings panel: shared by the pause menu and the title screen ----
function settingsHTML() {
  const sl = (k, n) => `<label class="mixrow"><span>${n}</span><input type="range" min="0" max="100" step="1" value="${Math.round(MIX[k] * 100)}" data-mix="${k}" aria-label="${n} volume"><b>${Math.round(MIX[k] * 100)}</b></label>`;
  return `<p>Sound</p><div class="mix">${sl('music', 'Music')}${sl('sfx', 'Battle sounds')}${sl('amb', 'Weather and nature')}<div class="seg"><button data-mixmute="1" aria-pressed="${MIX.mute}">Mute everything</button></div></div><p>Performance overlay</p><div class="seg" id="mPerf"><button data-perf="1" aria-pressed="${PERFUI.on}">Show (F3)</button><button data-perf="0" aria-pressed="${!PERFUI.on}">Hide</button></div>`;
}
document.addEventListener('input', e => { const s = e.target.closest && e.target.closest('[data-mix]'); if (!s) return; const k = s.dataset.mix; MIX[k] = (+s.value) / 100; const b = s.parentElement.querySelector('b'); if (b) b.textContent = s.value; if (MIX.mute && MIX[k] > 0) toggleMute(false); applyMix(0.03); });
document.addEventListener('change', e => { const s = e.target.closest && e.target.closest('[data-mix]'); if (!s) return; saveMix(); if (s.dataset.mix === 'sfx') sfx('clash'); });
document.addEventListener('click', e => {
  const m = e.target.closest('[data-mixmute]'); if (m) { toggleMute(); return; }
  const p = e.target.closest('#mPerf [data-perf]'); if (p) { togglePerf(p.dataset.perf === '1'); for (const x of p.parentElement.children) x.setAttribute('aria-pressed', x === p); }
});
async function openSettings() { await modal(`<h3>Settings</h3><p>Graphics</p><div class="seg" id="mQ">${[['ultra', 'Ultra'], ['high', 'High'], ['fast', 'Fast']].map(([k, n]) => `<button data-q="${k}" aria-pressed="${QUALITY === k}">${n}</button>`).join('')}</div>${settingsHTML()}`, [{ t: 'Done', c: 'gold' }]); }
document.head.insertAdjacentHTML('beforeend', `<style>
.mix{display:grid;gap:8px;margin:4px 0 6px}.mixrow{display:grid;grid-template-columns:minmax(120px,9em) 1fr 3ch;align-items:center;gap:12px;font-size:15px;color:var(--cream)}
.mixrow input{width:100%;accent-color:#d9a441;height:26px;cursor:pointer}.mixrow b{color:var(--gold);text-align:right;font-variant-numeric:tabular-nums}
#tSet{position:absolute;right:calc(14px + var(--sr));top:calc(14px + var(--st));z-index:3}
</style>`);
function mixHud() {
  if ($('bMute')) return;
  const r = $('topR'); if (r) r.insertAdjacentHTML('afterbegin', `<button class="ib" id="bMute" aria-pressed="${MIX.mute}" title="Mute (M)"><svg viewBox="0 0 24 24">${MUTE_ICO[MIX.mute ? 1 : 0]}</svg><span class="lbl">${MIX.mute ? 'Muted' : 'Sound'}</span></button>`);
  $('bMute') && ($('bMute').onclick = () => toggleMute());
  const t = $('title'); if (t && !$('tSet')) { t.insertAdjacentHTML('beforeend', '<button class="btn" id="tSet" aria-label="Settings">Settings</button>'); $('tSet').onclick = () => { sfx('click'); openSettings(); }; }
}
setTimeout(mixHud, 0);
document.head.insertAdjacentHTML('beforeend', `<style>.keys{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:6px 18px;margin-top:6px}.keys div{display:flex;gap:10px;align-items:baseline}.keys kbd{flex:none;min-width:8.5em;font:700 12.5px var(--bd);color:var(--gold);background:#2a2016;border:1px solid #6b5240;border-bottom-width:2px;border-radius:5px;padding:2px 7px;text-align:center}.keys span{font-size:14px;color:#d9c7a8}</style>`);
