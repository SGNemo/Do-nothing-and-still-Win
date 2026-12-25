#!/usr/bin/env python3
"""Misst jede Rolle gegen ihr Original: python3 tools/rollen.py [Runs je Truppe, 8] [arten=0,3] [rollen=0,1,2] [aus=Datei] [weitere Optionen von tools/dammbruch.gd]
Gleiche Seeds, nur die gemessene Truppe spielt ihre Rolle, Endlosrunde bis Sturm 35 (danach dauert jeder Run lang und der Zufall wächst): Wer weiter kommt, ist stärker. Zeile: mittlerer letzter Sturm je Rolle und Abstand zum Original in Prozent."""
import collections, concurrent.futures as cf, json, os, re, subprocess, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
n = int(sys.argv[1]) if len(sys.argv) > 1 else 8
o, rest = {"arten": ",".join(map(str, range(12))), "rollen": "0,1,2", "ab": "0", "aus": ""}, ["ausr=frei", "bis=35"]
for a in sys.argv[2:]:
    k, w = a.split("=", 1)
    if k in o: o[k] = w
    else: rest.append(a)
def lauf(j):
    k, v, i = j
    t = subprocess.run(["godot", "--headless", "--path", ".", "-s", "tools/dammbruch.gd", "--", "runs=1", "art=alle", "nur=1", "endlos=1", "v=%d" % v, "from=%d" % (i * 12 + k + 1)] + rest, capture_output=True, text=True).stdout
    m = re.search(r"^ *\d+ (.+?) +(SIEG|tot ) +Sturm +(\d+), +(\d+) s", t, re.M)
    return j, [m[1].strip(), m[2] == "SIEG", int(m[3]), int(m[4])] if m else None
jobs = [(k, v, i) for i in range(int(o["ab"]), int(o["ab"]) + n) for k in map(int, o["arten"].split(",")) for v in map(int, o["rollen"].split(","))]
e = collections.defaultdict(list)
with cf.ThreadPoolExecutor(os.cpu_count()) as p:
    for (k, v, i), r in p.map(lauf, jobs):
        if r is None: print("ohne Ergebnis:", k, v, i, flush=True)
        else:
            e[k, v].append(r)
            if o["aus"]: open(o["aus"], "a").write(json.dumps([k, v, i] + r) + "\n")
mittel = lambda l: sum(x[2] for x in l) / len(l)
for (k, v), l in sorted(e.items()):
    ab = " %+4.0f %%" % (100 * (mittel(l) / mittel(e[k, 0]) - 1)) if v and e[k, 0] else ""
    print("%2d:%d %-16s %2d/%d über Akt 3, Sturm %5.1f%s" % (k, v, l[0][0], sum(x[2] > 21 for x in l), len(l), mittel(l), ab))
