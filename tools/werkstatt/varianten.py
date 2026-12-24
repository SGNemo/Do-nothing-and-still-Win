"""Zeichnet, was die Truppenvarianten im Kampf werfen und auslösen: python3 tools/werkstatt/varianten.py [Vorschauordner]
Schreibt stil/effekte/varianten.png, aufgebaut wie geschmack.png: je Zeile ein Zeichen mit acht Bildern, Reihenfolge wie das enum in scripts/variantenbild.gd."""
import sys
from geschmack import *
KNO, KNO2 = 'fff0b4', 'd9b45c'
SEE, SEE2 = 'c8ecff', '6fb4e8'
SLI, SLI2, SLIH = 'cdee2e', '7fa016', 'f2ffb0'
TIN, TIN2, TINH = '5a3fb8', '33207a', '9a86ff'
ROS, ROS2 = 'ffbfe0', 'e07ab0'

def ring(c, r, d, h, qy=1.0):
    if d > .2: c.fuell(skia.Op(kreis(0, 0, r + 1.4, (r + 1.4) * qy), kreis(0, 0, max(.1, r - d - 1.4), max(.1, r - d - 1.4) * qy), skia.kDifference_PathOp), INK); c.fuell(skia.Op(kreis(0, 0, r, r * qy), kreis(0, 0, max(.1, r - d), max(.1, r - d) * qy), skia.kDifference_PathOp), h)

def bumerang(c, k, u): # Knochen, wirbelt
    c.c.save(); c.c.rotate(45 * k); p = [band([(-13, 0), (13, 0)], [3.6, 3.6])]
    for s in (-1, 1): p += [kreis(s * 15, -4.2, 4.9), kreis(s * 15, 4.2, 4.9)]
    c.form(eins(p), KNO, KNO2, (-1.4, -1.6), 2.2); c.c.restore()
    for s in (0, pi): P = [(cos(s + tau * k / 8 - .3 - .16 * i) * 22, sin(s + tau * k / 8 - .3 - .16 * i) * 22) for i in range(7)]; c.fuell(band(P, [1.4 - .2 * i for i in range(7)]), INK)
def seele(c, k, u): # Seele mit Schweif, fliegt nach rechts und lacht
    w = 2.2 * sin(tau * k / 8); P = np.stack([np.linspace(-22, 6, 30), np.sin(np.linspace(-3.6, 0, 30) + tau * k / 8) * np.linspace(5, 0, 30)], 1)
    c.form(eins([band(P, np.linspace(.4, 9.5, 30)), kreis(8, 0, 11)]), SEE, SEE2, (-1.4, -2), 2)
    for s in (-1, 1): c.fuell(oval(9.5 + s * 4, -2.4, 1.9, 3), INK); c.fuell(kreis(10.3 + s * 4, -3.6, .8), W_)
    c.fuell(pfad([(5.5, 3), (13.5, 3), (12, 7.4), (9.4, 8.4), (7, 7.2)]), INK); c.fuell(oval(9.6, 6.8, 2, 1.1), ROT)
def ball(c, k, u): # Flummischleim im Flug: Kugel mit breitem Grinsen, dehnt sich
    q = 1 + .16 * sin(tau * k / 8); c.form(oval(0, 0, 15 * q, 15 / q), SLI, SLI2, (-2, -2.4), 2.1); c.fuell(oval(-6 * q, -7 / q, 3, 2), SLIH)
    for s in (-1, 1): c.fuell(oval(s * 5, -2, 2.2, 3.6), INK); c.fuell(kreis(s * 5 + .8, -3.4, .9), W_)
    c.fuell(pfad([(-7, 4), (7, 4), (4.4, 9.4), (0, 10.6), (-4.4, 9.4)]), INK); c.fuell(oval(0, 8.7, 3, 1.5), ROT)
def klecks(c, k, u): # Tinte im Flug
    g = np.random.RandomState(3); c.c.save(); c.c.rotate(45 * k); c.form(knubbel(0, 0, 12.5, g, 8, .3), TIN, TIN2, (-1.6, -2), 2)
    for i in range(4): a = tau * i / 4 + .5; c.form(kreis(cos(a) * 18.5, sin(a) * 18.5, 2.7 if i % 2 else 1.8), TIN, None, ink=1.2)
    c.fuell(oval(-4, -5, 2.6, 1.6), TINH); c.c.restore()
def tinte(c, k, u): # Boden: Tintenpfütze, wabert
    z = tau * k / 8; P = [(cos(a) * (19.5 + 2.2 * sin(3 * a + z) + 1.6 * sin(5 * a - z)), sin(a) * (19.5 + 2.2 * sin(3 * a + z) + 1.6 * sin(5 * a - z))) for a in np.linspace(0, tau, 60, endpoint=False)]
    c.form(pfad(P), TIN2, None, ink=1.8); c.fuell(oval(-1, -1.5, 14.5, 13), TIN); c.fuell(band([(cos(a) * 11, sin(a) * 10 - 1) for a in np.linspace(3.5, 4.9, 14)], [.4] + [1.6] * 12 + [.4]), TINH)
    for x, y, i in ((7, 6, 0), (-8, 7, 3), (9, -7, 5)): r = 2.6 * abs(sin(pi * ((k + i) % 8) / 8)); r > .5 and c.form(kreis(x, y, r), TINH, None, ink=.9)
def strudel(c, k, u): # Boden: Sog, die Arme ziehen sich nach innen
    z = rauf(u); g = 1 - .45 * ease(u)
    for i in range(6):
        t = np.linspace(0, 1, 30); a = tau * i / 6 + 2.4 * t + 3.2 * u; r = (22 - 19 * t) * g; P = np.stack([np.cos(a) * r, np.sin(a) * r], 1); b = 2.7 * z * np.sin(pi * np.clip(t * .9 + .05, 0, 1)) + .05
        if z > .06: p = band(P, b); c.rand(p, 1.3 * z); c.fuell(p, 'ff9ad2' if i % 2 else SLI)
def buh(c, k, u): # Schreck: das Gespenst reißt den Mund auf, Strahlen nach allen Seiten
    e = ease(u * 2.4 + .3); z = 1 - weich((u - .62) / .38); q = e * z
    if q < .08: return
    for i in range(12): a = tau * i / 12 + .13; r = 19 + 4 * (i % 2); c.fuell(band([(cos(a) * r * .8 * q, sin(a) * r * .8 * q), (cos(a) * r * q, sin(a) * r * q)], [1.9 * q, .3]), INK)
    p = [oval(0, -1 * q, 13.5 * q, 14 * q), pfad([(-13.5 * q, 0), (13.5 * q, 0), (12 * q, 14 * q), (-12 * q, 14 * q)])] + [kreis((-8 + 8 * i) * q, 14 * q, 3.7 * q) for i in range(3)]
    c.form(eins(p), ROS, ROS2, (-1.6 * q, -1.4 * q), 2)
    for s in (-1, 1): c.form(oval(s * 5.2 * q, -5.5 * q, 3.6 * q, 4.8 * q), W_, None, ink=1.1); c.fuell(kreis(s * 5.2 * q, -5 * q, 1.4 * q), INK)
    c.fuell(oval(0, 6 * q, 5.4 * q, 6.6 * q), INK); c.fuell(oval(0, 9.6 * q, 3.4 * q, 2.2 * q), ROT)
def lohe(c, k, u): # lange Flamme nach rechts, wird im Spiel auf ihre Länge gezogen
    z = rauf(u); l = 40 * ease(u * 3 + .25); w = tau * k / 4
    if z < .06: return
    for f, b, lang in ((ROT, 10.5, 1), (ORANGE, 7.2, .82), (GELB, 3.8, .6)):
        t = np.linspace(0, 1, 40); P = np.stack([-20 + l * t * lang, np.sin(t * 9 - w) * 2.4 * t], 1); p = band(P, z * b * (np.sin(pi * t ** .62) * .85 + .1) * (1 + .13 * np.sin(t * 22 - 2 * w))); f == ROT and c.rand(p, 1.8); c.fuell(p, f)
def plumps(c, k, u): # Platsch in die Suppe
    z = rauf(u); e = ease(u * 2 + .2)
    if z < .06: return
    for i in range(9):
        a = -pi / 2 + (i - 4) * .3; r = 8 + 14 * e * (1 - .08 * abs(i - 4)); x, y = cos(a) * r, 10 + sin(a) * r + 12 * u * u; q = (4.6 if i % 2 else 3.2) * z; c.form(tropfen(x, y, a, q * .8, q * 2.4), SLI if i % 2 else SLIH, None, ink=1.4)
    c.form(oval(0, 13, 18 * e * z, 4.6 * z), SLI, SLI2, (0, -1.4), 1.6)
def knall(c, k, u): # runder Trickfilmknall: Wolke mit hellem Kern, reißt zu Ringeln auf
    g = np.random.RandomState(8); e = ease(u * 2.6 + .3); z = 1 - weich((u - .5) / .5)
    if k < 2: c.form(stern(0, 0, 23 * e, 13 * e, 10, .2, g), GELB, None, ink=2); c.fuell(kreis(0, 0, 9 * e), W_); return
    for i in range(8):
        a = tau * i / 8 + .2; r = 6 + 11 * e + 2 * u; q = 7 * z
        if q > .7: c.form(kreis(cos(a) * r, sin(a) * r, q), W_, 'e6dcc8', (-1.2 * z, -1.4 * z), 1.7)
    if k < 5: q = 1 - weich((u - .2) / .5); c.form(knubbel(0, 0, 13 * q + .3, g, 8, .25), GELB, ORANGE, (-1.4, -1.6), 1.6)
def takt(c, k, u): # Taktstock schlägt aus, Funken an der Spitze
    a = -.9 + 1.5 * ease(abs(sin(pi * u)) * 1.2); x, y = cos(a) * 19, 8 + sin(a) * 18; z = rauf(u)
    if z < .06: return
    p = band([(-12, 12), (x, y)], [2.2 * z, 1.1 * z]); c.rand(p, 1.5 * z); c.fuell(p, W_); c.form(kreis(-13, 13, 5 * z), ROT, 'a8201c', (-1, -1), 1.6)
    c.form(stern(x, y, 7 * z, 3.2 * z, 5, .4 * k, np.random.RandomState(1)), GELB, None, ink=1.3)

def domino(c, k, u): # Dominostein, überschlägt sich
    c.c.save(); c.c.rotate(45 * k); c.form(pfad([(-9, -18), (9, -18), (9, 18), (-9, 18)]), 'fff6e0', 'd8c49a', (-1.4, -1.8), 2.2); c.fuell(band([(-8, 0), (8, 0)], [1, 1]), INK)
    for x, y in ((-3.8, -12), (3.8, -6), (0, 5), (-3.8, 9), (3.8, 9), (0, 13)): c.fuell(kreis(x, y, 2.1), INK)
    c.c.restore()

ZEILEN = [bumerang, seele, ball, klecks, tinte, strudel, buh, lohe, plumps, knall, takt, domino]
if __name__ == '__main__':
    schreibe(ZEILEN, 'varianten', sys.argv[1] if len(sys.argv) > 1 else '')
