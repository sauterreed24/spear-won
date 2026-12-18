// ===== storage: every save, setting and one-time flag goes through this module =====
// A desktop build swaps the backend without touching the rest of the game:
//   window.SPEARWON_STORAGE = { get(key) -> string|null, set(key, string), remove(key), init?() -> Promise }
// get must be synchronous; an async store (Steam Cloud through Electron IPC, Tauri fs) should
// load its keys in init(), which the game awaits before it boots, and write through in set().
const STORAGE_KEYS = {
  campaign: 'spearwon-tactics-v1', // the story campaign
  settings: 'sw-set',              // battle scenes, pace
  quality: 'sw-q',                 // graphics preset
  audio: 'sw-audio',               // volumes and mute
  intent: 'sw-intent',             // enemy plan arrows on or off
  tutStory: 'sw-tut',              // first story briefing seen
  tutField: 'sw-tut3',             // legacy: second story briefing seen
  onboard: 'sw-onboard',           // which first-battle callouts have been shown
  tutWar: 'sw-wtut2',              // War briefing seen
  perf: 'sw-perf',                 // performance overlay on or off
};
const LocalBackend = {
  name: 'localStorage',
  get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
  set(k, v) { localStorage.setItem(k, v); },
  remove(k) { try { localStorage.removeItem(k); } catch (e) { } },
};
const MemoryBackend = { name: 'memory', m: new Map(), get(k) { return this.m.has(k) ? this.m.get(k) : null; }, set(k, v) { this.m.set(k, v); }, remove(k) { this.m.delete(k); } };
const Storage = {
  backend: (typeof window !== 'undefined' && window.SPEARWON_STORAGE) || LocalBackend,
  cache: new Map(), errors: 0,
  get(k) {
    if (this.cache.has(k)) return this.cache.get(k);
    let v = null; try { const raw = this.backend.get(k); v = raw == null ? null : JSON.parse(raw); } catch (e) { v = null; }
    this.cache.set(k, v); return v;
  },
  set(k, v) {
    this.cache.set(k, v);
    try { const r = this.backend.set(k, JSON.stringify(v)); if (r && typeof r.then === 'function') r.catch(e => this.fail(e)); } catch (e) { this.fail(e); }
  },
  remove(k) { this.cache.delete(k); try { this.backend.remove(k); } catch (e) { this.fail(e); } },
  use(backend) { this.backend = backend; this.cache.clear(); },
  async init() { if (this.backend.init) { try { await this.backend.init(); } catch (e) { this.fail(e); } } try { localStorage.setItem('sw-probe', '1'); localStorage.removeItem('sw-probe'); } catch (e) { if (this.backend === LocalBackend) this.use(MemoryBackend); } },
  fail(e) { this.errors++; if (typeof perfLog === 'function') perfLog('Storage: ' + (e && e.message || e)); },
};
// the rest of the game calls these
const store = Storage;
const SAVEKEY = STORAGE_KEYS.campaign;
