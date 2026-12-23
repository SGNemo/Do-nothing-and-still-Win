"""Alberne Geräusche, alles aus Formeln oder von der eigenen Band gespielt. python3 geraeusche.py <Ordner>"""
import sys
from concurrent.futures import ThreadPoolExecutor
from band import *
R = np.random.default_rng(11)

def T(d): return np.arange(int(d * RATE)) / RATE
def osc(f, t, harm=(1.0,)):
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / RATE
    return sum(a * np.sin(ph * (k + 1)) for k, a in enumerate(harm))
def env(t, a, d): return np.clip(t / a, 0, 1) * np.exp(-np.maximum(0, t - a) / d)
def ends(x, a=0.004, b=0.02):
    n, m = int(a * RATE), int(b * RATE); x = x.copy(); x[:n] *= fade(n); x[-m:] *= fade(m)[::-1]; return x
def mix(*parts):
    n = max(int(at * RATE) + len(x) for at, x in parts); out = np.zeros(n)
    for at, x in parts: i = int(at * RATE); out[i:i + len(x)] += x
    return out
def noise(d, lo, hi): return band(R.normal(size=int(d * RATE)), lo, hi, 2)
def curve(t, pts): return np.interp(t, *zip(*pts))

def flute(d, a, b, vib=6):
    """Lotosflöte: gleitender Ton mit Hauch"""
    t = T(d); x = t / d; f = a * (b / a) ** (x * x * (3 - 2 * x)) * (1 + 0.012 * np.sin(2 * np.pi * vib * t))
    return ends((osc(f, t, (1, 0.12, 0.05)) + noise(d, 1500, 5000) * 0.05) * curve(t, ((0, 0.3), (d * 0.15, 1), (d * 0.8, 1), (d, 0.4))), 0.02, 0.05)
def plop(f=420, up=2.6, d=0.12, amp=1.0):
    """Korken oder Blase: Ton springt schnell nach oben"""
    t = T(d); return ends(amp * osc(f * up ** np.clip(t / 0.05, 0, 1), t, (1, 0.25)) * env(t, 0.003, 0.03) + amp * noise(d, 800, 6000) * env(t, 0.001, 0.004) * 0.5)
def boing(f=150, d=0.8, amp=1.0):
    """Sprungfeder: Tonhöhe wackelt und wird ruhiger"""
    t = T(d); w = np.sin(2 * np.pi * np.cumsum(9 + 14 * t / d) / RATE)
    return ends(amp * osc(f * (1 + 0.45 * t / d + 0.22 * w * np.exp(-t * 3)), t, (1, 0.6, 0.5, 0.3, 0.25, 0.12)) * env(t, 0.004, 0.22))
def bonk(f=310, d=0.9, amp=1.0):
    """Topf: schiefe Obertöne wie Blech"""
    t = T(d); return ends(amp * (sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * k) for r, a, k in ((1, 1, 5), (1.52, .6, 7), (2.41, .5, 9), (3.38, .3, 14), (4.7, .22, 20))) + noise(d, 300, 5000) * env(t, 0.001, 0.008)))
def room(x, wet=0.16, d=0.35, seed=2):
    """Kleiner Raum: nimmt den Klängen das Trockene"""
    r = np.random.default_rng(seed); n = int(d * RATE); ir = band(r.normal(size=n), 250, 4500, 1) * np.exp(-np.arange(n) / n * 6); ir /= np.sqrt((ir ** 2).sum())
    from scipy.signal import fftconvolve
    y = np.zeros(len(x) + n); y[:len(x)] = x; w = fftconvolve(x, ir); y[:len(w)] += w * wet; return ends(y, 0.001, 0.15)
def film(x):
    """Aufnahme von 1935: ein Mikrofon, weniger Höhen und Tiefen, leicht übersteuert"""
    x = band(x, 110, 6200, 2); x = np.tanh(x / np.abs(x).max() * 1.9); return room(band(x, 100, 7000, 1), 0.2, 0.5)
def real(name, rate=1.0, amp=1.0):
    """Echte Aufnahme aus quellen/ (CC0), auf Wunsch langsamer und damit tiefer"""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(os.path.dirname(os.path.abspath(__file__)), "quellen", name + ".ogg"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float); x = x / np.abs(x).max() * amp
    return ends(np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x), 0.0005, 0.01)
def splash(d=0.5, amp=1.0):
    t = T(d); x = noise(d, 500, 4500) * env(t, 0.01, 0.09) * 0.7 * amp
    return mix((0, x), *[(0.05 + R.random() * 0.25, plop(R.uniform(500, 1300), 2.0, 0.08, 0.35 * amp)) for _ in range(6)])
def honk(f=233, d=0.28):
    t = T(d); x = np.tanh(3 * osc(f * (1 + 0.03 * np.exp(-t * 30)), t, (1, .9, .8, .7, .5, .4)))
    return ends(band(x, 400, 2600, 2) * curve(t, ((0, 0), (0.02, 1), (d * 0.7, 0.9), (d, 0))), 0.004, 0.05)

def kesselschlag():
    """Schwerer gusseiserner Topf, halb voll: tiefer Schlag, dunkler langer Ton, die Suppe schwappt nach"""
    d = 1.7; t = T(d); eiern = 0.004 * np.sin(2 * np.pi * 5 * t)
    ton = sum(a * np.sin(2 * np.pi * f * (t + eiern / f * 6)) * np.exp(-t * k) for f, a, k in ((92, 1.0, 2.6), (97, 0.6, 2.9), (171, 0.7, 3.4), (268, 0.45, 5), (391, 0.28, 7), (540, 0.14, 11)))
    ton *= 1 - np.exp(-t * 500)
    guss = band(real("impactBell_heavy_001", 0.5), 60, 900, 2) # echte Glocke, eine Oktave tiefer, ohne Blech
    wucht = band(real("impactPunch_heavy_000", 0.8), 50, 1200, 2)
    return mix((0, ends(ton) * 0.42), (0, guss * 0.75), (0, wucht * 0.6), (0.34, plop(120, 1.7, 0.14, 0.16)), (0.52, plop(155, 1.6, 0.12, 0.12)), (0.78, plop(135, 1.6, 0.12, 0.07)))

def scheibe(i, a):
    """Fingerknöchel an einer Fensterscheibe: harter Glasklang, dumpfer Knöchel, die Scheibe klirrt kurz im Rahmen"""
    rate = (1.0, 1.04, 0.98, 1.03)[i]; t = T(0.3)
    glas = sum(g * np.sin(2 * np.pi * f * rate * t) * np.exp(-t * k) for f, g, k in ((870, 1, 38), (1490, .7, 45), (2310, .45, 55), (3420, .25, 70)))
    klirr = real("impactGlass_light_002", 1.15, 1.0)
    return a * mix((0, real(("impactGlass_medium_004", "impactGlass_medium_000", "impactGlass_medium_004", "impactGlass_medium_003")[i], rate, 0.8)), (0, ends(glas, 0.0008) * 0.28),
        (0, real("impactGlass_heavy_001", 1.0, 0.35)), (0.021, klirr * 0.16), (0.039, klirr * 0.09), (0.055, klirr * 0.05))

def kesselruelpser(lang, tief=1.0):
    """Echter Rülpser, eine Oktave tiefer, gedehnt, mit Flattern und dem Nachhall eines großen Topfs"""
    k = real("misc_burp")[int(0.17 * RATE):int(0.48 * RATE)]; rnd = np.random.default_rng(6) # nur der laute Kern
    d = 1.7 * lang; n = int(d * RATE); x = np.zeros(n); at = 0.0; g = 0.085
    while at < d - g: # aus kurzen Schnipseln neu zusammengelegt, dabei wandert die Stelle langsam weiter und der Ton sinkt
        p = at / d; rate = tief * np.interp(p, [0, 0.15, 0.6, 1], [0.52, 0.64, 0.55, 0.40]) * (1 + 0.04 * np.sin(2 * np.pi * 5.5 * at)); m = int(g * RATE); need = int(m * rate) + 2
        i = int(np.clip(p * 0.9 + rnd.normal() * 0.06, 0, 1) * (len(k) - need - 1)); y = np.interp(np.arange(m) * rate, np.arange(need), k[i:i + need])
        j = int(at * RATE); x[j:j + m] += y * np.hanning(m); at += g * rnd.uniform(0.32, 0.45)
    t = np.arange(n) / RATE; q = t / t[-1]; x *= np.interp(q, [0, 0.04, 0.7, 1], [0, 1, 0.9, 0.35])
    x *= 1 + 0.4 * q * np.sin(2 * np.pi * 17 * t) # Lippen flattern
    x = np.tanh(x / np.abs(x).max() * 1.8)
    for ms, g in ((7.1, 0.5), (11.3, 0.35)): # Topf dröhnt mit
        k = int(ms / 1000 * RATE)
        for i in range(k, len(x), k): m = min(k, len(x) - i); x[i:i + m] += g * x[i - k:i - k + m]
    x = band(x, 70, 3800, 2); x /= np.abs(x).max(); e = len(x) / RATE
    return room(mix((0, ends(x, 0.01, 0.08)), (e + 0.12, plop(190, 1.7, 0.12, 0.3)), (e + 0.36, plop(250, 1.7, 0.1, 0.2))), 0.22, 0.6)

def played(bpm, fn, tmp):
    """Kurze Einwürfe der Band. Bläser doppelt besetzt und leicht verstimmt, sonst klingt es nach Plastik"""
    s = Song(bpm, 0.62, 4)
    for n, p, v, c in (("trompete", 59, 105, 0), ("tr2", 56, 84, 7), ("posaune", 57, 105, -5), ("pos2", 57, 90, 8), ("tuba", 58, 105, 0), ("sax", 66, 88, -7), ("alt", 65, 84, 6),
        ("klarinette", 71, 100, 4), ("xylo", 13, 112, 0), ("harfe", 46, 110, 0), ("pauke", 47, 122, 0), ("holz", 115, 110, 0), ("klavier", 3, 96, 0), ("glocke", 8, 90, 0))[:0 if fn in (s_level,) else 99] + ((("zupf", 45, 118, 0), ("bass", 32, 96, 0)) if fn is s_level else ()): s.player(n, p, v, cents=c)
    s.player("drums", "drums", 118); fn(s)
    x = s.render(tmp).mean(axis=1); loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0]; return ends(x[:loud[-1]] / np.abs(x).max(), 0.002, 0.6)

def satz(s, at, d, v, **parts):
    """Ein Akkord für mehrere Bläser, jeder setzt einen Hauch anders ein"""
    for w, p in parts.items(): s.note(w, at, d, pitch(p), v, 0.02)
def s_level(s): # Spannung: leiser Wirbel und gezupfte Schritte nach oben, dann die Auflösung
    for i in range(20): s.note("drums", i * 0.2, .1, 38, 22 + int(i * 1.7), 0)
    for i, p in enumerate("c4 db4 d4 eb4 e4 f4 f#4 g4".split()): s.note("zupf", i * 0.5, .3, pitch(p), 66 + 5 * i, 0); s.note("bass", i * 0.5, .3, pitch(p) - 12, 56 + 3 * i, 0)
    for w, p, v in (("zupf", "c4", 110), ("zupf", "e4", 104), ("zupf", "g4", 104), ("zupf", "c5", 112), ("bass", "c3", 96), ("bass", "c2", 90)): s.note(w, 4.5, .8, pitch(p), v, 0)
    s.note("drums", 4.5, .5, 49, 44)
def s_farbe(s):
    for i, p in enumerate("c4 e4 g4 a4 c5 e5 g5 a5 c6 e6 g6 c7".split()): s.note("harfe", i * 0.125, 1.5, pitch(p), 70 + i * 3, 0)
    s.note("drums", 1.5, 1, 49, 62)
    satz(s, 1.5, 0.4, 88, trompete="a4", tr2="c5", posaune="f3", pos2="d4", klarinette="f5", tuba="f2")
    satz(s, 2.2, 7, 76, trompete="a4", tr2="c5", posaune="f3", pos2="d4", klarinette="g5", tuba="f2") # breit auslaufen
    for i, p in enumerate("c7 a6 g6 e6 d6 c6 a5 g5 e5 d5 c5 a4 f4".split()): s.note("harfe", 2.6 + i * 0.17, 2, pitch(p), 62 - i * 3, 0)
    s.note("glocke", 4.8, 2, pitch("c7"), 46)
def s_kiste(s):
    s.note("drums", 0, .1, 38, 60); s.note("drums", 0.16, .1, 38, 70)
    satz(s, 0.33, .22, 92, trompete="c5", tr2="a4", posaune="f3", pos2="c4", sax="f4"); satz(s, 0.66, 1.3, 98, trompete="f5", tr2="c5", posaune="f3", pos2="d4", sax="a4", tuba="f2")
    s.note("drums", 0.66, 1, 49, 72)
    for i, p in enumerate("f5 a5 c6 d6 f6".split()): s.note("xylo", 0.9 + i * 0.12, .1, pitch(p), 78, 0)
def s_boss(s):
    for i in range(10): s.note("pauke", i * 0.13, 0.12, 38, 46 + i * 6)
    for at, l in ((1.4, 0.28), (2.0, 0.28)): satz(s, at, l, 104, tuba="d2", posaune="d3", pos2="a3", sax="f4", trompete="d5", tr2="a4"); s.note("pauke", at, .4, 38, 112)
    satz(s, 2.66, 2.2, 112, tuba="ab1", posaune="ab2", pos2="d3", sax="f4", alt="b4", trompete="d5", tr2="g#4"); s.note("pauke", 2.66, 1, 32, 122); s.note("drums", 2.66, .6, 49, 92)
    for w in ("posaune", "pos2", "tuba"): # hämisch wackelndes Blech
        for i in range(8): s.bend(w, 3.1 + i * 0.2, 0.09, 0, -0.9, 3); s.bend(w, 3.2 + i * 0.2, 0.09, -0.9, 0, 3)
    for i in range(9): s.note("pauke", 4.5 + i * 0.13, .12, 32, 50 + i * 6)
    s.line("tuba", 5.8, "d2:.4'!", 108); s.line("posaune", 5.8, "d3:.4'!", 100); s.note("pauke", 5.8, .4, 38, 112)
def s_lose(s):
    s.line("posaune", 0, "~e4:.9 ~eb4:.9 ~d4:.9 ~c#4:2.6", 92); at = 2.7
    for i in range(14): s.bend("posaune", at + 0.7 + i * 0.13, 0.13, 0.35 if i % 2 else -0.35, -0.35 if i % 2 else 0.35, 4)
    s.line("tuba", 5.4, "a1:.6'!", 88)
def s_win(s):
    """Big-Band-Schluss: Trommelauftakt, Rufe und Antworten, Klavierrutscher, langer Akkord, Punkt"""
    for i in range(6): s.note("drums", i / 6, .1, 38, 58 + i * 8, 0)
    def tutti(at, d, v, a): satz(s, at, d, v, **dict(zip(("trompete", "tr2", "alt", "sax", "pos2", "posaune"), a.split())))
    B = lambda at, p: (s.note("tuba", at, .5, pitch(p), 100), s.note("drums", at, .2, 36, 90))
    tutti(1, .3, 100, "a5 f5 d5 a4 c4 f3"); B(1, "f2"); tutti(1.5, .55, 108, "c6 a5 f5 c5 eb4 a3")
    s.line("klarinette", 2, "r:.5 c6:.5 a5:.5 f5:.5", 92); B(2, "a2"); B(3, "c2"); s.note("drums", 2, .2, 51, 70); s.note("drums", 3, .2, 51, 70)
    tutti(4, .3, 104, "bb5 g5 d5 bb4 f4 g3"); B(4, "bb2"); tutti(4.5, .55, 110, "c6 ab5 f5 d5 b3 ab3")
    for i in range(15): s.note("klavier", 5 + i / 15, .2, 55 + [0, 2, 4, 5, 7, 9, 10, 12, 14, 16, 17, 19, 21, 22, 24][i], 78, 0)
    B(5, "b2"); tutti(6, 2.6, 114, "f6 c6 a5 d5 g4 f3"); B(6, "f2"); s.note("drums", 6, 1, 49, 100)
    for w in ("trompete", "tr2"): # Bläser schütteln den langen Ton
        for i in range(12): s.bend(w, 6.7 + i * 0.15, 0.07, 0, 0.8, 2); s.bend(w, 6.77 + i * 0.15, 0.07, 0.8, 0, 2)
    for i in range(14): s.note("drums", 7 + i * 0.12, .1, 38, 40 + i * 4, 0)
    tutti(8.9, .25, 118, "f5 c5 a4 d4 a3 f3"); B(8.9, "f1"); s.note("drums", 8.9, .3, 49, 90)

def build(tmp):
    jobs = dict(level=(176, s_level), farbe=(120, s_farbe), kiste=(132, s_kiste), boss=(116, s_boss), lose=(112, s_lose), win=(176, s_win))
    with ThreadPoolExecutor(4) as ex: b = dict(zip(jobs, ex.map(lambda k: played(*jobs[k], f"{tmp}/g-{k}"), jobs)))
    f = b["farbe"]; t = np.arange(len(f)) / RATE; b["farbe"] = f * 10 ** (-np.clip(t - 1.5, 0, None) * 14 / 20) # gleichmäßig verklingen statt abreißen
    patsch = mix((0, real("impactPunch_heavy_000", 1.5, 0.75)), (0.0, real("footstep_snow_000", 1.25, 0.9)), (0.05, real("footstep_grass_001", 0.75, 0.45)), (0.09, real("footstep_snow_003", 1.7, 0.4)))
    deckel = mix((0, real("metalLatch", 0.7, 0.3)), (0.12, band(real("creak3", 0.36, 1.0), 90, 1300, 2) * 0.9), (0.55, band(real("creak2", 0.42, 1.0), 90, 1100, 2) * 0.7), (1.0, real("doorOpen_1", 0.8, 0.75)))
    # Name: (Klang, Spitze in dB)
    return {
"level-up": (room(mix((0, b["level"]), (0.35, flute(1.1, 330, 1050, 8) * 0.17))), -11),
        "farbe": (room(mix((0, flute(0.75, 420, 1500) * 0.45), (0.78, plop(260, 3.2, 0.14, 0.9)), (0.8, splash(0.6, 0.6)), (0.05, b["farbe"] * 0.95)), 0.12, 0.9), -4),
        "neue-truppe": (room(mix((0, real("impactWood_light_000", 0.9, 0.35)), (0.01, plop(210, 2.0, 0.09, 0.6))), 0.12, 0.15), -15),
        "gegner-platzt": (room(patsch, 0.12, 0.2), -7),
        "kiste": (mix((0, room(deckel)), (1.35, film(b["kiste"]))), -6),
        "kessel-getroffen": (room(kesselschlag(), 0.18, 0.5), -6),
        "ruelpser": (kesselruelpser(1.0), -7),
        "boss-kommt": (film(b["boss"]), -4),
        "kessel-wartet": (room(mix((0, scheibe(0, 0.85)), (0.27, scheibe(1, 1.0)), (1.45, scheibe(2, 0.85)), (1.72, scheibe(3, 1.0))), 0.1, 0.25), -8),
        "gewonnen": (film(b["win"]), -5),
        "verloren": (mix((0, b["lose"]), (2.2, flute(0.8, 1100, 260) * 0.25)), -5)}
if __name__ == "__main__":
    for n, (x, db) in build(sys.argv[1]).items():
        x = ends(x[:np.nonzero(np.abs(x) > np.abs(x).max() * 0.0015)[0][-1]], 0.0005, 0.03); x = x / np.abs(x).max() * 10 ** (db / 20); save(f"{sys.argv[1]}/g-{n}.wav", np.stack([x, x], 1))
        f = np.abs(np.fft.rfft(x)); fr = np.fft.rfftfreq(len(x), 1 / RATE)
        print(f"{n:17} {len(x) / RATE:5.2f} s  Schwerpunkt {int((f * fr).sum() / f.sum())} Hz  Effektivwert {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")
