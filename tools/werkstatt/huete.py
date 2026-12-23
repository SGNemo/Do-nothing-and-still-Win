#!/usr/bin/env python3
"""Zeichnet die Hüte der vier Fragen (scripts/fragen.gd): Gegner tragen sie, Vorschau und Karten zeigen dieselben Bilder.
python3 tools/werkstatt/huete.py   schreibt stil/hut/frage-0.png bis frage-3.png, danach godot --import"""
from PIL import Image, ImageDraw
import math, os
S, N = 4, 160
INK = (26, 18, 24, 255)
def neu(): im = Image.new("RGBA", (N * S, N * S)); return im, ImageDraw.Draw(im)
def sc(p): return [(x * S, y * S) for x, y in p]
def bez(*p, n=24):
    out = []
    for i in range(n + 1):
        t = i / n; q = [list(a) for a in p]
        while len(q) > 1: q = [[a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] for a, b in zip(q, q[1:])]
        out.append(tuple(q[0]))
    return out
def ell(x, y, a, b, n=60, dreh=0):
    c, s = math.cos(dreh), math.sin(dreh)
    return [(x + a * math.cos(t) * c - b * math.sin(t) * s, y + a * math.cos(t) * s + b * math.sin(t) * c) for t in (i * math.tau / n for i in range(n))]
def form(d, p, f, w=6.5):
    p = sc(p); d.polygon(p, fill=f)
    d.line(p + p[:2], fill=INK, width=int(w * S), joint="curve")
    for q in p: d.ellipse([q[0] - w * S / 2, q[1] - w * S / 2, q[0] + w * S / 2, q[1] + w * S / 2], fill=INK)
    d.polygon(sc_in(p), fill=f)
def sc_in(p): # etwas nach innen, damit die Farbe sauber bleibt
    cx = sum(x for x, _ in p) / len(p); cy = sum(y for _, y in p) / len(p)
    return [(cx + (x - cx) * .93, cy + (y - cy) * .93) for x, y in p]
def glanz(d, p, w=5): d.line(sc(p), fill=(255, 255, 255, 190), width=w * S, joint="curve")
def fertig(im, i):
    im.resize((N, N), Image.LANCZOS).save(os.path.join(os.path.dirname(__file__), "../../stil/hut/frage-%d.png" % i))
# 0 Schwarm: drei kleine Tintenköpfe
im, d = neu()
for x, y, r in ((52, 62, 30), (110, 62, 30), (81, 104, 37)):
    form(d, ell(x, y, r, r), (224, 122, 184, 255))
    for s in (-1, 1):
        d.ellipse([(x + s * r * .36 - r * .24) * S, (y - r * .42) * S, (x + s * r * .36 + r * .24) * S, (y + r * .28) * S], fill=(255, 250, 240, 255))
        d.ellipse([(x + s * r * .3 - r * .12) * S, (y - r * .16) * S, (x + s * r * .3 + r * .12) * S, (y + r * .22) * S], fill=INK)
fertig(im, 0)
# 1 Gepanzerte: umgedrehter Kochtopf mit Nieten
im, d = neu()
form(d, bez((34, 112), (30, 38), (80, 22), (130, 38), (126, 112)), (150, 166, 190, 255))
form(d, [(16, 104), (144, 104), (146, 124), (14, 124)], (116, 130, 156, 255))
form(d, ell(8 + 8, 88, 9, 14), (116, 130, 156, 255)); form(d, ell(144, 88, 9, 14), (116, 130, 156, 255))
for x in (46, 80, 114): form(d, ell(x, 92, 3.5, 3.5, 16), (230, 236, 245, 255), 2.5)
glanz(d, bez((52, 74), (56, 50), (74, 42)))
fertig(im, 1)
# 2 Fernkämpfer: Schützenhut mit Feder
im, d = neu()
form(d, bez((92, 72), (96, 30), (146, 8)) + bez((146, 8), (142, 52), (104, 82)), (255, 214, 90, 255), 5)
form(d, bez((36, 102), (50, 44), (84, 40)) + bez((84, 40), (112, 60), (122, 102)), (232, 112, 60, 255))
form(d, bez((8, 120), (50, 86), (110, 92), (154, 100)) + bez((154, 100), (110, 140), (50, 136), (8, 120)), (196, 78, 40, 255))
glanz(d, bez((56, 78), (62, 62), (76, 56)))
fertig(im, 2)
# 3 Schnelle: Propellermütze
im, d = neu()
form(d, bez((30, 118), (28, 52), (80, 46), (132, 52), (130, 118)), (63, 184, 200, 255))
form(d, bez((62, 116), (58, 70), (80, 50)) + bez((80, 50), (102, 70), (98, 116)), (255, 246, 226, 255), 4)
form(d, bez((118, 108), (150, 108), (156, 124)) + [(118, 124)], (43, 130, 146, 255), 5)
form(d, [(77, 28), (83, 28), (83, 50), (77, 50)], (90, 80, 90, 255), 4)
for s in (-1, 1): form(d, ell(80 + s * 30, 25, 28, 10, dreh=s * .16), (240, 76, 60, 255), 5)
form(d, ell(80, 27, 6, 6), (255, 214, 90, 255), 4)
fertig(im, 3)
