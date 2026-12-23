"""Zeichnet alle Kampfeffekte: python3 tools/werkstatt/effekte.py [Vorschauordner]
Braucht skia-python, numpy, pillow. Schreibt stil/effekte/*.png und .tres, stil/effekte/zeichen.png (Sterne, Staub, Tinte für trick.gdshader)
und die Maße in stil/uebersicht.json. Maß: 56 Einheiten sind ein Skelett, y zeigt nach unten, die Mitte ist 0,0.
Stil wie von Hand: dicke Tusche, zwei Farbtöne, jedes Bild neu gezeichnet, erst das Einschlagbild, dann der Rauch."""
import json, math, os, sys
import numpy as np, skia
from PIL import Image
from math import pi, sin, cos, tau
Z = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../stil/')
PX = 3 # Bildpunkte je Einheit
SS = 2 # so viel feiner wird gezeichnet
INK = '1a1218'
# Tusche, dunkel, mittel, hell, Glut (kurz am Anfang)
TON = {'gruen': (INK, '86b02a', 'd6f03c', 'fffbe0', 'fff6a0'), 'staub': (INK, 'bcc983', 'eef5c8', 'ffffff', 'ffffff'), 'gegner': (INK, '8f8a92', 'dcd7d1', 'ffffff', 'ffffff'),
       'gold': (INK, 'e58a1c', 'ffc62e', 'fff3b8', 'ff7a2a'), 'tuerkis': (INK, '1f9fb8', '7fecf2', 'ffffff', 'ffe96a')}

STAUBTON = {TON['gruen']: TON['staub']}

def farbe(h, a=1.0):
    return skia.Color4f(int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)
def ease(t): t = min(1, max(0, t)); return 1 - (1 - t) ** 3
def weich(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)

class Blatt:
    def __init__(s, w, h, seed=0, px=PX, tusche=1.7):
        s.w, s.h, s.px, s.ink = w, h, px, tusche
        s.fl = skia.Surface(int(w * px * SS), int(h * px * SS)); s.c = s.fl.getCanvas(); s.c.clear(0)
        s.c.scale(px * SS, px * SS); s.c.translate(w / 2, h / 2); s.g = np.random.RandomState(seed)
    def fuell(s, p, h, a=1.0): s.c.drawPath(p, skia.Paint(Color4f=farbe(h, a), AntiAlias=True))
    def rand(s, p, w, h=INK):
        s.c.drawPath(p, skia.Paint(Color4f=farbe(h), AntiAlias=True, Style=skia.Paint.kStroke_Style, StrokeWidth=w * 2, StrokeJoin=skia.Paint.kRound_Join, StrokeCap=skia.Paint.kRound_Cap))
    def form(s, p, hell, dunkel=None, off=(-2, -2.4), ink=None):
        """Fläche mit Tuscherand und einem Schatten unten rechts"""
        s.rand(p, s.ink if ink is None else ink)
        s.fuell(p, dunkel or hell)
        if dunkel:
            q = skia.Path(p); q.offset(*off); s.fuell(skia.Op(p, q, skia.kIntersect_PathOp), hell)
    def bild(s):
        a = np.array(s.fl.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType)); im = Image.fromarray(a, 'RGBA')
        v = im.convert('RGBa').resize((int(s.w * s.px), int(s.h * s.px)), Image.BOX); return v.convert('RGBA')

def kreis(x, y, r, ry=None): p = skia.Path(); p.addOval(skia.Rect.MakeLTRB(x - r, y - (ry or r), x + r, y + (ry or r))); return p
def eins(ps):
    b = skia.OpBuilder(); [b.add(p, skia.kUnion_PathOp) for p in ps]; return b.resolve()
def knubbel(x, y, r, g, n=7, dreh=0.0):
    """Wolkenballen: runder Kern mit Beulen"""
    ps = [kreis(x, y, r * .8)]
    for i in range(n):
        a = dreh + tau * i / n + g.uniform(-.12, .12); q = r * g.uniform(.34, .46); ps.append(kreis(x + cos(a) * r * .66, y + sin(a) * r * .66, q))
    return eins(ps)
def stern(x, y, r, innen, n, dreh, g=None, bauch=.55, wild=.22):
    """Einschlagstern: lange und kurze Zacken, die Seiten nach innen gebogen"""
    p = skia.Path(); P = []
    for i in range(n):
        a = dreh + tau * i / n; l = r * ((1 if i % 2 == 0 else .74) + (g.uniform(-wild, wild * .4) if g is not None else 0)); b = a + pi / n
        P.append(((x + cos(a) * l, y + sin(a) * l), (x + cos(b) * innen, y + sin(b) * innen)))
    p.moveTo(*P[0][0])
    for i in range(n):
        (tx, ty), (ix, iy) = P[i]; nx, ny = P[(i + 1) % n][0]; k = bauch
        p.quadTo(ix + (tx - ix) * (1 - k) * .35 , iy + (ty - iy) * (1 - k) * .35, ix, iy); p.quadTo(ix + (nx - ix) * (1 - k) * .35, iy + (ny - iy) * (1 - k) * .35, nx, ny)
    p.close(); return p
def keil(a, r0, r1, w, qx=1.0, qy=1.0, x=0, y=0):
    """Strich, der in der Mitte am dicksten ist und spitz ausläuft"""
    c, s = cos(a), sin(a); m = r0 + (r1 - r0) * .35; p = skia.Path(); f = lambda r, o: ((c * r - s * o) * qx + x, (s * r + c * o) * qy + y)
    p.moveTo(*f(r0, 0)); p.quadTo(*f(m, w), *f(r1, 0)); p.quadTo(*f(m, -w), *f(r0, 0)); p.close(); return p
def band(pts, breiten):
    """Pinselstrich mit wechselnder Dicke"""
    pts = np.array(pts, float); d = np.gradient(pts, axis=0); n = np.stack([-d[:, 1], d[:, 0]], 1) / (np.hypot(d[:, 0], d[:, 1])[:, None] + 1e-6); b = np.array(breiten)[:, None]
    o = np.concatenate([pts + n * b, (pts - n * b)[::-1]]); p = skia.Path(); p.moveTo(*map(float, o[0])); [p.lineTo(float(x), float(y)) for x, y in o[1:]]; p.close(); return p
def kringel(x, y, r, a0, bogen, dick):
    """Schnörkel im Rauch: dreht sich nach innen ein"""
    t = np.linspace(0, 1, 26); q = r * (1 - .72 * t); a = a0 + bogen * t; return band(np.stack([x + np.cos(a) * q, y + np.sin(a) * q], 1), dick * np.sin(pi * (t * .9 + .08)) + .05)
def tropfen(x, y, a, r, l):
    """Tropfen, der in Richtung a fliegt"""
    c, s = cos(a), sin(a); f = lambda u, v: (x + c * u - s * v, y + s * u + c * v); p = skia.Path(); p.moveTo(*f(-l, 0))
    p.cubicTo(*f(-l * .4, r * .25), *f(-r * .9, r), *f(0, r)); p.cubicTo(*f(r * 1.25, r), *f(r * 1.25, -r), *f(0, -r)); p.cubicTo(*f(-r * .9, -r), *f(-l * .4, -r * .25), *f(-l, 0)); p.close(); return p

def ballen(c, x, y, r, T, i, glut=0.0):
    """Ein Rauchballen mit Schatten, Glanz und Kringel"""
    if r < 1: return
    g = np.random.RandomState(100 + i); p = knubbel(x, y, r, g, 6 + i % 3, i * 1.3)
    c.form(p, T[2] if glut <= 0 else T[4], T[1] if glut <= 0 else T[2], (-r * .16, -r * .2))
    if r > 5:
        c.fuell(kringel(x + r * .06, y + r * .04, r * .52, (.4 if i % 2 else 2.4), (3.9 if i % 2 else -3.9), max(.55, r * .055)), INK)
        c.fuell(kreis(x - r * .42, y - r * .46, r * .13, r * .09), T[3])

# ---------------------------------------------------------------- Bilderfolgen, u läuft von 0 bis 1

def explosion(c, k, n, T):
    g = np.random.RandomState(7)
    if k == 0: c.form(stern(0, 0, 46, 15, 14, .2, g), T[3], None, ink=2.2); c.form(stern(0, 0, 25, 9, 12, .5, g), T[4], None, ink=.1); return
    if k == 1: # Umkehrbild: schwarzer Stern mit heller Mitte
        c.fuell(stern(0, 0, 53, 21, 16, .05, g), INK); c.form(stern(0, 0, 36, 13, 14, .3, g), T[3], None, ink=.1); [c.fuell(keil(tau * i / 9 + .2, 42, 60, 1.6), INK) for i in range(9)]; return
    v = (k - 2) / (n - 3); auf = ease(v * 1.35 + .1); w = 1 - weich((v - .42) / .58)
    for i in range(10): # Splitter fliegen voraus
        a = tau * i / 10 + .35; r = 24 + 38 * ease(v * 1.35 + .2)
        if v < .62: c.fuell(keil(a, r - 9 * (1 - v), r + 5 * (1 - v), 1.5 * (1 - v)), INK)
    B = []
    for i in range(9):
        a = tau * i / 9 + (.1, .3, -.12, .06, .22, -.2, .1, -.05, .16)[i]; r = (4 + 31 * auf) * (.95, .74, 1.08, .86, 1, .72, 1.05, .8, .98)[i]
        B.append((r * cos(a), r * .82 * sin(a) - 13 * v * v, (15, 11, 13.5, 16, 10.5, 14, 12, 15.5, 11.5)[i] * w * (.8 + .3 * min(1, v * 4)), i))
    B.sort(key=lambda b: b[1])
    if v < .5: # solange der Ballen zusammenhält: ein gemeinsamer Umriss
        c.rand(eins([knubbel(x, y, r, np.random.RandomState(100 + i), 6 + i % 3, i * 1.3) for x, y, r, i in B]), c.ink * 1.35)
    for x, y, r, i in B: ballen(c, x, y, r, T, i, 1 - v * 5)
    if v < .42: ballen(c, 3, 1 - 6 * v, 20 * (1 - v * 1.3), T, 11, 1 - v * 4)
    if v < .22: s = stern(0, 0, 21 * (1 - v * 3), 9 * (1 - v * 3), 10, .3 + v * 3, g); c.form(s, T[3], None, ink=1.1)

def staubring(c, k, n, T, W, H, hoch):
    u = k / n; e = ease(u * 1.15 + .08); m = 16; T = STAUBTON.get(T, T)
    if k < 3: [c.fuell(keil(tau * i / 14 + .1, .42 * W * e, .42 * W * e + 26, 2.1, 1, H / W), INK) for i in range(14)]
    if u < .6 and hoch: p = kreis(0, 0, W * .97 * e, H * .97 * e); c.rand(p, 1.3 * (1 - u))
    B = []
    for i in range(m):
        a = tau * i / m + .1 * (i % 2); y = H * e * sin(a) * (.86 if i % 2 else 1)
        B.append((W * e * cos(a) * (.88 if i % 2 else 1.02) * (1 + .05 * sin(i * 2.4)), y - (4 + hoch * 9) * u * (1 if i % 2 else .6), (6.4 if i % 2 else 8.2) * (1 - weich((u - .25) / .75)) * (1 + hoch * .25), i))
    for x, y, r, i in sorted(B, key=lambda b: b[1]): ballen(c, x, y, r, T, i)
    if u > .2: # was übrig bleibt, kullert als Tröpfchen weiter
        for i in range(8): a = tau * i / 8 + .3; q = 1.7 * (1 - u); c.form(kreis(W * 1.04 * e * cos(a), H * 1.04 * e * sin(a) - 9 * sin(pi * u), q), T[2], None, ink=.9 * (1 - u * .4))

def treffer(c, k, n, T):
    g = np.random.RandomState(3)
    if k == 0: c.fuell(stern(0, 0, 21, 8, 10, .3, g), INK); c.fuell(stern(0, 0, 13, 5, 10, .3, g), T[3]); return
    u = (k - 1) / (n - 2); r = 25 * (1 + .12 * ease(u)); loch = max(0, (u - .25) / .75)
    if u < .75: [c.fuell(keil(tau * i / 7 + .5, r * (.8 + .5 * u), r * (1.02 + .55 * ease(u)), 1.7 * (1 - u)), INK) for i in range(7)]
    if u < .7:
        s = stern(0, 0, r, r * .42, 12, .15 + u * .3, g)
        if loch: s = skia.Op(s, stern(0, 0, r * 1.15 * loch ** .6, r * .5 * loch ** .6, 12, .15 + u * .3, g), skia.kDifference_PathOp)
        c.form(s, T[3] if u < .3 else T[2], None, ink=1.6 * (1 - u * .5))
        if u < .25: c.fuell(stern(0, 0, r * .55, r * .26, 12, .4, g), T[2])
    for i in range(5): # kleine Brocken
        a = tau * i / 5 + 1; q = 2.6 * (1 - u) ** .7; c.form(kreis(cos(a) * r * (.7 + .5 * ease(u)), sin(a) * r * (.7 + .5 * ease(u)) + 6 * u * u, q), T[2], None, ink=1.1 * (1 - u * .5)) if u > .3 and q > .5 else None

def blitz(c, k, n, T):
    g = np.random.RandomState(20 + k // 2); u = k / (n - 1); z = 1 - weich((u - .45) / .55)
    for i in range(6): # zuckende Arme
        a = tau * i / 6 + g.uniform(-.25, .25); P = [(0, 0)]
        for j in range(1, 5): q = j * 6.4 * (1 + .15 * u); o = (3.4 if j % 2 else -3.4) * (j < 4); P.append((cos(a) * q - sin(a) * o, sin(a) * q + cos(a) * o))
        b = [2.6 * z, 2.1 * z, 1.7 * z, 1.1 * z, .05]
        if u > .6: P, b = P[2:], b[2:]
        p = band(P, b); c.rand(p, 1.5 * z + .1); c.fuell(p, T[2] if i % 2 else T[4])
    if u < .6: c.form(stern(0, 0, 13 * z, 6 * z, 8, k * .9, g), T[3], None, ink=1.5)

def auftritt(c, k, n, T):
    u = k / (n - 1); F = 44; e = ease(u * 2)
    if u < .8: c.form(kreis(0, F, 19 * e * (1 - max(0, u - .5) * 2.6), 6.5 * e * (1 - max(0, u - .5) * 2.6)), INK, None, ink=.8) # Loch im Boden
    h = sin(pi * min(1, .1 + u * 1.2)) if u < .74 else 0
    if h > .06: # Tinte schießt als eine Zunge hoch, die Spitzen kippen nach außen
        t = np.linspace(0, 1, 24); ps = [kreis(0, F, 13 * min(1, h * 1.6), 4.4)]; q = min(1, u * 1.9)
        for x, l, b in ((-1.1, 27, 4.6), (-.5, 46, 5.2), (.12, 60, 6), (.65, 40, 4.8), (1.15, 23, 4.2)):
            ps.append(band(np.stack([x * 8 + x * 15 * q * t ** 1.8 + 1.4 * np.sin(t * 7 - u * 16) * t, F - l * h * t + abs(x) * 13 * q * t ** 3], 1), b * (1 - t) ** .6 + .5 * t))
            if u > .2: c.form(tropfen(x * 24 * q + x * 4, F - l * h - 6 - 9 * u + 22 * u * u * abs(x), -pi / 2 + x * .7 + x * u, 2.7 * (1 - u), 7 * (1 - u)), T[2], None, ink=1.2)
        c.form(eins(ps), T[2], T[1], (-2.4, -1))
    if u > .1:
        T = STAUBTON.get(T, T)
        for i in range(8): a = tau * i / 8 + .2; q = 8 * (1 - u) * (1.1 if i % 2 else .8); ballen(c, (15 + 15 * ease(u)) * cos(a), F + (6 + 5 * u) * sin(a) - 5 * u, q, T, i)

def kraft(c, k, n, T):
    u = k / (n - 1); g = np.random.RandomState(5); z = 1 - weich((u - .5) / .5)
    for i in range(10): # Strahlen wie um einen Schatz
        a = tau * i / 10 + u * .5; r0 = 12 + 13 * ease(u); p = keil(a, r0, r0 + (22 if i % 2 else 15) * z, 3.4 * z); c.rand(p, 1.3 * z + .05); c.fuell(p, T[3] if i % 2 else T[2])
    if u < .3: c.form(stern(0, 0, 25 * (1 - u * 2), 11 * (1 - u * 2), 12, u * 2, g), T[3], None)
    for i in range(6):
        a = tau * i / 6 + .5 + u; r = 10 + 23 * ease(u * 1.1); q = 7.2 * sin(pi * min(1, u * .92 + .12)) * (1 if i % 2 else .7)
        if q > .8: c.form(stern(r * cos(a), r * sin(a) - 5 * u, q, q * .3, 4 if i % 2 else 5, u * 3 + i, None, .3), T[2] if i % 2 else T[3], None, ink=1.3)

# name: (Zeichner, Breite, Höhe, Bilder, je Sekunde, Farben)
FX = {'explosion': (explosion, 156, 140, 15, 24, ('gruen', 'gold', 'gegner')), 'auftritt': (auftritt, 88, 128, 13, 24, ('gruen', 'gegner')),
      'bodenring': (lambda c, k, n, T: staubring(c, k, n, T, 58, 21, 0), 144, 72, 13, 24, ('gruen', 'gegner')), 'welle': (lambda c, k, n, T: staubring(c, k, n, T, 58, 34, 1), 144, 104, 13, 24, ('gruen', 'gegner')),
      'treffer': (treffer, 92, 92, 8, 24, ('gruen', 'gegner')), 'blitztreffer': (blitz, 64, 64, 8, 24, ('tuerkis',)), 'kraft': (kraft, 112, 112, 15, 24, ('gold',))}

# ---------------------------------------------------------------- Zeichen für trick.gdshader: Rot = Tusche oder Farbe, Grün = Schatten, Blau = Glanz
G = ('000000', 'ff0000', 'ffff00', 'ffffff', 'ffff00')
ZN, ZG = 8, 48 # Bilder je Form, Größe einer Zelle in Einheiten
def z_stern(c, k, u):
    g = np.random.RandomState(9); r = (15, 22, 22.5, 21, 21, 20, 19, 18)[k]; s = stern(0, 0, r, r * (.42 if k < 5 else .5), 10, .2 + .05 * k, g)
    if k == 0: c.fuell(s, INK0); c.fuell(stern(0, 0, 9, 4, 10, .2, g), G[3]); return
    if k > 2: q = (0, 0, 0, .5, .82, .98, 1.08, 1.16)[k]; s = skia.Op(s, stern(0, 0, r * q, r * q * .52, 10, .2 + .05 * k, g), skia.kDifference_PathOp)
    c.form(s, G[3] if k < 2 else G[2], None, ink=1.5 - .1 * k)
def z_wolke(c, k, u):
    B = [(0, 2, 11 * (1 - u * 1.25), 5)]; e = ease(u * 1.3 + .1)
    for i in range(5): a = tau * i / 5 + .5; B.append(((5 + 10 * e) * cos(a), (4 + 8 * e) * sin(a) - 4 * u, (8.2 if i % 2 else 6.8) * (1 - u ** 2.2) * (.8 + .2 * e), i))
    for x, y, r, i in sorted(B, key=lambda b: b[1]): ballen(c, x, y, r, G, i)
def z_striche(c, k, u):
    for i in range(9): a = tau * i / 9 + (.1 if i % 2 else 0); r0 = 8 + 11 * ease(u); c.fuell(keil(a, r0, r0 + (9 if i % 2 else 6.5) * (1 - u * .75), 1.5 * (1 - u * .7)), INK0)
def z_klecks(c, k, u):
    g = np.random.RandomState(4); e = ease(k / 2.2 + .25); ps = [kreis(0, 0, 11.5 * e)]
    for i in range(9): # Finger mit Tropfen am Ende
        a = tau * i / 9 + g.uniform(-.2, .2); l = g.uniform(13, 20) * e; ps += [band([(0, 0), (cos(a) * l * .5, sin(a) * l * .5), (cos(a) * l, sin(a) * l)], [4.2, 2.4, 1.2]), kreis(cos(a) * l, sin(a) * l, g.uniform(1.5, 2.8) * e)]
    [ps.append(kreis(cos(a) * 21.5 * e, sin(a) * 21.5 * e, .9 * e)) for a in (.5, 2.2, 3.9, 5.4)]; c.fuell(eins(ps), G[2])
    q = eins(ps); q.offset(1.2, 1.4); c.fuell(skia.Op(eins(ps), q, skia.kDifference_PathOp), G[3]) if k < 3 else None
def z_glanz(c, k, u):
    s = sin(pi * (k + .7) / ZN); c.form(stern(0, 0, 20 * s, 3.4 * s, 4, u * .7, None, .2), G[3], None, ink=1.4 * s + .1); [c.fuell(kreis(cos(a) * 13 * s, sin(a) * 13 * s, 1.1 * s), INK0) for a in (.9, 2.4, 4.1, 5.6)]
def z_schein(c, k, u):
    y = sin(tau * k / ZN) * .8; p = skia.Op(kreis(0, y, 17, 6.5), kreis(0, y, 12.6, 3.6), skia.kDifference_PathOp); c.form(p, G[3], G[2], (-.8, -1))
def z_pruegel(c, k, u):
    g = np.random.RandomState(50 + k); B = [(0, 0, 13, 9)]
    for i in range(9): a = tau * i / 9 + k * .7; B.append((12.2 * cos(a), 9.8 * sin(a), g.uniform(5.4, 7.8), i))
    c.rand(eins([kreis(x, y, r) for x, y, r, i in B]), 1.8)
    for x, y, r, i in sorted(B, key=lambda b: b[1]): ballen(c, x, y, r, G, i)
    for i in range(3): a = tau * i / 3 + k * 2.1; c.form(stern(17 * cos(a), 14 * sin(a), 4.2, 1.7, 5, k, None, .3), G[3], None, ink=1)
def z_spritz(c, k, u): # Tinte spritzt als Krone hoch, Fuß unten
    F = 17; h = .82 * sin(pi * min(1, (k + .8) / 6.5)); e = ease(u * 1.4 + .15)
    if h > .05:
        ps = [kreis(0, F, 10 * e, 3.2 * e)]
        for i, x in enumerate((-1, -.55, 0, .5, 1)): l = (17, 25, 30, 24, 18)[i] * h; t = np.linspace(0, 1, 12); ps.append(band(np.stack([x * 7 + x * 9 * t ** 1.6, F - l * t + 6 * abs(x) * t ** 3], 1), 3.2 * (1 - t) ** .8 + .25))
        c.form(eins(ps), G[2], None, ink=1.4)
    for i in range(6): a = -pi / 2 + (i - 2.5) * .42; r = 10 + 15 * e; y = min(20, F + sin(a) * r + 20 * u * u); b = max(0, 2.6 * (1 - u * .75)); c.form(tropfen(cos(a) * r * .9, y, a + u * (1.2 if i > 2 else -1.2), b, b * 2.6 * (1 - u)), G[2], None, ink=1.1)
def z_kringel(c, k, u): # Rauchfahne, steigt und dreht sich ein
    t = np.linspace(0, 1, 40); x = np.sin(t * 5.2 + 1.2 * u) * (2 + 6 * t); y = 19 - 34 * t * ease(u * 1.6 + .25); b = (3.8 - 2.4 * t) * (1 - weich((u - .35 - .3 * (1 - t)) / .35)) if u > .1 else 3.8 - 2.4 * t; b = np.clip(b, 0, 9)
    m = b > .25
    if m.sum() > 3: p = band(np.stack([x, y], 1)[m], b[m]); c.rand(p, 1.2); c.fuell(p, G[2]); r = 5.2 * (1 - u * .6); c.form(kreis(float(x[-1]), float(y[-1]), r), G[2], None, ink=1.3) if u < .75 else None; c.fuell(kringel(float(x[-1]), float(y[-1]), r * .75, 1, 5, .7), INK0) if u < .7 else None
def z_ring(c, k, u): # Druckwelle: zwei Pinselbögen
    r = 6 + 16 * ease(u * 1.2 + .1); t = np.linspace(0, 1, 30)
    for i in range(3): a = tau * i / 3 + t * 1.75 + u; c.fuell(band(np.stack([np.cos(a) * r, np.sin(a) * r], 1), 1.7 * (1 - u * .8) * np.sin(pi * t) + .05), INK0)
def z_einschlag(c, k, u): # ganz große Momente
    g = np.random.RandomState(60 + k)
    if k == 0: c.fuell(stern(0, 0, 22, 8, 18, .1, g, .4), INK0); c.fuell(stern(0, 0, 14, 5.5, 16, .2, g, .4), G[3]); return
    e = ease(u * 1.2)
    for i in range(20): a = tau * i / 20 + g.uniform(-.1, .1); r0 = 7 + 13 * e * g.uniform(.9, 1.1); c.fuell(keil(a, r0, min(23.4, r0 + g.uniform(9, 15)), (1.5 if i % 2 else .9) * (1 - u * .8)), INK0)
    if k < 3: c.form(stern(0, 0, 13 - 2 * k, 5, 14, .3 * k, g, .4), G[3], None, ink=.7)
def z_puff(c, k, u): # einzelnes Wölkchen, rollt sich weg
    ballen(c, 0, 4 - 9 * u, (9, 14, 15.5, 15, 13, 10.5, 7, 3.5)[k], G, 2 + k // 3)
    if k > 2: ballen(c, 13 * u, 6 - 12 * u, 5.5 * (1 - u) + 1, G, 4); ballen(c, -14 * u, 3 - 8 * u, 4.5 * (1 - u) + 1, G, 5)
INK0 = '000000'
ZEICHEN = [z_stern, z_wolke, z_striche, z_klecks, z_glanz, z_schein, z_pruegel, z_spritz, z_kringel, z_ring, z_einschlag, z_puff]

# ---------------------------------------------------------------- Packen

def packe(name, B, fps):
    bb = [b.getbbox() or (0, 0, 1, 1) for b in B]; fl = sum((q[2] - q[0] + 4) * (q[3] - q[1] + 4) for q in bb); W = max(int((fl * 1.15) ** .5), max(q[2] - q[0] for q in bb) + 4)
    pos = {}; x = y = h = 0
    for i in sorted(range(len(B)), key=lambda i: bb[i][1] - bb[i][3]):
        w_, h_ = bb[i][2] - bb[i][0] + 4, bb[i][3] - bb[i][1] + 4
        if x + w_ > W: x = 0; y += h; h = 0
        pos[i] = (x + 2, y + 2); x += w_; h = max(h, h_)
    W += -W % 4; H = y + h; H += -H % 4; o = Image.new('RGBA', (W, H)); [o.paste(b.crop(bb[i]), pos[i]) for i, b in enumerate(B)]
    o.save(Z + 'effekte/%s.png' % name, optimize=True); w, hh = B[0].size
    s = '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="%s.png" id="1"]\n' % name
    for i, q in enumerate(bb): bw, bh = q[2] - q[0], q[3] - q[1]; s += '\n[sub_resource type="AtlasTexture" id="b%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, %d, %d, %d)\nmargin = Rect2(%d, %d, %d, %d)\n' % (i, *pos[i], bw, bh, q[0], q[1], w - bw, hh - bh)
    s += '\n[resource]\nanimations = [{\n"frames": [' + ', '.join('{\n"duration": 1.0,\n"texture": SubResource("b%d")\n}' % i for i in range(len(B))) + '],\n"loop": false,\n"name": &"spielen",\n"speed": %.1f\n}]\n' % fps
    open(Z + 'effekte/%s.tres' % name, 'w').write(s); return {'bild': [w, hh], 'fuss': [w // 2, hh // 2], 'faktor': round(2 / PX, 4), 'speicher_kb': W * H // 1024}

if __name__ == '__main__':
    vor = sys.argv[1] if len(sys.argv) > 1 else None; U = json.load(open(Z + 'uebersicht.json'))
    if vor: os.makedirs(vor, exist_ok=True)
    for name, (f, w, h, n, fps, toene) in FX.items():
        for t in toene:
            B = []
            for k in range(n): c = Blatt(w, h); f(c, k, n, TON[t]); B.append(c.bild())
            for b in B: bx = b.getbbox(); assert bx is None or min(bx[0], bx[1], b.width - bx[2], b.height - bx[3]) >= 0
            ran = [k for k, b in enumerate(B) if np.array(b)[[0, -1]][..., 3].any() or np.array(b)[:, [0, -1]][..., 3].any()]
            if ran: print('abgeschnitten:', name, t, ran)
            U['effekte/%s-%s' % (name, t)] = packe('%s-%s' % (name, t), B, fps)
            if vor and t == toene[-1 if name == 'treffer' else 0 if name != 'explosion' else 1]:
                o = Image.new('RGB', (w * PX * 8, h * PX * -(-n // 8)), (126, 138, 96)); [o.paste(b, (k % 8 * w * PX, k // 8 * h * PX), b) for k, b in enumerate(B)]; o.save('%s/%s.png' % (vor, name))
    q = ZG * 4; A = Image.new('RGBA', (q * ZN, q * len(ZEICHEN)))
    for j, f in enumerate(ZEICHEN):
        for k in range(ZN):
            c = Blatt(ZG, ZG, px=4, tusche=1.5); f(c, k, k / (ZN - 1)); b = c.bild(); A.paste(b, (k * q, j * q))
            d = np.array(b)[..., 3]
            if d[[0, -1]].any() or d[:, [0, -1]].any(): print('abgeschnitten:', f.__name__, k)
    A.save(Z + 'effekte/zeichen.png', optimize=True)
    if vor: o = Image.new('RGB', A.size, (126, 138, 96)); o.paste(A, (0, 0), A); o.save(vor + '/zeichen.png')
    json.dump(U, open(Z + 'uebersicht.json', 'w'), indent=1, ensure_ascii=False)
