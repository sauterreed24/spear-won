// Draw calls, triangles and frame time on the heaviest maps, for before/after comparisons.
//   python3 tools/run.py @checks/perf.js        (set window.__PQ = 'fast'|'high'|'ultra' first to pick a quality; default high)
// Frame time here is software rendering (SwiftShader), so compare runs against each other, never against a phone.
(async()=>{
  const sl = ms => new Promise(r => setTimeout(r, ms)); const out = [];
  QUALITY = window.__PQ || 'high'; applyQuality(); GS.auto = true; GS.autoModal = 0; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const measure = async (label) => {
    NORENDER = false; await sl(400);
    // the same view every time: the camera over the middle of the map, battle height
    const mid = MAP.hex[(MAP.rows >> 1) * MAP.cols + (MAP.cols >> 1)]; CAM.tx = CAM.x = mid.x; CAM.tz = CAM.z = mid.z; CAM.tdist = CAM.dist = 40; CAM.pitch = 0.92; CAM.yaw = 0.2;
    await sl(800);
    renderer.info.autoReset = false; const gl = renderer.getContext(), PX = new Uint8Array(4); const N = 40; let calls = 0, tris = 0, cpu = 0;
    for (let i = 0; i < N; i++) { renderer.info.reset(); const t0 = performance.now(); tick(1 / 60, true); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, PX); cpu += performance.now() - t0; calls += renderer.info.render.calls; tris += renderer.info.render.triangles; await sl(0); }
    renderer.info.autoReset = true;
    out.push(`${label} [${QUALITY}, ${MAP.cols}x${MAP.rows} hexes]: ${Math.round(calls / N)} draw calls, ${Math.round(tris / N / 1000)}k triangles, ${(cpu / N).toFixed(1)} ms a frame (SwiftShader)`);
    NORENDER = true;
  };
  newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on'); CAMP.ch = 6; runChapter(6);
  for (let i = 0; i < 400 && !(GS.battle && GS.phase === 'player'); i++) await sl(100);
  await measure('Walls of Carthage (story 7)');
  GS.over = true; await sl(300);
  startWar('car', 'l', 'mac'); for (let i = 0; i < 200 && GS.phase !== 'player'; i++) await sl(100);
  await measure('War, large island');
  GS.over = true;
  return out.join('\n');
})()
