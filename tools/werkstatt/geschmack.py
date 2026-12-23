"""Zeichnet die Effektsprache der sechs Geschmäcker, der Gewürze und Meisterkarten: python3 tools/werkstatt/geschmack.py [Vorschauordner]
Schreibt stil/effekte/geschmack.png: je Zeile ein Zeichen mit acht Bildern, in Farbe. Reihenfolge wie ZEILEN unten und das enum in scripts/wuerze.gd.
Eine Zelle ist 48 x 48 Einheiten, y zeigt nach unten. s: Schleife (läuft endlos), e: läuft einmal. Danach `godot --headless --path . --import`.
Jeder Geschmack hat eine eigene Grundform, damit man ihn auch in Grau erkennt: Scharf Flammenzungen, Knallig Zacken und Papierfetzen,
Spukig Gespenst und Kralle, Schleimig Pfützen und Fäden, Herzhaft Topfdeckel und Krümel, Spritzig Zitronenscheibe und Saftbogen."""
import os, sys
from effekte import *
GR, PXZ, BILDER = 48, 3, 8
W_ = 'fffaf0'
ROT, ORANGE, GELB = 'e8402c', 'ff8a2e', 'ffe04a'
PINK, PINK2 = 'ff5fae', 'c22f7d'
VIO, VIO2, VIOH = '8f6bd8', '5e3fa6', 'd9c8ff'
GRUEN, GRUEN2, GRUENH = '5fb83a', '357a22', 'c4f07a'
BRAUN, BRAUN2, BRAUNH = 'c07a38', '7e4a1e', 'f0c078'
ZITR, ZITR2, ZITRH = 'ffc93a', 'e0901a', 'fff3a8'

def pfad(P, zu=True):
    p = skia.Path(); p.moveTo(*map(float, P[0])); [p.lineTo(float(x), float(y)) for x, y in P[1:]]; p.close() if zu else None; return p
def rauf(u): return 1 - weich((u - .55) / .45) # am Ende verschwinden
def drehe(p, grad, x=0, y=0, dx=0, dy=0): q = skia.Path(p); m = skia.Matrix(); m.setRotate(grad, x, y); m.postTranslate(dx, dy); q.transform(m); return q
def oval(x, y, rx, ry): return kreis(x, y, rx, ry)
def auge(c, x, y, r, a=.6): c.fuell(oval(x, y, r, r * 1.35), INK); c.fuell(pfad([(x, y), (x + r * 1.3, y - r * 1.2), (x + r * 1.3, y - r * .1)]), W_) if r > 1.2 else None

# --- Scharf
def zungen(k, breite, hoch, fuss, n=5, z=0.0):
    """Flamme aus mehreren Zungen, wandert in acht Bildern einmal herum"""
    ps = [oval(0, fuss - breite * .3, breite * .86, breite * .5)]
    for i in range(n):
        x = (i / (n - 1) - .5) * 2; ph = tau * (k / 8 + i * .37 + z); l = hoch * (1 - .5 * x * x) * (.8 + .2 * sin(ph)); t = np.linspace(0, 1, 14)
        ps.append(band(np.stack([x * breite * .66 * (1 - .35 * t) + 2.6 * np.sin(ph + t * 3.4) * t, fuss - breite * .3 - l * t], 1), breite * .36 * (1 - t) ** .75 * (1 + .5 * np.sin(pi * t)) + .1))
    return eins(ps)
def flamme(c, k, u):
    c.form(zungen(k, 14, 28, 18.5), ROT, None, ink=1.8); c.fuell(zungen(k, 10.5, 20, 18.5, 4, .3), ORANGE); c.fuell(zungen(k, 6.5, 11, 18, 3, .6), GELB)
def teufelsflamme(c, k, u): # Hörner und Fratze sitzen oben, damit sie über den Kopf des Gegners schauen
    y = -9 + sin(tau * k / 8)
    for s in (-1, 1): c.form(pfad([(s * 11, y + 5), (s * 17.5, y - 13 - (k % 2)), (s * 5, y - 5)]), GELB, ORANGE, (-s, -1), ink=1.6)
    c.form(eins([zungen(k, 15, 26, 18.5), oval(0, y + 3, 12.5, 11)]), ROT, None, ink=1.8); c.fuell(eins([zungen(k, 11, 18, 18.5, 4, .3), oval(0, y + 5, 9.5, 8)]), ORANGE)
    for s in (-1, 1): c.fuell(pfad([(s * 1.6, y + 2), (s * 9, y - 3.5), (s * 8, y + 3.5)]), INK)
    c.fuell(pfad([(-9, y + 5.5), (9, y + 5.5), (5, y + 11), (0, y + 12.5), (-5, y + 11)]), INK); [c.fuell(pfad([(x - 2, y + 5.5), (x + 2, y + 5.5), (x, y + 9)]), W_) for x in (-5, 0, 5)]
def zisch(c, k, u): # Treffer: drei Zungen peitschen nach oben und reißen ab
    z = rauf(u); e = 1.25 * ease(u * 1.6 + .4)
    for i, a in enumerate((-2.5, -1.57, -.6)):
        t = np.linspace(max(0, u * 1.3 - .45), 1, 14); l = (17, 22, 17)[i] * e; w = a + .5 * np.sin(t * 3 + i + u * 2)
        P = np.stack([np.cos(w) * l * t, 9 + np.sin(w) * l * t], 1); b = 5.2 * z * np.sin(pi * np.clip(t * .8 + .2, 0, 1)) ** .8 + .05; p = band(P, b); c.rand(p, 1.6 * z + .2); c.fuell(p, ROT); c.fuell(band(P, b * .5), GELB)
def hopser(c, k, u): # kleine Flamme mit Schweif, fliegt nach rechts
    w = 1.5 * sin(tau * u); p = tropfen(9, w, 0, 8.5, 29); q = tropfen(10, w, 0, 5.2, 16); c.form(p, ROT, None, ink=1.8); c.fuell(q, GELB)
    for s in (-1, 1): c.fuell(oval(12, w + s * 2.6, 1.1, 1.5), INK)
    for i in range(3): c.form(kreis(-10 - 4 * i, w + (4 if (k + i) % 2 else -4), 1.6 - .35 * i), ORANGE, None, ink=.8)
# --- Knallig
def platz(c, k, u): # Treffer: kantiger Stern, reißt auf, Fetzen fliegen
    g = np.random.RandomState(5); r = 21 * (.62 + .38 * ease(u * 2.2)); z = rauf(u)
    zack = lambda r, i, n, d: pfad([(cos(d + pi * j / n) * (r if j % 2 == 0 else i), sin(d + pi * j / n) * (r if j % 2 == 0 else i)) for j in range(2 * n)])
    if u < .75:
        s = zack(r, r * .56, 9, .2)
        if u > .25: s = skia.Op(s, zack(r * 1.05 * ((u - .25) / .5) ** .6, r * .7 * ((u - .25) / .5) ** .6, 9, .35), skia.kDifference_PathOp)
        c.form(s, PINK, None, ink=1.9 * (1 - u * .5))
        if u < .3: c.fuell(zack(r * .62, r * .34, 9, .35), W_)
    for i in range(7): a = tau * i / 7 + .4; q = r * (.75 + .3 * ease(u)); c.form(drehe(pfad([(-2.6, -1.5), (2.6, -1.5), (2.2, 1.6), (-2.2, 1.6)]), 60 * i + 300 * u, 0, 0, cos(a) * q * .93, sin(a) * q * .93 + 4 * u * u), (W_, PINK2, GELB)[i % 3], None, ink=.8) if u > .2 and z > .15 else None
def konfetti(c, k, u): # Papierschlangen und Schnipsel fallen nach dem Knall
    g = np.random.RandomState(9); e = ease(u * 1.4 + .15)
    for i in range(5):
        a = -pi / 2 + (i - 2) * .62; l = 23 * e; t = np.linspace(max(0, u * 1.2 - .5), 1, 26); q = l * t; o = 2.2 * np.sin(t * 13 + i + u * 5) * t
        p = band(np.stack([np.cos(a) * q - np.sin(a) * o, 8 + np.sin(a) * q + np.cos(a) * o + 12 * (u * t) ** 2], 1), np.full(26, 1.25 * (1 - .7 * weich((u - .6) / .4)))); c.rand(p, .9); c.fuell(p, (PINK, W_, GELB)[i % 3])
    for i in range(9):
        a = -pi * (i + .5) / 9; q = g.uniform(13, 23) * e; x, y = cos(a) * q, 6 + sin(a) * q + 13 * u * u; b = 1.9 * (1 - .6 * u); h = b * abs(cos(u * 9 + i)) + .4
        c.form(pfad([(x - b, y - h), (x + b, y - h * .7), (x + b, y + h), (x - b, y + h * .7)]), (GELB, PINK, W_, PINK2)[i % 4], None, ink=.7) if y < 21 and abs(x) < 21 else None
def knallring(c, k, u): # Boden: gezackter Kragen, wird größer und dünner
    r = 22 * (.45 + .55 * ease(u * 1.3)); d = 7 * (1 - u) + .5; n = 18
    P = lambda r, i: pfad([(cos(pi * j / n) * (r if j % 2 == 0 else i), sin(pi * j / n) * (r if j % 2 == 0 else i)) for j in range(2 * n)])
    s = skia.Op(P(r, r * .84), P(max(.1, r - d), max(.1, (r - d) * .86)), skia.kDifference_PathOp); c.form(s, PINK, None, ink=1.1 * (1 - .6 * u))
def taumel(c, k, u): # Sterne kreisen über dem Kopf
    for i in range(3):
        a = tau * (i / 3 + u * 8 / 7 / 3); x, y, q = 15 * cos(a), 5 * sin(a), 5.2 + 1.3 * sin(a); s = stern(x, y, q, q * .45, 5, -pi / 2 + a * .4, None, .2); c.form(s, GELB if i else PINK, None, ink=1.2)
def russ(c, k, u): # Pulverfass: schwarze Zacken mit Glut, zuerst groß, dann Rauch
    g = np.random.RandomState(14); z = rauf(u); r = 22 * (.7 + .3 * ease(u * 2))
    s = stern(0, 0, r, r * .5, 15, .1, g, .2)
    if u > .2: s = skia.Op(s, stern(0, 0, r * 1.05 * ((u - .2) / .8) ** .5, r * .62 * ((u - .2) / .8) ** .5, 15, .1, g, .2), skia.kDifference_PathOp)
    c.fuell(s, INK); [c.fuell(kreis(cos(i * 1.7) * r * .8, sin(i * 1.7) * r * .8 - 3 * u, 1.7 * z), (ORANGE, GELB, ROT)[i % 3]) for i in range(11)]
    if k < 2: c.fuell(stern(0, 0, r * .5, r * .22, 11, .3, g, .2), GELB)
# --- Spukig
def gespenst(x, y, r, l, w):
    """Kopf rund, Körper läuft in einem geschwungenen Schwanz aus"""
    t = np.linspace(0, 1, 24); return eins([kreis(x, y, r), band(np.stack([x + np.sin(t * 4.2 + w) * r * .55 * t, y + l * t], 1), r * (1 - t) ** .7 + .1)])
def geist(c, k, u): # steigt auf, winkt, vergeht
    z = 1 - .55 * weich((u - .5) / .5); y = 3 - 13 * ease(u); r = 8.6 * z * min(1, .55 + u * 3)
    p = gespenst(2 * sin(u * 7), y, r, 21 * z, u * 7); x = 2 * sin(u * 7)
    for s in (-1, 1): p = skia.Op(p, band(np.stack([x + s * np.linspace(r * .6, r * 1.75, 8), y + 3 - np.linspace(0, 1, 8) ** 2 * r * (.9 + .5 * sin(u * 16 + s))], 1), np.linspace(2.6, 1.7, 8) * z), skia.kUnion_PathOp)
    c.form(p, VIOH, VIO, (-1.6, -1.2), 1.7)
    for s in (-1, 1): c.fuell(oval(x + s * r * .36, y - r * .1, r * .17, r * .3), INK)
    c.fuell(oval(x, y + r * .5, r * .2, r * .27), INK)
def kralle(c, k, u): # drei Hiebe
    a, b = max(0, u * 1.5 - .5), min(1, .35 + u * 2.4); t = np.linspace(a, b, 18)
    for i in range(3):
        o = (i - 1) * 9.5; P = np.stack([-15 + 30 * t + o * .55, 17 - 34 * t + 7 * np.sin(pi * t) + o * .55], 1); p = band(P, (3.6 if i == 1 else 2.9) * np.sin(pi * (t - a) / max(.01, b - a)) ** .7 * (1 - .4 * u) + .05); c.rand(p, 1.5 * (1 - .4 * u)); c.fuell(p, VIOH if k < 2 else VIO)
def grabhand(c, k, u): # Hand stößt aus dem Boden und winkt
    h = sin(pi * min(1, .12 + u * 1.05)) ** .6 if u < .95 else .1; F = 20
    c.form(oval(0, F - 1, 15 * min(1, .5 + h), 3.6), VIO2, None, ink=1.1)
    if h > .15:
        y = F - 25 * h; w = 2.2 * sin(u * 17); ps = [band([(0, F), (w * .4, (y + F) / 2), (w, y + 4)], [4.4, 3.8, 4]), oval(w, y + 2, 6.6, 6.2)]
        for i, (a, l) in enumerate(((-2.75, 9), (-2.1, 11), (-1.57, 12), (-1.03, 11))): ps.append(band([(w + cos(a) * 3, y + 1 + sin(a) * 3), (w + cos(a + .1 * w) * l, y + 1 + sin(a + .1 * w) * l)], [2.5, 2.1])); ps.append(kreis(w + cos(a + .1 * w) * l, y + 1 + sin(a + .1 * w) * l, 2.2))
        c.form(eins(ps), VIOH, VIO, (-1.4, -.8), 1.7)
    for i in range(6): a = pi + pi * (i + .5) / 6; q = 11 + 9 * ease(u); c.form(kreis(cos(a) * q, F - 2 + sin(a) * q * .75 * (1 - u) , 1.9 * (1 - u) + .1), VIO2, None, ink=.7) if u < .8 else None
def seelenring(c, k, u): # Boden: Kranz aus Seelenflämmchen, dreht sich
    c.fuell(skia.Op(kreis(0, 0, 19), kreis(0, 0, 17.4), skia.kDifference_PathOp), INK); c.fuell(skia.Op(kreis(0, 0, 18.6), kreis(0, 0, 17.8), skia.kDifference_PathOp), VIOH)
    for i in range(6): a = tau * (i + u * 7 / 8) / 6; c.form(tropfen(cos(a) * 18, sin(a) * 18, a + pi / 2, 3.4, 10), VIOH if i % 2 else VIO, None, ink=1.1)
# --- Schleimig
def rand_pfuetze(k, r, n=9, z=0.0):
    a = np.linspace(0, tau, 80, False); q = r * (1 + .07 * np.sin(a * n + tau * k / 8 + z) + .06 * np.sin(a * 5 - tau * k / 8) + .05 * np.sin(a * 3 + 1)); return pfad(np.stack([np.cos(a) * q, np.sin(a) * q], 1))
def pfuetze(c, k, u, T=(GRUEN2, GRUEN, GRUENH)): # Boden
    c.form(rand_pfuetze(k, 19), T[0], None, ink=1.5); q = skia.Path(rand_pfuetze(k, 16.5)); q.offset(-.6, -1.4); c.fuell(q, T[1])
    for i, (x, y, r) in enumerate(((-7, -7, 3.4), (8, 3, 2.6), (-3, 8, 2.1))): h = (u * 8 / 7 + i / 3) % 1; c.form(kreis(x, y, r * (.35 + .65 * h)), T[2], None, ink=.8) if h < .85 else c.fuell(skia.Op(kreis(x, y, r * 1.25), kreis(x, y, r * .9), skia.kDifference_PathOp), T[2])
def honig(c, k, u): pfuetze(c, k, u, ('b8640c', 'ffab1e', 'fff0a0')); c.fuell(skia.Op(drehe(pfad([(12 * cos(tau * i / 6), 12 * sin(tau * i / 6)) for i in range(6)]), 15), drehe(pfad([(10.6 * cos(tau * i / 6), 10.6 * sin(tau * i / 6)) for i in range(6)]), 15), skia.kDifference_PathOp), 'b8640c')
def platsch(c, k, u): # Treffer: Klacks mit Fäden, rutscht herunter
    z = rauf(u); e = ease(u * 2.4 + .3); ps = [knubbel(0, 0, 10.5 * e * z, np.random.RandomState(3), 6, .3)] if z > .1 else []
    for i in range(7):
        a = tau * i / 7 + .25; l = (17, 13, 18, 12, 19, 14, 16)[i] * e
        if z > .1: ps += [band([(0, 0), (cos(a) * l * .6, sin(a) * l * .6), (cos(a) * l, sin(a) * l + 5 * u)], [4 * z, 1.5 * z, 1.6 * z]), kreis(cos(a) * l, sin(a) * l + 5 * u, 2.9 * z)]
    if ps: c.form(eins(ps), GRUEN, GRUEN2, (-1.4, -1.8), 1.7 * z + .2); c.fuell(oval(-3.5 * z, -4 * z, 2.6 * z, 1.7 * z), GRUENH)
def faeden(c, k, u): # Schleim zieht sich an den Beinen hoch, hinter der Figur
    F = 21; ps = [oval(0, F - 3, 19, 5)]
    for i, x in enumerate((-16, -9.5, 9.5, 16)):
        h = (19, 27, 25, 17)[i] * (.88 + .12 * sin(tau * k / 8 + i * 1.8)); t = np.linspace(0, 1, 16); ps.append(band(np.stack([x + (1 if x > 0 else -1) * 2.5 * np.sin(pi * t), F - 3 - h * t], 1), 4.2 * (1 - t) ** 1.4 + 1.3)); ps.append(kreis(x, F - 3 - h, 3.1))
    c.form(eins(ps), GRUEN, GRUEN2, (-1.2, -1), 1.6)
def blasen(c, k, u): # Gift blubbert hoch und platzt
    for i, (x, r) in enumerate(((-14, 4.2), (13, 5), (-5, 3.2), (6, 3.6), (17, 2.8), (-18, 2.6))):
        h = (u * 7 / 8 + i * .29) % 1; y = 20 - 38 * h; x += 2 * sin(h * 9 + i)
        if h < .82: q = r * (.45 + .55 * min(1, h * 2)); c.form(kreis(x, y, q), GRUENH, GRUEN, (-1.1, -1.2), 1.2); c.fuell(kreis(x - q * .35, y - q * .4, q * .22), W_)
        else: [c.fuell(keil(tau * j / 5 + i, r * .7, r * 1.35, .8, x=x, y=y), INK) for j in range(5)]
def klumpen(c, k, u): # Speisestärke: weiße Brocken auf dem Boden rund um die Füße
    for i in range(9): a = tau * i / 9 + .2; r = 17.5 + 1.8 * (i % 2); c.form(knubbel(cos(a) * r, sin(a) * r, (4, 2.9, 3.5)[i % 3] * (1 + .07 * sin(tau * k / 8 + i)), np.random.RandomState(i), 5, i), W_, 'd8cdb4', (-.9, -1), 1.1)
# --- Herzhaft
def topfdeckel(x, y, r, t=0.0):
    return eins([kreis(x, y, r), ]), kreis(x, y, r * .78), kreis(x, y, r * .27)
def deckel(c, k, u): # fängt den Wurf: Topfdeckel mit Aufprallstrichen
    z = 1 - weich((u - .7) / .3); r = 14.5 * (1.18 - .18 * ease(u * 4)) * z; x = 1.6 * sin(k * 2.4) * (1 - u)
    if u < .65: [c.fuell(keil(tau * i / 12 + .1, r + 2 + 6 * u, r + 7.5 * (1 - u * .8) + 3 * u, 1.5 * (1 - u)), INK) for i in range(12)]
    if r > 1: a, b, m = topfdeckel(x, 0, r); c.form(a, BRAUN, BRAUN2, (-1.5, -1.8), 1.9); c.rand(b, .5); c.fuell(b, BRAUNH if k < 2 else BRAUN); c.form(m, BRAUNH, BRAUN, (-.8, -.9), 1.4); c.fuell(kringel(x, 0, r * .62, -2.6, 1.7, .9), W_)
def wache(c, k, u): # derselbe Deckel, schwebt und wackelt um den Kessel
    w = sin(tau * k / 8); p = oval(0, 1, 17, 10); q = skia.Path(p); c.form(eins([p, oval(0, -7.5, 4, 3.4), band([(0, -7), (0, -3)], [2, 2])]), BRAUN, BRAUN2, (-1.6, -1.6), 1.9)
    c.fuell(band(np.stack([13 * np.cos(np.linspace(pi * 1.1, pi * 1.62, 12)), 1 + 7 * np.sin(np.linspace(pi * 1.1, pi * 1.62, 12))], 1), 1.2 * np.sin(np.linspace(.1, pi - .1, 12))), W_)
    for s in (-1, 1): c.fuell(oval(s * 5 + w, 2, 1.5, 2.3), INK)
    c.fuell(kringel(w, 5.5, 2.4, .2, 2.7, .6), INK)
def wucht(c, k, u): # Treffer: Brotkanten brechen heraus, schwer und rund
    z = rauf(u); r = 13 * (.7 + .3 * ease(u * 3)) * (1 - weich((u - .2) / .6))
    if r > 1.5: c.form(knubbel(0, 0, r * 1.25, np.random.RandomState(8), 8, .2), BRAUNH if k < 2 else BRAUN, None if k < 2 else BRAUN2, (-2, -2), 1.8 * z + .2)
    for i in range(8):
        a = tau * i / 8 + .3; q = 11 + 10 * ease(u * 1.4); b = (4, 2.8, 3.4)[i % 3] * z; x, y = cos(a) * q, sin(a) * q * .9 + 5 * u * u
        c.form(drehe(pfad([(x - b, y - b * .6), (x + b * .5, y - b), (x + b, y + b * .4), (x - b * .3, y + b)]), 200 * u + 40 * i, x, y), BRAUN if i % 2 else BRAUNH, None, ink=1.1) if b > .4 else None
def kruste(c, k, u): # Boden: Mauer aus Brotwürfeln
    for i in range(12):
        a = tau * i / 12; r = 18.4 + .5 * sin(tau * k / 8 + i * 2); x, y = cos(a) * r, sin(a) * r; p = pfad([(x - 3.7, y - 2.9), (x + 3.5, y - 3.1), (x + 3.8, y + 2.8), (x - 3.5, y + 3)]); c.form(drehe(p, a * 57.3 + 90 + 6 * (i % 3), x, y), BRAUNH if i % 2 else BRAUN, None, ink=1.2)
def kruemel(c, k, u): # Paniermehl rieselt
    for i in range(11): h = (u * 7 / 8 + i * .27) % 1; x = ((i * 7.3) % 40 - 20) * .95; c.form(kreis(x, -17 + 36 * h * h, (2, 1.4, 1.7)[i % 3] * (1 - max(0, h - .8) * 4)), 'ffd27a' if i % 2 else BRAUNH, None, ink=.9)
def rettich(c, k, u): # Meerrettich: Dornen schnellen heraus
    h = sin(pi * min(1, .3 + u * .8)); 
    for i in range(9): a = tau * i / 9 + .15; l = (20, 15, 18)[i % 3] * h; x, y = cos(a), sin(a); c.form(pfad([(x * 7 - y * 2.9, y * 7 + x * 2.9), (x * (4 + l), y * (4 + l)), (x * 7 + y * 2.9, y * 7 - x * 2.9)]), W_, None, ink=1.4 * h + .1) if h > .1 else None
    if h > .1: [c.fuell(keil(tau * (i + .5) / 9 + .15, 9, 9 + 6 * h, .8), GRUEN2) for i in range(9)]
# --- Spritzig
def zitrone(c, x, y, r, dreh):
    c.form(kreis(x, y, r), ZITR, None, ink=1.7); c.fuell(kreis(x, y, r * .84), W_)
    for i in range(7): a = dreh + tau * i / 7; b = tau / 7 * .4; c.fuell(pfad([(x + cos(a) * r * .14, y + sin(a) * r * .14)] + [(x + cos(a + s) * r * .74, y + sin(a + s) * r * .74) for s in (-b, 0, b)]), ZITR)
def spritzer(c, k, u): # Treffer: Zitronenscheibe platzt, Saft spritzt
    z = rauf(u)
    for i in range(9): a = tau * i / 9 + .2; q = 9 + 11 * ease(u * 1.5); c.form(tropfen(cos(a) * q, sin(a) * q + 3 * u * u, a, 2.5 * z, 8 * z * (1 - .5 * u)), ZITRH if i % 2 else ZITR, None, ink=1.1 * z) if z > .1 else None
    if u < .7: zitrone(c, 0, 0, 11.5 * (1.2 - .2 * ease(u * 4)) * (1 - weich((u - .3) / .5)) + .4, u * 3)
def doppel(c, k, u): # Doppelter Treffer: zwei Blitzhiebe über Kreuz
    for j in range(2):
        v = min(1, max(0, u * 1.7 - j * .35)); s = 1 if j else -1
        if 0 < v < 1 or j == 0 and k == 0:
            a, b = max(0, v * 1.6 - .6), min(1, .3 + v * 2.5); Q = [(-19, 14), (-3, 3), (-6, -2), (19, -15)]; t = np.array([0, .42, .58, 1]); m = [(np.interp(q, t, [p[0] for p in Q]) * s, np.interp(q, t, [p[1] for p in Q])) for q in sorted({a, b, *[x for x in t if a < x < b]})]
            p = band(m, [3.6 * (1 - .5 * v) * (.35 if i in (0, len(m) - 1) else 1) for i in range(len(m))]); c.rand(p, 1.6); c.fuell(p, ZITRH if j else ZITR)
def saftbogen(c, k, u): # springt von links nach rechts, die Zelle wird auf die Strecke gezogen
    a, b = max(0, u * 1.7 - .7), min(1, .3 + u * 1.8); t = np.linspace(a, b, 24); P = np.stack([-20 + 40 * t, 10 - 24 * np.sin(pi * t)], 1); p = band(P, 3 * np.linspace(.2, 1, 24) * (1 - .4 * u)); c.rand(p, 1.5); c.fuell(p, ZITR); c.form(kreis(*map(float, P[-1]), 4.4 * (1 - .5 * u)), ZITRH, None, ink=1.5)
    if u > .6: [c.fuell(keil(-pi / 2 + (i - 2) * .55, 5, 12, 1.2 * (1.3 - u), x=20 - 4, y=10), INK) for i in range(5)]
def sause(c, k, u): # hinter der Figur: Tempostriche mit Perlen, zieht nach links
    for i, (y, l) in enumerate(((-10, 22), (-1, 32), (8, 27), (16, 19))):
        x = 14 - 7 * ((u * 7 / 8 + i * .3) % 1); p = band(np.stack([np.linspace(x, x - l, 12), y + np.sin(np.linspace(0, 4, 12) + i) * .8], 1), 1.5 * np.linspace(1, .1, 12) ** .7); c.rand(p, 1.1); c.fuell(p, ZITR if i % 2 else ZITRH)
    for i in range(3): h = (u * 7 / 8 + i / 3) % 1; c.form(kreis(4 - 23 * h, -4 + 9 * i - 5 * h, 2 * (1 - h) + .5), ZITRH, None, ink=.8)
# --- weitere Gewürze
def schote(c, k, u): # Chili: eine Schote platzt auf
    z = rauf(u); t = np.linspace(0, 1, 18)
    for s in (-1, 1):
        o = 9 * ease(u * 1.4) * s; P = np.stack([o * t + s * 1.5 + 7 * np.sin(t * 2.2), -13 + 28 * t + 4 * u], 1); b = 5.6 * z * np.sin(pi * (t * .86 + .14)) ** .7 + .1; p = band(P, b); c.rand(p, 1.6 * z + .1); c.fuell(p, ROT if s < 0 else 'b81f16')
    if u < .6: c.form(band([(0, -13), (-2, -19)], [2.3, 1.6]), GRUEN2, None, ink=1.2)
    for i in range(6): a = -pi / 2 + (i - 2.5) * .7; q = 6 + 14 * ease(u); c.form(tropfen(cos(a) * q, sin(a) * q + 4, a, 2.4 * z, 8 * z), GELB if i % 2 else ORANGE, None, ink=1 * z) if z > .1 else None
def pfeffer(c, k, u): # schwarze Körner springen in der Flamme
    for i in range(9): h = (u * 7 / 8 + i * .37) % 1; x = ((i * 9.7) % 38) - 19; y = 18 - 34 * sin(pi * h) * (.6 + .4 * ((i * 5) % 3) / 2); q = (2.5, 1.9, 2.2)[i % 3]; c.fuell(kreis(x, y, q + .7), W_); c.fuell(knubbel(x, y, q, np.random.RandomState(i), 5), INK)
def brause(c, k, u): # Boden: Kranz aus Perlen, läuft nach außen
    g = np.random.RandomState(4)
    for i in range(22): a = tau * i / 22 + g.uniform(-.1, .1); q = min(21, (g.uniform(.72, 1)) * 21 * (.55 + .45 * ease(u * 1.4))); r = g.uniform(1.4, 2.9) * (1 - .75 * u); c.form(kreis(cos(a) * q, sin(a) * q, r), W_ if i % 3 else 'ffc4e2', None, ink=.9 * (1 - .5 * u)) if q + r < 23 else None
def mehl(c, k, u): # Backpulver: weiße Wolke wie aus der Tüte
    for i in range(7): a = tau * i / 7; q = 12 * ease(u * 1.5 + .1); r = (8, 6.4, 7.2)[i % 3] * rauf(u); c.form(knubbel(cos(a) * q, sin(a) * q * .8 - 4 * u, r, np.random.RandomState(i), 6, i), W_, 'e3d9ec', (-1.3, -1.6), 1.3) if r > .8 else None
    if k < 3: [c.fuell(keil(tau * i / 9, 14 + 3 * k, 22.5, 1.5 - .3 * k), PINK) for i in range(9)]
def knochen(c, k, u): # Knochenmehl: Knochen wirbeln hoch
    for i in range(3):
        a = 120 * i + 260 * u; x, y = 11 * cos(i * 2.1 + 1) * (.6 + .6 * u), 8 - 20 * sin(pi * min(1, .15 + u * .8)) + 4 * i; z = 1 - .8 * weich((u - .65) / .35)
        p = eins([pfad([(x - 5 * z, y - 1.5 * z), (x + 5 * z, y - 1.5 * z), (x + 5 * z, y + 1.5 * z), (x - 5 * z, y + 1.5 * z)])] + [kreis(x + sx * 5.6 * z, y + sy * 1.9 * z, 2.4 * z) for sx in (-1, 1) for sy in (-1, 1)]); c.form(drehe(p, a, x, y), W_, 'd9c8ff', (-.7, -.8), 1.3)
    for i in range(7): a = pi + pi * (i + .5) / 7; q = 8 + 12 * u; c.fuell(kreis(cos(a) * q, 18 + sin(a) * q * .5, 1.6 * (1 - u)), 'efe6d2')
def dampf(c, k, u): # Espresso: zwei Kringel über dem Kopf
    for s in (-1, 1):
        t = np.linspace(0, 1, 26); P = np.stack([s * 7 + 3.6 * np.sin(t * 6 - tau * k / 8 + s), 18 - 34 * t], 1); p = band(P, 2.7 * np.sin(pi * (t * .92 + .05)) ** .8 + .05); c.rand(p, 1.1); c.fuell(p, 'f3e2c8' if s < 0 else 'b98a5e')
def kandis(c, k, u): # Kandis: Zuckerkristalle splittern
    z = rauf(u)
    for i in range(9):
        a = tau * i / 9 + .1; q = 5 + 15 * ease(u * 1.4); r = (5.4, 3.8, 4.6)[i % 3] * z; x, y = cos(a) * q, sin(a) * q + 4 * u * u
        if r < .5: continue
        p = drehe(pfad([(x, y - r), (x + r * .72, y - r * .2), (x + r * .45, y + r), (x - r * .45, y + r), (x - r * .72, y - r * .2)]), a * 57 + 90 + 120 * u, x, y); c.form(p, 'fff0c0', 'e8b04a', (-r * .3, -r * .3), 1.2)
    if k < 2: c.fuell(stern(0, 0, 14 - 4 * k, 5, 8, 0, None, .2), W_)
# --- Meisterkarten
def licht(c, k, u): # Boden: Scheinwerferkegel der Hauptrolle
    c.fuell(kreis(0, 0, 21), 'fff3b0', .55); c.fuell(kreis(0, 0, 17.5), 'fffbe0', .6); c.rand(skia.Op(kreis(0, 0, 21), kreis(0, 0, 20.6), skia.kDifference_PathOp), .5)
    for i in range(8): a = tau * (i + (k % 2) * .5) / 8; c.form(stern(cos(a) * 21, sin(a) * 21, 2.6, 1, 4, a, None, .2), GELB, None, ink=.5) if i % 2 == k // 2 % 2 else None
def garglut(c, k, u): # Boden: kleiner Kranz blauer und roter Gasflammen unter dem Kessel
    for i in sorted(range(14), key=lambda i: sin(tau * i / 14)):
        a = tau * i / 14; x, y = cos(a) * 19, sin(a) * 19; h = 6.4 + 1.6 * sin(tau * k / 8 * (1 + i % 2) + i); c.form(tropfen(x, y * .95, pi / 2, 2.3, h * .8), ROT if i % 2 else 'ffb02a', None, ink=.9)
def dinge(c, k, u): # keine Bewegung, sondern acht Sachen, die den Kessel begleiten
    if k == 0: # Glocke vom Buffet
        t = np.linspace(pi, tau, 24); c.form(pfad(list(zip(16 * np.cos(t), 10 + 20 * np.sin(t)))), 'dfe6ee', '9aa6b8', (-2.4, -1.6), 1.9); c.form(kreis(0, -12.5, 3.2), GELB, None, ink=1.6); c.form(oval(0, 12, 21, 4.2), 'dfe6ee', '9aa6b8', (0, -2), 1.8); c.fuell(kringel(-1, 6, 12, 3.6, .9, 1.4), W_)
    if k == 1: # Grablaterne der Geisterstunde
        c.form(pfad([(-9, -9), (9, -9), (11, 14), (-11, 14)]), VIO2, None, ink=1.9); c.form(pfad([(-6, -5), (6, -5), (7.4, 10), (-7.4, 10)]), VIOH, None, ink=1); c.form(tropfen(0, 5, pi / 2, 3.4, 11), VIO, None, ink=1.1); c.form(pfad([(-12, -9), (0, -19), (12, -9)]), VIO, None, ink=1.8); c.form(oval(0, 15, 13, 3.4), VIO2, None, ink=1.6)
    if k == 2: # Pulverfass
        c.form(eins([oval(0, 2, 14, 17)]), 'b8402c', '7d2418', (-3, -1), 1.9); [c.form(pfad([(-13, y), (13, y), (13, y + 3.4), (-13, y + 3.4)]), INK, None, ink=.2) for y in (-8, 9)]; c.form(kreis(0, 2.5, 5.2), W_, None, ink=1); c.fuell(stern(0, 2.5, 4.4, 2, 8, 0), INK); c.form(band([(0, -15), (4, -18), (9, -17)], [1.3, 1.3, 1.2]), W_, None, ink=1); c.form(stern(10, -17, 6, 2.4, 8, .2), GELB, None, ink=1)
    if k == 3: # Leere Teller der Fastenkur
        for i in range(3): c.form(oval(0, 13 - 7 * i, 19 - i, 6.4), W_, 'cfc6b8', (0, -1.8), 1.7)
        c.rand(oval(0, -1.6, 9.5, 2.9), .5); c.fuell(oval(0, -1.6, 9.5, 2.9), 'e9e1d2')
    if k == 4: # Streuer vom Geschmacksverstärker
        c.form(pfad([(-8, -8), (8, -8), (12, 17), (-12, 17)]), 'dff3f6', 'a7cdd6', (-2.4, -1), 1.9); t = np.linspace(pi, tau, 18); c.form(pfad(list(zip(9.4 * np.cos(t), -8 + 9 * np.sin(t)))), 'b9bcc8', None, ink=1.8); [c.fuell(kreis(x, y, 1.1), INK) for x, y in ((-4, -12), (0, -14), (4, -12))]; c.fuell(pfad([(-10, 5), (10.5, 5), (12, 16.5), (-11.6, 16.5)]), W_); auge(c, -4, 0, 1.7); auge(c, 4, 0, 1.7)
    if k == 5: # Helm der Dickschädel
        t = np.linspace(pi, tau, 24); c.form(pfad(list(zip(15 * np.cos(t), 6 + 18 * np.sin(t)))), 'c9ced8', '8790a4', (-2.6, -1.4), 1.9); c.form(band([(-19, 7), (0, 9), (19, 7)], [2, 3, 2]), '8790a4', None, ink=1.7); [c.form(kreis(x, y, 3.4), 'ff9a9a', None, ink=1.2) for x, y in ((5, -9),)]; c.fuell(kringel(-1, 3, 11, 3.7, .9, 1.3), W_)
    if k == 6: # Stern der Hauptrolle
        c.form(stern(0, 1, 20, 9.4, 5, -pi / 2, None, .1, 0), GELB, 'e0901a', (-2, -2), 2); [auge(c, s * 4.2, 0, 1.9) for s in (-1, 1)]; c.fuell(kringel(0, 5, 4, .1, 2.9, .9), INK)
    if k == 7: # Kochlöffel vom langsamen Garen
        c.form(band([(12, -18), (-3, 5)], [2.1, 1.9]), BRAUNH, None, ink=1.7); c.form(drehe(oval(-7, 11, 6.6, 9), 32, -7, 11), BRAUNH, BRAUN, (-1.6, -1.4), 1.8)

ZEILEN = [flamme, teufelsflamme, zisch, hopser, platz, konfetti, knallring, taumel, russ, geist, kralle, grabhand, seelenring, pfuetze, honig, platsch, faeden, blasen, klumpen,
          deckel, wache, wucht, kruste, kruemel, rettich, spritzer, doppel, saftbogen, sause, schote, pfeffer, brause, mehl, knochen, dampf, kandis, licht, garglut, dinge]

def schreibe(zeilen, name, vorschau=''):
    q = GR * PXZ; A = Image.new('RGBA', (q * BILDER, q * len(zeilen)))
    for j, f in enumerate(zeilen):
        for k in range(BILDER):
            c = Blatt(GR, GR, px=PXZ, tusche=1.6); c.c.scale(.87, .87); f(c, k, k / (BILDER - 1)); b = c.bild(); A.paste(b, (k * q, j * q)); d = np.array(b)[..., 3]
            if d[[0, -1]].any() or d[:, [0, -1]].any(): print('abgeschnitten:', f.__name__, k)
    ziel = Z + 'effekte/%s.png' % name; A.save(ziel, optimize=True); print(len(zeilen), 'Zeilen', A.size, os.path.getsize(ziel) // 1024, 'KB')
    if vorschau:
        os.makedirs(vorschau, exist_ok=True); n = 13
        for i in range(0, len(zeilen), n): t = A.crop((0, i * q, A.width, min(A.height, (i + n) * q))); o = Image.new('RGB', t.size, (150, 158, 118)); o.paste(t, (0, 0), t); o.save('%s/%s-%d.png' % (vorschau, name, i // n))

if __name__ == '__main__': schreibe(ZEILEN, 'geschmack', sys.argv[1] if len(sys.argv) > 1 else '')
