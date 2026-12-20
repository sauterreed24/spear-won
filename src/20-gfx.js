// ===== graphics: renderer, post, sky, battlefield =====
let renderer, scene, camera, sun, hemi, WORLD, sky, QUALITY = COARSE ? 'fast' : 'high';
const U_TIME = { value: 0 };
const TOD = {
  dawn: { sun: [0.85, 0.22, -0.3], sc: 0xffc49a, si: 0.95, hs: 0xf3cdb8, hg: 0x8c7a66, hi: 0.62, hor: 0xf1c9a6, zen: 0x6d8cbd, exp: 1.08, sat: 1.2, tint: [1.05, 0.99, 0.94] },
  day: { sun: [-0.5, 0.78, 0.4], sc: 0xfff0d6, si: 1.0, hs: 0xe6efff, hg: 0xa08a5e, hi: 0.62, hor: 0xd3e3ea, zen: 0x6fa6d8, exp: 0.97, sat: 1.26, tint: [1.02, 1.0, 0.96] },
  dusk: { torch: 1, lit: 0.85, sun: [-0.9, 0.2, 0.15], sc: 0xff9c55, si: 1.0, hs: 0xf0b48c, hg: 0x6f5a4a, hi: 0.55, hor: 0xf2a873, zen: 0x46598f, exp: 1.2, tint: [1.07, 0.97, 0.9] },
  night: { lit: 0.38, sun: [0.4, 0.6, -0.5], sc: 0x8ea2e8, si: 0.34, hs: 0x2a3a66, hg: 0x110e0b, hi: 0.3, hor: 0x16213c, zen: 0x050a1c, exp: 1.05, tint: [0.88, 0.96, 1.12], torch: 1 },
};
let CUR_TOD = TOD.day;
// ---- post-processing ----
const POST = {};
const FSQ_VS = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }';
function initPost() {
  const w = 4, h = 4;
  POST.ms = renderer.capabilities.isWebGL2 && QUALITY !== 'fast';
  POST.rt = POST.ms ? new THREE.WebGLMultisampleRenderTarget(w, h) : new THREE.WebGLRenderTarget(w, h);
  if (POST.ms) POST.rt.samples = 4;
  POST.a = new THREE.WebGLRenderTarget(w, h); POST.b = new THREE.WebGLRenderTarget(w, h);
  for (const t of [POST.a, POST.b]) { t.texture.minFilter = t.texture.magFilter = THREE.LinearFilter; t.depthBuffer = false; }
  POST.cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1); POST.scene = new THREE.Scene();
  POST.quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); POST.scene.add(POST.quad);
  POST.down = new THREE.ShaderMaterial({ uniforms: { t: { value: null }, px: { value: new THREE.Vector2() } }, vertexShader: FSQ_VS, fragmentShader: 'uniform sampler2D t; uniform vec2 px; varying vec2 vUv; void main(){ vec3 c = texture2D(t, vUv + px*vec2(-1.,-1.)).rgb + texture2D(t, vUv + px*vec2(1.,-1.)).rgb + texture2D(t, vUv + px*vec2(-1.,1.)).rgb + texture2D(t, vUv + px*vec2(1.,1.)).rgb; gl_FragColor = vec4(c*0.25, 1.); }' });
  POST.blur = new THREE.ShaderMaterial({ uniforms: { t: { value: null }, d: { value: new THREE.Vector2() } }, vertexShader: FSQ_VS, fragmentShader: 'uniform sampler2D t; uniform vec2 d; varying vec2 vUv; void main(){ vec3 c = texture2D(t, vUv).rgb*0.227; c += (texture2D(t, vUv + d*1.385).rgb + texture2D(t, vUv - d*1.385).rgb)*0.316; c += (texture2D(t, vUv + d*3.231).rgb + texture2D(t, vUv - d*3.231).rgb)*0.07; gl_FragColor = vec4(c, 1.); }' });
  POST.comp = new THREE.ShaderMaterial({
    uniforms: { tS: { value: null }, tB: { value: null }, uTilt: { value: 0.55 }, uFocus: { value: 0.52 }, uBloom: { value: 0.28 }, uTh: { value: 0.8 }, uExp: { value: 1.22 }, uSat: { value: 1.16 }, uTint: { value: new THREE.Vector3(1, 1, 1) }, uVig: { value: 0.55 }, uFlash: { value: 0 }, uSunP: { value: new THREE.Vector2(0.5, 1.2) }, uPx: { value: new THREE.Vector2(1 / 1280, 1 / 720) }, uSharp: { value: 0.4 }, uRays: { value: 0 }, uRayC: { value: new THREE.Vector3(1, 0.85, 0.6) }, uTime: { value: 0 }, uBars: { value: 0 }, uDesat: { value: 0 } },
    vertexShader: FSQ_VS,
    fragmentShader: `uniform sampler2D tS, tB; uniform float uTilt, uFocus, uBloom, uTh, uExp, uSat, uVig, uFlash, uTime, uBars, uDesat, uRays, uSharp; uniform vec3 uTint, uRayC; uniform vec2 uSunP, uPx; varying vec2 vUv;
      void main(){
        vec3 c = texture2D(tS, vUv).rgb, b = texture2D(tB, vUv).rgb;
        // contrast-adaptive sharpening: recovers fine detail (and hides a lowered render resolution) without ringing
        if (uSharp > 0.0) { vec3 nN = texture2D(tS, vUv + vec2(0.0, uPx.y)).rgb, nS = texture2D(tS, vUv - vec2(0.0, uPx.y)).rgb, nE = texture2D(tS, vUv + vec2(uPx.x, 0.0)).rgb, nW = texture2D(tS, vUv - vec2(uPx.x, 0.0)).rgb;
          vec3 mn = min(c, min(min(nN, nS), min(nE, nW))), mx = max(c, max(max(nN, nS), max(nE, nW))); vec3 amp = clamp(min(mn, 2.0 - mx) / max(mx, 1e-4), 0.0, 1.0);
          vec3 w = -sqrt(amp) * uSharp * 0.2; c = clamp((c + (nN + nS + nE + nW) * w) / (1.0 + 4.0 * w), 0.0, 8.0); }
        float dof = smoothstep(0.2, 0.55, abs(vUv.y - uFocus)) * uTilt; c = mix(c, b, dof);
        c += max(b - vec3(uTh), 0.0) * uBloom * 2.2;
        if (uRays > 0.001) { vec2 st = (uSunP - vUv) / 18.0, uv = vUv; float dec = 1.0, acc = 0.0; for (int i = 0; i < 18; i++) { uv += st; vec2 cu = clamp(uv, 0.0, 1.0); vec3 sm = texture2D(tB, cu).rgb; acc += max(dot(sm, vec3(0.33)) - 0.62, 0.0) * dec; dec *= 0.9; } c += uRayC * acc * uRays * 0.2; }
        c *= uExp; c = (c*(2.51*c + 0.03)) / (c*(2.43*c + 0.59) + 0.14); c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);
        float l = dot(c, vec3(0.2126, 0.7152, 0.0722)); c = mix(vec3(l), c, uSat * (1.0 - uDesat)); c *= uTint;
        vec2 d = vUv - 0.5; c *= 1.0 - uVig * dot(d, d) * 1.5;
        c += uFlash;
        c += (fract(sin(dot(vUv * (uTime + 1.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.022;
        float bar = step(vUv.y, uBars) + step(1.0 - uBars, vUv.y); c = mix(c, vec3(0.03, 0.02, 0.02), bar);
        gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
      }` });
}
function resizePost() {
  const v = renderer.getDrawingBufferSize(new THREE.Vector2()), w = v.x, h = v.y;
  POST.rt.setSize(w, h); const sw = Math.max(2, Math.floor(w / 4)), sh = Math.max(2, Math.floor(h / 4));
  POST.a.setSize(sw, sh); POST.b.setSize(sw, sh); POST.down.uniforms.px.value.set(1 / w, 1 / h); POST.sw = sw; POST.sh = sh; POST.comp.uniforms.uPx.value.set(1 / w, 1 / h);
  // sharpen more when the frame is being drawn below the screen's own resolution
  const ratio = w / (innerWidth * (devicePixelRatio || 1)); POST.comp.uniforms.uSharp.value = QUALITY === 'fast' ? 0.3 : clamp(0.45 + (1 - ratio) * 1.2, 0.35, 0.9);
}
function fsq(mat, target) { POST.quad.material = mat; renderer.setRenderTarget(target); renderer.render(POST.scene, POST.cam); }
// god rays: light shafts streaming from where the sun sits on (or just off) the screen, strongest at dawn and dusk and in mist
const _sv = new THREE.Vector3();
function sunRays(u) {
  const base = QUALITY === 'fast' ? 0 : CUR_TOD === TOD.dawn ? 0.55 : CUR_TOD === TOD.dusk ? 0.65 : CUR_TOD === TOD.day ? 0.22 : 0;
  const w = typeof WX !== 'undefined' ? (WX.k === 'mist' ? 1.6 : WXDEF[WX.k].rain ? 0 : 1) : 1;
  _sv.copy(sun.position).sub(sun.target.position).normalize().multiplyScalar(900).add(camera.position).project(camera);
  const behind = _sv.z > 1; u.uSunP.value.set(_sv.x * 0.5 + 0.5, _sv.y * 0.5 + 0.5); u.uRays.value = behind ? 0 : base * w * (1 - clamp((Math.hypot(_sv.x, _sv.y) - 2) / 5, 0, 1));
  u.uRayC.value.set(sun.color.r, sun.color.g * 0.92, sun.color.b * 0.8);
}
function renderFrame() {
  renderer.setRenderTarget(POST.rt); renderer.render(scene, camera);
  POST.down.uniforms.t.value = POST.rt.texture; fsq(POST.down, POST.a);
  for (let i = 0; i < 2; i++) { POST.blur.uniforms.t.value = POST.a.texture; POST.blur.uniforms.d.value.set((1 + i) / POST.sw, 0); fsq(POST.blur, POST.b); POST.blur.uniforms.t.value = POST.b.texture; POST.blur.uniforms.d.value.set(0, (1 + i) / POST.sh); fsq(POST.blur, POST.a); }
  const u = POST.comp.uniforms; u.tS.value = POST.rt.texture; u.tB.value = POST.a.texture; u.uTime.value = U_TIME.value % 10; sunRays(u);
  fsq(POST.comp, null);
}
// ---- sky & lights ----
function initScene() {
  scene = new THREE.Scene(); scene.fog = new THREE.Fog(0xd3e3ea, 180, 1500);
  camera = new THREE.PerspectiveCamera(36, innerWidth / innerHeight, 0.5, 4000);
  hemi = new THREE.HemisphereLight(0xe6efff, 0xb39a6c, 0.66); scene.add(hemi);
  sun = new THREE.DirectionalLight(0xfff0d6, 1); sun.castShadow = true; sun.shadow.bias = -0.0005; sun.shadow.normalBias = 0.03; sun.shadow.camera.near = 5; sun.shadow.camera.far = 260; scene.add(sun); scene.add(sun.target);
  sky = new THREE.Mesh(new THREE.SphereGeometry(2400, 32, 16), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { zen: { value: new THREE.Color() }, hor: { value: new THREE.Color() }, sunDir: { value: new THREE.Vector3() }, sunC: { value: new THREE.Color() } },
    vertexShader: 'varying vec3 vD; void main(){ vD = normalize(position); vec4 p = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_Position = p.xyww; }',
    fragmentShader: `uniform vec3 zen, hor, sunDir, sunC; varying vec3 vD;
      float n(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
      float sn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(n(i), n(i+vec2(1,0)), f.x), mix(n(i+vec2(0,1)), n(i+vec2(1,1)), f.x), f.y); }
      void main(){ float y = max(vD.y, 0.0); vec3 c = mix(hor, zen, pow(y, 0.55)); float s = max(dot(vD, normalize(sunDir)), 0.0); c += sunC * (pow(s, 900.0) * 2.5 + pow(s, 12.0) * 0.35);
        vec2 cp = vD.xz / (vD.y + 0.25) * 2.5; float cl = sn(cp) * 0.5 + sn(cp * 2.1) * 0.3 + sn(cp * 4.3) * 0.2; cl = smoothstep(0.55, 0.85, cl) * smoothstep(0.02, 0.25, y); c = mix(c, mix(hor, vec3(1.0), 0.6) + sunC * 0.15, cl * 0.55);
        gl_FragColor = vec4(c, 1.0); }` }));
  sky.renderOrder = -10; scene.add(sky);
  WORLD = new THREE.Group(); scene.add(WORLD);
}
function setTOD(k) {
  const t = CUR_TOD = TOD[k] || TOD.day; ambSet(TOD[k] ? k : 'day', ambCoast());
  sun.color.setHex(t.sc); sun.intensity = t.si; hemi.color.setHex(t.hs); hemi.groundColor.setHex(t.hg); hemi.intensity = t.hi;
  sky.material.uniforms.zen.value.setHex(t.zen); sky.material.uniforms.hor.value.setHex(t.hor); sky.material.uniforms.sunDir.value.set(...t.sun).normalize(); sky.material.uniforms.sunC.value.setHex(t.sc);
  scene.fog.color.setHex(t.hor); scene.fog.near = 180; scene.fog.far = 1500; POST.comp.uniforms.uExp.value = t.exp; POST.comp.uniforms.uSat.value = t.sat || 1.16; POST.comp.uniforms.uTint.value.set(...t.tint);
  if (waterMat) { waterMat.uniforms.uSun.value.set(...t.sun).normalize(); waterMat.uniforms.uLit.value = t.lit || 1; waterMat.uniforms.uSky.value.setHex(t.hor); }
  U_CLOUD.value = k === 'night' ? 0.0 : k === 'dusk' ? 0.45 : 0.85; updateEnv(); hemi.intensity = t.hi * 0.8;
  TORCH.length = 0; if (t.torch && MAP) { let k = 0; for (const h of MAP.hex) if (['wall', 'gate', 'fort', 'town', 'camp', 'temple'].includes(h.t) && (k++ % 3 === 0)) TORCH.push([h.x + rr(-1, 1), h.y + (h.t === 'wall' || h.t === 'gate' ? 3.4 : 2.2), h.z + rr(-1, 1)]); }
  if (WX.lines && WX.k !== 'clear') wxSet(WX.k);
}
const TORCH = [];
let MAT = {};
function initMaterials() {
  ATL.tex = drawAtlas();
  MAT.fig = figMaterial(); MAT.figDepth = figDepthMaterial();
  MAT.bld = worldPatch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.86, metalness: 0.0, map: ATL.tex, envMapIntensity: 0.22 }), { ao: [0.5, 0.0, 1.6], wet: 2, key: 'bld' });
  MAT.bld.onBeforeCompile = ((prev) => (sh, r) => { prev(sh, r); sh.fragmentShader = sh.fragmentShader.replace('#include <map_fragment>', '#ifdef USE_MAP\n vec4 tx = texture2D(map, vUv);\n #endif').replace('#include <color_fragment>', '#ifdef USE_COLOR\n diffuseColor.rgb *= vColor;\n #endif\n #ifdef USE_MAP\n diffuseColor.rgb = mix(diffuseColor.rgb, tx.rgb, tx.a);\n #endif\n { float st = vn(vWP.xz * 3.1 + vWP.y * 2.3) * 0.5 + vn(vWP.xz * 11.0 - vWP.y * 7.0) * 0.5; diffuseColor.rgb *= mix(0.86, 1.08, st); }'); })(MAT.bld.onBeforeCompile);
  bldSurfPatch(MAT.bld);
  MAT.veg = worldPatch(new THREE.MeshLambertMaterial({ vertexColors: true }), { ao: [0.55, 0.2, 2.6], key: 'veg' });
  { const prev = MAT.veg.onBeforeCompile; MAT.veg.onBeforeCompile = (sh, r) => { prev(sh, r); sh.vertexShader = 'uniform float uTm2;\n' + sh.vertexShader.replace('#include <begin_vertex>', `vec3 transformed = vec3(position); { vec2 o = vec2(instanceMatrix[3][0], instanceMatrix[3][2]); float sway = (sin(uTm2 * 1.3 + o.x * 0.11 + o.y * 0.07) + 0.4 * sin(uTm2 * 3.1 + o.x * 0.4)) * 0.035 * max(0.0, position.y - 0.6); transformed.x += sway; transformed.z += sway * 0.6; }`); sh.uniforms.uTm2 = U_TIME; }; }
  MAT.grass = worldPatch(new THREE.MeshLambertMaterial({ vertexColors: true, side: THREE.DoubleSide }), { key: 'grass' });
  for (const mm of [MAT.grass, MAT.veg]) { const pv = mm.onBeforeCompile; mm.onBeforeCompile = (sh, r) => { pv(sh, r); sh.fragmentShader = sh.fragmentShader.replace('reflectedLight.directDiffuse = ( gl_FrontFacing ) ? vLightFront : vLightBack;', 'reflectedLight.directDiffuse = vLightFront;').replace('reflectedLight.indirectDiffuse += ( gl_FrontFacing ) ? vIndirectFront : vIndirectBack;', 'reflectedLight.indirectDiffuse += vIndirectFront;'); }; }
  { const prev = MAT.grass.onBeforeCompile; MAT.grass.onBeforeCompile = (sh, r) => { prev(sh, r); sh.uniforms.uT = U_TIME; sh.vertexShader = 'uniform float uT;\n' + sh.vertexShader.replace('#include <begin_vertex>', `vec3 transformed = vec3(position); vec2 o = vec2(instanceMatrix[3][0], instanceMatrix[3][2]); float w = sin(uT * 1.6 + o.x * 0.21 + o.y * 0.13) * 0.6 + sin(uT * 2.7 + o.x * 0.5) * 0.25; transformed.x += w * 0.22 * position.y; transformed.z += w * 0.12 * position.y;`); }; }
}
// ---- battlefield ----
let MAP = null, HGT = null, HGX0 = 0, HGZ0 = 0, HGN = 0, HGM = 0, HGS = 0.5, flagTex, flagData, terrMat, waterMat, BOUNDS;
function hexAt(q, r) { if (!MAP) return null; const row = r, col = q + (r - (r & 1)) / 2; if (row < 0 || col < 0 || row >= MAP.rows || col >= MAP.cols) return null; return MAP.hex[row * MAP.cols + col]; }
function hexClamp(q, r) { const row = clamp(r, 0, MAP.rows - 1), col = clamp(q + (r - (r & 1)) / 2, 0, MAP.cols - 1); return MAP.hex[row * MAP.cols + col]; }
const neighbors = h => DIRS.map(([dq, dr]) => hexAt(h.q + dq, h.r + dr)).filter(Boolean);
function hexTargetH(h) { const t = TER[h.t]; let y = t.h + h.jit; if (h.t === 'mount') y += 1.5 * h.jit2; return y; }
function rawH(x, z) {
  const [q, r] = wAx(x, z); let s = 0, ws = 0, mw = 0, hw = 0;
  for (let k = -1; k < 6; k++) {
    const hq = q + (k < 0 ? 0 : DIRS[k][0]), hr = r + (k < 0 ? 0 : DIRS[k][1]); const h = hexClamp(hq, hr);
    const [cx, cz] = axW(hq, hr), d2v = (x - cx) ** 2 + (z - cz) ** 2, w = Math.exp(-d2v / (2 * (0.38 * HW) ** 2));
    s += w * hexTargetH(h); ws += w; if (h.t === 'mount') mw += w; if (h.t === 'hill') hw += w;
  }
  let y = s / ws; mw /= ws; hw /= ws;
  y += mw * (Math.abs(fbm(x * 0.12, z * 0.12, 3)) * 5 + fbm(x * 0.4, z * 0.4, 2) * 1.2) + hw * fbm(x * 0.25, z * 0.25, 2) * 0.9 + fbm(x * 0.6, z * 0.6, 2) * 0.12;
  const fw = farW(x, z); if (fw > 0) y = lerp(y, farH(x, z), fw);
  return y;
}
function H(x, z) {
  if (!HGT) return 0; const fx = clamp((x - HGX0) / HGS, 0, HGN - 1.001), fz = clamp((z - HGZ0) / HGS, 0, HGM - 1.001), ix = Math.floor(fx), iz = Math.floor(fz), tx = fx - ix, tz = fz - iz, i = iz * HGN + ix;
  return lerp(lerp(HGT[i], HGT[i + 1], tx), lerp(HGT[i + HGN], HGT[i + HGN + 1], tx), tz);
}
const GY = (x, z) => Math.max(H(x, z), -0.25);
function clearWorld() { for (const c of [...WORLD.children]) { WORLD.remove(c); if (c.geometry && !c.userData.shared) c.geometry.dispose(); } }
function buildBattlefield() {
  clearWorld(); const M = MAP; ambSet(null, ambCoast());
  for (const h of M.hex) { const [x, z] = axW(h.q, h.r); h.x = x; h.z = z; h.jit = (perlin(x * 0.31, z * 0.31) * 0.35); h.jit2 = perlin(x * 0.17 + 9, z * 0.17); }
  const xs = M.hex.map(h => h.x), zs = M.hex.map(h => h.z), mg = 46;
  BOUNDS = { x0: Math.min(...xs), x1: Math.max(...xs), z0: Math.min(...zs), z1: Math.max(...zs) }; MCX = (BOUNDS.x0 + BOUNDS.x1) / 2; MCZ = (BOUNDS.z0 + BOUNDS.z1) / 2; CLOUDS.length = 0;
  HGX0 = BOUNDS.x0 - mg; HGZ0 = BOUNDS.z0 - mg; HGN = Math.ceil((BOUNDS.x1 - BOUNDS.x0 + 2 * mg) / HGS) + 1; HGM = Math.ceil((BOUNDS.z1 - BOUNDS.z0 + 2 * mg) / HGS) + 1;
  HGT = new Float32Array(HGN * HGM); for (let j = 0; j < HGM; j++) for (let i = 0; i < HGN; i++) HGT[j * HGN + i] = rawH(HGX0 + i * HGS, HGZ0 + j * HGS);
  for (const h of M.hex) h.y = Math.max(GY(h.x, h.z), TER[h.t].water ? -0.25 : 0.05);
  // road segments
  const roadLike = t => t === 'road' || t === 'town' || t === 'gate' || t === 'ford' || t === 'camp' || t === 'fort';
  const segs = []; for (const h of M.hex) if (h.t === 'road' || h.t === 'ford') for (const n of neighbors(h)) if (roadLike(n.t) && (n.i > h.i || !(n.t === 'road' || n.t === 'ford'))) segs.push([h.x, h.z, n.x, n.z]);
  // terrain mesh
  const W = HGS * (HGN - 1), D = HGS * (HGM - 1), sx = Math.ceil(W / (QUALITY === 'ultra' ? 0.5 : QUALITY !== 'fast' ? 0.7 : 1.0)), sz = Math.ceil(D / (QUALITY === 'ultra' ? 0.5 : QUALITY !== 'fast' ? 0.7 : 1.0));
  const g = new THREE.PlaneGeometry(W, D, sx, sz); g.rotateX(-Math.PI / 2); g.translate(HGX0 + W / 2, 0, HGZ0 + D / 2);
  const p = g.attributes.position, n = p.count, col = new Float32Array(n * 3), c = new THREE.Color(), tc = new THREE.Color();
  for (let i = 0; i < n; i++) {
    const x = p.getX(i), z = p.getZ(i), y = H(x, z); p.setY(i, y);
    const [q, r] = wAx(x, z); let ws = 0; c.setRGB(0, 0, 0);
    for (let k = -1; k < 6; k++) { const hq = q + (k < 0 ? 0 : DIRS[k][0]), hr = r + (k < 0 ? 0 : DIRS[k][1]), h = hexClamp(hq, hr); const [cx, cz] = axW(hq, hr), w = Math.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (2 * (0.36 * HW) ** 2)); let tcol = TER[h.t].col; if (h.t === 'road' || h.t === 'ford') tcol = TER.plain.col; tc.setHex(tcol); c.r += tc.r * w; c.g += tc.g * w; c.b += tc.b * w; ws += w; }
    c.multiplyScalar(1 / ws);
    const sl = Math.abs(H(x + 0.6, z) - H(x - 0.6, z)) + Math.abs(H(x, z + 0.6) - H(x, z - 0.6));
    c.lerp(tc.setHex(0x9b8f7c), smooth(0.9, 2.2, sl));
    if (y > 5) c.lerp(tc.setHex(0xd6cdb8), smooth(5, 9, y) * 0.7);
    if (y < 0.55) c.lerp(tc.setHex(y < -0.2 ? 0x6f7a5e : 0xe2cf9e), smooth(0.55, 0.05, y) * 0.8);
    if (y < -0.4) c.lerp(tc.setHex(0x3d6a6a), smooth(-0.4, -3, y));
    let rd = 9; for (const s of segs) { if (Math.abs(x - s[0]) > 6 && Math.abs(x - s[2]) > 6) continue; const vx = s[2] - s[0], vz = s[3] - s[1], L = vx * vx + vz * vz, t = clamp(((x - s[0]) * vx + (z - s[1]) * vz) / L, 0, 1); rd = Math.min(rd, Math.hypot(x - s[0] - vx * t, z - s[1] - vz * t)); }
    if (rd < 1.3) c.lerp(tc.setHex(0xc4a479), (1 - smooth(0.55, 1.25, rd + perlin(x * 0.8, z * 0.8) * 0.25)) * 0.85);
    const gr = 0.9 + 0.2 * (perlin(x * 0.55, z * 0.55) * 0.5 + 0.5) + 0.08 * perlin(x * 2.1, z * 2.1);
    col[i * 3] = c.r * gr; col[i * 3 + 1] = c.g * gr; col[i * 3 + 2] = c.b * gr;
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.computeVertexNormals();
  flagData = new Uint8Array(M.cols * M.rows * 4); flagTex = new THREE.DataTexture(flagData, M.cols, M.rows, THREE.RGBAFormat); flagTex.needsUpdate = true;
  terrMat = makeTerrMat(M); if (ENV) terrMat.envMap = ENV;
  const tm = new THREE.Mesh(g, terrMat); tm.receiveShadow = true; WORLD.add(tm);
  buildWater(); buildVegetation(); buildStructures(); buildBackdrop(); initMarks();
  for (const h of M.hex) { const i = (h.row * M.cols + h.col) * 4; flagData[i + 1] = h.edge ? 0 : 255; } flagTex.needsUpdate = true;
  cullRegister();
}
function buildWater() {
  const HN = 128, hd = new Uint8Array(HN * HN * 4), W = HGS * (HGN - 1), D = HGS * (HGM - 1);
  for (let j = 0; j < HN; j++) for (let i = 0; i < HN; i++) { const y = H(HGX0 + (i + 0.5) * W / HN, HGZ0 + (j + 0.5) * D / HN); hd[(j * HN + i) * 4] = clamp((y - (geoOf().seaY || 0) + 6) / 8, 0, 1) * 255; }
  const ht = new THREE.DataTexture(hd, HN, HN, THREE.RGBAFormat); ht.magFilter = ht.minFilter = THREE.LinearFilter; ht.needsUpdate = true;
  waterMat = new THREE.ShaderMaterial({
    uniforms: THREE.UniformsUtils.merge([THREE.UniformsLib.fog, { uSun: { value: new THREE.Vector3(...CUR_TOD.sun).normalize() }, uBox: { value: new THREE.Vector4(HGX0, HGZ0, W, D) }, uSky: { value: new THREE.Color(CUR_TOD.hor) }, uLit: { value: CUR_TOD.lit || 1 } }]),
    vertexShader: `uniform float uT; varying vec3 vW; varying vec3 vN;
      #include <fog_pars_vertex>
      void main(){ vec3 p = position; vec4 wp0 = modelMatrix * vec4(p, 1.0);
        float a = 0.07*sin(wp0.x*0.33+uT*1.1) + 0.05*sin(wp0.z*0.41-uT*0.9) + 0.03*sin((wp0.x+wp0.z)*0.77+uT*1.9);
        float dx = 0.0231*cos(wp0.x*0.33+uT*1.1) + 0.0231*cos((wp0.x+wp0.z)*0.77+uT*1.9), dz = 0.0205*cos(wp0.z*0.41-uT*0.9) + 0.0231*cos((wp0.x+wp0.z)*0.77+uT*1.9);
        p.y += a; vN = normalize(vec3(-dx, 1.0, -dz)); vec4 wp = modelMatrix * vec4(p, 1.0); vW = wp.xyz; vec4 mvPosition = viewMatrix * wp; gl_Position = projectionMatrix * mvPosition;
        #include <fog_vertex>
      }`,
    fragmentShader: `uniform float uT; uniform sampler2D uH; uniform vec3 uSun; uniform vec4 uBox; uniform vec3 uSky; uniform float uLit; varying vec3 vW; varying vec3 vN;
      #include <fog_pars_fragment>
      float wh(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); } float wn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(wh(i), wh(i+vec2(1,0)), f.x), mix(wh(i+vec2(0,1)), wh(i+vec2(1,1)), f.x), f.y); }
      void main(){ vec2 huv = (vW.xz - uBox.xy) / uBox.zw; float th = -6.0; if (huv.x > 0.0 && huv.y > 0.0 && huv.x < 1.0 && huv.y < 1.0) th = texture2D(uH, huv).r * 8.0 - 6.0; else th = -4.0 - 3.0 * smoothstep(0.0, 0.5, max(max(-huv.x, huv.x - 1.0), max(-huv.y, huv.y - 1.0)));
        float depth = max(0.0, -th); vec3 col = mix(vec3(0.42,0.82,0.76), vec3(0.1,0.52,0.68), smoothstep(0.0, 1.6, depth)); col = mix(col, vec3(0.04,0.28,0.5), smoothstep(1.6, 5.0, depth)); col *= uLit;
        vec3 V = normalize(cameraPosition - vW), N = normalize(vN + vec3(0.05*sin(vW.x*2.3+uT*2.1), 0.0, 0.05*cos(vW.z*2.1-uT*1.7)));
        float spec = pow(max(dot(N, normalize(V + uSun)), 0.0), 140.0) * 1.4, fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
        col = mix(col, uSky, fres * 0.45) + spec * uLit;
        float nz = wn(vW.xz * 1.7 + vec2(uT * 0.21, -uT * 0.17)) * 0.6 + wn(vW.xz * 4.3 - vec2(uT * 0.4, uT * 0.33)) * 0.4;
        float cau = pow(abs(sin(vW.x * 2.1 + wn(vW.xz * 0.9 + uT * 0.3) * 4.0 + uT * 1.2) * sin(vW.z * 2.3 - wn(vW.xz * 0.8 - uT * 0.25) * 4.0 + uT)), 6.0);
        col += vec3(0.9, 1.0, 0.95) * cau * 0.18 * (1.0 - smoothstep(0.2, 2.2, depth)) * uLit;
        float shore = 1.0 - smoothstep(0.0, 0.42, depth + 0.12*sin(uT*1.8 + vW.x*0.7 + vW.z*0.5));
        float band = smoothstep(0.82, 0.97, fract(depth * 0.9 - uT * 0.16 + nz * 0.25)) * (1.0 - smoothstep(0.4, 2.0, depth)) * smoothstep(0.05, 0.3, depth);
        float foam = clamp(shore * smoothstep(0.25, 0.65, nz + shore * 0.5) + band * smoothstep(0.35, 0.7, nz) * 0.8, 0.0, 1.0);
        float crest = smoothstep(0.72, 0.9, nz) * 0.18 * smoothstep(2.5, 8.0, depth);
        col = mix(col, vec3(0.97,0.96,0.92) * uLit, max(foam * 0.85, crest));
        // the visible edge follows the smooth depth map, not the jagged line where the water plane cuts the ground mesh
        float edge = smoothstep(0.03, 0.2, depth + 0.04*sin(uT*1.8 + vW.x*0.7 + vW.z*0.5));
        gl_FragColor = vec4(col, max(mix(0.5, 0.94, smoothstep(0.0, 2.2, depth)), foam * 0.9) * edge);
        #include <fog_fragment>
      }`, transparent: true, fog: true });
  waterMat.uniforms.uH = { value: ht }; waterMat.uniforms.uT = U_TIME;
  const wg = new THREE.PlaneGeometry(3000, 3000, 200, 200); wg.rotateX(-Math.PI / 2);
  const w = new THREE.Mesh(wg, waterMat); w.position.set((BOUNDS.x0 + BOUNDS.x1) / 2, geoOf().seaY || 0, (BOUNDS.z0 + BOUNDS.z1) / 2); w.renderOrder = 2; WORLD.add(w);
}
let TREEG, VEG = {};
function vegGeo() {
  if (TREEG) return; const tr = parts => merge(parts);
  TREEG = [stonePine(), cypress(), olive(), holmOak()];
  VEG.rock = limestone(); VEG.bush = lentisk(); VEG.palm = dwarfPalm(); VEG.reed = reeds();
  VEG.wheat = wheatTuft();
  const blade = (x, z, ry, h, c0, c1) => { const g = new THREE.BufferGeometry(), w = 0.07, ca = new THREE.Color(c0), cb = new THREE.Color(c1); const v = [-w, 0, 0, w, 0, 0, 0, h, 0]; const cs = Math.cos(ry), sn = Math.sin(ry); const pos = []; for (let i = 0; i < 3; i++) { const px = v[i * 3], py = v[i * 3 + 1]; pos.push(x + px * cs, py, z + px * sn); } g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute([0, 1, 0, 0, 1, 0, 0, 1, 0], 3)); g.setAttribute('color', new THREE.Float32BufferAttribute([ca.r, ca.g, ca.b, ca.r, ca.g, ca.b, cb.r, cb.g, cb.b], 3)); for (const nm of ['aPart', 'aMat']) g.setAttribute(nm, new THREE.Float32BufferAttribute([0, 0, 0], 1)); g.setAttribute('aPivot', new THREE.Float32BufferAttribute([0, 0, 0, 0, 0, 0, 0, 0, 0], 3)); return g; };
  const bl = []; for (let i = 0; i < 7; i++) bl.push(blade(rr(-0.35, 0.35), rr(-0.35, 0.35), rr(0, TAU), rr(0.25, 0.5), 0xb3a468, i % 2 ? 0xd9c886 : 0xc4bd7a));
  VEG.grass = merge(bl);
}
function buildVegetation() {
  vegGeo(); const M = MAP, R = mulberry32(M.seed || 5), rv = (a, b) => a + (b - a) * R();
  const T = [[], [], [], []], rock = [], bush = [], wheat = [], grass = [], palm = [], reed = [];
  const gk = QUALITY === 'ultra' ? 1.45 : QUALITY !== 'fast' ? 1 : 0.45;
  const pt = h => { const a = rv(0, TAU), d = rv(0.42, 0.95) * HR * 0.86; return [h.x + Math.cos(a) * d, h.z + Math.sin(a) * d]; };
  const all = [...M.hex];
  // scenery ring outside the map
  for (let x = HGX0 + 4; x < HGX0 + HGS * HGN - 4; x += 3.1) for (let z = HGZ0 + 4; z < HGZ0 + HGS * HGM - 4; z += 3.1) {
    if (x > BOUNDS.x0 - 3 && x < BOUNDS.x1 + 3 && z > BOUNDS.z0 - 3 && z < BOUNDS.z1 + 3) continue;
    const px = x + rv(-1.2, 1.2), pz = z + rv(-1.2, 1.2), y = H(px, pz); if (y < 0.6) continue;
    const [q, r] = wAx(px, pz), h = hexClamp(q, r);
    if (h.t === 'forest' || R() < 0.12 + 0.2 * (perlin(px * 0.05, pz * 0.05) + 0.5)) T[y > 4 ? (R() < 0.5 ? 1 : 0) : Math.floor(R() * 4)].push([px, y, pz, rv(0.8, 1.2), rv(0, TAU)]);
    else if (h.t === 'mount' || h.t === 'hill') { if (R() < 0.3) rock.push([px, y, pz, rv(0.6, 1.6)]); }
    else if (R() < 0.15) bush.push([px, y, pz, rv(0.6, 1.1)]);
  }
  for (const h of all) {
    const t = h.t;
    if (t === 'forest') { const n = 6 + Math.floor(R() * 3); for (let i = 0; i < n; i++) { const [x, z] = pt(h); const sp = h.y > 3 ? (R() < 0.5 ? 1 : 0) : Math.floor(R() * 4); T[sp].push([x, H(x, z), z, rv(0.75, 1.15), rv(0, TAU)]); } }
    if (t === 'hill' || t === 'mount') { const n = t === 'mount' ? 5 : 2; for (let i = 0; i < n; i++) { const [x, z] = pt(h); rock.push([x, H(x, z), z, rv(0.5, t === 'mount' ? 2.2 : 1.1)]); } if (t === 'mount' && R() < 0.6) { const [x, z] = pt(h); T[1].push([x, H(x, z), z, rv(0.7, 1)]); } }
    if (t === 'farm') for (let i = 0; i < 44; i++) { const x = h.x + rv(-2.0, 2.0), z = h.z + rv(-1.8, 1.8); wheat.push([x, H(x, z), z, rv(0.8, 1.2)]); }
    if ((t === 'plain' || t === 'meadow' || t === 'hill' || t === 'road') && R() < 0.55) { const [x, z] = pt(h); bush.push([x, H(x, z), z, rv(0.5, 0.9)]); }
    if ((t === 'sand' || t === 'plain' && h.y < 0.9) && R() < 0.5) { const [x, z] = pt(h); palm.push([x, H(x, z), z, rv(0.8, 1.25)]); }
    if (t === 'marsh' || (t === 'river' || t === 'ford') && R() < 0.8) { const n = t === 'marsh' ? 4 : 2; for (let i = 0; i < n; i++) { const [x, z] = pt(h); const y = H(x, z); if (y > -0.4) reed.push([x, y, z, rv(0.7, 1.2)]); } }
    if ((t === 'plain' || t === 'meadow') && R() < 0.12) { const [x, z] = pt(h); T[2].push([x, H(x, z), z, rv(0.7, 1.0), rv(0, TAU)]); }
    const gd = (TER[t].grass || (t === 'marsh' ? 1 : t === 'road' ? 0.3 : 0)) * gk; for (let i = 0; i < 16 * gd; i++) { const x = h.x + rv(-2.3, 2.3), z = h.z + rv(-2.3, 2.3), y = H(x, z); if (y > 0.35) grass.push([x, y, z, rv(0.55, 1.0)]); }
  }
  const Mx = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), v = new THREE.Vector3(), up = new THREE.Vector3(0, 1, 0), c = new THREE.Color();
  const mk = (geo, list, shadow, mat, tintFn) => { if (!list.length) return; const im = new THREE.InstancedMesh(geo, mat || MAT.veg, list.length); list.forEach((b, i) => { q.setFromAxisAngle(up, b[4] ?? rv(0, TAU)); Mx.compose(v.set(b[0], b[1] - 0.12, b[2]), q, s.set(b[3], b[3] * rv(0.85, 1.15), b[3])); im.setMatrixAt(i, Mx); const k = rv(0.82, 1.1); im.setColorAt(i, tintFn ? tintFn(c, k) : c.setRGB(k, k * rv(0.95, 1.05), k * rv(0.9, 1))); }); im.castShadow = shadow; im.receiveShadow = !shadow; im.frustumCulled = false; im.userData.cull = true; WORLD.add(im); return im; };
  T.forEach((l, i) => mk(TREEG[i], l, true)); mk(VEG.rock, rock, true); mk(VEG.bush, bush, false); mk(VEG.wheat, wheat, false); mk(VEG.grass, grass, false, MAT.grass); mk(VEG.palm, palm, true); mk(VEG.reed, reed, false);
  buildScatter(mk, R, rv, pt);
}
// ---- structures ----
function buildStructures() {
  for (const h of MAP.hex) { if (h.mesh) h.mesh = null; makeStruct(h); }
}
function makeStruct(h) {
  if (h.mesh) { WORLD.remove(h.mesh); h.mesh.geometry.dispose(); h.mesh = null; }
  if (h.t === 'gate' && h.gate && h.gate.hp <= 0) { h.t = 'ruin'; }
  const p = structParts(h); if (!p) return;
  let geo;
  if (h.big) { const bp = bparts(h.big, 0); geo = merge([...bp.b, ...bp.t.map(g => tint(g, FAC[h.own] ? FAC[h.own].col : 0xaaaaaa))]); }
  else geo = hgeo(h.t, h.own || 'neu', p);
  const m = new THREE.Mesh(geo, MAT.bld); m.position.set(h.x, h.y - 0.05, h.z); if (h.big) { m.scale.setScalar(h.bigS || 0.42); m.position.z -= 0.6; } m.rotation.y = h.rot || 0; m.castShadow = true; m.receiveShadow = true; WORLD.add(m); h.mesh = m;
  if (h.t === 'gate' && h.gate && h.gate.hp > 0) { const d = new THREE.Mesh(gateGeo(h), MAT.bld); d.castShadow = true; m.add(d); }
}
function setFlag(h, ch, v) { if (!h) return; flagData[(h.row * MAP.cols + h.col) * 4 + ch] = v; }
function clearFlags(ch) { for (let i = 0; i < MAP.cols * MAP.rows; i++) flagData[i * 4 + ch] = 0; }
