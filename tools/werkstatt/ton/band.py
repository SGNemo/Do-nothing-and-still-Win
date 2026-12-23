"""Kleine Trickfilm-Band: Noten als Text, MIDI, FluidSynth, danach Grammofon oder volle Band.
Braucht: apt install fluidsynth musescore-general-soundfont, pip install numpy scipy mido"""
import subprocess, random, os, re
import numpy as np, mido
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SF = "/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
RATE = 44100
STEP = dict(c=0, d=2, e=4, f=5, g=7, a=9, b=11)

def pitch(s):
    m = re.fullmatch(r"([a-g])([#b]*)(-?\d)", s)
    return 12 * (int(m[3]) + 1) + STEP[m[1]] + m[2].count("#") - m[2].count("b")

QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "6": (0, 4, 7, 9),
        "m6": (0, 3, 7, 9), "o": (0, 3, 6, 9), "h": (0, 3, 6, 10), "+": (0, 4, 8), "maj": (0, 4, 7, 11)}

def chord(s):
    """'Bbm7' oder 'F/a' -> Grundton 0-11, Töne 0-11, Basston 0-11"""
    s, _, b = s.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", s)
    r = pitch(m[1][0].lower() + m[1][1:] + "4") % 12
    return r, [(r + i) % 12 for i in QUAL[m[2]]], (pitch(b + "4") % 12 if b else r)

def near(pc, center):
    return min((pc + 12 * o for o in range(11)), key=lambda p: abs(p - center))

class Song:
    """Zeiten in Vierteln. swing: Lage der zweiten Achtel (0,5 gerade, 0,66 Triole)."""
    def __init__(self, bpm, swing=0.64, seed=1):
        self.bpm, self.swing, self.rng, self.ch, self.ev = bpm, swing, random.Random(seed), {}, []
    def player(self, name, prog, vol=90, pan=64, bank=0, rev=30, cents=0):
        self.cents = getattr(self, "cents", {}); self.cents[name] = cents # leicht verstimmt, für Bläsersätze
        n = 9 if prog == "drums" else [c for c in range(16) if c != 9][len([1 for v in self.ch.values() if v[0] != 9])]
        self.ch[name] = (n, 32 if prog == "drums" else prog, vol, pan, bank, rev)
    def t(self, b):
        w = int(b // 1); f = b - w
        return w + (f / 0.5 * self.swing if f < 0.5 else self.swing + (f - 0.5) / 0.5 * (1 - self.swing))
    def note(self, who, at, dur, p, vel=80, loose=0.012):
        a = self.t(at) + self.rng.gauss(0, loose); e = self.t(at + dur)
        v = max(1, min(127, int(vel + self.rng.gauss(0, 4))))
        self.ev.append((max(0, a), 1, who, p, v)); self.ev.append((max(a + 0.05, e), 0, who, p, 0))
    def bend(self, who, at, dur, frm, to=0, n=12):
        """Rutscher in Halbtönen, höchstens 2"""
        for i in range(n + 1):
            x = frm + (to - frm) * i / n
            self.ev.append((max(0, self.t(at) + dur * i / n - 0.02), 2, who, int(x / 2 * 8191), 0))
    def line(self, who, at, text, vel=84, legato=0.92, up=0):
        """'c5:1 r:.5 ~e5:2 f5:.5!': Länge in Vierteln, ~ von unten anschleifen, ! betont, . kurz"""
        start = at
        for tok in text.replace("|", " | ").split():
            if tok == "|":
                assert abs((at - start) % 4) < 1e-6, f"{who}: Takt geht nicht auf bei {at - start} in {text}"
                continue
            slide = tok[0] == "~"; tok = tok.lstrip("~"); acc = tok.endswith("!"); tok = tok.rstrip("!")
            st = tok.endswith("'"); tok = tok.rstrip("'")
            n, d = tok.split(":"); d = float(d)
            if n != "r":
                if slide: self.bend(who, at, 0.28, -1.6)
                for q in n.split("+"):
                    self.note(who, at, d * (0.45 if st else legato), pitch(q) + up, vel + (16 if acc else 0))
            at += d
        return at
    def midi(self, path, only=None):
        mf = mido.MidiFile(ticks_per_beat=960); tr = mido.MidiTrack(); mf.tracks.append(tr)
        tr.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))
        for name, (n, prog, vol, pan, bank, rev) in self.ch.items():
            tr.append(mido.Message("control_change", channel=n, control=0, value=bank))
            tr.append(mido.Message("program_change", channel=n, program=prog))
            for c, v in ((7, vol), (10, pan), (91, rev), (93, 0)):
                tr.append(mido.Message("control_change", channel=n, control=c, value=v))
            if getattr(self, "cents", {}).get(name): tr.append(mido.Message("pitchwheel", channel=n, pitch=int(self.cents[name] / 200 * 8191)))
        last = 0
        for t, k, who, p, v in sorted(self.ev, key=lambda e: (e[0], e[1])):
            if only and who not in only: continue
            tick = int(t * 960); d = tick - last; last = tick; n = self.ch[who][0]
            if k == 2: tr.append(mido.Message("pitchwheel", channel=n, pitch=max(-8191, min(8191, p + int(self.cents[who] / 200 * 8191))), time=d))
            else: tr.append(mido.Message("note_on", channel=n, note=p, velocity=v, time=d))
        mf.save(path)
    def render(self, tmp, only=None, beats=None, gain=0.5):
        m, w = tmp + ".mid", tmp + ".wav"
        self.midi(m, only)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", str(gain), "-r", str(RATE), "-o", "synth.reverb.room-size=0.35",
            "-o", "synth.reverb.level=0.5", "-F", w, SF, m], check=True, stderr=subprocess.DEVNULL)
        x = wavfile.read(w)[1].astype(np.float32) / 32768
        os.remove(m); os.remove(w)
        if beats: # auf ganze Takte bringen
            n = int(round(beats * 60 / self.bpm * RATE)); x = np.vstack([x, np.zeros((max(0, n - len(x)), 2), np.float32)])
            tail = x[n:]; x = x[:n].copy(); k = min(len(tail), n); x[:k] += tail[:k] # Nachklang vorn einblenden: nahtlose Schleife
        return x

# ---------------------------------------------------------------- Begleitung

def voicing(pcs, center, n=3):
    pick = pcs if len(pcs) <= n else [pcs[1], pcs[3], pcs[2]] if n == 3 else pcs
    return sorted(near(p, center) for p in pick)

def bars(text):
    """'F | F/a Abo |' -> je Takt Liste (Beginn in Vierteln, Dauer, Akkord)"""
    out = []
    for b in text.split("|"):
        c = b.split()
        if c: out.append([(i * 4 / len(c), 4 / len(c), chord(x)) for i, x in enumerate(c)])
    return out

# ---------------------------------------------------------------- Klangfilter

def norm(x, rms_db=-20.0, peak=0.89):
    x = x * (10 ** (rms_db / 20) / (np.sqrt((x ** 2).mean()) + 1e-9))
    lim = np.maximum(1.0, np.abs(x) / peak); return np.tanh(x / peak * 0.98) * peak if lim.max() > 1 else x

def band(x, lo, hi, order=3):
    return sosfilt(butter(order, [lo, hi], "band", fs=RATE, output="sos"), x, axis=0)

def grammofon(x, seed=5, crackle=1.0):
    """Mono, eng, etwas verzerrt, leiert leicht, knistert dezent. Gleiche Länge wie vorher."""
    m = x.mean(axis=1); n = len(m); t = np.arange(n) / RATE; rnd = np.random.default_rng(seed)
    loops = max(1, round(n / RATE * 0.55)) # ganze Umdrehungen, damit die Schleife schließt
    d = 0.0011 * np.sin(2 * np.pi * loops * np.arange(n) / n) + 0.00018 * np.sin(2 * np.pi * loops * 11 * np.arange(n) / n)
    m = np.interp((t + d) % (n / RATE), t, m)
    m = band(m, 380, 3000); m = np.tanh(m / (np.abs(m).max() + 1e-9) * 2.4)
    m = band(m, 300, 3600, 2); m *= 0.09 / np.sqrt((m ** 2).mean())
    z = np.zeros(n)
    for _ in range(int(n / RATE * 5)):
        i = rnd.integers(0, n - 400); k = rnd.integers(20, 120)
        z[i:i + k] += rnd.normal(size=k) * np.exp(-np.arange(k) / k * 5) * rnd.exponential(0.035)
    z = band(z, 900, 6000, 2) + band(rnd.normal(size=n), 1500, 6000, 1) * 0.0016
    m = m + z * crackle
    return np.stack([m, m], 1).astype(np.float32)

def fade(n): return 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))

def save(path, x):
    wavfile.write(path, RATE, (np.clip(x, -1, 1) * 32767).astype(np.int16))
