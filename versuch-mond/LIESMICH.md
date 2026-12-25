# Bis zum Mond (Versuch)

Eigenes kleines Godot-Projekt, unabhängig vom Hauptspiel. Die Bande schlägt den Kessel wie einen Ball immer weiter, nach zehn Runden bis zum Mond. Keine Gegnerhorden, kein Zielen, keine Eile.

- `./holen.sh` kopiert Bilder, Schriften und Töne aus dem Hauptspiel (und die Musik aus `/mnt/project-files/musik-ki/`, nie ins Repo) und importiert.
- `skripte/regeln.gd`: alle Regeln und Werte, ohne Bild. Ein Wurf wird ganz vorab ausgerechnet, das Bild spielt ihn nur ab.
- `skripte/haupt.gd`: Ablauf und Oberfläche. `welt.gd`: Landschaft, Fahnen, Mond. `topf.gd`: der Kessel. `effekte.gd`, `ton.gd`, `figur2d.gd`.
- Entfernungen sind im Bild gestaucht (`Welt.PX`, Wurzel), der Zähler zeigt die echten.
- Messen: `werkzeug/bots.sh 200` (fünf Spielweisen). Ganze Runs ohne Bild: `werkzeug/durch.sh 1 12`. Maus: `godot --headless --path . -s werkzeug/klick.gd`. Film: `werkzeug/film.sh ziel.mp4 900 auto denk=2 seed=4 runde=6 reihe=0:3,9:2` (Art:Stufe, Reihenfolge wie `ARTEN`).
- Bauen: `godot --headless --path . --export-release Windows build/Bis-zum-Mond.exe`
