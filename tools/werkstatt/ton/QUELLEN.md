# Musik und Geräusche: Herkunft

- Noten: selbst geschrieben (`party.py`, `geraeusche.py`, ältere Fassungen in `stuecke.py`), keine fremden Melodien.
- Instrumente: SoundFont MuseScore_General (Ubuntu-Paket `musescore-general-soundfont`), MIT-Lizenz, Teile gemeinfrei oder CC0. Gespielt mit FluidSynth. Die SoundFont selbst liegt nicht im Repo.
- Topf, Klopfen, Kiste, Platzen: Aufnahmen aus "Impact Sounds" und "RPG Audio" von Kenney (kenney.nl), CC0, siehe `quellen/`.
- Rülpser: `misc_burp` aus Sonic Pi, Aufnahme von anas76 (freesound.org/people/anas76/sounds/222022), CC0.
- Übrige Geräusche: aus Formeln berechnet (`geraeusche.py`).
- Prüfen ohne Ohren: `pruefen.py` (Reibungen, Lautstärke je Instrument und Abschnitt, Schleifennaht).

Erzeugen: `python3 party.py <Ordner>` und `python3 geraeusche.py <Ordner>`, danach `python3 pruefen.py <Ordner>`.
