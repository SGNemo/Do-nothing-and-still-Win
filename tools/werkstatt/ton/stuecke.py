"""Die Stücke. Alles selbst geschrieben. python3 stuecke.py <Ausgabeordner>"""
import sys
from band import *

def rhythm(s, start, chords, style="zwei", fill=True):
    """Bass, Banjo, Klavier und Besen für eine Folge von Takten"""
    prev = None
    for i, bar in enumerate(chords):
        at = start + i * 4
        for (b, d, (r, pcs, bass)) in bar:
            nxt = None
            if style == "zwei":
                s.note("tuba", at + b, 0.7, near(bass, 40), 92)
                if d >= 4: s.note("tuba", at + b + 2, 0.7, near(pcs[2], 40 if (pcs[2] - bass) % 12 != 7 else 36), 86)
            else: # laufender Zupfbass, chromatisch auf den nächsten Akkord zu
                flat = [c for bb in chords[i:] + [chords[0]] for c in bb]
                nx = flat[bar.index((b, d, (r, pcs, bass))) + 1][2][2]
                a = near(bass, 41); z = near(nx, 41)
                steps = [a, near(pcs[1], a + 3), near(pcs[2], a + 6), z + (1 if z < a + 4 else -1)] if d >= 4 else [a, z + (1 if z <= a else -1)]
                for k, p in enumerate(steps): s.note("tuba", at + b + k, 0.85, p, 88 - 8 * (k % 2))
            v = voicing(pcs, 58)
            for k in range(int(b), int(b + d)):
                if k % 2 == 1:
                    for j, p in enumerate(v): s.note("banjo", at + k + j * 0.012, 0.3, p + 0, 66, 0.004)
                    for p in voicing(pcs, 65): s.note("klavier", at + k, 0.28, p, 54)
        for k in range(4):
            s.note("drums", at + k, 0.2, 42 if k % 2 else 51, 40 if k % 2 else 34)
            if k % 2: s.note("drums", at + k + 0.5, 0.2, 51, 28); s.note("drums", at + k, 0.2, 38, 34)
            elif style == "zwei": s.note("drums", at + k, 0.2, 36, 44)
        if fill and i % 8 == 7:
            for k, p in ((2, 76), (2.5, 77), (3, 76)): s.note("drums", at + k, 0.2, p, 62)

def players(s):
    s.player("klarinette", 71, 92, 54); s.player("trompete", 59, 84, 76); s.player("posaune", 57, 74, 84)
    s.player("tuba", 58, 80, 60); s.player("banjo", 105, 96, 38); s.player("klavier", 3, 98, 46)
    s.player("vibra", 11, 120, 72); s.player("drums", "drums", 122); s.player("fagott", 70, 96, 58); s.player("glocke", 9, 74, 80)

A1 = "F | F/a Abo | Gm7 | C7 | F D7 | Gm7 C7 | F F7/a Bb Bo | F/c C7 |"
A2 = "F | F/a Abo | Gm7 | C7 | F D7 | Gm7 C7 | F F7/a Bb Bo | F/c C7 F F |"
B = "A7 | A7 | D7 | D7 | G7 | G7 | Gm7 | C7 |"

def bummel():
    """Der Kessel geht spazieren: F-Dur, Zweier-Takt, AABA, dann eine Runde mit wenig Melodie"""
    s = Song(116, 0.64, 3); players(s)
    ca, ce, cb = bars(A1), bars(A2), bars(B)
    def head(at, end, vel=84, who="klarinette"):
        s.line(who, at, "r:.5 c5:.5 d5:.5 c5:.5 a4:1' f4:1' | ~a4:1 c5:1' b4:.5 d5:.5 b4:1' | ~bb4:1.5 g4:.5 d5:2 | r:.5 e5:.5 d5:.5 c5:.5 bb4:1' g4:1' |"
            "a4:.5 c5:.5 ~f5:1! f#5:1' d5:1' | g5:1' f5:.5 d5:.5 c5:1' e5:1' | f5:1' eb5:1' d5:1' b4:1' | " +
            ("c5:.5 a4:.5 g4:1' f4:1'! r:1" if end else "c5:.5 a4:.5 g4:1 e4:1' r:1"), vel)
    def bridge(at):
        s.line("trompete", at, "~e5:1.5 c#5:.5 a4:2 | r:4 | ~d5:1.5 c5:.5 a4:2 | r:4 | g4:.5 b4:.5 d5:1' ~f5:2 | r:4 | bb4:.5 d5:.5 g5:1' f5:.5 d5:.5 bb4:1' | c5:1'! r:1 c5:.5 c5:.5 c5:1'!", 88)
        s.line("klarinette", at + 4, "r:1 e5:.5 g5:.5 a5:.5 g5:.5 e5:1'", 70); s.line("klarinette", at + 12, "r:1 d5:.5 f#5:.5 a5:.5 f#5:.5 d5:1'", 70)
        s.line("klarinette", at + 20, "r:1 d5:.5 g5:.5 b5:.5 a5:.5 g5:1'", 72)
    rhythm(s, 0, ca); head(0, False)
    rhythm(s, 32, ce); head(32, True)
    s.line("trompete", 32, "r:4 | r:2 r:2 | g4:1' bb4:1' d4:1' g4:1' | r:4 | f4:1' a4:1' a4:1' c5:1' | bb4:1' bb4:1' g4:1' bb4:1' | a4:1' a4:1' bb4:1' ab4:1' | a4:1' bb4:1' a4:1'!", 66)
    s.line("posaune", 32, "~f3:2 r:2 | r:4 | ~g3:2 r:2 | ~c4:1.5 bb3:.5 g3:2 | r:4 | r:4 | r:4 | r:2 ~f3:1'!", 74)
    rhythm(s, 64, cb); bridge(64)
    s.line("posaune", 64, "a3:4 | ~g3:3 r:1 | f#3:4 | ~c4:3 r:1 | f3:4 | ~b3:3 r:1 | ~bb3:3 r:1 | c4:1' r:3", 60)
    rhythm(s, 96, ce); head(96, True, 88); s.line("trompete", 96, "a4:1' r:3 | f4:1 a4:1' f4:1' r:1 | d4:1.5 d4:.5 bb4:2 | r:4 | f4:1' a4:1' c5:1' a4:1' | d5:1' bb4:1' g4:1' bb4:1' | c5:1' c5:1' bb4:1' ab4:1' | a4:1' bb4:1' a4:1'!", 70)
    s.line("posaune", 96, "~f3:2 c3:2 | f3:1' a3:1' ab3:1' r:1 | ~g3:2 r:2 | ~c4:1.5 bb3:.5 g3:2 | f3:2 f#3:2 | g3:2 c3:2 | r:4 | r:2 ~f3:1'!", 70)
    # zweite Runde: Luft. Vibrafon tupft, Bass und Banjo gehen weiter
    rhythm(s, 128, ca); s.line("vibra", 128, "r:2 a5:.5 c6:.5 r:1 | r:4 | r:1 bb5:.5 d6:.5 g5:2 | r:4 | r:2 f#5:.5 a5:.5 c6:1 | r:4 | f5:1 r:3 | r:4", 82)
    rhythm(s, 160, ce); s.line("vibra", 160, "r:4 | r:1 f5:.5 ab5:.5 b5:2 | r:4 | r:1 e5:.5 g5:.5 bb5:2 | r:4 | d5:.5 f5:.5 g5:1 r:2 | r:4 | r:1 e5:.5 g5:.5 f5:1", 80)
    s.line("fagott", 176, "r:.5 c3:.5 f3:1' a3:1' f#3:1' | g3:1' bb3:1' g3:1' e3:1' | f3:1' r:3 | r:4", 76)
    rhythm(s, 192, cb); s.line("fagott", 192, "r:4 | a2:.5 c#3:.5 e3:1' g3:1' e3:1' | r:4 | d3:.5 f#3:.5 a3:1' c4:1' a3:1' | r:4 | g2:.5 b2:.5 d3:1' f3:1' d3:1' | r:4 | c3:1' e3:1' g3:1' bb3:1'", 82)
    rhythm(s, 224, ce); head(224, True, 74, "vibra")
    return s, 256

SA = "Dm6 | Dm6 | Gm6 | Gm6 | Dm6 | Bb7 A7 | Dm6 | Eh A7 |"
SB = "Gm6 | Gm6 | Dm6 | Dm6 | E7 | E7 | A7 | A7 |"

def groove(s, start, cs):
    """Laufender Bass, Zupfer, Banjo und Besen für alle Stücke im Stil von schleich"""
    def zup(at, cs):
        for i, bar in enumerate(cs):
            for (b, d, (r, pcs, _)) in bar:
                for k in range(int(b), int(b + d)):
                    for p in voicing(pcs, 62): s.note("zupf", at + i * 4 + k, 0.3, p, 62 if k % 2 else 56)
            # Jede Viertel schlägt hörbar an, dazu geschwungene Achtel. Ohne das wirkt das Stück halb so schnell.
            D = lambda k, p, v: s.note("drums", at + i * 4 + k, 0.2, p, v)
            for k in range(4):
                D(k, 36, 62 if k % 2 == 0 else 58); D(k, 51, 72 if k % 2 == 0 else 78); D(k + 0.5, 51, 50 if k % 2 else 38)
                D(k, 37, 74 if k % 2 else 60); D(k, 44, 60 if k % 2 else 50)
            if i % 4 == 3: D(2.5, 38, 46); D(3.5, 38, 58)
            for (b, d, (r, pcs, _)) in bar: # Banjo treibt auf allen vier, Klavier antwortet auf den Achteln
                v = voicing(pcs, 58)
                for k in range(int(b), int(b + d)):
                    for j, p in enumerate(v): s.note("banjo", at + i * 4 + k + j * 0.012, 0.25, p, 72 if k % 2 else 66, 0.004)
                    if k in (1, 2): 
                        for p in voicing(pcs, 65): s.note("klavier", at + i * 4 + k + 0.5, 0.2, p, 52)
    def bass(at, cs):
        n = len(s.ev); rhythm(s, at, cs, "vier", False)
        s.ev = s.ev[:n] + [e for e in s.ev[n:] if e[2] == "tuba"]
    bass(start, cs); zup(start, cs)

def leise_band(s):
    players(s); s.ch["tuba"] = (s.ch["tuba"][0], 32, 90, 60, 0, 24); s.ch["drums"] = (9, 32, 82, 64, 0, 30); s.player("zupf", 45, 118, 40)

def schleich(bpm=120):
    """Auf Zehenspitzen: d-Moll, langsamer, Zupfbass und Fagott. Mit Absicht ohne die bekannte Agenten-Halbtonlinie"""
    s = Song(bpm, 0.66, 8); players(s); s.ch["tuba"] = (s.ch["tuba"][0], 32, 90, 60, 0, 24); s.ch["drums"] = (9, 32, 82, 64, 0, 30)
    s.player("zupf", 45, 118, 40)
    ca, cb = bars(SA), bars(SB)
    def head(at, who="fagott", vel=92, up=0):
        s.line(who, at, "d3:1' f3:1' a3:1' r:1 | r:1 b3:.5 a3:.5 f3:1' d3:1' | g3:1' bb3:1' ~e4:1.5 d4:.5 | r:4 | d4:.5 a3:.5 f3:1' r:.5 e3:.5 f3:1' | ab3:1' f3:1' g3:1' e3:1' | d3:2 r:2 | r:4", vel, up=up)
    for at, cs in ((0, ca), (32, ca), (64, cb), (96, ca)): groove(s, at, cs)
    head(0)
    s.line("vibra", 12, "r:1 e5:.5 g5:.5 bb5:1 r:1", 62); s.line("vibra", 28, "r:1 bb4:.5 d5:.5 g5:1 c#5:1", 62)
    head(32); s.line("trompete", 32, "r:4 | r:4 | r:4 | r:1 ~d5:.5 e5:.5 g5:1' e5:1' | r:4 | r:4 | r:1 ~a5:.5! g5:.5 f5:1' d5:1' | r:1 g4:.5 bb4:.5 c#5:1' e5:1'", 78)
    s.line("klarinette", 64, "~d5:2 bb4:1' g4:1' | r:1 a4:.5 bb4:.5 d5:1' e5:1' | ~f5:2 d5:1' a4:1' | r:4 | ~e5:1.5 d5:.5 b4:1' g#4:1' | r:4 | a4:.5 c#5:.5 e5:1' g5:2 | r:2 e5:.5 c#5:.5 a4:1'", 82)
    s.line("fagott", 76, "r:1 d3:.5 f3:.5 a3:1' d3:1'", 86); s.line("fagott", 84, "r:1 e3:.5 g#3:.5 b3:1' d4:1'", 86)
    head(96, "fagott"); head(96, "klarinette", 66, 24)
    s.line("glocke", 108, "r:1 e6:.5 g6:.5 bb6:2", 44)
    return s, 128

def form(s, a, b):
    ca, cb = bars(a), bars(b)
    for at, cs in ((0, ca), (32, ca), (64, cb), (96, ca)): groove(s, at, cs)

def loeffel():
    """Löffeldieb: g-Moll. Klarinette schleicht, die Posaune ertappt sie"""
    s = Song(120, 0.66, 21); leise_band(s)
    form(s, "Gm6 | D7 | Gm6 | G7 | Cm6 | Gm6 | Ah D7 | Gm6 D7 |", "Cm6 | Cm6 | Gm6 | Gm6 | Eb7 | Eb7 | Ah | D7 |")
    A = "g4:.5 bb4:.5 d5:1' r:.5 c#5:.5 d5:1' | c5:1' a4:1' f#4:1.5 r:.5 | g4:.5 bb4:.5 d5:1' r:.5 e5:.5 d5:1' | ~f5:1.5 d5:.5 b4:1' r:1 | eb5:1' c5:1' a4:1' c5:1' | bb4:1.5 g4:.5 d4:2 | eb5:.5 c5:.5 a4:1' f#4:1' a4:1' | g4:1'! r:3"
    s.line("klarinette", 0, A, 84); s.line("klarinette", 32, A, 86); s.line("klarinette", 96, A, 88)
    s.line("posaune", 32, "r:4 | r:2 ~f#3:1' a3:1' | r:4 | r:2 ~b3:1' g3:1' | ~c4:2 a3:2 | g3:1' d3:1' r:2 | r:4 | r:1 d3:1' g3:1'! r:1", 74)
    s.line("posaune", 64, "~c4:2 a3:1' eb3:1' | r:4 | ~bb3:2 g3:1' d3:1' | r:4 | ~g3:1.5 bb3:.5 db4:2 | r:4 | ~c4:2 a3:2 | f#3:1' a3:1' c4:1' r:1", 90)
    s.line("klarinette", 68, "r:1 c5:.5 eb5:.5 g5:1' eb5:1' | r:4 | r:1 bb4:.5 d5:.5 g5:1' e5:1' | r:4 | r:1 bb4:.5 db5:.5 eb5:1' g5:1' | r:4 | r:3 d5:.5 c#5:.5", 74)
    s.line("vibra", 96, "r:4 | r:2 a5:.5 c6:.5 f#5:1' | r:4 | r:2 f5:.5 g5:.5 b5:1' | r:4 | r:2 d5:.5 g5:.5 bb5:1' | r:4 | r:1 d5:.5 e5:.5 g5:1' r:1", 66)
    return s, 128

def mitternacht():
    """Mitternachtstopf: a-Moll, luftig. Vibrafon oben, Fagott unten"""
    s = Song(120, 0.66, 33); leise_band(s)
    form(s, "Am6 | Am6 | F7 | E7 | Am6 | D7 | Bh E7 | Am6 E7 |", "Dm6 | Dm6 | Am6 | Am6 | B7 | B7 | E7 | E7 |")
    A = "r:1 e5:.5 a5:.5 c6:1.5 b5:.5 | a5:1' f#5:1' e5:2 | r:1 eb5:.5 f5:.5 a5:1' c6:1' | b5:1.5 g#5:.5 e5:2 | r:1 c5:.5 e5:.5 a5:1.5 g5:.5 | f#5:1' d5:1' a4:2 | r:.5 d5:.5 f5:.5 a5:.5 g#5:1' e5:1' | a5:2 r:2"
    s.line("vibra", 0, A, 84); s.line("vibra", 32, A, 84)
    s.line("fagott", 32, "r:4 | r:2 c3:1' e3:1' | r:4 | r:2 g#3:1' e3:1' | r:4 | r:2 f#3:1' d3:1' | r:4 | a2:.5 c3:.5 e3:1' a2:1'! r:1", 84)
    s.line("fagott", 64, "d3:1' f3:1' b3:1.5 a3:.5 | f3:1' d3:1' r:2 | c3:1' e3:1' a3:1.5 f#3:.5 | e3:1' c3:1' r:2 | b2:1' d#3:1' f#3:1' a3:1' | b3:2 r:2 | g#3:1' b3:1' d4:1.5 b3:.5 | e3:1'! r:3", 94)
    s.line("vibra", 68, "r:2 a5:.5 f5:.5 d5:1' | r:4 | r:2 e5:.5 c5:.5 a4:1' | r:4 | r:1 f#5:.5 a5:.5 b5:1' d#5:1' | r:4 | r:1 b5:.5 g#5:.5 e5:2", 76)
    s.line("klarinette", 96, A, 76, up=-12); s.line("vibra", 96, "r:4 | r:2 c6:.5 a5:.5 f#5:1' | r:4 | r:2 d6:.5 b5:.5 g#5:1' | r:4 | r:2 a5:.5 f#5:.5 d5:1' | r:4 | r:1 e5:.5 a5:.5 b5:1' e5:1'", 74)
    return s, 128

def tour():
    """Krumme Tour: c-Moll. Gestopfte Trompete fragt, Fagott murrt zurück"""
    s = Song(120, 0.66, 45); leise_band(s)
    form(s, "Cm6 | Cm6 | Ab7 | G7 | Cm6 | F7 | Dh G7 | Cm6 |", "Fm6 | Fm6 | Cm6 | Cm6 | D7 | D7 | G7 | G7 |")
    A = "~eb5:1.5 d5:.5 c5:1' a4:1' | r:4 | ~gb5:1.5 eb5:.5 c5:1' ab4:1' | r:4 | g4:.5 c5:.5 eb5:1' r:.5 d5:.5 c5:1' | ~a4:2 f4:1' a4:1' | ab4:1' f4:1' g4:1' b4:1' | c5:2! r:2"
    R = "r:4 | r:1 g3:.5 eb3:.5 c3:1' a2:1' | r:4 | r:1 b2:.5 d3:.5 f3:1' g3:1' | r:4 | r:4 | r:4 | r:2 g2:1' c3:1'!"
    for at, v in ((0, 88), (32, 88), (96, 92)): s.line("trompete", at, A, v); s.line("fagott", at, R, 92)
    s.line("posaune", 32, "~c4:2 a3:2 | r:4 | ~c4:2 ab3:2 | r:4 | r:4 | ~f3:2 a3:2 | ~d3:2 ~f3:2 | eb3:2 r:2", 64)
    s.line("klarinette", 64, "~ab4:1.5 c5:.5 f5:1' d5:1' | c5:1' ab4:1' r:2 | ~g4:1.5 c5:.5 eb5:1' a5:1' | g5:1' eb5:1' r:2 | f#5:1' d5:1' c5:1' a4:1' | ~c5:3 r:1 | b4:.5 d5:.5 f5:1' ab5:1' f5:1' | d5:1' b4:1' g4:1' r:1", 86)
    s.line("posaune", 68, "r:2 ~d3:1' f3:1' | r:4 | r:2 ~eb3:1' c3:1'", 72)
    s.line("klarinette", 96, "c5:1.5 bb4:.5 a4:1' eb4:1' | r:4 | eb5:1.5 c5:.5 ab4:1' eb4:1' | r:4 | r:4 | ~c5:2 a4:1' c5:1' | f4:1' ab4:1' b4:1' d5:1' | eb5:2! r:2", 66)
    return s, 128

PIECES = {"loeffel": loeffel, "mitternacht": mitternacht, "tour": tour, "bummel": bummel, "schleich": schleich}
if __name__ == "__main__":
    out = sys.argv[1]
    for name, f in PIECES.items():
        if len(sys.argv) > 2 and name not in sys.argv[2:]: continue
        s, n = f(); x = norm(s.render(out + "/" + name, beats=n), -20)
        save(f"{out}/{name}-voll.wav", x); save(f"{out}/{name}-alt.wav", grammofon(x))
        print(name, s.bpm, n, round(len(x) / RATE, 1), "s")
