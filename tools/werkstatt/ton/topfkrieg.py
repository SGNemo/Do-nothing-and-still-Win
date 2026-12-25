"""Rechnet die Geräusche für "Zwei Töpfe": python3 topfkrieg.py <Ziel>. Alles aus Rauschen und Sinus, keine fremden Quellen.
Dumpf und kurz wie auf altem Filmton: über 5 kHz ist nichts, keine Stabspiel-Klänge (die mag die Person nicht). Braucht numpy, scipy, soundfile."""
import sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
R = 44100
def zeit(s): return np.arange(int(s * R)) / R
def tief(x, f, n=2): return sosfilt(butter(n, f, "low", fs=R, output="sos"), x)
def band(x, a, b, n=2): return sosfilt(butter(n, [a, b], "band", fs=R, output="sos"), x)
def ton(f): return np.sin(2 * np.pi * np.cumsum(f) / R)

def plopp(z, h): # Blase steigt auf und platzt: die Tonhöhe schießt hoch
    t = zeit(.16)
    return ton(h * (1 + 2.2 * (t / .16) ** 1.6)) * np.exp(-t * 22) * np.minimum(1, t * 400) + .15 * band(z.standard_normal(t.size), 500, 2500) * np.exp(-t * 90)
def donner(z, s):
    t = zeit(s); n = z.standard_normal(t.size)
    riss = band(n, 700, 4200) * np.exp(-t * 16) * (1 + .8 * np.sign(np.sin(2 * np.pi * 47 * t + 3 * np.sin(t * 60))))
    roll = tief(z.standard_normal(t.size), 170, 3) * 7 * np.exp(-t * 3.0) * (.6 + .4 * np.sin(2 * np.pi * (5 + z.random() * 2) * t))
    return riss + roll * np.minimum(1, t * 30)
def rollen(z, s): # schwere Kugeln auf Holz: Grollen, das im Takt der Umdrehung pocht
    t = zeit(s); h = np.minimum(1, t * 5) * np.minimum(1, (s - t) * 2.2)
    x = band(z.standard_normal(t.size), 70, 420) * 2.2
    for f in (6.7, 8.1, 9.4):
        x = x + band(z.standard_normal(t.size), 90, 700) * np.maximum(0, np.sin(2 * np.pi * f * t + z.random() * 6)) ** 6 * 2
    return x * h
def feuer(z, s):
    t = zeit(s); h = np.minimum(1, t * 9) * np.exp(-np.maximum(0, t - .18) * 3.2)
    x = band(z.standard_normal(t.size), 180, 1500) * 1.4 * h * (.8 + .2 * np.sin(2 * np.pi * 11 * t))
    for _ in range(14):
        i = int(z.random() * (t.size - 900)); x[i:i + 700] += band(z.standard_normal(700), 1200, 4500) * np.exp(-np.arange(700) / 90) * 1.1 * h[i]
    return x
def geist(z, von, bis): # singende Säge, schief und leise
    t = zeit(1.15); f = np.interp(t, [0, .35, 1.15], [von, bis, von * .72]) * (1 + .025 * np.sin(2 * np.pi * 6.2 * t))
    return tief(ton(f) + .22 * ton(2 * f) + .05 * z.standard_normal(t.size), 2200) * np.sin(np.pi * np.minimum(1, t / 1.15)) ** .8
def knochen(z, n): # trockenes Klappern ohne Ton
    x = np.zeros(int(.6 * R))
    for k in range(n):
        i = int((.02 + .5 * k / n + z.random() * .03) * R); l = 1500; f = 650 + z.random() * 700
        x[i:i + l] += band(z.standard_normal(l), f, f * 1.7) * np.exp(-np.arange(l) / 210) * (.6 + .4 * z.random())
    return x
def zerspringt(z): # Kessel birst: Schlag, dumpfes Blech, Deckel trudelt aus
    t = zeit(1.7); x = tief(z.standard_normal(t.size), 220, 3) * 8 * np.exp(-t * 7) + band(z.standard_normal(t.size), 400, 3000) * 1.2 * np.exp(-t * 13)
    for f in (173, 291, 418, 563, 811): x += .3 * np.sin(2 * np.pi * f * (1 + z.random() * .03) * t) * np.exp(-t * (6 + f / 140))
    a, weg = .45, .2
    while a < 1.5: # wie ein Deckel, der immer schneller auf den Boden klappert
        i = int(a * R); l = min(2600, t.size - i); x[i:i + l] += band(z.standard_normal(l), 350, 1500) * np.exp(-np.arange(l) / 380) * .8 * (1.7 - a)
        a += weg; weg *= .8
        if weg < .03: break
    return x

def fertig(x, laut):
    x = tief(np.tanh(x / np.abs(x).max() * 1.6), 5000)
    n = int(.012 * R); x[-n:] *= np.linspace(1, 0, n); x[:60] *= np.linspace(0, 1, 60)
    e = np.sqrt(np.convolve(x ** 2, np.ones(int(.15 * R)) / int(.15 * R), "same").max())
    x = x * 10 ** (laut / 20) / e
    return x * min(1, .8 / np.abs(x).max())

if __name__ == "__main__":
    z = np.random.default_rng(7)
    alles = {"topf-plopp": (-25, [plopp(z, h) for h in (210, 250, 185, 290)]), "donner": (-20, [donner(z, s) for s in (1.4, 1.2, 1.5, 1.3)]),
        "rollen": (-23, [rollen(z, s) for s in (1.7, 1.9, 1.6)]), "feuer": (-25, [feuer(z, s) for s in (1.1, 1.0, 1.2)]),
        "geist": (-28, [geist(z, *q) for q in ((330, 560), (290, 470), (390, 610))]), "knochen": (-26, [knochen(z, n) for n in (6, 8, 7)]),
        "topf-zerspringt": (-18, [zerspringt(z), zerspringt(z)])}
    for name, (laut, l) in alles.items():
        for i, x in enumerate(l):
            x = fertig(x, laut); sf.write(f"{sys.argv[1]}/{name}-{i + 1}.ogg", x, R, format="OGG", subtype="VORBIS")
            sp = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(x.size, 1 / R)
            print(f"{name}-{i+1} {x.size/R:.2f}s Spitze {20*np.log10(np.abs(x).max()):.1f} Schwerpunkt {int((sp*f).sum()/sp.sum())} Hz")
