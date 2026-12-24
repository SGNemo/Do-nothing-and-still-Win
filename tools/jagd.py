"""Fasst die Bosskämpfe aus tools/jagd.gd zusammen, je Boss ein Mittelwert."""
import sys, collections
d = collections.OrderedDict()
for l in sys.stdin:
    if l.startswith("J;"):
        f = l.strip().split(";")[1:]
        d.setdefault((f[0], int(float(f[2]))), []).append([int(f[1])] + [float(x) for x in f[3:]])
print("%-14s %-9s %4s %6s %6s %7s %7s %7s %7s %6s %6s %6s %7s %7s" % tuple("Spielweise Boss Zahl tot Dauer rennt keucht schnauft erwischt daneben Abst. Weg Boss-% alles-%".split()))
for (s, k), r in sorted(d.items()):
    n = len(r); m = [sum(x[i] for x in r) / n for i in range(len(r[0]))]; t = m[1]
    print("%-14s %-9s %4d %5.0f%% %6.0f %6.0f%% %6.0f%% %7.0f%% %7.1f %7.1f %6.1f %6.0f %7.0f %7.0f" % (s, {3: "Umrührer", 5: "Deckel", 6: "Schlemmer"}[k], n, 100 * m[0], t, 100 * m[3] / t, 100 * m[4] / t, 100 * m[5] / t, m[6], m[7], m[8] / t, m[9], 100 * m[10], 100 * m[11]))
