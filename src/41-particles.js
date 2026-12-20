// ===== particles (from the RTS slice) =====
const PS = {};
class PSys {
  constructor(add) {
    const N = this.N = 1400; this.i = 0; const g = new THREE.BufferGeometry();
    this.pos = new Float32Array(N * 3); this.col = new Float32Array(N * 3); this.size = new Float32Array(N); this.alpha = new Float32Array(N);
    this.vel = new Float32Array(N * 3); this.life = new Float32Array(N); this.max = new Float32Array(N); this.s0 = new Float32Array(N); this.s1 = new Float32Array(N); this.a0 = new Float32Array(N); this.grav = new Float32Array(N);
    g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3)); g.setAttribute('color', new THREE.BufferAttribute(this.col, 3)); g.setAttribute('aSize', new THREE.BufferAttribute(this.size, 1)); g.setAttribute('aAlpha', new THREE.BufferAttribute(this.alpha, 1));
    this.mat = new THREE.ShaderMaterial({ uniforms: { uScale: { value: 400 } }, transparent: true, depthWrite: false, blending: add ? THREE.AdditiveBlending : THREE.NormalBlending, vertexColors: true,
      vertexShader: 'uniform float uScale; attribute float aSize; attribute float aAlpha; varying vec3 vC; varying float vA; void main(){ vec4 mv = modelViewMatrix * vec4(position,1.0); gl_PointSize = aSize * projectionMatrix[1][1] * uScale / max(0.1, -mv.z); gl_Position = projectionMatrix * mv; vC = color; vA = aAlpha * smoothstep(1.5, 7.0, -mv.z); }',
      fragmentShader: 'varying vec3 vC; varying float vA; void main(){ vec2 c = gl_PointCoord - 0.5; float d = length(c); if (d > 0.5) discard; gl_FragColor = vec4(vC, vA * smoothstep(0.5, 0.1, d)); }' });
    this.pts = new THREE.Points(g, this.mat); this.pts.frustumCulled = false; this.pts.renderOrder = 5; scene.add(this.pts); this.g = g;
  }
  emit(x, y, z, vx, vy, vz, life, s0, s1, hex, a0, grav = 0) {
    const i = this.i; this.i = (i + 1) % this.N; _col2.setHex(hex);
    this.pos[i * 3] = x; this.pos[i * 3 + 1] = y; this.pos[i * 3 + 2] = z; this.vel[i * 3] = vx; this.vel[i * 3 + 1] = vy; this.vel[i * 3 + 2] = vz;
    this.col[i * 3] = _col2.r; this.col[i * 3 + 1] = _col2.g; this.col[i * 3 + 2] = _col2.b; this.life[i] = life; this.max[i] = life; this.s0[i] = s0; this.s1[i] = s1; this.a0[i] = a0; this.grav[i] = grav;
  }
  update(dt) {
    for (let i = 0; i < this.N; i++) {
      if (this.life[i] <= 0) { this.alpha[i] = 0; this.size[i] = 0; continue; }
      this.life[i] -= dt; const k = 1 - Math.max(0, this.life[i]) / this.max[i];
      this.vel[i * 3 + 1] -= this.grav[i] * dt; this.pos[i * 3] += this.vel[i * 3] * dt; this.pos[i * 3 + 1] += this.vel[i * 3 + 1] * dt; this.pos[i * 3 + 2] += this.vel[i * 3 + 2] * dt;
      this.vel[i * 3] *= 0.985; this.vel[i * 3 + 2] *= 0.985;
      this.size[i] = lerp(this.s0[i], this.s1[i], k); this.alpha[i] = this.a0[i] * (k < 0.15 ? k / 0.15 : 1 - (k - 0.15) / 0.85);
    }
    for (const a of ['position', 'color', 'aSize', 'aAlpha']) this.g.attributes[a].needsUpdate = true;
  }
}
function fxBurst(x, y, z, n, hex, kind, spread = 0.5) {
  if (!PS.n) return;
  for (let i = 0; i < n; i++) {
    const a = Math.random() * TAU, r = Math.random() * spread;
    if (kind === 'dust') PS.n.emit(x + Math.cos(a) * r, y, z + Math.sin(a) * r, Math.cos(a) * rr(0.5, 2), rr(0.4, 1.4), Math.sin(a) * rr(0.5, 2), rr(0.8, 1.6), rr(0.7, 1.2), rr(1.8, 2.8), hex, 0.38);
    else if (kind === 'step') PS.n.emit(x + Math.cos(a) * r, y, z + Math.sin(a) * r, Math.cos(a) * rr(0.3, 1.2), rr(0.3, 0.9), Math.sin(a) * rr(0.3, 1.2), rr(0.6, 1.1), rr(0.5, 0.8), rr(1.1, 1.8), hex, 0.22);
    else if (kind === 'smoke') PS.n.emit(x, y, z, rr(-0.3, 0.6), rr(1.2, 2.2), rr(-0.3, 0.3), rr(2.5, 4), rr(1.0, 1.6), rr(3.5, 5.5), hex, 0.42);
    else if (kind === 'fire') PS.a.emit(x + rr(-0.4, 0.4), y, z + rr(-0.4, 0.4), rr(-0.2, 0.2), rr(1.8, 3), rr(-0.2, 0.2), rr(0.4, 0.8), rr(1.2, 1.8), 0.3, hex, 0.8);
    else if (kind === 'torch') PS.a.emit(x + rr(-0.08, 0.08), y, z + rr(-0.08, 0.08), rr(-0.1, 0.1), rr(0.8, 1.4), rr(-0.1, 0.1), rr(0.55, 0.9), rr(0.7, 1.1), 0.3, hex, 1);
    else if (kind === 'spark') PS.a.emit(x, y, z, Math.cos(a) * rr(2, 5), rr(1, 4), Math.sin(a) * rr(2, 5), rr(0.2, 0.4), 0.35, 0.1, hex, 1, 9);
    else if (kind === 'splash') PS.a.emit(x, y, z, rr(-0.4, 0.4), rr(1.0, 1.8), rr(-0.4, 0.4), rr(0.16, 0.24), 0.28, 0.06, hex, 0.55, 9);
    else if (kind === 'gold') PS.a.emit(x + Math.cos(a) * r, y, z + Math.sin(a) * r, 0, rr(1.5, 3), 0, rr(0.6, 1.2), 0.5, 0.15, hex, 0.9);
  }
}

// ===== battlefield marks: spent arrows and javelins stay in the earth, ground darkens where men fell =====
const MARKS = { a: null, an: 0, d: null, dn: 0 };
const _mk = new THREE.Object3D(), _mc = new THREE.Color(), _fy = new THREE.Vector3(0, 1, 0);
function initMarks() {
  const g = merge([P(cyl(0.009, 0.009, 4), 0x8a6a45, [0, 0, -0.4], [Math.PI / 2, 0, 0], [1, 0.8, 1]), P(GEO.box, 0xe6dcc6, [0, 0, -0.73], [0, 0, 0], [0.004, 0.06, 0.12]), P(GEO.box, 0xe6dcc6, [0, 0, -0.73], [0, 0, 0], [0.06, 0.004, 0.12]), P(GEO.cone, 0x555048, [0, 0, 0.01], [Math.PI / 2, 0, 0], [0.012, 0.05, 0.012])]);
  MARKS.a = new THREE.InstancedMesh(g, MAT.bld, 420); for (let i = 0; i < 420; i++) MARKS.a.setColorAt(i, _mc.set(0xffffff)); MARKS.a.count = 0; MARKS.a.frustumCulled = false; MARKS.an = 0; WORLD.add(MARKS.a);
  const dg = new THREE.CircleGeometry(0.5, 16); dg.rotateX(-Math.PI / 2);
  const dm = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.55, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3, fog: true });
  dm.onBeforeCompile = sh => { sh.vertexShader = 'varying vec2 vDu;\n' + sh.vertexShader.replace('#include <uv_vertex>', '#include <uv_vertex>\n vDu = position.xz * 2.0;'); sh.fragmentShader = 'varying vec2 vDu;\n' + sh.fragmentShader.replace('#include <alphamap_fragment>', '#include <alphamap_fragment>\n { float r = length(vDu); float n = sin(atan(vDu.y, vDu.x) * 5.0 + r * 7.0) * 0.12 + sin(atan(vDu.y, vDu.x) * 11.0) * 0.06; diffuseColor.a *= smoothstep(1.0, 0.55, r + n) * (0.7 + 0.3 * smoothstep(0.9, 0.2, r)); }'); };
  MARKS.d = new THREE.InstancedMesh(dg, dm, 300); MARKS.d.count = 0; MARKS.d.frustumCulled = false; MARKS.dn = 0; MARKS.d.renderOrder = 1; WORLD.add(MARKS.d);
  MARKS.d.setColorAt(0, _mc.set(0)); MARKS.d.instanceColor.needsUpdate = true;
}
function stickMissile(kind, x, z, dx, dy, dz) {
  if (!MARKS.a) return; const i = MARKS.an++ % 420; const y = GY(x, z);
  _mk.position.set(x, y + 0.02, z); _v3.set(dx, Math.min(dy, -0.35), dz).normalize(); _mk.quaternion.setFromUnitVectors(_fz, _v3);
  const s = kind === 'jav' ? 2.1 : 1; _mk.scale.set(s, s, s * (0.75 + Math.random() * 0.25)); _mk.updateMatrix(); MARKS.a.setMatrixAt(i, _mk.matrix);
  MARKS.a.count = Math.min(420, MARKS.an); MARKS.a.instanceMatrix.needsUpdate = true;
}
function groundMark(x, z, r, hex) {
  if (!MARKS.d) return; const i = MARKS.dn++ % 300;
  _mk.position.set(x, GY(x, z) + 0.03, z); _mk.quaternion.setFromAxisAngle(_fy, Math.random() * TAU); _mk.scale.set(r * 2 * rr(0.8, 1.2), 1, r * 2 * rr(0.8, 1.2)); _mk.updateMatrix();
  MARKS.d.setMatrixAt(i, _mk.matrix); MARKS.d.setColorAt(i, _mc.setHex(hex)); MARKS.d.count = Math.min(300, MARKS.dn); MARKS.d.instanceMatrix.needsUpdate = true; MARKS.d.instanceColor.needsUpdate = true;
}
