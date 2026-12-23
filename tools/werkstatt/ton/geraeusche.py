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
def burp(d=0.75):
    t = T(d); f = curve(t, ((0, 62), (0.15, 92), (0.5, 74), (d, 48))) * (1 + 0.09 * np.sin(2 * np.pi * 23 * t) + 0.05 * np.interp(t, np.linspace(0, d, 60), R.normal(size=60)))
    x = np.sign(osc(f, t)) * 0.5 + osc(f, t, (1, .8, .7, .5, .4)) * 0.3
    x = band(x, 180, 620, 2) + band(x, 850, 1350, 2) * 0.7
    return ends(x * curve(t, ((0, 0), (0.05, 1), (0.5, 0.9), (d, 0))))
def splash(d=0.5, amp=1.0):
    t = T(d); x = noise(d, 500, 4500) * env(t, 0.01, 0.09) * 0.7 * amp
    return mix((0, x), *[(0.05 + R.random() * 0.25, plop(R.uniform(500, 1300), 2.0, 0.08, 0.35 * amp)) for _ in range(6)])
def honk(f=233, d=0.28):
    t = T(d); x = np.tanh(3 * osc(f * (1 + 0.03 * np.exp(-t * 30)), t, (1, .9, .8, .7, .5, .4)))
    return ends(band(x, 400, 2600, 2) * curve(t, ((0, 0), (0.02, 1), (d * 0.7, 0.9), (d, 0))), 0.004, 0.05)
def grumble(d=0.6, f=95):
    t = T(d); g = f * (1 + 0.25 * np.sin(2 * np.pi * 3.1 * t)); x = osc(g, t, (1, .8, .6, .5, .4, .3))
    lo = band(x, 200, 500, 2); hi = band(x, 700, 1300, 2); k = 0.5 + 0.5 * np.sin(2 * np.pi * 5 * t)
    return ends((lo * (1 - k) + hi * k * 1.6) * curve(t, ((0, 0), (0.08, 1), (d * .8, .8), (d, 0))))

def played(bpm, fn, tmp):
    """Kurze Einwürfe der Band"""
    s = Song(bpm, 0.6, 4)
    for n, p, v in (("trompete", 59, 110), ("posaune", 57, 110), ("tuba", 58, 105), ("glocke", 8, 90), ("harfe", 46, 110), ("pauke", 47, 120), ("klarinette", 71, 105), ("holz", 115, 110)): s.player(n, p, v)
    s.player("drums", "drums", 115); fn(s); x = s.render(tmp).mean(axis=1)
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.004)[0]; return ends(x[:loud[-1]] / np.abs(x).max(), 0.002, 0.05)

def s_level(s): s.line("glocke", 0, "g5:.5 c6:1.5", 50); s.line("harfe", 0, "c4:.5 e4:1.5", 40)
def s_farbe(s):
    for i, p in enumerate("c4 e4 g4 a4 c5 e5 g5 a5 c6 e6 g6 c7".split()): s.note("harfe", i * 0.125, 1, pitch(p), 70 + i * 3, 0)
    s.note("drums", 1.5, 1, 49, 70)
    for w, p in (("trompete", "a4"), ("trompete", "c5"), ("posaune", "f3"), ("klarinette", "f5"), ("tuba", "f2")): s.note(w, 1.5, 0.8, pitch(p), 88, 0)
def s_kiste(s):
    s.line("trompete", 0, "c5:.33' c5:.33' ~f5:1.2!", 92); s.line("posaune", 0, "a3:.33' a3:.33' ~c4:1.2!", 84); s.note("drums", 0.66, 1, 49, 60)
def s_boss(s):
    for i in range(12): s.note("pauke", i * 0.12, 0.12, 38, 50 + i * 5)
    for w, up in (("tuba", -24), ("posaune", -12), ("trompete", 0)): s.line(w, 1.5, "d5:.7'! d5:.7'! ~g#4:2.4!", 96, up=up)
    s.note("pauke", 1.5, .5, 38, 105); s.note("pauke", 2.2, .5, 38, 105); s.note("pauke", 2.9, 1, 32, 115)
def s_lose(s):
    s.line("posaune", 0, "~e4:.9 ~eb4:.9 ~d4:.9 ~c#4:2.6", 92); at = 2.7
    for i in range(14): s.bend("posaune", at + 0.7 + i * 0.13, 0.13, 0.35 if i % 2 else -0.35, -0.35 if i % 2 else 0.35, 4)
    s.line("tuba", 5.4, "a1:.6'!", 88)
def s_win(s):
    for w, tx in (("trompete", "f4:.33' a4:.33' c5:.33' f5:.66'! d5:.33' ~f5:1.8!"), ("klarinette", "a4:.33' c5:.33' f5:.33' a5:.66'! bb5:.33' ~a5:1.8!"), ("posaune", "f3:.33' f3:.33' a3:.33' c4:.66'! bb3:.33' ~c4:1.8!"), ("tuba", "f2:1' f2:.66' bb1:.33' f2:1.8!")): s.line(w, 0, tx, 92)
    s.note("drums", 1.98, 1, 49, 80); s.line("holz", 4, "f5:.25 f5:.25 r:.25 f4:.5!", 80)
def s_warten(s): s.line("holz", 0, "c5:.25 c5:.25 c5:.25 c5:.6!", 66)

def build(tmp):
    jobs = dict(level=(110, s_level), farbe=(120, s_farbe), kiste=(132, s_kiste), boss=(120, s_boss), lose=(112, s_lose), win=(132, s_win), warten=(120, s_warten))
    with ThreadPoolExecutor(4) as ex: b = dict(zip(jobs, ex.map(lambda k: played(*jobs[k], f"{tmp}/g-{k}"), jobs)))
    ratsche = mix(*[(i * 0.045, bonk(900 + 40 * i, 0.05, 0.4)) for i in range(9)])
    # Name: (Klang, Zielpegel in dB als Spitze)
    return {
        "level-up": (mix((0, b["level"]), (0, plop(300, 1.8, 0.1, 0.5))), -14),
        "farbe": (mix((0, flute(0.75, 420, 1500) * 0.5), (0.78, plop(260, 3.2, 0.14, 1.1)), (0.8, splash(0.6, 0.9)), (0.05, b["farbe"] * 0.9)), -4),
        "neue-truppe": (mix((0, plop(230, 2.8, 0.13)), (0.09, boing(170, 0.7, 0.8))), -7),
        "gegner-platzt": (mix((0, plop(620, 0.35, 0.12, 0.9)), (0.02, splash(0.25, 0.5))), -12),
        "kiste": (mix((0, ratsche), (0.45, b["kiste"])), -6),
        "kessel-getroffen": (mix((0, bonk(290, 0.8)), (0.12, grumble(0.35, 130) * 0.5)), -7),
        "ruelpser": (mix((0, burp()), (0.7, plop(380, 1.7, 0.1, 0.4))), -7),
        "boss-kommt": (b["boss"], -4),
        "kessel-wartet": (mix((0, b["warten"] * 0.7), (1.0, grumble(0.55, 105)), (1.65, honk() * 0.35)), -12),
        "gewonnen": (b["win"], -5),
        "verloren": (mix((0, b["lose"]), (2.2, flute(0.8, 1100, 260) * 0.25)), -5)}
if __name__ == "__main__":
    for n, (x, db) in build(sys.argv[1]).items():
        x = x / np.abs(x).max() * 10 ** (db / 20); save(f"{sys.argv[1]}/g-{n}.wav", np.stack([x, x], 1))
        f = np.abs(np.fft.rfft(x)); fr = np.fft.rfftfreq(len(x), 1 / RATE)
        print(f"{n:17} {len(x) / RATE:5.2f} s  Schwerpunkt {int((f * fr).sum() / f.sum())} Hz  Effektivwert {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")
