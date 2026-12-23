"""Zeichen für die Reaktionen der Gegner auf Treffer: python3 tools/werkstatt/reaktion.py [Vorschauordner]
Schreibt stil/effekte/reaktion.png: je Zeile ein Zeichen mit acht Bildern. Reihenfolge wie ZEILEN unten und das enum in scripts/reaktion.gd.
Zelle und Werkzeug wie in geschmack.py. Danach `godot --headless --path . --import`."""
import os, sys
from geschmack import *

def augen(c, k, u): # Schleife: zwei Kulleraugen schauen hin und her und blinzeln, sonst ist alles verkohlt
    zu = k in (3, 7); x = (-2.6, -2.6, 0, 0, 2.6, 2.6, 2.6, 0)[k]
    for s in (-1, 1):
        if zu: c.form(band([(s * 9 - 6, 0), (s * 9, 2.4), (s * 9 + 6, 0)], [1.2, 1.6, 1.2]), W_, None, ink=1.2)
        else: c.form(oval(s * 9, 0, 7.4, 9.6), W_, None, ink=1.8); c.fuell(oval(s * 9 + x, 1.5, 3, 4.4), INK); c.fuell(kreis(s * 9 + x + 1, -.6, 1), W_)
def gerippe(c, k, u): # Schleife: Röntgenbild vom Stromschlag, alle viere zucken
    j = 1 if k % 2 else -1; b = lambda P, r: c.form(band(P, r), W_, None, ink=1.4)
    for s in (-1, 1):
        b([(0, -1), (s * 9, -3 - 4 * j * s), (s * 17, -9 * j * s - 2)], [1.3, 1.5, 1.3]); c.form(eins([kreis(s * 17 + d, -9 * j * s - 2 + e, 1.9) for d, e in ((0, -1.4), (0, 1.4), (s * 1.8, 0))]), W_, None, ink=1.2)
        b([(0, 9), (s * 6, 13 - j), (s * 8 + 2 * j, 20)], [1.5, 1.6, 1.4])
    b([(0, -4), (.8 * j, 3), (0, 10)], [1.5, 1.4, 1.7])
    for i in range(3): b([(-7 + i, -.5 + 3.3 * i), (0, 1 + 3.3 * i), (7 - i, -.5 + 3.3 * i)], [.7, 1.1, .7])
    c.form(eins([oval(0, -13, 9, 7.6), pfad([(-5, -8), (5, -8), (4.4, -3), (-4.4, -3)])]), W_, None, ink=1.7)
    for s in (-1, 1): c.fuell(oval(s * 3.7, -12.5, 2.5, 3), INK)
    for x in (-2, 0, 2): c.fuell(pfad([(x - .4, -6), (x + .4, -6), (x + .4, -3.2), (x - .4, -3.2)]), INK)
def schweiss(c, k, u): # Schreck: dicke Tropfen spritzen vom Kopf
    z = rauf(u)
    for i in range(6):
        a = pi + pi * (i + .5) / 6; q = 7 + 9.5 * ease(u * 1.5); y = 8 + sin(a) * q * 1.15 + 5 * u * u; c.form(tropfen(cos(a) * q, y, a + pi, 2.7 * z + .1, 8 * z + .2), 'bfe9ff', None, ink=1.2 * z + .1)
def blase(c, k, u): # Schleife bis Bild 5, dann platzt sie
    if k < 6:
        a = tau * k / 6; p = oval(0, 0, 20.5 + .8 * sin(a), 20.5 - .8 * sin(a)); c.fuell(p, 'c4f07a', .3); c.rand(skia.Op(p, oval(0, 0, 18.6 + .8 * sin(a), 18.6 - .8 * sin(a)), skia.kDifference_PathOp), .7); c.fuell(skia.Op(p, oval(0, 0, 18.9 + .8 * sin(a), 18.9 - .8 * sin(a)), skia.kDifference_PathOp), GRUEN)
        c.fuell(band([(-14, -4), (-11, -10.5), (-5, -14)], [.6, 1.7, .6]), W_); c.fuell(kreis(9, 11, 1.5), W_, .8)
    else:
        for i in range(10): a = tau * i / 10; q = 17 + 3 * (k - 6); c.form(tropfen(cos(a) * q, sin(a) * q, a, 2.1 - .8 * (k - 6), 6), GRUENH, None, ink=.9)
def asche(c, k, u): # Schleife: Aschehäufchen, oben kräuselt sich der Rauch
    t = np.linspace(0, 1, 22); P = np.stack([3.4 * np.sin(t * 6 - tau * k / 8) * t, 4 - 22 * t], 1); p = band(P, 2 * np.sin(pi * (t * .9 + .08)) + .05); c.rand(p, .8); c.fuell(p, 'b9b2ae')
    c.form(eins([oval(0, 17, 18, 4), pfad([(-16, 16), (-10, 12), (-6, 7), (-1, 3.5), (3, 4.5), (6, 9), (11, 12), (16, 16)])]), '4a4148', '2c2429', (-1.6, -1.6), 1.7); [c.fuell(kreis(x, y, 1), 'ff8a2e' if (k + i) % 3 else '4a4148') for i, (x, y) in enumerate(((-9, 14), (2, 10), (9, 15), (-2, 16)))]
def mief(c, k, u): # Ihm ist schlecht: grüne Schwaden steigen vom Kopf
    for i, x in enumerate((-10, 0, 10)):
        t = np.linspace(0, 1, 24); l = 24 * ease(u * 1.6 + .2); P = np.stack([x + 3 * np.sin(t * 7 - u * 9 + i), 15 - 12 * u - l * t * (.8 + .2 * (i == 1))], 1); p = band(P, (2.6 * np.sin(pi * (t * .9 + .06)) + .1) * rauf(u) + .05); c.rand(p, 1.1 * rauf(u) + .05); c.fuell(p, 'a6cf3c')
def zuendel(c, k, u): # Schleife: Der Hosenboden brennt, Flamme weht nach links
    w = 1.6 * sin(tau * k / 8); p = tropfen(12, w, 0, 7, 28); c.form(eins([p, tropfen(11, w - 4, .22, 4.6, 20 + 3 * (k % 2)), tropfen(11, w + 4, -.22, 4.6, 19 + 3 * ((k + 1) % 2))]), ROT, None, ink=1.8); c.fuell(tropfen(12, w, 0, 4.4, 16), GELB)
    for i in range(2): c.form(kreis(-13 - 1.1 * ((k + 4 * i) % 8), -3 - ((k + 4 * i) % 8) * .8, 2.6), '6a646c', None, ink=.8)

ZEILEN = [augen, gerippe, schweiss, blase, asche, mief, zuendel]
if __name__ == '__main__':
    q = GR * PXZ; A = Image.new('RGBA', (q * BILDER, q * len(ZEILEN))); ziel = Z + 'effekte/reaktion.png'
    for j, f in enumerate(ZEILEN):
        for k in range(BILDER):
            c = Blatt(GR, GR, px=PXZ, tusche=1.6); c.c.scale(.87, .87); f(c, k, k / (BILDER - 1)); b = c.bild(); A.paste(b, (k * q, j * q)); d = np.array(b)[..., 3]
            if d[[0, -1]].any() or d[:, [0, -1]].any(): print('abgeschnitten:', f.__name__, k)
    A.save(ziel, optimize=True); print(len(ZEILEN), 'Zeilen', A.size, os.path.getsize(ziel) // 1024, 'KB')
    if len(sys.argv) > 1:
        os.makedirs(sys.argv[1], exist_ok=True); o = Image.new('RGB', A.size, (150, 158, 118)); o.paste(A, (0, 0), A); o.save(sys.argv[1] + '/reaktion.png')
