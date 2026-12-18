// ===== interface scale: the HUD and menus grow with large screens so 1080p and 1440p are not a sea of tiny text =====
// 1.0 up to about 1600x900, then in proportion, capped at 1.75. Canvases and world-anchored numbers are left alone.
const UISCALE_IDS = ['title', 'hud', 'banner', 'dlg', 'duel', 'modal', 'scr', 'chron', 'esum', 'lethal', 'lib', 'perf'];
let UISCALE = 1;
function uiScaleNow() { return clamp(Math.min(innerWidth / 1600, innerHeight / 900), 1, 1.75); }
function applyUIScale() {
  UISCALE = uiScaleNow(); document.documentElement.style.setProperty('--ui', UISCALE);
  for (const id of UISCALE_IDS) { const el = document.getElementById(id); if (el) el.style.zoom = UISCALE === 1 ? '' : String(UISCALE); }
}
addEventListener('resize', applyUIScale);
setTimeout(applyUIScale, 0);
// panels made later (the Library, the performance overlay) pick the scale up too
setInterval(() => { for (const id of UISCALE_IDS) { const el = document.getElementById(id); if (el && UISCALE !== 1 && el.style.zoom !== String(UISCALE)) el.style.zoom = String(UISCALE); } }, 1000);
