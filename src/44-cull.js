// ===== culling for scattered scenery: only the trees, rocks and grass near the view are drawn =====
// Each instanced batch keeps its full list; when the camera moves the visible ones are packed to the front.
const CULL = { list: [], cp: new THREE.Vector3(1e9, 0, 0), cq: new THREE.Quaternion(), wait: 0, ver: 0 }; // ver counts repacks (45-readable.js)
const _cs = new THREE.Sphere();
function cullRegister() {
  CULL.list.length = 0;
  WORLD.traverse(o => {
    if (!o.isInstancedMesh || !o.userData.cull || o.count < 24) return;
    const n = o.count, m = o.instanceMatrix.array.slice(0, n * 16), c = o.instanceColor ? o.instanceColor.array.slice(0, n * 3) : null, rad = new Float32Array(n);
    if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere(); const br = o.geometry.boundingSphere.radius, bc = o.geometry.boundingSphere.center;
    for (let i = 0; i < n; i++) { const j = i * 16; rad[i] = br * Math.hypot(m[j], m[j + 1], m[j + 2]) + Math.hypot(bc.x, bc.y, bc.z); }
    const idx = new Int32Array(n); for (let i = 0; i < n; i++) idx[i] = i; // which source instance sits in each drawn slot
    o.userData.src = { n, m, c, rad, idx }; CULL.list.push(o);
  });
  CULL.cp.set(1e9, 0, 0);
}
function updCull() {
  if (!CULL.list.length) return;
  const moved = camera.position.distanceToSquared(CULL.cp) > 0.25 || camera.quaternion.angleTo(CULL.cq) > 0.01; if (!moved) return;
  if ((CULL.wait -= 1) > 0) return; CULL.wait = COARSE ? 3 : 2; CULL.cp.copy(camera.position); CULL.cq.copy(camera.quaternion);
  // shadows can fall into view from just outside it, so the test is generous
  for (const o of CULL.list) {
    const S = o.userData.src, M = o.instanceMatrix.array, Cc = o.instanceColor ? o.instanceColor.array : null, cast = o.castShadow ? 12 : 4; let k = 0;
    for (let i = 0; i < S.n; i++) {
      const j = i * 16; _cs.center.set(S.m[j + 12], S.m[j + 13], S.m[j + 14]); _cs.radius = S.rad[i] + cast;
      if (!_fru.intersectsSphere(_cs)) continue;
      M.set(S.m.subarray(j, j + 16), k * 16); if (Cc) Cc.set(S.c.subarray(i * 3, i * 3 + 3), k * 3); S.idx[k] = i;
      k++;
    }
    o.count = k; o.instanceMatrix.needsUpdate = true; if (o.instanceColor) o.instanceColor.needsUpdate = true;
  }
  CULL.ver++;
}
