# Nicht umrühren! (Arbeitstitel)

Erster Prototyp eines Idle-Roguelites. Was du im Kessel lässt, macht ihn stärker. Was du herausnimmst, kämpft für dich.

## Aufbau
- `scripts/sim.gd`: komplette Spiellogik, fester Takt, eigener Zufall mit Seed. Alle Zahlen stehen oben.
- `scripts/bots.gd`: Spielweisen für die Simulation.
- `stil/`: alle Figuren, Effekte und Landschaft als Bilder, dazu `figur.gd`. Zum Austauschen nur hier ändern.
- `scripts/*.gdshader`: Ringe, Giftfelder, Tropfen, Schatten und Landschaft im selben Look.
- `scripts/world.gd`, `scripts/hud.gd`, `scripts/main.gd`: Darstellung, Anzeige, Spielschleife. Ändern nie das Ergebnis eines Runs.

## Kampf (seit Version 6)
Der Kessel wandert von Ort zu Ort und spuckt Diener aus. Weg und Orte: `_walk`, `_next_place`, `_arrive_at`. Begegnungen: `_encounter`. Der Weg darf nie auf Gegner reagieren.
- Kesselstufen: Jede Stufe bringt eine neue Dienerart (`M_BURST`, Zeile = Stufe).
- Geheime Mischungen: `MIX`, `_fuse`. Zwei ausgerastete Truppen werden zu einer neuen Figur.
- Bosse jede vierte Welle: Umrührer, `_lid`, `_gourmet`. Danach `go_on()` oder `stop()`, ab dem dritten endlos.

## Werkzeuge (Godot 4.7.2 als `godot` im Pfad)
- Simulation auf allen Kernen: `tools/simulate.sh 100` (Runs je Strategie). Optional `styles=…`, `keep=…`, `hp=1.15` (zähere Gegner).
- Gleicher Seed, gleiches Ergebnis: `godot --headless --path . --script tools/simulate.gd -- check=1`
- Screenshots vom laufenden Spiel: `tools/shots.sh /tmp/bilder 3 "ein Favorit" "mind. brodelt" 70,450,560`
- Prüfwert ohne Grafik, muss zu dem von `shots.sh` passen: `godot --headless --path . --script tools/fingerprint.gd -- 3 "mind. brodelt" "ein Favorit"`
- Endlos nach dem dritten Boss: `godot --headless --path . --script tools/endless.gd -- 5`
- Weg und Bewegung der Horde in Zahlen: `godot --headless --path . --script tools/weg.gd`
- Windows-Datei: `mkdir -p build && godot --headless --path . --export-release Windows build/Nicht-umruehren.exe`

Nach einem frischen Klon einmal `godot --headless --path . --import` ausführen.
