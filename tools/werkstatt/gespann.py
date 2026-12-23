"""Zeichnet die gemeinsamen Momente der Truppenpaare: python3 tools/werkstatt/gespann.py [Vorschauordner]
Schreibt stil/effekte/gespann.png: je Zeile ein Zeichen mit acht Bildern. Reihenfolge wie ZEILEN unten und das enum in scripts/gespann.gd.
Zelle, Maße und Ablauf wie in geschmack.py. Danach `godot --headless --path . --import`.
Jeder Moment nimmt von beiden Truppen etwas, das man kennt: Farbe, Schnurrbart, Fangarm, Hasenohren."""
import sys
from geschmack import *
KNO, KNO2 = 'fff0b4', 'd9b45e'
LIME, LIME2 = 'cdee2e', '86b02a'
STEIN, STEIN2 = 'f09a44', 'b9631f'
BLAU, BLAU2 = '3f6bff', '2440b0'
ROSA, ROSA2 = 'ffbfe0', 'e07fb4'
GOLD, GOLD2 = 'ffd21e', 'e58a1c'
HUT, HUT2 = 'f0402c', 'a8201a'
TUERK, TUERK2 = '24e0f0', '1f9fb8'
ARM, ARM2 = 'ff4fa8', 'c22f7d'
HASE, HASE2 = 'a8d4ff', '6a9fdc'
MOOS, MOOS2 = '52b848', '2c7a34'
BART = '7e4a1e'

def glotz(c, x, y, r, dx=.25, dy=.1): # große Augen, die auseinanderschauen
    for s in (-1, 1):
        q = r * (1 if s < 0 else .8); a = x + s * r * .95; c.form(oval(a, y, q, q * 1.15), W_, None, ink=.9); c.fuell(oval(a + s * q * dx, y + q * dy, q * .5, q * .62), INK)
def arm(P, dick, spitz=.25): # Fangarm, Pfad durch die Punkte
    P = np.array(P, float); t = np.linspace(0, len(P) - 1, 34); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]
    p0, p1, p2, p3 = P[np.maximum(i - 1, 0)], P[i], P[i + 1], P[np.minimum(i + 2, len(P) - 1)]
    Q = .5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)
    return eins([band(Q, dick * np.linspace(1, spitz, 34)), kreis(*map(float, Q[-1]), dick * spitz * 1.1)])
def bart(c, x, y, b, f=BART): # Schnurrbart mit Schwung nach oben
    t = np.linspace(0, 1, 14); ps = [band(np.stack([x + s * b * t, y + b * .22 * np.sin(pi * t) - b * .5 * t ** 3], 1), b * .24 * (1 - t) ** .6 + .3) for s in (-1, 1)]; c.form(eins(ps), f, None, ink=1.1)
def note(c, x, y, g=1.0, h=GELB, doppel=False):
    ps = [drehe(oval(x, y, 3 * g, 2.2 * g), -20, x, y), band([(x + 2.3 * g, y), (x + 2.3 * g, y - 10 * g)], [.8 * g, .8 * g])]
    if doppel: ps += [drehe(oval(x + 8 * g, y - 1, 3 * g, 2.2 * g), -20, x + 8 * g, y - 1), band([(x + 10.3 * g, y - 1), (x + 10.3 * g, y - 11 * g)], [.8 * g, .8 * g]), pfad([(x + 1.5 * g, y - 10.5 * g), (x + 11 * g, y - 11.5 * g), (x + 11 * g, y - 8 * g), (x + 1.5 * g, y - 7 * g)])]
    else: ps.append(band([(x + 2 * g, y - 10 * g), (x + 5 * g, y - 7.6 * g), (x + 5.4 * g, y - 4.6 * g)], [1.5 * g, 1.1 * g, .2]))
    c.form(eins(ps), h, None, ink=1.1)
def kegelform(x, y, g, grad):
    P = [(0, -16), (3.4, -15), (4.4, -11.5), (3, -7), (3.2, -4), (6.4, 2), (7, 7), (5, 13), (0, 14)]; P = P + [(-a, b) for a, b in P[-2:0:-1]]
    p = skia.Path(); n = len(P); m = [((P[i][0] + P[(i + 1) % n][0]) / 2, (P[i][1] + P[(i + 1) % n][1]) / 2) for i in range(n)]; p.moveTo(*m[-1]); [p.quadTo(*map(float, P[i]), *m[i]) for i in range(n)]; p.close()
    M = skia.Matrix(); M.setScale(g, g); M.postRotate(grad); M.postTranslate(x, y); return p, M
def kegelmann(c, x, y, g, grad, bang=False): # Kegel aus Knochen mit Gesicht
    p, M = kegelform(x, y, g, grad); c.c.save(); c.c.concat(M); c.form(p, KNO, KNO2, (-1.6, -1), 1.7 / g ** .5)
    c.fuell(skia.Op(p, skia.Path().addRect(skia.Rect.MakeLTRB(-9, -7.4, 9, -4.6)), skia.kIntersect_PathOp), HUT); glotz(c, 0, 1, 3, 0 if bang else .25, -.3 if bang else .1); c.fuell(oval(0, 7.6, 1.6 if bang else 2.4, 2.4 if bang else .8), INK); c.c.restore()
def ohren(c, x, y, l, w, b=2.7):
    for s in (-1, 1):
        a = -pi / 2 + s * (.3 + w * .16); P = [(x + s * 2.6 + cos(a) * l * t, y + sin(a) * l * t) for t in np.linspace(0, 1, 12)]; d = b * np.sin(pi * np.linspace(.16, .93, 12)) ** .6
        p = eins([band(P, d), kreis(*P[-1], .8)]); c.form(p, HASE, None, ink=1.3); c.fuell(band(P[2:-2], d[2:-2] * .45), ROSA)
def eiform(x, y, r): t = np.linspace(0, tau, 50, False); return pfad(np.stack([x + r * np.cos(t) * (1 + .13 * np.sin(t)), y + 1.24 * r * np.sin(t)], 1))
def fliegenpilz(c, x, y, g, wach=1.0):
    if wach < .08: return
    h = 9 * g * wach; c.form(eins([band([(x, y), (x, y - h)], [2.9 * g, 2.3 * g])]), 'fff3dc', None, ink=1.2)
    t = np.linspace(pi, tau, 20); b = 8 * g * min(1.15, wach); q = pfad([(x + b * cos(a), y - h + 7.5 * g * wach * sin(a)) for a in t] + [(x + b * .6, y - h + 1.8 * g), (x - b * .6, y - h + 1.8 * g)]); c.form(q, HUT, HUT2, (-1 * g, -1 * g), 1.4)
    [c.fuell(oval(x + a * b, y - h - d * 7 * g * wach, 1.5 * g, 1.2 * g), W_) for a, d in ((-.5, .3), (.05, .62), (.55, .28))]

# --- 1: Kegel
def kegel(c, k, u): kegelmann(c, 0, 1, 1.18, 360 * k / 8) # überschlägt sich im Flug
def alleneune(c, k, u): # drei Kegel stehen, sehen es kommen, fliegen auseinander
    c.c.translate(0, -2); c.c.scale(.84, .84)
    if k < 2:
        for x, y in ((-9, 2), (9, 2), (0, 8)): kegelmann(c, x + (1 if k else 0) * sin(x), y, .82, 7 * k * (1 if x > 0 else -1), k > 0)
        return
    v = (k - 2) / 5; z = 1 - weich((v - .55) / .45)
    if v < .5: c.form(stern(0, 6, 24 * (1 - v), 11 * (1 - v), 11, .2 + v, np.random.RandomState(4)), GELB, None, ink=1.6)
    for i, (a, s) in enumerate(((-2.4, -1), (-.74, 1), (-1.57, 1))): e = 6 + 15 * ease(v * 1.3); kegelmann(c, cos(a) * e * 1.05, 6 + sin(a) * e + 12 * v * v, .8 * max(.02, z), s * (40 + 300 * v), True) if z > .1 else None
# --- 2: Rippen als Xylophon
def xylofon(c, k, u):
    c.c.translate(0, 2); c.c.scale(.9, .9)
    z = 1 if k < 7 else .7; hit = k % 4
    c.form(band([(-19, 14), (19, 11)], [1.5, 1.5]), BRAUN, None, ink=1.2); c.form(band([(-19, 5), (19, 6)], [1.5, 1.5]), BRAUN, None, ink=1.2)
    for i in range(5): # Rippen
        x = -16 + 8 * i; h = 10.5 - 1.3 * i; y = 9 + (2 if i == hit + (k > 3) else 0); ps = [band([(x, y - h), (x, y + h)], [2.4, 2.4])]; ps += [kreis(x + s * 1.7, y + t * h, 2.4) for s in (-1, 1) for t in (-1, 1)]; c.form(eins(ps), KNO, KNO2, (-1, -.6), 1.4)
    for s in (0, 1): # Schlägel
        a = -16 + 8 * (hit + (k > 3)) if s == (k % 2) else (-11 if s == 0 else 13); y = 5 if s == k % 2 else -7; b = (a - 5 + 9 * s, y - 13); c.form(band([(a, y), b], [1, 1]), HASE, None, ink=1.1); c.form(kreis(a, y, 3.3), HUT, HUT2, (-.8, -.8), 1.2)
    note(c, -13 - 4 * u, -8 - 10 * u, 1.0 * z, GELB); note(c, 5 + 5 * sin(u * 6), -10 - 6 * u, .95 * z, HASE, True) if k > 1 else None
# --- 3: Fangarme schnüren ein Paket, die Lunte brennt
def paket(c, k, u):
    F = 20
    if k < 4: # vier Arme schließen sich über einem schielenden Schleim
        z = (.25, .6, 1, 1.12)[k]; r = (12, 12.5, 12.5, 10)[k]; c.form(oval(0, 6, r * 1.15, r * .95), LIME, LIME2, (-1.6, -2), 1.8); glotz(c, 0, -2, 5, -.35, -.2); 
        for s in (-1, 1): p = arm([(s * 20, F), (s * (19 - 3 * z), 6), (s * (17 - 7 * z), 3 + 4 * z), (-s * 6 * z + s * 6 * (1 - z), 11 + 2.6 * s)], 3.7); c.form(p, ARM, ARM2, (-1.2, -1), 1.5)
        c.form(band([(0, -7), (2, -13), (6, -15 + 1.4 * k)], [1, 1, 1]), KNO, None, ink=1); c.form(stern(6, -16 + 1.4 * k, 6.5, 2.8, 7, k * .8), GELB, None, ink=1.2); return
    if k == 7: return
    v = (k - 4) / 3; z = 1 - .75 * weich((v - .3) / .7) # doppelter Knall, die Arme schlagen Wellen
    for i in range(6):
        a = -pi / 2 + (i - 2.5) * .72; l = 23 * min(1, .75 + v); o = 3.5 * (1 if (i + k) % 2 else -1); f = lambda q, w: (cos(a) * q - sin(a) * w, 3 + sin(a) * q + cos(a) * w); c.form(arm([f(4, 0), f(l * .5, o), f(l * .8, -o), f(l * .98, o)], 3.9 * z), ARM, ARM2, (-1, -.8), 1.4 * z + .1)
    if v < .9: c.form(stern(-5, 2, 15 * z + 2, 8 * z, 10, .2, None, .4), LIME, LIME2, (-1.6, -1.6), 1.7 * z); c.form(stern(6, 6, 13 * z + 2, 7 * z, 9, .7, None, .4), W_ if v < .1 else GELB, None, ink=1.7 * z)
# --- 4: Aus dem Ei schlüpft ein Schleim
def schluepfer(c, k, u):
    F = 17
    if k < 3:
        g = (0, 9, -11)[k]; c.c.save(); c.c.rotate(g, 0, F); c.form(eiform(0, 3, 12), 'fff6e0', 'dcc79a', (-2, -1.6), 1.9)
        if k: c.rand(pfad([(-11, 1), (-6, -3), (-2, 2), (3, -3), (7, 2), (11.4, -2)][:4 + 2 * (k == 2)], False), .55)
        c.c.restore()
        if k == 2: [c.fuell(keil(a, 17, 22, 1.2, y=3), INK) for a in (-2.6, -1.57, -.55)]
        return
    v = (k - 3) / 4; h = 21 * sin(pi * min(1, .18 + v * .62)); y = 11 - h * .72; q = 1.12 if k == 3 else 1
    t = [(-11, 5), (-6, 1), (-2, 6), (3, 1), (7, 6), (11, 2)]; z = 1 - weich((v - .6) / .4)
    if z > .1: c.form(pfad([(x * (1 + v * .5), F - 8 + b * z) for x, b in t] + [(9 * z + 2, F + 2), (0, F + 4), (-9 * z - 2, F + 2)]), 'fff6e0', 'dcc79a', (-1.4, -1.2), 1.6 * z)
    ps = [oval(0, y + 5, 13 / q, 9.5 * q)] + [band([(s * 9, y + 5), (s * 17, y - 1 - 3 * (k % 2))], [2.6, 1.8]) for s in (-1, 1)] # wirft die Arme hoch
    c.form(eins(ps), LIME, LIME2, (-1.8, -1.8), 1.8); glotz(c, 0, y + 2.5, 3.9); c.fuell(kringel(0, y + 6.5, 4.6, .1, 2.9, 1.2), INK); c.form(pfad([(-2, y + 10.4), (2.6, y + 10.4), (2.4, y + 15), (.4, y + 16), (-1.6, y + 15)]), 'ff7d96', None, ink=1)
    c.form(pfad([(-8, y - 2), (-5, y - 5), (-2, y - 1.6), (2, y - 5), (5, y - 1.8), (8, y - 4), (6.4, y - 9), (0, y - 12), (-6.4, y - 9)]), 'fff6e0', 'dcc79a', (-1, -.8), 1.4) # Schale als Hut
# --- 5: Ein Fangarm hält die Glühbirne hoch
def birne(c, k, u):
    c.c.translate(0, 3); c.c.scale(.86, .86)
    h = (.45, .85, 1, 1, 1, 1, .8, .45)[k]; F = 22; w = 1.5 * sin(k * 2); an = 2 <= k <= 5 and k != 3; y = F - 25 * h; x = 1 + w
    if an: [c.fuell(band([(x + cos(a) * 12.5, y - 8 + sin(a) * 12.5), (x + cos(a + .14) * 15.5, y - 8 + sin(a + .14) * 15.5), (x + cos(a) * 19, y - 8 + sin(a) * 19)], [1.3, 1.5, .1]), INK if i % 2 else GELB) for i, a in enumerate(np.linspace(-pi - .35, .35, 8) + (k % 2) * .12)]
    c.form(oval(0, F, 11 * min(1, h * 1.3), 3), ARM2, None, ink=1)
    b = kreis(x, y - 8, 9.4); c.form(eins([b, band([(x, y - 2), (x, y + 2)], [5, 4])]), GELB if an else 'dff3f6', GOLD2 if an else 'a7cdd6', (-1.6, -1.6), 1.7); c.rand(pfad([(x - 3.4, y), (x - 3.6, y - 7), (x - 1.2, y - 4.6), (x + 1.2, y - 7.6), (x + 3.4, y - 5), (x + 3.4, y)], False), .5, TUERK2 if not an else HUT); glotz(c, x, y - 10, 2.7, .25, .1 if not an else -.4)
    c.form(pfad([(x - 4.2, y + 1), (x + 4.2, y + 1), (x + 3, y + 6), (x - 3, y + 6)]), 'b9bcc8', '8790a4', (-1, 0), 1.2)
    c.form(arm([(0, F), (-5 * h - w, F - 6 * h), (-2, y + 9), (6 + w, y + 6), (x + 2, y + 2.4), (x - 5, y + 4)], 4.2), ARM, ARM2, (-1.1, -.9), 1.4)
# --- 6: Batterie, je Bild ein Balken mehr. Bilder 4 bis 7: entlädt sich
def batterie(c, k, u):
    voll = k >= 4; q = 1.1 if voll and k % 2 else 1; w = (1.6 if k % 2 else -1.6) if voll else 0
    if voll: [c.fuell(band([(cos(a) * 17, sin(a) * 19), (cos(a + .22) * 20, sin(a + .22) * 21), (cos(a + .02) * 21, sin(a + .02) * 23), (cos(a + .15) * 26, sin(a + .15) * 26)], [1.7, 1.7, 1.5, .1]), (TUERK, GELB)[i % 2]) for i, a in enumerate(np.linspace(0, tau, 7, False) + (k % 2) * .4)]
    B = lambda x0, y0, x1, y1, r: skia.Path().addRRect(skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(x0 * q + w, y0, x1 * q + w, y1), r, r))
    c.form(B(-4, -20, 4, -14, 1.5), 'b9bcc8', None, ink=1.6); c.form(B(-10.5, -16, 10.5, 18, 4), STEIN, STEIN2, (-2, -1.6), 1.9); c.rand(B(-7.6, 1, 7.6, 15.5, 2), .4); c.fuell(B(-7.6, 1, 7.6, 15.5, 2), '4a3226')
    for i in range(4 if voll else k): c.fuell(B(-6.4, 12 - 3.5 * i, 6.4, 14.4 - 3.5 * i, .8), TUERK if not voll or k % 2 else GELB)
    glotz(c, w, -8.5, 4 if voll else 3.2, 0 if voll else .25, 0 if voll else .1 + .1 * k); c.fuell(oval(w, -2.4, 3.6 if voll else 1.6, 1.7 if voll else .6), INK)
# --- 7: bemooste Faust stampft, oben sprießen Pilze
def moosfaust(c, k, u):
    c.c.translate(0, 2); c.c.scale(.86, .86)
    y = (-15, 4, 7, 6, 6, 6, 7, 9)[k]; z = 1 - weich((u - .72) / .28); q = 1.2 if k == 1 else 1; F = 20
    if k == 0: [c.fuell(band([(x, -24), (x, -12)], [.1, 1.3]), INK) for x in (-14, 14)]
    if z < .1: return
    if 0 < k < 5: [c.fuell(keil(a, 19 + 2 * k, 25 + k * .5, 1.5 * (1 - u), 1, .45, 0, F - 3), INK) for a in np.linspace(0, tau, 10, False)]; [c.form(kreis(s * (14 + 2.6 * k), F - 3 - i * 4, (3.6 - .5 * k) * (1 - .3 * i)), MOOS, None, ink=1) for s in (-1, 1) for i in (0, 1)]
    ps = [kreis((i - 1.5) * 6.4 * q * z, y + 5, 4.9 * z, 6.6 * z / q) for i in range(4)] + [oval(0, y - 1, 14.5 * q * z, 9.5 * z / q)]; c.form(eins(ps), STEIN, STEIN2, (-2, -2), 1.9 * z); [c.fuell(band([(x * z, y + 5), (x * z, y + 9)], [.6, .6]), INK) for x in (-6.4, 0, 6.4)]
    top = y - 5; c.form(eins([knubbel(x * z, top + abs(x) * .22, r * z, np.random.RandomState(i), 6, i) for i, (x, r) in enumerate(((-9, 6), (0, 7.4), (9, 6)))]), MOOS, MOOS2, (-1, -1.4), 1.5 * z)
    if k > 1: v = min(1, (k - 1) / 2.2) * z; [fliegenpilz(c, x, top - 2 + abs(x) * .25, g, v * (1 + .1 * sin(k * 2 + x))) for x, g in ((-9, .8), (9.5, .7), (0, 1.05))]
def moospelz(c, k, u): # Boden: Mooskranz mit kleinen Pilzen, die mitwippen
    c.c.translate(0, 1); c.c.scale(.95, .95)
    for i in range(12): a = tau * i / 12; c.form(knubbel(cos(a) * 18.5, sin(a) * 18.5, (4.6, 3.6)[i % 2], np.random.RandomState(i), 6, i), MOOS, MOOS2, (-.8, -1), 1.1)
    for i in range(4): a = tau * i / 4 + .55; fliegenpilz(c, cos(a) * 18, sin(a) * 18 + 1, .62, 1 + .18 * sin(tau * k / 8 + i * 1.6))
# --- 8: geborgte Flügel
def fluegel(c, k, u):
    f = sin(tau * k / 8)
    for s in (-1, 1):
        for i in range(5): # Federn, von unten nach oben
            a = (.75 - .42 * i) * (.55 + .45 * (f * .5 + .5)) - .55 * f + .05; l = 11.5 + 2.2 * i; t = np.linspace(0, 1, 14); x = s * (5 + np.cos(a) * l * t); y = 2 - .9 * i + np.sin(a) * l * t; c.form(band(np.stack([x, y], 1), 3.9 * np.sin(pi * np.clip(t * .75 + .22, 0, 1)) ** .7 + .2), BLAU if i % 2 == 0 else BLAU2, None, ink=1.3)
        c.form(oval(s * 6, 0, 5, 5.4), BLAU, BLAU2, (-1, -1), 1.3)
    c.form(band([(-6, 5), (-2, 7.4), (2, 7.4), (6, 5)], [1.8, 2.2, 2.2, 1.8]), GELB, None, ink=1.2); wd = 2 * f; c.form(band([(4, 6), (11, 9 + wd), (18, 8 - wd)], [2, 2.3, 1.4]), GELB, GOLD2, (-.4, -.8), 1.2) # Fliegerschal
# --- 9: Luftpost mit Pilzsiegel
def brief(c, k, u): # fliegt nach rechts
    w = 9 * sin(tau * k / 8); f = sin(tau * k / 4)
    for s in (1, -1): c.form(band([(-3, -5), (-8, -10 - 7 * f - 2 * s), (-16, -11 - 10 * f - 3 * s)], [3.6, 4, .4]), BLAU if s < 0 else BLAU2, None, ink=1.3)
    c.c.save(); c.c.rotate(w); c.form(pfad([(-15, -8), (15, -8), (15, 11), (-15, 11)]), W_, 'd8cdb4', (-1.6, -1.6), 1.8); c.rand(pfad([(-14.5, -7.5), (0, 3.5), (14.5, -7.5)], False), .65)
    [c.fuell(pfad([(x, 9), (x + 3, 9), (x + 2, 11), (x - 1, 11)]), (HUT, BLAU)[i % 2]) for i, x in enumerate(range(-13, 13, 5))]
    c.form(kreis(0, 3, 5.8), HUT, HUT2, (-1, -1), 1.3); [c.fuell(kreis(x, y, 1.15), W_) for x, y in ((-2.4, 1), (1.6, 0), (2.4, 4.4), (-1.2, 5.2))]; c.c.restore()
    [c.fuell(band([(-19 - (k + i) % 3, y), (-26, y)], [1, .1]), INK) for i, y in enumerate((-3, 4, 10))]
def zugestellt(c, k, u): # Umschlag springt auf, ein Pilz streckt die Zunge heraus
    z = 1 - weich((u - .78) / .22); v = ease(u * 2.2); y = 10
    if z < .1: return
    c.form(pfad([(-15 * z, y - 7), (0, y - 7 - 13 * v * z), (15 * z, y - 7)]), 'd8cdb4', None, ink=1.6)
    if k > 0:
        h = (0, 10, 19, 17, 18, 17, 18, 8)[k] * z; t = np.linspace(pi, tau, 22); b = 13 * z; Y = y + 1 - h; c.form(band([(0, y + 4), (0, Y)], [6 * z, 6 * z]), 'fff3dc', None, ink=1.4); c.form(pfad([(b * cos(a), Y + 11 * z * sin(a)) for a in t] + [(b * .6, Y + 2.6), (-b * .6, Y + 2.6)]), HUT, HUT2, (-1.6, -1.6), 1.6); [c.fuell(oval(x * z, Y - q * z, 2, 1.7), W_) for x, q in ((-7, 3.4), (0, 7.4), (7, 3))]; glotz(c, 0, Y + 4.6, 2.8 * z) if h > 12 else None
        if h > 12: c.form(pfad([(-1.6, Y + 8.4), (2.2, Y + 8.4), (2.4 + k % 2, Y + 13), (.4, Y + 14), (-1.4, Y + 13)]), 'ff7d96', None, ink=.9)
    c.form(pfad([(-15 * z, y - 7), (0, y + 3), (15 * z, y - 7), (15 * z, y + 11 * z), (-15 * z, y + 11 * z)]), W_, 'd8cdb4', (-1.5, -1.5), 1.7)
    if k in (1, 2, 3): [c.form(kreis(cos(a) * (15 + 3 * k), y - 12 + sin(a) * (9 + 2 * k), 2.4 - .4 * k), GRUEN, None, ink=.9) for a in (-2.8, -2.2, -.9, -.3)]
# --- 10: brennendes Bettlaken mit Schnurrbart
def laken(c, k, u):
    c.c.scale(.8, .8)
    c.form(zungen(k, 20, 50, 23, 5), ROT, None, ink=1.8); c.fuell(zungen(k, 16.5, 41, 22, 5, .15), GOLD); c.c.translate(0, 6); c.c.scale(.82, .82); y = -2 + 1.3 * sin(tau * k / 8); s = np.linspace(11, -11, 13)
    p = pfad([(-11, 15), (-11.5, y), (-9, y - 9), (-4, y - 13.5), (0, y - 14.5), (4, y - 13.5), (9, y - 9), (11.5, y), (11, 15)] + [(float(x), 15 + 3 * abs(sin(x * .75 + k * tau / 8))) for x in s]); c.form(p, ROSA, ROSA2, (-2, -1.4), 1.7); glotz(c, 0, y - 6, 3.9); bart(c, 0, y + 2.4, 10)
def abschied(c, k, u): # rußiges Laken schwebt davon und lüpft den Hut
    c.c.translate(0, 2); c.c.scale(.8, .8)
    z = 1 - .75 * weich((u - .7) / .3); y = 8 - 11 * ease(u * 1.2); w = 1.6 * sin(k * 1.4); q = z * (.7 if k == 0 else 1); s = np.linspace(1, -1, 13)
    if k < 3: c.form(stern(0, 6, 21 - 4 * k, 11 - 3 * k, 12, .2 + k * .3, None, .4), (W_, GOLD, GOLD2)[k], None, ink=1.7)
    c.form(pfad([(w + a * q, y + b * q) for a, b in [(-9.5, 11), (-10, 0), (-7.5, -8), (0, -12), (7.5, -8), (10, 0), (9.5, 11)] + [(9.5 * float(x), 11 + 3 * abs(sin(x * 7 + k))) for x in s]]), ROSA, ROSA2, (-1.7, -1.3), 1.7 * z)
    [c.fuell(oval(w + a * q, y + b * q, r * q, r * .75 * q), '5b4a55') for a, b, r in ((-5.5, 7, 2.3), (6, 4.5, 1.7), (1, 9, 1.4), (6, -5, 1.3))]; glotz(c, w, y - 4 * q, 3.3 * q, .1, -.4); bart(c, w, y + 3 * q, 8.6 * q)
    h = (0, 0, 3, 6, 7, 6, 4, 2)[k] * z; X = w + 3 * h / 7; c.form(arm([(w + 9 * q, y), (w + 14 * q, y - 4 - h * .6), (X + 7 * q, y - 11 * q - h)], 2.2 * z, .9), ROSA, None, ink=1.2); c.form(eins([oval(X, y - 11.5 * q - h, 8 * q, 1.9 * q), pfad([(X - 5 * q, y - 11 * q - h), (X - 4.6 * q, y - 19 * q - h), (X + 4.6 * q, y - 19 * q - h), (X + 5 * q, y - 11 * q - h)])]), '3a343c', None, ink=1.2); c.fuell(band([(X - 4.8 * q, y - 13.4 * q - h), (X + 4.8 * q, y - 13.4 * q - h)], [1, 1]), HUT)
# --- 11: Feuerkugel mit Schnurrbart, rollt nach rechts
def feuerball(c, k, u):
    ps, qs = [kreis(7, 0, 15.5)], [kreis(7, 0, 12.5)]
    for i, y in enumerate((-11, -4, 4, 11)): t = np.linspace(0, 1, 16); l = (22, 29, 27, 20)[i] * (.86 + .14 * sin(tau * (k / 8 + i * .31))); w = 2.6 * np.sin(t * 5 - tau * k / 8 + i) * t; ps.append(band(np.stack([7 - l * t, y * (1 - .25 * t) + w], 1), 5.4 * (1 - t) ** .8 + .1)); qs.append(band(np.stack([7 - l * .74 * t, y * .8 + w], 1), 3.4 * (1 - t) ** .8 + .1))
    c.form(eins(ps), ROT, None, ink=1.8); c.fuell(eins(qs), ORANGE); c.fuell(kreis(8, 0, 9.5), GOLD)
def zwirbel(c, k, u): # Treffer: Feuerstern mit demselben Bart
    q = min(1, .6 + u * 3) * (1 - .8 * weich((u - .65) / .35)); c.form(stern(0, 0, 23 * q, 12 * q, 12, u, None, .4), ROT, None, ink=1.8 * q) ; c.fuell(stern(0, 0, 17 * q, 9 * q, 12, u, None, .4), GOLD); glotz(c, 0, -4 * q, 4 * q, -.3); bart(c, 0, 4.5 * q, 13.5 * q); c.form(kreis(0, 2 * q, 2.6 * q), 'ff8a5c', None, ink=1)
# --- 12: Osterei trommelt und tanzt
def osterei(c, k, u):
    c.c.translate(0, 1); c.c.scale(.93, .93)
    w = sin(tau * k / 8); y = 5 - 3 * abs(sin(tau * k / 8)); F = y + 13
    ohren(c, w, y - 11, 13, w)
    for s in (-1, 1): h = max(0, s * w) * 6; c.fuell(band([(s * 4, F - 1), (s * (6 + h * .3), F + 5 - h)], [1.2, 1.2]), INK); c.form(oval(s * (8 + h * .3), F + 6 - h, 4, 2.3), GELB, None, ink=1.2)
    e = eiform(0, y, 11); c.form(e, 'fff6e0', 'dcc79a', (-1.8, -1.6), 1.8); z = pfad([(-14, y + 4)] + [(-12 + 4 * i, y + (2.5 if i % 2 else 6)) for i in range(7)] + [(14, y + 4), (14, y + 8)] + [(12 - 4 * i, y + (9.5 if i % 2 == 0 else 6)) for i in range(7)] + [(-14, y + 8)]); c.fuell(skia.Op(z, e, skia.kIntersect_PathOp), HUT); glotz(c, 0, y - 4, 3.2); c.form(pfad([(-2, y), (2.4, y), (.2, y + 3.4)]), GELB, None, ink=.9)
    for s in (-1, 1): Y = y - 2 - 5 * s * w; c.form(band([(s * 11, y), (s * 17, Y)], [1.1, 1.1]), BRAUNH, None, ink=1); c.form(kreis(s * 18, Y - 1, 2.8), HASE, None, ink=1.2)
def spiegelei(c, k, u): # aufgeschlagen: Spiegelei mit Hasenohren
    c.c.translate(0, 3); c.c.scale(.86, .86)
    q = min(1, .55 + u * 3); z = 1 - weich((u - .75) / .25); y = 4 + 3 * u
    if z < .1: return
    if k < 3: [c.fuell(keil(a, 20, 25, 1.5), INK) for a in np.linspace(0, tau, 9, False)]
    ohren(c, 0, y - 8, 21 * q * z, sin(k * 1.7), 3.6 * z); c.form(knubbel(0, y, 16 * q * z, np.random.RandomState(6), 6, .4), W_, 'd8cdb4', (-1.6, -1.8), 1.8 * z); c.form(kreis(0, y, 8.6 * q * z), GOLD, GOLD2, (-1.3, -1.3), 1.2); glotz(c, 0, y - 1.5, 2.7 * z, 0, 0); c.fuell(oval(0, y + 4.2, 1.7 * z, 1.4 * z), INK)

ZEILEN = [kegel, alleneune, xylofon, paket, schluepfer, birne, batterie, moosfaust, moospelz, fluegel, brief, zugestellt, laken, abschied, feuerball, zwirbel, osterei, spiegelei]

if __name__ == '__main__': schreibe(ZEILEN, 'gespann', sys.argv[1] if len(sys.argv) > 1 else '')
