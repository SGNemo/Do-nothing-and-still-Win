"""Fasst die Zeilen der Simulation zusammen. Zeiten sind Minuten bei Tempo x1, ohne Pausen."""
import sys, collections, math
MIN = 2.2 * 60
T = ["Skelett", "Schleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuer", "Mops", "Hase", "Krake", "Huhn"]
F = ["Zählschädel", "Überkochen", "Flicken", "Fünfter Finger", "Langer Löffel", "Nachbeben", "Glut", "Giftiger Dampf", "Sparschwein", "Rache", "Unruhige Knochen", "Seelenfänger", "Stoppuhr", "Bananenschale", "Rabattheft", "Popcorn"]
K = ["Schläger", "Werfer", "Koloss", "Umrührer", "Nest", "Deckel", "Feinschmecker"]
W = ["Gemischt", "Ansturm", "Werferhagel", "Kolosse", "Boss 1", "Boss 2", "Boss 3", "Goldrausch", "Nacht der Toten", "Brutzeit", "Eingekesselt", "Alle auf einmal", "Ruhe", "Eilige"]
ints = lambda s: [int(x) for x in s.split("-") if x]
fragen, stand = [], {}
rows, seen, zug, nacht = [], set(), [], []
for l in sys.stdin:
    if l.startswith("W;"): # Western: Sieg, Waggons, belegte Plätze, kaputte Waggons, Zusammenstöße
        zug.append([int(x) for x in l[2:].split(";")])
        continue
    if l.startswith("K;"): # Krimi: Sieg, Karten "Mehr Licht", Laternen aus, Beute gerettet und weg, Boss geblendet, Anteil im Dunkeln
        nacht.append([int(x) for x in l[2:].split(";")])
        continue
    if l.startswith("P;"):
        k, q, d = l[2:].split(";"); stand[int(k), int(q)] = float(d)
        continue
    if l.startswith("Q;"): # Wellenart, Nummer, Frage, Antwort, Schaden, gestorben, Truppen, Stil
        f = l.rstrip("\n").split(";")[1:]
        fragen.append((int(f[0]), int(f[1]), int(f[2]), float(f[3]), float(f[4]), int(f[5]), ints(f[6])))
        continue
    if not l.startswith("R;"):
        if "error" in l.lower() and l not in seen: seen.add(l); print(l, end="")
        continue
    f = l.rstrip("\n").split(";")[1:]
    rows.append(dict(seed=f[2], style=f[0], keep=f[1], won=int(f[3]), t=int(f[4]) / MIN, wave=int(f[8]), kinds=ints(f[9]), killer=int(f[10]), lt=ints(f[11]), lv=int(f[12]), kept=int(f[13]),
        chests=int(f[14]), dealt=ints(f[15]), count=ints(f[16]), level=ints(f[17]), finds=ints(f[18]), bosses=int(f[19]), mixes=ints(f[20]), bt=ints(f[21]), low=ints(f[22]), karten=[x for x in f[23].split(",") if x] if len(f) > 23 else []))
if stand: # Prüfstand, siehe tools/fragen.gd
    print("%-10s" % "" + "".join("%13s" % n for n in ["ohne Frage", "Schwarm", "Gepanzerte", "Fernkämpfer", "Schnelle"]))
    m = {q: sum(stand[k, q] for k in range(12)) / 12 for q in range(-1, 4)}
    for k in range(12): print("%-10s" % T[k] + "".join("%13.0f" % (100 * stand[k, q] / max(1, m[q])) for q in range(-1, 4)))
    print("%-10s" % "Schaden" + "".join("%13.0f" % m[q] for q in range(-1, 4))); sys.exit()
def q(v, p): v = sorted(v); return v[min(len(v) - 1, int(p * len(v)))] if v else 0
def pc(r): return "-" if not r else "%.0f%%" % (100 * sum(x["won"] for x in r) / len(r))
def pn(r): return "-" if not r else "%s±%.0f (%d)" % (pc(r), 100 * math.sqrt(max(.01, (p := sum(x["won"] for x in r) / len(r)) * (1 - p)) / len(r)), len(r))
def group(key):
    d = collections.OrderedDict()
    for r in rows: d.setdefault(r[key], []).append(r)
    return d
def table(name, d):
    print("\n%-22s%14s  %-17s %-22s %-24s %5s %5s %5s | %s" % (name, "Sieg", "Boss 1/2/3 weg", "Ende bei Niederlage", "Ende alle 10/50/90 %", "Level", "ausg.", "Kist.", "zerstört von " + "/".join(K)))
    for k, r in d.items():
        l = [x["t"] for x in r if not x["won"]]; a = [x["t"] for x in r]; m = lambda f: sum(x[f] for x in r) / len(r)
        print("%-22s%14s  %-17s %-22s %-24s %5.1f %5.1f %5.1f | %s" % (k, pn(r), "/".join("%.0f" % (100 * sum(x["bosses"] >= n for x in r) / len(r)) for n in (1, 2, 3)),
            "%.1f / %.1f / %.1f" % (q(l, .1), q(l, .5), q(l, .9)), "%.1f / %.1f / %.1f" % (q(a, .1), q(a, .5), q(a, .9)), m("lv"), m("kept"), m("chests"), [sum(1 for x in r if not x["won"] and x["killer"] == i) for i in range(7)]))
table("Auslassen", group("keep")); table("Karten", group("style"))
ks, ss = list(group("keep")), list(group("style"))
if len(ks) > 1 and len(ss) > 1:
    print("\n%-22s" % "Sieg je Feld" + "".join("%12s" % s[:11] for s in ss))
    for k in ks: print("%-22s" % k + "".join("%12s" % pc([r for r in rows if r["keep"] == k and r["style"] == s]) for s in ss))
r0 = [r for r in rows if r["keep"] != "immer auslassen"] or rows
print("\nEnde nach Minuten:", " ".join("%d:%d" % (m, n) for m, n in sorted(collections.Counter(int(r["t"]) for r in r0).items())))
print("Verloren in Welle:", " ".join("%d:%d" % (m + 1, n) for m, n in sorted(collections.Counter(r["wave"] for r in r0 if not r["won"]).items())))
print("Verloren in Wellenart:", ", ".join("%s %d" % (W[k], n) for k, n in collections.Counter(r["kinds"][-1] for r in r0 if not r["won"]).most_common()))
for b in range(3):
    c = [r["bt"] for r in r0 if len(r["bt"]) > 2 * b]; d = [x[2 * b + 1] - x[2 * b] for x in c if len(x) > 2 * b + 1]
    if c: print("Boss %d kommt nach %.1f min, besiegt %.0f%%, Kampf in Sekunden bei x1 10/50/90 %%: %.0f / %.0f / %.0f" % (b + 1, sum(x[2 * b] for x in c) / len(c) / MIN, 100 * len(d) / len(c), q(d, .1) / 2.2, q(d, .5) / 2.2, q(d, .9) / 2.2))
ZU_LANG = 3 * MIN # auch verlorene Kämpfe zählen: Ein Patt darf es nicht geben
lang = sorted(((e - r["bt"][i], i // 2 + 1, r["seed"], r["style"], r["won"]) for r in rows for i in range(0, len(r["bt"]), 2) for e in [r["bt"][i + 1] if len(r["bt"]) > i + 1 else r["t"] * MIN]), reverse=True)
n = sum(x[0] > ZU_LANG for x in lang)
print("Bosskämpfe über 3 min bei x1: %d von %d%s" % (n, len(lang), " | die längsten: " + ", ".join("%.1f min Boss %d Seed %s %s %s" % (x[0] / MIN, x[1], x[2], x[3], "Sieg" if x[4] else "verloren") for x in lang[:4]) if lang else ""))
g = lambda a, b: [(y - x) / 2.2 for r in r0 for x, y in zip(r["lt"], r["lt"][1:]) if a * MIN <= y < b * MIN]
print("Sekunden zwischen Level-ups bei x1, Minute 0-2, 2-5, 5-10, 10-15:", " / ".join("%.0f" % (sum(v) / max(1, len(v))) for v in (g(0, 2), g(2, 5), g(5, 10), g(10, 15))))
if "nie auslassen" in ks: print("Level bei Boss 1/2/3 (nie auslassen):", " / ".join("%.1f" % (sum(sum(t <= r["bt"][2 * b] for t in r["lt"]) for r in c) / len(c)) for b in range(3) if (c := [r for r in rows if r["keep"] == "nie auslassen" and len(r["bt"]) > 2 * b])))
print("Sieg mit mind. 2 / ohne:", ", ".join("%s %s / %s" % (T[i], pn([r for r in r0 if r["count"][i] >= 2]), pc([r for r in r0 if r["count"][i] == 0])) for i in range(len(T))))
print("Schaden je Karte (Tausend):", ", ".join("%s %.0f" % (T[i], sum(r["dealt"][i + 1] / r["count"][i] for r in r0 if r["count"][i]) / max(1, sum(1 for r in r0 if r["count"][i])) / 1000) for i in range(len(T))))
print("Sieg mit Fundstück:", ", ".join("%s %s" % (F[i], pn([r for r in r0 if i in r["finds"]])) for i in range(len(F))))
print("Sieg mit Mischung:", ", ".join("%d %s" % (i + 1, pn([r for r in r0 if i in r["mixes"]])) for i in range(12)), "| ohne:", pn([r for r in r0 if not r["mixes"]]))
ALLE = sorted({k for r in r0 for k in r["karten"]}, key=lambda k: (k[0].isupper(), k[0], int(k[1:]) if k[1:].isdigit() else 0, k))
if ALLE: # nur innerhalb derselben Spielweise vergleichen, sonst misst man, wer die Karte nimmt
    print("Sieg mit / ohne Karte oder Combo, je Spielweise:")
    for st, r in group("style").items():
        print("  %-18s" % st, ", ".join("%s %s/%s (%d)" % (k, pc(a), pc([x for x in r if k not in x["karten"]]), len(a)) for k in ALLE if len(a := [x for x in r if k in x["karten"]]) >= 5))
print("Tiefster Stand des Kessels je Welle in %, Mitte aller Runs (unteres Viertel):", " ".join("%d:%s%d(%d)" % (w + 1, {4: "B", 5: "B", 6: "B", 9: "h", 10: "h", 11: "h", 12: "r", 7: "l", 8: "l"}.get(next(r["kinds"][w] for r in r0 if len(r["kinds"]) > w), ""), q(v, .5), q(v, .25)) for w in range(max(len(r["low"]) for r in r0)) if (v := [r["low"][w] for r in r0 if len(r["low"]) > w])))
print("Siege, bei denen der Kessel mindestens einmal unter 50 %% war: %.0f%%" % (100 * sum(min(r["low"], default=100) < 50 for r in r0 if r["won"]) / max(1, sum(r["won"] for r in r0))))
print("Runs gesamt:", len(rows))
for n in sorted({z[1] for z in zug}):
    v = [z for z in zug if z[1] == n]
    print("Zug mit %d Waggons: %d Runs, %.0f%% Siege, im Schnitt %.1f Plätze belegt, %.1f Waggons kaputt, %.1f Zusammenstöße" % (n, len(v), *(100 * sum(z[0] for z in v) / len(v),), *(sum(z[i] for z in v) / len(v) for i in (2, 3, 4))))
for n in sorted({z[1] for z in nacht}):
    v = [z for z in nacht if z[1] == n]
    print("Mehr Licht x%d: %d Runs, %.0f%% Siege, im Schnitt %.1f Laternen aus, Beute %.1f gerettet, %.1f weg, Boss %.1f-mal geblendet, %.0f%% der Gegner im Dunkeln" % (n, len(v), 100 * sum(z[0] for z in v) / len(v), *(sum(z[i] for z in v) / len(v) for i in range(2, 7))))

if fragen: print("\nFragen: Schaden am Kessel je Welle in %, gestorben, nach Güte der Antwort (unter 1, 1 bis 3, über 3)")
for q, name in enumerate(["Schwarm", "Gepanzerte", "Fernkämpfer", "Schnelle"]):
    v = [z for z in fragen if z[2] == q]
    if not v: continue
    teil = [[z for z in v if a <= z[3] < b] for a, b in ((0, 1), (1, 3), (3, 99))]
    print("%-12s" % name + " | ".join("%4d Wellen %3.0f%% †%4.1f%%" % (len(t), 100 * sum(z[4] for z in t) / max(1, len(t)), 100 * sum(z[5] for z in t) / max(1, len(t))) for t in teil))
    gut, schlecht = [], [] # jede Welle für sich: bessere gegen schlechtere Hälfte der Aufbauten
    for n in {z[1] for z in v}:
        x = sorted((z for z in v if z[1] == n), key=lambda z: z[3])
        schlecht += x[:len(x) // 2]; gut += x[(len(x) + 1) // 2:]
    print("   schlechtere / bessere Hälfte je Welle: %.0f%% †%.1f%% / %.0f%% †%.1f%%" % tuple(100 * sum(z[i] for z in t) / max(1, len(t)) for t in (schlecht, gut) for i in (4, 5)))
    w = [z for z in v if z[1] >= 6] # Schaden mit der Truppe gegen ohne
    d = lambda t: 100 * sum(z[4] for z in t) / max(1, len(t))
    print("   mit/ohne ab Welle 7: " + ", ".join("%s %.0f/%.0f" % (T[k], d([z for z in w if z[6][k] >= 2]), d([z for z in w if z[6][k] == 0])) for k in range(12)))
