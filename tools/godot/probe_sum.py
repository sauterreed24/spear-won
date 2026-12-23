"""Adds up what war_probe.gd and story_probe.gd print. Usage: probe_sum.py war|story <file of lines>"""
import collections, json, statistics as st, sys

kind, path = sys.argv[1], sys.argv[2]
rows = [json.loads(l.split(" ", 1)[1]) for l in open(path)]
med = lambda v: st.median(v) if v else 0
by = collections.OrderedDict()

if kind == "war":
    for r in rows: by.setdefault((r["p"], r["f"], r["size"], r["diff"]), []).append(r)
    print(f"{'war':22}{'n':>3}{'won':>5}{'seats':>6}{'gap':>5}{'met':>5}{'turns':>6}{'taken':>6}{'busy%':>6}{'free left':>10}  how it ended")
    for k, v in by.items():
        why = collections.Counter(("won " if r["win"] else "lost ") + r["why"] if r["over"] else "still going" for r in v)
        busy = 100 * sum(r["take_turns"] for r in v) / max(1, sum(r["turns"] for r in v))
        print(f"{k[0]+' v '+k[1]+' '+k[2]+' '+str(k[3]):22}{len(v):3}{sum(r['win'] for r in v):5}{med([r['caps'] for r in v]):6.0f}{med([r['gap'] for r in v]):5.0f}{med([r['met'] for r in v]):5.0f}"
              f"{med([r['turns'] for r in v]):6.0f}{med([r['takes'] for r in v]):6.0f}{busy:6.0f}{100*sum(r['free_left'] for r in v)/max(1,sum(r['free'] for r in v)):9.0f}%  " + ", ".join(f"{a} {b}" for a, b in why.most_common()))
    wins = [r for r in rows if r["win"]]
    print(f"\n{len(rows)} wars, {len(wins)} won, by killing the last company {sum(r['why']=='army' for r in wins)}, still going {sum(not r['over'] for r in rows)}, stalled {sum(r['stall'] for r in rows)}, "
          f"median {med([r['ms'] for r in rows])/1000:.0f} s a war")
else:
    for r in rows: by.setdefault(r["key"], []).append(r)
    print(f"{'battle':9}{'tries':>6}{'won':>5}{'first':>7}{'turns':>12}{'swaps':>6}{'lost':>7}{'beaten first':>13}{'boss dead':>10}{'boss decided':>13}")
    for k, v in by.items():
        w = [r for r in v if r["win"]]
        t = sorted(r["turns"] for r in w) or [0]
        first = [r for r in v if r["try"] == 1]
        # an army with a third or less of its companies left that won anyway
        cheap = sum(r["lost"] >= r["own"] * 0.66 for r in w)
        dec = sum(r["boss_dead"] and r["left"] > 2 and r["how"] in ("", "boss") for r in w)
        print(f"{k:9}{len(v):6}{len(w):5}{sum(r['win'] for r in first):4}/{len(first):<2}{f'{t[0]}-{med(t):.0f}-{t[-1]}':>12}{sum(r['swaps'] for r in v)/len(v):6.1f}{sum(r['lost'] for r in w)/max(1,len(w)):7.1f}{cheap:13}{sum(r['boss_dead'] for r in w):10}{dec:13}")
    w = [r for r in rows if r["win"]]
    print(f"\n{len(rows)} battles, {len(w)} won, decided by the general's death {sum(r['boss_dead'] and r['left']>2 and r['how'] in ('','boss') for r in w)}, stalled {sum(r['stall'] for r in rows)}")
    if any("pursuit" in r for r in rows):
        print("after the break:", dict(collections.Counter(r["pursuit"] or "none" for r in w)), " their camp taken", sum(r.get("camp", False) for r in w), " what we had left, median", med([r["bar"][0] for r in w]))
    if any("king_left" in r for r in rows):
        print("the king's charges left after each battle:", {k: med([r["king_left"] for r in v if r.get("king_left") is not None]) for k, v in by.items()})
