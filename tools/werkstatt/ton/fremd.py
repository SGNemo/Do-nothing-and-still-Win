"""Macht aus fertigen Tracks Spielmusik: kürzen, vier Stufen schneller ohne höheren Klang, Schlagliste für den Kesselgang.
python3 fremd.py <Ordner mit den Tracks, bei TRACKS auch den Schlaglisten aus schlag.py> [Name im Spiel ...], schreibt nach ton/ki/ (nicht im Repo, siehe QUELLEN.md).
Braucht ffmpeg und rubberband (apt install rubberband-cli)."""
import sys, os, json, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
from scipy.signal import savgol_filter
from band import *
Q = sys.argv[1]; Z = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../ton/ki")
FAKTOR = (1.0, 1.05, 1.1, 1.15) # wie scripts/schwung.gd
# Name im Spiel: Datei, Beginn in Sekunden, Grundtempo gegen das Original, Stufen (0 = Grau)
TRACKS = {"grau": ("zehen", 6.05, 1.0, (0,)), "party": ("posaune", 0.0, 0.97, (1, 2, 3, 4)), "mambo": ("kollision", 0.4, 1.0, (1, 2, 3, 4)), "finale": ("tuba", 3.4, 1.0, (4,))}
# Nach einer Vorlage aus vorlagen.py oder party.py gespielt, deshalb festes Tempo: Titel, Tempo, Lage von Schlag 0 in Sekunden (messen mit vergleich.py), Stufen
RASTER = {"boss": ("Giant Stomp", 220, -0.097, (0, 1, 2, 3, 4)), "zugboss": ("Runaway Locomotives", 240, -0.005, (0, 1, 2, 3, 4)), "zug": ("Bandits On Board", 216, -0.005, (0, 1, 2, 3, 4)), "kino": ("Cartoon Cinema", 138, -0.005, (0,)),
    "schleich": ("Rubber Leg Boogie", 208, -0.005, (1, 2, 3, 4)), "loeffel": ("The Spoon Thief", 232, 0.0, (1, 2, 3, 4)), "tour": ("Cartoon Parade March", 240, 0.0, (1, 2, 3, 4)),
    "mitternacht": ("Kitchen Brawl Mambo", 184, -0.005, (1, 2, 3, 4)), "saloon": ("Saloon Train", 196, 0.0, (0, 1, 2, 3, 4)), "krimi": ("Soup Sleuth", 176, 0.0, (0, 1, 2, 3, 4)), "krimiboss": ("Rubberhose Chase", 228, -0.01, (0, 1, 2, 3, 4)),
    "altgrau": ("Rubber Leg Stomp", 150, 0.01, (0,))} # altgrau heißt im Spiel loeffel0
T = tempfile.mkdtemp()

def schlaege(datei, ab):
    b = np.array(json.load(open(f"{Q}/{datei}.json"))); g = b.copy()
    for _ in range(3): s = savgol_filter(g, 17, 1); g = s + np.clip(b - s, -.03, .03) * .3 # Ausreißer dämpfen
    s = savgol_filter(g, 17, 1) - ab; i = int(np.argmax(s >= 0)); s = s[i - i % 2:]
    while s[0] > 0: s = np.concatenate([[2 * s[0] - s[2], 2 * s[1] - s[3]], s]) # vorn auffüllen, gerade Schläge bleiben gerade
    return s

def job(a):
    name, st = a; fest = RASTER.get(name); datei, ab, grund, stufen = (fest[0], 0, 1.0, fest[3]) if fest else TRACKS[name]
    f = grund * (FAKTOR[st - 1] if st and len(stufen) > 1 else 1.0); t = f"{T}/{name}{st}"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-ss", str(ab), "-i", f"{Q}/{datei}.{'wav' if fest else 'mp3'}", "-ar", str(RATE), t + ".wav"], check=True); q = t + ".wav"
    if abs(f - 1) > 1e-3: subprocess.run(["rubberband", "-q", "-3", "--tempo", str(f), q, t + "r.wav"], check=True, stderr=subprocess.DEVNULL); q = t + "r.wav"
    sr, x = wavfile.read(q); x = x.astype(float) / (32768 if x.dtype == np.int16 else 1); assert sr == RATE
    n = int((.002 if fest else .01) * RATE); x[:n] *= np.linspace(0, 1, n)[:, None]
    if st == 0 and name != "kino": # altes Grammofon: mono, eng, leises Knistern
        r = np.random.default_rng(5); m = band(x.mean(1), 240, 3800, 2); z = np.zeros(len(m))
        for _ in range(int(len(m) / RATE * 5)): i = r.integers(0, len(m) - 200); k = r.integers(20, 120); z[i:i + k] += r.normal(size=k) * np.exp(-np.arange(k) / k * 5) * r.exponential(.03)
        m = np.tanh(m / np.sqrt((m ** 2).mean()) * .35); m = m / np.sqrt((m ** 2).mean()) * .09 + band(z, 900, 6000, 2); x = np.stack([m, m], 1)
    else: x = norm(x, -21.5 if name == "kino" else -19.5 + st * .25)
    out = f"{Z}/{name}{st}.ogg"; save(t + "f.wav", x); subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t + "f.wav", "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    b = (np.arange(fest[2], len(x) / RATE * f - .5, 60 / fest[1]) if fest else schlaege(datei, ab)) / f; json.dump([round(float(v), 3) for v in b], open(f"{Z}/{name}{st}.json", "w"))
    iv = np.diff(b); return f"{name}{st}: {len(x) / RATE:.1f} s, Tempo {60 / np.median(iv):.0f} ({60 / iv.max():.0f} bis {60 / iv.min():.0f}), Spitze {abs(x).max():.2f}, {len(x) / RATE - b[-1]:.1f} s Ausklang"
if __name__ == "__main__":
    os.makedirs(Z, exist_ok=True)
    with ThreadPoolExecutor(4) as ex:
        for r in ex.map(job, [(n, s) for n, t in (TRACKS | RASTER).items() if n in sys.argv[2:] or not sys.argv[2:] for s in t[3]]): print(r)
