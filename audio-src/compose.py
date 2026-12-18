import sys, numpy as np
from song import *
OUT = '/home/claude/tactics/music'
import os; os.makedirs(OUT, exist_ok=True)
D2, Eb2, E2, F2, Fs2, G2, Ab2, A2, Bb2, B2, C3 = 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48
def P(r): return PC(r)
def finish(s, body, name, lufs=-10.5, mixd=None, **kw):
    out = s.render(mixd, **kw); loop = s.loop_mix(body, out)
    path = master(loop, f'{OUT}/{name}.mp3', lufs=lufs); print(name, 'loop', round(loop.shape[1] / SR, 2), 's')
    import json; mp = f'{OUT}/loops.json'; d = json.load(open(mp)) if os.path.exists(mp) else {}; d[name] = round(loop.shape[1] / SR, 5); json.dump(d, open(mp, 'w'))
# drum grooves (16 steps)
G_HALF = dict(K='X.....x...x.....', S='........X.......', H='x.x.x.x.x.x.x.x.')
G_HALF2 = dict(K='X.....x...x...x.', S='........X.......', H='x.x.x.x.x.x.x.X.')
G_ROCK = dict(K='X.......x.x.....', S='....X.......X...', H='x.x.x.x.x.x.x.x.')
G_ROCK2 = dict(K='X.......x.x...x.', S='....X.......X..g', H='x.x.x.x.x.x.x.x.')
G_DRIVE = dict(K='X...x...X...x...', S='....X.......X...', R='x.x.x.x.x.x.x.x.')
# ================= 1. MAIN THEME =================
def theme():
    s = Song(88, 56, seed=7); N = 28
    rA1 = [(0, 3, P(D2), 'a'), (3, 1, [D2], 'm'), (4, 1, [D2], 'm'), (5, 2, [F2, F2 + 12], ''), (7, 1, [D2], 'm'), (8, 2, P(Eb2), 'a'), (10, 2, [D2], 'm'), (12, 2, [G2, G2 + 12], 's1'), (14, 1, [G2, G2 + 12], ''), (15, 1, [F2, F2 + 12], '')]
    rA2 = [(0, 6, P(D2), 'a'), (6, 2, P(C3), ''), (8, 4, P(Bb2), 'a'), (12, 4, P(A2), 's-1')]
    rA4 = [(0, 4, P(D2), 'a'), (4, 2, P(F2), ''), (6, 2, P(G2), ''), (8, 2, P(Ab2), 'a'), (10, 2, P(G2), ''), (12, 2, P(F2), ''), (14, 2, P(Eb2), 's-1')]
    sus = lambda r, l=16: [(0, l, P(r), 'a')]
    def body(o):
        b = o
        # A: main riff x2 (8 bars)
        for k in range(8):
            s.riff(b + k, [rA1, rA2, rA1, rA4][k % 4])
            s.drum(b + k, G_HALF if k % 4 < 3 else G_HALF2)
        s.drum(b, dict(C='X...............')); s.drum(b + 4, dict(c='X...............')); s.fill(b + 7, 3)
        b += 8
        # B: lead theme over sustained chords (8 bars)
        prog = [D2, D2, Bb2, C3, D2, D2, Eb2, A2]
        for k, r in enumerate(prog):
            s.riff(b + k, [(0, 6, P(r), 'a'), (6, 2, [r], 'm'), (8, 2, [r], 'm'), (10, 6, P(r), '')] if k % 2 == 0 else [(0, 10, P(r), 'a'), (10, 2, [r], 'm'), (12, 4, P(r), '')])
            s.drum(b + k, G_ROCK if k % 4 != 3 else G_ROCK2)
        s.drum(b, dict(C='X...............')); s.drum(b + 4, dict(C='X...............'))
        lead = [(0, 6, 62, {}), (6, 2, 65, {}), (8, 8, 69, {'vib': 0.35}),
                (16, 4, 69, {'bend': 1}), (20, 4, 69, {}), (24, 4, 67, {}), (28, 4, 65, {}),
                (32, 8, 70, {'vib': 0.35}), (40, 4, 74, {}), (44, 4, 72, {}),
                (48, 6, 72, {}), (54, 2, 70, {}), (56, 4, 69, {}), (60, 4, 67, {}),
                (64, 4, 69, {}), (68, 4, 74, {}), (72, 8, 77, {'bend': 1, 'vib': 0.3}),
                (80, 4, 78, {}), (84, 4, 75, {}), (88, 8, 74, {'vib': 0.4}),
                (96, 6, 75, {}), (102, 2, 74, {}), (104, 4, 72, {}), (108, 4, 70, {}),
                (112, 12, 69, {'vib': 0.45}), (124, 2, 67, {}), (126, 2, 65, {})]
        s.phrase(b, lead); s.fill(b + 7, 2)
        b += 8
        # C: breakdown, palm-muted chugs, choir and taiko
        ch = s.inst('choir', 0, 52, 0.55); tk = s.inst('taiko', 0, 116, 0.9)
        for k in range(4):
            pat = [(i, 1, [D2], 'm') for i in range(16) if i not in (6, 7, 14, 15)] + [(6, 2, P(Eb2), 'a'), (14, 2, P(Eb2 if k % 2 == 0 else F2), 'a')]
            s.riff(b + k, pat, vel=0.8)
            s.drum(b + k, dict(K='X.xx..X.X.xx..X.', S='........X.......', R='x...x...x...x...'))
            for st in (0, 6, 8, 14): tk.hit(s.t(b + k, st), 60, 110 if st in (0, 8) else 85, 0.6)
            for m in ([50, 57, 62] if k % 2 == 0 else [51, 58, 63]): ch.hit(s.t(b + k, 0), m, 90, s.d(15.5), sustain=True)
        s.fill(b + 3, 2)
        b += 4
        # D: climax, harmonized motif over driving eighths (4 bars) + riff A tag (4 bars)
        prog = [D2, Bb2, C3, D2]
        for k, r in enumerate(prog):
            s.riff(b + k, [(i * 2, 2, P(r) if i % 2 == 0 else [r], '' if i % 2 == 0 else 'm') for i in range(8)])
            s.drum(b + k, dict(K='X.x.X.x.X.x.X.x.', S='....X.......X...', C='x.x.x.x.x.x.x.x.'))
        mot = [(0, 4, 74, {}), (4, 4, 77, {}), (8, 4, 75, {}), (12, 4, 74, {}), (16, 4, 70, {}), (20, 4, 74, {}), (24, 8, 72, {'vib': 0.3}),
               (32, 4, 72, {}), (36, 4, 75, {}), (40, 4, 74, {}), (44, 4, 72, {}), (48, 16, 74, {'bend': 0, 'vib': 0.5})]
        s.phrase(b, mot); s.phrase(b, [(st, ln, m - (3 if m in (74, 77, 70) else 4), ex) for st, ln, m, ex in mot], track=s.lead2)
        b += 4
        for k in range(4):
            s.riff(b + k, [rA1, rA2, rA1, rA4][k]); s.drum(b + k, G_HALF)
        s.drum(b, dict(C='X...............')); s.fill(b + 3, 2)
    body(0); body(N)
    finish(s, N, 'theme', lead_delay=60 / 88 * 0.75)
# ================= 2. CAMP BLUES (12/8) =================
def camp():
    s = Song(58, 48, beats=4, sub=3, seed=3); N = 24
    Em = [40, 47, 52, 55, 59]; Am = [45, 52, 57, 60, 64]; B7 = [47, 51, 57, 59, 66]; Cmaj7 = [48, 52, 55, 59, 64]
    prog = [Em, Am, Em, Em, Am, Am, Em, Cmaj7, B7, Am, Em, B7]
    roots = [40, 45, 40, 40, 45, 45, 40, 48, 47, 45, 40, 47]
    org = s.inst('organ', 0, 16, 0.22)
    def body(o):
        for ch in range(2):
            for k in range(12):
                b = o + ch * 12 + k; c = prog[k]; r = roots[k]
                # arpeggio on the clean guitar, triplet feel
                arp = [c[0], c[2], c[3], c[4], c[3], c[2], c[1], c[2], c[3], c[4], c[3], c[2]]
                for i, m in enumerate(arp): s.clean.add(s.t(b, i), s.d(2.5), m, 0.55 if i % 3 else 0.7, 0, 0.45)
                s.bassnote(b, 0, 5, r - 12 + 12, 92); s.bassnote(b, 6, 3, r - 12 + 12, 80); s.bassnote(b, 9, 3, r - 12 + 19 if k != 8 else r - 12 + 17, 76)
                s.drum(b, dict(K='x.....x.....', s='...x.....x..', R='x.gx.gx.gx.g'), vel=0.8)
                for m in c[1:4]: org.hit(s.t(b, 0), m + 12, 70, s.d(11.8), sustain=True)
            s.drum(o + ch * 12, dict(C='o...........'))
        # slide guitar lead over the second chorus, sparse over the first
        sl = s.slide; sp = 12
        def L(bar, st, ln, m, frm=None, vib=0.3, vel=0.75):
            t = s.t(o + bar, st)
            if frm is not None: sl.add(t, s.d(ln), frm, vel, 0, 0.7, m, s.d(1.2), vib, 5.0, 0.25, 0.18)
            else: sl.add(t, s.d(ln), m, vel, 0, 0.7, None, 0.0, vib, 5.0, 0.25, 0.18)
        L(1, 0, 6, 76, 74); L(1, 6, 3, 74); L(1, 9, 3, 71); L(2, 0, 9, 71, 69, 0.4)
        L(5, 3, 3, 79, 77); L(5, 6, 6, 76); L(6, 0, 9, 74, 72, 0.4)
        L(9, 0, 6, 78, 76); L(9, 6, 6, 76); L(10, 0, 12, 71, 70, 0.45)
        for i, (bar, st, ln, m, frm) in enumerate([(12, 0, 3, 83, 81), (12, 3, 3, 81, None), (12, 6, 6, 79, None), (13, 0, 9, 76, 74), (14, 0, 6, 79, 78), (14, 6, 6, 76, None), (15, 0, 12, 74, 72),
                                                     (16, 0, 3, 81, None), (16, 3, 3, 79, None), (16, 6, 6, 76, 74), (17, 0, 9, 72, 71), (18, 3, 9, 71, 69), (19, 0, 6, 74, None), (19, 6, 6, 76, 74),
                                                     (20, 0, 12, 78, 76), (21, 0, 6, 76, None), (21, 6, 6, 72, None), (22, 0, 12, 71, 69), (23, 0, 6, 66, 64), (23, 6, 6, 71, 70)]):
            L(bar, st, ln, m, frm)
    body(0); body(N)
    finish(s, N, 'camp', lufs=-14, mixd=dict(drums=0.55, bass=0.8, clean=0.9, slide=0.9, organ=0.6, clean_drive=3.5))
# ================= 3. YOUR ORDERS (130, A) =================
def orders():
    s = Song(130, 88, seed=11); N = 44
    A5 = [45, 52, 57]; DA = [45, 50, 57, 62, 66]; G5 = [43, 50, 55]; D5 = [50, 57, 62]; E5 = [40, 47, 52]; C5 = [48, 55, 60]
    verse = [(0, 2, A5, 'a'), (2, 1, [45], 'm'), (3, 1, [45], 'm'), (4, 2, DA, ''), (6, 2, A5, ''), (8, 2, A5, 'a'), (10, 1, [45], 'm'), (11, 1, [45], 'm'), (12, 1, G5, 'a'), (13, 1, G5, ''), (14, 2, D5, '')]
    verse2 = [(0, 2, A5, 'a'), (2, 1, [45], 'm'), (3, 1, [45], 'm'), (4, 2, DA, ''), (6, 2, A5, ''), (8, 2, C5, 'a'), (10, 2, D5, ''), (12, 4, E5, 'a')]
    def body(o):
        b = o
        for k in range(16):
            s.riff(b + k, verse if k % 4 != 3 else verse2); s.drum(b + k, G_ROCK if k % 8 != 7 else G_ROCK2)
        s.drum(b, dict(C='X...............')); s.drum(b + 8, dict(C='X...............')); s.fill(b + 15, 3)
        # lead licks in second verse
        lick = [(0, 2, 72, {'bend': 2}), (2, 2, 72, {}), (4, 2, 69, {}), (6, 2, 67, {}), (8, 4, 69, {'vib': 0.3})]
        for k in (9, 13): s.phrase(b + k, lick)
        b += 16
        # chorus: D5 A5 E5 A5 big eighths
        for k, c in enumerate([D5, A5, E5, A5, D5, A5, E5, E5]):
            s.riff(b + k, [(i * 2, 2, c, 'a' if i % 4 == 0 else '') for i in range(8)]); s.drum(b + k, dict(K='X...x...X.x.x...', S='....X.......X...', C='x.x.x.x.x.x.x.x.'))
        hook = [(0, 4, 74, {}), (4, 2, 76, {}), (6, 2, 74, {}), (8, 8, 72, {'bend': 2, 'vib': 0.3}), (16, 4, 69, {}), (20, 4, 72, {}), (24, 8, 69, {'vib': 0.4})]
        s.phrase(b, hook); s.phrase(b + 4, hook[:4] + [(16, 4, 71, {}), (20, 4, 72, {}), (24, 8, 76, {'bend': 2, 'vib': 0.4})]); s.fill(b + 7, 2)
        b += 8
        # solo over verse riff, A minor pentatonic with bends
        for k in range(8): s.riff(b + k, verse if k % 4 != 3 else verse2, vel=0.78); s.drum(b + k, G_ROCK)
        s.drum(b, dict(C='X...............'))
        solo = [(0, 2, 81, {'bend': 2}), (2, 2, 81, {}), (4, 2, 79, {}), (6, 2, 76, {}), (8, 4, 79, {'bend': 2}), (12, 4, 76, {'vib': 0.3}),
                (16, 1, 72, {}), (17, 1, 74, {}), (18, 1, 76, {}), (19, 1, 79, {}), (20, 4, 81, {'bend': 2}), (24, 8, 84, {'bend': 1, 'vib': 0.5}),
                (32, 2, 81, {}), (34, 2, 79, {}), (36, 2, 81, {}), (38, 2, 79, {}), (40, 2, 76, {}), (42, 2, 74, {}), (44, 4, 76, {'bend': 2}),
                (48, 2, 72, {}), (50, 2, 69, {}), (52, 4, 72, {'bend': 2}), (56, 8, 69, {'vib': 0.5}),
                (64, 2, 88, {'bend': 2}), (66, 2, 88, {}), (68, 2, 84, {}), (70, 2, 81, {}), (72, 2, 88, {'bend': 2}), (74, 2, 84, {}), (76, 2, 81, {}), (78, 2, 79, {}),
                (80, 4, 81, {'bend': 2}), (84, 4, 79, {}), (88, 8, 76, {'vib': 0.45}), (96, 2, 74, {}), (98, 2, 72, {}), (100, 4, 69, {}), (104, 8, 69, {'bend': 0, 'vib': 0.5}),
                (112, 2, 76, {}), (114, 2, 74, {}), (116, 2, 72, {}), (118, 2, 69, {}), (120, 8, 69, {'vib': 0.5})]
        s.phrase(b, solo); s.fill(b + 7, 2)
        b += 8
        for k, c in enumerate([D5, A5, E5, A5, D5, A5, E5, E5]):
            s.riff(b + k, [(i * 2, 2, c, 'a' if i % 4 == 0 else '') for i in range(8)]); s.drum(b + k, dict(K='X...x...X.x.x...', S='....X.......X...', C='x.x.x.x.x.x.x.x.'))
        s.phrase(b, hook); b += 8
        for k in range(4): s.riff(b + k, [(0, 12, A5, 'a'), (12, 2, G5, ''), (14, 2, E5, 'a')] if k < 3 else [(0, 4, A5, 'a'), (4, 4, G5, 'a'), (8, 4, E5, 'a'), (12, 4, E5, '')]); s.drum(b + k, dict(K='X.......X.......', S='........X.......', C='X...............'))
        s.fill(b + 3, 2)
    body(0); body(N)
    finish(s, N, 'orders', lufs=-11.5, lead_gain=55)
# ================= 4. SHADOW OF CARTHAGE (7/8) =================
def carthage():
    s = Song(200, 80, beats=7, sub=1, seed=21); N = 40   # 7/8: beat = eighth note at 200 (quarter = 100)
    shen = s.inst('shenai', 0, 111, 0.35); ch = s.inst('choir', 0, 52, 0.5); tk = s.inst('taiko', 0, 116, 1.0)
    R1 = [(0, 1, P(D2), 'a'), (1, 1, [D2], 'm'), (2, 1, P(D2), 'a'), (3, 1, P(Eb2), ''), (4, 1, [D2], 'm'), (5, 2, P(Ab2), 's-1')]
    R2 = [(0, 1, P(D2), 'a'), (1, 1, [D2], 'm'), (2, 1, P(D2), 'a'), (3, 1, P(Eb2), ''), (4, 1, P(F2), ''), (5, 1, P(Fs2), 'a'), (6, 1, P(F2), '')]
    R3 = [(0, 2, P(Bb2), 'a'), (2, 1, [Bb2], 'm'), (3, 2, P(A2), 'a'), (5, 2, P(Eb2), 's-1')]
    DR = dict(K='X.x..x.', S='....X..', H='x.x.x.x')
    def body(o):
        b = o
        for k in range(16):
            s.riff(b + k, [R1, R1, R2, R3][k % 4], bass_oct=-12); s.drum(b + k, DR if k % 4 != 3 else dict(K='X.x..xx', S='....X.X', H='x.x.x.x'))
            if k % 2 == 0: tk.hit(s.t(b + k, 0), 60, 120, 0.8)
        s.drum(b, dict(Ch='X......')); s.drum(b + 8, dict(Ch='X......'))
        b += 16
        # shenai melody in D Phrygian dominant over pedal chugs
        mel = [(0, 3, 74), (3, 1, 75), (4, 3, 78), (7, 2, 79), (9, 2, 78), (11, 3, 75), (14, 4, 74), (18, 2, 72), (20, 2, 70), (22, 6, 69),
               (28, 3, 70), (31, 1, 69), (32, 2, 67), (34, 2, 66), (36, 4, 63), (40, 2, 66), (42, 6, 62), (48, 3, 74), (51, 1, 75), (52, 2, 78), (54, 2, 79), (56, 6, 81), (62, 2, 79), (64, 4, 78), (68, 2, 75), (70, 6, 74)]
        for st, ln, m in mel: shen.hit(s.t(b + st // 7, st % 7), m, 100, s.d(ln) * 0.95, sustain=True)
        for st, ln, m in mel: s.lead_note(b + st // 7, st % 7, ln, m - 12, 0.55, vib=0.25)
        for k in range(12):
            s.riff(b + k, [(i, 1, [D2], 'm') for i in range(7) if i != 4] + [(4, 1, P(Eb2) if k % 2 else P(D2), 'a')], vel=0.75)
            s.drum(b + k, dict(K='X..x...', S='....x..', R='x.x.x.x'), vel=0.85)
            if k % 2 == 0:
                for m in [50, 57, 62]: ch.hit(s.t(b + k, 0), m, 85, s.d(13.5), sustain=True)
        b += 12
        # grinding half-time finale: Eb–D chromatic slide with choir
        for k in range(12):
            s.riff(b + k, [(0, 3, P(D2), 'a'), (3, 2, P(Eb2), 's-1'), (5, 2, [D2], 'm')] if k % 2 == 0 else [(0, 2, P(Ab2), 'a'), (2, 2, P(G2), ''), (4, 3, P(F2), 's-2')])
            s.drum(b + k, dict(K='X..X...', S='....X..', Ch='x......' if k % 4 == 0 else '.......', H='x.x.x.x'))
            tk.hit(s.t(b + k, 0), 60, 120, 0.8); tk.hit(s.t(b + k, 3), 60, 95, 0.6)
            if k % 2 == 0:
                for m in [50, 53, 57]: ch.hit(s.t(b + k, 0), m, 95, s.d(13.5), sustain=True)
    body(0); body(N)
    finish(s, N, 'carthage', lufs=-11.5, mixd=dict(shenai=0.85, choir=0.75, taiko=0.9, lead=0.55))
# ================= 5. BOSS: SPEAR OF OPIS (152) =================
def boss():
    s = Song(152, 112, seed=31); N = 56
    ch = s.inst('choir', 0, 52, 0.55); tk = s.inst('taiko', 0, 116, 0.9)
    gal = lambda r: [(0, 2, P(r), 'a'), (2, 1, [r], 'm'), (3, 1, [r], 'm'), (4, 2, [r], 'm'), (6, 1, [r], 'm'), (7, 1, [r], 'm'), (8, 2, P(r), 'a'), (10, 1, [r], 'm'), (11, 1, [r], 'm'), (12, 2, [r], 'm'), (14, 1, [r], 'm'), (15, 1, [r], 'm')]
    DK = dict(K='XxxxXxxxXxxxXxxx', S='....X.......X...', H='x.x.x.x.x.x.x.x.')
    GAL = dict(K='X.xxX.xxX.xxX.xx', S='....X.......X...', C='x...x...x...x...')
    def body(o):
        b = o
        # intro riff: gallop on D with Eb / F# / G stabs
        for k in range(8):
            r = [D2, D2, Eb2, D2, D2, D2, F2, Fs2][k]; s.riff(b + k, gal(r)); s.drum(b + k, GAL)
        s.drum(b, dict(C='X...............', Ch='........X.......')); s.fill(b + 7, 3)
        b += 8
        # harmonized lead over double kick (16 bars)
        prog = [D2, D2, Bb2, C3, D2, D2, Eb2, Eb2] * 2
        for k, r in enumerate(prog): s.riff(b + k, [(i * 2, 2, P(r), 'a' if i % 4 == 0 else 'm') for i in range(8)]); s.drum(b + k, DK)
        s.drum(b, dict(C='X...............')); s.drum(b + 8, dict(C='X...............'))
        mel = [(0, 2, 74), (2, 2, 75), (4, 4, 78), (8, 2, 79), (10, 2, 78), (12, 4, 75), (16, 8, 74), (24, 4, 81), (28, 4, 79),
               (32, 4, 82), (36, 4, 81), (40, 4, 79), (44, 4, 78), (48, 4, 79), (52, 4, 81), (56, 8, 84),
               (64, 2, 86), (66, 2, 84), (68, 4, 82), (72, 4, 81), (76, 4, 79), (80, 8, 78), (88, 8, 74),
               (96, 4, 75), (100, 4, 78), (104, 4, 79), (108, 4, 81), (112, 16, 82)]
        s.phrase(b, [(st, ln, m, {'vib': 0.4} if ln >= 8 else {}) for st, ln, m in mel])
        s.phrase(b, [(st, ln, m - 4 if m in (78, 82, 86) else m - 3, {'vib': 0.4} if ln >= 8 else {}) for st, ln, m in mel], track=s.lead2)
        mel2 = [(st, ln, m + (0 if st < 64 else -2)) for st, ln, m in mel]
        s.phrase(b + 8, [(st, ln, m, {'vib': 0.4} if ln >= 8 else {}) for st, ln, m in mel2])
        s.phrase(b + 8, [(st, ln, m - 4 if m in (78, 82, 86, 80) else m - 3, {'vib': 0.4} if ln >= 8 else {}) for st, ln, m in mel2], track=s.lead2)
        s.fill(b + 15, 2)
        b += 16
        # breakdown: half-time stabs, choir and taiko
        for k in range(8):
            s.riff(b + k, [(0, 3, P(D2), 'a'), (3, 1, [D2], 'm'), (6, 2, P(Eb2), 'a'), (8, 3, P(D2), 'a'), (11, 1, [D2], 'm'), (12, 1, [D2], 'm'), (14, 2, P(Ab2), 'a')])
            s.drum(b + k, dict(K='X..x..X.X..x..X.', S='........X.......', Ch='X...............' if k % 2 == 0 else '................', H='x.x.x.x.x.x.x.x.'))
            for st in (0, 6, 8, 14): tk.hit(s.t(b + k, st), 60, 120 if st in (0, 8) else 95, 0.6)
            if k % 2 == 0:
                for m in ([50, 57, 62, 65] if k % 4 == 0 else [51, 58, 63, 67]): ch.hit(s.t(b + k, 0), m, 100, s.d(31.5), sustain=True)
        s.fill(b + 7, 2)
        b += 8
        # shred section over gallop
        for k in range(16):
            r = [D2, D2, Bb2, C3][k % 4]; s.riff(b + k, gal(r)); s.drum(b + k, GAL if k % 8 < 4 else DK)
        s.drum(b, dict(C='X...............')); s.drum(b + 8, dict(C='X...............'))
        run = []
        scale = [62, 63, 66, 67, 69, 70, 72, 74, 75, 78, 79, 81, 82, 84, 86]
        for k in range(16):
            if k % 4 == 3:
                run += [(k * 16, 8, scale[-3 - (k // 4) % 3] + 0, {'bend': 1, 'vib': 0.5}), (k * 16 + 8, 8, scale[-5], {'vib': 0.5})]
            else:
                base = (k * 3) % 8
                for i in range(8):
                    idx = base + ([0, 1, 2, 3, 4, 3, 2, 1][i] if k % 2 == 0 else [4, 3, 2, 1, 0, 1, 2, 3][i]); run.append((k * 16 + i * 2, 2, scale[min(idx + 4, len(scale) - 1)], {}))
        s.phrase(b, run, vel=0.75); s.fill(b + 15, 2)
        b += 16
        for k in range(8):
            r = [D2, D2, Eb2, D2, D2, D2, F2, Fs2][k]; s.riff(b + k, gal(r)); s.drum(b + k, GAL)
        s.drum(b, dict(C='X...............')); s.fill(b + 7, 2)
    body(0); body(N)
    finish(s, N, 'boss', lufs=-10.5, lead_gain=62)
# ================= stingers =================
def victory():
    s = Song(120, 6, seed=41)
    s.fill(0, 0); s.riff(1, [(0, 30, P(D2), 'a')], vel=1.0); s.drum(1, dict(C='X...............', K='X...............', S='X...............'))
    s.phrase(1, [(0, 8, 74, {'bend': 2, 'vib': 0.0}), (8, 24, 81, {'vib': 0.5})])
    out = s.render(); out = out[:, :int(SR * 8.5)]; fade = np.linspace(1, 0, int(SR * 2.0)); out[:, -len(fade):] *= fade
    master(out, f'{OUT}/victory.mp3', lufs=-11, circular=False); print('victory')
def defeat():
    s = Song(70, 5, seed=43); ch = s.inst('choir', 0, 52, 0.6)
    s.slide.add(s.t(0, 0), 3.0, 62, 0.8, 0, 0.6, 50, 2.4, 0.0, 5, 0.2, 0.2); s.slide.add(s.t(1, 8), 2.5, 50, 0.7, 0, 0.6, 49, 1.8, 0.3, 4, 0.3, 0.2)
    s.chord(0, 0, 14, P(D2), 0.9); s.chord(2, 0, 16, P(Eb2), 0.75); s.drum(0, dict(K='X...............', Ch='X...............')); s.drum(2, dict(K='X...............'))
    for m in [50, 53, 57]: ch.hit(s.t(0, 0), m, 90, 4.5, sustain=True)
    for m in [51, 54, 58]: ch.hit(s.t(2, 0), m, 80, 3.5, sustain=True)
    out = s.render(mix=dict(slide=1.0)); out = out[:, :int(SR * 9)]; fade = np.linspace(1, 0, int(SR * 3)); out[:, -len(fade):] *= fade
    master(out, f'{OUT}/defeat.mp3', lufs=-13, circular=False); print('defeat')
if __name__ == '__main__':
    for n in sys.argv[1:]: globals()[n]()
