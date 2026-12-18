# The Spear-Won score. D Dorian for Macedon, E Hijaz for Carthage.
import sys, numpy as np
from score import W, VEL, N, oneshot
from orch import load, SR
OUT = '/home/claude/tactics/music/'
def sh(n, k): return N(n) + k
CH = {  # strings pad (vc low, vc high, vla), harp arpeggio, male + female choir, bass root
    'Dm': dict(pad=['D3', 'A3', 'F4'], arp=['D3', 'A3', 'D4', 'F4', 'A4', 'F4', 'D4', 'A3'], chm=['D3', 'A3'], chf=['A4', 'D5'], root='D2', top=['A4', 'D5', 'F5']),
    'C': dict(pad=['C3', 'G3', 'E4'], arp=['C3', 'G3', 'C4', 'E4', 'G4', 'E4', 'C4', 'G3'], chm=['C3', 'G3'], chf=['G4', 'E5'], root='C2', top=['G4', 'C5', 'E5']),
    'G': dict(pad=['G2', 'D3', 'B3'], arp=['G2', 'D3', 'G3', 'B3', 'D4', 'B3', 'G3', 'D3'], chm=['G2', 'D3'], chf=['B4', 'D5'], root='G1', top=['G4', 'B4', 'D5']),
    'Am': dict(pad=['A2', 'E3', 'C4'], arp=['A2', 'E3', 'A3', 'C4', 'E4', 'C4', 'A3', 'E3'], chm=['A2', 'E3'], chf=['A4', 'C5'], root='A1', top=['A4', 'C5', 'E5']),
    'F': dict(pad=['F2', 'C3', 'A3'], arp=['F2', 'C3', 'F3', 'A3', 'C4', 'A3', 'F3', 'C3'], chm=['F2', 'C3'], chf=['A4', 'C5'], root='F1', top=['A4', 'C5', 'F5']),
}
PROG = ['Dm', 'C', 'G', 'Am', 'Dm', 'G', 'C', 'Dm']
M1 = [('D4', 2), ('A4', 1), ('G4', .5), ('F4', .5), ('E4', 1.5), ('F4', .5), ('G4', 2), ('A4', 1), ('C5', 1), ('B4', 1), ('G4', 1), ('A4', 4)]
M2 = [('D5', 2), ('C5', 1), ('A4', 1), ('B4', 1.5), ('A4', .5), ('G4', 2), ('F4', 1), ('G4', 1), ('E4', 1), ('C4', 1), ('D4', 4)]
def tr(seq, k): return [(sh(n, k) if n else None, d) + tuple(r) for n, d, *r in seq]

def swell_to(w, bar, beat=0.0, vel=0.6, kind='Long'):
    ins = w.L['swell']; f = [x for x in ins.s if kind in x['f']][0]; x = load(f['f'])
    # the crescendo peaks near the end of the sample: start it so the peak lands on the downbeat
    a = np.abs(x).max(0); pk = int(np.argmax(a)) / SR; t = w.t(bar, beat) - pk
    if t >= 0: w.note(ins, 'cym', t, 8, None, vel)

def theme():
    w = W(72, 32, seed=11)
    for blk, (b0, lvl) in enumerate([(1, 0), (9, 1), (17, 2), (25, 3)]):
        for i, c in enumerate(PROG):
            b = b0 + i; C = CH[c]
            # basses and pad everywhere; louder in the middle sections
            cbv = [0.2, 0.42, 0.72, 0.36][lvl] * (0.75 if lvl == 3 and i >= 4 else 1)
            w.x('cb', 'cb', b, 0, 4, C['root'], cbv, g=1.0, att=0.25 if lvl in (0, 3) else 0.05)
            if lvl != 2:
                pv = [0.22, 0.36, 0, 0.3][lvl] * (0.8 if lvl == 3 and i >= 4 else 1)
                w.x('vc', 'vc', b, 0, 4, C['pad'][:2], pv, att=0.5); w.x('vla', 'vla', b, 0, 4, C['pad'][2], pv * 0.9, att=0.5)
            if lvl in (0, 1) or (lvl == 3 and i >= 4):
                hv = [0.42, 0.34, 0, 0.38][lvl]
                for k, n in enumerate(C['arp']): w.x('harp', 'harp', b, k * 0.5, 1.5, n, hv * (1.12 if k == 0 else 1), g=0.9)
            if lvl == 2:
                # tutti: spiccato string ostinato, choir, low brass bed
                top = C['top']; vl = [top[1], top[2], top[1], top[2], top[0], top[2], top[1], top[2]]
                for k, n in enumerate(vl): w.x('vln_spic', 'vln', b, k * 0.5, 0.45, n, 0.62 + (0.12 if k % 4 == 0 else 0))
                for k in range(8): w.x('vla_spic', 'vla', b, k * 0.5, 0.45, C['pad'][2] if k % 2 else sh(C['pad'][2], -12) if N(C['pad'][2]) - 12 >= 48 else C['pad'][2], 0.55 + (0.12 if k % 4 == 0 else 0))
                for k in range(8): w.x('vc_spic', 'vc', b, k * 0.5, 0.45, sh(C['root'], 12), 0.62 + (0.15 if k % 4 == 0 else 0))
                w.x('chm', 'choir', b, 0, 4, C['chm'], 0.7, att=0.25); w.x('chf', 'choir', b, 0, 4, C['chf'], 0.62, att=0.3)
                w.x('tba', 'tba', b, 0, 4, sh(C['root'], 12), 0.6, g=0.8, att=0.1)
            if lvl == 1 and i >= 4: w.x('hns', 'hn', b, 0, 4, [C['pad'][1], C['pad'][2]], 0.38, g=0.8, att=0.6)
            if lvl in (0, 1) and (lvl == 1 or i >= 4): w.x('chf', 'choir', b, 0, 4, C['chf'][1], 0.3 + 0.08 * lvl, att=1.2)
            if lvl == 1 and i >= 4: w.x('chm', 'choir', b, 0, 4, C['chm'], 0.32, att=1.0)
    # melody: aulos (oboe) -> violins -> horns and trombones -> celli and horn -> aulos
    w.line('ob', 'ww', 1, M1 + M2, VEL['mp'], att=0.05)
    w.line('vln', 'vln', 9, tr(M1 + M2, 12), 0.6, att=0.12); w.line('vla', 'vla', 9, M1 + M2, 0.46, att=0.12)
    vc_cm = [('F3', 2), ('A3', 2), ('G3', 2), ('E3', 2), ('D3', 2), ('B2', 2), ('C3', 2), ('E3', 2), ('F3', 2), ('D3', 2), ('D3', 2), ('B2', 2), ('C3', 2), ('G3', 2), ('A3', 2), ('D3', 2)]
    w.line('vc', 'vc', 9, vc_cm, 0.46, att=0.15)
    w.line('hns', 'hn', 17, M1 + M2, 0.9, att=0.05); w.line('tbns', 'tbn', 17, tr(M1 + M2, -12), 0.8, g=0.85, att=0.05)
    w.line('tpt', 'tpt', 21, M2, 0.7, g=0.75, att=0.05)
    w.line('vln', 'vln', 21, tr(M2, 12), 0.75, g=0.8, att=0.06)
    w.line('vc', 'vc', 25, tr(M1, -12), 0.52, att=0.1); w.line('hn', 'hn', 25, M1, 0.5, g=0.8, att=0.1)
    w.x('vln', 'vln', 25, 0, 16, ['A5', 'D6'], 0.3, swell=(1.0, 0.25), att=1.5)
    w.line('ob', 'ww', 29, M2[6:] if False else [('D5', 2), ('C5', 1), ('A4', 1), ('B4', 1.5), ('A4', .5), ('G4', 2), ('F4', 1), ('G4', 1), ('E4', 1), ('C4', 1), ('D4', 4)], 0.4, att=0.05)
    # percussion
    for b in range(1, 33):
        if b <= 8: w.x('frame', 'hand', b, 0, 1, -1, 0.32); w.x('framem', 'hand', b, 2, 1, 0, 0.2); w.x('framem', 'hand', b, 3.5, 1, 0, 0.14)
        elif b <= 16:
            w.x('war', 'drums', b, 0, 1, None, 0.5); w.x('war', 'drums', b, 2, 1, None, 0.36); w.x('frame', 'hand', b, 3, 1, -1, 0.3); w.x('framem', 'hand', b, 3.5, 1, 0, 0.22)
            if b >= 13: w.pat('tenor', 'drums', b, 1, 'X.o.x.o.X.o.x.oo', None, 0.28, step=0.25)
        elif b <= 24:
            w.pat('war', 'drums', b, 1, 'X...x.x.X...x.xx', None, 0.78, step=0.25); w.pat('bd', 'drums', b, 1, 'X.......x.......', None, 0.6, step=0.25)
            w.pat('tenor', 'drums', b, 1, 'xoxoXoxoxoxoXoxx', None, 0.34, step=0.25)
            if b in (23, 24): w.pat('timp', 'timp', b, 1, 'XxxxXxxx', 'D2', 0.62, step=0.5)
        else:
            dv = max(0.18, 0.5 - (b - 25) * 0.05)
            if b <= 28: w.x('war', 'drums', b, 0, 1, None, dv); w.x('war', 'drums', b, 2, 1, None, dv * 0.7)
            else: w.x('frame', 'hand', b, 0, 1, -1, 0.28); w.x('framem', 'hand', b, 2, 1, 0, 0.16)
    w.x('fingcym', 'cym', 1, 0, 1, None, 0.5); w.x('fingcym', 'cym', 5, 0, 1, None, 0.4); w.x('fingcym', 'cym', 29, 0, 1, None, 0.45)
    w.x('timp_cresc', 'timp', 8, 1.0, 3, 'D2', 0.7); w.x('timp', 'timp', 9, 0, 2, 'D2', 0.62); w.x('timp', 'timp', 13, 0, 2, 'D2', 0.55)
    w.x('timp_cresc', 'timp', 16, 0.5, 3.5, 'D2', 0.85); swell_to(w, 17, 0, 0.7)
    w.x('crash', 'cym', 17, 0, 4, None, 0.75); w.x('crash', 'cym', 21, 0, 4, None, 0.62); w.x('timp', 'timp', 17, 0, 2, 'D2', 0.9)
    w.x('gong', 'cym', 25, 0, 4, None, 0.55); w.x('timp', 'timp', 25, 0, 2, 'D2', 0.6)
    return w


def camp():
    # "Watchfires": 3/4, A minor with the old Phrygian close (F to E); lyre, aulos, soft strings
    w = W(84, 40, beats=3, seed=21)
    P = ['Am', 'G', 'F', 'E', 'Am', 'Dm', 'Em', 'Am']
    C = {'Am': ('A1', ['A2', 'E3'], 'C4', ['A3', 'C4', 'E4', 'A4', 'E4', 'C4']), 'G': ('G1', ['G2', 'D3'], 'B3', ['G3', 'B3', 'D4', 'G4', 'D4', 'B3']),
         'F': ('F1', ['F2', 'C3'], 'A3', ['F3', 'A3', 'C4', 'F4', 'C4', 'A3']), 'E': ('E1', ['E2', 'B2'], 'G#3', ['E3', 'G#3', 'B3', 'E4', 'B3', 'G#3']),
         'Dm': ('D2', ['D3', 'A3'], 'F4', ['D3', 'F3', 'A3', 'D4', 'A3', 'F3']), 'Em': ('E1', ['E2', 'B2'], 'G3', ['E3', 'G3', 'B3', 'E4', 'B3', 'G3'])}
    for b in range(1, 41):
        c = P[(b - 1) % 8]; root, pad, top, arp = C[c]; sec = (b - 1) // 8
        lv = [0.5, 0.62, 0.7, 0.66, 0.5][sec]
        ks = [0, 2, 3, 5] if sec in (0, 4) else range(6)
        for k in ks: w.lyre(b, k * 0.5, [arp[k]], vel=0.34 * lv + (0.06 if k == 0 else 0))
        if sec in (1, 3): 
            for k in (0, 1.5): w.x('harp', 'harp', b, k, 2, arp[0 if k == 0 else 3], 0.3)
        w.x('cb_pizz', 'cb', b, 0, 1.5, root if N(root) >= 31 else root, 0.42 * lv)
        if sec >= 1: w.x('vc', 'vc', b, 0, 3, pad, [0, 0.24, 0.3, 0.3, 0.2][sec], att=0.6); w.x('vla', 'vla', b, 0, 3, top, [0, 0.22, 0.28, 0.27, 0.18][sec], att=0.6)
        if sec in (2, 3): w.x('chf', 'choir', b, 0, 3, 'A4' if c in ('Am', 'F', 'Dm') else 'G#4' if c == 'E' else 'G4' if c in ('G', 'Em') else 'A4', 0.22, att=1.0)
        # frame drum: dum . tek tek
        w.x('frame', 'hand', b, 0, 1, -1, 0.3 * lv + 0.08); w.x('framem', 'hand', b, 1.5, 1, 0, 0.16); w.x('framem', 'hand', b, 2, 1, 0, 0.2 * lv + 0.04)
        if b % 2 == 0: w.x('framem', 'hand', b, 2.5, 1, 0, 0.12)
    MEL = [('E5', 1), ('D5', .5), ('C5', .5), ('B4', 1), ('D5', 2), ('B4', 1), ('C5', 1), ('A4', 1), ('F4', 1), ('G#4', 1.5), ('A4', .5), ('B4', 1),
           ('C5', 1.5), ('B4', .5), ('A4', 1), ('A4', 1), ('D5', 1), ('F5', 1), ('E5', 1.5), ('D5', .5), ('B4', 1), ('A4', 3)]
    w.line('fl', 'ww', 9, MEL, 0.5, att=0.06)
    w.line('ob', 'ww', 17, tr(MEL, -12), 0.42, att=0.06)
    w.line('vc', 'vc', 17, [('A3', 3), ('G3', 3), ('F3', 3), ('E3', 3), ('E3', 1.5), ('A3', 1.5), ('F3', 3), ('G3', 3), ('E3', 3)], 0.36, att=0.3)
    w.line('vln', 'vln', 25, MEL, 0.36, att=0.25)
    w.line('fl', 'ww', 33, MEL[:9], 0.38, att=0.06)
    w.x('hns', 'hn', 21, 0, 6, ['E3', 'A3'], 0.32, att=1.2, g=0.7); w.x('hns', 'hn', 29, 0, 6, ['E3', 'B3'], 0.3, att=1.2, g=0.7)
    for b in (1, 9, 17, 25, 33): w.x('fingcym', 'cym', b, 0, 1, None, 0.35)
    return w

def orders():
    # "Your Orders": 4/4, D Dorian, a striding march for the king's men
    w = W(104, 36, seed=31)
    P = ['Dm', 'C', 'Dm', 'G', 'Dm', 'C', 'Am', 'Dm']; PB = ['F', 'C', 'G', 'Dm', 'F', 'C', 'G', 'A']
    CC = dict(CH); CC['A'] = dict(pad=['A2', 'E3', 'C#4'], arp=[], chm=['A2', 'E3'], chf=['A4', 'C#5'], root='A1', top=['A4', 'C#5', 'E5'])
    H = [('D4', 1.5), ('D4', .5), ('A4', 2), ('G4', 1), ('F4', 1), ('E4', 2), ('F4', 1), ('G4', 1), ('A4', 1.5), ('C5', .5), ('B4', 3), ('A4', .5), ('G4', .5),
         ('A4', 1.5), ('A4', .5), ('D5', 2), ('C5', 1), ('B4', .5), ('A4', .5), ('G4', 2), ('C5', 1), ('B4', .5), ('A4', .5), ('E4', 2), ('D4', 4)]
    HB = [('C5', 2), ('A4', 2), ('G4', 1.5), ('E4', .5), ('C5', 2), ('B4', 2), ('D5', 2), ('A4', 4), ('C5', 2), ('A4', 1), ('C5', 1), ('G4', 2), ('E4', 2), ('D4', 2), ('B4', 2), ('C#5', 2), ('E5', 2)]
    for b in range(1, 37):
        sec = 0 if b <= 4 else 1 if b <= 12 else 2 if b <= 20 else 3 if b <= 28 else 4
        c = (PB if sec == 3 else P)[(b - 5) % 8 if b > 4 else 0]; C = CC[c]; r = C['root']
        # low strings: driving eighths with a lift on the last two
        for k in range(8): w.x('vc_spic', 'vc', b, k * 0.5, 0.45, sh(r, 12) if k not in (6,) else sh(r, 19), 0.58 + (0.16 if k in (0, 4) else 0))
        for k in (0, 2, 3): w.x('cb_spic', 'cb', b, k * 1.0, 0.8, sh(r, 12) if N(r) < 33 else r, 0.66)
        if sec >= 1 and sec != 4:
            top = C['top']; seq = [top[1], top[0], top[2], top[0]] * 4
            for k, n in enumerate(seq): w.x('vln_spic', 'vln', b, k * 0.25, 0.22, n, 0.44 + (0.18 if k % 4 == 0 else 0))
            for k in range(8): w.x('vla_spic', 'vla', b, k * 0.5, 0.45, C['pad'][2], 0.45 + (0.12 if k % 2 == 0 else 0))
        if sec in (2, 3): w.x('chm', 'choir', b, 0, 4, C['chm'], 0.62, att=0.2); w.x('chf', 'choir', b, 0, 4, C['chf'], 0.55, att=0.25)
        if sec in (2, 3): w.x('tba', 'tba', b, 0, 4, sh(r, 12), 0.5, g=0.8, att=0.08)
        if sec == 4: w.x('chm', 'choir', b, 0, 4, C['chm'], 0.4 + 0.04 * (b - 29), att=0.6); w.x('vc', 'vc', b, 0, 4, C['pad'][:2], 0.4, att=0.3)
        # drums
        if sec == 0: w.pat('war', 'drums', b, 1, 'X...x...X.x.x...', None, 0.66); w.pat('tenor', 'drums', b, 1, 'o.o.o.o.o.o.oooo', None, 0.3)
        else:
            w.pat('war', 'drums', b, 1, 'X..xX...X..xX.x.' if sec != 4 else 'X.......X.......', None, 0.74 if sec != 4 else 0.5)
            w.pat('bd', 'drums', b, 1, 'X.......X.......', None, 0.55 if sec != 4 else 0.4)
            if sec != 4: w.pat('tenor', 'drums', b, 1, 'x.oox.o.x.oox.oo', None, 0.36)
        if b in (4, 12, 20, 28): w.pat('tenor', 'drums', b, 1, '........xoxoXxXX', None, 0.5)
        if b % 2 == 0 and sec in (0, 1): w.x('hns_stac', 'hn', b, 0, 0.5, C['pad'][1:] , 0.75); w.x('tbns_stac', 'tbn', b, 0, 0.5, sh(r, 12), 0.75)
    w.line('hns', 'hn', 5, H, 0.84, att=0.04)
    w.line('tpt', 'tpt', 13, tr(H, 12), 0.68, g=0.7, att=0.03); w.line('hns', 'hn', 13, H, 0.86, att=0.04); w.line('tbns', 'tbn', 13, tr(H, -12), 0.74, g=0.85, att=0.04)
    w.line('vln', 'vln', 21, tr(HB, 0), 0.7, att=0.08); w.line('hns', 'hn', 21, tr(HB, -12), 0.7, att=0.06); w.line('vc', 'vc', 21, tr(HB, -24), 0.62, att=0.08)
    for b in (5, 13, 21): w.x('crash', 'cym', b, 0, 4, None, 0.66); w.x('timp', 'timp', b, 0, 2, 'D2', 0.85)
    w.x('timp_cresc', 'timp', 35, 2, 6, 'D2', 0.8); swell_to(w, 37 if False else 36, 3.9, 0.5, 'Median')
    w.x('gong', 'cym', 29, 0, 4, None, 0.45)
    return w

def carthage():
    # "The Shophet's Fleet": 7/8 (2+2+3), E Hijaz; aulos, frame drums, low brass, choir
    w = W(111, 44, beats=7, unit=8, seed=41)
    OBM = [('E4', 2), ('F4', 2), ('G#4', 3), ('A4', 2), ('G#4', 1), ('F4', 1), ('E4', 3), ('B4', 2), ('C5', 2), ('B4', 1), ('A4', 1), ('G#4', 1), ('A4', 2), ('G#4', 2), ('F4', 1), ('E4', 2),
           ('E5', 2), ('D5', 1), ('C5', 1), ('B4', 3), ('C5', 2), ('B4', 1), ('A4', 1), ('G#4', 3), ('A4', 1), ('B4', 1), ('C5', 2), ('B4', 1), ('A4', 1), ('G#4', 1), ('F4', 2), ('E4', 5)]
    harp = ['E3', 'G#3', 'B3', 'E4', 'F4', 'E4', 'B3']
    for b in range(1, 45):
        sec = min(5, (b - 1) // 8)
        alt = (b - 1) % 4 == 3  # every fourth bar leans on F: the Phrygian semitone
        w.x('cb', 'cb', b, 0, 7, 'F2' if alt else 'E2', [0.3, 0.38, 0.5, 0.62, 0.36, 0.3][sec], att=0.1)
        w.x('vc_trem', 'vc', b, 0, 7, ['E3', 'B3'] if not alt else ['F3', 'C4'], [0.22, 0.26, 0.36, 0.5, 0.26, 0.2][sec], att=0.15)
        if sec != 3:
            for k, n in enumerate(harp): w.x('harp', 'harp', b, k, 1.2, ('F3' if n == 'E3' else n) if alt else n, 0.34 + (0.08 if k in (0, 2, 4) else 0))
        # darbuka-style frame drums in 2+2+3
        w.pat('frame', 'hand', b, 1, 'X.x.X..', lambda k, i: -1 if i in (0, 4) else 0, 0.42, step=1.0)
        w.pat('framem', 'hand', b, 1, '.o.o.oo', 0, 0.3, step=1.0)
        if sec >= 1: w.x('war', 'drums', b, 0, 1, None, 0.55 + 0.1 * (sec == 3)); w.x('war', 'drums', b, 4, 1, None, 0.42)
        if sec == 3: w.pat('tenor', 'drums', b, 1, 'xoxoxox', None, 0.32, step=1.0); w.x('bd', 'drums', b, 0, 1, None, 0.5)
        if sec in (2, 3, 4) and (b - 1) % 4 == 0: w.x('chm', 'choir', b, 0, 28, ['E3', 'B3'], [0, 0, 0.42, 0.6, 0.36][sec], att=1.5)
        if sec == 3: w.x('chf', 'choir', b, 0, 7, ['B4', 'C5'] if not alt else ['C5', 'D5'], 0.4, att=0.5)
        if sec >= 2 and alt: w.x('tbns', 'tbn', b, 0, 7, ['E2', 'F2'] if False else ['F2', 'C3'], 0.55, att=0.3); w.x('tba', 'tba', b, 0, 7, 'F2', 0.45, att=0.3)
        if sec >= 2 and (b - 1) % 4 == 0: w.x('tbns_stac', 'tbn', b, 0, 1, ['E2', 'B2'], 0.8); w.x('timp', 'timp', b, 0, 2, 'E2', 0.65)
    def orn(bar, seq, inst, bus, vel, k=0):
        # aulos turns: a quick upper-neighbour grace before long notes
        b = 0.0
        for n, d in seq:
            if d >= 2 and n: w.x(inst, bus, bar, b - 0.22, 0.2, sh(n, k + 1), vel * 0.7)
            b += d
        w.line(inst, bus, bar, tr(seq, k), vel, att=0.03)
    orn(9, OBM, 'ob', 'ww', 0.55)
    w.line('vln', 'vln', 17, tr(OBM, 12), 0.55, att=0.08); w.line('vla', 'vla', 17, OBM, 0.46, att=0.08)
    w.line('hns', 'hn', 25, tr(OBM, -12), 0.82, att=0.05); w.line('tbns', 'tbn', 25, tr(OBM, -24), 0.7, att=0.05, g=0.8); w.line('vln', 'vln', 25, tr(OBM, 12), 0.62, att=0.08)
    orn(33, OBM[:9], 'ob', 'ww', 0.45)
    for b in (1, 17, 33): w.x('gong', 'cym', b, 0, 4, None, 0.42)
    w.x('crash', 'cym', 25, 0, 4, None, 0.6)
    for b in range(1, 45, 2): w.x('fingcym', 'cym', b, 4, 1, None, 0.25)
    return w

def boss():
    # "Single Combat": 4/4, C minor with a G major dominant; ostinati, full choir, war drums
    w = W(148, 48, seed=51)
    P = ['Cm', 'Ab', 'Fm', 'G']
    C = {'Cm': ('C2', ['C3', 'G3'], ['G4', 'C5', 'Eb5'], ['C3', 'G3'], ['G4', 'Eb5']), 'Ab': ('Ab1', ['Ab2', 'Eb3'], ['Ab4', 'C5', 'Eb5'], ['Ab2', 'Eb3'], ['Ab4', 'C5']),
         'Fm': ('F1', ['F2', 'C3'], ['Ab4', 'C5', 'F5'], ['F2', 'C3'], ['Ab4', 'C5']), 'G': ('G1', ['G2', 'D3'], ['G4', 'B4', 'D5'], ['G2', 'D3'], ['G4', 'B4'])}
    B1 = [('C4', 2), ('Eb4', 1), ('D4', 1), ('C4', 1.5), ('G3', .5), ('Ab3', 2), ('F3', 1), ('G3', 1), ('Ab3', 1), ('C4', 1), ('B3', 3), ('G3', 1),
          ('C4', 1), ('D4', 1), ('Eb4', 1.5), ('F4', .5), ('G4', 2), ('Ab4', 1), ('G4', 1), ('C5', 1), ('Ab4', 1), ('G4', 1.5), ('F4', .5), ('Eb4', 1), ('C4', 1), ('B3', 1), ('D4', 1)]
    for b in range(1, 49):
        sec = (b - 1) // 8; c = P[(b - 1) % 4]; r, pad, top, chm, chf = C[c]
        if sec != 3:
            seq = [top[0], top[1], top[2], top[1]] * 4
            for k, n in enumerate(seq): w.x('vln_spic', 'vln', b, k * 0.25, 0.22, n, 0.5 + (0.18 if k % 4 == 0 else 0))
            for k in range(16): w.x('vla_spic', 'vla', b, k * 0.25, 0.22, pad[1] if k % 2 else sh(pad[1], 12), 0.44 + (0.14 if k % 4 == 0 else 0))
        for k in range(8): w.x('vc_spic', 'vc', b, k * 0.5, 0.45, sh(r, 12), 0.62 + (0.16 if k in (0, 3, 6) else 0))
        for k in (0, 1.5, 3): w.x('cb_spic', 'cb', b, k, 0.6, sh(r, 12) if N(r) < 33 else r, 0.7)
        if sec in (1, 2, 4): w.x('chm', 'choir', b, 0, 4, chm, 0.72, att=0.12); w.x('chf', 'choir', b, 0, 4, chf, 0.66, att=0.15)
        if sec == 3: w.x('chm', 'choir', b, 0, 4, chm, 0.55, att=0.3); w.x('chf', 'choir', b, 0, 4, chf, 0.5, att=0.4); w.x('vc', 'vc', b, 0, 4, pad, 0.5, att=0.2)
        if sec in (1, 2, 4): w.x('tba', 'tba', b, 0, 4, sh(r, 12), 0.55, att=0.05, g=0.85)
        w.pat('war', 'drums', b, 1, 'X.xxX.x.X.xxX.xx' if sec != 3 else 'X.......X..x....', None, 0.8 if sec != 3 else 0.62)
        w.pat('bd', 'drums', b, 1, 'X...X...X...X...', None, 0.6 if sec != 3 else 0.4)
        if sec not in (3,): w.pat('tenor', 'drums', b, 1, 'xoxxxoxxxoxxXoXX', None, 0.34)
        if b % 4 == 0: w.pat('timp', 'timp', b, 1, '........XxXxXXXX', sh(r, 12) if N(r) + 12 <= 50 else r, 0.6, step=0.25)
        if sec in (0, 5) and b % 2 == 1: w.x('hns_stac', 'hn', b, 0, 0.4, pad, 0.85); w.x('tbns_stac', 'tbn', b, 0, 0.4, sh(r, 12), 0.85)
    w.line('hns', 'hn', 9, B1, 0.9, att=0.03); w.line('tbns', 'tbn', 9, tr(B1, -12), 0.82, att=0.03, g=0.85)
    w.line('tpt', 'tpt', 17, tr(B1, 12), 0.72, att=0.02, g=0.7); w.line('hns', 'hn', 17, B1, 0.92, att=0.03); w.line('vln', 'vln', 17, tr(B1, 12), 0.7, att=0.06)
    w.line('vc', 'vc', 25, B1, 0.6, att=0.06)
    w.line('tpt', 'tpt', 33, tr(B1, 12), 0.8, att=0.02, g=0.75); w.line('vln', 'vln', 33, tr(B1, 12), 0.78, att=0.05); w.line('hns', 'hn', 33, B1, 0.95, att=0.03); w.line('tbns', 'tbn', 33, tr(B1, -12), 0.85, att=0.03, g=0.85)
    for b in (1, 9, 17, 33, 41): w.x('crash', 'cym', b, 0, 4, None, 0.72)
    w.x('gong', 'cym', 25, 0, 4, None, 0.6); swell_to(w, 33, 0, 0.6, 'Median'); w.x('timp_cresc', 'timp', 32, 0, 4, 'C2', 0.85)
    return w

def victory():
    w = W(92, 4, tail=5, seed=61)
    w.line('tpt', 'tpt', 1, [('A4', .5), ('A4', .25), ('A4', .25), ('D5', 1), ('E5', .5), ('F#5', .5), ('A5', 1.5), ('F#5', .5), ('A5', 4)], 0.85, att=0.02)
    w.line('hns', 'hn', 1, [('D4', .5), ('D4', .25), ('D4', .25), ('F#4', 1), ('A4', 1), ('D5', 2), ('D4', 4)], 0.88, att=0.03)
    w.line('tbns', 'tbn', 1, [('D3', 2), ('A3', 2), ('D3', 4)], 0.8, att=0.05)
    w.x('chm', 'choir', 2, 0, 6, ['D3', 'A3'], 0.75, att=0.3); w.x('chf', 'choir', 2, 0, 6, ['F#4', 'A4', 'D5'], 0.7, att=0.35)
    w.x('vln_trem', 'vln', 1, 0, 3, ['D5', 'F#5', 'A5'], 0.6, att=0.4); w.x('vln', 'vln', 2, 0, 6, ['A5', 'D6'], 0.7, att=0.1)
    w.x('vc', 'vc', 2, 0, 6, ['D3', 'A3'], 0.75, att=0.08); w.x('cb', 'cb', 2, 0, 6, 'D2', 0.75, att=0.08); w.x('vla', 'vla', 2, 0, 6, 'F#4', 0.6)
    w.x('timp_cresc', 'timp', 1, 0, 4, 'D2', 0.85); w.x('timp', 'timp', 2, 0, 2, 'D2', 0.95); w.x('crash', 'cym', 2, 0, 4, None, 0.85); w.x('war', 'drums', 2, 0, 1, None, 0.9); w.x('bd', 'drums', 2, 0, 1, None, 0.85)
    return w

def defeat():
    w = W(64, 4, tail=4, seed=71)
    w.x('gong', 'cym', 1, 0, 4, None, 0.55); w.x('cb', 'cb', 1, 0, 9, 'D2', 0.42, att=0.5); w.x('vc', 'vc', 1, 0, 9, ['D3', 'A3'], 0.36, att=0.8)
    w.x('vla', 'vla', 1, 0, 4, 'F4', 0.3, att=0.6); w.x('vla', 'vla', 2, 0, 5, 'E4', 0.26); w.x('hns', 'hn', 2, 0, 6, ['A3', 'D4'], 0.34, att=1.0, g=0.8)
    w.line('ob', 'ww', 1, [('A4', 1.5), ('G4', .5), ('F4', 1), ('E4', 1), ('F4', 1), ('E4', .5), ('D4', .5), ('C#4', 1), ('D4', 5)], 0.48, att=0.06)
    w.x('timp', 'timp', 1, 0, 2, 'D2', 0.5); w.x('war', 'drums', 1, 0, 1, None, 0.45)
    return w


def war():
    # "The Island": War mode. 6/8, A minor over the Andalusian cadence, oboe as the aulos, harp and lyre as the kithara.
    w = W(66, 32, beats=6, unit=8, seed=47)
    V = {
        'Am': dict(root='A1', pad=['A2', 'E3', 'C4'], arp=['A2', 'E3', 'A3', 'C4', 'A3', 'E3'], top=['A4', 'C5', 'E5'], chm=['A2', 'E3'], chf=['A4', 'C5']),
        'G': dict(root='G1', pad=['G2', 'D3', 'B3'], arp=['G2', 'D3', 'G3', 'B3', 'G3', 'D3'], top=['G4', 'B4', 'D5'], chm=['G2', 'D3'], chf=['G4', 'B4']),
        'F': dict(root='F1', pad=['F2', 'C3', 'A3'], arp=['F2', 'C3', 'F3', 'A3', 'F3', 'C3'], top=['F4', 'A4', 'C5'], chm=['F2', 'C3'], chf=['A4', 'C5']),
        'E': dict(root='E1', pad=['E2', 'B2', 'G#3'], arp=['E2', 'B2', 'E3', 'G#3', 'E3', 'B2'], top=['G#4', 'B4', 'E5'], chm=['E2', 'B2'], chf=['G#4', 'B4']),
        'Dm': dict(root='D2', pad=['D2', 'A2', 'F3'], arp=['D2', 'A2', 'D3', 'F3', 'D3', 'A2'], top=['F4', 'A4', 'D5'], chm=['D2', 'A2'], chf=['A4', 'D5']),
    }
    P = ['Am', 'G', 'F', 'E', 'Am', 'Dm', 'E', 'Am']
    M = [('E5', 3), ('D5', 1), ('C5', 2), ('B4', 3), ('A4', 1), ('G4', 2), ('A4', 2), ('C5', 1), ('B4', 1), ('A4', 2), ('G#4', 4), ('A4', 1), ('B4', 1),
         ('C5', 3), ('B4', 1), ('A4', 2), ('F5', 2), ('E5', 1), ('D5', 1), ('C5', 2), ('B4', 2), ('C5', 1), ('B4', 1), ('G#4', 2), ('A4', 6)]
    CTR = [('A3', 6), ('B3', 6), ('C4', 6), ('B3', 6), ('E4', 6), ('D4', 6), ('E4', 3), ('D4', 3), ('C4', 6)]
    for b in range(1, 33):
        sec = (b - 1) // 8; c = P[(b - 1) % 8]; C = V[c]; r = C['root']
        # harp in running eighths throughout: this is the thread the loop hangs on
        hv = [0.5, 0.42, 0.36, 0.48][sec]
        for k, n in enumerate(C['arp']): w.x('harp', 'harp', b, k, 2.5, n, hv * (1.15 if k in (0, 3) else 1), g=0.85)
        if sec in (0, 3): w.lyre(b, 0, C['pad'][1:] + [C['top'][0]], vel=0.42, g=0.7); w.lyre(b, 3, C['pad'][1:], vel=0.3, g=0.6)
        # bass: pizzicato in the quiet sections, bowed in the full ones
        if sec in (0, 3): w.x('cb_pizz', 'cb', b, 0, 2, r if N(r) >= 28 else sh(r, 12), 0.6); w.x('cb_pizz', 'cb', b, 3, 2, sh(r, 7) if N(r) + 7 <= 52 else r, 0.45)
        else: w.x('cb', 'cb', b, 0, 6, r if N(r) >= 28 else sh(r, 12), 0.5 if sec == 1 else 0.66, att=0.12)
        # string pad
        pv = [0.26, 0.4, 0.46, 0.3][sec]
        w.x('vc', 'vc', b, 0, 6, C['pad'][:2], pv, att=0.35); w.x('vla', 'vla', b, 0, 6, C['pad'][2], pv * 0.9, att=0.4)
        # frame drum and tambourine in 6/8
        if sec == 0: w.pat('frame', 'hand', b, 1, 'X.....x..x..', None, 0.42, step=0.5)
        elif sec == 3: w.pat('frame', 'hand', b, 1, 'X..x..x.....', None, 0.38, step=0.5)
        else:
            w.pat('frame', 'hand', b, 1, 'X..x.xX..x.x', None, 0.5 if sec == 1 else 0.6, step=0.5)
            w.pat('tamb', 'hand', b, 1, '..x..x..x..x', None, 0.3 if sec == 1 else 0.38, step=0.5)
        if sec == 2:
            top = C['top']
            for k in range(6): w.x('vln_spic', 'vln', b, k, 0.9, top[1] if k % 3 else top[0], 0.5 + (0.14 if k in (0, 3) else 0))
            for k in range(6): w.x('vla_spic', 'vla', b, k, 0.9, C['pad'][2], 0.44 + (0.12 if k in (0, 3) else 0))
            w.x('chm', 'choir', b, 0, 6, C['chm'], 0.56, att=0.3); w.x('chf', 'choir', b, 0, 6, C['chf'], 0.5, att=0.35)
            w.x('timp', 'timp', b, 0, 3, r if N(r) >= 38 else sh(r, 12) if N(r) + 12 <= 55 else r, 0.6); w.pat('war', 'drums', b, 1, 'X.....X..x..', None, 0.55, step=0.5)
            w.x('tbns', 'tbn', b, 0, 6, sh(r, 12), 0.42, g=0.8, att=0.15)
        if b in (8, 16, 24): w.pat('frame', 'hand', b, 1, '......x.xxXX', None, 0.5, step=0.5)
    # the aulos: the oboe sings the island's tune; strings take it up; then the horns; flute and oboe close it
    w.line('ob', 'ww', 1, [(None, 12)] + M[:12], 0.56, att=0.05)
    w.line('vln', 'vln', 9, M, 0.6, att=0.1); w.line('vc', 'vc', 9, CTR, 0.48, att=0.15); w.line('ob', 'ww', 13, [('E5', 6), ('D5', 6), ('C5', 6), ('B4', 6)], 0.4, att=0.2)
    w.line('hns', 'hn', 17, tr(M, -12), 0.76, att=0.05); w.line('vln', 'vln', 17, M, 0.62, att=0.08)
    w.line('fl', 'ww', 25, tr(M[:12], 12), 0.44, att=0.06); w.line('ob', 'ww', 29, M[12:], 0.46, att=0.05)
    for b in (9, 17): w.x('fingcym', 'cym', b, 0, 6, None, 0.5)
    w.x('crash', 'cym', 17, 0, 6, None, 0.5); w.x('timp_roll', 'timp', 16, 3, 3, 'E2', 0.55)
    return w

if __name__ == '__main__':
    which = sys.argv[1:] or ['theme']
    for name in which:
        w = globals()[name]()
        w.finish_lyre()
        if name in ('victory', 'defeat'): oneshot(w, OUT + name + '.mp3', lufs=-14.0); print(name, 'stinger'); continue
        path, mix = w.render(OUT + name + '.mp3', lufs=-15.0)
        print(name, round(w.LEN, 5), 's')
