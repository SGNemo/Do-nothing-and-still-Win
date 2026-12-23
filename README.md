# Nicht umrühren! (Arbeitstitel)

Erster Prototyp eines Idle-Roguelites. Was du im Kessel lässt, macht ihn stärker. Was du herausnimmst, kämpft für dich.

## Aufbau
- `scripts/sim.gd`: komplette Spiellogik, fester Takt, eigener Zufall mit Seed. Alle Zahlen stehen oben.
- `scripts/bots.gd`: Spielweisen für die Simulation.
- `scripts/figures.gd`: alle Figuren. Nur hier ändern, um Modelle auszutauschen.
- `scripts/world.gd`, `scripts/hud.gd`, `scripts/main.gd`: Darstellung, Anzeige, Spielschleife. Ändern nie das Ergebnis eines Runs.

## Werkzeuge (Godot 4.7.2 als `godot` im Pfad)
- Simulation auf allen Kernen: `tools/simulate.sh 100` (Runs je Strategie). Optional `styles=…`, `keep=…`, `hp=1.15` (zähere Gegner).
- Gleicher Seed, gleiches Ergebnis: `godot --headless --path . --script tools/simulate.gd -- check=1`
- Screenshots vom laufenden Spiel: `tools/shots.sh /tmp/bilder 3 "ein Favorit" "mind. brodelt" 70,450,560`
- Prüfwert ohne Grafik, muss zu dem von `shots.sh` passen: `godot --headless --path . --script tools/fingerprint.gd -- 3 "mind. brodelt" "ein Favorit"`
- Windows-Datei: `mkdir -p build && godot --headless --path . --export-release Windows build/Nicht-umruehren.exe`

Nach einem frischen Klon einmal `godot --headless --path . --import` ausführen.
