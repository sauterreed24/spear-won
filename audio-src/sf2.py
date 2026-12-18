# Minimal SoundFont 2 reader: presets -> zones -> samples (mono/stereo), enough for one-shots and looped tones.
import struct, numpy as np
class SF2:
    def __init__(self, path):
        d = open(path, 'rb').read(); self.d = d
        assert d[:4] == b'RIFF' and d[8:12] == b'sfbk'
        self.chunks = {}; self._walk(12, len(d))
        self.smpl = np.frombuffer(self.chunks['smpl'], dtype='<i2').astype(np.float32) / 32768.0
        def recs(name, fmt):
            raw = self.chunks[name]; sz = struct.calcsize(fmt); return [struct.unpack_from(fmt, raw, i) for i in range(0, len(raw) - sz + 1, sz)]
        self.phdr = recs('phdr', '<20sHHHIII'); self.pbag = recs('pbag', '<HH'); self.pgen = recs('pgen', '<HH')
        self.inst = recs('inst', '<20sH'); self.ibag = recs('ibag', '<HH'); self.igen = recs('igen', '<HH')
        self.shdr = recs('shdr', '<20sIIIIIBbHH')
    def _walk(self, a, b):
        while a < b - 8:
            cid = self.d[a:a + 4].decode('latin1'); sz = struct.unpack_from('<I', self.d, a + 4)[0]
            if cid == 'LIST': self._walk(a + 12, a + 8 + sz)
            else: self.chunks[cid.strip()] = self.d[a + 8:a + 8 + sz]
            a += 8 + sz + (sz & 1)
    def presets(self):
        return [(p[2], p[1], p[0].split(b'\0')[0].decode('latin1')) for p in self.phdr[:-1]]
    @staticmethod
    def _gens(gl):
        g = {}
        for op, amt in gl:
            if op in (43, 44): g[op] = (amt & 255, amt >> 8)
            else: g[op] = amt - 65536 if amt >= 32768 else amt
        return g
    def _zones(self, bags, gens, i0, i1):
        out = []
        for b in range(i0, i1):
            g0, g1 = bags[b][0], bags[b + 1][0]; out.append(self._gens(gens[g0:g1]))
        return out
    def find(self, bank, prog, key, vel=100):
        """Return list of region dicts (one per channel) for a key/velocity."""
        pi = next(i for i, p in enumerate(self.phdr[:-1]) if p[2] == bank and p[1] == prog)
        pz = self._zones(self.pbag, self.pgen, self.phdr[pi][3], self.phdr[pi + 1][3])
        pglob = pz[0] if pz and 41 not in pz[0] else {}
        res = []
        for z in pz:
            if 41 not in z: continue
            if not (z.get(43, (0, 127))[0] <= key <= z.get(43, (0, 127))[1] and z.get(44, (0, 127))[0] <= vel <= z.get(44, (0, 127))[1]): continue
            ii = z[41]; iz = self._zones(self.ibag, self.igen, self.inst[ii][1], self.inst[ii + 1][1])
            iglob = iz[0] if iz and 53 not in iz[0] else {}
            for q in iz:
                if 53 not in q: continue
                kr = q.get(43, iglob.get(43, (0, 127))); vr = q.get(44, iglob.get(44, (0, 127)))
                if not (kr[0] <= key <= kr[1] and vr[0] <= vel <= vr[1]): continue
                g = dict(iglob); g.update(q)
                for k, v in z.items():  # preset-level generators add
                    if k in (41, 43, 44): continue
                    g[k] = g.get(k, 0) + v
                for k, v in pglob.items():
                    if k in (43, 44) or k in z: continue
                    g[k] = g.get(k, 0) + v
                res.append(self._region(g))
        return res
    def _region(self, g):
        s = self.shdr[g[53]]; name, st, en, ls, le, sr, op, pc, link, typ = s
        st += g.get(0, 0) + 32768 * g.get(4, 0); en += g.get(1, 0) + 32768 * g.get(12, 0)
        ls += g.get(2, 0) + 32768 * g.get(45, 0); le += g.get(3, 0) + 32768 * g.get(50, 0)
        root = g.get(58, op) if g.get(58, -1) >= 0 else op
        return dict(name=name.split(b'\0')[0].decode('latin1'), data=self.smpl[st:en], loop=(ls - st, le - st), sr=sr, root=root,
                    tune=g.get(51, 0) + g.get(52, 0) / 100.0 + pc / 100.0, atten=g.get(48, 0) / 10.0, pan=g.get(17, 0) / 500.0,
                    mode=g.get(54, 0), release=2 ** (g.get(38, -12000) / 1200.0), typ=typ)
if __name__ == '__main__':
    import sys
    f = SF2('/tmp/gugs/GeneralUser-GS.sf2')
    ps = f.presets(); print(len(ps), 'presets')
    for b, p, n in sorted(ps):
        if b in (0, 128): print(b, p, n)
