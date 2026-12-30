"""Adds up what war_probe.gd, story_probe.gd and untold_probe.gd print. Usage: probe_sum.py war|story|untold|forks|luceria|vesuvius <file of lines>"""
import collections, json, statistics as st, sys

kind, path = sys.argv[1], sys.argv[2]
rows = [json.loads(l.split(" ", 1)[1]) for l in open(path)]
med = lambda v: st.median(v) if v else 0
by = collections.OrderedDict()

if kind == "untold":
    for r in sorted(rows, key=lambda r: (":" in r["key"], r["diff"])): by.setdefault((r["key"] if ":" in r["key"] else "story", r["diff"]), []).append(r)
    by[("all", "")] = rows
    s = lambda v, k: sum(r[k] for r in v)
    print("companies nobody gave an order to. Lost: broke or fell in their own go, and in the enemy's turn after it")
    print(f"{'':20}{'games':>6}{'won':>5}{'turns':>6}{'left alone':>11}{'marched':>8}{'struck':>7}{'dealt':>7}{'took back':>10}{'lost, own':>10}{'his turn':>9}{'per 100':>8}{'strength lost':>14}{'hurt, went on':>14}{'over water':>11}{'ended alone':>12}")
    for k, v in by.items():
        print(f"{k[0] + ' ' + str(k[1]):20}{len(v):6}{s(v, 'win'):5}{med([r['turns'] for r in v]):6.0f}{s(v, 'left'):11}{s(v, 'went'):8}{s(v, 'struck'):7}{s(v, 'dealt'):7.0f}{s(v, 'took'):10.0f}{s(v, 'own'):10}{s(v, 'his'):9}"
              f"{100 * (s(v, 'own') + s(v, 'his')) / max(1, s(v, 'left')):8.2f}{s(v, 'cost'):14.0f}{s(v, 'hurt_on'):14}{s(v, 'wet'):11}{s(v, 'alone'):12}")
    print("\nthe red line about Menon, as each turn ended. Bad: he fell, or lost over half of the strength he had")
    print(f"{'':20}{'turns':>6}{'red':>5}{'and bad':>8}{'he fell':>8}{'lost under a tenth':>19}{'softer':>7}{'and bad':>8}{'bad turns':>10}{'red caught':>11}{'any caught':>11}{'he fell, in all':>16}{'red caught':>11}")
    for k, v in by.items():
        w = [x for r in v for x in r["warn"]]
        bad = lambda x: x["fell"] or x["lost"] > x["hp"] / 2
        red, soft = [x for x in w if x["said"] == "could"], [x for x in w if x["said"] == "soft"]
        B, F = [x for x in w if bad(x)], [x for x in w if x["fell"]]
        print(f"{k[0] + ' ' + str(k[1]):20}{len(w):6}{len(red):5}{sum(map(bad, red)):8}{sum(x['fell'] for x in red):8}{sum(x['lost'] < x['hp'] / 10 for x in red):19}{len(soft):7}{sum(map(bad, soft)):8}{len(B):10}"
              f"{sum(x['said'] == 'could' for x in B):11}{sum(x['said'] != '' for x in B):11}{len(F):16}{sum(x['said'] == 'could' for x in F):11}")
    sys.exit()

if kind == "luceria":
    for r in sorted(rows, key=lambda r: (["good", "blind", "stubborn", "off"].index(r["how"]), r["diff"])):
        by.setdefault((r["how"], r["diff"]), []).append(r)
    print("share of our blows that he was ready for, had just turned from, or neither, and the harm a blow of each did")
    print(f"{'':18}{'armies':>7}{'first try':>10}{'in the end':>11}{'turns':>7}{'lost':>6}{'slain':>7}{'turned':>7}{'ready':>12}{'turned from':>13}{'neither':>12}{'Papirius fell':>15}")
    for k, v in by.items():
        first = [r for r in v if r["try"] == 1]
        camps = lambda q: {(r["camp"], r.get("shift", 0)) for r in q}
        blows = max(1, sum(x[0] for r in v for x in r["fell"].values()))
        part = lambda a: f"{100 * sum(r['fell'][a][0] for r in v) / blows:.0f}% at {sum(r['fell'][a][1] for r in v) / max(1, sum(r['fell'][a][0] for r in v)):.0f}"
        print(f"{k[0] + ' ' + str(k[1]):18}{len(first):7}{sum(r['win'] for r in first):10}{sum(r['win'] for r in v):11}{med([r['turns'] for r in v]):7.0f}{sum(r['lost'] for r in v) / len(v):6.1f}{sum(r['slain'] for r in v) / len(v):7.1f}"
              f"{sum(len(r['kinds']) - 1 for r in v) / len(v):7.1f}{part('ready'):>12}{part('bare'):>13}{part('else'):>12}{sum(r['boss'] > 0 for r in v):15}")
    sys.exit()

if kind == "vesuvius":
    for r in sorted(rows, key=lambda r: (["good", "spare", "blind", "spear"].index(r["how"]), r["diff"])): by.setdefault((r["how"], r["diff"]), []).append(r)
    print("first: won at the first try. how the vow ended, and of those how many were won")
    print(f"{'':12}{'armies':>7}{'first':>7}{'ever':>6}{'turns':>12}{'lost':>6}{'slain':>6}{'leads':>6}{'rides':>6}  {'taken':>9}{'(wing)':>7}{'dead':>9}{'spoiled':>9}{'none':>9}{'on turn':>8}{'lied':>5}{'ms':>6}")
    for k, v in by.items():
        one = [r for r in v if r["try"] == 1]
        ts = sorted(r["turns"] for r in v) or [0]
        def end(*e):
            q = [r for r in v if r["vow"] in e]
            return f"{sum(r['win'] for r in q)}/{len(q)}"
        print(f"{k[0] + ' ' + str(k[1]):12}{len(one):7}{100 * sum(r['win'] for r in one) / max(1, len(one)):6.0f}%{100 * sum(r['win'] for r in v) / max(1, len(one)):5.0f}%"
              f"{f'{med(ts):.0f} ({ts[len(ts) // 10]}-{ts[-1 - len(ts) // 10]})':>12}{st.mean(r['lost'] for r in v):6.1f}{st.mean(r['slain'] for r in v):6.1f}{st.mean(r['swaps'] for r in v):6.1f}{st.mean(r['rides'] for r in v):6.1f}"
              f"  {end('taken'):>9}{sum(r['wing'] for r in v if r['vow'] == 'taken'):7}{end('dead'):>9}{end('spoiled'):>9}{end('', 'fell'):>9}{med([r['vow_t'] for r in v if r['vow_t']]):8.0f}{sum(r['lied'] for r in v):5}{max(r['slow'] for r in v):6}")
    for k, v in by.items():
        tot = collections.Counter()
        for r in v:
            for a, n in r["why"]["B"].items(): tot[a] += n
        who = collections.Counter(f"{a[0]} {a[1]}" for r in v for a in r["at"])
        print(f"{k[0] + ' ' + str(k[1]):12} rode at: " + ", ".join(f"{a} {n}" for a, n in who.most_common(12)))
        print(f"{k[0] + ' ' + str(k[1]):12} off his bar a battle: " + ", ".join(f"{a} {n / len(v):.0f}" for a, n in tot.most_common(8)))
    sys.exit()

if kind == "forks":
    for r in sorted(rows, key=lambda r: (["good", "loose", "still", "hold"].index(r["how"]), r["diff"])): by.setdefault((r["how"] + {"0": " tarentum", "1": " neapolis"}.get(r.get("road"), ""), r["diff"]), []).append(r)
    print("first: won at the first try. ever: won within the tries. traps: how many trees came down on none, one, two, three")
    print(f"{'':20}{'armies':>7}{'first':>7}{'ever':>6}{'tries':>6}{'turns':>12}{'out':>5}{'laid':>5}{'slain':>6}{'we lost':>8}{'leads':>6}{'traps 0/1/2/3 a battle':>24}{'found':>6}{'our bar':>8}  battles lost by")
    for k, v in by.items():
        one = [r for r in v if r["try"] == 1]
        won = [r for r in v if r["win"]]
        T = [t for r in v for t in r["traps"]]
        ts = sorted(r["turns"] for r in won) or [0]
        why = collections.Counter("got out" if r["out"] >= 5 else "broke" if r["turns"] <= 30 else "never ended" for r in v if not r["win"])
        print(f"{k[0] + ' ' + str(k[1]):20}{len(one):7}{100 * sum(r['win'] for r in one) / max(1, len(one)):6.0f}%{100 * len(won) / max(1, len(one)):5.0f}%{med([r['try'] for r in won]):6.1f}"
              f"{f'{med(ts):.0f} ({ts[len(ts) // 10]}-{ts[-1 - len(ts) // 10]})':>12}{st.mean(r['out'] for r in v):5.1f}{st.mean(r['laid'] for r in v):5.1f}{st.mean(r['slain'] for r in v):6.1f}{st.mean(r['lost'] for r in v):8.1f}{st.mean(r['swaps'] for r in v):6.1f}"
              f"{' / '.join(f'{sum(t == n for t in T) / len(v):.1f}' for n in range(4)):>24}{st.mean(r['found'] for r in v):6.1f}{med([r['bar'][0] for r in won]):8.0f}  " + ", ".join(f"{a} {b}" for a, b in why.most_common()))
    print(f"\nthe longest his whole turn took: {max(r['slow'] for r in rows)} ms")
    sys.exit()

if kind == "war":
    blind = [r for r in rows if r["blind"]]
    rows = [r for r in rows if not r["blind"]]
    for r in rows: by.setdefault((r["p"], r["f"], r["size"], r["diff"]), []).append(r)
    each = lambda v, k: collections.Counter({a: sum(r[k].get(a, 0) for r in v) for a in {a for r in v for a in r[k]}})
    ruins = lambda r: sum(r["ruined"].values())
    line = lambda c, n: ", ".join(f"{a} {b} ({100 * b / max(1, n):.0f}%)" for a, b in c.most_common()) or "none"
    print(f"{'war':22}{'n':>3}{'won':>5}{'seats':>6}{'met':>5}{'turns':>6}{'taken':>6}{'busy%':>6}{'free left':>10}{'schemes':>8}{'ruined':>7}{'off':>5}{'we broke':>9}{'he broke':>9}{'leads':>6}  how it ended")
    for k, v in by.items():
        why = collections.Counter(("won " if r["win"] else "lost ") + r["why"] if r["over"] else "still going" for r in v)
        busy = 100 * sum(r["take_turns"] for r in v) / max(1, sum(r["turns"] for r in v))
        print(f"{k[0]+' v '+k[1]+' '+k[2]+' '+str(k[3]):22}{len(v):3}{sum(r['win'] for r in v):5}{med([r['caps'] for r in v]):6.0f}{med([r['met'] for r in v]):5.0f}"
              f"{med([r['turns'] for r in v]):6.0f}{med([r['takes'] for r in v]):6.0f}{busy:6.0f}{100*sum(r['free_left'] for r in v)/max(1,sum(r['free'] for r in v)):9.0f}%"
              f"{med([sum(r['begun'].values()) for r in v]):8.0f}{med([ruins(r) for r in v]):7.0f}{med([sum(r['off'].values()) for r in v]):5.0f}{med([r['broke']['A'] for r in v]):9.0f}{med([r['broke']['B'] for r in v]):9.0f}{med([r['leads'] for r in v]):6.0f}  "
              + ", ".join(f"{a} {b}" for a, b in why.most_common()))
    wins = [r for r in rows if r["win"]]
    print(f"\n{len(rows)} wars, {len(wins)} won, by killing the last company {sum(r['why']=='army' for r in wins)}, still going {sum(not r['over'] for r in rows)}, stalled {sum(r['stall'] for r in rows)}, "
          f"median {med([r['ms'] for r in rows])/1000:.0f} s a war")
    print("how a war ended:", line(collections.Counter(("won " if r["win"] else "lost ") + r["why"] for r in rows if r["over"]), len(rows)))
    n = sum(sum(r["begun"].values()) for r in rows)
    print(f"schemes begun {n}:", line(each(rows, "begun"), n))
    print("ruined, by which way:", line(each(rows, "ruined"), sum(ruins(r) for r in rows)))
    print("come off:", line(each(rows, "off"), n), " let go:", sum(r["dropped"] for r in rows), " named:", sum(r["named"] for r in rows))
    c = collections.defaultdict(collections.Counter)
    for r in rows:
        for w in r["ways"]: c[w[0]][w[2] or "unfinished"] += 1
    for k, v in sorted(c.items()): print(f"  {k:8}", line(v, sum(v.values())))
    print(f"armies broken: ours {sum(r['broke']['A'] for r in rows)}, his {sum(r['broke']['B'] for r in rows)}, {sum(sum(r['broke'].values()) for r in rows) / max(1, len(rows)):.1f} a war. Second winds called: {sum(r['wind'] for r in rows)}")
    if "quiet" in rows[0]:
        n = max(1, len(rows))
        print(f"an army broken after turn 10 in {sum(r['big'] > 0 for r in rows)} wars of {n}. Turns with no blow struck between the two: {med([r['quiet'] for r in rows]):.0f} of {med([r['turns'] for r in rows]):.0f} in a median war")
        # all but one of his companies near his seat, and no more than two towns to his name
        shut = [sum(x < 2 and t[3] <= 2 for x, t in list(zip(r["pent_line"], r["line"]))[3:]) for r in rows]
        print(f"turns he was shut in round his seat, from turn 4 on: {med(shut):.0f} in a median war, 5 or more in {sum(x >= 5 for x in shut)} of {n}, 10 or more in {sum(x >= 10 for x in shut)}")
    # what docs/r21-the-war-for-sicily.md asks of it
    ok = lambda name, x, good: print(f"  {'ok  ' if good else 'MISS'} {name}: {x}")
    size = lambda s: [r for r in rows if r["size"] == s]
    print("\ntargets")
    if size("m"): x = med([r["takes"] for r in size("m")]); ok("median captures on Medium, 10 or more", f"{x:.0f}", x >= 10)
    if size("s"): x = 100 * sum(r["free_left"] for r in size("s")) / max(1, sum(r["free"] for r in size("s"))); ok("free towns left on Small, under 50%", f"{x:.0f}%", x < 50)
    x = 100 * sum(r["why"] == "army" for r in wins) / max(1, len(wins)); ok("wins by the last company, under a third", f"{x:.0f}%", x < 34)
    x = sum(not r["over"] for r in rows); ok("still going at the limit, none", x, x == 0)
    for d, name, lo, hi in ((1.0, "Veteran", 60, 75), (1.25, "Companion", 25, 40)):
        v = [r for r in size("m") if r["p"] == "mac" and r["diff"] == d]
        if v: x = 100 * sum(r["win"] for r in v) / len(v); ok(f"Macedon on Medium, {name}, {lo}% to {hi}% won", f"{x:.0f}% of {len(v)}", lo <= x <= hi)
    x = med([ruins(r) for r in rows]); ok("schemes ruined in a median war, 2", f"{x:.0f}", x >= 2)
    e = each(rows, "ruined"); n = max(1, sum(e.values()))
    for k in ("met", "robbed", "held"): ok(f"of them {k}, at least 20%", f"{100 * e[k] / n:.0f}%", e[k] >= 0.2 * n)
    if any("caps_new" in r for r in rows):
        n = max(1, len(rows)); add = lambda k: sum(r.get(k, 0) for r in rows); gone, got = add("caps_away"), add("caps_taken")
        print(f"  his captains: {add('caps_new') / n:.1f} new and {add('caps_back') / n:.1f} back in a war, {gone / n:.1f} got away and {got / n:.1f} taken ({100 * got / max(1, gone + got):.0f}% of those beaten, 30% to 60% wanted). One beaten twice in {sum(r.get('caps_twice', 0) > 0 for r in rows)} wars of {n}")
    if any(r.get("once") for r in rows):
        for x, name in (("A", "yours"), ("B", "his")):
            T = [t for r in rows for t in r.get("once", []) if t[0] == x]
            c = [t for t in T if t[1] == "called"]
            rides = [t for t in T if t[1] == "ride"]
            won = sum(r["win"] for r in rows if any(t[0] == x and t[1] == "called" for t in r.get("once", [])))
            print(f"  once a war, {name}: called in {len(c)} wars of {len(rows)} (won {won}), turn {st.median([t[3] for t in c]) if c else '-'}; "
                  f"{len(rides)} strokes on {st.mean([t[4] for t in rides]) if rides else 0:.1f} companies, {sum(t[5] for t in rides)} stopped; "
                  + ", ".join(f"{k} {sum(t[1] == k for t in T)}" for k in ("killed", "given", "refused", "goes")))
    if any("throws" in r for r in rows):
        for x, name in (("B", "his"), ("A", "ours")):
            T = [t for r in rows for t in r.get("throws", []) if t[0] == x]
            n = lambda what: sum(t[1] == what for t in T)
            won = sum(r["win"] for r in rows if any(t[0] == x and t[1] == "called" for t in r["throws"]))
            print(f"  last throws, {name}: called in {n('called')} wars of {len(rows)} ({', '.join(f'{k} {sum(t[1] == "called" and t[2] == k for t in T)}' for k in ('capital', 'general', 'town'))}), marched {n('out')}, won {n('won')}, lost {n('lost')}, late {n('late')}, called off {n('off')}. We won {won} of those wars")
    x = 100 * sum(r["leads"] > 0 for r in rows) / len(rows); print(f"  the lead in will changed hands in {x:.0f}% of wars, twice or more in {100 * sum(r['leads'] > 1 for r in rows) / len(rows):.0f}%")
    # was whoever won ever behind: in will (their own and his are the first two of each turn's line) or in towns (the next two)
    behind = lambda r, at, n: any((x[at + 1] - x[at]) * (1 if r["win"] else -1) >= n for x in r["line"])
    print("  whoever won had been behind in will by 10 in {:.0f}% of them, and in towns by 2 in {:.0f}%".format(*(100 * sum(behind(r, at, n) for r in rows) / len(rows) for at, n in ((0, 10), (2, 2)))))
    c = collections.Counter(len([k for k in r["begun"] if k]) for r in rows); print("  different aims he tried in a war:", ", ".join(f"{a} in {b} wars" for a, b in sorted(c.items())))
    for s, name in (("A", "ours"), ("B", "his")):
        w = each(rows, "why_will"); print(f"  what moved the will to fight, {name}, a war:", ", ".join(f"{k[2:]} {v / len(rows):+.0f}" for k, v in sorted(w.items(), key=lambda kv: kv[1]) if k[0] == s and abs(v) >= len(rows)))
    print("\ntown, wars it was fought over in, times it was taken in a war, wars won by whoever held it longer")
    t = collections.defaultdict(lambda: [0, 0, 0])
    for r in rows:
        for k, (a, b) in r["town_turns"].items():
            if a != b: t[k][0] += 1; t[k][1] += r["town_takes"].get(k, 0); t[k][2] += (a > b) == r["win"]
    for k, x in sorted(t.items(), key=lambda kv: -kv[1][1] / kv[1][0]):
        if x[0] >= 10: print(f"  {k:22}{x[0]:4}{x[1] / x[0]:6.1f}{100 * x[2] / x[0]:6.0f}%")
    t = collections.defaultdict(lambda: [0, 0])
    for r in rows:
        if r["shore"]: k = ("" if r["p"] == "mac" else "theirs, ") + r["shore"]; t[k][0] += r["win"]; t[k][1] += 1
    print("shores, wars won of those landed there:", ", ".join(f"{k} {a}/{b}" for k, (a, b) in sorted(t.items())))
    if blind:
        # the same wars, by setup and seed
        same = lambda r: (r["p"], r["f"], r["size"], r["diff"], r["seed"])
        saw = {same(r): r["win"] for r in rows}
        pairs = [(saw[same(r)], r["win"]) for r in blind if same(r) in saw]
        n = max(1, len(pairs)); a, b = sum(p[0] for p in pairs), sum(p[1] for p in pairs)
        ok("better than a bot that ignores his schemes, by 15 points", f"{100 * (a - b) / n:+.0f}, give or take {100 * sum(p[0] != p[1] for p in pairs) ** 0.5 / n:.0f} ({a} and {b} of the same {len(pairs)})", a - b >= 0.15 * n)
else:
    pct = lambda a, b: f"{100 * a / max(1, b):.0f}%"
    for r in rows: by.setdefault(r["key"], []).append(r)
    by = collections.OrderedDict(sorted(by.items(), key=lambda kv: "beach eryxA eryxB halycus lily landing tunis byrsa forks".find(kv[0])))
    print(f"{'battle':9}{'tries':>6}{'won':>5}{'first':>7}{'in four':>9}{'turns won':>12}{'all':>5}{'blows':>7}{'bar swaps':>10}{'some':>6}{'left':>6}{'boss dead':>10}{'his blow':>9}{'king':>6}{'plans':>6}{'sprung':>7}{'broken':>7}")
    for k, v in by.items():
        w = [r for r in v if r["win"]]
        t = sorted(r["turns"] for r in w) or [0]
        first = [r for r in v if r["try"] == 1]
        inside = collections.defaultdict(list)
        for r in v: inside[r["seed"] - r["try"]].append(r["win"] and r["try"] <= 4)
        n = len(v)
        print(f"{k:9}{n:6}{len(w):5}{sum(r['win'] for r in first):4}/{len(first):<2}{sum(any(x) for x in inside.values()):6}/{len(inside):<2}{f'{t[0]}-{med(t):.0f}-{t[-1]}':>12}{med([r['turns'] for r in v]):5.0f}{med([r['first'] for r in v]):7.0f}"
              f"{sum(r['bar_swaps'] for r in v)/n:10.1f}{pct(sum(r['bar_swaps'] > 0 for r in v), n):>6}{sum(r['standing'] for r in w)/max(1,len(w)):6.1f}{sum(r['boss_dead'] for r in w):10}{sum(r['boss_blow'] for r in w):9}{pct(sum(r['king_used'] for r in v), sum(r['king_here'] for r in v)):>6}"
              f"{sum(len(r['plans']['made']) for r in v)/n:6.1f}{sum(r['plans']['sprung'] for r in v)/n:7.1f}{sum(r['plans']['broken'] for r in v)/n:7.1f}")
    w = [r for r in rows if r["win"]]
    n = len(rows)
    print(f"\n{n} battles, {len(w)} won ({pct(len(w), n)}), median {med([r['turns'] for r in w]):.0f} turns in a win and {med([r['turns'] for r in rows]):.0f} in all, stalled {sum(r['stall'] for r in rows)}")
    print(f"the general's death was the breaking blow in {sum(r['boss_blow'] for r in w)} of {len(w)} wins, and he was dead in {sum(r['boss_dead'] for r in w)}")
    print(f"the bar changed sides in {sum(r['bar_swaps'] > 0 for r in rows)} of {n} battles")
    print(f"won with one company or none left standing: {sum(r['standing'] <= 1 and r['fielded'] >= 3 for r in w)}, turns gone on with after that: {sum(r['alone'] for r in rows)}")
    here = [r for r in rows if r["king_here"]]
    print(f"the king charged in {sum(r['king_used'] for r in here)} of the {len(here)} battles he could have, and was struck down in {sum(r['king_out'] for r in rows)}")
    print("how a win came:", dict(collections.Counter("general" if r["boss_blow"] else r["end"] for r in w)), " a loss:", dict(collections.Counter(r["end"] for r in rows if not r["win"])))
    print("after the break:", dict(collections.Counter(r["pursuit"] or "none" for r in w)), " their camp taken", sum(r["camp"] for r in w), " what we had left, median", med([r["bar"][0] for r in w]))
    for side, whose, sel in (("B", "his army in our wins", w), ("A", "ours in our losses", [r for r in rows if not r["win"]])):
        c = collections.Counter()
        for r in sel:
            for why, x in r["ledger"][side].items(): c[why] += x
        print(f"heart lost besides the dead, {whose}:", ", ".join(f"{why} {x / len(sel):.0f}" for why, x in c.most_common()) or "none")
    # the middle of each battle: turns 5 to 9, without the turn it ended on
    print("\nwhat his bar loses a turn in turns 5 to 9 (not counting the last turn of a battle), and how many of those turns are quiet (under 4)")
    for k in list(by) + ["all"]:
        off = [r["line"][i - 1][1] - r["line"][i][1] for r in rows if k in (r["key"], "all") for i in range(4, min(9, len(r["line"]) - 1))]
        if off: print(f"{k:9}{sum(off) / len(off):6.1f} a turn{pct(sum(x < 4 for x in off), len(off)):>6} quiet, of {len(off)}")
    if any("hits" in r for r in rows):
        # a blow is worth what it takes of a full company. A fresh one is over nine tenths before it lands
        print("\nwhat a blow hand to hand takes, in 100 of a full company, middle (how many), and how often they ran or fell to it")
        for side, whose in (("B", "ours on his"), ("A", "his on ours")):
            H = [h for r in rows for h in r.get("hits", []) if h[0] == side]
            for name, f in (("front", lambda h: h[1] == 0 and not h[2]), ("side", lambda h: h[1] == 1 and not h[2]), ("rear", lambda h: h[1] == 2 and not h[2]), ("second side", lambda h: h[2] == 1), ("third side", lambda h: h[2] == 2),
                            ("rear, right troops", lambda h: h[1] == 2 and h[3]), ("rear, right, fresh", lambda h: h[1] == 2 and h[3] and h[5] + h[6] >= 90), ("under his plan", lambda h: h[4])):
                v = [h for h in H if f(h)]
                if v: print(f"  {whose:12}{name:20}{med([h[5] for h in v]):4.0f} ({len(v)}) {pct(sum(h[7] for h in v), len(v)):>5} went")
        for k in list(by) + ["all"]:
            v = [h[5] for r in rows if k in (r["key"], "all") for h in r.get("hits", []) if h[0] == "B" and h[1] == 2 and h[3]]
            a = [h[5] for r in rows if k in (r["key"], "all") for h in r.get("hits", []) if h[0] == "B" and h[1] == 0 and not h[2]]
            if v: print(f"  {k:9} rear by the right troops {med(v):3.0f} of 100, front {med(a):3.0f}")
        # a company struck from two sides in one turn: how many turns later was it gone
        two = caught = 0
        for r in rows:
            seen = {}
            for h in r.get("hits", []):
                if h[0] != "B": continue
                if h[2] and h[8] not in seen: seen[h[8]] = 0
                if h[8] in seen and h[7]: seen[h[8]] = 1
            two += len(seen); caught += sum(seen.values())
        print(f"  companies of his caught from two sides {two}, gone to a blow before the break {pct(caught, two)}")
        # and by anything at all, within so many turns of it. One the battle ended for before that isn't counted
        n = [0, 0, 0]; out = [0, 0, 0]
        for r in rows:
            seen = {}
            for h in r.get("hits", []):
                if h[0] == "B" and h[2] and len(h) > 9 and h[8] not in seen: seen[h[8]] = h[9]
            for u, t in seen.items():
                g = r["gone"].get(str(u))
                for k in range(3):
                    if g is not None and g <= t + k: n[k] += 1; out[k] += 1
                    elif t + k < len(r["blows"]) - 1: n[k] += 1
        if n[0]: print(f"  run or fallen the same turn {pct(out[0], n[0])}, within one more {pct(out[1], n[1])}, within two {pct(out[2], n[2])}")
    if any("hinges" in r for r in rows):
        print()
        for k in list(by) + ["all"]:
            a = [[r["win"] for r in rows if k in (r["key"], "all") and r["hinges"] == h] for h in (True, False)]
            if all(a): print(f"{k:9} going for the hinge {sum(a[0]):4}/{len(a[0]):<4} not {sum(a[1]):4}/{len(a[1]):<4} {100 * sum(a[0]) / len(a[0]) - 100 * sum(a[1]) / len(a[1]):+.0f} points")
    # the marshal on the wing (docs/r22-the-funeral-games.md, section 13)
    with_him = [r for r in rows if r.get("rival")]
    if with_him:
        V = [r for r in with_him if r["win"]]
        share = lambda n, of: f"{n} of {of} ({100 * n / max(1, of):.0f}%)"
        print("\nthe marshals")
        for k in dict.fromkeys(r["rival"]["who"] for r in with_him):
            v = [r for r in with_him if r["rival"]["who"] == k]
            w = [r for r in v if r["win"]]
            print(f"  {k:10} had the wing {len(v):3}, his count {st.mean(r['rival']['his'] for r in v):.1f} to our {st.mean(r['rival']['mine'] for r in v):.1f}, earned {share(sum(r['shout']['earned'] == k for r in w if r.get('shout')), len(w))}, both companies gone {share(sum(r['rival']['broken'] >= 2 for r in v), len(v))}")
        J = [r for r in V if r.get("shout")]
        print("  the marshal earned the day", share(sum(r["shout"]["earned"] != "menon" for r in J), len(J)), " we shouted Menon", share(sum(r["shout"]["who"] == "menon" for r in J), len(J)))
        print("  his wing gone", share(sum(r["rival"]["broken"] >= 2 for r in with_him), len(with_him)), " saves", sum(r["rival"]["saved"] for r in with_him), " thefts", sum(r["rival"]["stolen"] for r in with_him),
              " left to it", sum(r["rival"]["left"] for r in with_him), " borrowed", sum(r["rival"]["borrowed"] > 0 for r in with_him), " favours called", sum(r["rival"]["called"] != "" for r in with_him), " asked of us", sum(r["rival"]["favour"] != "" for r in with_him))
        moved = lambda r, a: sum(bool(x) for x in (r["rival"]["saved"], r["rival"]["stolen"], r["rival"]["left"], r["rival"]["borrowed"], r["rival"]["called"], a and r["rival"]["favour"]))
        print("  things that moved a bone in the middle battle:", f"{med([moved(r, False) for r in with_him]):.0f}, and {med([moved(r, True) for r in with_him]):.0f} with the favours asked of us the evening before. None at all in", share(sum(moved(r, True) == 0 for r in with_him), len(with_him)))
        if any("need" in r for r in rows): print("  a company of his in trouble as our turn opened:", sum(r["need"][0] > 0 for r in with_him), "battles, and we had a blow to save it in", sum(r["need"][1] > 0 for r in with_him))
        later = [r for r in rows if r["key"] in ("halycus", "lily", "landing", "tunis", "byrsa", "forks") and r["try"] == 1]
        print("  battles that came after a shout, won at the first try:", share(sum(r["win"] for r in later), len(later)))
    # the captains who come back, and the fields left behind (sections 6 and 7)
    met = [r for r in rows if r.get("captain") and r["key"] != "eryxA"]
    if met:
        done = [r for r in met if r["captain"]["out"]]
        print("  captains met", len(met), " their company broke in", len(done), " taken", f"{sum(r['captain']['out'] == 'taken' for r in done)} of {len(done)} ({pct(sum(r['captain']['out'] == 'taken' for r in done), len(done))})",
              dict(collections.Counter(r["captain"].get("how") for r in done if r["captain"]["out"] == "taken")), " seen again", sum(r["captain"]["met"] > 0 for r in met), " with", dict(collections.Counter(t for r in met for t in r["captain"]["tricks"])))
        runs = collections.defaultdict(set)
        for r in met + [r for r in rows if r["key"] == "eryxA"]:
            if r["captain"]["met"]: runs[r["seed"] // 1000].add(r["captain"]["id"])
        n = len({r["seed"] // 1000 for r in rows})
        print("  stories that met somebody twice", f"{len(runs)} of {n}")
    gone = [r for r in rows if r.get("retreat")]
    if gone:
        # a chapter failed at every try is passed over by the probe, so a story only counts when each was won or left behind
        past, seen = collections.defaultdict(set), collections.defaultdict(set)
        for r in rows:
            seen[r["seed"] // 1000].add(r["key"])
            if r["win"] or r.get("retreat"): past[r["seed"] // 1000].add(r["key"])
        ends = {k for k in seen if seen[k] == past[k]}
        used = {r["seed"] // 1000 for r in gone}
        print("  retreats", len(gone), dict(collections.Counter(r["key"] for r in gone)), " left behind", dict(collections.Counter(r["retreat"]["rear"] for r in gone)), " stories that retreated and were still finished", f"{len(ends & used)} of {len(used)}")
