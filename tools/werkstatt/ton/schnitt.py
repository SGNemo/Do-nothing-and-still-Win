"""Schneidet die Rohfassungen aus dem Geräusche-Generator für das Spiel zu: python3 schnitt.py <Originale> <Ziel>
Die Töne selbst liegen nicht im Repo, siehe QUELLEN.md, Abschnitt ton/ki/. Braucht numpy, scipy, soundfile und ffmpeg."""
import os, subprocess, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
from scipy.ndimage import maximum_filter1d, uniform_filter1d

R = 44100
# Name: Lautheit der lautesten 300 ms in dB, höchste Spitze, Fassungen. Jede Fassung ist eine Liste von Schichten:
# (Original, ab Sekunde, Länge, Tonhöhe als Faktor, Lautstärke, Einsatz in Sekunden, Tiefpass in Hz oder 0)
# "ab" zeigt kurz vor den Einsatz, der genaue Beginn wird gesucht. Davor bleiben "vor" Sekunden stehen.
PLAN = {
    "kessel-getroffen": (-20, .7, [ # tiefer gestimmt, damit es nach großem Topf klingt und nicht nach Stabspiel, darunter ein dumpfer Schlag
        [("kessel-1", 0, 2.4, .56, 1, 0, 2600), ("wumms-1", 0, .5, 1, .55, 0, 500)],
        [("kessel-2", 0, 2.0, .5, 1, 0, 2600), ("wumms-1", 1.95, .5, 1, .55, 0, 500)],
        [("kessel-4", 0, 2.4, .45, 1, 0, 2600), ("wumms-3", 0, .5, 1, .55, 0, 500)]]), # 3 ist ein reiner Stabspielton
    "gegner-platzt": (-24, .6, [
        [("platzt-1", 0, .55, 1, 1, 0, 0)], [("platzt-2", .08, .5, 1, 1, 0, 0)], [("platzt-4", .08, .55, 1, 1, 0, 0)], [("platzt-3", 0, .4, .85, 1, 0, 6000)]]),
    "neue-truppe": (-26, .4, [ # 4 klingt nach Ente, 3 knirscht
        [("truppe-1", .03, .95, 1, 1, 0, 0)], [("truppe-2", .03, .85, 1, 1, 0, 0)]]),
    "treffer": (-28, .4, [
        [("treffer-1", .1, .22, 1, 1, 0, 5000)], [("treffer-2", .04, .24, 1, 1, 0, 5000)], [("treffer-3", 0, .2, 1, 1, 0, 5000)], [("treffer-4", .06, .22, 1, 1, 0, 5000)]]),
    "wumms": (-19, .75, [
        [("wumms-1", 0, .9, 1, 1, 0, 0)], [("wumms-2", .05, 1.0, 1, 1, 0, 0)], [("wumms-3", 1.95, .9, 1, 1, 0, 0)], [("wumms-4", .3, 1.0, 1, 1, 0, 0)]]),
    "explosion": (-19, .75, [
        [("explosion-1", 0, 1.3, 1, 1, 0, 0)], [("explosion-2", 0, 1.2, 1, 1, 0, 0)], [("explosion-3", .1, 1.3, 1, 1, 0, 0)], [("explosion-4", 0, 1.3, 1, 1, 0, 0)]]),
    "karte": (-22, .6, [ # aus fünf Sekunden nur das Schnipsen und das Plumpsen, dicht hintereinander
        [("karte-2", .38, .28, 1, .8, 0, 0), ("karte-2", 3.35, .4, 1, 1, .3, 0)],
        [("karte-4", .6, .24, 1, .8, 0, 0), ("karte-4", 3.35, .4, 1, 1, .26, 0)],
        [("karte-3", .12, .2, 1, .8, 0, 0), ("karte-3", 2.85, .4, 1, 1, .24, 0)],
        [("karte-1", .3, .2, 1, 1.4, 0, 0), ("karte-1", 3.7, .4, 1, 1, .24, 0)]]),
}

def lies(datei):
    roh = subprocess.run(["ffmpeg", "-v", "error", "-i", datei, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(roh, "f4").astype(float)

def stueck(x, ab, laenge, hoehe, tief):
    x = x[int(ab * R):int((ab + laenge * max(hoehe, 1) + .5) * R)]
    huelle = np.abs(x)
    los = max(0, int(np.argmax(huelle > .12 * huelle[:int(.5 * R)].max())) - int(.004 * R))
    x = x[los:]
    if hoehe != 1:
        x = np.interp(np.arange(0, len(x) - 1, hoehe), np.arange(len(x)), x)
    x = x[:int(laenge * R)].copy()
    if tief:
        x = sosfilt(butter(2, tief, fs=R, output="sos"), x)
    x = sosfilt(butter(2, 45, "high", fs=R, output="sos"), x) # was kein Lautsprecher am Schreibtisch spielt, frisst nur Platz
    n = len(x); aus = int(n * .45); ein = int(.002 * R)
    x[:ein] *= np.linspace(0, 1, ein); x[n - aus:] *= np.cos(np.linspace(0, np.pi / 2, aus)) ** 2
    return x / np.abs(x).max()

def laut(y):
    w = int(.3 * R); c = np.cumsum(np.r_[0, np.r_[y, np.zeros(w)] ** 2])
    return 10 * np.log10(((c[w:] - c[:-w]) / w).max() + 1e-12)

def angleichen(x, ziel, spitze):
    def f(g):
        y = x * g; w = int(.003 * R)
        return y * np.minimum(1, spitze / np.maximum(uniform_filter1d(maximum_filter1d(np.abs(y), 2 * w + 1), w), 1e-9))
    lo, hi = .001, 60.
    for _ in range(40):
        m = (lo * hi) ** .5
        lo, hi = (m, hi) if laut(f(m)) < ziel else (lo, m)
    return np.clip(f(lo), -spitze * 1.1, spitze * 1.1)

if __name__ == "__main__":
    quelle, ziel = sys.argv[1:3]
    os.makedirs(ziel, exist_ok=True)
    for name, (db, spitze, fassungen) in PLAN.items():
        for i, schichten in enumerate(fassungen, 1):
            teile = [(stueck(lies(f"{quelle}/{o}.wav"), ab, l, h, tp) * g, int(t * R)) for o, ab, l, h, g, t, tp in schichten]
            y = np.zeros(max(len(p) + t for p, t in teile))
            for p, t in teile:
                y[t:t + len(p)] += p
            y = angleichen(y, db, spitze)
            sf.write(f"{ziel}/{name}-{i}.wav", y, R)
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", f"{ziel}/{name}-{i}.wav", "-c:a", "libvorbis", "-q:a", "5", f"{ziel}/{name}-{i}.ogg"], check=True)
            print(f"{name}-{i}: {len(y) / R:.2f} s, {laut(y):.1f} dB, Spitze {np.abs(y).max():.2f}")
