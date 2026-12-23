import sys, collections
d = collections.defaultdict(list); rows = []; seen = set()
for l in sys.stdin:
    if not l.startswith("R;"):
        if "error" in l.lower() and l not in seen: seen.add(l); print(l, end="")
        continue
    _, st, k, s, won, t, hp, e, sp, wave, kinds, top, kd, lv, kept, rage, ch, dealt, cnt, fi, bo, mx = l.rstrip("\n").split(";")
    d[(k, st)].append((int(won), float(t), int(top), float(kd), int(lv), int(kept), int(rage), int(ch), int(bo), len([x for x in mx.split('-') if x])))
    rows.append((k, int(won), [int(c) for c in cnt.split("-")], [int(f) for f in fi.split("-") if f], [int(x) for x in dealt.split("-")], [int(x) for x in mx.split('-') if x], int(bo)))
keeps = list(dict.fromkeys(k[0] for k in d)); styles = list(dict.fromkeys(k[1] for k in d))
print("%-18s" % "Siegquote" + "".join("%12s" % s[:11] for s in styles) + "%9s | %6s %8s %9s %7s %12s  %s" % ("Schnitt", "Zeit", "Level", "ausgelass.", "Kisten", "Winzlinge", "früh tot (vor 330 s), frühester Tod | zerstört von Schläger/Werfer/Koloss/Umrührer/Nest/Deckel/Feinschmecker"))
for k in keeps:
    c = [d.get((k, s)) for s in styles]; a = [x for y in c if y for x in y]; m = lambda i: sum(x[i] for x in a) / len(a)
    print("%-18s" % k + "".join("%12s" % ("-" if not y else "%.0f%%" % (100 * sum(x[0] for x in y) / len(y))) for y in c) + "%8.0f%% | %5.0fs %8.1f %9.1f %7.1f %11.0f%%  %.0f%%, %.0fs | %s" % (100 * m(0), m(1), m(4), m(5), m(7), 100 * m(3), 100 * sum(1 for x in a if not x[0] and x[1] < 330) / len(a), min([x[1] for x in a if not x[0]] or [0]), [sum(1 for x in a if not x[0] and x[2] == i) for i in range(7)]))
    print(' ' * 18 + 'Bosse besiegt mind. 1/2/3: ' + ' / '.join('%.0f%%' % (100 * sum(1 for x in a if x[8] >= n) / len(a)) for n in (1, 2, 3)) + ', Runs mit Mischung %.0f%%' % (100 * sum(1 for x in a if x[9]) / len(a)))
rows = [r for r in rows if r[0] != "immer auslassen"]
T = ["Skelett", "Schleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuer"]
F = ["Zählschädel", "Überkochen", "Flicken", "Fünfter Finger", "Langer Löffel", "Nachbeben", "Glut", "Giftiger Dampf", "Sparschwein", "Rache", "Unruhige Knochen", "Seelenfänger"]
q = lambda r: "-" if not r else "%.0f%% (%d)" % (100 * sum(x[1] for x in r) / len(r), len(r))
print("Sieg mit mindestens 2 / ohne:", ", ".join("%s %s / %s" % (T[i], q([r for r in rows if r[2][i] >= 2]), q([r for r in rows if r[2][i] == 0])) for i in range(8)))
print("Schaden je Einheit (Schnitt, Tausend):", ", ".join("%s %.0f" % (T[i], sum(r[4][i + 1] / r[2][i] for r in rows if r[2][i]) / max(1, sum(1 for r in rows if r[2][i])) / 1000) for i in range(8)))
print("Sieg mit Fundstück:", ", ".join("%s %s" % (F[i], q([r for r in rows if i in r[3]])) for i in range(12)), "| ohne:", q([r for r in rows if not r[3]]))
M = ["Knochenkoloss", "Vulkanschleim", "Gewitterschwarm", "Geisterritter", "Sporenbombe", "Drache"]
print("Sieg mit Mischung:", ", ".join("%s %s" % (M[i], q([r for r in rows if i in r[5]])) for i in range(6)), "| ohne:", q([r for r in rows if not r[5]]))
print("Runs gesamt:", sum(map(len, d.values())))
