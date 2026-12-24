"""Zeilen von kesselbuilds.sh als Tabelle: Sieg in % je Kessel und Spielweise, dahinter die mittlere Welle beim Ende."""
import sys, collections
K = ["Alt", "Druck", "Suppe", "Fondue"]
d, namen = collections.defaultdict(list), []
for l in open(sys.argv[1], errors="replace"):
    k, _, rest = l.partition(";"); f = rest.split(";")
    if f[0] == "R": name, sieg, welle = f[1], int(f[4]), int(f[9])
    elif f[0] == "Z": name, sieg, welle = f[1], int(f[3]), int(f[4])
    else:
        if "ERROR" in rest: print(l, end="")
        continue
    if name not in namen: namen.append(name)
    d[int(k), name].append((sieg, welle))
ks = sorted({k for k, _ in d})
p = {x: 100 * sum(a for a, _ in v) / len(v) for x, v in d.items()}
w = {x: sum(b for _, b in v) / len(v) for x, v in d.items()}
print("%-20s" % ("%d Runs je Feld" % max(map(len, d.values()))) + "".join("%16s" % K[k] for k in ks))
for n in namen: print("%-20s" % n + "".join("%9.0f%% (%4.1f)" % (p[k, n], w[k, n]) if (k, n) in p else "%16s" % "-" for k in ks))
print("%-20s" % "Schnitt" + "".join("%9.0f%%%7s" % (sum(p[k, n] for n in namen if (k, n) in p) / max(1, len(namen)), "") for k in ks))
for k in ks: print("%-7s vorn: %s" % (K[k], ", ".join(sorted((n for n in namen if (k, n) in p), key=lambda n: (-p[k, n], -w[k, n]))[:4])))
