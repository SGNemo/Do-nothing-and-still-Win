"""Die Musik im Spiel: vier Stücke mit vier verschiedenen Rhythmen, je grau (alt) und bunt in vier Stufen (voll1 bis voll4).
Jede Stufe ist etwas schneller und bringt neue Stimmen, Stufe 3 und 4 rücken je einen Halbton hoch. Der Ablauf bleibt gleich, so kann das Spiel mitten im Stück wechseln.
python3 party.py <Ordner> [schleich-voll1 ...]"""
import sys
from band import *
from stuecke import solo
FAKTOR = (0, 1.0, 1.05, 1.1, 1.15) # Stufe 0 ist Grau, der Rest wie in scripts/schwung.gd
BLECH = ("tr2", "alt", "posaune")

def band_auf(s, *mehr):
    if s.grau: mehr = tuple((n, p, int(v * 0.72), pan, c) if "geige" not in n else (n, p, 127, pan, c) for n, p, v, pan, c in mehr) # Melodie vor den Rhythmus
    s.player("gedaempft", 59, 122, 64)
    for n, p, v, pan, c in (("trompete", 56, 120, 76, 0), ("tr2", 56, 104, 88, 7), ("alt", 65, 116, 44, -5), ("posaune", 57, 104, 84, 4), ("klarinette", 71, 116, 50, 0), ("klavier", 3, 70 if s.grau else 104, 40, 0)) + mehr:
        s.player(n, p, v, pan, 0, 34, c)
    s.player("drums", "drums", 74 if s.grau else 90)

def akk(cs, q): return next(c for (b, d, c) in reversed(cs[int(q // 4) % len(cs)]) if b <= q % 4 + 1e-6)

def satz(s, wer, at, text, cs, vel=96, stimmen=BLECH):
    """Melodie, dazu Stimmen aus den Akkordtönen darunter"""
    n = len(s.ev); s.line(wer, at, text, vel)
    for t, k, w, p, v in [e for e in s.ev[n:] if e[1] == 1]:
        off = next(e[0] for e in s.ev[n:] if e[1] == 0 and e[3] == p and e[0] > t); q = max(0, t - at + 0.08); pcs = akk(cs, q)[1]; top = p
        for w2 in stimmen:
            c = [x for x in range(top - 9, top - 2) if x % 12 in pcs and (p - x) % 12 not in (1, 11)]; top = max(c) if c else top - 5
            j = s.rng.uniform(0, 0.03); s.ev += [(t + j, 1, w2, top, max(1, v - 12)), (off, 0, w2, top, 0)]

def D(s, at, p, v): s.note("drums", at, 0.15, p, v, 0.008)
def wirbel(s, at, lang=2):
    for k in range(int(lang * 4)): D(s, at + k / 4, (38, 38, 50, 48, 47, 45)[min(5, int(k / lang / 4 * 6))], 62 + int(40 * k / lang / 4))

# ---------------------------------------------------------------- vier Rhythmen

def stomp(s, at, cs, f):
    """Boogie: Bass in Achteln, jeder Schlag gestampft und geklatscht"""
    for i, bar in enumerate(cs):
        a = at + 4 * i
        for k in range(4):
            D(s, a + k, 36, 92); D(s, a + k, 38, 74 if k % 2 else 66); D(s, a + k, 39, 78 if f else 40); D(s, a + k, 42, 74); D(s, a + k + .5, 42, 70); D(s, a + k + .5, 38, 34)
        for (b, d, (r, pcs, bs)) in bar:
            u = near(r, 38); lauf = [u, u + 12, pcs[1] % 12, 0, 0, 0, 0, 0]
            dr = near(pcs[1], u + 4); qu = near(pcs[2], u + 7); fig = [u, u, dr, dr, qu, qu, u + 9, qu]
            for k in range(int(d * 2)): s.note("bass", a + b + k / 2, 0.42, fig[k % 8], 98 - 10 * (k % 2)); s.note("klavier", a + b + k / 2, 0.3, fig[k % 8] + 12, 66)
            for k in range(int(b), int(b + d)):
                for p in voicing(pcs, 66): s.note("klavier", a + k + 0.5, 0.2, p, 84)
        if i % 8 == 7: wirbel(s, a + 2)

def pompe(s, at, cs, f):
    """Zigeunerjazz: zwei Gitarren hacken alle vier Schläge gleich hart, Bass auf jedem, kein lautes Schlagzeug"""
    for i, bar in enumerate(cs):
        a = at + 4 * i
        for (b, d, (r, pcs, bs)) in bar:
            for k in range(int(b), int(b + d)):
                for g, m in (("gitarre", 57), ("git2", 62)):
                    for j, p in enumerate(voicing(pcs, m)): s.note(g, a + k + j * 0.02, 0.2, p, 92)
                    if k % 2: 
                        for p in voicing(pcs, m): s.note(g, a + k + 0.62, 0.12, p, 58)
                s.note("bass", a + k, 0.7, near((pcs[0], pcs[2], pcs[1], pcs[2])[k % 4], 41), 96)
        for k in range(8): D(s, a + k / 2, 42, 72 if k % 2 else 84)
        for k in range(4): D(s, a + k, 38, 78 if k % 2 else 58)

def mambo(s, at, cs, f):
    """Gerade Achtel: Kuhglocke, Congas, Bass vor dem Schlag, Klavier im Kreis"""
    for i, bar in enumerate(cs):
        a = at + 4 * i; r, pcs, bs = bar[0][2]
        for k in range(4): D(s, a + k, 56, 88); D(s, a + k + .5, 70, 60); D(s, a + k, 70, 52)
        for k, p, v in ((0, 63, 70), (.5, 63, 50), (1, 62, 92), (1.5, 63, 50), (2, 63, 60), (2.5, 63, 60), (3, 64, 96), (3.5, 64, 90)): D(s, a + k, p, v)
        for k in ((0, 1.5, 3) if i % 2 == 0 else (1, 2)): D(s, a + k, 75, 92)
        for k in (0, 2): D(s, a + k, 36, 80)
        for k, p in ((0, near(r, 38)), (1.5, near(pcs[2], 43)), (3, near(r, 50))): s.note("bass", a + k, 0.9, p, 104)
        t = [near(pcs[1], 64), near(pcs[2], 67), near(pcs[0], 72)]
        for k in range(8):
            p = t[(0, 2, 1, 2, 0, 2, 1, 2)[k]]; s.note("klavier", a + k / 2, 0.32, p, 92); s.note("klavier", a + k / 2, 0.32, p + 12, 80)
        if i % 8 == 7:
            for k in range(8): D(s, a + 2 + k / 4, 65 if k < 4 else 66, 80 + 5 * k)

def dixie(s, at, cs, f):
    """Umzug: Tuba und Banjo wechseln sich ab, Marschtrommel rollt, Holzblock klappert"""
    for i, bar in enumerate(cs):
        a = at + 4 * i
        for (b, d, (r, pcs, bs)) in bar:
            for k in range(int(b), int(b + d)):
                if k % 2 == 0: s.note("tuba", a + k, 0.6, near(bs if k % 4 == 0 else pcs[2], 40), 108)
                for q in ((0, .5) if k % 2 else (0,)):
                    for j, p in enumerate(voicing(pcs, 62)): s.note("banjo", a + k + q + j * 0.012, 0.2, p, 92 if k % 2 else 64)
        for k in range(4): D(s, a + k, 36 if k % 2 == 0 else 38, 88); D(s, a + k, 42, 60)
        for k in (.5, 1.5, 2.5, 2.75, 3.5): D(s, a + k, 38, 56)
        if i % 4 == 3: D(s, a + 2, 76, 96); D(s, a + 2.5, 76, 90); D(s, a + 3, 77, 100)
        if i % 8 == 0: D(s, a, 49, 84)
        if i % 8 == 7: wirbel(s, a + 3, 1)

# ---------------------------------------------------------------- Stücke

def bau(s, groove, a, b, A, B, lead, soli, einstieg):
    """4 Takte Einstieg, Thema AABA, zwei Soli, Schluss mit allen. Je Stufe kommen Stimmen dazu"""
    st = s.st; ca, cb = bars(a), bars(b)
    if s.grau: # nur das Thema, eine Stimme und der Rhythmus
        for i, (cs, tx) in enumerate(((ca, A), (ca, A), (cb, B), (ca, A))):
            groove(s, 32 * i, cs, 0); w = "gedaempft" if (i == 2) != (lead == "klarinette") else "geige" if lead == "geige" else "klarinette"; s.line(w, 32 * i, tx, 96)
        return s, 128
    E = [ca[0]] * 3 + [ca[-1]]; andere = "klarinette" if lead != "klarinette" else "trompete"
    einstieg(s, E); at = 16
    for k, (sect, cs, tx) in enumerate((("a", ca, A), ("a", ca, A), ("b", cb, B), ("a", ca, A))):
        groove(s, at, cs, 0); D(s, at, 49, 92)
        satz(s, lead, at, tx, cs, 100, ("posaune",) if st == 1 or sect == "b" else BLECH if lead == "trompete" else ("alt", "posaune"))
        if k == 2 or st >= 3 and k: solo(s, andere, at, cs, 78, 66 if k == 2 else 74, 7 + k) # Gegenstimme
        at += 32
    for w, m in soli:
        groove(s, at, ca, st > 1); D(s, at, 49, 92); solo(s, w, at, ca, m, 108, 11)
        if st >= 2:
            for i in range(8) if st == 4 else (1, 3, 5, 7): # Zwischenrufe
                pcs = ca[i][0][2][1]
                for q in (2.5, 3): [s.note(x, at + 4 * i + q, .25, near(pcs[j % 3], 70 - 6 * j), 90) for j, x in enumerate(("trompete", "tr2", "alt", "posaune")) if x != w]
        if st == 4: solo(s, andere, at + 16, ca[4:], 84, 100, 13) # zweites Solo fällt ein
        at += 32
    for cs, tx in ((cb, B), (ca, A)):
        groove(s, at, cs, 1); D(s, at, 49, 104); satz(s, "trompete", at, tx, cs, 112, BLECH if st > 1 else ("posaune",))
        if st >= 2: solo(s, "klarinette", at, cs, 81, 78, 8)
        if lead != "trompete": s.line(lead, at, tx, 104)
        at += 32
    D(s, at - .5, 38, 90)
    if st >= 3: # Schellenkranz in Achteln, in Stufe 4 dazu Becken und Wirbel alle vier Takte
        for k in range(32, at * 2): D(s, k / 2, 54, (84 if k % 4 == 2 else 58) + 8 * (st - 3))
    if st == 4:
        for t in range(16, at, 16): D(s, t, 57, 92); D(s, t + 8, 55, 80); wirbel(s, t + 14, 2)
        for k in range(16, at): D(s, k, 53, 70)
    hoch = max(0, st - 2); s.ev = [(t, k, w, p + (hoch if w != "drums" else 0), v) for t, k, w, p, v in s.ev]
    return s, at

def schleich(st=0):
    s = Song(208 * FAKTOR[st] if st else 132, 0.64, 101); s.st = st; s.grau = not st; band_auf(s, ("bass", 32, 112, 60, 0))
    def los(s, E): # nur Stampfen, Klatschen und Rufe
        for i in range(4):
            for k in range(4): D(s, 4 * i + k, 36, 104); D(s, 4 * i + k, 39, 104); D(s, 4 * i + k, 38, 74); D(s, 4 * i + k + .5, 42, 70)
        for i in (0, 1, 2): satz(s, "trompete", 4 * i, "c5:.5 f5:.5! r:1 c5:.5 a5:.5! r:1", E, 112)
        satz(s, "trompete", 12, "e5:1'! e5:1'! g5:1.6! r:.4", E, 118); wirbel(s, 14)
    return bau(s, stomp, "F | F7 | Bb | Bbm6 | F | D7 | Gm7 C7 | F C7 |", "Bb | Bo | F | D7 | G7 | G7 | C7 | C7 |",
        "f4:.5 a4:.5 c5:1' d5:.5 c5:1'! r:.5 | r:.5 eb5:.5 c5:.5 a4:.5 f4:1' r:1 | f4:.5 bb4:.5 d5:1' f5:.5 d5:1'! r:.5 | r:.5 db5:.5 bb4:.5 g4:.5 f4:1' r:1 | c5:.5 f5:.5 a5:1' f5:.5 c5:1'! r:.5 | r:.5 f#5:.5 a5:.5 f#5:.5 d5:1' r:1 | g5:1' f5:.5 d5:.5 e5:1' c5:1' | f5:1'! r:1 c5:.5 c5:.5 c5:1'!",
        "d5:1'! d5:1'! r:1 d5:.5 f5:.5 | d5:1'! b4:1'! r:2 | c5:1'! c5:1'! r:1 c5:.5 f5:.5 | f#5:1'! d5:1'! r:2 | b4:.5 d5:.5 f5:1' d5:.5 b4:.5 g4:1' | r:.5 g4:.5 b4:.5 d5:.5 f5:1' r:1 | e5:1'! e5:1'! g5:1'! e5:1'! | c5:.5 d5:.5 e5:.5 f5:.5 g5:1'! r:1",
        "trompete", (("alt", 67), ("klavier", 77)), los)

def loeffel(st=0):
    s = Song(232 * FAKTOR[st] if st else 150, 0.62, 102); s.st = st; s.grau = not st; band_auf(s, ("bass", 32, 90, 60, 0), ("gitarre", 25, 84, 30, 0), ("git2", 24, 76, 98, 6), ("geige", 40, 127, 52, -4), ("geige2", 40, 127, 78, 6))
    def los(s, E): pompe(s, 0, E, 0); s.line("geige", 8, "d5:.5 eb5:.5 e5:.5 f5:.5 f#5:.5 g5:.5 g#5:.5 a5:.5 | bb5:.5 b5:.5 c6:.5 c#6:.5 ~d6:2", 104)
    s, n = bau(s, pompe, "Gm6 | Gm6 | D7 | D7 | D7 | D7 | Gm6 | Gm6 D7 |", "G7 | G7 | Cm6 | Cm6 | A7 | A7 | D7 | D7 |",
        "g5:.5 a5:.5 bb5:.5 a5:.5 g5:1' d5:1' | r:.5 bb5:.5 a5:.5 g5:.5 d5:1' r:1 | f#5:.5 g5:.5 a5:.5 g5:.5 f#5:1' d5:1' | r:.5 c6:.5 a5:.5 f#5:.5 d5:1' r:1 | eb5:.5 d5:.5 c#5:.5 d5:.5 f#5:1' a5:1' | c6:1.5 bb5:.5 a5:1' f#5:1' | g5:.5 bb5:.5 d6:1' bb5:.5 g5:.5 d5:1' | g5:1'! r:3",
        "~b5:2 g5:1' f5:1' | d5:.5 f5:.5 g5:.5 b5:.5 d6:1' r:1 | ~c6:2 g5:1' eb5:1' | c5:.5 eb5:.5 g5:.5 a5:.5 c6:1' r:1 | ~c#6:2 a5:1' g5:1' | e5:.5 g5:.5 a5:.5 c#6:.5 e6:1' r:1 | d6:1' c6:1' a5:1' f#5:1' | d5:.5 e5:.5 f#5:.5 a5:.5 d6:1'! r:1",
        "geige", (("geige", 79), ("gitarre", 69)), los)
    s.ev += [(t, k, "geige2", p, v) for t, k, w, p, v in s.ev if w == "geige"] # zu zweit setzen sie sich durch
    return s, n

def mitternacht(st=0):
    s = Song(184 * FAKTOR[st] if st else 116, 0.5, 103); s.st = st; s.grau = not st; band_auf(s, ("bass", 32, 116, 60, 0), ("sax", 66, 104, 60, 0))
    def los(s, E): mambo(s, 0, E, 0); satz(s, "trompete", 8, "c5:.5 c5:.5 r:.5 eb5:.5 r:.5 g5:.5 r:1 | b4:.5 d5:.5 f5:.5 ab5:.5 g5:1'! r:1", E, 112)
    return bau(s, mambo, "Cm6 | Cm6 | G7 | G7 | G7 | G7 | Cm6 | Cm6 |", "Ab7 | Ab7 | Eb | Eb | D7 | D7 | G7 | G7 |",
        "c5:1'! r:.5 c5:.5 eb5:.5 c5:.5 g4:1' | r:.5 c5:.5 d5:.5 eb5:.5 r:.5 c5:.5 r:1 | d5:1'! r:.5 d5:.5 f5:.5 d5:.5 b4:1' | r:.5 b4:.5 d5:.5 f5:.5 r:.5 d5:.5 r:1 | g5:1'! r:.5 g5:.5 ab5:.5 f5:.5 d5:1' | r:.5 b4:.5 d5:.5 f5:.5 r:.5 ab5:.5 r:1 | g5:.5 f5:.5 eb5:.5 d5:.5 c5:1' g4:1' | c5:1'! r:3",
        "~c5:3 eb5:1' | gb5:1' eb5:1' c5:1' r:1 | ~bb4:3 eb5:1' | g5:1' eb5:1' bb4:1' r:1 | ~a4:3 c5:1' | f#5:1' d5:1' c5:1' r:1 | b4:1'! r:.5 d5:.5 r:.5 f5:.5 r:1 | g5:.5 g5:.5 g5:1'! r:2",
        "trompete", (("trompete", 72), ("sax", 64)), los)

def tour(st=0):
    s = Song(240 * FAKTOR[st] if st else 140, 0.62, 104); s.st = st; s.grau = not st; band_auf(s, ("tuba", 58, 112, 60, 0), ("banjo", 105, 88, 30, 0))
    def los(s, E):
        for k in range(24): D(s, k / 2, 38, 70 + (30 if k % 4 == 0 else 0))
        for k in range(0, 12, 2): D(s, k, 36, 100)
        satz(s, "trompete", 8, "f5:1'! f5:1'! f5:.5 g5:.5 a5:1' | ~bb5:2! r:2", E, 112); wirbel(s, 14)
    return bau(s, dixie, "Bb | Bb | C7 | C7 | F7 | F7 | Bb | Bb F7 |", "D7 | D7 | G7 | G7 | C7 | C7 | F7 | F7 |",
        "bb4:1' d5:1' f5:1.5 d5:.5 | g5:1' f5:1' d5:2 | e5:1' g5:1' bb5:1.5 g5:.5 | e5:1' c5:1' r:2 | a4:1' c5:1' eb5:1.5 c5:.5 | f5:1' eb5:1' c5:1' a4:1' | d5:1' f5:1' d5:1' bb4:1' | bb4:1'! r:1 f5:1'! r:1",
        "~f#5:3 d5:1' | a5:1' f#5:1' d5:1' r:1 | ~f5:3 d5:1' | b4:1' d5:1' g5:1' r:1 | ~e5:3 c5:1' | g5:1' e5:1' c5:1' r:1 | eb5:1' r:1 eb5:1' r:1 | f5:.5 f5:.5 f5:1'! f5:1'! r:1",
        "trompete", (("klarinette", 79), ("posaune", 57)), los)

STUECKE = {"schleich": schleich, "loeffel": loeffel, "mitternacht": mitternacht, "tour": tour}
PIECES = {f"{n}-{art}": (lambda f=f, i=i: f(i)) for n, f in STUECKE.items() for i, art in enumerate(("alt", "voll1", "voll2", "voll3", "voll4"))}
if __name__ == "__main__":
    for name in sys.argv[2:] or PIECES:
        s, n = PIECES[name](); x = s.render(f"{sys.argv[1]}/{name}", beats=n)
        x = grammofon(x) if s.grau else norm(x, -19.5 + s.st * 0.25); save(f"{sys.argv[1]}/{name}.wav", x)
        print(name, s.bpm, n, round(len(x) / RATE, 3), "s")
