# Musik und Geräusche: Herkunft

- Noten: selbst geschrieben (`party.py`, `geraeusche.py`, ältere Fassungen in `stuecke.py`), keine fremden Melodien.
- Instrumente: SoundFont MuseScore_General (Ubuntu-Paket `musescore-general-soundfont`), MIT-Lizenz, Teile gemeinfrei oder CC0. Gespielt mit FluidSynth. Die SoundFont selbst liegt nicht im Repo.
- Topf, Klopfen, Kiste, Platzen: Aufnahmen aus "Impact Sounds" und "RPG Audio" von Kenney (kenney.nl), CC0, siehe `quellen/`.
- Rülpser: `misc_burp` aus Sonic Pi, Aufnahme von anas76 (freesound.org/people/anas76/sounds/222022), CC0.
- Übrige Geräusche: aus Formeln berechnet (`geraeusche.py`).
- Projektor und Knacken (`film-*.ogg`): aus Formeln berechnet (`film.py`).
- Prüfen ohne Ohren: `pruefen.py` (Reibungen, Lautstärke je Instrument und Abschnitt, Schleifennaht).

Erzeugen: `python3 party.py <Ordner>` und `python3 geraeusche.py <Ordner>`, danach `python3 pruefen.py <Ordner>`.

## Tracks in `ton/ki/` (nicht im Repo)

Vier Musikstücke, die die Projektleitung am 23.12.2026 mit der Gemini-App erzeugt hat: "Tiptoe Across the Floor" (Grau), "The Trombone Tussle" (Party), "Collision on Maple Avenue" (Mambo), "The Great Tuba Tumble" (Finale). Bearbeitet mit `schlag.py` (Schläge finden) und `fremd.py` (kürzen, Stufen).

Dazu zwölf Tracks, die die Projektleitung am 23.12.2026 mit Google Flow Music (flowmusic.app, Gratis-Guthaben) nach unseren eigenen Vorlagen erzeugt hat: "Giant Stomp" (Boss), "Cartoon Cinema" (Kino), "Bandits On Board" (Western), "Runaway Locomotives" (Western-Boss), "Rubber Leg Boogie" (`schleich`), "The Spoon Thief" (`loeffel`), "Cartoon Parade March" (`tour`). Später am selben Tag dazu: "Rubber Leg Stomp" (Grau, `loeffel0`), "Kitchen Brawl Mambo" (`mitternacht`), "Saloon Train" (Western, `saloon`), "Soup Sleuth" (`krimi`), "Rubberhose Chase" (`krimiboss`). Sie folgen den Vorlagen Takt für Takt (`vergleich.py`), deshalb festes Tempo in `RASTER` (`fremd.py`).

`level-up.ogg` dort ist der Schluss von "Collision on Maple Avenue".
`kessel-getroffen.ogg` dort ist der erste Schlag aus einem KI-erzeugten Video (Gemini).

Dazu Geräusche, die die Projektleitung am 23.12.2026 mit einem Geräusche-Generator erzeugt hat, je vier Fassungen: `kessel-getroffen-*`, `gegner-platzt-*`, `neue-truppe-*`, `treffer-*`, `wumms-*`, `explosion-*`, `karte-*`. Geschnitten, gestimmt und angeglichen mit `schnitt.py`. Originale: `sounds-ki/original/` im gemeinsamen Projektordner.

**KI-erzeugt, Rechte ungeklärt.** Vor einer Veröffentlichung auf Steam klären oder ersetzen, und KI-Musik dort angeben. Deshalb liegen sie nicht im Repo. Ohne sie spielt das Spiel die eigenen Stücke.
