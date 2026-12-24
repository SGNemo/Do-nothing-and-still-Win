import sys, collections
NAMEN = "Skelett Schleim Irrlicht Golem Krähen Geist Pilz Feuer Mops Hase Krake Huhn".split()
d = collections.defaultdict(list); z = collections.defaultdict(list)
for l in sys.stdin:
    if l.startswith("R;"):
        t = l.rstrip("\n").split(";"); d[(t[1], int(t[2]))].append(t); z[t[1]].append(t)
welten = sorted({k[0] for k in d}, reverse=True)
print("%-10s" % "Truppe" + "".join("| %-34s" % w for w in welten)); print("%-10s" % "" + "| Sieg  Welle Kipp  tief1 Zeit   ms " * len(welten))
m = lambda ts, i: sum(float(t[i]) for t in ts) / len(ts)
for a in sorted({k[1] for k in d}):
    print("%-10s" % NAMEN[a] + "".join("| %3.0f%% %5.1f %5.1f %5.2f %5.0f %5.2f " % (100 * m(ts, 4), m(ts, 5) + 1, m(ts, 6), m(ts, 8), m(ts, 7), m(ts, 11)) if (ts := d.get((w, a))) else "| " for w in welten))
for w in welten:
    print("%s gesamt: %.0f%% von %d" % (w, 100 * m(z[w], 4), len(z[w])))
