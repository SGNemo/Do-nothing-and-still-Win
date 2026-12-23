"""Hörvorlagen für ein Songmodell: Boss, Kino, Western-Zugfahrt, Western-Boss, Western-Saloon, Krimi, Krimi-Boss. Klang roh, Melodie, Ablauf und Tempo sind gemeint.
python3 vorlagen.py <Ordner> [boss kino zug zugboss saloon krimi krimiboss]"""
import sys
from band import *
from stuecke import solo
from party import D, satz, wirbel

TIEF = ("posaune", "tuba", "bari")

def band_da(s, *mehr):
    for n, p, v, pan, c in (("trompete", 56, 116, 76, 0), ("tr2", 56, 104, 88, 7), ("posaune", 57, 120, 84, 4), ("klarinette", 71, 112, 50, 0), ("klavier", 3, 100, 40, 0), ("bass", 32, 112, 60, 0)) + mehr:
        s.player(n, p, v, pan, 0, 34, c)
    s.player("drums", "drums", 92)

def tief(s, at, text, vel=112):
    s.line("posaune", at, text, vel)
    if "bari" in s.ch: s.line("bari", at, text, vel - 8)
    s.line("tuba", at, text, vel - 6, up=-12)

def gehen(s, a, bar, vel=100):
    for b, d, (r, pcs, bs) in bar:
        u = near(r, 38); f = (u, near(pcs[1], u + 4), near(pcs[2], u + 7), u + 9 if len(pcs) < 4 or pcs[3] != (r + 10) % 12 else u + 10)
        for k in range(int(d)): s.note("bass", a + b + k, 0.85, f[k % 4], vel)

def schlag_auf(s, at, cs, wer=("trompete", "tr2", "posaune", "klavier"), q=0.0, vel=118):
    """Kurzer Akkord aller Bläser"""
    pcs = cs[1]
    for w, m in zip(wer, (77, 70, 58, 65)):
        for p in (voicing(pcs, m) if w == "klavier" else [near(pcs[0 if m in (77, 58) else 1], m)]): s.note(w, at + q, 0.3, p, vel, 0.005)

def schluss(s, at, c, extra=()):
    """Ein kurzer, trockener Schlag aller Instrumente"""
    cs = chord(c); schlag_auf(s, at, cs, vel=124); s.note("bass", at, 0.4, near(cs[0], 36), 120, 0.005)
    for w, m in extra: s.note(w, at, 0.4, near(cs[0], m), 122, 0.005)
    for p in (36, 38, 55): D(s, at, p, 118)

# ---------------------------------------------------------------- Boss

def boss():
    s = Song(220, 0.64, 201); band_da(s, ("tuba", 58, 112, 60, 0), ("bari", 67, 110, 44, 0))
    CA, CB = bars("Dm | Dm | Gm | A7 | Dm | Dm | Bb7 A7 | Dm |"), bars("Gm | Gm | Dm | Dm | E7 | E7 | A7 | A7 |")
    R = "d3:1'! f3:.5 d3:.5 a3:1' g3:.5 f3:.5 | d3:1'! r:3 | g3:1'! bb3:.5 g3:.5 d4:1' c4:.5 bb3:.5 | a3:1'! r:3 | d3:1'! f3:.5 d3:.5 a3:1' g3:.5 f3:.5 | d3:1'! r:3 | bb3:1'! ab3:1' a3:1'! e3:1' | d3:1'! r:1 d3:1'! r:1"
    T = "r:4 | r:1 a5:.5! a5:.5! c6:1'! a5:1' | r:4 | r:1 g5:.5! g5:.5! c#6:1'! a5:1' | r:4 | r:1 a5:.5! a5:.5! d6:1'! r:1 | r:4 | r:1 a5:1'! r:1 d6:1'!"
    K = "r:4 | r:2.5 d6:.5 c6:.5 a5:.5 | bb5:.5 a5:.5 g5:.5 f5:.5 d5:1' r:1 | r:2.5 e6:.5 c#6:.5 bb5:.5 | a5:.5 g5:.5 f5:.5 e5:.5 d5:1' r:1 | r:2.5 f6:.5 d6:.5 a5:.5 | f6:.5 d6:.5 ab5:1' e6:.5 c#6:.5 g5:1' | f5:1' r:3"
    B = "~bb5:2 g5:1' d5:1' | g5:.5 a5:.5 bb5:.5 c6:.5 d6:1' r:1 | ~a5:2 f5:1' d5:1' | f5:.5 g5:.5 a5:.5 c6:.5 a5:1' r:1 | ~b5:2 g#5:1' e5:1' | g#5:.5 a5:.5 b5:.5 d6:.5 e6:1' r:1 | c#6:1'! a5:1' g5:1' e5:1' | a5:.5 a5:.5 a5:1'! r:2"
    def toms(at, cs, voll=1):
        for i, bar in enumerate(cs):
            a = at + 4 * i; gehen(s, a, bar)
            for k in range(8): D(s, a + k / 2, (41, 41, 45, 41, 43, 41, 47, 45)[k], (108, 62, 84, 64, 102, 62, 92, 74)[k])
            for k in range(4):
                D(s, a + k, 36, 104 if k % 2 == 0 else 80); D(s, a + k, 51, 66 + 20 * (voll > 1)); 
                if voll and k % 2: D(s, a + k, 38, 92)
            for b, d, c in bar:
                for k in range(int(b), int(b + d)):
                    for p in voicing(c[1], 62): s.note("klavier", a + k + 0.5, 0.2, p, 72)
            if i == 7: wirbel(s, a + 2)
    def A(at, stimmen=1):
        toms(at, CA, stimmen); tief(s, at, R)
        satz(s, "trompete", at, T, CA, 116, ("tr2",))
        if stimmen: s.line("klarinette", at, K, 98)
    for i in range(4):
        for k in range(8): D(s, 4 * i + k / 2, (41, 41, 45, 41, 43, 41, 45, 41)[k], (122, 70, 92, 70, 114, 70, 96, 78)[k])
        D(s, 4 * i, 36, 120); D(s, 4 * i + 2, 36, 108)
    tief(s, 0, "d3:2! r:2 | d3:2! r:2 | d3:1'! r:1 f3:1'! r:1 | g3:1'! ab3:1'! a3:1'! r:1", 118)
    at = 16
    def Bteil(at, voll=1):
        toms(at, CB, voll); satz(s, "trompete", at, B, CB, 112, ("tr2", "posaune"))
        if voll > 1: solo(s, "klarinette", at, CB, 84, 86, 8)
        for i, bar in enumerate(CB): s.note("tuba", at + 4 * i, 0.8, near(bar[0][2][0], 34), 108); s.note("bari", at + 4 * i + 2, 0.6, near(bar[0][2][2], 50), 100)
    for t in (lambda a: A(a, 0), A, Bteil, A): t(at); D(s, at, 49, 108); at += 32
    toms(at, CA + CA, 1); solo(s, "klarinette", at, CA + CA, 80, 110, 12) # Klarinette rennt weg, tiefes Blech tritt nach
    for i in range(1, 16, 2): tief(s, at + 4 * i, "r:2 d3:1'! d3:1'!" if i % 4 == 1 else "r:1 a3:1'! g3:.5 f3:.5 d3:1'!", 108)
    at += 64
    for t in (Bteil, A): t(at); D(s, at, 49, 108); at += 32
    for i in range(12): # Trommelsolo, das Blech schlägt dazwischen
        a = at + 4 * i; muster = s.rng.choice(((41, 45, 47, 45), (47, 47, 45, 41), (50, 48, 45, 41), (41, 41, 50, 48)))
        for k in range(8 if i % 4 < 2 else 16):
            n = 8 if i % 4 < 2 else 16; q = k * 4 / n; D(s, a + q, muster[(k * 4 // n + k) % 4], 116 if k % (n // 4) == 0 else 78)
        for k in range(4): D(s, a + k, 36, 96)
        if i % 2 == 0: schlag_auf(s, a, chord(("Dm", "Gm", "A7")[i // 4])); 
        if i % 4 == 3: schlag_auf(s, a + 2.5, chord(("Gm", "A7", "A7")[i // 4]))
        s.note("tuba", a, 0.5, near(chord(("Dm", "Gm", "A7")[i // 4])[0], 34), 112)
    at += 48
    for k, t in enumerate((A, Bteil, A, A)): # alle zugleich
        t(at, 2); D(s, at, 57, 116)
        if k != 1: solo(s, "tr2", at, CA, 77, 92, 8)
        for i in range(0, 32, 4): D(s, at + i + 2, 55, 88)
        at += 32
    tief(s, at, "d3:1'! f3:.5 d3:.5 a3:1'! r:1 | d3:1'! f3:.5 d3:.5 a3:1'! r:1", 120); wirbel(s, at + 3, 1); wirbel(s, at + 6, 2)
    schluss(s, at + 8, "Dm", (("tuba", 34), ("bari", 50), ("klarinette", 86)))
    return s, at + 8

# ---------------------------------------------------------------- Kino

def kino():
    s = Song(138, 0.65, 202); band_da(s); s.player("gedaempft", 59, 118, 70)
    c = s.ch["drums"]; s.ch["drums"] = (9, 40, 64) + c[3:]; s.ch["klavier"] = s.ch["klavier"][:1] + (0, 90) + s.ch["klavier"][3:]
    s.ch["bass"] = s.ch["bass"][:2] + (96,) + s.ch["bass"][3:]
    CA, CB = bars("Eb | Eb C7 | Fm7 | Bb7 | Eb | Eb7 Ab | Fm7 Bb7 | Eb |"), bars("Ab | Ab | Eb | C7 | F7 | F7 | Bb7 | Bb7 |")
    A = "bb4:.5 c5:.5 eb5:1 g5:1' f5:.5 eb5:.5 | c5:1 bb4:1' r:1 e5:1' | f5:.5 eb5:.5 c5:1 ab4:1' c5:1' | bb4:1 d5:1' r:2 | bb4:.5 c5:.5 eb5:1 g5:1' f5:.5 eb5:.5 | db5:1 eb5:1' c5:1 ab4:1' | g4:.5 ab4:.5 c5:1' f5:.5 d5:.5 bb4:1' | eb5:1' r:1 eb5:1' r:1"
    B = "~c5:2 eb5:1 ab5:1' | g5:.5 f5:.5 eb5:1' c5:1' r:1 | ~bb4:2 eb5:1 g5:1' | e5:.5 g5:.5 bb5:1' r:2 | ~a4:2 c5:1 f5:1' | eb5:.5 d5:.5 c5:1' a4:1' r:1 | f5:1' r:1 d5:1' r:1 | bb4:.5 c5:.5 d5:.5 f5:.5 ab5:1' r:1"
    def stride(at, cs, klavier=1, pause=()):
        for i, bar in enumerate(cs):
            if i in pause: continue
            a = at + 4 * i
            for k in range(4): D(s, a + k, 38, 74 if k % 2 else 48); D(s, a + k, 36, 46); D(s, a + k, 51, 50)
            for k in (1.5, 3.5): D(s, a + k, 51, 44); D(s, a + k, 38, 34)
            for k in (1, 3): D(s, a + k, 44, 56)
            for b, d, (r, pcs, bs) in bar:
                for k in range(int(b), int(b + d)):
                    if k % 2 == 0: s.note("klavier", a + k, 0.6, near(r if k % 4 == 0 or d < 4 else pcs[2], 41), 76)
                    else:
                        for p in voicing(pcs, 58): s.note("klavier", a + k, 0.25, p, 66)
            gehen(s, a, bar, 92)
    def einwurf(at, text): s.line("posaune", at, text, 84)
    s.line("klavier", 0, "bb5:.5 c6:.5 eb6:1' r:2 | bb4:.5 c5:.5 eb5:1' r:2 | bb3:.5 c4:.5 eb4:.5 g4:.5 bb4:.5 d5:.5 f5:.5 ab5:.5 | g5+ab5:1'! r:1 g5+bb5:1' r:1", 92)
    einwurf(4, "r:2.5 ~g3:1.5"); D(s, 13, 51, 80); s.line("bass", 12, "eb2:1' r:1 bb2:1' r:1", 96)
    at = 16
    for cs, tx, w in ((CA, A, "gedaempft"), (CA, A, "gedaempft"), (CB, B, "klarinette"), (CA, A, "gedaempft")):
        stride(at, cs); s.line(w, at, tx, 100)
        if at > 16 and cs is CA: s.line("klarinette", at + 12, "r:2 f5:.5 ab5:.5 bb5:1'", 82)
        if cs is CA: einwurf(at + 28, "r:1 bb3:1' r:1 ~eb4:1'")
        else: s.line("gedaempft", at + 12, "r:2 c5:.5 e5:.5 g5:1'", 84); einwurf(at + 20, "r:3 ~f3:1'")
        at += 32
    # Klavier: spielt sich fest, haut daneben, die Band wartet
    stride(at, CA + CA, pause=(3, 7, 11, 14, 15)); solo(s, "klavier", at, CA, 79, 104, 10); solo(s, "klavier", at + 32, CA[:6], 81, 106, 10)
    for i, tx in ((3, "a5+bb5:1'! r:1 a5+bb5:1'! bb5:1'"), (7, "eb6:1' d6+eb6:1'! d6+eb6:1'! eb6:1'"), (11, "b5+c6:1'! r:1 bb5:1' r:1")): s.line("klavier", at + 4 * i, tx, 104)
    s.line("klavier", at + 56, "g5:.5 ab5:.5 a5:.5 bb5:.5 b5:.5 c6:.5 d6:1' | e6+f6:1'! r:1 eb6:1'! r:1", 100)
    einwurf(at + 12, "r:3 ~d4:1'"); at += 64
    # Unterhaltung: Trompete fragt, Klarinette antwortet
    stride(at, CB); satz(s, "klarinette", at, B, CB, 98, ("posaune",)); s.line("gedaempft", at + 28, "r:2 f5:.5 d5:.5 bb4:1'", 90); at += 32
    stride(at, CA, pause=(3,)); s.line("gedaempft", at, A, 102); s.line("klarinette", at + 12, "r:2 f5:.5 ab5:.5 bb5:1'", 90)
    solo(s, "klarinette", at + 16, CA[4:], 80, 74, 8); einwurf(at + 28, "r:1 bb3:1' r:1 ~eb4:1'"); at += 32
    stride(at, CA); satz(s, "gedaempft", at, A, CA, 104, ("klarinette", "posaune")); at += 28 # letzter Durchgang im Satz
    s.line("gedaempft", at + 4, "g4:.5 ab4:.5 c5:1' f5:.5 d5:.5 bb4:1'", 96); s.line("klarinette", at + 8, "g5:.5 ab5:.5 c6:1' f5:.5 d5:.5 bb4:1'", 88)
    stride(at + 4, bars("Fm7 Bb7 | Fm7 Bb7 |")); at += 12
    for w, p in (("gedaempft", 75), ("klarinette", 79), ("posaune", 58), ("bass", 39)): s.note(w, at, 0.4, p, 108, 0.005)
    for p in (51, 63, 67, 70, 75): s.note("klavier", at, 0.4, p, 100, 0.005)
    D(s, at, 38, 100); D(s, at, 36, 90)
    return s, at

# ---------------------------------------------------------------- Western

def zugband(s, *mehr):
    band_da(s, ("geige", 40, 127, 48, -5), ("geige2", 40, 127, 80, 6), ("banjo", 105, 76, 28, 0), *mehr); s.player("gedaempft", 59, 122, 72)
    for n, v in (("drums", 58), ("banjo", 64), ("bass", 94), ("klavier", 88)): s.ch[n] = s.ch[n][:2] + (v,) + s.ch[n][3:] # Geigen vor den Zug

def rollen(s, at, cs, hart=0):
    """Zug: kleine Trommel rollt durch, Hufe klappern, Bass schlägt, Banjo auf die Zwei"""
    for i, bar in enumerate(cs):
        a = at + 4 * i; gehen(s, a, bar, 106)
        for k in range(8): D(s, a + k / 2, 38, (78, 52, 104, 56, 78, 52, 106, 70)[k] + 10 * hart)
        for k in range(4): D(s, a + k, 36, 86 + 12 * hart); D(s, a + k + (0.5 if k % 2 else 0), 76 if k % 2 else 77, 74); D(s, a + k, 37, 70)
        for b, d, (r, pcs, bs) in bar:
            for k in range(int(b), int(b + d)):
                for q, v in (((0, 94), (.5, 70)) if k % 2 else ((0, 58),)):
                    for j, p in enumerate(voicing(pcs, 62)): s.note("banjo", a + k + q + j * 0.012, 0.2, p, v)
                if k % 2:
                    for p in voicing(pcs, 58): s.note("klavier", a + k, 0.25, p, 72)
        if i % 8 == 7: wirbel(s, a + 3, 1)

def pfeife(s, at, pcs=(69, 73, 76), lang=(0.8, 2.6)):
    """Dampfpfeife aus Bläsern: kurz, lang, am Ende sackt sie ab"""
    for q, d in ((0, lang[0]), (1, lang[1])):
        for w, p in zip(("tr2", "posaune", "klarinette"), (pcs[0], pcs[1] - 12, pcs[2])):
            s.bend(w, at + q, 0.2, -1); s.note(w, at + q, d, p, 100, 0.005)
            if q: s.bend(w, at + q + d - 0.6, 0.5, 0, -1.5); s.bend(w, at + q + d + 0.1, 0.02, 0, 0, 1)

def zug():
    s = Song(216, 0.58, 203); zugband(s)
    CA, CB = bars("Am | Am | E7 | E7 | Dm | Am | B7 E7 | Am |"), bars("C | C | G7 | G7 | C | C7 | F | E7 |")
    A = "a4:1' a4:.5 b4:.5 c5:1' c5:.5 d5:.5 | e5:1' e5:.5 d5:.5 e5:1' c5:1' | g#4:1' g#4:.5 a4:.5 b4:1' b4:.5 d5:.5 | e5:1'! r:3 | f5:1' f5:.5 e5:.5 d5:1' f5:1' | e5:1' e5:.5 d5:.5 c5:1' a4:1' | d#5:.5 f#5:.5 b4:1' d5:.5 b4:.5 g#4:1' | a4:1'! r:3"
    T = "r:4 | r:4 | r:4 | r:1 e5:.5 d5:.5 b4:1' g#4:1' | r:4 | r:4 | r:4 | r:1 e5:.5 c5:.5 a4:1'! r:1"
    B = "~e5:2 g5:1 e5:1' | c5:.5 d5:.5 e5:1' g5:1' r:1 | ~f5:2 d5:1 b4:1' | d5:.5 f5:.5 g5:1' r:2 | ~e5:2 g5:1 c6:1' | bb5:1' g5:1' e5:1' c5:1' | a5:1' f5:.5 a5:.5 c6:1' a5:1' | b5:1'! g#5:1'! e5:1'! r:1"
    def At(at, voll=0):
        rollen(s, at, CA, voll); satz(s, "geige", at, A, CA, 114, ("geige2",)); s.line("gedaempft", at, T, 116); D(s, at, 49, 92)
        if voll: s.line("trompete", at, A, 84); solo(s, "klarinette", at, CA, 81, 78, 8); s.line("posaune", at, "a3:1' r:3 | ~e3:1.5 r:2.5 | e3:1' r:3 | ~g#3:1.5 r:2.5 | d3:1' r:3 | ~a3:1.5 r:2.5 | b3:1' r:1 e3:1' r:1 | a3:1'! r:1 a3:1'! r:1", 104)
    def Bt(at, voll=0):
        rollen(s, at, CB, voll); satz(s, "trompete", at, B, CB, 112, ("tr2", "posaune")); D(s, at, 49, 92)
        solo(s, "geige", at, CB, 79, 80 if voll else 62, 8)
    rollen(s, 0, bars("Am | Am | E7 | E7 |")); pfeife(s, 0, (69, 72, 76)); pfeife(s, 8, (68, 74, 76)); at = 16
    for t in (At, At, Bt, At): t(at); at += 32
    rollen(s, at, CA + CA); solo(s, "klavier", at, CA + CA, 77, 124, 10); D(s, at, 49, 92); at += 64
    rollen(s, at, CB + CB) # Banjo und Posaune reden je zwei Takte
    for i in range(0, 16, 2):
        cs = (CB + CB)[i:i + 2]
        if i % 4 == 0: solo(s, "banjo", at + 4 * i, cs, 74, 124, 9)
        else: solo(s, "posaune", at + 4 * i, cs, 60, 116, 7)
    at += 64; rollen(s, at, CA); solo(s, "geige", at, CA, 79, 116, 10); pfeife(s, at + 28, (69, 72, 76)); at += 32
    for t in (At, Bt, At, At): t(at, 1); at += 32
    rollen(s, at, bars("Am | E7 |"), 1); s.line("geige", at, "a4:1' a4:.5 b4:.5 c5:1' c5:.5 d5:.5 | e5:1'! g#5:1'! b5:1'! r:1", 118); wirbel(s, at + 6, 2)
    schluss(s, at + 8, "Am", (("geige", 81), ("geige2", 76), ("banjo", 69)))
    return s, at + 8

def zugboss():
    s = Song(240, 0.58, 204); zugband(s, ("tuba", 58, 112, 60, 0))
    CA, CB = bars("Em | Em | Am | B7 | Em | Em | C7 B7 | Em |"), bars("Am | Am | Em | Em | F#7 | F#7 | B7 | B7 |")
    R = "e3:1'! e3:1'! e3:.5 g3:.5 e3:1' | e3:1'! e3:1'! d3:1' b2:1' | a3:1'! a3:1'! a3:.5 c4:.5 a3:1' | b3:1'! b3:1'! a3:1' f#3:1' | e3:1'! e3:1'! e3:.5 g3:.5 e3:1' | e3:1'! e3:1'! d3:1' b2:1' | c4:1'! bb3:1' b3:1'! f#3:1' | e3:1'! r:1 e3:1'! r:1"
    F = "r:1 b5:.5 a5:.5 g5:.5 f#5:.5 e5:1' | r:1 g5:.5 f#5:.5 e5:.5 d5:.5 b4:1' | r:1 c6:.5 b5:.5 a5:.5 g5:.5 e5:1' | r:1 d#5:.5 f#5:.5 a5:.5 b5:.5 d#6:1' | r:1 b5:.5 a5:.5 g5:.5 f#5:.5 e5:1' | r:1 e5:.5 f#5:.5 g5:.5 a5:.5 b5:1' | c6:.5 g5:.5 e5:1' b5:.5 a5:.5 f#5:1' | e5:1'! r:1 e6:1'! r:1"
    B = "~c6:2 a5:1' e5:1' | a5:.5 b5:.5 c6:1' a5:1' r:1 | ~b5:2 g5:1' e5:1' | g5:.5 a5:.5 b5:1' g5:1' r:1 | ~a#5:2 f#5:1' c#5:1' | e5:.5 f#5:.5 a#5:1' c#6:1' r:1 | b5:1'! a5:1'! f#5:1'! d#5:1'! | b4:.5 d#5:.5 f#5:.5 a5:.5 b5:1'! r:1"
    def At(at, voll=0):
        rollen(s, at, CA, 1); tief(s, at, R, 116); satz(s, "geige", at, F, CA, 116, ("geige2",)); D(s, at, 49, 104)
        if voll:
            solo(s, "klarinette", at, CA, 82, 88, 8); satz(s, "trompete", at, "r:4 | r:2 b5:1'! e6:1'! | r:4 | r:2 b5:1'! d#6:1'! | r:4 | r:2 b5:1'! e6:1'! | r:4 | r:1 b5:1'! r:1 e6:1'!", CA, 116, ("tr2",))
            for k in range(0, 32, 4): D(s, at + k + 2, 55, 90)
    def Bt(at, voll=0):
        rollen(s, at, CB, 1); satz(s, "trompete", at, B, CB, 116, ("tr2", "posaune")); D(s, at, 49, 104); solo(s, "geige", at, CB, 79, 84 if voll else 66, 8)
        for i, bar in enumerate(CB): s.note("tuba", at + 4 * i, 0.8, near(bar[0][2][0], 34), 110); s.note("tuba", at + 4 * i + 2, 0.6, near(bar[0][2][2], 36), 100)
    for i in range(4): # Lok stampft los, gleich im vollen Tempo
        for k in range(4): D(s, 4 * i + k, 36, 114); D(s, 4 * i + k, 41, 100)
        for k in range(8): D(s, 4 * i + k / 2, 38, (92, 40, 60, 40, 92, 40, 60, 40)[k] + 6 * i)
        tief(s, 4 * i, "e3:1'! e3:.5 e3:.5 e3:1'! e3:.5 e3:.5" if i < 3 else "e3:1'! g3:1'! a3:1'! b3:1'!", 112)
    at = 16
    for t in (At, At, Bt, At): t(at); at += 32
    rollen(s, at, CA + CA, 1); D(s, at, 49, 104) # Duell, je zwei Takte
    for i in range(0, 16, 2):
        cs = (CA + CA)[i:i + 2]
        if i % 4 == 0:
            n = len(s.ev); solo(s, "geige", at + 4 * i, cs, 81, 122, 10); s.ev += [(t, k, "geige2", p, v) for t, k, w, p, v in s.ev[n:] if k < 2]
        else: solo(s, "posaune", at + 4 * i, cs, 59, 122, 8); s.note("tuba", at + 4 * i, 0.6, near(cs[0][0][2][0], 34), 112)
    at += 64
    rollen(s, at, CB, 1); solo(s, "klarinette", at, CB, 81, 120, 11); D(s, at, 49, 104); at += 32
    rollen(s, at, CA + CA, 1); solo(s, "klavier", at, CA + CA, 77, 124, 10); at += 64
    Bt(at); wirbel(s, at + 28, 4); at += 32
    n = len(s.ev)
    for t in (At, Bt, At, At): t(at, 1); at += 32
    tief(s, at, "e3:1'! e3:1'! e3:1'! e3:1'! | e3:1'! e3:1'! e3:1'! r:1", 122); wirbel(s, at, 7)
    s.line("geige", at, "e5:.5 f#5:.5 g5:.5 a5:.5 b5:.5 c6:.5 d6:.5 d#6:.5 | e6:3! r:1", 118); s.line("trompete", at, "r:4 | ~b5:3 r:1", 112)
    for p in (49, 57, 55, 36): D(s, at + 8, p, 124) # Zusammenstoß
    wirbel(s, at + 8, 2); schluss(s, at + 12, "Em", (("tuba", 40), ("geige", 88), ("geige2", 83)))
    s.ev = s.ev[:n] + [(t, k, w, p + (1 if w != "drums" and k < 2 else 0), v) for t, k, w, p, v in s.ev[n:]] # einen Halbton höher
    return s, at + 12

# ---------------------------------------------------------------- Western, zweites Stück

def saloon():
    s = Song(196, 0.55, 210)
    for n, p, v, pan, c in (("klavier", 3, 118, 52, 0), ("geige", 40, 127, 78, -4), ("dposaune", 59, 122, 90, 0), ("banjo", 105, 66, 28, 0), ("klarinette", 71, 92, 66, 0), ("links", 3, 84, 44, 0), ("bass", 32, 92, 60, 0), ("trompete", 56, 96, 74, 0), ("posaune", 57, 104, 84, 4)): s.player(n, p, v, pan, 0, 34, c)
    s.player("drums", "drums", 62)
    CA, CB = bars("G | E7 | A7 | D7 | G | E7 | A7 D7 | G |"), bars("C | C#o | G | E7 | A7 | A7 | D7 | D7 |")
    A = "r:.5 d5:.5 g5:.5 b5:1 g5:.5 d5:1' | r:.5 e5:.5 g#5:.5 b5:1 g#5:.5 e5:1' | c#5:.5 e5:.5 a5:.5 g5:1 e5:.5 c#5:1' | d5:1' f#5:.5 a5:.5 c6:1' r:1 | b5:.5 a5:.5 g5:.5 d5:1 b4:.5 d5:1' | e5:.5 f5:.5 e5:.5 d5:1 b4:.5 g#4:1' | a4:.5 c#5:.5 e5:.5 g5:.5 f#5:.5 d5:.5 a4:.5 c5:.5 | b4:1' g4:1' g5:1'! r:1"
    P = "r:4 | r:4 | r:4 | r:3 ~a3:1' | r:4 | r:3.5 d4:.5 | r:4 | r:1 ~b3:1' r:1 g3:1'!"
    B = "~e5:2 g5:1' c5:1' | e5:.5 g5:.5 bb5:1' g5:1' r:1 | ~d5:2 g5:1' b4:1' | d5:.5 e5:.5 g#5:1' b5:1' r:1 | ~c#6:2 a5:1' g5:1' | e5:.5 g5:.5 a5:1' c#5:1' r:1 | c6:1'! a5:1' f#5:1' d5:1' | d5:.5 e5:.5 f#5:.5 a5:.5 c6:1'! r:1"
    PB = "r:4 | r:3 ~g3:1' | r:4 | r:3 ~g#3:1' | r:4 | r:3 ~e3:1' | r:4 | r:3 ~d4:1'!"
    def fahren(at, cs, stopp=0):
        """Ragtime-Linke, Banjo und Zug auf der kleinen Trommel. stopp: Die Band schlägt nur die Eins"""
        for i, bar in enumerate(cs):
            a = at + 4 * i
            for b, d, (r, pcs, bs) in bar:
                if stopp and i % 4 != 3:
                    if b == 0:
                        for p in voicing(pcs, 58): s.note("banjo", a, 0.3, p, 112); s.note("links", a, 0.3, p, 90)
                        s.note("bass", a, 0.4, near(r, 38), 116); D(s, a, 36, 108); D(s, a, 38, 96)
                    continue
                for k in range(int(b), int(b + d)):
                    if k % 2 == 0: s.note("links", a + k, 0.5, near(r if k % 4 == 0 or d < 4 else pcs[2], 43), 86); s.note("bass", a + k, 0.8, near(r if k % 4 == 0 or d < 4 else pcs[2], 38), 104)
                    else:
                        for p in voicing(pcs, 58): s.note("links", a + k, 0.25, p, 74)
                    for j, p in enumerate(voicing(pcs, 64)): s.note("banjo", a + k + (0 if k % 2 else .5) + j * 0.012, 0.2, p, 92 if k % 2 else 60)
            if stopp and i % 4 != 3: continue
            for k in range(8): D(s, a + k / 2, 38, (80, 48, 60, 74, 80, 48, 98, 62)[k]) # tschuk-tschuk, schwer auf der Eins
            for k in (0, 2): D(s, a + k, 36, 84)
            for k in (1, 2.5, 3): D(s, a + k, 76, 62)
            if i % 8 == 7: wirbel(s, a + 3, 1)
    def rechte(at, tx, vel=112): s.line("klavier", at, tx, vel); s.line("klavier", at, tx, vel - 22, up=12)
    def At(at, voll=0):
        fahren(at, CA); rechte(at, A); s.line("dposaune", at, P, 116); D(s, at, 49, 84)
        if voll: satz(s, "geige", at, A, CA, 112, ("klarinette", "trompete")); s.line("posaune", at, "g3:1' r:2 ~d3:1 | e3:1' r:2 ~b2:1 | a3:1' r:2 ~e3:1 | d3:1' r:1 d3:1' r:1 | g3:1' r:2 ~d3:1 | e3:1' r:2 ~g#3:1 | a3:1' r:1 d3:1' r:1 | g3:1'! r:1 g3:1'! r:1", 100)
    def Bt(at, voll=0):
        fahren(at, CB); s.line("geige", at, B, 116); s.line("dposaune", at, PB, 118); D(s, at, 49, 84); solo(s, "klavier", at, CB, 79, 84 if voll else 66, 8)
        if voll: satz(s, "klarinette", at, B, CB, 96, ("trompete", "posaune"))
    rechte(0, "g5:.5 f#5:.5 f5:.5 e5:.5 d5:.5 c#5:.5 c5:.5 b4:.5 | g4:1'! r:1 g5:1'! r:1", 108) # erst nur das Klavier, dann rollt der Zug an
    fahren(8, bars("G | D7 |")); s.line("dposaune", 8, "~g3:1.5 r:.5 ~g3:1.5 r:.5 | ~a3:1 ~c4:1 ~d4:1' r:1", 116)
    at = 16
    for t in (At, At, Bt, At): t(at); at += 32
    fahren(at, CA + CA); solo(s, "geige", at, CA + CA, 78, 118, 10); D(s, at, 49, 84); at += 64
    fahren(at, CA + CA, 1); solo(s, "klavier", at, CA + CA, 78, 120, 11); at += 64 # Band stoppt, Klavier spielt allein weiter
    fahren(at, CB); solo(s, "dposaune", at, CB, 60, 120, 8); D(s, at, 49, 84); at += 32
    for t in (At, Bt, At): t(at, 1); at += 32
    fahren(at, bars("A7 | D7 |")); rechte(at, "a4:.5 c#5:.5 e5:.5 g5:.5 a5:.5 g5:.5 e5:.5 c#5:.5 | d5:1'! f#5:1'! a5:1'! r:1", 116); s.line("geige", at + 4, "d5:1'! f#5:1'! a5:1'! r:1", 116)
    ende(s, at + 8, "G", (("trompete", 79), ("posaune", 55), ("klarinette", 83), ("geige", 79), ("dposaune", 59), ("banjo", 67), ("klavier", 67), ("klavier", 79)))
    return s, at + 8

def ende(s, at, c, wer):
    """Ein kurzer, trockener Schlag der genannten Stimmen"""
    s.note("bass", at, 0.4, near(chord(c)[0], 36), 120, 0.005)
    for w, p in wer: s.note(w, at, 0.35, p, 120, 0.005)
    for p in (36, 38, 55): D(s, at, p, 112)

# ---------------------------------------------------------------- Krimi

def krimiband(s, *mehr):
    for n, p, v, pan, c in (("bari", 67, 122, 50, 0), ("gedaempft", 59, 120, 80, 0), ("klarinette", 71, 108, 60, 0), ("trompete", 56, 108, 76, 0), ("tr2", 56, 98, 90, 6), ("posaune", 57, 112, 84, 4), ("klavier", 0, 70, 40, 0), ("bass", 32, 92, 62, 0)) + mehr: s.player(n, p, v, pan, 0, 40, c)
    s.player("drums", "drums", 58)

def krimi():
    s = Song(176, 0.65, 211); krimiband(s, ("zupf", 45, 88, 34, 0))
    CA, CB = bars("Cm | Cm | Fm6 | G7 | Cm | Ab7 | Dh G7 | Cm |"), bars("Fm6 | Fm6 | Cm | Cm | D7 | D7 | G7 | G7 |")
    A = "g3:1' r:.5 eb3:.5 c3:1' r:1 | r:.5 c3:.5 eb3:.5 g3:.5 a3:1' g3:1' | ab3:1' r:.5 f3:.5 d3:1' r:1 | r:.5 d3:.5 f3:.5 ab3:.5 b3:1' r:1 | c4:1' r:.5 g3:.5 eb3:1' c3:1' | r:.5 c3:.5 eb3:.5 gb3:.5 ab3:1' r:1 | f3:.5 ab3:.5 d3:1' g3:.5 f3:.5 b2:1' | c3:1'! r:1 c3:1'! r:1"
    T = "r:3 eb5:1'! | r:4 | r:3 d5:1'! | r:3 g5:.5 f5:.5 | eb5:1' r:3 | r:3 gb5:.5 eb5:.5 | r:4 | r:1 c5:.5 eb5:.5 g5:1'! r:1"
    B = "~d5:2 f5:1' ab5:1' | g5:.5 f5:.5 d5:1' c5:1' r:1 | ~eb5:2 g5:1' c5:1' | d5:.5 eb5:.5 g5:1' a5:1' r:1 | ~f#5:2 a5:1' c5:1' | eb5:.5 d5:.5 c5:1' a4:1' r:1 | b4:1' r:1 d5:1' r:1 | f5:.5 ab5:.5 g5:.5 f5:.5 d5:1'! r:1"
    def schleichen(at, cs, voll=0):
        for i, bar in enumerate(cs):
            a = at + 4 * i; gehen(s, a, bar, 106)
            for k in range(4): D(s, a + k, 36, 58 + 14 * voll); D(s, a + k, 42, 62)
            for k in (1, 3): D(s, a + k, 37, 88); D(s, a + k + .5, 42, 58); D(s, a + k, 44, 60)
            if voll:
                for k in (1, 3): D(s, a + k, 38, 84)
                for k in (0, 1, 1.5, 2, 3, 3.5): D(s, a + k, 51, 62)
            for b, d, (r, pcs, bs) in bar:
                for k in range(int(b), int(b + d)):
                    for p in voicing(pcs, 67): s.note("zupf", a + k + .5, 0.2, p, 96) # Pizzicato auf Zehenspitzen
                if d == 4 and i % 2: [s.note("klavier", a + 2.5, 0.25, p, 86) for p in voicing(pcs, 55)]
            if i % 8 == 7: D(s, a + 3, 76, 84); D(s, a + 3.5, 77, 88) # Absätze auf dem Pflaster
    def At(at, voll=0):
        schleichen(at, CA, voll); s.line("bari", at, A, 116); s.line("gedaempft", at, T, 116)
        if voll:
            s.line("posaune", at, A, 104); s.line("klarinette", at, A, 92, up=24)
            for i in (1, 3, 5): schlag_auf(s, at + 4 * i, CA[i][0][2], ("trompete", "tr2"), 3.5, 104)
            D(s, at, 49, 92)
    def Bt(at, voll=0):
        schleichen(at, CB, voll); satz(s, "gedaempft", at, B, CB, 114, ("klarinette",)); s.line("bari", at, "f3:1' r:2 ~d3:1 | f3:1' r:3 | c3:1' r:2 ~g3:1 | c3:1' r:3 | d3:1' r:2 ~a3:1 | d3:1' r:3 | g3:1' r:1 f3:1' r:1 | d3:1' b2:1' g2:1'! r:1", 104)
        if voll: satz(s, "trompete", at, B, CB, 96, ("tr2", "posaune")); D(s, at, 49, 92)
    gang = bars("Cm | Cm | Fm6 | G7 |")
    for i, bar in enumerate(gang): # Kontrabass schleicht allein, dann Pizzicato, dann Schritte
        gehen(s, 4 * i, bar, 112)
        for k in (1, 3): D(s, 4 * i + k, 37, 84)
        if i > 1: [s.note("zupf", 4 * i + k + .5, 0.2, p, 98) for k in range(4) for p in voicing(bar[0][2][1], 67)]
    s.line("bari", 12, "r:2 ~g2:1' g2:1'!", 112)
    at = 16
    for t in (At, At, Bt, At): t(at); at += 32
    schleichen(at, CA + CA); solo(s, "klarinette", at, CA + CA, 74, 116, 11)
    for i in (3, 7, 11, 15): s.line("bari", at + 4 * i, "r:3 ~g2:1'" if i % 8 == 3 else "c3:1' r:1 c3:1' r:1", 104)
    at += 64
    for i, bar in enumerate(CA): # Stehen bleiben und lauschen: Takt da, Takt still
        a = at + 4 * i
        for k in range(4): D(s, a + k, 42, 60)
        if i % 2 == 0: schlag_auf(s, a, bar[0][2], ("trompete", "tr2", "posaune", "klavier"), 0, 112); s.note("bass", a, 0.5, near(bar[0][2][0], 36), 116); D(s, a, 36, 104); D(s, a + 2, 76, 92); D(s, a + 2.5, 77, 84); D(s, a + 3, 76, 96)
        else: s.line("bari" if i % 4 == 1 else "gedaempft", a, ("r:.5 c3:.5 eb3:.5 g3:.5 a3:1' g3:1'", "r:.5 d5:.5 f5:.5 ab5:.5 g5:1'! r:1", "r:.5 c3:.5 eb3:.5 gb3:.5 ab3:1' r:1", "c5:.5 eb5:.5 g5:1'! r:2")[i // 2], 118)
    at += 32
    schleichen(at, CB + CB, 1); D(s, at, 49, 92) # Trompete und Bariton streiten, je zwei Takte
    for i in range(0, 16, 2): solo(s, *(("gedaempft", at + 4 * i, (CB + CB)[i:i + 2], 74) if i % 4 == 0 else ("bari", at + 4 * i, (CB + CB)[i:i + 2], 53)), 120, 8)
    at += 64
    for t in (At, Bt, At): t(at, 1); at += 32
    gehen(s, at, gang[0], 108); gehen(s, at + 4, gang[3], 108); s.line("bari", at, "g3:1' r:.5 eb3:.5 c3:1' r:1 | r:2 ~g2:1' r:1", 108); [D(s, at + k, 37, 86) for k in (1, 3, 5)]
    ende(s, at + 8, "Cm", (("bari", 48), ("posaune", 55), ("trompete", 75), ("tr2", 72), ("klarinette", 79), ("gedaempft", 72), ("klavier", 48), ("klavier", 63)))
    return s, at + 8

def krimiboss():
    s = Song(228, 0.6, 212); krimiband(s, ("tuba", 58, 92, 60, 0))
    CA, CB = bars("Fm | Fm | Db7 | C7 | Fm | Fm | Bbm6 C7 | Fm |"), bars("Bbm6 | Bbm6 | Fm | Fm | G7 | G7 | C7 | C7 |")
    A = "f5:.5'! f5:.5'! r:1 ab5:.5'! f5:.5'! r:1 | r:1 c5:.5'! f5:.5'! ab5:1'! r:1 | f5:.5'! f5:.5'! r:1 ab5:.5'! b5:.5'! r:1 | r:1 g5:.5'! bb5:.5'! c6:1'! r:1 | f5:.5'! f5:.5'! r:1 ab5:.5'! f5:.5'! r:1 | r:1 ab5:.5'! c6:.5'! f5:1'! r:1 | db5:1'! g5:1'! e5:1'! bb5:1'! | ab5:.5'! f5:.5'! r:1 f5:1'! r:1"
    K = "c6:.5 ab5:.5 f5:.5 g5:.5 ab5:.5 bb5:.5 c6:.5 eb6:.5 | f6:.5 c6:.5 ab5:.5 f5:.5 g5:.5 ab5:.5 f5:1' | f6:.5 db6:.5 b5:.5 ab5:.5 b5:.5 db6:.5 f6:.5 ab6:.5 | g6:.5 e6:.5 c6:.5 bb5:.5 g5:.5 bb5:.5 c6:1' | c6:.5 ab5:.5 f5:.5 g5:.5 ab5:.5 bb5:.5 c6:.5 eb6:.5 | f6:.5 eb6:.5 c6:.5 ab5:.5 bb5:.5 ab5:.5 f5:1' | g6:.5 db6:.5 bb5:.5 g5:.5 e5:.5 g5:.5 c6:.5 e6:.5 | f6:1'! r:3"
    B = "~db6:2 bb5:1' f5:1' | g5:.5 bb5:.5 db6:1' bb5:1' r:1 | ~c6:2 ab5:1' f5:1' | ab5:.5 bb5:.5 c6:1' f5:1' r:1 | ~b5:2 g5:1' d5:1' | f5:.5 g5:.5 b5:1' d6:1' r:1 | c6:1'! bb5:1' g5:1' e5:1' | c5:.5 e5:.5 g5:.5 bb5:.5 c6:1'! r:1"
    def hetzen(at, cs, halt=(), voll=0):
        """halt: Takte, in denen ab der Drei plötzlich alles schweigt"""
        for i, bar in enumerate(cs):
            a = at + 4 * i; bis = 2 if i in halt else 4; n = len(s.ev); gehen(s, a, bar, 108)
            for k in range(4): D(s, a + k, 36, 88 + 10 * voll); D(s, a + k, 51, 74)
            for k in (0.5, 1.5, 2.5, 3.5): D(s, a + k, 51, 52); D(s, a + k, 38, 44)
            for k in (1, 3): D(s, a + k, 38, 100); D(s, a + k, 44, 70)
            for b, d, (r, pcs, bs) in bar:
                for k in range(int(b), int(b + d)):
                    if k % 2: [s.note("klavier", a + k + .5, 0.2, p, 88) for p in voicing(pcs, 62)]
                    elif d == 4 or k == b: s.note("tuba", a + k, 0.4, near(r if k == 0 or d < 4 else pcs[2], 36), 104)
            if i % 8 == 7: wirbel(s, a + (0 if bis == 2 else 3), 1)
            if bis == 2: g = s.t(a + 2) - .05; s.ev = s.ev[:n] + [(min(e[0], g + .03) if e[1] == 0 else e[0],) + e[1:] for e in s.ev[n:] if e[1] != 1 or e[0] < g]
    def At(at, voll=0, halt=(7,)):
        hetzen(at, CA, halt, voll); satz(s, "trompete", at, A, CA, 116, ("tr2", "posaune")); s.line("klarinette", at, K, 112); D(s, at, 49, 100)
        s.line("bari", at, "f3:.5'! f3:.5'! r:3 | r:2 ab3:1'! r:1 | db3:.5'! db3:.5'! r:3 | r:2 c3:1'! r:1 | f3:.5'! f3:.5'! r:3 | r:2 f3:1'! r:1 | bb3:1'! r:1 c3:1'! r:1 | f3:.5'! f3:.5'! r:1 f3:1'! r:1", 112)
        if voll: s.line("gedaempft", at, K, 100); [D(s, at + k + 2, 55, 82) for k in range(0, 28, 4)]
    def Bt(at, voll=0):
        hetzen(at, CB, (), voll); satz(s, "trompete", at, B, CB, 112, ("tr2", "posaune")); solo(s, "klarinette", at, CB, 82, 96, 9); D(s, at, 49, 100)
        for i, bar in enumerate(CB): s.note("bari", at + 4 * i + 2, 0.4, near(bar[0][2][2], 48), 104); s.note("bari", at + 4 * i + 3, 0.4, near(bar[0][2][0], 46), 104)
    for i, c in enumerate(("Fm", "Fm", "Db7", "C7")): # Taschenlampe an, aus, an
        a = 4 * i; schlag_auf(s, a, chord(c), ("trompete", "tr2", "posaune", "klavier"), 0, 122); s.note("tuba", a, .5, near(chord(c)[0], 34), 116); D(s, a, 49, 108); D(s, a, 36, 116)
        for k in range(8): D(s, a + k / 2, 42, 72 if k % 2 == 0 else 48)
        if i % 2: s.line("klarinette", a, "r:1 f5:.5 g5:.5 ab5:.5 bb5:.5 c6:1'" if i == 1 else "r:1 e5:.5 g5:.5 bb5:.5 c6:.5 e6:1'!", 108)
    at = 16
    for t in (lambda a: At(a), lambda a: At(a, 0, (3, 7)), Bt, lambda a: At(a)): t(at); at += 32
    hetzen(at, CA + CA, (7, 15)); solo(s, "bari", at, (CA + CA)[:7], 54, 124, 9); solo(s, "bari", at + 32, CA[:7], 55, 124, 9); D(s, at, 49, 100)
    for i in (1, 5, 9, 13): schlag_auf(s, at + 4 * i, (CA + CA)[i][0][2], ("trompete", "tr2", "posaune"), 2.5, 108)
    at += 64
    for i in range(0, 16, 4): # Licht und Schatten: zwei Takte alle, zwei Takte fast nichts
        a = at + 4 * i; cs = (CB + CA)[i:i + 4]; hetzen(a, cs[:2], (), 1); solo(s, "trompete", a, cs[:2], 77, 116, 7); D(s, a, 57, 112)
        for j in (0, 4): schlag_auf(s, a + j, cs[j // 4][0][2], ("tr2", "posaune"), 0, 112)
        for j, bar in enumerate(cs[2:]):
            gehen(s, a + 8 + 4 * j, bar, 84)
            for k in range(4): D(s, a + 8 + 4 * j + k, 42, 50)
        solo(s, "klarinette", a + 8, cs[2:], 72, 78, 8)
    at += 64
    hetzen(at, CB); solo(s, "klarinette", at, CB, 82, 122, 11); D(s, at, 49, 100); at += 32
    for t in (lambda a: At(a, 1, (3, 7)), lambda a: Bt(a, 1), lambda a: At(a, 1), lambda a: At(a, 1, (3, 7))): t(at); at += 32
    s.line("klarinette", at, "f5:.5 g5:.5 ab5:.5 bb5:.5 c6:.5 db6:.5 e6:.5 g6:.5 | f6:1'! r:3", 116); satz(s, "trompete", at, "f5:.5'! f5:.5'! r:1 f5:.5'! f5:.5'! r:1 | c6:1'! r:3", bars("Fm | C7 |"), 118, ("tr2", "posaune")); wirbel(s, at + 2, 2)
    ende(s, at + 8, "Fm", (("bari", 53), ("tuba", 41), ("posaune", 60), ("trompete", 80), ("tr2", 72), ("klarinette", 89), ("klavier", 53), ("klavier", 65)))
    return s, at + 8

STUECKE = {"boss": boss, "kino": kino, "zug": zug, "zugboss": zugboss, "saloon": saloon, "krimi": krimi, "krimiboss": krimiboss}
if __name__ == "__main__":
    for name in sys.argv[2:] or STUECKE:
        s, n = STUECKE[name](); x = s.render(f"{sys.argv[1]}/{name}")
        e = int((n * 60 / s.bpm + 1.3) * RATE); x = x[:e]; x[-RATE // 2:] *= np.linspace(1, 0, RATE // 2)[:, None] ** 2
        save(f"{sys.argv[1]}/{name}.wav", norm(x, -18.5)); print(name, s.bpm, n / 4, "Takte", round(len(x) / RATE, 1), "s")
