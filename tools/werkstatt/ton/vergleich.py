"""Folgt ein Track seiner Vorlage? Tonklassen Takt für Takt, dazu die Lage von Schlag 0 für RASTER in fremd.py.
python3 vergleich.py <Track.wav> <Vorlage.wav> <Tempo>   Über etwa 0,6 passt es, die Gegenprobe liegt um 0,3. Der Versatz gilt nur bis auf ganze Schläge."""
import sys, numpy as np, soundfile as sf
from scipy.signal import resample_poly
R = 22050; bpm = float(sys.argv[3]); W = 8192
def lade(p):
    x, r = sf.read(p); x = x.mean(1); return resample_poly(x, 147, 320) if r == 48000 else resample_poly(x, 1, 2)
f = np.fft.rfftfreq(W, 1 / R); ok = (f > 90) & (f < 2000); pc = (np.round(12 * np.log2(np.maximum(f, 1) / 440) + 69).astype(int) % 12)[ok]
def takte(x, ab=0.0):
    n = 240 / bpm * R; out = []
    for i in range(int((len(x) / R + .01 - abs(ab)) / (240 / bpm))):
        s = int(max(0, i * n + ab * R)); c = np.zeros(12)
        for j in range(s, int(s + n - W // 2), 2048):
            y = x[j:j + W]
            if len(y) < W: break
            X = np.sqrt(abs(np.fft.rfft(y * np.hanning(W)))[ok]); c += np.bincount(pc, X - np.median(X), 12)
        out.append(c - c.mean())
    return np.array(out)
def anschlag(x, H=110, w=512):
    X = np.log1p(30 * np.array([abs(np.fft.rfft(x[i:i + w] * np.hanning(w))) for i in range(0, len(x) - w, H)])); d = np.maximum(0, np.diff(X, axis=0)).sum(1)
    return d - np.convolve(d, np.ones(60) / 60, "same")
gleich = lambda A, B: np.array([np.dot(p, q) / (np.linalg.norm(p) * np.linalg.norm(q) + 1e-9) for p, q in zip(A, B)])
a, b = lade(sys.argv[1]), lade(sys.argv[2]); B = takte(b)
wert, ab = max((gleich(takte(a, o), B).mean(), o) for o in np.arange(-.3, 1.6, .1)); k = gleich(takte(a, ab), B)
print(f"{sys.argv[1]}: {len(a) / R:.1f} s, Vorlage {len(b) / R:.1f} s, Übereinstimmung {wert:.2f}, Gegenprobe {gleich(takte(a, ab)[5:], B[:-5]).mean():.2f}")
print("  je 4 Takte", [round(float(k[i:i + 4].mean()), 2) for i in range(0, len(k), 4)])
A, V = anschlag(a), anschlag(b); m = 70; n = min(len(A), len(V)) - 2 * m
c = np.array([np.dot(A[m + d:m + d + n], V[m:m + n]) for d in range(-m, m + 1)]); g = np.arange(-m, m + 1) * 110 / R; nah = abs(g - ab) < .5 * 60 / bpm
print("  Versatz", round(float(g[nah][c[nah].argmax()]), 3), "s")
