"""Projektor und Staubknacken, alles aus Formeln: python3 film.py <Ordner>. Braucht numpy, scipy, soundfile."""
import sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt

R = 44100
Z = np.random.default_rng(30)

def band(x, lo, hi, n=2):
    return sosfilt(butter(n, [lo, hi], "band", fs=R, output="sos"), x)

def rund(x, lo, hi): # gefiltert ohne Naht: zweimal hintereinander, die zweite Runde zählt
    return band(np.r_[x, x], lo, hi)[len(x):]

def projektor(dauer=8.0):
    """24 Bilder je Sekunde: je Bild zieht der Greifer den Film weiter, dazu Motor und Luft. Dumpf, wie aus der Kabine nebenan."""
    n = int(dauer * R)
    x = np.zeros(n)
    for i in range(int(dauer * 24)):
        for versatz, laut, hz in ((0, 1.0, 900), (.017, .55, 1500)):
            m = int(.022 * R); t = np.arange(m) / R
            schlag = Z.standard_normal(m) * np.exp(-t / .004) + .5 * np.sin(2 * np.pi * hz * .4 * t) * np.exp(-t / .007)
            wo = int((i / 24 + versatz + Z.normal(0, .0012)) * R)
            x[np.arange(wo, wo + m) % n] += schlag * laut * Z.uniform(.7, 1) * (1 + .25 * np.sin(2 * np.pi * i / 24))
    klackern = rund(x, 180, 2200)
    t = np.arange(n) / R
    motor = np.sin(2 * np.pi * 96 * t) + .4 * np.sin(2 * np.pi * 192 * t)
    luft = rund(Z.standard_normal(n), 150, 900)
    return klackern / klackern.std() + .5 * motor / motor.std() + .5 * luft / luft.std()

def knacken(i):
    """Weiche, dumpfe Tupfer statt spitzer Klicks. Manche doppelt."""
    x = np.zeros(int(.25 * R))
    for wo, laut in [[(0, 1)], [(0, 1), (.03, .5)], [(0, .7), (.055, 1)], [(0, 1), (.018, .4), (.09, .5)]][i]:
        m = int(.02 * R); t = np.arange(m) / R
        x[int(wo * R) + 50:][:m] += laut * Z.standard_normal(m) * np.exp(-t / .0012)
    return band(x, 400, 3200)

def schreib(name, x, db_spitze=None, db_eff=None):
    x = x * (10 ** (db_spitze / 20) / np.abs(x).max() if db_eff is None else 10 ** (db_eff / 20) / x.std())
    sf.write(f"{sys.argv[1]}/{name}.ogg", x.astype("f4"), R, format="OGG", subtype="VORBIS")
    print(name, f"{len(x) / R:.2f} s, Spitze {20 * np.log10(np.abs(x).max()):.1f} dB, Effektivwert {20 * np.log10(x.std()):.1f} dB")

if __name__ == "__main__":
    schreib("film-projektor", projektor(), db_eff=-40)
    for i in range(4):
        schreib(f"film-knacken-{i + 1}", knacken(i), db_spitze=-22)
