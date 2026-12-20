// ===== the wider world: real geography beyond the battlefield, terrain shading, far flora, clouds =====
// Map offsets are in world units (a hex is about 4.5 units, roughly 50 m). North is -z, west is -x.
const GEOS = {
  // Capo Boeo: the Macedonians beach south of Lilybaeum. The Egadi islands lie off the west coast, Eryx stands alone to the north-east.
  beach: { land: 1.0, hills: 4, sea: [{ nx: 0, nz: 1, d: 30 }, { nx: -1, nz: 0.35, d: 170 }],
    f: [{ t: 'mount', x: 520, z: -640, r: 150, h: 70, name: 'Eryx', temple: 1 }, { t: 'island', x: -420, z: -60, r: 70, h: 7, name: 'Favignana' }, { t: 'island', x: -470, z: -300, r: 34, h: 16 }, { t: 'island', x: -760, z: -150, r: 48, h: 40 },
      { t: 'town', x: -130, z: -250, r: 34, name: 'Lilybaeum', walls: 1 }, { t: 'lagoon', x: -150, z: -560, r: 120 }, { t: 'island', x: -150, z: -560, r: 14, h: 1.5, ruins: 1 }] },
  // the summit of Eryx: the plateau falls away 500 metres to the plain; Drepana's sickle-shaped spit below to the west
  eryx: { land: 0, drop: 46, seaY: -44, hills: 3,
    f: [{ t: 'spit', x: -420, z: -160, r: 120, name: 'Drepana' }, { t: 'island', x: -820, z: 60, r: 70, h: -36 }, { t: 'island', x: -900, z: -260, r: 40, h: -30 }, { t: 'island', x: -1150, z: -60, r: 52, h: -10 }], clouds: 1 },
  // the Halycus (modern Platani) in the gypsum hills of the interior; the river mouth and the white cliffs of Capo Bianco to the south-west
  halycus: { land: 1.6, hills: 9, chalk: 1, river: { zrow: 5.5, w: 9 }, sea: [{ nx: -0.6, nz: 0.8, d: 520 }],
    f: [{ t: 'cliff', x: -380, z: 420, r: 160, h: 10 }, { t: 'town', x: -300, z: 360, r: 22, name: 'Heraclea Minoa' }, { t: 'mount', x: 420, z: -360, r: 180, h: 32 }, { t: 'mount', x: -60, z: -520, r: 200, h: 26 }] },
  // Lilybaeum: the city on its cape, sea to the west and south, the Stagnone lagoon and ruined Motya to the north, Eryx on the horizon
  lily: { land: 1.0, hills: 3, sea: [{ nx: -1, nz: 0, d: 0 }, { nx: 0.2, nz: 1, d: 60 }],
    f: [{ t: 'mount', x: 640, z: -560, r: 150, h: 72, name: 'Eryx', temple: 1 }, { t: 'lagoon', x: 40, z: -330, r: 150 }, { t: 'island', x: 20, z: -330, r: 16, h: 1.5, ruins: 1 }, { t: 'island', x: -60, z: -300, r: 50, h: 1.2 },
      { t: 'island', x: -300, z: 60, r: 70, h: 7 }, { t: 'island', x: -360, z: -200, r: 34, h: 16 }, { t: 'island', x: -680, z: -80, r: 48, h: 40 }, { t: 'camp', x: 120, z: 40, r: 40 }] },
  // Cape Hermaeum (Cape Bon): the army beaches on the south shore of the peninsula; the island of Zembra offshore, the hills of the cape behind
  hermaeum: { land: 1.0, hills: 6, sea: [{ nx: 0, nz: 1, d: 30 }, { nx: 1, nz: 0.3, d: 260 }],
    f: [{ t: 'mount', x: -380, z: -560, r: 170, h: 46 }, { t: 'mount', x: 260, z: -620, r: 140, h: 34 }, { t: 'island', x: 420, z: 420, r: 60, h: 30, name: 'Zembra' }, { t: 'island', x: 560, z: 330, r: 22, h: 9 }, { t: 'camp', x: 80, z: 60, r: 40 }] },
  // White Tunis: the plain south of the lake of Tunis; the town on its rise, the twin peaks of Bou Kornine across the water, Carthage beyond
  tunis: { land: 1.2, hills: 5, sea: [{ nx: 0.7, nz: -0.7, d: 60 }],
    f: [{ t: 'town', x: -300, z: -260, r: 36, name: 'Tunis', walls: 1 }, { t: 'lagoon', x: 260, z: -260, r: 190 }, { t: 'mount', x: 520, z: 60, r: 130, h: 52, name: 'Bou Kornine' }, { t: 'mount', x: 600, z: 10, r: 90, h: 44 }, { t: 'town', x: 420, z: -620, r: 60, name: 'Carthage', walls: 1 }] },
  // Carthage: the isthmus wall to the west, the city and the Byrsa, the harbours and the sea to the east, the lake of Tunis to the south
  carthage: { land: 1.0, hills: 3, sea: [{ nx: 1, nz: 0, d: 0 }, { nx: 0, nz: 1, d: 30 }],
    f: [{ t: 'mount', x: 560, z: 420, r: 130, h: 50, name: 'Bou Kornine' }, { t: 'lagoon', x: -160, z: 300, r: 150 }, { t: 'town', x: -420, z: -200, r: 30, name: 'Tunis', walls: 1 }, { t: 'camp', x: -120, z: 0, r: 46 }] },
  war: { land: 1.2, hills: 7, sea: [{ nx: 0, nz: 1, d: 210 }, { nx: 0, nz: -1, d: 210 }, { nx: 1, nz: 0, d: 260 }, { nx: -1, nz: 0, d: 260 }], f: [{ t: 'island', x: -520, z: 300, r: 60, h: 18 }, { t: 'mount', x: 300, z: -330, r: 120, h: 40 }] },
  title: { land: 1.0, hills: 5, sea: [{ nx: 0, nz: 1, d: 20 }], f: [{ t: 'mount', x: 300, z: -520, r: 160, h: 70, temple: 1 }, { t: 'island', x: -380, z: 120, r: 60, h: 9 }, { t: 'island', x: -620, z: -40, r: 50, h: 36 }] },
};
let MCX = 0, MCZ = 0;
function geoOf() { return (MAP && MAP.geo && GEOS[MAP.geo]) || GEOS.war; }
function farH(x, z) {
  const G = geoOf(), dx = x - MCX, dz = z - MCZ;
  let h = (G.land ?? 1) + fbm(x * 0.0045 + 3.1, z * 0.0045 - 1.7, 4) * (G.hills ?? 5) + Math.max(0, fbm(x * 0.011, z * 0.011, 3)) * (G.hills ?? 5) * 0.6;
  if (G.drop) { const e = Math.max(Math.abs(dx) - 52, Math.abs(dz) - 34, 0); h -= G.drop * smooth(0, 230, e + fbm(x * 0.01, z * 0.01, 3) * 40) + Math.max(0, e - 230) * 0.02; h += fbm(x * 0.03, z * 0.03, 3) * 3 * smooth(0, 80, e); }
  if (G.river) { const rz = (MAP.rows ? (G.river.zrow * 1.5 * HR) + (BOUNDS ? BOUNDS.z0 : 0) : 0), mz = rz + Math.sin(x * 0.012) * 24 + fbm(x * 0.01, 3.3, 2) * 30, d = Math.abs(z - mz); h = Math.min(h, lerp(-1.4, h, smooth(G.river.w * 0.5, G.river.w * 1.8, d))); }
  for (const s of G.sea || []) { const sd = dx * s.nx + dz * s.nz - s.d + fbm(x * 0.008, z * 0.008, 3) * 46; if (sd > 0) h = lerp(h, -9 - sd * 0.01, smooth(0, 60, sd)); }
  for (const f of G.f || []) {
    const fx = MCX + f.x, fz = MCZ + f.z, r = Math.hypot(x - fx, z - fz);
    if (f.t === 'mount') { const k = Math.exp(-((r / f.r) ** 2) * 1.8), ridge = 1 - Math.abs(fbm(x * 0.02, z * 0.02, 4)); h = Math.max(h, f.h * k * (0.82 + 0.3 * ridge) + (G.seaY || 0) * 0); }
    else if (f.t === 'island') { const k = smooth(f.r, f.r * 0.45, r + fbm(x * 0.03, z * 0.03, 3) * f.r * 0.35); if (k > 0) h = Math.max(h, lerp(-6 + (G.seaY || 0), (G.seaY || 0) + Math.abs(f.h) * (0.4 + 0.6 * k) * (1 + 0.3 * fbm(x * 0.05, z * 0.05, 2)), k)); }
    else if (f.t === 'lagoon') { const k = smooth(f.r, f.r * 0.6, r); if (k > 0) h = Math.min(h, lerp(h, -0.7, k)); }
    else if (f.t === 'spit') { const a = Math.atan2(z - fz, x - fx), on = Math.abs(r - f.r) < 14 + fbm(x * 0.05, z * 0.05, 2) * 6 && a > -0.6 && a < 2.4; h = on ? Math.max(h, (G.seaY || 0) + 1.5) : h; if (r < f.r * 0.95 && a > -0.6 && a < 2.4) h = Math.min(h, (G.seaY || 0) - 1.5); }
    else if (f.t === 'cliff') { const k = smooth(f.r, f.r * 0.7, r); if (k > 0) h = Math.max(h, f.h * k + 0.5); }
    else if (f.t === 'town' || f.t === 'camp') { const k = smooth(f.r * 1.4, f.r * 0.8, r); if (k > 0) h = lerp(h, Math.max(1.2, (G.seaY || 0) + 1.2), k * 0.85); }
  }
  return h;
}
// blend weight from the battlefield's own heights to the wider world (0 on the hexes, 1 at the edge of the detailed mesh)
function farW(x, z) { if (!BOUNDS) return 0; const e = Math.max(BOUNDS.x0 - x, x - BOUNDS.x1, BOUNDS.z0 - z, z - BOUNDS.z1); return smooth(6, 40, e); }
// ---- terrain material: physically lit, procedural micro-detail, per-hex surface types, tactical overlay ----
const TTYPE = Object.keys(TER);
function makeTerrMat(M) {
  const td = new Uint8Array(M.cols * M.rows * 4); for (const h of M.hex) { const i = (h.row * M.cols + h.col) * 4; td[i] = TTYPE.indexOf(h.t); td[i + 1] = Math.floor((h.jit2 * 0.5 + 0.5) * 255); }
  const tt = new THREE.DataTexture(td, M.cols, M.rows, THREE.RGBAFormat); tt.needsUpdate = true; M.typeTex = tt;
  const m = worldPatch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.95, metalness: 0, envMapIntensity: 0.2 }), { key: 'terr', wet: 1 });
  const prev = m.onBeforeCompile; const T = n => TTYPE.indexOf(n).toFixed(1);
  m.onBeforeCompile = (sh, r) => {
    prev(sh, r);
    Object.assign(sh.uniforms, { uF: { value: flagTex }, uTT: { value: tt }, uCR: { value: new THREE.Vector2(M.cols, M.rows) }, uT: U_TIME });
    sh.vertexShader = 'varying vec3 vWN;\n' + sh.vertexShader.replace('#include <defaultnormal_vertex>', '#include <defaultnormal_vertex>\n vWN = normalize(mat3(modelMatrix) * objectNormal);');
    const hexFind = `float q = (0.5773503 * vWP.x - vWP.z / 3.0) / ${HR.toFixed(3)}, r = (0.6666667 * vWP.z) / ${HR.toFixed(3)};
        vec3 cb = vec3(q, -q - r, r), rc = floor(cb + 0.5), dd = abs(rc - cb);
        if (dd.x > dd.y && dd.x > dd.z) rc.x = -rc.y - rc.z; else if (dd.y > dd.z) rc.y = -rc.x - rc.z; else rc.z = -rc.x - rc.y;
        vec2 cen = vec2(${HW.toFixed(4)} * (rc.x + rc.z * 0.5), ${(1.5 * HR).toFixed(4)} * rc.z), lp = vWP.xz - cen;
        float ed = max(abs(lp.x), max(abs(0.5 * lp.x + 0.8660254 * lp.y), abs(-0.5 * lp.x + 0.8660254 * lp.y))) / ${(HW / 2).toFixed(4)};
        float col = rc.x + (rc.z - mod(rc.z, 2.0)) / 2.0, row = rc.z;`;
    sh.fragmentShader = `uniform sampler2D uF, uTT; uniform vec2 uCR; uniform float uT; varying vec3 vWN;
      vec3 PAL(float k){ if (k < 1.5) return vec3(0.25,0.62,1.0); if (k < 2.5) return vec3(1.0,0.22,0.18); if (k < 3.5) return vec3(1.0,0.82,0.25); if (k < 4.5) return vec3(1.0,0.98,0.9); if (k < 5.5) return vec3(1.0,0.5,0.12); if (k < 6.5) return vec3(0.3,0.9,0.95); if (k < 7.5) return vec3(0.45,1.0,0.4); return vec3(1.0,0.1,0.1); }
      
      ` + sh.fragmentShader
      .replace('#include <color_fragment>', `#include <color_fragment>
      { vec2 wp = vWP.xz; float n1 = fbm3(wp * 0.33), n2 = vn(wp * 2.7), n3 = vn(wp * 9.0);
        vec3 base = diffuseColor.rgb;
        diffuseColor.rgb *= 0.84 + 0.24 * n1 + 0.1 * (n2 - 0.5) + 0.07 * (n3 - 0.5);
        float green = smoothstep(0.0, 0.1, base.g - base.b - 0.05);
        diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(0.8, 0.84, 0.72), green * smoothstep(0.55, 0.8, fbm3(wp * 0.6 + 13.0)) * 0.55);
        diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.8, 0.76, 0.68), smoothstep(0.84, 0.92, vn(wp * 5.5 + 3.0)) * 0.3);
        float slope = 1.0 - clamp(vWN.y, 0.0, 1.0);
        vec3 rock = vec3(0.64, 0.6, 0.53) * (0.9 + 0.1 * sin(vWP.y * 4.0 + n1 * 9.0 + n2 * 2.0)) * (0.86 + 0.28 * n2);
        diffuseColor.rgb = mix(diffuseColor.rgb, rock, smoothstep(0.32, 0.6, slope));
        diffuseColor.rgb *= mix(1.0, 0.74, smoothstep(0.32, 0.02, vWP.y) * smoothstep(-0.4, -0.1, vWP.y));
        // up close: grit, pebbles and small dark stones, fading out with distance so far ground stays calm
        { float near = 1.0 - smoothstep(16.0, 46.0, length(vWP - cameraPosition));
          if (near > 0.0) { float g1 = vn(wp * 17.0), g2 = vn(wp * 43.0), pb = vn(wp * 9.5 + 31.0);
            diffuseColor.rgb *= 1.0 + near * (0.09 * (g1 - 0.5) + 0.07 * (g2 - 0.5));
            diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(1.18, 1.14, 1.06), near * smoothstep(0.83, 0.88, pb) * 0.8);
            diffuseColor.rgb *= 1.0 - near * smoothstep(0.86, 0.9, vn(wp * 13.0 + 7.0)) * 0.28; } }
        ${hexFind}
        if (col >= 0.0 && row >= 0.0 && col < uCR.x && row < uCR.y) {
          vec4 ty = texture2D(uTT, vec2((col + 0.5) / uCR.x, (row + 0.5) / uCR.y)) * 255.0; float t = ty.r, inner = 1.0 - smoothstep(0.62, 0.96, ed);
          float ang = ty.g / 255.0 * 3.14159; vec2 dir = vec2(cos(ang), sin(ang)); mat2 rt2 = mat2(0.8, -0.6, 0.6, 0.8);
          if (abs(t - ${T('farm')}) < 0.5) { float fur = sin(dot(lp, dir) * 7.0); diffuseColor.rgb *= mix(1.0, 0.82 + 0.18 * smoothstep(-0.3, 0.6, fur), inner); }
          if (abs(t - ${T('town')}) < 0.5 || abs(t - ${T('fort')}) < 0.5 || abs(t - ${T('temple')}) < 0.5) { vec2 g = fract(lp * 1.25 + vec2(0.5 * step(0.5, fract(lp.y * 0.625)), 0.0)); float jn = smoothstep(0.0, 0.08, g.x) * smoothstep(0.0, 0.08, g.y) * smoothstep(1.0, 0.92, g.x) * smoothstep(1.0, 0.92, g.y); diffuseColor.rgb = mix(diffuseColor.rgb, mix(vec3(0.55, 0.5, 0.42), vec3(0.83, 0.79, 0.7) * (0.88 + 0.2 * h21(floor(lp * 1.25))), jn), inner * 0.85 * (1.0 - smoothstep(0.55, 0.8, ed))); }
          if (abs(t - ${T('forest')}) < 0.5) { diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(0.62, 0.62, 0.5) * (0.85 + 0.3 * vn(wp * 6.0)), inner * 0.7); }
          if (abs(t - ${T('sand')}) < 0.5) { diffuseColor.rgb *= 1.0 - 0.06 * sin(dot(wp, vec2(0.8, 0.6)) * 5.0 + n1 * 6.0) * inner; }
          if (abs(t - ${T('marsh')}) < 0.5) { diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(0.7, 0.78, 0.74), smoothstep(0.4, 0.7, fbm3(wp * 1.3)) * inner); }
          if (abs(t - ${T('ford')}) < 0.5) { float pb = vn(rt2 * wp * 3.4); diffuseColor.rgb *= mix(1.0, mix(0.8, 1.22, smoothstep(0.42, 0.62, pb)), inner); } // the stony bed of a ford, pale stones in the shallows
          if (abs(t - ${T('camp')}) < 0.5) { diffuseColor.rgb *= mix(1.0, 0.86 + 0.14 * n3, inner); }
        }
      }`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      { float e = 0.1; mat2 rt = mat2(0.8, -0.6, 0.6, 0.8); vec2 wp = rt * vWP.xz * 1.6;
        #define GH(p) (vn(p) * 0.55 + vn(rt * (p) * 3.1 + 7.3) * 0.3 + vn(rt * rt * (p) * 7.7 + 2.1) * 0.15)
        float h0 = GH(wp), hx = GH(wp + vec2(e, 0.0)), hz = GH(wp + vec2(0.0, e));
        vec2 gd = (vec2(hx - h0, hz - h0) / e) * rt; vec3 dW = vec3(-gd.x, 0.0, -gd.y) * 0.15;
        { float nr = 1.0 - smoothstep(14.0, 40.0, length(vWP - cameraPosition)); if (nr > 0.0) { vec2 q = vWP.xz * 15.0; float e2 = 0.08, a0 = vn(q), ax = vn(q + vec2(e2, 0.0)), az = vn(q + vec2(0.0, e2)); dW += vec3(-(ax - a0), 0.0, -(az - a0)) / e2 * 0.035 * nr; } } normal = normalize(normal + mat3(viewMatrix) * dW); }`)
      .replace('#include <fog_fragment>', `{
        float q = (0.5773503 * vWP.x - vWP.z / 3.0) / ${HR.toFixed(3)}, r = (0.6666667 * vWP.z) / ${HR.toFixed(3)};
        vec3 cb = vec3(q, -q - r, r), rc = floor(cb + 0.5), dd = abs(rc - cb);
        if (dd.x > dd.y && dd.x > dd.z) rc.x = -rc.y - rc.z; else if (dd.y > dd.z) rc.y = -rc.x - rc.z; else rc.z = -rc.x - rc.y;
        vec2 cen = vec2(${HW.toFixed(4)} * (rc.x + rc.z * 0.5), ${(1.5 * HR).toFixed(4)} * rc.z), lp = vWP.xz - cen;
        float ed = max(abs(lp.x), max(abs(0.5 * lp.x + 0.8660254 * lp.y), abs(-0.5 * lp.x + 0.8660254 * lp.y))) / ${(HW / 2).toFixed(4)};
        float col = rc.x + (rc.z - mod(rc.z, 2.0)) / 2.0, row = rc.z;
        if (col >= 0.0 && row >= 0.0 && col < uCR.x && row < uCR.y) {
          vec4 f = texture2D(uF, vec2((col + 0.5) / uCR.x, (row + 0.5) / uCR.y)) * 255.0;
          float inPlay = step(128.0, f.g);
          float k = f.r; vec3 g = gl_FragColor.rgb;
          g = mix(g, g * 0.8, inPlay * smoothstep(0.935, 0.99, ed) * 0.45); // a soft line between hexes, there to read, not printed on the ground
          if (f.b > 128.0) { vec3 pc = vec3(0.62, 0.45, 1.0) * min(1.0, 0.3 + 2.0 * dot(g, vec3(0.3, 0.59, 0.11))); g = mix(g, pc, 0.045 + 0.3 * smoothstep(0.86, 1.0, ed)); } // command radius: full colour by day, dimmed in low light so it never glows at night
          if (k > 0.5) { float pulse = (k > 7.5 || (k > 3.5 && k < 4.5)) ? 0.5 + 0.5 * sin(uT * 6.0) : 0.0; vec3 pc = PAL(k); bool thr = abs(k - 2.0) < 0.5 || abs(k - 5.0) < 0.5; g = mix(g, pc, (thr ? 0.11 : 0.26) + 0.12 * pulse + (thr ? 0.3 : 0.5) * smoothstep(thr ? 0.88 : 0.82, 0.98, ed)); }
          if (f.g > 128.0 && f.g < 250.0) { float rd = length(lp) / ${(HW / 2).toFixed(4)}; float band = smoothstep(${COARSE ? '0.72, 0.77' : '0.79, 0.83'}, rd) * (1.0 - smoothstep(0.94, 0.98, rd));
            vec3 sc = f.g < 176.0 ? vec3(0.28, 0.64, 1.0) : f.g < 208.0 ? vec3(0.95, 0.22, 0.16) : f.g < 232.0 ? vec3(0.86, 0.84, 0.76) : vec3(1.0, 0.78, 0.22); g = mix(g, sc, band * 0.9); }
          if (f.a > 128.0) g = mix(g, vec3(1.0, 0.95, 0.75), 0.18 + 0.5 * smoothstep(0.85, 0.98, ed));
          gl_FragColor.rgb = g;
        }
      }

      
      #include <fog_fragment>`);
  };
  return m;
}
// ---- ground colour shared by the battlefield and the land around it ----
// how much of a hex's ground is wild (dry grass, scrub, bare earth and rock showing through) rather than worked or built on
const GNAT = { plain: 1, meadow: 0.85, hill: 1, forest: 0.8, mount: 0.75, road: 0.7, ruin: 0.6, camp: 0.35, marsh: 0.25, temple: 0.25, fort: 0.2, town: 0.15, farm: 0.12, sand: 0.05 };
// large wandering patches laid over a ground colour: bleached and golden grass, green maquis, red earth (terra rossa) and pale limestone.
// The noise is domain-warped so the patches have ragged natural edges and span several hexes without ever repeating.
function groundPatches(x, z, c, k, tc) {
  const wx = x + 40 * fbm(x * 0.017 + 3.7, z * 0.017, 2), wz = z + 40 * fbm(x * 0.017 - 1.9, z * 0.017 + 8.1, 2);
  const tone = fbm(wx * 0.012 - 2.3, wz * 0.012 + 5.1, 2);
  c.lerp(tc.setHex(tone > 0 ? 0xc6b49a : 0xac7f48), Math.min(1, Math.abs(tone) * 3.2) * 0.5 * k);
  const scrub = smooth(0.03, 0.2, fbm(wx * 0.034, wz * 0.034, 3) + perlin(x * 0.21, z * 0.21) * 0.1);
  const red = smooth(0.05, 0.22, fbm(wx * 0.047 + 21.3, wz * 0.047 - 4.2, 3) + perlin(x * 0.3 + 5.1, z * 0.3) * 0.07) * (1 - scrub);
  const lime = smooth(0.17, 0.28, fbm(wx * 0.085 - 7.7, wz * 0.085 + 13.1, 2) + perlin(x * 0.4, z * 0.4 + 2.2) * 0.05);
  c.lerp(tc.setHex(0xa0643f), red * 0.46 * k);
  c.lerp(tc.setHex(0x6b733f), scrub * 0.7 * k);
  c.lerp(tc.setHex(0xc9c2b0), lime * 0.5 * k);
  return c;
}
// the wider land: grass and maquis, a patchwork of wheat, stubble and plough, olive groves, rock on the slopes, sand on the shore
function farCol(x, z, y, sl, c, tc) {
  const G = geoOf(), hh = y - (G.seaY || 0);
  c.setHex(0xbb9a69); groundPatches(x, z, c, 0.8, tc);
  const nz = fbm(x * 0.02, z * 0.02, 3), cell = Math.floor(x / 38 + nz * 1.5) * 7 + Math.floor(z / 30 + nz) * 13, m5 = ((cell % 5) + 5) % 5, m7 = ((cell % 7) + 7) % 7;
  if (hh < 20) { if (m5 === 0) c.lerp(tc.setHex(0xd0b060), 0.8); else if (m7 === 1) c.lerp(tc.setHex(0x8e6c4b), 0.75); else if (m7 === 3) c.lerp(tc.setHex(0xb2a060), 0.6); }
  if (fbm(x * 0.012 + 7, z * 0.012, 3) > 0.18) c.lerp(tc.setHex(0x5e6a37), 0.72); // olive groves and maquis
  if (G.chalk) c.lerp(tc.setHex(0xd8d2c0), smooth(0.3, 0.7, fbm(x * 0.01, z * 0.01 + 5, 3) + sl * 0.03) * 0.7);
  c.lerp(tc.setHex(0xa09580), smooth(4, 12, sl)); if (hh > 35) c.lerp(tc.setHex(0xb8ae9a), smooth(35, 60, hh) * 0.6);
  if (hh < 1.2) c.lerp(tc.setHex(hh < -0.3 ? 0x8a8a6e : 0xe4d1a2), smooth(1.2, 0.2, hh));
  for (const f of G.f || []) if (f.t === 'cliff') { const r = Math.hypot(x - MCX - f.x, z - MCZ - f.z); if (r < f.r * 1.05) c.lerp(tc.setHex(0xf2efe6), smooth(f.r * 1.05, f.r * 0.8, r) * smooth(2, 6, sl)); }
  return c.multiplyScalar(0.9 + 0.18 * fbm(x * 0.08, z * 0.08, 2));
}
// ---- far terrain mesh with landmarks ----
function buildBackdrop() {
  const G = geoOf(), S = 2600, N = QUALITY === 'ultra' ? 300 : QUALITY !== 'fast' ? 230 : 150;
  const g = new THREE.PlaneGeometry(S, S, N, N); g.rotateX(-Math.PI / 2); g.translate(MCX, 0, MCZ);
  const p = g.attributes.position, n = p.count, col = new Float32Array(n * 3), c = new THREE.Color(), tc = new THREE.Color(), sp = S / N;
  const ix0 = HGX0 + sp, ix1 = HGX0 + HGS * (HGN - 1) - sp, iz0 = HGZ0 + sp, iz1 = HGZ0 + HGS * (HGM - 1) - sp, seaY = G.seaY || 0;
  for (let i = 0; i < n; i++) {
    const x = p.getX(i), z = p.getZ(i); let y = farH(x, z); const inside = x > ix0 && x < ix1 && z > iz0 && z < iz1; if (inside) y = Math.min(y, -12 + seaY * 0.0 - 8);
    p.setY(i, y); if (inside) continue; // hidden under the battlefield
    const sl = Math.abs(farH(x + 6, z) - farH(x - 6, z)) + Math.abs(farH(x, z + 6) - farH(x, z - 6));
    farCol(x, z, y, sl, c, tc); col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.computeVertexNormals();
  const mat = worldPatch(new THREE.MeshLambertMaterial({ vertexColors: true, polygonOffset: true, polygonOffsetFactor: 2, polygonOffsetUnits: 2 }), { key: 'far' });
  const m = new THREE.Mesh(g, mat); m.receiveShadow = true; WORLD.add(m);
  // landmarks: towns, the temple on Eryx, Motya's ruins, a siege camp
  const parts = []; const A = (team, ...a) => parts.push(P(...a));
  const R = mulberry32(17);
  for (const f of G.f || []) {
    const fx = MCX + f.x, fz = MCZ + f.z;
    if (f.t === 'town' || f.t === 'camp') { const k = f.t === 'town' ? 70 : 40; for (let i = 0; i < k; i++) { const a = R() * TAU, d = Math.sqrt(R()) * f.r, x = fx + Math.cos(a) * d, z = fz + Math.sin(a) * d, y = farH(x, z), s = 2 + R() * 3; if (f.t === 'camp') A(0, GEO.prism, C.linen, [x, y, z], [0, R() * 3, 0], [s, s * 0.7, s * 0.8]); else { A(0, GEO.box, R() < 0.2 ? 0xe4d8be : C.plaster, [x, y + s * 0.5, z], [0, R() * 3, 0], [s * 1.4, s, s * 1.2]); } }
      if (f.walls) for (let i = 0; i < 36; i++) { const a = i / 36 * TAU, x = fx + Math.cos(a) * f.r * 1.1, z = fz + Math.sin(a) * f.r * 1.1, y = farH(x, z); A(0, GEO.box, C.sand, [x, y + 3, z], [0, -a, 0], [3, 6, f.r * 0.2]); if (i % 4 === 0) A(0, GEO.box, C.sand, [x, y + 4.5, z], [0, -a, 0], [5, 9, 5]); } }
    if (f.temple) { const y = farH(fx, fz); A(0, GEO.box, C.white, [fx, y + 3, fz], [0, 0.3, 0], [14, 6, 8]); A(0, GEO.prism, C.terra, [fx, y + 6, fz], [0, 0.3, 0], [15, 3, 9]); for (let i = 0; i < 18; i++) { const a = R() * TAU, d = 8 + R() * 22, x = fx + Math.cos(a) * d, z = fz + Math.sin(a) * d; A(0, GEO.box, C.plaster, [x, farH(x, z) + 2, z], [0, R() * 3, 0], [4, 4, 4]); } }
    if (f.ruins) for (let i = 0; i < 26; i++) { const a = R() * TAU, d = R() * f.r * 0.8, x = fx + Math.cos(a) * d, z = fz + Math.sin(a) * d; A(0, GEO.box, 0xc8bca0, [x, 0.6, z], [0, R() * 3, 0], [2 + R() * 2, 0.8 + R() * 2.5, 2 + R() * 2]); }
  }
  if (parts.length) { const lm = new THREE.Mesh(merge(parts), MAT.bld); lm.castShadow = false; lm.receiveShadow = true; WORLD.add(lm); }
  buildFarFlora(); if (G.clouds) buildCloudSea();
  buildBirds(); buildFleet();
}
function buildFarFlora() {
  const G = geoOf(), R = mulberry32(29), list = [[], [], [], [], []], seaY = G.seaY || 0;
  const lim = QUALITY === 'ultra' ? 3800 : QUALITY !== 'fast' ? 2600 : 1100;
  for (let k = 0; k < lim * 3 && list.reduce((a, l) => a + l.length, 0) < lim; k++) {
    const a = R() * TAU, d = 60 + Math.pow(R(), 0.7) * 520, x = MCX + Math.cos(a) * d, z = MCZ + Math.sin(a) * d;
    if (x > HGX0 && x < HGX0 + HGS * HGN && z > HGZ0 && z < HGZ0 + HGS * HGM) continue;
    const y = farH(x, z); if (y < seaY + 0.8) continue; const dens = fbm(x * 0.012 + 7, z * 0.012, 3);
    if (R() > 0.25 + dens * 1.6) continue;
    const sp = y - seaY > 25 ? (R() < 0.6 ? 1 : 4) : dens > 0.25 ? (R() < 0.6 ? 0 : 4) : (R() < 0.5 ? 2 : 3);
    list[sp].push([x, y, z, (0.9 + R() * 0.6) * 1.4, R() * TAU]);
  }
  const Mx = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), v = new THREE.Vector3(), up = new THREE.Vector3(0, 1, 0), cc = new THREE.Color();
  list.forEach((l, i) => { if (!l.length || !TREEG[i]) return; const im = new THREE.InstancedMesh(TREEG[i], MAT.veg, l.length); l.forEach((b, j) => { q.setFromAxisAngle(up, b[4]); Mx.compose(v.set(b[0], b[1] - 0.2, b[2]), q, s.set(b[3], b[3], b[3])); im.setMatrixAt(j, Mx); im.setColorAt(j, cc.setRGB(0.95, 0.95, 0.92)); }); im.castShadow = false; im.receiveShadow = false; WORLD.add(im); });
}
let CLOUDTEX = null;
function buildCloudSea() {
  if (!CLOUDTEX) { const cv = document.createElement('canvas'); cv.width = cv.height = 128; const g = cv.getContext('2d'); for (let i = 0; i < 26; i++) { const x = 30 + Math.random() * 68, y = 40 + Math.random() * 48, r = 14 + Math.random() * 22, gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); } CLOUDTEX = new THREE.CanvasTexture(cv); }
  const G = geoOf(), R = mulberry32(5);
  for (let i = 0; i < 46; i++) { const a = R() * TAU, d = 120 + R() * 520, sm = new THREE.SpriteMaterial({ map: CLOUDTEX, color: 0xffffff, transparent: true, opacity: 0.55 + R() * 0.35, depthWrite: false, fog: true }); const s = new THREE.Sprite(sm); const sc = 60 + R() * 120; s.scale.set(sc * 1.8, sc, 1); s.position.set(MCX + Math.cos(a) * d, (G.seaY || 0) * 0.45 + R() * 10 - 4, MCZ + Math.sin(a) * d); s.userData.drift = 0.6 + R() * 1.4; WORLD.add(s); CLOUDS.push(s); }
}
const CLOUDS = [];
function driftClouds(dt) { for (const s of CLOUDS) { s.position.x += dt * s.userData.drift; if (s.position.x > MCX + 700) s.position.x -= 1400; } }
