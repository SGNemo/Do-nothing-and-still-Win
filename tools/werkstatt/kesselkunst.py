"""Zeichnet die Skills der vier Kessel: python3 tools/werkstatt/kesselkunst.py [Vorschauordner]
Schreibt stil/effekte/kesselkunst.png, je Zeile ein Zeichen mit acht Bildern. Reihenfolge wie das enum in scripts/kunstbild.gd.
Zellen, Farben und Werkzeug wie in geschmack.py. Danach `godot --headless --path . --import`."""
from geschmack import *
CREME, CREME2 = 'fff6e2', 'd9c9a8'
KAESE, KAESE2, KAESEH = 'ffd24a', 'd9921c', 'fff2b0'
ROSA, ROSA2 = 'ff7a9c', 'c83e66'

def herz(x, y, r):
    t = np.linspace(0, tau, 28, endpoint=False); return pfad(np.stack([x + r * np.sin(t) ** 3, y - r * (.81 * np.cos(t) - .31 * np.cos(2 * t) - .13 * np.cos(3 * t) - .06 * np.cos(4 * t))], 1))

def tritt(c, k, u): # Wisch des Schuhs, von links unten nach rechts oben, vorn der Aufprall
    z = rauf(u); e = ease(u * 2.2 + .25); a = np.linspace(2.5, 2.5 - 2.6 * e, 22)
    if z > .05: c.form(band(np.stack([18 * np.cos(a) - 1, 16 * np.sin(a) - 1], 1), 5.2 * z * np.sin(np.linspace(.05, pi * .8, 22))), CREME, CREME2, (-1, -1.2), 1.4)
    if u < .75: s = 9.5 * (1 - u) + 3; c.form(stern(12, -5, s, s * .42, 7, .3 + k * .2), GELB if k % 2 == 0 else W_, None, ink=1.4)
def strahl(c, k, u): # Dampf schießt von links nach rechts und wird breiter
    e = ease(u * 2.0 + .22); weg = weich((u - .45) / .55); ps = []
    for i in range(8):
        h = (i + .5) / 8
        if h > e or h < weg * 1.05 - .05: continue
        r = (2.2 + 8.6 * h) * (1 - .45 * weg); ps.append(knubbel(-21 + 34 * h, (1.6 + 2.5 * h) * sin(i * 2.4 + k * .9), r, np.random.RandomState(i + 3 * k), 6, i + k * .5))
    if ps:
        c.form(eins(ps), W_, CREME2, (-1.6, -2.2), 1.7)
        for y in (-3.5, 1, 5): c.fuell(band([(-20 + 30 * weg, y * .3), (-4 + 14 * weg, y * .8), (9, y * 1.7)], [.2, .9, .2]), 'b9a98a') if .05 < u and weg < .7 else None
def verbrueht(c, k, u): # Schwaden steigen von einem Verbrühten auf, dazu rote Hitzestriche
    for i, x in enumerate((-13, 0, 13)):
        h = (k / 8 + i * .37) % 1; t = np.linspace(0, 1, 18); y0 = 17 - 16 * h; b = 2.9 * np.sin(pi * np.clip(t, .03, 1)) * sin(pi * min(1, h + .12))
        c.form(band(np.stack([x + 3.4 * np.sin(t * 6 + tau * h), y0 - 19 * t], 1), b + .15), W_, None, ink=1.1)
def schuessel(c, k, u): # Omas Suppenteller, dampft und schwappt
    w = 1.5 * sin(tau * k / 8); c.form(eins([drehe(oval(0, 3, 17, 5.5), w * 2), drehe(pfad([(-15, 3), (-10, 13), (-5, 16), (5, 16), (10, 13), (15, 3)]), w * 2)]), W_, 'c9bfd8', (-1.8, -1.6), 1.8)
    c.fuell(drehe(oval(0, 2.6, 13.6, 3.7), w * 2), INK); c.fuell(drehe(oval(0, 3, 12.8, 3.1), w * 2), 'ff9a3c'); c.fuell(oval(-4, 2.4 + w * .3, 2.6, .9), 'fff0a0'); c.fuell(oval(4.5, 3.8 - w * .3, 1.8, .8), GRUEN)
    c.form(herz(0, 10.4, 3.2), ROSA, None, ink=.7)
    for i, x in enumerate((-6, 5)): t = np.linspace(0, 1, 14); c.form(band(np.stack([x + 2.2 * np.sin(t * 5 + tau * (k / 8 + i * .4)), -2 - 14 * t], 1), 1.9 * np.sin(pi * np.clip(t, .05, .97))), W_, None, ink=.9)
def satt(c, k, u): # satt und zufrieden: Herzen steigen auf
    for i, (x, r) in enumerate(((-13, 5.2), (12, 6), (-2, 4.2), (17, 3.8))):
        h = (k / 8 + i * .27) % 1; q = r * min(1, h * 4 + .1) * (1 - weich((h - .72) / .28))
        if q > .8: c.form(herz(x + 1.8 * sin(h * 8 + i), 17 - 33 * h, q), ROSA, ROSA2, (-.8, -.9), 1.2); c.fuell(oval(x + 1.8 * sin(h * 8 + i) - q * .4, 17 - 33 * h - q * .35, q * .2, q * .14), W_)
def faden(c, k, u): # hängt zwischen zwei Gegnern, wird vom Spiel in die Länge gezogen
    t = np.linspace(-1, 1, 40); s = 9 + 1.3 * sin(tau * k / 8); y = -5 + s * (1 - t * t); b = 1.7 + 2.6 * np.abs(t) ** 3 + .35 * np.sin(t * 9 + tau * k / 8); ps = [band(np.stack([t * 21, y], 1), b)]
    for x, l in ((-.45, 5), (.12, 8), (.55, 4)): yy = -5 + s * (1 - x * x); l *= .8 + .2 * sin(tau * k / 8 + x * 9); ps += [band([(x * 21, yy), (x * 21, yy + l * .6), (x * 21, yy + l)], [1.6, .8, 1.1]), kreis(x * 21, yy + l, 1.5)]
    c.form(eins(ps), KAESE, KAESE2, (-.2, -1.1), 1.5); c.fuell(band(np.stack([t[4:-4] * 21, y[4:-4] - .5], 1), .45 * np.ones(32)), KAESEH)
def fuss(c, k, u): # Käse klebt an den Füßen
    pfuetze(c, k, u, (KAESE2, KAESE, KAESEH)); [c.fuell(oval(x, y, r, r * .8), KAESE2) for x, y, r in ((2, -9, 1.8), (-10, 3, 1.5), (6, 9, 1.4))]
def gabel(c, k, u): # Fonduegabel mit tropfendem Happen, fliegt mit der Spitze voran nach rechts
    c.form(eins([band([(-21, 0), (-4, 0), (6, 0)], [1.1, .8, .8]), oval(-19, 0, 4.4, 2.6)]), 'f3ead2', 'b8a888', (0, -.6), 1.3); c.form(oval(-19, 0, 4.4, 2.6), ROT, None, ink=.8)
    c.form(eins([knubbel(9, 0, 8, np.random.RandomState(2 + k // 2), 6, .4)] + [band([(x, 3), (x - 1.5, 8 + l), (x - 3, 12 + l)], [2.2, 1.1, 1.4]) for x, l in ((5, sin(tau * k / 8)), (11, 2 * sin(tau * k / 8 + 2)))]), KAESE, KAESE2, (-1.2, -1.6), 1.7); c.fuell(oval(6.5, -3, 2.2, 1.3), KAESEH)
ZEILEN = [tritt, strahl, verbrueht, schuessel, satt, faden, fuss, gabel]

if __name__ == '__main__':
    q = GR * PXZ; A = Image.new('RGBA', (q * BILDER, q * len(ZEILEN)))
    for j, f in enumerate(ZEILEN):
        for k in range(BILDER):
            c = Blatt(GR, GR, px=PXZ, tusche=1.6); c.c.scale(.87, .87); f(c, k, k / (BILDER - 1)); b = c.bild(); A.paste(b, (k * q, j * q)); d = np.array(b)[..., 3]
            if d[[0, -1]].any() or d[:, [0, -1]].any(): print('abgeschnitten:', f.__name__, k)
    A.save(Z + 'effekte/kesselkunst.png', optimize=True); print(len(ZEILEN), 'Zeilen', A.size, os.path.getsize(Z + 'effekte/kesselkunst.png') // 1024, 'KB')
    if len(sys.argv) > 1:
        os.makedirs(sys.argv[1], exist_ok=True); o = Image.new('RGB', A.size, (150, 158, 118)); o.paste(A, (0, 0), A); o.save(sys.argv[1] + '/kesselkunst.png')
