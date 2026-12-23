# Brew Another Day

Der Name steht nur in `project.godot` (`config/name`) und im Dateinamen in `export_presets.cfg`. Der Ordner für Spielstände heißt fest `Kesselspiel`, eine Umbenennung verliert also nichts.

Prototyp eines Idle-Roguelites. Der Kessel beschwört alle Einheiten, du entscheidest nur, welche und wie stark.

## Aufbau
- `scripts/sim.gd`: komplette Spiellogik, fester Takt, eigener Zufall mit Seed. Alle Zahlen stehen oben.
- `scripts/bots.gd`: Spielweisen für die Simulation.
- `stil/`: alle Figuren, Effekte und Landschaft als Bilder, dazu `figur.gd`. Zum Austauschen nur hier ändern.
- `scripts/*.gdshader`: Ringe, Giftfelder, Tropfen, Schatten und Landschaft im selben Look.
- `scripts/world.gd`, `scripts/hud.gd`, `scripts/main.gd`: Darstellung, Anzeige, Spielschleife. Ändern nie das Ergebnis eines Runs.

## Kampf 
Der Kessel wandert von Ort zu Ort und spuckt Diener aus. Weg und Orte: `_walk`, `_next_place`, `_arrive_at`. Begegnungen: `_encounter`. Der Weg darf nie auf Gegner reagieren.
- Seit Version 8 kommt alles aus dem Kessel: Karten sind neue Arten, mehr davon (`BODIES`), Stufen oder Werte. Gefallene spuckt er der Reihe nach wieder aus (`_kettle`, `SUMMON_EVERY`).
- Nichts nehmen (`keep`) gibt bis zum Ende des Runs mehr XP (`SKIP_XP`, `SKIP_UP`).
- Geheime Mischungen: `MIX`, `_fuse`. Zwei ausgerastete Truppen werden zu einer neuen Figur.
- Bosse jede vierte Welle: Umrührer, `_lid`, `_gourmet`. Danach `go_on()` oder `stop()`, ab dem dritten endlos.

## Zwischen den Runs
- `scripts/meta.gd`: Aufgaben, Relikte mit Preisen, Kesselarten, Rezeptbuch. Reine Daten und Regeln.
- `scripts/save.gd`: Spielstand mit Sicherung, Übernahme älterer Stände. Ein offener Run wird als Seed und Entscheidungen gespeichert und beim Weiterspielen nachgespielt.
- `scripts/kino.gd`, `scripts/ergebnis.gd`: das Kino und die Auswertung nach dem Run.
- `Sim.new(seed, events, load_out)`: Ohne `load_out` ist alles frei und kein Relikt aktiv, so misst die Simulation. Ruhm: `glory_parts`.
- Texte: Deutsch steht im Code, Englisch in `texte/en.tsv`. Neue Texte dort eintragen, `python3 tools/texte.py` findet Lücken.

## Werkzeuge (Godot 4.7.2 als `godot` im Pfad)
- Simulation auf allen Kernen: `tools/simulate.sh 100` (Runs je Strategie). Optional `styles=…`, `keep=…`, `hp=1.15` (zähere Gegner).
- Gleicher Seed, gleiches Ergebnis: `godot --headless --path . --script tools/simulate.gd -- check=1`
- Screenshots vom laufenden Spiel: `tools/shots.sh /tmp/bilder 3 "ein Favorit" "jedes 4." 70,450,560`
- Prüfwert ohne Grafik, muss zu dem von `shots.sh` passen: `godot --headless --path . --script tools/fingerprint.gd -- 3 "jedes 4." "ein Favorit"`
- Endlos nach dem dritten Boss: `godot --headless --path . --script tools/endless.gd -- 5`
- Weg und Bewegung der Horde in Zahlen: `godot --headless --path . --script tools/weg.gd`
- Relikt-Baum leer gegen voll: `tools/fortschritt.sh baum 24`, Fortschritt über viele Runs: `tools/fortschritt.sh weg 8`
- Sind alle Aufgaben schaffbar: `godot --headless --path . --script tools/aufgaben.gd`
- Spielstand prüfen: `godot --headless --path . --script tools/spielstand.gd`
- Bildrate und Lasten messen: im Spiel F3 (Anzeige) und F4 (Messlauf, schreibt `Messung.txt` neben das Spiel), ohne Bedienung `tools/messen.sh 5 8 128x72`. Der Messlauf steht in `scripts/messung.gd`, der Bildtakt in `pacing` in `scripts/main.gd`.
- Spiel mit echter Maus bedienen: `tools/maus.sh /tmp/bilder /tmp/stand "klick 808 575; warte 3; bild start"`
- Windows-Datei: `mkdir -p build && godot --headless --path . --export-release Windows build/Brew-Another-Day.exe`

Nach einem frischen Klon einmal `godot --headless --path . --import` ausführen.
