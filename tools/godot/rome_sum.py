#!/usr/bin/env python3
"""Adds up what tools/rome_probe.gd wrote: python3 rome_sum.py <file>"""
import json, sys, statistics as st
rows = {}
for l in open(sys.argv[1]):
    if l.startswith("ROME "):
        r = json.loads(l[5:]); rows.setdefault((r["how"], r["diff"]), []).append(r)
for k in sorted(rows):
    l = rows[k]; one = [r for r in l if r["try"] == 1]; w = [r for r in l if r["win"]]
    line = "%-6s x%-5s armies %d  first try %d%%  in the tries %d%%" % (k[0], k[1], len(one), 100 * sum(r["win"] for r in one) / len(one), 100 * len(w) / len(one))
    if w: line += "  turns %s (%d to %d)  points %.1f  ford %.1f gate %.1f  bar left %d  came out %.1f  boys %.1f  marshal left %d%% fetched %d%%" % (st.median(r["turns"] for r in w), min(r["turns"] for r in w), max(r["turns"] for r in w),
        st.mean(r["ford"] + r["gate"] for r in w), st.mean(r["ford"] for r in w), st.mean(r["gate"] for r in w), st.mean(r["bar"][0] for r in w), st.mean(r["sent"] for r in w), st.mean(r["boys"] for r in w), 100 * st.mean(r["left"] for r in w), 100 * st.mean(r["fetched"] for r in w))
    print(line, " slowest turn %d ms" % max(r["slow"] for r in l))
    n = 12
    print("   ours by turn", [round(st.mean(r["trail"][i][0] for r in l if len(r["trail"]) > i)) for i in range(n) if any(len(r["trail"]) > i for r in l)], " theirs on the field", [round(st.mean(r["trail"][i][3] for r in l if len(r["trail"]) > i), 1) for i in range(n) if any(len(r["trail"]) > i for r in l)])
    lost = [r for r in l if not r["win"]]
    if lost: print("   lost: turn %s, points at the end %.1f" % (st.median(r["turns"] for r in lost), st.mean(r["ford"] + r["gate"] for r in lost)), {t: sum(r["end"] == t for r in lost) for t in {r["end"] for r in lost}})
