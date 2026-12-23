"""Prüft, was ohne Ohren prüfbar ist: Reibungen in den Noten, Lautstärke je Instrument und je Abschnitt."""
import sys, os
from concurrent.futures import ThreadPoolExecutor
from party import *
MEL = {"tr2", "alt", "sax", "geige", "gedaempft", "klarinette", "trompete", "posaune", "vibra", "fagott", "glocke"}

def notes(s):
    on, out = {}, []
    for t, k, who, p, v in sorted(s.ev, key=lambda e: (e[0], e[1])):
        if k == 1: on[who, p] = t
        elif k == 0 and (who, p) in on: out.append((on.pop((who, p)), t, who, p))
    return out

def clashes(s):
    ns = [n for n in notes(s) if n[2] != "drums"]; bad = []
    for a in ns:
        if a[2] not in MEL: continue
        for b in ns:
            if a is b or (b[2] in MEL and b[2] < a[2]) or b[2] == a[2]: continue
            ov = min(a[1], b[1]) - max(a[0], b[0])
            if ov > 0.4 and abs(a[3] - b[3]) % 12 in (1, 11): bad.append((round(a[0] / 4 + 1, 2), a[2], a[3], b[2], b[3], round(ov, 2)))
    return bad

db = lambda x: round(20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9), 1)
def job(name):
    s, n = PIECES[name](); tmp = sys.argv[1] + "/p-" + name; res = [f"== {name}"]
    for c in clashes(s): res.append(f"  Reibung Takt {c[0]}: {c[1]} {c[2]} gegen {c[3]} {c[4]}, {c[5]} Viertel")
    sec = int(32 * 60 / s.bpm * RATE)
    def stem(w):
        x = s.render(f"{tmp}-{w}", only=[w], beats=n); return f"  {w:11}" + " ".join(f"{db(x[i:i + sec]):7}" for i in range(0, len(x) - 9, sec))
    with ThreadPoolExecutor(3) as ex: res += ex.map(stem, sorted({e[2] for e in s.ev}))
    x = wavfile.read(f"{sys.argv[1]}/{name}.wav")[1] / 32768
    res.append("  gesamt     " + " ".join(f"{db(x[i:i + sec]):7}" for i in range(0, len(x) - 9, sec)) + f"  Naht {abs(x[0] - x[-1]).max():.3f}")
    return "\n".join(res)
if __name__ == "__main__":
    for n in sys.argv[2:] or PIECES: print(job(n))
