"""Zeichnet die Auftritte der zwölf Truppen-Skills: python3 tools/werkstatt/skills.py [Vorschauordner]
Schreibt stil/effekte/skills.png, aufgebaut wie geschmack.png: je Zeile ein Zeichen mit acht Bildern, Reihenfolge wie das enum in scripts/skillbild.gd.
Jeder Skill trägt die Farbe seiner Truppe. Hohe Zeichen (Blitz, Stichflamme) sind halb so hoch gemalt und werden im Spiel gestreckt."""
import sys, os
from geschmack import *
KNO, KNO2 = 'fff0b4', 'd9b45c'
SLI, SLI2 = 'cdee2e', '7fa016'
TUR, TUR2, TURH = '24e0f0', '1590a8', 'c8fbff'
ORA, ORA2, ORAH = 'f09a44', 'b8601c', 'ffd9a0'
BLA, BLA2, BLAH = '3f6bff', '2440b0', 'a9c0ff'
ROS, ROS2, ROSH = 'ffbfe0', 'e07ab0', 'fff0f8'
PIL, PIL2 = 'f0402c', 'a8201c'
GOL, GOLH = 'ffd21e', 'fff6b0'
KRA, KRA2 = 'ff4fa8', 'b8246c'

def strahl(c, n, r0, r1, w, h=INK, z=0.0, qy=1.0): [c.fuell(keil(tau * i / n + z, r0, r1, w, 1, qy), h) for i in range(n)]
def ring(c, r, d, h, qy=1.0):
    if d > .2: c.fuell(skia.Op(kreis(0, 0, r + 1.3, (r + 1.3) * qy), kreis(0, 0, max(.1, r - d - 1.3), max(.1, r - d - 1.3) * qy), skia.kDifference_PathOp), INK); c.fuell(skia.Op(kreis(0, 0, r, r * qy), kreis(0, 0, max(.1, r - d), max(.1, r - d) * qy), skia.kDifference_PathOp), h)

def kopf(c, k, u): # Schädel, wirbelt um sich selbst
    c.c.save(); c.c.rotate(45 * k)
    c.form(eins([oval(0, -3, 14, 12.5), pfad([(-8, 4), (8, 4), (7, 15), (-7, 15)])]), KNO, KNO2, (-1.8, -1.8), 2)
    for s in (-1, 1): c.fuell(oval(s * 5.4, -2, 4.1, 4.8), INK); c.fuell(kreis(s * 5.4 + 1.4, -3.4, 1.3), W_)
    c.fuell(pfad([(-1.8, 5.5), (1.8, 5.5), (0, 2.6)]), INK); c.fuell(band([(-5.5, 9), (0, 10.4), (5.5, 9)], [.9, 1.1, .9]), INK); [c.fuell(band([(x, 8), (x, 13)], [.6, .6]), INK) for x in (-3, 0, 3)]
    c.c.restore()
    for i in range(3): c.fuell(keil(tau * (k / 8 + i / 3), 18, 21.5, 1.2), INK)
def feder(c, k, u): # Flummi: Sprungfeder schnellt aus der Pfütze
    z = rauf(u); F = 19; h = 30 * ease(u * 2.6) * z
    if z < .05: return
    c.form(oval(0, F - 1.5, 17 * z + 1, 4.4 * z + .4), SLI, SLI2, (0, -1.6), 1.6)
    t = np.linspace(0, 1, 70); P = np.stack([9.5 * (1 - .25 * t) * np.sin(t * tau * 3.5), F - 3 - h * t], 1); p = band(P, np.full(70, 1.9 * z)); c.rand(p, 1.5); c.fuell(p, SLI)
    for s in (-1, 1): c.fuell(keil(-pi / 2 + s * .75, 24, 24 + 9 * ease(u * 2) * z, 1.7, y=F - 10), INK)
def wolke(c, k, u): # Gewitterwolke mit schlechter Laune
    z = min(1, .5 + u * 4) * rauf(u); w = .8 * sin(k * 2.2)
    if z < .05: return
    c.form(eins([oval(x * z + w, y * z, rx * z, ry * z) for x, y, rx, ry in ((-11, 3, 8.5, 7), (11, 3, 8.5, 7), (0, 5, 14, 6.6), (-5, -4, 8.6, 8), (6, -3, 7.4, 7))]), TURH, TUR2, (-1.6, -2.6), 2)
    for s in (-1, 1): c.fuell(oval(w + s * 5 * z, 2 * z, 1.9 * z, 2.7 * z), INK); c.fuell(band([(w + s * 9 * z, -4.6 * z), (w + s * 2.4 * z, -1.6 * z)], [1.3 * z, 1.5 * z]), INK)
    c.fuell(oval(w, 7.4 * z, 3.4 * z, 2 * z), INK)
def blitz(c, k, u): # halb so hoch gemalt
    if u > .8: return
    c.c.save(); c.c.scale(1, .5); d = (5.5, 8, 7, 5.5, 4, 2.4, 1.2, .5)[k]; g = np.random.RandomState(k // 2)
    P = [(0, -42)] + [((8 if i % 2 else -8) + g.uniform(-3, 3), -42 + 84 * i / 6) for i in range(1, 6)] + [(0, 42)]
    L = pfad([(x - d * (1 - .5 * i / 6), y) for i, (x, y) in enumerate(P)] + [(x + d * (1 - .5 * i / 6), y) for i, (x, y) in list(enumerate(P))[::-1]])
    c.form(L, TUR if k else W_, None, ink=2.2); c.fuell(band(P, [d * .42] * len(P)), W_); c.c.restore()
def faust(c, k, u): # Retourkutsche: Steinfaust mit Zackenstern
    z = 1 - weich((u - .65) / .35); e = ease(u * 3 + .35)
    if z < .05: return
    c.form(stern(0, 0, 21 * e * z, 12 * e * z, 12, .1 + .05 * (k % 2), np.random.RandomState(4)), ORAH if k < 2 else GELB, None, ink=1.8)
    q = 1.05 * z * e; f = [oval(0, 1.5 * q, 10 * q, 8.6 * q)] + [oval(x * q, -5.4 * q, 3.1 * q, 4.4 * q) for x in (-7.2, -2.4, 2.4, 7.2)]
    c.form(eins(f), ORA, ORA2, (-1.6, -1.8), 1.8); [c.fuell(band([(x * q, -8 * q), (x * q, -2.5 * q)], [.6, .7]), INK) for x in (-4.8, 0, 4.8)]; c.form(oval(4.5 * q, 2.4 * q, 6 * q, 2.9 * q), ORA, None, ink=1.2)
def riss(c, k, u): # Boden: Risse laufen auseinander
    z = 1 - weich((u - .5) / .5); e = ease(u * 2.2 + .2); g = np.random.RandomState(7)
    if z < .05: return
    for i in range(9):
        a = tau * i / 9 + g.uniform(-.15, .15); P = [(cos(a + o) * r * e, sin(a + o) * r * e) for r, o in ((3, 0), (9, .16), (14, -.12), (21, .06))]; c.fuell(band(P, [2.4 * z, 1.9 * z, 1.3 * z, .1]), INK); c.fuell(band(P[:3], [1.1 * z, .8 * z, .1]), ORA)
    ring(c, 21 * e, 1.6 * z, ORAH)
def kralle_(c, k, u): # zwei Krähenfüße packen von oben zu, Flügel schlagen
    f = sin(tau * k / 8 * 2)
    for s in (-1, 1):
        c.form(pfad([(s * 3, -9), (s * 13, -17 - 5 * f), (s * 22, -13 - 7 * f), (s * 17, -8 - 3 * f), (s * 19, -4 - 3 * f), (s * 12, -4 - f), (s * 5, -3)]), BLA, BLA2, (-1.4, -1.6), 1.7)
        for o in (-3.6, 0, 3.6): c.form(band([(s * 5, 3), (s * 6 + o * .8, 10), (s * 5 + o * 1.5, 15.5)], [1.5, 1.4, .5]), GELB, None, ink=1.1)
        c.form(band([(s * 4, -5), (s * 5, 4)], [1.5, 1.6]), GELB, None, ink=1.1)
    c.form(oval(0, -7, 7.6, 6.4), BLA, BLA2, (-1.4, -1.6), 1.7); [auge(c, s * 2.7, -8.4, 1.6) for s in (-1, 1)]; c.form(pfad([(-2, -5.4), (2, -5.4), (0, -1.6)]), GELB, None, ink=.9)
def plumps(c, k, u): # Aufschlag mit Federn
    c.c.scale(.88, .88)
    z = rauf(u); e = ease(u * 2.4 + .3)
    if k < 5: c.form(stern(0, 4, 18 * e * (1 - u * .6), 8 * e * (1 - u * .6), 9, .2, np.random.RandomState(2)), W_ if k < 2 else BLAH, None, ink=1.8)
    for i in range(7):
        a = -pi + pi * (i + .5) / 7; r = 8 + 14 * e; x, y = cos(a) * r, 6 + sin(a) * r + 9 * u * u; q = 5.6 * z
        if q > .5: p = drehe(oval(0, 0, q, q * .42), 50 * i + 120 * u, 0, 0, x, y); c.form(p, BLA if i % 2 else BLAH, None, ink=1.2)
def reiter(c, k, u): # der Geist hockt dem Besessenen auf dem Kopf und lenkt
    w = 1.6 * sin(tau * k / 8); y = 1.2 * cos(tau * k / 8 * 2); ps = [oval(w * .4, -4 + y, 12.5, 13), pfad([(-12.5, -4 + y), (12.5, -4 + y), (14 + w, 13), (-14 + w, 13)])]
    ps += [kreis(-10.5 + 7 * i + w, 13 + 1.4 * (-1) ** (i + k), 3.7) for i in range(4)]; c.form(eins(ps), ROS, ROS2, (-1.8, -1.2), 1.9)
    for s in (-1, 1): c.form(band([(s * 10, 1), (s * 17, -4 + 4 * sin(tau * k / 8 + s)), (s * 19, -10 + 5 * sin(tau * k / 8 + s))], [2.4, 2.1, 2.6]), ROS, None, ink=1.4)
    c.form(oval(-4.4, -7 + y, 3.4, 4.2), W_, None, ink=1); c.form(oval(4.8, -7 + y, 4.4, 5.4), W_, None, ink=1); c.fuell(oval(-3.8 + w * .5, -6 + y, 1.5, 2), INK); c.fuell(oval(5.4 + w * .5, -6 + y, 1.8, 2.5), INK)
    c.fuell(pfad([(-6, 1 + y), (7, 1 + y), (4, 7 + y), (0, 8 + y), (-4, 6 + y)]), INK); c.fuell(oval(1, 6 + y, 2.6, 1.6), PIL)
def hieb(c, k, u): # Besessener haut zu: weißer Handschuh mit rosa Wischer
    z = rauf(u); a0 = -2.3 + 2.6 * ease(u * 2); t = np.linspace(a0 - 1.5 * z, a0, 20); P = np.stack([np.cos(t) * 15, 2 + np.sin(t) * 15], 1)
    if z < .05: return
    p = band(P, 5 * z * np.linspace(.05, 1, 20)); c.rand(p, 1.3); c.fuell(p, ROS); x, y = P[-1]; q = 1.0 * z + .1
    c.form(eins([kreis(x, y, 6 * q)] + [kreis(x + cos(a) * 5.4 * q, y + sin(a) * 5.4 * q, 2.5 * q) for a in (a0 + .3, a0 + 1.1, a0 + 1.9)]), W_, 'd8d0dc', (-1.2, -1.2), 1.7)
def nieser(c, k, u): # Hatschi: Schwall aus Tröpfchen und Sporen nach allen Seiten
    z = rauf(u); e = ease(u * 1.7 + .15); g = np.random.RandomState(5)
    if k < 4: c.form(knubbel(0, 0, 13 * e * (1 - u), g, 8), 'e6f7a8', SLI, (-1.6, -2), 1.8)
    for i in range(15):
        a = tau * i / 15 + g.uniform(-.12, .12); r = 6 + (15 if i % 2 else 11) * e; q = (3.6, 2.4, 3)[i % 3] * z; x, y = cos(a) * r, sin(a) * r
        if q > .4: c.form(tropfen(x, y, a, q * .8, q * 2.6) if i % 3 else kreis(x, y, q), ('c4f07a', PIL, 'e6f7a8')[i % 3], None, ink=1.2)
def sporenring(c, k, u): # Boden: Ring aus Sporen läuft nach außen
    z = 1 - weich((u - .45) / .55); r = 20.5 * ease(u * 1.8 + .12)
    ring(c, r, 2.6 * z, 'c4f07a')
    for i in range(12): a = tau * i / 12 + u; q = 2.5 * z; c.form(kreis(cos(a) * r, sin(a) * r, q), PIL if i % 2 else W_, None, ink=1) if q > .4 and r > 5 else None
def stich(c, k, u): # Stichflamme, halb so hoch gemalt
    c.c.save(); c.c.scale(1, .5); z = 1 - weich((u - .6) / .4); e = ease(u * 3 + .3) * z; F = 41
    if z > .06:
        c.form(zungen(k, 14 * z + 1, 82 * e, F, 3, 0), PIL, None, ink=2.2); c.fuell(zungen(k, 10 * z + .6, 64 * e, F - 1, 3, .3), ORANGE); c.fuell(zungen(k, 6 * z + .4, 42 * e, F - 2, 3, .6), GOL)
        if k < 6: # Schnurrbart des Feuerteufels
            y = F - 34 * e
            for s in (-1, 1): c.fuell(band([(0, y + 6), (s * 5, y + 4), (s * 10, y + 7), (s * 12, y + 2)], [2.6, 3.2, 1.8, .3]), INK); c.fuell(oval(s * 4, y - 6, 1.7, 3.4), INK)
    c.c.restore()
def krach(c, k, u): # Lawine: Einschlag mit Rollmops-Kringel
    z = 1 - weich((u - .55) / .45); e = ease(u * 2.8 + .3); q = e * z
    if q < .06: return
    c.form(stern(0, 0, 21.5 * q, 11 * q, 14, .1 * (k % 2), np.random.RandomState(9)), 'ff9a6a', None, ink=1.9); c.form(stern(0, 0, 15 * q, 8 * q, 14, .2, np.random.RandomState(3)), W_, None, ink=.8)
    p = kringel(0, 0, 9 * q, 40 * u, 9, 1.7 * q); c.fuell(p, '4a78a8')
def note(c, k, u): # Note auf dem Weg zur nächsten Truppe
    w = 14 * sin(tau * k / 8); c.c.save(); c.c.rotate(w); x = 5
    c.form(eins([drehe(oval(-5, 11, 7.4, 5.6), -20, -5, 11), band([(1.2, 10), (1.2, -15)], [1.7, 1.7]), pfad([(-.4, -16), (6, -13), (13, -5), (11, 3), (8, -4), (-.4, -8)])]), GOL, 'e0901a', (-1.4, -1.6), 1.9); c.c.restore()
def spot(c, k, u): # Boden: Sternchenkranz, diese Truppe ist dran
    z = rauf(u); r = 19
    ring(c, r, 2.2 * z, GOLH)
    for i in range(8): a = tau * (i + u * 1.6) / 8; q = 4.2 * z; c.form(stern(cos(a) * r * .97, sin(a) * r * .97, q, q * .45, 5, a, None, .2), GOL, None, ink=1) if q > .5 else None
def ohrfeige(c, k, u): # Fangarm klatscht, Handschuh vorn dran
    z = rauf(u); a = -1.9 + 2.0 * ease(u * 3); x, y = 2 + cos(a) * 9, 2 + sin(a) * 9
    if z < .05: return
    if 1 <= k < 6: strahl(c, 8, 13, 20 * z + 2, 1.8, INK, .2); 
    t = np.linspace(0, 1, 20)[:, None]; A, B, C = np.array([-21., 14]), np.array([-14., -9 + 8 * u]), np.array([x - 4, y]); p = band((1 - t) ** 2 * A + 2 * t * (1 - t) * B + t * t * C, np.linspace(4, 2.6, 20) * z); c.rand(p, 1.5); c.fuell(p, KRA)
    f = eins([oval(x, y, 6.4 * z, 6 * z)] + [band([(x, y), (x + cos(b) * 11 * z, y + sin(b) * 11 * z)], [2.4 * z, 2.2 * z]) for b in (-1.3, -.7, -.1, .5)] + [kreis(x + cos(b) * 11 * z, y + sin(b) * 11 * z, 2.3 * z) for b in (-1.3, -.7, -.1, .5)]); c.form(f, W_, 'd8d0dc', (-1.2, -1.2), 1.7)
def ei(c, k, u): # Riesenei, kullert. Tupfen und Gesicht drehen sich mit
    c.c.save(); c.c.rotate(45 * k); p = eins([oval(0, 3, 15, 15.5), oval(0, -4, 12, 15)]); c.form(p, 'fff6e0', 'e6c98c', (-2, -2), 2)
    for x, y, r in ((-7, 9, 3), (8, 7, 2.3), (5, -13, 2.2), (-8, -6, 1.8)): c.fuell(kreis(x, y, r), 'ff8a5a')
    for s in (-1, 1): c.fuell(oval(s * 4, -2, 1.9, 2.9), INK); c.fuell(kreis(s * 4 + .7, -3, .7), W_)
    c.fuell(kringel(0, 3, 4, .2, 2.7, .9), INK); c.c.restore()
def schale(c, k, u): # Riesenei platzt: Schalen und Dotter
    c.c.scale(.93, .93)
    z = rauf(u); e = ease(u * 2 + .25)
    if k < 6: q = 1 - weich((u - .3) / .5); c.form(knubbel(0, 2, 15 * e * q + .3, np.random.RandomState(6), 8, .3), W_, 'e6dcc0', (-1.6, -2), 1.9); c.form(oval(0, 1, 7.5 * e * q + .2, 6.6 * e * q + .2), 'ffb52e', 'e58a1c', (-1, -1.2), 1.1)
    for i in range(8):
        a = tau * i / 8 + .25; r = 9 + 12 * e; q = 5.4 * z; x, y = cos(a) * r, sin(a) * r + 4 * u * u
        if q > .6: c.form(drehe(pfad([(x - q, y - q * .3), (x - q * .4, y + q * .5), (x, y), (x + q * .5, y + q * .6), (x + q, y - q * .4), (x, y - q * .9)]), 160 * u + 45 * i, x, y), 'fff6e0', None, ink=1.3)

ZEILEN = [kopf, feder, wolke, blitz, faust, riss, kralle_, plumps, reiter, hieb, nieser, sporenring, stich, krach, note, spot, ohrfeige, ei, schale]

if __name__ == '__main__':
    q = GR * PXZ; A = Image.new('RGBA', (q * BILDER, q * len(ZEILEN)))
    for j, f in enumerate(ZEILEN):
        for k in range(BILDER):
            c = Blatt(GR, GR, px=PXZ, tusche=1.6); c.c.scale(.87, .87); f(c, k, k / (BILDER - 1)); b = c.bild(); A.paste(b, (k * q, j * q)); d = np.array(b)[..., 3]
            if d[[0, -1]].any() or d[:, [0, -1]].any(): print('abgeschnitten:', f.__name__, k)
    A.save(Z + 'effekte/skills.png', optimize=True); print(len(ZEILEN), 'Zeilen', A.size, os.path.getsize(Z + 'effekte/skills.png') // 1024, 'KB')
    if len(sys.argv) > 1:
        os.makedirs(sys.argv[1], exist_ok=True); o = Image.new('RGB', A.size, (150, 158, 118)); o.paste(A, (0, 0), A); m = (len(ZEILEN) + 1) // 2 * q
        p = Image.new('RGB', (A.width * 2, m), (150, 158, 118)); p.paste(o.crop((0, 0, A.width, m)), (0, 0)); p.paste(o.crop((0, m, A.width, A.height)), (A.width, 0)); p.resize((p.width * 2 // 3, p.height * 2 // 3)).save(sys.argv[1] + '/skills.png')
