"""Leise, kurze Antworten für Klicks im Kino, alles aus Formeln: python3 tools/werkstatt/ton/kinotoene.py (schreibt ton/kino-*.ogg, braucht numpy und ffmpeg)"""
import os, subprocess
import numpy as np
RATE = 44100
R = np.random.default_rng(3)
ORT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../ton")

def T(d): return np.arange(int(d * RATE)) / RATE
def rauschen(n, lo, hi):
    f = np.fft.rfft(R.normal(size=n)); fr = np.fft.rfftfreq(n, 1 / RATE)
    x = np.fft.irfft(f / (1 + (lo / np.maximum(fr, 1)) ** 4) / (1 + (fr / hi) ** 4), n); return x / np.abs(x).max()
def plopp(von, nach, d):
    """Weicher Korken: Ton rutscht nach oben, fast ohne Obertöne"""
    t = T(d); f = von * (nach / von) ** np.clip(t / 0.05, 0, 1)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.clip(t / 0.006, 0, 1) * np.exp(-t / 0.032)
def dumpf(d, f):
    """Pappe auf Holz"""
    t = T(d); return np.sin(2 * np.pi * f * t) * np.exp(-t / 0.028) * np.clip(t / 0.003, 0, 1) + 0.35 * rauschen(len(t), 200, 1800) * np.exp(-t / 0.014)
def misch(*teile):
    out = np.zeros(max(int(a * RATE) + len(x) for a, x in teile))
    for a, x in teile: out[int(a * RATE):int(a * RATE) + len(x)] += x
    return out
def papier():
    """Reißen: viele kleine Rucke im Rauschen"""
    t = T(0.26); ruck = np.interp(t, np.linspace(0, 0.26, 34), R.uniform(0.25, 1.0, 34))
    return rauschen(len(t), 900, 4200) * ruck * np.interp(t, (0, 0.03, 0.16, 0.26), (0, 1, 0.7, 0))

for name, x, spitze in (("kauf", misch((0, plopp(230, 430, 0.2)), (0.09, 0.7 * plopp(290, 560, 0.2))), 0.30),
        ("stempel", dumpf(0.16, 120), 0.32), ("papier", papier(), 0.22)):
    x = x * np.interp(np.arange(len(x)), (0, len(x) - 900, len(x)), (1, 1, 0)); x = x / np.abs(x).max() * spitze
    roh = (np.repeat(x[:, None], 2, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{ORT}/kino-{name}.ogg"], input=roh, check=True)
    print(f"{name:8} {len(x) / RATE:.2f} s, Effektivwert {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")
