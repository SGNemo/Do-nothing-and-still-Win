import sys, collections
d = collections.defaultdict(list); w = collections.defaultdict(list)
for l in sys.stdin:
    if not l.startswith("R;"):
        if "ERROR" in l or "error" in l.lower(): print(l, end="")
        continue
    _, st, k, s, won, t, hp, e, sp, wave, kinds, top, kd, lv, kept, rage = l.strip().split(";")
    d[(st, k)].append((int(won), float(t), float(hp), int(e), int(sp), int(wave), int(top), float(kd), int(lv), int(kept), int(rage)))
styles = list(dict.fromkeys(k[0] for k in sorted(d))); keeps = list(dict.fromkeys(k[1] for k in d))
print("%-22s" % "Siegquote" + "".join("%13s" % s for s in styles) + "    Schnitt | Zeit  verdient Level-ups behalten ausgerastet Kesselanteil Todesursache S/W/K/B")
for k in keeps:
    r = [d.get((s, k)) for s in styles]; q = [100 * sum(x[0] for x in y) / len(y) if y else None for y in r]
    a = [x for y in r if y for x in y]; n = len(a); v = [x for x in q if x is not None]
    c = [sum(1 for x in a if not x[0] and x[6] == i) for i in range(4)]
    m = lambda i: sum(x[i] for x in a) / n
    print("%-22s" % k + "".join("%13s" % ("-" if x is None else "%.0f%%" % x) for x in q) + "%9.0f%%  | %4.0fs %6.0f %8.1f %8.1f %10.0f%% %10.0f%%     %s" % (sum(v) / len(v), m(1), m(3), m(8), m(9), 100 * m(10), 100 * m(7), c))
print("Runs gesamt:", sum(map(len, d.values())))
